"""Compara comportamentos contra a revisao anterior ao registro, sem engine/UI."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from validate_game import new_runtime
import argparse,subprocess,tempfile
parser=argparse.ArgumentParser()
parser.add_argument("--baseline",default="349f9d2")
parser.add_argument("--gameplay-only",action="store_true",help="Ignora somente a nova representacao de domainEvents")
args=parser.parse_args()
ROOT=Path(__file__).resolve().parents[1]
SOURCES={"damage":"cliente/src/app/characters/CharacterDamageRules.lua","turn":"cliente/src/app/characters/CharacterTurnHooks.lua","team":"cliente/src/app/characters/CharacterTeamReactions.lua","kits":"cliente/src/app/logic/CharacterKits.lua"}

def run(legacy, seed):
 lua=new_runtime()
 if legacy:
  for name,key in [('app.characters.CharacterDamageRules','damage'),('app.characters.CharacterTurnHooks','turn'),('app.characters.CharacterTeamReactions','team'),('app.logic.CharacterKits','kits')]:
   source=subprocess.check_output(["git","show",args.baseline+":"+SOURCES[key]],cwd=ROOT).decode("utf-8-sig")
   loader=lua.eval("function(name,source) package.loaded[name]=assert(loadstring(source))() end")
   loader(name,source)
 return lua.execute('''
 local C=require("app.logic.Combat")
 local D=require("app.logic.CharacterData")
 local ids=require("app.characters.CharacterBehaviorRegistry").ids()
 local P,E={},{}
 for i=1,6 do
  local x=ids[((i+SEED*3)%#ids)+1];local y=ids[((i+SEED*7)%#ids)+1]
  P[i]=C.makeRawUnit({id=x,hp=10000,atk=500,team="player",slot=i})
  E[i]=C.makeRawUnit({id=y,hp=10000,atk=500,team="enemy",slot=i})
 end
 math.randomseed(SEED)
 local result=C.simulate(P,E,{collect=true,maxRounds=16})
 local function keyname(k) if type(k)=="table" then return tostring(k.team)..":"..tostring(k.slot)..":"..tostring(k.id) end;return tostring(k) end
 local function dump(value,seen)
  if type(value)~="table" then return type(value)=="function" and "fn" or tostring(value) end
  seen=seen or {};if seen[value] then return "cycle" end;seen[value]=true
  local keys={};for k in pairs(value)do if k~="_battle" and (not GAMEPLAY_ONLY or k~="domainEvents") then keys[#keys+1]=k end end
  table.sort(keys,function(a,b)return keyname(a)<keyname(b)end)
  local parts={};for _,k in ipairs(keys)do parts[#parts+1]=keyname(k).."="..dump(value[k],seen)end
  seen[value]=nil;return "{"..table.concat(parts,",").."}"
 end
 return dump({result=result,player=P,enemy=E})
 '''.replace('SEED',str(seed)).replace('GAMEPLAY_ONLY','true' if args.gameplay_only else 'false'))
for seed in range(1,41):
 old,new=run(True,seed),run(False,seed)
 if old!=new:
  # Fail before publishing; no save, scene or global RNG is touched outside this process.
  raise AssertionError('divergencia seed '+str(seed))
print('Equivalencia: 40 partidas, unidades e estados identicos; domainEvents omitidos.' if args.gameplay_only else 'Equivalencia: 40 partidas, unidades/estados/eventos identicos.')
