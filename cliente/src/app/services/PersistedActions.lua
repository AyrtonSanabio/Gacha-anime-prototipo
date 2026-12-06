-- Adapta APIs legadas sem mudar suas tuplas de retorno. Saves internos sao
-- adiados ate o fim da operacao. Recusas e falhas restauram o grafo inteiro.
local StateService = require("app.services.StateService")
local M = {}
local function pack(...) return { n = select("#", ...), ... } end
function M.wrap(module, name, options)
    options = options or {}
    local action = assert(module[name], name)
    module[name] = function(state, ...)
        local args = pack(...)
        -- Modelos puros/fixtures sem repositorio mantem o contrato sem I/O.
        if type(state.save) ~= "function" then return action(state, unpack(args, 1, args.n)) end
        -- Chamadores com transacao propria controlam o unico commit externo.
        if options.deferArgument and args[options.deferArgument] then
            return action(state, unpack(args, 1, args.n))
        end
        local values
        local ok, reason = StateService.tryTransaction(state, function(current)
            values = pack(action(current, unpack(args, 1, args.n)))
            if not options.acceptFalse and values[1] == false then return false, values end
            if options.nilFailure and values[1] == nil then return false, values end
            return true
        end, { onlyRequested = true })
        if ok or reason == values then return unpack(values, 1, values.n) end
        if options.nilFailure then return nil, reason end
        return false, reason
    end
end
return M
