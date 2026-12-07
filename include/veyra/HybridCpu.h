#pragma once
// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent: the latency-critical threads run on the performance cores of a hybrid CPU.
//
// An Intel Core i7-12700KF has 8 performance cores (16 threads with Hyper-Threading) and 4 efficiency
// cores. Windows 11's Thread Director usually keeps a foreground program's busy threads on the P-cores,
// but not always: a window that loses focus or is covered (a second monitor, a game guide in a browser)
// can be treated as background, and Windows 10 has no Thread Director at all. A capture callback, the
// graph owner or the VFG submission thread that lands on an E-core takes longer per frame, which shows
// as a late real frame or a dropped generated one: frame generation has a fixed budget per pair.
//
// So those threads (and only those) ask Windows for the P-cores with SetThreadSelectedCpuSets, the
// documented "soft affinity" for this: Windows still moves the thread if those cores are unavailable,
// and everything else (the interface, recording, the encoder, background work) stays free to use the
// E-cores. A CPU whose cores are all of one class (not hybrid) is left exactly as it was.
//
// LUCENT_PCORE_PIN=0 (environment) turns it off for a run, to compare.
//
// The parsing and the choice of cores are plain functions (unit tested on any OS:
// tests/unit/LucentHybridCpuTests.cpp); only the two Windows calls are Windows-only, and both are
// looked up at run time, so the program still starts on a Windows without them.

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <string_view>
#include <vector>

namespace veyra::cpu {

struct CpuSetInfo {
    uint32_t id = 0;
    uint8_t efficiencyClass = 0;   // higher = faster cores (Windows: P-cores > E-cores on hybrid CPUs)
    uint8_t coreIndex = 0;
    bool allocatedElsewhere = false;   // reserved for another process: never asked for
};

// SYSTEM_CPU_SET_INFORMATION as GetSystemCpuSetInformation returns it, read by offset so the layout is
// checked here and not taken from whichever SDK header is installed:
//   0 Size (DWORD)  4 Type (0 = CpuSetInformation)  8 Id  12 Group  14 LogicalProcessorIndex
//   15 CoreIndex  16 LastLevelCacheIndex  17 NumaNodeIndex  18 EfficiencyClass
//   19 flags (bit0 Parked, bit1 Allocated, bit2 AllocatedToTargetProcess, bit3 RealTime)
// Entries follow each other by their own Size; a size that does not fit ends the walk.
inline std::vector<CpuSetInfo> parseCpuSets(const uint8_t* data, size_t bytes) {
    std::vector<CpuSetInfo> out;
    size_t at = 0;
    while (data && at + 20 <= bytes) {
        uint32_t size = 0, type = 0;
        std::memcpy(&size, data + at, 4);
        std::memcpy(&type, data + at + 4, 4);
        if (size < 20 || at + size > bytes) break;
        if (type == 0) {
            CpuSetInfo s;
            std::memcpy(&s.id, data + at + 8, 4);
            s.coreIndex = data[at + 15];
            s.efficiencyClass = data[at + 18];
            const uint8_t flags = data[at + 19];
            const bool allocated = (flags & 0x2) != 0, toUs = (flags & 0x4) != 0;
            s.allocatedElsewhere = allocated && !toUs;
            out.push_back(s);
        }
        at += size;
    }
    return out;
}

// The CPU sets of the fastest class, or nothing when there is nothing to choose: every set of one
// class (not a hybrid CPU), or fewer than two usable sets of the fastest one.
inline std::vector<uint32_t> performanceSetIds(const std::vector<CpuSetInfo>& sets) {
    if (sets.empty()) return {};
    uint8_t lowest = 255, highest = 0;
    for (const auto& s : sets) {
        if (s.efficiencyClass < lowest) lowest = s.efficiencyClass;
        if (s.efficiencyClass > highest) highest = s.efficiencyClass;
    }
    if (lowest == highest) return {};
    std::vector<uint32_t> ids;
    for (const auto& s : sets)
        if (s.efficiencyClass == highest && !s.allocatedElsewhere) ids.push_back(s.id);
    if (ids.size() < 2) return {};
    return ids;
}

// LUCENT_PCORE_PIN: unset or anything else = on; "0", "off", "false", "no" = off.
inline bool pinningSwitchedOff(std::string_view value) {
    return value == "0" || value == "off" || value == "OFF" || value == "false" || value == "no";
}

}  // namespace veyra::cpu

#ifdef _WIN32
#include <format>
#include "veyra/Log.h"
#include <windows.h>

namespace veyra::cpu {
namespace detail {
using GetSetsFn = BOOL(WINAPI*)(void*, ULONG, PULONG, HANDLE, ULONG);
using SelectSetsFn = BOOL(WINAPI*)(HANDLE, const ULONG*, ULONG);

inline SelectSetsFn selectSets() {
    static const auto fn = reinterpret_cast<SelectSetsFn>(GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetThreadSelectedCpuSets"));
    return fn;
}

inline bool switchedOff() {
    char value[16]{};
    const DWORD n = GetEnvironmentVariableA("LUCENT_PCORE_PIN", value, DWORD(sizeof(value)));
    return n > 0 && n < sizeof(value) && pinningSwitchedOff(std::string_view(value, n));
}

// Asked once a run: the CPU sets of this machine do not change while it runs.
inline const std::vector<uint32_t>& systemPerformanceSetIds() {
    static const std::vector<uint32_t> ids = [] {
        std::vector<uint32_t> found;
        const auto get = reinterpret_cast<GetSetsFn>(GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "GetSystemCpuSetInformation"));
        if (!get || !selectSets()) {
            veyra::log::info("hybrid-cpu", "CPU sets unavailable on this Windows; threads keep the default placement");
            return found;
        }
        ULONG bytes = 0;
        get(nullptr, 0, &bytes, GetCurrentProcess(), 0);
        if (bytes == 0 || bytes > (1u << 20)) return found;
        std::vector<uint8_t> buffer(bytes);
        if (!get(buffer.data(), bytes, &bytes, GetCurrentProcess(), 0)) return found;
        const auto sets = parseCpuSets(buffer.data(), bytes);
        found = performanceSetIds(sets);
        veyra::log::info("hybrid-cpu", std::format("cpuSets={} performanceSets={} ({})", sets.size(), found.size(),
            found.empty() ? "one class of core: placement left to Windows" : "latency-critical threads ask for these"));
        return found;
    }();
    return ids;
}
// Windows 11 runs a thread it judges to be background work (EcoQoS: a window behind others, a minimised
// window) slower and on the efficiency cores. The picture's threads are never background work while a source
// plays, so they opt out: ThreadPowerThrottling with EXECUTION_SPEED controlled and off. Asked by name (Windows
// 10 1709 and later have it); the values are the documented ones, so an older SDK still compiles this.
inline bool keepThreadAtFullSpeed() {
    struct ThrottlingState { ULONG Version; ULONG ControlMask; ULONG StateMask; };
    using SetInfoFn = BOOL(WINAPI*)(HANDLE, int, LPVOID, DWORD);
    static const auto set = reinterpret_cast<SetInfoFn>(GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetThreadInformation"));
    if (!set) return false;
    ThrottlingState state{1 /* THREAD_POWER_THROTTLING_CURRENT_VERSION */, 0x1 /* EXECUTION_SPEED */, 0 /* not throttled */};
    return set(GetCurrentThread(), 3 /* ThreadPowerThrottling */, &state, DWORD(sizeof(state))) != FALSE;
}
}  // namespace detail

// Asks Windows to run the calling thread on the performance cores. False (and nothing changed) on a
// CPU that is not hybrid, on a Windows without CPU sets, or with LUCENT_PCORE_PIN=0. `what` names the
// thread in the log (once per thread).
inline bool preferPerformanceCores(const char* what) {
    static const bool off = detail::switchedOff();
    if (off) return false;
    // Also on a CPU with one class of core: EcoQoS slows any core down.
    const bool fullSpeed = detail::keepThreadAtFullSpeed();
    const auto& ids = detail::systemPerformanceSetIds();
    if (ids.empty()) {
        veyra::log::info("hybrid-cpu", std::format("{} thread: power throttling off={}", what ? what : "a", fullSpeed));
        return false;
    }
    static_assert(sizeof(ULONG) == sizeof(uint32_t), "CPU set ids are 32-bit");
    const bool ok = detail::selectSets()(GetCurrentThread(), reinterpret_cast<const ULONG*>(ids.data()), ULONG(ids.size())) != FALSE;
    veyra::log::info("hybrid-cpu", std::format("{} thread on performance cores: {} (win32={}), power throttling off={}", what ? what : "a",
        ok ? "yes" : "no", ok ? 0ul : GetLastError(), fullSpeed));
    return ok;
}
}  // namespace veyra::cpu
#endif
