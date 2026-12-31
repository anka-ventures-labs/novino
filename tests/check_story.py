#!/usr/bin/env python3
"""Validate Novino bilingual EN/VI story data, key parity, and mission references."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORY = ROOT / "story"

errors: list[str] = []


def check_bilingual(obj, path: str) -> None:
    if isinstance(obj, dict):
        if "en" in obj or "vi" in obj:
            for lang in ("en", "vi"):
                if lang not in obj:
                    errors.append(f"{path}: missing '{lang}' key")
                elif isinstance(obj[lang], str) and not obj[lang].strip():
                    errors.append(f"{path}.{lang}: empty string")
                elif isinstance(obj[lang], list) and not obj[lang]:
                    errors.append(f"{path}.{lang}: empty list")
            if isinstance(obj.get("en"), str) and isinstance(obj.get("vi"), str):
                en_has = "{player}" in obj["en"]
                vi_has = "{player}" in obj["vi"]
                if en_has != vi_has:
                    errors.append(f"{path}: '{{player}}' token mismatch between en and vi")
        for k, v in obj.items():
            if k not in ("en", "vi"):
                check_bilingual(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, item in enumerate(obj):
            check_bilingual(item, f"{path}[{i}]")


def load_json(rel: str):
    p = STORY / rel
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as exc:
        errors.append(f"{rel}: failed to parse JSON: {exc}")
        return None


def main() -> int:
    ui_en = load_json("loc/ui_en.json")
    ui_vi = load_json("loc/ui_vi.json")
    if isinstance(ui_en, dict) and isinstance(ui_vi, dict):
        en_keys, vi_keys = set(ui_en), set(ui_vi)
        for k in sorted(en_keys - vi_keys):
            errors.append(f"loc/ui_vi.json: missing key '{k}'")
        for k in sorted(vi_keys - en_keys):
            errors.append(f"loc/ui_en.json: missing key '{k}'")
        for k in sorted(en_keys & vi_keys):
            if not str(ui_en[k]).strip() or not str(ui_vi[k]).strip():
                errors.append(f"loc/ui: empty value for '{k}'")

    artifacts = load_json("artifacts.json")
    artifact_ids = set()
    if isinstance(artifacts, list):
        for i, art in enumerate(artifacts):
            aid = art.get("id", f"#{i}")
            artifact_ids.add(aid)
            check_bilingual(art, f"artifacts[{aid}]")

    moves = load_json("moves.json")
    move_ids = set()
    if isinstance(moves, list):
        for i, mv in enumerate(moves):
            mid = mv.get("id", f"#{i}")
            move_ids.add(mid)
            check_bilingual(mv, f"moves[{mid}]")

    barks = load_json("barks.json")
    if barks is not None:
        check_bilingual(barks, "barks")

    dialogues = load_json("dialogues_act1.json")
    if dialogues is not None:
        check_bilingual(dialogues, "dialogues_act1")

    dialogues2 = load_json("dialogues_acts2_to_4.json")
    if dialogues2 is not None:
        check_bilingual(dialogues2, "dialogues_acts2_to_4")

    regards = load_json("regards.json")
    if regards is not None:
        check_bilingual(regards, "regards")

    missions_doc = load_json("missions.json")
    if isinstance(missions_doc, dict):
        check_bilingual(missions_doc, "missions")
        missions = missions_doc.get("missions", [])
        m_ids = {m["id"] for m in missions if "id" in m}
        for act in missions_doc.get("acts", []):
            boss_m = act.get("boss", {}).get("mission")
            if boss_m and boss_m not in m_ids:
                errors.append(f"missions.acts[{act.get('id')}]: unknown boss mission '{boss_m}'")
        for m in missions:
            mid = m.get("id", "?")
            for step in m.get("steps", []):
                for cond in step.get("done", []):
                    if cond.startswith("artifact "):
                        aid = cond.split(" ", 1)[1]
                        if aid not in artifact_ids:
                            errors.append(f"missions[{mid}]: unknown artifact '{aid}'")
                    elif cond.startswith("move "):
                        mvid = cond.split(" ", 1)[1]
                        if mvid not in move_ids:
                            errors.append(f"missions[{mid}]: unknown move '{mvid}'")
            for u in m.get("rewards", {}).get("unlock", []):
                if u.startswith("begin "):
                    nxt = u.split(" ", 1)[1]
                    if nxt not in m_ids:
                        errors.append(f"missions[{mid}]: unknown next mission '{nxt}'")
                elif u.startswith("artifact "):
                    aid = u.split(" ", 1)[1]
                    if aid not in artifact_ids:
                        errors.append(f"missions[{mid}]: unknown reward artifact '{aid}'")

    if errors:
        print(f"FAIL ({len(errors)} error(s)):", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print(
        f"OK: {len(ui_en)} UI keys (EN/VI), {len(missions_doc['missions'])} missions across "
        f"{len(missions_doc['acts'])} acts, {len(artifact_ids)} artifacts, {len(move_ids)} moves, "
        f"{len(regards)} romance arcs validated."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
