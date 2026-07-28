--[[
BattleStage.lua

Geometria do palco de batalha: onde cada um dos 6 personagens de cada time fica
plantado, com que altura e em que ordem de desenho. Modulo PURO -- recebe as
dimensoes da tela e devolve numeros, sem tocar em cocos.

As fracoes foram recalibradas pela segunda referencia enviada pelo usuario:
dois times 6x6, corredor central livre e retratos de estado no rodape. Cada time
usa a mesma grade 3x2 da referencia: tres colunas igualmente espacadas em duas
fileiras, em vez de duas colunas verticais de tres personagens.

Nada de constante de layout solta na view: mexer no enquadramento e mexer aqui.
]]

local M = {}

-- ============================================================
-- Fracoes de referencia (ver docs/PALCO_DE_BATALHA_2026-07-23.md)
-- ============================================================
M.REFERENCE = {
    -- Com a grade 3x2 ha largura suficiente para figuras maiores. A fileira
    -- traseira fica apenas 10% menor, preservando profundidade sem miniaturizar.
    frontHeight = 0.420,
    backScale = 0.90,

    -- Pes das duas fileiras. A frontal nasce logo acima dos retratos; a traseira
    -- termina abaixo da barra superior.
    frontFeet = 0.225,
    backFeet = 0.485,

    -- Distancias da propria borda. O passo e exatamente 0,12 W entre colunas.
    -- A fileira de tras recua 0,018 W para criar a diagonal da referencia sem
    -- destruir a regularidade do espacamento.
    columnOffsets = { 0.100, 0.220, 0.340 },
    backRowShift = -0.018,

    -- teto de largura por personagem, em fracao da propria altura. Pose aberta
    -- encolhe em vez de invadir o vizinho.
    maxWidthRatio = 0.60,

    -- Faixa inferior exclusiva dos retratos, barras de HP e ultimate.
    hudHeight = 0.205,
}

-- ============================================================
-- Movimento ocioso dos lutadores no palco.
-- Pedido do usuario (2026-07-23): os personagens ficam PARADOS na batalha.
-- Aqui so mora o movimento CONTINUO (o que acontece sem ninguem agir). Reacao
-- de combate -- investida do atacante, recuo de quem leva o golpe, queda de
-- quem morre -- nao passa por estas chaves: aquilo e a batalha acontecendo,
-- nao idle.
-- ============================================================
M.MOTION = {
    -- cicla a folha de 6 poses de 03_HUD_MAIN (hud_idle_data.lua). Desligado,
    -- o palco usa a arte de corpo inteiro estatica -- que tambem evita carregar
    -- 6 texturas por personagem, 72 no combate 6x6.
    idleFrames = false,
    -- respiro de escala + balanco vertical das figuras estaticas.
    breathe = false,
    -- levitacao de quem esta disponivel para escolha. O brilho no chao ja marca
    -- o estado sozinho, entao desligar isso nao tira informacao nenhuma.
    selectionHover = false,
}

-- Slot -> { line = "front"|"back", column = 1..3 }.
-- Espelha o contrato de Combat.lua: slot <= 3 e fila da frente.
M.SLOT_GRID = {
    { line = "front", column = 1 },
    { line = "front", column = 2 },
    { line = "front", column = 3 },
    { line = "back",  column = 1 },
    { line = "back",  column = 2 },
    { line = "back",  column = 3 },
}

-- ============================================================
-- screen = { left, right, bottom, width, height }
-- team   = "player" (olhando para a direita) | "enemy" (espelhado)
-- Retorna array de 6: { slot, x, feetY, height, maxWidth,
--                       column, line, mirrored, z }
-- ============================================================
function M.slots(team, screen, teamSize)
    local R = M.REFERENCE
    local W, H = screen.width, screen.height
    local mirrored = team == "enemy"
    -- borda do proprio time: o jogador cresce a partir da esquerda, o inimigo a
    -- partir da direita. `edge + dir * offset` cobre os dois casos.
    local edge = mirrored and screen.right or screen.left
    local dir = mirrored and -1 or 1

    local out = {}
    for slot = 1, (teamSize or #M.SLOT_GRID) do
        local grid = M.SLOT_GRID[slot] or M.SLOT_GRID[#M.SLOT_GRID]
        local front = grid.line == "front"
        local scale = front and 1.0 or R.backScale
        local rowShift = front and 0 or R.backRowShift
        local offset = (R.columnOffsets[grid.column] + rowShift) * W
        local height = R.frontHeight * H * scale

        out[slot] = {
            slot = slot,
            line = grid.line,
            column = grid.column,
            mirrored = mirrored,
            x = edge + dir * offset,
            feetY = screen.bottom + (front and R.frontFeet or R.backFeet) * H,
            height = height,
            maxWidth = height * R.maxWidthRatio,
            -- A fileira frontal sempre cobre a traseira. Dentro da fileira, a
            -- coluna mais proxima do centro fica por cima em poses largas.
            z = (front and 30 or 10) + grid.column,
        }
    end
    return out
end

-- Faixas livres para o HUD, DERIVADAS do palco (nao sao numeros a parte que
-- podem sair de sincronia com ele): topY = topo do personagem mais alto,
-- bottomY = topo da faixa dedicada aos retratos. O HUD nao depende mais da
-- posicao de placas presas aos pes dos personagens.
function M.hudBands(screen)
    local R = M.REFERENCE
    local topY = screen.bottom
    for _, spec in ipairs(M.slots("player", screen)) do
        topY = math.max(topY, spec.feetY + spec.height)
    end
    return {
        topY = topY,
        bottomY = screen.bottom + R.hudHeight * screen.height,
    }
end

return M
