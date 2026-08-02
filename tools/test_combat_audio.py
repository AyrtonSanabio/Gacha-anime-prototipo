from pathlib import Path

import validate_game as validator


ROOT = Path(__file__).resolve().parents[1]
SOUNDS = ROOT / "cliente" / "res" / "sounds"


def lua_require(lua, name):
    value = lua.eval(f'require("{name}")')
    return value[0] if isinstance(value, tuple) else value


def lua_list(table):
    return [table[index] for index in range(1, len(table) + 1)]


lua = validator.new_runtime()
lua.execute("""
    AUDIO_CALLS = {}
    audio = {
        playSound = function(path) table.insert(AUDIO_CALLS, path) end,
        preloadSound = function(path) end,
    }
""")
character_audio = lua_require(lua, "app.logic.CharacterAudio")
combat_audio = lua_require(lua, "app.logic.CombatAudio")
audio_profiles = lua_require(lua, "app.logic.CombatAudioProfiles")
frame_audio = lua_require(lua, "app.logic.CombatFrameAudio")
character_data = lua_require(lua, "app.logic.CharacterData")
skills = lua_require(lua, "app.logic.Skills")
animation = lua_require(lua, "app.combat_animation")

roster = character_data.sampleRoster
own_voice = []
for index in range(1, len(roster) + 1):
    character = roster[index]
    voice = character_audio.voiceFile(character)
    if voice:
        own_voice.append((character.id, character.name, voice))
        assert (SOUNDS / voice).is_file(), f"voz ausente: {voice}"
    for action in ("basic", "charged", "ultimate"):
        assert character_audio.genericFor(character, action) is None, \
            f"voz generica ainda ativa: {character.id} {action}"

assert len(roster) == 264, f"roster inesperado: {len(roster)}"
assert len(own_voice) == 5, f"cobertura propria inesperada: {len(own_voice)}"


def character_by_id(character_id):
    return next(
        roster[index] for index in range(1, len(roster) + 1)
        if roster[index].id == character_id
    )


def combat_unit(character):
    kit = skills.kitFor(character)
    return lua.table_from({
        "id": character.id,
        "name": character.name,
        "baseCharacter": character.baseCharacter,
        "type": str(kit["class"] or character.charType or "atk"),
        "kit": kit,
    })


def plans(character_id, action):
    character = character_by_id(character_id)
    unit = combat_unit(character)
    skill = unit.kit[action]
    event_values = {"action": action, "skillName": skill.name}
    if not skills.isOffensive(skill):
        event_values["support"] = lua.table_from({"keyword": "heal"})
    event = lua.table_from(event_values)
    effect = str(animation.effectFor(unit, event) or "impact_physical")
    profile_result = audio_profiles.actionProfile(unit, event, effect)
    family = str(profile_result[0] if isinstance(profile_result, tuple) else profile_result)
    return (
        lua_list(combat_audio.startPlan(event, unit, effect)),
        lua_list(combat_audio.impactPlan(effect, event, unit)),
        family,
    )


generic_character = roster[1]
combat_audio.start(generic_character, lua.table_from({"action": "basic"}))
calls = lua_list(lua.globals().AUDIO_CALLS)
assert calls == ["sounds/sfx_swing.mp3"], calls

lua.execute("AUDIO_CALLS = {}")
own_character = next(
    roster[index] for index in range(1, len(roster) + 1)
    if character_audio.voiceFile(roster[index])
)
character_audio.playFor(own_character, lua.table_from({"action": "ultimate"}))
assert lua_list(lua.globals().AUDIO_CALLS) == [
    "sounds/" + character_audio.voiceFile(own_character)
]

for mp3_path in sorted((SOUNDS / "voices").rglob("*.mp3")):
    data = mp3_path.read_bytes()
    assert len(data) > 2500, f"MP3 de voz vazio: {mp3_path.name}"
    assert data[:3] == b"ID3" or data[:1] == b"\xff", f"MP3 invalido: {mp3_path.name}"

for action in ("basic", "charged", "ultimate", "counter"):
    event = lua.table_from({"action": action})
    start = lua_list(combat_audio.startPlan(event))
    impact = lua_list(combat_audio.impactPlan("impact_physical", event))
    assert start, f"acao sem preparacao sonora: {action}"
    assert impact, f"acao sem impacto sonoro: {action}"
    for sound in start + impact:
        assert (SOUNDS / sound.removeprefix("sounds/")).is_file(), f"SFX ausente: {sound}"

fire_ultimate = lua_list(combat_audio.impactPlan(
    "fire", lua.table_from({"action": "ultimate"})
))
assert fire_ultimate == ["sounds/sfx_fire.mp3"]

support = lua_list(combat_audio.impactPlan(
    "healing", lua.table_from({"action": "ultimate", "support": True})
))
assert support == ["sounds/sfx_heal.mp3"]

nami_summer = character_by_id(20090)
assert character_audio.actionVoiceFile(nami_summer, "basic") is None
assert character_audio.actionVoiceFile(nami_summer, "charged") is None

lua.execute("AUDIO_CALLS = {}")
combat_audio.start(nami_summer, lua.table_from({"action": "basic"}))
assert lua_list(lua.globals().AUDIO_CALLS) == []

assert plans(20090, "basic")[1] == ["sounds/franchise/common/water_splash.mp3"]

# Composicoes especificas por franquia e tecnica.
# O Gohan dispara TRES vezes no basico (aprovado pelo usuario em 28/07) e a
# cauda do feixe fecha o golpe -- a camada de combat_audio_site.lua entra aqui.
assert plans(20018, "basic")[1] == [
    "sounds/franchise/dragon_ball/energy_blast_triple.mp3",
    "sounds/franchise/dragon_ball/energy_finish.mp3",
]
assert plans(20030, "ultimate")[1] == [
    "sounds/franchise/dragon_ball/kamehameha.mp3",
    "sounds/franchise/dragon_ball/energy_finish.mp3",
]
assert plans(20095, "charged")[1] == ["sounds/franchise/naruto/rasengan.mp3"]
assert plans(20115, "basic")[0] == [
    "sounds/franchise/naruto/teleport_sasuke.mp3",
    "sounds/franchise/naruto/jutsu_start.mp3",
]
assert plans(20043, "basic")[1] == ["sounds/franchise/one_piece/luffy_pistol.mp3"]
assert plans(20124, "ultimate")[1] == ["sounds/franchise/one_piece/zoro_slash.mp3"]
assert plans(20037, "basic")[1] == ["sounds/franchise/one_piece/kizaru_laser.mp3"]

# Teto de camadas: a revisao do gerenciador soma sons ao plano curado
# (combat_audio_site.lua). Sem limite isso vira lama -- houve um momento em que
# o basico do Gohan chegou a cinco sons no mesmo quadro, incluindo o disparo
# unico por cima da propria rajada tripla.
for index in range(1, len(roster) + 1):
    for action in ("basic", "charged", "ultimate"):
        start_paths, impact_paths, _ = plans(roster[index].id, action)
        character_id = roster[index].id
        assert len(start_paths) <= 3, (character_id, action, start_paths)
        assert len(impact_paths) <= 4, (character_id, action, impact_paths)
        assert len(set(impact_paths)) == len(impact_paths), (character_id, action, impact_paths)

# Corte nunca recebe pancada; pugilista nunca recebe corte.
for character_id in (20004, 20038, 20077, 20110, 20117, 20118, 20120,
                     20124, 20125, 20126, 20127, 20128, 20133, 20134, 20136):
    for action in ("basic", "charged", "ultimate"):
        _, impact_paths, family = plans(character_id, action)
        assert family == "sword", (character_id, action, family)
        joined = " ".join(impact_paths).lower()
        assert "sfx_hit_" not in joined and "punch" not in joined, \
            f"corte com pancada: {character_id} {action} {impact_paths}"

for action in ("basic", "charged", "ultimate"):
    _, sasuke_paths, _ = plans(20115, action)
    assert all("punch" not in path and "sfx_hit_" not in path for path in sasuke_paths)

for character_id in (20024, 20044, 20046, 20054, 20064, 20105):
    _, impact_paths, family = plans(character_id, "basic")
    assert family == "physical", (character_id, family)
    assert all("slash" not in path and "zoro" not in path for path in impact_paths)

# Nenhuma franquia recebe uma biblioteca de outra franquia.
prefix_by_franchise = {
    "dragon_ball": "/dragon_ball/",
    "naruto": "/naruto/",
    "one_piece": "/one_piece/",
    "jujutsu": "/jujutsu/",
}
for index in range(1, len(roster) + 1):
    character = roster[index]
    if character.id < 20000:
        continue
    unit = combat_unit(character)
    own_franchise = str(audio_profiles.franchiseFor(unit))
    for action in ("basic", "charged", "ultimate"):
        start_paths, impact_paths, _ = plans(character.id, action)
        for path in start_paths + impact_paths:
            for franchise, prefix in prefix_by_franchise.items():
                if prefix in path:
                    assert franchise == own_franchise, \
                        f"som cruzado: {character.id} {own_franchise} -> {path}"

for sound in lua_list(audio_profiles.allSounds()):
    assert sound.startswith("sounds/")
    assert (SOUNDS / sound.removeprefix("sounds/")).is_file(), f"asset ausente: {sound}"

# Cobertura e sincronia quadro a quadro das folhas dedicadas.
audited_ids = sorted(int(character_id) for character_id, _ in frame_audio.AUDIT.items())
animated_ids = sorted(
    int(character_id) for character_id, value in animation.CHARACTER_ANIMATIONS.items()
    if int(character_id) >= 20000 and value is not None
)
assert audited_ids == animated_ids, \
    f"auditoria divergente das folhas: audit={len(audited_ids)} anim={len(animated_ids)}"
assert len(audited_ids) == 77


def frame_timeline(character_id, action):
    unit = combat_unit(character_by_id(character_id))
    event = lua.table_from({"action": action})
    timeline = frame_audio.timelineFor(unit, event)
    result = []
    for index in range(1, len(timeline) + 1):
        entry = timeline[index]
        sounds = lua_list(entry.sounds)
        assert 1 <= entry.frame <= 6
        for sound in sounds:
            assert (SOUNDS / sound.removeprefix("sounds/")).is_file(), sound
        result.append((entry.frame, sounds))
    return result


timeline_count = 0
for character_id in audited_ids:
    for action in ("basic", "charged", "ultimate"):
        timeline = frame_timeline(character_id, action)
        assert timeline, f"timeline vazia: {character_id} {action}"
        family = str(frame_audio.AUDIT[character_id][action].family)
        if family == "sword":
            paths = " ".join(path for _, sounds in timeline for path in sounds).lower()
            assert "sfx_hit_" not in paths and "punch" not in paths, \
                f"timeline de espada com pancada: {character_id} {action} {paths}"
        haki_sounds = [
            path for _, sounds in timeline for path in sounds
            if "haki" in path.lower()
        ]
        assert len(haki_sounds) <= 1, \
            f"mais de um Haki na mesma acao: {character_id} {action} {haki_sounds}"
        timeline_count += 1
assert timeline_count == 231

sabo_basic = dict(frame_timeline(20105, "basic"))
assert "sounds/sfx_hit_1.mp3" in sabo_basic[3]
assert 5 in sabo_basic
sabo_charged = dict(frame_timeline(20105, "charged"))
assert 5 in sabo_charged and 6 in sabo_charged
assert "sounds/sfx_impact.mp3" in sabo_charged[6]

kaido_charged = frame_timeline(20132, "charged")
assert sum("armament_haki" in path for _, sounds in kaido_charged for path in sounds) == 1
kaido_ultimate = frame_timeline(20132, "ultimate")
assert sum("armament_haki" in path for _, sounds in kaido_ultimate for path in sounds) == 1

sasuke_basic = dict(frame_timeline(20112, "basic"))
assert all(frame in sasuke_basic for frame in (3, 4, 5))
assert "sounds/franchise/naruto/chidori.mp3" in sasuke_basic[5]
assert "sounds/sfx_thunder.mp3" in sasuke_basic[5]
sasuke_charged = dict(frame_timeline(20112, "charged"))
assert "sounds/sfx_hit_2.mp3" in sasuke_charged[4]
assert "sounds/franchise/naruto/chidori.mp3" in sasuke_charged[5]

unit = combat_unit(character_by_id(20112))
event = lua.table_from({"action": "basic"})
assert lua_list(frame_audio.soundsAt(unit, event, 7, 5)) == [], \
    "retorno 6->1 nao pode repetir o impacto"

scene = (ROOT / "cliente/src/app/views/BattleScene.lua").read_text(encoding="utf-8")
cinematic = (ROOT / "cliente/src/app/combat_animation.lua").read_text(encoding="utf-8")
world_boss = (ROOT / "cliente/src/app/views/WorldBossScene.lua").read_text(encoding="utf-8")
assert scene.count("CombatAudio.start(unit, event)") == 1
assert "CombatAudio.impact(effect, event, unit)" in scene
assert "CombatAudio.impact(effect, event, attacker)" in cinematic
assert cinematic.count("CombatAudio.frame(") >= 3
assert cinematic.count("CombatAudio.group(") >= 2
assert "CombatAudio.start(entry.unit, event)" in world_boss
assert "CombatAnimation.playStageAttack" in world_boss
assert "local function playHit" not in scene
assert "CombatAudio.start(attacker, event)" not in cinematic

print(
    "OK combat_audio: "
    f"{len(roster)} personagens, {len(own_voice)} vozes proprias, "
    f"zero vozes genericas, {timeline_count} acoes sincronizadas por quadro"
)
