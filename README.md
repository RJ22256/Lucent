# Lucent

<img src="assets/lucent-icon.png" width="96" align="right" alt="Lucent icon">

**A capture card viewer with NVIDIA frame generation and NVIDIA NR, set up for one PC:**
RTX 4070 SUPER (12 GB) · Core i7-12700KF · 32 GB · a 4K60 capture card · a 144 Hz monitor.

Lucent is a personal build of [PushFPS](https://github.com/DosukaSOL/PushFPS) by DosukaSOL (4.7.1), which is
built on [Veyra](https://github.com/Likely7/Veyra-NRVideo) by Likely7. The engine is theirs: capture, NVIDIA
Video Frame Generation, DLSS frame generation, PushFlow (RIFE), NVIDIA NR, RTX Video Super Resolution, HDR,
recording and the rest. Lucent adds its own identity and update channel, and tunes the program for the PC above.
GPL-3.0, like both of them.

## What Lucent adds

| | |
|---|---|
| **A console-style interface** | Lucent's own PS5-style design (the default): the pages, a clock and the Control Center along the top, a row of source tiles on the home page with a white focus ring (mouse or arrow keys), a deep blue backdrop with ribbons of light that move, and the **Noto Sans** font (shipped with Lucent, SIL OFL 1.1). PushFPS's two designs are still in *Settings → Appearance*. [`qml/Veyra/LucentTopBar.qml`](qml/Veyra/LucentTopBar.qml), [`LucentSourceRow.qml`](qml/Veyra/LucentSourceRow.qml), [`LucentWaves.qml`](qml/Veyra/LucentWaves.qml) |
| **Control Center (F1)** | Frame generation, AI enhancement (NVIDIA NR), ReShade, the latency readout, recording, a screenshot, full screen, the gallery, Settings and the volume, one press each, over the picture. [`qml/Veyra/LucentControlCenter.qml`](qml/Veyra/LucentControlCenter.qml) |
| **ReShade** | ReShade 6.8.0, built from its source by the release build, with Lucent's own effects (Sharpen, Colour, Film, CRT) and room for any ReShade shader pack. Switched on in Setup, Settings or the Control Center; its effects go on the game picture only, never on Lucent's menus; **End** opens ReShade's menu. [`include/veyra/LucentReShade.h`](include/veyra/LucentReShade.h), [`reshade/`](reshade/) |
| **Gallery** | Screenshots and recordings in a grid, newest first: open, show in the folder, or move to the Recycle Bin. [`qml/Veyra/LucentGallery.qml`](qml/Veyra/LucentGallery.qml) |
| **A real setup program** | `Lucent-Setup-<version>.exe`: picks your graphics card, offers NVIDIA NR's experimental extras and ReShade as boxes, downloads and checks Veyra's runtime with a progress bar, makes the shortcuts and an entry in *Settings → Apps* to uninstall. [`packaging/setup/`](packaging/setup/) |
| **Set up for this PC on the first start** | NVIDIA VFG (Medium) at 4X from a 30 FPS game to **120 FPS**, an even 4X inside a 144 Hz G-SYNC range; smooth frame pacing; automatic duplicate removal; Live HUD Lock; **NVIDIA NR** worked out at 1080p on the 4K picture (full 4K is about four times the work, and 12 GB also holds VFG's 4K buffers); NVIDIA low latency; the fullscreen video-memory guard. Only on an RTX 40 card, once; everything stays changeable. Why each value: [`qml/Veyra/LucentRig.js`](qml/Veyra/LucentRig.js) |
| **Performance cores for what must not wait** | The capture callback, the graph that runs NR and frame generation, and VFG's submission thread ask Windows for the i7-12700KF's 8 P-cores (`SetThreadSelectedCpuSets`) and opt out of Windows 11's power throttling (EcoQoS), so a window behind others never slows them; everything else keeps the E-cores too. [`include/veyra/HybridCpu.h`](include/veyra/HybridCpu.h) · `LUCENT_PCORE_PIN=0` turns it off. On a laptop with two GPUs the program asks the NVIDIA or AMD driver for the discrete one |
| **Capture card sound from its "Digital Audio Interface"** | A card whose name names nothing ("USB3.0 Capture", "Cam Link 4K", "4K X") now gets its own Digital Audio Interface chosen as its sound input, never a microphone or another card's. [`include/veyra/source/PushCaptureAudioSuggest.h`](include/veyra/source/PushCaptureAudioSuggest.h) |
| **Its own identity** | Lucent.exe, Install-Lucent.cmd, its own install folder, settings, shortcuts, icon and virtual camera (its own CLSID): it installs beside PushFPS or Veyra without touching them |
| **Its own update channel** | The app checks *this* repository's releases (the build passes `${{ github.repository }}`); one-click signed updates once you add your own key |
| **A setup guide for this PC** | [`docs/Lucent-Setup-Guide.txt`](docs/Lucent-Setup-Guide.txt), shipped with every release |

PushFPS Native (DosukaSOL's PC-game package) is not offered by the installer unless asked for: Lucent is a
capture card viewer. Every PushFPS feature is still there (Quick setup, Optimise for my PC, Crosshair Hold,
recording, instant replay, OBS plugin, Remote Play, …).

## Build it (GitHub Actions, no tools on your PC)

The Windows build is the workflow PushFPS uses, `.github/workflows/build-windows.yml`. It fetches every
dependency from its official source at a pinned version (Qt 6.8.3, FFmpeg through vcpkg, the DLSS SDK headers,
the CUDA headers for VFG, XeSS, FidelityFX, ONNX Runtime + DirectML for PushFlow), builds `Lucent.exe`, runs the
tests and packages `Lucent-<version>-win64.zip`. A first run takes about one and a half to two hours (FFmpeg
alone is about 25 minutes; later runs reuse it from the cache).

1. Push this tree to `main` of https://github.com/RJ22256/Lucent. Every push to `main` builds a test version
   (`1.0.0-lucent.<run>`); its zip is under the run's *Artifacts*.
2. For a release: push a tag (`git tag v1.0.0 && git push origin v1.0.0`) or *Actions → build-windows → Run
   workflow* with `release_tag` = `v1.0.0`. `Lucent-Setup-<version>.exe`, the zip, their checksums and the setup
   guide appear under *Releases*.
3. Optional, NVIDIA optical flow: the repository secret `NVOF_SDK_HEADERS` (base64 of a zip with
   `nvOpticalFlowCommon.h` and `nvOpticalFlowD3D12.h` from your own NVIDIA Optical Flow SDK download). Without
   it AMD's FidelityFX optical flow is used; NVIDIA VFG does not need either.

Public repositories build for free. A private one counts the Windows minutes against your plan.

## Install

Download **`Lucent-Setup-<version>.exe`** from *Releases* and run it (Windows may warn that it is not code
signed: *More info → Run anyway*). It downloads Veyra's official NVIDIA runtime package (about 750 MB), checks its
SHA-256 and installs Lucent to `%LOCALAPPDATA%\Programs\Lucent` with Start menu and desktop shortcuts.
**Tick "experimental extras" for NVIDIA NR on the RTX 4070 SUPER**, and "ReShade" if you want it. The zip with
**Install-Lucent.cmd** installs the same in a console window (it asks `y`/`n` for the extras). NVIDIA's own NR runtime runs on RTX 50 only; on RTX 40 NR uses the community build of NVIDIA's
runtime that Veyra ships, which is outside the terms NVIDIA licenses its files under, so the choice is yours.
Everything else, NVIDIA VFG included, works without it.

Then follow [the setup guide](docs/Lucent-Setup-Guide.txt): capture at 3840 x 2160 60 FPS NV12, the card's
Digital Audio Interface as sound input, HDCP off on a PS5, G-SYNC on, hardware-accelerated GPU scheduling on.

## Signed one-click updates (optional)

`bash tools/lucent/make-update-key.sh` makes an RSA-3072 key: put the private key in the repository secret
`UPDATE_SIGNING_KEY` and paste the printed public key into `include/veyra/Brand.h`. Releases are then signed by
the workflow and install from inside Lucent in one click. Without a key Lucent still finds new releases and opens
their page.

## Change the name

`python3 -B tools/lucent/rebrand.py --old Lucent --new "Your Name"` renames everything a user sees (strings,
the exe, the installer, the translations in all 14 languages) and leaves copyright lines, PushFPS's and Veyra's
credits and upstream links alone. Then `python3 -B scripts/i18n/extract.py --check` must say 0 missing.

## Checks you can run anywhere

```bash
python3 -B scripts/i18n/extract.py --check          # translations complete
python3 -B scripts/checks/protected_features.py     # every guarded feature still has its test
for t in tests/js/*_test.js; do node "$t"; done     # interface rules, LucentRig.js included
g++ -std=c++20 -Iinclude tests/unit/LucentHybridCpuTests.cpp -o /tmp/t && /tmp/t
g++ -std=c++20 -Iinclude tests/unit/PushCaptureAudioSuggestTests.cpp -o /tmp/t && /tmp/t
```

## Credits and licence

- **PushFPS** by DosukaSOL (https://github.com/DosukaSOL/PushFPS), GPL-3.0: the program Lucent is.
- **Veyra** by Likely7 (https://github.com/Likely7/Veyra-NRVideo), GPL-3.0: the engine under it.
- PushFlow runs **RIFE** (hzwer, MIT); ANR frame generation is by **Apex Compute** (not shipped).
- NVIDIA, RTX, DLSS and GeForce are trademarks of NVIDIA Corporation. Lucent is not made, endorsed or supported
  by NVIDIA, DosukaSOL or Likely7.

Lucent is free software under the GNU General Public License version 3 and comes with ABSOLUTELY NO WARRANTY.
[`NOTICE.md`](NOTICE.md) lists what Lucent changed and keeps PushFPS's notice; [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)
lists everything bundled or downloaded. Upstream's own README and developer notes are in
[`docs/upstream-pushfps/`](docs/upstream-pushfps/).
