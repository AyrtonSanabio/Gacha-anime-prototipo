local ModesScene = class("ModesScene", cc.load("mvc").ViewBase)

-- Hub da Arena: personagem guia + opcoes diagonais.

local ui = require("app.ui")

local function rect(parent, x, y, w, h, color, z)
    local n = cc.LayerColor:create(color, w, h)
    n:setPosition(x, y)
    parent:addChild(n, z or 1)
    return n
end

local function outline(parent, x, y, w, h, color, z)
    local d = cc.DrawNode:create()
    d:drawRect(cc.p(x, y), cc.p(x + w, y + h), color)
    parent:addChild(d, z or 2)
    return d
end

local function findByName(roster, token)
    token = string.lower(token)
    for _, c in ipairs(roster) do
        if string.find(string.lower(c.name or ""), token, 1, true) then return c end
    end
end

function ModesScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("arena"), true)

    local CharacterData = require("app.logic.CharacterData")
    local W, H = display.width, display.height

    ui.background(self, "bg_arena_luffy_sofa.png")
    ui.dim(self, 118)
    ui.topBar(self, 76, "Arena")

    local guide = ui.plantFigure(self, "char_luffy_guia_arena.png", display.left + W * 0.16, display.bottom + 22, H * 0.58, { maxWidth = W * 0.28 })
    guide:setLocalZOrder(5)
    ui.breathe(guide, guide:getScale())

    rect(self, display.left + 210, display.bottom + 36, W * 0.54, 78, cc.c4b(248, 242, 225, 245), 6)
    outline(self, display.left + 210, display.bottom + 36, W * 0.54, 78, cc.c4f(0.05, 0.05, 0.06, 1), 7)
    ui.label(self, "Escolha como quer competir hoje.", display.left + 240, display.bottom + 76, 16, cc.c3b(38, 35, 35), "left"):setLocalZOrder(8)
    ui.label(self, "Arena, chefes e desafios ficam juntos aqui.", display.left + 240, display.bottom + 53, 12, cc.c3b(82, 74, 68), "left"):setLocalZOrder(8)

    local modes = {
        { name = "Arena PvP",       scene = "ArenaScene",      desc = "Duelo rapido contra rivais." },
        { name = "World Boss",      scene = "WorldBossScene",  desc = "Bata no chefe e acumule dano." },
        { name = "Torre de Desafio", scene = "TrialTowerScene", desc = "Andares com dificuldade crescente." },
        { name = "Pedra Papel Tesoura", scene = "EventRpsScene", desc = "Evento leve com aposta de sorte." },
        { name = "Voltar",          scene = "MainScene",       desc = "Retornar ao hub principal." },
    }

    local baseX = display.left + W * 0.39
    local baseY = display.top - H * 0.25
    local bw, bh = W * 0.34, 48
    for i, m in ipairs(modes) do
        local x = baseX + (i - 1) * 18
        local y = baseY - (i - 1) * 58
        local node = cc.Node:create()
        node:setPosition(x, y)
        node:setRotation(-7)
        self:addChild(node, 10 + i)
        local btnFrame = ui.safeSprite("ui_button_premium_wide.png")
        local bsz = btnFrame:getContentSize()
        btnFrame:setScaleX(bw / bsz.width)
        btnFrame:setScaleY(bh / bsz.height)
        btnFrame:setPosition(0, 0)
        if i == 1 then btnFrame:setColor(cc.c3b(255, 235, 150)) end
        node:addChild(btnFrame, 1)
        ui.label(node, m.name, -bw / 2 + 26, 5, 18, cc.c3b(20, 20, 20), "left"):setLocalZOrder(3)
        ui.label(node, m.desc, -bw / 2 + 26, -14, 11, cc.c3b(45, 45, 45), "left"):setLocalZOrder(3)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(bw / 130)
        hit:setScaleY(bh / 110)
        hit:onClicked(function()
            ui.playClick()
            self:getApp():enterScene(m.scene)
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 30)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return ModesScene
