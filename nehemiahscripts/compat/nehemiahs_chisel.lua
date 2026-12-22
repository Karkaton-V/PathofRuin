-- Compat with the Tainted Treasure Rooms mod, which loads after this one, so the TaintedTreasure global is checked when a hook actually fires rather than at load time like compat/eid.lua does

local game = POR.game

local CHISEL = {}
POR.NehemiahsChisel = CHISEL

local NEHEMIAHSCHISEL_ITEM_ID = POR.Items.NEHEMIAHS_CHISEL -- item id of Nehemiah's Chisel

local CHISEL_ANM2 = "gfx/nehemiahs_chisel.anm2"
local ROCK_DROP_CHANCE = 0.10 -- plus 1% per point of luck
local ROCK_DROP_LUCK_STEP = 0.01

local chiselOwner = nil -- the player holding the chisel weapon, cleared when the effect ends

-- Pickups a shattered rock can cough up, deliberately holding no collectibles or chests
local ROCK_DROP_TABLE = {
    { PickupVariant.PICKUP_HEART,       HeartSubType.HEART_FULL },
    { PickupVariant.PICKUP_HEART,       HeartSubType.HEART_HALF },
    { PickupVariant.PICKUP_HEART,       HeartSubType.HEART_SOUL },
    { PickupVariant.PICKUP_COIN,        CoinSubType.COIN_PENNY },
    { PickupVariant.PICKUP_COIN,        CoinSubType.COIN_NICKEL },
    { PickupVariant.PICKUP_KEY,         KeySubType.KEY_NORMAL },
    { PickupVariant.PICKUP_BOMB,        BombSubType.BOMB_NORMAL },
    { PickupVariant.PICKUP_TAROTCARD,   0 },
    { PickupVariant.PICKUP_PILL,        0 },
    { PickupVariant.PICKUP_LIL_BATTERY, BatterySubType.BATTERY_NORMAL },
}

-- Registers the chisel as the tainted counterpart to the hammer, which the API for that mod asks to be done once a run is underway
function CHISEL.OnGameStarted()
    if not TaintedTreasure or not TaintedTreasure.AddTaintedTreasure then return end

    TaintedTreasure:AddTaintedTreasure(POR.Items.NEHEMIAHS_HAMMER, NEHEMIAHSCHISEL_ITEM_ID)
end

-- Hands the player the knife until the room changes; a second use while the knife is already out does nothing more
function POR:NehemiahsChiselUse(item, rng, player)
    if not TaintedTreasure then return end
    if chiselOwner and chiselOwner:Exists() and GetPtrHash(chiselOwner) == GetPtrHash(player) then
        return { Discharge = true, Remove = false, ShowAnim = true }
    end

    chiselOwner = player

    player:AddCacheFlags(CacheFlag.CACHE_WEAPON, true)
    player:EvaluateItems()

    return { Discharge = true, Remove = false, ShowAnim = true }
end

-- Turns the granted weapon into a knife, which is only enabled while the chisel effect is running
function CHISEL.OnEvaluateCache(_, player)
    if not chiselOwner or player:GetPlayerIndex() ~= chiselOwner:GetPlayerIndex() then return end

    pcall(player.EnableWeaponType, player, WeaponType.WEAPON_KNIFE, true)
end

-- Resolves the player a knife belongs to, following the parent chain the way the Broken Bottle in Tainted Treasure does so familiar and multi shot knives are covered
local function knifeOwner(knife)
    local parent = knife.Parent
    if not parent then return nil end

    local player = parent:ToPlayer()
    if player then return player end

    local familiar = parent:ToFamiliar()
    if familiar then return familiar.Player end

    local parentKnife = parent:ToKnife()
    if parentKnife and parentKnife:GetData().POR_ChiselKnife then
        return knifeOwner(parentKnife)
    end
    return nil
end

-- Dresses a knife in the chisel art, re-checked rather than reloaded blindly since the engine rebuilds knife sprites
local function skinChisel(knife)
    local sprite = knife:GetSprite()
    if sprite:GetFilename() == CHISEL_ANM2 then return end

    sprite:Load(CHISEL_ANM2, true)
    sprite:Play("Idle", true)
end

-- Rolls the luck scaled chance for a rock to cough up a pickup, capped so high luck cannot exceed a guaranteed drop
local function rollRockDrop(player, position)
    local chance = math.min(1, ROCK_DROP_CHANCE + player.Luck * ROCK_DROP_LUCK_STEP)
    if math.random() >= chance then return end

    local choice = ROCK_DROP_TABLE[math.random(1, #ROCK_DROP_TABLE)]
    local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 3 + 1)
    Isaac.Spawn(EntityType.ENTITY_PICKUP, choice[1], choice[2], position, vel, player)
end

-- Tiles sampled around the knife, mirroring the check in nehemiahs_hammer.lua rather than walking the whole grid every frame
local ROCK_CHECK_OFFSETS = {
    Vector(0, 0),
    Vector(20, 0),
    Vector(-20, 0),
    Vector(0, 20),
    Vector(0, -20),
}

-- Shatters every breakable rock a chisel knife overlaps, rolling a drop only when the rock really breaks so blocks and rubble never pay out again
local function shatterRocks(player, knife)
    local room = game:GetRoom()
    for _, offset in ipairs(ROCK_CHECK_OFFSETS) do
        local index = room:GetGridIndex(knife.Position + offset)
        local gridEntity = room:GetGridEntity(index)
        if gridEntity and gridEntity:ToRock() and gridEntity.CollisionClass ~= GridCollisionClass.COLLISION_NONE then
            if gridEntity:Destroy(true) then rollRockDrop(player, room:GetGridPosition(index)) end
        end
    end
end

-- Claims every knife the chisel owner puts out, including the extra ones Mom's Knife synergies spawn, so none of them revert to the vanilla blade
function CHISEL.OnKnifeUpdate(_, knife)
    if knife.Variant ~= 0 then return end

    local data = knife:GetData()
    local player = chiselOwner

    if not data.POR_ChiselKnife then
        if not player or not player:Exists() then return end

        local owner = knifeOwner(knife)
        if not owner or owner:GetPlayerIndex() ~= player:GetPlayerIndex() then return end

        data.POR_ChiselKnife = true
    end

    if not player or not player:Exists() then return end

    skinChisel(knife)
    shatterRocks(player, knife)
end

-- Drops the knife when the room changes, so the chisel lasts a room rather than the whole run
function CHISEL.OnNewRoom()
    if not chiselOwner or not chiselOwner:Exists() then
        chiselOwner = nil
        return
    end

    local player = chiselOwner
    chiselOwner = nil
    player:AddCacheFlags(CacheFlag.CACHE_WEAPON, true)
    player:EvaluateItems()
end

return CHISEL
