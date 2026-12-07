#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
"""Lucent's own runtime package, made from Veyra's runtime package by the release build (make-runtime.ps1).

    runtime_zip.py --source Veyra-2.2.1-NVIDIA-win64-portable.zip --gpu NVIDIA --version 1.1.0
                   --extras extras-NVIDIA.txt --url <the Veyra asset's download URL> --asset-sha256 <its SHA-256>
                   --out Lucent-Runtime-NVIDIA-1.1.0.zip --manifest extras-NVIDIA.json

The new package holds the runtime folder of Veyra's (Qt, FFmpeg and the graphics vendors' own runtimes, with
their licences) at its root, without Veyra's own launcher and updater (Lucent.exe replaces them) and without
the experimental extras: the files make-runtime.ps1 lists in --extras (NVIDIA files that are not NVIDIA-signed
originals, and the Radeon AI enhancement folders), which fall outside NVIDIA's licence. Lucent's release carries
the new package, so installing Lucent downloads nothing from Veyra.

The manifest says where each extra lies inside Veyra's own package: the offset and size of its compressed data,
its compression and the SHA-256 of the file. Install-Lucent.ps1 fetches exactly those bytes from Veyra's
release (an HTTP range request per file) when the user asks for the extras, and checks each file.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import struct
import sys
import zipfile
from pathlib import PurePosixPath

DROP = {"veyra_qml_ui.exe", "veyra_update_worker.exe"}
MARKER = "Lucent-RUNTIME.txt"


def norm(path: str) -> str:
    return path.replace("\\", "/").strip("/").lower()


def data_offset(raw, info: zipfile.ZipInfo) -> int:
    """Where an entry's compressed bytes start: after its local header, whose name and extra field lengths
    can differ from the central directory's."""
    raw.seek(info.header_offset)
    header = raw.read(30)
    if header[:4] != b"PK\x03\x04":
        raise SystemExit(f"{info.filename}: no local header at {info.header_offset}")
    name_len, extra_len = struct.unpack("<HH", header[26:30])
    return info.header_offset + 30 + name_len + extra_len


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True)
    ap.add_argument("--gpu", required=True, choices=["NVIDIA", "AMD"])
    ap.add_argument("--version", required=True)
    ap.add_argument("--extras", required=True, help="lines 'relative path<TAB>why'; a path ending in / is a folder")
    ap.add_argument("--url", required=True)
    ap.add_argument("--asset-sha256", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--manifest", required=True)
    args = ap.parse_args()

    extras: list[tuple[str, str]] = []
    with open(args.extras, encoding="utf-8-sig") as f:
        for line in f:
            if line.strip():
                rel, _, why = line.rstrip("\n").partition("\t")
                extras.append((norm(rel) + ("/" if rel.replace("\\", "/").endswith("/") else ""), why.strip()))

    def extra_of(rel: str):
        n = norm(rel)
        for e, why in extras:
            if (e.endswith("/") and n.startswith(e)) or n == e:
                return e, why
        return None

    src = zipfile.ZipFile(args.source)
    launchers = [i for i in src.infolist() if PurePosixPath(i.filename).name.lower() == "veyra_qml_ui.exe"]
    if len(launchers) != 1:
        raise SystemExit(f"{args.source}: expected one veyra_qml_ui.exe, found {len(launchers)}")
    prefix = launchers[0].filename[: -len(PurePosixPath(launchers[0].filename).name)]
    print(f"runtime root in the package: '{prefix}'")

    files, kept, dropped, size = [], 0, 0, 0
    with open(args.source, "rb") as raw, zipfile.ZipFile(args.out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as out:
        for info in src.infolist():
            if info.is_dir() or not info.filename.startswith(prefix):
                continue
            rel = info.filename[len(prefix):]
            hit = extra_of(rel)
            if hit is not None:
                h = hashlib.sha256()
                with src.open(info) as f:
                    for chunk in iter(lambda: f.read(1 << 20), b""):
                        h.update(chunk)
                files.append({"rel": rel.replace("/", "\\"), "group": hit[0].rstrip("/").replace("/", "\\"), "why": hit[1],
                              "offset": data_offset(raw, info), "csize": info.compress_size, "size": info.file_size,
                              "method": info.compress_type, "sha256": h.hexdigest().upper()})
                continue
            if PurePosixPath(rel).name.lower() in DROP and "/" not in rel:
                dropped += 1
                continue
            zi = zipfile.ZipInfo(rel, date_time=info.date_time)
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = info.external_attr
            with src.open(info) as fsrc, out.open(zi, "w", force_zip64=info.file_size > 0x7FFFFFFF) as fdst:
                shutil.copyfileobj(fsrc, fdst, 1 << 20)
            kept += 1
            size += info.file_size
        out.writestr(MARKER, (
            f"Lucent runtime package ({args.gpu}) for Lucent {args.version}.\n"
            f"Made by Lucent's release build from {PurePosixPath(args.url).name} (SHA-256 {args.asset_sha256.upper()}):\n"
            "its runtime folder without its own launcher and updater, and without the experimental extras.\n"
            "Every component keeps its own licence (licenses folder, THIRD_PARTY_NOTICES).\n"))
    missing = [e for e, _ in extras if not any(f["group"].lower().replace("\\", "/") == e.rstrip("/") for f in files)]
    if missing:
        raise SystemExit(f"extras not found in the package: {missing}")
    for f in files:
        if f["method"] not in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED):
            raise SystemExit(f"{f['rel']}: compression {f['method']} cannot be fetched by the installer")
    manifest = {"gpu": args.gpu, "asset": PurePosixPath(args.url).name, "url": args.url,
                "sha256": args.asset_sha256.upper(), "assetSize": os.path.getsize(args.source), "files": files}
    with open(args.manifest, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)
    print(f"{args.out}: {kept} files ({size / 1e6:.0f} MB unpacked), {dropped} launcher files left out, "
          f"{len(files)} extras ({sum(f['csize'] for f in files) / 1e6:.1f} MB to fetch) in {args.manifest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
