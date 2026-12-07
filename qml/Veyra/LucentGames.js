// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's game tiles: a tile on the home page for each of PushFPS's game profiles (PushQuickSetup.qml keeps
// the settings: game frame rate, frame generation, AI enhancement, HUD protection, crop; preference pushProfiles).
// What Lucent adds is kept apart in the preference lucentGameTiles, so the profiles stay as they are:
//   { "v": 1, "icons": { "<game name>": "file:///.../game-icons/<id>.png" }, "colours": { "<game name>": 0..7 },
//     "presets": { "<game name>": "<preset key>" }, "hud": { "<game name>": { "feather": n, "regions": [...] } } }
// An icon is the user's own picture, copied in when it is chosen (LucentBridge::importGameIcon), square with
// rounded corners. A game without one is drawn in a colour pair with its initials.
// A game started from a game preset (PushGamePresets.js: the built-in ones by id, the user's own as "mine:<name>")
// begins with that preset's frame rate, target and HUD areas; what is changed while it is played is kept with it:
// its profile follows the settings (PushQuickSetup.qml), and `hud` holds HUD areas changed from the preset's.
// Pure: no Qt, tested by tests/js/lucent_games_test.js with Node.
.pragma library

var kColours = [
    ["#3B5BDB", "#7048E8"], ["#0B7285", "#15AABF"], ["#2B8A3E", "#51CF66"], ["#C92A2A", "#FF6B6B"],
    ["#D9480F", "#FFA94D"], ["#862E9C", "#DA77F2"], ["#364FC7", "#4DABF7"], ["#495057", "#868E96"]
]
var kMaxName = 40

function parse(text) {
    var out = { v: 1, icons: {}, colours: {}, presets: {}, hud: {} }
    var p = null
    try { p = JSON.parse(text || "{}") } catch (e) { p = null }
    if (!p || typeof p !== "object" || Array.isArray(p)) return out
    if (p.icons && typeof p.icons === "object" && !Array.isArray(p.icons))
        for (var k in p.icons) if (typeof p.icons[k] === "string" && /^file:\/\//.test(p.icons[k])) out.icons[k] = p.icons[k]
    if (p.colours && typeof p.colours === "object" && !Array.isArray(p.colours))
        for (var c in p.colours) {
            var n = Number(p.colours[c])
            if (isFinite(n) && n >= 0 && n < kColours.length && Math.floor(n) === n) out.colours[c] = n
        }
    if (p.presets && typeof p.presets === "object" && !Array.isArray(p.presets))
        for (var r in p.presets)
            if (typeof p.presets[r] === "string" && p.presets[r].length > 0 && p.presets[r].length <= 80) out.presets[r] = p.presets[r]
    if (p.hud && typeof p.hud === "object" && !Array.isArray(p.hud))
        for (var h in p.hud) {
            var area = hudAreas(p.hud[h])
            if (area !== null) out.hud[h] = area
        }
    return out
}

// HUD areas as kept: at most four rectangles (or ellipses) in fractions of the picture, and their soft edge.
var kMaxRegions = 4
function hudAreas(v) {
    if (!v || typeof v !== "object" || !Array.isArray(v.regions) || v.regions.length > kMaxRegions) return null
    var regions = []
    for (var i = 0; i < v.regions.length; ++i) {
        var r = v.regions[i]
        if (!r || typeof r !== "object") return null
        var box = { left: Number(r.left), top: Number(r.top), right: Number(r.right), bottom: Number(r.bottom), ellipse: r.ellipse === true }
        if (!(box.left >= 0 && box.top >= 0 && box.right <= 1 && box.bottom <= 1 && box.left < box.right && box.top < box.bottom)) return null
        regions.push(box)
    }
    var feather = Number(v.feather)
    return { feather: isFinite(feather) && feather >= 0 && feather <= 64 ? feather : 6, regions: regions }
}
function copy(t) { return JSON.parse(JSON.stringify(t)) }

// A game's colour: the one chosen, or one from its name (the same name always gets the same colour).
function colourIndex(tiles, name) {
    if (tiles && tiles.colours && tiles.colours[name] !== undefined) return tiles.colours[name]
    var h = 0
    var s = String(name || "")
    for (var i = 0; i < s.length; ++i) h = (h * 31 + s.charCodeAt(i)) >>> 0
    return h % kColours.length
}
function colours(tiles, name) { return kColours[colourIndex(tiles, name)] }

// Up to two letters from the name's first words ("Gran Turismo 7" -> "GT", "elden ring" -> "ER", "FIFA" -> "FI").
function initials(name) {
    var words = String(name || "").trim().split(/\s+/).filter(function (w) { return w.length > 0 })
    if (words.length === 0) return "?"
    if (words.length === 1) return words[0].slice(0, 2).toUpperCase()
    return (words[0].charAt(0) + words[1].charAt(0)).toUpperCase()
}

function withIcon(tiles, name, url) {
    var t = copy(tiles)
    if (url) t.icons[name] = url
    else delete t.icons[name]
    return t
}
function withColour(tiles, name, index) {
    var t = copy(tiles)
    if (index >= 0 && index < kColours.length) t.colours[name] = index
    else delete t.colours[name]
    return t
}
// A renamed game keeps its icon and colour.
function renamed(tiles, from, to) {
    var t = copy(tiles)
    if (from === to) return t
    if (t.icons[from] !== undefined) { t.icons[to] = t.icons[from]; delete t.icons[from] }
    if (t.colours[from] !== undefined) { t.colours[to] = t.colours[from]; delete t.colours[from] }
    if (t.presets[from] !== undefined) { t.presets[to] = t.presets[from]; delete t.presets[from] }
    if (t.hud[from] !== undefined) { t.hud[to] = t.hud[from]; delete t.hud[from] }
    return t
}
function removed(tiles, name) {
    var t = copy(tiles)
    delete t.icons[name]
    delete t.colours[name]
    delete t.presets[name]
    delete t.hud[name]
    return t
}
// What a profile list leaves behind: icons and colours of games that no longer exist (deleted in quick setup).
function pruned(tiles, games) {
    var names = {}
    for (var i = 0; i < (games || []).length; ++i) if (games[i] && typeof games[i].name === "string") names[games[i].name] = true
    var t = copy(tiles)
    for (var k in t.icons) if (!names[k]) delete t.icons[k]
    for (var c in t.colours) if (!names[c]) delete t.colours[c]
    for (var r in t.presets) if (!names[r]) delete t.presets[r]
    for (var h in t.hud) if (!names[h]) delete t.hud[h]
    return t
}

// A game's preset: chosen (key) or none (""). Choosing another one forgets HUD areas kept from the old one.
function withPreset(tiles, name, key) {
    var t = copy(tiles)
    var before = t.presets[name] || ""
    if (key) t.presets[name] = key
    else delete t.presets[name]
    if ((key || "") !== before) delete t.hud[name]
    return t
}
// HUD areas changed while the game was played; null forgets them (the preset's own apply again).
function withHud(tiles, name, areas) {
    var t = copy(tiles)
    var a = areas ? hudAreas(areas) : null
    if (a !== null) t.hud[name] = a
    else delete t.hud[name]
    return t
}

// --- game presets (PushGamePresets.js gives the list, already checked by its sanitize) -----------------------
// A preset's key: a built-in preset's id, or "mine:" and the name of one of the user's own.
function presetKey(p) { return !p ? "" : p.mine === true ? "mine:" + p.name : String(p.id || "") }
function findPreset(list, key) {
    if (!key) return null
    for (var i = 0; i < (list || []).length; ++i) if (presetKey(list[i]) === key) return list[i]
    return null
}
// The kinds of game a built-in preset is for rather than one game: no name to suggest.
var kGenrePresets = ["open-world-bl", "open-world-tr", "action-corners", "racing", "shooter", "cinematic"]
// The name a new game takes from its preset: the game's own ("GTA VI", a Switch game, one of the user's), or "".
function suggestedName(p) {
    if (!p || (p.mine !== true && kGenrePresets.indexOf(p.id) >= 0)) return ""
    return String(p.name || "").slice(0, kMaxName)
}
// What a preset sets in a game's profile when the game is added or its preset changed: the game frame rate, the
// frame generation target ("auto" as the preset dialog reads it for this screen), the adaptive multiplier and,
// for a Switch game, its console.
function resolveTarget(target, refreshHz) {
    if (target !== "auto") return target
    return refreshHz >= 119 ? "120" : refreshHz > 85 && refreshHz < 95 ? "90" : "60"
}
function profileFromPreset(p, refreshHz) {
    if (!p) return {}
    var out = { fps: p.fps === 40 || p.fps === 60 ? p.fps : 30, adaptive: p.adaptive === true }
    var target = resolveTarget(String(p.target || "auto"), Number(refreshHz) || 60)
    if (["off", "60", "90", "120", "monitor"].indexOf(target) >= 0) out.target = target
    if (p.console === "switch" || p.console === "switch2") out.console = p.console
    return out
}
// The HUD areas a game starts with: the ones kept for it, else its preset's, else none (null: leave them).
function startHud(tiles, name, preset) {
    if (tiles && tiles.hud && tiles.hud[name]) return tiles.hud[name]
    if (preset) return hudAreas({ feather: preset.feather, regions: preset.regions || [] })
    return null
}
function sameHud(a, b) { return JSON.stringify(hudAreas(a)) === JSON.stringify(hudAreas(b)) }

// Whether a name can be used for a new game, or for `current` renamed: not empty, not too long, not another's.
function nameProblem(games, name, current) {
    var n = String(name || "").trim()
    if (n.length === 0) return "empty"
    if (n.length > kMaxName) return "long"
    for (var i = 0; i < (games || []).length; ++i)
        if (games[i] && games[i].name === n && n !== current) return "taken"
    return ""
}

// The parts of a game's settings its tile names: the game frame rate, the frame generation target and whether
// AI enhancement is on. The words themselves are the interface's (qsTr), this only picks them.
function summary(game) {
    var g = game || {}
    var fps = g.fps === 40 || g.fps === 60 ? g.fps : 30
    var target = ["off", "60", "90", "120", "monitor"].indexOf(g.target) >= 0 ? g.target : ""
    return { fps: fps, target: target, enhance: g.enhance === true }
}

function serialise(tiles) {
    var t = copy(tiles)
    t.v = 1
    return JSON.stringify(t)
}
