// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's Control Center (F1, or the top bar's button), as a console's: a panel at the bottom of the window with the
// things a player switches during a game, each one press away, and the volume. Nothing here is a new setting: every
// card does what its shortcut or its row in Settings does (Main.qml's keyToggleFg, keyToggleEnhance and the rest).
//
// Its own top-level window, like the full screen bar (FullscreenBar.qml): the picture is a native window above the
// main window's scene, and the panel has to stand over it.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

Window {
    id: cc
    objectName: "lucentControlCenter"
    required property Window owner
    // Main.qml: the functions the cards call (keyToggleFg, keyToggleEnhance, keyToggleLatency, toggleFullscreen,
    // goPage, startReshadeRestart).
    property var shell: null
    property bool shown: false
    signal requestClose()

    readonly property var lx: typeof lucent !== "undefined" ? lucent : null
    transientParent: owner
    flags: Qt.Tool | Qt.FramelessWindowHint
    color: "transparent"
    title: qsTr("控制中心")
    width: Math.min(owner ? owner.width - 48 : 960, 1000)
    height: 262
    x: owner ? owner.x + Math.round((owner.width - width) / 2) : 0
    y: owner ? owner.y + owner.height - height - 26 : 0
    visible: shown
    onShownChanged: if (shown) { cc.requestActivate(); cards.forceActiveFocus() }
    onActiveChanged: if (!active && shown && !keepOpen.running) cc.requestClose()
    // (Clicking a card can move the activation for a moment: the panel stays open through it.)
    Timer { id: keepOpen; interval: 400 }

    Shortcut { sequences: ["Esc", "F1"]; enabled: cc.shown; onActivated: cc.requestClose() }

    readonly property bool fgOn: typeof veyra !== "undefined" && veyra.fgEnabled === true
    readonly property bool nrOn: typeof veyra !== "undefined" && veyra.nrAnyEnabled === true
    readonly property bool latencyOn: typeof veyra !== "undefined" && veyra.preferences.pushLatencyOverlay === true
    readonly property bool recordingOn: typeof veyra !== "undefined" && veyra.recording === true
    readonly property bool reshadeOn: lx !== null && lx.reshadeEnabled === true

    // The cards: what each is, whether it is on (null: an action, not a switch), and what it does.
    readonly property var entries: [
        { id: "fg", icon: "zap", label: qsTr("补帧", "section"), on: fgOn },
        { id: "nr", icon: "sparkles", label: qsTr("AI 画面增强"), on: nrOn },
        { id: "reshade", icon: "wand", label: "ReShade", on: reshadeOn, hidden: lx === null || lx.reshadeAvailable !== true },
        { id: "latency", icon: "gauge", label: qsTr("延迟读数"), on: latencyOn },
        { id: "record", icon: "video", label: qsTr("录制"), on: recordingOn },
        { id: "shot", icon: "camera", label: qsTr("截图"), on: null },
        { id: "full", icon: "max", label: qsTr("全屏"), on: null },
        { id: "gallery", icon: "image", label: qsTr("媒体库"), on: null },
        { id: "set", icon: "settings", label: qsTr("设置"), on: null }
    ]
    readonly property var shownEntries: entries.filter(e => e.hidden !== true)

    function act(id) {
        keepOpen.restart()
        if (typeof veyra !== "undefined") veyra.logUi("ui-control-center", "card=" + id)
        switch (id) {
        case "fg": if (shell) shell.keyToggleFg(); break
        case "nr": if (shell) shell.keyToggleEnhance(); break
        case "latency": if (shell) shell.keyToggleLatency(); break
        case "record": veyra.toggleRecording("control-center"); break
        case "shot": cc.requestClose(); veyra.takeScreenshot(); break
        case "full": cc.requestClose(); if (shell) shell.toggleFullscreen(); break
        case "gallery": cc.requestClose(); if (shell) shell.goPage("gallery"); break
        case "set": cc.requestClose(); if (shell) shell.goPage("set"); break
        case "reshade": if (lx) lx.setReshadeEnabled(!cc.reshadeOn); break
        }
    }

    Rectangle {
        id: panel
        objectName: "lucent-control-center-panel"
        anchors.fill: parent
        radius: 24
        color: "#0A1022"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        opacity: cc.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.d(160) } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Text {
                    text: qsTr("控制中心")
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                    text: typeof veyra !== "undefined" && veyra.hasSource === true
                          ? (String(veyra.sourceTitle || "").length > 0 ? veyra.sourceTitle : qsTr("已连接")) : qsTr("未打开片源")
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                }
                // The note a ReShade switch needs: it is loaded when Lucent starts.
                VButton {
                    objectName: "lucent-control-center-restart"
                    visible: cc.lx !== null && cc.lx.reshadeRestartNeeded === true
                    text: qsTr("重新启动以应用 ReShade")
                    iconName: "refresh"
                    primary: true
                    onClicked: if (cc.shell) cc.shell.restartLucent()
                }
                Text {
                    text: "Esc"
                    color: Theme.t3
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                }
            }

            // The cards. Left and Right move along them, Enter or Space presses one.
            FocusScope {
                id: cards
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                property int selected: 0
                Keys.onShortcutOverride: event => {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Return
                            || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) event.accepted = true
                }
                Keys.onLeftPressed: selected = Math.max(0, selected - 1)
                Keys.onRightPressed: selected = Math.min(cc.shownEntries.length - 1, selected + 1)
                Keys.onReturnPressed: cc.act(cc.shownEntries[selected].id)
                Keys.onEnterPressed: cc.act(cc.shownEntries[selected].id)
                Keys.onSpacePressed: cc.act(cc.shownEntries[selected].id)
                RowLayout {
                    anchors.fill: parent
                    spacing: 10
                    Repeater {
                        model: cc.shownEntries
                        delegate: Item {
                            id: card
                            required property var modelData
                            required property int index
                            readonly property bool chosen: cards.selected === index
                            readonly property bool isSwitch: modelData.on !== null && modelData.on !== undefined
                            objectName: "lucent-control-center-" + modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.maximumWidth: 124
                            Accessible.role: isSwitch ? Accessible.CheckBox : Accessible.Button
                            Accessible.name: modelData.label
                            Rectangle {
                                anchors.fill: parent
                                radius: 18
                                color: card.isSwitch && card.modelData.on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.30)
                                                                           : Qt.rgba(1, 1, 1, cardHover.hovered ? 0.12 : 0.07)
                                border.width: card.chosen && (cards.activeFocus || cardHover.hovered) ? 3 : 1
                                border.color: card.chosen && (cards.activeFocus || cardHover.hovered) ? Theme.focusRing : Qt.rgba(1, 1, 1, 0.10)
                                scale: card.chosen && cards.activeFocus ? 1.04 : 1
                                Behavior on scale { NumberAnimation { duration: Theme.d(220); easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Theme.d(150) } }
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 12
                                    spacing: 6
                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter
                                        implicitWidth: 42; implicitHeight: 42; radius: 21
                                        color: card.isSwitch && card.modelData.on ? Theme.accent : Qt.rgba(1, 1, 1, 0.10)
                                        VIcon {
                                            anchors.centerIn: parent
                                            name: card.modelData.icon
                                            size: 20
                                            color: card.isSwitch && card.modelData.on ? Theme.accentInk : Theme.t1
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: card.modelData.label
                                        color: Theme.t1
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        lineHeight: 0.95
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: card.isSwitch
                                        horizontalAlignment: Text.AlignHCenter
                                        text: card.modelData.on ? qsTr("开") : qsTr("关")
                                        color: card.modelData.on ? Theme.t1 : Theme.t3
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                    }
                                }
                            }
                            HoverHandler {
                                id: cardHover
                                cursorShape: Qt.PointingHandCursor
                                onHoveredChanged: if (hovered) cards.selected = card.index
                            }
                            TapHandler { onTapped: { cards.selected = card.index; cc.act(card.modelData.id) } }
                        }
                    }
                }
            }

            // The volume, as the console's sound card has it.
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                VIcon { name: "vol"; size: 18; color: Theme.t2 }
                VSlider {
                    objectName: "lucent-control-center-volume"
                    Layout.fillWidth: true
                    from: 0
                    to: typeof veyra !== "undefined" ? (veyra.maximumVolume || 1) : 1
                    value: typeof veyra !== "undefined" ? (veyra.volume || 0) : 0
                    onMoved: v => { keepOpen.restart(); veyra.volume = v }
                }
                Text {
                    text: Math.round((typeof veyra !== "undefined" ? (veyra.volume || 0) : 0) * 100) + "%"
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
}
