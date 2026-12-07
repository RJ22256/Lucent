// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's PS5 design: the moving backdrop. Three ribbons of light (ps5-wave-1..3.png, tools/lucent/make_ps5_backdrop.py)
// drift sideways at their own speeds, sway up and down and breathe, over the deep blue of ps5-backdrop.png, as a
// console's home moves behind its tiles. Each ribbon image is periodic across its width, so two copies side by side
// slide forever without a seam.
//
// What it costs: the interface is drawn again for every step, so the steps are 30 a second (not every refresh of a
// 144 Hz screen), and none while the window is minimised or full screen (the picture covers it), with reduced motion
// (Windows' animation setting), or with Settings → 外观 → 动态背景 off. Stopped, the ribbons stand where they were.
import QtQuick
import QtQuick.Window

Item {
    id: waves
    objectName: "lucent-waves"
    readonly property bool wanted: Theme.ps5 && Theme.mode === "default"
    readonly property var prefs: typeof veyra !== "undefined" && veyra ? (veyra.preferences || ({})) : ({})
    readonly property bool dynamic: prefs.lucentDynamicBackdrop !== false
    readonly property var win: Window.window
    readonly property bool moving: visible && wanted && dynamic && !Theme.reduced && win !== null
        && win.visibility !== Window.Minimized && win.visibility !== Window.Hidden && win.visibility !== Window.FullScreen
    visible: wanted
    // Seconds of motion so far: the ribbons' places follow from it, so a slow or late step never speeds them up.
    property real phase: 0
    property real lastTick: 0
    Timer {
        objectName: "lucent-waves-clock"
        interval: 33
        repeat: true
        running: waves.moving
        onRunningChanged: waves.lastTick = 0
        onTriggered: {
            const now = Date.now()
            if (waves.lastTick > 0) waves.phase += Math.min(0.1, (now - waves.lastTick) / 1000)
            waves.lastTick = now
        }
    }
    // Where each ribbon stands (a fraction of the height), how fast it drifts (widths a second; negative: to the
    // right) and sways, and where in its cycles it starts.
    readonly property var layers: [
        { src: "ps5-wave-1.png", at: 0.62, speed: 0.012, sway: 0.010, swaySpeed: 0.11, strength: 1.0, offset: 0.0 },
        { src: "ps5-wave-2.png", at: 0.70, speed: -0.008, sway: 0.014, swaySpeed: 0.07, strength: 0.85, offset: 0.37 },
        { src: "ps5-wave-3.png", at: 0.78, speed: 0.018, sway: 0.008, swaySpeed: 0.15, strength: 0.9, offset: 0.71 }
    ]
    Repeater {
        model: waves.layers
        delegate: Item {
            id: layer
            required property var modelData
            readonly property real band: Math.round(waves.height * 0.30)
            readonly property real shift: (((waves.phase * modelData.speed + modelData.offset) % 1) + 1) % 1
            width: waves.width
            height: band
            y: waves.height * modelData.at - band / 2
               + Math.sin(2 * Math.PI * (waves.phase * modelData.swaySpeed + modelData.offset)) * waves.height * modelData.sway
            opacity: modelData.strength * (0.85 + 0.15 * Math.sin(2 * Math.PI * (waves.phase * 0.05 + modelData.offset)))
            Image {
                x: -layer.shift * layer.width
                width: layer.width
                height: layer.band
                source: layer.modelData.src
                smooth: true
            }
            Image {
                x: (1 - layer.shift) * layer.width
                width: layer.width
                height: layer.band
                source: layer.modelData.src
                smooth: true
            }
        }
    }
}
