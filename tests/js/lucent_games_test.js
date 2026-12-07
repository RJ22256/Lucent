// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's game tiles (qml/Veyra/LucentGames.js): the icons and colours kept beside PushFPS's game profiles.
'use strict'
const t = require('./load.js')
const G = t.load('LucentGames.js')

// Reading the preference: anything broken reads as nothing, and only what is valid is kept.
t.same(G.parse(''), { v: 1, icons: {}, colours: {}, presets: {}, hud: {} }, 'no preference: no icons, no colours')
t.same(G.parse('not json'), { v: 1, icons: {}, colours: {}, presets: {}, hud: {} }, 'a broken preference reads as empty')
t.same(G.parse('[1,2]'), { v: 1, icons: {}, colours: {}, presets: {}, hud: {} }, 'an array is not the preference')
const read = G.parse(JSON.stringify({ icons: { 'Gran Turismo 7': 'file:///C:/x/gt.png', Bad: 'http://example.com/a.png', Num: 3 },
                                       colours: { 'Gran Turismo 7': 2, Big: 9, Half: 1.5, Neg: -1 } }))
t.same(read.icons, { 'Gran Turismo 7': 'file:///C:/x/gt.png' }, 'only local files are icons (never a web address)')
t.same(read.colours, { 'Gran Turismo 7': 2 }, 'only colours from the palette are kept')

// Colours: the chosen one, else always the same one for the same name.
t.same(G.colourIndex(read, 'Gran Turismo 7'), 2, 'a chosen colour wins')
const a = G.colourIndex(G.parse(''), 'Elden Ring'), b = G.colourIndex(G.parse(''), 'Elden Ring')
t.check(a === b && a >= 0 && a < G.kColours.length, 'a name always gets the same colour from the palette')
t.check(G.colours(G.parse(''), 'Astro Bot').length === 2, 'a colour is a pair for the gradient')

// Initials.
t.same(G.initials('Gran Turismo 7'), 'GT', 'two words: their first letters')
t.same(G.initials('elden ring'), 'ER', 'in capitals')
t.same(G.initials('FIFA'), 'FI', 'one word: its first two letters')
t.same(G.initials('   '), '?', 'no name: a question mark')

// Changing icons and colours never changes the value given (the interface writes the new one).
const empty = G.parse('')
const withGt = G.withIcon(empty, 'GT7', 'file:///C:/icons/1.png')
t.same(empty.icons, {}, 'withIcon leaves the old value alone')
t.same(withGt.icons, { GT7: 'file:///C:/icons/1.png' }, 'an icon is set')
t.same(G.withIcon(withGt, 'GT7', '').icons, {}, 'and removed')
t.same(G.withColour(empty, 'GT7', 3).colours, { GT7: 3 }, 'a colour is chosen')
t.same(G.withColour(G.withColour(empty, 'GT7', 3), 'GT7', -1).colours, {}, 'and given back to the name')
const moved = G.renamed(G.withColour(withGt, 'GT7', 4), 'GT7', 'Gran Turismo 7')
t.same(moved.icons, { 'Gran Turismo 7': 'file:///C:/icons/1.png' }, 'a renamed game keeps its icon')
t.same(moved.colours, { 'Gran Turismo 7': 4 }, 'and its colour')
t.same(G.removed(moved, 'Gran Turismo 7'), { v: 1, icons: {}, colours: {}, presets: {}, hud: {} }, 'a deleted game leaves nothing behind')
t.same(G.pruned(G.withIcon(moved, 'Gone', 'file:///C:/g.png'), [{ name: 'Gran Turismo 7' }]).icons,
       { 'Gran Turismo 7': 'file:///C:/icons/1.png' }, 'games deleted in quick setup lose their icons too')

// Names.
const games = [{ name: 'Gran Turismo 7' }, { name: 'Astro Bot' }]
t.same(G.nameProblem(games, '  ', ''), 'empty', 'an empty name is refused')
t.same(G.nameProblem(games, 'x'.repeat(41), ''), 'long', 'so is one over 40 characters (quick setup cuts there)')
t.same(G.nameProblem(games, 'Astro Bot', ''), 'taken', 'a new game cannot take another game\'s name')
t.same(G.nameProblem(games, 'Astro Bot', 'Astro Bot'), '', 'a game keeps its own name')
t.same(G.nameProblem(games, ' Elden Ring ', ''), '', 'a new name is fine (spaces around it are trimmed)')

// What a tile says about its game.
t.same(G.summary({ fps: 30, target: '120', enhance: true }), { fps: 30, target: '120', enhance: true }, 'a full profile')
t.same(G.summary({ fps: 45, target: 'fast' }), { fps: 30, target: '', enhance: false }, 'unknown values read as the defaults')
t.same(G.summary(null), { fps: 30, target: '', enhance: false }, 'no profile: the defaults')

t.same(JSON.parse(G.serialise(moved)).v, 1, 'the preference is versioned')

// Presets: a game starts from its game preset; HUD areas changed while playing are kept with it.
const presets = [
  { id: 'gta6', name: 'GTA VI', fps: 30, target: 'auto', feather: 6, adaptive: true,
    regions: [{ left: 0.012, top: 0.72, right: 0.19, bottom: 0.97, ellipse: false }] },
  { id: 'racing', name: 'Racing · speedometer bottom right', fps: 30, target: 'auto', feather: 6,
    regions: [{ left: 0.72, top: 0.68, right: 0.99, bottom: 0.98, ellipse: false }] },
  { id: 'ns-botw', name: 'Zelda: Breath of the Wild', console: 'switch', fps: 30, target: '60', feather: 6, regions: [] },
  { id: '', name: 'My Racer', fps: 60, target: 'monitor', feather: 4, regions: [], mine: true }]
t.same(G.presetKey(presets[0]), 'gta6', 'a built-in preset is known by its id')
t.same(G.presetKey(presets[3]), 'mine:My Racer', 'one of your own by its name')
t.same(G.findPreset(presets, 'mine:My Racer').name, 'My Racer', 'and found again')
t.same(G.findPreset(presets, 'gone'), null, 'a preset that is no more: none')
t.same(G.suggestedName(presets[0]), 'GTA VI', 'a game preset names the game')
t.same(G.suggestedName(presets[1]), '', 'a kind of game does not')
t.same(G.suggestedName(presets[2]), 'Zelda: Breath of the Wild', 'a Switch game does')
t.same(G.suggestedName(presets[3]), 'My Racer', 'and so does your own')
t.same(G.profileFromPreset(presets[0], 144), { fps: 30, adaptive: true, target: '120' }, 'auto on a 144 Hz screen: 120 FPS')
t.same(G.profileFromPreset(presets[0], 60).target, '60', 'auto on a 60 Hz screen: 60')
t.same(G.profileFromPreset(presets[0], 90).target, '90', 'and 90 on a 90 Hz one')
t.same(G.profileFromPreset(presets[2], 144), { fps: 30, adaptive: false, target: '60', console: 'switch' }, 'a Switch game sets its console')
t.same(G.profileFromPreset(presets[3], 144), { fps: 60, adaptive: false, target: 'monitor' }, 'your own preset as you saved it')

let gt = G.withPreset(G.parse(''), 'GTA VI', 'gta6')
t.same(gt.presets, { 'GTA VI': 'gta6' }, 'a game is given its preset')
t.same(G.startHud(gt, 'GTA VI', presets[0]).regions.length, 1, 'it starts with the preset\'s HUD areas')
const moved2 = { feather: 8, regions: [{ left: 0.02, top: 0.7, right: 0.22, bottom: 0.97 }] }
gt = G.withHud(gt, 'GTA VI', moved2)
t.same(G.startHud(gt, 'GTA VI', presets[0]).feather, 8, 'areas moved while playing are kept with the game')
t.check(G.sameHud(G.startHud(gt, 'GTA VI', presets[0]), moved2), 'as they were left')
t.same(G.parse(G.serialise(gt)).hud['GTA VI'].regions[0].left, 0.02, 'and read back from the preference')
t.same(G.withPreset(gt, 'GTA VI', 'gta6').hud['GTA VI'].feather, 8, 'choosing the same preset keeps them')
t.same(G.withPreset(gt, 'GTA VI', 'racing').hud, {}, 'another preset starts from its own areas')
t.same(G.withHud(gt, 'GTA VI', null).hud, {}, 'forgetting them goes back to the preset\'s')
t.same(G.startHud(G.parse(''), 'X', null), null, 'no preset and nothing kept: the areas are left as they are')
const renamedGt = G.renamed(gt, 'GTA VI', 'GTA 6')
t.same(renamedGt.presets, { 'GTA 6': 'gta6' }, 'a renamed game keeps its preset')
t.same(renamedGt.hud['GTA 6'].feather, 8, 'and its areas')
t.same(G.removed(gt, 'GTA VI').presets, {}, 'a deleted game takes its preset with it')
t.same(G.pruned(gt, []).hud, {}, 'and its areas')
const bad = G.parse(JSON.stringify({ presets: { A: 3, B: '' , C: 'gta6' }, hud: {
  A: { regions: [{ left: 0.5, top: 0.5, right: 0.4, bottom: 0.9 }] },
  B: { regions: [1, 2] },
  C: { feather: 99, regions: [{ left: 0, top: 0, right: 0.5, bottom: 0.5, ellipse: true }] },
  D: { regions: [{}, {}, {}, {}, {}] } } }))
t.same(bad.presets, { C: 'gta6' }, 'only a preset key is a preset')
t.same(Object.keys(bad.hud), ['C'], 'only areas inside the picture are kept')
t.same(bad.hud.C.feather, 6, 'an edge out of range is the usual one')
t.same(bad.hud.C.regions[0].ellipse, true, 'an ellipse stays an ellipse')

t.done('lucent_games_test')
