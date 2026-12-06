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
    architecture_leaks = []
    character_catalog_leaks = []
    canonical_character_consumers = {
        "app/logic/Recruit.lua",
        "app/logic/Campaign.lua",
        "app/logic/DailyLogin.lua",
        "app/logic/Disassemble.lua",
        "app/logic/MonthlyLogin.lua",
        "app/views/BondsScene.lua",
        "app/views/ArenaScene.lua",
        "app/views/CharacterDetailScene.lua",
        "app/views/DisassembleScene.lua",
        "app/views/EquipmentScene.lua",
        "app/views/FactionWarScene.lua",
        "app/views/FormationScene.lua",
        "app/views/FriendsScene.lua",
        "app/views/GalleryScene.lua",
        "app/views/MainScene.lua",
        "app/views/ProfileScene.lua",
        "app/views/RecruitBannerScene.lua",
        "app/views/RecruitScene.lua",
        "app/views/RosterScene.lua",
        "app/views/TrialTowerScene.lua",
        "app/views/WeeklyLoginScene.lua",
        "app/views/WorldBossScene.lua",
    }
    legacy_character_access = re.compile(
        r"CharacterData\.(sampleRoster|ANIMES|CLASSES|byAnime|getById|"
        r"isOwned|grant|DUP_SHARDS)"
    )
    # No quick-cocos2d-x, atribuir um retorno descartado a `_` sem declara-lo
    # local tenta criar uma global e aborta a cena em runtime. `for _, value` e
    # `local value, _` continuam validos; somente atribuicoes nuas sao barradas.
    bare_discard = re.compile(r"^\s*(?!local\b)[A-Za-z][A-Za-z0-9_]*\s*,\s*_\s*[,=]")
    for path in sorted(SRC.rglob("*.lua")):
        relative = path.relative_to(SRC).as_posix()
        domain_module = relative.startswith(
            ("app/characters/", "app/services/", "app/logic/", "app/battle/")
        )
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
            if domain_module and re.search(
                r"require\s*\(\s*['\"]app\.views\.", line
            ):
                architecture_leaks.append(
                    f"{path.relative_to(ROOT)}:{line_number}: {line.strip()}"
                )
            if relative in canonical_character_consumers and legacy_character_access.search(line):
                character_catalog_leaks.append(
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
    if architecture_leaks:
        raise AssertionError(
            "Modulo de dominio dependendo de app.views:\n"
            + "\n".join(architecture_leaks)
        )
    if character_catalog_leaks:
        raise AssertionError(
            "Consumidor canonico acessando CharacterData diretamente:\n"
            + "\n".join(character_catalog_leaks)
        )
    return "source_runtime_guards"


def validate_ui_comfort_contract() -> str:
    views = SRC / "app" / "views"
    ui_source = (SRC / "app" / "ui.lua").read_text(encoding="utf-8-sig")
    layout_source = (SRC / "app" / "layout.lua").read_text(encoding="utf-8-sig")
    navigation = (SRC / "app" / "ui" / "Navigation.lua").read_text(encoding="utf-8-sig")
    shop = (views / "ShopScene.lua").read_text(encoding="utf-8-sig")
    disassemble = (views / "DisassembleScene.lua").read_text(encoding="utf-8-sig")
    roster = (views / "RosterScene.lua").read_text(encoding="utf-8-sig")
    inventory = (views / "InventoryScene.lua").read_text(encoding="utf-8-sig")
    recruit = (views / "RecruitScene.lua").read_text(encoding="utf-8-sig")
    resource_strip = (SRC / "app" / "ui" / "ResourceStrip.lua").read_text(
        encoding="utf-8-sig"
    )
    recruit_banner = (views / "RecruitBannerScene.lua").read_text(encoding="utf-8-sig")
    weekly_login = (views / "WeeklyLoginScene.lua").read_text(encoding="utf-8-sig")
    monthly_login = (views / "MonthlyLoginScene.lua").read_text(encoding="utf-8-sig")
    main = (views / "MainScene.lua").read_text(encoding="utf-8-sig")
    market = (views / "BellyMarketScene.lua").read_text(encoding="utf-8-sig")
    shop_offer_art = (SRC / "app" / "shop_offer_art.lua").read_text(encoding="utf-8-sig")
    market_showcase = (SRC / "app" / "market_showcase_data.lua").read_text(
        encoding="utf-8-sig"
    )
    formation_scene = (views / "FormationScene.lua").read_text(encoding="utf-8-sig")
    modes = (views / "ModesScene.lua").read_text(encoding="utf-8-sig")
    explore = (views / "ExploreScene.lua").read_text(encoding="utf-8-sig")
    campaign = (views / "CampaignScene.lua").read_text(encoding="utf-8-sig")
    hilo = (views / "EventHiLoScene.lua").read_text(encoding="utf-8-sig")
    world_boss = (views / "WorldBossScene.lua").read_text(encoding="utf-8-sig")
    quests = (views / "QuestsScene.lua").read_text(encoding="utf-8-sig")
    battle_scene = (views / "BattleScene.lua").read_text(encoding="utf-8-sig")
    tower_scene = (views / "TrialTowerScene.lua").read_text(encoding="utf-8-sig")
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
    assert (
        'ShopOfferArt.iconTint(file)' in shop
        and 'ShopOfferArt.iconTint(offer.icon)' in market
        and all(icon in shop_offer_art for icon in (
            'artifact_001.png', 'artifact_010.png', 'icon_gift_box.png'
        ))
    ), "ofertas monocromaticas devem receber cor por configuracao compartilhada"
    assert "M.TOP_BAR_CONTENT_GAP = 16" in layout_source, (
        "respiro abaixo do topBar deve ser um token compartilhado de 16px"
    )
    assert (
        "Layout.topBarContentY(metrics.accentY)" in navigation
        and "scene.uiTopBarLayout = metrics" in navigation
        and "topBarLayout.contentY" in roster
    ), "cenas com topBar devem receber e usar a linha segura de conteudo"
    assert (
        "BattleConfig.formationRows.front" in formation_scene
        and "BattleConfig.formationRows.back" in formation_scene
        and "frontRow.effectText" in formation_scene
        and "backRow.effectText" in formation_scene
    ), "Formation deve exibir os efeitos das fileiras vindos do BattleConfig"
    assert (
        "PlayerStatistics.dashboard" in formation_scene
        and '"DADOS"' in formation_scene
        and '"SEM DADOS AINDA"' in formation_scene
        and '"SEM PERSONAGENS OBTIDOS"' in formation_scene
        and "dashboard.collection.byRarity" in formation_scene
        and "dashboard.collection.byAnime" in formation_scene
    ), "Formation deve oferecer aba de dados sem calcular estatisticas na cena"
    assert "function M.contrastPanel" in ui_source and "M.CONTRAST_DARK" in ui_source, (
        "UI deve oferecer camada compartilhada de contraste sobre fundos variaveis"
    )
    assert "ui.circleBackdrop(self, def.x" in disassemble, (
        "setas do desmonte devem manter separacao visual sobre fundos claros"
    )
    assert "ui.contrastPanel(self, msgX - msgW / 2" in market, (
        "aviso inferior do Market deve manter contraste sobre a arte"
    )
    assert "artW, artH, not owned" in roster, (
        "tripulantes obtidos devem permanecer coloridos"
    )
    assert "animateItemIcon" in inventory and "glow_sparkle.png" in inventory, (
        "itens da mochila devem manter movimento e brilho"
    )
    assert (
        'keys = { "diamond", "energy", "food" }' in inventory
        and 'keys = { "coin", "diamond" }' in recruit
        and all(token in resource_strip for token in (
            'diamond = { icon = "op_diamond.png"',
            'energy = { icon = "op_energy.png"',
            'food = { icon = "food_01.png"',
            'shared.playerCurrency[key]',
        ))
    ), "Mochila e Recruit devem compartilhar a leitura visual de recursos"
    assert 'ui.background(self, "fundo_recruit_gacha.png")' in recruit, (
        "seletor de recruit deve manter o fundo luminoso"
    )
    assert "Naruto Uzumaki (Seis Caminhos)" in recruit, (
        "card de Naruto deve priorizar um representante curado"
    )
    assert (
        "BattleActionRenderer.new" in battle_scene
        and "setCinematicStageVisible(false)" in (SRC / "app" / "battle" / "BattleActionRenderer.lua").read_text(encoding="utf-8-sig")
        and "onCancel = function() setCinematicStageVisible(true) end" in (SRC / "app" / "battle" / "BattleActionRenderer.lua").read_text(encoding="utf-8-sig")
    ), "cinematica deve ocultar copias do palco e restaurar no cancelamento"
    assert (
        "battleReport:recordEvents(unit, event.domainEvents)" in battle_scene
        and "captureVisualHp" not in battle_scene
        and "collectIndirectDamage" not in battle_scene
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
    assert (
        'opts.status == "dup" and "DUPLICATA" or "NOVO HEROI"' in ui_source
        and "status = best.status" in recruit_banner
        and "duplicateShards = CharacterCollection.DUP_SHARDS" in recruit_banner
    ), "reveal de duplicata nao pode anunciar NOVO HEROI"
    assert (
        "Recruit.collectionProgress(shared, animeName)" in recruit_banner
        and "COLECAO COMPLETA" in recruit_banner
        and "local silhouette = M.safeSprite" in ui_source
        and "silhouette:setColor" in ui_source
    ), "Recruit deve antecipar o resultado com colecao e silhueta"
    assert (
        'SkillIcons.path(character.id, skillDef.slot)' in (
            views / "CharacterDetailScene.lua"
        ).read_text(encoding="utf-8-sig")
        and 'ui.safeSprite(sd.icon, sd.fallback)' in (
            views / "CharacterDetailScene.lua"
        ).read_text(encoding="utf-8-sig")
    ), "icones de habilidade devem usar caminho derivado e fallback"
    assert (
        "CharacterRegistry.classDefinition(character.charType)" in (
            views / "CharacterDetailScene.lua"
        ).read_text(encoding="utf-8-sig")
        and "CharacterRegistry.classDefinition(c.charType)" in main
        and "ui.fitNode(classIcon, 14, 14)" in main
    ), "classe deve ter destaque derivado no detalhe e na HUD"
    tower_logic = (SRC / "app" / "logic" / "TrialTower.lua").read_text(encoding="utf-8-sig")
    tower_scene = (views / "TrialTowerScene.lua").read_text(encoding="utf-8-sig")
    tower_config = (SRC / "app" / "logic" / "TrialTowerConfig.lua").read_text(
        encoding="utf-8-sig"
    )
    assert all(token in tower_logic for token in (
        "continuationCost", "pendingContinuation", "continueAfterLoss",
        "declineContinuation", "activeBlessings")), "Torre deve controlar continuacao e bencaos"
    assert "Config.CONTINUATION" in tower_logic and "costPerFloor" in tower_config, (
        "preco da continuacao da Torre deve vir de config")
    assert "BENCAOS ATIVAS" in tower_scene and "ESCALADA INTERROMPIDA" in tower_scene, (
        "Torre deve exibir bencaos e oferta de continuacao")
    boss_logic = (SRC / "app" / "logic" / "WorldBoss.lua").read_text(encoding="utf-8-sig")
    boss_data = (SRC / "app" / "logic" / "WorldBossData.lua").read_text(encoding="utf-8-sig")
    formation_scene_source = (views / "FormationScene.lua").read_text(encoding="utf-8-sig")
    assert "Data.BOSSES" in boss_logic and "M.BOSSES" in boss_data, (
        "rodizio do World Boss deve vir de arquivo de dados")
    assert all(token in boss_logic for token in (
        "formationShared", "wb.formation", "copyMainFormation")), (
        "World Boss deve persistir formacao dedicada")
    assert "Equipe do World Boss" in formation_scene_source and "_formationContext" in formation_scene_source, (
        "editor de formacao deve aceitar o contexto do World Boss")
    arena_logic = (SRC / "app" / "logic" / "Arena.lua").read_text(encoding="utf-8-sig")
    arena_config = (SRC / "app" / "logic" / "ArenaConfig.lua").read_text(encoding="utf-8-sig")
    team_builder = (SRC / "app" / "battle" / "BattleTeamBuilder.lua").read_text(
        encoding="utf-8-sig"
    )
    assert "Config.DIFFICULTIES" in arena_logic and "M.DIFFICULTIES" in arena_config, (
        "escala da Arena deve vir de config")
    assert 'pending.mode == "arena" and team[1]' in team_builder, (
        "Arena deve manter apenas o personagem escolhido no time rival")
    battle_scene = (SRC / "app" / "views" / "BattleScene.lua").read_text(
        encoding="utf-8-sig"
    )
    assert "if enemyUnits[slot] then" in battle_scene, (
        "BattleScene deve aceitar equipes inimigas menores que seis unidades")
    status_renderer = (SRC / "app" / "battle" / "BattleStatusRenderer.lua").read_text(
        encoding="utf-8-sig"
    )
    assert "STATUS_SHORT" not in battle_scene and (
        "StatusRenderer.updateMarker" in battle_scene
        and "StatusCatalog.activeMarkers" in status_renderer
    ), "BattleScene deve consumir marcas pelo renderer e catalogo canonicos"
    assert "controlRoot" in status_renderer and "hudBaseColor" in battle_scene, (
        "renderer deve diferenciar controle e polaridade no retrato")
    assert 'floatNumber(targetCard, "ERROU"' in (SRC / 'app' / 'battle' / 'BattleActionRenderer.lua').read_text(encoding='utf-8-sig'), (
        "erro precisa de leitura propria sobre o alvo")
    assert 'CombatAudio.feedback("critical")' in (SRC / 'app' / 'battle' / 'BattleActionRenderer.lua').read_text(encoding='utf-8-sig'), (
        "critico precisa de assinatura sonora no contato")
    assert "EventListenerTouchOneByOne:create()" in battle_scene and (
        "addEventListenerWithSceneGraphPriority(battleInput, inputNode)" in battle_scene
    ), "BattleScene deve centralizar a captura de atacante e alvo"
    assert "validTargetSet[card.unit] == true" in battle_scene, (
        "listener central nao pode aceitar inimigo fora dos alvos validos")
    event_guide = (SRC / "app" / "widgets" / "EventGuide.lua").read_text(
        encoding="utf-8-sig"
    )
    assert "Events.presentationFor(key)" in event_guide, (
        "guia dos minijogos deve consumir regras e premios do dominio")
    assert "EventMissions.progress(shared, key)" in event_guide, (
        "guia dos minijogos deve mostrar progresso persistente")
    for scene_name, event_key in (
        ("EventDiceScene.lua", "dice"),
        ("EventHammerScene.lua", "hammer"),
        ("EventLuckyCatScene.lua", "luckycat"),
        ("EventTreasureScene.lua", "treasure"),
        ("EventHiLoScene.lua", "hilo"),
    ):
        event_scene = (SRC / "app" / "views" / scene_name).read_text(encoding="utf-8-sig")
        assert f'EventGuide.mount(self, ui, Events, shared, "{event_key}")' in event_scene, (
            f"{scene_name} sem regra e premios antes da jogada")
    campaign_logic = (SRC / "app" / "logic" / "Campaign.lua").read_text(encoding="utf-8-sig")
    campaign_backgrounds = (SRC / "app" / "logic" / "CampaignBackgroundData.lua").read_text(
        encoding="utf-8-sig"
    )
    assert "BackgroundData.POOL" in campaign_logic and "M.POOL" in campaign_backgrounds, (
        "paisagens da Campanha devem vir de pool em dados")
    assert "Campaign.backgroundFor(currentEntry)" in campaign, (
        "CampaignScene deve usar a paisagem selecionada pelo dominio")
    assert all(token in market for token in ('key = "coin"', 'key = "energy"',
        'key = "diamond"', 'resourceLabels', 'label:setString')), (
        "Market deve exibir e atualizar moedas, stamina e diamantes"
    )
    assert 'enterScene("MainScene")' in weekly_login and 'enterScene("MainScene")' in monthly_login, (
        "telas de login diario devem voltar para a MainScene")
    assert all(token in market for token in (
        "MarketShowcaseData.nextEntry()", "showcase.background",
        "showcase.characterId", "showcase.sequence", "ui.plantHudIdle",
    )), "Market deve consumir fundo, personagem e sequencia da vitrine configuravel"
    assert all(token in market_showcase for token in (
        "20088", "20109", "20103", "20032", "20119", "20031",
    )), "rodizio do Market deve cobrir o elenco feminino definido no pedido B4"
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
    assert "FeedbackModel.details" in battle_scene and "FeedbackModel.eventText" in battle_scene
    assert all(token in (SRC / "app" / "battle" / "BattleFeedbackModel.lua").read_text(encoding="utf-8-sig") for token in (
        "blockedLabels", "event.blocked", "event.reanimated", "event.possessed",
        "event.knockdown", "event.royalOrder", "event.shrine",
    )), "feedback da batalha deve explicar interrupcoes e eventos especiais"
    assert 'stageId = "tower_" .. floor' in tower_scene, (
        "cada andar da Torre deve produzir uma composicao inimiga deterministica distinta"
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
                local shared = require("app.shared_state")
                shared.selectedCharacter = { id = 1 }
                shared.pendingBattle = { mode = "quick" }
                shared.playerCurrency.coin = 321
                assert(shared.save())
                local stored = assert(P.load())
                assert(stored.playerCurrency.coin == 321 and stored.profile.accountId)
                assert(stored.selectedCharacter == nil and stored.pendingBattle == nil and stored.session == nil)
                assert(shared.session.selectedCharacter.id == 1)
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


LOGIC_TEST_DIR = ROOT / "tools" / "validation" / "lua"
LOGIC_TESTS = "\n".join(
    path.read_text(encoding="utf-8-sig")
    for path in sorted(LOGIC_TEST_DIR.glob("*.lua"))
)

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
