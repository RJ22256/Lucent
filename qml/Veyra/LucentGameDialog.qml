// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's game tile editor (dialog key "lucent-game"): add a game, or change one, with its own icon. A game is one
// of PushFPS's game profiles (quick setup keeps its settings: game frame rate, frame generation, AI enhancement, HUD
// protection, crop); its tile's icon and colour are Lucent's (LucentGames.js, preference lucentGameTiles).
// A game is started from its game preset (the built-in ones or the user's own): adding one with a preset gives it
// the preset's game frame rate, target and HUD areas and starts it; without one it keeps the settings in use now.
// Changing one keeps its settings unless asked to take the current ones or given another preset.
import QtQuick
import QtQuick.Layouts
import "LucentGames.js" as Games

DialogLayer {
    id: editor
    objectName: "lucent-game-dialog"
    key: "lucent-game"
    glyph: "gamepad"
    // "" adds a game; a name changes that game.
    property string gameName: ""
    // HomePage's quick setup (PushQuickSetup.qml): games, saveGame, deleteGame, copyProfiles, writeProfiles.
    property var quick: null
    // The home page: its game presets (gamePresets, presetLabel) and startGame.
    property var home: null
    readonly property var lx: typeof lucent !== "undefined" ? lucent : null
    readonly property bool adding: gameName.length === 0
    title: adding ? qsTr("添加游戏") : qsTr("编辑游戏")
    sub: adding ? qsTr("选一个游戏预设（或者用现在的设置），起个名字，配上图标。之后在首页按下它，就从这些设置开始")
                : qsTr("名称、预设、图标和颜色随时可改；玩的时候做的更改会跟着这款游戏保存")
    dialogWidth: 560
    actions: adding ? [{ label: qsTr("取消") }, { label: qsTr("保存"), primary: true, icon: "check" }]
                    : [{ label: qsTr("删除"), icon: "trash" }, { label: qsTr("取消") }, { label: qsTr("保存"), primary: true, icon: "check" }]

    // What the dialog will save.
    property string pendingIcon: ""
    property int pendingColour: -1
    property bool takeSettings: false
    property string problem: ""
    property string pendingPreset: ""
    // The name the preset filled in, so choosing another preset may change it (a typed name is never replaced).
    property string autoName: ""
    readonly property var presets: home ? home.gamePresets : []
    function presetText(key) {
        const p = Games.findPreset(editor.presets, key)
        return p && home ? home.presetLabel(p) : qsTr("不用预设：用现在的设置")
    }
    function pickPreset(key) {
        editor.pendingPreset = key
        const suggested = Games.suggestedName(Games.findPreset(editor.presets, key))
        if (editor.adding && (editor.typedName.length === 0 || editor.typedName === editor.autoName) && suggested.length > 0) {
            nameField.text = suggested
            editor.autoName = suggested
        }
        editor.problem = ""
    }
    readonly property var tiles: Games.parse(String(veyra.preferences.lucentGameTiles || ""))
    readonly property var games: quick ? quick.games : []
    readonly property string typedName: nameField.text.trim()
    readonly property var previewColours: pendingColour >= 0 ? Games.kColours[pendingColour] : Games.colours(editor.tiles, typedName.length > 0 ? typedName : "?")

    // Each time it opens: the game as it is now.
    onShownChanged: if (shown) {
        nameField.text = gameName
        pendingIcon = adding ? "" : (tiles.icons[gameName] || "")
        pendingColour = adding || tiles.colours[gameName] === undefined ? -1 : tiles.colours[gameName]
        takeSettings = false
        problem = ""
        pendingPreset = adding ? "" : (tiles.presets[gameName] || "")
        autoName = ""
    }
    // A picture chosen and not saved is not kept.
    function dropUnsavedIcon() {
        const saved = adding ? "" : (tiles.icons[gameName] || "")
        if (pendingIcon.length > 0 && pendingIcon !== saved && lx) lx.removeGameIcon(pendingIcon)
    }
    function problemText(code) {
        switch (code) {
        case "empty": return qsTr("请输入游戏名称")
        case "long": return qsTr("名称最多 40 个字符")
        case "taken": return qsTr("已经有同名的游戏")
        case "full": return qsTr("最多 50 款游戏")
        case "failed": return qsTr("没能保存，请再试一次")
        default: return ""
        }
    }

    function save() {
        if (!quick) return
        const name = typedName
        const code = Games.nameProblem(quick.games, name, gameName)
        if (code.length > 0) { problem = problemText(code); return }
        let t = Games.parse(String(veyra.preferences.lucentGameTiles || ""))
        if (adding) {
            if (quick.games.length >= quick.maxGames) { problem = problemText("full"); return }
            if (!quick.saveGame(name)) { problem = problemText("failed"); return }
        } else {
            if (name !== gameName) {
                const p = quick.copyProfiles()
                const g = Array.isArray(p.games) ? p.games.find(x => x && x.name === gameName) : null
                if (g) {
                    g.name = name
                    p.games.sort((a, b) => a.name.localeCompare(b.name))
                    if (p.game === gameName) p.game = name
                    if (!quick.writeProfiles(p)) { problem = problemText("failed"); return }
                }
                t = Games.renamed(t, gameName, name)
            }
            if (takeSettings && !quick.saveGame(name)) { problem = problemText("failed"); return }
        }
        // A new preset (or a new game with one): the preset's frame rate, target and console go into its profile.
        const presetChanged = pendingPreset !== (t.presets[name] || "")
        if (pendingPreset.length > 0 && (adding || presetChanged) && !editor.presetIntoProfile(name, pendingPreset)) {
            problem = problemText("failed"); return
        }
        const oldIcon = t.icons[name] || ""
        if (oldIcon !== pendingIcon && oldIcon.length > 0 && lx) lx.removeGameIcon(oldIcon)
        t = Games.withIcon(t, name, pendingIcon)
        t = Games.withColour(t, name, pendingColour)
        t = Games.withPreset(t, name, pendingPreset)
        t = Games.pruned(t, quick.games)
        veyra.setPreference("lucentGameTiles", Games.serialise(t))
        veyra.logUi("game-tiles", (adding ? "added" : "changed") + " icon=" + (pendingIcon.length > 0) + " preset=" + (pendingPreset || "none")
                    + " settings=" + (adding || takeSettings))
        dialogHost.close()
        // The game in use (a new one is) starts on its preset now, so what plays is what its tile says.
        if (pendingPreset.length > 0 && (adding || presetChanged) && quick.activeGame === name && home) home.startGame(name, false)
    }
    function presetIntoProfile(name, key) {
        const preset = Games.findPreset(editor.presets, key)
        if (!preset) return true
        const p = quick.copyProfiles()
        const g = Array.isArray(p.games) ? p.games.find(x => x && x.name === name) : null
        if (!g) return false
        Object.assign(g, Games.profileFromPreset(preset, veyra.displayRefreshHz > 0 ? veyra.displayRefreshHz : 60))
        return quick.writeProfiles(p)
    }
    function remove() {
        if (!quick || adding) return
        quick.deleteGame(gameName)
        const t = Games.parse(String(veyra.preferences.lucentGameTiles || ""))
        if (t.icons[gameName] && lx) lx.removeGameIcon(t.icons[gameName])
        if (pendingIcon.length > 0 && pendingIcon !== t.icons[gameName] && lx) lx.removeGameIcon(pendingIcon)
        veyra.setPreference("lucentGameTiles", Games.serialise(Games.removed(t, gameName)))
        veyra.logUi("game-tiles", "deleted")
        dialogHost.close()
    }
    onActionTriggered: label => {
        if (label === qsTr("保存")) editor.save()
        else if (label === qsTr("删除")) editor.remove()
        else { editor.dropUnsavedIcon(); dialogHost.close() }
    }

    // The tile as it will look on the home page.
    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: 10
        spacing: 16
        Rectangle {
            objectName: "lucent-game-preview"
            implicitWidth: 112; implicitHeight: 112
            radius: 14
            gradient: Gradient {
                GradientStop { position: 0.0; color: editor.previewColours[0] }
                GradientStop { position: 1.0; color: editor.previewColours[1] }
            }
            Text {
                visible: editor.pendingIcon.length === 0
                anchors.centerIn: parent
                text: Games.initials(editor.typedName)
                color: "#FFFFFF"
                font.family: Theme.fontUi
                font.pixelSize: 38
                font.weight: Font.Bold
            }
            Image {
                visible: editor.pendingIcon.length > 0
                anchors.fill: parent
                source: editor.pendingIcon
                sourceSize.width: 224; sourceSize.height: 224
                fillMode: Image.PreserveAspectCrop
                smooth: true; mipmap: true
            }
            // The selected tile's white ring, over the picture too.
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: 3
                border.color: Theme.focusRing
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                Layout.fillWidth: true
                text: editor.typedName.length > 0 ? editor.typedName : qsTr("游戏名称")
                color: editor.typedName.length > 0 ? Theme.t1 : Theme.t3
                font.family: Theme.fontUi
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: qsTr("你的图片会被裁成正方形，保存在 Lucent 的设置文件夹里；原图不会被改动")
                color: Theme.t3
                font.family: Theme.fontUi
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
    }

    DialogGroup {
        VRow {
            objectName: "lucent-game-preset-row"
            label: qsTr("游戏预设")
            hint: qsTr("按下图块时从这个预设开始：游戏帧率、补帧目标和 HUD 保护区域。玩的时候做的更改会跟着这款游戏保存")
            hintBelow: true
            VSelect {
                objectName: "lucent-game-preset"
                implicitWidth: 280
                options: [{ id: "", label: qsTr("不用预设：用现在的设置") }].concat(editor.presets.map(p => ({ id: Games.presetKey(p), label: editor.home.presetLabel(p) })))
                value: editor.presetText(editor.pendingPreset)
                onPicked: id => editor.pickPreset(id)
            }
        }
        VRow {
            label: qsTr("名称")
            DialogTextField {
                id: nameField
                objectName: "lucent-game-name"
                implicitWidth: 240
                placeholder: qsTr("游戏名称")
                onTyped: editor.problem = ""
            }
        }
        VRow {
            label: qsTr("图标")
            hint: qsTr("PNG 或 JPEG，例如游戏的封面或你自己的截图")
            hintBelow: true
            VButton {
                objectName: "lucent-game-pick-icon"
                enabled: editor.lx !== null
                text: editor.pendingIcon.length > 0 ? qsTr("换一张图片") : qsTr("选择图片")
                iconName: "image"
                onClicked: {
                    const url = editor.lx.importGameIcon(qsTr("选择游戏图标"))
                    if (url.length === 0) return
                    editor.dropUnsavedIcon()
                    editor.pendingIcon = url
                }
            }
        }
        VRow {
            objectName: "lucent-game-remove-icon-row"
            visible: editor.pendingIcon.length > 0
            label: qsTr("不用图片")
            hint: qsTr("图块改回显示名称的首字母和颜色")
            VButton {
                objectName: "lucent-game-remove-icon"
                text: qsTr("移除图片")
                iconName: "x"
                onClicked: { editor.dropUnsavedIcon(); editor.pendingIcon = "" }
            }
        }
        VRow {
            objectName: "lucent-game-colour-row"
            visible: editor.pendingIcon.length === 0
            label: qsTr("颜色")
            Row {
                objectName: "lucent-game-colours"
                spacing: 6
                Repeater {
                    model: Games.kColours.length
                    delegate: Rectangle {
                        id: swatch
                        required property int index
                        readonly property bool on: editor.pendingColour === index
                                                   || (editor.pendingColour < 0 && Games.colourIndex(editor.tiles, editor.typedName.length > 0 ? editor.typedName : "?") === index)
                        objectName: "lucent-game-colour-" + index
                        width: 26; height: 26; radius: 13
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Games.kColours[swatch.index][0] }
                            GradientStop { position: 1.0; color: Games.kColours[swatch.index][1] }
                        }
                        border.width: on ? 3 : 0
                        border.color: Theme.focusRing
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: editor.pendingColour = swatch.index }
                    }
                }
            }
        }
        VRow {
            objectName: "lucent-game-settings-row"
            visible: !editor.adding
            label: qsTr("用现在的设置更新")
            hint: qsTr("把这款游戏的设置换成你现在使用的设置")
            hintBelow: true
            VSwitch {
                objectName: "lucent-game-take-settings"
                checked: editor.takeSettings
                onToggled: on => editor.takeSettings = on
            }
        }
    }

    Text {
        objectName: "lucent-game-problem"
        visible: editor.problem.length > 0
        Layout.fillWidth: true
        Layout.topMargin: 6
        text: editor.problem
        color: Theme.err
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBody
        wrapMode: Text.WordWrap
    }
}
