// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's ReShade switch (include/veyra/LucentReShade.h): when ReShade loads, and which of its files are made
// from Lucent's defaults the first time.
// Builds anywhere: g++ -std=c++20 -Iinclude tests/unit/LucentReShadeTests.cpp
#include "veyra/LucentReShade.h"

#include <cstdio>
#include <string>

using namespace lucent::reshade_setup;

static int failures = 0;
static void check(bool ok, const std::string& what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str());
    if (!ok) ++failures;
}

int main() {
    // decide(dllPresent, markerPresent, safeMode)
    check(decide(true, true, false) == Decision::Load, "switched on and present: load");
    check(decide(true, false, false) == Decision::Off, "present but switched off: off");
    check(decide(false, false, false) == Decision::Off, "neither: off (a zip without ReShade, never switched on)");
    check(decide(false, true, false) == Decision::Missing, "switched on, no ReShade64.dll: missing, not loaded");
    check(decide(true, true, true) == Decision::SafeMode, "safe mode keeps it out");
    check(decide(true, false, true) == Decision::Off, "safe mode and off: off");
    check(std::string(describe(Decision::Load)) == "load" && std::string(describe(Decision::Missing)) == "missing", "decisions are named for the log");

    // firstUseCopies(iniPresent, defaultIniPresent, presetPresent, defaultPresetPresent)
    auto first = firstUseCopies(false, true, false, true);
    check(first.size() == 2, "first use: both files made from the defaults");
    check(first.size() == 2 && first[0].first == kDefaultIni && first[0].second == kIni, "ReShade.ini from ReShade.default.ini");
    check(first.size() == 2 && first[1].first == kDefaultPreset && first[1].second == kPreset, "LucentPreset.ini from LucentPreset.default.ini");
    check(firstUseCopies(true, true, true, true).empty(), "the user's own files are never replaced (an update ships only the defaults)");
    check(firstUseCopies(true, true, false, true).size() == 1, "a removed preset comes back from its default");
    check(firstUseCopies(false, false, false, false).empty(), "no defaults: nothing to copy");

    // The names the package, Setup and main.cpp use.
    check(std::string(kFolder) == "reshade" && std::string(kDll) == "ReShade64.dll", "folder and DLL names");
    check(std::string(kMarker) == "Lucent-ReShade-on.txt", "the switch is a file Setup can write");
    check(std::string(kOverlayKeyName) == "End", "the overlay key is End (Home is Lucent's own)");
    check(versionText(6, 8, 0) == "6.8.0", "version text");

    std::printf("%s: %d failure(s)\n", failures ? "FAILED" : "ok", failures);
    return failures ? 1 : 0;
}
