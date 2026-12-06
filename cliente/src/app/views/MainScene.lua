local ActionErrors = require("app.ui.ActionErrors")
local StateService = require("app.services.StateService")

local MainScene = class("MainScene", cc.load("mvc").ViewBase)
local Layout = require("app.layout")
local Fonts = require("app.fonts")
local ui = require("app.ui")
local PilotTheme = require("app.ui.PilotTheme")

-- Layout replica a estrutura confirmada de home_button.csb (fileira de nav com
-- Button_wujiang/warehouse/shop_0/zhaomu/friends/yangcheng/legion, Button_chat,
-- Button_mail, Button_sign, Button_dailytasks) medida sobre as capturas reais
-- (referencia_visual/personagens/naruto_skin_home_hub.jpg e capturas_gameplay/hud_main.png).
-- Design resolution: 960x640 FIXED_HEIGHT (config.lua) - display.width varia com o
-- aspect ratio real da janela, height fica fixo em 640.

local function icon(parent, file, x, y, scale)
    local s,spec = PilotTheme.sprite(file)
    s = s or display.newSprite("hud/" .. file)
    s:setPosition(x,y)
    parent:addChild(s)
    if type(scale) == "table" then
        s:setScale(Layout.scaleFor(s, scale.target or 36, scale.mode))
    elseif scale or spec then
        s:setScale((scale or 1)*(spec and PilotTheme.legacyScale(spec) or 1))
    end
    return s
end

-- alignX: "left" ancora a esquerda do texto em x (pra texto colado a um
-- ícone não "vazar" por cima dele); default continua centralizado
local function label(parent, text, x, y, size, color, alignX)
    local resolvedSize = size or 18
    local l = Fonts.createBodyLabel(text, resolvedSize, resolvedSize <= 14)
    if alignX == "left" then
        l:setAnchorPoint(0, 0.5)
    end
    l:setPosition(x, y)
    l:setColor(color or cc.c3b(255, 255, 255))
    parent:addChild(l)
    return l
end

-- Os PNGs compartilham canvas 128x128, mas o desenho visivel ocupa areas
-- diferentes. Normalizar pelo alfa evita tamanhos aparentes inconsistentes.
local NAV_VISIBLE_MAX = {
    ["op_crew.png"] = 114,
    ["op_backpack.png"] = 102,
    ["op_recruit.png"] = 102,
    ["op_shop.png"] = 102,
    ["icon_heroes_generated.png"] = 102,
    ["icon_quest.png"] = 102,
    ["icon_fight_generated.png"] = 102,
    ["icon_arena.png"] = 114,
    ["icon_adventure.png"] = 114,
    ["icon_event.png"] = 102,
    ["icon_banner.png"] = 102,
    ["op_gift.png"] = 126,
    ["op_friends.png"] = 126,
    ["op_ranking.png"] = 127,
    ["btn_jia.png"] = 127,
    ["icon_mail.png"] = 114,
    ["icon_store.png"] = 114,
    ["icon_gift_box.png"] = 126,
}

-- Experimento visual reversivel da HUD. Desative para restaurar as cores
-- originais dos PNGs sem precisar trocar ou reprocessar nenhum asset.
local HUD_NAV_ICON_TINT_ENABLED = true
local HUD_NAV_ICON_COLOR = ui.MANGA_GOLD
local HUD_NAV_ICON_ACTIVE_COLOR = ui.HIFI_YELLOW

-- som real de clique extraído do jogo-fonte (referencia_visual/sons/button/button_02.mp3)
local function playClick()
    audio.playSound("sounds/btn_click.mp3")
end

-- zOrder opcional: usado pelos botões da fileira de eventos diários pra
-- garantir que fiquem sempre por cima do painel
-- de personagens (que tem sprites bem maiores que a área clicável do botão) --
-- sem isso, personagem adicionado depois no código desenhava por cima do botão
-- e roubava o clique dele.
local function navButton(parent, file, x, y, captionText, onClick, scale, zOrder, rotation)
    local item,pilotSpec = PilotTheme.menuItem(file)
    item = item or cc.MenuItemImage:create("hud/" .. file, "hud/" .. file)
    item:onClicked(function()
            playClick()
            if onClick then onClick() end
        end)
    if HUD_NAV_ICON_TINT_ENABLED and not pilotSpec then
        local normalImage = item:getNormalImage()
        local selectedImage = item:getSelectedImage()
        if normalImage then normalImage:setColor(HUD_NAV_ICON_COLOR) end
        if selectedImage then selectedImage:setColor(HUD_NAV_ICON_ACTIVE_COLOR) end
    end
    item:setPosition(0, 0)
    local labelOffset = 44
    local labelSize = 14
    if type(scale) == "table" then
        local sz = item:getContentSize()
        local target = scale.target or math.max(sz.width, sz.height)
        local visibleSize = pilotSpec and math.max(sz.width,sz.height) or NAV_VISIBLE_MAX[file]
        item:setScale(target / (visibleSize or math.max(sz.width, sz.height)))
        labelOffset = scale.labelOffset or (target * 0.5 + 18)
        labelSize = scale.labelSize or labelSize
    elseif scale then
        item:setScale(scale)
    end
    if rotation then item:setRotation(rotation) end
    local baseZ = zOrder or 0
    local hasBackdrop = type(scale) == "table" and scale.backdrop
    if hasBackdrop then
        local radius = scale.backdropRadius or ((scale.target or 36) * 0.64)
        local halo = cc.DrawNode:create()
        halo:drawDot(cc.p(0, 0), radius, cc.c4f(0.025, 0.03, 0.045, 0.78))
        halo:drawCircle(cc.p(0, 0), radius, 0, 40, false, cc.c4f(0.96, 0.96, 0.96, 0.72))
        halo:setPosition(x, y)
        parent:addChild(halo, baseZ)
    end
    local menu = cc.Menu:create(item)
    menu:setPosition(x, y)
    menu:setAnchorPoint(0.5, 0.5)
    parent:addChild(menu, hasBackdrop and (baseZ + 1) or baseZ)
    if captionText and captionText ~= "" then
        local captionColor = HUD_NAV_ICON_TINT_ENABLED and HUD_NAV_ICON_COLOR or nil
        local caption = label(parent, captionText, x, y - labelOffset, labelSize, captionColor)
        caption:setLocalZOrder(hasBackdrop and (baseZ + 2) or baseZ)
        if (HUD_NAV_ICON_TINT_ENABLED or hasBackdrop) and caption.enableOutline then
            caption:enableOutline(cc.c4b(5, 7, 12, 235), 2)
        end
    end
    return item
end

-- feedback visual simples pra botões sem tela própria ainda: mostra um aviso
-- no centro da tela por 1.5s e some (fade). Nenhum botão do HUD fica "morto".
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

-- cor do nome por raridade (Branco/Verde/Azul/Roxo -- codigos reais do jogo
-- original documentados em CharacterData.lua)
local RARITY_COLOR = {
    Branco = cc.c3b(200, 200, 200),
    Verde  = cc.c3b(120, 220, 120),
    Azul   = cc.c3b(120, 180, 255),
    Roxo   = cc.c3b(210, 150, 255),
}

function MainScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    local Music = require("app.music")
    local shared = require("app.shared_state")
    local CharacterData = require("app.logic.CharacterData")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Progression = require("app.logic.Progression")
    local okDownloadBanners, downloadBanners = pcall(require, "app.logic.download_banners")
    if not okDownloadBanners then downloadBanners = {} end
    if not shared.settings.musicMuted then
        audio.playMusic(Music.currentHubTrack(), true)
    end
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    -- poder dinâmico real: soma do CR de cada herói da equipe (mesma fórmula
    -- do jogo-fonte, loader/formula.lua:getShipFight). O bônus de equipamento
    -- já vem incluído em Progression.teamPower (fonte única de poder).
    local function computeAccountPower()
        return Progression.teamPower(shared, shared.formation.selectedIds)
    end

    -- fundo genérico (cidade sci-fi, sem personagens/marcas de franquia) --
    -- escolhido em Settings (shared.settings.backgroundIndex)
    local bg = display.newSprite("hud/" .. PilotTheme.background(Music.currentBackground())):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)

    -- sombra da barra superior, esticada na largura toda. O PNG é transparente
    -- no TOPO e preto OPACO na BASE (alpha 1 -> 255); ancorado no topo da tela
    -- sem flip, isso rendia topo transparente + PRETO SÓLIDO com corte seco a
    -- 150px (a "faixa preta" dos prints do usuário). FlippedY inverte: preto
    -- no topo desvanecendo pra baixo até sumir, sem borda dura -- e a opacidade
    -- reduzida deixa o céu aparecer por baixo.
    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(cx, display.top)
    local tbSize = topBar:getContentSize()
    topBar:setScaleX(W / tbSize.width)
    topBar:setScaleY(104 / tbSize.height)
    topBar:setFlippedY(true)
    topBar:setOpacity(220)
    self:addChild(topBar)

    ----------------------------------------------------------------
    -- bloco de perfil (topo-esquerda): avatar + nome + poder + timer
    ----------------------------------------------------------------
    local avatarX, avatarY = display.left + 44, display.top - 42
    -- foto de perfil real (retrato escolhido no Profile; placeholder se nenhum)
    local avatarChar = shared.profile and shared.profile.avatarId
        and CharacterRegistry.identity(shared.profile.avatarId) or nil
    if avatarChar and avatarChar.portrait then
        local av = ui.safeSprite(avatarChar.portrait)
        av:setPosition(avatarX, avatarY)
        require("app.layout").fitSprite(av, 66, 66, "cover")
        av:addTo(self)
    else
        icon(self, "placeholder_avatar.png", avatarX, avatarY, 0.7)
    end
    local textX = avatarX + 48 -- ~34px de meia-largura do avatar + folga de ~14px

    -- botão "Profile" -> ProfileScene (foto/nome/ID/settings/código/conta)
    navButton(self, "icon_profile.png", avatarX, avatarY - 66, "", function() self:getApp():enterScene("ProfileScene") end, { target = 28 })
    -- o avatar também abre o Profile (como no jogo de referência)
    local avatarHit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    avatarHit:setOpacity(0)
    avatarHit:setScaleX(0.6)
    avatarHit:setScaleY(0.65)
    avatarHit:onClicked(function() playClick(); self:getApp():enterScene("ProfileScene") end)
    cc.Menu:create(avatarHit):move(avatarX, avatarY):addTo(self, 50)

    -- placa real (bar/bar_wujiangxinxi_1.png, "painel de info" do jogo-fonte)
    -- atrás do bloco nome/poder/horário -- antes esse bloco ficava sem nenhum
    -- fundo, "boiando" direto sobre o cenário
    local profilePlate = display.newSprite("hud/bar_profile_plate.png", textX + 78, display.top - 38):addTo(self)
    local plateSize = profilePlate:getContentSize()
    profilePlate:setScaleX(190 / plateSize.width)
    profilePlate:setScaleY(64 / plateSize.height)

    local formationCount = 0
    for _, id in ipairs(shared.formation.selectedIds or {}) do
        if id then formationCount = formationCount + 1 end
    end
    label(self, (shared.profile and shared.profile.name or "Capitão") .. "  Lv86",
        textX, display.top - 16, 16, nil, "left")
    label(self, "PODER " .. CharacterData.formatPower(computeAccountPower()),
        textX, display.top - 38, 14, ui.HIFI_YELLOW, "left")
    label(self, "EQUIPE " .. formationCount .. "/6", textX, display.top - 58,
        11, cc.c3b(200, 200, 200), "left")

    ----------------------------------------------------------------
    -- recursos (topo-centro): moeda / energia / diamante
    -- (sem placa de "+" -- usuário pediu remoção, não ficou bom visualmente)
    ----------------------------------------------------------------
    -- lê o estado real do jogador (persistido) -- antes moeda e diamante eram
    -- texto fixo ("82799K"/"48/165"), então gastar diamante na roleta não
    -- mudava o número aqui em cima
    -- barra de recursos posicionada como no jogo de referência: DESLOCADA À
    -- DIREITA do centro (não centralizada) -- gold ~50%, stamina ~64%,
    -- diamante ~81% da largura; ícone à esquerda, valor à direita e botão "+".
    local resDefs = {
        { img = "op_coin.png",    text = ui.formatAmount(shared.playerCurrency.coin),    width = 134 },
        { img = "op_energy.png",  text = tostring(shared.playerCurrency.energy),          width = 118 },
        { img = "op_diamond.png", text = ui.formatAmount(shared.playerCurrency.diamond), width = 154 },
    }
    local resourceGap = 8
    local resourceWidth = resourceGap * (#resDefs - 1)
    for _, res in ipairs(resDefs) do resourceWidth = resourceWidth + res.width end
    local resourceX = display.right - 78 - resourceWidth
    local resourceY = display.top - 30
    for _, res in ipairs(resDefs) do
        local resourcePlate = cc.LayerColor:create(cc.c4b(18, 19, 22, 218),
            res.width, 38)
        resourcePlate:setPosition(resourceX, resourceY - 19)
        self:addChild(resourcePlate, 2)
        ui.blackBorder(self, resourceX, resourceY - 19, res.width, 38, 1)
        local resourceAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 240), 3, 38)
        resourceAccent:setPosition(resourceX, resourceY - 19)
        self:addChild(resourceAccent, 3)
        icon(self, res.img, resourceX + 18, resourceY, { target = 32 }):setLocalZOrder(4)
        label(self, res.text, resourceX + 40, resourceY, 16, nil,
            "left"):setLocalZOrder(4)
        navButton(self, "btn_jia.png", resourceX + res.width - 14, resourceY, "", function() toast(self, "Recarga - em construção") end,
            { target = 22, labelOffset = 0, labelSize = 1 }, 60)
        resourceX = resourceX + res.width + resourceGap
    end

    ----------------------------------------------------------------
    -- topo-direita: correio + chat
    ----------------------------------------------------------------
    -- os 3 icones nativos tem tamanhos bem diferentes entre si (settings
    -- 96x96, mail 87x45, chat 102x102) -- sem escala eles ficavam enormes e
    -- colados (bug reportado); escala + espaçamento maior resolve os dois problemas
    -- zOrder 50: sem isso, o personagem mais próximo (roster) podia roubar o
    -- clique desses 3 (usuário reportou clicar em Config e cair no Detalhe
    -- de Personagem por engano)
    -- canto superior-direito: só o correio. A ENGRENAGEM SAIU (decisão do
    -- usuário 2026-07-10): Configurações agora abrem pelo Profile.
    ui.circleBackdrop(self, display.right - 40, display.top - 32, 24,
        cc.c4f(0.07, 0.07, 0.08, 0.92), cc.c4f(0.95, 0.78, 0.12, 0.8), 48)
    navButton(self, "icon_mail.png", display.right - 40, display.top - 32, "",
        function() self:getApp():enterScene("MailScene") end, { target = 34 }, 50)

    ----------------------------------------------------------------
    -- atalho de eventos (abaixo da barra superior)
    ----------------------------------------------------------------
    -- Recharge/Benefit/Pack removidos por enquanto: ainda não têm uso real no
    -- protótipo e estavam poluindo a HUD. Arena também saiu daqui porque já
    -- apontava para a mesma tela que Trial Room.
    ----------------------------------------------------------------
    -- personagens da equipe EM CAMPO (referência: hub do jogo-fonte /
    -- vídeo Pirates: Island Warriors) -- plantados pelos PÉS, altura
    -- uniforme, espaçados igualmente na faixa livre entre o painel de chat
    -- (esquerda) e a coluna lateral (direita). Nível + estrelas ACIMA da
    -- cabeça, nome ABAIXO -- exatamente como o usuário pediu.
    ----------------------------------------------------------------
    local roster = {}
    for _, id in ipairs(shared.formation.selectedIds) do
        local character = CharacterRegistry.identity(id)
        if character then table.insert(roster, { locked = false, character = character }) end
    end
    -- slots vazios (equipe < 6) viram cadeado escalando o nível de desbloqueio
    local lockLevels = { 20, 35, 50, 65, 80 }
    local lockN = 0
    while #roster < 6 do
        lockN = lockN + 1
        table.insert(roster, { locked = true, unlockLv = lockLevels[lockN] or (20 + lockN * 15) })
    end

    -- FAIXA de campo: entre o chat (esquerda) e a coluna lateral (direita),
    -- dividida igualmente pelo nº de personagens (espaçamento proporcional --
    -- antes um "+250" jogava os últimos pra fora da tela).
    -- geometria calcada no jogo de referência (One Piece): personagens ocupam
    -- de ~15.5% a ~81.5% da largura (BEM espalhados, não centralizados), altos
    -- (~37% da altura da tela), com os pés a ~19% do rodapé. Espaçamento medido
    -- por CENTRO (~13% da largura); MAX_WIDTH generoso permite a leve
    -- sobreposição do original.
    local firstCenter = display.left + display.width * 0.155
    local lastCenter  = display.left + display.width * 0.815
    local slotW = (#roster > 1) and ((lastCenter - firstCenter) / (#roster - 1)) or 0
    local figureFeetY = display.bottom + display.height * 0.205
    local FIGURE_TARGET_HEIGHT = display.height * 0.39
    -- Poses abertas recebem largura adicional e são reduzidas proporcionalmente,
    -- em vez de terem braços e acessórios cortados nas laterais.
    local FIGURE_MAX_WIDTH = math.max(1, slotW) * 1.24
    -- Idles dedicadas da HUD principal (personagens com folha 03_HUD_MAIN).
    local HudIdle = require("app.hud_idle_data")
    local Rigs = require("app.rig_data")

    for i, r in ipairs(roster) do
        local x = firstCenter + slotW * (i - 1)
        if r.locked then
            icon(self, "shadow_soft.png", x, figureFeetY - 6, 0.7)
            local card = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                :onClicked(function() playClick(); toast(self, "Desbloqueia no Lv." .. r.unlockLv) end)
            card:setScale(0.85)
            cc.Menu:create(card):move(x, figureFeetY + 60):addTo(self)
            icon(self, "ui_lock.png", x, figureFeetY + 60, { target = 48 })
            label(self, "Lv." .. r.unlockLv, x, figureFeetY - 14, 12, cc.c3b(200, 170, 90))
        else
            local c = r.character
            icon(self, "shadow_soft.png", x, figureFeetY - 6, 0.85)

            -- Idle dedicada (pacote 2026-07-17): se o personagem tem a folha
            -- 03_HUD_MAIN, cicla a pose de personalidade em loop no lugar do
            -- respiro barato de escala. Sem folha dedicada, mantém o antigo.
            local fig, figScale, figW, figH
            -- rig de recorte primeiro (movimento interpolado, sem corte seco);
            -- sem rig, a folha de quadros já alinhada; sem folha, o estático
            local rigData = Rigs[c.id]
            if rigData then
                fig, figScale, figW, figH = ui.plantHudRig(self, rigData, x,
                    figureFeetY, FIGURE_TARGET_HEIGHT, { maxWidth = FIGURE_MAX_WIDTH })
            end
            local idleData = HudIdle[c.id]
            if not fig and idleData then
                fig, figScale, figW, figH = ui.plantHudIdle(self, idleData, x,
                    figureFeetY, FIGURE_TARGET_HEIGHT, { maxWidth = FIGURE_MAX_WIDTH })
            end
            if not fig then
                -- corpo inteiro se existir, senão o retrato (ambos plantados igual);
                -- asset ausente/corrompido cai na silhueta sem travar
                local art = c.fullbody or c.portrait or "roster_silhouette.png"
                fig, figScale, figW, figH =
                    ui.plantFigure(self, art, x, figureFeetY, FIGURE_TARGET_HEIGHT,
                        { maxWidth = FIGURE_MAX_WIDTH })
                -- respiração (escala) + balanço leve (sobe/desce), desfasado por
                -- personagem pra não pulsarem em sincronia
                ui.animateMainHudFigure(fig, figScale, i * 0.12)
            end

            -- área clicável transparente sobre a figura -> detalhe do personagem
            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(math.max(figW, 60) / 130)
            hit:setScaleY(figH / 110)
            hit:onClicked(function()
                playClick()
                require("app.logic.CharacterAudio").playFor(c)
                require("app.shared_state").selectedCharacter = { id = c.id, returnScene = "MainScene" }
                self:getApp():enterScene("CharacterDetailScene")
            end)
            cc.Menu:create(hit):move(x, figureFeetY + figH / 2):addTo(self, 5)

            -- ACIMA da cabeça: estrelas + nível
            local headTop = figureFeetY + figH
            local starW = 13
            local starStart = x - (c.stars - 1) * starW / 2
            for s = 1, c.stars do
                icon(self, "roster_star_small.png", starStart + (s - 1) * starW, headTop + 30, 0.6)
            end
            label(self, "Lv." .. Progression.get(shared, c.id).level, x, headTop + 12, 12, cc.c3b(255, 225, 130))

            -- ABAIXO dos pés: nome (cor por raridade)
            local compactName = ui.compactCharacterName(c)
            local nameLabel = label(self, compactName, x, figureFeetY - 14, 13, RARITY_COLOR[c.rarityName])
            if nameLabel.enableOutline then
                nameLabel:enableOutline(cc.c4b(5, 7, 12, 220), 1)
            end
            local classDefinition = CharacterRegistry.classDefinition(c.charType)
            if classDefinition then
                local classIcon = icon(self, classDefinition.icon,
                    x - nameLabel:getContentSize().width / 2 - 11, figureFeetY - 14, 1)
                ui.fitNode(classIcon, 14, 14)
            end
        end
    end

    ----------------------------------------------------------------
    -- BELLY MARKET (loja temporária, renova a cada 30 min -- espec §6):
    -- atalho na borda esquerda com badge vermelho quando o grátis da janela
    -- atual ainda não foi pego
    ----------------------------------------------------------------
    local BM = require("app.logic.BellyMarket")
    navButton(self, "icon_store.png", display.left + 38, cy + 70, "Market", function()
        self:getApp():enterScene("BellyMarketScene")
    end, { target = 60 }, 40)
    if BM.freeAvailable(shared) then
        ui.circleBackdrop(self, display.left + 58, cy + 94, 6,
            cc.c4f(0.86, 0.20, 0.16, 1), nil, 41)
    end

    ----------------------------------------------------------------
    -- CHAT GLOBAL: caixinha PEQUENA no canto inferior-esquerdo (como no jogo de
    -- referência), ~29% da largura, 3 linhas -- não mais o painel alto de antes.
    ----------------------------------------------------------------
    local chatW = display.width * 0.29
    local chatH = display.height * 0.12
    local chatBottom = display.bottom + display.height * 0.14
    local chatPanel = cc.LayerColor:create(cc.c4b(18, 19, 22, 222), chatW, chatH)
    chatPanel:setPosition(display.left + 6, chatBottom)
    self:addChild(chatPanel, 40)
    local chatAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 245), 5, chatH)
    chatAccent:setPosition(display.left + 6, chatBottom)
    self:addChild(chatAccent, 41)
    label(self, "CHAT GLOBAL", display.left + 16, chatBottom + chatH - 13,
        9, ui.HIFI_YELLOW, "left"):setLocalZOrder(42)

    local msgs = shared.chat.messages
    local shownCount = math.min(#msgs, 3)
    for k = 1, shownCount do
        local m = msgs[#msgs - shownCount + k]
        local prefix = m.me and "você: " or "jogador: "
        local text = prefix .. m.text
        if #text > 34 then text = string.sub(text, 1, 33) .. "..." end
        label(self, text, display.left + 16,
            chatBottom + chatH - 29 - (k - 1) * 18, 11,
            m.me and cc.c3b(150, 220, 150) or cc.c3b(200, 205, 215),
            "left"):setLocalZOrder(42)
    end

    local chatHit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    chatHit:setOpacity(0)
    chatHit:setScaleX(chatW / 130)
    chatHit:setScaleY(chatH / 110)
    chatHit:onClicked(function() playClick(); self:getApp():enterScene("ChatScene") end)
    cc.Menu:create(chatHit):move(display.left + 6 + chatW / 2, chatBottom + chatH / 2):addTo(self, 41)

    ----------------------------------------------------------------
    -- fileira inferior de navegação principal (7 botões)
    ----------------------------------------------------------------
    local nav = {
        { img = "op_crew.png",     cap = "Crew" },
        { img = "op_backpack.png", cap = "Backpack" },
        { img = "op_recruit.png",  cap = "Recruit" },
        { img = "op_shop.png",     cap = "Shop" },
        { img = "icon_heroes_generated.png", cap = "Heróis" }, -- galeria/codex (espec §5)
        { img = "icon_quest.png",  cap = "Quest" },
        { img = "icon_fight_generated.png", cap = "Fight" },
    }
    -- calcada na referência: nav TODA À ESQUERDA (fx 0.045 -> 0.49), deixando o
    -- canto inferior-direito livre pros atalhos de modo e aventura.
    local navStartX = display.left + display.width * 0.052
    local navEndX   = display.left + display.width * 0.490
    local navSpacing = (navEndX - navStartX) / math.max(1, #nav - 1)
    local navIconTarget = math.min(52, navSpacing * 0.72, H * 0.082)
    local navY = display.bottom + 62
    local navDock = cc.LayerColor:create(cc.c4b(13, 14, 17, 232), W, 98)
    navDock:setPosition(display.left, display.bottom)
    self:addChild(navDock, 2)
    local navDockLine = cc.LayerColor:create(cc.c4b(245, 194, 20, 220), W, 3)
    navDockLine:setPosition(display.left, display.bottom + 95)
    self:addChild(navDockLine, 3)
    local navScale = { target = navIconTarget, labelOffset = navIconTarget * 0.5 + 13, labelSize = 12 }
    for i, n in ipairs(nav) do
        local nx = navStartX + (i - 1) * navSpacing
        local onClick
        if n.cap == "Shop" then
            onClick = function() self:getApp():enterScene("ShopScene") end
        elseif n.cap == "Fight" then
            onClick = function()
                local Formation = require("app.logic.Formation")
                local ready, reason = Formation.validateForBattle(shared, CharacterRegistry)
                if not ready then
                    toast(self, reason)
                    return
                end
                -- custo de energia real por tentativa de batalha (não
                -- documentado no material de origem pra esse valor exato --
                -- alimenta a tarefa diária "Spend 100 energy" da EventsScene)
                local ENERGY_COST = 20
                if shared.playerCurrency.energy < ENERGY_COST then
                    toast(self, "Energia insuficiente (precisa de " .. ENERGY_COST .. ")")
                    return
                end
                StateService.spendCurrency(shared, "energy", ENERGY_COST)
                shared.events.taskProgress.energySpent = shared.events.taskProgress.energySpent + ENERGY_COST
                shared.pendingBattle = {
                    mode = "quick",
                    returnScene = "MainScene",
                    enemy = { targetPower = require("app.logic.BattleConfig").quickFightPower },
                }
                StateService.commit(shared)
                self:getApp():enterScene("BattleScene")
            end
        elseif n.cap == "Recruit" then
            onClick = function() self:getApp():enterScene("RecruitScene") end
        elseif n.cap == "Crew" then
            -- BUG CORRIGIDO: a legenda era "Crew" mas o teste checava "Ninja",
            -- então o botão caía no else e só mostrava toast "em construção".
            -- Crew = tripulação/roster do jogador.
            onClick = function() self:getApp():enterScene("RosterScene") end
        elseif n.cap == "Backpack" then
            -- BUG CORRIGIDO: mesma coisa -- legenda "Backpack" vs teste "Bag".
            onClick = function() self:getApp():enterScene("InventoryScene") end
        elseif n.cap == "Quest" then
            onClick = function() self:getApp():enterScene("QuestsScene") end
        elseif n.cap == "Heróis" then
            onClick = function() self:getApp():enterScene("GalleryScene") end
        else
            onClick = function() toast(self, n.cap .. " - em construção") end
        end
        navButton(self, n.img, nx, navY, n.cap, onClick, navScale, 4)
    end

    ----------------------------------------------------------------
    -- coluna vertical direita (sign in / friends / ranking / clan)
    ----------------------------------------------------------------
    local showBannerModal
    local side = {
        { img = "icon_event.png",  cap = "Event" },
        { img = "icon_banner.png", cap = "Banner" },
        { img = "op_gift.png",    cap = "Sign in" },
        { img = "op_friends.png", cap = "Friends" },
        { img = "op_ranking.png", cap = "Ranking" },
    }
    -- "Sign in" (check-in) abre direto o calendário do LOGIN SEMANAL
    local sideSceneMap = { Event = "EventsScene", ["Sign in"] = "WeeklyLoginScene", Friends = "FriendsScene", Ranking = "RankingScene" }
    local sideSpacing = 74
    local sideStartY = cy + 182
    local sideRailTop = sideStartY + 48
    local sideRailBottom = sideStartY - (#side - 1) * sideSpacing - 48
    local sideRail = cc.LayerColor:create(cc.c4b(13, 14, 17, 220), 88,
        sideRailTop - sideRailBottom)
    sideRail:setPosition(display.right - 92, sideRailBottom)
    self:addChild(sideRail, 2)
    local sideRailAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 230), 3,
        sideRailTop - sideRailBottom)
    sideRailAccent:setPosition(display.right - 92, sideRailBottom)
    self:addChild(sideRailAccent, 3)
    for i, s in ipairs(side) do
        local targetScene = sideSceneMap[s.cap]
        local onClick
        if s.cap == "Banner" then
            onClick = function()
                if showBannerModal then showBannerModal(false) end
            end
        elseif targetScene then
            onClick = function() self:getApp():enterScene(targetScene) end
        else
            onClick = function() toast(self, s.cap .. " - em construção") end
        end
        -- zOrder 50: mesma prioridade da fileira de eventos diários -- o
        -- personagem mais à direita do roster (Unit_13) fica perto dessa
        -- coluna, então sem isso o clique podia ser roubado por ele também.
        navButton(self, s.img, display.right - 48, sideStartY - (i - 1) * sideSpacing, s.cap, onClick,
            { target = 38, labelOffset = 34, labelSize = 12 }, 50)
    end

    ----------------------------------------------------------------
    -- atalhos inferior-direita: um único acesso para Arena/Trial Room + Adventure
    ----------------------------------------------------------------
    local sideBannerScale = { target = navIconTarget, labelOffset = navIconTarget * 0.5 + 13, labelSize = 12 }
    navButton(self, "icon_arena.png", display.right - 130, navY, "Arena",
        function() self:getApp():enterScene("ModesScene") end, sideBannerScale, 4)
    navButton(self, "icon_adventure.png", display.right - 62, navY, "Adventure",
        function() self:getApp():enterScene("ExploreScene") end, sideBannerScale, 4)

    -- A vitrine usa uma capa principal por franquia. Variacoes antigas e artes
    -- marcadas para revisao nao entram mais na rotacao do hub.
    local bannerFiles = {
        downloadBanners["One Piece"],
        downloadBanners["Naruto"],
        downloadBanners["Dragon Ball"],
        downloadBanners["Jujutsu Kaisen"],
        downloadBanners["Todos os Animes"],
    }
    for i = #bannerFiles, 1, -1 do
        if not bannerFiles[i] then table.remove(bannerFiles, i) end
    end
    if #bannerFiles == 0 then bannerFiles = { "download_banner_geral_001.png" } end
    local bannerIndex = (math.floor(os.time() / 15) % #bannerFiles) + 1
    local bannerModal
    local function currentBannerFile()
        return bannerFiles[bannerIndex] or bannerFiles[1] or "download_banner_geral_001.png"
    end
    local function bannerCategory(file)
        if string.find(file, "naruto", 1, true) then return "NARUTO" end
        if string.find(file, "dragon_ball", 1, true) then return "DRAGON BALL" end
        if string.find(file, "jujutsu", 1, true) then return "JUJUTSU KAISEN" end
        if string.find(file, "one_piece", 1, true) then return "ONE PIECE" end
        return "TODOS OS ANIMES"
    end
    showBannerModal = function(auto)
        if bannerModal then bannerModal:removeFromParent() end
        bannerModal = cc.Node:create()
        self:addChild(bannerModal, ui.LAYER.PAINEL)

        local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, auto and 150 or 190), W, H)
        dim:setPosition(display.left, display.bottom)
        bannerModal:addChild(dim, 1)

        local modalW = math.min(W * 0.86, 900)
        local modalH = math.min(H * 0.64, modalW * 0.43)
        local modalX = cx - modalW / 2
        local modalY = cy - modalH / 2
        local modalFrame = ui.safeSprite("ui_banner_frame.png")
        local fsz = modalFrame:getContentSize()
        modalFrame:setScaleX(modalW / fsz.width)
        modalFrame:setScaleY(modalH / fsz.height)
        modalFrame:setPosition(cx, cy)
        bannerModal:addChild(modalFrame, 5)

        local artW, artH = modalW - 112, modalH - 96
        local artX, artY = modalX + 56, modalY + 48
        local artClip = ui.rectClip(bannerModal, artX, artY, artW, artH, 2)
        local categoryLabel = label(bannerModal, "", artX + 18, artY + 25,
            14, cc.c3b(255, 241, 196))
        categoryLabel:setAnchorPoint(0, 0.5)
        categoryLabel:setLocalZOrder(8)
        local pageText = label(bannerModal, "", artX + artW - 18, artY + 25,
            11, cc.c3b(220, 225, 244))
        pageText:setAnchorPoint(1, 0.5)
        pageText:setLocalZOrder(8)
        local captionBg = cc.LayerColor:create(cc.c4b(28, 18, 48, 218), artW, 50)
        captionBg:setPosition(artX, artY)
        bannerModal:addChild(captionBg, 6)

        local function refreshBannerView()
            artClip:removeAllChildren()
            local file = currentBannerFile()
            local art = ui.safeSprite(file)
            local bsz = art:getContentSize()
            art:setPosition(artW / 2, artH / 2)
            art:setScale(math.max(artW / bsz.width, artH / bsz.height))
            artClip:addChild(art)
            categoryLabel:setString(bannerCategory(file))
            pageText:setString(string.format("%02d / %02d", bannerIndex, #bannerFiles))
        end
        refreshBannerView()

        label(bannerModal, "DESTAQUES DO DIA", cx, modalY + modalH - 23,
            17, cc.c3b(62, 34, 22)):setLocalZOrder(8)

        local function addBannerArrow(x, rotation, delta)
            local arrow = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
            arrow:setScale(0.34)
            arrow:setRotation(rotation)
            arrow:onClicked(function()
                playClick()
                bannerIndex = ((bannerIndex - 1 + delta) % #bannerFiles) + 1
                refreshBannerView()
            end)
            cc.Menu:create(arrow):move(x, cy):addTo(bannerModal, 9)
        end
        addBannerArrow(modalX + 28, 0, -1)
        addBannerArrow(modalX + modalW - 28, 180, 1)

        ui.actionButton(bannerModal, "ABRIR RECRUIT", cx, modalY + 25,
            180, 38, function()
                bannerModal:removeFromParent()
                bannerModal = nil
                self:getApp():enterScene("RecruitScene")
            end, { tint = cc.c3b(255, 204, 68), z = 9, size = 11 })

        local closeBg = cc.LayerColor:create(cc.c4b(180, 40, 32, 245), 40, 36)
        closeBg:setPosition(modalX + modalW - 48, modalY + modalH - 44)
        bannerModal:addChild(closeBg, 6)
        label(bannerModal, "X", modalX + modalW - 28, modalY + modalH - 26, 18):setLocalZOrder(6)
        local close = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        close:setOpacity(0)
        close:setScaleX(40 / 130)
        close:setScaleY(36 / 110)
        close:onClicked(function()
            playClick()
            bannerModal:removeFromParent()
            bannerModal = nil
        end)
        cc.Menu:create(close):move(modalX + modalW - 28, modalY + modalH - 26):addTo(bannerModal, 8)
    end

    if #bannerFiles > 1 then
        self:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.DelayTime:create(15),
            cc.CallFunc:create(function()
                bannerIndex = bannerIndex % #bannerFiles + 1
            end)
        )))
    end
    self:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.DelayTime:create(900),
        cc.CallFunc:create(function()
            showBannerModal(true)
        end)
    )))
    if shared.settings and shared.settings.showBannerOnEnter then
        showBannerModal(true)
    end

    ----------------------------------------------------------------
    -- RENDA OFFLINE: o gancho de retorno. Ao abrir o hub, mostra o que
    -- rendeu com o jogo fechado e credita. O módulo reancora o relógio mesmo
    -- quando não há nada a pagar, pra tempo de sessão aberta não virar renda
    -- offline na próxima entrada.
    ----------------------------------------------------------------
    do
        local Offline = require("app.logic.OfflineRewards")
        local pago, resumo = Offline.claim(shared, computeAccountPower())
        if not pago and type(resumo) == "string" then ui.toast(self, ActionErrors.message(resumo)) end
        if pago then
            local root = cc.Node:create()
            root:setCascadeOpacityEnabled(true)
            self:addChild(root, ui.LAYER.BLOQUEIO)

            local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 170), W, H)
            dim:setPosition(display.left, display.bottom)
            root:addChild(dim)

            local pW, pH = W * 0.46, 188
            -- A caixa usa SUB.PAINEL e TUDO que vai escrito nela usa
            -- SUB.CONTEUDO. Quando esses numeros eram escritos no olho, quatro
            -- dos seis textos ficaram atras do proprio painel e o popup virou um
            -- retangulo branco mudo -- inclusive o aviso "toque para coletar",
            -- sem o qual nao dava para saber por que os personagens tinham
            -- parado de responder ao clique.
            local dentro = ui.SUB.CONTEUDO
            ui.creamPanel(root, cx - pW / 2, cy - pH / 2, pW, pH, ui.SUB.PAINEL)
            label(root, "BEM-VINDO DE VOLTA", cx, cy + pH / 2 - 30, 18,
                cc.c3b(70, 45, 10)):setLocalZOrder(dentro)
            label(root, "ausente por " .. Offline.formatElapsed(resumo.cappedSeconds)
                .. (resumo.capped and "  (teto de " .. Offline.MAX_ACCUM_HOURS .. "h)" or ""),
                cx, cy + pH / 2 - 56, 12, cc.c3b(120, 96, 50)):setLocalZOrder(dentro)

            ui.icon(root, "op_coin.png", cx - 68, cy - 2, 0.34):setLocalZOrder(dentro)
            label(root, "+" .. ui.formatAmount(resumo.coins), cx - 36, cy - 2, 22,
                cc.c3b(150, 105, 20), "left"):setLocalZOrder(dentro)
            if resumo.xp > 0 then
                label(root, "+" .. resumo.xp .. " XP por personagem da formação",
                    cx, cy - 38, 12, cc.c3b(60, 100, 55)):setLocalZOrder(dentro)
            end
            label(root, "toque para coletar", cx, cy - pH / 2 + 22, 11,
                cc.c3b(140, 130, 110)):setLocalZOrder(dentro)

            local catcher = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            catcher:setOpacity(0)
            catcher:setScaleX(W / 130)
            catcher:setScaleY(H / 110)
            catcher:onClicked(function()
                playClick()
                audio.playSound("sounds/sfx_coin.mp3")
                root:runAction(cc.Sequence:create(cc.FadeOut:create(0.25),
                    cc.CallFunc:create(function() root:removeFromParent() end)))
            end)
            -- ACIMA de tudo: precisa receber o toque antes do conteudo.
            cc.Menu:create(catcher):move(cx, cy):addTo(root, ui.SUB.ACIMA)
        end
    end

end

return MainScene
