-- Adaptador visual: coreografia, contatos, HP aparente e efeitos de impacto.
-- Recebe cards/callbacks; nao importa estado persistente nem regras de resultado.
local Config=require("app.logic.BattleConfig")
local Effects=require("app.logic.Effects")
local CombatAnimation=require("app.combat_animation")
local CombatAudio=require("app.logic.CombatAudio")
local Feedback=require("app.battle.BattleFeedbackModel")
local M={}
function M.new(ports)
    local cards,presentation,ui=ports.cards,ports.presentation,ports.ui
    local combatAnimation=ports.combatAnimation
    local screenFxDirector,cameraDirector=ports.screenFxDirector,ports.cameraDirector
    local testTrace=ports.trace
    local floatNumber,formatCombatNumber=ports.floatNumber,ports.formatNumber
    local presentHpChange,killFighter=ports.presentHpChange,ports.killFighter
    local refreshAliveLabel=ports.refreshAliveLabel
    local dodgedReason=Feedback.dodgedReason
    local function playStageAttack(card, unit, event, targetCard, dir, travel,
        impactCallbacks)
        presentation:cancel("new_action")
        impactCallbacks = impactCallbacks or {}
        local callbacks = presentation:callbacks({
            actorCard = card,
            targetCard = targetCard,
            direction = dir,
            effectFor = function()
                return CombatAnimation.effectFor(unit, event)
            end,
            onPrimaryContact = impactCallbacks.onPrimaryContact,
            onContact = impactCallbacks.onContact,
            onHitstop = impactCallbacks.onHitstop,
            onStateChange = function(state)
                if not card.dead then card.combatState = state end
                testTrace(event.action, "STATE", state)
            end,
            onCancel = function()
                card.timelineHandle = nil
                if not card.dead then
                    card.combatState = "idle"
                    card.idleNode:setVisible(true)
                end
            end,
            onComplete = function()
                if not card.dead then card.combatState = "idle" end
                card.timelineHandle = nil
                if not card.dead then card.idleNode:setVisible(true) end
                if impactCallbacks.onComplete then impactCallbacks.onComplete() end
            end,
        })

        local sprite, duration, timelineDriven, handle = CombatAnimation.playStageAttack(
            card.hover, ui, unit, event, card.figH, card.spec.mirrored, {
                motionNode = card.body,
                eventNode = card.root,
                side = dir,
                travel = travel,
                onContact = callbacks.onContact,
                onHitstop = callbacks.onHitstop,
                onFx = callbacks.onFx,
                onFxWindow = callbacks.onFxWindow,
                onCamera = callbacks.onCamera,
                onScreenFx = callbacks.onScreenFx,
                onStateChange = callbacks.onStateChange,
                onCancel = callbacks.onCancel,
                onComplete = callbacks.onComplete,
            })
        if not sprite then return false end
        presentation:track(handle)
        card.timelineHandle = handle
        card.idleNode:setVisible(false)
        return { framed = true, timelineDriven = timelineDriven, duration = duration }
    end

    local function animateEvent(unit, event, hpChanges)
        local actorCard = cards[unit.team][unit.slot]
        local targetCard
        if event.targetSlot then
            local targetTeam = event.support and unit.team
                or (unit.team == "player" and "enemy" or "player")
            targetCard = cards[targetTeam][event.targetSlot]
        end

        local critical = false
        for _, hit in ipairs(event.hits or {}) do critical = critical or hit.crit == true end
        local missReason = dodgedReason(event)
        local impactCommitted = false
        local function showFeedback()
            if not targetCard then return end
            if missReason then
                floatNumber(targetCard, "ERROU", cc.c3b(120, 205, 255), true)
            elseif event.support then
                local meta = Effects.KEYWORDS[event.support.keyword] or {}
                floatNumber(targetCard,
                    "+" .. string.upper(meta.label or event.support.keyword or "EFEITO"),
                    cc.c3b(120, 245, 160), false)
            elseif (event.damage or 0) > 0 then
                floatNumber(targetCard, (critical and "CRITICO  -" or "-")
                    .. formatCombatNumber(event.damage),
                    critical and cc.c3b(255, 208, 60) or cc.c3b(255, 116, 96), critical)
            elseif event.stunned then
                floatNumber(targetCard, "ATORDOADO", cc.c3b(198, 180, 255), false)
            end
        end
        local function commitImpact(marker)
            if impactCommitted then return end
            impactCommitted = true
            if missReason then
                CombatAudio.feedback("miss")
            elseif critical then
                CombatAudio.feedback("critical")
            end
            for _, change in ipairs(hpChanges or {}) do
                presentHpChange(change.card, change.before, change.after)
                if change.after <= 0 and not change.card.dead then
                    local deathDelay = math.max(.04, tonumber(marker and marker.hitstop or 0) + .035)
                    change.card.root:runAction(cc.Sequence:create(
                        cc.DelayTime:create(deathDelay),
                        cc.CallFunc:create(function()
                            if not change.card.dead then killFighter(change.card) end
                        end)))
                end
            end
            refreshAliveLabel()
            showFeedback()
        end
        local function commitPrimary(marker, impact)
            testTrace(event.action, "PRIMARY", "frame", marker and marker.frame or "?",
                "logical", marker and marker.time or "?")
            commitImpact(marker, impact)
        end

        local cinematicPlayed = false
        local stageAttack
        local presentationDuration = 0
        if targetCard and Config.cinematicActions[event.action] then
            -- A cinematica usa copias dedicadas do atacante e do alvo. Esconde
            -- as figuras do palco durante a tomada para elas nao parecerem
            -- clones, restaurando-as inclusive se a timeline for cancelada.
            local cinematicCards = { actorCard }
            if targetCard ~= actorCard then cinematicCards[#cinematicCards + 1] = targetCard end
            local function setCinematicStageVisible(visible)
                for _, card in ipairs(cinematicCards) do
                    if card and card.idleNode and (not visible or not card.dead) then
                        card.idleNode:setVisible(visible)
                    end
                end
            end
            setCinematicStageVisible(false)
            local played, duration = combatAnimation:play(unit, targetCard.unit, event, {
                onPrimaryContact = commitPrimary,
                onCancel = function() setCinematicStageVisible(true) end,
                onComplete = function()
                    commitImpact({ primary = true })
                    setCinematicStageVisible(true)
                end,
            })
            cinematicPlayed = played == true
            presentationDuration = tonumber(duration or 0)
            if not cinematicPlayed then setCinematicStageVisible(true) end
        end

        local dir = unit.team == "player" and 1 or -1
        if cinematicPlayed then
            actorCard.figure:runAction(cc.Sequence:create(
                cc.TintTo:create(.08, 255, 220, 120), cc.TintTo:create(.18, 255, 255, 255)))
        elseif not actorCard.dead then
            -- Som do dano continuo: um por tipo, mesmo que varios efeitos
            -- tenham queimado no mesmo tick, para nao empilhar audio.
            local jaSoou = {}
            for _, dot in ipairs((event.tick and event.tick.events) or {}) do
                if not jaSoou[dot.key] then
                    jaSoou[dot.key] = true
                    CombatAudio.feedback(dot.key)
                end
            end
            local acting = not event.stunned and not event.diedToDot
            actorCard.body:stopAllActions()
            actorCard.body:setPosition(0, 0)
            actorCard.body:setScale(1)
            actorCard.body:setOpacity(255)
            local travel = event.action == "ultimate" and 110 or 84
            -- A timeline dedicada ja move o corpo e sincroniza os contatos. O
            -- adaptador legado continua usando a coreografia por classe.
            stageAttack = acting and playStageAttack(actorCard, unit, event,
                targetCard, dir, travel, {
                    onPrimaryContact = commitPrimary,
                    onContact = function(marker)
                        testTrace(event.action, "CONTACT", "frame", marker and marker.frame or "?",
                            "logical", marker and marker.time or "?",
                            marker and marker.primary and "primary" or "secondary")
                    end,
                    onComplete = function() commitImpact({ primary = true }) end,
                })
            presentationDuration = stageAttack and stageAttack.duration or 0
            local framed = stageAttack and stageAttack.framed
            if acting and not (stageAttack and stageAttack.timelineDriven)
                and not CombatAnimation.playStageChoreography(
                actorCard.body, unit, event, travel) then
                actorCard.body:runAction(cc.Sequence:create(
                    cc.EaseSineOut:create(cc.MoveBy:create(0.11, cc.p(-dir * 14, 0))),
                    cc.EaseCubicActionOut:create(cc.MoveBy:create(0.10, cc.p(dir * 72, 0))),
                    cc.EaseSineOut:create(cc.MoveTo:create(0.24, cc.p(0, 0)))))
            end
            if not framed then
                actorCard.figure:runAction(cc.Sequence:create(
                    cc.TintTo:create(.08, 255, 232, 170), cc.TintTo:create(.22, 255, 255, 255)))
            end
        end

        local timelineDriven = stageAttack and stageAttack.timelineDriven
        if targetCard and not targetCard.dead and not timelineDriven and not cinematicPlayed then
            if event.support then
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.14),
                    cc.TintTo:create(.08, 120, 255, 170), cc.TintTo:create(.26, 255, 255, 255)))
            elseif dodgedReason(event) then
                -- Esquiva: em vez de apanhar (recuo + clarao vermelho), o alvo
                -- desliza para tras e volta, e clareia em azul. A leitura tem
                -- que ser oposta a de quem levou o golpe.
                targetCard.body:stopAllActions()
                targetCard.body:setPosition(0, 0)
                targetCard.body:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.30),
                    cc.EaseSineOut:create(cc.MoveBy:create(0.10, cc.p(-dir * 34, 0))),
                    cc.EaseSineIn:create(cc.MoveTo:create(0.20, cc.p(0, 0)))))
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.30),
                    cc.TintTo:create(.06, 165, 225, 255), cc.TintTo:create(.22, 255, 255, 255)))
            else
                targetCard.body:stopAllActions()
                targetCard.body:setPosition(0, 0)
                targetCard.body:runAction(cc.Sequence:create(
                    cc.DelayTime:create(cinematicPlayed and 0 or 0.37),
                    cc.MoveBy:create(0.05, cc.p(dir * 13, 0)),
                    cc.MoveBy:create(0.06, cc.p(-dir * 20, 0)),
                    cc.EaseSineOut:create(cc.MoveTo:create(0.14, cc.p(0, 0)))))
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(cinematicPlayed and 0 or 0.37),
                    cc.TintTo:create(.04, 255, 95, 80), cc.TintTo:create(.16, 255, 255, 255)))
            end
            -- impacto NO PALCO: mesma folha de efeito da cinematica, tocada na
            -- posicao do alvo e dimensionada pela altura dele (a profundidade
            -- reduz o personagem, o efeito tem que acompanhar).
            if not cinematicPlayed then
                local esquivaFx = dodgedReason(event)
                local effect = esquivaFx and "speed_trail"
                    or (event.support and "healing")
                    or CombatAnimation.effectFor(unit, event)
                local fxSize = targetCard.figH * (event.action == "charged" and 1.35 or 1.15)
                targetCard.root:runAction(cc.Sequence:create(
                    cc.DelayTime:create(esquivaFx and 0.30 or (event.support and 0.22 or 0.37)),
                    cc.CallFunc:create(function()
                        if not esquivaFx then CombatAudio.impact(effect, event, unit) end
                        if effect then
                            CombatAnimation.playFx(targetCard.root, effect, 0,
                                targetCard.figH * 0.52, fxSize, 30, dir > 0)
                        end
                    end)))
            end
        end

        -- Personagens ainda no adaptador legado nao possuem marcador de
        -- contato. Eles recebem um contato sintetico no exato instante em que
        -- a reacao e o FX antigos ja acontecem. Timelines v4 e cinematicas
        -- chamam commitImpact diretamente pelo marcador primario.
        if targetCard and not timelineDriven and not cinematicPlayed then
            local legacyDelay = event.support and .22 or .37
            presentationDuration = math.max(presentationDuration, legacyDelay + .36)
            targetCard.root:runAction(cc.Sequence:create(
                cc.DelayTime:create(legacyDelay),
                cc.CallFunc:create(function()
                    local marker = {
                        primary = true,
                        strength = event.action == "ultimate" and "ultimate" or "heavy",
                        reaction = event.support and "guard" or "medium",
                        hitstop = event.action == "ultimate" and .13 or .06,
                    }
                    screenFxDirector:play({ mode = "white_flash", opacity = 96,
                        inDuration = .012, duration = .025, outDuration = .085 })
                    cameraDirector:play({ preset = "heavyHit", mode = "impact",
                        strength = .62, zoom = 1.035, duration = .18 }, {
                        direction = dir, actorCard = actorCard, targetCard = targetCard,
                    })
                    commitImpact(marker)
                end)))
        elseif not targetCard and not impactCommitted then
            commitImpact({ primary = true })
        end
        return {
            cinematicPlayed = cinematicPlayed,
            duration = math.max(.12, presentationDuration),
        }
    end

    return {animate=animateEvent}
end
return M
