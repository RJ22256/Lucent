// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's PS5 design: the top bar (Main.qml shows it instead of the title bar and the side navigation).
// Left, the mark and the pages by name, large, the current one white and underlined, as a console's home names its
// sections; right, the Control Center, the clock and the window's buttons. Empty space moves the window and a
// double click maximises it, as the title bar does. Narrow windows show the pages as icons.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: bar
    objectName: "lucent-ps5-topbar"
    property string currentPage: "home"
    property bool maximized: false
    property bool nativeShown: false
    property bool sideCollapsed: false
    property bool sideToggleShown: false
    property bool controlCenterOpen: false
    signal requestPage(string page)
    signal requestControlCenter()
    signal requestMinimize()
    signal requestMaximize()
    signal requestClose()
    signal requestMove()
    signal requestToggleSide()

    readonly property bool compact: width < 1180
    // The pages, in the side navigation's order, with the gallery after the home page.
    readonly property var entries: {
        const list = [
            { id: "home", icon: "home", label: qsTr("首页") },
            { id: "gallery", icon: "image", label: qsTr("媒体库") },
            { id: "pro", icon: "sliders", label: qsTr("专业模式") },
            { id: "live", icon: "cast", label: qsTr("直播模式") },
            { id: "watch", icon: "play", label: qsTr("视频播放模式") },
            { id: "exp", icon: "upload", label: qsTr("导出") },
            { id: "min", icon: "tv", label: qsTr("极简") },
            { id: "set", icon: "settings", label: qsTr("设置") }
        ]
        if (bar.nativeShown) list.splice(1, 0, { id: "native", icon: "monitor", label: qsTr("Native 模式") })
        return list
    }
    // The clock, as the console shows it: the time in the interface language's own short form.
    property string clock: ""
    function tick() { bar.clock = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat)) }
    Timer { interval: 10000; repeat: true; running: bar.visible; triggeredOnStart: true; onTriggered: bar.tick() }

    // Empty space: move and maximise, below every control.
    Item {
        objectName: "lucent-ps5-topbar-drag"
        anchors.fill: parent
        TapHandler { onDoubleTapped: bar.requestMaximize() }
        DragHandler {
            target: null
            dragThreshold: 4
            onActiveChanged: if (active) bar.requestMove()
        }
    }

    // A round icon button of the right-hand cluster.
    component Ps5Round: Item {
        id: rb
        property string icon: ""
        property string tip: ""
        property bool lit: false
        property bool danger: false
        signal activated()
        implicitWidth: 40
        implicitHeight: 40
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Keys.onReturnPressed: rb.activated()
        Keys.onSpacePressed: rb.activated()
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            readonly property bool hot: rbHover.hovered || rb.activeFocus || rb.lit
            color: hot ? (rb.danger && rbHover.hovered ? Qt.rgba(Theme.err.r, Theme.err.g, Theme.err.b, 0.25) : Theme.ink(0.12)) : "transparent"
            border.width: rb.activeFocus ? 2 : 0
            border.color: Theme.focusRing
            Behavior on color { ColorAnimation { duration: Theme.d(150) } }
        }
        VIcon {
            anchors.centerIn: parent
            name: rb.icon
            size: 18
            color: rb.danger && rbHover.hovered ? Theme.err : (rbHover.hovered || rb.lit ? Theme.t1 : Theme.t2)
        }
        HoverHandler { id: rbHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: rb.activated() }
        ToolTip.visible: rbHover.hovered
        ToolTip.delay: 500
        ToolTip.text: tip
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 10
        spacing: 0

        Image {
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 8
            source: Theme.logoImage
            sourceSize.width: 64; sourceSize.height: 64
            Layout.preferredWidth: 30; Layout.preferredHeight: 30
            fillMode: Image.PreserveAspectFit
            smooth: true; mipmap: true
        }
        PushWordmark {
            visible: !bar.compact
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 22
            pixelSize: 19
        }

        Repeater {
            model: bar.entries
            delegate: Item {
                id: tab
                required property var modelData
                readonly property bool current: bar.currentPage === modelData.id || (modelData.id === "pro" && bar.currentPage === "node")
                objectName: "lucent-ps5-tab-" + modelData.id
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: bar.compact ? 44 : tabText.implicitWidth + 26
                implicitHeight: 44
                activeFocusOnTab: true
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.label
                Keys.onReturnPressed: bar.requestPage(modelData.id)
                Keys.onSpacePressed: bar.requestPage(modelData.id)
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.rCtl
                    color: tabHover.hovered && !tab.current ? Theme.ink(0.07) : "transparent"
                    border.width: tab.activeFocus ? 2 : 0
                    border.color: Theme.focusRing
                }
                Text {
                    id: tabText
                    visible: !bar.compact
                    anchors.centerIn: parent
                    text: tab.modelData.label
                    color: tab.current ? Theme.t1 : (tabHover.hovered ? Theme.t1 : Theme.t2)
                    font.family: Theme.fontUi
                    font.pixelSize: 16
                    font.weight: tab.current ? Font.DemiBold : Font.Normal
                    Behavior on color { ColorAnimation { duration: Theme.d(150) } }
                }
                VIcon {
                    visible: bar.compact
                    anchors.centerIn: parent
                    name: tab.modelData.icon
                    size: 19
                    color: tab.current ? Theme.t1 : (tabHover.hovered ? Theme.t1 : Theme.t2)
                }
                // The console's underline under the current section.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: tab.current ? (bar.compact ? 20 : Math.max(18, tabText.implicitWidth - 6)) : 0
                    height: 3
                    radius: 1.5
                    color: Theme.focusRing
                    Behavior on width { NumberAnimation { duration: Theme.d(320); easing.bezierCurve: Theme.spring } }
                }
                HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: bar.requestPage(tab.modelData.id) }
                ToolTip.visible: bar.compact && tabHover.hovered
                ToolTip.delay: 300
                ToolTip.text: modelData.label
            }
        }

        Item { Layout.fillWidth: true }

        Ps5Round {
            objectName: "lucent-ps5-side-toggle"
            visible: bar.sideToggleShown
            Layout.alignment: Qt.AlignVCenter
            icon: "list"
            lit: !bar.sideCollapsed
            tip: bar.sideCollapsed ? qsTr("显示右侧设置栏") : qsTr("隐藏右侧设置栏")
            onActivated: bar.requestToggleSide()
        }
        Ps5Round {
            objectName: "lucent-ps5-control-center"
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 4
            icon: "sliders"
            lit: bar.controlCenterOpen
            tip: qsTr("控制中心 (F1)")
            onActivated: bar.requestControlCenter()
        }
        Text {
            objectName: "lucent-ps5-clock"
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            text: bar.clock
            color: Theme.t1
            font.family: Theme.fontUi
            font.pixelSize: 17
            font.weight: Font.Medium
        }
        Repeater {
            model: [
                { id: "min", icon: "minus", tip: qsTr("最小化") },
                { id: "max", icon: bar.maximized ? "winrestore" : "winmax", tip: bar.maximized ? qsTr("还原") : qsTr("最大化") },
                { id: "close", icon: "x", tip: qsTr("关闭") }
            ]
            delegate: Ps5Round {
                required property var modelData
                objectName: "lucent-ps5-window-" + modelData.id
                Layout.alignment: Qt.AlignVCenter
                icon: modelData.icon
                tip: modelData.tip
                danger: modelData.id === "close"
                onActivated: {
                    if (modelData.id === "min") bar.requestMinimize()
                    else if (modelData.id === "max") bar.requestMaximize()
                    else bar.requestClose()
                }
            }
        }
    }
}
