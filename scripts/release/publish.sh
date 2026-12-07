#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Publishes a PushFPS GitHub release from the built files in dist/ (release notes from
# packaging/release-notes/<tag>.md plus the install, OBS and licence sections below).
# Used by build-windows.yml (release job) and release-from-run.yml (files of an earlier build).
# Env: TAG (vX.Y.Z), FULL_RELEASE (true/false), GH_TOKEN, GITHUB_REPOSITORY, GITHUB_SHA.
# NOTES_ONLY=true (release-from-run.yml): only the words on the page of a release that is already out
# are written again. No file is uploaded, nothing is signed, the checksum list and its signature stay
# as they are, so the updater sees no change.
set -e
ls -la dist
zip=$(ls dist/Lucent-*-win64.zip | grep -v OBS-Plugin | head -1); sum=$(cat "$zip.sha256")
setup=$(ls dist/Lucent-Setup-*.exe | head -1); setupsum=$(cut -d' ' -f1 "$setup.sha256")
if [ "$FULL_RELEASE" = "true" ]; then
  STATUS_LINE="Please report anything that doesn't work in Issues."
  KIND=(--latest)
else
  STATUS_LINE="**Preview build.** Please report what works and what doesn't in Issues."
  KIND=(--prerelease)
fi
obszip=$(ls dist/Lucent-OBS-Plugin-*.zip | head -1); obssum=$(cat "$obszip.sha256")
# The setup guide (recommended settings, console, Windows and HDR) as a plain text file.
if [ -f docs/Lucent-Setup-Guide.txt ]; then cp docs/Lucent-Setup-Guide.txt dist/Lucent-Setup-Guide.txt; fi
# One checksum list for every file, and the pinned components this build was made from (from the
# env block of build-windows.yml), so anyone can check what they downloaded and what is inside.
(cd dist && sha256sum $(ls | grep -v -E '\.sha256$|^SHA256SUMS\.txt$|-components\.txt$') > SHA256SUMS.txt)
# Signed updates: the app installs an update only when this signature over SHA256SUMS.txt verifies
# with the public key in include/veyra/Brand.h (RSA-PSS, SHA-256, 32-byte salt). The private key
# comes from the repository secret UPDATE_SIGNING_KEY and only ever exists in this job's memory.
if [ "${NOTES_ONLY:-}" = "true" ]; then
  echo "Notes only: nothing is signed and no file is uploaded"
elif [ -n "${UPDATE_SIGNING_KEY:-}" ]; then
  umask 077
  keyfile=$(mktemp -p /dev/shm 2>/dev/null || mktemp)
  printf '%s\n' "$UPDATE_SIGNING_KEY" > "$keyfile"
  openssl dgst -sha256 -sigopt rsa_padding_mode:pss -sigopt rsa_pss_saltlen:32 -sign "$keyfile" -out dist/SHA256SUMS.txt.sig dist/SHA256SUMS.txt
  openssl pkey -in "$keyfile" -pubout -out /tmp/update-public.pem
  shred -u "$keyfile" 2>/dev/null || rm -f "$keyfile"
  openssl dgst -sha256 -sigopt rsa_padding_mode:pss -sigopt rsa_pss_saltlen:32 -verify /tmp/update-public.pem -signature dist/SHA256SUMS.txt.sig dist/SHA256SUMS.txt
  echo "Signed SHA256SUMS.txt (public key fingerprint: $(openssl pkey -pubin -in /tmp/update-public.pem -outform DER | sha256sum | cut -c1-16))"
else
  echo "::warning::UPDATE_SIGNING_KEY is not set: this release is not signed and the app will only open its page"
fi
version=$(basename "$zip" | sed -E 's/^Lucent-(.*)-win64\.zip$/\1/')
{
  echo "Lucent $TAG ($version), built from commit $GITHUB_SHA"
  echo "Build recipe: .github/workflows/build-windows.yml at that commit"
  echo
  echo "Pinned components:"
  if [ -f .github/workflows/build-windows.yml ]; then
    sed -n '/^env:/,/^jobs:/p' .github/workflows/build-windows.yml | grep -E '^  [A-Z0-9_]+:' | sed -E 's/^  /  /; s/ +#.*$//'
  fi
  echo "  Qt: 6.8.3 (in Lucent's runtime package, imports checked by the build)"
  echo "  Lucent-Runtime-NVIDIA/AMD: made by this build from the runtime package of UPSTREAM_REPO at UPSTREAM_TAG"
  echo "    (checked against its SHA256SUMS.txt), without its launcher and without the experimental extras; the"
  echo "    installer fetches those from that release only if asked, each file checked against its pinned SHA-256"
} > "dist/Lucent-$version-components.txt"
cat > notes.md <<NOTES
## Install

Download **$(basename "$setup")** below and run it.

Everything Lucent needs on an NVIDIA graphics card is inside Setup: it downloads nothing. It asks which
graphics card you have (it picks the one it finds) and whether to add the experimental extras that NVIDIA NR
needs on RTX 40 cards. Those are left out unless you tick the box: they are a community build of NVIDIA's NR
runtime, outside NVIDIA's licence, so Lucent does not carry them, and ticking the box downloads just those
files from where they are published and checks each one. Setup installs Lucent with a Start menu shortcut (and
a desktop one if you want it). No administrator rights needed. Remove it from Windows Settings > Apps.
For AMD or Intel graphics, Setup downloads Lucent's AMD runtime package from this page.

Windows may say it protected your PC: Lucent is not code signed. Choose **More info** and **Run anyway** if
you downloaded Setup from this page.

SHA-256: \`$setupsum\`

**Or the zip:** download **$(basename "$zip")**, extract it and double-click **Install-Lucent.cmd**. It
installs the same thing in a console window, downloading the runtime package for your graphics card
(**Lucent-Runtime-NVIDIA/AMD**, below) from this page. SHA-256: \`$sum\`

$STATUS_LINE

## Setup guide

**Lucent-Setup-Guide.txt** has the settings Lucent starts with on an RTX 4070 SUPER, the capture card,
console, Windows and NVIDIA settings that go with them, and what to change if the picture stutters.

## OBS Studio plugin

**$(basename "$obszip")** adds a *Lucent* source to OBS Studio 28+ (Windows): your Lucent picture,
frame generation included, in any scene. Extract it and double-click **Install-Lucent-OBS.cmd**.

SHA-256: \`$obssum\`

## Checking the download

**SHA256SUMS.txt** lists the SHA-256 of every file; ***-components.txt** lists the pinned components
this build was made from.

## License and source

Lucent is free software under the GNU GPL-3.0 and comes with no warranty. It is a modified version of
[PushFPS](https://github.com/DosukaSOL/PushFPS) by DosukaSOL, itself a modified version of
[Veyra](https://github.com/Likely7/Veyra-NRVideo) by Likely7 (see NOTICE.md). Corresponding source:
the **$TAG** tag of this repository (also attached by GitHub as *Source code*); the build recipe is
\`.github/workflows/build-windows.yml\` at that tag. The streaming libraries built into Lucent
(chiaki-ng, AGPL-3.0 with the OpenSSL exception; moonlight-common-c, GPL-3.0; and the vcpkg recipes of
OpenSSL, Opus, SDL3, libdatachannel and the other static libraries) are in the attached
*streaming-source* archive. ReShade (BSD-3-Clause, Copyright 2014 Patrick Mours) is built from its
source at the tag pinned in the build recipe and shipped with its licence in the \`reshade\` folder; the
Noto Sans font is under the SIL Open Font License 1.1 (\`qml/Veyra/fonts/OFL.txt\`).
NOTES
# What's new for this tag, written in the repository (packaging/release-notes/<tag>.md).
if [ -f "packaging/release-notes/$TAG.md" ]; then
  { cat "packaging/release-notes/$TAG.md"; echo; cat notes.md; } > notes-full.md && mv notes-full.md notes.md
fi
if [ "${NOTES_ONLY:-}" = "true" ]; then
  gh release view "$TAG" -R "$GITHUB_REPOSITORY" > /dev/null
  gh release edit "$TAG" -R "$GITHUB_REPOSITORY" --notes-file notes.md
  echo "Wrote the notes of $TAG again; its files were not touched."
  exit 0
fi
# A manual run creates the tag on the commit it built; a tag push already has it.
# Run again for a tag that already has a release (a pre-release promoted to a full release
# when the owner asks): replace its files and notes and change its kind instead of failing.
if gh release view "$TAG" -R "$GITHUB_REPOSITORY" > /dev/null 2>&1; then
  gh release upload "$TAG" dist/* -R "$GITHUB_REPOSITORY" --clobber
  if [ "$FULL_RELEASE" = "true" ]; then EDIT=(--prerelease=false --latest); else EDIT=(--prerelease); fi
  gh release edit "$TAG" -R "$GITHUB_REPOSITORY" --title "Lucent $TAG" --notes-file notes.md "${EDIT[@]}"
elif ! gh release create "$TAG" dist/* -R "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --title "Lucent $TAG" \
    --notes-file notes.md "${KIND[@]}"; then
  # GitHub does not let the workflow token create a tag when the commits since the last release
  # change workflow files (403 "Resource not accessible by integration"). A draft creates no tag,
  # so the files and notes are kept as a draft that the owner publishes with one click.
  echo "::warning::GitHub refused to create tag $TAG with the workflow token; saving the release as a draft"
  gh release create "$TAG" dist/* -R "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --title "Lucent $TAG" \
    --notes-file notes.md --draft
  echo "::notice::Draft release $TAG is ready: publish it under Releases (it becomes a tag on $GITHUB_SHA)."
fi
