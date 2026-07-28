
local MailScene = class("MailScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Tela de correio, acessível pelo ícone de envelope no topo-direita do HUD.
-- Estrutura genérica (lista de mensagens + botão de resgate), sem referência
-- .csb específica mapeada ainda - layout inspirado no padrão comum de listas
-- de mensagem do gênero (linha: ícone + assunto + ação).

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

function MailScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    local bg = display.newSprite("hud/bg_mail.png"):addTo(self)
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
    label(self, "MAIL", cx, display.top - 28, 28, ui.HIFI_YELLOW)

    local mails = {
        { subject = "Welcome Gift",        info = "From: System",  reward = 10000 },
        { subject = "Maintenance Reward",  info = "From: System",  reward = 5000 },
        { subject = "Server 1 Anniversary",info = "From: Events",  reward = 20000 },
        { subject = "Friend Request",      info = "From: Player",  reward = nil },
    }
    local rowH = 78
    local outerH = (#mails - 1) * rowH + 88
    -- Container centralizado matematicamente no eixo Y.
    local panelY = display.cy - outerH / 2
    local topY = panelY + outerH - 44
    -- Painel centralizado e translucido: a arte do Luffy continua legivel por
    -- tras, sem perder a borda e a separacao visual da lista.
    local panelX = cx - 372
    local panel = cc.LayerColor:create(cc.c4b(255, 255, 255, 108), 744, outerH)
    panel:setPosition(panelX, panelY)
    self:addChild(panel)
    ui.blackBorder(self, panelX, panelY, 744, outerH)
    for i, m in ipairs(mails) do
        local y = topY - (i - 1) * rowH
        local row = cc.LayerColor:create(cc.c4b(30, 35, 50, 142), 720, 64)
        row:setPosition(cx - 360, y - 32)
        self:addChild(row)
        icon(self, "icon_mail.png", cx - 322, y, 0.42)
        local textX = cx - 286
        local subject = label(self, m.subject, textX, y + 10, 16)
        subject:setAnchorPoint(0, 0.5)
        local info = label(self, m.info, textX, y - 12, 12, cc.c3b(180, 180, 190))
        info:setAnchorPoint(0, 0.5)
        if m.reward then
            local claimLabel = label(self, shared.mail.claimed[i] and "Claimed" or "Claim", cx + 300, y, 12,
                shared.mail.claimed[i] and cc.c3b(140, 140, 150) or cc.c3b(255, 255, 255))
            local claim = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
                :onClicked(function()
                    playClick()
                    if shared.mail.claimed[i] then
                        toast(self, "Já resgatado")
                        return
                    end
                    shared.mail.claimed[i] = true
                    shared.playerCurrency.coin = shared.playerCurrency.coin + m.reward
                    shared.save()
                    audio.playSound("sounds/sfx_notify.mp3")
                    toast(self, "Recompensa resgatada! +" .. m.reward .. " moeda")
                    claimLabel:setString("Claimed")
                    claimLabel:setColor(cc.c3b(140, 140, 150))
                end)
            claim:setScaleX(0.17)
            claim:setScaleY(0.18)
            cc.Menu:create(claim):move(cx + 300, y):addTo(self)
        else
            label(self, "Read", cx + 300, y, 13, cc.c3b(170, 170, 180))
        end
    end

    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return MailScene
