#!/usr/bin/env python3
"""Private JSON-lines bridge between Quickshell and Codex app-server (stdio).

No HTTP listener, shell interpolation, credentials or conversation files in dotfiles.
Codex owns resumable rollouts; the sidebar owns its separate transcript archive.
"""
import json
import os
from pathlib import Path
import queue
import subprocess
import sys
import tempfile
import threading
import uuid

SIDEBAR_MODELS = {
    "gpt-6.1-terra": "Terra 6.1",
    "gpt-6.2-sol": "Sol 6.2",
    "gpt-6.2-astra": "Astra 6.2",
}
DEFAULT_MODEL = "gpt-6.1-terra"
DEFAULT_EFFORT = "low"


def emit(kind, **data):
    print(json.dumps({"event": kind, **data}, ensure_ascii=False), flush=True)


class Archive:
    def __init__(self, directory=None):
        self.directory = Path(directory or Path(os.environ.get(
            "XDG_STATE_HOME", Path.home() / ".local/state")) / "illogical-impulse/codex")
        self.directory.mkdir(parents=True, exist_ok=True, mode=0o700)
        self.directory.chmod(0o700)

    def path(self, key):
        return self.directory / (str(uuid.UUID(key)) + ".json")

    def save(self, session):
        fd, name = tempfile.mkstemp(dir=self.directory, prefix=".session-")
        try:
            with os.fdopen(fd, "w") as stream:
                json.dump(session, stream, ensure_ascii=False)
                stream.flush()
                os.fsync(stream.fileno())
            os.replace(name, self.path(session["id"]))
        finally:
            if os.path.exists(name):
                os.unlink(name)

    def load(self, key):
        return json.loads(self.path(key).read_text())

    def listing(self):
        result = []
        for path in sorted(self.directory.glob("*.json"), key=lambda p: p.stat().st_mtime, reverse=True):
            try:
                item = self.load(path.stem)
                result.append({k: item[k] for k in ("id", "title", "cwd")})
            except (ValueError, OSError, KeyError):
                continue
        return result


class Bridge:
    def __init__(self, archive, send, workspace):
        self.archive, self.send = archive, send
        self.workspace = workspace.resolve()
        self.session = None
        self.ready = False
        self.busy = False
        self.turn = None
        self.loaded = None
        self.sequence = 0
        self.pending = {}
        self.approvals = {}
        self.cancel_requested = False
        self.models = {}

    def rpc(self, method, params, callback=None):
        self.sequence += 1
        self.pending[self.sequence] = callback
        self.send({"id": self.sequence, "method": method, "params": params})

    def start(self):
        self.rpc("initialize", {"clientInfo": {"name": "ii_codex_sidebar", "version": "1.0.0"}}, self.initialized)

    def initialized(self, result):
        self.send({"method": "initialized"})
        self.ready = True
        emit("ready", historyPath=str(self.archive.directory), workspace=str(self.workspace))
        self.history()
        self.rpc("model/list", {"limit": 100}, self.models_received)

    def models_received(self, result):
        for model in result.get("data", []):
            model_id = model["model"]
            if model_id in SIDEBAR_MODELS:
                self.models[model_id] = {**model, "sidebarLabel": SIDEBAR_MODELS[model_id]}
        if result.get("nextCursor"):
            self.rpc("model/list", {"limit": 100, "cursor": result["nextCursor"]}, self.models_received)
        else:
            emit("models", models=[self.models[model_id] for model_id in SIDEBAR_MODELS if model_id in self.models])

    def history(self):
        emit("history", sessions=self.archive.listing())

    def snapshot(self):
        emit("session", session=self.session)

    def save(self):
        if self.session:
            self.archive.save(self.session)

    def idle(self):
        self.busy = False
        self.turn = None
        self.cancel_requested = False
        self.approvals.clear()
        emit("busy", value=False)
        emit("approval", request=None)
        self.save()
        self.history()

    def command(self, data):
        action = data.get("action")
        if action == "history":
            self.history()
        elif action == "stop" and self.busy:
            self.cancel_requested = True
            if self.turn:
                self.interrupt()
        elif action == "answer":
            key = data.get("id")
            request = self.approvals.get(key)
            if request:
                if request["method"] == "item/tool/requestUserInput":
                    result = {"answers": data.get("answers", {})}
                else:
                    decision = "accept" if data.get("accept") else "decline"
                    available = request["params"].get("availableDecisions")
                    if available and decision not in available:
                        raise ValueError("This approval decision is not supported by Codex")
                    result = {"decision": decision}
                self.send({"id": key, "result": result})
                self.approvals.pop(key, None)
                self.show_approval()
        elif action in ("new", "load", "send"):
            if self.busy:
                raise ValueError("Wait for Codex or stop the current request first")
            if action == "new":
                self.session = None
                self.loaded = None
                self.snapshot()
            elif action == "load":
                self.session = self.archive.load(data["id"])
                if self.session.get("model") not in SIDEBAR_MODELS:
                    self.session.update(model=DEFAULT_MODEL, effort=DEFAULT_EFFORT)
                self.session.setdefault("effort", DEFAULT_EFFORT)
                self.loaded = None
                self.snapshot()
            else:
                if not self.ready:
                    raise ValueError("Codex is not ready")
                text = data.get("text", "").strip()
                if not text:
                    return
                model = data.get("model", DEFAULT_MODEL)
                effort = data.get("effort", DEFAULT_EFFORT)
                if model not in SIDEBAR_MODELS:
                    raise ValueError("Model is not offered in the Codex sidebar: " + str(model))
                if self.models:
                    if model not in self.models:
                        raise ValueError("Model is not in the Codex catalog: " + str(model))
                    supported = [e["reasoningEffort"] for e in self.models[model]["supportedReasoningEfforts"]]
                    if effort not in supported:
                        raise ValueError("This model does not support effort: " + str(effort))
                elif effort not in ("none", "minimal", "low", "medium", "high", "xhigh", "max", "ultra"):
                    raise ValueError("Unknown reasoning effort")
                cwd = str(self.workspace)
                if self.session and cwd != self.session["cwd"]:
                    raise ValueError("This chat belongs to a different workspace. Start a new chat.")
                if not self.session:
                    self.session = {"id": str(uuid.uuid4()), "threadId": None,
                                    "cwd": cwd, "title": text[:80], "messages": []}
                self.session.update(model=model, effort=effort)
                self.busy = True
                emit("busy", value=True)
                params = {"cwd": cwd, "model": model, "approvalPolicy": "on-request", "approvalsReviewer": "user", "sandbox": "workspace-write"}
                thread_id = self.session["threadId"]
                if self.loaded == thread_id and thread_id:
                    self.begin(text)
                else:
                    if thread_id:
                        params.update(threadId=thread_id, excludeTurns=True)
                    self.rpc("thread/resume" if thread_id else "thread/start", params,
                             lambda result: self.thread_ready(result, text))

    def thread_ready(self, result, text):
        self.loaded = self.session["threadId"] = result["thread"]["id"]
        self.save()
        if self.cancel_requested:
            self.idle()
        else:
            self.begin(text)

    def begin(self, text):
        self.session["messages"].append({"id": str(uuid.uuid4()), "role": "user", "text": text})
        self.save()
        self.snapshot()
        self.rpc("turn/start", {"threadId": self.loaded, "model": self.session["model"], "effort": self.session["effort"],
                 "input": [{"type": "text", "text": text, "text_elements": []}]}, self.turn_started)

    def turn_started(self, result):
        self.turn = result["turn"]["id"]
        if self.cancel_requested:
            self.interrupt()

    def interrupt(self):
        self.rpc("turn/interrupt", {"threadId": self.loaded, "turnId": self.turn})

    def message(self, item_id, role, text, delta=False):
        messages = self.session["messages"]
        item = next((m for m in messages if m["id"] == item_id), None)
        if item is None:
            item = {"id": item_id, "role": role, "text": ""}
            messages.append(item)
        item["text"] = item["text"] + text if delta else text
        emit("message", message=item)

    def show_approval(self):
        request = next(iter(self.approvals.values()), None)
        emit("approval", request=request)

    def receive(self, data):
        if "id" in data and "method" not in data:
            callback = self.pending.pop(data["id"], None)
            if "error" in data:
                emit("error", text=data["error"].get("message", str(data["error"])))
                self.idle()
            elif callback:
                callback(data.get("result", {}))
            return
        method, params = data.get("method", ""), data.get("params", {})
        if "id" in data:
            if method in ("item/commandExecution/requestApproval", "item/fileChange/requestApproval",
                          "item/tool/requestUserInput"):
                self.approvals[data["id"]] = data
                self.show_approval()
            else:
                self.send({"id": data["id"], "error": {"code": -32601,
                           "message": "This sidebar does not support " + method}})
                emit("error", text="Unsupported Codex interaction: " + method)
            return
        if params.get("threadId") != self.loaded or not self.session:
            return
        if method == "item/agentMessage/delta":
            self.message(params["itemId"], "assistant", params["delta"], delta=True)
        elif method in ("item/started", "item/completed"):
            item = params["item"]
            kind = item["type"]
            if kind == "agentMessage":
                if method == "item/completed":
                    self.message(item["id"], "assistant", item.get("text", ""))
            elif kind in ("commandExecution", "fileChange", "mcpToolCall", "webSearch"):
                text = item.get("command") or kind
                if kind == "fileChange":
                    text += ": " + ", ".join(c.get("path", "") for c in item.get("changes", []))
                default_status = "completed" if method == "item/completed" else "inProgress"
                self.message(item["id"], "tool", text + " — " + (item.get("status") or default_status))
            if method == "item/completed":
                self.save()
        elif method == "turn/started":
            self.turn = params["turn"]["id"]
        elif method == "turn/completed":
            turn = params["turn"]
            if turn.get("error"):
                emit("error", text=turn["error"].get("message", "Codex request failed"))
            emit("status", text=turn.get("status", "completed"))
            self.idle()
        elif method == "error":
            emit("error", text=params.get("error", {}).get("message", "Codex error"))
        elif method == "serverRequest/resolved":
            self.approvals.pop(params.get("requestId"), None)
            self.show_approval()


def reader(source, stream, events):
    try:
        for line in stream:
            events.put((source, line))
    finally:
        events.put((source, None))


def main():
    process = None
    bridge = None
    try:
        archive = Archive()
        data_home = Path(os.environ.get("XDG_DATA_HOME", ""))
        if not data_home.is_absolute():
            data_home = Path.home() / ".local/share"
        workspace = data_home / "illogical-impulse/codex/workspace"
        workspace.mkdir(parents=True, exist_ok=True, mode=0o700)
        process = subprocess.Popen(["codex", "app-server", "--listen", "stdio://"],
                                   stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                   stderr=sys.stderr, text=True, bufsize=1, cwd=workspace)

        def send(data):
            process.stdin.write(json.dumps(data) + "\n")
            process.stdin.flush()

        bridge = Bridge(archive, send, workspace)
        events = queue.Queue()
        for source, stream in (("ui", sys.stdin), ("codex", process.stdout)):
            threading.Thread(target=reader, args=(source, stream, events), daemon=True).start()
        bridge.start()
        while True:
            source, line = events.get()
            if line is None:
                if source == "codex":
                    emit("error", text="Codex app-server disconnected. Reconnect to continue.")
                break
            try:
                data = json.loads(line)
                (bridge.command if source == "ui" else bridge.receive)(data)
            except (ValueError, KeyError, OSError, TypeError) as error:
                emit("error", text=str(error))
                if source == "codex" and bridge.busy:
                    bridge.idle()
    except (OSError, ValueError) as error:
        emit("error", text=str(error))
    finally:
        if bridge:
            bridge.save()
        if process:
            process.stdin.close()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.terminate()
                try:
                    process.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()


if __name__ == "__main__":
    main()
