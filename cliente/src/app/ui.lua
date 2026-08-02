--[[
ui.lua

Helpers de UI compartilhados por TODAS as cenas. Antes cada cena tinha suas
próprias cópias idênticas de label/icon/toast/playClick/breathe/RARITY_COLOR/
setup de fundo/top-bar -- ~40 linhas repetidas 15 vezes. Agora há um dono só:
mexer no estilo aqui reflete no jogo inteiro.

Todas as funções são puras (recebem `parent`/`scene`), sem estado global, pra
poderem ser adotadas por uma cena de cada vez sem quebrar as outras.
]]

local M = {}
local Fonts = require("app.fonts")

local okArtBounds, ART_BOUNDS = pcall(require, "app.logic.art_bounds")
if not okArtBounds then ART_BOUNDS = {} end

-- ============================================================
-- Ordem de desenho POR NOME
-- ============================================================
-- Cada tela escolhia o z no olho, e o conteúdo de uma caixa podia acabar por
-- baixo da própria caixa. Foi assim que o popup de renda offline da MainScene
-- virou um retângulo branco mudo: o painel entrava em z=2 e quatro dos seis
-- textos ficavam no z=0 padrão, atrás dele. Como o popup captura o toque até
-- ser fechado, e o aviso "toque para coletar" era um dos textos escondidos, o
-- jogo parecia ter parado de responder ao clique nos personagens.
--
-- REGRA: dentro de um container, a caixa usa SUB.PAINEL e tudo que vai escrito
-- nela usa SUB.CONTEUDO. Nunca escreva o número solto.
M.LAYER = {          -- posição na CENA
    CENA            = 0,
    HUD             = 100,
    PAINEL          = 900,    -- painel/gaveta sobre a cena
    ETIQUETA        = 999,    -- balão de dica e afins
    ETIQUETA_TEXTO  = 1000,
    MODAL           = 2000,   -- caixa que bloqueia a cena atrás
    MODAL_ALTO      = 2500,
    TOAST           = 3000,
    BLOQUEIO        = 4000,   -- captura todo toque (recompensa offline)
}
M.SUB = {            -- posição DENTRO de um container
    FUNDO    = 0,
    PAINEL   = 10,
    CONTEUDO = 20,
    ACIMA    = 30,
}

-- ============================================================
-- Cores de raridade (códigos reais do jogo-fonte: Branco/Verde/Azul/Roxo)
-- ============================================================
M.RARITY_COLOR = {
    Branco = cc.c3b(200, 200, 200),
    Verde  = cc.c3b(120, 220, 120),
    Azul   = cc.c3b(120, 180, 255),
    Roxo   = cc.c3b(210, 150, 255),
}

-- letra C/B/A/S mostrada num canto do retrato -- FONTE ÚNICA em
-- CharacterData.RARITY_LETTER (reveal, cards, galeria e roster leem daqui)
M.RARITY_LETTER = require("app.logic.CharacterData").RARITY_LETTER

function M.rarityColor(name)
    return M.RARITY_COLOR[name] or cc.c3b(255, 255, 255)
end

-- Nomes completos continuam nos dados e nas telas de detalhe. Em cards e na
-- formacao da HUD, usamos uma forma curta para impedir que o texto invada o
-- personagem vizinho. Os aliases cobrem sobrenomes canonicos mais longos; o
-- fallback remove apenas o sufixo de skin entre parenteses.
local COMPACT_CHARACTER_NAMES = {
    ["Monkey D. Luffy"] = "Luffy",
    ["Roronoa Zoro"] = "Zoro",
    ["Portgas D. Ace"] = "Ace",
    ["Nico Robin"] = "Robin",
    ["Vinsmoke Sanji"] = "Sanji",
    ["Naruto Uzumaki"] = "Naruto",
    ["Sasuke Uchiha"] = "Sasuke",
    ["Sakura Haruno"] = "Sakura",
    ["Kakashi Hatake"] = "Kakashi",
    ["Itachi Uchiha"] = "Itachi",
    ["Hinata Hyuga"] = "Hinata",
    ["Madara Uchiha"] = "Madara",
    ["Kisame Hoshigaki"] = "Kisame",
    ["Satoru Gojo"] = "Gojo",
    ["Ryomen Sukuna"] = "Sukuna",
}

function M.compactCharacterName(character)
    local value
    if type(character) == "table" then
        value = character.baseCharacter or character.name
    else
        value = character
    end
    value = tostring(value or "Personagem")
    value = value:gsub("%s*%b()%s*$", "")
    return COMPACT_CHARACTER_NAMES[value] or value
end

function M.toC4F(c)
    return cc.c4f(c.r / 255, c.g / 255, c.b / 255, 1)
end

-- ============================================================
-- Paleta amostrada diretamente de tres menus 1920x1080 de Hi-Fi RUSH.
-- Nao sao aproximacoes de tendencia: sao os tons dominantes recorrentes nos
-- pixels das telas Main Menu, Pause e Skill Store usadas como referencia.
M.HIFI_RED       = cc.c3b(212, 57, 55)   -- #D43937
M.HIFI_YELLOW    = cc.c3b(255, 208, 0)   -- #FFD000
M.MANGA_GOLD     = cc.c3b(200, 170, 85)  -- #C8AA55, navegacao sobre fundos P&B
M.MANGA_DISABLED = cc.c3b(142, 137, 124) -- #8E897C
M.HIFI_BLACK     = cc.c3b(0, 0, 0)       -- #000000
M.HIFI_WHITE     = cc.c3b(255, 255, 255) -- #FFFFFF
M.HIFI_DARK      = cc.c3b(51, 50, 52)    -- #333234
M.HIFI_SLATE     = cc.c3b(73, 98, 130)   -- #496282

function M.withAlpha(color, alpha)
    return cc.c4b(color.r, color.g, color.b, alpha or 255)
end

-- Padrão neutro: painel/placa BRANCA com borda PRETA forte.
-- Para containers, molduras e placas NEUTRAS desenhados por código (sem PNG).
-- NAO usar em: dim de fundo, toasts, barras de progresso, faixas de texto,
-- nem nos botoes de ACAO/estado que dependem de cor (dourado/verde/vermelho).
-- ============================================================
M.CREAM = cc.c4b(255, 255, 255, 246)
M.INK   = cc.c4f(0, 0, 0, 1)
M.INK_TEXT = M.HIFI_DARK

-- Text created over a white panel must always use a dark color.
local CREAM_REGIONS = setmetatable({}, { __mode = "k" })

local function colorForPosition(parent, x, y, requested)
    local regions = CREAM_REGIONS[parent]
    if regions then
        for i = #regions, 1, -1 do
            local r = regions[i]
            if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
                return M.HIFI_BLACK
            end
        end
    end
    return requested or M.HIFI_WHITE
end

function M.blackBorder(parent, x, y, w, h, z)
    local d = cc.DrawNode:create()
    d:drawRect(cc.p(x, y), cc.p(x + w, y + h), M.INK)
    d:drawRect(cc.p(x + 1, y + 1), cc.p(x + w - 1, y + h - 1), M.INK)
    parent:addChild(d, z or 0)
    return d
end

function M.creamPanel(parent, x, y, w, h, z)
    z = z or 0
    local fill = cc.LayerColor:create(M.CREAM, w, h)
    fill:setPosition(x, y)
    parent:addChild(fill, z)
    M.blackBorder(parent, x, y, w, h, z)
    local regions = CREAM_REGIONS[parent]
    if not regions then
        regions = {}
        CREAM_REGIONS[parent] = regions
    end
    regions[#regions + 1] = { x = x, y = y, w = w, h = h }
    return fill
end

-- Painel editorial usado nas telas de menu. Mantem a caixa branca do projeto,
-- mas acrescenta profundidade, dupla borda e um pequeno acento de cor sem
-- depender de um PNG de tamanho fixo. `opts.title` cria uma faixa superior.
function M.mangaPanel(parent, x, y, w, h, opts)
    opts = opts or {}
    local z = opts.z or 0
    local shadow = cc.LayerColor:create(cc.c4b(0, 0, 0, opts.shadowAlpha or 118), w, h)
    shadow:setPosition(x + (opts.shadowX or 6), y - (opts.shadowY or 6))
    parent:addChild(shadow, z)

    local fill = cc.LayerColor:create(opts.fill or M.CREAM, w, h)
    fill:setPosition(x, y)
    parent:addChild(fill, z + 1)
    M.blackBorder(parent, x, y, w, h, z + 2)

    local inner = cc.DrawNode:create()
    inner:drawRect(cc.p(x + 4, y + 4), cc.p(x + w - 4, y + h - 4),
        cc.c4f(0, 0, 0, opts.innerAlpha or 0.34))
    parent:addChild(inner, z + 2)

    local regions = CREAM_REGIONS[parent]
    if not regions then
        regions = {}
        CREAM_REGIONS[parent] = regions
    end
    regions[#regions + 1] = { x = x, y = y, w = w, h = h }

    if opts.title then
        local bandH = opts.titleHeight or 30
        local band = cc.LayerColor:create(opts.bandColor or cc.c4b(20, 20, 20, 248),
            w - 8, bandH)
        band:setPosition(x + 4, y + h - bandH - 4)
        parent:addChild(band, z + 3)
        local accent = cc.LayerColor:create(opts.accent or cc.c4b(255, 208, 0, 255),
            opts.accentWidth or 7, bandH)
        accent:setPosition(x + 4, y + h - bandH - 4)
        parent:addChild(accent, z + 4)
        -- A faixa e escura, portanto nao deve herdar a cor automatica das
        -- regioes creme registradas pelo painel.
        local title = Fonts.createBodyLabel(string.upper(opts.title), opts.titleSize or 12, true)
        title:setAnchorPoint(0, 0.5)
        title:setPosition(x + 20, y + h - bandH / 2 - 4)
        title:setColor(opts.titleColor or M.HIFI_WHITE)
        parent:addChild(title, z + 5)
    end
    return fill
end

-- Faixa curta para separar secoes dentro de paineis longos. A linha amarela
-- funciona como guia de leitura e evita titulos soltos sobre fundos detalhados.
function M.sectionBand(parent, x, y, w, text, opts)
    opts = opts or {}
    local z = opts.z or 2
    local h = opts.h or 28
    local band = cc.LayerColor:create(opts.fill or cc.c4b(20, 20, 20, 238), w, h)
    band:setPosition(x, y - h / 2)
    parent:addChild(band, z)
    local accent = cc.LayerColor:create(opts.accent or cc.c4b(255, 208, 0, 255), 6, h)
    accent:setPosition(x, y - h / 2)
    parent:addChild(accent, z + 1)
    local title = Fonts.createBodyLabel(string.upper(text or ""), opts.size or 11, true)
    title:setAnchorPoint(0, 0.5)
    title:setPosition(x + 17, y)
    title:setColor(opts.color or M.HIFI_WHITE)
    parent:addChild(title, z + 2)
    return band
end

-- Botao redimensionavel com hitbox e rotulo consistentes. O asset continua
-- sendo o mesmo do prototipo; a funcao resolve escala, cor, texto e bloqueio.
function M.actionButton(parent, text, x, y, w, h, onClick, opts)
    opts = opts or {}
    local asset = opts.asset or (opts.secondary and "ui_button_small.png"
        or "ui_button_premium_wide.png")
    local button = cc.MenuItemImage:create("hud/" .. asset, "hud/" .. asset)
    if opts.tint then button:setColor(opts.tint) end
    M.fitNode(button, w or 180, h or 44)
    if opts.enabled == false then
        button:setEnabled(false)
        button:setColor(M.MANGA_DISABLED)
        button:setOpacity(190)
    else
        button:onClicked(function()
            M.playClick()
            if onClick then onClick() end
        end)
    end
    cc.Menu:create(button):move(x, y):addTo(parent, opts.z or 5)
    local color = opts.textColor or (opts.secondary and M.HIFI_WHITE or M.HIFI_BLACK)
    local label = Fonts.createBodyLabel(string.upper(text or ""), opts.size or 12, true)
    label:setPosition(x, y)
    label:setColor(color)
    parent:addChild(label, (opts.z or 5) + 1)
    return button, label
end

function M.circleBackdrop(parent, x, y, radius, fillColor, borderColor, z)
    local d = cc.DrawNode:create()
    d:drawDot(cc.p(0, 0), radius, fillColor or cc.c4f(0.03, 0.03, 0.04, 0.86))
    if borderColor then
        d:drawCircle(cc.p(0, 0), radius, 0, 40, false, borderColor)
    end
    d:setPosition(x, y)
    parent:addChild(d, z or 0)
    return d
end

-- Recorte retangular para artes que precisam preencher cards sem invadir a
-- moldura. O node usa coordenadas locais: filhos devem ser posicionados entre
-- (0, 0) e (w, h). Mantem a proporcao da arte e permite um leve zoom seguro.
function M.rectClip(parent, x, y, w, h, z)
    local stencil = cc.DrawNode:create()
    stencil:drawSolidRect(cc.p(0, 0), cc.p(w, h), cc.c4f(1, 1, 1, 1))
    local clip = cc.ClippingNode:create()
    clip:setStencil(stencil)
    clip:setInverted(false)
    clip:setPosition(x, y)
    parent:addChild(clip, z or 0)
    return clip
end

-- ============================================================
-- Texto e ícones
-- ============================================================
-- alignX: "left" ancora a esquerda do texto em x (pra texto colado a um ícone
-- não vazar por cima dele); default centralizado.
function M.label(parent, text, x, y, size, color, alignX, weight)
    local requestedSize = size or 18
    local l = Fonts.createBodyLabel(text, requestedSize,
        weight == "semibold" or (weight == nil and requestedSize <= 13))
    if alignX == "left" then
        l:setAnchorPoint(0, 0.5)
    elseif alignX == "right" then
        l:setAnchorPoint(1, 0.5)
    end
    l:setPosition(x, y)
    l:setColor(colorForPosition(parent, x, y, color))
    parent:addChild(l)
    return l
end

function M.titleLabel(parent, text, x, y, size, color, alignX)
    local value = tostring(text or "")
    local hasNonAscii = value:find("[\128-\255]") ~= nil
    local l = hasNonAscii and Fonts.createBodyLabel(value, size or 18, true)
        or Fonts.createLabel(value, size or 18)
    if alignX == "left" then
        l:setAnchorPoint(0, 0.5)
    elseif alignX == "right" then
        l:setAnchorPoint(1, 0.5)
    end
    l:setPosition(x, y)
    l:setColor(colorForPosition(parent, x, y, color))
    parent:addChild(l)
    return l
end

function M.icon(parent, file, x, y, scale)
    local s = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then s:setScale(scale) end
    return s
end

-- ============================================================
-- Som de clique (asset real do jogo-fonte)
-- ============================================================
function M.playClick()
    audio.playSound("sounds/btn_click.mp3")
end

-- Ajusta sprites e MenuItemImage para um tamanho visual exato. Isso evita
-- depender da resolucao nativa do PNG, que pode mudar entre assets importados.
function M.fitNode(node, width, height)
    local size = node:getContentSize()
    node:setScaleX(width / math.max(1, size.width))
    node:setScaleY(height / math.max(1, size.height))
    return node
end

-- ============================================================
-- Toast: aviso central que some sozinho. opts = { w, h, duration, size }
-- Fecha o toast anterior na hora (cliques rápidos não empilham vários).
-- ============================================================
function M.toast(parent, text, opts)
    opts = opts or {}
    local w = opts.w or 360
    local h = opts.h or 60
    local duration = opts.duration or 1.3
    local size = opts.size or 18
    local cx, cy = display.cx, display.cy

    if parent._activeToast then
        parent._activeToast.bg:stopAllActions()
        parent._activeToast.label:stopAllActions()
        parent._activeToast.bg:removeFromParent()
        parent._activeToast.label:removeFromParent()
        parent._activeToast = nil
    end

    local bg = cc.LayerColor:create(cc.c4b(20, 20, 30, 210), w, h)
    bg:setPosition(cx - w / 2, cy - h / 2)
    parent:addChild(bg, M.LAYER.ETIQUETA)
    local l = Fonts.createBodyLabel(text, size, true)
    l:setPosition(cx, cy)
    parent:addChild(l, M.LAYER.ETIQUETA_TEXTO)
    parent._activeToast = { bg = bg, label = l }

    local fadeOut = cc.Sequence:create(
        cc.DelayTime:create(duration),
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

-- Modal bloqueante para qualquer gasto que precise de consentimento explicito.
function M.confirm(parent, message, onConfirm, opts)
    opts = opts or {}
    if parent._activeConfirm then return false end

    local root = cc.Node:create()
    parent:addChild(root, M.LAYER.MODAL)
    parent._activeConfirm = root

    local blocker = cc.LayerColor:create(cc.c4b(5, 7, 12, 205), display.width, display.height)
    blocker:setPosition(display.left, display.bottom)
    blocker:onTouch(function() return true end)
    root:addChild(blocker)

    local w, h = opts.w or 500, opts.h or 190
    local x, y = display.cx - w / 2, display.cy - h / 2
    M.creamPanel(root, x, y, w, h, 1)
    M.titleLabel(root, opts.title or "CONFIRMAR GASTO", display.cx, y + h - 38,
        20, cc.c3b(35, 30, 24)):setLocalZOrder(3)
    M.label(root, message, display.cx, y + h - 86, 15, cc.c3b(55, 48, 40))
        :setLocalZOrder(3)

    local function close()
        if parent._activeConfirm == root then parent._activeConfirm = nil end
        root:removeFromParent()
    end

    local cancel = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() M.playClick(); close() end)
    M.fitNode(cancel, 170, 46)
    cc.Menu:create(cancel):move(display.cx - 105, y + 42):addTo(root, 3)
    M.label(root, "CANCELAR", display.cx - 105, y + 42, 14, cc.c3b(255, 255, 255))
        :setLocalZOrder(4)

    local accept = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function()
            M.playClick()
            close()
            if onConfirm then onConfirm() end
        end)
    M.fitNode(accept, 170, 46)
    cc.Menu:create(accept):move(display.cx + 105, y + 42):addTo(root, 3)
    M.label(root, "CONFIRMAR", display.cx + 105, y + 42, 14, cc.c3b(255, 255, 255))
        :setLocalZOrder(4)
    return true
end

-- Consome tentativa gratis imediatamente. Quando a proxima tentativa for paga,
-- abre o modal e repete a acao somente depois da confirmacao.
function M.requestEventAttempt(parent, shared, Events, key, confirmedPaid, retry, insufficientText)
    local ok, _, reason, cost = Events.spendAttempt(shared, key, confirmedPaid)
    if ok then return true end
    if reason == "confirmation_required" then
        M.confirm(parent, "Gastar " .. cost .. " diamantes nesta tentativa?", retry)
    elseif reason == "attempt_pending" then
        M.toast(parent, "Finalize a tentativa atual primeiro")
    else
        M.toast(parent, insufficientText or "Diamantes insuficientes")
    end
    return false
end

-- ============================================================
-- "Respiração" de um sprite em destaque: pulso de escala em loop (sem
-- esqueleto/sprite-sheet, só tween). `phase` desfasa pra não pulsarem juntos.
-- ============================================================
function M.breathe(sprite, baseScale, phase)
    baseScale = baseScale or sprite:getScale()
    local period = 1.7 + (phase or 0)
    sprite:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.ScaleTo:create(period, baseScale * 1.03)),
        cc.EaseSineInOut:create(cc.ScaleTo:create(period, baseScale))
    )))
end

-- Movimento ocioso usado pelos personagens de corpo inteiro da HUD principal.
-- Mantido aqui para que outras telas reproduzam exatamente escala e balanco.
function M.animateMainHudFigure(sprite, baseScale, phase)
    phase = phase or 0
    M.breathe(sprite, baseScale, phase)
    local period = 1.7 + phase
    sprite:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.MoveBy:create(period, cc.p(0, 4))),
        cc.EaseSineInOut:create(cc.MoveBy:create(period, cc.p(0, -4)))
    )))
end

-- ============================================================
-- Idle dedicada da HUD principal (pacote 2026-07-17). Em vez do respiro de
-- escala + balanço barato, cicla em loop os 6 quadros de personalidade
-- (03_HUD_MAIN) para os personagens que possuem a folha dedicada. Quem não tem
-- continua usando animateMainHudFigure (scale-and-bob) como fallback.
-- ============================================================
-- Troca para o quadro `i` compensando o ponto onde a IA o desenhou. Cada quadro
-- da folha foi gerado separadamente, então a figura aparece num lugar/tamanho um
-- pouco diferente em cada um -- medido em até 298 px de deriva horizontal. O bbox
-- da união ancora o CONJUNTO, mas não corrige quadro a quadro, então sem esse
-- deslocamento o personagem anda de lado durante o loop (era a real causa da
-- falta de fluidez; nenhum frameDelay conserta salto de posição).
-- Os offsets vêm de tools/fix_hud_idle_alignment.py (correlação de fase).
local function hudIdleFrameStep(sprite, st, i)
    local rel = string.format("animations/%s/hud_main/frame_%02d.png", st.data.slug, i)
    local o = (st.data.off or {})[i] or { 0, 0 }
    local dx, dy = (o[1] or 0) * st.scale, (o[2] or 0) * st.scale
    -- espelhado: o conteúdo inverte, então a correção horizontal troca de sinal
    if st.mirrored then dx = -dx end
    return cc.CallFunc:create(function()
        sprite:setTexture("hud/" .. rel)
        -- y do PNG cresce para baixo; o do engine, para cima
        sprite:setPosition(st.baseX + dx, st.baseY - dy)
    end)
end

-- Cicla em ping-pong SÓ os quadros de pose calma (data.idle). Os dramáticos
-- ficam de fora: cortar seco de "parado" para "tornado de fogo" nunca fica
-- fluido. O caminho é montado sem o prefixo "hud/" no literal (igual ao
-- combate) para não confundir o validador de assets.
function M.animateHudIdleFrames(sprite)
    local st = sprite.hudIdle
    if not st then return end
    local list = st.data.idle
    if not list or #list == 0 then list = { 1 } end
    local order = {}
    for _, i in ipairs(list) do order[#order + 1] = i end
    for k = #list - 1, 2, -1 do order[#order + 1] = list[k] end
    local actions = {}
    for _, i in ipairs(order) do
        actions[#actions + 1] = hudIdleFrameStep(sprite, st, i)
        actions[#actions + 1] = cc.DelayTime:create(st.data.frameDelay or 0.24)
    end
    if #actions == 0 then return end
    sprite:runAction(cc.RepeatForever:create(cc.Sequence:create(unpack(actions))))
end

-- Reação ao toque: toca uma vez os quadros dramáticos (data.react -- chama na
-- mão, tornado, pose apontando) e devolve o personagem para a idle. É assim que
-- gacha usa arte de pose especial: reação disparada, não loop ocioso.
-- Devolve false quando o personagem não tem quadro dramático.
function M.playHudIdleReaction(sprite)
    local st = sprite.hudIdle
    if not st then return false end
    local react = st.data.react
    if not react or #react == 0 then return false end
    sprite:stopAllActions()
    local actions = {}
    for _, i in ipairs(react) do
        actions[#actions + 1] = hudIdleFrameStep(sprite, st, i)
        actions[#actions + 1] = cc.DelayTime:create(st.data.frameDelay or 0.24)
    end
    actions[#actions + 1] = cc.CallFunc:create(function()
        M.animateHudIdleFrames(sprite)
    end)
    sprite:runAction(cc.Sequence:create(unpack(actions)))
    return true
end

-- ============================================================
-- Idle por RIG de recorte (protótipo 2026-07-23) -- ver app/rig_data.lua.
-- Move a arte em vez de trocar bitmap: cada faixa gira ~1° em torno da própria
-- base e o engine interpola a cada frame de render. Por isso fica fluido com
-- POUCO movimento; a folha de 6 quadros nunca ficaria, porque corte seco entre
-- desenhos distantes não tem intermediário nenhum.
-- ============================================================
-- Amplitudes calibradas medindo o deslocamento da CABEÇA numa figura de 250 px:
-- com SWAY 0.9 ela andava 5.7 px e era imperceptível; com 3.0 anda ~19 px, que
-- lê como respiração sem virar dança. O teto é a formação de buraco na emenda
-- das faixas -- com a sobreposição de 18% do corte, 3.0 dá só 0.17% de buraco
-- interno, então dá pra subir mais se quiser. Aumentar aqui é seguro; se passar
-- de ~4.5 as emendas começam a aparecer.
local RIG_PERIOD = 3.4   -- período do respiro, em segundos
local RIG_SWAY   = 3.0   -- amplitude do balanço, em graus (multiplica o gain)
local RIG_BREATH = 0.045 -- quanto o peito estica ao inspirar (4.5%)

-- Oscila a rotação entre +amp e -amp. EaseSineInOut aproxima a senoide; o delay
-- inicial é o que desencontra as faixas -- se todas virassem juntas o corpo
-- pareceria uma peça rígida balançando.
local function rigOscillate(node, amp, period, delay)
    if math.abs(amp) < 0.01 then return end
    local half = period / 2
    local loop = cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.RotateTo:create(half, amp)),
        cc.EaseSineInOut:create(cc.RotateTo:create(half, -amp))
    ))
    if delay > 0 then
        node:runAction(cc.Sequence:create(cc.DelayTime:create(delay), loop))
    else
        node:runAction(loop)
    end
end

-- Monta o rig e devolve (root, scale, larguraVisível, alturaVisível), na mesma
-- assinatura de plantFigure/plantHudIdle para os chamadores não mudarem.
-- Devolve nil se faltar camada (o chamador cai no fallback de sempre).
function M.plantHudRig(parent, data, x, feetY, targetHeight, opts)
    opts = opts or {}
    local bands = data.bands
    for _, b in ipairs(bands) do
        if not M.assetUsable(string.format("rigs/%s/%s.png", data.slug, b.name)) then
            return nil
        end
    end

    local scale = targetHeight / data.h
    if opts.maxWidth then scale = math.min(scale, opts.maxWidth / data.w) end

    -- root: origem nos PÉS, no centro horizontal da figura
    local root = cc.Node:create()
    root:setPosition(x, feetY)
    root:setScaleX(opts.mirrored and -scale or scale)
    root:setScaleY(scale)
    parent:addChild(root)

    local host, prevX, prevY = root, data.w / 2, data.h
    for _, b in ipairs(bands) do
        -- nó da faixa posicionado NO pivô, relativo ao pivô da faixa anterior;
        -- girar o nó gira em torno do pivô e leva junto tudo que está aninhado
        local node = cc.Node:create()
        node:setPosition(b.px - prevX, prevY - b.py)
        host:addChild(node)

        -- nó do DESENHO desta faixa, separado do nó de articulação. Escalar aqui
        -- afeta só esta faixa; escalar o `node` afetaria todas as faixas de cima,
        -- porque elas são filhas dele. Foi exatamente esse o bug do respiro: o
        -- ScaleTo ia no `node` do peito e esticava a CABEÇA junto em 4.5% -- numa
        -- cabeça de ~105 px isso deformava a testa uns 5 px a cada ciclo, e rosto
        -- é o que o olho mais estranha.
        local visual = cc.Node:create()
        node:addChild(visual)

        -- a imagem é o canvas inteiro; recuar pelo pivô realinha as 6 camadas
        local sprite = display.newSprite(string.format("hud/rigs/%s/%s.png", data.slug, b.name))
        sprite:setAnchorPoint(0, 0)
        sprite:setPosition(-b.px, b.py - data.h)
        visual:addChild(sprite)

        rigOscillate(node, b.gain * RIG_SWAY, RIG_PERIOD, b.lag * RIG_PERIOD)
        if b.name == "chest" then
            -- respiro: estica só o desenho do peito, em torno do próprio pivô. A
            -- faixa da cabeça sobrepõe bem além desse pivô, então o peito cresce
            -- por baixo dela sem abrir emenda.
            local s = 1 + RIG_BREATH
            visual:runAction(cc.RepeatForever:create(cc.Sequence:create(
                cc.EaseSineInOut:create(cc.ScaleTo:create(RIG_PERIOD / 2, 1, s)),
                cc.EaseSineInOut:create(cc.ScaleTo:create(RIG_PERIOD / 2, 1, 1))
            )))
        end
        -- a próxima faixa nasce do NODE (articulação), nunca do `visual`
        host, prevX, prevY = node, b.px, b.py
    end

    -- sobe/desce do corpo inteiro, no mesmo ciclo do respiro
    local bob = targetHeight * 0.018
    root:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.MoveBy:create(RIG_PERIOD / 2, cc.p(0, bob))),
        cc.EaseSineInOut:create(cc.MoveBy:create(RIG_PERIOD / 2, cc.p(0, -bob)))
    )))

    return root, scale, data.w * scale, data.h * scale
end

-- Planta a idle pelo bbox real do personagem: os pés (base do bbox) caem em
-- feetY e a altura visível bate com targetHeight, igual às figuras estáticas.
-- Retorna nil se o quadro não existir (o chamador cai no fallback).
--
-- O bbox de hud_idle_data.lua é a UNIÃO dos 6 quadros (por isso um soco esticado
-- não faz o personagem pular de lugar entre quadros) e está em coordenadas do
-- PNG já recortado -- cada personagem tem uma largura diferente. Medir contra um
-- canvas fixo de 768x640, como era feito antes, deslocava a figura ~50 px na
-- horizontal e ~18 px na vertical em relação aos pés pedidos.
function M.plantHudIdle(parent, data, x, feetY, targetHeight, opts)
    opts = opts or {}
    local slug = data.slug
    local rel1 = string.format("animations/%s/hud_main/frame_01.png", slug)
    if not M.assetUsable(rel1) then return nil end
    local sprite = display.newSprite("hud/" .. rel1)
    sprite:setAnchorPoint(0.5, 0)
    local frameSize = sprite:getContentSize()
    local bbox = data.bbox
    local charH = math.max(1, bbox[4] - bbox[2])
    local charW = math.max(1, bbox[3] - bbox[1])
    local cx = (bbox[1] + bbox[3]) / 2
    local scale = targetHeight / charH
    if opts.maxWidth then
        scale = math.min(scale, opts.maxWidth / charW)
    end
    sprite:setScale(scale)
    -- centra o personagem em x e apoia a base do bbox em feetY
    local offX = (cx - frameSize.width / 2) * scale
    local offY = (frameSize.height - bbox[4]) * scale
    -- espelhado (time inimigo olhando para o outro lado): a ancora e o CENTRO do
    -- canvas, nao o centro do personagem, entao o deslocamento troca de sinal --
    -- sem isso a figura espelhada sai do lugar em vez de so virar.
    if opts.mirrored then
        sprite:setScaleX(-scale)
        offX = -offX
    end
    local baseX, baseY = x - offX, feetY - offY
    sprite:setPosition(baseX, baseY)
    parent:addChild(sprite)
    -- estado guardado no próprio sprite: a reação ao toque precisa da mesma
    -- posição-base e escala para recolocar cada quadro no lugar certo
    sprite.hudIdle = {
        data = data, baseX = baseX, baseY = baseY,
        scale = scale, mirrored = opts.mirrored,
    }
    M.animateHudIdleFrames(sprite)
    return sprite, scale, charW * scale, charH * scale
end

-- ============================================================
-- Fundo esticado na tela toda + top-bar com gradiente
-- ============================================================
function M.background(scene, file)
    local W, H = display.width, display.height
    local bg = display.newSprite("hud/" .. file):addTo(scene)
    bg:setPosition(display.cx, display.cy)
    local sz = bg:getContentSize()
    bg:setScaleX(W / sz.width)
    bg:setScaleY(H / sz.height)
    return bg
end

function M.dim(scene, alpha)
    local d = cc.LayerColor:create(cc.c4b(5, 8, 15, alpha or 150), display.width, display.height)
    d:setPosition(display.left, display.bottom)
    scene:addChild(d)
    return d
end

-- Manga-like page transition, scoped to scenes that opt in.
function M.pageTurnTransition(duration, backwards)
    return "PAGETURN", duration or 0.46, backwards or false
end

function M.enterPageScene(scene, sceneName, backwards)
    local transition, time, more = M.pageTurnTransition(nil, backwards)
    return scene:getApp():enterScene(sceneName, transition, time, more)
end

function M.topBar(scene, heightPx, titleText)
    local W = display.width
    local barH = heightPx or 90
    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(display.cx, display.top)
    local sz = topBar:getContentSize()
    topBar:setScaleX(W / sz.width)
    topBar:setScaleY(barH / sz.height)
    -- o PNG é transparente no topo e preto opaco na base; sem o flip ele
    -- rendia uma faixa preta com corte seco na altura heightPx (visível em
    -- fundo claro). Invertido: escuro no topo (atrás do título) sumindo suave.
    topBar:setFlippedY(true)
    scene:addChild(topBar)
    if titleText then
        local titleY = display.top - math.min(30, barH * 0.34)
        local shadow = M.titleLabel(scene, titleText, display.cx + 2, titleY - 2, 28,
            M.HIFI_BLACK)
        shadow:setOpacity(210)
        shadow:setLocalZOrder(2)
        local title = M.titleLabel(scene, titleText, display.cx, titleY, 28, M.HIFI_YELLOW)
        title:setLocalZOrder(3)

        local accentW = math.min(W * 0.18, 180)
        local line = cc.DrawNode:create()
        line:drawSegment(cc.p(display.cx - accentW, titleY - 25),
            cc.p(display.cx + accentW, titleY - 25), 1.2,
            cc.c4f(1, 0.82, 0, 0.82))
        line:drawSegment(cc.p(display.cx - accentW - 18, titleY - 25),
            cc.p(display.cx - accentW - 5, titleY - 25), 2.2,
            cc.c4f(1, 1, 1, 0.72))
        line:drawSegment(cc.p(display.cx + accentW + 5, titleY - 25),
            cc.p(display.cx + accentW + 18, titleY - 25), 2.2,
            cc.c4f(1, 1, 1, 0.72))
        scene:addChild(line, 2)
    end
    return topBar
end

-- botão de voltar padrão (canto superior esquerdo)
function M.backButton(scene, onClick)
    local x, y = display.left + 42, display.top - 34
    local glyph = cc.DrawNode:create()
    glyph:drawDot(cc.p(0, 0), 27, cc.c4f(0.02, 0.025, 0.035, 0.78))
    glyph:drawCircle(cc.p(0, 0), 26, 0, 48, false, cc.c4f(0.96, 0.96, 0.96, 0.96))
    glyph:drawSegment(cc.p(8, 0), cc.p(-8, 0), 2.2, cc.c4f(1, 1, 1, 1))
    glyph:drawSegment(cc.p(-8, 0), cc.p(1, 9), 2.2, cc.c4f(1, 1, 1, 1))
    glyph:drawSegment(cc.p(-8, 0), cc.p(1, -9), 2.2, cc.c4f(1, 1, 1, 1))
    glyph:drawSegment(cc.p(-17, -19), cc.p(17, -19), 1.4,
        cc.c4f(1, 0.82, 0, 0.88))
    glyph:setPosition(x, y)
    scene:addChild(glyph, 90)

    local btn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    btn:setOpacity(0)
    btn:setScaleX(56 / 130)
    btn:setScaleY(56 / 110)
    btn:onClicked(function()
        M.playClick()
        if onClick then onClick() else scene:getApp():enterScene("MainScene") end
    end)
    cc.Menu:create(btn):move(x, y):addTo(scene, 91)
    return btn
end

-- ============================================================
-- Planta uma figura de personagem "pelos PÉS" -- o coração da correção de
-- proporção. Ancora a base da imagem em (x, feetY) e escala pra uma ALTURA-ALVO
-- ÚNICA na tela (targetHeight). Assim qualquer PNG novo, de qualquer dimensão,
-- entra proporcional só pondo o nome do arquivo -- desde que seja um recorte de
-- corpo inteiro com fundo transparente (o padrão do pipeline rembg do projeto).
--
-- opts:
--   maxWidth    -> teto de largura na tela (rede de segurança p/ arte muito
--                  mais larga que alta não invadir o vizinho). Se bater, a
--                  figura fica menor que targetHeight (proporção preservada).
--   maxWidthMode="clip" -> mantém a altura em poses verticais e recorta só o
--                  excesso lateral. Poses horizontais ainda são reduzidas.
--   heightScale -> multiplicador fino por personagem (default 1.0). Só mexer
--                  se um personagem específico ficar grande/pequeno demais.
--   feetInset   -> fração (0-1) da altura da imagem que é espaço vazio ABAIXO
--                  dos pés reais; empurra a figura pra baixo pra os pés
--                  tocarem feetY (default 0 = pés no fundo da imagem).
-- Retorna: sprite, escalaAplicada, larguraNaTela, alturaNaTela
-- ============================================================
function M.plantFigure(parent, file, x, feetY, targetHeight, opts)
    opts = opts or {}
    -- asset faltando/corrompido cai na silhueta em vez de travar
    local usable = M.assetUsable(file)
    local actualFile = usable and file or (opts.fallback or "roster_silhouette.png")
    local sprite = display.newSprite("hud/" .. actualFile)
    local sz = sprite:getContentSize()
    local bounds = ART_BOUNDS[opts.boundsFile or actualFile]
    local visibleW = bounds and bounds.w or sz.width
    local visibleH = bounds and bounds.h or sz.height
    sprite:setAnchorPoint(bounds and bounds.ax or 0.5, bounds and bounds.ay or 0)

    local scale = targetHeight * (opts.heightScale or 1.0) / visibleH
    local visibleAspect = visibleH / math.max(1, visibleW)
    local shouldClip = opts.maxWidth and opts.maxWidthMode == "clip"
        and visibleW * scale > opts.maxWidth
        and visibleAspect >= (opts.clipAspectMin or 0.9)
    if opts.maxWidth and not shouldClip then
        scale = math.min(scale, opts.maxWidth / visibleW)
    end
    sprite:setScale(scale)
    -- aqui a ancora ja e o centro VISIVEL da arte (art_bounds.ax), entao virar o
    -- sinal do scaleX espelha em torno do proprio personagem, sem deslocamento.
    if opts.mirrored then sprite:setScaleX(-scale) end

    local inset = (opts.feetInset or 0) * sz.height * scale
    local renderedW, renderedH = visibleW * scale, visibleH * scale
    if shouldClip then
        local padY = 8
        local clip = M.rectClip(parent, x - opts.maxWidth / 2, feetY - padY,
            opts.maxWidth, renderedH + padY * 2)
        sprite:setPosition(opts.maxWidth / 2, padY - inset)
        clip:addChild(sprite)
        return sprite, scale, opts.maxWidth, renderedH, clip
    end

    sprite:setPosition(x, feetY - inset)
    parent:addChild(sprite)
    return sprite, scale, renderedW, renderedH
end

-- ============================================================
-- SUSPENSE DO PULL (orbes) -- o que roda ANTES do reveal.
--
-- Ideia: o resultado do gacha ja esta decidido quando esta funcao roda; ela so
-- ENTREGA esse resultado devagar, escalonando o "tell". Cada orbe nasce neutro,
-- gira, e so entao assenta na cor da raridade. Duas regras de apresentacao:
--
--  1) ORDEM: os orbes assentam do pior pro melhor, entao o melhor puxe e sempre
--     o ultimo a abrir -- a tensao sobe em vez de acabar no primeiro orbe.
--  2) QUASE-GANHOU: um orbe comum pode piscar DOURADO antes de esfriar pra cor
--     real. E puramente visual: nao altera o resultado, que ja foi sorteado.
--     So orbe comum recebe o falso alarme (piscar dourado num orbe que JA e roxo
--     nao seria quase-ganhou, seria spoiler).
--
-- Sempre pulavel no toque -- animacao longa e obrigatoria vira irritacao quando
-- o jogador puxa dez vezes seguidas.
-- ============================================================
M.ORB_COLOR = {
    [0] = cc.c3b(232, 232, 238),   -- Branco
    [1] = cc.c3b(120, 220, 140),   -- Verde
    [2] = cc.c3b(90, 170, 255),    -- Azul
    [3] = cc.c3b(205, 125, 255),   -- Roxo
}
M.ORB_GOLD = cc.c3b(255, 205, 70)
M.ORB_NEUTRO = cc.c3b(150, 150, 165)

-- chance de um orbe COMUM dar o falso alarme dourado, e teto por puxada (sem
-- teto, um x10 vira sete sustos seguidos e o efeito perde a graca)
M.NEAR_MISS_CHANCE = 0.30
M.NEAR_MISS_MAX = 2

local function orbNode(parent, x, y, raio, z)
    local no = cc.Node:create()
    no:setPosition(x, y)
    parent:addChild(no, z or 5)

    local haloExterno = display.newSprite("hud/glow_sparkle.png")
    haloExterno:setScale(raio / 18)
    haloExterno:setColor(M.ORB_NEUTRO)
    haloExterno:setOpacity(0)
    haloExterno:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    no:addChild(haloExterno, 0)

    local halo = display.newSprite("hud/glow_sparkle.png")
    halo:setScale(raio / 27)
    halo:setColor(M.ORB_NEUTRO)
    halo:setOpacity(0)
    halo:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    no:addChild(halo, 1)

    local borda = cc.DrawNode:create()
    borda:drawDot(cc.p(0, 0), raio + 4, cc.c4f(0.12, 0.13, 0.18, 0.98))
    no:addChild(borda, 2)

    local nucleo = cc.DrawNode:create()
    nucleo:drawDot(cc.p(0, 0), raio, cc.c4f(
        M.ORB_NEUTRO.r / 255, M.ORB_NEUTRO.g / 255, M.ORB_NEUTRO.b / 255, 0.98))
    no:addChild(nucleo, 3)

    local reflexo = cc.DrawNode:create()
    reflexo:drawDot(cc.p(-raio * 0.28, raio * 0.30), math.max(3, raio * 0.16),
        cc.c4f(1, 1, 1, 0.78))
    no:addChild(reflexo, 4)

    no.haloExterno, no.halo, no.borda = haloExterno, halo, borda
    no.nucleo, no.reflexo, no.raio = nucleo, reflexo, raio
    no:setScale(0)
    return no
end

local function pintarOrbe(no, cor, forca, rarityCode)
    rarityCode = rarityCode or 0

    -- DrawNode grava a cor nos vertices no momento do drawDot. setColor apenas
    -- tingia o node em algumas builds e deixava os orbes visualmente brancos.
    no.nucleo:clear()
    no.nucleo:drawDot(cc.p(0, 0), no.raio,
        cc.c4f(cor.r / 255, cor.g / 255, cor.b / 255, 0.98))
    no.halo:setColor(cor)
    no.haloExterno:setColor(rarityCode >= 3 and M.ORB_GOLD or cor)
    no.halo:stopAllActions()
    no.haloExterno:stopAllActions()

    local intensidade = forca or (110 + rarityCode * 38)
    no.halo:runAction(cc.FadeTo:create(0.18, intensidade))
    no.haloExterno:runAction(cc.FadeTo:create(0.22,
        rarityCode >= 3 and 205 or (rarityCode >= 2 and 112 or 38)))

    if rarityCode >= 2 then
        local lowScale = no.raio / (rarityCode >= 3 and 19 or 21)
        local highScale = no.raio / (rarityCode >= 3 and 14 or 17)
        no.haloExterno:setScale(lowScale)
        no.haloExterno:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.Spawn:create(
                cc.EaseSineInOut:create(cc.ScaleTo:create(0.44, highScale)),
                cc.FadeTo:create(0.44, rarityCode >= 3 and 245 or 168)
            ),
            cc.Spawn:create(
                cc.EaseSineInOut:create(cc.ScaleTo:create(0.58, lowScale)),
                cc.FadeTo:create(0.58, rarityCode >= 3 and 155 or 88)
            )
        )))
    end
end

function M.pullSuspense(scene, results, opts)
    opts = opts or {}
    local terminar = opts.onDone or function() end
    if not results or #results == 0 then terminar(); return end

    local W, H = display.width, display.height
    local root = cc.Node:create()
    root:setCascadeOpacityEnabled(true)
    scene:addChild(root, M.LAYER.MODAL_ALTO)

    local dim = cc.LayerColor:create(cc.c4b(6, 6, 12, 225), W, H)
    dim:setPosition(display.left, display.bottom)
    root:addChild(dim)

    -- ordem de abertura: pior -> melhor (o melhor fica pro fim)
    local ordem = {}
    for i, r in ipairs(results) do ordem[i] = { idx = i, r = r } end
    table.sort(ordem, function(a, b)
        local ra = a.r.character.rarityCode or 0
        local rb = b.r.character.rarityCode or 0
        if ra ~= rb then return ra < rb end
        return a.idx < b.idx
    end)

    -- posicoes: 1 orbe grande no centro, ou grade de ate 5 colunas
    local n = #ordem
    local raio = n == 1 and 54 or 26
    local colunas = n == 1 and 1 or math.min(5, n)
    local linhas = math.ceil(n / colunas)
    local passoX, passoY = 104, 96
    local baseX = display.cx - passoX * (colunas - 1) / 2
    local baseY = display.cy + passoY * (linhas - 1) / 2

    local orbes = {}
    for pos, item in ipairs(ordem) do
        local col = (pos - 1) % colunas
        local lin = math.floor((pos - 1) / colunas)
        orbes[pos] = orbNode(root, baseX + col * passoX, baseY - lin * passoY, raio)
    end

    M.label(root, n == 1 and "INVOCANDO..." or ("INVOCANDO x" .. n),
        display.cx, display.top - H * 0.14, 18, M.HIFI_YELLOW)
    local dica = M.label(root, "toque para pular", display.cx, display.bottom + H * 0.10,
        11, cc.c3b(150, 150, 160))
    dica:setOpacity(160)

    -- sorteia quais orbes comuns levam o falso alarme
    local quaseGanhou, usados = {}, 0
    for pos, item in ipairs(ordem) do
        local rc = item.r.character.rarityCode or 0
        if rc < 2 and usados < M.NEAR_MISS_MAX and math.random() < M.NEAR_MISS_CHANCE then
            quaseGanhou[pos] = true
            usados = usados + 1
        end
    end

    local acoes = {}
    local t = 0.0
    local function em(tempo, fn)
        acoes[#acoes + 1] = { t = tempo, fn = fn }
    end

    -- fase 1: os orbes nascem
    for pos = 1, n do
        local o = orbes[pos]
        em(t, function()
            o:runAction(cc.EaseBackOut:create(cc.ScaleTo:create(0.22, 1)))
            o.halo:runAction(cc.FadeTo:create(0.22, 90))
            o.nucleo:runAction(cc.RepeatForever:create(cc.Sequence:create(
                cc.EaseSineInOut:create(cc.ScaleTo:create(0.45, 1.12)),
                cc.EaseSineInOut:create(cc.ScaleTo:create(0.45, 1.0)))))
        end)
        t = t + (n == 1 and 0.0 or 0.07)
    end
    t = t + 0.45

    -- fase 2: cada orbe assenta na cor real (com o falso alarme quando cabe)
    for pos = 1, n do
        local o = orbes[pos]
        local rc = ordem[pos].r.character.rarityCode or 0
        local cor = M.ORB_COLOR[rc] or M.ORB_COLOR[0]

        if quaseGanhou[pos] then
            em(t, function()
                audio.playSound("sounds/sfx_recruit_pull.mp3")
                pintarOrbe(o, M.ORB_GOLD, 235, 3)
                o:runAction(cc.EaseSineOut:create(cc.ScaleTo:create(0.20, 1.45)))
            end)
            t = t + 0.55                       -- segura a esperanca
            em(t, function()                   -- ...e esfria pra cor real
                pintarOrbe(o, cor, 150, rc)
                o:runAction(cc.EaseSineIn:create(cc.ScaleTo:create(0.28, 1.0)))
            end)
            t = t + 0.34
        else
            em(t, function()
                pintarOrbe(o, cor, rc >= 2 and 225 or 150, rc)
                if rc >= 2 then
                    audio.playSound("sounds/sfx_recruit_rare.mp3")
                    o:runAction(cc.Sequence:create(
                        cc.EaseBackOut:create(cc.ScaleTo:create(0.26, 1.5)),
                        cc.EaseSineInOut:create(cc.ScaleTo:create(0.20, 1.2))))
                end
            end)
            t = t + (rc >= 2 and 0.42 or 0.16)
        end
    end
    local duracao = t + 0.40

    -- agenda tudo e permite pular
    local encerrado = false
    local function encerrar()
        if encerrado then return end
        encerrado = true
        root:runAction(cc.Sequence:create(
            cc.FadeOut:create(0.22),
            cc.CallFunc:create(function()
                root:removeFromParent()
                terminar()
            end)))
    end

    for _, a in ipairs(acoes) do
        root:runAction(cc.Sequence:create(
            cc.DelayTime:create(a.t), cc.CallFunc:create(a.fn)))
    end
    root:runAction(cc.Sequence:create(
        cc.DelayTime:create(duracao), cc.CallFunc:create(encerrar)))

    local catcher = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    catcher:setOpacity(0)
    catcher:setScaleX(W / 130)
    catcher:setScaleY(H / 110)
    catcher:onClicked(function() M.playClick(); encerrar() end)
    cc.Menu:create(catcher):move(display.cx, display.cy):addTo(root, 40)

    return root
end

-- ============================================================
-- REVEAL de personagem de tier alto (ref. foto "Killer S 5 estrelas",
-- proporções medidas no ESPEC_PROXIMAS_FEATURES.md §8): arte amplificada no
-- centro, LETRA do tier dourada, placa laranja com nome + ícone de classe,
-- estrelas embaixo, brilhos aditivos e SOM chamativo. Usado pelo recruit e
-- pelo login semanal. opts = { onClose = fn, duration = seg }
-- ============================================================
function M.revealCharacter(scene, character, opts)
    opts = opts or {}
    local W, H = display.width, display.height
    local root = cc.Node:create()
    root:setCascadeOpacityEnabled(true)
    scene:addChild(root, M.LAYER.TOAST)

    local dim = cc.LayerColor:create(cc.c4b(4, 5, 14, 255), W, H)
    dim:setPosition(display.left, display.bottom)
    root:addChild(dim)

    local rarityColor = M.rarityColor(character.rarityName)
    local hall = M.safeSprite("fundo_recruit_gacha.png")
    hall:setPosition(display.cx, display.cy)
    local hallSize = hall:getContentSize()
    hall:setScale(math.max(W / math.max(1, hallSize.width), H / math.max(1, hallSize.height)))
    root:addChild(hall, 1)

    local rarityWash = cc.LayerColor:create(cc.c4b(rarityColor.r, rarityColor.g, rarityColor.b,
        character.rarityName == "Roxo" and 76 or 48), W, H)
    rarityWash:setPosition(display.left, display.bottom)
    root:addChild(rarityWash, 2)

    -- Concentric rings make the summon read as an event instead of a static card.
    local sigil = cc.DrawNode:create()
    local sigilCenter = cc.p(display.left + W * 0.34, display.bottom + H * 0.42)
    for radius = 72, 250, 44 do
        sigil:drawCircle(sigilCenter, radius, 0, 72, false, 1.5,
            cc.c4f(rarityColor.r / 255, rarityColor.g / 255, rarityColor.b / 255, 0.34))
    end
    root:addChild(sigil, 3)
    sigil:runAction(cc.RepeatForever:create(cc.RotateBy:create(9, 360)))

    local floorBurst = M.safeSprite("chest_open_burst.png")
    floorBurst:setPosition(sigilCenter)
    floorBurst:setScale(character.rarityName == "Roxo" and 6.5 or 5.2)
    floorBurst:setColor(rarityColor)
    floorBurst:setOpacity(205)
    floorBurst:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    root:addChild(floorBurst, 4)
    floorBurst:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.ScaleTo:create(0.7, 7.0)),
        cc.EaseSineInOut:create(cc.ScaleTo:create(0.7, 5.2)))))

    if opts.mangaSplash then
        local flash = cc.LayerColor:create(cc.c4b(255, 255, 255, 235), W, H)
        flash:setPosition(display.left, display.bottom)
        root:addChild(flash, 30)
        flash:runAction(cc.Sequence:create(
            cc.DelayTime:create(0.08), cc.FadeOut:create(0.34),
            cc.CallFunc:create(function() flash:removeFromParent() end)))

        local impact = M.label(root, "NOVO HEROI", display.left + W * 0.72,
            display.bottom + H * 0.82, 34, cc.c3b(255, 244, 210))
        impact:setScale(1.8)
        impact:setOpacity(0)
        impact:setLocalZOrder(12)
        impact:runAction(cc.Sequence:create(
            cc.DelayTime:create(0.12),
            cc.Spawn:create(cc.FadeIn:create(0.12),
                cc.EaseBackOut:create(cc.ScaleTo:create(0.32, 1)))))
    end

    -- SOM: chamativo sempre; Roxo ganha uma camada extra de "vitória"
    audio.playSound("sounds/sfx_recruit_rare.mp3")
    if character.rarityName == "Roxo" then
        audio.playSound("sounds/sfx_victory.mp3")
    end

    -- reveal em duas colunas: personagem a esquerda, tier grande a direita.
    local art = M.safeSprite(character.fullbody or character.portrait or "roster_silhouette.png")
    art:setAnchorPoint(0.5, 0)
    local asz = art:getContentSize()
    local artX = display.left + W * 0.32
    local artY = display.bottom + H * 0.14
    local artScale = (H * 0.70) / asz.height
    if asz.width * artScale > W * 0.38 then artScale = (W * 0.38) / asz.width end
    art:setScale(artScale * (opts.mangaSplash and 1.28 or 1.15))
    if opts.mangaSplash then art:setOpacity(0) end
    art:setPosition(artX, artY)
    root:addChild(art, 2)
    local artIn = cc.Spawn:create(cc.FadeIn:create(0.24), cc.EaseSineInOut:create(cc.ScaleTo:create(0.35, artScale)))
    if opts.mangaSplash then
        art:runAction(cc.Sequence:create(cc.DelayTime:create(0.28), artIn))
    else
        art:runAction(artIn)
    end

    -- explosão de luz atrás da letra + faíscas ao redor da arte (aditivas)
    local letterX, letterY = display.left + W * 0.72, display.bottom + H * 0.53
    local burst = display.newSprite("hud/glow_sparkle.png", letterX, letterY):addTo(root)
    burst:setScale(9)
    burst:setColor(rarityColor)
    burst:setOpacity(0)
    burst:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    burst:runAction(cc.Sequence:create(cc.FadeTo:create(0.25, 190), cc.RepeatForever:create(cc.Sequence:create(
        cc.FadeTo:create(0.9, 120), cc.FadeTo:create(0.9, 190)))))
    for i = 1, 6 do
        local sx = display.left + W * (0.15 + 0.34 * math.random())
        local sy = display.bottom + H * (0.25 + 0.55 * math.random())
        local spark = display.newSprite("hud/glow_sparkle.png", sx, sy):addTo(root)
        spark:setScale(0.8 + math.random() * 1.6)
        spark:setColor(rarityColor)
        spark:setOpacity(0)
        spark:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
        spark:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.DelayTime:create(math.random() * 0.8),
            cc.FadeTo:create(0.35, 150 + math.random(90)),
            cc.FadeTo:create(0.5, 0)
        )))
    end

    -- LETRA do tier, isolada no lado direito para nao tampar o personagem.
    local tierText = M.RARITY_LETTER[character.rarityName] or "?"
    local letterSize = (#tierText > 1) and 128 or 150
    local letter = cc.Label:createWithSystemFont(tierText, "Arial", letterSize)
    letter:setPosition(letterX, letterY)
    letter:setColor(rarityColor)
    letter:setScale(3)
    letter:setOpacity(0)
    root:addChild(letter, 10)
    local letterIn = cc.Spawn:create(cc.FadeIn:create(0.3), cc.ScaleTo:create(0.3, 1))
    if opts.mangaSplash then
        letter:runAction(cc.Sequence:create(cc.DelayTime:create(0.82), letterIn))
    else
        letter:runAction(letterIn)
    end

    -- placa com nome abaixo da arte.
    local plaqueW, plaqueH = W * 0.27, 36
    local plaqueX, plaqueY = artX, display.bottom + H * 0.16
    local plaque = cc.LayerColor:create(cc.c4b(rarityColor.r, rarityColor.g, rarityColor.b, 245), plaqueW, plaqueH)
    plaque:setPosition(plaqueX - plaqueW / 2, plaqueY - plaqueH / 2)
    root:addChild(plaque, 10)
    if opts.mangaSplash then plaque:setOpacity(0) end
    local plaqueIcon
    if character.typeIcon then
        plaqueIcon = M.icon(root, character.typeIcon, plaqueX - plaqueW / 2 + 6, plaqueY, 1.0)
        plaqueIcon:setLocalZOrder(11)
    end
    local plaqueName = M.label(root, M.compactCharacterName(character), plaqueX + 12, plaqueY, 19,
        character.rarityName == "Branco" and cc.c3b(30, 32, 38) or cc.c3b(255, 250, 240))
    plaqueName:setLocalZOrder(11)

    -- estrelas sob o nome.
    local starY = plaqueY - 34
    local starW = 26
    local startX = plaqueX - (character.stars - 1) * starW / 2
    local stars = {}
    for s = 1, character.stars do
        local star = M.icon(root, "roster_star_small.png", startX + (s - 1) * starW, starY, 1.1)
        star:setLocalZOrder(11)
        stars[#stars + 1] = star
    end

    if opts.mangaSplash then
        local revealDelay = 0.78
        local fadeIn = function(node, delay)
            node:setOpacity(0)
            node:runAction(cc.Sequence:create(cc.DelayTime:create(delay), cc.FadeIn:create(0.24)))
        end
        fadeIn(plaque, revealDelay)
        if plaqueIcon then fadeIn(plaqueIcon, revealDelay + 0.03) end
        fadeIn(plaqueName, revealDelay + 0.03)
        for i, star in ipairs(stars) do
            fadeIn(star, revealDelay + 0.05 + i * 0.04)
        end
    end

    -- fecha no toque (ou sozinho depois de opts.duration)
    local closed = false
    local function close()
        if closed then return end
        closed = true
        root:runAction(cc.Sequence:create(cc.FadeOut:create(0.3), cc.CallFunc:create(function()
            root:removeFromParent()
            if opts.onClose then opts.onClose() end
        end)))
    end
    local catcher = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    catcher:setOpacity(0)
    catcher:setScaleX(W / 130)
    catcher:setScaleY(H / 110)
    catcher:onClicked(function() M.playClick(); close() end)
    cc.Menu:create(catcher):move(display.cx, display.cy):addTo(root, 20)
    root:runAction(cc.Sequence:create(cc.DelayTime:create(opts.duration or 3.2), cc.CallFunc:create(close)))

    return root
end

-- ============================================================
-- Formata valores grandes de recurso ("82.8M" / "18.0K" / "540")
-- ============================================================
function M.formatAmount(n)
    n = n or 0
    if n >= 1000000 then
        return string.format("%.1fM", n / 1000000)
    elseif n >= 10000 then
        return string.format("%.1fK", n / 1000)
    end
    return tostring(math.floor(n))
end

-- ============================================================
-- Carregamento de asset À PROVA DE ERRO -- é o que deixa "só trocar o nome do
-- PNG e funcionar" seguro. display.newSprite/setTexture com arquivo faltando
-- TRAVA o jogo (nativo, tela de sprite com textura nula). Aqui checamos a
-- existência antes: se faltar, cai num placeholder e avisa no console, em vez
-- de derrubar o jogo. Foi exatamente o que travava a roleta e o crew (o
-- gerenciador de arquivos tinha renomeado 3 retratos).
-- ============================================================
-- Um PNG truncado "existe" mas trava o decodificador nativo do Cocos (textura
-- nula no render) -- foi o que travava a roleta e o crew (opa4.png cortado no
-- meio). Um PNG íntegro contém o chunk terminal "IEND" perto do fim; um cortado
-- no meio do stream não tem. Procuramos "IEND" nos últimos 64 bytes (tolera
-- lixo colado no fim do arquivo, que o Cocos ignora e não trava -- caso do
-- portrait_unit05/13, que têm 12 bytes de sobra mas renderizam normal).
local function pngComplete(fullpath)
    local f = io.open(fullpath, "rb")
    if not f then return false end
    local size = f:seek("end")
    if not size or size < 33 then f:close(); return false end
    local n = size < 64 and size or 64
    f:seek("set", size - n)
    local tail = f:read(n)
    f:close()
    return tail ~= nil and tail:find("IEND", 1, true) ~= nil
end

-- true se o asset dá pra usar (existe E, se for png, decodifica). O 2º retorno
-- é o motivo ("ausente"/"corrompido") quando não dá.
function M.assetUsable(file)
    local fu = cc.FileUtils:getInstance()
    local rel = "hud/" .. file
    if not fu:isFileExist(rel) then return false, "ausente" end
    if file:lower():match("%.png$") then
        if not pngComplete(fu:fullPathForFilename(rel)) then return false, "corrompido" end
    end
    return true
end

-- mantém o nome antigo, agora validando integridade também
function M.fileExists(file)
    return M.assetUsable(file)
end

-- cria um sprite a partir de `file`; se faltar OU estiver corrompido, usa
-- `fallback` e avisa no console. Retorna (sprite, usouOArquivoPedido).
function M.safeSprite(file, fallback)
    fallback = fallback or "roster_silhouette.png"
    local ok, why = M.assetUsable(file)
    if not ok then
        print("[ui] asset '" .. tostring(file) .. "' " .. tostring(why) .. " -> usando " .. fallback)
    end
    return display.newSprite("hud/" .. (ok and file or fallback)), ok
end

-- troca a textura de um sprite já existente, com o mesmo fallback seguro
function M.safeSetTexture(sprite, file, fallback)
    fallback = fallback or "roster_silhouette.png"
    local ok = M.assetUsable(file)
    sprite:setTexture("hud/" .. (ok and file or fallback))
end

return M
