-- Consulta modal preserva a pausa anterior e retoma o fluxo uma unica vez.
local M = {}
M.__index = M
function M.new(context) return setmetatable({ ctx = context }, M) end

function M:show(title, message)
    if self.active then return false end
    self.active = true
    local wasPaused = self.ctx.isPaused()
    self.ctx.setPaused(true)
    self.ctx.showPanel({ title = title, message = message, options = {}, cancelText = "FECHAR",
        onCancel = function()
            if not self.active then return end
            self.active = false
            self.ctx.setPaused(wasPaused)
            if not wasPaused then self.ctx.resume() end
        end })
    return true
end

return M
