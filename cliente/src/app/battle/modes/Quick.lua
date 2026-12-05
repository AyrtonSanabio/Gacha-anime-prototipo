local M={}
function M.resolve(state, ctx, deps)
    if not ctx.won then return {kind="defeat"} end
    local r=deps.config.quickRewards
    local coin,xp=r.coinBase+ctx.round*r.coinPerRound,r.xpBase+ctx.round*r.xpPerRound
    deps.state.addCurrency(state,"coin",coin)
    for _,c in ipairs(ctx.characters) do deps.progression.addXp(state,c.id,xp) end
    return {kind="reward",coin=coin,xp=xp}
end
return M
