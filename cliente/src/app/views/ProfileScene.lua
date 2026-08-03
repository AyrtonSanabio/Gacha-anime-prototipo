local StateService = require("app.services.StateService")

local ProfileScene = class("ProfileScene", cc.load("mvc").ViewBase)

-- PROFILE / painel "Info" (ref. foto Nami 3D + pergaminho, espec §2):
-- trocar foto de perfil (retratos dos personagens possuídos), alterar o nome
-- (teclado na tela, até 16 chars), ver o ID da conta, abrir CONFIGURAÇÕES
-- (a engrenagem saiu do hub -- decisão do usuário), resgatar código
-- (app/redeem_codes.lua, editável) e trocar de conta (3 slots de save;
-- a troca vale no próximo boot).

local ui = require("app.ui")
local Layout = require("app.layout")

-- ------------------------------------------------------------------
-- teclado na tela (overlay): title, texto inicial, maxLen, onDone(text|nil)
-- -- implementado na mão pra funcionar igual no simulador e no harness
-- (nada de input nativo/IME)
-- ------------------------------------------------------------------
local function textInputOverlay(scene, title, initial, maxLen, onDone)
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    local root = cc.Node:create()
    scene:addChild(root, ui.LAYER.PAINEL)

    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 210), W, H)
    dim:setPosition(display.left, display.bottom)
    root:addChild(dim)
    -- trava cliques por baixo
    local blocker = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    blocker:setOpacity(0)
    blocker:setScaleX(W / 130)
    blocker:setScaleY(H / 110)
    cc.Menu:create(blocker):move(cx, cy):addTo(root)

    ui.label(root, title, cx, cy + 150, 20, ui.HIFI_YELLOW)
    local text = initial or ""
    local textBg = cc.LayerColor:create(cc.c4b(20, 24, 36, 240), 360, 40)
    textBg:setPosition(cx - 180, cy + 100)
    root:addChild(textBg)
    local textLabel = ui.label(root, text .. "_", cx, cy + 120, 20)

    local function setText(t)
        text = t
        textLabel:setString(text .. "_")
    end

    local rows = { "ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "0123456789_-." }
    for r, rowStr in ipairs(rows) do
        local n = #rowStr
        local step = 34
        local startX = cx - step * (n - 1) / 2
        local y = cy + 55 - (r - 1) * 44
        for i = 1, n do
            local ch = rowStr:sub(i, i)
            local x = startX + (i - 1) * step
            local keyBg = cc.LayerColor:create(cc.c4b(45, 52, 70, 230), 30, 36)
            keyBg:setPosition(x - 15, y - 18)
            root:addChild(keyBg)
            ui.label(root, ch, x, y, 17)
            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(30 / 130)
            hit:setScaleY(36 / 110)
            hit:onClicked(function()
                if #text < maxLen then
                    audio.playSound("sounds/sfx_select.mp3")
                    setText(text .. ch)
                end
            end)
            cc.Menu:create(hit):move(x, y):addTo(root, 2)
        end
    end

    local actions = {
        { cap = "APAGAR",   color = cc.c3b(255, 180, 120), fn = function() setText(text:sub(1, -2)) end },
        { cap = "LIMPAR",   color = cc.c3b(220, 150, 150), fn = function() setText("") end },
        { cap = "CANCELAR", color = cc.c3b(180, 185, 200), fn = function() root:removeFromParent(); onDone(nil) end },
        { cap = "OK",       color = cc.c3b(140, 230, 140), fn = function() root:removeFromParent(); onDone(text) end },
    }
    for i, a in ipairs(actions) do
        local x = cx - 210 + (i - 1) * 140
        local y = cy - 105
        local bg = cc.LayerColor:create(cc.c4b(50, 44, 30, 235), 120, 38)
        bg:setPosition(x - 60, y - 19)
        root:addChild(bg)
        ui.label(root, a.cap, x, y, 15, a.color)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(120 / 130)
        hit:setScaleY(38 / 110)
        hit:onClicked(function() ui.playClick(); a.fn() end)
        cc.Menu:create(hit):move(x, y):addTo(root, 2)
    end
end

function ProfileScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Events = require("app.logic.Events")
    local Persistence = require("app.persistence")
    local Music = require("app.music")
    local Progression = require("app.logic.Progression")
    local CharacterData = require("app.logic.CharacterData")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, Music.currentBackground())
    ui.dim(self, 188)

    local function avatarChar()
        local function ownedCharacter(id)
            if not id then return nil end
            for _, ownedId in ipairs(shared.ownedCharacters or {}) do
                if ownedId == id then return CharacterRegistry.identity(id) end
            end
        end
        return ownedCharacter(shared.profile.avatarId)
            or ownedCharacter(shared.formation.selectedIds[1])
            or ownedCharacter(shared.ownedCharacters[1])
    end

    ----------------------------------------------------------------
    -- painel pergaminho central-direito (o personagem-avatar fica à esquerda,
    -- como o boneco da referência)
    ----------------------------------------------------------------
    local panelX = display.left + W * 0.31
    local panelW = W * 0.64
    local panelTop = display.top - H * 0.12
    local panelH = H * 0.76
    local panelBottom = panelTop - panelH

    local shadow = cc.LayerColor:create(cc.c4b(0, 0, 0, 210), panelW + 10, panelH + 10)
    shadow:setPosition(panelX - 5, panelBottom - 5)
    self:addChild(shadow, 1)
    ui.creamPanel(self, panelX, panelBottom, panelW, panelH, 2)
    ui.blackBorder(self, panelX, panelBottom, panelW, panelH, 3)

    -- placa do título "Info"
    local titleH = 48
    local titleBg = cc.LayerColor:create(cc.c4b(16, 17, 20, 255), panelW - 8, titleH)
    titleBg:setPosition(panelX + 4, panelTop - titleH - 4)
    self:addChild(titleBg, 3)
    local titleAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 255), 7, titleH)
    titleAccent:setPosition(panelX + 4, panelTop - titleH - 4)
    self:addChild(titleAccent, 4)
    ui.label(self, "PERFIL DO CAPITAO", panelX + 24, panelTop - 28, 20,
        ui.HIFI_WHITE, "left"):setLocalZOrder(5)
    ui.label(self, "IDENTIDADE  /  CONTA  /  SISTEMA", panelX + panelW - 22,
        panelTop - 28, 10, cc.c3b(186, 188, 192), "right"):setLocalZOrder(5)

    ----------------------------------------------------------------
    -- avatar em corpo inteiro à esquerda (o "boneco" da referência)
    ----------------------------------------------------------------
    local figNode
    local function renderFigure()
        if figNode then figNode:removeFromParent(); figNode = nil end
        local c = avatarChar()
        if c then
            figNode = ui.plantFigure(self, c.fullbody or c.portrait, display.left + W * 0.16,
                display.bottom + H * 0.12, H * 0.62, { maxWidth = W * 0.28 })
            ui.breathe(figNode, figNode:getScale())
        end
    end
    renderFigure()

    local stage = cc.DrawNode:create()
    stage:drawSolidRect(cc.p(display.left + W * 0.055, display.bottom + H * 0.105),
        cc.p(display.left + W * 0.265, display.bottom + H * 0.118), cc.c4f(0, 0, 0, 0.78))
    stage:drawSegment(cc.p(display.left + W * 0.055, display.bottom + H * 0.118),
        cc.p(display.left + W * 0.265, display.bottom + H * 0.118), 1.5,
        cc.c4f(0.96, 0.76, 0.08, 0.9))
    self:addChild(stage, 1)

    ----------------------------------------------------------------
    -- foto de perfil (retrato) + botão Trocar
    ----------------------------------------------------------------
    local photoX = panelX + W * 0.095
    local photoY = panelTop - H * 0.205
    local photoFrame = cc.LayerColor:create(cc.c4b(20, 21, 24, 255), 118, 118)
    photoFrame:setPosition(photoX - 59, photoY - 59)
    self:addChild(photoFrame, 4)
    ui.blackBorder(self, photoX - 59, photoY - 59, 118, 118, 3)
    local photoAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 255), 118, 5)
    photoAccent:setPosition(photoX - 59, photoY + 54)
    self:addChild(photoAccent, 5)
    local photo
    local function renderPhoto()
        if photo then photo:removeFromParent() end
        local c = avatarChar()
        photo = ui.safeSprite(c and c.portrait or "placeholder_avatar.png")
        photo:setPosition(photoX, photoY)
        Layout.fitSprite(photo, 96, 96)
        photo:addTo(self, 5)
    end
    renderPhoto()

    local dark = cc.c3b(80, 55, 25)
    ui.label(self, "ALTERAR RETRATO", photoX, photoY - 75, 11, dark):setLocalZOrder(5)
    local changeBtn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    changeBtn:setOpacity(0)
    changeBtn:setScaleX(0.9)
    changeBtn:setScaleY(0.35)
    changeBtn:onClicked(function()
        ui.playClick()
        -- ESCOLHER FOTO: grade com os retratos dos personagens POSSUÍDOS
        local root = cc.Node:create()
        self:addChild(root, ui.LAYER.PAINEL)
        local dim2 = cc.LayerColor:create(cc.c4b(0, 0, 0, 215), W, H)
        dim2:setPosition(display.left, display.bottom)
        root:addChild(dim2)
        ui.label(root, "Escolha sua foto de perfil (personagens que você tem)", cx, display.top - 60, 17, ui.HIFI_YELLOW)
        local owned = {}
        for _, id in ipairs(shared.ownedCharacters) do
            local c = CharacterRegistry.identity(id)
            if c then owned[#owned + 1] = c end
        end
        local cols, perPage = 8, 24
        local currentPage = 1
        local totalPages = math.max(1, math.ceil(#owned / perPage))
        local grid = cc.Node:create()
        root:addChild(grid, 1)
        local pageLabel = ui.label(root, "", cx, display.bottom + 38, 13, cc.c3b(235, 235, 235))

        local function renderPage()
            grid:removeAllChildren()
            pageLabel:setString("Pagina " .. currentPage .. "/" .. totalPages)
            local first = (currentPage - 1) * perPage + 1
            for i = first, math.min(first + perPage - 1, #owned) do
                local c = owned[i]
                local localIndex = i - first
                local col = localIndex % cols
                local row = math.floor(localIndex / cols)
                local x = cx - (cols - 1) * 55 + col * 110
                local y = cy + 70 - row * 120
                local p = ui.safeSprite(c.portrait or "roster_silhouette.png")
                p:setPosition(x, y)
                Layout.fitSprite(p, 92, 92)
                p:addTo(grid)
                ui.label(grid, ui.compactCharacterName(c), x, y - 58, 11, ui.rarityColor(c.rarityName))
                local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                hit:setOpacity(0)
                hit:setScaleX(0.75)
                hit:setScaleY(0.95)
                hit:onClicked(function()
                    ui.playClick()
                    shared.profile.avatarId = c.id
                    StateService.commit(shared)
                    renderPhoto()
                    renderFigure()
                    root:removeFromParent()
                    ui.toast(self, "Foto de perfil trocada!")
                end)
                cc.Menu:create(hit):move(x, y):addTo(grid, 2)
            end
        end

        for _, def in ipairs({ { delta = -1, x = cx - 100 }, { delta = 1, x = cx + 100 } }) do
            local arrow = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
            arrow:setScale(0.36)
            arrow:setRotation(def.delta == 1 and 180 or 0)
            arrow:onClicked(function()
                ui.playClick()
                currentPage = math.max(1, math.min(totalPages, currentPage + def.delta))
                renderPage()
            end)
            cc.Menu:create(arrow):move(def.x, display.bottom + 38):addTo(root, 2)
        end
        renderPage()
        local closeB = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
            :onClicked(function() ui.playClick(); root:removeFromParent() end)
        cc.Menu:create(closeB):move(display.left + 46, display.top - 28):addTo(root, 2)
    end)
    cc.Menu:create(changeBtn):move(photoX, photoY - 75):addTo(self, 6)

    ----------------------------------------------------------------
    -- campos: Nome (editável) + ID da conta (só leitura) + slot atual
    ----------------------------------------------------------------
    local fieldX = panelX + W * 0.205
    local fieldW = panelW - W * 0.235
    local nameY = panelTop - H * 0.175
    ui.label(self, "NOME DO CAPITAO", fieldX, nameY + 21, 10,
        cc.c3b(118, 103, 78), "left"):setLocalZOrder(5)
    local nameBg = cc.LayerColor:create(cc.c4b(238, 232, 216, 245), fieldW, 42)
    nameBg:setPosition(fieldX, nameY - 21)
    self:addChild(nameBg, 3)
    ui.blackBorder(self, fieldX, nameY - 21, fieldW, 42, 2)
    local nameLabel = ui.label(self, shared.profile.name, fieldX + 14, nameY, 18,
        cc.c3b(30, 28, 24), "left")
    nameLabel:setLocalZOrder(5)
    ui.label(self, "EDITAR  >", fieldX + fieldW - 14, nameY, 11,
        cc.c3b(132, 73, 28), "right"):setLocalZOrder(5)
    local nameBtn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    nameBtn:setOpacity(0)
    nameBtn:setScaleX(fieldW / 130)
    nameBtn:setScaleY(0.32)
    nameBtn:onClicked(function()
        ui.playClick()
        textInputOverlay(self, "Digite o novo nome (até 16)", shared.profile.name, 16, function(t)
            if t and #t > 0 then
                shared.profile.name = t
                StateService.commit(shared)
                nameLabel:setString(t)
                ui.toast(self, "Nome alterado pra " .. t)
            end
        end)
    end)
    cc.Menu:create(nameBtn):move(fieldX + fieldW / 2, nameY):addTo(self, 6)

    local infoTop = nameY - H * 0.085
    local rowH = 38
    local infoRows = {
        { "PODER DA EQUIPE", CharacterData.formatPower(
            Progression.teamPower(shared, shared.formation.selectedIds)) },
        { "NIVEL MEDIO", tostring(
            Progression.teamLevel(shared, shared.formation.selectedIds)) },
        { "ID DA CONTA", shared.profile.accountId or "?" },
        { "ARQUIVO DE SAVE", tostring(Persistence.currentSlot()) .. " / " .. Persistence.SLOT_COUNT },
        { "COLECAO", tostring(#(shared.ownedCharacters or {})) .. " PERSONAGENS" },
        { "FORMACAO", tostring(#(shared.formation.selectedIds or {})) .. " / 6" },
    }
    for i, row in ipairs(infoRows) do
        local y = infoTop - (i - 1) * rowH
        local rowBg = cc.LayerColor:create(
            i % 2 == 1 and cc.c4b(28, 29, 32, 238) or cc.c4b(44, 45, 48, 238),
            fieldW, rowH - 2)
        rowBg:setPosition(fieldX, y - rowH / 2)
        self:addChild(rowBg, 3)
        ui.label(self, row[1], fieldX + 13, y, 11,
            cc.c3b(190, 190, 188), "left"):setLocalZOrder(5)
        ui.label(self, row[2], fieldX + fieldW - 13, y, 13,
            ui.HIFI_WHITE, "right"):setLocalZOrder(5)
    end

    ----------------------------------------------------------------
    -- botões: Configurações / Resgatar código / Trocar de conta
    ----------------------------------------------------------------
    local btnDefs = {
        { cap = "Configurações", fn = function() self:getApp():enterScene("SettingsScene") end },
        { cap = "Resgatar código", fn = function()
            textInputOverlay(self, "Digite o código de resgate", "", 16, function(t)
                if not t or #t == 0 then return end
                local codes = require("app.redeem_codes")
                local entry = codes[t:upper()]
                if not entry then
                    ui.toast(self, "Código inválido")
                    return
                end
                shared.profile.redeemed = shared.profile.redeemed or {}
                if shared.profile.redeemed[t:upper()] then
                    ui.toast(self, "Esse código já foi resgatado")
                    return
                end
                if not Events.applyRewards(shared, entry.rewards, true) then
                    ui.toast(self, "Esse codigo possui recompensas invalidas")
                    return
                end
                shared.profile.redeemed[t:upper()] = true
                StateService.commit(shared)
                audio.playSound("sounds/sfx_purchase.mp3")
                ui.toast(self, "Resgatado: " .. entry.label, { w = 480, duration = 2.2 })
            end)
        end },
        { cap = "Trocar de conta", fn = function()
            -- 3 slots; o escolhido vale no próximo boot (não misturar saves)
            local root = cc.Node:create()
            self:addChild(root, ui.LAYER.PAINEL)
            local dim2 = cc.LayerColor:create(cc.c4b(0, 0, 0, 215), W, H)
            dim2:setPosition(display.left, display.bottom)
            root:addChild(dim2)
            ui.label(root, "Trocar de conta (slots de save)", cx, cy + 120, 19, ui.HIFI_YELLOW)
            ui.label(root, "a troca vale ao REINICIAR o jogo", cx, cy + 92, 12, cc.c3b(190, 195, 205))
            local current = Persistence.currentSlot()
            local pending = Persistence.pendingSlot()
            for s = 1, Persistence.SLOT_COUNT do
                local x = cx - 180 + (s - 1) * 180
                local bg = cc.LayerColor:create(
                    s == current and cc.c4b(60, 90, 60, 240) or cc.c4b(45, 52, 70, 240), 150, 90)
                bg:setPosition(x - 75, cy - 55)
                root:addChild(bg)
                ui.label(root, "Conta " .. s, x, cy - 4, 17)
                ui.label(root, s == current and "(em uso)" or (s == pending and "(no próximo boot)" or ""),
                    x, cy - 28, 11, cc.c3b(180, 220, 180))
                local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                hit:setOpacity(0)
                hit:setScaleX(150 / 130)
                hit:setScaleY(90 / 110)
                hit:onClicked(function()
                    ui.playClick()
                    if s == Persistence.currentSlot() then
                        ui.toast(self, "Você já está nessa conta")
                        return
                    end
                    if Persistence.setSlot(s) then
                        root:removeFromParent()
                        ui.toast(self, "Conta " .. s .. " selecionada -- feche e abra o jogo", { w = 460, duration = 2.4 })
                    end
                end)
                cc.Menu:create(hit):move(x, cy - 10):addTo(root, 2)
            end
            local closeB = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
                :onClicked(function() ui.playClick(); root:removeFromParent() end)
            cc.Menu:create(closeB):move(display.left + 46, display.top - 28):addTo(root, 2)
        end },
    }
    local dockY = panelBottom + H * 0.075
    local dockX = panelX + 16
    local dockW = panelW - 32
    local dockBg = cc.LayerColor:create(cc.c4b(22, 23, 26, 255), dockW, 60)
    dockBg:setPosition(dockX, dockY - 30)
    self:addChild(dockBg, 3)
    for i, b in ipairs(btnDefs) do
        local slotW = dockW / #btnDefs
        local x = dockX + slotW * (i - 0.5)
        local y = dockY
        local bg = cc.LayerColor:create(
            i == 1 and cc.c4b(245, 194, 20, 255) or cc.c4b(238, 232, 216, 255),
            slotW - 10, 40)
        bg:setPosition(x - (slotW - 10) / 2, y - 20)
        self:addChild(bg, 4)
        ui.blackBorder(self, x - (slotW - 10) / 2, y - 20, slotW - 10, 40, 2)
        ui.label(self, string.upper(b.cap), x, y, 12, ui.HIFI_BLACK):setLocalZOrder(6)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX((slotW - 10) / 130)
        hit:setScaleY(0.37)
        hit:onClicked(function() ui.playClick(); b.fn() end)
        cc.Menu:create(hit):move(x, y):addTo(self, 7)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return ProfileScene
