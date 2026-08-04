local StateService = require("app.services.StateService")

local ViewBase = cc.load("mvc").ViewBase
local RecruitBannerScene = class("RecruitBannerScene", ViewBase)

-- Banner de recrutamento de UM anime, com 2 POOLS lado a lado (ref. foto
-- "Pirate"/"Great Pirate", proporções medidas no ESPEC_PROXIMAS_FEATURES.md
-- §1-b): tela dividida azul/vermelho, barra de pity central, cada pool com
-- botão GRÁTIS (1x a cada 2h) + Recruit x10; filtro por classe na coluna
-- esquerda; reveal chamativo (ui.revealCharacter) pra Azul/Roxo.

local ui = require("app.ui")

function RecruitBannerScene:showWithScene(transition, time, more)
    return ViewBase.showWithScene(self, transition or "PAGETURN", time or 0.46, more)
end

local GOLD = ui.HIFI_YELLOW

local function rect(parent, x, y, w, h, color, z)
    local node = cc.LayerColor:create(color, w, h)
    node:setPosition(x, y)
    parent:addChild(node, z or 1)
    return node
end

local function invisibleHit(parent, x, y, w, h, onClick, z)
    local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    hit:setOpacity(0)
    ui.fitNode(hit, w, h)
    hit:onClicked(onClick)
    cc.Menu:create(hit):move(x, y):addTo(parent, z or 10)
    return hit
end

local function panel(parent, x, y, w, h, _borderColor, z)
    return ui.creamPanel(parent, x, y, w, h, z or 1)
end

local function curatedFeatured(CharacterRegistry, Recruit, animeName, poolKey)
    local preferred = {
        Naruto = {
            normal = { "Itachi Uchiha (Anbu)", "Naruto Uzumaki (Seis Caminhos)" },
            premium = { "Sasuke Uchiha (Muay Thai)", "Naruto Uzumaki (Valentine)" },
        },
    }
    local choices = preferred[animeName] and preferred[animeName][poolKey]
    if choices then
        local roster = CharacterRegistry.byAnime(animeName)
        for _, wanted in ipairs(choices) do
            for _, character in ipairs(roster) do
                if character.name == wanted then return character end
            end
        end
    end
    return Recruit.featuredFor(animeName, poolKey)
end

-- grade de resultado da(s) puxada(s) -- versão compacta do popup antigo
local function showPullResults(parent, results)
    local CharacterCollection = require("app.services.CharacterCollectionService")
    audio.playSound("sounds/sfx_recruit_pull.mp3")
    if #results == 1 and (results[1].character.rarityCode or 0) < 2 then
        audio.playSound("sounds/sfx_recruit_common.mp3")
    end

    local cx, cy = display.cx, display.cy
    local W, H = display.width, display.height
    local root = cc.Node:create()
    root:setCascadeOpacityEnabled(true)
    parent:addChild(root, ui.LAYER.MODAL)

    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 190), W, H)
    dim:setPosition(display.left, display.bottom)
    root:addChild(dim)
    dim:setLocalZOrder(-20)

    local count = #results
    local modalW = count == 1 and W * 0.44 or W * 0.72
    local modalH = count == 1 and H * 0.52 or H * 0.62
    local modalFrame = ui.safeSprite("ui_recruit_result_container_x10.png")
    local msz = modalFrame:getContentSize()
    modalFrame:setScaleX(modalW / msz.width)
    modalFrame:setScaleY(modalH / msz.height)
    modalFrame:setPosition(cx, cy)
    root:addChild(modalFrame, -10)
    ui.label(root, "Resultado x" .. count, cx, cy + modalH * 0.38, 22, GOLD)
    if count == 1 then
        local r = results[1]
        local c = r.character
        local rarity = ui.rarityColor(c.rarityName)
        local artX = cx - modalW * 0.20
        local feetY = cy - modalH * 0.30
        local fig = ui.safeSprite(c.fullbody or c.portrait or "roster_silhouette.png")
        fig:setAnchorPoint(0.5, 0)
        local fs = fig:getContentSize()
        fig:setScale(math.min((modalH * 0.72) / fs.height, (modalW * 0.42) / fs.width))
        fig:setPosition(artX, feetY)
        root:addChild(fig, 6)

        local nameW, nameH = modalW * 0.46, 42
        local nameX = artX - nameW / 2
        local nameY = cy - modalH * 0.38
        panel(root, nameX, nameY, nameW, nameH, ui.toC4F(rarity), 5)
        if c.typeIcon then
            ui.icon(root, c.typeIcon, nameX + 26, nameY + nameH / 2, 0.55):setLocalZOrder(7)
        end
        ui.label(root, ui.compactCharacterName(c), nameX + 50, nameY + 26, 15,
            cc.c3b(60, 42, 8), "left"):setLocalZOrder(7)
        ui.label(root, r.status == "new" and "NOVO" or ("+" .. CharacterCollection.DUP_SHARDS .. " fragmentos"),
            nameX + 50, nameY + 11, 11, r.status == "new" and cc.c3b(38, 110, 58) or cc.c3b(70, 62, 45), "left"):setLocalZOrder(7)

        local tier = ui.RARITY_LETTER[c.rarityName] or "?"
        ui.label(root, tier, cx + modalW * 0.24, cy + 18, 96, rarity):setLocalZOrder(7)
        ui.label(root, "Tier", cx + modalW * 0.24, cy - 42, 14, cc.c3b(210, 218, 235)):setLocalZOrder(7)
        for s = 1, math.min(c.stars or 3, 6) do
            ui.icon(root, "roster_star_small.png", cx + modalW * 0.16 + (s - 1) * 18, cy - 78, 0.62):setLocalZOrder(7)
        end
        root:runAction(cc.Sequence:create(
            cc.DelayTime:create(2.8),
            cc.FadeOut:create(0.5),
            cc.CallFunc:create(function() root:removeFromParent() end)
        ))
        return
    end
    local cols = count == 1 and 1 or 5
    local spacingX, spacingY = 110, 160
    local startX = cx - spacingX * (cols - 1) / 2
    local startY = count == 1 and cy or cy + 60
    for idx, r in ipairs(results) do
        local c = r.character
        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local x = startX + col * spacingX
        local y = startY - row * spacingY
        local scale = count == 1 and 1.6 or 0.8
        local cardW = 92 * scale
        local cardH = 122 * scale
        local cardFrame = ui.safeSprite("ui_hero_card_panel.png")
        local csz = cardFrame:getContentSize()
        cardFrame:setScaleX(cardW / csz.width)
        cardFrame:setScaleY(cardH / csz.height)
        cardFrame:setPosition(x, y)
        root:addChild(cardFrame, -5)
        local p = ui.safeSprite(c.portrait or "roster_silhouette.png")
        p:setPosition(x, y + 8 * scale)
        local psz = p:getContentSize()
        p:setScale(math.min((cardH * 0.58) / psz.height, (cardW * 0.72) / psz.width))
        p:addTo(root)
        for s = 1, c.stars do
            ui.icon(root, "roster_star_small.png", x - 18 * scale / 0.8 + (s - 1) * 9 * scale / 0.8, y - 34 * scale / 0.8, 0.45 * scale / 0.8)
        end
        ui.label(root, ui.compactCharacterName(c), x, y - 55 * scale / 0.8,
            count == 1 and 15 or 11, ui.rarityColor(c.rarityName))
        if r.status == "new" then
            ui.label(root, "NOVO", x, y - 68 * scale / 0.8, count == 1 and 12 or 11, cc.c3b(120, 255, 150))
        elseif r.status == "dup" then
            ui.label(root, "+" .. CharacterCollection.DUP_SHARDS .. " frag.", x, y - 68 * scale / 0.8, count == 1 and 12 or 11, cc.c3b(180, 185, 200))
        end
    end

    root:runAction(cc.Sequence:create(
        cc.DelayTime:create(count == 1 and 2.2 or 3.4),
        cc.FadeOut:create(0.5),
        cc.CallFunc:create(function() root:removeFromParent() end)
    ))
end

function RecruitBannerScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("recruit"), true)
    local Economy = require("app.logic.Economy")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Recruit = require("app.logic.Recruit")
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    local animeName = shared.recruitAnime or "One Piece"
    local theme = Recruit.themeFor(animeName)
    local animeSlug = "one_piece"
    if theme then
        animeSlug = "theme_" .. theme.key
    elseif Recruit.isAllAnime(animeName) then
        animeName = Recruit.ALL_ANIME_NAME
        animeSlug = Recruit.ALL_ANIME_SLUG
    else
        for _, a in ipairs(CharacterRegistry.animes()) do
            if a.name == animeName then animeSlug = a.slug end
        end
    end

    -- O salao de invocacao e neutro entre franquias e preserva uma paleta
    -- luminosa. Os personagens e acentos identificam o anime sem depender de
    -- uma capa gerada que possa representar o elenco errado.
    local sceneBackground = theme and theme.background or "fundo_recruit_gacha.png"
    ui.background(self, sceneBackground)
    ui.dim(self, 86)

    -- Os personagens ficam livres sobre o fundo, sem containers ao redor.

    ----------------------------------------------------------------
    -- topo (proporções da ref): moedas em fx 0.30/0.74, "?" em 0.945
    ----------------------------------------------------------------
    local topY = display.top - H * 0.10
    local coinLabel, diamondLabel
    local resourceW, resourceH = W * 0.205, 38
    local coinX = cx - resourceW - 16
    local diamondX = cx + 16
    local function resourceCounterFrame(x)
        local frame = cc.Scale9Sprite:create("hud/ui_recruit_resource_counter_manga.png",
            cc.rect(52, 14, 188, 36))
        frame:setContentSize(cc.size(resourceW, resourceH))
        frame:setAnchorPoint(0, 0.5)
        frame:setPosition(x, topY)
        self:addChild(frame, 2)
        return frame
    end
    resourceCounterFrame(coinX)
    ui.circleBackdrop(self, coinX + 28, topY, 12, cc.c4f(0.06, 0.07, 0.09, 0.96),
        cc.c4f(0.74, 0.64, 0.28, 0.9), 2)
    local coinIcon = ui.icon(self, "op_coin.png", coinX + 28, topY, 0.31)
    coinIcon:setColor(cc.c3b(190, 148, 48))
    coinIcon:setLocalZOrder(3)
    coinLabel = ui.label(self, ui.formatAmount(shared.playerCurrency.coin), coinX + 52, topY, 15, cc.c3b(45, 35, 20), "left")
    coinLabel:setLocalZOrder(3)
    resourceCounterFrame(diamondX)
    ui.circleBackdrop(self, diamondX + 28, topY, 12, cc.c4f(0.06, 0.07, 0.09, 0.96),
        cc.c4f(0.74, 0.64, 0.28, 0.9), 2)
    ui.icon(self, "op_diamond.png", diamondX + 28, topY, 0.32):setLocalZOrder(3)
    diamondLabel = ui.label(self, ui.formatAmount(shared.playerCurrency.diamond), diamondX + 52, topY, 15, cc.c3b(45, 35, 20), "left")
    diamondLabel:setLocalZOrder(3)

    local helpBtn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    helpBtn:setOpacity(0)
    helpBtn:setScale(0.35)
    helpBtn:onClicked(function()
        ui.playClick()
        ui.toast(self, "Normal: moedas, sem Roxo · Suprema: diamantes, pity + Roxo", { w = 520, duration = 2.4 })
    end)
    cc.Menu:create(helpBtn):move(display.left + W * 0.945, topY):addTo(self)
    ui.circleBackdrop(self, display.left + W * 0.945, topY, 16,
        cc.c4f(0.04, 0.05, 0.07, 0.92), cc.c4f(0.95, 0.95, 0.92, 0.82), 2)
    ui.label(self, "?", display.left + W * 0.945, topY, 18, ui.HIFI_WHITE):setLocalZOrder(3)

    ui.creamPanel(self, cx - W * 0.14, display.top - 42, W * 0.28, 34, 2)
    ui.label(self, theme and theme.label or animeName, cx, display.top - 24, 18,
        cc.c3b(60, 42, 8)):setLocalZOrder(3)

    ----------------------------------------------------------------
    -- barra de PITY central (fx 0.50, fy 0.21, largura 0.33 da ref) --
    -- sorte acumulada do pool premium (Economy: 1200 teto, +150/puxada)
    ----------------------------------------------------------------
    local barW = math.min(390, W * 0.38)
    local barH = 30
    local barY = display.top - H * 0.225
    local guaranteeW = 140
    local pityGap = 12
    local pityGroupW = barW + pityGap + guaranteeW
    local pityLeft = cx - pityGroupW / 2
    local guaranteeX = pityLeft + barW + pityGap
    ui.label(self, "SORTE SUPREMA", pityLeft, barY + 24, 11,
        cc.c3b(240, 236, 222), "left", "semibold"):setLocalZOrder(5)
    local collection = Recruit.collectionProgress(shared, animeName)
    local collectionText = collection.remaining == 0
        and ("COLECAO COMPLETA  " .. collection.owned .. "/" .. collection.total)
        or ("COLECAO  " .. collection.owned .. "/" .. collection.total
            .. "  |  FALTAM " .. collection.remaining)
    ui.label(self, collectionText, pityLeft + barW, barY + 24, 10,
        cc.c3b(240, 236, 222), "right", "semibold"):setLocalZOrder(5)
    local barFrame = ui.safeSprite("ui_recruit_pity_bar_manga.png")
    ui.fitNode(barFrame, barW, barH)
    barFrame:setAnchorPoint(0, 0.5)
    barFrame:setPosition(pityLeft, barY)
    self:addChild(barFrame, 3)
    local fillInset = 5
    local fillH = barH - fillInset * 2
    local barFill = cc.LayerColor:create(ui.withAlpha(ui.HIFI_YELLOW, 255), 1, fillH)
    barFill:setPosition(pityLeft + fillInset, barY - fillH / 2)
    self:addChild(barFill, 4)
    local pityText = ui.label(self, "", pityLeft + barW / 2, barY, 12,
        ui.HIFI_WHITE, nil, "semibold")
    pityText:setLocalZOrder(5)
    ui.creamPanel(self, guaranteeX, barY - 15, guaranteeW, 30, 3)
    local guaranteeLabel = ui.label(self, "", guaranteeX + guaranteeW / 2,
        barY, 10, ui.INK_TEXT, nil, "semibold")
    guaranteeLabel:setLocalZOrder(5)
    local function refreshPity()
        -- Economy.pityProgress considera as DUAS garantias (contador fixo e teto
        -- de sorte) e devolve a que fecha primeiro. Mostrar só a sorte travava a
        -- barra em 600/1200, porque o contador fixo (5) sempre zerava antes.
        local pct, remaining = Economy.pityProgress(shared.gachaPity)
        local fillW = (barW - fillInset * 2) * pct
        barFill:setContentSize(cc.size(math.max(1, fillW), fillH))
        pityText:setString(string.format("%d%%", math.floor(pct * 100 + 0.5)))
        guaranteeLabel:setString(remaining <= 1 and "Raro na proxima" or ("Raro em " .. remaining))
    end
    refreshPity()

    ----------------------------------------------------------------
    -- BANNER EM DESTAQUE (prazo): quando ESTE anime é o da vez, mostra o
    -- rate-up e quanto falta; quando não é, mostra qual é e quando vira --
    -- saber que o destaque existe e está correndo é o que cria a urgência.
    ----------------------------------------------------------------
    local destaqueLabel = ui.label(self, "", cx, barY - 26, 11,
        ui.HIFI_YELLOW, nil, "semibold")
    destaqueLabel:setLocalZOrder(6)
    local function refreshDestaque()
        if theme then
            local period = Recruit.themePeriod(animeName)
            destaqueLabel:setString(period.active and ("EVENTO ATIVO · termina em "
                .. Recruit.formatCountdown(period.remaining))
                or (theme.subtitle .. " · proximo periodo em "
                    .. Recruit.formatCountdown(math.max(0, period.startsAt - os.time()))))
            destaqueLabel:setColor(period.active and cc.c3b(unpack(theme.accent))
                or cc.c3b(176, 176, 184))
            return
        end
        local b = Recruit.featuredBanner()
        if not b then destaqueLabel:setString(""); return end
        if b.name == animeName then
            destaqueLabel:setString("DESTAQUE ATIVO · chance de raro x"
                .. string.format("%.0f", Recruit.FEATURED_RARE_MULTIPLIER)
                .. " · termina em " .. Recruit.formatCountdown(b.restante))
            destaqueLabel:setColor(cc.c3b(255, 208, 0))
        else
            destaqueLabel:setString("Destaque agora: " .. b.name
                .. " · vira em " .. Recruit.formatCountdown(b.restante))
            destaqueLabel:setColor(cc.c3b(176, 176, 184))
        end
    end
    refreshDestaque()

    local infoBtn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    infoBtn:setOpacity(0)
    infoBtn:setScale(0.3)
    infoBtn:onClicked(function()
        ui.playClick()
        local p = Economy.DEFAULT_PITY
        ui.toast(self, "Pity do pool Suprema: +" .. p.luckGainPerRoll
            .. " de sorte por puxada; raro garantido no teto (" .. p.luckThreshold
            .. ") ou em " .. p.hardPityCount .. " puxadas", { w = 560, duration = 2.6 })
    end)
    local pityInfoX = guaranteeX + guaranteeW + 20
    cc.Menu:create(infoBtn):move(pityInfoX, barY):addTo(self)
    ui.label(self, "i", pityInfoX, barY, 16, cc.c3b(48, 72, 54)):setLocalZOrder(5)

    ----------------------------------------------------------------
    -- os 2 POOLS (placas em fx 0.27/0.73 fy 0.30; arte plantada; botões
    -- Free/x10 em fy 0.925 nas fx 0.20/0.36/0.615/0.775 -- tudo da ref)
    ----------------------------------------------------------------
    local classFilter = nil -- nil = qualquer classe

    local actionDockH = 74
    local actionDock = cc.LayerColor:create(cc.c4b(30, 20, 54, 232),
        W * 0.66, actionDockH)
    actionDock:setPosition(cx - W * 0.33, display.bottom + 12)
    self:addChild(actionDock, 1)
    local actionDockLine = cc.LayerColor:create(cc.c4b(255, 202, 74, 245),
        W * 0.66, 3)
    actionDockLine:setPosition(cx - W * 0.33, display.bottom + 12 + actionDockH - 3)
    self:addChild(actionDockLine, 2)

    local plaqueY = display.top - H * 0.285
    local sideDefs = {
        { pool = "normal",  labelX = 0.30, artX = 0.30, freeX = 0.24, x10X = 0.36, artH = 0.49, accent = cc.c3b(72, 166, 255) },
        { pool = "premium", labelX = 0.70, artX = 0.70, freeX = 0.64, x10X = 0.76, artH = 0.50, accent = cc.c3b(204, 92, 255) },
    }

    local freeLabels = {}

    local function recruitActionButton(x, y, w, h, primary, onClick)
        local frame = cc.Scale9Sprite:create("hud/ui_recruit_action_button_manga.png",
            cc.rect(48, 20, 288, 56))
        frame:setContentSize(cc.size(w, h))
        frame:setPosition(x, y)
        self:addChild(frame, 6)
        if primary then frame:setColor(ui.HIFI_YELLOW) end
        invisibleHit(self, x, y, w, h, onClick, 10)
        return frame
    end

    local function doRolls(poolKey, n, isFree)
        local pool = Recruit.POOLS[poolKey]
        if not Recruit.hasCandidates(animeName, classFilter) then
            ui.toast(self, "Este anime nao tem personagens dessa classe")
            return false
        end
        if not isFree then
            local price = Recruit.priceFor(poolKey, n)
            if shared.playerCurrency[pool.currency] < price then
                ui.toast(self, (pool.currency == "coin" and "Moedas" or "Diamantes") .. " insuficientes (" .. price .. ")")
                return false
            end
            StateService.spendCurrency(shared, pool.currency, price)
            audio.playSound("sounds/sfx_coin.mp3")
        end
        local results = {}
        for i = 1, n do
            local r = Recruit.rollOne(shared, animeName, poolKey, classFilter)
            if not r then ui.toast(self, "Anime sem elenco"); return false end
            results[#results + 1] = r
        end
        if isFree then Recruit.markFreeUsed(shared, animeSlug, poolKey) end
        -- conta cada PUXADA, não cada clique: um x10 valia 1 na missão diária
        shared.events.taskProgress.recruitsDone = shared.events.taskProgress.recruitsDone + n
        StateService.commit(shared)
        refreshPity()
        -- os dois contadores usam ui.formatAmount (igual à criação, lá em cima):
        -- com tostring o diamante pulava de "100M" pra "99999850" na 1ª puxada
        coinLabel:setString(ui.formatAmount(shared.playerCurrency.coin))
        diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))

        -- SUSPENSE (orbes, com o quase-ganhou) -> REVEAL do melhor Azul/Roxo
        -- (padrão I1) -> grade. O resultado já está decidido aqui; o suspense
        -- só entrega devagar.
        local best
        for _, r in ipairs(results) do
            local rc = r.character.rarityCode
            if rc >= 2 and (not best or rc > best.character.rarityCode) then best = r end
        end
        ui.pullSuspense(self, results, { onDone = function()
            if best then
                ui.revealCharacter(self, best.character, {
                    mangaSplash = true,
                    status = best.status,
                    duplicateShards = CharacterCollection.DUP_SHARDS,
                    onClose = function()
                    if #results > 1 then showPullResults(self, results) end
                end })
            else
                showPullResults(self, results)
            end
        end })
        return true
    end

    for _, def in ipairs(sideDefs) do
        local pool = Recruit.POOLS[def.pool]

        -- Titulo direto sobre a composicao, sem uma segunda caixa dentro do pool.
        local px = display.left + W * def.labelX
        local headerW, headerH = 190, 44
        local headerFrame = ui.safeSprite("ui_recruit_pool_header_manga.png")
        ui.fitNode(headerFrame, headerW, headerH)
        headerFrame:setPosition(px, plaqueY)
        self:addChild(headerFrame, 2)
        ui.label(self, string.upper(pool.label), px, plaqueY + 7, 15,
            ui.HIFI_BLACK, nil, "semibold"):setLocalZOrder(5)
        local poolMeta = pool.currency == "coin" and "MOEDAS | BASICO"
            or "DIAMANTES | PITY"
        ui.label(self, poolMeta, px, plaqueY - 10, 9,
            ui.HIFI_DARK, nil, "semibold"):setLocalZOrder(5)
        rect(self, px - headerW / 2, plaqueY - headerH / 2,
            headerW, 4, ui.withAlpha(def.accent, 255), 4)

        -- arte em destaque do pool (plantada pelos pés)
        local featured = curatedFeatured(CharacterRegistry, Recruit, animeName, def.pool)
        if featured then
            local fig, _, _, _, artClip = ui.plantFigure(self, featured.fullbody or featured.portrait,
                display.left + W * def.artX, display.bottom + H * 0.18, H * def.artH,
                { maxWidth = W * 0.31, maxWidthMode = "clip", clipAspectMin = 0.85 })
            if artClip then artClip:setLocalZOrder(3) else fig:setLocalZOrder(3) end
            ui.breathe(fig, fig:getScale(), def.pool == "premium" and 0.3 or 0)
            local nameW, nameH = W * 0.18, 26
            local nameX = display.left + W * def.artX - nameW / 2
            local nameY = display.bottom + H * 0.155
            local nameBg = ui.safeSprite("ui_recruit_character_nameplate_manga.png")
            ui.fitNode(nameBg, nameW, nameH)
            nameBg:setAnchorPoint(0, 0)
            nameBg:setPosition(nameX, nameY)
            self:addChild(nameBg, 4)
            rect(self, nameX + 5, nameY + 4, 4, nameH - 8,
                ui.withAlpha(def.accent, 255), 5)
            ui.label(self, ui.compactCharacterName(featured), display.left + W * def.artX,
                nameY + nameH / 2, 13, ui.HIFI_BLACK, nil, "semibold"):setLocalZOrder(5)
        end

        -- botão GRÁTIS (cooldown de 2h)
        local btnY = display.bottom + 48
        local freeX = display.left + W * def.freeX
        recruitActionButton(freeX, btnY, 124, 48, false, function()
            ui.playClick()
            local remain = Recruit.freeRemaining(shared, animeSlug, def.pool)
            if remain > 0 then
                ui.toast(self, "Grátis de novo em " .. Recruit.formatRemaining(remain))
                return
            end
            doRolls(def.pool, 1, true)
        end)
        rect(self, freeX - 62, btnY - 24, 5, 48,
            cc.c4b(46, 122, 63, 255), 8)
        ui.label(self, "RECRUTAR x1", freeX, btnY + 9, 11,
            ui.HIFI_BLACK, nil, "semibold"):setLocalZOrder(9)
        freeLabels[def.pool] = ui.label(self, "", freeX, btnY - 10, 10,
            cc.c3b(38, 110, 58), nil, "semibold")
        freeLabels[def.pool]:setLocalZOrder(9)

        -- botão Recruit x10
        local price10 = Recruit.priceFor(def.pool, 10)
        local x10X = display.left + W * def.x10X
        recruitActionButton(x10X, btnY, 146, 48, true, function()
            ui.playClick()
            doRolls(def.pool, 10, false)
        end)
        ui.label(self, "RECRUTAR x10", x10X, btnY + 10, 11,
            ui.HIFI_BLACK, nil, "semibold"):setLocalZOrder(9)
        ui.icon(self, pool.currency == "coin" and "op_coin.png" or "op_diamond.png",
            x10X - 28, btnY - 9, 0.24):setLocalZOrder(9)
        ui.label(self, ui.formatAmount(price10), x10X - 14, btnY - 9, 11,
            ui.HIFI_BLACK, "left", "semibold"):setLocalZOrder(9)
    end

    -- rótulo do grátis: mostra "GRÁTIS!" ou o countdown, atualizado por segundo
    local function refreshFree()
        for poolKey, lbl in pairs(freeLabels) do
            local remain = Recruit.freeRemaining(shared, animeSlug, poolKey)
            lbl:setString(remain > 0 and Recruit.formatRemaining(remain) or "GRÁTIS!")
            lbl:setColor(remain > 0 and cc.c3b(92, 92, 96) or cc.c3b(38, 110, 58))
        end
    end
    refreshFree()
    -- o mesmo tique de 1s atualiza o grátis e a contagem do destaque
    self:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.DelayTime:create(1), cc.CallFunc:create(function()
            refreshFree()
            refreshDestaque()
        end))))

    ----------------------------------------------------------------
    -- filtro por CLASSE (coluna esquerda): Qualquer + 5 classes; a roleta
    -- só entrega personagens da classe ativa (mesmo custo, padrão B5)
    ----------------------------------------------------------------
    local chips = {}
    local function refreshChips()
        for key, chip in pairs(chips) do
            local active = (key == "any" and classFilter == nil) or (key == classFilter)
            chip.icon:setOpacity(not chip.available and 70 or (active and 255 or 210))
            chip.icon:setScale(chip.baseScale * (active and 1.08 or 1.0))
            chip.frame:setColor(not chip.available and cc.c3b(126, 126, 126)
                or (active and ui.HIFI_YELLOW or ui.HIFI_WHITE))
            chip.frame:setOpacity(not chip.available and 105 or (active and 255 or 220))
            chip.label:setColor(not chip.available and cc.c3b(118, 118, 118)
                or (active and ui.HIFI_YELLOW or cc.c3b(240, 236, 222)))
            chip.labelBg:setOpacity(active and 220 or (chip.available and 150 or 82))
        end
    end
    local filterX = display.left + 48
    local filterStartY = display.top - H * 0.34
    ui.label(self, "CLASSE", filterX + 34, filterStartY + 44, 12,
        cc.c3b(244, 238, 218), nil, "semibold"):setLocalZOrder(5)
    rect(self, filterX + 16, filterStartY + 29, 36, 2,
        cc.c4b(255, 208, 0, 230), 5)
    local filterDefs = { { key = "any", icon = "op_crew.png", label = "Todas" } }
    for _, c in ipairs(CharacterRegistry.classes()) do
        filterDefs[#filterDefs + 1] = { key = c.key, icon = c.icon, label = c.label }
    end
    for i, fd in ipairs(filterDefs) do
        local y = filterStartY - (i - 1) * 48
        local available = fd.key == "any" or Recruit.hasCandidates(animeName, fd.key)
        local labelBg = rect(self, filterX + 24, y - 11, 92, 22,
            cc.c4b(8, 8, 8, available and 150 or 82), 4)
        local frame = ui.safeSprite("ui_recruit_class_filter_manga.png")
        ui.fitNode(frame, 44, 44)
        frame:setPosition(filterX, y)
        self:addChild(frame, 5)
        local chip = cc.MenuItemImage:create("hud/" .. fd.icon, "hud/" .. fd.icon)
        chip:onClicked(function()
            ui.playClick()
            if fd.key ~= "any" and not Recruit.hasCandidates(animeName, fd.key) then
                ui.toast(self, "Sem personagens dessa classe neste anime")
                return
            end
            classFilter = (fd.key ~= "any") and fd.key or nil
            refreshChips()
            ui.toast(self, fd.key == "any" and "Roleta: qualquer classe" or ("Roleta só de " .. (fd.label or fd.key)))
        end)
        local chipSize = chip:getContentSize()
        local baseScale = 30 / math.max(chipSize.width, chipSize.height)
        chip:setScale(baseScale)
        chip:setColor(cc.c3b(22, 22, 26))
        cc.Menu:create(chip):move(filterX, y):addTo(self, 7)
        local chipLabel = ui.label(self, string.upper(fd.label or fd.key),
            filterX + 34, y, 10, available and cc.c3b(240, 236, 222)
                or cc.c3b(118, 118, 118), "left", "semibold")
        chipLabel:setLocalZOrder(6)
        chips[fd.key] = {
            icon = chip,
            frame = frame,
            baseScale = baseScale,
            available = available,
            label = chipLabel,
            labelBg = labelBg,
        }
    end
    refreshChips()

    ui.backButton(self, function()
        ui.enterPageScene(self, theme and "RecruitThemeScene" or "RecruitScene")
    end)
end

return RecruitBannerScene
