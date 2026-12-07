// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's game tiles (qml/Veyra/LucentGames.js): the icons and colours kept beside PushFPS's game profiles.
'use strict'
const t = require('./load.js')
const G = t.load('LucentGames.js')

// Reading the preference: anything broken reads as nothing, and only what is valid is kept.
t.same(G.parse(''), { v: 1, icons: {}, colours: {} }, 'no preference: no icons, no colours')
t.same(G.parse('not json'), { v: 1, icons: {}, colours: {} }, 'a broken preference reads as empty')
t.same(G.parse('[1,2]'), { v: 1, icons: {}, colours: {} }, 'an array is not the preference')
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
t.same(G.removed(moved, 'Gran Turismo 7'), { v: 1, icons: {}, colours: {} }, 'a deleted game leaves nothing behind')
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
t.done('lucent_games_test')
