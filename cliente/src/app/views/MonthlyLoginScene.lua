
local MonthlyLoginScene = class("MonthlyLoginScene", cc.load("mvc").ViewBase)

-- VISÃO DO 1º MÊS (espec §10): mostra as 4 semanas do primeiro mês, cada uma
-- com seu tier de prêmio (Verde/Azul/Azul/Roxo), destacando a semana atual e a
-- 4ª semana (melhor recompensa). Só apresentação -- o resgate real fica na
-- WeeklyLoginScene (calendário de 7 dias da semana atual). Plano vem de
-- app/logic/MonthlyLogin.lua.

local ui = require("app.ui")
local Layout = require("app.layout")

function MonthlyLoginScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local MonthlyLogin = require("app.logic.MonthlyLogin")

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_daily.png")
    ui.dim(self, 170)
    ui.topBar(self, 90, "Missões do 1º Mês")

    local active = MonthlyLogin.firstMonthActive(shared)
    ui.label(self, active and "4 semanas · 7 dias cada · prêmio maior a cada semana"
        or "Seu 1º mês terminou -- agora o login semanal dá fragmentos",
        cx, display.top - 58, 14, cc.c3b(210, 220, 235))

    local plan = MonthlyLogin.plan(shared)
    local cardW, cardH = W * 0.205, H * 0.52
    local gap = W * 0.02
    local totalW = 4 * cardW + 3 * gap
    local startX = cx - totalW / 2 + cardW / 2
    local cardY = cy - H * 0.02

    for i, wk in ipairs(plan) do
        local x = startX + (i - 1) * (cardW + gap)
        local baseColor = wk.current and cc.c4b(60, 48, 20, 240)
            or (wk.cleared and cc.c4b(30, 52, 34, 235) or cc.c4b(24, 28, 44, 225))
        local bg = cc.LayerColor:create(baseColor, cardW, cardH)
        bg:setPosition(x - cardW / 2, cardY - cardH / 2)
        self:addChild(bg)

        -- moldura da cor do tier (mais grossa/dourada na semana 4)
        local rc = ui.RARITY_COLOR[wk.rarityName] or cc.c3b(200, 200, 200)
        local edge = cc.DrawNode:create()
        local col = wk.isBest and cc.c4f(1.0, 0.82, 0.25, 1) or cc.c4f(rc.r / 255, rc.g / 255, rc.b / 255, 1)
        edge:drawRect(cc.p(x - cardW / 2, cardY - cardH / 2), cc.p(x + cardW / 2, cardY + cardH / 2), col)
        self:addChild(edge)

        ui.label(self, "Semana " .. wk.week, x, cardY + cardH / 2 - 18, 16,
            wk.isBest and cc.c3b(255, 215, 90) or cc.c3b(235, 238, 245))

        -- retrato do representante do tier
        local pic = ui.safeSprite(wk.character and wk.character.portrait or "roster_silhouette.png")
        local ph = cardH * 0.42
        Layout.fitSprite(pic, cardW * 0.78, ph)
        pic:setPosition(x, cardY + cardH * 0.08)
        self:addChild(pic)

        ui.label(self, wk.rarityName, x, cardY - cardH * 0.16, 15, rc)
        ui.label(self, wk.full and "Personagem COMPLETO" or "Fragmentos",
            x, cardY - cardH * 0.22, 11, cc.c3b(210, 215, 230))
        ui.label(self, "no dia 7", x, cardY - cardH * 0.27, 11, cc.c3b(170, 175, 195))

        if wk.isBest then
            local tag = cc.LayerColor:create(cc.c4b(180, 130, 20, 245), cardW * 0.8, 24)
            tag:setPosition(x - cardW * 0.4, cardY - cardH / 2 + 8)
            self:addChild(tag)
            ui.label(self, "★ MELHOR RECOMPENSA", x, cardY - cardH / 2 + 20, 11, cc.c3b(255, 240, 180))
        elseif wk.current then
            ui.label(self, "◀ VOCÊ ESTÁ AQUI", x, cardY - cardH / 2 + 14, 11, cc.c3b(255, 230, 150))
        elseif wk.cleared then
            ui.label(self, "concluída", x, cardY - cardH / 2 + 14, 11, cc.c3b(150, 220, 150))
        end
    end

    -- prévia das recompensas diárias (dias 1-6 do ciclo semanal)
    ui.label(self, "Cada semana: recompensa por dia (dias 1-6) + prêmio no dia 7",
        cx, display.bottom + H * 0.14, 12, cc.c3b(180, 190, 210))

    -- botão pra abrir o calendário de 7 dias da semana atual
    local btn = cc.MenuItemImage:create("hud/recruit_btn_x1.png", "hud/recruit_btn_x1.png")
        :onClicked(function() ui.playClick(); self:getApp():enterScene("WeeklyLoginScene") end)
    btn:setScale(1.0)
    cc.Menu:create(btn):move(cx, display.bottom + H * 0.06):addTo(self)
    ui.label(self, "ABRIR SEMANA ATUAL", cx, display.bottom + H * 0.06, 14):setLocalZOrder(3)

    ui.backButton(self, function() self:getApp():enterScene("EventsScene") end)
end

return MonthlyLoginScene
