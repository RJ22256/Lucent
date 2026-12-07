// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's media gallery (the 媒体库 page), as a console's: screenshots and recordings in a grid, newest first,
// from the folders Lucent saves them to (Settings → 录制与截图). A press opens one in Windows' own viewer or
// player; the buttons on a tile show it in its folder or move it to the Recycle Bin. The list comes from
// LucentBridge::listMedia (veyra/LucentMedia.h decides which files and their order).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

VPage {
    id: page
    readonly property var lx: typeof lucent !== "undefined" ? lucent : null
    // "shots" or "videos".
    property string tab: "shots"
    readonly property string folder: tab === "shots" ? String(veyra.screenshotDirectory || "") : String(veyra.recordingDirectory || "")
    property var items: []
    function reload() {
        items = lx !== null && folder.length > 0 ? lx.listMedia(folder, 500) : []
    }
    onFolderChanged: reload()
    onCurrentChanged: if (current) reload()
    // A screenshot taken while the page is open shows up within a few seconds.
    Timer { interval: 4000; repeat: true; running: page.current; onTriggered: page.reload() }
    dragStripHeight: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        anchors.topMargin: 18
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Text {
                text: qsTr("媒体库")
                color: Theme.t1
                font.family: Theme.fontUi
                font.pixelSize: 26
                font.weight: Font.DemiBold
            }
            VSeg {
                objectName: "lucent-gallery-tab"
                options: [{ id: "shots", label: qsTr("截图") }, { id: "videos", label: qsTr("录像") }]
                current: page.tab
                onPicked: id => page.tab = id
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: page.folder.length > 0 ? page.folder : ""
                color: Theme.t3
                font.family: Theme.fontUi
                font.pixelSize: 12
            }
            VButton {
                objectName: "lucent-gallery-open-folder"
                text: qsTr("打开文件夹")
                iconName: "folder"
                onClicked: page.tab === "shots" ? veyra.openScreenshotDirectory() : veyra.openRecordingDirectory()
            }
        }

        // Nothing yet: how to make some, in the middle of the page. (An Item, not a layout: a layout of
        // fixed-width texts cannot be wider than its widest text, and would sit at the left.)
        Item {
            objectName: "lucent-gallery-empty"
            visible: page.items.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Column {
                anchors.centerIn: parent
                spacing: 10
                VIcon { anchors.horizontalCenter: parent.horizontalCenter; name: page.tab === "shots" ? "camera" : "film"; size: 44; color: Theme.t3 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: page.tab === "shots" ? qsTr("还没有截图") : qsTr("还没有录像")
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property var keys: veyra.shortcuts || ({})
                    text: page.tab === "shots" ? qsTr("游戏中按 %1 截图，它们会出现在这里").arg(String(keys.screenshot || "F7"))
                                               : qsTr("游戏中按 %1 录像，按 %2 保存刚才的精彩回放").arg(String(keys.record || "F8")).arg(String(keys.replay || "F9"))
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                }
            }
        }

        GridView {
            id: grid
            objectName: "lucent-gallery-grid"
            visible: page.items.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            readonly property real columns: Math.max(2, Math.floor(width / 260))
            cellWidth: Math.floor(width / columns)
            cellHeight: Math.round(cellWidth * 9 / 16) + 52
            model: page.items
            focus: true
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: VScrollBar {}
            Keys.onReturnPressed: if (currentIndex >= 0 && page.lx) page.lx.openFile(page.items[currentIndex].path)
            Keys.onEnterPressed: if (currentIndex >= 0 && page.lx) page.lx.openFile(page.items[currentIndex].path)
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool chosen: GridView.isCurrentItem
                readonly property bool image: modelData.kind === "image" && !/\.(jxr|avif)$/i.test(modelData.name)
                width: grid.cellWidth
                height: grid.cellHeight
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name

                Rectangle {
                    id: frame
                    x: 8; y: 8
                    width: parent.width - 16
                    height: Math.round(width * 9 / 16)
                    radius: Theme.rCard
                    color: Theme.card2
                    border.width: cell.chosen && (grid.activeFocus || cellHover.hovered) ? 3 : 1
                    border.color: cell.chosen && (grid.activeFocus || cellHover.hovered) ? Theme.focusRing : Theme.stroke
                    clip: true
                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        visible: cell.image
                        source: cell.image ? cell.modelData.url : ""
                        asynchronous: true
                        cache: false
                        sourceSize.width: 480
                        fillMode: Image.PreserveAspectCrop
                    }
                    VIcon {
                        visible: !cell.image
                        anchors.centerIn: parent
                        name: cell.modelData.kind === "video" ? "film" : "image"
                        size: 34
                        color: Theme.t2
                    }
                    // Show in folder, and to the Recycle Bin, over the tile under the pointer.
                    Row {
                        visible: cellHover.hovered
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 8
                        spacing: 6
                        Repeater {
                            model: [{ id: "show", icon: "folder", tip: qsTr("在文件夹中显示") }, { id: "recycle", icon: "trash", tip: qsTr("移到回收站") }]
                            delegate: Rectangle {
                                id: action
                                required property var modelData
                                width: 32; height: 32; radius: 16
                                color: actionHover.hovered ? Qt.rgba(0, 0, 0, 0.85) : Qt.rgba(0, 0, 0, 0.6)
                                VIcon { anchors.centerIn: parent; name: action.modelData.icon; size: 15; color: "#FFFFFF" }
                                HoverHandler { id: actionHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler {
                                    onTapped: {
                                        if (!page.lx) return
                                        if (action.modelData.id === "show") page.lx.showInFolder(cell.modelData.path)
                                        else if (page.lx.recycleFile(cell.modelData.path)) page.reload()
                                    }
                                }
                                ToolTip.visible: actionHover.hovered
                                ToolTip.delay: 300
                                ToolTip.text: action.modelData.tip
                            }
                        }
                    }
                }
                Text {
                    x: 10
                    y: frame.y + frame.height + 6
                    width: parent.width - 20
                    text: cell.modelData.name
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    elide: Text.ElideMiddle
                }
                Text {
                    x: 10
                    y: frame.y + frame.height + 25
                    width: parent.width - 20
                    text: Qt.formatDateTime(new Date(cell.modelData.modified), Qt.locale().dateTimeFormat(Locale.ShortFormat)) + " · " + cell.modelData.size
                    color: Theme.t3
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
                HoverHandler { id: cellHover; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) grid.currentIndex = cell.index }
                TapHandler {
                    // (The tile's own buttons take their own presses.)
                    onTapped: eventPoint => {
                        const p = eventPoint.position
                        if (cellHover.hovered && p.y < frame.y + 48 && p.x > frame.x + frame.width - 84) return
                        grid.currentIndex = cell.index
                        if (page.lx) page.lx.openFile(cell.modelData.path)
                    }
                }
            }
        }
    }
}
