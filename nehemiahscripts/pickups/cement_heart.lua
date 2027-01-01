-- Cement Heart pickup: armor on the left-most red heart; the first hit cracks it, the second breaks it, and explosions break it at once

local CEMENT_HEART = {}
POR.CementHeart = CEMENT_HEART

CEMENT_HEART.KEY = "CEMENT_HEART"
CEMENT_HEART.SUBTYPE_SINGLE = 100
CEMENT_HEART.SUBTYPE_DOUBLE = 101

CEMENT_HEART.CLOT_SUBTYPE = 3565 -- above the 0-7 basegame range and the 907+ overlap block, so Custom Health API treats the clot as fully custom
CEMENT_HEART.CLOT_ANM2 = "gfx/cement_heart_clot.anm2"
CEMENT_HEART.CLOT_SHEET = "gfx/familiars/cement_clot.png" -- swapped by compat/slime_clots.lua when the slime replacement mod is loaded
CEMENT_HEART.CLOT_LAYERS = 2 -- body and head in cement_heart_clot.anm2; the head carries every frame, so replacing layer 0 alone changes nothing

--#region Registration

-- cement_heart_ui.anm2 frames already match the RED-kind convention in the API (16x16, pivot 8,8).
CEMENT_HEART.MAX_HP = 3

CustomHealthAPI.Library.RegisterRedHealth(CEMENT_HEART.KEY, {
    MaxHP = CEMENT_HEART.MAX_HP,
    AnimationFilenames = {
        EMPTY_HEART = "gfx/cement_heart_ui.anm2",
        BONE_HEART  = "gfx/cement_heart_ui.anm2",
    },
    AnimationNames = {
        -- Indexed by remaining HP; HP 1 only remains in older saves, and the render hook hides it
        EMPTY_HEART = { "CrackingHeartOverlay", "CrackingHeartOverlay", "CementHeartOverlay" }, -- {1, 2, 3=Full}
        BONE_HEART  = { "CrackingHeartOverlay", "CrackingHeartOverlay", "CementHeartOverlay" },
    },
    SortOrder = -10, -- < RED_HEART (0), so the Cement Heart overlay lands on the left-most heart
    AddPriority = 10, -- > RED_HEART (0), < ROTTEN_HEART (100)
    SumptoriumSubType = CEMENT_HEART.CLOT_SUBTYPE,
    HealFlashRO = 150 / 255,
    HealFlashGO = 150 / 255,
    HealFlashBO = 150 / 255,
    ProtectsDealChance = false,
    PrioritizeHealing = false,
})

CEMENT_HEART.CRACKED_HP = CEMENT_HEART.MAX_HP - 1
CEMENT_HEART.BreakHandlers = {}

-- Runs every handler in CEMENT_HEART.BreakHandlers when a Cement Heart is broken
local function onCementBreak(player)
    for _, handler in ipairs(CEMENT_HEART.BreakHandlers) do
        handler(player)
    end
end

-- A Cement Heart shows full, then cracked, then nothing: any hit cracks a full one and breaks a cracked one, whatever its size, and the breaking hit is absorbed; explosions break it outright and carry on into real hearts
function CEMENT_HEART.OnHealthDamaged(player, flags, redKey, redHP, _, _, amountToRemove)
    if redKey ~= CEMENT_HEART.KEY then return end

    if flags & DamageFlag.DAMAGE_EXPLOSION == DamageFlag.DAMAGE_EXPLOSION then
        onCementBreak(player)
        return math.max(amountToRemove, redHP)
    end
    if redHP > CEMENT_HEART.CRACKED_HP then
        return redHP - CEMENT_HEART.CRACKED_HP
    end
    onCementBreak(player)
    return redHP
end

-- Draws a full RED_HEART underneath, as the overlay replaces container art, and hides the overlay of a Cement Heart left at 1 HP by an older save, which the next hit breaks; the legacy render id drops args RenderHealth needs
function CEMENT_HEART.OnRenderHeart(player, playerSlot, healthIndex, info)
    local redHealth = info.RedHealth
    if not redHealth or redHealth.Key ~= CEMENT_HEART.KEY then return end

    local health = info.OtherHealth
    if not health then return end

    local redHeartDef = CustomHealthAPI.PersistentData.HealthDefinitions.RED_HEART
    local baseFilename = redHeartDef.AnimationFilenames[health.Key]
    local baseNames = redHeartDef.AnimationNames[health.Key]

    if not baseFilename or not baseNames then return end

    local baseSprite = CustomHealthAPI.Helper.GetHealthSprite(baseFilename)
    baseSprite:Play(baseNames[#baseNames], true) -- last entry = Full
    baseSprite.Color = Color(1, 1, 1, 1, 0, 0, 0)
    CustomHealthAPI.Helper.RenderHealth(baseSprite, player, playerSlot, healthIndex, info.RenderOffset, info.TotalHealthRendered, info.ExtraOffset)

    if redHealth.HP < CEMENT_HEART.CRACKED_HP then
        return { Color = Color(1, 1, 1, 0, 0, 0, 0) }
    end
end

-- Dresses a clot extracted from a Cement Heart, as the API spawns every clot on the vanilla Blood Baby sprite and never loads art of its own
function CEMENT_HEART.OnClotInit(_, familiar, key)
    if key ~= CEMENT_HEART.KEY then return end

    local sprite = familiar:GetSprite()
    sprite:Load(CEMENT_HEART.CLOT_ANM2, false)
    for layer = 0, CEMENT_HEART.CLOT_LAYERS - 1 do
        sprite:ReplaceSpritesheet(layer, CEMENT_HEART.CLOT_SHEET)
    end
    sprite:LoadGraphics()
    sprite:Play("Idle", true)
end

--#endregion

--#region Red heart healing

-- Reports every Cement Heart currently held, paired with the real HP so a caller can restore it
local function collectCementHealth(player)
    local data = CustomHealthAPI.Helper.GetSavedata(player)
    local found = {}

    for _, mask in ipairs(data and data.RedHealthMasks or {}) do
        for _, health in ipairs(mask) do
            if health.Key == CEMENT_HEART.KEY then
                found[#found + 1] = { Health = health, HP = health.HP }
            end
        end
    end

    return found
end

-- Runs a Custom Health API heal with every Cement Heart reported as already full, so the heal passes over them and lands on real containers instead
local function healPastCementHearts(player, heal)
    local masked = collectCementHealth(player)
    for _, entry in ipairs(masked) do
        entry.Health.HP = CustomHealthAPI.Library.GetInfoOfHealth(entry.Health, "MaxHP")
    end

    local result = heal()

    for _, entry in ipairs(masked) do
        entry.Health.HP = entry.HP
    end

    return result
end

-- Wraps the healing in the API rather than editing it, keeping the vendored copy re-syncable; a Cement Heart keyed heal still repairs one
local function hookRedHealing()
    local originalTryHealingRedHP = CustomHealthAPI.Helper.TryHealingRedHP
    local originalHealRedAnywhere = CustomHealthAPI.Helper.HealRedAnywhere

    CustomHealthAPI.Helper.TryHealingRedHP = function(player, key, hpAddedByKey, overflowedHP, ignoreRoomForRedKeys)
        if key == CEMENT_HEART.KEY then
            return originalTryHealingRedHP(player, key, hpAddedByKey, overflowedHP, ignoreRoomForRedKeys)
        end
        return healPastCementHearts(player, function()
            return originalTryHealingRedHP(player, key, hpAddedByKey, overflowedHP, ignoreRoomForRedKeys)
        end)
    end

    CustomHealthAPI.Helper.HealRedAnywhere = function(player, hp)
        return healPastCementHearts(player, function()
            return originalHealRedAnywhere(player, hp)
        end)
    end
end

if type(CustomHealthAPI.Helper.TryHealingRedHP) == "function" and type(CustomHealthAPI.Helper.HealRedAnywhere) == "function" then
    hookRedHealing()
end

--#endregion

--#region Sprite and collision setup

-- the registration in entities2.xml doesn't reliably apply (other mods share this variant), so sprite/collision are set directly in Lua
local CEMENT_HEART_ANM2 = {
    [CEMENT_HEART.SUBTYPE_SINGLE] = "gfx/cement_heart_pickup.anm2",
    [CEMENT_HEART.SUBTYPE_DOUBLE] = "gfx/cement_heart_pickup_double.anm2",
}

local function InitCementHeartPickup(pickup)
    local anm2 = CEMENT_HEART_ANM2[pickup.SubType]
    if not anm2 then return end

    local sprite = pickup:GetSprite()
    sprite:Load(anm2, true)
    sprite:Play("Appear", true)

    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_ALL
    pickup.GridCollisionClass = EntityGridCollisionClass.GRIDCOLL_GROUND
    pickup:SetSize(12, pickup.SizeMulti, 24)
    pickup.Friction = 1
    pickup.Mass = 3

    pickup:GetData().POR_CementHeartInitialized = true
end

function CEMENT_HEART.FixPickupSprite(_, pickup)
    InitCementHeartPickup(pickup)
end

-- Initializes here too in case SubType was unset at pickup init, then settles into the idle loop
function CEMENT_HEART.OnPickupUpdate(_, pickup)
    if not CEMENT_HEART_ANM2[pickup.SubType] then return end

    if not pickup:GetData().POR_CementHeartInitialized then
        InitCementHeartPickup(pickup)
        return
    end

    local sprite = pickup:GetSprite()
    if sprite:IsPlaying("Appear") and sprite:IsFinished("Appear") then
        sprite:Play("Idle", true)
    end
end

--#endregion

--#region Pickup collection

function CEMENT_HEART.OnPickupCollide(_, pickup, collider, low)
    if pickup.SubType ~= CEMENT_HEART.SUBTYPE_SINGLE and pickup.SubType ~= CEMENT_HEART.SUBTYPE_DOUBLE then
        return
    end

    local player = collider:ToPlayer()
    if not player then return end
    if pickup:GetData().POR_CementHeartCollected then return end
    if not pickup:GetSprite():IsPlaying("Idle") then return end -- only react on a fresh touch

    pickup:GetData().POR_CementHeartCollected = true
    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
    pickup:GetSprite():Play("Collect", true)
    SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE, 0.8, 0, false, 1.4) -- placeholder pickup sound

    local hp = (pickup.SubType == CEMENT_HEART.SUBTYPE_DOUBLE) and (CEMENT_HEART.MAX_HP * 2) or CEMENT_HEART.MAX_HP
    CustomHealthAPI.Library.AddHealth(player, CEMENT_HEART.KEY, hp)

    POR.scrum_master_schedule.Schedule(20, function()
        if pickup and pickup:Exists() then
            pickup:Remove()
        end
    end)

    return true -- block the vanilla heart-pickup effect; 100/101 aren't real HeartSubTypes
end

--#endregion

--#region Nehemiah-track completion reward

-- Once the Nehemiah track is complete, Soul Hearts have a 10% chance to spawn as a Cement Heart
local SOUL_HEART_REPLACE_CHANCE = 0.10
local SOUL_HEART_REPLACE_SHIFT = 35
local SOUL_HEART_REPLACE_WARMUP = 3

-- Rolls from the heart's own final seed when it spawns, so the same heart gives the same result on re-entry and Continue; a swapped heart is saved as a Cement Heart and never rolls again
function CEMENT_HEART.OnHeartInit(_, pickup)
    if pickup.SubType ~= HeartSubType.HEART_SOUL and pickup.SubType ~= HeartSubType.HEART_HALF_SOUL then return end
    if not POR:IsNehemiahTrackComplete() then return end
    local rng = RNG()
    rng:SetSeed(math.max(pickup.InitSeed, 1), SOUL_HEART_REPLACE_SHIFT)
    for _ = 1, SOUL_HEART_REPLACE_WARMUP do rng:Next() end
    if rng:RandomFloat() >= SOUL_HEART_REPLACE_CHANCE then return end

    pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE, true, true, true)
end

--#endregion

--#region Breaking

local BREAK_DUST_COUNT = 3
local BREAK_PARTICLE_COUNT = 8
local BREAK_PARTICLE_SPEED = 5
local BREAK_COLOR = Color(0.75, 0.72, 0.68, 1, 0, 0, 0)
local PETRIFY_RADIUS = 100
local PETRIFY_FRAMES = 90

-- Bursts stone dust and chips at the player when a Cement Heart breaks, the way a Gold Heart scatters gold
function CEMENT_HEART.BreakDust(player)
    SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE, 1, 0, false, 0.9)
    Game():SpawnParticles(player.Position, EffectVariant.ROCK_PARTICLE, BREAK_PARTICLE_COUNT, BREAK_PARTICLE_SPEED, BREAK_COLOR)
    for _ = 1, BREAK_DUST_COUNT do
        local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 2)
        local dust = Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.DUST_CLOUD, 0, player.Position, vel, player):ToEffect()
        dust.SpriteScale = Vector(0.6, 0.6)
        dust.Color = BREAK_COLOR
        dust:SetTimeout(25)
    end
end

-- As Tainted Nehemiah, a breaking Cement Heart petrifies enemies near him for 3 seconds, with bosses under the game's own status limits
function CEMENT_HEART.BreakPetrify(player)
    if player:GetPlayerType() ~= POR.PlayerTypes.CONDEMNED then return end
    for _, ent in ipairs(Isaac.FindInRadius(player.Position, PETRIFY_RADIUS, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy(false) and ent:IsVulnerableEnemy() then
            ent:AddFreeze(EntityRef(player), PETRIFY_FRAMES)
        end
    end
end

table.insert(CEMENT_HEART.BreakHandlers, CEMENT_HEART.BreakDust)
table.insert(CEMENT_HEART.BreakHandlers, CEMENT_HEART.BreakPetrify)

--#endregion

--#region Tainted Nehemiah's tinted rocks

local TINTED_DROP_RADIUS = 40
local tintedRockBreaks = {}
local freshSoulHearts = {}

-- True for a soul or half soul heart subtype
local function isSoulHeart(subType)
    return subType == HeartSubType.HEART_SOUL or subType == HeartSubType.HEART_HALF_SOUL
end

-- Turns a soul heart into a Cement Heart in place
local function cementFromSoul(pickup)
    pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE, true, true, true)
end

-- Drops records older than one frame from a list of { Frame = ... } entries
local function pruneOld(list, frame)
    for i = #list, 1, -1 do
        if frame - list[i].Frame > 1 then table.remove(list, i) end
    end
end

-- A tinted or super special rock breaking while Tainted Nehemiah is in the run turns the soul hearts it just dropped into Cement Hearts; the rock spawns its drop before this callback, so hearts from this frame are matched here and later ones by the record
function CEMENT_HEART.OnTintedRockDestroyed(_, rock, gridType)
    if gridType ~= GridEntityType.GRID_ROCKT and gridType ~= GridEntityType.GRID_ROCK_SS then return end
    if not PlayerManager.AnyoneIsPlayerType(POR.PlayerTypes.CONDEMNED) then return end
    local frame = Game():GetFrameCount()
    pruneOld(freshSoulHearts, frame)
    for i = #freshSoulHearts, 1, -1 do
        local heart = freshSoulHearts[i].Pickup
        if heart:Exists() and isSoulHeart(heart.SubType) and heart.Position:Distance(rock.Position) < TINTED_DROP_RADIUS then
            table.remove(freshSoulHearts, i)
            cementFromSoul(heart)
        end
    end
    table.insert(tintedRockBreaks, { Position = rock.Position, Frame = frame })
end

-- Notes each soul heart as it spawns, and turns it into a Cement Heart at once if a tinted rock just broke beside it; saved pickups never match again
function CEMENT_HEART.OnTintedRockHeartInit(_, pickup)
    if not isSoulHeart(pickup.SubType) or not PlayerManager.AnyoneIsPlayerType(POR.PlayerTypes.CONDEMNED) then return end
    local frame = Game():GetFrameCount()
    pruneOld(tintedRockBreaks, frame)
    for _, record in ipairs(tintedRockBreaks) do
        if pickup.Position:Distance(record.Position) < TINTED_DROP_RADIUS then
            cementFromSoul(pickup)
            return
        end
    end
    pruneOld(freshSoulHearts, frame)
    table.insert(freshSoulHearts, { Pickup = pickup, Frame = frame })
end

-- Forgets tinted rock breaks and fresh hearts from the previous room
function CEMENT_HEART.ClearTintedRockBreaks()
    tintedRockBreaks = {}
    freshSoulHearts = {}
end

-- Tainted Nehemiah's own tinted stones drop a Cement Heart where they would drop a soul heart
function CEMENT_HEART.TintedStonePickup(choice, player)
    if not player or player:GetPlayerType() ~= POR.PlayerTypes.CONDEMNED then return end
    if choice[1] ~= PickupVariant.PICKUP_HEART or not isSoulHeart(choice[2]) then return end
    return { PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE }
end

--#endregion

--#region Saving

-- Custom Health API leaves saving to the mod that bundles it, so without Fiend Folio nothing kept Cement Hearts across Exit and Continue; the backup goes in this run's save
function CEMENT_HEART.OnHealthSave(_, backup)
    POR:RunSave(nil, true).CustomHealthBackup = backup
end

-- Hands the saved backup back to Custom Health API when a run is continued
function CEMENT_HEART.OnHealthLoad()
    return POR:RunSave(nil, true).CustomHealthBackup
end

--#endregion

return CEMENT_HEART
