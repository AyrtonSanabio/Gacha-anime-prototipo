
local FriendsScene = class("FriendsScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Tela de amigos, acessível pelo ícone Friends da coluna lateral do HUD.
-- Lista genérica (avatar/silhueta + nome + nível + ação), sem dados reais
-- de backend (mockado).

local function label(parent, text, x, y, size, color)
    local l = cc.Label:createWithSystemFont(text, "Arial", size or 18)
    l:setPosition(x, y)
    l:setColor(color or cc.c3b(255, 255, 255))
    parent:addChild(l)
    return l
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
    local cx, cy = display.cx, display.cy
    -- fecha o toast anterior na hora (sem isso, cliques rápidos empilhavam
    -- vários avisos um em cima do outro)
    if parent._activeToast then
        parent._activeToast.bg:stopAllActions()
        parent._activeToast.label:stopAllActions()
        parent._activeToast.bg:removeFromParent()
        parent._activeToast.label:removeFromParent()
        parent._activeToast = nil
    end
    local bg = cc.LayerColor:create(cc.c4b(20, 20, 30, 210), 360, 60)
    bg:setPosition(cx - 360/2, cy - 60/2)
    parent:addChild(bg, ui.LAYER.ETIQUETA)
    local l = cc.Label:createWithSystemFont(text, "Arial", 18)
    l:setPosition(cx, cy)
    parent:addChild(l, ui.LAYER.ETIQUETA_TEXTO)
    parent._activeToast = { bg = bg, label = l }
    local fadeOut = cc.Sequence:create(
        cc.DelayTime:create(1.3),
        cc.Spawn:create(cc.FadeOut:create(0.4), cc.FadeOut:create(0.4)),
        cc.CallFunc:create(function()
            bg:removeFromParent()
            l:removeFromParent()
            if parent._activeToast and parent._activeToast.bg == bg then
                parent._activeToast = nil
            end
        end)
    )
    bg:runAction(fadeOut:clone())
    l:runAction(fadeOut:clone())
end

function FriendsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("social"), true)
    local shared = require("app.shared_state")
    local CharacterData = require("app.logic.CharacterData")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    local today = os.date("%Y-%m-%d")
    if shared.friends.giftDate ~= today then
        shared.friends.giftDate = today
        shared.friends.giftClaimed = {}
        shared.save()
    end

    local bg = display.newSprite("hud/bg_friends_luffy_naruto.png"):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 150), W, H)
    dim:setPosition(display.left, display.bottom)
    self:addChild(dim)

    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(cx, display.top)
    local tbSize = topBar:getContentSize()
    topBar:setScaleX(W / tbSize.width)
    topBar:setScaleY(90 / tbSize.height)
    topBar:setFlippedY(true)
    topBar:setOpacity(145)
    self:addChild(topBar)
    label(self, "FRIENDS", cx, display.top - 28, 28, ui.HIFI_YELLOW)

    local roster = CharacterData.sampleRoster
    local friends = {
        { name = "Ryan",   lv = 62, online = true,  portrait = roster[1] and roster[1].portrait },
        { name = "Ana",    lv = 47, online = true,  portrait = roster[2] and roster[2].portrait },
        { name = "Bruno",  lv = 88, online = false, portrait = roster[3] and roster[3].portrait },
        { name = "Carla",  lv = 33, online = false, portrait = roster[4] and roster[4].portrait },
    }
    local rowH = 78
    local outerH = (#friends - 1) * rowH + 88
    local panelY = cy - outerH / 2
    local topY = panelY + outerH - 44
    -- Mesmo tratamento translucido do Mail: preserva a leitura da lista sem
    -- esconder a futura arte de amizade ao fundo.
    local panelX = cx - 372
    local panel = cc.LayerColor:create(cc.c4b(255, 255, 255, 108), 744, outerH)
    panel:setPosition(panelX, panelY)
    self:addChild(panel)
    ui.blackBorder(self, panelX, panelY, 744, outerH)
    for i, f in ipairs(friends) do
        local y = topY - (i - 1) * rowH
        local row = cc.LayerColor:create(cc.c4b(30, 35, 50, 142), 720, 64)
        row:setPosition(cx - 360, y - 32)
        self:addChild(row)
        icon(self, f.portrait or "roster_silhouette.png", cx - 320, y, 0.28)
        label(self, f.name, cx - 260, y + 10, 16)
        label(self, "Lv." .. f.lv, cx - 260, y - 12, 12, cc.c3b(180, 180, 190))
        label(self, f.online and "Online" or "Offline", cx + 250, y,
            13, f.online and cc.c3b(120, 220, 130) or cc.c3b(150, 150, 155))
        -- presente diário local: um resgate por amigo e por data do sistema.
        local GIFT_REWARD_COIN = 1000
        local visitLabel = label(self, shared.friends.giftClaimed[i] and "Claimed" or "Gift", cx + 320, y, 11,
            shared.friends.giftClaimed[i] and cc.c3b(140, 140, 150) or cc.c3b(255, 255, 255))
        local visit = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
            :onClicked(function()
                playClick()
                if shared.friends.giftClaimed[i] then
                    toast(self, "Presente de " .. f.name .. " já resgatado nesta sessão")
                    return
                end
                shared.friends.giftClaimed[i] = true
                shared.playerCurrency.coin = shared.playerCurrency.coin + GIFT_REWARD_COIN
                shared.save()
                audio.playSound("sounds/sfx_coin.mp3")
                toast(self, "Presente de " .. f.name .. "! +" .. GIFT_REWARD_COIN .. " moeda")
                visitLabel:setString("Claimed")
                visitLabel:setColor(cc.c3b(140, 140, 150))
            end)
        visit:setScaleX(0.17)
        visit:setScaleY(0.18)
        cc.Menu:create(visit):move(cx + 320, y):addTo(self)
    end

    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return FriendsScene
