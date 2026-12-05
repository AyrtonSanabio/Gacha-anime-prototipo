test("market_never_confirms_failed_save", function()
    local Market=require("app.logic.BellyMarket")
    local S=require("app.services.StateService")
    local state={playerCurrency={coin=0,diamond=100},save=function()return false,"disk"end}
    local ok,reason=Market.claim(state,2,1800)
    assert(not ok and reason=="save" and state.playerCurrency.coin==0 and state.playerCurrency.diamond==100)
    assert(state.bellyMarket==nil and state.statistics==nil)
    state.save=function()error("disk")end
    ok,reason=Market.claim(state,2,1800)
    assert(not ok and reason=="save" and state.playerCurrency.diamond==100)
    local writes=0;state.save=function()writes=writes+1;return true end
    ok=Market.claim(state,2,1800)
    assert(ok and writes==1 and state.playerCurrency.diamond==80)
    ok,reason=Market.claim(state,2,1800)
    assert(not ok and writes==1)
    ok,reason=S.tryTransaction(state,function(s)s.playerCurrency.diamond=0;return false,"currency"end)
    assert(not ok and reason=="currency" and state.playerCurrency.diamond==80)
end)
