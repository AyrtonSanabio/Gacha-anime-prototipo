"""Add the first curated v4 migration batch without rewriting tuned moves."""

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "cliente" / "res" / "data" / "combat_move_timelines.json"


CHARACTERS = {
    "20044": dict(label="Luffy Box", family="melee", fx="impact_physical", reaction="knockback"),
    "20049": dict(label="Luffy Egghead", family="energy", fx="energy_projectile", reaction="energy"),
    "20050": dict(label="Luffy Elbaf", family="heavy", fx="shockwave", reaction="knockdown"),
    "20057": dict(label="Luffy Monge", family="support", fx="wind", reaction="guard"),
    "20067": dict(label="Luffy Parkour", family="assassin", fx="speed_trail", reaction="launch"),
    "20125": dict(label="Zoro Carnaval", family="sword", fx="sword_diagonal", reaction="slash"),
    "20126": dict(label="Zoro Cavaleiro Sombrio", family="sword", fx="sword_cross", reaction="execution"),
    "20128": dict(label="Zoro Natal", family="sword", fx="ice", reaction="slash"),
    "20078": dict(label="Nami Alice", family="caster", fx="debuff", reaction="stagger"),
    "20079": dict(label="Nami Bruxa", family="support", fx="healing", reaction="guard"),
    "20081": dict(label="Nami Devil", family="caster", fx="fire", reaction="knockback"),
    "20088": dict(label="Nami Praia", family="caster", fx="water", reaction="launch"),
}

ACTION_NAMES = {
    "basic": "Ataque base",
    "charged": "Ataque carregado",
    "ultimate": "Ultimate",
}


def round_time(value: float) -> float:
    return round(value, 3)


def movement(family: str, duration: float, times: list[float]) -> list[dict]:
    forward = {
        "melee": 1.0, "heavy": .88, "assassin": 1.12, "sword": .92,
        "energy": .38, "caster": .30, "support": .16,
    }[family]
    lift = {"assassin": 15, "caster": 7, "energy": 5, "support": 4}.get(family, 3)
    rotation = {"sword": 9, "assassin": 13, "heavy": 5}.get(family, 4)
    return [
        dict(time=0, x=0, y=0, scale=1, rotation=0, easing="linear"),
        dict(time=times[1], x=-.12, y=-2, scale=.985, rotation=-rotation * .45, easing="sineIn"),
        dict(time=times[2], x=forward * .36, y=lift * .35, scale=1.025,
             rotation=rotation * .35, easing="outQuad"),
        dict(time=times[3], x=forward * .72, y=lift * .68, scale=1.05,
             rotation=-rotation * .55, easing="inOutQuad"),
        dict(time=times[4], x=forward, y=lift, scale=1.085,
             rotation=rotation, easing="outCubic"),
        dict(time=times[5], x=forward * .72, y=lift * .35, scale=1.035,
             rotation=rotation * .25, easing="sineOut"),
        dict(time=round_time(duration - .18), x=.22, y=0, scale=1.01,
             rotation=0, easing="sineOut"),
        dict(time=duration, x=0, y=0, scale=1, rotation=0, easing="sineOut"),
    ]


def make_move(character: dict, action: str) -> dict:
    durations = {"basic": 1.20, "charged": 1.44, "ultimate": 1.72}
    duration = durations[action]
    factor = duration / 1.20
    times = [round_time(value * factor) for value in (0, .15, .31, .49, .69, .88)]
    active_start = round_time(.27 * factor)
    active_end = round_time(.88 * factor)
    poses = [dict(time=time, frame=index + 1) for index, time in enumerate(times)]
    poses.extend([
        dict(time=round_time(duration - .18), frame=2),
        dict(time=duration, frame=1),
    ])

    events: list[dict] = []
    for index, time in enumerate(times):
        events.append(dict(
            time=time,
            type="audio_group",
            members=[dict(sequence=index + 1, frame=index + 1)],
        ))

    anticipation_fx = "speed_trail" if character["family"] in {"melee", "assassin", "sword"} else character["fx"]
    events.append(dict(time=times[1], type="fx", cue=anticipation_fx,
                       anchor="actor", layer="anticipation", scale=.72))

    first_contact = times[3]
    primary_contact = times[4]
    primary_reaction = character["reaction"]
    if action == "basic" and primary_reaction in {"execution", "knockdown"}:
        primary_reaction = "heavy"
    events.extend([
        dict(time=first_contact, type="contact", frame=4, strength="light",
             reaction="stagger", hitstopPreset="light", hitstop=.035,
             fx=character["fx"], primary=False),
        dict(time=first_contact, type="camera", preset="lightHit", mode="impact",
             strength=.25, zoom=1.012, duration=.15),
        dict(time=primary_contact, type="contact", frame=5,
             strength="ultimate" if action == "ultimate" else "heavy",
             reaction=primary_reaction, hitstopPreset="ultimate" if action == "ultimate" else "heavy",
             hitstop=.13 if action == "ultimate" else .095,
             fx=character["fx"], primary=True),
        dict(time=primary_contact, type="camera",
             preset="execution" if action == "ultimate" else "heavyHit",
             mode="impact", strength=1 if action == "ultimate" else .72,
             zoom=1.07 if action == "ultimate" else 1.042,
             duration=.25 if action == "ultimate" else .22),
    ])

    if action == "charged":
        events.append(dict(time=round_time(primary_contact + .04), type="fx_window",
                           cue=character["fx"], anchor="target", layer="residue",
                           scale=.82, duration=.24))
    elif action == "ultimate":
        hold_time = times[2]
        events.extend([
            dict(time=hold_time, type="hold", duration=.11, reason="ultimate_anticipation"),
            dict(time=hold_time, type="camera", preset="ultimateCharge", mode="shot",
                 focus="actor", zoom=1.055, duration=.38, inDuration=.09, outDuration=.14),
            dict(time=round_time(times[3] - .03), type="fx_window", cue=character["fx"],
                 anchor="actor" if character["family"] == "support" else "target",
                 layer="residue", scale=1.08, duration=.46),
            dict(time=primary_contact, type="screen_fx", mode="white_flash",
                 opacity=185, duration=.05, outDuration=.13, timeDomain="animation"),
        ])

    events.sort(key=lambda event: event["time"])
    return {
        "name": f'{character["label"]} - {ACTION_NAMES[action]}',
        "duration": duration,
        "phases": {
            "startup": [0, active_start],
            "active": [active_start, active_end],
            "recovery": [active_end, duration],
        },
        "poses": poses,
        "motion": movement(character["family"], duration, times),
        "events": events,
    }


def main() -> None:
    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    data["version"] = 4
    data["schema"] = "combat-move-timeline-v4"
    data.setdefault("defaults", {})["timeDomain"] = "animation"
    data["defaults"]["realTimeDomain"] = "real"
    for character_id, character in CHARACTERS.items():
        data["characters"][character_id] = {
            action: make_move(character, action)
            for action in ("basic", "charged", "ultimate")
        }
    for moves in data["characters"].values():
        ultimate = moves["ultimate"]
        if not any(event["type"] == "fx_window" for event in ultimate["events"]):
            primary = next(event for event in ultimate["events"]
                           if event["type"] == "contact" and event.get("primary"))
            window_duration = min(.38, ultimate["duration"] - primary["time"] - .04)
            ultimate["events"].append({
                "time": primary["time"], "type": "fx_window",
                "cue": primary.get("fx", "impact_physical"), "anchor": "target",
                "layer": "residue", "scale": 1.05,
                "duration": round_time(window_duration),
            })
            ultimate["events"].sort(key=lambda event: event["time"])
    SOURCE.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"timeline v4: {len(data['characters'])} personagens")


if __name__ == "__main__":
    main()
