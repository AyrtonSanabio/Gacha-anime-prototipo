local Friends = require("app.logic.Friends")
local StateService = require("app.services.StateService")

local FriendsScene = class("FriendsScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size or 18,
        color or cc.c3b(255, 255, 255))
end

local function icon(parent, file, x, y, scale)
    local sprite = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then sprite:setScale(scale) end
    return sprite
end

local function toast(parent, text)
    ui.toast(parent, text, { w = 440, duration = 1.8 })
end

local function smallButton(parent, caption, x, y, callback)
    local item = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() ui.playClick(); callback() end)
    item:setScaleX(0.13)
    item:setScaleY(0.16)
    cc.Menu:create(item):move(x, y):addTo(parent, 4)
    label(parent, caption, x, y, 10):setLocalZOrder(5)
end

function FriendsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("social"), true)
    local shared = require("app.shared_state")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Persistence = require("app.persistence")
    local W, H, cx, cy = display.width, display.height, display.cx, display.cy
    local now = os.time()

    local _, migrated = Friends.ensure(shared, now)
    if migrated then StateService.commit(shared) end

    local bg = display.newSprite("hud/bg_friends_luffy_naruto.png"):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)
    ui.dim(self, 150)
    ui.topBar(self, 90, "AMIGOS")

    local friends = Friends.localFriends(shared, Persistence, CharacterRegistry, now)
    for _, friend in ipairs(friends) do
        local lead = CharacterRegistry.identity(friend.formation and friend.formation[1])
        friend.portrait = lead and lead.portrait
    end

    local rowH = 78
    local outerH = math.max(166, (#friends - 1) * rowH + 88)
    local panelY = cy - outerH / 2 + 20
    local topY = panelY + outerH - 44
    local panelX = cx - 372
    local panel = cc.LayerColor:create(cc.c4b(238, 233, 220, 238), 744, outerH)
    panel:setPosition(panelX, panelY)
    self:addChild(panel)
    ui.blackBorder(self, panelX, panelY, 744, outerH)

    if #friends == 0 then
        label(self, "Nenhuma outra conta local encontrada", cx, cy + 12, 16,
            cc.c3b(40, 42, 48))
        label(self, "Crie outro slot no Perfil para adicionar um amigo.", cx, cy - 18, 12,
            cc.c3b(80, 82, 88))
    end

    for index, friend in ipairs(friends) do
        local y = topY - (index - 1) * rowH
        local row = cc.LayerColor:create(cc.c4b(30, 31, 34, 238), 720, 64)
        row:setPosition(cx - 360, y - 32)
        self:addChild(row)
        icon(self, friend.portrait or "roster_silhouette.png", cx - 320, y, 0.28)
        label(self, friend.name, cx - 260, y + 10, 16)
        label(self, friend.slot and ("Conta local " .. friend.slot) or ("Lv." .. (friend.level or 1)),
            cx - 260, y - 12, 12, cc.c3b(180, 180, 190))
        label(self, friend.online and "Online" or "Offline", cx + 90, y, 12,
            friend.online and cc.c3b(120, 220, 130) or cc.c3b(150, 150, 155))

        smallButton(self, "Lutar", cx + 185, y, function()
            local setup = Friends.battleSetup(friend)
            if not setup or #setup.enemyTeam < 1 then
                toast(self, "Amigo sem formação salva")
                return
            end
            shared.pendingBattle = setup
            self:getApp():enterScene("BattleScene")
        end)

        smallButton(self, "Enviar", cx + 285, y, function()
            local deliver
            if friend.slot then
                deliver = function(targetFriend, sender, sentAt)
                    local target = Persistence.loadSlot(targetFriend.slot)
                    if not target then return false end
                    Friends.receive(target, sender, sentAt)
                    return Persistence.saveSlot(targetFriend.slot, target)
                end
            end
            local ok, reason = Friends.send(shared, friend, os.time(), deliver)
            if not ok then
                toast(self, reason == "friend_limit" and "Presente diário já enviado"
                    or reason == "daily_limit" and "Limite diário de presentes atingido"
                    or "Não foi possível entregar o presente")
                return
            end
            StateService.commit(shared)
            toast(self, "Presente enviado para " .. friend.name)
        end)
    end

    local pending = Friends.pending(shared, now)
    if #pending > 0 then
        local gift = pending[1]
        ui.actionButton(self, "Resgatar " .. gift.reward.label .. " de " .. gift.fromName,
            cx, panelY - 34, 390, 38, function()
                local ok, reward = Friends.claim(shared, gift.id, os.time())
                if not ok then toast(self, "Presente indisponível"); return end
                StateService.commit(shared)
                audio.playSound("sounds/sfx_coin.mp3")
                toast(self, "Resgatado: " .. reward.label)
            end, { size = 11 })
    else
        label(self, "Nenhum presente pendente", cx, panelY - 32, 12,
            cc.c3b(185, 190, 200))
    end

    label(self, "Envios hoje: " .. shared.friends.sentToday .. "/"
        .. Friends.config.dailySendLimit, cx, panelY + outerH + 18, 11,
        cc.c3b(230, 210, 130))
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return FriendsScene
