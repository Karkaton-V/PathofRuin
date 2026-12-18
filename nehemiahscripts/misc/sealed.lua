-- Sealed: a custom status effect applying native Slow (0.5x speed, purple tint) plus halved contact damage to players; re-applying refreshes duration without stacking

local SEALED = {}
POR.Sealed = SEALED

SEALED.KEY = "POR_Sealed"

local SEAL_COLOR = Color(0.6, 0.25, 0.85, 1, 0, 0, 0)
local SLOW_MULTIPLIER = 0.5
local FRAMES_PER_SECOND = 30

-- Returns the damage a hit will really deal, counting the Womb-onward bump of half-heart hits to a full heart
function POR.EffectiveHitDamage(amount, damageFlags)
    if damageFlags & DamageFlag.DAMAGE_NO_MODIFIERS ~= 0 then return amount end

    local game = POR.game
    local stage = game:GetLevel():GetAbsoluteStage()
    local bumped = game:IsGreedMode() and stage >= LevelStage.STAGE4_GREED or not game:IsGreedMode() and stage >= LevelStage.STAGE4_1
    if bumped and amount < 2 then return 2 end
    return amount
end

---@param npc EntityNPC
---@param source Entity @Credited as the source of the native Slow status
---@param durationSeconds number
function SEALED.Apply(npc, source, durationSeconds)
    if not npc or not npc:Exists() then return end

    local durationFrames = math.floor(durationSeconds * FRAMES_PER_SECOND)
    local data = npc:GetData()

    if not data[SEALED.KEY] then
        data[SEALED.KEY] = {}
        npc:AddSlowing(EntityRef(source), durationFrames, SLOW_MULTIPLIER, SEAL_COLOR)
    elseif npc.SetSlowingCountdown then
        npc:SetSlowingCountdown(durationFrames)
    end

    data[SEALED.KEY].ExpireFrame = POR.game:GetFrameCount() + durationFrames
end

-- Ends the Sealed status and its Slow together once the duration elapses
function SEALED.OnNpcUpdate(_, npc)
    local sealedData = npc:GetData()[SEALED.KEY]
    if not sealedData then return end

    if POR.game:GetFrameCount() >= sealedData.ExpireFrame then
        if npc.SetSlowingCountdown then npc:SetSlowingCountdown(0) end
        npc:ClearEntityFlags(EntityFlag.FLAG_SLOW)
        npc:GetData()[SEALED.KEY] = nil
    end
end

-- Halves contact damage a sealed enemy deals to a player, after the floor's damage bump, down to half a heart at least
function SEALED.OnPlayerTakeDamage(_, entity, amount, damageFlags, source, countdownFrames)
    local player = entity:ToPlayer()
    if not player or player:GetData().POR_SealedApplying then return end

    local attacker = source and source.Entity
    if not attacker or not attacker:GetData()[SEALED.KEY] then return end

    local halved = math.max(1, math.floor(POR.EffectiveHitDamage(amount, damageFlags) / 2))
    player:GetData().POR_SealedApplying = true
    player:TakeDamage(halved, damageFlags | DamageFlag.DAMAGE_NO_MODIFIERS, source, countdownFrames)
    player:GetData().POR_SealedApplying = false
    return false
end

return SEALED
