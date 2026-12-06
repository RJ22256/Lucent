// SPDX-License-Identifier: GPL-3.0-or-later
// Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
//
// Lucent's performance-core placement (include/veyra/HybridCpu.h): reading the CPU sets Windows reports
// and choosing the P-cores of a hybrid CPU, with an i7-12700KF's real layout and the cases around it.
// Builds anywhere: g++ -std=c++20 -Iinclude tests/unit/LucentHybridCpuTests.cpp
#include "veyra/HybridCpu.h"

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

using namespace veyra::cpu;

static int failures = 0;
static void check(bool ok, const std::string& what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str());
    if (!ok) ++failures;
}

// One SYSTEM_CPU_SET_INFORMATION entry as Windows lays it out (32 bytes).
static void entry(std::vector<uint8_t>& buf, uint32_t id, uint8_t core, uint8_t efficiency, uint8_t flags = 0,
                  uint32_t size = 32, uint32_t type = 0) {
    const size_t at = buf.size();
    buf.resize(at + size, 0);
    std::memcpy(&buf[at], &size, 4);
    std::memcpy(&buf[at + 4], &type, 4);
    std::memcpy(&buf[at + 8], &id, 4);
    buf[at + 14] = uint8_t(id - 256);   // logical processor index
    buf[at + 15] = core;
    buf[at + 18] = efficiency;
    buf[at + 19] = flags;
}

// i7-12700KF as Windows 11 reports it: CPU set ids from 256; 8 P-cores with two logical processors each
// (EfficiencyClass 1), then 4 E-cores with one each (EfficiencyClass 0).
static std::vector<uint8_t> alderLake12700kf() {
    std::vector<uint8_t> buf;
    uint32_t id = 256;
    for (uint8_t core = 0; core < 8; ++core) { entry(buf, id++, core, 1); entry(buf, id++, core, 1); }
    for (uint8_t core = 8; core < 12; ++core) entry(buf, id++, core, 0);
    return buf;
}

int main() {
    {
        const auto buf = alderLake12700kf();
        const auto sets = parseCpuSets(buf.data(), buf.size());
        check(sets.size() == 20, "i7-12700KF: 20 logical processors read");
        const auto ids = performanceSetIds(sets);
        check(ids.size() == 16, "i7-12700KF: the 16 P-core threads chosen");
        check(!ids.empty() && ids.front() == 256 && ids.back() == 271, "i7-12700KF: ids 256..271 (the P-cores), not the E-cores");
        bool noE = true;
        for (auto id : ids) noE = noE && id < 272;
        check(noE, "i7-12700KF: no E-core id among them");
    }
    {
        std::vector<uint8_t> buf;
        for (uint32_t i = 0; i < 16; ++i) entry(buf, 256 + i, uint8_t(i / 2), 0);
        check(performanceSetIds(parseCpuSets(buf.data(), buf.size())).empty(), "one class of core (a Ryzen or an older Intel): left to Windows");
    }
    {
        std::vector<uint8_t> buf;
        entry(buf, 256, 0, 1);
        for (uint32_t i = 1; i < 8; ++i) entry(buf, 256 + i, uint8_t(i), 0);
        check(performanceSetIds(parseCpuSets(buf.data(), buf.size())).empty(), "a single fast set is not worth restricting a thread to");
    }
    {
        auto buf = alderLake12700kf();
        // P-core 0's two threads reserved for another process (Allocated without AllocatedToTargetProcess).
        buf[19] = 0x2;
        buf[32 + 19] = 0x2;
        // P-core 1's first thread allocated to us: still usable.
        buf[64 + 19] = 0x2 | 0x4;
        const auto ids = performanceSetIds(parseCpuSets(buf.data(), buf.size()));
        check(ids.size() == 14 && ids.front() == 258, "sets reserved for another process are left out, ours stay");
    }
    {
        std::vector<uint8_t> buf;
        entry(buf, 256, 0, 1, 0, 40);          // a longer entry from a newer Windows: walked by its own size
        entry(buf, 257, 0, 1);
        entry(buf, 258, 1, 0);
        entry(buf, 999, 2, 7, 0, 32, 5);       // an entry of another type is skipped
        const auto sets = parseCpuSets(buf.data(), buf.size());
        check(sets.size() == 3, "entries walked by their own Size; other types skipped");
        check(performanceSetIds(sets) == std::vector<uint32_t>{256, 257}, "the fast class chosen from mixed sizes");
    }
    {
        auto buf = alderLake12700kf();
        buf.resize(buf.size() - 10);           // a cut-off last entry
        check(parseCpuSets(buf.data(), buf.size()).size() == 19, "a truncated entry ends the walk");
        std::vector<uint8_t> bad(40, 0);
        const uint32_t tiny = 4;
        std::memcpy(bad.data(), &tiny, 4);     // Size smaller than an entry header: no endless loop
        check(parseCpuSets(bad.data(), bad.size()).empty(), "a Size too small to be an entry ends the walk");
        check(parseCpuSets(nullptr, 100).empty() && performanceSetIds({}).empty(), "nothing in, nothing out");
    }
    check(pinningSwitchedOff("0") && pinningSwitchedOff("off") && pinningSwitchedOff("false") && pinningSwitchedOff("no"),
          "LUCENT_PCORE_PIN=0/off/false/no turns it off");
    check(!pinningSwitchedOff("1") && !pinningSwitchedOff("") && !pinningSwitchedOff("on"), "anything else leaves it on");

    std::printf("lucent hybrid cpu tests: %d failures\n", failures);
    return failures ? 1 : 0;
}
