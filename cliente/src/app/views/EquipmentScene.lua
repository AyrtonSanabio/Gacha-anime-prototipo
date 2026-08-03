local StateService = require("app.services.StateService")

local EquipmentScene = class("EquipmentScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")
local Layout = require("app.layout")

-- Tela de equipamento, referência estrutural cocostudio/list/list_equipment_Wear.csb
-- + dados reais de equipment_config.txt (seção 8 do relatório de engenharia
-- reversa): coeficiente de atributo por tier 0-18 (branco->lendário), limite
-- de despertar 5 níveis, restauração de qualidade exige 4 peças no nível 100.
-- Silhueta genérica, sem personagem/franquia com direitos autorais.

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size, color)
end

local function icon(parent, file, x, y, scale)
    local s = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then s:setScale(scale) end
    return s
end

local function playClick()
    audio.playSound("sounds/btn_click.mp3")
end

local function toast(parent, text)
    ui.toast(parent, text)
end

local function breathe(sprite, baseScale)
    ui.breathe(sprite, baseScale)
end

-- cores de tier (branco -> lendário), 6 faixas dentro da escala real 0-18
local TIER_COLORS = {
    cc.c3b(200, 200, 205), -- branco
    cc.c3b(120, 210, 120), -- verde
    cc.c3b(110, 170, 240), -- azul
    cc.c3b(180, 120, 230), -- roxo
    cc.c3b(255, 200, 80),  -- dourado
    cc.c3b(230, 90, 90),   -- vermelho/lendário
}

function EquipmentScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local Equipment = require("app.logic.Equipment")
    local shared = require("app.shared_state")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Progression = require("app.logic.Progression")
    local Formation = require("app.logic.Formation")

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, "bg_home.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "EQUIPAMENTOS")
    ui.mangaPanel(self, display.right - 196, display.top - 48, 168, 38,
        { z = 2, shadowAlpha = 78 })
    icon(self, "op_coin.png", display.right - 142, display.top - 28, 0.32)
    local coinLabel = label(self, ui.formatAmount(shared.playerCurrency.coin), display.right - 118, display.top - 28, 15)
    coinLabel:setAnchorPoint(0, 0.5)

    ----------------------------------------------------------------
    -- personagem à esquerda
    ----------------------------------------------------------------
    local activeIds = Formation.activeIds(shared)
    local character = CharacterRegistry.identity(activeIds[1]) or CharacterRegistry.roster()[1]
    local leftX, leftY, leftW, leftH = display.left + 54, display.bottom + 92, 280, 454
    ui.mangaPanel(self, leftX, leftY, leftW, leftH,
        { z = 1, title = "Personagem ativo", titleSize = 11 })
    label(self, character.name, leftX + leftW / 2, leftY + leftH - 62, 19, cc.c3b(45, 35, 20)):setLocalZOrder(3)
    local level = Progression.get(shared, character.id).level
    label(self, character.anime .. "  ·  Lv." .. level, leftX + leftW / 2,
        leftY + leftH - 86, 13, cc.c3b(70, 62, 45)):setLocalZOrder(3)
    local artClip = ui.rectClip(self, leftX + 12, leftY + 82, leftW - 24, leftH - 184, 2)
    local portrait, portraitScale = ui.plantFigure(artClip, character.fullbody or character.portrait,
        (leftW - 24) / 2, 0, leftH - 194)
    breathe(portrait, portraitScale)

    ----------------------------------------------------------------
    -- bônus total real (Equipment.getTotalBonus), atualizado a cada upgrade
    ----------------------------------------------------------------
    local bonusLabel = label(self, "", leftX + leftW / 2, leftY + 48, 13, cc.c3b(50, 76, 112))
    bonusLabel:setLocalZOrder(3)
    local function refreshBonusLabel()
        local bonus = Equipment.getTotalBonus(shared.equipment)
        bonusLabel:setString(string.format("Bônus: ATK+%d DEF+%d HP+%d",
            math.floor(bonus.atk), math.floor(bonus.def), math.floor(bonus.hp)))
    end

    ----------------------------------------------------------------
    -- 6 slots de equipamento, cor por tier (0-18 real, 6 faixas) + upgrade real
    ----------------------------------------------------------------
    local slotIcons = {
        Weapon = "shop_item_weapon.png",
        Armor = "roster_card_frame.png",
        Helmet = "roster_card_frame.png",
        Boots = "roster_card_frame.png",
        Accessory = "shop_item_gem.png",
        Ring = "shop_item_gem.png",
    }
    local slotOrder = { "Weapon", "Armor", "Helmet", "Boots", "Accessory", "Ring" }
    local slotLabels = {
        Weapon = "Arma", Armor = "Armadura", Helmet = "Elmo",
        Boots = "Botas", Accessory = "Acessório", Ring = "Anel",
    }
    local cols = 3
    local startX = display.left + 430
    local spacingX, spacingY = 170, 198
    local cardW, cardH = 154, 170
    ui.sectionBand(self, startX - cardW / 2, display.top - 104,
        spacingX * 2 + cardW, "Arsenal da equipe")

    for i, slotName in ipairs(slotOrder) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local x = startX + col * spacingX
        local y = display.top - 200 - row * spacingY
        local slot = shared.equipment[slotName]

        ui.mangaPanel(self, x - cardW / 2, y - cardH / 2, cardW, cardH,
            { z = 1, title = slotLabels[slotName], titleSize = 10, titleHeight = 26 })
        local accent = cc.LayerColor:create(cc.c4b(200, 200, 200, 255), 5, cardH)
        accent:setPosition(x - cardW / 2, y - cardH / 2)
        self:addChild(accent, 4)
        local itemIcon = ui.safeSprite(slotIcons[slotName])
        Layout.fitSprite(itemIcon, 58, 58)
        itemIcon:setPosition(x, y + 12)
        self:addChild(itemIcon, 4)
        local tierLabel = label(self, "", x, y - 34, 12, ui.INK_TEXT)
        tierLabel:setLocalZOrder(4)
        local costLabel = label(self, "", x, y - 56, 11, cc.c3b(70, 62, 45))
        costLabel:setLocalZOrder(4)
        local upgradeBtn = cc.MenuItemImage:create("hud/btn_jia.png", "hud/btn_jia.png")
        upgradeBtn:setScale(0.23)
        cc.Menu:create(upgradeBtn):move(x + cardW / 2 - 20, y + cardH / 2 - 20):addTo(self, 5)

        local function refreshSlotVisual()
            -- tier 0-18 mapeado nas 6 faixas de cor definidas em TIER_COLORS
            local tierColor = TIER_COLORS[math.floor(slot.tier / 3) + 1] or TIER_COLORS[#TIER_COLORS]
            accent:setColor(cc.c3b(tierColor.r, tierColor.g, tierColor.b))
            local suffix = slot.awaken > 0 and (" +" .. slot.awaken) or ""
            tierLabel:setString("Tier " .. slot.tier .. "/18" .. suffix)
            -- A faixa lateral preserva a cor do tier; o texto permanece preto
            -- para nao desaparecer nos cards creme, sobretudo nos tiers baixos.
            tierLabel:setColor(ui.INK_TEXT)
            if slot.tier >= Equipment.TIER_MAX and slot.awaken >= Equipment.AWAKEN_MAX then
                costLabel:setString("Nível máximo")
            else
                costLabel:setString("Custo " .. ui.formatAmount(Equipment.upgradeCost(slot.tier)))
            end
        end
        refreshSlotVisual()

        upgradeBtn:onClicked(function()
            playClick()
            if slot.tier >= Equipment.TIER_MAX and slot.awaken >= Equipment.AWAKEN_MAX then
                toast(self, slotName .. " já está no máximo (tier 18 + despertar 5)")
                return
            end
            local cost = Equipment.upgradeCost(slot.tier)
            if shared.playerCurrency.coin < cost then
                toast(self, "Moeda insuficiente (custa " .. cost .. ")")
                return
            end
            StateService.spendCurrency(shared, "coin", cost)
            coinLabel:setString(ui.formatAmount(shared.playerCurrency.coin))
            -- sons reais distintos pra cada sub-ação: subir tier (effect_9980)
            -- vs despertar quando o tier já tá no máximo (effect_9983)
            if slot.tier < Equipment.TIER_MAX then
                slot.tier = slot.tier + 1
                audio.playSound("sounds/sfx_gear_tier_up.mp3")
            else
                slot.awaken = slot.awaken + 1
                audio.playSound("sounds/sfx_gear_awaken.mp3")
            end
            StateService.commit(shared)
            refreshSlotVisual()
            refreshBonusLabel()
            toast(self, slotName .. " upgradado! (-" .. cost .. " moeda)")
        end)

        local card = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            :onClicked(function()
                playClick()
                local cost = Equipment.upgradeCost(slot.tier)
                toast(self, slotName .. ": tier " .. slot.tier .. "/18, despertar " .. slot.awaken .. "/5 (upgrade: " .. cost .. " moeda)")
            end)
        card:setOpacity(0)
        card:setScaleX(cardW / 130)
        card:setScaleY(cardH / 110)
        cc.Menu:create(card):move(x, y):addTo(self, 4)
    end

    refreshBonusLabel()

    label(self, "Bônus de equipamento é aplicado ao poder e ao combate.",
        display.left + 615, display.bottom + 34, 12, cc.c3b(205, 210, 222))

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return EquipmentScene
