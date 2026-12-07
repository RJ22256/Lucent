// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's PS5 design: its theme flags, the top bar, the row of source tiles, the home page laid out under the row,
// the gallery's empty state, the Control Center's cards and the moving backdrop. (The main window itself is in no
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
        tiles: [{ id: "capture", glyph: "video", title: "Capture card" }, { id: "ps5", glyph: "gamepad", title: "PS5" },
                { id: "gallery", glyph: "image", title: "Gallery" }]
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
            for (const spy of [pages, centres, closes, opened]) spy.clear()
            row.selected = 0
        }
        function cleanup() {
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
            verify(home.ps5Tiles.length >= 3 && home.ps5Tiles[0].id === "capture" && home.ps5Tiles[home.ps5Tiles.length - 1].id === "gallery")
            // PushFPS's new design is as it was.
            Theme.design = "new"
            verify(!home.ps5Layout)
            compare(home.videoViewport.y, home.paneMargin + 1)
            tryVerify(function() { return drawn(control(home, "home-desk-sources")) })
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
