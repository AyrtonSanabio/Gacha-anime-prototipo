--[[
persistence.lua

Salva/carrega o estado do jogador em disco, pra sobreviver ao fechar/reabrir o
app (antes tudo era só memória de sessão). Escreve um arquivo Lua legível na
pasta gravável do próprio motor (cc.FileUtils:getWritablePath()) -- nada
hardcoded de caminho, nenhuma dependência externa, e dá pra abrir o save num
editor de texto pra depurar.

Formato do arquivo: `return { ... }` -- um literal Lua puro. Ler é só
carregar e executar o chunk; escrever é serializar a tabela de volta.

Só o SUBCONJUNTO persistente do shared_state passa por aqui (moeda/stamina/
diamante/comida, volume/música/fundo, pity, progresso de eventos/missões).
O gather do que salvar fica em shared_state.lua (dono do estado).
]]

local M = {}

-- ============================================================
-- SLOTS DE CONTA (Switch Account do Profile, padrão C5: 3 slots locais).
-- O slot ativo fica num meta-arquivo (gacha_slot.txt); o slot escolhido em
-- setSlot() só passa a valer no PRÓXIMO boot -- trocar em sessão viva
-- gravaria o estado da conta atual por cima da outra.
-- ============================================================
local SLOT_COUNT = 3
M.SLOT_COUNT = SLOT_COUNT
local bootSlot -- slot travado no boot desta sessão

-- ============================================================
-- Pasta do save -- CAMINHO FIXO, DE PROPÓSITO. NÃO "MELHORE" ISTO.
-- ============================================================
-- O simulador do Cocos Code IDE grava numa pasta própria, que varia entre
-- execuções e não é localizável no disco. Por isso o caminho é literal: é o
-- único jeito de o jogo sempre abrir A MESMA conta (changelog 21/07,
-- "UNLOCK RESOLVIDO").
--
-- HISTÓRICO (29/07): trocar isto por os.getenv("LOCALAPPDATA") quebrou o jogo.
-- Dentro do runtime do Cocos a resolução falhava, o save nunca era encontrado,
-- o jogo subia inteiro nos valores padrão e não gravava nada -- nem save nem
-- log. Sintoma visível: 16 personagens obtidos em vez de 264 e os recursos
-- exatamente iguais aos defaults do shared_state. Não repita.
--
-- Sim, é um caminho de máquina no código. É uma exceção consciente à regra 5
-- do REGRAS_DO_PROJETO.md, e vale mais que a regra porque sem ela o jogador
-- perde a conta.
local FORCED_SAVE_DIR = "C:/Users/admin/AppData/Local/HelloLua/"

-- exposta no fim do arquivo como M.writablePath: o log em arquivo precisa cair
-- na mesma pasta do save, senao vira caca ao tesouro na hora de ler.
local function writablePath()
    local override = os.getenv and os.getenv("GACHA_TEST_SAVE_DIR") or nil
    if override and override ~= "" then
        local last = override:sub(-1)
        if last ~= "/" and last ~= "\\" then override = override .. "/" end
        return override
    end

    -- O handle É FECHADO: um io.open esquecido sobre o próprio gacha_save.lua
    -- faz o os.rename do backup falhar no Windows dentro de M.save.
    local probe = io.open(FORCED_SAVE_DIR .. "gacha_save.lua", "r")
    if probe then
        probe:close()
        return FORCED_SAVE_DIR
    end
    return cc.FileUtils:getInstance():getWritablePath()
end

local function slotMetaPath()
    return writablePath() .. "gacha_slot.txt"
end

local function readSlotMeta()
    local f = io.open(slotMetaPath(), "r")
    if not f then return 1 end
    local n = tonumber(f:read("*a"))
    f:close()
    if n and n >= 1 and n <= M.SLOT_COUNT then return math.floor(n) end
    return 1
end

-- slot em uso NESTA sessão (lido uma vez e travado)
function M.currentSlot()
    if not bootSlot then bootSlot = readSlotMeta() end
    return bootSlot
end

-- slot que valerá no próximo boot (pode diferir do atual após setSlot)
function M.pendingSlot()
    return readSlotMeta()
end

-- agenda a troca de conta pro próximo boot. Devolve true/false.
function M.setSlot(n)
    if type(n) ~= "number" or n < 1 or n > M.SLOT_COUNT then return false end
    local f = io.open(slotMetaPath(), "w")
    if not f then return false end
    f:write(tostring(math.floor(n)))
    f:close()
    return true
end

local function savePathForSlot(slot)
    -- slot 1 mantém o nome antigo (compatível com o save existente)
    local suffix = slot == 1 and "" or ("_slot" .. slot)
    return writablePath() .. "gacha_save" .. suffix .. ".lua"
end

local function savePath()
    return savePathForSlot(M.currentSlot())
end

local function readSavedTable(path, quiet)
    local f = io.open(path, "r")
    if not f then return nil, "missing" end
    local content = f:read("*a")
    f:close()
    if not content or content == "" then return nil, "empty" end

    local chunk, compileError = loadstring(content)
    if not chunk then
        if not quiet then
            print("[persistence] save corrompido (não compilou): " .. tostring(compileError))
        end
        return nil, "compile"
    end

    -- O save só precisa avaliar literais. Um ambiente vazio impede que um
    -- arquivo alterado execute funções globais durante a carga.
    if setfenv then setfenv(chunk, {}) end
    local ok, result = pcall(chunk)
    if not ok or type(result) ~= "table" then
        if not quiet then
            print("[persistence] save corrompido (não é tabela)")
        end
        return nil, "invalid"
    end
    return result
end

-- serializa um valor Lua (número/string/bool/tabela) como literal Lua.
-- Tabelas viram {chave = valor} ou {v1, v2, ...} conforme sejam hash ou array.
local function serialize(value, indent)
    indent = indent or ""
    local t = type(value)
    if t == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            error("número não finito no estado persistente")
        end
        -- %.14g preserva inteiros grandes (moeda) e frações (volume) sem lixo
        return string.format("%.14g", value)
    elseif t == "boolean" then
        return tostring(value)
    elseif t == "string" then
        return string.format("%q", value)
    elseif t == "table" then
        local nextIndent = indent .. "  "
        local parts = { "{\n" }

        local isArray = true
        local count = 0
        for k in pairs(value) do
            count = count + 1
            if type(k) ~= "number" then isArray = false end
        end
        isArray = isArray and count == #value

        if isArray then
            for i = 1, #value do
                parts[#parts + 1] = nextIndent .. serialize(value[i], nextIndent) .. ",\n"
            end
        else
            for k, v in pairs(value) do
                if type(v) ~= "function" then
                    local key
                    if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                        key = k
                    else
                        key = "[" .. serialize(k, nextIndent) .. "]"
                    end
                    parts[#parts + 1] = nextIndent .. key .. " = " .. serialize(v, nextIndent) .. ",\n"
                end
            end
        end
        parts[#parts + 1] = indent .. "}"
        return table.concat(parts)
    end
    return "nil"
end

-- Texto do último save gravado com sucesso. Serve pra pular gravação quando
-- nada mudou: o estado é salvo de 63 pontos diferentes do jogo (cada moeda
-- ganha, cada tentativa de evento, cada batalha) e boa parte dessas chamadas
-- acontece sem alteração nenhuma no subconjunto persistido.
local lastSavedBody

-- grava `data` no arquivo de save. Devolve true/false (nunca lança).
function M.save(data)
    local ok, body = pcall(serialize, data, "")
    if not ok then
        print("[persistence] falha ao serializar: " .. tostring(body))
        return false
    end
    local path = savePath()

    -- Nada mudou desde a última gravação: não há o que fazer. Só vale o atalho
    -- se o arquivo realmente existir -- senão um wipe()/apagar externo deixaria
    -- o jogo achando que salvou.
    if lastSavedBody == body then
        local atual = io.open(path, "r")
        if atual then
            atual:close()
            return true
        end
    end

    local conteudo = "return " .. body .. "\n"

    -- Valida ANTES de tocar no disco, compilando o próprio texto em memória.
    -- Antes isso era feito relendo e recompilando o arquivo temporário: mesma
    -- garantia (o texto é carregável), com uma leitura de disco a mais por save.
    local chunk, erroCompilacao = loadstring(conteudo)
    if not chunk then
        print("[persistence] serialização não compilou: " .. tostring(erroCompilacao))
        return false
    end

    local tempPath = path .. ".tmp"
    local backupPath = path .. ".bak"
    local f = io.open(tempPath, "w")
    if not f then
        print("[persistence] não consegui abrir o save temporário pra escrita")
        return false
    end

    local writeOk, writeError = pcall(function()
        f:write(conteudo)
        f:flush()
        f:close()
    end)
    if not writeOk then
        pcall(function() f:close() end)
        os.remove(tempPath)
        print("[persistence] falha ao escrever: " .. tostring(writeError))
        return false
    end

    -- A validação em memória não cobre escrita truncada (disco cheio, por
    -- exemplo), então conferimos o tamanho do que foi realmente gravado.
    -- No Windows o modo texto troca \n por \r\n, então o arquivo sai MAIOR que
    -- a string: a checagem tem que ser ">=", não igualdade.
    local escrito = io.open(tempPath, "rb")
    local tamanho = escrito and escrito:seek("end") or -1
    if escrito then escrito:close() end
    if tamanho < #conteudo then
        os.remove(tempPath)
        print("[persistence] save temporário saiu truncado (" .. tostring(tamanho)
            .. " de " .. #conteudo .. " bytes)")
        return false
    end

    local previous = io.open(path, "r")
    local hadPrevious = previous ~= nil
    if previous then previous:close() end
    if hadPrevious then
        os.remove(backupPath)
        local moved = os.rename(path, backupPath)
        if not moved then
            os.remove(tempPath)
            print("[persistence] não consegui criar o backup do save")
            return false
        end
    end

    local installed = os.rename(tempPath, path)
    if not installed then
        if hadPrevious then os.rename(backupPath, path) end
        os.remove(tempPath)
        print("[persistence] não consegui instalar o novo save")
        return false
    end
    lastSavedBody = body
    return true
end

-- lê o arquivo de save. Devolve a tabela salva, ou nil se não existir/estiver
-- corrompido (nesse caso o chamador cai nos defaults).
function M.load()
    local path = savePath()
    local result, reason = readSavedTable(path, false)
    if result then return result end

    local backup = readSavedTable(path .. ".bak", true)
    if backup then
        print("[persistence] save principal inválido (" .. tostring(reason) .. "); backup recuperado")
        return backup
    end
    return nil
end

-- Leitura/escrita de outro slot local sem trocar a conta ativa. Friends usa
-- esta fronteira para entregar presentes e ler a formação salva do amigo.
function M.loadSlot(slot)
    slot = tonumber(slot)
    if not slot or slot % 1 ~= 0 or slot < 1 or slot > M.SLOT_COUNT then return nil end
    local path = savePathForSlot(slot)
    local result = readSavedTable(path, true)
    if result then return result end
    return readSavedTable(path .. ".bak", true)
end

function M.saveSlot(slot, data)
    slot = tonumber(slot)
    if not slot or slot % 1 ~= 0 or slot < 1 or slot > M.SLOT_COUNT then return false end
    if slot == M.currentSlot() then return M.save(data) end

    local ok, body = pcall(serialize, data, "")
    if not ok then return false end
    local content = "return " .. body .. "\n"
    if not loadstring(content) then return false end

    local path = savePathForSlot(slot)
    local tempPath, backupPath = path .. ".tmp", path .. ".bak"
    local file = io.open(tempPath, "w")
    if not file then return false end
    local writeOk = pcall(function()
        file:write(content)
        file:flush()
        file:close()
    end)
    if not writeOk then
        pcall(function() file:close() end)
        os.remove(tempPath)
        return false
    end

    local existing = io.open(path, "r")
    local hadPrevious = existing ~= nil
    if existing then existing:close() end
    if hadPrevious then
        os.remove(backupPath)
        if not os.rename(path, backupPath) then
            os.remove(tempPath)
            return false
        end
    end
    if not os.rename(tempPath, path) then
        if hadPrevious then os.rename(backupPath, path) end
        os.remove(tempPath)
        return false
    end
    return true
end

-- apaga o save (útil pra "resetar progresso" ou em teste)
function M.wipe()
    local path = savePath()
    os.remove(path)
    os.remove(path .. ".tmp")
    os.remove(path .. ".bak")
    -- sem isso, um save com os MESMOS dados logo após o wipe cairia no atalho
    -- de "nada mudou" e o arquivo nunca seria recriado
    lastSavedBody = nil
end

M.savePath = savePath
M.writablePath = writablePath

return M
