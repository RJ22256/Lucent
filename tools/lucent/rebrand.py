#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
"""Rename the product everywhere a user sees it, consistently across code, scripts, tests and translations.

    python3 -B tools/lucent/rebrand.py --old PushFPS --new Lucent          # what made this tree
    python3 -B tools/lucent/rebrand.py --old Lucent --new "MyName" --dry   # rename again later

What it changes
  * string literals in C/C++/QML/JS/Python/.rc (comments are left alone, so the upstream history they
    describe stays true);
  * whole text of scripts and build files (.ps1 .cmd .bat .sh .yml .cmake CMakeLists.txt .txt .desktop .json);
  * every language of i18n/catalog.json, entry by entry, with the same rules as the sources, so each
    translated string still matches its source string;
  * file names that contain the old name (Install-PushFPS.ps1 -> Install-Lucent.ps1, ...).

What it never changes
  * copyright and attribution lines ("Part of PushFPS", "the PushFPS contributors");
  * "PushFPS Native" (a separate product by DosukaSOL that the app can download);
  * links into the upstream repositories (github.com/DosukaSOL/PushFPS/..., dosukasol.github.io/PushFPS);
  * strings that credit PushFPS for its own technology ("PushFPS 自己的补帧", "PushFPS 自研", ...);
  * docs/, website/, assets/, third_party/ and the upstream Markdown files, which describe upstream.
Internal identifiers keep Veyra's and PushFPS's names (namespaces, targets, file names in lower case),
exactly as PushFPS did on top of Veyra, so upstream fixes keep merging.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

SKIP_DIRS = {".git", "docs", "website", "assets", "third_party", "loop", "prototypes", "build", "out"}
# portable/ (the Linux/macOS preview, not built for Windows): only its interface strings are renamed, since
# they share i18n/catalog.json with the Windows interface; its build files and QML module name stay as they are.
LITERAL_ONLY_DIRS = ("portable/",)
MANIFEST = Path("tests/protected-features.json")
SKIP_SUBPATHS = ("packaging/release-notes/", "scripts/brand/", "tools/lucent/")
LITERAL_EXT = {".cpp", ".cc", ".cxx", ".h", ".hpp", ".c", ".qml", ".js", ".mjs", ".py", ".rc"}
WHOLE_EXT = {".ps1", ".psm1", ".cmd", ".bat", ".sh", ".yml", ".yaml", ".cmake", ".txt", ".desktop", ".json",
             ".def", ".iss", ".nsi", ".manifest", ".plist", ".xml"}
WHOLE_NAMES = {"CMakeLists.txt", "CMakePresets.json", "vcpkg.json"}
CATALOG = Path("i18n/catalog.json")

# A literal / catalog entry / script line holding one of these is left exactly as it is.
PROTECTED = (
    "Part of PushFPS", "the PushFPS contributors", "PushFPS and Veyra contributors",
    "PushFPS 自己的补帧", "PushFPS 自研", "PushFPS 自己的技术", "PushFPS 已实测", "有 PushFPS 用户报告可用",
    "Tested with PushFPS", "Reported working by a PushFPS user",
    "PushFPS's own frame generation", "PushFPS’s own", "built on PushFPS", "modified version of PushFPS",
)
LITERAL = re.compile(r'''(?:u8|[LuUR])?"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'|`(?:[^`\\]|\\.)*`''')


def token_re(old: str) -> re.Pattern:
    o = re.escape(old)
    # not inside a longer word, not a link into the upstream repositories, not "<old> Native".
    return re.compile(
        rf"(?<![A-Za-z0-9_])(?<!DosukaSOL/)(?<!dosukasol/)(?<!github\.io/){o}(?![ _-]?Native)(?![ _-]?NATIVE)"
        rf"(?=[^A-Za-z]|$|[A-Z]|s\b)")


def protected(text: str, old: str) -> bool:
    return any(p.replace("PushFPS", old) in text or p in text for p in PROTECTED)


def replace_plain(text: str, rx: re.Pattern, new: str, old: str) -> tuple[str, int]:
    if protected(text, old):
        return text, 0
    return rx.subn(new, text)


def rewrite_literals(text: str, rx: re.Pattern, new: str, old: str) -> tuple[str, int]:
    count = 0

    def one(m: re.Match) -> str:
        nonlocal count
        s, n = replace_plain(m.group(0), rx, new, old)
        count += n
        return s
    return LITERAL.sub(one, text), count


COMMENT_LINE = re.compile(r"^\s*(#|//|REM\b|rem\b|::)")
SCRIPT_EXT = {".cmake", ".yml", ".yaml", ".ps1", ".psm1", ".sh", ".cmd", ".bat"}


def rewrite_whole(text: str, rx: re.Pattern, new: str, old: str, skip_comments: bool = False) -> tuple[str, int]:
    out, count = [], 0
    for line in text.splitlines(keepends=True):
        if skip_comments and COMMENT_LINE.match(line):
            out.append(line)  # a comment describes upstream history: left as it is
            continue
        s, n = replace_plain(line, rx, new, old)
        out.append(s)
        count += n
    return "".join(out), count


def rewrite_catalog(path: Path, rx: re.Pattern, new: str, old: str, dry: bool) -> int:
    data = json.loads(path.read_bytes().decode("utf-8"))
    count = 0
    for e in data["entries"]:
        if protected(e.get("zh", ""), old):
            continue
        for k, v in list(e.items()):
            if k in ("src", "ctx", "note") or not isinstance(v, str):
                continue
            s, n = rx.subn(new, v)
            e[k] = s
            count += n
    if count and not dry:
        path.write_bytes((json.dumps(data, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
    return count


def settle_manifest(old: str, new: str) -> None:
    """tests/protected-features.json names texts that must stay in files. A text the rename changed in the
    manifest but not in its file (it sits in a comment there) goes back to the original wording."""
    path = ROOT / MANIFEST
    if not path.exists():
        return
    data = json.loads(path.read_bytes().decode("utf-8"))
    workflows = "\n".join(w.read_text(encoding="utf-8", errors="replace") for w in (ROOT / ".github/workflows").glob("*.yml"))
    back = 0
    for feature in data.get("features", []):
        for guard in feature.get("guards", []):
            target = ROOT / guard.get("file", "")
            text = target.read_text(encoding="utf-8", errors="replace") if target.is_file() else ""
            for key, haystack in (("contains", text), ("ci", workflows)):
                value = guard.get(key)
                if value and new in value and value not in haystack:
                    original = value.replace(new, old)
                    if original in haystack:
                        guard[key] = original
                        back += 1
    if back:
        path.write_bytes((json.dumps(data, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
        print(f"  {MANIFEST}: {back} guard text(s) kept in the wording their files still have")


def candidates():
    for p in sorted(ROOT.rglob("*")):
        rel = p.relative_to(ROOT).as_posix()
        if not p.is_file() or set(rel.split("/")[:-1]) & SKIP_DIRS or rel.split("/")[0] in SKIP_DIRS:
            continue
        if any(rel.startswith(s) for s in SKIP_SUBPATHS) or p.suffix.lower() == ".md":
            continue
        yield p, rel


def kind(p: Path) -> str | None:
    name, suffixes = p.name, [s.lower() for s in p.suffixes]
    if name in WHOLE_NAMES:
        return "whole"
    ext = suffixes[-2] if len(suffixes) >= 2 and suffixes[-1] == ".in" else (suffixes[-1] if suffixes else "")
    if ext in LITERAL_EXT:
        return "literal"
    if ext in WHOLE_EXT:
        return "whole"
    return None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--old", default="PushFPS")
    ap.add_argument("--new", default="Lucent")
    ap.add_argument("--dry", action="store_true", help="report only")
    a = ap.parse_args()
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9 ]{0,30}", a.new):
        ap.error("--new: letters, digits and spaces, starting with a letter (it becomes file names too)")
    rx = token_re(a.old)
    file_new = a.new.replace(" ", "")
    total, files = 0, 0
    for p, rel in candidates():
        if rel == CATALOG.as_posix():
            n = rewrite_catalog(p, rx, a.new, a.old, a.dry)
            total += n
            files += bool(n)
            continue
        k = kind(p)
        if k is None or (rel.startswith(LITERAL_ONLY_DIRS) and k != "literal"):
            continue
        try:
            text = p.read_bytes().decode("utf-8")  # newlines kept exactly (CRLF scripts stay CRLF)
        except (UnicodeDecodeError, OSError):
            continue
        if a.old not in text:
            continue
        if k == "literal":
            new_text, n = rewrite_literals(text, rx, a.new, a.old)
        else:
            scripty = p.name == "CMakeLists.txt" or p.suffix.lower() in SCRIPT_EXT
            new_text, n = rewrite_whole(text, rx, a.new, a.old, skip_comments=scripty)
        # File names inside paths ("Install-PushFPS.ps1") use the name without spaces.
        if file_new != a.new:
            new_text = re.sub(rf"(Install-|dist/|Programs\\\\){re.escape(a.new)}", lambda m: m.group(1) + file_new, new_text)
        if n:
            total += n
            files += 1
            if not a.dry:
                p.write_bytes(new_text.encode("utf-8"))
    if not a.dry:
        settle_manifest(a.old, a.new)
    renamed = []
    for p, rel in list(candidates()):
        if a.old in p.name and not re.search(r"Native", p.name):
            target = p.with_name(p.name.replace(a.old, file_new))
            renamed.append((rel, target.relative_to(ROOT).as_posix()))
            if not a.dry:
                if (ROOT / ".git").exists():
                    subprocess.run(["git", "-C", str(ROOT), "mv", "-f", rel, target.relative_to(ROOT).as_posix()], check=True)
                else:
                    p.rename(target)
    extract = ROOT / "scripts/i18n/extract.py"
    if not a.dry and extract.exists():
        # The catalog is sorted by its Chinese source text: renamed sources sort elsewhere.
        subprocess.run([sys.executable, "-B", str(extract)], check=True, stdout=subprocess.DEVNULL)
    print(f"{a.old} -> {a.new}: {total} replacements in {files} files; {len(renamed)} files renamed"
          + (" (dry run)" if a.dry else ""))
    for old_rel, new_rel in renamed:
        print(f"  {old_rel} -> {new_rel}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
