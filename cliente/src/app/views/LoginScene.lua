
local LoginScene = class("LoginScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Layout replica a estrutura confirmada de login/login.csb (Panel_login_BF 1136x640
-- fundo mais largo que a tela pra efeito parallax, Panel_below 640x320 com o bloco de
-- seleção de servidor, Button_play 256x100 como CTA principal com ArmatureNode animado
-- sobreposto, Image_2 468x31 logo no canto sup-esquerdo, Button_gonggao/antiaddiction
-- 140x48 no rodapé) - ver UI_ESTRUTURA_CSB.md secao 3.4.
-- Logo/arte de franquia do jogo-fonte (Digimon) fica de fora por direitos autorais -
-- título e botão de logo social genéricos no lugar.

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size or 18,
        color or cc.c3b(255, 255, 255))
end

-- som real de clique extraído do jogo-fonte (referencia_visual/sons/button/button_02.mp3)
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
    local l = require("app.fonts").createBodyLabel(text, 18, true)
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

function LoginScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("login"), true)
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    -- fundo (mesmo genérico usado no hub, sem arte de franquia)
    local bg = display.newSprite("hud/bg_home.png"):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)

    -- véu escuro por cima, pra dar contraste ao formulário (login.csb usa bg_1/bg_2 escuros)
    local veil = cc.LayerColor:create(cc.c4b(10, 15, 25, 140))
    veil:setContentSize(cc.size(W, H))
    veil:setPosition(display.left, display.bottom)
    self:addChild(veil)

    ui.mangaPanel(self, cx - 250, cy - 220, 500, 360,
        { z = 1, title = "Acesso ao servidor", titleSize = 11,
            shadowAlpha = 150 })

    ----------------------------------------------------------------
    -- "logo" (título do protótipo - genérico, sem marca do jogo-fonte)
    ----------------------------------------------------------------
    ui.titleLabel(self, "GACHA PROTOTYPE", cx, cy + 168, 38, ui.HIFI_YELLOW)
    label(self, "engenharia reversa - Cocos2d-x 3.5 + Lua", cx, cy + 118, 14, cc.c3b(200, 200, 210))

    ----------------------------------------------------------------
    -- bloco de seleção de servidor (login/login.csb: Panel_below, Image_8_0 510x56)
    ----------------------------------------------------------------
    local serverBar = display.newSprite("hud/login_server_bar.png", cx, cy + 10):addTo(self)
    serverBar:setContentSize(cc.size(420, 56))
    label(self, "Server 1 - Genesis", cx - 40, cy + 10, 16)
    label(self, "select", cx + 155, cy + 10, 14, cc.c3b(180, 220, 255))
    local arrow = display.newSprite("hud/login_arrow.png", cx + 195, cy + 10):addTo(self)
    arrow:setScale(0.5)
    -- área de toque invisível sobre a barra (o sprite sozinho não é clicável)
    local serverBarTouch = cc.LayerColor:create(cc.c4b(0, 0, 0, 0), 420, 56)
    serverBarTouch:setPosition(cx - 210, cy + 10 - 28)
    serverBarTouch:onTouch(function(event)
        if event.name == "ended" then
            playClick()
            toast(self, "Selecionar servidor - em construção")
        end
        return true
    end)
    self:addChild(serverBarTouch)
    label(self, "Player: SAM_S331", cx, cy - 34, 14, cc.c3b(190, 190, 200))

    ----------------------------------------------------------------
    -- login social (btn_facebook / btn_google reais)
    ----------------------------------------------------------------
    local fbItem = cc.MenuItemImage:create("hud/login_btn_facebook.png", "hud/login_btn_facebook.png")
        :onClicked(function() playClick(); toast(self, "Login Facebook - em construção") end)
    fbItem:setScale(0.85)
    cc.Menu:create(fbItem):move(cx - 100, cy - 90):addTo(self)

    local ggItem = cc.MenuItemImage:create("hud/login_btn_google.png", "hud/login_btn_google.png")
        :onClicked(function() playClick(); toast(self, "Login Google - em construção") end)
    ggItem:setScale(0.85)
    cc.Menu:create(ggItem):move(cx + 100, cy - 90):addTo(self)

    ----------------------------------------------------------------
    -- CTA principal: botao PLAY grande, entra no hub (MainScene)
    ----------------------------------------------------------------
    local playButton = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function()
            playClick()
            self:getApp():enterScene("MainScene")
        end)
    ui.fitNode(playButton, 300, 72)
    cc.Menu:create(playButton)
        :move(cx, cy - 170)
        :addTo(self)
    label(self, "PLAY", cx, cy - 170, 24, ui.HIFI_BLACK):setLocalZOrder(4)

    ----------------------------------------------------------------
    -- avisos/legal no rodapé (login.csb: Button_gonggao / Button_antiaddction)
    ----------------------------------------------------------------
    local notice1 = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() playClick(); toast(self, "Notices - em construção") end)
    notice1:setScaleX(0.20)
    notice1:setScaleY(0.20)
    cc.Menu:create(notice1):move(display.right - 90, display.bottom + 30):addTo(self)
    label(self, "Notices", display.right - 90, display.bottom + 30, 12)

    local notice2 = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() playClick(); toast(self, "Info - em construção") end)
    notice2:setScaleX(0.20)
    notice2:setScaleY(0.20)
    cc.Menu:create(notice2):move(display.right - 250, display.bottom + 30):addTo(self)
    label(self, "Info", display.right - 250, display.bottom + 30, 12)

end

return LoginScene
