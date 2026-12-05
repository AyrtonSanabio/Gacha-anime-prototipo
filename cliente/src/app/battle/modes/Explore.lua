local M={}
function M.resolve(state,ctx,deps)
    return deps.explore.resolveBattle(state,ctx.won,{random=deps.random,now=deps.now()})
end
return M
