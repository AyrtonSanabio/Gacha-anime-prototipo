local StateService = require("app.services.StateService")

local WeeklyLoginScene = class("WeeklyLoginScene", cc.load("mvc").ViewBase)

-- LOGIN SEMANAL (ref. foto "7-DAY BONUS ... GAARA", espec §7): toda semana um
-- personagem diferente de prêmio no dia 7. No 1º mês da conta o personagem vem
-- COMPLETO (última semana = tier máximo); depois, só 10 fragmentos.
-- Cards Day 1-7 (resgatado = verde, hoje = dourado, futuro = azul), preview da
-- recompensa do dia e botão Coletar. Dia 7 completo dispara o REVEAL.

local ui = require("app.ui")
local Layout = require("app.layout")

local function rewardIconFile(r)
    if r.kind == "coin" then return "op_coin.png"
    elseif r.kind == "diamond" then return "op_diamond.png"
    elseif r.kind == "energy" then return "op_energy.png"
    elseif r.kind == "item" then return r.item .. ".png"
    elseif r.kind == "character" then return r.character.portrait or "roster_silhouette.png" end
    return "op_coin.png"
end

function WeeklyLoginScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local DailyLogin = require("app.logic.DailyLogin")
    local CharacterCollection = require("app.services.CharacterCollectionService")
    DailyLogin.ensureWeek(shared)

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, "bg_signin_crossover.png")
    ui.dim(self, 175)

    local prize = DailyLogin.weekPrize(shared)
    local pc = prize.character

    ----------------------------------------------------------------
    -- ESQUERDA: personagem-prêmio da semana em destaque + título
    ----------------------------------------------------------------
    ui.label(self, "BÔNUS DE 7 DIAS", display.left + W * 0.21, display.top - H * 0.10, 26, cc.c3b(255, 210, 70))
    ui.label(self, prize.full and "Logue 7 dias e ganhe COMPLETO:" or "Prêmio da semana (fragmentos):",
        display.left + W * 0.21, display.top - H * 0.165, 13, cc.c3b(220, 225, 235))
    ui.label(self, ui.compactCharacterName(pc) .. (prize.full and "" or ("  x" .. prize.shards .. " frag.")),
        display.left + W * 0.21, display.top - H * 0.215, 18, ui.rarityColor(pc.rarityName))
    ui.label(self, "Personagem novo toda semana!", display.left + W * 0.21, display.top - H * 0.26, 11, cc.c3b(170, 175, 190))

    -- atalho pra visão do 1º mês (4 semanas) -- espec §10
    local monthBtn = cc.MenuItemLabel:create(
        require("app.fonts").createBodyLabel("Ver mês (4 semanas) »", 14, true))
        :onClicked(function() ui.playClick(); self:getApp():enterScene("MonthlyLoginScene") end)
    monthBtn:setColor(cc.c3b(255, 220, 130))
    cc.Menu:create(monthBtn):move(display.right - W * 0.15, display.top - H * 0.07):addTo(self, 8)

    local glow = display.newSprite("hud/glow_sparkle.png", display.left + W * 0.20, cy - H * 0.05):addTo(self)
    glow:setScale(6)
    glow:setColor(cc.c3b(255, 210, 120))
    glow:setOpacity(90)
    glow:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    glow:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.FadeTo:create(1.2, 140), cc.FadeTo:create(1.2, 70))))

    local fig = ui.plantFigure(self, pc.fullbody or pc.portrait, display.left + W * 0.20,
        display.bottom + H * 0.14, H * 0.52, { maxWidth = W * 0.30 })
    ui.breathe(fig, fig:getScale())

    ----------------------------------------------------------------
    -- DIREITA: grade dos 7 dias (4 + 3), cores por estado
    ----------------------------------------------------------------
    local cardW, cardH = W * 0.115, H * 0.15
    local startX = display.left + W * 0.475
    local stepX = W * 0.135
    local rowY = { cy + H * 0.14, cy - H * 0.06 }

    local previewLabel
    local dayNodes = {}

    local function stateOf(d)
        local nextIdx = DailyLogin.nextDayIndex(shared)
        if shared.dailyLogin.dayIndex >= d then return "claimed" end
        if d == nextIdx and DailyLogin.canClaim(shared) then return "current" end
        return "future"
    end

    local function refresh()
        for d = 1, 7 do
            local st = stateOf(d)
            local n = dayNodes[d]
            if st == "claimed" then
                n.bg:setColor(cc.c3b(255, 255, 255)); n.bg:setOpacity(246)
                n.mark:setString("OK"); n.mark:setColor(ui.HIFI_BLACK)
            elseif st == "current" then
                n.bg:setColor(cc.c3b(255, 255, 255)); n.bg:setOpacity(246)
                n.mark:setString("HOJE!"); n.mark:setColor(ui.HIFI_BLACK)
            else
                n.bg:setColor(cc.c3b(255, 255, 255)); n.bg:setOpacity(246)
                n.mark:setString(""); n.mark:setColor(ui.HIFI_BLACK)
            end
        end
        local nextIdx = DailyLogin.nextDayIndex(shared)
        if DailyLogin.claimedToday(shared) then
            previewLabel:setString("Já resgatou hoje -- volte amanhã")
        elseif nextIdx then
            previewLabel:setString("Dia " .. nextIdx .. ": " .. DailyLogin.rewardFor(shared, nextIdx).label)
        else
            previewLabel:setString("Semana completa! Novo personagem na próxima semana")
        end
    end

    local function doClaim()
        local nextIdx = DailyLogin.nextDayIndex(shared)
        if DailyLogin.claimedToday(shared) then
            ui.toast(self, "Já resgatou hoje -- volte amanhã")
            return
        end
        if not nextIdx then
            ui.toast(self, "Semana completa! O ciclo reinicia na próxima semana")
            return
        end
        local ok, idx, rw = DailyLogin.claim(shared)
        if not ok then return end
        if rw.kind == "character" then
            if rw.full then
                local status = CharacterCollection.grant(shared, rw.character.id)
                StateService.commit(shared)
                refresh()
                -- REVEAL chamativo (mesmo do recruit) -- prêmio máximo da semana
                ui.revealCharacter(self, rw.character, { onClose = function()
                    if status == "dup" then
                        ui.toast(self, "Você já tinha " .. rw.character.name .. ": +" .. CharacterCollection.DUP_SHARDS .. " fragmentos")
                    end
                end })
            else
                shared.characterShards[rw.character.id] = (shared.characterShards[rw.character.id] or 0) + rw.shards
                StateService.commit(shared)
                refresh()
                audio.playSound("sounds/sfx_star_up.mp3")
                ui.toast(self, "+" .. rw.shards .. " fragmentos de " .. rw.character.name)
            end
        else
            Events.applyReward(shared, rw)
            refresh()
            audio.playSound("sounds/sfx_coin.mp3")
            ui.toast(self, "Dia " .. idx .. " resgatado: " .. rw.label)
        end
    end

    for d = 1, 7 do
        local row = d <= 4 and 1 or 2
        local col = (d <= 4) and (d - 1) or (d - 5)
        local x = startX + col * stepX + (row == 2 and stepX / 2 or 0)
        local y = rowY[row]

        local bg = cc.LayerColor:create(cc.c4b(255, 255, 255, 246), cardW, cardH)
        bg:setPosition(x - cardW / 2, y - cardH / 2)
        self:addChild(bg)
        ui.blackBorder(self, x - cardW / 2, y - cardH / 2, cardW, cardH, 2)

        local rw = DailyLogin.rewardFor(shared, d)
        local ic = ui.safeSprite(rewardIconFile(rw))
        ic:setPosition(x, y)
        Layout.fitSprite(ic, cardW * 0.48, cardH * 0.44)
        ic:addTo(self, 3)

        ui.label(self, "Dia " .. d, x, y + cardH / 2 - 11, 12, ui.HIFI_BLACK):setLocalZOrder(4)
        if d == 7 then
            ui.label(self, prize.full and "PERSONAGEM!" or "+" .. prize.shards .. " frag.", x, y - cardH / 2 + 22, 11,
                ui.HIFI_BLACK):setLocalZOrder(4)
        end
        local mark = ui.label(self, "", x, y - cardH / 2 + 10, 11, ui.HIFI_BLACK)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(cardW / 130)
        hit:setScaleY(cardH / 110)
        hit:onClicked(function()
            ui.playClick()
            if stateOf(d) == "current" then
                doClaim()
            elseif stateOf(d) == "claimed" then
                ui.toast(self, "Dia " .. d .. " já resgatado")
            else
                ui.toast(self, "Resgate um dia por vez -- hoje é o dia " .. tostring(DailyLogin.nextDayIndex(shared) or 7))
            end
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)

        dayNodes[d] = { bg = bg, mark = mark }
    end

    -- preview do dia + botão COLETAR (dourado, embaixo à direita)
    previewLabel = ui.label(self, "", display.left + W * 0.67, display.bottom + H * 0.185, 13, cc.c3b(230, 232, 240))
    local collectBtn = cc.MenuItemImage:create("hud/recruit_btn_x1.png", "hud/recruit_btn_x1.png")
    collectBtn:setScale(1.0)
    collectBtn:onClicked(function() ui.playClick(); doClaim() end)
    cc.Menu:create(collectBtn):move(display.left + W * 0.67, display.bottom + H * 0.095):addTo(self, 5)
    ui.label(self, "COLETAR", display.left + W * 0.67, display.bottom + H * 0.095, 15):setLocalZOrder(6)

    refresh()

    ui.backButton(self, function() self:getApp():enterScene("EventsScene") end)
end

return WeeklyLoginScene
