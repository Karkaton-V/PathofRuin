local MEMOIR_ITEM_ID = POR.Items.MEMOIR -- item id of The Memoir

local DAMAGE_DOWN = 0.4
local TEARS_DOWN = 0.4
local RANDOM_STAT_BONUS = 0.15
local RANDOM_STAT_COUNT = 3

-- Eligible pool for the 3 random +15% stats: everything except Health, and excluding Angel/Devil/Planetarium chance since those are not cache-flag stats
local STAT_CACHE_FLAGS = {
    CacheFlag.CACHE_DAMAGE,
    CacheFlag.CACHE_FIREDELAY,
    CacheFlag.CACHE_SPEED,
    CacheFlag.CACHE_RANGE,
    CacheFlag.CACHE_SHOTSPEED,
    CacheFlag.CACHE_LUCK,
}
local ALL_STAT_FLAGS = CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY | CacheFlag.CACHE_SPEED
    | CacheFlag.CACHE_RANGE | CacheFlag.CACHE_SHOTSPEED | CacheFlag.CACHE_LUCK
POR.MEMOIR_CACHE_FLAGS = ALL_STAT_FLAGS -- exposed for the MC_EVALUATE_CACHE registration in nehemiahscripts/callbacks.lua

-- Rolls the 3 bonus stats once per player; the roll is kept in the run save (as a plain list, which serializes cleanly) so a continue does not reroll it, and cached as a set in GetData for the cache callback
local function getMemoirStats(player)
    local pData = player:GetData()
    if pData.POR_MemoirStats then return pData.POR_MemoirStats end

    local save = POR:RunSave(player)
    local rolled = save and save.POR_MemoirStats
    if not rolled then
        local pool = {}
        for _, flag in ipairs(STAT_CACHE_FLAGS) do table.insert(pool, flag) end

        rolled = {}
        for _ = 1, RANDOM_STAT_COUNT do
            table.insert(rolled, table.remove(pool, math.random(#pool)))
        end
        if save then save.POR_MemoirStats = rolled end
    end

    local chosen = {}
    for _, flag in ipairs(rolled) do chosen[flag] = true end
    pData.POR_MemoirStats = chosen
    return chosen
end

function POR.MemoirEvaluateCache(_, player, cacheFlag)
    if not player:HasCollectible(MEMOIR_ITEM_ID) then return end
    local stats = getMemoirStats(player)

    if cacheFlag == CacheFlag.CACHE_DAMAGE then
        player.Damage = player.Damage - DAMAGE_DOWN
        if stats[CacheFlag.CACHE_DAMAGE] then player.Damage = player.Damage * (1 + RANDOM_STAT_BONUS) end
    elseif cacheFlag == CacheFlag.CACHE_FIREDELAY then
        local tears = 30 / (player.MaxFireDelay + 1) - TEARS_DOWN
        if stats[CacheFlag.CACHE_FIREDELAY] then tears = tears * (1 + RANDOM_STAT_BONUS) end
        player.MaxFireDelay = 30 / math.max(tears, 0.2) - 1 -- clamped so delay never goes negative/infinite
    elseif cacheFlag == CacheFlag.CACHE_SPEED then
        if stats[CacheFlag.CACHE_SPEED] then player.MoveSpeed = player.MoveSpeed * (1 + RANDOM_STAT_BONUS) end
    elseif cacheFlag == CacheFlag.CACHE_RANGE then
        if stats[CacheFlag.CACHE_RANGE] then player.TearRange = player.TearRange * (1 + RANDOM_STAT_BONUS) end
    elseif cacheFlag == CacheFlag.CACHE_SHOTSPEED then
        if stats[CacheFlag.CACHE_SHOTSPEED] then player.ShotSpeed = player.ShotSpeed * (1 + RANDOM_STAT_BONUS) end
    elseif cacheFlag == CacheFlag.CACHE_LUCK then
        if stats[CacheFlag.CACHE_LUCK] then player.Luck = player.Luck * (1 + RANDOM_STAT_BONUS) end
    end
end

-- Tear-repelling aura: re-triggers the Telekinesis trick from Windflower on a timer instead of a standstill check, so it never lapses (see dumb_luck.lua)
local TELEKINESIS_REFRESH_FRAMES = 30 -- game frames, ~1 second; the same real interval as the old 60 on the 60Hz render clock

function POR.MemoirRefreshAura(_, player)
    if not player:HasCollectible(MEMOIR_ITEM_ID) then return end

    local pData = player:GetData()
    local lastTrigger = pData.POR_MemoirLastTelekinesis or -math.huge
    local now = POR.game:GetFrameCount()
    if now - lastTrigger < TELEKINESIS_REFRESH_FRAMES then return end

    pData.POR_MemoirLastTelekinesis = now
    player:UseActiveItem(CollectibleType.COLLECTIBLE_TELEKINESIS, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
end
