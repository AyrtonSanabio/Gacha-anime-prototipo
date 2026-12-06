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

test("headless_direct_flow_and_event_reports_match_legacy_contract", function()
    local C=require("app.logic.Combat")
    local Flow=require("app.battle.BattleTurnController")
    local Selection=require("app.battle.BattleSelection")
    local Choice=require("app.battle.BattleChoiceController")
    local Report=require("app.logic.BattleReport")
    local a=C.makeRawUnit({id=20029,name="A",hp=1000,atk=100,team="player",slot=1})
    local b=C.makeRawUnit({id=20030,name="B",hp=1000,atk=100,team="enemy",slot=1})
    local battle=C.newBattle({a},{b},{random=function(lo,hi)if lo then return lo end;return .5 end})
    local flow=Flow.new(battle,{maxRounds=4})
    local oldReport,newReport=Report.new({a},{b}),Report.new({a},{b})
    local actions=0
    local function execute(actor,action,target)
        flow:beginAction()
        local beforeA,beforeB=a.hp,b.hp
        local event=assert(C.execute(battle,{actor={team=actor.team,slot=actor.slot},action=action,
            target=target and {team=target.team,slot=target.slot}}))
        local changes={{unit=a,before=beforeA,after=a.hp},{unit=b,before=beforeB,after=b.hp}}
        local indirect={}
        for _,dot in ipairs(event.tick and event.tick.events or {})do
            indirect[#indirect+1]={target=actor,source=dot.source,amount=dot.amount,kind=dot.key}
        end
        for _,u in ipairs({a,b})do for _,d in ipairs(u._indirectDamageEvents or {})do
            indirect[#indirect+1]={target=u,source=d.source,amount=d.amount,kind=d.kind}
        end end
        oldReport:record(actor,changes,indirect)
        newReport:recordEvents(actor,event.domainEvents)
        for _,team in ipairs({"player","enemy"})do
            local x,y=oldReport:snapshot()[team][1],newReport:snapshot()[team][1]
            assert(x.damageDealt==y.damageDealt and x.damageReceived==y.damageReceived and x.remainingHp==y.remainingHp)
        end
        actions=actions+1
        if C.checkOver(battle)then flow:completeAction(true);flow:finish()
        else flow:completeAction(false)end
    end
    for _=1,30 do
        if flow:is("finished")then break end
        local step=assert(flow:next())
        if step.kind=="timeout"then flow:finish()
        elseif step.kind=="enemy"then execute(step.unit)
        elseif step.kind=="player"then
            local chosen=step.choices[1]
            local controller=Choice.new({battle=battle,selection=Selection.new(battle,flow.acted),
                isBlocked=function()return flow.paused end,
                chooseTarget=function(unit,accept)flow:transition("choosing_target");accept(C.validTargets(battle,unit)[1])end,
                commit=function(plan)execute(plan.actor,plan.action,plan.target)end,
                showPanel=function()error("popup proibido")end})
            controller:selectActor(chosen)
        end
    end
    assert(flow:is("finished") and actions>1)
    local round=flow.round
    assert(not pcall(function()flow:completeAction(false)end) and flow.round==round)
end)

test("combat_commands_emit_serializable_events_for_report", function()
    local C=require("app.logic.Combat")
    local Report=require("app.logic.BattleReport")
    local Effects=require("app.logic.Effects")
    local a=C.makeRawUnit({id=-1,name="A",hp=1000,atk=100,team="player",slot=1})
    local b=C.makeRawUnit({id=-2,name="B",hp=1000,atk=10,team="enemy",slot=1})
    local battle=C.newBattle({a},{b},{random=function(lo,hi)if lo then return lo end;return .5 end})
    local report=Report.new({a},{b})
    local before=b.hp
    local command={actor={team="player",slot=1},action="basic",target={team="enemy",slot=1}}
    local event=assert(C.execute(battle,command))
    assert(#event.domainEvents>0 and event.domainEvents[1].sequence==1)
    report:recordEvents(a,event.domainEvents)
    assert(report:snapshot().enemy[1].damageReceived==before-b.hp)
    local frozen
    for _,e in ipairs(event.domainEvents)do
        assert(not e.target._battle and e.target.hp==nil)
        if e.kind=="health_changed" then frozen=e.after end
    end
    b.hp=b.hp+1
    assert(frozen~=b.hp,"evento nao aponta para estado mutavel")
    local value=b.hp
    assert(C.execute(battle,{actor={team="player",slot=99}})==nil and b.hp==value)
    Effects.apply(b,"poison",{mag=.1,dur=2,source={team="player",slot=1,id=a.id}})
    event=C.execute(battle,{actor={team="enemy",slot=1}})
    local attribution=false
    for _,e in ipairs(event.domainEvents)do
        if e.kind=="damage_source" then attribution=e.source.team=="player" and e.source.slot==1 end
    end
    assert(attribution)
    report:recordEvents(b,event.domainEvents)
    assert(report:snapshot().player[1].damageDealt>before-value)
end)

test("character_behavior_registry_extends_without_executor_changes", function()
    local R=require("app.characters.CharacterBehaviorRegistry")
    local C=require("app.logic.Combat")
    assert(#R.ids()>=43 and R.get(-999)==nil)
    local definition=R.get(20029)
    local previous=definition.onPrepare
    local calls=0
    definition.onPrepare=function(ctx) calls=calls+1;ctx.unit.special.customHook=true end
    local ok,err=pcall(function()
        local a=C.makeRawUnit({id=20029,hp=1000,team="player",slot=1})
        local b=C.makeRawUnit({id=-1,hp=1000,team="enemy",slot=1})
        C.newBattle({a},{b})
        assert(calls==1 and a.special.customHook==true)
        assert(R.dispatch("unknown",a,{})==nil)
    end)
    definition.onPrepare=previous
    assert(ok,err)
end)

test("battle_rng_is_isolated_and_injected_into_kits", function()
    local C=require("app.logic.Combat")
    local original=math.random
    local calls=0
    local rng=function(a,b) calls=calls+1;if b then return a elseif a then return 1 else return .25 end end
    math.random=function()error("RNG global acessado")end
    local ok,err=pcall(function()
        local a=C.makeRawUnit({id=20126,hp=10000,atk=10,team="player",slot=1})
        local b=C.makeRawUnit({id=20030,hp=10000,atk=10,team="enemy",slot=1})
        local battle=C.newBattle({a},{b},{random=rng})
        assert(battle.random==rng and a.special.preySlot==1)
        C.unitTurn(battle,a,"basic",b)
        C.unitTurn(battle,b,"basic",a)
        assert(calls>1)
    end)
    math.random=original
    assert(ok,err)
end)

test("repository_separates_session_and_preserves_save_schema", function()
    local Repo=require("app.services.PlayerStateRepository")
    local Session=require("app.services.SessionState")
    local S=require("app.services.StateService")
    local recorded,clock
    local storage={load=function()return {playerCurrency={coin=15},equipment={old=1},selectedCharacter={id=99}}end,
        save=function(data)recorded=data;return true end}
    local repo=Repo.new({storage=storage,keys={"playerCurrency"},now=function()return 42 end,
        beforeSave=function(_,now)clock=now end})
    local state={playerCurrency={coin=10,diamond=3}}
    Session.attach(state);repo:loadInto(state)
    assert(state.playerCurrency.coin==15 and state.playerCurrency.diamond==3 and state.equipment.old==1)
    assert(state.selectedCharacter==nil)
    state.selectedCharacter={id=1}
    assert(rawget(state,"selectedCharacter")==nil and state.session.selectedCharacter.id==1)
    state.save=function()return repo:save(state)end
    assert(S.commit(state) and clock==42 and recorded.playerCurrency.coin==15)
    assert(recorded.selectedCharacter==nil and recorded.session==nil)
    assert(not S.transaction(state,function(s)s.selectedCharacter={id=2};return false end))
    assert(state.selectedCharacter.id==1)
    storage.save=function()return false,"disk"end
    local ok,reason=S.transaction(state,function(s)S.spendCurrency(s,"coin",5)end)
    assert(not ok and reason=="disk" and state.playerCurrency.coin==15)
end)

test("mode_strategies_are_injectable_and_result_is_atomic", function()
    local Service=require("app.services.BattleResultService")
    local calls,writes=0,0
    local modes={get=function(key)
        assert(key=="custom")
        return {resolve=function(state,ctx,deps)
            calls=calls+1;assert(deps.now()==42 and deps.random()==.5)
            state.playerCurrency.coin=state.playerCurrency.coin+7
            state.save()
            return {kind="custom",won=ctx.won}
        end}
    end}
    local service=Service.new({modes=modes,now=function()return 42 end,random=function()return .5 end})
    local state={playerCurrency={coin=0},save=function()return false,"disk" end}
    assert(not pcall(function()service:finish(state,{mode="custom"},{},true,1,{})end))
    assert(state.playerCurrency.coin==0 and state.statistics==nil)
    state.save=function() writes=writes+1 end
    local r=service:finish(state,{mode="custom"},{},true,1,{})
    assert(r.outcome.kind=="custom" and r.resultText==nil and writes==1 and state.playerCurrency.coin==7)
    assert(service:finish(state,{mode="custom"},{},true,1,{})==r and calls==2)
end)

test("battle_turn_fsm_enforces_lifecycle", function()
    local C=require("app.logic.Combat")
    local Flow=require("app.battle.BattleTurnController")
    local a=C.makeRawUnit({id=-1,hp=100,team="player",slot=1})
    local b=C.makeRawUnit({id=-2,hp=100,team="enemy",slot=1})
    local f=Flow.new(C.newBattle({a},{b}),{maxRounds=1})
    f.paused=true;assert(f:next()==nil);f.paused=false
    assert(f:next().kind=="player" and f:is("choosing_actor"))
    assert(not pcall(function() f:transition("result_pending") end))
    f:transition("choosing_target");f:transition("choosing_actor")
    f.acted[1]=true;f:beginAction()
    assert(f:next()==nil)
    f:completeAction(false)
    assert(f:next().kind=="enemy" and f:is("resolving"))
    f:completeAction(false)
    assert(f.round==2 and f:next().kind=="timeout")
    f:finish();assert(f:next()==nil)
    assert(not pcall(function() f:beginAction() end))
    f=Flow.new(C.newBattle({a},{b}))
    f:beginAction();f:completeAction(true)
    assert(f:is("result_pending") and f:next()==nil)
    f:finish();assert(f:is("finished"))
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
