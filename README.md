<p align="center">
  <img src="assets/readme/lucent-banner.png" alt="Lucent: the capture card viewer that plays like a console" width="100%">
</p>

<p align="center">
  <a href="https://github.com/RJ22256/Lucent/releases/latest"><img src="https://img.shields.io/github/v/release/RJ22256/Lucent?style=for-the-badge&label=Download&color=2F6BFF&logo=windows&logoColor=white" alt="Download the latest release"></a>
  <a href="https://github.com/RJ22256/Lucent/actions/workflows/build-windows.yml"><img src="https://img.shields.io/github/actions/workflow/status/RJ22256/Lucent/build-windows.yml?branch=main&style=for-the-badge&label=build&color=1F2A44" alt="Build status"></a>
  <img src="https://img.shields.io/badge/Windows-11-1F2A44?style=for-the-badge" alt="Windows 11">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-GPL--3.0-1F2A44?style=for-the-badge" alt="GPL-3.0"></a>
</p>

<p align="center">
  <b>Play your console through a capture card at up to 120 FPS</b>, with NVIDIA frame generation,<br>
  NVIDIA's AI picture enhancement and ReShade, in a home screen that feels like a console's.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#features">Features</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="docs/Lucent-Setup-Guide.txt">Setup guide</a> ·
  <a href="#build-it-yourself">Build it</a> ·
  <a href="#credits-and-licence">Credits</a>
</p>

<br>

<p align="center">
  <img src="assets/readme/home-game-tiles.png" alt="Lucent's home screen: a row of tiles with the capture card and four games, each with its own icon" width="92%">
</p>

## Features

<table>
  <tr>
    <td width="33%" valign="top">
      <h3>🎮 Console-style home</h3>
      Your games first in a row of big rounded tiles with a white focus ring, a deep blue backdrop with moving
      ribbons of light, and the <b>Noto Sans</b> font. Mouse, arrow keys or Enter, like a console.
    </td>
    <td width="33%" valign="top">
      <h3>🖼️ Game tiles</h3>
      One tile per game, with <b>your own icon</b> (any PNG or JPEG) or its initials in a colour. Press it and
      the game starts on <b>its preset</b> (GTA VI, Switch games, genre presets or your own): frame rate, frame
      generation and HUD areas. What you change while playing is kept with the game.
    </td>
    <td width="33%" valign="top">
      <h3>⚡ Frame generation</h3>
      NVIDIA Video Frame Generation takes a 30 FPS game to <b>120 FPS</b>, an even 4X inside a 144 Hz
      G-SYNC range. DLSS frame generation and Lucent Flow (RIFE, any DirectX 12 card) are there too.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>✨ NVIDIA NR</h3>
      NVIDIA's AI picture enhancement on the console picture, worked out at 1080p on a 4K signal so an
      RTX 4070 SUPER keeps room for frame generation.
    </td>
    <td valign="top">
      <h3>🎨 ReShade 6.8</h3>
      Built from source, with Lucent's own Sharpen, Colour, Film and CRT effects and room for any shader pack.
      On the game picture only, never on the menus. <b>End</b> opens its menu.
    </td>
    <td valign="top">
      <h3>🎛️ Control Center</h3>
      Press <b>F1</b> for frame generation, AI enhancement, ReShade, the latency readout, recording, a
      screenshot, full screen, the gallery, Settings and the volume, over the picture.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>📸 Gallery</h3>
      Screenshots and recordings in a grid, newest first: open them, show them in their folder, or move
      them to the Recycle Bin.
    </td>
    <td valign="top">
      <h3>🚀 Tuned for the PC</h3>
      Latency-critical threads run on the i7-12700KF's P-cores and opt out of Windows power throttling. The
      first start sets everything up for an RTX 40 card, once; all of it stays changeable.
    </td>
    <td valign="top">
      <h3>📦 A real installer</h3>
      <code>Lucent-Setup.exe</code> has everything inside and asks almost nothing: pick a folder and it
      installs, NVIDIA NR included, makes the shortcuts, and uninstalls from <i>Settings → Apps</i>.
    </td>
  </tr>
</table>

Also inside: Quick setup, Optimise for my PC, Live HUD Lock, Crosshair Hold, recording, instant replay,
streaming, an OBS Studio plugin, PS5 Remote Play and more.

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="assets/readme/control-center.png" alt="The Control Center over the home screen"></td>
    <td width="50%"><img src="assets/readme/game-editor.png" alt="Adding a game: name, icon and colour"></td>
  </tr>
  <tr>
    <td align="center"><b>Control Center</b> (F1): everything you change while playing</td>
    <td align="center"><b>Add a game</b>: a name, your own icon or a colour</td>
  </tr>
  <tr>
    <td><img src="assets/readme/gallery.png" alt="The gallery"></td>
    <td><img src="assets/readme/settings-reshade.png" alt="ReShade in Settings"></td>
  </tr>
  <tr>
    <td align="center"><b>Gallery</b>: screenshots and recordings</td>
    <td align="center"><b>ReShade</b>: on or off, its folder, its key</td>
  </tr>
</table>

<sub>Taken by the <a href=".github/workflows/screenshots.yml">screenshots workflow</a> on a Windows runner with no
graphics card, so nothing is playing and NVIDIA's features show as unavailable. The games and their icons are
made up.</sub>

## Install

1. **Download** [`Lucent-Setup-<version>.exe`](https://github.com/RJ22256/Lucent/releases/latest) from the latest
   release. Windows may warn that it is not code signed: *More info → Run anyway*.
2. **Run it.** It installs to `%LOCALAPPDATA%\Programs\Lucent` with Start menu and desktop shortcuts. Everything
   is inside Setup except NVIDIA NR's runtime file for RTX 20/30/40 cards, which it downloads on its own during the
   install (see the note below).
   - Tick **ReShade** if you want it. You can switch it later in Settings or the Control Center.
3. **Follow [the setup guide](docs/Lucent-Setup-Guide.txt)**: capture at 3840 × 2160 60 FPS NV12, the card's
   Digital Audio Interface as its sound, HDCP off on a PS5, G-SYNC on, hardware-accelerated GPU scheduling on.

Prefer a zip? Each release also has `Lucent-<version>-win64.zip` with **Install-Lucent.cmd**, which installs the
same in a console window and downloads the runtime package for your card (`Lucent-Runtime-NVIDIA` or `-AMD`)
from the same release.

> [!NOTE]
> NVIDIA's own NR runtime runs on RTX 50 cards only. On RTX 40, NR uses a community build of NVIDIA's runtime,
> which is outside the terms NVIDIA licenses its files under, so Lucent doesn't carry it: Setup downloads that one
> file (about 200 MB) from where it's published (Veyra's GitHub release) and checks it, as PushFPS's installer
> brought it with Veyra's whole package. To leave it out, run `Lucent-Setup.exe /NVIDIANR=0`; everything else,
> NVIDIA VFG included, works without it.

### What you need

| | Set up for | Minimum |
|---|---|---|
| **Graphics** | GeForce RTX 4070 SUPER (12 GB) | Any DirectX 12 card for Lucent Flow (2× to 4×) and FSR (2×); NVIDIA RTX 30 or newer for NVIDIA's methods |
| **Capture card** | 4K60 capture with passthrough | Any card Windows shows as a camera that sends 1080p60 uncompressed |
| **Connection** | USB 3.2 Gen 2 or PCIe | A USB 3 port directly on the PC (no hub) |
| **Display** | 144 Hz with G-SYNC | Any; frame generation aims at what your monitor can show |
| **Processor and memory** | Core i7-12700KF, 32 GB | No stated minimum; the P-core placement only applies on Intel's hybrid CPUs |
| **System** | Windows 11 | Windows 11 64-bit with DirectX 12 |

<details>
<summary><b>What the first start sets up, and why</b></summary>

<br>

On an RTX 40 card, once, Lucent sets:

- **NVIDIA VFG (Medium) at 4X** from a 30 FPS game to **120 FPS**, an even multiple inside a 144 Hz G-SYNC range;
- smooth frame pacing, automatic duplicate removal and **Live HUD Lock**;
- **NVIDIA NR** worked out at 1080p on the 4K picture (full 4K is about four times the work, and 12 GB also holds
  VFG's 4K buffers);
- NVIDIA low latency and the fullscreen video-memory guard.

Every value and the reason for it is in [`qml/Veyra/LucentRig.js`](qml/Veyra/LucentRig.js); all of it stays
changeable.

</details>

<details>
<summary><b>What else Lucent changes</b></summary>

<br>

| | |
|---|---|
| **Performance cores** | The capture callback, the graph that runs NR and frame generation, and VFG's submission thread ask Windows for the P-cores (`SetThreadSelectedCpuSets`) and opt out of EcoQoS, so a window behind others never slows them. `LUCENT_PCORE_PIN=0` turns it off. [`HybridCpu.h`](include/veyra/HybridCpu.h) |
| **Laptops** | On a laptop with two GPUs, Lucent asks the NVIDIA or AMD driver for the discrete one. |
| **Capture card sound** | A card whose name says nothing ("USB3.0 Capture", "Cam Link 4K", "4K X") gets its own *Digital Audio Interface* as its sound input, never a microphone or another card's. [`PushCaptureAudioSuggest.h`](include/veyra/source/PushCaptureAudioSuggest.h) |
| **Its own identity** | Lucent.exe, its own install folder, settings, shortcuts, icon and virtual camera: it installs beside PushFPS or Veyra without touching them. |
| **Its own updates** | Lucent checks this repository's releases, with one-click signed updates once a key is set up (below). |

Native, DosukaSOL's optional package for single-player PC games, is not offered by the installer unless asked for:
Lucent is a capture card viewer.

</details>

## Build it yourself

The Windows build runs on GitHub Actions, so you need no tools on your PC. The workflow
([`build-windows.yml`](.github/workflows/build-windows.yml)) fetches every dependency from its official source at a
pinned version (Qt 6.8.3, FFmpeg through vcpkg, the DLSS SDK headers, the CUDA headers for VFG, XeSS,
FidelityFX, ONNX Runtime with DirectML, ReShade), builds `Lucent.exe`, runs the tests, makes Lucent's runtime
packages from Veyra's official one ([`packaging/runtime`](packaging/runtime)) and packages the setup program and
the zip.

<details>
<summary><b>Steps</b></summary>

<br>

1. Push to `main`: every push builds a test version (`1.0.0-lucent.<run>`), under the run's *Artifacts*. The first
   run takes about one and a half to two hours (FFmpeg alone is about 25 minutes; later runs reuse it from the
   cache).
2. For a release: *Actions → build-windows → Run workflow* with `release_tag` = `v1.0.1` (or push that tag).
   `Lucent-Setup-<version>.exe`, the zip, their checksums and the setup guide appear under *Releases*.
3. Optional, NVIDIA optical flow: the repository secret `NVOF_SDK_HEADERS` (base64 of a zip with
   `nvOpticalFlowCommon.h` and `nvOpticalFlowD3D12.h` from your own NVIDIA Optical Flow SDK download). Without it
   AMD's FidelityFX optical flow is used; NVIDIA VFG needs neither.

Public repositories build for free. A private one counts the Windows minutes against your plan.

</details>

<details>
<summary><b>Signed one-click updates</b></summary>

<br>

`bash tools/lucent/make-update-key.sh` makes an RSA-3072 key: put the private key in the repository secret
`UPDATE_SIGNING_KEY` and paste the printed public key into `include/veyra/Brand.h`. Releases are then signed by the
workflow and install from inside Lucent in one click. Without a key, Lucent still finds new releases and opens
their page.

</details>

<details>
<summary><b>Rename it</b></summary>

<br>

`python3 -B tools/lucent/rebrand.py --old Lucent --new "Your Name"` renames everything a user sees (strings, the
exe, the installer, the translations in all 14 languages) and leaves copyright lines, PushFPS's and Veyra's
credits and upstream links alone. Then `python3 -B scripts/i18n/extract.py --check` must say 0 missing.

</details>

<details>
<summary><b>Checks you can run anywhere</b></summary>

<br>

```bash
python3 -B scripts/i18n/extract.py --check          # translations complete
python3 -B scripts/checks/protected_features.py     # every guarded feature still has its test
for t in tests/js/*_test.js; do node "$t"; done     # interface rules: LucentRig.js, LucentGames.js and more
g++ -std=c++20 -Iinclude tests/unit/LucentHybridCpuTests.cpp -o /tmp/t && /tmp/t
g++ -std=c++20 -Iinclude tests/unit/LucentReShadeTests.cpp -o /tmp/t && /tmp/t
```

</details>

## Credits and licence

Lucent is a personal build of **[PushFPS](https://github.com/DosukaSOL/PushFPS)** 4.7.1 by DosukaSOL, which is built
on **[Veyra](https://github.com/Likely7/Veyra-NRVideo)** by Likely7. The engine is theirs: capture, NVIDIA Video
Frame Generation, DLSS frame generation, the RIFE frame generation (Lucent Flow), NVIDIA NR, RTX Video Super Resolution, HDR, recording and the
rest. Lucent adds its own interface, game tiles, ReShade, the installer and the tuning above; its runtime
package is Veyra's, repackaged (see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)).

- **ReShade** by crosire (BSD-3-Clause), built from source by the release workflow.
- **Noto Sans** (SIL Open Font License 1.1), shipped in [`qml/Veyra/fonts`](qml/Veyra/fonts).
- **Inno Setup** by Jordan Russell and Martijn Laan makes the setup program.
- Lucent Flow runs **RIFE** (hzwer, MIT); ANR frame generation is by **Apex Compute** (not shipped).
- NVIDIA, RTX, DLSS, G-SYNC and GeForce are trademarks of NVIDIA Corporation. PlayStation is a trademark of Sony
  Interactive Entertainment. Lucent is not made, endorsed or supported by NVIDIA, Sony, DosukaSOL or Likely7.

Lucent is free software under the [GNU General Public License version 3](LICENSE) and comes with ABSOLUTELY NO
WARRANTY. [`NOTICE.md`](NOTICE.md) lists what Lucent changed and keeps PushFPS's notice;
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) lists everything bundled or downloaded. Upstream's own README and
developer notes are in [`docs/upstream-pushfps/`](docs/upstream-pushfps/).
