local HAPPYHOUR_ITEM_ID = POR.Items.HAPPY_HOUR -- item id of Happy Hour

local WORM_TRINKETS = {
    TrinketType.TRINKET_PULSE_WORM,
    TrinketType.TRINKET_WIGGLE_WORM,
    TrinketType.TRINKET_RING_WORM,
    TrinketType.TRINKET_FLAT_WORM,
    TrinketType.TRINKET_HOOK_WORM,
    TrinketType.TRINKET_WHIP_WORM,
    TrinketType.TRINKET_TAPE_WORM,
    TrinketType.TRINKET_LAZY_WORM,
    TrinketType.TRINKET_BRAIN_WORM,
}

-- Worms whose main effect is a single TearFlag
local WORM_TEAR_FLAGS = {
    [TrinketType.TRINKET_PULSE_WORM] = TearFlags.TEAR_PULSE,
    [TrinketType.TRINKET_WIGGLE_WORM] = TearFlags.TEAR_WIGGLE,
    [TrinketType.TRINKET_RING_WORM] = TearFlags.TEAR_SPIRAL,
    [TrinketType.TRINKET_FLAT_WORM] = TearFlags.TEAR_FLAT,
    [TrinketType.TRINKET_HOOK_WORM] = TearFlags.TEAR_SQUARE,
    [TrinketType.TRINKET_BRAIN_WORM] = TearFlags.TEAR_TURN_HORIZONTAL,
}

-- Worms that add a flat amount to Shot Speed instead of a TearFlag
local WORM_SHOT_SPEED = {
    [TrinketType.TRINKET_WHIP_WORM] = 0.5,
    [TrinketType.TRINKET_LAZY_WORM] = -0.5,
}

-- Worms that modify Range instead of a TearFlag
local WORM_RANGE_FLAT = {
    [TrinketType.TRINKET_TAPE_WORM] = 3,
    [TrinketType.TRINKET_LAZY_WORM] = 4,
}
local WORM_RANGE_MULT = {
    [TrinketType.TRINKET_TAPE_WORM] = 2,
}

local STAT_MULT = 1.1 -- 10% all stats
local STAT_CACHE_FLAGS = CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY | CacheFlag.CACHE_SPEED
    | CacheFlag.CACHE_RANGE | CacheFlag.CACHE_SHOTSPEED | CacheFlag.CACHE_LUCK | CacheFlag.CACHE_TEARFLAG

local INNATE_GROUP = "POR_HappyHour"

POR.HappyHourWormSources = POR.HappyHourWormSources or {}
POR.HappyHourExtraWorms = POR.HappyHourExtraWorms or {}
POR.HappyHourOnUse = POR.HappyHourOnUse or {}

-- Builds the worm pool for this use: the vanilla worms plus any ids the compat files add
local function wormPool()
    local pool = {}
    for _, worm in ipairs(WORM_TRINKETS) do table.insert(pool, worm) end
    for _, source in ipairs(POR.HappyHourWormSources) do
        for _, id in ipairs(source()) do table.insert(pool, id) end
    end
    return pool
end

-- Adds one random worm: vanilla worms are mimicked in the cache, modded ones are granted as innate trinkets so their own code runs
local function addRandomWorm(player, pData, pool)
    local worm = pool[math.random(1, #pool)]
    if WORM_TEAR_FLAGS[worm] or WORM_SHOT_SPEED[worm] or WORM_RANGE_FLAT[worm] or WORM_RANGE_MULT[worm] then
        table.insert(pData.POR_HappyHourWorms, worm)
    elseif player.AddInnateTrinket then
        player:AddInnateTrinket(worm, 1, INNATE_GROUP, -1, false)
    end
end

-- Plays a gulp and stacks a 10% all-stats boost plus a random worm effect for the current room; compat files can add worms and on-use effects
function POR:HappyHourUse(_, rng, player)
    local pData = player:GetData()
    pData.POR_HappyHourActive = true
    pData.POR_HappyHourStacks = (pData.POR_HappyHourStacks or 0) + 1
    pData.POR_HappyHourWorms = pData.POR_HappyHourWorms or {}

    local pool = wormPool()
    local wormCount = 1
    for _, extra in ipairs(POR.HappyHourExtraWorms) do wormCount = wormCount + extra(player) end
    for _ = 1, wormCount do addRandomWorm(player, pData, pool) end

    for _, onUse in ipairs(POR.HappyHourOnUse) do onUse(player) end

    player:AddCacheFlags(STAT_CACHE_FLAGS, true)
    player:EvaluateItems()
    SFXManager():Play(SoundEffect.SOUND_VAMP_GULP)

    return true
end

-- Applies the stacked all-stats boost, plus the effect of every mimicked worm, while Happy Hour is active
function POR.HappyHourEvaluateCache(_, player, cacheFlag)
    local pData = player:GetData()
    if not pData.POR_HappyHourActive then return end

    local mult = STAT_MULT ^ (pData.POR_HappyHourStacks or 1)
    local worms = pData.POR_HappyHourWorms or {}

    if cacheFlag == CacheFlag.CACHE_DAMAGE then
        player.Damage = player.Damage * mult
    elseif cacheFlag == CacheFlag.CACHE_FIREDELAY then
        player.MaxFireDelay = player.MaxFireDelay / mult
    elseif cacheFlag == CacheFlag.CACHE_SPEED then
        player.MoveSpeed = player.MoveSpeed * mult
    elseif cacheFlag == CacheFlag.CACHE_RANGE then
        player.TearRange = player.TearRange * mult
        for _, worm in ipairs(worms) do
            local flat = WORM_RANGE_FLAT[worm]
            local rangeMult = WORM_RANGE_MULT[worm]
            if flat then player.TearRange = player.TearRange + flat * 10 end
            if rangeMult then player.TearRange = player.TearRange * rangeMult end
        end
    elseif cacheFlag == CacheFlag.CACHE_SHOTSPEED then
        player.ShotSpeed = player.ShotSpeed * mult
        for _, worm in ipairs(worms) do
            local bonus = WORM_SHOT_SPEED[worm]
            if bonus then player.ShotSpeed = player.ShotSpeed + bonus end
        end
    elseif cacheFlag == CacheFlag.CACHE_LUCK then
        player.Luck = player.Luck * mult
    elseif cacheFlag == CacheFlag.CACHE_TEARFLAG then
        for _, worm in ipairs(worms) do
            local tearFlag = WORM_TEAR_FLAGS[worm]
            if tearFlag then player.TearFlags = player.TearFlags | tearFlag end
        end
    end
end

-- Clears the stat boosts and worm effects
function POR.ClearHappyHour(player)
    local pData = player:GetData()
    if player.ClearInnateItemGroup then player:ClearInnateItemGroup(INNATE_GROUP) end
    if pData.POR_HappyHourActive then
        pData.POR_HappyHourActive = false
        pData.POR_HappyHourStacks = nil
        pData.POR_HappyHourWorms = nil
        player:AddCacheFlags(STAT_CACHE_FLAGS, true)
        player:EvaluateItems()
    end
end

-- Both effects expire when entering a new room or a new floor
function POR.HappyHourClearAll()
    POR:ForEachPlayer(POR.ClearHappyHour)
end