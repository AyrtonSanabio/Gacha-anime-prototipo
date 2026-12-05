-- Preparacao da partida sem cena, audio, sprites ou acesso ao save global.
local M = {}
M.__index = M
local Modes = require("app.battle.BattleModeRegistry")
local Defaults = {
    characters = require("app.logic.CharacterData"), formation = require("app.logic.Formation"),
    progression = require("app.logic.Progression"), combat = require("app.logic.Combat"),
    skills = require("app.logic.Skills"), builder = require("app.battle.BattleTeamBuilder"),
    config = require("app.logic.BattleConfig"), tower = require("app.logic.TrialTower"),
}
function M.new(deps)
    local resolved = {}
    for k,v in pairs(Defaults) do resolved[k]=v end
    for k,v in pairs(deps or {}) do resolved[k]=v end
    return setmetatable({ deps = resolved,
        dayKey = resolved.dayKey or function() return os.date("%Y%m%d") end }, M)
end
function M:create(shared, pending)
    local CharacterData, Formation, Progression = self.deps.characters, self.deps.formation, self.deps.progression
    local Combat, Skills, Config = self.deps.combat, self.deps.skills, self.deps.config
    local BattleTeamBuilder = self.deps.builder
    local ok, reason = Formation.validateForBattle(shared, CharacterData)
    if not ok then return nil, reason end
    pending = pending or { mode = "quick", returnScene = "MainScene", enemy = { targetPower = Config.quickFightPower } }
    local mode = (self.deps.modes or Modes).get(pending.mode)
    local playerChars = BattleTeamBuilder.player(shared, Formation, CharacterData)
    local playerUnits, playerLevels = {}, {}
    -- playerPower e enemyBasePower precisam da MESMA base (stats de ficha):
    -- medir o jogador pela unidade de combate inflava o poder com o
    -- combatHpMultiplier e puxava a escala do inimigo (ate ATK) pra cima.
    local playerPower = 0
    for slot = 1, Config.teamSize do
        local character = playerChars[slot]
        local stats, level = Progression.effectiveStats(shared, character)
        if mode.prepareStats then mode.prepareStats(shared, stats, self.deps) end
        playerLevels[slot] = level
        playerPower = playerPower + CharacterData.combatPowerFromStats(stats)
        playerUnits[slot] = Combat.makeUnit(character, stats, "player", slot)
    end

    local seed = BattleTeamBuilder.seed(pending and pending.stageId or self.dayKey())
    local enemyChars = BattleTeamBuilder.enemy(CharacterData, pending, seed, Config.teamSize)
    local isBossBattle = pending and pending.enemy and pending.enemy.boss == true
    local enemyBaseStats, enemyBasePower = {}, 0
    for slot, character in ipairs(enemyChars) do
        local enemyLevel = pending.enemyLevels and pending.enemyLevels[slot] or playerLevels[slot]
        enemyBaseStats[slot] = CharacterData.getStatAtLevel(character, enemyLevel)
        enemyBasePower = enemyBasePower + CharacterData.combatPowerFromStats(enemyBaseStats[slot])
    end
    -- Poder-alvo do MODO vale pra toda batalha que o fornecer (campanha comum,
    -- arena, quick fight) -- antes so o chefe usava e as demais escalavam pro
    -- poder do jogador, anulando a progressao (contrato COMBATE_6X6.md).
    local targetPower = (pending.enemy and pending.enemy.targetPower) or playerPower
    local enemyStatScale = targetPower / math.max(1, enemyBasePower)
    local enemyUnits = {}
    for slot, character in ipairs(enemyChars) do
        local boss = isBossBattle and slot == 1
        local slotScale = boss and enemyStatScale
            or enemyStatScale * (isBossBattle and Config.enemy.bossMinionDifficultyFactor or 1)
        local scaled = Combat.scaleOpponentBase(enemyBaseStats[slot], slotScale, {
            boss = boss,
            critRate = boss and (pending.enemy.critRate or 0.12) or 0.05,
        })
        scaled.id = character.id
        scaled.name = character.name
        scaled.type = character.charType or "atk"
        scaled.damageType = character.damageType or 1
        scaled.portrait = character.portrait
        scaled.fullbody = character.fullbody
        scaled.rarityName = character.rarityName
        scaled.slot = slot
        scaled.team = "enemy"
        scaled.boss = boss
        scaled.level = pending.enemyLevels and pending.enemyLevels[slot] or playerLevels[slot]
        scaled.kit = Skills.kitFor(character)
        enemyUnits[slot] = Combat.makeRawUnit(scaled)
    end

    local battle = Combat.newBattle(playerUnits, enemyUnits, { random = self.deps.random })
    if mode.prepareBattle then mode.prepareBattle(shared, battle, self.deps) end
    return { battle = battle, playerUnits = playerUnits, enemyUnits = enemyUnits,
        playerChars = playerChars, playerLevels = playerLevels, playerPower = playerPower, pending = pending }
end
return M
