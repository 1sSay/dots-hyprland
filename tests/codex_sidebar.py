"""Protocol/state tests without model calls or access to the user's Codex state."""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "dots/.config/quickshell/ii/scripts/ai/codex-sidebar.py"
spec = importlib.util.spec_from_file_location("codex_sidebar", SCRIPT)
sidebar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sidebar)


class BridgeTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.output = io.StringIO()
        self.redirect = contextlib.redirect_stdout(self.output)
        self.redirect.__enter__()
        self.addCleanup(self.redirect.__exit__, None, None, None)
        self.sent = []
        self.workspace = Path(self.temp.name).resolve()
        self.archive = sidebar.Archive(self.workspace / "history")
        self.bridge = sidebar.Bridge(self.archive, self.sent.append, self.workspace)
        self.bridge.start()
        self.reply({})

    def reply(self, result):
        self.bridge.receive({"id": self.sent[-1]["id"], "result": result})

    def start_turn(self, text="hello"):
        self.bridge.command({"action": "send", "text": text})
        self.assertEqual(self.sent[-1]["method"], "thread/start")
        self.assertEqual(self.sent[-1]["params"]["sandbox"], "workspace-write")
        self.reply({"thread": {"id": "thread-1"}})
        self.assertEqual(self.sent[-1]["method"], "turn/start")
        self.reply({"turn": {"id": "turn-1"}})

    def notify(self, method, **params):
        self.bridge.receive({"method": method, "params": {"threadId": "thread-1", **params}})

    def test_stream_save_restart_resume(self):
        self.start_turn("quotes ' and $(literal)\nnewline")
        self.notify("item/agentMessage/delta", itemId="a", delta="Hello ")
        self.notify("item/agentMessage/delta", itemId="a", delta="world")
        self.notify("item/completed", item={"id": "a", "type": "agentMessage", "text": "Hello world"})
        self.notify("turn/completed", turn={"id": "turn-1", "status": "completed"})
        key = self.bridge.session["id"]
        saved = self.archive.load(key)
        self.assertEqual(saved["messages"][-1]["text"], "Hello world")
        self.assertEqual(self.archive.path(key).stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.archive.directory.stat().st_mode & 0o777, 0o700)
        restarted = sidebar.Bridge(self.archive, self.sent.append, self.workspace)
        restarted.ready = True
        restarted.command({"action": "load", "id": key})
        restarted.command({"action": "send", "text": "continue"})
        self.assertEqual(self.sent[-1]["method"], "thread/resume")
        self.assertEqual(self.sent[-1]["params"]["threadId"], "thread-1")

    def test_workspace_is_owned_by_bridge(self):
        ready = next(json.loads(line) for line in self.output.getvalue().splitlines()
                     if json.loads(line)["event"] == "ready")
        self.assertEqual(ready["workspace"], str(self.workspace))
        self.bridge.command({"action": "send", "text": "hello", "cwd": self.workspace.as_uri()})
        self.assertEqual(self.sent[-1]["params"]["cwd"], ready["workspace"])

    def test_stop_before_thread_and_turn_ready(self):
        self.bridge.command({"action": "send", "text": "hello"})
        self.bridge.command({"action": "stop"})
        self.reply({"thread": {"id": "thread-1"}})
        self.assertFalse(self.bridge.busy)
        self.assertFalse(any(m.get("method") == "turn/start" for m in self.sent))
        self.bridge.command({"action": "send", "text": "again"})
        self.bridge.command({"action": "stop"})
        self.reply({"turn": {"id": "turn-2"}})
        self.assertEqual(self.sent[-1]["method"], "turn/interrupt")
        self.assertEqual(self.sent[-1]["params"]["turnId"], "turn-2")

    def test_approval_queue_and_unsupported_request(self):
        self.start_turn()
        for key in ("approval-1", 44):
            self.bridge.receive({"id": key, "method": "item/commandExecution/requestApproval",
                                 "params": {"command": "echo test", "threadId": "thread-1"}})
        self.bridge.command({"action": "answer", "id": "approval-1", "accept": False})
        self.assertEqual(self.sent[-1], {"id": "approval-1", "result": {"decision": "decline"}})
        self.assertIn(44, self.bridge.approvals)
        self.notify("serverRequest/resolved", requestId=44)
        self.assertFalse(self.bridge.approvals)
        self.bridge.receive({"id": 99, "method": "unsupported/request", "params": {}})
        self.assertEqual(self.sent[-1]["error"]["code"], -32601)

    def test_validation_and_rpc_failure(self):
        with self.assertRaises(ValueError):
            self.archive.load("../../outside")
        self.start_turn()
        with self.assertRaises(ValueError):
            self.bridge.command({"action": "new"})
        self.bridge.rpc("example", {})
        self.bridge.receive({"id": self.sent[-1]["id"], "error": {"message": "test failure"}})
        self.assertFalse(self.bridge.busy)
        events = [json.loads(line) for line in self.output.getvalue().splitlines()]
        self.assertTrue(any(e.get("text") == "test failure" for e in events))

    def test_defaults_and_model_change_on_existing_thread(self):
        self.start_turn()
        params = self.sent[-1]["params"]
        self.assertEqual((params["model"], params["effort"]), ("gpt-6.1-terra", "low"))
        self.notify("turn/completed", turn={"id": "turn-1", "status": "completed"})
        self.bridge.command({"action": "send", "text": "next",
                             "model": "gpt-6.2-sol", "effort": "high"})
        self.assertEqual(self.sent[-1]["method"], "turn/start")
        self.assertEqual(self.sent[-1]["params"]["model"], "gpt-6.2-sol")
        self.assertEqual(self.sent[-1]["params"]["effort"], "high")
        self.reply({"turn": {"id": "turn-2"}})
        self.notify("turn/completed", turn={"id": "turn-2", "status": "completed"})
        key = self.bridge.session["id"]
        saved = self.archive.load(key)
        self.assertEqual((saved["model"], saved["effort"]), ("gpt-6.2-sol", "high"))
        self.bridge.command({"action": "load", "id": key})
        self.bridge.command({"action": "send", "text": "resumed",
                             "model": saved["model"], "effort": saved["effort"]})
        self.assertEqual(self.sent[-1]["params"]["model"], "gpt-6.2-sol")
        self.reply({"thread": {"id": "thread-1"}})
        self.assertEqual(self.sent[-1]["params"]["effort"], "high")

    def test_catalog_pagination_and_invalid_effort(self):
        model = {"model": "gpt-6.1-terra", "supportedReasoningEfforts": [{"reasoningEffort": "low"}]}
        self.bridge.models_received({"data": [model], "nextCursor": "page-2"})
        self.assertEqual(self.sent[-1]["params"]["cursor"], "page-2")
        self.reply({"data": [], "nextCursor": None})
        with self.assertRaises(ValueError):
            self.bridge.command({"action": "send", "text": "test", "effort": "high"})
        self.assertFalse(self.bridge.busy)

    def test_retired_model_is_hidden_and_old_chat_can_be_resumed(self):
        retired = "gpt-6.1-sol"
        self.bridge.models_received({"data": [{"model": retired}]})
        self.assertEqual(self.bridge.models, {})
        session = {"id": str(sidebar.uuid.uuid4()), "threadId": "old-thread",
                   "cwd": str(self.workspace), "title": "old chat", "model": retired,
                   "effort": "high", "messages": [{"role": "user", "text": "hello", "id": "1"}]}
        self.archive.save(session)
        self.bridge.command({"action": "load", "id": session["id"]})
        self.assertEqual(self.bridge.session["messages"], session["messages"])
        self.assertEqual(self.bridge.session["model"], "gpt-6.1-terra")
        self.assertEqual(self.bridge.session["effort"], "low")
        with self.assertRaisesRegex(ValueError, "not offered"):
            self.bridge.command({"action": "send", "text": "next", "model": retired})
        self.bridge.command({"action": "send", "text": "next"})
        self.assertEqual(self.sent[-1]["method"], "thread/resume")
        self.assertEqual(self.sent[-1]["params"]["threadId"], "old-thread")


if __name__ == "__main__":
    unittest.main()
