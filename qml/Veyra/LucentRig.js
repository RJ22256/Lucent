// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's starting settings for the PC it was made for, worked out from what this PC reports.
// LucentRigSetup.qml applies them once, on the first start; everything stays changeable afterwards,
// and "Optimise for my PC" can still measure and replace them.
//
// The PC: NVIDIA GeForce RTX 4070 SUPER (Ada, 12 GB), Intel Core i7-12700KF, 32 GB, a 4K60 capture card
// and a 144 Hz screen. Why each value (field reports quoted are PushFPS's and Veyra's, in their docs):
//   * NVIDIA VFG first: NVIDIA's own video frame generation, made for RTX 40 and 50, the best picture of
//     the methods PushFPS ranks, and reported running 30 -> 120 FPS at 4K on an RTX 4070 SUPER. DLSS frame
//     generation next, then PushFlow (RIFE), when a runtime is missing.
//   * VFG Medium: the tier that leaves room for NVIDIA NR on the same card at 4K. High, or the High +
//     Medium mix, is one click away when the measured frame times allow it.
//   * 120 FPS, not "match the monitor": a 30 FPS game times 4 is exactly 120, inside a 144 Hz G-SYNC
//     screen's range, so every frame is shown for the same time. 144 / 30 = 4.8 cannot be paced evenly.
//   * Smooth frame pacing (V-Sync + variable refresh + the cap) when the screen can do G-SYNC.
//   * NVIDIA NR (AI enhancement) on, worked out at 1080p and added to the 4K picture: at the
//     picture's full 4K size it is about four times the work, and field logs of an RTX 4070 SUPER with NR
//     at 1440p inside show GPU hangs (Veyra, October 2026); 12 GB also has to hold VFG's 4K buffers.
//     The look is the "balanced" one (70 % tone, 80 % structure), a little under the model's full strength.
//   * Live HUD Lock on (PushFPS's own recommendation): text, the minimap and bars stay sharp in generated frames.
//   * NVIDIA low latency (the one-frame present queue) on.
//   * Fullscreen video-memory protection on: with 12 GB, a runaway growth leaves fullscreen instead of
//     ending in a device removal.
//   * Duplicate removal automatic: a 30 FPS game in a 60 Hz signal repeats every picture.
.pragma library

// Raise when the plan changes: a PC that had an older plan is offered the new one once.
var kVersion = 1

var rig = {
    gpu: "RTX 4070 SUPER", vramGb: 12, cpu: "i7-12700KF", ramGb: 32, capture: "4K60", screenHz: 144
}

var kBackendOrder = ["vfg", "dlss", "pushflow"]
var kVfgMedium = 1
var kEnhanceSize1080 = 0   // the NR layer's sizePolicy: 0 = worked out at up to 1080p
var kLook = { tone: 0.7, structure: 0.8 }

// An Ada (RTX 40) card among the adapters Windows lists (labels as the bridge gives them).
function isAda(labels) {
    if (!Array.isArray(labels)) return false
    for (var i = 0; i < labels.length; ++i)
        if (/RTX\s*40[5-9]0/i.test(String(labels[i] || ""))) return true
    return false
}

// No graphics card named at all (the adapter list held only "Auto": Windows hid the adapter, or its
// performance counters were missing). Then NVIDIA VFG being available says enough: RTX 40 or 50.
function noCardNamed(labels) {
    if (!Array.isArray(labels)) return true
    for (var i = 0; i < labels.length; ++i)
        if (/NVIDIA|GeForce|RTX|GTX|AMD|Radeon|Intel|Arc/i.test(String(labels[i] || ""))) return false
    return true
}

// The first frame generation method this PC can run, in Lucent's order; "" when none.
function pickBackend(choices) {
    if (!Array.isArray(choices)) return ""
    for (var i = 0; i < kBackendOrder.length; ++i) {
        var id = kBackendOrder[i]
        for (var j = 0; j < choices.length; ++j) {
            var c = choices[j]
            if (c && c.id === id && c.disabled !== true) return id
        }
    }
    return ""
}

// The output frame rate: 120 on a 120 Hz or faster screen (an even 4X from 30, 2X from 60), 90 on a
// 90 Hz one, else 60. An unknown refresh rate counts as the 144 Hz screen this build is made for.
function targetFps(refreshHz) {
    var hz = Number(refreshHz)
    if (!isFinite(hz) || hz <= 0) hz = rig.screenHz
    if (hz >= 119) return 120
    if (hz >= 89) return 90
    return 60
}

// The largest offered multiplier whose output stays at or under the target; 0 when frame generation
// has nothing to add (the game already reaches the target) or nothing is offered.
function multiplierFor(target, gameFps, offered) {
    var base = Number(gameFps) > 0 ? Number(gameFps) : 30
    if (!(target > base + 0.5) || !Array.isArray(offered)) return 0
    var pick = 0
    for (var i = 0; i < offered.length; ++i) {
        var m = parseInt(offered[i])
        if (m >= 2 && base * m <= target + 0.5 && m > pick) pick = m
    }
    return pick
}

// vrrState as the bridge reports it: 0 unknown, 1 the screen cannot, 2 it can but the driver setting is
// off, 3 possible, 4 active. Unknown is treated as capable: it is read again when the switch goes on.
function wantsSmoothPacing(vrrState) {
    return Number(vrrState || 0) !== 1
}

// What to set, from what the PC reports:
//   caps = { gpuLabels, fgChoices, nrPossible, lowLatencyAvailable, refreshHz, vrrState, gameFps }
// Returns { apply, reason, backend, vfgQuality, gameFps, target, smoothPacing, enhance, enhanceSize, look,
//           lowLatency, memoryGuard, contentRate, hudLock }.
function plan(caps) {
    caps = caps || {}
    var out = { apply: false, reason: "", backend: "", vfgQuality: kVfgMedium, gameFps: 30, target: 120,
                smoothPacing: true, enhance: false, enhanceSize: kEnhanceSize1080,
                look: { tone: kLook.tone, structure: kLook.structure }, lowLatency: false, memoryGuard: true,
                contentRate: 1, hudLock: false }
    out.backend = pickBackend(caps.fgChoices)
    if (!isAda(caps.gpuLabels) && !(noCardNamed(caps.gpuLabels) && out.backend === "vfg")) {
        out.backend = ""; out.reason = "not-ada"; return out
    }
    out.gameFps = Number(caps.gameFps) === 40 || Number(caps.gameFps) === 60 ? Number(caps.gameFps) : 30
    out.target = targetFps(caps.refreshHz)
    out.smoothPacing = wantsSmoothPacing(caps.vrrState)
    out.enhance = caps.nrPossible === true
    out.lowLatency = caps.lowLatencyAvailable === true
    out.hudLock = out.backend !== ""
    if (!out.backend && !out.enhance) { out.reason = "nothing-available"; return out }
    out.apply = true
    out.reason = out.backend ? "ok" : "no-frame-generation"
    return out
}

// One line for the log: what was chosen.
function describe(p) {
    if (!p || !p.apply) return "not applied (" + (p ? p.reason : "no plan") + ")"
    return "backend=" + (p.backend || "none") + (p.backend === "vfg" ? " vfgQuality=" + p.vfgQuality : "") +
           " target=" + p.target + " gameFps=" + p.gameFps + " smoothPacing=" + p.smoothPacing +
           " nr=" + p.enhance + (p.enhance ? " nrSize=1080p tone=" + p.look.tone + " structure=" + p.look.structure : "") +
           " hudLock=" + p.hudLock + " lowLatency=" + p.lowLatency + " memoryGuard=" + p.memoryGuard
}
