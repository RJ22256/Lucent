#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
"""Take PushFPS's and Veyra's names out of what a Lucent user sees (December 2026, Lucent 1.1).

    python3 -B tools/lucent/debrand.py          # change the tree
    python3 -B tools/lucent/debrand.py --dry    # only say what would change

Every interface string (qsTr/tr, so every entry of i18n/catalog.json) that names PushFPS, PushFlow or Veyra is
renamed, in the source and in all 14 languages at once, so each translation still matches its source:
  PushFPS Native -> Native (DosukaSOL's PC-game package keeps no product name of ours), PushFlow -> Lucent Flow,
  PushFlowBench.exe -> LucentFlowBench.exe, PushFPS / Veyra -> Lucent, PUSHFPS1: -> LUCENT1:, .pushfps -> .lucentpreset.
A few are reworded instead (who tested a card, the capture guide's first-person opening, the home page's line).

Kept as they are, because the GPL asks for them or they are credits: the licence statement and the "built on"
credits in Settings → About (KEEP below), copyright lines and comments. The sponsor panel (not shown anywhere)
is left alone. Internal identifiers, file names in lower case, folders and preference names do not change.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "i18n" / "catalog.json"
OWN = ROOT / "tools" / "lucent" / "translations.json"
CODE_DIRS = ["qml/Veyra", "portable/app/qml", "src", "include", "apps"]
CODE_EXT = {".qml", ".js", ".cpp", ".h", ".hpp"}
LANGS = ["zh-TW", "en", "ja", "ko", "nl", "de", "es", "fr", "it", "pt-BR", "tr", "ar", "pl", "ru"]
BRAND = re.compile(r"PushFPS|PushFlow|Veyra|PUSHFPS1:|\.pushfps")

# Credits and the licence statement (GPL-3.0 section 5: appropriate legal notices), and the unused sponsor panel.
KEEP_PREFIXES = (
    "Lucent 是自由软件，是 PushFPS 的修改版本",
    "基于 Veyra %1 构建（GPL-3.0，作者 Likely7）",
    "基于开源项目 Veyra（GPL-3.0）打造，感谢原作者 Likely7",
    "Lucent 基于 Veyra 打造。Veyra 开源免费",
    "开发和测试设备的开销一直由作者自己承担。如果 Veyra 对你有帮助",
)

# Reworded rather than renamed: zh -> (new zh, translations).
EXPLICIT = {
    "PushFPS 已实测": ("已实测", [
        "已實測", "Tested", "動作確認済み", "테스트됨", "Getest", "Getestet", "Probada", "Testée", "Testata", "Testada",
        "Test edildi", "مُختبرة", "Przetestowana", "Проверена"]),
    "Veyra 作者已实测": ("引擎原作者已实测", [
        "引擎原作者已實測", "Tested by the engine's original developer", "エンジンの原作者が動作確認済み",
        "엔진 원작자가 테스트함", "Getest door de oorspronkelijke ontwikkelaar van de engine",
        "Vom ursprünglichen Entwickler der Engine getestet", "Probada por el desarrollador original del motor",
        "Testée par le développeur d'origine du moteur", "Testata dallo sviluppatore originale del motore",
        "Testada pelo desenvolvedor original do motor", "Motorun asıl geliştiricisi test etti",
        "اختبرها المطوّر الأصلي للمحرك", "Przetestowana przez pierwotnego twórcę silnika",
        "Проверена автором исходного движка"]),
    "有 PushFPS 用户报告可用": ("有用户报告可用", [
        "有使用者回報可用", "Reported working by a user", "ユーザーから動作報告あり", "사용자가 작동한다고 보고함",
        "Werkt volgens een gebruiker", "Laut einem Nutzer funktionsfähig", "Un usuario informa de que funciona",
        "Un utilisateur indique qu'elle fonctionne", "Un utente segnala che funziona", "Um usuário relatou que funciona",
        "Bir kullanıcı çalıştığını bildirdi", "أفاد مستخدم بأنها تعمل", "Według użytkownika działa",
        "По сообщению пользователя, работает"]),
    "免费开源 · 基于 Veyra 构建": ("免费开源 · GPL-3.0", [
        "免費開源 · GPL-3.0", "Free and open source · GPL-3.0", "無料・オープンソース · GPL-3.0", "무료 오픈 소스 · GPL-3.0",
        "Vrij en open source · GPL-3.0", "Frei und Open Source · GPL-3.0", "Libre y de código abierto · GPL-3.0",
        "Libre et open source · GPL-3.0", "Libero e open source · GPL-3.0", "Livre e de código aberto · GPL-3.0",
        "Ücretsiz ve açık kaynak · GPL-3.0", "حر ومفتوح المصدر · GPL-3.0", "Wolne i otwarte oprogramowanie · GPL-3.0",
        "Свободное ПО с открытым кодом · GPL-3.0"]),
    "我是 Veyra 的开发者。玩 GTA 6 这类 30 帧主机游戏，我会用下面这套设置。感谢大家一直在用，也把各种设备的实际效果告诉我。如果你之前用 OBS 或 PotPlayer 预览觉得有延迟，可以拿同一张卡、同一个档位在 Veyra 里试一下。": (
        "这份指南是引擎原作者的实测和建议（下文的“我”就是原作者）。玩 GTA 6 这类 30 帧主机游戏，推荐下面这套设置。如果你之前用 OBS 或 PotPlayer 预览觉得有延迟，可以拿同一张卡、同一个档位在 Lucent 里试一下。", [
        "這份指南是引擎原作者的實測和建議（下文的「我」就是原作者）。玩 GTA 6 這類 30 幀主機遊戲，推薦下面這套設定。如果你用 OBS 或 PotPlayer 預覽時覺得有延遲，可以拿同一張卡、同一個模式在 Lucent 裡試試。",
        "This guide is the engine's original developer's own tests and advice (the \"I\" below is them). For GTA 6 or another console game at 30 fps, these are the settings to use. If previewing in OBS or PotPlayer felt laggy, try the same card and capture mode in Lucent.",
        "このガイドはエンジンの原作者による実測とおすすめです（以下の「私」は原作者です）。GTA 6 のような 30 fps の家庭用ゲームには、次の設定がおすすめです。OBS や PotPlayer のプレビューで遅延が気になったら、同じカードとモードで Lucent を試してみてください。",
        "이 안내는 엔진 원작자의 실측과 추천입니다(아래의 '나'는 원작자입니다). GTA 6처럼 30 fps인 콘솔 게임에는 아래 설정을 추천합니다. OBS나 PotPlayer 미리보기가 느리게 느껴졌다면 같은 카드와 캡처 모드로 Lucent에서 써 보세요.",
        "Deze gids bevat de eigen tests en tips van de oorspronkelijke ontwikkelaar van de engine (de \"ik\" hieronder). Voor GTA 6 of een ander consolespel op 30 fps zijn dit de aanbevolen instellingen. Voelde het voorbeeld in OBS of PotPlayer traag, probeer dan dezelfde kaart en opnamemodus in Lucent.",
        "Diese Anleitung enthält die Messungen und Tipps des ursprünglichen Entwicklers der Engine (das „ich“ unten ist er). Für GTA 6 oder ein anderes Konsolenspiel mit 30 fps sind das die empfohlenen Einstellungen. Wirkte die Vorschau in OBS oder PotPlayer verzögert, probiere dieselbe Karte und denselben Modus in Lucent.",
        "Esta guía recoge las pruebas y consejos del desarrollador original del motor (el «yo» de abajo es él). Para GTA 6 u otro juego de consola a 30 fps, estos son los ajustes recomendados. Si la vista previa en OBS o PotPlayer iba con retraso, prueba la misma capturadora y modo en Lucent.",
        "Ce guide reprend les mesures et conseils du développeur d'origine du moteur (le « je » ci-dessous, c'est lui). Pour GTA 6 ou un autre jeu console à 30 fps, voici les réglages conseillés. Si l'aperçu dans OBS ou PotPlayer vous semblait en retard, essayez la même carte et le même mode dans Lucent.",
        "Questa guida raccoglie le prove e i consigli dello sviluppatore originale del motore (l'«io» qui sotto è lui). Per GTA 6 o un altro gioco console a 30 fps, queste sono le impostazioni consigliate. Se l'anteprima in OBS o PotPlayer sembrava in ritardo, prova la stessa scheda e modalità in Lucent.",
        "Este guia traz os testes e conselhos do desenvolvedor original do motor (o \"eu\" abaixo é ele). Para GTA 6 ou outro jogo de console a 30 fps, estas são as configurações recomendadas. Se a prévia no OBS ou no PotPlayer parecia atrasada, experimente a mesma placa e modo no Lucent.",
        "Bu kılavuz, motorun asıl geliştiricisinin kendi ölçümleri ve önerileridir (aşağıdaki \"ben\" odur). GTA 6 gibi 30 fps konsol oyunları için önerilen ayarlar bunlardır. OBS ya da PotPlayer önizlemesi gecikmeli geldiyse aynı kartı ve modu Lucent'te dene.",
        "هذا الدليل من اختبارات ونصائح المطوّر الأصلي للمحرك (ضمير المتكلم أدناه يعود إليه). لألعاب الكونسول بمعدل 30 إطارًا مثل GTA 6 ننصح بالإعدادات التالية. إن بدت المعاينة في OBS أو PotPlayer متأخرة فجرّب البطاقة والوضع نفسيهما في Lucent.",
        "Ten poradnik to pomiary i rady pierwotnego twórcy silnika („ja” poniżej to on). Do GTA 6 i innych gier konsolowych w 30 fps polecamy poniższe ustawienia. Jeśli podgląd w OBS lub PotPlayer wydawał się opóźniony, spróbuj tej samej karty i trybu w Lucent.",
        "Это руководство — замеры и советы автора исходного движка («я» ниже — это он). Для GTA 6 и других консольных игр на 30 fps рекомендуем настройки ниже. Если предпросмотр в OBS или PotPlayer казался запаздывающим, попробуйте ту же карту и режим в Lucent."]),
}

RULES = [
    (re.compile(r"PushFPS Native"), "Native"),
    (re.compile(r"PushFlowBench\.exe"), "LucentFlowBench.exe"),
    (re.compile(r"PushFlow"), "Lucent Flow"),
    (re.compile(r"PUSHFPS1:"), "LUCENT1:"),
    (re.compile(r"\*\.pushfps"), "*.lucentpreset"),
    (re.compile(r"PushFPS|Veyra"), "Lucent"),
]


def renamed(text: str) -> str:
    for pattern, new in RULES:
        text = pattern.sub(new, text)
    # Russian and Polish inflect names (Veyry, PushFPS'a ...): what is left of an old name after the rules.
    return text.replace("Luceny", "Lucent").replace("Lucent Flow Lucent", "Lucent Flow")


def keep(zh: str) -> bool:
    return any(zh.startswith(p) for p in KEEP_PREFIXES)


def plan(entries: list[dict]) -> dict[str, tuple[str, dict]]:
    """old zh -> (new zh, {lang: new text}) for every entry to change."""
    out: dict[str, tuple[str, dict]] = {}
    for e in entries:
        zh = e["zh"]
        texts = [zh] + [str(e.get(l, "")) for l in LANGS]
        if keep(zh) or not any(BRAND.search(t) for t in texts):
            continue
        if zh in EXPLICIT:
            new_zh, langs = EXPLICIT[zh]
            out[zh] = (new_zh, dict(zip(LANGS, langs)))
        else:
            out[zh] = (renamed(zh), {l: renamed(str(e.get(l, ""))) for l in LANGS if e.get(l)})
    return out


def literal_forms(s: str) -> list[str]:
    esc = s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return ['"' + esc + '"']


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry", action="store_true")
    args = ap.parse_args()
    cat = json.loads(CATALOG.read_text(encoding="utf-8"))
    changes = plan(cat["entries"])
    # The interface's sources: the exact literal of each string.
    code_files = [p for d in CODE_DIRS for p in (ROOT / d).rglob("*") if p.suffix in CODE_EXT and p.is_file()]
    found = {zh: 0 for zh in changes}
    edits: dict[Path, str] = {}
    for path in code_files:
        text = path.read_text(encoding="utf-8")
        new = text
        for zh, (new_zh, _) in changes.items():
            if zh == new_zh:
                continue
            for old_lit, new_lit in zip(literal_forms(zh), literal_forms(new_zh)):
                if old_lit in new:
                    found[zh] += new.count(old_lit)
                    new = new.replace(old_lit, new_lit)
        if new != text:
            edits[path] = new
    missing = [zh for zh, (nz, _) in changes.items() if nz != zh and found[zh] == 0]
    # Strings whose source has no brand word (only a translation had one) change in the catalog alone.
    missing = [zh for zh in missing if BRAND.search(zh)]
    for e in cat["entries"]:
        if e["zh"] in changes:
            new_zh, langs = changes[e["zh"]]
            e["zh"] = new_zh
            for l, v in langs.items():
                e[l] = v
    own = json.loads(OWN.read_text(encoding="utf-8"))
    own_entries = own.get("entries", {})
    new_own = {}
    for k, v in own_entries.items():
        if keep(k) or any(l.startswith("@") for l in v):   # (credits, and entries made from another by @replace)
            new_own[k] = v
        elif k in changes:
            nz, langs = changes[k]
            new_own[nz] = {l: langs.get(l, renamed(t)) for l, t in v.items()}
        else:
            new_own[renamed(k)] = {l: renamed(t) for l, t in v.items()}
    own["entries"] = new_own
    print(f"debrand: {len(changes)} interface strings, {len(edits)} source files")
    for zh in missing:
        print("  source not found for:", zh[:80])
    if args.dry:
        for zh, (nz, langs) in list(changes.items()):
            print(" ", zh[:70], "->", nz[:70], "|", langs.get("en", "")[:70])
        return 0
    for path, text in edits.items():
        path.write_text(text, encoding="utf-8")
    CATALOG.write_text(json.dumps(cat, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    OWN.write_text(json.dumps(own, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
