local EconomyActions=require("app.services.PlayerEconomyService").new()
local ActionErrors=require("app.ui.ActionErrors")
local StateService = require("app.services.StateService")

local EquipmentScene = class("EquipmentScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")
local Layout = require("app.layout")
local ResourceStrip = require("app.ui.ResourceStrip")

local RARITY_COLOR = {
    Branco = cc.c4b(190, 196, 205, 255),
    Verde = cc.c4b(73, 190, 112, 255),
    Azul = cc.c4b(74, 139, 214, 255),
    Roxo = cc.c4b(174, 96, 220, 255),
}

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size or 12, color or ui.INK_TEXT)
end

local function selectButton(parent, file, x, y, callback, rotation)
    local item = cc.MenuItemImage:create("hud/" .. file, "hud/" .. file)
        :onClicked(function() ui.playClick(); callback() end)
    item:setScale(0.55)
    item:setRotation(rotation or 0)
    cc.Menu:create(item):move(x, y):addTo(parent, 8)
end

function EquipmentScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local EquipmentInstances = require("app.logic.EquipmentInstances")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Formation = require("app.logic.Formation")
    local Progression = require("app.logic.Progression")
    local shared = require("app.shared_state")
    local W, H, cx = display.width, display.height, display.cx

    local migrated, migrationError = StateService.tryTransaction(shared, function(state)
        if not EquipmentInstances.migrate(state) then return false, "unchanged" end
        return true
    end)
    if not migrated and migrationError ~= "unchanged" then
        ui.toast(self, ActionErrors.message(migrationError)); return
    end
    local activeIds = Formation.activeIds(shared)
    local characterId = tonumber(shared.selectedEquipmentCharacterId) or activeIds[1]
    local selectedIndex = 1
    for index, id in ipairs(activeIds) do
        if id == characterId then selectedIndex = index break end
    end
    characterId = activeIds[selectedIndex]
    local character = CharacterRegistry.identity(characterId)

    ui.background(self, "bg_home.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "EQUIPAMENTOS")
    ResourceStrip.create(self, shared, { keys = { "coin" } })

    if not character then
        ui.mangaPanel(self, cx - 260, display.cy - 95, 520, 190,
            { z = 2, title = "Arsenal vazio" })
        label(self, "Monte uma formação para escolher quem receberá as peças.",
            cx, display.cy + 8, 15, cc.c3b(55, 50, 42)):setLocalZOrder(4)
        ui.actionButton(self, "ABRIR FORMAÇÃO", cx, display.cy - 45, 220, 42,
            function() self:getApp():enterScene("FormationScene") end)
        ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
        return
    end

    local leftX, leftY, leftW, leftH = display.left + 38, display.bottom + 74, 270, H - 148
    ui.mangaPanel(self, leftX, leftY, leftW, leftH,
        { z = 1, title = "Personagem", titleSize = 11 })
    label(self, character.name, leftX + leftW / 2, leftY + leftH - 58, 18,
        cc.c3b(45, 35, 20)):setLocalZOrder(4)
    label(self, "Lv." .. Progression.get(shared, character.id).level .. "  ·  PWR "
        .. Progression.charPower(shared, character), leftX + leftW / 2,
        leftY + leftH - 82, 11, cc.c3b(78, 68, 50)):setLocalZOrder(4)

    local artClip = ui.rectClip(self, leftX + 12, leftY + 72, leftW - 24, leftH - 180, 2)
    ui.plantFigure(artClip, character.fullbody or character.portrait,
        (leftW - 24) / 2, 0, leftH - 190)
    label(self, "Peças mantêm o nível ao trocar de dono.", leftX + leftW / 2,
        leftY + 42, 10, cc.c3b(72, 68, 60)):setLocalZOrder(4)

    local function switchCharacter(delta)
        if #activeIds < 2 then return end
        selectedIndex = ((selectedIndex - 1 + delta) % #activeIds) + 1
        shared.selectedEquipmentCharacterId = activeIds[selectedIndex]
        self:getApp():enterScene("EquipmentScene")
    end
    selectButton(self, "btn_back.png", leftX + 34, leftY + leftH - 58,
        function() switchCharacter(-1) end)
    selectButton(self, "btn_back.png", leftX + leftW - 34, leftY + leftH - 58,
        function() switchCharacter(1) end, 180)

    local gridX, cardW, cardH = leftX + leftW + 42, 182, 190
    local spacingX, spacingY = 198, 210
    ui.sectionBand(self, gridX, display.top - 108, spacingX * 3 - 16,
        "Peças individuais · escolha onde investir")

    local equipped = shared.charEquip[character.id] or {}
    for slotIndex, slot in ipairs(EquipmentInstances.GEAR_SLOTS) do
        local col, row = (slotIndex - 1) % 3, math.floor((slotIndex - 1) / 3)
        local x = gridX + col * spacingX
        local y = display.top - 318 - row * spacingY
        local instance = EquipmentInstances.get(shared, equipped[slotIndex])
        local item = EquipmentInstances.itemFor(instance)
        local accent = item and (RARITY_COLOR[item.rarity] or RARITY_COLOR.Branco)
            or cc.c4b(126, 126, 126, 255)
        ui.mangaPanel(self, x, y, cardW, cardH,
            { z = 1, title = string.upper(slot.label), titleSize = 10, accent = accent })

        if item then
            local sprite = ui.safeSprite(item.img)
            Layout.fitSprite(sprite, 74, 74)
            sprite:setPosition(x + cardW / 2, y + 112)
            self:addChild(sprite, 4)
            label(self, item.name, x + cardW / 2, y + 68, 11):setLocalZOrder(4)
            label(self, "NÍVEL " .. instance.level .. "/" .. EquipmentInstances.config.maxLevel,
                x + cardW / 2, y + 49, 10, cc.c3b(55, 105, 65)):setLocalZOrder(4)
            label(self, string.format("+%.1f%% HP / ATK / DEF",
                EquipmentInstances.bonusPct(instance) * 100), x + cardW / 2,
                y + 32, 9, cc.c3b(64, 70, 84)):setLocalZOrder(4)
            local cost = EquipmentInstances.upgradeCost(instance.level)
            ui.actionButton(self, instance.level >= EquipmentInstances.config.maxLevel
                and "MÁXIMO" or ("UP " .. ui.formatAmount(cost)),
                x + cardW / 2, y + 12, 140, 30, function()
                    local ok, reason = EconomyActions:equipment(shared,"upgrade",instance.id)
                    if not ok then
                        ui.toast(self,ActionErrors.message(reason))
                        return
                    end
                    audio.playSound("sounds/sfx_gear_tier_up.mp3")
                    self:getApp():enterScene("EquipmentScene")
                end, { size = 9 })
        else
            label(self, "+", x + cardW / 2, y + 108, 32, cc.c3b(92, 92, 96))
                :setLocalZOrder(4)
            label(self, "Slot vazio", x + cardW / 2, y + 66, 12,
                cc.c3b(82, 78, 72)):setLocalZOrder(4)
            ui.actionButton(self, "ESCOLHER", x + cardW / 2, y + 22, 136, 32,
                function()
                    shared.selectedCharacter = { id = character.id, returnScene = "EquipmentScene" }
                    self:getApp():enterScene("CharacterDetailScene")
                end, { size = 9 })
        end
    end

    local available = 0
    for _, instance in ipairs(EquipmentInstances.all(shared)) do
        if instance.owner == nil then available = available + 1 end
    end
    label(self, available .. " peças disponíveis no inventário", gridX,
        display.bottom + 38, 11, cc.c3b(215, 220, 230)):setAnchorPoint(0, 0.5)
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return EquipmentScene
