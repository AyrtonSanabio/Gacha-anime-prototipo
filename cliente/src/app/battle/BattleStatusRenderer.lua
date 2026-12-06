-- Apresentacao dos estados no palco e no retrato. Nao altera o combatente.
local M = {}
local ui = require("app.ui")
local Combat = require("app.logic.Combat")
local Effects = require("app.logic.Effects")
local StatusCatalog = require("app.characters.CharacterStatusCatalog")
local StatusPresentation = require("app.logic.BattleStatusPresentation")
local GeneratedArt = require("app.ui.GeneratedArt")

-- Marcas declaradas no catalogo flutuam sobre o alvo. A cena nao conhece a
-- lista de personagens nem reinventa cor, simbolo ou arte de cada marca.
function M.updateMarker(card, unit)
    local markers = Combat.isAlive(unit) and StatusCatalog.activeMarkers(unit) or {}
    local signatureParts = {}
    for _, status in ipairs(markers) do
        signatureParts[#signatureParts + 1] = status.key .. ":" .. tostring(status.dur or "")
    end
    local signature = table.concat(signatureParts, "|")
    if card.markSignature == signature then return end
    card.markSignature = signature
    if card.markNode then card.markNode:removeFromParent(); card.markNode = nil end
    if #markers == 0 then return end

    local root = cc.Node:create()
    root:setPosition(0, (card.figH or 120) + 48)
    card.readRoot:addChild(root, 13)
    for index, status in ipairs(markers) do
        local marker = status.marker
        local color = status.color or { 225, 105, 105 }
        local x = (index - (#markers + 1) / 2) * 38
        local iconRoot = cc.Node:create()
        iconRoot:setPosition(x, 0)
        root:addChild(iconRoot)
        local generated=GeneratedArt.fittedSprite(StatusPresentation.artIdFor(status),34,34)
        if generated then
            iconRoot:addChild(generated)
        elseif marker.asset then
            local sprite = ui.safeSprite(marker.asset)
            sprite:setScale(34 / math.max(1, sprite:getContentSize().height))
            iconRoot:addChild(sprite)
        elseif marker.shape == "coin" then
            local disc = cc.DrawNode:create()
            disc:drawDot(cc.p(0, 0), 16,
                cc.c4f(color[1] / 255, color[2] / 255, color[3] / 255, 0.94))
            iconRoot:addChild(disc)
        else
            local wide = marker.shape == "page" or marker.shape == "square"
            local plate = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238),
                wide and 32 or 25, wide and 25 or 25)
            plate:setPosition(wide and -16 or -12.5, -12.5)
            if marker.shape == "diamond" then plate:setRotation(45) end
            iconRoot:addChild(plate)
        end
        if generated then
            local plate=cc.LayerColor:create(cc.c4b(18,22,30,225),30,12)
            plate:setPosition(-15,-28);iconRoot:addChild(plate)
        end
        ui.titleLabel(iconRoot, marker.glyph, 0, generated and -22 or 0, 9,
            generated and cc.c3b(255,255,255) or cc.c3b(20,18,22))
        iconRoot:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.EaseSineInOut:create(cc.MoveBy:create(0.65, cc.p(0, 5))),
            cc.EaseSineInOut:create(cc.MoveBy:create(0.65, cc.p(0, -5))))))
    end
    card.markNode = root
end

function M.updateBadges(card, unit)
    card.statusRoot:removeAllChildren()
    local summary = StatusPresentation.summarize(Effects.activeList(unit), 4)
    local effects = summary.visible
    local count = #effects
    local negativeCount, positiveCount = summary.negativeCount, summary.positiveCount
    local stunned, silenced = summary.stunned, summary.silenced
    for index = 1, count do
        local effect = effects[index]
        local negative = effect.polarity == "negative"
        local x = (index - (count + 1) / 2) * 30
        -- Lua 5.1 nao tem goto: o caminho do sprite e o do chip ficam num
        -- if/else, e o sprite so vence se o asset existir de fato.
        local arquivo = StatusPresentation.iconFor(effect)
        local sprite = GeneratedArt.fittedSprite(StatusPresentation.artIdFor(effect),22,22)
        local generated=sprite~=nil
        sprite = sprite or (arquivo and ui.assetUsable(arquivo) and ui.safeSprite(arquivo) or nil)
        if sprite then
            if not generated then sprite:setScale(22 / math.max(1, sprite:getContentSize().height)) end
            sprite:setPosition(x, 0)
            card.statusRoot:addChild(sprite)
            local numero = StatusPresentation.chipValue(effect)
            if numero then
                if generated then
                    local width=math.max(12,#tostring(numero)*5+4)
                    local plate=cc.LayerColor:create(cc.c4b(18,22,30,235),width,12)
                    plate:setPosition(x+10-width/2,-14);card.statusRoot:addChild(plate)
                end
                ui.titleLabel(card.statusRoot, tostring(numero), x + 10, -8, 8,
                    cc.c3b(250, 250, 250))
            end
        else
            local color = effect.color or (negative and { 225, 105, 105 } or { 115, 210, 150 })
            local chip = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238), 28, 18)
            chip:setPosition(x - 14, -9)
            card.statusRoot:addChild(chip)
            local numero = StatusPresentation.chipValue(effect)
            local text = (effect.icon or effect.short or "FX")
                .. (numero and tostring(numero) or "")
            ui.titleLabel(card.statusRoot, text, x, 0, 8, cc.c3b(18, 18, 18))
        end
    end

    if summary.hiddenCount > 0 then
        ui.label(card.statusRoot, "+" .. summary.hiddenCount, 70, 0, 11,
            cc.c3b(255, 232, 170))
    end

    if negativeCount > 0 then
        card.hudFrame:setColor(cc.c3b(210, 76, 82))
    elseif positiveCount > 0 then
        card.hudFrame:setColor(cc.c3b(80, 184, 125))
    else
        card.hudFrame:setColor(card.hudBaseColor)
    end

    card.controlRoot:removeAllChildren()
    card.controlRoot:setVisible(stunned or silenced or false)
    if stunned or silenced then
        local meta = Effects.KEYWORDS[stunned and "stun" or "silence"]
        local color = meta.color
        local plate = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238), 82, 22)
        plate:setPosition(-41, -11)
        card.controlRoot:addChild(plate)
        ui.titleLabel(card.controlRoot, stunned and "!!! ATORDOADO" or "X SILENCIO",
            0, 0, 9, cc.c3b(18, 18, 24))
    end
    if unit.boss then
        ui.label(card.statusRoot, "BOSS F" .. tostring(unit.bossPhase), 0, 17, 9,
            cc.c3b(255, 190, 80))
    end
end

return M
