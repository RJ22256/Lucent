// Lucent: ReShade inside Lucent (https://reshade.me, BSD-3-Clause, built from source by build-windows.yml).
//
// The release's `reshade` folder holds ReShade64.dll, its licence, Lucent's shader pack (Shaders\Lucent*.fx) and
// two defaults: ReShade.default.ini and LucentPreset.default.ini. Switched on (Settings, the Control Center, or
// the box in Lucent-Setup.exe), the folder also holds the marker file Lucent-ReShade-on.txt, and Lucent loads
// ReShade at startup: after its own window has drawn its first frame, before any source opens.
//
// Why then. ReShade only puts its effects on swap chains whose Direct3D device was created after it loaded. The
// window's device is made before, so the interface never gets effects and never takes ReShade's input; every
// picture session makes its device after, so the picture does. A window Qt opens later (the full screen bar)
// gets a ReShade runtime too: Lucent registers itself as a ReShade add-on and keeps effects and the overlay off
// every window but the picture's (LucentReShade.cpp).
//
// The first time it is switched on, ReShade.ini and LucentPreset.ini are made from the two defaults; after that
// they are the user's (ReShade writes them), and an update, which only copies the defaults again, keeps them.
//
// The decisions below are pure, tested by tests/unit/LucentReShadeTests.cpp (also with g++ on Linux).
#pragma once

#include <string>
#include <utility>
#include <vector>

namespace lucent::reshade_setup {

inline constexpr const char* kFolder = "reshade";
inline constexpr const char* kDll = "ReShade64.dll";
inline constexpr const char* kMarker = "Lucent-ReShade-on.txt";
inline constexpr const char* kIni = "ReShade.ini";
inline constexpr const char* kDefaultIni = "ReShade.default.ini";
inline constexpr const char* kPreset = "LucentPreset.ini";
inline constexpr const char* kDefaultPreset = "LucentPreset.default.ini";
// The overlay key: End. ReShade's own default (Home) is Lucent's full screen quick panel key, and End is
// reserved in Lucent's shortcut settings for this (Preferences.cpp).
inline constexpr const char* kOverlayKeyName = "End";

enum class Decision {
    Load,       // switched on and present: load it
    Off,        // present, switched off
    Missing,    // switched on, but this install has no ReShade64.dll (a zip made without it, or a removed file)
    SafeMode,   // --safe-mode: nothing optional loads this run
};

inline Decision decide(bool dllPresent, bool markerPresent, bool safeMode) {
    if (!markerPresent) return Decision::Off;
    if (safeMode) return Decision::SafeMode;
    if (!dllPresent) return Decision::Missing;
    return Decision::Load;
}

inline const char* describe(Decision d) {
    switch (d) {
    case Decision::Load: return "load";
    case Decision::Off: return "off";
    case Decision::Missing: return "missing";
    case Decision::SafeMode: return "safe-mode";
    }
    return "?";
}

// The files to make from the defaults before ReShade loads: (from, to) for each user file that is not there yet
// and whose default is. Names are relative to the reshade folder.
inline std::vector<std::pair<std::string, std::string>> firstUseCopies(bool iniPresent, bool defaultIniPresent,
                                                                        bool presetPresent, bool defaultPresetPresent) {
    std::vector<std::pair<std::string, std::string>> out;
    if (!iniPresent && defaultIniPresent) out.emplace_back(kDefaultIni, kIni);
    if (!presetPresent && defaultPresetPresent) out.emplace_back(kDefaultPreset, kPreset);
    return out;
}

// The version ReShade64.dll reports in its file version, as "6.8.0" (the build number is left out).
inline std::string versionText(unsigned major, unsigned minor, unsigned patch) {
    return std::to_string(major) + "." + std::to_string(minor) + "." + std::to_string(patch);
}

}  // namespace lucent::reshade_setup

#ifdef _WIN32
#include <filesystem>

namespace lucent::reshade_setup {

struct LoadResult {
    Decision decision = Decision::Off;
    bool loaded = false;        // ReShade64.dll is in the process
    bool addon = false;         // Lucent is registered as its add-on (effects only on the picture)
    std::string version;        // "6.8.0" when known
    std::string message;        // for the log and the Settings row
};

// Loads ReShade from <appDir>\reshade when it is switched on. `pictureWindow` is the native picture window (the
// only window ReShade's effects and overlay are kept on). Call once, on the GUI thread, after the main window has
// drawn a frame and before a source opens.
LoadResult loadIfEnabled(const std::filesystem::path& appDir, void* pictureWindow, bool safeMode);

// What loadIfEnabled did in this process (Decision::Off with loaded=false before it ran).
const LoadResult& lastResult();

}  // namespace lucent::reshade_setup
#endif
