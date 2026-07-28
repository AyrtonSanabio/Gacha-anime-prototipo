
local GuildScene = class("GuildScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Tela de clã/guilda, acessível pelo ícone Clan da coluna lateral do HUD.
-- Banner + lista de membros genérica, sem dados reais de backend (mockado).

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

function GuildScene:onCreate()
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
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 150), W, H)
    dim:setPosition(display.left, display.bottom)
    self:addChild(dim)

    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(cx, display.top)
    local tbSize = topBar:getContentSize()
    topBar:setScaleX(W / tbSize.width)
    topBar:setScaleY(90 / tbSize.height)
    self:addChild(topBar)
    label(self, "CLAN", cx, display.top - 28, 28, ui.HIFI_YELLOW)

    icon(self, "icon_guild.png", cx - 310, display.top - 100, 1.1)
    label(self, "Genesis Guild", cx - 195, display.top - 90, 20, cc.c3b(255, 230, 160))
    label(self, "Members: 4/30   Power: 12.4M", cx - 195, display.top - 116, 13, cc.c3b(190, 190, 200))

    local members = {
        { name = "SAM_S331 (você)", role = "Leader",  power = "3442K" },
        { name = "Ryan",            role = "Officer", power = "2810K" },
        { name = "Ana",             role = "Member",  power = "1920K" },
        { name = "Bruno",           role = "Member",  power = "980K" },
    }
    local rowH = 62
    local topY = display.top - 190
    local outerH = (#members - 1) * rowH + 74
    ui.creamPanel(self, cx - 372, topY - (#members - 1) * rowH - 37, 744, outerH)
    for i, m in ipairs(members) do
        local y = topY - (i - 1) * rowH
        local row = cc.LayerColor:create(cc.c4b(30, 35, 50, 190), 720, 50)
        row:setPosition(cx - 360, y - 25)
        self:addChild(row)
        label(self, m.name, cx - 340, y, 15)
        label(self, m.role, cx + 60, y, 13, cc.c3b(200, 180, 120))
        label(self, m.power, cx + 260, y, 13, cc.c3b(180, 200, 255))
    end

    ----------------------------------------------------------------
    -- funções avançadas de guilda (union_config.txt: masmorra, casa de
    -- energia/idle, envelope vermelho, guerra de guildas) - agora com efeito
    -- real via Guild.lua, em vez de só descrever o número no toast
    ----------------------------------------------------------------
    local Guild = require("app.logic.Guild")
    local Progression = require("app.logic.Progression")
    if Guild.ensureDay(shared.guild) then shared.save() end

    local advanced = {
        { cap = "Dungeon",
            action = function()
                local ok, reward = Guild.attemptDungeon(shared.guild)
                if ok then
                    shared.playerCurrency.coin = shared.playerCurrency.coin + reward
                    shared.save()
                    audio.playSound("sounds/sfx_coin.mp3")
                    toast(self, "Masmorra: vitória! +" .. reward .. " moeda (" ..
                        (Guild.DUNGEON_FREE_ATTEMPTS_PER_DAY - shared.guild.dungeonAttemptsUsed) .. " restantes hoje)")
                else
                    toast(self, "Masmorra: " .. reward .. " (3/dia)")
                end
            end },
        { cap = "Energy House",
            action = function()
                local income, changed = Guild.collectEnergyIncome(shared.guild)
                if income > 0 then
                    shared.playerCurrency.coin = shared.playerCurrency.coin + income
                    shared.save()
                    audio.playSound("sounds/sfx_coin.mp3")
                    toast(self, "Casa de Energia: +" .. income .. " moeda (" .. shared.guild.energySlotsUnlocked .. " slots)")
                else
                    if changed then shared.save() end
                    toast(self, "Casa de Energia: sem renda ainda (aguarde " .. Guild.ENERGY_TICK_SECONDS .. "s)")
                end
            end },
        { cap = "Unlock Slot",
            action = function()
                local ok, cost = Guild.unlockEnergySlot(shared.guild, shared.playerCurrency)
                if ok then
                    shared.save()
                    audio.playSound("sounds/sfx_coin.mp3")
                    toast(self, "Slot desbloqueado! (" .. shared.guild.energySlotsUnlocked .. "/8, -" .. cost .. " diam.)")
                elseif type(cost) == "string" then
                    toast(self, "Casa de Energia já no máximo (8 slots)")
                else
                    toast(self, "Precisa de " .. cost .. " diamantes pra desbloquear")
                end
            end },
        { cap = "Red Envelope",
            action = function()
                local ok, result = Guild.claimRedEnvelope(shared.guild)
                if ok then
                    shared.playerCurrency.diamond = shared.playerCurrency.diamond + result
                    shared.save()
                    audio.playSound("sounds/sfx_coin.mp3")
                    toast(self, "Envelope Vermelho: +" .. result .. " diamantes!")
                else
                    toast(self, "Envelope Vermelho: " .. result .. " (1/dia)")
                end
            end },
        { cap = "Guild War",
            action = function()
                local playerPower = Progression.teamPower(shared, shared.formation.selectedIds)
                local rivalPower = math.floor(playerPower * (0.8 + math.random() * 0.4))
                local ok, won, points, remaining = Guild.attemptWar(shared.guild, playerPower, rivalPower)
                if not ok then
                    toast(self, "Guerra: " .. won .. " (limite de " .. Guild.WAR_MAX_ROUNDS .. "/dia)")
                    return
                end
                shared.save()
                toast(self, "Guerra: " .. (won and "VITÓRIA" or "derrota") .. " (poder " .. playerPower ..
                    " vs " .. rivalPower .. ") +" .. points .. "pts, total " .. shared.guild.warPoints ..
                    " (" .. remaining .. " rodadas restantes)")
            end },
        { cap = "Faction War",
            action = function() self:getApp():enterScene("FactionWarScene") end },
    }
    local advY = display.bottom + 90
    local advSpacing = 150
    local advStartX = cx - advSpacing * (#advanced - 1) / 2
    for i, a in ipairs(advanced) do
        local x = advStartX + (i - 1) * advSpacing
        local card = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            :onClicked(function() playClick(); a.action() end)
        card:setScale(0.72)
        cc.Menu:create(card):move(x, advY):addTo(self)
        label(self, a.cap, x, advY, 11)
    end

    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return GuildScene
