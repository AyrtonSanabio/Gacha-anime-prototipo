"""Validação repetível do protótipo sem tocar no save do jogador."""

from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "cliente" / "src"
RES = ROOT / "cliente" / "res"
HUD = RES / "hud"
PYLUA = Path(os.environ.get("PYLUA_DIR", r"A:\Tools\pylua"))
COMBAT_FX = (
    "debuff", "energy_projectile", "fire", "healing", "ice",
    "impact_physical", "lightning", "shield_break", "shield_form",
    "shockwave", "speed_trail", "sword_cross", "sword_diagonal", "water",
    "wind",
)


def load_lupa():
    if PYLUA.is_dir():
        sys.path.insert(0, str(PYLUA))
    from lupa import lua51

    return lua51


def new_runtime():
    lua51 = load_lupa()
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute("cc = {}; math.randomseed(20260712)")
    lua.execute(
        f'package.path = "{SRC.as_posix()}/?.lua;'
        f'{SRC.as_posix()}/?/init.lua;" .. package.path'
    )
    return lua


def lua_require(lua, module: str):
    value = lua.eval(f'require("{module}")')
    return value[0] if isinstance(value, tuple) else value


def compile_lua(lua) -> int:
    compiler = lua.eval(
        "function(source) local f,e=loadstring(source); return f~=nil,e end"
    )
    paths = sorted(SRC.rglob("*.lua"))
    failures = []
    for path in paths:
        ok, error = compiler(path.read_text(encoding="utf-8-sig"))
        if not ok:
            failures.append(f"{path.relative_to(ROOT)}: {error}")
    if failures:
        raise AssertionError("Falhas de sintaxe:\n" + "\n".join(failures))
    return len(paths)


def validate_source_guards() -> str:
    failures = []
    state_leaks = []
    # No quick-cocos2d-x, atribuir um retorno descartado a `_` sem declara-lo
    # local tenta criar uma global e aborta a cena em runtime. `for _, value` e
    # `local value, _` continuam validos; somente atribuicoes nuas sao barradas.
    bare_discard = re.compile(r"^\s*(?!local\b)[A-Za-z][A-Za-z0-9_]*\s*,\s*_\s*[,=]")
    for path in sorted(SRC.rglob("*.lua")):
        for line_number, line in enumerate(
            path.read_text(encoding="utf-8-sig").splitlines(), 1
        ):
            if bare_discard.search(line):
                failures.append(f"{path.relative_to(ROOT)}:{line_number}: {line.strip()}")
            if "app/views" in path.as_posix():
                if "shared.save()" in line or re.search(
                    r"shared\.playerCurrency\.[A-Za-z_]+\s*=", line
                ):
                    state_leaks.append(
                        f"{path.relative_to(ROOT)}:{line_number}: {line.strip()}"
                    )
    if failures:
        raise AssertionError(
            "Atribuicao a `_` global proibida pelo runtime:\n" + "\n".join(failures)
        )
    if state_leaks:
        raise AssertionError(
            "Tela alterando persistencia/moeda sem StateService:\n"
            + "\n".join(state_leaks)
        )
    return "source_runtime_guards"


def validate_ui_comfort_contract() -> str:
    views = SRC / "app" / "views"
    ui_source = (SRC / "app" / "ui.lua").read_text(encoding="utf-8-sig")
    shop = (views / "ShopScene.lua").read_text(encoding="utf-8-sig")
    roster = (views / "RosterScene.lua").read_text(encoding="utf-8-sig")
    inventory = (views / "InventoryScene.lua").read_text(encoding="utf-8-sig")
    recruit = (views / "RecruitScene.lua").read_text(encoding="utf-8-sig")
    recruit_banner = (views / "RecruitBannerScene.lua").read_text(encoding="utf-8-sig")
    main = (views / "MainScene.lua").read_text(encoding="utf-8-sig")
    market = (views / "BellyMarketScene.lua").read_text(encoding="utf-8-sig")
    modes = (views / "ModesScene.lua").read_text(encoding="utf-8-sig")
    explore = (views / "ExploreScene.lua").read_text(encoding="utf-8-sig")
    campaign = (views / "CampaignScene.lua").read_text(encoding="utf-8-sig")
    hilo = (views / "EventHiLoScene.lua").read_text(encoding="utf-8-sig")
    world_boss = (views / "WorldBossScene.lua").read_text(encoding="utf-8-sig")
    quests = (views / "QuestsScene.lua").read_text(encoding="utf-8-sig")
    battle_scene = (views / "BattleScene.lua").read_text(encoding="utf-8-sig")
    battle_report = (SRC / "app" / "logic" / "BattleReport.lua").read_text(
        encoding="utf-8-sig"
    )
    battle_report_overlay = (views / "BattleReportOverlay.lua").read_text(
        encoding="utf-8-sig"
    )
    combat_animation = (SRC / "app" / "combat_animation.lua").read_text(encoding="utf-8-sig")
    timeline_player = (SRC / "app" / "logic" / "CombatTimelinePlayer.lua").read_text(
        encoding="utf-8-sig"
    )
    battle_facing = (SRC / "app" / "logic" / "BattleFacing.lua").read_text(encoding="utf-8-sig")

    assert "no.nucleo:clear()" in ui_source and "rarityCode >= 3" in ui_source, (
        "orbes do recruit devem redesenhar a cor e escalar brilho por raridade"
    )
    assert "self:addChild(pageContainer, 6)" in shop, (
        "grade da loja deve ficar acima do painel branco"
    )
    assert "artW, artH, not owned" in roster, (
        "tripulantes obtidos devem permanecer coloridos"
    )
    assert "animateItemIcon" in inventory and "glow_sparkle.png" in inventory, (
        "itens da mochila devem manter movimento e brilho"
    )
    assert 'ui.background(self, "fundo_recruit_gacha.png")' in recruit, (
        "seletor de recruit deve manter o fundo luminoso"
    )
    assert "Naruto Uzumaki (Seis Caminhos)" in recruit, (
        "card de Naruto deve priorizar um representante curado"
    )
    assert (
        "setCinematicStageVisible(false)" in battle_scene
        and "onCancel = function() setCinematicStageVisible(true) end" in battle_scene
    ), "cinematica deve ocultar copias do palco e restaurar no cancelamento"
    assert (
        "battleReport:record(unit, hpChanges)" in battle_scene
        and "BattleReportOverlay.show" in battle_scene
        and "DelayTime:create(3.0)" not in battle_scene
        and "damageDealt" in battle_report
        and "damageReceived" in battle_report
        and '"CAUSADO"' in battle_report_overlay
        and '"RECEBIDO"' in battle_report_overlay
        and '"CONTINUAR"' in battle_report_overlay
    ), "resultado deve manter relatorio numerico ate o jogador continuar"
    assert "shouldMirrorAnimation" in combat_animation and "[20112] = false" in battle_facing, (
        "quadros do Sasuke Muay Thai devem ter orientacao independente do roster"
    )
    assert "curatedFeatured" in recruit_banner and "Itachi Uchiha (Anbu)" in recruit_banner, (
        "pools de Naruto devem usar destaques curados"
    )
    assert 'ui_banner_frame.png' in main and 'ABRIR RECRUIT' in main, (
        "banner do hub deve manter moldura, navegacao e CTA"
    )
    assert 'fundo_recruit_gacha.png' in ui_source and 'NOVO HEROI' in ui_source, (
        "reveal de personagem deve usar palco colorido em vez da pagina branca"
    )
    assert all(token in market for token in ('key = "coin"', 'key = "energy"',
        'key = "diamond"', 'resourceLabels', 'label:setString')), (
        "Market deve exibir e atualizar moedas, stamina e diamantes"
    )
    assert 'EventRPSScene' not in modes and 'EventRPSScene' not in explore, (
        "pedra-papel-tesoura deve existir apenas em Eventos"
    )
    assert 'Bau' not in explore and 'EventChestScene' not in explore, (
        "Adventure nao deve restaurar a antiga opcao de bau"
    )
    assert 'enterScene("ExploreScene")' in campaign, (
        "voltar da campanha deve retornar ao Adventure"
    )
    assert all(token in hilo for token in (
        'Events.cancelAttempt(shared)',
        'cc.Menu:create(startBtn, higherBtn, lowerBtn, bankBtn)',
        'setControl(higherBtn, higherText, on, on)',
        'setControl(lowerBtn, lowerText, on, on)',
    )) and 'cc.MenuItemLabel:create' not in hilo and 'createTitleLabel' not in hilo, (
        "Maior ou Menor deve usar um unico menu com hitboxes grandes e sincronizados"
    )
    assert 'sigil:drawCircle(sigilCenter, radius, 0, 72, false,\n            cc.c4f(' in ui_source, (
        "reveal do Recruit deve usar a assinatura compativel de DrawNode.drawCircle"
    )
    assert all(token in world_boss for token in (
        'ULTIMATE EM CADEIA', 'CombatAnimation.playStageAttack',
        'playNext(index + 1)', 'fitActiveSprite(frameSprite)',
    )) and 'entry.sprite:setTexture' not in world_boss, (
        "World Boss deve tocar ultimates sequenciais, sonoras e confinadas ao palco"
    )
    assert 'if context.onPose then context.onPose(pose, path, context.sprite) end' in timeline_player \
        and 'onPose = options.onPose' in combat_animation, (
        "timeline deve permitir reajustar o enquadramento a cada troca de quadro"
    )
    assert 'PROGRESSO DIARIO' in quests and 'statePill' in quests, (
        "Missoes devem manter hierarquia visual e estado legivel"
    )
    assert 'not string.find(attackerName, "sasuke"' in combat_animation, (
        "Sasuke deve teleportar sem criar clone atacante"
    )
    assert '[20112] = true' in battle_facing, (
        "Sasuke Muay Thai deve olhar para a direita no time do jogador"
    )
    return "ui_comfort_contract"


def validate_persistence() -> str:
    source = (SRC / "app" / "persistence.lua").read_text(encoding="utf-8-sig")
    forced_dir = 'local FORCED_SAVE_DIR = "C:/Users/admin/AppData/Local/HelloLua/"'
    assert forced_dir in source, (
        "persistence.lua deve manter o caminho fixo do save usado pelo DevManager"
    )
    executable_source = "\n".join(
        line for line in source.splitlines()
        if not line.lstrip().startswith("--")
    )
    assert 'os.getenv("LOCALAPPDATA")' not in executable_source, (
        "LOCALAPPDATA nao e confiavel dentro do runtime Cocos; use FORCED_SAVE_DIR"
    )

    previous = os.environ.get("GACHA_TEST_SAVE_DIR")
    try:
        with tempfile.TemporaryDirectory(prefix="gacha_persistence_") as temp_dir:
            os.environ["GACHA_TEST_SAVE_DIR"] = Path(temp_dir).as_posix() + "/"
            lua = new_runtime()
            lua.execute(
                r'''
                local P = require("app.persistence")
                P.wipe()
                assert(P.save({ playerCurrency={ coin=123, diamond=7 }, ownedCharacters={1,5} }))
                local first = assert(P.load())
                assert(first.playerCurrency.coin == 123 and #first.ownedCharacters == 2)

                assert(P.save({ playerCurrency={ coin=456, diamond=9 }, ownedCharacters={1,5,8} }))
                local second = assert(P.load())
                assert(second.playerCurrency.coin == 456 and #second.ownedCharacters == 3)

                local f = assert(io.open(P.savePath(), "w"))
                f:write("return { arquivo_corrompido = ")
                f:close()
                local recovered = assert(P.load())
                assert(recovered.playerCurrency.coin == 123)
                assert(#recovered.ownedCharacters == 2)
                P.wipe()
                '''
            )
    finally:
        if previous is None:
            os.environ.pop("GACHA_TEST_SAVE_DIR", None)
        else:
            os.environ["GACHA_TEST_SAVE_DIR"] = previous
    return "persistence_roundtrip"


def validate_image(path: Path) -> None:
    with Image.open(path) as image:
        width, height = image.size
        image.verify()
    # verify() checks the container, but truncated pixel streams can still pass.
    # Reopen and decode every pixel to catch files that Cocos cannot render.
    with Image.open(path) as image:
        image.load()
    if width < 2 or height < 2:
        raise AssertionError(f"Imagem sem dimensão útil: {path} ({width}x{height})")


def validate_assets(lua) -> dict[str, int]:
    roster = lua_require(lua, "app.logic.roster_data")
    items = lua_require(lua, "app.items")
    music = lua_require(lua, "app.music")
    combat_animation = lua_require(lua, "app.combat_animation")
    checked: set[Path] = set()
    missing: list[str] = []
    animation_frame_count = 0

    for _, character in roster.items():
        for field in ("portrait", "fullbody"):
            relative = character[field]
            path = HUD / relative
            if not path.is_file():
                missing.append(f"personagem {character['id']} {field}: {relative}")
            else:
                checked.add(path)

    for _, item in items.items():
        relative = item["img"]
        path = HUD / relative
        if not path.is_file():
            missing.append(f"item {item['key']}: {relative}")
        else:
            checked.add(path)

    for _, entry in music.BACKGROUNDS.items():
        path = HUD / entry["file"]
        if not path.is_file():
            missing.append(f"background: {entry['file']}")
        else:
            checked.add(path)

    for _, entry in music.TRACKS.items():
        path = RES / entry["file"]
        if not path.is_file():
            missing.append(f"música: {entry['file']}")

    for section, relative in music.SECTION_TRACKS.items():
        if not (RES / relative).is_file():
            missing.append(f"música de {section}: {relative}")

    animations = [
        animation for _, animation in combat_animation.CHARACTER_ANIMATIONS.items()
    ]
    for _, variants in combat_animation.CHARACTER_ANIMATION_VARIANTS.items():
        animations.extend(animation for _, animation in variants.items())
    animation_names: set[str] = set()
    for animation in animations:
        if animation["name"] in animation_names:
            raise AssertionError(f"Animação de personagem duplicada: {animation['name']}")
        animation_names.add(animation["name"])
        for _, relative in animation["frames"].items():
            path = HUD / relative
            animation_frame_count += 1
            if not path.is_file():
                missing.append(f"quadro de personagem: {relative}")
            else:
                checked.add(path)

    explicit = re.compile(
        r'''["']((?:hud|sounds|fonts)/[^"']+\.(?:png|jpe?g|webp|mp3|wav|ogg|ttf))["']''',
        re.IGNORECASE,
    )
    for source in SRC.rglob("*.lua"):
        for relative in explicit.findall(source.read_text(encoding="utf-8-sig")):
            # Referencias com placeholders sao montadas em runtime e nao podem
            # ser tratadas como um caminho literal de asset.
            if "%" in relative:
                continue
            path = RES / relative
            if not path.is_file():
                missing.append(f"{source.relative_to(SRC)}: {relative}")
            elif path.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}:
                checked.add(path)

    fx_root = HUD / "fx" / "combat"
    for effect in COMBAT_FX:
        frames = sorted((fx_root / effect).glob("frame_*.png"))
        if len(frames) != 8:
            missing.append(f"efeito {effect}: esperados 8 quadros, encontrados {len(frames)}")
            continue
        has_visible_pixels = False
        for frame in frames:
            with Image.open(frame) as image:
                if image.mode != "RGBA":
                    raise AssertionError(f"Efeito sem RGBA: {frame} ({image.mode})")
                alpha_min, alpha_max = image.getchannel("A").getextrema()
                if alpha_min != 0:
                    raise AssertionError(f"Efeito sem fundo transparente: {frame}")
                has_visible_pixels = has_visible_pixels or alpha_max > 0
            checked.add(frame)
        if not has_visible_pixels:
            raise AssertionError(f"Efeito inteiramente vazio: {effect}")

    if missing:
        raise AssertionError("Assets ausentes:\n" + "\n".join(sorted(set(missing))))
    for path in sorted(checked):
        validate_image(path)
    return {
        "characters": len(list(roster.items())),
        "items": len(list(items.items())),
        "visuals": len(checked),
        "combat_fx": len(COMBAT_FX) * 8,
        "character_animation_frames": animation_frame_count,
    }


LOGIC_TESTS = r'''
local results = {}
local function test(name, fn)
    local ok, err = pcall(fn)
    if not ok then error(name .. ": " .. tostring(err)) end
    results[#results + 1] = name
end

local CharacterData = require("app.logic.CharacterData")
local CharacterRegistry = require("app.characters.CharacterRegistry")
local ITEMS = require("app.items")
local ArtBounds = require("app.logic.art_bounds")
local Skills = require("app.logic.Skills")

test("roster_schema", function()
    local ids = {}
    local validClass = { tank=true, atk=true, skill=true, assassino=true, suporte=true }
    assert(#CharacterData.sampleRoster > 0)
    for _, c in ipairs(CharacterData.sampleRoster) do
        assert(type(c.id) == "number" and not ids[c.id], "id duplicado " .. tostring(c.id))
        ids[c.id] = true
        assert(type(c.name) == "string" and c.name ~= "")
        assert(c.rarityCode >= 0 and c.rarityCode <= 3)
        assert(validClass[c.charType], "classe inválida em " .. tostring(c.id))
        assert(c.hpBase > 0 and c.atkBase > 0 and c.defPhysicalBase >= 0)
        assert(c.critRateBase >= 0 and c.critRateBase <= 1)
        assert(type(c.portrait) == "string" and type(c.fullbody) == "string")
        assert(ArtBounds[c.portrait], "sem limites alfa: " .. c.portrait)
        assert(ArtBounds[c.fullbody], "sem limites alfa: " .. c.fullbody)
        local kit = Skills.kitFor(c)
        for _, key in ipairs({ "basic", "charged", "ultimate", "passive" }) do
            local skill = kit[key]
            assert(type(skill.name) == "string" and skill.name ~= "",
                "skill sem nome: " .. tostring(c.id) .. "/" .. key)
            assert(type(skill.desc) == "string" and skill.desc ~= "",
                "skill sem descricao: " .. tostring(c.id) .. "/" .. key)
        end
    end
end)

test("curated_skins_and_filters", function()
    local SkinThemes = require("app.logic.SkinThemes")
    local validCategories = {}
    for _, filter in ipairs(SkinThemes.CATEGORY_DEFS) do
        if filter.key then validCategories[filter.key] = true end
    end

    local curatedCount = 0
    local jjkCount = 0
    local removedSkinIds = {
        [20045]=true, [20058]=true, [20059]=true, [20060]=true, [20061]=true,
        [20062]=true, [20063]=true, [20071]=true, [20073]=true,
    }
    for _, c in ipairs(CharacterData.sampleRoster) do
        assert(not (c.id >= 106 and c.id <= 157), "skin artificial antiga de One Piece")
        assert(not (c.id >= 1001 and c.id <= 1022), "skin artificial antiga de Naruto")
        assert(not (c.id >= 2001 and c.id <= 2007), "skin artificial antiga de Dragon Ball")
        assert(not (c.id >= 3001 and c.id <= 3002), "skin artificial antiga de JJK")
        assert(not removedSkinIds[c.id], "skin reservada ainda ativa: " .. tostring(c.id))

        if c.assetOrigin == "user_ready_folder" then
            curatedCount = curatedCount + 1
            assert(type(c.baseCharacter) == "string" and c.baseCharacter ~= "")
            assert(type(c.skinTheme) == "string" and c.skinTheme ~= "")
            assert(validCategories[c.skinCategory], "categoria desconhecida: " .. tostring(c.skinCategory))
            assert(type(c.sourceFile) == "string" and c.sourceFile ~= "")
        end
        if c.anime == "Jujutsu Kaisen" then jjkCount = jjkCount + 1 end
    end

    assert(#CharacterData.sampleRoster == 264, "total ativo inesperado")
    assert(curatedCount == 124, "total de skins prontas inesperado")
    assert(jjkCount == 8, "Jujutsu Kaisen deveria ter 8 skins")
end)

test("new_tank_kits", function()
    local Combat = require("app.logic.Combat")

    local whitebeard = Combat.makeRawUnit({ id=20130, name="Barba Branca", slot=1,
        team="player", type="tank", hp=15000, atk=2500, defPhysical=900, defMagical=850 })
    local ally = Combat.makeRawUnit({ id=9001, name="Aliado", slot=2,
        team="player", type="atk", hp=10000, atk=2000, defPhysical=500, defMagical=500 })
    local enemy = Combat.makeRawUnit({ id=9002, name="Inimigo", slot=1,
        team="enemy", type="atk", hp=12000, atk=3000, defPhysical=500, defMagical=500 })
    local battle = Combat.newBattle({ whitebeard, ally }, { enemy })
    ally.hp = math.floor(ally.maxHp * .50)
    Combat.resolveAction(battle, whitebeard, "basic", enemy)
    local allyBefore, guardianBefore = ally.hp, whitebeard.hp
    local redirected = Combat.strike(enemy, ally, 100, false,
        { battle=battle, action="basic", actionToken={} })
    assert(redirected.redirectedTo == whitebeard.name and whitebeard.hp < guardianBefore,
        "Guardiao Absoluto nao recebeu a parcela transferida")
    assert(ally.hp < allyBefore and redirected.redirectedDamage > 0,
        "aliado protegido nao recebeu a divisao esperada")

    local kaido = Combat.makeRawUnit({ id=20132, name="Kaido", slot=1,
        team="player", type="tank", hp=15500, atk=2500, defPhysical=980, defMagical=920 })
    local attacker = Combat.makeRawUnit({ id=9003, name="Agressor", slot=1,
        team="enemy", type="atk", hp=12000, atk=3000, defPhysical=500, defMagical=500 })
    local plateBattle = Combat.newBattle({ kaido }, { attacker })
    local token = {}
    local first = Combat.strike(attacker, kaido, 100, false,
        { battle=plateBattle, action="basic", actionToken=token })
    local second = Combat.strike(attacker, kaido, 100, false,
        { battle=plateBattle, action="basic", actionToken=token })
    assert(kaido.special.plates.value == 5, "multi-hit consumiu mais de uma Placa")
    assert(first.damage > 0 and second.damage > 0, "reducao de Placas anulou dano indevidamente")
end)

test("character_registry", function()
    assert(CharacterRegistry.selfTest())
    assert(#CharacterRegistry.all() == #CharacterData.sampleRoster)
    local validClass = { tank=true, atk=true, skill=true, assassino=true, suporte=true }
    for _, character in ipairs(CharacterData.sampleRoster) do
        local definition = CharacterRegistry.get(character.id)
        assert(definition.identity == character)
        assert(validClass[definition.combat.class])
        assert(definition.presentation.fullbody == character.fullbody)
    end
end)

test("state_service", function()
    assert(require("app.services.StateService").selfTest())
end)

test("battle_team_builder", function()
    local Builder = require("app.battle.BattleTeamBuilder")
    local Formation = { slots = function() return { 20039, 20040, 20041, 20042, 20043, 20044 } end }
    local player = Builder.player({}, Formation, CharacterData)
    local enemyA = Builder.enemy(CharacterData, nil, Builder.seed("same"), 6)
    local enemyB = Builder.enemy(CharacterData, nil, Builder.seed("same"), 6)
    assert(#player == 6 and #enemyA == 6 and #enemyB == 6)
    local seen = {}
    for slot, character in ipairs(enemyA) do
        assert(not seen[character.id])
        seen[character.id] = true
        assert(enemyB[slot].id == character.id)
    end
end)

test("sasuke_the_last_ultimate_is_offensive", function()
    local Combat = require("app.logic.Combat")
    local sasuke = Combat.makeRawUnit({ id=20115, name="Sasuke Uchiha (The Last)", slot=1,
        team="player", type="suporte", hp=9000, atk=2300,
        defPhysical=500, defMagical=520, damageType=2 })
    local enemy = Combat.makeRawUnit({ id=99001, name="Alvo", slot=1,
        team="enemy", type="tank", hp=18000, atk=1800,
        defPhysical=650, defMagical=650 })
    local battle = Combat.newBattle({ sasuke }, { enemy })
    sasuke.sp = sasuke.maxSp
    local before = enemy.hp
    local event = Combat.resolveAction(battle, sasuke, "ultimate", enemy)
    assert(sasuke.type == "assassino", "kit do Sasuke The Last nao corrigiu a classe")
    assert(event and not event.support and event.targetSlot == enemy.slot,
        "ultimate do Sasuke The Last nao escolheu o inimigo")
    assert(event.damage > 0 and enemy.hp < before and #event.hits == 4,
        "ultimate do Sasuke The Last ainda nao executa os quatro ataques")
end)

test("initial_sp_applied_to_both_teams", function()
    -- Antes este teste travava initialSp == 90, que era um valor de TESTE (a 10
    -- SP da ultimate). O que precisa valer sempre e o INVARIANTE: o SP inicial
    -- vem do config e e aplicado igualmente aos dois times, depois de
    -- CharacterKits.prepareBattle. O numero em si e balanceamento.
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local CharacterData = require("app.logic.CharacterData")
    local a = Combat.makeUnit(CharacterData.sampleRoster[1], nil, "player", 1)
    local b = Combat.makeUnit(CharacterData.sampleRoster[2], nil, "enemy", 1)
    local battle = Combat.newBattle({ a }, { b })
    assert(type(Config.initialSp) == "number"
        and Config.initialSp >= 0 and Config.initialSp <= 100,
        "SP inicial configurado incorretamente")
    local expectedA = math.floor(a.maxSp * Config.initialSpRatio + 0.5)
    local expectedB = math.floor(b.maxSp * Config.initialSpRatio + 0.5)
    assert(battle.player[1].sp == expectedA and battle.enemy[1].sp == expectedB,
        "os dois times devem iniciar com metade do custo da propria ultimate")
end)

test("combat_animation_profiles", function()
    local Animation = require("app.combat_animation")
    local expected = {
        -- GERADO por update_validate.py: espelha PROFILES/CHARACTER_ANIMATIONS reais
        20002, 20004, 20006, 20007, 20008, 20009, 20011, 20012, 20013, 20014,
        20015, 20016, 20017, 20018, 20020, 20023, 20024, 20025, 20029, 20030,
        20031, 20032, 20033, 20034, 20035, 20037, 20039, 20040, 20041, 20044,
        20049, 20050, 20052, 20055, 20056, 20057, 20066, 20067, 20068, 20075,
        20077, 20078, 20079, 20080, 20081, 20083, 20085, 20088, 20089, 20090,
        20094, 20095, 20099, 20100, 20102, 20105, 20106, 20107, 20108, 20109,
        20112, 20113, 20115, 20116, 20117, 20123, 20124, 20125, 20126, 20127,
        20128, 20130, 20131, 20132, 20133, 20134, 20136,
    }
    local count = 0
    for _ in pairs(Animation.PROFILES) do count = count + 1 end
    assert(count == #expected, "quantidade inesperada de perfis animados")
    for _, id in ipairs(expected) do
        assert(Animation.PROFILES[id], "personagem sem perfil exclusivo: " .. tostring(id))
    end
    assert(Animation.profileFor({id=20125,name="Roronoa Zoro (Carnaval)",type="atk"}).style == "sword",
        "Zoro nao recebeu o perfil generico de espada")
    local zoro = {id=20125,name="Roronoa Zoro (Carnaval)",type="atk"}
    assert(Animation.effectFor(zoro, {action="basic",skillName="Ataque"}) == "sword_diagonal")
    assert(Animation.effectFor(zoro, {action="ultimate",skillName="Santoryu"}) == "sword_cross")
    assert(Animation.effectFor({id=900001,name="Tank",type="tank"},
        {action="basic",skillName="Ataque"}) == "shockwave")
    assert(Animation.effectFor({id=900002,name="Mago",type="skill"},
        {action="ultimate",skillName="Bola de Fogo"}) == "fire")
    assert(Animation.effectFor({id=900003,name="Medico",type="suporte"},
        {support={keyword="heal"}}) == "healing")
    assert(Animation.effectFor({id=900004,name="Guardiao",type="suporte"},
        {support={keyword="shield"}}) == "shield_form")
    local expectedAnimations = {
        -- GERADO por update_validate.py: espelha PROFILES/CHARACTER_ANIMATIONS reais
        20002, 20004, 20006, 20007, 20008, 20009, 20011, 20012, 20013, 20014,
        20015, 20016, 20017, 20018, 20020, 20023, 20024, 20025, 20029, 20030,
        20031, 20032, 20033, 20034, 20035, 20037, 20039, 20040, 20041, 20044,
        20049, 20050, 20052, 20055, 20056, 20057, 20066, 20067, 20068, 20075,
        20077, 20078, 20079, 20080, 20081, 20083, 20085, 20088, 20089, 20090,
        20094, 20095, 20099, 20100, 20102, 20105, 20106, 20107, 20108, 20109,
        20112, 20113, 20115, 20116, 20117, 20123, 20124, 20125, 20126, 20127,
        20128, 20130, 20131, 20132, 20133, 20134, 20136,
    }
    local animationCount = 0
    for _ in pairs(Animation.CHARACTER_ANIMATIONS) do animationCount = animationCount + 1 end
    assert(animationCount == #expectedAnimations, "quantidade inesperada de animacoes completas")
    local names = {}
    for _, id in ipairs(expectedAnimations) do
        local animation = Animation.animationFor({id=id})
        assert(animation and #animation.frames == 6,
            "animacao completa ausente: " .. tostring(id))
        assert(animation.sequence[5] == 5,
            "quadro de contato fora do impacto: " .. tostring(id))
        assert(not names[animation.name], "nome de animacao duplicado: " .. animation.name)
        names[animation.name] = true
    end
    local eggheadBasic = Animation.animationFor({id=20049}, {action="basic"})
    local eggheadUltimate = Animation.animationFor({id=20049}, {action="ultimate"})
    assert(eggheadBasic and #eggheadBasic.frames == 6, "Egghead sem ataque basico")
    assert(eggheadUltimate and eggheadUltimate.name ~= eggheadBasic.name,
        "variantes do Egghead apontam para a mesma animacao")
    assert(Animation.animationFor({id=20050}) ~= nil, "Luffy Elbaf sem animacao")
    assert(Animation.animationFor({id=20045}) == nil, "animacao aplicada ao personagem errado")
    for _, class in ipairs({"tank", "atk", "skill", "assassino", "suporte"}) do
        local mock = { id=900000, name="Teste", type=class,
            fullbody="roster_silhouette.png", kit={basic={name="Ataque"}} }
        assert(Animation.hasProfile(mock), "classe sem animacao: " .. class)
    end
end)

test("state_merge", function()
    local Merge = require("app.logic.StateMerge")
    local defaults = {
        owned = { 5, 6, 7, 9, 10, 13 },
        formation = { selectedIds = { 5, 6, 7 }, label = "default" },
        settings = { volume = 1, newField = true },
    }
    local saved = {
        owned = { 5, 6 },
        formation = { selectedIds = { 6 } },
        settings = { volume = 0.4 },
    }
    local merged = Merge.deepMerge(defaults, saved)
    assert(#merged.owned == 2 and merged.owned[3] == nil)
    assert(#merged.formation.selectedIds == 1 and merged.formation.selectedIds[2] == nil)
    assert(merged.settings.volume == 0.4 and merged.settings.newField == true)
    local emptied = Merge.deepMerge({ ids = { 1, 2, 3 } }, { ids = {} })
    assert(#emptied.ids == 0 and emptied.ids[1] == nil)
end)

test("item_schema", function()
    local keys = {}
    for _, item in ipairs(ITEMS) do
        assert(not keys[item.key], "item duplicado " .. tostring(item.key))
        keys[item.key] = true
        assert(item.price >= 0)
        assert(item.currency == "coin" or item.currency == "diamond")
        if item.category == "Comida" or item.category == "Stamina" then
            assert(item.staminaRestore and item.staminaRestore > 0)
        elseif item.category == "XP" then
            assert(item.xpValue and item.xpValue > 0)
        elseif item.category == "Pedras" then
            assert(item.stoneColor and item.stoneLevel)
        end
    end
end)

test("inventory_transactions", function()
    local Actions = require("app.logic.InventoryActions")
    local saves = 0
    local shared = {
        inventory={ food_01=2, chest_test=1, xp_low=1 },
        playerCurrency={ coin=100, diamond=10, energy=20 },
        events={ taskProgress={} }, save=function() saves=saves+1 end,
    }
    local food = { key="food_01", category="Comida", price=500, currency="coin", staminaRestore=25 }
    local used, result = Actions.useDirect(shared, food)
    assert(used and result.kind == "stamina" and shared.inventory.food_01 == 1)
    assert(shared.playerCurrency.energy == 45 and saves == 1)

    local chest = { key="chest_test", category="Baús", price=10, currency="diamond" }
    local opened, reward = Actions.useDirect(shared, chest, function(low, high) return high end)
    assert(opened and reward.amount == 60 and shared.inventory.chest_test == 0)
    assert(shared.playerCurrency.diamond == 70 and shared.events.taskProgress.itemsOpened == 1)

    local xp = { key="xp_low", category="XP", price=500, currency="coin", xpValue=200 }
    local routed, reason = Actions.useDirect(shared, xp)
    assert(not routed and reason == "character_detail" and shared.inventory.xp_low == 1)

    local sold, sale = Actions.sell(shared, food)
    assert(sold and sale.amount == 250 and shared.inventory.food_01 == 0)
    assert(shared.playerCurrency.coin == 350)
    local empty, emptyReason = Actions.sell(shared, food)
    assert(not empty and emptyReason == "empty" and shared.inventory.food_01 == 0)
end)

test("equipment_progression", function()
    local Equipment = require("app.logic.Equipment")
    local Progression = require("app.logic.Progression")
    local previous = -1
    for tier = 0, Equipment.TIER_MAX do
        local value = Equipment.tierCoefficient(tier)
        assert(value >= previous)
        previous = value
    end
    local c = CharacterData.sampleRoster[1]
    local shared = { charProgress={}, characterShards={}, charEquip={}, equipment={} }
    Progression.addXp(shared, c.id, 1000000000)
    assert(Progression.get(shared, c.id).level == Progression.MAX_LEVEL)
    assert(Progression.addXp(shared, c.id, -100) == 0)
    assert(not Progression.useStone(shared, c.id, "invalid", 3))
    Progression.useStone(shared, c.id, "red", 3)
    assert(Progression.get(shared, c.id).hpB > 0)
    shared.characterShards[c.id] = 100000
    local upgrades = 0
    while true do
        local ok = Progression.starUp(shared, c)
        if not ok then break end
        upgrades = upgrades + 1
    end
    assert(upgrades >= 1 and Progression.totalStars(shared, c.id, c.stars) == Progression.MAX_STARS)
    local capped, _, capReason = Progression.starUp(shared, c)
    assert(not capped and capReason == "max")
end)

test("formation", function()
    local Formation = require("app.logic.Formation")
    local saves = 0
    local shared = { formation={selectedIds={}}, save=function() saves=saves+1 end }
    for i = 1, 6 do assert(Formation.addFirstEmpty(shared, i)) end
    assert(not Formation.addFirstEmpty(shared, 7))
    assert(Formation.count(shared) == 6)
    assert(Formation.isComplete(shared))
    Formation.remove(shared, 3)
    assert(Formation.count(shared) == 5 and saves >= 7)
    local ready, reason = Formation.validateForBattle(shared)
    assert(not ready and type(reason) == "string")
    assert(not Formation.place(shared, 0, 99))
    assert(not Formation.place(shared, 7, 99))
    assert(not Formation.clear(shared, -1))
    local guarded = { formation={selectedIds={}}, ownedCharacters={1}, save=function() end }
    assert(Formation.addFirstEmpty(guarded, 1))
    assert(not Formation.addFirstEmpty(guarded, 2))
    local variants = { formation={selectedIds={9,10}}, ownedCharacters={9,10}, save=function() end }
    assert(Formation.count(variants) == 2 and Formation.isPlaced(variants, 9))
    assert(Formation.addFirstEmpty(variants, 10))
    assert(Formation.count(variants) == 2 and Formation.isPlaced(variants, 10))
end)

test("lookup_indexes_and_formatting", function()
    -- Indices id->personagem e chave->item substituiram varreduras lineares em
    -- caminho quente. O que precisa continuar valendo e o CONTRATO: mesma
    -- resposta que a varredura daria, inclusive pra id/chave inexistente.
    local Progression = require("app.logic.Progression")
    for _, c in ipairs(CharacterData.sampleRoster) do
        local achado = CharacterData.getById(c.id)
        assert(achado ~= nil and achado.id == c.id, "getById perdeu o id " .. tostring(c.id))
    end
    assert(CharacterData.getById(-1) == nil, "getById devia devolver nil pra id inexistente")
    assert(CharacterData.getById(nil) == nil, "getById devia devolver nil pra id nil")

    local ITENS = require("app.items")
    local porChave = Progression.itemByKey()
    for _, it in ipairs(ITENS) do
        assert(porChave[it.key] == it, "indice de item divergiu em " .. tostring(it.key))
    end
    assert(porChave["__nao_existe__"] == nil)

    -- equipBonusPct: soma a % de cada artefato equipado, ignorando chave morta
    local alvo = CharacterData.sampleRoster[1]
    local primeiro = ITENS[1]
    local shared = { charEquip = { [alvo.id] = { [1] = primeiro.key, [2] = "__morto__" } } }
    local esperado = Progression.EQUIP_PCT[primeiro.rarity] or 0.01
    local obtido = Progression.equipBonusPct(shared, alvo.id)
    assert(math.abs(obtido - esperado) < 1e-9,
        string.format("equipBonusPct=%.4f esperado=%.4f", obtido, esperado))
    assert(Progression.equipBonusPct({ charEquip = {} }, alvo.id) == 0)

    -- getTeamCombatPower some com id inexistente em vez de quebrar
    local p = CharacterData.getTeamCombatPower({ alvo.id, -999 }, 1)
    assert(p == CharacterData.getCombatPower(alvo, 1), "getTeamCombatPower divergiu")

    -- formatPower: abaixo de 1000 mostrava "0K"
    assert(CharacterData.formatPower(0) == "0", CharacterData.formatPower(0))
    assert(CharacterData.formatPower(999) == "999", CharacterData.formatPower(999))
    assert(CharacterData.formatPower(1500) == "1K", CharacterData.formatPower(1500))
    assert(CharacterData.formatPower(2500000) == "2.5M", CharacterData.formatPower(2500000))
end)

test("offline_rewards", function()
    local Offline = require("app.logic.OfflineRewards")
    local HORA = 3600
    local function novoShared(agora)
        return { playerCurrency = { coin = 0 }, formation = { selectedIds = {} },
                 charProgress = {}, offline = { lastSeen = agora }, save = function() end }
    end
    local t0 = 1000000

    -- abaixo do piso nao paga, mas REANCORA (senao o tempo de sessao aberta
    -- viraria renda offline na proxima entrada)
    local s = novoShared(t0)
    local pago = Offline.claim(s, 0, t0 + 60)
    assert(not pago and s.playerCurrency.coin == 0, "pagou abaixo do piso")
    assert(s.offline.lastSeen == t0 + 60, "nao reancorou abaixo do piso")

    -- pagamento normal cresce com o tempo
    local s2 = novoShared(t0)
    local ok, r2 = Offline.claim(s2, 0, t0 + 2 * HORA)
    assert(ok and r2.coins > 0 and s2.playerCurrency.coin == r2.coins)
    local s3 = novoShared(t0)
    local _, r3 = Offline.claim(s3, 0, t0 + 4 * HORA)
    assert(r3.coins > r2.coins, "renda nao cresce com o tempo")

    -- TETO: 30 dias fora nao pode pagar mais que o teto configurado
    local s4 = novoShared(t0)
    local _, r4 = Offline.claim(s4, 0, t0 + 30 * 24 * HORA)
    local sTeto = novoShared(t0)
    local _, rTeto = Offline.claim(sTeto, 0, t0 + Offline.MAX_ACCUM_HOURS * HORA)
    assert(r4.capped and r4.coins == rTeto.coins, "teto de acumulo offline furou")

    -- poder da equipe aumenta a renda, mas com teto proprio
    local sA, sB = novoShared(t0), novoShared(t0)
    local _, rA = Offline.claim(sA, 0, t0 + HORA)
    local _, rB = Offline.claim(sB, 500000, t0 + HORA)
    assert(rB.coins > rA.coins, "poder nao influencia a renda")
    assert(Offline.powerMultiplier(10 ^ 9) <= Offline.POWER_BONUS_MAX + 1e-9,
        "multiplicador por poder sem teto")

    -- relogio pra tras nao gera renda (usuario mexeu na data do sistema)
    local s5 = novoShared(t0)
    local ok5, r5 = Offline.claim(s5, 0, t0 - 10 * HORA)
    assert(not ok5 and r5.coins == 0 and s5.playerCurrency.coin == 0,
        "relogio pra tras gerou moeda")
end)

test("recruit_featured_banner", function()
    -- Banner em destaque com prazo: sem servidor, a janela precisa ser
    -- calculavel so com o relogio local, senao cada boot sortearia um destaque
    -- diferente e a contagem regressiva mentiria.
    local Recruit = require("app.logic.Recruit")
    local Economy = require("app.logic.Economy")
    local DIA = 86400
    local t0 = Recruit.BANNER_EPOCH
    local total = #CharacterData.ANIMES

    -- a rotacao percorre TODOS os animes e volta ao inicio
    local vistos = {}
    for semana = 0, total - 1 do
        local b = Recruit.featuredBanner(t0 + semana * Recruit.BANNER_ROTATION_DAYS * DIA + 3600)
        assert(b, "sem banner em destaque na semana " .. semana)
        vistos[b.name] = true
    end
    local distintos = 0
    for _ in pairs(vistos) do distintos = distintos + 1 end
    assert(distintos == total, "a rotacao nao cobre todos os animes")
    assert(Recruit.featuredBanner(t0 + total * Recruit.BANNER_ROTATION_DAYS * DIA + 3600).name
        == Recruit.featuredBanner(t0 + 3600).name, "a rotacao nao fecha o ciclo")

    -- deterministico: mesmo instante, mesmo destaque
    assert(Recruit.featuredBanner(t0 + 9 * DIA).name == Recruit.featuredBanner(t0 + 9 * DIA).name)

    -- datas ANTES da ancora nao podem quebrar (modulo negativo)
    assert(Recruit.featuredBanner(t0 - 3 * DIA) ~= nil, "quebrou antes da ancora")

    -- a contagem regressiva decresce dentro da janela e nunca fica negativa
    local _, r1 = Recruit.featuredIndexAt(t0 + 1 * DIA)
    local _, r2 = Recruit.featuredIndexAt(t0 + 5 * DIA)
    assert(r2 < r1 and r2 >= 0, "contagem regressiva incoerente")

    -- rate-up SO no destaque; fora dele, config padrao (nil)
    local destaque = Recruit.featuredBanner(t0 + 3600).name
    local cfg = Recruit.pityConfigFor(destaque, t0 + 3600)
    assert(cfg and cfg.baseRareChance
        == Economy.DEFAULT_PITY.baseRareChance * Recruit.FEATURED_RARE_MULTIPLIER,
        "destaque sem rate-up")
    assert(Recruit.pityConfigFor(Recruit.ALL_ANIME_NAME, t0 + 3600) == nil,
        "rate-up vazando fora do destaque")

    -- nenhum anime pode ficar BLOQUEADO pelo prazo: destaque muda taxa, nao acesso
    for _, anime in ipairs(CharacterData.ANIMES) do
        if Recruit.hasCandidates(anime.name, nil) then
            local shared = { gachaPity = { rollsSinceRare = 0, luckAccumulated = 0 },
                             ownedCharacters = {}, characterShards = {} }
            assert(Recruit.rollOne(shared, anime.name, "premium", nil),
                anime.name .. " ficou irrecrutavel fora do destaque")
        end
    end
end)

test("recruit_consistency", function()
    local Recruit = require("app.logic.Recruit")
    local classes = { false, "tank", "atk", "skill", "assassino", "suporte" }
    for _, anime in ipairs(CharacterData.ANIMES) do
        for _, pool in ipairs(Recruit.POOL_ORDER) do
            for _, filter in ipairs(classes) do
                local shared = {
                    gachaPity={ rollsSinceRare=0, luckAccumulated=0 },
                    ownedCharacters={}, characterShards={}
                }
                local classFilter = filter or nil
                local available = Recruit.hasCandidates(anime.name, classFilter)
                if available then
                    for i = 1, 120 do
                        local result = Recruit.rollOne(shared, anime.name, pool, classFilter)
                        assert(result, anime.name .. " sem resultado")
                        assert(classFilter == nil or result.character.charType == classFilter,
                            anime.name .. " ignorou o filtro de classe")
                        assert(result.isRare == (result.character.rarityCode >= 2),
                            anime.name .. " reveal não combina com tier")
                        assert(shared.gachaPity.rollsSinceRare >= 0)
                    end
                else
                    local result, reason = Recruit.rollOne(shared, anime.name, pool, classFilter)
                    assert(result == nil and reason == "classe sem elenco")
                end
            end
        end
    end
    local invalidShared = { ownedCharacters={}, characterShards={} }
    local status, reason = CharacterData.grant(invalidShared, -999)
    assert(status == nil and reason == "invalid" and #invalidShared.ownedCharacters == 0)
end)

test("damage_fuzz", function()
    local Damage = require("app.logic.DamageFormula")
    for i = 1, 5000 do
        local damage = Damage.computeCommonDamage(
            { atk=math.random(1,100000) }, { def=math.random(0,80000) },
            math.random(50,500), nil, math.random()<0.2, math.random()<0.2)
        assert(damage == damage and damage >= 0 and damage < math.huge)
    end
end)

test("critical_monotonicity", function()
    local Economy = require("app.logic.Economy")
    local wasCrit, base = Economy.rollCritical(0, 0.50)
    assert(not wasCrit and base == 1.0)
    local crit, raised = Economy.rollCritical(0, 0.80)
    assert(crit and raised == 1.2)
    local _, withBonus = Economy.rollCritical(0.50, 0.50)
    assert(withBonus >= base)
    for step = 0, 100 do
        local roll = step / 100
        local _, low = Economy.rollCritical(0.05, roll)
        local _, high = Economy.rollCritical(0.35, roll)
        assert(high >= low, "critico maior reduziu o multiplicador")
    end
end)

test("effect_turn_order", function()
    local Combat = require("app.logic.Combat")
    local Effects = require("app.logic.Effects")
    local actor = Combat.makeRawUnit({ id=1, name="Actor", hp=1000, atk=200, def=50, team="player" })
    local target = Combat.makeRawUnit({ id=2, name="Target", hp=1000, atk=100, def=50, team="enemy" })
    local battle = Combat.newBattle({ actor }, { target })

    Effects.apply(actor, "stun", { dur=1 })
    local before = target.hp
    local stunned = Combat.unitTurn(battle, actor, "basic", target)
    assert(stunned.stunned and target.hp == before, "stun de 1 turno nao bloqueou a acao")

    actor.sp = actor.maxSp
    Effects.apply(actor, "silence", { dur=1 })
    local silenced = Combat.unitTurn(battle, actor, "ultimate", target)
    assert(silenced.action == "basic", "silencio permitiu ultimate")

    local burning = { hp=1000, maxHp=1000 }
    Effects.apply(burning, "burn", { dur=1, mag=0.5, sourceAtk=100 })
    local burnTick = Effects.tick(burning)
    assert(burnTick.dot == 40, "queimadura ignorou teto de 40% do ataque")
end)

test("combat_balance_and_keywords", function()
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local Effects = require("app.logic.Effects")
    local Skills = require("app.logic.Skills")

    local pacingUnit = Combat.makeRawUnit({ id=998, hp=10000, atk=1000,
        def=100, team="player" })
    assert(pacingUnit.maxHp == math.floor(10000 * Config.combatHpMultiplier),
        "multiplicador global de vida nao foi aplicado uma unica vez")

    for _, skill in ipairs(Skills.CATALOG) do
        local keyword = Skills.keywordOf(skill)
        assert(skill.cat == "attack" or Effects.KEYWORDS[keyword],
            "skill com palavra-chave desconhecida: " .. tostring(skill.cat))
    end
    local invalid = { hp=100, maxHp=100 }
    local rejected = Effects.apply(invalid, "nao_existe")
    assert(not rejected.applied and rejected.reason == "unknown_keyword" and invalid._fx == nil)

    local shielded = { hp=1000, maxHp=1000 }
    Effects.apply(shielded, "shield", { mag=0.25, dur=2 })
    assert(Effects.shieldAmount(shielded) == 250)
    Effects.tick(shielded)
    assert(Effects.shieldAmount(shielded) == 250, "escudo expirou cedo")
    Effects.tick(shielded)
    assert(Effects.shieldAmount(shielded) == 0, "escudo nao expirou")

    local controlled = { hp=100, maxHp=100 }
    Effects.apply(controlled, "silence", { dur=1 })
    assert(Effects.isSilenced(controlled) and not Effects.isStunned(controlled),
        "silencio foi tratado como atordoamento")

    local charger = Combat.makeRawUnit({ id=11, name="Carga", hp=3000, atk=400,
        def=100, type="atk", team="player" })
    local chargeTarget = Combat.makeRawUnit({ id=12, name="Alvo", hp=6000, atk=200,
        def=100, type="atk", team="enemy" })
    local chargeBattle = Combat.newBattle({ charger }, { chargeTarget })
    charger.sp = 0
    Combat.resolveAction(chargeBattle, charger, "basic", chargeTarget)
    Combat.resolveAction(chargeBattle, charger, "basic", chargeTarget)
    assert(charger.charge == charger.maxCharge and Combat.decideAction(chargeBattle, charger) == "charged")
    local charged = Combat.resolveAction(chargeBattle, charger, nil, chargeTarget)
    assert(charged.action == "basic", "acao nil deve continuar basica")
    local chargedAuto = Combat.unitTurn(chargeBattle, charger, nil, chargeTarget)
    assert(chargedAuto.action == "charged" and charger.charge == 0,
        "ataque carregado nao disparou automaticamente")
    assert(charger.kit.skill == nil and charger.kit.charged and charger.kit.passive,
        "personagem ainda possui skill normal no kit")

    local support = Combat.makeRawUnit({ id=21, name="Suporte", hp=4000, atk=500,
        def=150, type="suporte", team="player" })
    local supportTarget = Combat.makeRawUnit({ id=22, name="Inimigo", hp=4000, atk=500,
        def=150, type="suporte", team="enemy" })
    support.kit.ultimate = Skills.byId(14)
    local supportBattle = Combat.newBattle({ support }, { supportTarget })
    support.sp = support.maxSp
    local beforeSupport = supportTarget.hp
    local supportEvent = Combat.resolveAction(supportBattle, support, "ultimate", supportTarget)
    assert(supportEvent.support and supportTarget.hp == beforeSupport,
        "ultimate de suporte causou dano direto")
    assert(Effects.shieldAmount(support) > 0)

    local player = { hp=50000, maxHp=50000, atk=8000, def=2500,
        critRate=0, type="atk", sp=0, maxSp=100, combo=0 }
    local boss = Combat.scaleOpponent(player, 1.65, { boss=true, critRate=0.12 })
    boss.type, boss.sp, boss.maxSp, boss.combo = "atk", 0, 100, 0
    assert(boss.atk < player.maxHp, "ataque do boss recebeu o poder total do time")
    assert(boss.hp > player.maxHp and boss.critRate == 0.12)
    local hit = Combat.strike(boss, player, 500, false)
    assert(not hit.capped, "personagem comum recebeu o teto exclusivo de chefes")
    assert(hit.damage == hit.uncappedDamage,
        "dano contra personagem comum nao usou o resultado integral")

    local bossTarget = Combat.makeRawUnit({ id=99, name="Chefe alvo", hp=10000,
        atk=500, def=0, type="skill", team="enemy", boss=true })
    local bossHit = Combat.strike(player, bossTarget, 5000, false)
    assert(not bossHit.capped, "chefe recebeu um teto de dano exclusivo")
    assert(bossHit.damage == bossHit.uncappedDamage,
        "chefe nao seguiu a mesma formula de dano dos personagens")
    local fixedEnemy = Combat.scaleOpponentBase({hp=10000,atk=2000,
        defPhysical=500,defMagical=400,critRate=0.05}, 2, {})
    assert(fixedEnemy.hp > 10000 and fixedEnemy.atk > 2000)
    assert(fixedEnemy.statScale == 2, "escala fixa do inimigo perdeu o poder-alvo")
end)

test("combat_6x6_ai_and_defenses", function()
    local Combat = require("app.logic.Combat")
    local Skills = require("app.logic.Skills")
    local Effects = require("app.logic.Effects")
    local player, enemy = {}, {}
    for slot = 1, 6 do
        player[slot] = Combat.makeRawUnit({ id=slot, name="P"..slot, slot=slot,
            hp=5000, atk=700, defPhysical=400, defMagical=250, type="atk", team="player" })
        enemy[slot] = Combat.makeRawUnit({ id=100+slot, name="E"..slot, slot=slot,
            hp=5000, atk=650, defPhysical=400, defMagical=250, type="atk", team="enemy" })
    end
    local battle = Combat.newBattle(player, enemy)
    assert(#Combat.buildTurnOrder(battle) == 12, "fila nao possui 12 unidades")
    local available = Combat.availableActors(battle, "player", { [1]=true, [4]=true })
    assert(#available == 4, "selecao manual ignorou quem ja agiu")
    player[2].hp = 0
    available = Combat.availableActors(battle, "player", { [1]=true, [4]=true })
    assert(#available == 3, "selecao manual ofereceu personagem derrotado")
    player[2].hp = player[2].maxHp
    enemy[2].hp = 1000
    enemy[5].hp = 100
    assert(Combat.pickTarget(battle, player[1]).slot == 2,
        "ataque comum ignorou a linha de frente")
    assert(Combat.pickTarget(battle, player[1], enemy[5]).slot == 2,
        "selecao manual atravessou a linha de frente")
    assert(#Combat.validTargets(battle, player[1]) == 3,
        "alvos manuais comuns nao ficaram limitados a frente")
    player[1].type = "assassino"
    assert(Combat.pickTarget(battle, player[1]).slot == 5,
        "assassino nao buscou alvo fragil na retaguarda")
    assert(Combat.pickTarget(battle, player[1], enemy[5]).slot == 5,
        "assassino nao aceitou alvo manual na retaguarda")

    local physicalTarget = Combat.makeRawUnit({ id=300, hp=10000, atk=1,
        defPhysical=1600, defMagical=100, type="atk", team="enemy" })
    local magicTarget = Combat.makeRawUnit({ id=301, hp=10000, atk=1,
        defPhysical=1600, defMagical=100, type="atk", team="enemy" })
    local striker = Combat.makeRawUnit({ id=302, hp=5000, atk=1000,
        defPhysical=100, defMagical=100, type="atk", team="player" })
    local physical = Combat.strike(striker, physicalTarget, 100, false)
    local magical = Combat.strike(striker, magicTarget, 100, true)
    assert(magical.damage > physical.damage and magical.defenseType == "defMagical",
        "dano magico nao usou defesa magica")

    local healer = player[3]
    healer.kit.ultimate = Skills.byId(11)
    healer.sp = healer.maxSp
    player[6].hp = 100
    local supportEvent = Combat.resolveAction(battle, healer, "ultimate")
    assert(supportEvent.targetSlot == 6 and player[6].hp > 100,
        "IA de cura nao escolheu aliado mais ferido")

    local boss = enemy[1]
    boss.boss = true
    boss.hp = boss.maxHp * 0.25
    local phase = Combat.updateBossPhase(boss)
    assert(phase == 3 and boss.bossPhase == 3 and Effects.has(boss, "buff")
        and Effects.has(boss, "crit"), "fases do boss nao foram aplicadas")
end)

test("combat_6x6_boss_balance", function()
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local types = { "tank", "atk", "skill", "assassino", "suporte", "atk" }
    local wins, rounds, charged, ultimates = 0, 0, 0, 0
    local configuredInitialSp = Config.initialSp
    local configuredInitialSpRatio = Config.initialSpRatio
    Config.initialSp = 0
    Config.initialSpRatio = nil
    math.randomseed(20260714)

    for run = 1, 200 do
        local player, enemy = {}, {}
        for slot = 1, Config.teamSize do
            player[slot] = Combat.makeRawUnit({
                id=slot, name="P"..slot, slot=slot, team="player", type=types[slot],
                hp=10000 + slot*250, atk=2400 + slot*70,
                defPhysical=650 + slot*15, defMagical=560 + slot*20, critRate=0.12,
            })
            local difficulty = slot == 1 and 1.65
                or 1.65 * Config.enemy.bossMinionDifficultyFactor
            local scaled = Combat.scaleOpponent(player[slot], difficulty, {
                boss=slot == 1, critRate=slot == 1 and 0.12 or 0.05,
            })
            scaled.id, scaled.name, scaled.slot = 100 + slot, "E"..slot, slot
            scaled.team, scaled.type, scaled.boss = "enemy", types[7-slot], slot == 1
            enemy[slot] = Combat.makeRawUnit(scaled)
        end

        local result = Combat.simulate(player, enemy, { collect=true })
        if result.winner == "player" then wins = wins + 1 end
        rounds = rounds + result.rounds
        for _, event in ipairs(result.events) do
            if event.action == "charged" then charged = charged + 1 end
            if event.action == "ultimate" then ultimates = ultimates + 1 end
        end
    end

    local averageRounds = rounds / 200
    Config.initialSp = configuredInitialSp
    Config.initialSpRatio = configuredInitialSpRatio
    assert(wins >= 60 and wins <= 150,
        "boss final 6x6 saiu da faixa jogavel: " .. wins .. "/200")
    assert(averageRounds >= 6 and averageRounds <= 14,
        "duracao media do boss saiu da faixa: " .. averageRounds)
    assert(charged > 0 and ultimates > 0,
        "simulacao nao usou ataque carregado e ultimate")
end)

test("combat_fuzz", function()
    local Combat = require("app.logic.Combat")
    local types = { "tank", "atk", "skill", "assassino", "suporte" }
    for i = 1, 500 do
        local player, enemy = {}, {}
        for slot = 1, 6 do
            player[slot] = Combat.makeRawUnit({
                id=slot, name="P"..slot, type=types[math.random(#types)],
                hp=math.random(3000,30000), atk=math.random(500,6000), def=math.random(100,1800),
                critRate=math.random()*0.3, team="player"
            })
            enemy[slot] = Combat.makeRawUnit({
                id=100+slot, name="E"..slot, type=types[math.random(#types)],
                hp=math.random(3000,30000), atk=math.random(500,6000), def=math.random(100,1800),
                critRate=math.random()*0.3, team="enemy"
            })
        end
        local result = Combat.simulate(player, enemy, { maxRounds=40 })
        assert(result.winner == "player" or result.winner == "enemy")
        assert(result.rounds >= 1 and result.rounds <= 40)
        assert(result.playerHpPct >= 0 and result.playerHpPct <= 1)
        assert(result.enemyHpPct >= 0 and result.enemyHpPct <= 1)
    end
end)

test("event_limits", function()
    local Events = require("app.logic.Events")
    local saves = 0
    local shared = {
        eventState={}, playerCurrency={coin=0,diamond=1000,energy=0}, inventory={},
        save=function() saves=saves+1 end
    }
    Events.ensureDay(shared)
    local free = Events.freeLeft(shared, "rps")
    saves = 0
    for i = 1, free do
        assert(Events.spendAttempt(shared, "rps"))
        assert(saves == i - 1)
        assert(Events.commitAttempt(shared))
    end
    assert(saves == free)
    local before = shared.playerCurrency.diamond
    local needsConfirm, _, confirmReason = Events.spendAttempt(shared, "rps")
    assert(not needsConfirm and confirmReason == "confirmation_required")
    assert(Events.spendAttempt(shared, "rps", true))
    assert(shared.playerCurrency.diamond == before)
    assert(Events.commitAttempt(shared, {kind="coin", amount=50}))
    assert(shared.playerCurrency.diamond < before and shared.playerCurrency.coin == 50)
    local invalid, _, reason = Events.spendAttempt(shared, "missing")
    assert(not invalid and reason == "unknown_event")
    assert(not Events.applyReward(shared, { kind="coin", amount=-5 }))
    assert(not Events.applyRewards(shared, {{kind="coin",amount=5},{kind="invalid",amount=1}}))
    local savesBeforeBatch = saves
    assert(Events.applyRewards(shared, {{kind="coin",amount=5},{kind="energy",amount=2}}, true))
    assert(shared.playerCurrency.coin == 55 and shared.playerCurrency.energy == 2)
    assert(saves == savesBeforeBatch)
    assert(Events.spendAttempt(shared, "dice"))
    Events.cancelAttempt(shared)
    assert(shared._pendingEventAttempt == nil)
    assert(Events.weightedPick({}) == nil)
    assert(Events.hiloGuess(6, 9, true))
    assert(not Events.hiloGuess(6, 4, true))
    assert(Events.hiloGuess(6, 4, false))
    assert(not Events.hiloGuess(6, 9, false))
    assert(Events.hiloGuess(6, 6, true) and Events.hiloGuess(6, 6, false))
    assert(not Events.hiloGuess(nil, 6, true))
end)

test("arena_and_disassemble_guards", function()
    local Arena = require("app.logic.Arena")
    local Dis = require("app.logic.Disassemble")
    local saves = 0
    local c1, c2 = CharacterData.sampleRoster[1], CharacterData.sampleRoster[2]
    local shared = {
        arena={date=os.date("%Y-%m-%d"),attemptsToday=0,rank=5000},
        playerCurrency={coin=0,diamond=0}, ownedCharacters={c1.id,c2.id},
        formation={selectedIds={c1.id}}, characterLocks={[c2.id]=true},
        charProgress={}, characterShards={}, charEquip={}, inventory={},
        profile={avatarId=c2.id}, save=function() saves=saves+1 end,
    }
    local ok, result = Arena.resolveBattle(shared, {name="Rival"}, true,
        function(low, high) return low end)
    assert(ok and result.won and result.coin == Arena.COIN_MIN)
    assert(shared.arena.attemptsToday == 1 and shared.playerCurrency.coin == Arena.COIN_MIN)
    local migrated = { arena={date=os.date("%Y-%m-%d"),attemptsToday=0,winsToday=3,rank=50} }
    Arena.ensureDay(migrated)
    assert(migrated.arena.attemptsToday == 3 and migrated.arena.winsToday == nil)
    assert(#Dis.quickSelect(shared) == 0)
    local blocked, lockReason = Dis.execute(shared, {c2})
    assert(not blocked and lockReason:find("protegido"))
    shared.characterLocks[c2.id] = nil
    local removed = Dis.execute(shared, {c2})
    assert(removed and #shared.ownedCharacters == 1 and shared.profile.avatarId == nil)
    assert(saves == 2)
end)

test("daily_and_market", function()
    local Daily = require("app.logic.DailyLogin")
    local Market = require("app.logic.BellyMarket")
    local shared = {
        accountCreatedAt=os.time(), dailyLogin={weekKey=Daily.weekKey(),dayIndex=0,lastClaimDate=""},
        playerCurrency={coin=0,diamond=1000}, bellyMarket={claimed={}}, save=function() end
    }
    local ok, day = Daily.claim(shared)
    assert(ok and day == 1 and not Daily.canClaim(shared))
    local claimed, amount = Market.claim(shared, 1, 3600)
    assert(claimed and amount > 0)
    assert(not Market.claim(shared, 1, 3600))
    assert(Daily.accountWeek({ accountCreatedAt=os.time() + 999999 }, os.time()) == 0)

    local created = os.time({year=2026,month=7,day=10,hour=23,min=30,sec=0})
    local weekLater = os.time({year=2026,month=7,day=17,hour=1,min=0,sec=0})
    assert(Daily.accountDay({accountCreatedAt=created}, weekLater) == 7)
    local migrationSaves = 0
    local migrated = { accountCreatedAt=created,
        dailyLogin={weekKey="2026-W28",dayIndex=3,lastClaimDate=""},
        save=function() migrationSaves=migrationSaves+1 end }
    assert(Daily.ensureWeek(migrated, weekLater))
    assert(migrated.dailyLogin.weekKey == "account-W1" and migrated.dailyLogin.dayIndex == 3)
    assert(migrationSaves == 1)
    migrated.dailyLogin.weekKey = "account-W0"
    assert(Daily.ensureWeek(migrated, weekLater) and migrated.dailyLogin.dayIndex == 0)
end)

test("guild_limits", function()
    local Guild = require("app.logic.Guild")
    local guild = { date=os.date("%Y-%m-%d"), dungeonAttemptsUsed=0,
        energySlotsUnlocked=4, energyLastCollect=881, redEnvelopeClaimed=false,
        warPoints=0, warRoundsUsed=0 }
    local income, changed = Guild.collectEnergyIncome(guild, 1000)
    assert(changed and income == 2000 and guild.energyLastCollect == 941)
    local noIncome, unchanged = Guild.collectEnergyIncome(guild, 970)
    assert(noIncome == 0 and not unchanged and guild.energyLastCollect == 941)
    for i = 1, Guild.WAR_MAX_ROUNDS do
        local ok, won, points, remaining = Guild.attemptWar(guild, 100, 50)
        assert(ok and won and points == Guild.WAR_WIN_POINTS)
        assert(remaining == Guild.WAR_MAX_ROUNDS - i)
    end
    local blocked, reason = Guild.attemptWar(guild, 100, 50)
    assert(not blocked and reason == "sem rodadas restantes")
    assert(guild.warPoints == Guild.WAR_MAX_ROUNDS * Guild.WAR_WIN_POINTS)
end)

test("shop_tower_boss_campaign", function()
    local Shop = require("app.logic.ShopStock")
    local Tower = require("app.logic.TrialTower")
    local Boss = require("app.logic.WorldBoss")
    local Campaign = require("app.logic.Campaign")
    local saves = 0
    local shared = {
        playerCurrency={coin=0,diamond=100000,energy=0}, inventory={},
        shopStock={date="",count=0,items={}},
        trialTower={floor=10,best=10,milestonesClaimed={}},
        worldBoss={date=os.date("%Y-%m-%d"),bossHp=Boss.BOSS_MAX,attacksToday=0,totalDamage=0,milestonesClaimed={}},
        campaign={cleared={},unlockedIndex=1}, formation={selectedIds={CharacterData.sampleRoster[1].id}},
        charProgress={}, characterShards={}, save=function() saves=saves+1 end
    }
    Shop.ensureDay(shared, ITEMS)
    assert(#shared.shopStock.items == math.min(Shop.SLOTS, #ITEMS))
    local oldDiamond = shared.playerCurrency.diamond
    assert(Shop.doRefresh(shared, ITEMS))
    assert(shared.playerCurrency.diamond < oldDiamond)
    for i = 2, Shop.MAX_REFRESHES do assert(Shop.doRefresh(shared, ITEMS)) end
    local limitOk, _, limitReason = Shop.doRefresh(shared, ITEMS)
    assert(not limitOk and limitReason == "limit" and Shop.refreshCost(Shop.MAX_REFRESHES) == nil)
    local coinBeforeTower = shared.playerCurrency.coin
    local diamondBeforeTower = shared.playerCurrency.diamond
    saves = 0
    local tower = Tower.challenge(shared, Tower.floorPower(10))
    assert(tower.won and tower.milestone and shared.inventory.xp_big == 2)
    assert(shared.playerCurrency.coin == coinBeforeTower + tower.coin)
    assert(shared.playerCurrency.diamond == diamondBeforeTower + tower.diamondBonus)
    assert(saves == 1 and shared.trialTower.milestonesClaimed[tower.milestone])
    for i = 1, Boss.FREE_ATTACKS do assert(Boss.attack(shared, 10000)) end
    assert(not Boss.attack(shared, 10000))
    shared.worldBoss.attacksToday = 0
    assert(not Boss.attack(shared, -100))
    shared.worldBoss.bossHp = 10
    local coinBeforeKill = shared.playerCurrency.coin
    local killing = Boss.attack(shared, 1000000)
    assert(killing and killing.dmg == 10 and shared.worldBoss.bossHp == 0)
    assert(shared.playerCurrency.coin == coinBeforeKill + killing.coin + killing.bonus)
    shared.worldBoss.totalDamage = Boss.MILESTONES[1].dmg
    saves = 0
    local claimed = Boss.claimMilestone(shared, 1)
    assert(claimed and saves == 1 and shared.worldBoss.milestonesClaimed[1])
    shared.trialTower.floor = -50
    Tower.ensure(shared)
    assert(shared.trialTower.floor == 1 and Tower.floorPower(-2) == Tower.floorPower(1))
    local firstId = Campaign.flatStages()[1].stage.id
    assert(Campaign.battleSetupFor(Campaign.flatStages()[1]).targetPower == Campaign.flatStages()[1].stage.power)
    local reward, first = Campaign.completeStage(shared, firstId)
    assert(first and reward)
    local replay = Campaign.completeStage(shared, firstId)
    assert(replay == nil and saves > 0)
end)

test("tower_roguelike_and_explore_battles", function()
    local Tower = require("app.logic.TrialTower")
    local Explore = require("app.logic.AdventureExplore")
    local saves = 0
    local shared = {
        playerCurrency={coin=0,diamond=20,energy=0,food=0}, inventory={},
        trialTower={floor=3,best=3,milestonesClaimed={},blessings={}},
        explore={date=os.date("%Y-%m-%d"),searchesUsed=0},
        save=function() saves=saves+1 end,
    }

    local tower = Tower.resolveBattle(shared, true)
    assert(tower.won and tower.floor == 3 and tower.blessing,
        "andar 3 deve liberar uma escolha roguelike")
    assert(shared.trialTower.floor == 4 and shared.trialTower.pendingBlessing)
    local chosen, blessing = Tower.chooseBlessing(shared, "fury")
    assert(chosen and blessing.id == "fury" and not shared.trialTower.pendingBlessing)
    local stats = Tower.applyBlessings(shared,
        {atk=100,hp=100,defPhysical=100,defMagical=100,critRate=0})
    assert(math.floor(stats.atk + 0.5) == 115, "Furia da Torre nao foi aplicada")
    shared.trialTower.pendingBlessing = true
    assert(Tower.chooseBlessing(shared, "reserve"))
    assert(Tower.startingSpBonus(shared) == 15, "Reserva deve carregar SP no proximo andar")

    assert(Explore.begin(shared))
    assert(shared.explore.pending and shared.explore.searchesUsed == 0,
        "Explorar deve abrir batalha antes de consumir a tentativa")
    local loss = Explore.resolveBattle(shared, false)
    assert(not loss.won and shared.explore.searchesUsed == 1 and not shared.explore.pending)
    shared.explore.searchesUsed = Explore.FREE_PER_DAY
    local needsConfirm, reason = Explore.begin(shared)
    assert(not needsConfirm and reason == "confirm")
    local diamonds = shared.playerCurrency.diamond
    assert(Explore.begin(shared, true))
    Explore.resolveBattle(shared, false)
    assert(shared.playerCurrency.diamond == diamonds - Explore.EXTRA_COST,
        "expedicao extra deve descontar diamantes ao resolver a batalha")
    assert(saves > 0)
end)

test("combat_timeline_scheduler_v4", function()
    local Compiler = require("app.logic.CombatMoveCompiler")
    local Scheduler = require("app.logic.CombatTimelineScheduler")
    local Presets = require("app.logic.CombatPresentationPresets")
    local definition = {
        duration=1,
        phases={ startup={0,.2}, active={.2,.7}, recovery={.7,1} },
        poses={ {time=0,frame=1}, {time=1,frame=1} },
        motion={ {time=0,x=0}, {time=1,x=0} },
        events={
            {time=.2,type="hold",duration=.1},
            {time=.4,type="contact",primary=true,strength="heavy",reaction="knockback"},
            {time=.45,type="camera",preset="heavyHit"},
            {time=.6,type="fx",cue="impact_physical"},
            {time=.6,type="screen_fx",mode="white_flash",timeDomain="real"},
        },
    }
    local compiled, errors = Compiler.compile(definition, "test")
    assert(compiled and not errors)
    assert(compiled.events[2].hitstop == .095)
    assert(compiled.events[3].mode == "impact" and compiled.events[3].zoom > 1)
    local schedule = Scheduler.schedule(compiled, 1)
    assert(math.abs(schedule[2]._playbackTime - .5) < .0001)
    local realEvent
    for _, event in ipairs(schedule) do
        if event.type == "screen_fx" then realEvent = event end
    end
    assert(realEvent and math.abs(realEvent._playbackTime - .6) < .0001,
        "eventos no dominio real nao devem herdar pausas")
    assert(math.abs(Scheduler.duration(compiled, 1) - 1.195) < .0001)
    assert(math.abs(Scheduler.logicalAtPlayback(compiled, .25, 1) - .2) < .0001)
    local trace = Scheduler.trace(compiled, 1)
    assert(#trace == #compiled.events and trace[1].playbackTime <= trace[#trace].playbackTime)
    assert(trace[1].logicalTime == .2 and trace[1].type == "hold")
    local light = Presets.resolveImpact({strength="light"})
    local ultimate = Presets.resolveImpact({strength="ultimate"})
    assert(light.hitstop < ultimate.hitstop)
    assert(light.screenFx.opacity < ultimate.screenFx.opacity)
    assert(ultimate.camera.zoom > light.camera.zoom)
end)

test("battle_report_stats", function()
    local BattleReport = require("app.logic.BattleReport")
    local player = {
        id=1, name="Jogador", team="player", slot=1,
        hp=1000, maxHp=1000, portrait="roster_silhouette.png",
    }
    local enemy = {
        id=2, name="Inimigo", team="enemy", slot=1,
        hp=1000, maxHp=1000, portrait="roster_silhouette.png",
    }
    local report = BattleReport.new({player}, {enemy})
    report:record(player, {
        {unit=enemy, before=1000, after=740},
        {unit=player, before=1000, after=920},
    })
    report:record(enemy, {
        {unit=player, before=920, after=700},
    })
    local snapshot = report:snapshot()
    assert(snapshot.player[1].damageDealt == 260)
    assert(snapshot.player[1].damageReceived == 300)
    assert(snapshot.player[1].remainingHp == 700)
    assert(snapshot.enemy[1].damageDealt == 220)
    assert(snapshot.enemy[1].damageReceived == 260)
    assert(snapshot.enemy[1].remainingHp == 740)
    assert(snapshot.maxValue == 300)
end)

return results
'''


def run_logic_tests(lua) -> list[str]:
    results = lua.execute(LOGIC_TESTS)
    return [value for _, value in results.items()]


def sha256(path: Path) -> str | None:
    if not path.is_file():
        return None
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def runtime_smoke(seconds: float) -> tuple[int, Path]:
    executable = ROOT / "cliente" / "runtime" / "win32" / "HelloLua.exe"
    runtime_dir = executable.parent
    scenes = sorted(path.stem for path in (SRC / "app" / "views").glob("*Scene.lua"))
    output_dir = ROOT / "_test_output" / f"scene_smoke_{time.strftime('%Y%m%d_%H%M%S')}"
    save_dir = output_dir / "save"
    save_dir.mkdir(parents=True)
    real_save = Path(os.environ.get("LOCALAPPDATA", "")) / "HelloLua" / "gacha_save.lua"
    before = sha256(real_save)
    failures = []

    for scene in scenes:
        env = os.environ.copy()
        env["GACHA_TEST_SCENE"] = scene
        env["GACHA_TEST_SAVE_DIR"] = save_dir.as_posix() + "/"
        flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        process = subprocess.Popen(
            [str(executable)], cwd=runtime_dir, env=env, creationflags=flags
        )
        try:
            exit_code = process.wait(timeout=seconds)
            failures.append(f"{scene} saiu cedo (código {exit_code})")
        except subprocess.TimeoutExpired:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait(timeout=3)

    if sha256(real_save) != before:
        failures.append("o hash do save real mudou durante o smoke")
    if failures:
        raise AssertionError("Falhas no runtime:\n" + "\n".join(failures))
    return len(scenes), output_dir


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--runtime", action="store_true", help="abre todas as cenas")
    parser.add_argument("--scene-seconds", type=float, default=2.2)
    args = parser.parse_args()

    lua = new_runtime()
    compiled = compile_lua(lua)
    assets = validate_assets(lua)
    logic = run_logic_tests(lua)
    logic.append(validate_source_guards())
    logic.append(validate_ui_comfort_contract())
    logic.append(validate_persistence())
    print(f"Lua: {compiled} arquivos compilados")
    print(
        "Assets: "
        f"{assets['characters']} personagens, {assets['items']} itens, "
        f"{assets['visuals']} visuais verificados, "
        f"{assets['combat_fx']} quadros de efeitos, "
        f"{assets['character_animation_frames']} quadros de personagens"
    )
    print(f"Lógica: {len(logic)} grupos aprovados ({', '.join(logic)})")
    if args.runtime:
        scenes, output = runtime_smoke(args.scene_seconds)
        print(f"Runtime: {scenes} cenas aprovadas; saves isolados em {output}")
    print("VALIDAÇÃO COMPLETA: OK")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"VALIDAÇÃO FALHOU: {error}", file=sys.stderr)
        raise
