--[[
log.lua

Registro em ARQUIVO. O build nativo do Cocos abre um console proprio, e nada do
que ele imprime chega a um pipe -- tentar capturar a saida do HelloLua.exe por
subprocess devolve zero byte. Na pratica, quando uma tela quebrava o sintoma era
so "nao acontece nada", sem nenhum rastro para ler depois.

O arquivo fica ao lado do save (mesma pasta gravavel resolvida pela
persistence), tem tamanho limitado e nunca derruba o jogo: se nao conseguir
escrever, desiste em silencio.
]]

local M = {}

local ARQUIVO = "gacha_log.txt"
local LIMITE_BYTES = 256 * 1024

local caminhoResolvido

local function caminho()
    if caminhoResolvido ~= nil then return caminhoResolvido end
    local ok, persistence = pcall(require, "app.persistence")
    local pasta = ok and persistence.writablePath and persistence.writablePath() or nil
    if not pasta and cc and cc.FileUtils then
        pasta = cc.FileUtils:getInstance():getWritablePath()
    end
    caminhoResolvido = pasta and (pasta .. ARQUIVO) or false
    return caminhoResolvido
end

local function rotaciona(nome)
    local f = io.open(nome, "rb")
    if not f then return end
    local tamanho = f:seek("end")
    f:close()
    if tamanho and tamanho > LIMITE_BYTES then os.remove(nome) end
end

-- escreve uma linha; nunca lanca erro
function M.write(...)
    local nome = caminho()
    if not nome then return false end
    local partes = {}
    for i = 1, select("#", ...) do
        partes[#partes + 1] = tostring((select(i, ...)))
    end
    local linha = string.format("[%s] %s\n", os.date("%Y-%m-%d %H:%M:%S"),
        table.concat(partes, " "))
    local ok = pcall(function()
        rotaciona(nome)
        local f = io.open(nome, "a")
        if not f then return end
        f:write(linha)
        f:close()
    end)
    print(linha:sub(1, -2)) -- continua aparecendo no console quando ele existe
    return ok
end

function M.path()
    return caminho() or "(sem pasta gravavel)"
end

return M
