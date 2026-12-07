# Lucent — notes for Claude and other agents

Lucent is RJ22256's personal build of PushFPS 4.7.1 (DosukaSOL, GPL-3.0), which is built on Veyra (Likely7,
GPL-3.0): a capture card viewer with NVIDIA frame generation and NVIDIA NR, tuned for an RTX 4070 SUPER,
an i7-12700KF, 32 GB, a 4K60 capture card and a 144 Hz monitor. Repository: https://github.com/RJ22256/Lucent.

PushFPS's own developer notes are in `docs/upstream-pushfps/CLAUDE.md` (and Veyra's log in
`docs/upstream-pushfps/AGENTS.md`). Their engineering rules still hold here, read them before touching an area:
internal identifiers keep Veyra's names; every user-visible string is Simplified Chinese in `qsTr`/`tr` and
translated in `i18n/catalog.json` (run `python3 -B scripts/i18n/extract.py`, fill new entries, e.g. through
`tools/lucent/translations.json` + `tools/lucent/apply_translations.py`, then `extract.py --check` must say 0
missing); new QML files need a line in `qml/Veyra/qmldir`; never commit SDKs, vendor runtimes, models or user
data; licence notices and copyright lines stay. Their owner's instructions (release wording, who decides what)
are PushFPS's, not Lucent's.

## Lucent's own parts

| What | Where |
|---|---|
| Identity, links, update key, repository (`LUCENT_GITHUB_REPO`, passed by the build) | `include/veyra/Brand.h`, `CMakeLists.txt`, `.github/workflows/build-windows.yml` (Configure) |
| Renaming the product | `tools/lucent/rebrand.py` (string literals only in code; comments, copyright lines, "PushFPS Native", upstream links and PushFPS's credit strings are kept) |
| No PushFPS / PushFlow / Veyra names in the interface (1.1) | `tools/lucent/debrand.py` (78 strings, all languages; PushFlow is "Lucent Flow", PushFPS Native is "Native"); kept: the licence statement and the credits in Settings → About. New interface strings must not name them either |
| First-start settings for this PC | `qml/Veyra/LucentRig.js` (pure, tested by `tests/js/lucent_rig_test.js` with Node), `qml/Veyra/LucentRigSetup.qml`, `Main.qml`, preference `lucentRigVersion` (raise `kVersion` when the plan changes) |
| P-cores for latency-critical threads | `include/veyra/HybridCpu.h`, `tests/unit/LucentHybridCpuTests.cpp` (`veyra_lucent_hybrid_cpu_tests`, also g++) |
| Capture card "Digital Audio Interface" sound | rule 3 in `include/veyra/source/PushCaptureAudioSuggest.h`, tests `tests/unit/PushCaptureAudioSuggestTests.cpp` |
| Setup guide shipped with releases | `docs/Lucent-Setup-Guide.txt` |
| PS5-style design (`Theme.design === "ps5"`, the only one the app offers since 1.1; Theme still draws PushFPS's two for the component tests) | `qml/Veyra/LucentTopBar.qml`, `LucentSourceRow.qml`, `LucentControlCenter.qml`, `LucentGallery.qml`, `LucentWaves.qml`; `Theme.qml` (`ps5`), `Main.qml`, `HomePage.qml` (`ps5Layout`), `VBackdrop.qml`; images from `tools/lucent/make_ps5_backdrop.py`; tests `tests/qml/quick/tst_push_lucent.qml` |
| Noto Sans | `qml/Veyra/fonts` (OFL.txt), loaded by `Main.qml` (FontLoader) and `main.cpp` (QFontDatabase) |
| ReShade | `include/veyra/LucentReShade.h` (pure, `tests/unit/LucentReShadeTests.cpp`), `src/lucent/LucentReShade.cpp`, `reshade/` (shaders checked with ReShade's own FX parser), `third_party/reshade` (v6.8.0 headers), the build step and `RESHADE_TAG`/`RESHADE_COMMIT` in `build-windows.yml` |
| The interface's `lucent` object, gallery listing | `include/veyra/ui/LucentBridge.h`, `src/lucent/LucentBridge.cpp`, `include/veyra/LucentMedia.h` (`tests/unit/LucentMediaTests.cpp`) |
| Game tiles (a tile per quick setup game profile, own icon, started from its game preset; games lead the row) | `qml/Veyra/LucentGames.js` (pure, `tests/js/lucent_games_test.js`: icons, colours, presets, kept HUD areas), `LucentGameDialog.qml` (dialog key `lucent-game`, `--dialog "lucent-game:<name>"` for screenshots), `LucentSourceRow.qml`, `HomePage.qml` (`ps5Tiles`, `startGame`, `keepGameHud`, `gamePresets`), `LucentBridge::importGameIcon`/`removeGameIcon` (data folder's `game-icons`), preference `lucentGameTiles`; tests in `tst_push_lucent.qml`; screenshots L6-L9 with `tools/lucent/demo-icons` |
| README banner and screenshots | `tools/lucent/make_readme_banner.py`, `assets/readme/` (screenshots from `screenshots.yml`, made-up games only) |
| Lucent's runtime package (1.1: nothing downloaded from Veyra but the NR extra, fetched quietly by byte range on NVIDIA cards; a failed fetch installs without it) | `packaging/runtime/` (`make-runtime.ps1`, `runtime_zip.py`), `Install-Lucent.ps1` (`-RuntimeZip`, `Get-Extras`), `Lucent-runtime-extras.json` in the zip, the "Lucent runtime packages" step of `build-windows.yml`; `setup-check.yml` builds the real NVIDIA package and tests the extras in minutes |
| Lucent-Setup.exe | `packaging/setup/` (Inno Setup 6.7.1: `Lucent-Setup.iss` carries the NVIDIA runtime package, `build-setup.ps1`, `test-setup.ps1 -ExtrasManifest`), `.github/workflows/setup-check.yml` (minutes, a stand-in program) |

## Be honest about verification

Lucent's changes were checked with the repository's portable checks (translations, protected features, the
Node interface tests, the pure C++ tests built with g++) and syntax checks; they had not been compiled with MSVC
or run on a real card when written. Say what was built and run, and on which hardware, every time.
