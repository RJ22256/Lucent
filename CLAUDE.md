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
| First-start settings for this PC | `qml/Veyra/LucentRig.js` (pure, tested by `tests/js/lucent_rig_test.js` with Node), `qml/Veyra/LucentRigSetup.qml`, `Main.qml`, preference `lucentRigVersion` (raise `kVersion` when the plan changes) |
| P-cores for latency-critical threads | `include/veyra/HybridCpu.h`, `tests/unit/LucentHybridCpuTests.cpp` (`veyra_lucent_hybrid_cpu_tests`, also g++) |
| Capture card "Digital Audio Interface" sound | rule 3 in `include/veyra/source/PushCaptureAudioSuggest.h`, tests `tests/unit/PushCaptureAudioSuggestTests.cpp` |
| Setup guide shipped with releases | `docs/Lucent-Setup-Guide.txt` |

## Be honest about verification

Lucent's changes were checked with the repository's portable checks (translations, protected features, the
Node interface tests, the pure C++ tests built with g++) and syntax checks; they had not been compiled with MSVC
or run on a real card when written. Say what was built and run, and on which hardware, every time.
