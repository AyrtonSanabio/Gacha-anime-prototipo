local StateService = require("app.services.StateService")

local ArenaScene = class("ArenaScene", cc.load("mvc").ViewBase)

-- Arena PvP: desafie rivais (poder da sua equipe vs rival gerado). Vitória sobe
-- no rank e dá moedas; 5 desafios grátis/dia (reset por data real).

local ui = require("app.ui")

function ArenaScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("arena"), true)
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Formation = require("app.logic.Formation")
    local Arena = require("app.logic.Arena")

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_arena.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Arena PvP")

    Arena.ensureDay(shared)
    StateService.commit(shared)

    local statusX, statusY, statusW, statusH = cx - 260, display.top - 126, 520, 44
    ui.mangaPanel(self, statusX, statusY, statusW, statusH,
        { z = 1, shadowAlpha = 72 })
    local statLbl = ui.label(self, "", cx, statusY + statusH / 2, 16, ui.HIFI_BLACK)
    statLbl:setLocalZOrder(3)
    local function refresh()
        statLbl:setString("Seu rank: #" .. shared.arena.rank .. "     Desafios hoje: "
            .. shared.arena.attemptsToday .. "/" .. Arena.FREE_PER_DAY)
    end
    refresh()

    local function challenge(rival)
        local ready, reason = Formation.validateForBattle(shared, CharacterRegistry)
        if not ready then ui.toast(self, reason, { w = 520 }); return end
        if not Arena.canChallenge(shared) then ui.toast(self, "Sem desafios gratis hoje"); return end
        shared.pendingBattle = {
            mode = "arena",
            returnScene = "ArenaScene",
            arena = { name = rival.character.name, power = rival.power,
                difficulty = rival.difficulty.key },
            enemy = {
                id = rival.character.id,
                name = rival.character.name,
                type = rival.character.charType,
                damageType = rival.character.damageType,
                portrait = rival.character.portrait,
                fullbody = rival.character.fullbody,
                rarityName = rival.character.rarityName,
                targetPower = rival.power,
            },
        }
        self:getApp():enterScene("BattleScene")
    end

    local teamPower = math.max(1, Progression.teamPower(shared, shared.formation.selectedIds))
    local candidates = {}
    for _, character in ipairs(CharacterRegistry.roster()) do
        if character.recruitable then candidates[#candidates + 1] = character end
    end
    local seed = (tonumber(os.date("%j")) or 1) + (shared.arena.rank or 1)
    local risks = Arena.RISKS
    local cardW, cardH, cardY = 180, 350, display.bottom + 126
    local cardCenters = { cx - 210, cx, cx + 210 }
    for index, risk in ipairs(risks) do
        local character = candidates[((seed + index * 47) % #candidates) + 1]
        local rival = { character = character,
            power = Arena.challengePower(teamPower, risk.key), difficulty = risk }
        local riskColor = cc.c4b(risk.color[1], risk.color[2], risk.color[3], 255)
        local centerX = cardCenters[index]
        local cardX = centerX - cardW / 2
        ui.mangaPanel(self, cardX, cardY, cardW, cardH,
            { z = 1, title = risk.label, titleSize = 10, titleHeight = 26,
                accent = riskColor })
        local accent = cc.LayerColor:create(riskColor, 6, cardH)
        accent:setPosition(cardX, cardY)
        self:addChild(accent, 3)

        ui.label(self, ui.compactCharacterName(character), centerX, cardY + cardH - 48, 17, ui.HIFI_BLACK)
            :setLocalZOrder(4)
        local artW, artH = cardW - 18, 184
        local artClip = ui.rectClip(self, cardX + 9, cardY + 92, artW, artH, 2)
        ui.plantFigure(artClip, character.fullbody or character.portrait,
            artW / 2, 0, artH * 1.02)

        ui.label(self, "1 PERSONAGEM  ·  PWR " .. rival.power,
            centerX, cardY + 70, 12, ui.HIFI_BLACK)
            :setLocalZOrder(4)
        local buttonY = cardY + 22
        ui.actionButton(self, "Desafiar", centerX, buttonY, 150, 38,
            function() challenge(rival) end, { size = 12 })
    end

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return ArenaScene
