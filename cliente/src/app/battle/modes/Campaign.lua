local Quick=require("app.battle.modes.Quick")
local M={}
function M.resolve(state,ctx,deps)
    if not ctx.won or not ctx.pending.stageId then return Quick.resolve(state,ctx,deps) end
    local reward,first=deps.campaign.completeStage(state,ctx.pending.stageId,true)
    if not first or not reward then return {kind="replay"} end
    return {kind="reward",coin=reward.coin,xp=reward.xp,diamond=reward.diamond}
end
return M
