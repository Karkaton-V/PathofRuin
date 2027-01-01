local game = POR.game

local EZRA_MOONLIGHT = {}
POR.EzrasMoonlight = EZRA_MOONLIGHT -- book_of_ezra.lua references this to spawn the moonlight effect

EZRA_MOONLIGHT.VARIANT = Isaac.GetEntityVariantByName("Ezra's Moonlight") -- variant 3555 in entities2.xml
POR.MOONLIGHT_VARIANT = EZRA_MOONLIGHT.VARIANT -- nehemiahscripts/callbacks.lua references this for callback registration

local COLLISION_RADIUS = 20
local BUFF_DURATION_FRAMES = 1250 -- ~25 seconds, tuned from testing
local BUFF_MAX_MULTIPLIER = 1.5 -- 1.5x all stats at pickup, fading linearly down to 1x
local BUFF_REFRESH_FRAMES = 5 -- re-evaluates the fade every few frames rather than every frame; the step is too small to see
local BUFF_CACHE_FLAGS = CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY | CacheFlag.CACHE_SPEED
    | CacheFlag.CACHE_RANGE | CacheFlag.CACHE_SHOTSPEED | CacheFlag.CACHE_LUCK

-- Spawns the moonlight effect playing the Appear animation
---@param position Vector
---@param player EntityPlayer
---@param removesCurse boolean? if true, also removes the curse on the floor when a player walks into it
---@function
function EZRA_MOONLIGHT:SpawnMoonlight(position, player, removesCurse)
    local effect = Isaac.Spawn(EntityType.ENTITY_EFFECT, EZRA_MOONLIGHT.VARIANT, 0, position, Vector.Zero, player):ToEffect()
    effect:GetSprite():Play("Appear", true)
    effect:GetData().POR_RemovesCurse = removesCurse
    return effect
end

-- Removes all of the curses on the floor except Curse of the Labyrinth, like Black Candle
local function removeFloorCurses()
    local level = game:GetLevel()
    level:RemoveCurses(level:GetCurses() & ~LevelCurse.CURSE_OF_LABYRINTH)
end

-- Holds on the last frame of Appear, then grants the buff and plays Disappear on player contact; each moonlight adds its own buff on top of any still fading
---@param effect EntityEffect
---@function
function EZRA_MOONLIGHT:MoonlightUpdate(effect)
    local sprite = effect:GetSprite()
    local data = effect:GetData()

    if data.POR_Disappearing then
        if sprite:IsFinished("Disappear") then
            effect:Remove()
        end
        return
    end

    if sprite:IsPlaying("Appear") then
        if sprite:IsFinished("Appear") then
            sprite:SetFrame("Appear", 1) -- hold on the 2nd frame until a player collides with it
        end
        return
    end

    for _, ent in ipairs(Isaac.FindInRadius(effect.Position, COLLISION_RADIUS, EntityPartition.PLAYER)) do
        local player = ent:ToPlayer()
        if player then
            local pData = player:GetData()
            pData.POR_EzraBuffs = pData.POR_EzraBuffs or {}
            table.insert(pData.POR_EzraBuffs, BUFF_DURATION_FRAMES)
            player:AddCacheFlags(BUFF_CACHE_FLAGS, true)
            player:EvaluateItems()

            if data.POR_RemovesCurse then
                removeFloorCurses()
            end

            sprite:Play("Disappear", true)
            data.POR_Disappearing = true
            break
        end
    end
end

-- Extra frames this player's fade is stretched over by mod synergies
local function extraFadeFrames(player)
    local compat = POR.BirthcakeCompat
    return compat and compat.MoonlightExtraFadeFrames and compat.MoonlightExtraFadeFrames(player) or 0
end

-- Ticks down every stacked buff on its own timer, slower while the fade is stretched, re-evaluating stats every few frames and whenever one runs out
function EZRA_MOONLIGHT.OnPlayerUpdate(_, player)
    local buffs = player:GetData().POR_EzraBuffs
    if not buffs or #buffs == 0 then return end

    local step = BUFF_DURATION_FRAMES / (BUFF_DURATION_FRAMES + extraFadeFrames(player))
    local ended = false
    for i = #buffs, 1, -1 do
        buffs[i] = buffs[i] - step
        if buffs[i] <= 0 then
            table.remove(buffs, i)
            ended = true
        end
    end
    if ended or player.FrameCount % BUFF_REFRESH_FRAMES == 0 then
        player:AddCacheFlags(BUFF_CACHE_FLAGS, true)
        player:EvaluateItems()
    end
end

-- Adds up what is left of every stacked buff, each worth up to +50% as it fades
local function moonlightFactor(player)
    local buffs = player:GetData().POR_EzraBuffs
    if not buffs then return 1 end
    local factor = 1
    for _, framesLeft in ipairs(buffs) do
        factor = factor + (BUFF_MAX_MULTIPLIER - 1) * (framesLeft / BUFF_DURATION_FRAMES)
    end
    return factor
end

-- Applies the combined fading stat multiplier while any buff is active
function EZRA_MOONLIGHT.OnEvaluateCache(_, player, cacheFlag)
    local factor = moonlightFactor(player)
    if factor <= 1 then return end

    if cacheFlag == CacheFlag.CACHE_DAMAGE then
        player.Damage = player.Damage * factor
    elseif cacheFlag == CacheFlag.CACHE_FIREDELAY then
        player.MaxFireDelay = player.MaxFireDelay / factor
    elseif cacheFlag == CacheFlag.CACHE_SPEED then
        player.MoveSpeed = player.MoveSpeed * factor
    elseif cacheFlag == CacheFlag.CACHE_RANGE then
        player.TearRange = player.TearRange * factor
    elseif cacheFlag == CacheFlag.CACHE_SHOTSPEED then
        player.ShotSpeed = player.ShotSpeed * factor
    elseif cacheFlag == CacheFlag.CACHE_LUCK then
        player.Luck = player.Luck * factor
    end
end

return EZRA_MOONLIGHT