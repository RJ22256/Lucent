// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's game tiles: a tile on the home page for each of PushFPS's game profiles (PushQuickSetup.qml keeps
// the settings: game frame rate, frame generation, AI enhancement, HUD protection, crop; preference pushProfiles).
// What Lucent adds is kept apart in the preference lucentGameTiles, so PushFPS's profiles stay as they are:
//   { "v": 1, "icons": { "<game name>": "file:///.../game-icons/<id>.png" }, "colours": { "<game name>": 0..7 } }
// An icon is the user's own picture, copied in when it is chosen (LucentBridge::importGameIcon), square with
// rounded corners. A game without one is drawn in a colour pair with its initials.
// Pure: no Qt, tested by tests/js/lucent_games_test.js with Node.
.pragma library

var kColours = [
    ["#3B5BDB", "#7048E8"], ["#0B7285", "#15AABF"], ["#2B8A3E", "#51CF66"], ["#C92A2A", "#FF6B6B"],
    ["#D9480F", "#FFA94D"], ["#862E9C", "#DA77F2"], ["#364FC7", "#4DABF7"], ["#495057", "#868E96"]
]
var kMaxName = 40

function parse(text) {
    var out = { v: 1, icons: {}, colours: {} }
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
    return out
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
    return t
}
function removed(tiles, name) {
    var t = copy(tiles)
    delete t.icons[name]
    delete t.colours[name]
    return t
}
// What a profile list leaves behind: icons and colours of games that no longer exist (deleted in quick setup).
function pruned(tiles, games) {
    var names = {}
    for (var i = 0; i < (games || []).length; ++i) if (games[i] && typeof games[i].name === "string") names[games[i].name] = true
    var t = copy(tiles)
    for (var k in t.icons) if (!names[k]) delete t.icons[k]
    for (var c in t.colours) if (!names[c]) delete t.colours[c]
    return t
}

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
