local M={}
local TEXT={
    save="Nao foi possivel salvar. Nada foi consumido; tente novamente.",
    operation="Nao foi possivel concluir. Nada foi consumido.",
    currency="Recursos insuficientes.",empty="Sem itens disponiveis.",
    max="Limite de evolucao atingido.",cooldown="Recrutamento gratis ainda indisponivel.",
    shards="Fragmentos insuficientes.",coin="Moedas insuficientes.",not_found="Item nao encontrado.",
    limit="Limite diario atingido.",invalid="Operacao indisponivel.",
}
function M.message(code) return TEXT[code] or tostring(code or "Operacao indisponivel.") end
return M
