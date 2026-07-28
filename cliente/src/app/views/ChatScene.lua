
local ChatScene = class("ChatScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Tela de chat, acessível pelo ícone de balão no topo-direita do HUD.
-- Referência estrutural: cocostudio/Chat/chat_home_window.csb (widget flutuante
-- compacto com ListView de mensagens) - aqui expandido pra tela cheia. Sem
-- backend real - conversa mockada.

local function label(parent, text, x, y, size, color)
    local l = cc.Label:createWithSystemFont(text, "Arial", size or 18)
    l:setPosition(x, y)
    l:setColor(color or cc.c3b(255, 255, 255))
    parent:addChild(l)
    return l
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

-- retorna os nodes criados (bg + label) pra dar pra remover na próxima
-- renderização (necessário já que a lista de mensagens agora muda de verdade)
local function bubble(parent, text, x, y, w, fromMe)
    local h = 40
    local bg = cc.LayerColor:create(
        fromMe and cc.c4b(60, 120, 210, 220) or cc.c4b(45, 50, 65, 220), w, h)
    bg:setPosition(x - w / 2, y - h / 2)
    parent:addChild(bg)
    local l = label(parent, text, x, y, 14)
    return bg, l
end

-- respostas automáticas enlatadas (sem backend/IA real -- só pra dar
-- feedback de "alguém respondeu" depois que o jogador manda uma mensagem)
local AUTO_REPLIES = {
    "kkkkk boa",
    "verdade",
    "kk vamo la entao",
    "certeza, só um momento",
    "top demais",
}

function ChatScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("social"), true)
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    local bg = display.newSprite("hud/bg_home.png"):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 170), W, H)
    dim:setPosition(display.left, display.bottom)
    self:addChild(dim)

    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(cx, display.top)
    local tbSize = topBar:getContentSize()
    topBar:setScaleX(W / tbSize.width)
    topBar:setScaleY(90 / tbSize.height)
    self:addChild(topBar)
    label(self, "CHAT - World", cx, display.top - 28, 26, ui.HIFI_YELLOW)

    ----------------------------------------------------------------
    -- lista de mensagens real (shared.chat.messages) - mostra as últimas 6,
    -- re-renderizada sempre que uma mensagem nova é enviada
    ----------------------------------------------------------------
    local MAX_VISIBLE = 6
    local topY = display.top - 100
    local bubbleNodes = {}

    local function renderMessages()
        for _, node in ipairs(bubbleNodes) do
            node:removeFromParent()
        end
        bubbleNodes = {}
        local all = shared.chat.messages
        local startIdx = math.max(1, #all - MAX_VISIBLE + 1)
        local row = 0
        for i = startIdx, #all do
            local m = all[i]
            local y = topY - row * 60
            local bg, l = bubble(self, m.text, m.me and (cx + 120) or (cx - 120), y, 300, m.me)
            table.insert(bubbleNodes, bg)
            table.insert(bubbleNodes, l)
            row = row + 1
        end
    end
    renderMessages()

    ----------------------------------------------------------------
    -- Campo de texto nativo: clique na area branca, digite e envie.
    ----------------------------------------------------------------
    ui.creamPanel(self, cx - 310, display.bottom + 40 - 23, 620, 46)
    local input = ccui.TextField:create()
    input:setTouchEnabled(true)
    input:setFontName("Arial")
    input:setFontSize(15)
    input:setPlaceHolder("Digite uma mensagem...")
    input:setPlaceHolderColor(cc.c4b(115, 115, 115, 255))
    input:setTextColor(cc.c4b(0, 0, 0, 255))
    input:setMaxLengthEnabled(true)
    input:setMaxLength(80)
    input:setAnchorPoint(0, 0.5)
    input:setPosition(cc.p(cx - 292, display.bottom + 40))
    input:setContentSize(cc.size(555, 40))
    self:addChild(input, 5)

    local sendBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            playClick()
            local message = tostring(input:getString() or "")
                :gsub("^%s+", ""):gsub("%s+$", "")
            if message == "" then
                toast(self, "Digite uma mensagem antes de enviar")
                return
            end
            table.insert(shared.chat.messages, { text = message, me = true })
            input:setString("")
            shared.save()
            renderMessages()
            self:runAction(cc.Sequence:create(
                cc.DelayTime:create(0.6),
                cc.CallFunc:create(function()
                    local reply = AUTO_REPLIES[math.random(#AUTO_REPLIES)]
                    table.insert(shared.chat.messages, { text = reply, me = false })
                    shared.save()
                    audio.playSound("sounds/sfx_notify.mp3")
                    renderMessages()
                end)
            ))
        end)
    sendBtn:setScaleX(0.17)
    sendBtn:setScaleY(0.18)
    cc.Menu:create(sendBtn):move(cx + 340, display.bottom + 40):addTo(self)
    label(self, "Send", cx + 340, display.bottom + 40, 12)

    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return ChatScene
