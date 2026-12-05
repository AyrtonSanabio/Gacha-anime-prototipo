local M={}
function M.prepareStats(state,stats,deps) deps.tower.applyBlessings(state,stats) end
function M.prepareBattle(state,battle,deps)
    local bonus=deps.tower.startingSpBonus(state)
    for _,unit in ipairs(battle.player) do unit.sp=math.min(unit.maxSp,unit.sp+bonus) end
end
function M.resolve(state,ctx,deps)
    local r=deps.tower.resolveBattle(state,ctx.won)
    return {kind="tower",won=r.won,floor=r.floor,coin=r.coin,diamond=r.diamondBonus,blessing=r.blessing}
end
return M
