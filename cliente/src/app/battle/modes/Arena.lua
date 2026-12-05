local M={}
function M.resolve(state,ctx,deps)
    local ok,r=deps.arena.resolveBattle(state,ctx.pending.arena,ctx.won,deps.random,true,deps.now())
    return {kind="arena",accepted=ok,won=ok and r.won,coin=ok and r.coin,rankChange=ok and r.rankChange}
end
return M
