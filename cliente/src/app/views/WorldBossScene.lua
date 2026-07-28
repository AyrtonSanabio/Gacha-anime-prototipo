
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
    WorldBoss.ensureDay(shared)

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_conquest.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "World Boss")

    local BOSS_MAX = WorldBoss.BOSS_MAX

    local panelX, panelY, panelW, panelH = display.left + 74, display.bottom + 126, 456, 380
    ui.creamPanel(self, panelX, panelY, panelW, panelH, 1)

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

    local function attack()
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

    local btn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); attack() end)
    ui.fitNode(btn, 180, 46)
    local attackX, actionY = panelX + 132, panelY + 62
    cc.Menu:create(btn):move(attackX, actionY):addTo(self, 5)
    ui.label(self, "ATACAR", attackX, actionY, 15):setLocalZOrder(6)

    local claimBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); claimMilestones() end)
    ui.fitNode(claimBtn, 180, 46)
    local claimX = panelX + panelW - 132
    cc.Menu:create(claimBtn):move(claimX, actionY):addTo(self, 5)
    ui.label(self, "RESGATAR MARCOS", claimX, actionY, 13):setLocalZOrder(6)

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return WorldBossScene
