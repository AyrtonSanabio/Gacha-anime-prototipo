local M={}
function M.resolve(state,ctx) return {kind="friend",won=ctx.won,name=ctx.pending.friendName or "amigo"} end
return M
