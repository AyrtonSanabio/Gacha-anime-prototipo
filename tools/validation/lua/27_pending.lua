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

test("financial_actions_rollback_multi_step_operations", function()
    local Actions=require("app.services.PlayerEconomyService")
    local state={playerCurrency={coin=100,diamond=100},inventory={},gachaPity={count=0},
        save=function()return false,"disk"end}
    local a=Actions.new({equipment={grant=function(s,key)s.inventory[key]=1;return true end}})
    local ok,reason=a:buy(state,{key="piece",currency="coin",price=10})
    assert(not ok and reason=="save" and state.playerCurrency.coin==100 and state.inventory.piece==nil)
    local rolls=0
    a=Actions.new({recruit={POOLS={premium={currency="diamond"}},hasCandidates=function()return true end,
        priceFor=function()return 10 end,rollOne=function(s)
            rolls=rolls+1;s.gachaPity.count=s.gachaPity.count+1;s.inventory.card=rolls
            if rolls==2 then return nil end;return {character={id=1}}
        end}})
    ok,reason=a:recruit(state,"anime","slug","premium",10,false)
    assert(not ok and reason=="invalid" and state.gachaPity.count==0 and state.inventory.card==nil)
    assert(state.playerCurrency.diamond==100)
    state.save=function()return true end
    a=Actions.new({equipment={upgrade=function(s)s.playerCurrency.coin=0;return false,"max"end}})
    ok,reason=a:equipment(state,"upgrade","x")
    assert(not ok and reason=="max" and state.playerCurrency.coin==100)
end)
