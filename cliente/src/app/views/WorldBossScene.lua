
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
    local CharacterData = require("app.logic.CharacterData")
    local Formation = require("app.logic.Formation")
    local CombatAnimation = require("app.combat_animation")
    local CombatAudio = require("app.logic.CombatAudio")
    local BattleFacing = require("app.logic.BattleFacing")
    WorldBoss.ensureDay(shared)

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_conquest.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "World Boss")

    local BOSS_MAX = WorldBoss.BOSS_MAX

    local panelX, panelY, panelW, panelH = display.left + 74, display.bottom + 126, 456, 380
    ui.mangaPanel(self, panelX, panelY, panelW, panelH,
        { z = 1, title = "Relatório de incursão", titleSize = 11 })

    local bossCharacter = CharacterData.getById(55) or CharacterData.sampleRoster[1]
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
    ui.label(self, "CHEFE MUNDIAL", display.right - 210, display.top - 118, 18, cc.c3b(255, 196, 120))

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
        local pp = Progression.teamPower(shared, shared.formation.selectedIds)
        local res, err = WorldBoss.attack(shared, pp)
        if not res then
            local message = err == "dead" and "Boss já derrotado hoje -- volte amanhã"
                or (err == "invalid_power" and "Monte uma equipe antes de atacar" or "Sem ataques grátis hoje")
            ui.toast(self, message)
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
        local ready, reason = Formation.validateForBattle(shared, CharacterData)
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
        local raidBoss = ui.plantFigure(raid,
            bossCharacter.fullbody or bossCharacter.portrait,
            display.right - 150, display.bottom + 92, H * 0.62,
            { maxWidth = W * 0.30, maxWidthMode = "clip" })

        local units, figures = {}, {}
        for slot, id in ipairs(Formation.slots(shared)) do
            local character = id and id ~= 0 and CharacterData.getById(id) or nil
            if character then
                local unit = {}
                for key, value in pairs(character) do unit[key] = value end
                unit.team, unit.slot = "player", slot
                units[#units + 1] = unit
                local animation = CombatAnimation.animationFor(unit, { action = "ultimate" })
                local file = animation and animation.frames[1]
                    and ("hud/" .. animation.frames[1])
                    or unit.fullbody or unit.portrait
                local sprite = ui.safeSprite(file)
                sprite:setAnchorPoint(0.5, 0)
                local row = slot <= 3 and 1 or 0
                local col = (slot - 1) % 3
                sprite:setPosition(display.left + 105 + col * 105,
                    display.bottom + 70 + row * 145)
                local size = sprite:getContentSize()
                local baseScale = math.min(132 / math.max(1, size.height),
                    88 / math.max(1, size.width))
                sprite:setScaleX(BattleFacing.shouldMirror(unit, false)
                    and -baseScale or baseScale)
                sprite:setScaleY(baseScale)
                raid:addChild(sprite, row + 2)
                figures[#figures + 1] = { sprite = sprite, unit = unit,
                    animation = animation, scale = baseScale }
            end
        end
        CombatAudio.preload({ units })

        local sequence = {}
        for _, entry in ipairs(figures) do
            sequence[#sequence + 1] = cc.CallFunc:create(function()
                local event = { action = "ultimate", actorId = entry.unit.id }
                CombatAudio.start(entry.unit, event)
                entry.sprite:setColor(cc.c3b(255, 224, 120))
                entry.sprite:runAction(cc.Sequence:create(
                    cc.MoveBy:create(0.16, cc.p(74, 8)),
                    cc.MoveBy:create(0.22, cc.p(-74, -8))))
                local animation = entry.animation
                if animation then
                    local frameActions = {}
                    for _, index in ipairs(animation.sequence or { 1, 2, 3, 4, 5, 6 }) do
                        local path = animation.frames[index]
                        if path then
                            frameActions[#frameActions + 1] = cc.CallFunc:create(function()
                                entry.sprite:setTexture("hud/" .. path)
                            end)
                            frameActions[#frameActions + 1] = cc.DelayTime:create(0.055)
                        end
                    end
                    entry.sprite:runAction(cc.Sequence:create(unpack(frameActions)))
                end
            end)
            sequence[#sequence + 1] = cc.DelayTime:create(0.32)
            sequence[#sequence + 1] = cc.CallFunc:create(function()
                local event = { action = "ultimate", actorId = entry.unit.id }
                CombatAudio.impact(CombatAnimation.effectFor(entry.unit, event),
                    event, entry.unit)
                entry.sprite:setColor(cc.c3b(255, 255, 255))
                raidBoss:runAction(cc.Sequence:create(
                    cc.MoveBy:create(0.035, cc.p(12, 0)),
                    cc.MoveBy:create(0.035, cc.p(-24, 0)),
                    cc.MoveBy:create(0.035, cc.p(12, 0))))
            end)
            sequence[#sequence + 1] = cc.DelayTime:create(0.42)
        end
        sequence[#sequence + 1] = cc.CallFunc:create(function()
            raid:removeFromParent()
            raidBusy = false
            resolveAttack()
        end)
        raid:runAction(cc.Sequence:create(unpack(sequence)))
    end

    local function claimMilestones()
        local claimedAny = false
        for _, s in ipairs(WorldBoss.milestoneState(shared)) do
            if s.reached and not s.claimed then
                local ok, rw = WorldBoss.claimMilestone(shared, s.index)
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

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return WorldBossScene
