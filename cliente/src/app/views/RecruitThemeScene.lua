local ViewBase = cc.load("mvc").ViewBase
local RecruitThemeScene = class("RecruitThemeScene", ViewBase)

local ui = require("app.ui")

local function coverNode(node, width, height)
    local size = node:getContentSize()
    node:setScale(math.max(width / math.max(1, size.width), height / math.max(1, size.height)))
end

function RecruitThemeScene:onCreate()
    local Recruit = require("app.logic.Recruit")
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    ui.background(self, "fundo_recruit_gacha.png")
    ui.dim(self, 92)
    ui.topBar(self, 82, "EVENTOS TEMATICOS")

    local banners = Recruit.themedBanners()
    local columns = 4
    local gapX, gapY = 14, 14
    local cardW = math.min(220, (W - 150 - gapX * (columns - 1)) / columns)
    local cardH = math.min(230, (H - 180 - gapY) / 2)
    local startX = display.cx - ((cardW + gapX) * (columns - 1)) / 2
    local startY = display.top - 190

    for index, entry in ipairs(banners) do
        local definition = entry.definition
        local column = (index - 1) % columns
        local row = math.floor((index - 1) / columns)
        local x = startX + column * (cardW + gapX)
        local y = startY - row * (cardH + gapY)
        local left, bottom = x - cardW / 2, y - cardH / 2
        ui.mangaPanel(self, left, bottom, cardW, cardH, { z = 2, shadowAlpha = 100 })
        local clip = ui.rectClip(self, left + 5, bottom + 54, cardW - 10, cardH - 60, 3)
        local art = ui.safeSprite(definition.background)
        coverNode(art, cardW - 10, cardH - 60)
        art:setPosition((cardW - 10) / 2, (cardH - 60) / 2)
        clip:addChild(art, -2)
        local character = Recruit.rosterForSelection(Recruit.themeSelection(definition.key))[1]
        if character then
            ui.plantFigure(clip, character.fullbody or character.portrait,
                (cardW - 10) * 0.72, 0, (cardH - 60) * 0.88)
        end
        local accent = cc.c3b(unpack(definition.accent))
        local band = cc.LayerColor:create(cc.c4b(definition.accent[1], definition.accent[2],
            definition.accent[3], 245), cardW - 10, 28)
        band:setPosition(left + 5, bottom + 28)
        self:addChild(band, 5)
        ui.label(self, definition.label, x, bottom + 42, 12, ui.HIFI_WHITE,
            nil, "semibold"):setLocalZOrder(6)
        local periodText = entry.active and ("ATIVO  " .. Recruit.formatCountdown(entry.remaining))
            or ("EM " .. Recruit.formatCountdown(math.max(0, entry.startsAt - os.time())))
        ui.label(self, periodText, x, bottom + 15, 9,
            entry.active and accent or cc.c3b(84, 78, 70), nil, "semibold"):setLocalZOrder(6)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        ui.fitNode(hit, cardW, cardH)
        hit:onClicked(function()
            ui.playClick()
            shared.recruitAnime = Recruit.themeSelection(definition.key)
            ui.enterPageScene(self, "RecruitBannerScene")
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 10)
    end

    ui.backButton(self, function() ui.enterPageScene(self, "RecruitScene") end)
end

return RecruitThemeScene
