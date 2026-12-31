-- Compat with BeckyMod; every function checks the BeckyMod global when it runs, so load order does not matter and each one no-ops when the mod is absent

local BECKY_COMPAT = {}
POR.BeckyCompat = BECKY_COMPAT

local RANDOM_CREEPS = {
    EffectVariant.PLAYER_CREEP_RED,
    EffectVariant.PLAYER_CREEP_GREEN,
    EffectVariant.PLAYER_CREEP_WHITE,
    EffectVariant.PLAYER_CREEP_BLACK,
    EffectVariant.PLAYER_CREEP_LEMON_MISHAP,
    EffectVariant.PLAYER_CREEP_HOLYWATER,
    EffectVariant.PLAYER_CREEP_LEMON_PARTY,
}

-- True if any player used Happy Hour in this room
local function happyHourRoom()
    for i = 0, POR.game:GetNumPlayers() - 1 do
        if Isaac.GetPlayer(i):GetData().POR_HappyHourActive then return true end
    end
    return false
end

-- Defiled Chalice: in a room where Happy Hour was used, the red creep an enemy leaves on death is swapped for a random player creep
function BECKY_COMPAT.ChaliceRandomCreep(_, npc)
    if not BeckyMod or not happyHourRoom() then return end
    local chalice = Isaac.GetItemIdByName("Defiled Chalice")
    if chalice <= 0 or not PlayerManager.AnyoneHasCollectible(chalice) then return end

    local npcHash = GetPtrHash(npc)
    for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, EffectVariant.PLAYER_CREEP_RED)) do
        local creep = ent:ToEffect()
        if creep and creep.FrameCount == 0 and creep.SpawnerEntity and GetPtrHash(creep.SpawnerEntity) == npcHash then
            local variant = RANDOM_CREEPS[math.random(1, #RANDOM_CREEPS)]
            if variant ~= EffectVariant.PLAYER_CREEP_RED then
                local swapped = Isaac.Spawn(EntityType.ENTITY_EFFECT, variant, 0, creep.Position, Vector.Zero, npc):ToEffect()
                swapped.Timeout = creep.Timeout
                swapped.CollisionDamage = creep.CollisionDamage
                creep:Remove()
            end
        end
    end
end

-- BeckyMod items the Super Secret Shop can roll, added to its pool once the mods have loaded
function BECKY_COMPAT.SecretShopPool()
    if not BeckyMod then return end
    POR.AddSecretShopItems({ "Night of the Slasher" })
end

return BECKY_COMPAT
