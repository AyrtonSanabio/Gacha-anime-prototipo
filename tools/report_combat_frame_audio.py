import csv
from pathlib import Path

import validate_game as validator


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs" / "TIMELINE_AUDIO_QUADROS_2026-07-27.csv"
CINEMATIC_FRAME_SECONDS = 0.035 / 0.20
STAGE_FRAME_SECONDS = 0.035 / 0.38


def lua_require(lua, name):
    value = lua.eval(f'require("{name}")')
    return value[0] if isinstance(value, tuple) else value


def lua_list(table):
    return [table[index] for index in range(1, len(table) + 1)]


lua = validator.new_runtime()
frame_audio = lua_require(lua, "app.logic.CombatFrameAudio")
character_data = lua_require(lua, "app.logic.CharacterData")
skills = lua_require(lua, "app.logic.Skills")
roster = character_data.sampleRoster
roster_by_id = {int(roster[index].id): roster[index] for index in range(1, len(roster) + 1)}

rows = []
for raw_id, _ in frame_audio.AUDIT.items():
    character_id = int(raw_id)
    character = roster_by_id[character_id]
    kit = skills.kitFor(character)
    unit = lua.table_from({
        "id": character_id,
        "name": character.name,
        "baseCharacter": character.baseCharacter,
        "type": kit["class"] or character.charType or "atk",
        "kit": kit,
    })
    for action in ("basic", "charged", "ultimate"):
        timeline = frame_audio.timelineFor(unit, lua.table_from({"action": action}))
        for entry in lua_list(timeline):
            frame = int(entry.frame)
            rows.append({
                "ID": character_id,
                "Personagem": str(character.name),
                "Acao": action,
                "Quadro": frame,
                "Funcao": str(entry.role),
                "Tempo cinematica (s)": f"{(frame - 1) * CINEMATIC_FRAME_SECONDS:.3f}",
                "Tempo palco (s)": f"{(frame - 1) * STAGE_FRAME_SECONDS:.3f}",
                "Sons": " | ".join(lua_list(entry.sounds)),
            })

action_order = {"basic": 0, "charged": 1, "ultimate": 2}
rows.sort(key=lambda row: (row["ID"], action_order[row["Acao"]], row["Quadro"]))
with OUTPUT.open("w", newline="", encoding="utf-8-sig") as handle:
    writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)

print(f"OK timeline: {len(rows)} eventos de audio em {OUTPUT}")
