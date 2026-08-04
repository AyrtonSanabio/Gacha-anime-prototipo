local ViewBase = cc.load("mvc").ViewBase
local RecruitScene = class("RecruitScene", ViewBase)

-- Selecao de anime para recruit: cards inclinados com um representante por anime.

local ui = require("app.ui")
local ResourceStrip = require("app.ui.ResourceStrip")

local function coverNode(node, width, height)
    local size = node:getContentSize()
    node:setScale(math.max(width / math.max(1, size.width), height / math.max(1, size.height)))
end

local ANIME_ACCENT = {
    ["One Piece"] = cc.c3b(245, 178, 48),
    ["Naruto"] = cc.c3b(245, 112, 38),
    ["Dragon Ball"] = cc.c3b(62, 155, 255),
    ["Jujutsu Kaisen"] = cc.c3b(183, 92, 238),
    ["Todos os Animes"] = cc.c3b(255, 210, 76),
}

function RecruitScene:showWithScene(transition, time, more)
    return ViewBase.showWithScene(self, transition or "PAGETURN", time or 0.46, more)
end

local function pickRepresentative(CharacterRegistry, Recruit, anime)
    if anime.all then
        return nil
    end
    local roster = CharacterRegistry.byAnime(anime.name)
    local preferred = {
        ["One Piece"] = { "Luffy (Muay Thai)" },
        ["Naruto"] = {
            "Naruto Uzumaki (Seis Caminhos)",
            "Itachi Uchiha (Anbu)",
            "Sasuke Uchiha (Muay Thai)",
        },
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

    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Recruit = require("app.logic.Recruit")
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx = display.cx

    ui.background(self, "fundo_recruit_gacha.png")
    ui.dim(self, 72)
    ui.topBar(self, 82, "RECRUIT")

    ResourceStrip.create(self, shared, {
        keys = { "coin", "diamond" },
        right = display.right - 22,
        y = display.top - 30,
        itemWidth = 124,
    })

    local animeOptions = {}
    for _, anime in ipairs(CharacterRegistry.animes()) do
        animeOptions[#animeOptions + 1] = anime
    end
    animeOptions[#animeOptions + 1] = { name = Recruit.ALL_ANIME_NAME, slug = Recruit.ALL_ANIME_SLUG, all = true }
    animeOptions[#animeOptions + 1] = { name = "Eventos Tematicos", slug = "themes", themeHub = true }

    local boardX = display.left + W * 0.13
    local boardW = W * 0.78
    local boardBottom = display.bottom + H * 0.13
    local boardTop = display.top - H * 0.14
    local boardShadow = cc.LayerColor:create(cc.c4b(0, 0, 0, 190),
        boardW + 12, boardTop - boardBottom + 12)
    boardShadow:setPosition(boardX - 6, boardBottom - 6)
    self:addChild(boardShadow, 1)
    local board = cc.LayerColor:create(cc.c4b(24, 20, 46, 218),
        boardW, boardTop - boardBottom)
    board:setPosition(boardX, boardBottom)
    self:addChild(board, 2)
    ui.blackBorder(self, boardX, boardBottom, boardW, boardTop - boardBottom, 3)
    local boardHeader = cc.LayerColor:create(cc.c4b(39, 27, 70, 248), boardW - 8, 42)
    boardHeader:setPosition(boardX + 4, boardTop - 46)
    self:addChild(boardHeader, 3)
    local headerAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 255), 7, 42)
    headerAccent:setPosition(boardX + 4, boardTop - 46)
    self:addChild(headerAccent, 4)
    ui.label(self, "ESCOLHA O UNIVERSO", boardX + 22, boardTop - 25,
        17, ui.HIFI_WHITE, "left", "semibold"):setLocalZOrder(5)
    ui.label(self, "ELENCOS DISPONIVEIS  " .. #animeOptions,
        boardX + boardW - 18, boardTop - 25, 10,
        cc.c3b(184, 184, 180), "right", "semibold"):setLocalZOrder(5)

    local cardW = math.min(145, (boardW - 14 * (#animeOptions - 1)) / #animeOptions)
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
        local roster = anime.themeHub and Recruit.themedBanners()
            or anime.all and CharacterRegistry.roster()
            or CharacterRegistry.byAnime(anime.name)
        local hasCast = #roster > 0
        local rep = hasCast and pickRepresentative(CharacterRegistry, Recruit, anime) or nil
        local card = cc.Node:create()
        card:setPosition(x, centerY)
        card:setRotation(0)
        self:addChild(card, 10 - math.abs(i - middle))

        local cardFrame = ui.safeSprite("ui_recruit_anime_card_manga.png")
        ui.fitNode(cardFrame, cardW, cardH)
        local accent = ANIME_ACCENT[anime.name] or ANIME_ACCENT["Todos os Animes"]
        cardFrame:setColor(hasCast and accent or cc.c3b(158, 158, 162))
        cardFrame:setOpacity(hasCast and 238 or 170)
        if not hasCast then cardFrame:setColor(cc.c3b(158, 158, 162)) end
        card:addChild(cardFrame, 1)

        local glow = ui.safeSprite("glow_sparkle.png")
        glow:setPosition(0, 22)
        glow:setColor(accent)
        glow:setOpacity(hasCast and 58 or 0)
        glow:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
        glow:setScale(2.1)
        card:addChild(glow, 2)
        if hasCast then
            glow:runAction(cc.RepeatForever:create(cc.Sequence:create(
                cc.Spawn:create(cc.FadeTo:create(0.9, 112), cc.ScaleTo:create(0.9, 2.45)),
                cc.Spawn:create(cc.FadeTo:create(1.15, 48), cc.ScaleTo:create(1.15, 2.05))
            )))
        end

        if anime.themeHub then
            local active
            for _, banner in ipairs(Recruit.themedBanners()) do
                if banner.active then active = banner.definition; break end
            end
            local artClip = ui.rectClip(card, -cardW / 2 + 10, -cardH / 2 + 14,
                cardW - 20, cardH - 28, 4)
            if active then
                local art = ui.safeSprite(active.background)
                coverNode(art, cardW - 20, cardH - 28)
                art:setPosition((cardW - 20) / 2, (cardH - 28) / 2)
                artClip:addChild(art)
            end
        elseif anime.all then
            local artW, artH = cardW - 26, cardH - 28
            local artClip = ui.rectClip(card, -artW / 2, -cardH / 2 + 14, artW, artH, 4)
            local group = { "One Piece", "Naruto", "Dragon Ball", "Jujutsu Kaisen" }
            for index, animeName in ipairs(group) do
                local definition = { name = animeName }
                local representative = pickRepresentative(CharacterRegistry, Recruit, definition)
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
        ui.label(self, hasCast and (#roster .. (anime.themeHub and " banners" or " personagens")) or "Em breve",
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
            if anime.themeHub then
                ui.enterPageScene(self, "RecruitThemeScene")
                return
            end
            shared.recruitAnime = anime.name
            ui.enterPageScene(self, "RecruitBannerScene")
        end)
        cc.Menu:create(hit):move(x, centerY):addTo(self, 30)
    end

    local footerW = math.min(480, W * 0.45)
    local footerY = display.bottom + H * 0.075
    local footer = cc.LayerColor:create(cc.c4b(18, 19, 22, 238), footerW, 34)
    footer:setPosition(cx - footerW / 2, footerY - 17)
    self:addChild(footer, 12)
    ui.label(self, "SELECIONE UM CARD PARA ABRIR OS BANNERS",
        cx, footerY, 10, cc.c3b(226, 226, 222), nil, "semibold"):setLocalZOrder(13)

    ui.backButton(self, function() ui.enterPageScene(self, "MainScene") end)
end

return RecruitScene
