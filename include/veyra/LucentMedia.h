// Lucent: the media gallery (LucentGallery.qml). Screenshots and recordings, newest first, from the folders Lucent
// saves them to. The choice of files and their order are pure (tests/unit/LucentMediaTests.cpp, also g++);
// the listing itself is LucentBridge::listMedia.
#pragma once

#include <algorithm>
#include <cctype>
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>

namespace lucent::media {

enum class Kind { None, Image, Video };

inline std::string lowerExtension(const std::string& name) {
    const auto dot = name.find_last_of('.');
    if (dot == std::string::npos || dot + 1 >= name.size()) return {};
    std::string ext = name.substr(dot + 1);
    for (auto& c : ext) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return ext;
}

// What Lucent saves (screenshots: PNG, JPEG, JXR for HDR; recordings and replays: MP4, MKV, MOV) and the usual
// picture and video files someone may have put beside them. Lucent's own temporary files are left out.
inline Kind kindOf(const std::string& name) {
    if (name.empty() || name.front() == '.' || name.find(".part") != std::string::npos || name.find(".tmp") != std::string::npos)
        return Kind::None;
    const std::string ext = lowerExtension(name);
    static const char* const images[] = {"png", "jpg", "jpeg", "bmp", "webp", "jxr", "avif"};
    static const char* const videos[] = {"mp4", "mkv", "mov", "webm", "avi", "ts"};
    for (const char* e : images) if (ext == e) return Kind::Image;
    for (const char* e : videos) if (ext == e) return Kind::Video;
    return Kind::None;
}

struct Entry {
    std::string name;       // file name
    std::string path;       // full path
    std::int64_t modified;  // ms since the epoch
    std::int64_t bytes;
    Kind kind;
};

// Newest first; equal times by name, so the order never changes between two listings of the same folder.
// At most `limit` entries (0: all).
inline std::vector<Entry> arrange(std::vector<Entry> entries, std::size_t limit) {
    entries.erase(std::remove_if(entries.begin(), entries.end(), [](const Entry& e) { return e.kind == Kind::None; }), entries.end());
    std::sort(entries.begin(), entries.end(), [](const Entry& a, const Entry& b) {
        return a.modified != b.modified ? a.modified > b.modified : a.name < b.name;
    });
    if (limit > 0 && entries.size() > limit) entries.resize(limit);
    return entries;
}

// "4.2 MB", "820 KB", "1.3 GB": the size line of a tile.
inline std::string sizeText(std::int64_t bytes) {
    if (bytes < 0) bytes = 0;
    const double kb = 1024.0, mb = kb * 1024.0, gb = mb * 1024.0;
    char buf[32];
    if (bytes >= static_cast<std::int64_t>(gb)) std::snprintf(buf, sizeof buf, "%.1f GB", bytes / gb);
    else if (bytes >= static_cast<std::int64_t>(mb)) std::snprintf(buf, sizeof buf, "%.1f MB", bytes / mb);
    else std::snprintf(buf, sizeof buf, "%lld KB", static_cast<long long>((bytes + 1023) / 1024));
    return buf;
}

}  // namespace lucent::media
