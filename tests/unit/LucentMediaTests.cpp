// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's media gallery (include/veyra/LucentMedia.h): which files are shown, in what order, and the size line.
// Builds anywhere: g++ -std=c++20 -Iinclude tests/unit/LucentMediaTests.cpp
#include "veyra/LucentMedia.h"

#include <cstdio>
#include <string>
#include <vector>

using namespace lucent::media;

static int failures = 0;
static void check(bool ok, const std::string& what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str());
    if (!ok) ++failures;
}

static Entry e(const std::string& name, long long ms, long long bytes = 1000) {
    return {name, "C:\\Media\\" + name, ms, bytes, kindOf(name)};
}

int main() {
    check(kindOf("Lucent 2026-12-07 01-40-12.png") == Kind::Image, "a screenshot (PNG) is a picture");
    check(kindOf("HDR shot.JXR") == Kind::Image, "an HDR screenshot (JXR, any case) is a picture");
    check(kindOf("clip.jpeg") == Kind::Image && kindOf("a.webp") == Kind::Image, "JPEG and WebP are pictures");
    check(kindOf("Recording.mp4") == Kind::Video && kindOf("replay.MKV") == Kind::Video, "MP4 and MKV recordings are videos");
    check(kindOf("notes.txt") == Kind::None && kindOf("noextension") == Kind::None && kindOf("trailing.") == Kind::None, "other files are left out");
    check(kindOf("Recording.mp4.part") == Kind::None && kindOf("x.tmp.mp4") == Kind::None, "a recording still being written is left out");
    check(kindOf(".hidden.png") == Kind::None && kindOf("") == Kind::None, "hidden and empty names are left out");

    std::vector<Entry> all{e("old.png", 1000), e("notes.txt", 9000), e("new.mp4", 5000), e("b.png", 3000), e("a.png", 3000)};
    auto shown = arrange(all, 0);
    check(shown.size() == 4, "only pictures and videos are shown");
    check(shown.size() == 4 && shown[0].name == "new.mp4" && shown[3].name == "old.png", "newest first");
    check(shown.size() == 4 && shown[1].name == "a.png" && shown[2].name == "b.png", "equal times by name, so the order is stable");
    check(arrange(all, 2).size() == 2 && arrange(all, 2)[0].name == "new.mp4", "a limit keeps the newest");
    check(arrange({}, 10).empty(), "an empty folder shows nothing");

    check(sizeText(820 * 1024) == "820 KB", "KB");
    check(sizeText(1) == "1 KB" && sizeText(0) == "0 KB" && sizeText(-5) == "0 KB", "small and odd sizes");
    check(sizeText(4404019) == "4.2 MB", "MB with one decimal");
    check(sizeText(1395864371LL) == "1.3 GB", "GB with one decimal");

    std::printf("%s: %d failure(s)\n", failures ? "FAILED" : "ok", failures);
    return failures ? 1 : 0;
}
