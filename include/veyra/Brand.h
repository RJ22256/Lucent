#pragma once
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 DosukaSOL and the PushFPS contributors. Part of PushFPS, a modified version of Veyra.
// Modified for Lucent, a personal build of PushFPS (2026-12): identity, update channel and credits.
//
// Lucent product identity: the one place that names the product and its GitHub home.
//
// Lucent is built on PushFPS (https://github.com/DosukaSOL/PushFPS, GPL-3.0), which is built on Veyra
// (https://github.com/Likely7/Veyra-NRVideo, GPL-3.0). Internal identifiers (namespaces, target names,
// the qml/Veyra module, window classes, data folders) keep Veyra's and PushFPS's names on purpose so
// upstream fixes keep merging cleanly; only what a user sees uses these constants.
// tools/lucent/rebrand.py renames the product again if you want another name.

// The GitHub repository that builds and publishes Lucent ("owner/name", exact case). The Windows build
// passes its own repository (-DLUCENT_GITHUB_REPO=${{ github.repository }} in build-windows.yml), so a
// fork never has to edit this; the fallback is only for a local build.
#ifndef LUCENT_GITHUB_REPO
#define LUCENT_GITHUB_REPO "RJ22256/Lucent"
#endif

namespace veyra::brand {
inline constexpr const char* kProductName = "Lucent";
inline constexpr const wchar_t* kProductNameW = L"Lucent";

// GitHub repository that publishes Lucent releases. The update checker only accepts a release
// page under kReleaseTagPathPrefix, so these must match the repository's exact owner/name case.
inline constexpr const char* kGitHubRepository = LUCENT_GITHUB_REPO;
inline constexpr const char* kRepositoryUrl = "https://github.com/" LUCENT_GITHUB_REPO;
inline constexpr const char* kIssuesUrl = "https://github.com/" LUCENT_GITHUB_REPO "/issues";
inline constexpr const char* kReleasesUrl = "https://github.com/" LUCENT_GITHUB_REPO "/releases";
inline constexpr const char* kLatestReleaseApi = "https://api.github.com/repos/" LUCENT_GITHUB_REPO "/releases/latest";
inline constexpr const char* kReleaseTagPathPrefix = "/" LUCENT_GITHUB_REPO "/releases/tag/";

// Signed updates (ui/UpdateVerify.h): the public half of the key that signs each release's
// SHA256SUMS.txt in CI (repository secret UPDATE_SIGNING_KEY, scripts/release/publish.sh), RSA-3072.
// Empty until you make your own key (tools/lucent/make-update-key.sh prints the line to paste here):
// without it the app still finds new releases, and opens their page instead of installing in one click.
// PushFPS's own key is not used: only DosukaSOL can sign with it, so it could never accept a Lucent release.
inline constexpr const char* kUpdatePublicKeyPem = "";
inline constexpr const char* kReleaseDownloadPathPrefix = "/" LUCENT_GITHUB_REPO "/releases/download/";

// The projects Lucent is built on; shown in About and the README credits.
inline constexpr const char* kUpstreamName = "Veyra";
inline constexpr const char* kUpstreamUrl = "https://github.com/Likely7/Veyra-NRVideo";
inline constexpr const char* kBaseName = "PushFPS";
inline constexpr const char* kBaseUrl = "https://github.com/DosukaSOL/PushFPS";

// Veyra's ANR (Apex Neural Rendering) frame generation, offered exactly as Veyra 2.1.6 does: the
// host is in the program, but ANR's own runtime may not be redistributed yet, so no ANR file ships.
// The choice is usable once the user places ANR's files in runtime\experimental\anr. False would
// hide it from every menu and report it unavailable.
inline constexpr bool kAnrFrameGeneration = true;
// ANR is made by Apex Compute (credited in About, the README and the components page). The
// app links to their releases and installs the package a user downloaded from there into
// runtime\experimental\anr on that user's PC; Lucent itself never ships or mirrors it.
inline constexpr const char* kAnrName = "Apex Neural Rendering (ANR)";
inline constexpr const char* kAnrMaker = "Apex Compute";
inline constexpr const char* kAnrUrl = "https://github.com/apex-compute/ANR";
inline constexpr const char* kAnrReleasesUrl = "https://github.com/apex-compute/ANR/releases";
// PushFlow (PushFPS's own frame generation) runs RIFE (MIT, hzwer); credited in About.
inline constexpr const char* kRifeUrl = "https://github.com/hzwer/Practical-RIFE";
inline constexpr const char* kApexUrl = "https://apexcompute.com";
// PushFPS, the program Lucent is built on, is made by DosukaSOL; credited in About with a link to X.
inline constexpr const char* kCreatorName = "DosukaSOL";
inline constexpr const char* kCreatorUrl = "https://x.com/DosukaSOL";
// The PushFPS community, where the engine Lucent runs on is discussed; About row about-open-discord.
inline constexpr const char* kDiscordUrl = "https://discord.gg/N88znNpSgC";
// Lucent's home page (the button of the Discord status points to it): the repository's README.
inline constexpr const char* kWebsiteUrl = "https://github.com/" LUCENT_GITHUB_REPO "#readme";
// PushFPS Native (4.7): the PC-game member of the PushFPS family, an optional package installed in
// <Lucent folder>\native. kNativeVersion is the release the installer downloads; its SHA-256 is pinned
// into Install-Lucent.ps1 at build time (NATIVE_TAG in build-windows.yml): change both together.
inline constexpr const char* kNativeName = "PushFPS Native";
inline constexpr const char* kNativeVersion = "1.0.1";
inline constexpr const char* kNativeRepositoryUrl = "https://github.com/DosukaSOL/PushFPS-Native";
inline constexpr const char* kNativeWebsiteUrl = "https://dosukasol.github.io/PushFPS-Native/";
// Discord status (ui/PushDiscordPresence.h, off unless switched on): an application made in Discord's
// developer portal; Discord shows that application's name after "Playing". PushFPS's application would
// show "PushFPS", so Lucent has none until you make one at discord.com/developers and put its id here.
// Without one, Discord refuses the status and the switch says so; nothing else is affected.
inline constexpr const char* kDiscordApplicationId = "0";
}
