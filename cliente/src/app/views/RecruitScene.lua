local ViewBase = cc.load("mvc").ViewBase
local RecruitScene = class("RecruitScene", ViewBase)

-- Selecao de anime para recruit: cards inclinados com um representante por anime.

local ui = require("app.ui")

function RecruitScene:showWithScene(transition, time, more)
    return ViewBase.showWithScene(self, transition or "PAGETURN", time or 0.46, more)
end

local function pickRepresentative(CharacterData, Recruit, anime)
    if anime.all then
        return nil
    end
    local roster = CharacterData.byAnime(anime.name)
    local preferred = {
        ["One Piece"] = { "Luffy (Muay Thai)" },
        ["Naruto"] = { "Naruto", "Sasuke" },
        ["Dragon Ball"] = { "Goku", "Vegeta" },
        ["Jujutsu Kaisen"] = { "Satoru Gojo", "Gojo", "Sukuna" },
    }
    local names = preferred[anime.name] or {}
    for _, wanted in ipairs(names) do
        for _, c in ipairs(roster) do
            if string.find(string.lower(c.name or ""), string.lower(wanted), 1, true) then
                return c
            end
        end
    end
    return Recruit.featuredFor(anime.name, "premium") or roster[1]
end

function RecruitScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("recruit"), true)

    local CharacterData = require("app.logic.CharacterData")
    local Recruit = require("app.logic.Recruit")
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx = display.cx

    ui.background(self, "bg_recruit_manga.png")
    ui.dim(self, 118)
    ui.topBar(self, 82, "RECRUIT")

    ui.icon(self, "op_coin.png", display.right - 256, display.top - 30, 0.48)
    ui.label(self, ui.formatAmount(shared.playerCurrency.coin), display.right - 236, display.top - 30, 15, cc.c3b(235, 235, 245), "left")
    ui.icon(self, "op_diamond.png", display.right - 132, display.top - 30, 0.48)
    ui.label(self, ui.formatAmount(shared.playerCurrency.diamond), display.right - 112, display.top - 30, 15, cc.c3b(235, 235, 245), "left")

    local animeOptions = {}
    for _, anime in ipairs(CharacterData.ANIMES) do
        animeOptions[#animeOptions + 1] = anime
    end
    animeOptions[#animeOptions + 1] = { name = Recruit.ALL_ANIME_NAME, slug = Recruit.ALL_ANIME_SLUG, all = true }

    local cardW = math.min(145, W * 0.15)
    local cardH = math.min(300, H * 0.47)
    local centerY = display.bottom + H * 0.51
    local step = cardW + 7
    local firstX = cx - step * ((#animeOptions - 1) / 2)
    local middle = (#animeOptions + 1) / 2
    local cardBottom = centerY - cardH / 2
    local nameY = cardBottom - 13
    local countY = cardBottom - 31

    for i, anime in ipairs(animeOptions) do
        local x = firstX + (i - 1) * step
        local roster = anime.all and CharacterData.sampleRoster or CharacterData.byAnime(anime.name)
        local hasCast = #roster > 0
        local rep = hasCast and pickRepresentative(CharacterData, Recruit, anime) or nil
        local card = cc.Node:create()
        card:setPosition(x, centerY)
        card:setRotation(0)
        self:addChild(card, 8 - math.abs(i - middle))

        local cardFrame = ui.safeSprite("ui_recruit_anime_card_manga.png")
        ui.fitNode(cardFrame, cardW, cardH)
        if not hasCast then cardFrame:setColor(cc.c3b(158, 158, 162)) end
        card:addChild(cardFrame, 1)

        if anime.all then
            local artW, artH = cardW - 26, cardH - 28
            local artClip = ui.rectClip(card, -artW / 2, -cardH / 2 + 14, artW, artH, 4)
            local group = { "One Piece", "Naruto", "Dragon Ball", "Jujutsu Kaisen" }
            for index, animeName in ipairs(group) do
                local definition = { name = animeName }
                local representative = pickRepresentative(CharacterData, Recruit, definition)
                if representative then
                    local gx = artW * (0.16 + (index - 1) * (0.66 / math.max(1, #group - 1)))
                    local figure = ui.plantFigure(artClip,
                        representative.fullbody or representative.portrait or "roster_silhouette.png",
                        gx, 0, artH * 0.76)
                    figure:setLocalZOrder(index)
                end
            end
        elseif hasCast and rep then
            local artW, artH = cardW - 26, cardH - 28
            local artClip = ui.rectClip(card, -artW / 2, -cardH / 2 + 14, artW, artH, 4)
            ui.plantFigure(artClip, rep.fullbody or rep.portrait or "roster_silhouette.png",
                artW / 2, 0, artH)
        else
            local lock = ui.safeSprite("ui_lock.png")
            lock:setPosition(0, 22)
            ui.fitNode(lock, 42, 58)
            card:addChild(lock, 4)
        end

        ui.label(self, anime.name, x, nameY, 13,
            hasCast and cc.c3b(244, 238, 218) or cc.c3b(130, 130, 136),
            nil, "semibold"):setLocalZOrder(20)
        ui.label(self, hasCast and (#roster .. " personagens") or "Em breve",
            x, countY, 11, cc.c3b(220, 222, 230)):setLocalZOrder(20)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(cardW / 130)
        hit:setScaleY(cardH / 110)
        hit:onClicked(function()
            ui.playClick()
            if not hasCast then
                ui.toast(self, anime.name .. " - elenco em breve")
                return
            end
            shared.recruitAnime = anime.name
            ui.enterPageScene(self, "RecruitBannerScene")
        end)
        cc.Menu:create(hit):move(x, centerY):addTo(self, 30)
    end

    ui.backButton(self, function() ui.enterPageScene(self, "MainScene") end)
end

return RecruitScene
