// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's PS5 design: its theme flags, the top bar, the row of source tiles, the home page laid out under the row,
// the game tiles and their editor, the gallery's empty state, the Control Center's cards and the moving backdrop. (The main window itself is in no
// test, as tst_push_design.qml says; its parts are.)
import QtQuick
import QtTest
import Veyra
import VeyraTest 1.0

Item {
    id: fixture
    width: 1600; height: 900

    LucentTopBar { id: top; x: 0; y: 0; width: 1400; height: 63; visible: false }
    LucentSourceRow {
        id: row; x: 0; y: 80; width: 1000; visible: false
        readonly property var defaultTiles: [{ id: "capture", glyph: "video", title: "Capture card" },
                                             { id: "ps5", glyph: "gamepad", title: "PS5" }, { id: "gallery", glyph: "image", title: "Gallery" }]
        tiles: defaultTiles
        provider: QtObject {
            function ps5Sub(id) { return "sub of " + id }
            function ps5Live(id) { return id === "capture" }
        }
    }
    HomePage { id: home; parent: fixture; width: 1392; height: 820; visible: false; enabled: true }
    LucentGallery { id: gallery; parent: fixture; width: 1200; height: 700; visible: false; enabled: true }
    LucentWaves { id: waves; width: 1280; height: 720; visible: false }
    QtObject {
        id: shellStub
        property int fg: 0
        property int enhance: 0
        property int latency: 0
        property string page: ""
        function keyToggleFg() { fg++ }
        function keyToggleEnhance() { enhance++ }
        function keyToggleLatency() { latency++ }
        function toggleFullscreen() {}
        function goPage(p) { page = p }
        function restartLucent() {}
    }
    LucentControlCenter { id: cc; owner: fixture.Window.window; shell: shellStub; shown: false }
    // The game editor works on a quick setup of its own here (HomePage's in the app), in a stand-in dialog host.
    PushQuickSetup { id: quick; width: 560; x: 1700; visible: false; keepsProfiles: false }
    Item { id: host; anchors.fill: parent; z: 10; property string dialog: ""; property real motionScale: 1; function close() { dialog = "" } }
    LucentGameDialog { id: gameEditor; dialogHost: host; quick: quick; home: home }
    SignalSpy { id: optionAsks; target: row; signalName: "optionsRequested" }
    SignalSpy { id: gameAsks; target: home; signalName: "requestGameDialog" }

    SignalSpy { id: pages; target: top; signalName: "requestPage" }
    SignalSpy { id: centres; target: top; signalName: "requestControlCenter" }
    SignalSpy { id: closes; target: top; signalName: "requestClose" }
    SignalSpy { id: opened; target: row; signalName: "activated" }

    TestCase {
        name: "LucentPs5"
        when: windowShown
        property var savedPreferences: ({})
        function init() {
            savedPreferences = veyra.preferences
            veyra.preferences = ({})
            Theme.design = "ps5"; Theme.mode = "default"; Theme.accentName = "blue"
            for (const spy of [pages, centres, closes, opened, optionAsks, gameAsks]) spy.clear()
            host.dialog = ""
            row.selected = 0
        }
        function cleanup() {
            host.dialog = ""
            row.tiles = row.defaultTiles
            top.visible = false; row.visible = false; home.visible = false; gallery.visible = false; waves.visible = false
            Theme.design = "legacy"; Theme.mode = "default"; Theme.reduced = false
            veyra.preferences = savedPreferences
        }
        function control(parent, name) { const c = findChild(parent, name); verify(c !== null, name); return c }
        function drawn(item) { return item !== null && item.visible && item.width > 0 && item.height > 0 }

        function test_the_ps5_design_is_the_new_design_with_its_own_shell() {
            verify(Theme.ps5 && Theme.modern, "PS5 is a kind of the new design: every new-design component draws as it does there")
            compare(Theme.shellHeader, 64)
            compare(Theme.rCard, 16)
            compare(Theme.backdropImage, "ps5-backdrop.png")
            compare(String(Theme.focusRing), "#ffffff")
            verify(Theme.ps5TileColours["capture"].length === 2, "every tile has its colour pair")
            Theme.design = "new"
            verify(!Theme.ps5 && Theme.modern)
            compare(Theme.shellHeader, 46, "PushFPS's new design keeps its title bar")
            compare(Theme.rCard, 12)
            if (["ja", "ko", "zh-TW", "ar"].indexOf(Qt.uiLanguage) < 0)
                compare(Theme.fontUi, "Noto Sans", "the interface font is Noto Sans (Japanese, Korean, Traditional Chinese and Arabic keep Windows' own)")
        }

        function test_the_top_bar_names_every_page_and_opens_the_control_center() {
            top.visible = true
            top.currentPage = "home"
            for (const id of ["home", "gallery", "pro", "live", "watch", "exp", "min", "set"])
                tryVerify(function() { return drawn(control(top, "lucent-ps5-tab-" + id)) }, 3000, id)
            verify(findChild(top, "lucent-ps5-tab-native") === null, "Native's page only when it is installed")
            mouseClick(control(top, "lucent-ps5-tab-gallery"))
            compare(pages.count, 1)
            compare(pages.signalArguments[0][0], "gallery")
            mouseClick(control(top, "lucent-ps5-control-center"))
            compare(centres.count, 1)
            mouseClick(control(top, "lucent-ps5-window-close"))
            compare(closes.count, 1)
            tryVerify(function() { return control(top, "lucent-ps5-clock").text.length > 0 }, 3000, "the clock shows the time")
            top.nativeShown = true
            tryVerify(function() { return findChild(top, "lucent-ps5-tab-native") !== null })
            top.nativeShown = false
            // A narrow window: the pages as icons, still every one.
            top.width = 900
            verify(top.compact)
            tryVerify(function() { return drawn(control(top, "lucent-ps5-tab-set")) && control(top, "lucent-ps5-tab-set").width <= 44 })
            top.width = 1400
        }

        function test_the_source_row_selects_and_opens_like_a_console() {
            row.visible = true
            const capture = control(row, "lucent-ps5-tile-capture"), ps5 = control(row, "lucent-ps5-tile-ps5")
            tryVerify(function() { return drawn(capture) && drawn(ps5) })
            verify(capture.width > ps5.width, "the selected tile is the larger one")
            compare(control(row, "lucent-ps5-sources-title").text, "Capture card")
            compare(control(row, "lucent-ps5-sources-sub").text, "sub of capture")
            row.forceActiveFocus()
            keyClick(Qt.Key_Right)
            compare(row.selected, 1)
            tryVerify(function() { return ps5.width > capture.width })
            compare(control(row, "lucent-ps5-sources-title").text, "PS5")
            keyClick(Qt.Key_Return)
            compare(opened.count, 1)
            compare(opened.signalArguments[0][0], "ps5")
            keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); keyClick(Qt.Key_Right)
            compare(row.selected, 2, "the row ends at its last tile")
            keyClick(Qt.Key_Left); keyClick(Qt.Key_Left); keyClick(Qt.Key_Left)
            compare(row.selected, 0)
            mouseClick(control(row, "lucent-ps5-tile-gallery"))
            compare(opened.signalArguments[opened.count - 1][0], "gallery", "a click opens at once")
        }

        function test_the_home_page_stands_under_the_row_of_tiles() {
            home.visible = true
            verify(home.ps5Layout)
            const sources = control(home, "lucent-ps5-sources")
            tryVerify(function() { return drawn(sources) })
            verify(!drawn(control(home, "home-desk-sources")), "the left pane gives way to the row")
            const preview = control(home, "home-desk-preview")
            verify(preview.y >= sources.y + sources.implicitHeight, "the picture stands under the tiles")
            compare(home.videoViewport.y, preview.y + 1, "and the native picture window follows it")
            compare(home.videoViewport.x, home.paneMargin + 1, "from the left edge: no left pane")
            verify(home.ps5Tiles.length >= 3 && home.ps5Tiles[0].id === "addgame" && home.ps5Tiles[1].id === "capture"
                   && home.ps5Tiles[home.ps5Tiles.length - 1].id === "gallery", "no games yet: the tile that adds one, then the capture card")
            // PushFPS's new design is as it was.
            Theme.design = "new"
            verify(!home.ps5Layout)
            compare(home.videoViewport.y, home.paneMargin + 1)
            tryVerify(function() { return drawn(control(home, "home-desk-sources")) })
        }

        // A game's tile: its own picture, or its initials in its colour pair; its options button only on it.
        function test_a_game_tile_shows_its_icon_or_its_initials() {
            const icon = "logo.png"   // (relative: the tile row's Image finds it beside LucentSourceRow.qml)
            row.tiles = [{ id: "capture", glyph: "video", title: "Capture card" },
                         { id: "game:Elden Ring", glyph: "gamepad", title: "Elden Ring", image: "", initials: "ER",
                           colours: ["#C92A2A", "#FF6B6B"], editable: true },
                         { id: "game:GT7", glyph: "gamepad", title: "GT7", image: icon, initials: "GT", editable: true },
                         { id: "addgame", glyph: "plus", title: "Add game" }]
            row.visible = true
            const er = control(row, "lucent-ps5-tile-game:Elden Ring"), gt = control(row, "lucent-ps5-tile-game:GT7")
            tryVerify(function() { return drawn(er) && drawn(gt) })
            const erImage = findChild(er, "lucent-ps5-tile-image"), gtImage = findChild(gt, "lucent-ps5-tile-image")
            verify(!erImage.visible, "no picture: the initials")
            verify(gtImage.visible, "a picture: the picture")
            tryVerify(function() { return gtImage.status === Image.Ready }, 3000, "the icon loads from its file")
            verify(!findChild(er, "lucent-ps5-tile-options").visible, "the options button only on the selected game")
            verify(!findChild(control(row, "lucent-ps5-tile-capture"), "lucent-ps5-tile-options").visible, "and never on a source")
            row.forceActiveFocus()
            keyClick(Qt.Key_Right)
            compare(row.selected, 1)
            const options = findChild(er, "lucent-ps5-tile-options")
            tryVerify(function() { return drawn(options) })
            mouseClick(options)
            compare(optionAsks.count, 1)
            compare(optionAsks.signalArguments[0][0], "game:Elden Ring")
            compare(opened.count, 0, "the options button does not also open the game")
            mouseMove(fixture, 1560, 880)   // (away from the row: a tile under a still pointer would take the selection)
            row.forceActiveFocus()
            keyClick(Qt.Key_Menu)
            compare(optionAsks.count, 2, "the Menu key asks for the options too")
            keyClick(Qt.Key_Right); keyClick(Qt.Key_Right)
            keyClick(Qt.Key_Menu)
            compare(optionAsks.count, 2, "not for the add-game tile")
            keyClick(Qt.Key_Return)
            compare(opened.signalArguments[opened.count - 1][0], "addgame")
        }

        function test_the_home_page_has_a_tile_for_each_game() {
            const icon = "file:///C:/Users/me/AppData/Local/Lucent/game-icons/0123456789abcdef.png"
            home.quickSetupItem.keepsProfiles = false
            veyra.preferences = ({
                pushProfiles: JSON.stringify({ v: 1, games: [
                    { name: "Elden Ring", console: "ps5", fps: 60, target: "120", enhance: true },
                    { name: "Gran Turismo 7", console: "ps5", fps: 60, target: "monitor" }] }),
                lucentGameTiles: JSON.stringify({ v: 1, icons: { "Gran Turismo 7": icon,
                                                               "Not a game": "file:///C:/x.png", "Bad": "https://example.com/x.png" },
                                                  colours: { "Elden Ring": 3 }, presets: { "Elden Ring": "open-world-bl" } })
            })
            home.visible = true
            const ids = home.ps5Tiles.map(t => t.id)
            const er = ids.indexOf("game:Elden Ring"), gt = ids.indexOf("game:Gran Turismo 7"), add = ids.indexOf("addgame")
            verify(er === 0 && gt === 1 && add === 2 && ids[3] === "capture",
                   "as a console's home: the games first, the tile that adds one, then the capture card: " + ids.join(","))
            compare(ids[ids.length - 1], "gallery")
            const erTile = home.ps5Tiles[er], gtTile = home.ps5Tiles[gt]
            compare(erTile.image, "")
            compare(erTile.initials, "ER")
            compare(erTile.colours[0], "#C92A2A", "the colour chosen for it")
            compare(gtTile.image, icon)
            verify(home.gameTiles.icons["Bad"] === undefined, "only pictures on this PC")
            compare(gtTile.initials, "GT")
            verify(erTile.editable && gtTile.editable && home.ps5Tiles[add].editable !== true)
            compare(home.ps5Sub("game:Elden Ring"), "开放世界 · 小地图在左下 · 60 FPS 游戏 · 补帧到 120 FPS · AI 画面增强", "a game names its preset")
            compare(home.ps5Sub("game:Gran Turismo 7"), "60 FPS 游戏 · 补帧到显示器刷新率")
            home.ps5Open("addgame")
            compare(gameAsks.count, 1)
            compare(gameAsks.signalArguments[0][0], "", "the add-game tile asks for an empty editor")
            const sources = control(home, "lucent-ps5-sources")
            sources.optionsRequested("game:Elden Ring")
            compare(gameAsks.count, 2)
            compare(gameAsks.signalArguments[1][0], "Elden Ring")
            verify(!home.selectActiveGame(), "no game in use")
            compare(sources.selected, ids.indexOf("capture"), "the row starts on the capture card")
            // Choosing a game applies it.
            home.ps5Open("game:Gran Turismo 7")
            compare(JSON.parse(veyra.preferences.pushProfiles).game, "Gran Turismo 7")
            compare(home.ps5Sub("game:Gran Turismo 7"), "正在使用 · 60 FPS 游戏 · 补帧到显示器刷新率")
            // A console's home starts on the game being played.
            verify(home.selectActiveGame())
            compare(sources.selected, gt)
            compare(control(sources, "lucent-ps5-sources-title").text, "Gran Turismo 7")
            // A game with a preset starts on the preset's HUD areas; areas changed while playing it are kept with it.
            veyra.pushSetExclusionRegions([], 6)
            home.ps5Open("game:Elden Ring")
            compare(veyra.exclusionState.regions.length, 1, "the preset's minimap area")
            verify(Math.abs(veyra.exclusionState.regions[0].left - 0.012) < 0.001)
            const moved = [{ left: 0.02, top: 0.70, right: 0.25, bottom: 0.97, ellipse: true }, { left: 0.8, top: 0.02, right: 0.98, bottom: 0.1, ellipse: false }]
            veyra.pushSetExclusionRegions(moved, 8)
            tryVerify(function() { return home.gameTiles.hud["Elden Ring"] !== undefined }, 4000, "the moved areas are kept with the game")
            compare(home.gameTiles.hud["Elden Ring"].regions.length, 2)
            home.ps5Open("game:Gran Turismo 7")
            compare(veyra.exclusionState.regions.length, 2, "a game without a preset leaves the areas as they are")
            veyra.pushSetExclusionRegions([], 6)
            home.ps5Open("game:Elden Ring")
            compare(veyra.exclusionState.regions.length, 2, "the game comes back with the areas it was left with")
            compare(veyra.exclusionState.feather, 8)
            wait(1800)
            verify(home.gameTiles.hud["Gran Turismo 7"] === undefined, "starting a game is not a change to keep")
            home.quickSetupItem.keepsProfiles = true
        }

        function test_the_game_editor_adds_renames_and_deletes_a_game() {
            home.quickSetupItem.keepsProfiles = false
            gameEditor.gameName = ""
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown && gameEditor.visible })
            verify(gameEditor.adding)
            tryVerify(function() { return drawn(control(gameEditor, "lucent-game-name")) })
            verify(!control(gameEditor, "lucent-game-pick-icon").enabled, "no Lucent object in the tests: no picture to pick")
            verify(!control(gameEditor, "lucent-game-settings-row").visible, "a new game takes the settings in use")
            const name = control(gameEditor, "lucent-game-name")
            gameEditor.save()
            compare(control(gameEditor, "lucent-game-problem").text, "请输入游戏名称")
            name.text = "x".repeat(41)
            gameEditor.save()
            compare(gameEditor.problem, "名称最多 40 个字符")
            name.text = "  Astro Bot  "
            gameEditor.pendingColour = 5
            gameEditor.save()
            compare(host.dialog, "", "saved: the editor closes")
            let p = JSON.parse(veyra.preferences.pushProfiles)
            compare(p.games.length, 1)
            compare(p.games[0].name, "Astro Bot", "the name without its spaces")
            compare(p.game, "Astro Bot", "and it is the game in use")
            let t = JSON.parse(veyra.preferences.lucentGameTiles)
            compare(t.colours["Astro Bot"], 5)
            // The same name again.
            gameEditor.gameName = ""
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown })
            compare(name.text, "", "each opening starts from the game as it is")
            name.text = "Astro Bot"
            gameEditor.save()
            compare(gameEditor.problem, "已经有同名的游戏")
            host.dialog = ""
            // Renamed: the colour goes with it; the settings stay unless asked.
            gameEditor.gameName = "Astro Bot"
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown && gameEditor.visible })
            verify(!gameEditor.adding)
            compare(name.text, "Astro Bot")
            compare(gameEditor.pendingColour, 5)
            tryVerify(function() { return control(gameEditor, "lucent-game-settings-row").visible }, 3000, "a game being changed can take the current settings")
            name.text = "Astro Bot 2"
            gameEditor.save()
            compare(host.dialog, "")
            p = JSON.parse(veyra.preferences.pushProfiles)
            compare(p.games.map(g => g.name).join(","), "Astro Bot 2")
            compare(p.game, "Astro Bot 2")
            t = JSON.parse(veyra.preferences.lucentGameTiles)
            compare(t.colours["Astro Bot 2"], 5)
            verify(t.colours["Astro Bot"] === undefined)
            // Deleted: the profile and its colour.
            gameEditor.gameName = "Astro Bot 2"
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown })
            gameEditor.actionTriggered("删除")
            compare(host.dialog, "")
            compare(JSON.parse(veyra.preferences.pushProfiles).games.length, 0)
            compare(JSON.stringify(JSON.parse(veyra.preferences.lucentGameTiles).colours), "{}")
            home.quickSetupItem.keepsProfiles = true
        }

        // Adding a game from its preset: the name comes from the preset, its settings and HUD areas start from it.
        function test_a_game_added_from_its_preset_starts_on_it() {
            home.quickSetupItem.keepsProfiles = false
            veyra.pushSetExclusionRegions([], 6)
            gameEditor.gameName = ""
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown && gameEditor.visible })
            const select = control(gameEditor, "lucent-game-preset")
            tryVerify(function() { return drawn(select) })
            compare(select.value, "不用预设：用现在的设置", "no preset unless one is chosen")
            verify(select.options.some(o => o.id === "gta6"), "the built-in presets are offered")
            verify(select.options.some(o => o.id === "racing"))
            const name = control(gameEditor, "lucent-game-name")
            select.picked("gta6")
            compare(name.text, "GTA VI", "a game's preset names the game")
            select.picked("racing")
            compare(name.text, "GTA VI", "a kind of game does not change the name")
            select.picked("gta6")
            gameEditor.save()
            compare(host.dialog, "")
            const p = JSON.parse(veyra.preferences.pushProfiles)
            const g = p.games.find(x => x.name === "GTA VI")
            compare(g.fps, 30, "the preset's game frame rate")
            compare(g.target, "120", "its target for this screen (240 Hz: 120 FPS)")
            compare(g.adaptive, true, "and its adaptive multiplier")
            compare(JSON.parse(veyra.preferences.lucentGameTiles).presets["GTA VI"], "gta6")
            compare(veyra.exclusionState.regions.length, 3, "and it starts at once with the preset's three HUD areas")
            compare(home.ps5Tiles[0].id, "game:GTA VI", "its tile leads the row")
            verify(home.ps5Sub("game:GTA VI").indexOf("GTA VI") >= 0, "and names its preset")
            // Another preset for it: its areas start from that one.
            gameEditor.gameName = "GTA VI"
            host.dialog = "lucent-game"
            tryVerify(function() { return gameEditor.shown })
            compare(gameEditor.pendingPreset, "gta6")
            control(gameEditor, "lucent-game-preset").picked("racing")
            compare(name.text, "GTA VI", "a name is never replaced once the game has one")
            gameEditor.save()
            compare(JSON.parse(veyra.preferences.lucentGameTiles).presets["GTA VI"], "racing")
            compare(veyra.exclusionState.regions.length, 1, "the racing preset's one area")
            home.quickSetupItem.keepsProfiles = true
        }

        function test_the_gallery_says_how_to_fill_it() {
            gallery.visible = true
            const empty = control(gallery, "lucent-gallery-empty")
            tryVerify(function() { return drawn(empty) }, 3000, "no listing in the tests: the empty state")
            verify(!control(gallery, "lucent-gallery-grid").visible)
            const tab = control(gallery, "lucent-gallery-tab")
            tab.picked("videos")
            compare(gallery.tab, "videos")
            tab.picked("shots")
        }

        function test_the_control_center_cards_do_what_their_keys_do() {
            const ids = cc.shownEntries.map(e => e.id)
            verify(ids.indexOf("reshade") < 0, "no ReShade card without Lucent's own object (the tests have none)")
            for (const id of ["fg", "nr", "latency", "record", "shot", "full", "gallery", "set"]) verify(ids.indexOf(id) >= 0, id)
            cc.act("fg"); compare(shellStub.fg, 1)
            cc.act("nr"); compare(shellStub.enhance, 1)
            cc.act("latency"); compare(shellStub.latency, 1)
            cc.act("gallery"); compare(shellStub.page, "gallery")
        }

        function test_the_backdrop_moves_only_when_it_may() {
            waves.visible = true
            verify(waves.wanted)
            tryVerify(function() { return waves.moving }, 3000)
            const start = waves.phase
            tryVerify(function() { return waves.phase > start + 0.05 }, 3000, "the ribbons drift")
            Theme.reduced = true
            verify(!waves.moving, "reduced motion stops them")
            Theme.reduced = false
            veyra.preferences = ({ lucentDynamicBackdrop: false })
            verify(!waves.moving, "Settings → 动态背景 off stops them")
            veyra.preferences = ({})
            Theme.mode = "light"
            verify(!waves.wanted, "only on the PS5 design's own dark backdrop")
            Theme.mode = "default"
            Theme.design = "new"
            verify(!waves.wanted, "PushFPS's new design stays flat")
        }
    }
}
