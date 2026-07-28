
local ArenaScene = class("ArenaScene", cc.load("mvc").ViewBase)

-- Arena PvP: desafie rivais (poder da sua equipe vs rival gerado). Vitória sobe
-- no rank e dá moedas; 5 desafios grátis/dia (reset por data real).

local ui = require("app.ui")

function ArenaScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("arena"), true)
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local CharacterData = require("app.logic.CharacterData")
    local Formation = require("app.logic.Formation")
    local Arena = require("app.logic.Arena")

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_arena.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Arena PvP")

    Arena.ensureDay(shared)
    shared.save()

    local statusX, statusY, statusW, statusH = cx - 260, display.top - 126, 520, 44
    ui.creamPanel(self, statusX, statusY, statusW, statusH, 1)
    local statLbl = ui.label(self, "", cx, statusY + statusH / 2, 16, ui.HIFI_BLACK)
    statLbl:setLocalZOrder(3)
    local function refresh()
        statLbl:setString("Seu rank: #" .. shared.arena.rank .. "     Desafios hoje: "
            .. shared.arena.attemptsToday .. "/" .. Arena.FREE_PER_DAY)
    end
    refresh()

    local function challenge(rival)
        local ready, reason = Formation.validateForBattle(shared, CharacterData)
        if not ready then ui.toast(self, reason, { w = 520 }); return end
        if not Arena.canChallenge(shared) then ui.toast(self, "Sem desafios gratis hoje"); return end
        shared.pendingBattle = {
            mode = "arena",
            returnScene = "ArenaScene",
            arena = { name = rival.character.name, power = rival.power },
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
    for _, character in ipairs(CharacterData.sampleRoster) do
        if character.recruitable then candidates[#candidates + 1] = character end
    end
    local seed = (tonumber(os.date("%j")) or 1) + (shared.arena.rank or 1)
    local risks = Arena.RISKS
    local riskColors = { cc.c4b(66, 145, 92, 255), cc.c4b(190, 143, 45, 255), cc.c4b(176, 62, 62, 255) }
    local cardW, cardH, cardY = 180, 350, display.bottom + 126
    local cardCenters = { cx - 210, cx, cx + 210 }
    for index, risk in ipairs(risks) do
        local character = candidates[((seed + index * 47) % #candidates) + 1]
        local rival = { character = character, power = math.floor(teamPower * risk.multiplier) }
        local centerX = cardCenters[index]
        local cardX = centerX - cardW / 2
        ui.creamPanel(self, cardX, cardY, cardW, cardH, 1)
        local accent = cc.LayerColor:create(riskColors[index], 6, cardH)
        accent:setPosition(cardX, cardY)
        self:addChild(accent, 3)

        ui.label(self, ui.compactCharacterName(character), centerX, cardY + cardH - 25, 17, ui.HIFI_BLACK)
            :setLocalZOrder(4)
        local artW, artH = cardW - 18, 184
        local artClip = ui.rectClip(self, cardX + 9, cardY + 92, artW, artH, 2)
        ui.plantFigure(artClip, character.fullbody or character.portrait,
            artW / 2, 0, artH * 1.02)

        ui.label(self, "PWR " .. rival.power, centerX, cardY + 70, 14, ui.HIFI_BLACK)
            :setLocalZOrder(4)
        ui.label(self, risk.label, centerX, cardY + 50, 13, ui.HIFI_BLACK):setLocalZOrder(4)

        local buttonY = cardY + 22
        local btn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
            :onClicked(function() ui.playClick(); challenge(rival) end)
        ui.fitNode(btn, 150, 38)
        cc.Menu:create(btn):move(centerX, buttonY):addTo(self, 5)
        ui.label(self, "DESAFIAR", centerX, buttonY, 13, ui.HIFI_BLACK):setLocalZOrder(6)
    end

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return ArenaScene
