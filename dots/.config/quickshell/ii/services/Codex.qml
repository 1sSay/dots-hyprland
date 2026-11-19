pragma Singleton
import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool ready: false
    property bool busy: false
    property bool connected: bridge.running
    readonly property string cwd: StandardPaths.writableLocation(StandardPaths.GenericDataLocation)
        + "/illogical-impulse/codex/workspace"
    property string historyPath: ""
    property string status: ""
    property string error: ""
    property var sessions: []
    property var approval: null
    property bool hasSession: false
    property string model: "gpt-6.1-terra"
    property string effort: "low"
    property var models: []
    readonly property var currentModel: models.find(entry => entry.model === root.model)
    readonly property var efforts: currentModel?.supportedReasoningEfforts ?? [{reasoningEffort: "low", description: ""}]
    readonly property string modelLabel: root.model === "gpt-6.1-terra" ? "Terra 6.1"
        : (currentModel?.displayName ?? root.model).replace(/^GPT[- ]?/i, "").replace(/-/g, " ")
    property ListModel messages: ListModel {}

    function connect() {
        if (!bridge.running) {
            root.error = "";
            bridge.running = true;
        }
    }
    function command(data) {
        if (bridge.running) bridge.write(JSON.stringify(data) + "\n");
    }
    function send(text) {
        if (!ready || busy || !text.trim()) return false;
        root.error = "";
        root.status = "";
        command({action: "send", text: text, cwd: root.cwd, model: root.model, effort: root.effort});
        return true;
    }
    function selectModel(value) {
        root.model = value;
        if (!root.efforts.some(entry => entry.reasoningEffort === root.effort))
            root.effort = root.currentModel?.defaultReasoningEffort ?? "low";
    }
    function receive(data) {
        switch (data.event) {
        case "ready":
            root.ready = true;
            root.historyPath = data.historyPath;
            break;
        case "history": root.sessions = data.sessions.filter(session => session.cwd === root.cwd); break;
        case "models": root.models = data.models; break;
        case "busy": root.busy = data.value; break;
        case "approval": root.approval = data.request; break;
        case "error": root.error = data.text; break;
        case "status": root.status = data.text; break;
        case "session":
            root.messages.clear();
            root.hasSession = data.session !== null;
            root.error = "";
            if (data.session) {
                root.model = data.session.model ?? "gpt-6.1-terra";
                root.effort = data.session.effort ?? "low";
                for (const message of data.session.messages) root.messages.append(message);
            }
            break;
        case "message":
            for (let i = 0; i < root.messages.count; ++i) {
                if (root.messages.get(i).id === data.message.id) {
                    root.messages.set(i, data.message);
                    return;
                }
            }
            root.messages.append(data.message);
            break;
        }
    }
    Process {
        id: bridge
        command: ["python3", Quickshell.shellPath("scripts/ai/codex-sidebar.py")]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                try { root.receive(JSON.parse(line)); }
                catch (error) { root.error = "Codex: " + error; }
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.ready = false;
            root.busy = false;
            root.approval = null;
            if (!root.error) root.error = "Codex disconnected. Reconnect, then select a saved chat.";
        }
    }
}
