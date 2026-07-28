import csv
from pathlib import Path

import validate_game as validator


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
CSV_PATH = DOCS / "COBERTURA_AUDIO_COMBATE_2026-07-27.csv"
MD_PATH = DOCS / "AUDIO_VOZES_COMBATE_2026-07-27.md"


def lua_require(lua, name):
    value = lua.eval(f'require("{name}")')
    return value[0] if isinstance(value, tuple) else value


lua = validator.new_runtime()
character_audio = lua_require(lua, "app.logic.CharacterAudio")
character_data = lua_require(lua, "app.logic.CharacterData")

rows = []
for index in range(1, len(character_data.sampleRoster) + 1):
    character = character_data.sampleRoster[index]
    own = character_audio.voiceFile(character)
    action_voices = {
        action: character_audio.actionVoiceFile(character, action) or own
        for action in ("basic", "charged", "ultimate")
    }
    rows.append({
        "ID": int(character.id),
        "Personagem": str(character.name or ""),
        "Personagem base": str(character.baseCharacter or character.name or ""),
        "Anime": str(character.anime or ""),
        "Classe": str(character.charType or ""),
        "Cobertura": "Voz propria" if any(action_voices.values()) else "Sem voz",
        "Arquivo proprio": f"sounds/{own}" if own else "",
        "Basico": f"sounds/{action_voices['basic']}" if action_voices["basic"] else "",
        "Carregado": f"sounds/{action_voices['charged']}" if action_voices["charged"] else "",
        "Ultimate": f"sounds/{action_voices['ultimate']}" if action_voices["ultimate"] else "",
    })

rows.sort(key=lambda row: (row["Personagem base"].casefold(), row["ID"]))
with CSV_PATH.open("w", newline="", encoding="utf-8-sig") as handle:
    writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)

own_rows = [row for row in rows if row["Cobertura"] == "Voz propria"]
silent_rows = [row for row in rows if row["Cobertura"] == "Sem voz"]
lines = [
    "# Audio de combate - cobertura de vozes (2026-07-27)",
    "",
    f"- Roster: **{len(rows)}** personagens/skins.",
    f"- Com pelo menos uma voz propria: **{len(own_rows)}**.",
    f"- Sem voz propria: **{len(silent_rows)}**.",
    "- Sem fallback generico: personagens sem fala permanecem em silencio.",
    "",
    "## Com voz propria",
    "",
    "| ID | Personagem | Basico | Carregado | Ultimate |",
    "|---:|---|---|---|---|",
]
for row in own_rows:
    lines.append(
        f'| {row["ID"]} | {row["Personagem"]} | `{row["Basico"]}` | '
        f'`{row["Carregado"]}` | `{row["Ultimate"]}` |'
    )

lines += [
    "",
    "## Sem voz propria",
    "",
    "Estes personagens permanecem em silencio ate receberem uma fala propria.",
    "",
    "| ID | Personagem | Anime | Classe |",
    "|---:|---|---|---|",
]
for row in silent_rows:
    lines.append(
        f'| {row["ID"]} | {row["Personagem"]} | {row["Anime"]} | {row["Classe"]} |'
    )

MD_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"OK relatorio: {len(own_rows)} com voz, {len(silent_rows)} sem voz")
print(CSV_PATH)
print(MD_PATH)
