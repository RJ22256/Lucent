// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's first start: the settings for the PC it was made for (LucentRig.js says what and why), set
// once with the same calls quick setup and "Optimise for my PC" use, so Professional mode shows exactly
// what was chosen and every value stays changeable. Done once per plan version (preference
// lucentRigVersion), also on a PC it does not fit, so nothing is changed behind the user's back later.
// Waits until the interface is idle and the card's methods are known; never in a test run.
import QtQuick
import "EffectSupport.js" as Support
import "LucentRig.js" as Rig

Item {
    id: rigSetup
    visible: false
    // Main.qml: off for test runs (--data-dir screenshots and the like).
    property bool active: true
    // Shown as a toast by Main.qml.
    signal applied(string summary)

    property int ticks: 0
    readonly property bool done: Number(veyra.preferences.lucentRigVersion || 0) >= Rig.kVersion

    function capabilities() {
        return {
            gpuLabels: (veyra.gpuMonitorChoices || []).map(c => String(c && c.label !== undefined ? c.label : "")),
            fgChoices: veyra.fgBackendChoices || [],
            nrPossible: Support.available(veyra, "nr"),
            lowLatencyAvailable: veyra.nvidiaLowLatencyAvailable === true,
            refreshHz: Number(veyra.displayRefreshHz || 0),
            vrrState: Number(veyra.vrrState || 0),
            gameFps: Number(veyra.preferences.pushGameFps || 30)
        }
    }

    // The card's methods are listed, and the screen's refresh rate is known (or has had time to be).
    function ready() {
        if (veyra.hasSource === true || veyra.openingSource === true) return false
        if ((veyra.fgBackendChoices || []).length === 0) return false
        return Number(veyra.displayRefreshHz || 0) > 0 || rigSetup.ticks >= 8
    }

    function applyNow() {
        const caps = rigSetup.capabilities()
        const p = Rig.plan(caps)
        veyra.logUi("lucent-rig", Rig.describe(p) + " gpus=" + caps.gpuLabels.join("|") + " refresh=" + caps.refreshHz + " vrr=" + caps.vrrState)
        // Remembered either way: a PC it does not fit is not asked again at every start.
        veyra.setPreference("lucentRigVersion", Rig.kVersion)
        if (!p.apply) return false
        const parts = []
        veyra.setPreference("pushGameFps", p.gameFps)
        if (p.backend) {
            if (veyra.fgBackendName !== p.backend) veyra.fgBackendName = p.backend
            if (veyra.fgBackendName === p.backend) {
                if (p.backend === "vfg" && veyra.vfgQuality !== p.vfgQuality) veyra.vfgQuality = p.vfgQuality
                const offered = (veyra.fgMultiplierChoices || []).map(o => parseInt(o.id))
                const m = Rig.multiplierFor(p.target, p.gameFps, offered)
                if (m >= 2) {
                    veyra.fgMultiplier = m
                    // A 30 FPS game in a 60 Hz signal repeats every picture: duplicates are removed first.
                    if (Number(veyra.contentRate) === 0) veyra.contentRate = p.contentRate
                    if (!veyra.presentationOwned) { veyra.outputCustomFps = p.target; veyra.outputRateMode = 2 }
                    const label = p.backend === "vfg" ? "NVIDIA VFG" : p.backend === "dlss" ? qsTr("DLSS 帧生成") : "PushFlow"
                    parts.push(label + " " + m + "×")
                    parts.push(qsTr("%1 FPS").arg(p.target))
                }
            }
        }
        if (p.smoothPacing && !veyra.presentationOwned) {
            veyra.displaySync = 1
            veyra.variableRefresh = true
            veyra.setPreference("pushSmoothPacing", true)
        }
        if (p.enhance) {
            if (veyra.nrLayers.length === 0) veyra.addEffect("nr")
            else veyra.setAllNrEnabled(true)
            for (const layer of (veyra.nrLayers || [])) {
                veyra.setNrLayerParameter(layer.index, "sizePolicy", p.enhanceSize)
                veyra.setNrLayerParameter(layer.index, "tone", p.look.tone)
                veyra.setNrLayerParameter(layer.index, "structure", p.look.structure)
            }
            if (veyra.nrAnyEnabled === true) parts.push(qsTr("AI 增强"))
        }
        // Live HUD Lock works on the graph's own frame generation (not XeSS, which presents its own frames).
        if (p.hudLock && veyra.fgEnabled === true && !veyra.presentationOwned) veyra.hudLock = true
        if (p.lowLatency) veyra.nvidiaLowLatency = 1
        if (p.memoryGuard) veyra.setPreference("fullscreenMemoryProtection", true)
        if (parts.length > 0) rigSetup.applied(qsTr("Lucent 已按你的电脑设置好：%1").arg(parts.join(" · ")))
        return true
    }

    Timer {
        interval: 1000; repeat: true
        running: rigSetup.active && !rigSetup.done && rigSetup.ticks < 30
        onTriggered: {
            rigSetup.ticks++
            if (!rigSetup.ready()) return
            stop()
            rigSetup.applyNow()
        }
    }
}
