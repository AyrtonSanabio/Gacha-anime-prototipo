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


test("persisted_actions_preserve_contracts_and_reject_failed_writes", function()
    local Wrap = require("app.services.PersistedActions")
    local writes = 0
    local state = {value = 0, save = function() writes = writes + 1; return false, "disk" end}
    local api = { change = function(s, accept)
        s.value = 10
        if not accept then return false, nil, "rule" end
        s.save(); s.save(); return true, 42, "detail"
    end, query = function(s) return s.value end }
    Wrap.wrap(api, "change"); Wrap.wrap(api, "query")
    local ok, reason = api.change(state, true)
    assert(not ok and reason == "save" and state.value == 0 and writes == 1)
    local a,b,c = api.change(state, false)
    assert(a == false and b == nil and c == "rule" and writes == 1 and state.value == 0)
    assert(api.query(state) == 0 and writes == 1)
    state.save = function() writes = writes + 1; return true end
    a,b,c = api.change(state, true)
    assert(a and b == 42 and c == "detail" and writes == 2 and state.value == 10)

    local Events = require("app.logic.Events")
    local s = { eventState={date=os.date("%Y-%m-%d"),rps={used=0}},
        playerCurrency={coin=0,diamond=100},inventory={},save=function()return false,"disk"end }
    assert(Events.spendAttempt(s,"rps"))
    ok,reason=Events.commitAttempt(s,{kind="coin",amount=50})
    assert(not ok and reason=="save" and s.eventState.rps.used==0 and s.playerCurrency.coin==0)
    assert(s._pendingEventAttempt and s.events==nil)
    local WorldBoss=require("app.logic.WorldBoss")
    s.worldBoss={bossHp=10000,totalDamage=0,attacksToday=0}
    local result; result,reason=WorldBoss.attack(s,100)
    assert(not result and reason=="save" and s.worldBoss.bossHp==10000 and s.worldBoss.attacksToday==0)
end)


test("arena_withdrawal_uses_one_atomic_result_and_can_retry",function()
    local Service=require("app.services.BattleResultService")
    local writes,defeats=0,0
    local service=Service.new({arena={resolveBattle=function(s,rival,won,rng,deferred)
        assert(won==false and deferred==true)
        defeats=defeats+1;s.arena.attempts=s.arena.attempts+1
        s.playerCurrency.coin=s.playerCurrency.coin+5
        return true,{won=false,coin=5,rankChange=-1}
    end}})
    local s={arena={attempts=0},playerCurrency={coin=0},save=function()return false,"disk"end}
    local pending={mode="arena",arena={},returnScene="ArenaScene"}
    local ok,reason=service:tryFinish(s,pending,{},false,2,{})
    assert(not ok and reason=="save" and s.arena.attempts==0 and s.statistics==nil and service.result==nil)
    s.save=function()writes=writes+1;return true end
    local result;ok,result=service:tryFinish(s,pending,{},false,2,{})
    assert(ok and not result.playerWon and result.nextScene=="ArenaScene" and writes==1 and s.arena.attempts==1)
    assert(service:finish(s,pending,{},false,2,{})==result and writes==1 and defeats==2)
    local file=assert(io.open("cliente/src/app/views/BattleScene.lua","rb"));local scene=file:read("*a");file:close()
    assert(not scene:find("Arena.resolveBattle",1,true))
end)


test("remaining_damage_rules_are_dispatched_by_behavior",function()
    local R=require("app.characters.CharacterBehaviorRegistry")
    local Rules=require("app.characters.CharacterDamageRules")
    local a={id=20040,hp=50,maxHp=100,special={}}
    local b={id=-1,hp=100,maxHp=100,special={},type="atk"}
    local definition=assert(R.get(a.id));local previous=definition.outgoingPrimary_1
    definition.outgoingPrimary_1=function(ctx)ctx.mult=ctx.mult*2 end
    local ok,err=pcall(function() assert(Rules.outgoingMultiplier(a,b)==2) end)
    definition.outgoingPrimary_1=previous;assert(ok,err)
    assert(Rules.outgoingMultiplier(a,b)==1.75)
    assert(R.hasTrait({id=20127},"rageLadder") and not R.hasTrait(b,"rageLadder"))
    assert(R.get(20033).rowRule=="any")
end)


test("effect_journal_keeps_damage_healing_death_and_revival_in_one_action",function()
    local H=require("app.logic.BattleHealth")
    local E=require("app.logic.BattleEvents")
    local R=require("app.logic.BattleReport")
    local a={id=1,name="Same",team="player",slot=1,hp=100,maxHp=100}
    local b={id=2,name="Same",team="enemy",slot=1,hp=100,maxHp=100}
    local battle={player={a},enemy={b}};a._battle=battle;b._battle=battle
    local report=R.new({a},{b});local before=E.capture(battle,a)
    H.set(b,60,a,"strike");H.set(b,100,b,"heal")
    H.set(b,0,a,"execution")
    H.invoke(b,function()H.set(b,50,nil,"revive")end,{})
    local events=E.finish(before,a,{})
    local damage,healing,died,revived=0,0,0,0
    for i,event in ipairs(events) do
        assert(event.sequence==i and not event.target._battle)
        if event.kind=="damage" then damage=damage+event.amount end
        if event.kind=="healing" then healing=healing+event.amount end
        if event.kind=="died" then died=died+1 end
        if event.kind=="revived" then revived=revived+1 end
    end
    assert(damage==140 and healing==90 and died==1 and revived==1 and battle._healthJournal==nil)
    report:recordEvents(a,events)
    local snapshot=report:snapshot()
    assert(snapshot.player[1].damageDealt==140 and snapshot.enemy[1].damageReceived==140)
    assert(snapshot.enemy[1].healingReceived==90 and snapshot.enemy[1].remainingHp==50)
    b.hp=100;assert(events[1].after==60)
    before=E.capture(battle,a);H.set(b,75,a);H.set(b,100,b)
    events=E.finish(before,a,{})
    local changes=0;for _,event in ipairs(events)do if event.kind=="health_changed" then changes=changes+1 end end
    assert(changes==0 and #events==2 and events[1].kind=="damage" and events[2].kind=="healing")
end)


test("battle_test_harness_is_opt_in_and_feedback_is_engine_independent",function()
    local H=require("app.battle.BattleTestHarness")
    local logs,actions={},{}
    local off=H.new({getenv=function()end,logger=function()error("unexpected log")end})
    local actor={id=1,hp=100,maxHp=100,atk=10,name="A"}
    local target={id=2,hp=100,maxHp=100}
    assert(not off:prepareSequence({actor},{target}) and target.maxHp==100)
    off:trace("no log")
    local env={GACHA_TEST_COMBAT_CHARACTER="1",GACHA_TEST_COMBAT_SEQUENCE="basic,invalid charged,ultimate"}
    local h=H.new({getenv=function(key)return env[key]end,clock=function()return 42 end,
        logger=function(...)logs[#logs+1]={...}end})
    assert(h.sequenceActive and not h.autoPlay and h:prepareSequence({actor},{target}))
    for _=1,4 do h:advance(function(a,t,action)assert(a==actor and t==target);actions[#actions+1]=action end)end
    assert(#actions==3 and actions[2]=="charged" and target.maxHp==1000 and #logs==5)
    local F=require("app.battle.BattleFeedbackModel")
    assert(F.eventText({actor="A",blocked="possessing"}):find("corpo sob possessao",1,true))
    local event={hits={{prevented=true,reason="instinto"}}}
    assert(F.dodgedReason(event)=="instinto" and F.details(event,tostring):find("ERROU",1,true))
    event.hits[2]={damage=1};assert(F.dodgedReason(event)==nil)
end)

test("extracted_action_renderer_commits_repeated_contacts_once",function()
    local previous=cc
    local count,refresh,floats=0,0,0
    local ok,err=pcall(function()
        cc={c3b=function(...)return {...}end}
        for _,name in ipairs({"Sequence","TintTo"})do cc[name]={create=function(...)return {...}end}end
        local function node()return {setVisible=function()end,runAction=function()end}end
        local a={figure=node(),idleNode=node(),unit={}}
        local b={figure=node(),idleNode=node(),unit={},root=node()}
        local renderer=require("app.battle.BattleActionRenderer").new({
            cards={player={a},enemy={b}},ui={},trace=function()end,formatNumber=tostring,
            floatNumber=function()floats=floats+1 end,presentHpChange=function()count=count+1 end,
            refreshAliveLabel=function()refresh=refresh+1 end,
            combatAnimation={play=function(_,actor,target,event,callbacks)
                callbacks.onPrimaryContact({primary=true})
                callbacks.onPrimaryContact({primary=true})
                callbacks.onComplete();callbacks.onCancel();return true,1
            end}})
        local result=renderer.animate({team="player",slot=1},{action="ultimate",targetSlot=1,damage=80},
            {{card=b,before=100,after=20}})
        assert(result.cinematicPlayed and result.duration==1 and count==1 and refresh==1 and floats==1)
    end)
    cc=previous;assert(ok,err)
end)


test("formation_rolls_back_slots_and_selected_ids_when_save_fails",function()
    local F=require("app.logic.Formation")
    local state={ownedCharacters={1,2},formation={slots={1,0,0,0,0,0},selectedIds={1}},
        save=function()return false,"disk"end}
    local slots,selected=state.formation.slots,state.formation.selectedIds
    local ok,reason=F.place(state,2,2)
    assert(not ok and reason=="save" and slots[2]==0 and state.formation.selectedIds==selected)
    assert(not F.moveToOppositeRow(state,1) and slots[1]==1 and slots[4]==0)
    local writes=0;state.save=function()writes=writes+1;return true end
    assert(F.place(state,2,2) and writes==1 and slots[2]==2 and #state.formation.selectedIds==2)
    state.save=nil;assert(F.clear(state,2) and slots[2]==0)
end)
