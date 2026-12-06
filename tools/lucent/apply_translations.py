#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
"""Fill Lucent's own interface texts into i18n/catalog.json from tools/lucent/translations.json.

    python3 -B scripts/i18n/extract.py            # collects the sources' strings (new ones empty)
    python3 -B tools/lucent/apply_translations.py # fills Lucent's
    python3 -B scripts/i18n/extract.py --check    # 0 missing, 0 placeholder problems

Only empty values are filled, so a translation fixed by hand in the catalog is never overwritten.
"@en" means the English text; "@from" + "@replace" derive an entry from another one, language by language.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "i18n/catalog.json"
TABLE = Path(__file__).with_name("translations.json")
LANGS = ("zh-TW", "en", "ja", "ko", "nl", "de", "es", "fr", "it", "pt-BR", "tr", "ar", "pl", "ru")


def main() -> int:
    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))
    table = json.loads(TABLE.read_text(encoding="utf-8"))["entries"]
    by_zh = {e["zh"]: e for e in catalog["entries"] if not e.get("ctx")}
    filled, absent = 0, []
    for zh, row in table.items():
        entry = by_zh.get(zh)
        if entry is None:
            absent.append(zh)
            continue
        if "@from" in row:
            source = by_zh.get(row["@from"])
            if source is None:
                absent.append(row["@from"])
                continue
            old, new = row["@replace"]
            row = {lang: source[lang].replace(old, new) for lang in LANGS if source.get(lang)}
        for lang in LANGS:
            if entry.get(lang):
                continue
            text = row.get(lang, "")
            if text == "@en":
                text = row.get("en", "")
            if text:
                entry[lang] = text
                filled += 1
    CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"lucent translations: {filled} filled" + (f"; not in the catalog (no source uses them): {absent}" if absent else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
