
local CharacterDetailScene = class("CharacterDetailScene", cc.load("mvc").ViewBase)

-- Tela de UPAR personagem, redesenhada na referência do jogo de Naruto
-- (espec §3): corpo inteiro grande no centro-esquerda com QUADRADOS DE
-- EQUIPAMENTO ao redor (4 slots de artefato + 2 com cadeado), PWR embaixo;
-- painel DIREITO com raridade + nome + level, stats HP/ATK/DEF, as 3 skills
-- numa linha (normal/ultimate/passiva) e o CUSTO pra upar embaixo (itens
-- tenho/preciso). Ações preservadas: Nível+ (potes de XP), Estrela+
-- (fragmentos) e as 5 pedras de atributo.

local ui = require("app.ui")
local Layout = require("app.layout")

-- ícone por categoria de skill (assets existentes -- medalhas de classe)
local CAT_ICON = {
    attack = "type_atk.png", heal = "type_suporte.png", stun = "type_assassino.png",
    silence = "type_assassino.png", burn = "type_skill.png", poison = "type_skill.png",
    rage = "type_skill.png", defbuff = "type_tank.png",
}

local function rect(parent, x, y, w, h, color, z)
    local node = cc.LayerColor:create(color, w, h)
    node:setPosition(x, y)
    parent:addChild(node, z or 1)
    return node
end

local function outline(parent, x, y, w, h, color, z, inset)
    local node = cc.DrawNode:create()
    local d = inset or 0
    node:drawRect(cc.p(x + d, y + d), cc.p(x + w - d, y + h - d), color)
    parent:addChild(node, z or 2)
    return node
end

local function cardSprite(parent, file, x, y, w, h, z)
    local sprite = display.newSprite("hud/" .. file)
    local size = sprite:getContentSize()
    sprite:setAnchorPoint(0, 0)
    sprite:setPosition(x, y)
    sprite:setScaleX(w / math.max(1, size.width))
    sprite:setScaleY(h / math.max(1, size.height))
    parent:addChild(sprite, z or 1)
    return sprite
end

local function sectionHeader(parent, x, y, w, title)
    rect(parent, x, y - 14, w, 28, cc.c4b(20, 20, 20, 242), 3)
    rect(parent, x, y - 14, 6, 28, cc.c4b(250, 199, 0, 255), 4)
    ui.label(parent, title, x + 16, y, 12, ui.HIFI_WHITE, "left", "semibold")
        :setLocalZOrder(5)
end

local function pulseNode(node, amount)
    if not node then return end
    node:stopAllActions()
    node:setScale(amount or 1.12)
    node:runAction(cc.EaseSineOut:create(cc.ScaleTo:create(0.28, 1)))
end

function CharacterDetailScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playSound("sounds/sfx_upgrade_menu.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local CharacterData = require("app.logic.CharacterData")
    local Progression = require("app.logic.Progression")
    local Skills = require("app.logic.Skills")
    local ITEMS = require("app.items")
    local shared = require("app.shared_state")
    local params = shared.selectedCharacter or {}

    local character = CharacterData.getById(params.id)
    if not character then
        for _, c in ipairs(CharacterData.sampleRoster) do
            if c.recruitable then character = c break end
        end
    end

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    local nameColor = ui.rarityColor(character.rarityName)

    -- Storm 4/FighterZ usam a arte do personagem como foco e mantem os
    -- controles em blocos fixos. O fundo manga preserva a identidade das telas
    -- Crew/Formacao sem competir com a silhueta colorida.
    ui.background(self, "bg_formation_manga_deep.png")
    ui.dim(self, 32)
    ui.topBar(self, 72, "Personagem")

    local stageX = display.left + W * 0.075
    local stageY = display.bottom + H * 0.045
    local stageW = W * 0.48
    local stageH = H * 0.83
    rect(self, stageX, stageY, stageW, stageH, cc.c4b(250, 247, 237, 176), 1)
    outline(self, stageX, stageY, stageW, stageH, cc.c4f(0.03, 0.03, 0.03, 0.95), 2)
    outline(self, stageX, stageY, stageW, stageH, cc.c4f(0.03, 0.03, 0.03, 0.45), 2, 4)

    -- Placa de identidade: leitura imediata antes de stats e equipamentos.
    local identityY = display.top - H * 0.155
    rect(self, stageX + 12, identityY - 28, stageW - 24, 56, cc.c4b(18, 18, 18, 246), 3)
    rect(self, stageX + 12, identityY - 28, 8, 56, cc.c4b(250, 199, 0, 255), 4)
    ui.titleLabel(self, ui.compactCharacterName(character), stageX + 32, identityY + 9, 22,
        ui.HIFI_WHITE, "left"):setLocalZOrder(5)
    ui.label(self, string.upper(character.anime or "") .. "  /  " ..
        string.upper(CharacterData.CLASS_LABEL[character.charType] or ""),
        stageX + 32, identityY - 14, 11, cc.c3b(205, 205, 205), "left")
        :setLocalZOrder(5)

    local function findItem(key)
        for _, it in ipairs(ITEMS) do
            if it.key == key then return it end
        end
    end

    ----------------------------------------------------------------
    -- corpo inteiro CENTRO-ESQUERDA + PWR embaixo (ref: PWR vermelho sob o
    -- personagem)
    ----------------------------------------------------------------
    local FIG_X = display.left + W * 0.34
    local FIG_FEET_Y = display.bottom + H * 0.19
    local FIG_H = H * 0.57
    -- Preferência: rig de recorte (movimento interpolado) > folha 03_HUD_MAIN já
    -- alinhada por hud_idle_data.lua > figura estática com respiro.
    local fig, figScale, figW, figH, fromSheet
    local rigData = require("app.rig_data")[character.id]
    if rigData then
        fig, figScale, figW, figH = ui.plantHudRig(self, rigData, FIG_X, FIG_FEET_Y, FIG_H,
            { maxWidth = W * 0.27 })
    end
    local idleData = require("app.hud_idle_data")[character.id]
    if not fig and idleData then
        fig, figScale, figW, figH = ui.plantHudIdle(self, idleData, FIG_X, FIG_FEET_Y, FIG_H,
            { maxWidth = W * 0.27 })
        fromSheet = fig ~= nil
    end
    if not fig then
        fig = ui.plantFigure(self, character.fullbody or character.portrait, FIG_X,
            FIG_FEET_Y, FIG_H, { maxWidth = W * 0.27 })
        ui.breathe(fig, fig:getScale())
    -- a reação por toque é da folha de quadros: o rig não tem pose dramática
    elseif fromSheet and idleData.react and #idleData.react > 0 then
        -- tocar no personagem dispara a pose dramática (chama, tornado, etc.) e
        -- volta pra idle. Aqui o toque é livre -- na MainScene ele já navega.
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(math.max(figW or 60, 60) / 130)
        hit:setScaleY(math.max(figH or 110, 60) / 110)
        hit:onClicked(function() ui.playHudIdleReaction(fig) end)
        cc.Menu:create(hit):move(FIG_X, FIG_FEET_Y + (figH or 0) / 2):addTo(self, 5)
    end

    if fig then
        fig:setLocalZOrder(3)
    end

    local powerPlateW = W * 0.19
    rect(self, FIG_X - powerPlateW / 2, display.bottom + H * 0.125,
        powerPlateW, 29, cc.c4b(18, 18, 18, 238), 3)
    local pwrLabel = ui.label(self, "", FIG_X, display.bottom + H * 0.148, 16,
        ui.HIFI_YELLOW)
    pwrLabel:setLocalZOrder(5)

    ----------------------------------------------------------------
    -- QUADRADOS DE EQUIPAMENTO ao redor do corpo: 6 slots TIPADOS
    -- (anel/capacete/bota/peitoral/luva/colar -- Progression.GEAR_SLOTS);
    -- cada slot só aceita item do seu tipo (item.gearSlot)
    ----------------------------------------------------------------
    local SLOT = 64
    local slotDefs = {
        { fx = 0.145, fy = 0.65, idx = 1 }, -- Anel
        { fx = 0.525, fy = 0.65, idx = 2 }, -- Capacete
        { fx = 0.145, fy = 0.43, idx = 3 }, -- Bota
        { fx = 0.525, fy = 0.43, idx = 4 }, -- Peitoral
        { fx = 0.145, fy = 0.22, idx = 5 }, -- Luva
        { fx = 0.525, fy = 0.22, idx = 6 }, -- Colar
    }
    local slotIconNodes = {}
    local refresh -- forward (os slots redesenham stats/pwr ao equipar)

    local function equippedKey(idx)
        local eq = shared.charEquip[character.id]
        return eq and eq[idx] or nil
    end

    local function setEquipped(idx, key)
        shared.charEquip[character.id] = shared.charEquip[character.id] or {}
        shared.charEquip[character.id][idx] = key
    end

    -- overlay de escolha de artefato pro slot idx (só itens do TIPO do slot)
    local function openArtifactPicker(idx)
        local gear = Progression.GEAR_SLOTS[idx]
        local root = cc.Node:create()
        self:addChild(root, ui.LAYER.PAINEL)
        local dim2 = cc.LayerColor:create(cc.c4b(0, 0, 0, 215), W, H)
        dim2:setPosition(display.left, display.bottom)
        root:addChild(dim2)
        ui.label(root, "Escolha um item pro slot " .. string.upper(gear.label),
            cx, display.top - 60, 17, ui.HIFI_YELLOW)

        local artifacts = {}
        for _, it in ipairs(ITEMS) do
            if it.category == "Artefatos" and it.gearSlot == gear.key
                and (shared.inventory[it.key] or 0) > 0 then
                artifacts[#artifacts + 1] = it
            end
        end
        if #artifacts == 0 then
            ui.label(root, "Nenhum item de " .. gear.label .. " no inventário (compre na Loja)",
                cx, cy, 15, cc.c3b(220, 180, 150))
        end
        local cols = 6
        for i, it in ipairs(artifacts) do
            if i > 18 then break end
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            local x = cx - (cols - 1) * 72 + col * 144
            local y = cy + 70 - row * 110
            ui.creamPanel(root, x - 60, y - 43, 120, 86)
            local p = ui.safeSprite(it.img)
            p:setPosition(x, y + 12)
            p:setScale(0.5)
            p:addTo(root)
            ui.label(root, it.name, x, y - 22, 11, ui.INK_TEXT)
            ui.label(root, "x" .. (shared.inventory[it.key] or 0) ..
                "  (+" .. math.floor((Progression.EQUIP_PCT[it.rarity] or 0.01) * 100 + 0.5) .. "%)",
                x, y - 34, 9, cc.c3b(38, 110, 58))
            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(120 / 130)
            hit:setScaleY(86 / 110)
            hit:onClicked(function()
                ui.playClick()
                shared.inventory[it.key] = shared.inventory[it.key] - 1
                setEquipped(idx, it.key)
                shared.save()
                audio.playSound("sounds/sfx_equip.mp3")
                root:removeFromParent()
                refresh(true)
                ui.toast(self, it.name .. " equipado!")
            end)
            cc.Menu:create(hit):move(x, y):addTo(root, 2)
        end
        local closeB = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
            :onClicked(function() ui.playClick(); root:removeFromParent() end)
        cc.Menu:create(closeB):move(display.left + 46, display.top - 28):addTo(root, 2)
    end

    for _, sd in ipairs(slotDefs) do
        local x = display.left + W * sd.fx
        local y = display.bottom + H * sd.fy
        local gear = Progression.GEAR_SLOTS[sd.idx]
        rect(self, x - SLOT / 2 - 3, y - SLOT / 2 - 3, SLOT + 6, SLOT + 6,
            cc.c4b(15, 15, 15, 250), 3)
        rect(self, x - SLOT / 2, y - SLOT / 2, SLOT, SLOT,
            cc.c4b(252, 249, 238, 248), 4)
        rect(self, x - SLOT / 2, y + SLOT / 2 - 5, SLOT, 5,
            cc.c4b(250, 199, 0, 255), 5)
        outline(self, x - SLOT / 2, y - SLOT / 2, SLOT, SLOT,
            cc.c4f(0.10, 0.10, 0.10, 1), 5, 2)
        rect(self, x - SLOT / 2 - 3, y - SLOT / 2 - 21, SLOT + 6, 17,
            cc.c4b(18, 18, 18, 238), 4)
        ui.label(self, string.upper(gear.label), x, y - SLOT / 2 - 13, 9,
            ui.HIFI_WHITE):setLocalZOrder(5)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(SLOT / 130)
        hit:setScaleY(SLOT / 110)
        hit:onClicked(function()
            ui.playClick()
            local key = equippedKey(sd.idx)
            if key then
                -- desequipa: devolve pro inventário
                shared.inventory[key] = (shared.inventory[key] or 0) + 1
                setEquipped(sd.idx, nil)
                shared.save()
                refresh(true)
                ui.toast(self, gear.label .. " removido (voltou pro inventário)")
            else
                openArtifactPicker(sd.idx)
            end
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)
        local plus = ui.label(self, "+", x, y, 26, ui.HIFI_BLACK)
        plus:setLocalZOrder(6)
        slotIconNodes[sd.idx] = { x = x, y = y, node = nil, plus = plus }
    end

    ----------------------------------------------------------------
    -- painel DIREITO: raridade + nome + level / stats / skills / custo
    ----------------------------------------------------------------
    local panelX = display.left + W * 0.585
    local panelW = W * 0.385
    local panelY = display.bottom + H * 0.06
    local panelH = H * 0.82
    cardSprite(self, "ui_crew_detail_manga.png", panelX, panelY, panelW, panelH, 0)
    cardSprite(self, "ui_crew_detail_manga_overlay.png", panelX, panelY, panelW, panelH, 0)
    outline(self, panelX, panelY, panelW, panelH, cc.c4f(0.02, 0.02, 0.02, 1), 1)
    outline(self, panelX, panelY, panelW, panelH, cc.c4f(0.02, 0.02, 0.02, 0.50), 1, 4)
    local pcx = panelX + panelW / 2

    -- cabeçalho: badge de raridade + nome + level
    local headerY = panelY + panelH - 48
    rect(self, panelX + 9, headerY, panelW - 18, 39, cc.c4b(18, 18, 18, 246), 3)
    rect(self, panelX + 9, headerY, 64, 39,
        cc.c4b(nameColor.r, nameColor.g, nameColor.b, 255), 4)
    ui.label(self, string.upper(character.rarityName), panelX + 41, headerY + 20,
        11, ui.HIFI_BLACK):setLocalZOrder(5)
    ui.titleLabel(self, ui.compactCharacterName(character), panelX + 84, headerY + 20, 18,
        ui.HIFI_WHITE, "left"):setLocalZOrder(5)
    local lvlLabel = ui.label(self, "", panelX + panelW - 19, headerY + 20,
        13, ui.HIFI_YELLOW, "right")
    lvlLabel:setLocalZOrder(5)

    -- Linha secundaria compacta: a classe fica legivel sem disputar espaco com
    -- nome/level e repete a classificacao mostrada na placa do personagem.
    ui.label(self, string.upper(CharacterData.CLASS_LABEL[character.charType] or "?"),
        panelX + 16, headerY - 11, 9, ui.HIFI_DARK, "left")
    local starsNode = cc.Node:create()
    self:addChild(starsNode)

    -- stats (HP/ATK/DEF como na ref + CRIT)
    sectionHeader(self, panelX + 12, display.top - H * 0.245,
        panelW - 24, "ATRIBUTOS")
    local statRows = {}
    local STAT_DEFS = {
        { cap = "HP",   get = function(st) return math.floor(st.hp) end },
        { cap = "ATK",  get = function(st) return math.floor(st.atk) end },
        { cap = "DEF-F", get = function(st) return math.floor(st.defPhysical) end },
        { cap = "DEF-M", get = function(st) return math.floor(st.defMagical) end },
        { cap = "CRIT", get = function(st) return string.format("%.0f%%", st.critRate * 100) end },
    }
    for i, sdef in ipairs(STAT_DEFS) do
        local y = display.top - H * 0.295 - (i - 1) * H * 0.040
        rect(self, panelX + 16, y - 11, panelW - 32, 22,
            i % 2 == 1 and cc.c4b(232, 230, 220, 224)
                or cc.c4b(248, 246, 237, 224), 2)
        rect(self, panelX + 16, y - 11, 4, 22,
            cc.c4b(35, 35, 35, 220), 3)
        ui.label(self, sdef.cap, panelX + 28, y, 11, ui.HIFI_DARK,
            "left"):setLocalZOrder(4)
        statRows[i] = ui.label(self, "", panelX + panelW - 26, y, 12,
            ui.HIFI_BLACK, "right")
        statRows[i]:setLocalZOrder(4)
    end
    local equipBonusLabel = ui.label(self, "", panelX + 16, display.top - H * 0.49, 11, cc.c3b(38, 110, 58), "left")

    -- contrato de combate: basico, carregado automatico, ultimate e passiva.
    sectionHeader(self, panelX + 12, display.top - H * 0.535,
        panelW - 24, "HABILIDADES")
    local kit = Skills.kitFor(character)
    local skillDefs = {
        { sk = kit.basic,   tag = "Basico",  icon = "type_atk.png" },
        { sk = kit.charged, tag = "Carga",   icon = "status_combo.png" },
        { sk = kit.ultimate, tag = "ULT",    icon = CAT_ICON[kit.ultimate.cat] or "type_skill.png" },
        { sk = kit.passive, tag = "Passiva", icon = "roster_star_small.png" },
    }

    local function showSkillDetails(sd)
        local root = cc.Node:create()
        self:addChild(root, ui.LAYER.MODAL)
        local shade = cc.LayerColor:create(cc.c4b(0, 0, 0, 175), W, H)
        shade:setPosition(display.left, display.bottom)
        root:addChild(shade)

        local modalW, modalH = math.min(W * 0.62, 700), 250
        local modalX, modalY = cx - modalW / 2, cy - modalH / 2
        local border = cc.LayerColor:create(cc.c4b(0, 0, 0, 255), modalW + 6, modalH + 6)
        border:setPosition(modalX - 3, modalY - 3)
        root:addChild(border, 1)
        rect(root, modalX, modalY, modalW, modalH, cc.c4b(253, 251, 242, 255), 2)
        rect(root, modalX, modalY + modalH - 52, modalW, 52,
            cc.c4b(18, 18, 18, 255), 3)
        rect(root, modalX, modalY + modalH - 52, 8, 52,
            cc.c4b(250, 199, 0, 255), 4)

        ui.label(root, string.upper(sd.tag), modalX + 24,
            modalY + modalH - 17, 11, ui.HIFI_YELLOW, "left"):setLocalZOrder(5)
        ui.titleLabel(root, sd.sk.name, modalX + 24,
            modalY + modalH - 37, 21, ui.HIFI_WHITE, "left"):setLocalZOrder(5)

        local iconBoxX, iconBoxY = modalX + 24, modalY + 62
        rect(root, iconBoxX, iconBoxY, 104, 104, cc.c4b(20, 20, 20, 255), 3)
        rect(root, iconBoxX + 4, iconBoxY + 4, 96, 96,
            cc.c4b(246, 243, 232, 255), 4)
        rect(root, iconBoxX + 4, iconBoxY + 94, 96, 6,
            cc.c4b(250, 199, 0, 255), 5)
        local modalIcon = ui.icon(root, sd.icon, iconBoxX + 52, iconBoxY + 52,
            sd.icon == "roster_star_small.png" and 1.65 or 1.25)
        modalIcon:setLocalZOrder(6)

        local textX = iconBoxX + 128
        local textW = modalW - 176
        ui.label(root, "DESCRICAO", textX, modalY + modalH - 76,
            11, ui.HIFI_DARK, "left"):setLocalZOrder(4)
        local description = ui.label(root, sd.sk.desc or "Sem descricao.", textX,
            modalY + modalH - 100, 15, ui.HIFI_DARK, "left")
        description:setAnchorPoint(0, 1)
        description:setPosition(textX, modalY + modalH - 92)
        description:setDimensions(textW, 76)
        description:setHorizontalAlignment(cc.TEXT_ALIGNMENT_LEFT)
        description:setVerticalAlignment(cc.VERTICAL_TEXT_ALIGNMENT_CENTER)
        description:setLocalZOrder(4)

        local details = {}
        if sd.sk.power then details[#details + 1] = "Potencia: " .. tostring(sd.sk.power) end
        if sd.sk.dur then details[#details + 1] = "Duracao: " .. tostring(sd.sk.dur) .. " turnos" end
        if sd.sk.magic then details[#details + 1] = "Dano magico" end
        rect(root, textX, modalY + 54, textW, 31, cc.c4b(232, 230, 220, 255), 3)
        ui.label(root, #details > 0 and table.concat(details, "  |  ") or "Efeito permanente",
            textX + 12, modalY + 69, 11, ui.HIFI_DARK, "left"):setLocalZOrder(4)

        local closeLabel = cc.Label:createWithSystemFont("FECHAR", "Arial", 14)
        closeLabel:setColor(cc.c3b(255, 255, 255))
        local close = cc.MenuItemLabel:create(closeLabel):onClicked(function()
            ui.playClick()
            root:removeFromParent()
        end)
        rect(root, modalX + modalW - 128, modalY + 12, 104, 32,
            cc.c4b(25, 25, 25, 255), 3)
        cc.Menu:create(close):move(modalX + modalW - 76, modalY + 28):addTo(root, 4)
    end

    for i, sd in ipairs(skillDefs) do
        local selectedSkill = sd
        local cardW = (panelW - 42) / 4
        local cardH = 62
        local cardLeft = panelX + 15 + (i - 1) * (cardW + 4)
        local x = cardLeft + cardW / 2
        local y = display.top - H * 0.608
        rect(self, cardLeft, y - cardH / 2, cardW, cardH,
            cc.c4b(20, 20, 20, 255), 3)
        rect(self, cardLeft + 3, y - cardH / 2 + 3, cardW - 6, cardH - 6,
            cc.c4b(250, 248, 238, 255), 4)
        rect(self, cardLeft + 3, y + cardH / 2 - 19, cardW - 6, 16,
            cc.c4b(35, 35, 35, 255), 5)
        ui.label(self, string.upper(sd.tag), x, y + cardH / 2 - 11,
            9, ui.HIFI_WHITE):setLocalZOrder(6)
        local skillIcon = ui.icon(self, sd.icon, x, y - 6,
            sd.icon == "roster_star_small.png" and 1.15 or 0.82)
        skillIcon:setLocalZOrder(6)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(cardW / 130)
        hit:setScaleY(cardH / 110)
        hit:onClicked(function()
            ui.playClick()
            showSkillDetails(selectedSkill)
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)
    end
    ui.label(self, "Selecione uma habilidade para inspecionar",
        pcx, display.top - H * 0.675, 10, ui.HIFI_DARK)

    -- CUSTO pra upar (tenho/preciso) + botões de ação
    sectionHeader(self, panelX + 12, display.top - H * 0.72,
        panelW - 24, "EVOLUCAO")
    -- valores de XP derivados do catálogo (items.lua, campo xpValue) -- fonte
    -- única; antes eram literais duplicados aqui e podiam divergir do item real
    local XP_ORDER, XP_VALUE = {}, {}
    for _, it in ipairs(ITEMS) do
        if it.category == "XP" and it.xpValue then
            XP_ORDER[#XP_ORDER + 1] = it.key
            XP_VALUE[it.key] = it.xpValue
        end
    end
    table.sort(XP_ORDER, function(a, b) return XP_VALUE[a] > XP_VALUE[b] end)
    rect(self, panelX + 18, display.top - H * 0.77 - 13, panelW - 36, 26,
        cc.c4b(244, 242, 232, 236), 2)
    rect(self, panelX + 18, display.top - H * 0.815 - 13, panelW - 36, 26,
        cc.c4b(232, 230, 220, 236), 2)
    local xpHaveLabel = ui.label(self, "", panelX + 48,
        display.top - H * 0.77, 11, ui.HIFI_DARK, "left")
    local shardsLabel = ui.label(self, "", panelX + 48,
        display.top - H * 0.815, 11, ui.HIFI_DARK, "left")
    xpHaveLabel:setLocalZOrder(4)
    shardsLabel:setLocalZOrder(4)
    ui.icon(self, "xp_common.png", panelX + 31,
        display.top - H * 0.77, 0.32):setLocalZOrder(4)
    ui.icon(self, "roster_star_small.png", panelX + 31,
        display.top - H * 0.815, 0.72):setLocalZOrder(4)
    local lvLock, starLock
    local stoneLocks = {}

    refresh = function(animate)
        local st, lvl = Progression.effectiveStats(shared, character)
        lvlLabel:setString("Lv. " .. lvl .. "/" .. (Progression.MAX_LEVEL or 100))
        for i, sdef in ipairs(STAT_DEFS) do
            statRows[i]:setString(tostring(sdef.get(st)))
        end
        pwrLabel:setString("PWR " .. Progression.charPower(shared, character))
        local epct = Progression.equipBonusPct(shared, character.id)
        equipBonusLabel:setString(epct > 0
            and ("artefatos equipados: +" .. math.floor(epct * 100 + 0.5) .. "% em HP/ATK/DEF")
            or "nenhum artefato equipado (toque num slot)")

        -- estrelas sob o cabeçalho
        starsNode:removeAllChildren()
        local totalStars = Progression.totalStars(shared, character.id, character.stars)
        for s = 1, totalStars do
            local star = display.newSprite("hud/roster_star_small.png",
                panelX + panelW - 18 - (s - 1) * 16, headerY - 11):addTo(starsNode)
            star:setScale(0.58)
        end

        -- ícones dos slots de equipamento
        for idx, info in pairs(slotIconNodes) do
            if info.node then info.node:removeFromParent(); info.node = nil end
            local key = equippedKey(idx)
            if key then
                local it = findItem(key)
                local p = ui.safeSprite(it and it.img or "roster_silhouette.png")
                p:setPosition(info.x, info.y)
                p:setScale(0.42)
                p:addTo(self)
                p:setLocalZOrder(6)
                info.node = p
                info.plus:setString("")
            else
                info.plus:setString("+")
            end
        end

        -- custo: XP disponível vs pro próximo nível; fragmentos vs custo da estrela
        local xpHave = 0
        for _, key in ipairs(XP_ORDER) do
            xpHave = xpHave + (shared.inventory[key] or 0) * XP_VALUE[key]
        end
        local prog = Progression.get(shared, character.id)
        if lvl >= Progression.MAX_LEVEL then
            xpHaveLabel:setString("Nível máximo alcançado")
            xpHaveLabel:setColor(cc.c3b(38, 110, 58))
        else
            local need = Progression.xpForNext(lvl) - (prog.xp or 0)
            xpHaveLabel:setString("XP em potes: " .. ui.formatAmount(xpHave) .. " / precisa " .. need)
            xpHaveLabel:setColor(xpHave >= need and cc.c3b(38, 110, 58) or cc.c3b(150, 45, 38))
        end
        if lvLock then lvLock:setVisible(lvl >= Progression.MAX_LEVEL or xpHave <= 0) end
        local shards = shared.characterShards[character.id] or 0
        local atMaxStars = totalStars >= Progression.MAX_STARS
        local starCost = atMaxStars and 0 or Progression.starUpCost(totalStars)
        shardsLabel:setString(atMaxStars and "Estrelas no nivel maximo"
            or ("Fragmentos: " .. shards .. " / estrela custa " .. starCost))
        shardsLabel:setColor((atMaxStars or shards >= starCost) and cc.c3b(38, 110, 58) or cc.c3b(150, 45, 38))
        if starLock then starLock:setVisible(atMaxStars or shards < starCost) end
        for color, lock in pairs(stoneLocks) do
            local available = false
            for stoneLevel = 1, 3 do
                if (shared.inventory["stone_" .. color .. stoneLevel] or 0) > 0 then
                    available = true
                    break
                end
            end
            lock:setVisible(not available)
        end
        if animate then
            pulseNode(pwrLabel, 1.18)
            pulseNode(lvlLabel, 1.10)
            pulseNode(starsNode, 1.10)
            for _, label in ipairs(statRows) do
                pulseNode(label, 1.12)
            end
        end
    end

    ----------------------------------------------------------------
    -- ações (iguais às de antes: potes de XP, fragmentos, pedras)
    ----------------------------------------------------------------
    local function doLevelUp()
        if Progression.get(shared, character.id).level >= Progression.MAX_LEVEL then
            ui.toast(self, "Este personagem já está no nível máximo")
            return
        end
        for _, key in ipairs(XP_ORDER) do
            if (shared.inventory[key] or 0) > 0 then
                shared.inventory[key] = shared.inventory[key] - 1
                local gained = Progression.addXp(shared, character.id, XP_VALUE[key])
                shared.save()
                audio.playSound("sounds/sfx_level_ding.mp3")
                ui.toast(self, gained > 0 and ("Subiu " .. gained .. " nível(is)!") or "XP adicionado")
                refresh(true)
                return
            end
        end
        ui.toast(self, "Sem potes de XP no inventário")
    end
    local function useStone(color)
        for lvl = 3, 1, -1 do
            local key = "stone_" .. color .. lvl
            if (shared.inventory[key] or 0) > 0 then
                shared.inventory[key] = shared.inventory[key] - 1
                Progression.useStone(shared, character.id, color, lvl)
                shared.save()
                audio.playSound("sounds/sfx_upgrade.mp3")
                ui.toast(self, "Pedra " .. color .. " usada")
                refresh(true)
                return
            end
        end
        ui.toast(self, "Sem pedra dessa cor")
    end

    local btnY = display.bottom + H * 0.095
    local upgradeBtnW, upgradeBtnH = panelW * 0.42, 40
    local levelBtnX = panelX + panelW * 0.25
    local starBtnX = panelX + panelW * 0.75
    local lvBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); doLevelUp() end)
    lvBtn:setColor(ui.HIFI_YELLOW)
    local lvSize = lvBtn:getContentSize()
    lvBtn:setScaleX(upgradeBtnW / lvSize.width)
    lvBtn:setScaleY(upgradeBtnH / lvSize.height)
    cc.Menu:create(lvBtn):move(levelBtnX, btnY):addTo(self, 5)
    ui.label(self, "AUMENTAR NIVEL", levelBtnX, btnY, 11,
        ui.HIFI_BLACK):setLocalZOrder(6)
    lvLock = ui.safeSprite("ui_lock.png")
    lvLock:setPosition(levelBtnX + upgradeBtnW / 2 - 20, btnY)
    ui.fitNode(lvLock, 17, 24)
    self:addChild(lvLock, 7)

    local starBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function()
            ui.playClick()
            local ok, cost, reason = Progression.starUp(shared, character)
            if ok then
                shared.save()
                audio.playSound("sounds/sfx_star_up.mp3")
                ui.toast(self, "Estrela +1!")
                refresh(true)
            elseif reason == "max" then
                ui.toast(self, "Este personagem ja possui " .. Progression.MAX_STARS .. " estrelas")
            else
                ui.toast(self, "Precisa de " .. cost .. " fragmentos")
            end
        end)
    local starSize = starBtn:getContentSize()
    starBtn:setScaleX(upgradeBtnW / starSize.width)
    starBtn:setScaleY(upgradeBtnH / starSize.height)
    cc.Menu:create(starBtn):move(starBtnX, btnY):addTo(self, 5)
    ui.label(self, "SUBIR ESTRELA", starBtnX, btnY, 11,
        ui.HIFI_BLACK):setLocalZOrder(6)
    starLock = ui.safeSprite("ui_lock.png")
    starLock:setPosition(starBtnX + upgradeBtnW / 2 - 20, btnY)
    ui.fitNode(starLock, 17, 24)
    self:addChild(starLock, 7)

    -- pedras de atributo (5, compactas na base do lado esquerdo)
    local STONES = { { "green", "+HP" }, { "blue", "+ATK" }, { "purple", "+DEF" }, { "yellow", "+CRIT" }, { "red", "+Tudo" } }
    rect(self, stageX + 12, display.bottom + H * 0.018, stageW - 24, H * 0.082,
        cc.c4b(18, 18, 18, 242), 3)
    rect(self, stageX + 12, display.bottom + H * 0.092, stageW - 24, 5,
        cc.c4b(250, 199, 0, 255), 4)
    ui.label(self, "TREINO DE ATRIBUTOS", stageX + 22,
        display.bottom + H * 0.085, 9, ui.HIFI_YELLOW, "left")
        :setLocalZOrder(5)
    local stoneSpacing = math.min(64, stageW * 0.13)
    local stoneStartX = Layout.centeredRow(FIG_X, #STONES, stoneSpacing)
    for i, s in ipairs(STONES) do
        local bx = stoneStartX + (i - 1) * stoneSpacing
        local sb = cc.MenuItemImage:create("hud/stone_" .. s[1] .. "1.png", "hud/stone_" .. s[1] .. "1.png")
            :onClicked(function() ui.playClick(); useStone(s[1]) end)
        sb:setScale(0.42)
        cc.Menu:create(sb):move(bx, display.bottom + H * 0.052):addTo(self, 5)
        ui.label(self, s[2], bx, display.bottom + H * 0.027, 9,
            ui.HIFI_WHITE):setLocalZOrder(6)
        local stoneLock = ui.safeSprite("ui_lock.png")
        stoneLock:setPosition(bx, display.bottom + H * 0.052)
        ui.fitNode(stoneLock, 15, 21)
        self:addChild(stoneLock, 7)
        stoneLocks[s[1]] = stoneLock
    end

    refresh(false)

    ui.backButton(self, function()
        ui.enterPageScene(self, params.returnScene or "MainScene", true)
    end)
end

return CharacterDetailScene
