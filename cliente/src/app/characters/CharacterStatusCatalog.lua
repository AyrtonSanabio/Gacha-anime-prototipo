local M = {}

local SPECIAL_STATUS = {
    graceMark = { label="Marcado", short="MAR", polarity="negative", color={235,105,90} },
    wetMark = { label="Molhado", short="MOL", polarity="negative", color={90,175,245} },
    damageDown = { label="Dano reduzido", short="DAN", polarity="negative", color={225,105,105} },
    weakenIncoming = { label="Ataque enfraquecido", short="FRA", polarity="negative", color={220,125,125} },
    ultTax = { label="Ultimate mais cara", short="SP+", polarity="negative", color={220,120,120} },
    basicOnly = { label="Somente básico", short="BAS", polarity="negative", color={215,125,100} },
    confused = { label="Confusão", short="CON", polarity="negative", color={210,115,220} },
    devilContract = { label="Contrato", short="CTR", polarity="negative", color={195,80,105} },
    spGainDown = { label="Ganho de SP reduzido", short="SP-", polarity="negative", color={215,115,115} },
    noResource = { label="Sem SP/carga", short="0SP", polarity="negative", color={225,95,95} },
    healDown = { label="Cura reduzida", short="CUR", polarity="negative", color={215,105,105} },
    shieldDown = { label="Escudo reduzido", short="ESC", polarity="negative", color={215,105,105} },
    invertBuff = { label="Próximo buff invertido", short="INV", polarity="negative", color={205,105,190} },
    dodgeNext = { label="Esquiva preparada", short="ESQ", polarity="positive", color={110,205,165} },
    counterGuard = { label="Contra-ataque preparado", short="REV", polarity="positive", color={110,205,165} },
    teamCounter = { label="Proteção por contra-ataque", short="PRO", polarity="positive", color={105,195,225} },
    meditate = { label="Meditação", short="MED", polarity="positive", color={115,205,180} },
    damageBuff = { label="Dano aumentado", short="ATK", polarity="positive", color={120,220,145} },
    amplifyBuff = { label="Buffs ampliados", short="AMP", polarity="positive", color={120,215,155} },
    stealHealing = { label="Roubo de cura", short="RCR", polarity="positive", color={115,215,155} },
    guardianBasic = { label="Interposicao", short="20%", polarity="positive", color={105,195,225} },
    guardianWall = { label="Muralha", short="50%", polarity="positive", color={105,195,225} },
    guardianFortress = { label="Fortaleza", short="100%", polarity="positive", color={95,185,235} },
    plates = { label="Placas", short="PLC", polarity="positive", color={150,195,220} },
    warMachine = { label="Maquina de Guerra", short="80%", polarity="positive", color={225,155,90} },
    bluePressure = { label="Pressao Azul", short="AZL", polarity="positive", color={95,165,240} },
    blueTaunt = { label="Orgulho Blue", short="ATR", polarity="positive", color={95,165,240} },
    -- lote 2026-08-02
    contract = { label="Contrato", short="CTT", polarity="negative", color={120,150,255} },
    temperature = { label="Temperatura", short="TMP", polarity="negative", color={255,140,80} },
    amaterasu = { label="Chama Negra", short="AMT", polarity="negative", color={80,60,90} },
    pacified = { label="Pacificado", short="PAZ", polarity="negative", color={255,180,90} },
    healBlock = { label="Cura bloqueada", short="XCU", polarity="negative", color={215,105,105} },
    shadows = { label="Sombras", short="SMB", polarity="positive", color={110,95,160} },
    mahoraga = { label="Adaptacao", short="ADP", polarity="positive", color={150,130,200} },
    fury = { label="Furia", short="FUR", polarity="positive", color={255,215,80} },
    hype = { label="Empolgacao", short="EMP", polarity="positive", color={255,150,200} },
    sage = { label="Energia Natural", short="NAT", polarity="positive", color={140,220,140} },
    sageMode = { label="Modo Sabio", short="SAB", polarity="positive", color={255,180,90} },
    moons = { label="Luas", short="LUA", polarity="positive", color={190,210,255} },
    dodges = { label="Instinto", short="INS", polarity="positive", color={200,225,255} },
    ssjForm = { label="Super Saiyajin", short="SSJ", polarity="positive", color={255,215,80} },
    concentrate = { label="Concentracao", short="KI+", polarity="positive", color={120,190,255} },
    disguised = { label="Disfarcado", short="DSF", polarity="positive", color={150,200,255} },
    knockdown = { label="Quedas", short="KO", polarity="negative", color={235,120,90} },
    debt = { label="Divida", short="DIV", polarity="negative", color={200,170,90} },
    debtForced = { label="Cobrado", short="COB", polarity="negative", color={200,150,80} },
    cityBoss = { label="Dono da Cidade", short="DON", polarity="positive", color={210,180,100} },
    frankyRebuild = { label="Escudo reserva", short="RES", polarity="positive", color={120,200,230} },
    ember = { label="Brasa", short="BRA", polarity="negative", color={255,130,60} },
    parasite = { label="Parasita", short="PAR", polarity="negative", color={225,120,220} },
    homework = { label="Licao de Casa", short="LIC", polarity="negative", color={230,170,90} },
    parasol = { label="Guarda-Sol", short="SOL", polarity="positive", color={255,220,120} },
    shrine = { label="Santuario", short="SAN", polarity="negative", color={190,60,70} },
    hate = { label="Odio Acumulado", short="ODI+", polarity="positive", color={200,70,90} },
    deathWard = { label="Fora de perigo", short="VIV", polarity="positive", color={130,235,180} },
    clones = { label="Clones", short="CLO", polarity="positive", color={245,180,70} },
    phased = { label="Passo Dimensional", short="DIM", polarity="positive", color={150,130,235} },
    giftTrap = { label="Embrulho", short="PRE", polarity="negative", color={225,95,110} },
    gear2 = { label="Gear Second", short="GR2", polarity="positive", color={240,110,90} },
    loot = { label="Saque", short="SAQ", polarity="positive", color={230,200,90} },
    undying = { label="Nao Cai", short="IMO", polarity="positive", color={225,180,70} },
    cityBoost = { label="Dono da Cidade", short="CID", polarity="positive", color={215,175,90} },
    congelado = { label="Congelado", short="GEL", polarity="negative", color={140,215,245} },
    estatica = { label="Estatica", short="EST", polarity="negative", color={245,225,120} },
    berserk = { label="Furia Berserker", short="FUR", polarity="positive", color={200,60,55} },
    exhausted = { label="Exausto", short="EXA", polarity="negative", color={190,150,90} },
    borrowedBody = { label="Corpo emprestado", short="CRP", polarity="negative", color={200,110,180} },
    susanoo = { label="Susanoo", short="SUS", polarity="positive", color={150,110,220} },
    visions = { label="Visoes", short="VIS", polarity="positive", color={225,150,200} },
    soaked = { label="Encharcado", short="AGU", polarity="negative", color={110,190,240} },
    hateMark = { label="Alvo do Odio", short="ODI", polarity="negative", color={200,70,90} },
}

-- Metadados visuais vivem no catalogo, nunca na BattleScene. Um estado novo
-- recebe apresentacao padrao automaticamente; estados que representam uma
-- marca no alvo ganham um marcador proprio sobre a figura.
local MARKERS = {
    hateMark = { glyph = "ODI", shape = "flame", asset = "status_amaterasu.png" },
    contract = { glyph = "CTR", shape = "square" },
    devilContract = { glyph = "CTR", shape = "square" },
    debt = { glyph = "$", shape = "coin" },
    parasite = { glyph = "PAR", shape = "diamond" },
    ember = { glyph = "BRA", shape = "flame" },
    homework = { glyph = "LIC", shape = "page" },
}

local ICONS = {
    dodgeNext = "ESQ", counterGuard = "REV", teamCounter = "PRO",
    meditate = "MED", damageBuff = "ATK", amplifyBuff = "AMP",
    guardianBasic = "G1", guardianWall = "G2", guardianFortress = "G3",
    plates = "PLC", warMachine = "WAR", susanoo = "SUS",
    damageDown = "DAN", weakenIncoming = "FRA", ultTax = "SP+",
    basicOnly = "BAS", confused = "CON", spGainDown = "SP-",
    noResource = "0SP", healDown = "CUR", shieldDown = "ESC",
    healBlock = "XCU", knockdown = "KO", exhausted = "EXA",
}

for key, meta in pairs(SPECIAL_STATUS) do
    meta.icon = ICONS[key] or meta.short or (meta.polarity == "negative" and "-" or "+")
    meta.marker = MARKERS[key]
end

function M.definition(key)
    return SPECIAL_STATUS[key]
end

function M.statusList(unit)
    local out = {}
    for key, state in pairs(unit.special or {}) do
        local meta = SPECIAL_STATUS[key]
        if meta and type(state) == "table" and (state.turns == nil or state.turns > 0) then
            out[#out + 1] = {
                key = key, label = meta.label, short = meta.short,
                polarity = meta.polarity, color = meta.color, icon = meta.icon,
                marker = meta.marker, dur = state.turns,
                -- acumulos sao guardados como { value = N } SEM turns, entao ate
                -- aqui o chip so tinha a duracao para mostrar -- e ela e nil.
                -- Resultado: um alvo com 1 Brasa e um com 8 apareciam iguais.
                value = state.value,
            }
        end
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

function M.activeMarkers(unit)
    local out = {}
    for _, status in ipairs(M.statusList(unit)) do
        if status.marker then out[#out + 1] = status end
    end
    return out
end

return M
