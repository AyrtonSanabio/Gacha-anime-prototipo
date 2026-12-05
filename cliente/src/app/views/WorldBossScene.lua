local ActionErrors = require("app.ui.ActionErrors")

local WorldBossScene = class("WorldBossScene", cc.load("mvc").ViewBase)

-- World Boss (espec §6): chefe compartilhado com HP enorme que reseta por dia.
-- Cada ataque tira HP proporcional ao poder da equipe e dá moedas; 5 ataques/dia.
-- O DANO ACUMULADO (lifetime) libera MARCOS de recompensa única. Toda a lógica
-- (reset, dano, marcos) vem de app/logic/WorldBoss.lua -- aqui é só a tela.

local ui = require("app.ui")

function WorldBossScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic("sounds/bgm_battle.mp3", true)
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local WorldBoss = require("app.logic.WorldBoss")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Formation = require("app.logic.Formation")
    local CombatAnimation = require("app.combat_animation")
    local CombatAudio = require("app.logic.CombatAudio")
    local BattleFacing = require("app.logic.BattleFacing")
    WorldBoss.ensureDay(shared)
    local bossFormationShared = WorldBoss.formationShared(shared)

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_conquest.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "World Boss")

    local BOSS_MAX = WorldBoss.BOSS_MAX

    local panelX, panelY, panelW, panelH = display.left + 74, display.bottom + 126, 456, 380
    ui.mangaPanel(self, panelX, panelY, panelW, panelH,
        { z = 1, title = "Relatório de incursão", titleSize = 11 })

    local bossDefinition = WorldBoss.currentBoss(shared)
    local bossCharacter = CharacterRegistry.identity(bossDefinition.id) or CharacterRegistry.roster()[1]
    local glow = display.newSprite("hud/glow_sparkle.png", display.right - 210, cy + 24)
    glow:setScale(8)
    glow:setColor(cc.c3b(220, 64, 74))
    glow:setOpacity(62)
    glow:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    self:addChild(glow, 0)
    local boss, bossScale = ui.plantFigure(self, bossCharacter.fullbody or bossCharacter.portrait,
        display.right - 210, display.bottom + 118, H * 0.57,
        { maxWidth = W * 0.34, maxWidthMode = "clip", clipAspectMin = 0.85 })
    ui.breathe(boss, bossScale, 0.2)
    ui.label(self, bossDefinition.title, display.right - 210, display.top - 118,
        16, cc.c3b(255, 196, 120))

    -- barra de HP do boss
    local BW = panelW - 64
    local barX, barY = panelX + 32, panelY + panelH - 94
    ui.label(self, "Vida do chefe", panelX + 32, panelY + panelH - 42, 17, cc.c3b(45, 35, 20), "left"):setLocalZOrder(3)
    local hpBg = cc.LayerColor:create(cc.c4b(34, 28, 32, 235), BW, 18)
    hpBg:setPosition(barX, barY); self:addChild(hpBg, 3)
    local hpFill = cc.LayerColor:create(cc.c4b(190, 52, 62, 255), BW, 18)
    hpFill:setPosition(barX, barY); self:addChild(hpFill, 4)
    local statLbl = ui.label(self, "", panelX + panelW / 2, barY - 20, 14, cc.c3b(70, 52, 46))
    statLbl:setLocalZOrder(4)
    local dmgLbl = ui.label(self, "", panelX + 32, panelY + 188, 14, cc.c3b(96, 66, 12), "left")
    dmgLbl:setLocalZOrder(3)
    local msLbl = ui.label(self, "", panelX + 32, panelY + 152, 13, cc.c3b(50, 76, 112), "left")
    msLbl:setLocalZOrder(3)

    local function refresh()
        local pct = math.max(0, shared.worldBoss.bossHp / BOSS_MAX)
        hpFill:setContentSize(cc.size(math.max(1, BW * pct), 16))
        statLbl:setString(ui.formatAmount(math.max(0, math.floor(shared.worldBoss.bossHp))) .. " / "
            .. ui.formatAmount(BOSS_MAX) .. "  ·  Ataques " .. shared.worldBoss.attacksToday .. "/" .. WorldBoss.FREE_ATTACKS)
        dmgLbl:setString("Dano acumulado: " .. ui.formatAmount(shared.worldBoss.totalDamage or 0))
        local ni, ms = WorldBoss.nextMilestone(shared)
        if ni then
            msLbl:setString("Próximo marco: " .. ui.formatAmount(ms.dmg) .. "  ·  " .. ms.reward.label)
        else
            msLbl:setString("Todos os marcos de dano batidos!")
        end
    end
    refresh()

    local raidBusy = false
    local function resolveAttack()
        local pp = Progression.teamPower(shared, Formation.activeIds(bossFormationShared))
        local res, err = WorldBoss.attack(shared, pp)
        if not res then
            local message = err == "dead" and "Boss já derrotado hoje -- volte amanhã"
                or (err == "invalid_power" and "Monte uma equipe antes de atacar" or "Sem ataques grátis hoje")
            ui.toast(self, (err == "save" or err == "operation") and ActionErrors.message(err) or message)
            return
        end
        boss:runAction(cc.Sequence:create(cc.MoveBy:create(0.05, cc.p(10, 0)), cc.MoveBy:create(0.05, cc.p(-10, 0))))
        audio.playSound("sounds/sfx_attack.mp3")
        if res.killed then
            audio.playSound("sounds/sfx_victory.mp3")
            ui.toast(self, "BOSS DERROTADO! dano " .. res.dmg .. "  +bônus " .. res.bonus .. " moedas")
        else
            ui.toast(self, "Dano " .. res.dmg .. "  ·  +" .. res.coin .. " moedas")
        end
        refresh()
    end

    local function attack()
        if raidBusy then return end
        local ready, reason = Formation.validateForBattle(bossFormationShared, CharacterRegistry)
        if not ready then ui.toast(self, reason, { w = 520 }); return end
        if WorldBoss.attacksLeft(shared) <= 0 then
            ui.toast(self, "Sem ataques gratis hoje")
            return
        end
        if shared.worldBoss.bossHp <= 0 then
            ui.toast(self, "Boss ja derrotado hoje")
            return
        end
        raidBusy = true

        local raid = cc.Node:create()
        self:addChild(raid, 80)
        local veil = cc.LayerColor:create(cc.c4b(4, 6, 13, 232), W, H)
        veil:setPosition(display.left, display.bottom)
        raid:addChild(veil, 0)
        ui.titleLabel(raid, "ULTIMATE EM CADEIA", cx, display.top - 56, 25,
            cc.c3b(255, 205, 82)):setLocalZOrder(4)
        local bossX = display.right - math.min(160, W * 0.14)
        local bossGroundY = display.bottom + math.max(78, H * 0.12)
        local raidBoss = ui.plantFigure(raid,
            bossCharacter.fullbody or bossCharacter.portrait,
            bossX, bossGroundY, math.min(H * 0.54, 430),
            { maxWidth = W * 0.27, maxWidthMode = "clip" })

        -- A equipe permanece representada numa faixa compacta. Somente o
        -- atacante atual entra na area de foco; assim quadros de tamanhos
        -- diferentes nunca se acumulam nem empurram personagens para fora.
        local units, figures = {}, {}
        local rosterWidth = math.min(W * 0.52, 520)
        local rosterStep = rosterWidth / 6
        local rosterStartX = display.left + math.max(38, W * 0.025) + rosterStep * 0.5
        local rosterY = display.bottom + math.max(40, H * 0.055)
        for slot, id in ipairs(Formation.slots(bossFormationShared)) do
            local character = id and id ~= 0 and CharacterRegistry.identity(id) or nil
            if character then
                local unit = {}
                for key, value in pairs(character) do unit[key] = value end
                unit.team, unit.slot = "player", slot
                units[#units + 1] = unit
                local portraitRoot = cc.LayerColor:create(
                    cc.c4b(18, 22, 34, 235), rosterStep - 8, 58)
                portraitRoot:setPosition(rosterStartX + (slot - 1) * rosterStep
                    - (rosterStep - 8) * 0.5, rosterY - 29)
                raid:addChild(portraitRoot, 4)

                local portrait = ui.safeSprite(unit.portrait or unit.fullbody)
                portrait:setAnchorPoint(0.5, 0.5)
                local portraitSize = portrait:getContentSize()
                local portraitScale = math.min(48 / math.max(1, portraitSize.height),
                    (rosterStep - 16) / math.max(1, portraitSize.width))
                portrait:setScaleX(BattleFacing.shouldMirror(unit, false)
                    and -portraitScale or portraitScale)
                portrait:setScaleY(portraitScale)
                portrait:setPosition((rosterStep - 8) * 0.5, 31)
                portraitRoot:addChild(portrait, 1)

                figures[#figures + 1] = {
                    unit = unit,
                    portrait = portrait,
                    portraitRoot = portraitRoot,
                }
            end
        end
        CombatAudio.preload({ units })

        local focusX = display.left + math.min(W * 0.34, 390)
        local focusY = display.bottom + math.max(95, H * 0.15)
        local focusMaxW = math.min(W * 0.32, 360)
        local focusMaxH = math.min(H * 0.48, 360)
        local focusMotion = cc.Node:create()
        focusMotion:setPosition(focusX, focusY)
        raid:addChild(focusMotion, 8)

        local function fitActiveSprite(sprite)
            local size = sprite:getContentSize()
            local renderedW = math.max(1, size.width * math.abs(sprite:getScaleX()))
            local renderedH = math.max(1, size.height * math.abs(sprite:getScaleY()))
            local shrink = math.min(1, focusMaxW / renderedW, focusMaxH / renderedH)
            sprite:setScaleX(sprite:getScaleX() * shrink)
            sprite:setScaleY(sprite:getScaleY() * shrink)
        end

        local function finishRaid()
            raid:removeFromParent()
            raidBusy = false
            resolveAttack()
        end

        local playNext
        playNext = function(index)
            local entry = figures[index]
            if not entry then finishRaid(); return end

            for position, item in ipairs(figures) do
                local active = position == index
                item.portraitRoot:setColor(active
                    and cc.c3b(255, 188, 52) or cc.c3b(255, 255, 255))
                item.portrait:setColor(active
                    and cc.c3b(255, 235, 170) or cc.c3b(180, 188, 205))
            end

            focusMotion:stopAllActions()
            focusMotion:setPosition(focusX, focusY)
            focusMotion:setScale(1)
            focusMotion:setRotation(0)
            local event = {
                action = "ultimate",
                actor = entry.unit.name,
                actorId = entry.unit.id,
                target = bossCharacter.name,
                targetSlot = 1,
                hits = { { damage = 1 } },
            }
            local effect = CombatAnimation.effectFor(entry.unit, event)
            local impacted, advancing = false, false

            local function showImpact()
                if impacted then return end
                impacted = true
                CombatAudio.impact(effect, event, entry.unit)
                if effect then
                    CombatAnimation.playFx(raid, effect, bossX,
                        bossGroundY + math.min(H * 0.25, 190),
                        math.min(H * 0.30, 250), 14, false)
                end
                raidBoss:runAction(cc.Sequence:create(
                    cc.MoveBy:create(0.035, cc.p(10, 0)),
                    cc.MoveBy:create(0.035, cc.p(-20, 0)),
                    cc.MoveBy:create(0.035, cc.p(10, 0))))
            end

            local function advance()
                if advancing then return end
                advancing = true
                showImpact()
                raid:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.16),
                    cc.CallFunc:create(function() playNext(index + 1) end)))
            end

            CombatAudio.start(entry.unit, event)
            local sprite = CombatAnimation.playStageAttack(
                focusMotion, ui, entry.unit, event, focusMaxH,
                BattleFacing.shouldMirror(entry.unit, false), {
                    motionNode = focusMotion,
                    eventNode = raid,
                    side = 1,
                    travel = math.min(82, W * 0.07),
                    onPose = function(_, _, frameSprite)
                        fitActiveSprite(frameSprite)
                    end,
                    onContact = function(marker)
                        if (marker and marker.primary) or not impacted then showImpact() end
                    end,
                    onComplete = advance,
                    onCancel = advance,
                })

            if sprite then
                fitActiveSprite(sprite)
                return
            end

            -- Personagem sem folha dedicada: ainda aparece, ataca e recebe o
            -- plano sonoro generico, mas permanece preso ao mesmo retangulo.
            local fallback = ui.safeSprite(entry.unit.fullbody or entry.unit.portrait)
            fallback:setAnchorPoint(0.5, 0)
            fallback:setPosition(0, 0)
            local size = fallback:getContentSize()
            local scale = math.min(focusMaxH / math.max(1, size.height),
                focusMaxW / math.max(1, size.width))
            fallback:setScaleX(BattleFacing.shouldMirror(entry.unit, false)
                and -scale or scale)
            fallback:setScaleY(scale)
            focusMotion:addChild(fallback)
            focusMotion:runAction(cc.Sequence:create(
                cc.EaseSineOut:create(cc.MoveBy:create(0.18, cc.p(58, 8))),
                cc.CallFunc:create(showImpact),
                cc.EaseSineIn:create(cc.MoveBy:create(0.22, cc.p(-58, -8))),
                cc.CallFunc:create(function()
                    fallback:removeFromParent()
                    advance()
                end)))
        end

        playNext(1)
    end

    local function claimMilestones()
        local claimedAny = false
        for _, s in ipairs(WorldBoss.milestoneState(shared)) do
            if s.reached and not s.claimed then
                local ok, rw = WorldBoss.claimMilestone(shared, s.index)
                if not ok and (rw == "save" or rw == "operation") then ui.toast(self, ActionErrors.message(rw)); return end
                if ok then claimedAny = true; audio.playSound("sounds/sfx_coin.mp3"); ui.toast(self, "Marco resgatado: +" .. rw.label) end
            end
        end
        if not claimedAny then ui.toast(self, "Nenhum marco pronto pra resgatar") end
        refresh()
    end

    local attackX, actionY = panelX + 132, panelY + 62
    ui.actionButton(self, "Atacar", attackX, actionY, 180, 46, attack, { size = 14 })
    local claimX = panelX + panelW - 132
    ui.actionButton(self, "Resgatar marcos", claimX, actionY, 180, 46,
        claimMilestones, { size = 11, secondary = true })
    ui.actionButton(self, "EDITAR EQUIPE DO BOSS", panelX + panelW / 2,
        panelY + 112, 250, 36, function()
            shared._formationContext = { key = "worldBoss", returnScene = "WorldBossScene" }
            self:getApp():enterScene("FormationScene")
        end, { size = 10, secondary = true })

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return WorldBossScene
