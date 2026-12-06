// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's starting settings (qml/Veyra/LucentRig.js): what the RTX 4070 SUPER + 144 Hz PC gets, and what
// happens when a runtime, the screen or the card is not what the build was made for.
'use strict'
const t = require('./load.js')
const R = t.load('LucentRig.js')

const adapters = ['自动（独立显卡）', 'NVIDIA GeForce RTX 4070 SUPER']
const allFg = [{ id: 'pushflow' }, { id: 'anr', disabled: true }, { id: 'dlss' }, { id: 'xess', disabled: true },
               { id: 'fsr3' }, { id: 'fsr4', disabled: true }, { id: 'amdfrc', disabled: true }, { id: 'vfg' }]

// The card.
t.check(R.isAda(adapters), 'an RTX 4070 SUPER is an Ada card')
t.check(R.isAda(['NVIDIA GeForce RTX 4090']) && R.isAda(['NVIDIA GeForce RTX 4060 Ti']) && R.isAda(['RTX 4070 Ti SUPER']), 'the other RTX 40 cards too')
t.check(!R.isAda(['NVIDIA GeForce RTX 3080']) && !R.isAda(['NVIDIA GeForce RTX 5070']) && !R.isAda(['AMD Radeon RX 7900 XTX']), 'RTX 30 / 50 and Radeon are not')
t.check(!R.isAda(null) && !R.isAda([]) && !R.isAda([null, 4070]), 'no adapter list, no Ada')

// The method.
t.same(R.pickBackend(allFg), 'vfg', 'NVIDIA VFG first when its runtime is there')
t.same(R.pickBackend(allFg.map(c => c.id === 'vfg' ? Object.assign({}, c, { disabled: true }) : c)), 'dlss', 'DLSS frame generation without VFG')
t.same(R.pickBackend([{ id: 'pushflow' }, { id: 'dlss', disabled: true }, { id: 'vfg', disabled: true }]), 'pushflow', 'PushFlow (RIFE) last')
t.same(R.pickBackend([{ id: 'fsr3' }]), '', 'never a method outside the list (FSR 3 on an NVIDIA card is not picked)')
t.same(R.pickBackend(null), '', 'no choices, nothing')

// The frame rate.
t.same(R.targetFps(144), 120, '144 Hz: 120 FPS, an even 4X from a 30 FPS game')
t.same([R.targetFps(120), R.targetFps(119.88), R.targetFps(165), R.targetFps(240)], [120, 120, 120, 120], '120 Hz and faster: 120')
t.same([R.targetFps(90), R.targetFps(60), R.targetFps(59.94)], [90, 60, 60], 'slower screens: their own rate')
t.same([R.targetFps(0), R.targetFps(undefined), R.targetFps(NaN)], [120, 120, 120], 'unknown refresh: the 144 Hz screen it was made for')
t.same(R.multiplierFor(120, 30, ['2', '3', '4', '5', '6', '8']), 4, '30 -> 120 is 4X')
t.same(R.multiplierFor(120, 60, ['2', '3', '4']), 2, '60 -> 120 is 2X')
t.same(R.multiplierFor(120, 40, ['2', '3', '4']), 3, '40 -> 120 is 3X')
t.same(R.multiplierFor(120, 30, ['2']), 2, 'DLSS on Ada (2X only): 60')
t.same(R.multiplierFor(60, 60, ['2', '4']), 0, 'nothing to add when the game reaches the target')
t.same(R.multiplierFor(120, 30, null), 0, 'no multipliers offered')

// Pacing.
t.check(R.wantsSmoothPacing(3) && R.wantsSmoothPacing(4) && R.wantsSmoothPacing(2) && R.wantsSmoothPacing(0), 'G-SYNC capable or unknown: smooth pacing')
t.check(!R.wantsSmoothPacing(1), 'a screen without variable refresh: left as it is')

// The whole plan, as the RTX 4070 SUPER + 144 Hz G-SYNC screen gets it.
const p = R.plan({ gpuLabels: adapters, fgChoices: allFg, nrPossible: true, lowLatencyAvailable: true, refreshHz: 144, vrrState: 3, gameFps: 30 })
t.check(p.apply && p.reason === 'ok', 'applied')
t.same([p.backend, p.vfgQuality, p.gameFps, p.target], ['vfg', 1, 30, 120], 'VFG Medium, 30 -> 120')
t.same([p.enhance, p.enhanceSize, p.look.tone, p.look.structure], [true, 0, 0.7, 0.8], 'NVIDIA NR on, worked out at 1080p, balanced look')
t.same([p.smoothPacing, p.hudLock, p.lowLatency, p.memoryGuard, p.contentRate], [true, true, true, true, 1], 'smooth pacing, Live HUD Lock, low latency, memory guard, duplicate removal')
t.check(!R.plan({ gpuLabels: adapters, fgChoices: [], nrPossible: true }).hudLock, 'no frame generation, no HUD lock')
t.check(/backend=vfg vfgQuality=1 target=120/.test(R.describe(p)) && /nr=true nrSize=1080p/.test(R.describe(p)), 'described for the log')

// Without the community NR runtime (the installer's experimental extras declined): frame generation only.
const noNr = R.plan({ gpuLabels: adapters, fgChoices: allFg, nrPossible: false, lowLatencyAvailable: true, refreshHz: 144, vrrState: 3 })
t.check(noNr.apply && noNr.backend === 'vfg' && noNr.enhance === false, 'no NR runtime: VFG alone')
// A game profile saved at 60 FPS keeps its rate.
t.same(R.plan({ gpuLabels: adapters, fgChoices: allFg, nrPossible: true, refreshHz: 144, gameFps: 60 }).gameFps, 60, 'a 60 FPS game stays 60')
t.same(R.plan({ gpuLabels: adapters, fgChoices: allFg, nrPossible: true, refreshHz: 144, gameFps: 25 }).gameFps, 30, 'an odd saved rate becomes 30')
// Another card: nothing is changed.
const other = R.plan({ gpuLabels: ['NVIDIA GeForce RTX 3080'], fgChoices: allFg, nrPossible: true })
t.check(!other.apply && other.reason === 'not-ada' && /not applied \(not-ada\)/.test(R.describe(other)), 'another card: left as PushFPS has it')
// No card named (only "Auto" listed): NVIDIA VFG being available stands for an RTX 40/50 card.
const unnamed = R.plan({ gpuLabels: ['自动（独立显卡）'], fgChoices: allFg, nrPossible: true, refreshHz: 144, vrrState: 3 })
t.check(unnamed.apply && unnamed.backend === 'vfg', 'no card named but VFG available: applied')
const unnamedNoVfg = R.plan({ gpuLabels: ['Auto (discrete GPU)'], fgChoices: [{ id: 'pushflow' }, { id: 'vfg', disabled: true }], nrPossible: false })
t.check(!unnamedNoVfg.apply && unnamedNoVfg.reason === 'not-ada' && unnamedNoVfg.backend === '', 'no card named and no VFG (the build machine): left alone')
t.check(!R.plan({ gpuLabels: ['Auto', 'AMD Radeon RX 7900 XTX'], fgChoices: allFg, nrPossible: true }).apply, 'a named card that is not RTX 40: left alone even with VFG listed')
// Nothing at all available.
const none = R.plan({ gpuLabels: adapters, fgChoices: [], nrPossible: false })
t.check(!none.apply && none.reason === 'nothing-available', 'no runtime at all: nothing applied')
t.check(!R.plan(undefined).apply && R.describe(null) === 'not applied (no plan)', 'no input, no plan')

t.done('lucent_rig')
