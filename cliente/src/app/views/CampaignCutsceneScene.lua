
local CampaignCutsceneScene = class("CampaignCutsceneScene", cc.load("mvc").ViewBase)

-- CENINHA DE CHEFE (espec §12): mostra o vilão e algumas linhas de diálogo antes
-- da luta. A batalha já foi preparada em shared.pendingBattle pela CampaignScene;
-- ao terminar o diálogo (ou pular), entra na BattleScene.
--
-- ARTE FUTURA: cutscene.bg (fundo em res/hud) e cutscene.art (ilustração do
-- vilão) podem ser preenchidos em campaign_data.lua; sem eles, usa o fundo
-- padrão e o corpo/retrato do próprio personagem-vilão.

local ui = require("app.ui")

function CampaignCutsceneScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic("sounds/bgm_battle.mp3", true)
    local shared = require("app.shared_state")
    local Campaign = require("app.logic.Campaign")

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    -- fase da ceninha
    local stageId = shared.campaignCutsceneStage
    local gi = stageId and Campaign.indexOfStage(stageId)
    local entry = gi and Campaign.stageByIndex(gi)
    local stage = entry and entry.stage
    local cutscene = stage and stage.cutscene

    -- A ferramenta de screenshot abre cenas isoladamente. Nesse único caso,
    -- escolhe uma cutscene real para permitir inspeção visual sem alterar save.
    if not cutscene and os.getenv("GACHA_TEST_SCENE") == "CampaignCutsceneScene" then
        for _, chapter in ipairs(Campaign.CHAPTERS or {}) do
            for _, candidate in ipairs(chapter.stages or {}) do
                if candidate.cutscene then
                    stage = candidate
                    cutscene = candidate.cutscene
                    stageId = candidate.id
                    break
                end
            end
            if cutscene then break end
        end
    end

    -- fallback defensivo: sem dados de cutscene, vai direto pra batalha
    if not cutscene then
        self:getApp():enterScene("BattleScene")
        return
    end

    local villain = Campaign.villainOf(stage)
    ui.background(self, cutscene.bg or "battle_arena_bg.png")
    ui.dim(self, 170)

    -- voz do vilão ao aparecer (voz real se mapeada, senão feedback genérico)
    if villain then require("app.logic.CharacterAudio").playFor(villain) end

    -- vilão em destaque (arte definida ou corpo do personagem)
    local art = cutscene.art or (villain and (villain.fullbody or villain.portrait)) or "roster_silhouette.png"
    local fig = ui.plantFigure(self, art, cx + W * 0.24, display.bottom + H * 0.12, H * 0.66,
        { maxWidth = W * 0.42 })
    ui.breathe(fig, fig:getScale())

    -- brilho sinistro atrás do vilão
    local glow = display.newSprite("hud/glow_sparkle.png", cx + W * 0.24, cy):addTo(self)
    glow:setScale(7); glow:setColor(cc.c3b(200, 70, 90)); glow:setOpacity(70)
    glow:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    glow:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.FadeTo:create(1.4, 120), cc.FadeTo:create(1.4, 60))))

    -- título/nome do vilão
    ui.sectionBand(self, display.left + W * 0.05, display.top - H * 0.15,
        W * 0.42, cutscene.title or (villain and villain.name) or "???",
        { h = 34, size = 15, accent = cc.c4b(210, 52, 68, 255) })
    ui.label(self, stage.name .. "  ·  " .. stage.id,
        display.left + W * 0.06, display.top - H * 0.215, 13, cc.c3b(200, 205, 220), "left")

    -- caixa de diálogo
    local boxH = H * 0.20
    ui.mangaPanel(self, display.left + W * 0.06, display.bottom + H * 0.10,
        W * 0.62, boxH, { z = 1, title = "Confronto", titleSize = 10,
            accent = cc.c4b(210, 52, 68, 255) })

    local lineLabel = require("app.fonts").createBodyLabel("", 17)
    lineLabel:setAnchorPoint(0, 1)
    lineLabel:setDimensions(W * 0.56, 0)
    lineLabel:setPosition(display.left + W * 0.09, display.bottom + H * 0.10 + boxH - H * 0.075)
    lineLabel:setColor(cc.c3b(45, 35, 20))
    self:addChild(lineLabel)

    local hintLabel = ui.label(self, "toque para continuar  ▶", display.left + W * 0.60,
        display.bottom + H * 0.125, 12, cc.c3b(70, 62, 45), "right")

    local lines = cutscene.lines or { "..." }
    local idx = 0

    local function goBattle()
        shared.campaignCutsceneStage = nil
        self:getApp():enterScene("BattleScene")
    end

    local function advance()
        idx = idx + 1
        if idx > #lines then goBattle(); return end
        lineLabel:setString(lines[idx])
        audio.playSound("sounds/sfx_select.mp3")
        if idx == #lines then hintLabel:setString("toque para LUTAR  ⚔") end
    end
    advance()

    -- área de toque que cobre a tela toda pra avançar
    local catcher = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    catcher:setOpacity(0)
    catcher:setScaleX(W / 130)
    catcher:setScaleY(H / 110)
    catcher:onClicked(function() ui.playClick(); advance() end)
    cc.Menu:create(catcher):move(cx, cy):addTo(self, 1)

    -- botão de pular (canto superior direito)
    local skip = cc.MenuItemLabel:create(require("app.fonts").createBodyLabel("Pular", 16, true))
        :onClicked(function() ui.playClick(); goBattle() end)
    cc.Menu:create(skip):move(display.right - W * 0.08, display.top - H * 0.06):addTo(self, 6)

    -- voltar (cancela a batalha pendente)
    ui.backButton(self, function()
        shared.pendingBattle = nil
        shared.campaignCutsceneStage = nil
        self:getApp():enterScene("CampaignScene")
    end)
end

return CampaignCutsceneScene
