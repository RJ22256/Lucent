// Lucent: loading ReShade and keeping it on the picture (include/veyra/LucentReShade.h says why it works).
#include "veyra/LucentReShade.h"

#include "veyra/Log.h"

#include <format>
#include <system_error>

#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <reshade.hpp>

namespace lucent::reshade_setup {
namespace {

LoadResult g_result;
HWND g_picture = nullptr;

bool isPicture(reshade::api::effect_runtime* runtime) {
    return runtime != nullptr && g_picture != nullptr && static_cast<HWND>(runtime->get_hwnd()) == g_picture;
}

// A ReShade runtime on any other window (Qt makes its device for a later window after ReShade loaded): no effects,
// no overlay, and its effect key cannot switch them on.
void onInitRuntime(reshade::api::effect_runtime* runtime) {
    if (isPicture(runtime)) {
        veyra::log::info("reshade", "effects on the picture's window");
        return;
    }
    runtime->set_effects_state(false);
    veyra::log::info("reshade", std::format("effects kept off another window ({})", runtime->get_hwnd()));
}
bool onOpenOverlay(reshade::api::effect_runtime* runtime, bool open, reshade::api::input_source) {
    return open && !isPicture(runtime);   // true: the overlay stays closed there
}
bool onSetEffectsState(reshade::api::effect_runtime* runtime, bool enabled) {
    return enabled && !isPicture(runtime);   // true: the state is not changed
}

std::string fileVersion(const std::filesystem::path& file) {
    DWORD dummy = 0;
    const DWORD size = GetFileVersionInfoSizeW(file.c_str(), &dummy);
    if (size == 0) return {};
    std::string data(size, '\0');
    if (!GetFileVersionInfoW(file.c_str(), 0, size, data.data())) return {};
    VS_FIXEDFILEINFO* info = nullptr;
    UINT len = 0;
    if (!VerQueryValueW(data.data(), L"\\", reinterpret_cast<LPVOID*>(&info), &len) || info == nullptr) return {};
    return versionText(HIWORD(info->dwFileVersionMS), LOWORD(info->dwFileVersionMS), HIWORD(info->dwFileVersionLS));
}

}  // namespace

const LoadResult& lastResult() { return g_result; }

LoadResult loadIfEnabled(const std::filesystem::path& appDir, void* pictureWindow, bool safeMode) {
    std::error_code ec;
    const auto folder = appDir / kFolder;
    const auto dll = folder / kDll;
    LoadResult r;
    r.decision = decide(std::filesystem::exists(dll, ec), std::filesystem::exists(folder / kMarker, ec), safeMode);
    if (std::filesystem::exists(dll, ec)) r.version = fileVersion(dll);
    if (r.decision != Decision::Load) {
        r.message = r.decision == Decision::Missing ? "switched on, but this install has no reshade\\ReShade64.dll"
                  : r.decision == Decision::SafeMode ? "switched on, left out in safe mode" : "off";
        veyra::log::info("reshade", std::format("not loaded: {} (version {})", r.message, r.version.empty() ? "-" : r.version));
        g_result = r;
        return r;
    }

    for (const auto& [from, to] : firstUseCopies(std::filesystem::exists(folder / kIni, ec), std::filesystem::exists(folder / kDefaultIni, ec),
                                                 std::filesystem::exists(folder / kPreset, ec), std::filesystem::exists(folder / kDefaultPreset, ec))) {
        std::filesystem::copy_file(folder / from, folder / to, std::filesystem::copy_options::skip_existing, ec);
        veyra::log::info("reshade", std::format("first use: {} from {}{}", to, from, ec ? " FAILED " + ec.message() : ""));
    }

    // ReShade's files (ReShade.ini, the presets, its log and shader cache) live in the reshade folder, not
    // beside Lucent.exe, where ReShade would otherwise look when it is not loaded as a proxy DLL.
    SetEnvironmentVariableW(L"RESHADE_BASE_PATH_OVERRIDE", folder.c_str());
    g_picture = static_cast<HWND>(pictureWindow);

    const HMODULE module = LoadLibraryW(dll.c_str());
    if (module == nullptr) {
        r.message = std::format("LoadLibrary failed (error {})", GetLastError());
        veyra::log::error("reshade", r.message);
        g_result = r;
        return r;
    }
    r.loaded = true;
    if (reshade::register_addon(GetModuleHandleW(nullptr), module)) {
        reshade::register_event<reshade::addon_event::init_effect_runtime>(&onInitRuntime);
        reshade::register_event<reshade::addon_event::reshade_open_overlay>(&onOpenOverlay);
        reshade::register_event<reshade::addon_event::reshade_set_effects_state>(&onSetEffectsState);
        r.addon = true;
    }
    r.message = r.addon ? std::format("ReShade {} loaded; overlay key {}", r.version, kOverlayKeyName)
                        : std::format("ReShade {} loaded, but Lucent could not register as its add-on: effects may also show on other windows", r.version);
    veyra::log::info("reshade", r.message);
    g_result = r;
    return r;
}

}  // namespace lucent::reshade_setup
