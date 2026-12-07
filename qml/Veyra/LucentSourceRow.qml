// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's PS5 design: the row of source tiles across the top of the home page, as a console's home shows its
// games. The selected tile is larger, with a white ring; its name and what it is stand under the row in large type.
// The pointer selects by hovering, a click opens; with the keyboard, Left and Right move along the row, Enter or
// Space opens. The page (HomePage.qml) gives the tiles and does what they open.
import QtQuick
import QtQuick.Controls

FocusScope {
    id: row
    objectName: "lucent-ps5-sources"
    // [{ id, glyph, title }]: id is the tile's colour (Theme.ps5TileColours) and what `activated` reports. The
    // words under a tile and whether it plays now are asked of the page by id (its ps5Sub(id) and ps5Live(id)),
    // so a live change of them never rebuilds the tiles under the pointer.
    // A tile may also have `image` (a game's own icon, a file URL), `initials` and `colours` (a game without an
    // icon) and `editable` (a game: its options button, and the Menu key, ask for optionsRequested).
    property var tiles: []
    property var provider: null
    signal optionsRequested(string id)
    function subOf(id) { return provider && typeof provider.ps5Sub === "function" ? provider.ps5Sub(id) : "" }
    function liveOf(id) { return provider && typeof provider.ps5Live === "function" ? provider.ps5Live(id) : false }
    property int selected: 0
    signal activated(string id)

    readonly property real tileSize: 104
    readonly property real tileSizeSelected: 128
    readonly property real gap: 14
    readonly property var current: tiles.length > 0 ? tiles[Math.max(0, Math.min(selected, tiles.length - 1))] : null
    implicitHeight: tileSizeSelected + 74
    activeFocusOnTab: true

    function move(step) {
        if (tiles.length === 0) return
        selected = Math.max(0, Math.min(tiles.length - 1, selected + step))
    }
    onTilesChanged: if (selected >= tiles.length) selected = Math.max(0, tiles.length - 1)
    // Left and Right belong to the row while it has the focus (Main.qml's own Left and Right seek a video).
    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Return
                || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) event.accepted = true
    }
    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)
    Keys.onReturnPressed: if (current) activated(current.id)
    Keys.onEnterPressed: if (current) activated(current.id)
    Keys.onSpacePressed: if (current) activated(current.id)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu && current && current.editable === true) { optionsRequested(current.id); event.accepted = true }
    }

    Flickable {
        id: strip
        x: 0; y: 0
        width: row.width
        height: row.tileSizeSelected + 8
        contentWidth: tileRow.width + 8
        contentHeight: height
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        clip: true
        // Keep the selected tile in view.
        function reveal(item) {
            if (!item) return
            const left = item.x - 4, right = item.x + item.width + 4
            if (left < contentX) contentX = Math.max(0, left)
            else if (right > contentX + width) contentX = Math.min(contentWidth - width, right - width)
        }
        Row {
            id: tileRow
            x: 4; y: 4
            spacing: row.gap
            Repeater {
                id: tileRepeater
                model: row.tiles
                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool chosen: index === row.selected
                    readonly property var colours: modelData.colours || Theme.ps5TileColours[modelData.id] || ["#2F6BFF", "#7B4DFF"]
                    readonly property bool hasImage: typeof modelData.image === "string" && modelData.image.length > 0
                    objectName: "lucent-ps5-tile-" + modelData.id
                    width: chosen ? row.tileSizeSelected : row.tileSize
                    height: width
                    Behavior on width { NumberAnimation { duration: Theme.d(260); easing.type: Easing.OutCubic } }
                    onChosenChanged: if (chosen) strip.reveal(tile)
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.title

                    // The white ring of the selected tile, a little outside it.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: Theme.rCard + 4
                        color: "transparent"
                        border.width: 3
                        border.color: Theme.focusRing
                        opacity: tile.chosen ? (row.activeFocus || tileHover.hovered ? 1 : 0.85) : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.d(180) } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rCard
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: tile.colours[0] }
                            GradientStop { position: 1.0; color: tile.colours[1] }
                        }
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, tile.chosen ? 0.35 : 0.12)
                        opacity: tile.chosen ? 1 : 0.82
                        Behavior on opacity { NumberAnimation { duration: Theme.d(180) } }
                        VIcon {
                            visible: !tile.hasImage && !tile.modelData.initials
                            anchors.centerIn: parent
                            name: tile.modelData.glyph
                            size: tile.chosen ? 46 : 36
                            strokeWidth: 1.5
                            color: "#FFFFFF"
                        }
                        // A game without its own icon: its initials.
                        Text {
                            visible: !tile.hasImage && !!tile.modelData.initials
                            anchors.centerIn: parent
                            text: tile.modelData.initials || ""
                            color: "#FFFFFF"
                            font.family: Theme.fontUi
                            font.pixelSize: tile.chosen ? 44 : 36
                            font.weight: Font.Bold
                        }
                        // A game's own icon (made square with the tile's rounded corners when it was chosen).
                        Image {
                            objectName: "lucent-ps5-tile-image"
                            visible: tile.hasImage
                            anchors.fill: parent
                            source: tile.hasImage ? tile.modelData.image : ""
                            sourceSize.width: 256
                            sourceSize.height: 256
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            fillMode: Image.PreserveAspectCrop
                        }
                        // A dot for a source that is playing now.
                        Rectangle {
                            visible: row.liveOf(tile.modelData.id) === true
                            x: parent.width - 18; y: 8
                            width: 10; height: 10; radius: 5
                            color: Theme.ok
                            border.width: 2; border.color: "#FFFFFF"
                        }
                    }
                    // A game's options (rename, icon, colour, its settings, delete), as a console's Options button.
                    Rectangle {
                        objectName: "lucent-ps5-tile-options"
                        visible: tile.modelData.editable === true && tile.chosen
                        x: parent.width - width - 6; y: 6
                        width: 30; height: 30; radius: 15
                        color: optionsHover.hovered ? Qt.rgba(0, 0, 0, 0.85) : Qt.rgba(0, 0, 0, 0.55)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.35)
                        Row {
                            anchors.centerIn: parent
                            spacing: 3
                            Repeater { model: 3; delegate: Rectangle { width: 4; height: 4; radius: 2; color: "#FFFFFF" } }
                        }
                        HoverHandler { id: optionsHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: row.optionsRequested(tile.modelData.id) }
                        ToolTip.visible: optionsHover.hovered
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("游戏选项")
                    }
                    HoverHandler {
                        id: tileHover
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: if (hovered) row.selected = tile.index
                    }
                    TapHandler {
                        onTapped: eventPoint => {
                            // (The options button takes its own presses.)
                            const p = eventPoint.position
                            if (tile.modelData.editable === true && tile.chosen && p.x > tile.width - 40 && p.y < 40) return
                            row.selected = tile.index; row.forceActiveFocus(); row.activated(tile.modelData.id)
                        }
                    }
                    ToolTip.visible: tileHover.hovered && !tile.chosen
                    ToolTip.delay: 600
                    ToolTip.text: modelData.title
                }
            }
        }
    }

    // The selected tile's name, large, and what it is.
    Column {
        x: 6
        y: strip.height + 10
        width: row.width - 12
        spacing: 4
        Text {
            objectName: "lucent-ps5-sources-title"
            width: parent.width
            text: row.current ? row.current.title : ""
            color: Theme.t1
            font.family: Theme.fontUi
            font.pixelSize: 24
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            objectName: "lucent-ps5-sources-sub"
            width: parent.width
            text: row.current ? row.subOf(row.current.id) : ""
            color: Theme.t2
            font.family: Theme.fontUi
            font.pixelSize: 14
            elide: Text.ElideRight
        }
    }
}
