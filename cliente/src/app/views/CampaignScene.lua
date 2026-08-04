
local CampaignScene = class("CampaignScene", cc.load("mvc").ViewBase)

-- CAMPANHA (protótipo, espec §12): 3 capítulos × 5 fases. Fases limpas ficam
-- verdes, a próxima desbloqueada fica dourada e tocável, as futuras ficam
-- travadas. Chefe (última fase do capítulo) abre uma CENINHA antes da luta.
-- Toda a lógica/estado vem de app/logic/Campaign.lua; aqui é só apresentação.
--
-- NOTA PRO CODEX: esta tela ainda não tem botão no Hub (MainScene é reservada a
-- você). Pra ligar, basta um botão que faça enterScene("CampaignScene"). A tela
-- é funcional e simples de propósito -- fica à vontade pra repaginar o visual.

local ui = require("app.ui")

function CampaignScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("adventure"), true)
    local shared = require("app.shared_state")
    local Campaign = require("app.logic.Campaign")
    local Progression = require("app.logic.Progression")
    local Formation = require("app.logic.Formation")
    local CharacterData = require("app.logic.CharacterData")
    Campaign.ensure(shared)

    local W, H = display.width, display.height
    local cx = display.cx
    local currentEntry = Campaign.stageByIndex(Campaign.currentIndex(shared))
    local campaignBackground = Campaign.backgroundFor(currentEntry)
    ui.background(self, campaignBackground.file)
    ui.dim(self, 160)
    ui.topBar(self, 90, "Campanha")

    local playerPower = Progression.teamPower(shared, shared.formation.selectedIds)
    ui.sectionBand(self, cx - 270, display.top - 66, 540,
        "Progresso " .. math.floor(Campaign.progressPct(shared) * 100)
            .. "%  ·  Poder " .. ui.formatAmount(playerPower))

    local STATE_COLOR = {
        cleared = cc.c4b(34, 70, 44, 235),
        current = cc.c4b(150, 108, 22, 240),
        locked  = cc.c4b(30, 34, 50, 220),
    }

    local function startStage(entry)
        local ready, reason = Formation.validateForBattle(shared, CharacterData)
        if not ready then
            ui.toast(self, reason, { w = 520 })
            return
        end
        local stage = entry.stage
        -- A fase fornece poder-alvo proprio; a BattleScene nao copia atributos
        -- da equipe do jogador.
        shared.pendingBattle = {
            mode = "campaign",
            stageId = stage.id,
            returnScene = "CampaignScene",
            enemy = Campaign.battleSetupFor(entry),
        }
        if stage.cutscene then
            shared.campaignCutsceneStage = stage.id
            self:getApp():enterScene("CampaignCutsceneScene")
        else
            self:getApp():enterScene("BattleScene")
        end
    end

    -- 3 capítulos empilhados: cabeçalho + fileira de 5 fases
    local chapters = Campaign.CHAPTERS
    local topY = display.top - H * 0.16
    local chapterGap = H * 0.245
    local safeL, safeR = display.left + W * 0.08, display.right - W * 0.08
    local nStages = 5
    local stepX = (safeR - safeL) / (nStages - 1)

    for ci, ch in ipairs(chapters) do
        local hy = topY - (ci - 1) * chapterGap
        ui.sectionBand(self, safeL - 18, hy, safeR - safeL + 36,
            ch.title .. " — " .. ch.subtitle,
            { h = 26, size = 10, accent = cc.c4b(255, 196, 64, 255) })

        for si, stage in ipairs(ch.stages) do
            local gi = Campaign.indexOfStage(stage.id)
            local x = safeL + (si - 1) * stepX
            local y = hy - H * 0.10
            local cleared = Campaign.isCleared(shared, stage.id)
            local unlocked = Campaign.isUnlocked(shared, gi)
            local st = cleared and "cleared" or (unlocked and "current" or "locked")

            local nodeW, nodeH = W * 0.14, H * 0.11
            local bg = cc.LayerColor:create(STATE_COLOR[st], nodeW, nodeH)
            bg:setPosition(x - nodeW / 2, y - nodeH / 2)
            self:addChild(bg)
            ui.blackBorder(self, x - nodeW / 2, y - nodeH / 2, nodeW, nodeH, 2)

            -- moldura extra pro chefe
            if stage.boss then
                local edge = cc.DrawNode:create()
                edge:drawRect(cc.p(x - nodeW / 2, y - nodeH / 2), cc.p(x + nodeW / 2, y + nodeH / 2),
                    cc.c4f(0.85, 0.4, 0.3, 1))
                self:addChild(edge)
            end

            ui.label(self, stage.id, x, y + nodeH / 2 - 12, 12, cc.c3b(235, 238, 245))
        ui.label(self, stage.name, x, y, 11, cc.c3b(210, 215, 230))
            if stage.boss then
            ui.label(self, "CHEFE", x, y - nodeH / 2 + 12, 11, cc.c3b(255, 170, 120))
            elseif cleared then
            ui.label(self, "limpo", x, y - nodeH / 2 + 12, 11, cc.c3b(150, 220, 150))
            elseif not unlocked then
            local lock = ui.safeSprite("ui_lock.png")
            lock:setPosition(x, y - nodeH / 2 + 13)
            ui.fitNode(lock, 15, 21)
            self:addChild(lock, 3)
            end

            if unlocked then
                local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                hit:setOpacity(0)
                hit:setScaleX(nodeW / 130)
                hit:setScaleY(nodeH / 110)
                hit:onClicked(function() ui.playClick()
                    startStage({ stage = stage, globalIndex = gi, chapterIndex = ci, stageIndex = si })
                end)
                cc.Menu:create(hit):move(x, y):addTo(self, 5)
            end
        end
    end

    ui.backButton(self, function() self:getApp():enterScene("ExploreScene") end)
end

return CampaignScene
