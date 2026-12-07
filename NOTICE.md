# Lucent notice

Lucent: a capture card viewer with frame generation and NVIDIA NR, tuned for one PC.
Copyright (C) 2026 RJ22256.

Lucent is a **modified version of PushFPS** (https://github.com/DosukaSOL/PushFPS, version 4.7.1),
Copyright (C) 2026 DosukaSOL and the PushFPS contributors, which is itself a modified version of Veyra
(https://github.com/Likely7/Veyra-NRVideo), Copyright (C) Likely7 and the Veyra contributors.
PushFPS's own notice follows below, unchanged; its additional permission (section 7) for linking with the
NVIDIA, AMD and Intel SDKs applies to Lucent's own code in the same way.

## Modifications made for Lucent (GPL-3.0 section 5a), from 2026-12-06

- Product name, icon, badge logo, update channel and links: `include/veyra/Brand.h` (the GitHub repository is
  passed by the build: `LUCENT_GITHUB_REPO` in `CMakeLists.txt` and `build-windows.yml`), `assets/veyra.ico`,
  `qml/Veyra/pushfps-badge-logo.png`, and every user-visible string, the installer and the release scripts,
  renamed by `tools/lucent/rebrand.py` (translations in `i18n/catalog.json`).
- Signed updates: PushFPS's public key removed (`kUpdatePublicKeyPem` empty until Lucent has its own); the update
  tests' fixtures made again under Lucent's names with a new throwaway key (`tests/data/update`).
- The virtual camera's own CLSID (`src/virtualcam/virtualcam-guid.h`), so it never replaces PushFPS's.
- First-start settings for an RTX 40 card, a 4K60 capture card and a 144 Hz screen: `qml/Veyra/LucentRig.js`,
  `qml/Veyra/LucentRigSetup.qml`, `Main.qml`, preference `lucentRigVersion` (`src/ui/bridge/Preferences.cpp`),
  tests `tests/js/lucent_rig_test.js`.
- Performance-core placement on hybrid CPUs: `include/veyra/HybridCpu.h`, called from `EngineController.cpp`,
  `CaptureCardSource.cpp`, `MagewellCapture.cpp`, `VfgBackend.cpp`; tests `tests/unit/LucentHybridCpuTests.cpp`.
- A capture card's "Digital Audio Interface" as its sound input: `include/veyra/source/PushCaptureAudioSuggest.h`
  (rule 3), tests in `tests/unit/PushCaptureAudioSuggestTests.cpp`.
- About page credits (Lucent, PushFPS, Veyra) and the licence notice: `qml/Veyra/SettingsPage.qml`.
- Installer: PushFPS Native left out unless asked for; the experimental-extras question says what NVIDIA NR on
  RTX 40 needs (`packaging/Install-Lucent.ps1`).
- Workflows: the website, preview, translation and upstream-inspection workflows removed; the hybrid CPU test
  added to `build-windows.yml`; test builds numbered `1.0.0-lucent.<run>`.
- Documents: `README.md`, `docs/Lucent-Setup-Guide.txt`, `CLAUDE.md`; PushFPS's README and developer notes moved to
  `docs/upstream-pushfps/`; the PushFPS website and promotional video removed.

- The PS5-style design (from 2026-12-07): `qml/Veyra/LucentTopBar.qml`, `LucentSourceRow.qml`, `LucentControlCenter.qml`,
  `LucentGallery.qml`, `LucentWaves.qml`, the backdrop images (`tools/lucent/make_ps5_backdrop.py`), and changes to
  `Theme.qml`, `Main.qml`, `HomePage.qml`, `VBackdrop.qml`, `PushSidebar.qml`, `SettingsPage.qml`, `PushAppearanceDialog.qml`.
- ReShade inside Lucent: `include/veyra/LucentReShade.h`, `src/lucent/LucentReShade.cpp`, the shader pack and defaults in
  `reshade/`, the build step in `.github/workflows/build-windows.yml`; the gallery listing and the interface's `lucent`
  object: `include/veyra/LucentMedia.h`, `include/veyra/ui/LucentBridge.h`, `src/lucent/LucentBridge.cpp`; `main.cpp`.
- Lucent-Setup.exe: `packaging/setup/`.
- Lucent's runtime packages (from 1.1, 2026-12-07; `packaging/runtime/`): Lucent's release and Lucent-Setup.exe carry
  the files of Veyra's official runtime package (Qt, FFmpeg and the graphics vendors' redistributable runtimes, each
  with the licence texts the package ships in its `licenses` folder), repackaged by the release build without Veyra's
  launcher and updater and without the experimental extras. Any corresponding-source archive Veyra's release publishes
  for that package is attached to Lucent's release unchanged; Veyra 2.2.1's release publishes none, and the sources
  and build recipes of the package's (L)GPL parts are the ones THIRD_PARTY_NOTICES.md lists (FFmpeg: the vcpkg port
  at the pinned commit with the patches in `scripts/ffmpeg/`). The experimental extras (community builds
  of NVIDIA files, outside NVIDIA's licence) are not redistributed by Lucent: on an NVIDIA card the installer fetches
  them from Veyra's release during the install (as PushFPS's installer brought Veyra's whole package), each file
  checked against a pinned SHA-256; `/NVIDIANR=0` (Setup) or `-ExperimentalExtras No` leaves them out.
- No PushFPS, PushFlow or Veyra names in the interface (from 1.1; `tools/lucent/debrand.py`); the licence statement
  and the credits in Settings → About stay. Only the PS5-style design is offered.
- Game tiles (from 2026-12-07): `qml/Veyra/LucentGames.js`, `LucentGameDialog.qml`, changes to `LucentSourceRow.qml`,
  `HomePage.qml`, `DialogHost.qml`, `Main.qml`, `Theme.qml`, `LucentBridge` (icon import) and `Preferences.cpp`
  (preference `lucentGameTiles`); tests `tests/js/lucent_games_test.js`, `tests/qml/quick/tst_push_lucent.qml`; the
  screenshots' made-up icons (`tools/lucent/make_demo_icons.py`) and the README banner (`tools/lucent/make_readme_banner.py`).

Third-party parts Lucent adds:

- **ReShade** 6.8.0 (https://github.com/crosire/reshade), Copyright 2014 Patrick Mours, BSD 3-Clause: built from
  source for the release's `reshade` folder (with its licence as `ReShade-LICENSE.md`); its add-on headers are in
  `third_party/reshade` (BSD 3-Clause or MIT).
- **Noto Sans** (https://github.com/notofonts/latin-greek-cyrillic), Copyright 2022 The Noto Project Authors,
  SIL Open Font License 1.1: `qml/Veyra/fonts` with `OFL.txt`.
- **Inno Setup** 6.7.1 (https://jrsoftware.org/isinfo.php) builds Lucent-Setup.exe; its setup program is under the
  Inno Setup License.

The complete, dated list of Lucent's changes is the Git history of https://github.com/RJ22256/Lucent.

---

# PushFPS notice

PushFPS: console frame generation from a capture card.
Copyright (C) 2026 DosukaSOL and the PushFPS contributors.

PushFPS is a **modified version of Veyra** (https://github.com/Likely7/Veyra-NRVideo),
Copyright (C) Likely7 and the Veyra contributors.

## Modifications (GPL-3.0 section 5a)

PushFPS was forked from Veyra on **2026-11-12** and has been modified by the PushFPS contributors since
then (latest change: see the date of the newest commit). The modifications, in short:

- Product name, logo, icon, update channel and links (`include/veyra/Brand.h` and the files that use it).
- Interface: quick setup with console and game profiles, home screen layout, row layout and theme
  (`qml/Veyra/PushQuickSetup.qml`, `HomePage.qml`, `VRow.qml`, `Theme.qml`, `ProPage.qml`, `TopDock.qml`
  and others), with their translations in `i18n/catalog.json`.
- Builds without the NVIDIA Optical Flow SDK (`src/ngx/NvOfSessionUnavailable.cpp`); release builds with the
  SDK's headers from a private secret compile Veyra's own NVIDIA optical flow code unchanged.
- Windows installer and release packaging (`packaging/`), build and test workflows (`.github/workflows/`).
- OBS Studio plugin (`obs-plugin/`).
- Picture & sound editor, sound profiles and the saved-recording card (`qml/Veyra/PushPicture.qml`,
  `PushSoundProfile.qml`, `PushRecordingSaved.qml`, `src/sink/SoundProfile.cpp`).
- NVIDIA Image Scaling as a super-resolution choice (`src/pipeline/NisPass.cpp`, `shaders/Nis*.hlsl`).
- Optimise for my PC, game presets, latency readout, Discord sharing and the capture card list
  (`include/veyra/engine/PushBenchmarkProbe.h`, `src/ui/bridge/PushFps.cpp`, `qml/Veyra/PushOptimizeDialog.qml`,
  `PushGamePresetsDialog.qml`, `PushGamePresets.js`, `PushLatencyBadge.qml`, `PushCaptureCards.js`).
- ANR frame generation as in Veyra 2.1.6: no ANR file ships; usable once the user adds ANR's own files.

The complete, dated list of changes is the Git history of https://github.com/DosukaSOL/PushFPS, starting
after Veyra's commit that PushFPS was forked from.

## License

PushFPS is free software: you can redistribute it and/or modify it under the terms of the GNU General
Public License version 3 as published by the Free Software Foundation (see [LICENSE](LICENSE)). The files
written for PushFPS are additionally available under any later version of that license.

PushFPS is distributed in the hope that it will be useful, but **WITHOUT ANY WARRANTY**; without even the
implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
for more details.

PushFPS release builds (from 2.4.0) include Veyra's streaming sources:

- **PS5 Remote Play** compiles [chiaki-ng](https://github.com/streetpea/chiaki-ng) at
  `0e16950165f06e5c3291537c2eeba6e852be7120` with Veyra's two patches (`scripts/remoteplay/patches`). That part
  is also under the AGPL-3.0 with the upstream OpenSSL exception; see [licenses/remoteplay](licenses/remoteplay).
- **PC streaming** compiles [moonlight-common-c](https://github.com/moonlight-stream/moonlight-common-c) (GPL-3.0)
  at `f900dd4767759c7b9d0e93bcea666b55c69ea62f` with its pinned ENet and nanors (MIT).
- **Xbox streaming** links [libdatachannel](https://github.com/paullouisageneau/libdatachannel) (MPL-2.0) and its
  dependencies, built by vcpkg with Veyra's libjuice overlay (`scripts/xbox/vcpkg-overlay`).

The static libraries (OpenSSL, Opus, SDL3, curl, json-c, libevent, miniupnpc, nanopb, Jerasure, gf-complete,
libjuice, usrsctp, libsrtp, plog, nlohmann-json) come from vcpkg at the commit pinned in the build workflow. Each
release attaches a *streaming-source* archive with the exact sources and recipes used; their notices are in
[licenses](licenses) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Additional permission under GNU GPL version 3 section 7

This permission is given by the copyright holders of the parts written for PushFPS (DosukaSOL and the
PushFPS contributors). It applies to those parts only; it does not change the terms of the parts written
by Veyra's authors (see below).

If you modify PushFPS, or any covered work, by linking or combining it with any of the following, containing
parts covered by the terms of their own licenses: the NVIDIA RTX SDKs (DLSS SDK and NGX SDK), the NVIDIA
Video Effects and Video Frame Generation SDKs, the NVIDIA Optical Flow SDK, the NVIDIA CUDA driver API
headers, the Intel XeSS SDK, the AMD FidelityFX SDK, Microsoft DirectML (used by PushFlow through ONNX Runtime),
or the unmodified runtime libraries and models these SDKs provide (together, "the SDKs"), the licensors of PushFPS grant you additional permission to convey the
resulting work. Corresponding Source for a non-source form of such a combination does not need to include
the source code of the parts of the SDKs used, but shall include the source code of PushFPS. The SDKs remain
under their own licenses, and nothing here places them under the GPL.

**Veyra's code.** PushFPS.exe also contains code written by Veyra's authors, which they license under
GPL-3.0. Veyra's author builds and distributes Veyra with the same SDKs, and PushFPS distributes the same
combination. A permission like the one above for Veyra's code can only come from Veyra's copyright holders.

## NVIDIA SDK attribution

PushFPS.exe incorporates the NVIDIA DLSS SDK and NGX SDK (version 310.7.0) under the NVIDIA RTX SDKs License,
whose text is in `licenses/sdk` of every release. NVIDIA, NVIDIA RTX and DLSS are trademarks of NVIDIA
Corporation. PushFPS is not sponsored or endorsed by NVIDIA. The app shows this attribution under
*Settings, About*.

PushFPS also includes the shader source of the NVIDIA Image Scaling SDK 1.0.3 (Copyright (c) 2022 NVIDIA
CORPORATION & AFFILIATES) under the MIT License, in `third_party/nis`; the licence text is
`licenses/NVIDIA_Image_Scaling_SDK_MIT.txt`.

## What the installer leaves out by default

The installer downloads Veyra's runtime package from Veyra's own release. By default it installs only files
that may be passed on under their vendors' terms:

- Files that say they are from NVIDIA but are not originals with a valid NVIDIA signature (the
  community-modified DLSS build that AI picture enhancement runs on with NVIDIA RTX cards; the app lists it
  as "RTX 20–50") are not installed.
- On AMD installs, the AI enhancement runtimes that run NVIDIA's model on Radeon cards
  (`runtime\amd-nr-rdna3`, `runtime\amd-nr`) are not installed: NVIDIA licenses its DLSS runtimes for
  systems with NVIDIA graphics only. FSR and XeSS frame generation are not affected.

Nothing is removed from PushFPS or Veyra: the installer offers these "experimental extras" with a yes/no
question (default no), or installs them with `Install-PushFPS.cmd -ExperimentalExtras Yes`. A user who
chooses them gets them straight from Veyra's package, on their own decision; PushFPS does not host them.
The installer lists what it left out in `PushFPS-VERSION.txt` in the install folder. CI checks that default
installs contain no such file and that the opt-in installs them. `.github/workflows/audit-runtime.yml`
produces a full report of the runtime package (publisher, version and signature of every program file).

## Source code

The Corresponding Source of every PushFPS release is the Git tag of the same name in
https://github.com/DosukaSOL/PushFPS. The build recipe (exact dependency versions and commands) is
`.github/workflows/build-windows.yml` in that tag; the OBS plugin is built by the `obs-plugin` job of the
same workflow.

## Third-party components

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the [licenses](licenses) folder. Vendor SDKs
(NVIDIA DLSS, Intel XeSS, AMD FidelityFX) are downloaded at build time from their publishers under their
own licenses and are not part of this repository. The runtime package the installer downloads is
distributed by Veyra's author from Veyra's GitHub releases; PushFPS does not rehost it.
