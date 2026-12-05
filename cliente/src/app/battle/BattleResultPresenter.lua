-- Converte resultados de dominio em texto. Nao concede premios nem salva.
local M={}
local TEXT={
    defeat=function() return "Ajuste a formacao ou fortaleca a equipe." end,
    replay=function() return "Replay concluido: sem novas recompensas" end,
    reward=function(r)
        local s="+"..r.coin.." moedas | +"..r.xp.." XP por personagem"
        return s..(r.diamond and (" | +"..r.diamond.." diamantes") or "")
    end,
    friend=function(r) return (r.won and "Vitoria" or "Derrota").." amistosa contra "..r.name end,
    arena=function(r)
        if not r.accepted then return "Limite diario da Arena atingido" end
        if r.won then return "+"..r.coin.." moedas | rank melhorou "..r.rankChange end
        return "Rank caiu "..r.rankChange.." posicoes"
    end,
    tower=function(r)
        if not r.won then return "A escalada parou no andar "..r.floor end
        local s="Andar "..r.floor.." concluido | +"..r.coin.." moedas"
        if (r.diamond or 0)>0 then s=s.." | +"..r.diamond.." diamantes" end
        if r.blessing then s=s.." | novo poder liberado" end
        return s
    end,
    explore=function(r)
        local labels={empty="Expedicao encerrada",retreat="A expedicao recuou sem recompensa",
            stone="Pedra de evolucao encontrada",conversion="Despensa cheia; recompensa convertida em experiencia"}
        if r.code=="coin" then return "+"..r.coin.." moedas da expedicao" end
        if r.code=="food" then return "+"..r.food.." comida da expedicao" end
        return labels[r.code] or "Expedicao encerrada"
    end,
}
function M.text(outcome) return assert(TEXT[outcome.kind],"resultado desconhecido")(outcome) end
return M
