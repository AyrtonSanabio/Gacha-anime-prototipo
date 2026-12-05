test("transactions_restore_graph_and_defer_persistence", function()
    local S = require("app.services.StateService")
    local writes = 0
    local state = { playerCurrency = {coin=10}, inventory={item=1}, save=function() writes=writes+1 end }
    local coins, inventory = state.playerCurrency, state.inventory
    state.alias, state.self = inventory, state
    local ok, reason = S.transaction(state, function(s)
        S.spendCurrency(s,"coin",4); s.inventory.item=2; s.inventory={other=3}; s.new=true
        s.save(); S.commit(s)
        return false,"denied"
    end)
    assert(not ok and reason=="denied" and writes==0)
    assert(state.playerCurrency==coins and coins.coin==10 and state.inventory==inventory)
    assert(inventory.item==1 and state.alias==inventory and state.self==state and state.new==nil)
    assert(state.statistics==nil)
    assert(not pcall(function() S.transaction(state,function(s) s.inventory.item=9; error("fail") end) end))
    assert(inventory.item==1 and writes==0)
    assert(S.transaction(state,function(s)
        S.spendCurrency(s,"coin",2)
        assert(not S.transaction(s,function(t) S.spendCurrency(t,"coin",3); return false end))
        assert(s.playerCurrency.coin==8)
        s.save()
        return "accepted"
    end))
    assert(writes==1 and coins.coin==8)
    state.save=function() return false,"disk" end
    ok, reason = S.transaction(state,function(s) S.spendCurrency(s,"coin",2) end)
    assert(not ok and reason=="disk" and coins.coin==8)
    state.save=function() error("disk exception") end
    assert(not pcall(function() S.transaction(state,function(s) S.spendCurrency(s,"coin",2) end) end))
    assert(coins.coin==8)
end)

test("battle_session_factory_is_engine_independent", function()
    local Factory = require("app.battle.BattleSessionFactory")
    local Data = require("app.logic.CharacterData")
    local ids = {}
    for i=1,6 do ids[i]=Data.sampleRoster[i].id end
    local function state() return { formation={slots=ids}, ownedCharacters=ids, charEquip={}, inventory={}, save=function() error("factory nao persiste") end } end
    local factory=Factory.new({dayKey=function() return "fixed" end})
    local a=assert(factory:create(state(), {mode="quick",enemy={targetPower=40000}}))
    local b=assert(factory:create(state(), {mode="quick",enemy={targetPower=40000}}))
    assert(#a.playerUnits==6 and #a.enemyUnits==6 and a.battle.player==a.playerUnits)
    for i=1,6 do
        assert(a.enemyUnits[i].id==b.enemyUnits[i].id and a.enemyUnits[i].hp==b.enemyUnits[i].hp)
    end
    local empty, reason=factory:create({formation={slots={}}})
    assert(empty==nil and reason)
end)
