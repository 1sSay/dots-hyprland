pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property bool historyOpen: false
    Component.onCompleted: Codex.connect()
    onActiveFocusChanged: if (activeFocus) input.forceActiveFocus()

    component QuestionField: MaterialTextField {
        required property var modelData
        Layout.fillWidth: true
        placeholderText: modelData.question
        selectByMouse: true
        background: Rectangle {
            radius: Appearance.rounding.small
            color: Appearance.colors.colLayer1
        }
    }
    property real padding: 4

    component ControlButton: RippleButton {
        id: control
        property string label: ""
        property string materialIcon: ""
        property string tooltip: ""
        property bool dropdown: false
        implicitHeight: 30
        implicitWidth: controlContent.implicitWidth + 16
        buttonRadius: Appearance.rounding.small
        colBackground: Appearance.colors.colLayer2
        colBackgroundHover: Appearance.colors.colLayer2Hover
        colBackgroundToggled: Appearance.colors.colSecondaryContainer
        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
        contentItem: RowLayout {
            id: controlContent
            spacing: 5
            MaterialSymbol { text: control.materialIcon; iconSize: 18; color: Appearance.m3colors.m3onSurfaceVariant }
            StyledText {
                visible: control.label.length > 0
                text: control.label
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.m3colors.m3onSurface
            }
            MaterialSymbol {
                visible: control.dropdown
                text: "expand_more"
                iconSize: 16
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }
        StyledToolTip { text: control.tooltip; extraVisibleCondition: control.tooltip.length > 0 }
    }

    component ChoicePopup: Popup {
        id: picker
        property var choices: []
        property string currentValue: ""
        signal chosen(string value)
        width: Math.min(330, root.width - 12)
        height: Math.min(choicesList.contentHeight + 16, root.height * 0.55)
        y: -height - 8
        padding: 8
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2Base
            border.width: 1
            border.color: Appearance.colors.colSecondaryContainer
        }
        contentItem: StyledListView {
            id: choicesList
            spacing: 3
            clip: true
            model: picker.choices
            delegate: RippleButton {
                id: choice
                required property var modelData
                width: choicesList.width
                implicitHeight: 40
                horizontalPadding: 10
                buttonRadius: Appearance.rounding.small
                toggled: modelData.value === picker.currentValue
                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                onClicked: { picker.chosen(modelData.value); picker.close(); }
                contentItem: RowLayout {
                    StyledText {
                        Layout.fillWidth: true
                        text: choice.modelData.label
                        elide: Text.ElideRight
                        color: Appearance.m3colors.m3onSurface
                    }
                    MaterialSymbol {
                        visible: choice.toggled
                        text: "check"
                        iconSize: 18
                        color: Appearance.m3colors.m3onSecondaryContainer
                    }
                }
                StyledToolTip { text: choice.modelData.description ?? ""; extraVisibleCondition: text.length > 0 }
            }
        }
    }

    function send() {
        if (Codex.send(input.text)) input.clear();
    }
    function approvalDetails() {
        const params = Codex.approval?.params;
        if (!params) return "";
        if (params.questions) return params.questions.map(q => q.question +
            (q.options?.length ? "\n" + q.options.map(o => o.label + (o.description ? " — " + o.description : "")).join("\n") : "")).join("\n\n");
        if (params.command) return params.command + (params.cwd ? "\n\n" + params.cwd : "");
        if (params.networkApprovalContext) return params.networkApprovalContext.host;
        return params.grantRoot || Translation.tr("Allow the proposed file changes?");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: root.padding

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            StyledListView {
                id: messages
                anchors.fill: parent
                spacing: 10
                topMargin: 50
                popin: false
                add: null
                model: Codex.messages
                property bool follow: true
                onMovementEnded: follow = atYEnd
                onContentHeightChanged: if (follow) Qt.callLater(positionViewAtEnd)
                delegate: Rectangle {
                    id: message
                    required property string role
                    required property string text
                    width: messages.width
                    implicitHeight: body.implicitHeight + 14
                    radius: Appearance.rounding.normal
                    color: Appearance.colors.colLayer1
                    ColumnLayout {
                        id: body
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7 }
                        spacing: 3
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: Appearance.rounding.small
                            color: Appearance.colors.colSecondaryContainer
                            RowLayout {
                                anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                                spacing: 12
                                MaterialSymbol {
                                    text: message.role === "user" ? "person" : message.role === "tool" ? "computer" : "terminal"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.m3colors.m3onSecondaryContainer
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: message.role === "user" ? SystemInfo.username : message.role === "tool" ? Translation.tr("Action") : "Codex"
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    color: Appearance.m3colors.m3onSecondaryContainer
                                }
                            }
                        }
                        StyledTextArea {
                            Layout.fillWidth: true
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            textFormat: message.role === "assistant" ? TextEdit.MarkdownText : TextEdit.PlainText
                            text: message.text
                            color: Appearance.colors.colOnLayer1
                            font.family: Appearance.font.family.reading
                            font.hintingPreference: Font.PreferNoHinting
                            background: null
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }
                    }
                }
            }
            Rectangle {
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 4 }
                implicitWidth: statusRow.implicitWidth + 20
                implicitHeight: 38
                radius: Appearance.rounding.normal - root.padding
                color: Appearance.colors.colLayer2
                HoverHandler { id: statusHover }
                RowLayout {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8
                    MaterialSymbol { text: "terminal"; iconSize: 18; color: Appearance.colors.colSubtext }
                    StyledText { text: "Codex"; color: Appearance.colors.colSubtext }
                    MaterialSymbol { text: "home"; iconSize: 18; color: Appearance.colors.colSubtext }
                    StyledToolTip { text: Codex.cwd; extraVisibleCondition: statusHover.hovered }
                }
            }
            PagePlaceholder {
                shown: Codex.messages.count === 0
                icon: "terminal"
                title: "Codex"
                description: Translation.tr("How can I help you?\nShift+Enter for a new line")
                descriptionHorizontalAlignment: Text.AlignHCenter
            }
            ScrollToBottomButton { target: messages }
        }

        StyledComboBox {
            Layout.fillWidth: true
            visible: root.historyOpen
            enabled: Codex.ready && !Codex.busy
            buttonIcon: "history"
            model: [{id: "", title: Translation.tr("Saved chats…")}, ...Codex.sessions]
            textRole: "title"
            onActivated: index => {
                if (index > 0) {
                    Codex.command({action: "load", id: model[index].id});
                    root.historyOpen = false;
                }
                currentIndex = 0;
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.min(approvalBody.implicitHeight + 20, 240)
            visible: Codex.approval !== null
            radius: Appearance.rounding.normal - root.padding
            color: Appearance.colors.colLayer2
            clip: true
            ScrollView {
                anchors { fill: parent; margins: 10 }
                contentWidth: availableWidth
                ColumnLayout {
                    id: approvalBody
                    width: parent.width
                    spacing: 8
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: Codex.approval?.params?.reason || Translation.tr("Codex needs your response")
                    }
                    StyledTextArea {
                        Layout.fillWidth: true
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        text: root.approvalDetails()
                        background: null
                    }
                    Repeater {
                        id: questions
                        model: Codex.approval?.params?.questions ?? []
                        delegate: QuestionField {}
                    }
                    RowLayout {
                        RippleButtonWithIcon {
                            materialIcon: "check"
                            mainText: questions.count > 0 ? Translation.tr("Reply") : Translation.tr("Allow once")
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
                        RippleButtonWithIcon {
                            materialIcon: "close"
                            mainText: Translation.tr("Decline")
                            visible: questions.count === 0
                            onClicked: Codex.command({action: "answer", id: Codex.approval.id, accept: false})
                        }
                    }
                }
            }
        }

        StyledText {
            id: progress
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            visible: progress.text.length > 0
            text: Codex.error || (Codex.busy ? Translation.tr("Codex is working…") : "")
            color: Codex.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: composer.implicitHeight + 10
            radius: Appearance.rounding.normal - root.padding
            color: Appearance.colors.colLayer2
            ColumnLayout {
                id: composer
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 5 }
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(root.height * 0.4, Math.max(45, input.implicitHeight))
                        clip: true
                        StyledTextArea {
                            id: input
                            padding: 10
                            placeholderText: Translation.tr("Message Codex…")
                            color: activeFocus ? Appearance.m3colors.m3onSurface : Appearance.m3colors.m3onSurfaceVariant
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            enabled: Codex.ready && !Codex.busy
                            background: null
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
                    RippleButton {
                        id: sendButton
                        Layout.alignment: Qt.AlignBottom
                        implicitWidth: 40
                        implicitHeight: 40
                        buttonRadius: Appearance.rounding.small
                        enabled: Codex.busy || (Codex.ready && input.text.trim().length > 0)
                        toggled: enabled
                        onClicked: Codex.busy ? Codex.command({action: "stop"}) : root.send()
                        contentItem: MaterialSymbol {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            iconSize: 22
                            text: Codex.busy ? "stop" : "arrow_upward"
                            color: sendButton.enabled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer2Disabled
                        }
                        StyledToolTip { text: Codex.busy ? Translation.tr("Stop") : Translation.tr("Send") }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 5
                    spacing: 4
                    ControlButton {
                        id: modelButton
                        materialIcon: "api"
                        label: Codex.modelLabel
                        dropdown: true
                        tooltip: Translation.tr("Choose model")
                        enabled: Codex.ready && !Codex.busy && Codex.models.length > 0
                        toggled: modelPopup.visible
                        onClicked: modelPopup.visible ? modelPopup.close() : modelPopup.open()
                        ChoicePopup {
                            id: modelPopup
                            choices: Codex.models.map(entry => ({value: entry.model, label: entry.displayName, description: entry.description}))
                            currentValue: Codex.model
                            onChosen: value => Codex.selectModel(value)
                        }
                    }
                    ControlButton {
                        id: effortButton
                        materialIcon: "psychology"
                        label: Codex.effort
                        dropdown: true
                        tooltip: Translation.tr("Reasoning effort")
                        enabled: Codex.ready && !Codex.busy
                        toggled: effortPopup.visible
                        onClicked: effortPopup.visible ? effortPopup.close() : effortPopup.open()
                        ChoicePopup {
                            id: effortPopup
                            x: Math.min(0, root.width - effortButton.x - width - 16)
                            choices: Codex.efforts.map(entry => ({value: entry.reasoningEffort, label: entry.reasoningEffort, description: entry.description}))
                            currentValue: Codex.effort
                            onChosen: value => Codex.effort = value
                        }
                    }
                    Item { Layout.fillWidth: true }
                    ControlButton {
                        materialIcon: "add_comment"
                        tooltip: Translation.tr("New chat")
                        enabled: Codex.ready && !Codex.busy
                        onClicked: Codex.command({action: "new"})
                    }
                    ControlButton {
                        materialIcon: "history"
                        tooltip: Translation.tr("History")
                        toggled: root.historyOpen
                        enabled: Codex.ready && !Codex.busy
                        onClicked: root.historyOpen = !root.historyOpen
                    }
                    IconToolbarButton {
                        visible: !Codex.connected
                        text: "refresh"
                        onClicked: Codex.connect()
                        StyledToolTip { text: Translation.tr("Reconnect") }
                    }
                }
            }
        }
    }
}
