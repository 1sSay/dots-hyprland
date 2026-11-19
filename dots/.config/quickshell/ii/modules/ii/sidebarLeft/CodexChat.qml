pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    component QuestionField: TextField {
        required property var modelData
        Layout.fillWidth: true
        placeholderText: modelData.question
        selectByMouse: true
    }
    onActiveFocusChanged: if (activeFocus) { Codex.connect(); input.forceActiveFocus(); }

    function send() {
        if (Codex.send(input.text)) input.clear();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            StyledText { text: "Codex"; Layout.fillWidth: true }
            Button {
                text: Translation.tr("Connect")
                visible: !Codex.connected
                onClicked: Codex.connect()
            }
            Button {
                text: Translation.tr("New chat")
                enabled: Codex.ready && !Codex.busy
                onClicked: Codex.command({action: "new"})
            }
        }

        TextField {
            id: project
            Layout.fillWidth: true
            text: Codex.cwd
            placeholderText: Translation.tr("Project directory (absolute path)")
            enabled: !Codex.hasSession && !Codex.busy
            selectByMouse: true
            onTextEdited: Codex.cwd = text
        }

        ComboBox {
            Layout.fillWidth: true
            enabled: Codex.ready && !Codex.busy
            model: [{id: "", title: Translation.tr("Saved chats…")}, ...Codex.sessions]
            textRole: "title"
            onActivated: index => {
                if (index > 0) Codex.command({action: "load", id: model[index].id});
                currentIndex = 0;
            }
        }

        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: scroll.availableWidth
                spacing: 12
                StyledText {
                    Layout.fillWidth: true
                    visible: Codex.messages.count === 0
                    wrapMode: Text.Wrap
                    text: Translation.tr("Choose a project directory and send a request. Shift+Enter inserts a new line. Saved chats are stored separately from the shell configuration.")
                    color: Appearance.colors.colSubtext
                }
                Repeater {
                    model: Codex.messages
                    delegate: ColumnLayout {
                        id: message
                        required property string role
                        required property string text
                        Layout.fillWidth: true
                        spacing: 3
                        StyledText {
                            text: message.role === "user" ? Translation.tr("You") : message.role === "tool" ? Translation.tr("Action") : "Codex"
                            color: Appearance.colors.colPrimary
                        }
                        TextEdit {
                            Layout.fillWidth: true
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            textFormat: TextEdit.PlainText
                            text: message.text
                            color: Appearance.colors.colOnLayer1
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
                    }
                }
            }
            // Follow streaming only while the reader is already at the bottom.
            property bool follow: true
            Connections {
                target: scroll.contentItem
                function onContentYChanged() {
                    scroll.follow = scroll.contentItem.contentY + scroll.height >= scroll.contentItem.contentHeight - 50;
                }
                function onContentHeightChanged() {
                    if (scroll.follow) Qt.callLater(() => {
                        scroll.contentItem.contentY = Math.max(0, scroll.contentItem.contentHeight - scroll.height);
                    });
                }
            }
        }

        Frame {
            Layout.fillWidth: true
            Layout.preferredHeight: 220
            visible: Codex.approval !== null
            Layout.maximumHeight: 260
            ScrollView {
                anchors.fill: parent
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: Codex.approval ? (Codex.approval.params.reason || Translation.tr("Codex needs your response")) : ""
                    }
                    TextArea {
                        Layout.fillWidth: true
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        text: Codex.approval ? JSON.stringify(Codex.approval.params, null, 2) : ""
                    }
                    Repeater {
                        id: questions
                        model: Codex.approval?.params?.questions ?? []
                        delegate: QuestionField {}
                    }
                    RowLayout {
                        Button {
                            text: questions.count > 0 ? Translation.tr("Reply") : Translation.tr("Allow once")
                            onClicked: {
                                const answers = {};
                                for (let i = 0; i < questions.count; i++) {
                                    const field = questions.itemAt(i) as QuestionField;
                                    if (!field.text.trim()) return;
                                    answers[field.modelData.id] = {answers: [field.text]};
                                }
                                Codex.command({action: "answer", id: Codex.approval.id, accept: true, answers: answers});
                            }
                        }
                        Button {
                            text: Translation.tr("Decline")
                            visible: questions.count === 0
                            onClicked: Codex.command({action: "answer", id: Codex.approval.id, accept: false})
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: Codex.error || (Codex.busy ? Translation.tr("Codex is working…") : Codex.status)
            color: Codex.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: 90
            TextArea {
                id: input
                placeholderText: Translation.tr("Ask Codex…")
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                enabled: Codex.ready && !Codex.busy
                Keys.onReturnPressed: event => {
                    if (!(event.modifiers & Qt.ShiftModifier)) { root.send(); event.accepted = true; }
                    else event.accepted = false;
                }
                Keys.onEnterPressed: event => {
                    if (!(event.modifiers & Qt.ShiftModifier)) { root.send(); event.accepted = true; }
                    else event.accepted = false;
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Button {
                text: Translation.tr("Send")
                enabled: Codex.ready && !Codex.busy && input.text.trim().length > 0
                onClicked: root.send()
            }
            Button {
                text: Translation.tr("Stop")
                enabled: Codex.busy
                onClicked: Codex.command({action: "stop"})
            }
            Item { Layout.fillWidth: true }
            Button {
                text: Translation.tr("History")
                enabled: Codex.historyPath.length > 0
                onClicked: Qt.openUrlExternally("file://" + Codex.historyPath)
            }
        }
    }
}
