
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

    ui.background(self, "bg_formation.png")
    ui.dim(self, 165)

    local function findItem(key)
        for _, it in ipairs(ITEMS) do
            if it.key == key then return it end
        end
    end

    ----------------------------------------------------------------
    -- corpo inteiro CENTRO-ESQUERDA + PWR embaixo (ref: PWR vermelho sob o
    -- personagem)
    ----------------------------------------------------------------
    local FIG_X = display.left + W * 0.36
    local FIG_FEET_Y = display.bottom + H * 0.17
    local FIG_H = H * 0.58
    -- Preferência: rig de recorte (movimento interpolado) > folha 03_HUD_MAIN já
    -- alinhada por hud_idle_data.lua > figura estática com respiro.
    local fig, figScale, figW, figH, fromSheet
    local rigData = require("app.rig_data")[character.id]
    if rigData then
        fig, figScale, figW, figH = ui.plantHudRig(self, rigData, FIG_X, FIG_FEET_Y, FIG_H,
            { maxWidth = W * 0.30 })
    end
    local idleData = require("app.hud_idle_data")[character.id]
    if not fig and idleData then
        fig, figScale, figW, figH = ui.plantHudIdle(self, idleData, FIG_X, FIG_FEET_Y, FIG_H,
            { maxWidth = W * 0.30 })
        fromSheet = fig ~= nil
    end
    if not fig then
        fig = ui.plantFigure(self, character.fullbody or character.portrait, FIG_X,
            FIG_FEET_Y, FIG_H, { maxWidth = W * 0.30 })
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

    local pwrLabel = ui.label(self, "", FIG_X, display.bottom + H * 0.105, 20, cc.c3b(255, 90, 70))

    ----------------------------------------------------------------
    -- QUADRADOS DE EQUIPAMENTO ao redor do corpo: 6 slots TIPADOS
    -- (anel/capacete/bota/peitoral/luva/colar -- Progression.GEAR_SLOTS);
    -- cada slot só aceita item do seu tipo (item.gearSlot)
    ----------------------------------------------------------------
    local SLOT = 62
    local slotDefs = {
        { fx = 0.225, fy = 0.66, idx = 1 }, -- Anel
        { fx = 0.495, fy = 0.66, idx = 2 }, -- Capacete
        { fx = 0.215, fy = 0.42, idx = 3 }, -- Bota
        { fx = 0.505, fy = 0.42, idx = 4 }, -- Peitoral
        { fx = 0.26,  fy = 0.20, idx = 5 }, -- Luva (antes cadeado)
        { fx = 0.46,  fy = 0.20, idx = 6 }, -- Colar (antes cadeado)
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
                refresh()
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
        ui.creamPanel(self, x - SLOT / 2, y - SLOT / 2, SLOT, SLOT)
        ui.label(self, string.upper(gear.label), x, y - SLOT / 2 - 9, 9,
            cc.c3b(235, 225, 195)):setLocalZOrder(4)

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
                refresh()
                ui.toast(self, gear.label .. " removido (voltou pro inventário)")
            else
                openArtifactPicker(sd.idx)
            end
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)
        slotIconNodes[sd.idx] = { x = x, y = y, node = nil, plus = ui.label(self, "+", x, y, 26, cc.c3b(45, 35, 20)) }
    end

    ----------------------------------------------------------------
    -- painel DIREITO: raridade + nome + level / stats / skills / custo
    ----------------------------------------------------------------
    local panelX = display.left + W * 0.615
    local panelW = W * 0.355
    ui.creamPanel(self, panelX, display.bottom + H * 0.05, panelW, H * 0.86)
    local pcx = panelX + panelW / 2

    -- cabeçalho: badge de raridade + nome + level
    local badge = cc.LayerColor:create(cc.c4b(nameColor.r, nameColor.g, nameColor.b, 235), 54, 24)
    badge:setPosition(panelX + 14, display.top - H * 0.135)
    self:addChild(badge)
    ui.label(self, character.rarityName, panelX + 41, display.top - H * 0.135 + 12, 12, cc.c3b(20, 20, 25))
    ui.label(self, character.name, panelX + 80, display.top - H * 0.135 + 12, 18, cc.c3b(60, 42, 8), "left")
    local lvlLabel = ui.label(self, "", panelX + panelW - 16, display.top - H * 0.135 + 12, 15, cc.c3b(45, 35, 20), "right")

    -- classe
    ui.icon(self, character.typeIcon or "type_atk.png", panelX + 30, display.top - H * 0.19, 1.0)
    ui.label(self, CharacterData.CLASS_LABEL[character.charType] or "?", panelX + 60, display.top - H * 0.19, 13,
        cc.c3b(70, 62, 45), "left")
    local starsNode = cc.Node:create()
    self:addChild(starsNode)

    -- stats (HP/ATK/DEF como na ref + CRIT)
    ui.label(self, "◆ Atributos", panelX + 16, display.top - H * 0.245, 13, cc.c3b(96, 66, 12), "left")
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
        local rowBg = cc.LayerColor:create(cc.c4b(30, 36, 54, 200), panelW - 32, 22)
        rowBg:setPosition(panelX + 16, y - 11)
        self:addChild(rowBg)
        ui.label(self, sdef.cap, panelX + 26, y, 13, cc.c3b(190, 200, 230), "left")
        statRows[i] = ui.label(self, "", panelX + panelW - 26, y, 13, nil, "right")
    end
    local equipBonusLabel = ui.label(self, "", panelX + 16, display.top - H * 0.49, 11, cc.c3b(38, 110, 58), "left")

    -- contrato de combate: basico, carregado automatico, ultimate e passiva.
    ui.label(self, "◆ Skills", panelX + 16, display.top - H * 0.535, 13, cc.c3b(96, 66, 12), "left")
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

        local modalW, modalH = math.min(W * 0.54, 620), 220
        local modalX, modalY = cx - modalW / 2, cy - modalH / 2
        local border = cc.LayerColor:create(cc.c4b(0, 0, 0, 255), modalW + 6, modalH + 6)
        border:setPosition(modalX - 3, modalY - 3)
        root:addChild(border, 1)
        local panel = cc.LayerColor:create(cc.c4b(255, 255, 255, 255), modalW, modalH)
        panel:setPosition(modalX, modalY)
        root:addChild(panel, 2)

        ui.label(root, sd.tag, cx, modalY + modalH - 30, 13,
            cc.c3b(145, 78, 20)):setLocalZOrder(3)
        ui.titleLabel(root, sd.sk.name, cx, modalY + modalH - 61, 23,
            cc.c3b(20, 20, 20)):setLocalZOrder(3)

        local description = ui.label(root, sd.sk.desc or "Sem descricao.", cx,
            modalY + modalH - 112, 15, cc.c3b(35, 35, 35))
        description:setDimensions(modalW - 64, 64)
        description:setHorizontalAlignment(cc.TEXT_ALIGNMENT_CENTER)
        description:setVerticalAlignment(cc.VERTICAL_TEXT_ALIGNMENT_CENTER)
        description:setLocalZOrder(3)

        local details = {}
        if sd.sk.power then details[#details + 1] = "Potencia: " .. tostring(sd.sk.power) end
        if sd.sk.dur then details[#details + 1] = "Duracao: " .. tostring(sd.sk.dur) .. " turnos" end
        if sd.sk.magic then details[#details + 1] = "Dano magico" end
        ui.label(root, #details > 0 and table.concat(details, "  |  ") or "Efeito permanente",
            cx, modalY + 49, 12, cc.c3b(80, 80, 80)):setLocalZOrder(3)

        local closeLabel = cc.Label:createWithSystemFont("FECHAR", "Arial", 14)
        closeLabel:setColor(cc.c3b(255, 255, 255))
        local close = cc.MenuItemLabel:create(closeLabel):onClicked(function()
            ui.playClick()
            root:removeFromParent()
        end)
        local closeBg = cc.LayerColor:create(cc.c4b(25, 25, 25, 255), 104, 32)
        closeBg:setPosition(cx - 52, modalY + 9)
        root:addChild(closeBg, 3)
        cc.Menu:create(close):move(cx, modalY + 25):addTo(root, 4)
    end

    for i, sd in ipairs(skillDefs) do
        local selectedSkill = sd
        local x = panelX + panelW * (0.12 + (i - 1) * 0.25)
        local y = display.top - H * 0.60
        ui.creamPanel(self, x - 23, y - 23, 46, 46)
        ui.icon(self, sd.icon, x, y, sd.icon == "roster_star_small.png" and 1.2 or 0.9)
        ui.label(self, sd.tag, x, y - 34, 11, cc.c3b(70, 62, 45))
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(0.38)
        hit:setScaleY(0.44)
        hit:onClicked(function()
            ui.playClick()
            showSkillDetails(selectedSkill)
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)
    end
    ui.label(self, "Toque em uma skill para ver os detalhes",
        pcx, display.top - H * 0.675, 11, cc.c3b(70, 62, 45))

    -- CUSTO pra upar (tenho/preciso) + botões de ação
    ui.label(self, "◆ Custo pra upar", panelX + 16, display.top - H * 0.72, 13, cc.c3b(96, 66, 12), "left")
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
    local xpHaveLabel = ui.label(self, "", panelX + 46, display.top - H * 0.77, 11, cc.c3b(45, 35, 20), "left")
    local shardsLabel = ui.label(self, "", panelX + 46, display.top - H * 0.815, 11, cc.c3b(45, 35, 20), "left")
    ui.icon(self, "xp_common.png", panelX + 28, display.top - H * 0.77, 0.35)
    ui.icon(self, "roster_star_small.png", panelX + 28, display.top - H * 0.815, 0.8)
    local lvLock, starLock
    local stoneLocks = {}

    refresh = function()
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
                panelX + panelW - 20 - (s - 1) * 18, display.top - H * 0.19):addTo(starsNode)
            star:setScale(0.75)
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
                refresh()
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
                refresh()
                return
            end
        end
        ui.toast(self, "Sem pedra dessa cor")
    end

    local btnY = display.bottom + H * 0.095
    local upgradeBtnW, upgradeBtnH = 118, 38
    local lvBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); doLevelUp() end)
    local lvSize = lvBtn:getContentSize()
    lvBtn:setScaleX(upgradeBtnW / lvSize.width)
    lvBtn:setScaleY(upgradeBtnH / lvSize.height)
    cc.Menu:create(lvBtn):move(panelX + panelW * 0.22, btnY):addTo(self, 5)
    ui.label(self, "Nível +", panelX + panelW * 0.22, btnY, 13, ui.INK_TEXT):setLocalZOrder(6)
    lvLock = ui.safeSprite("ui_lock.png")
    lvLock:setPosition(panelX + panelW * 0.22 + 43, btnY)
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
                refresh()
            elseif reason == "max" then
                ui.toast(self, "Este personagem ja possui " .. Progression.MAX_STARS .. " estrelas")
            else
                ui.toast(self, "Precisa de " .. cost .. " fragmentos")
            end
        end)
    local starSize = starBtn:getContentSize()
    starBtn:setScaleX(upgradeBtnW / starSize.width)
    starBtn:setScaleY(upgradeBtnH / starSize.height)
    cc.Menu:create(starBtn):move(panelX + panelW * 0.62, btnY):addTo(self, 5)
    ui.label(self, "Estrela +", panelX + panelW * 0.62, btnY, 13, ui.INK_TEXT):setLocalZOrder(6)
    starLock = ui.safeSprite("ui_lock.png")
    starLock:setPosition(panelX + panelW * 0.62 + 43, btnY)
    ui.fitNode(starLock, 17, 24)
    self:addChild(starLock, 7)

    -- pedras de atributo (5, compactas na base do lado esquerdo)
    local STONES = { { "green", "+HP" }, { "blue", "+ATK" }, { "purple", "+DEF" }, { "yellow", "+CRIT" }, { "red", "+Tudo" } }
    local stoneSpacing = 58
    local stoneStartX = Layout.centeredRow(FIG_X, #STONES, stoneSpacing)
    for i, s in ipairs(STONES) do
        local bx = stoneStartX + (i - 1) * stoneSpacing
        local sb = cc.MenuItemImage:create("hud/stone_" .. s[1] .. "1.png", "hud/stone_" .. s[1] .. "1.png")
            :onClicked(function() ui.playClick(); useStone(s[1]) end)
        sb:setScale(0.5)
        cc.Menu:create(sb):move(bx, display.bottom + H * 0.055):addTo(self, 5)
        ui.label(self, s[2], bx, display.bottom + H * 0.022, 11, cc.c3b(200, 205, 220))
        local stoneLock = ui.safeSprite("ui_lock.png")
        stoneLock:setPosition(bx, display.bottom + H * 0.055)
        ui.fitNode(stoneLock, 18, 25)
        self:addChild(stoneLock, 7)
        stoneLocks[s[1]] = stoneLock
    end

    refresh()

    ui.backButton(self, function()
        ui.enterPageScene(self, params.returnScene or "MainScene", true)
    end)
end

return CharacterDetailScene
