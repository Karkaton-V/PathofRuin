-- Boulder entity logic for Nehemiah's Hammer (ground pickup + thrown projectile)

local game = POR.game

local BOULDER = {}
POR.ROCKTABLE = BOULDER -- nehemiahscripts/callbacks.lua references POR.ROCKTABLE for all callbacks

BOULDER.PICKUP_VARIANT = Isaac.GetEntityVariantByName("PoR Throwing Boulder") -- ground effect: rock_pickup.anm2 (Appear#, Idle, Collect)
BOULDER.PICKUP_VARIANT_TINTED = Isaac.GetEntityVariantByName("PoR Throwing Boulder (Tinted)")
BOULDER.PICKUP_VARIANT_GOLDEN = Isaac.GetEntityVariantByName("PoR Throwing Boulder (Golden)")
BOULDER.PROJECTILE_VARIANT = Isaac.GetEntityVariantByName("PoR Holding Boulder") -- thrown effect: rock_tear.anm2 (Idle# per floor)
BOULDER.PROJECTILE_VARIANT_TINTED = Isaac.GetEntityVariantByName("PoR Holding Boulder (Tinted)")
BOULDER.PROJECTILE_VARIANT_GOLDEN = Isaac.GetEntityVariantByName("PoR Holding Boulder (Golden)")

-- Exposed on POR directly for callback registration in nehemiahscripts/callbacks.lua
POR.ROCK_VARIANT = BOULDER.PICKUP_VARIANT
POR.ROCK_VARIANT_TINTED = BOULDER.PICKUP_VARIANT_TINTED
POR.ROCK_VARIANT_GOLDEN = BOULDER.PICKUP_VARIANT_GOLDEN
POR.ROCK_PROJECTILE_VARIANT = BOULDER.PROJECTILE_VARIANT
POR.ROCK_PROJECTILE_VARIANT_TINTED = BOULDER.PROJECTILE_VARIANT_TINTED
POR.ROCK_PROJECTILE_VARIANT_GOLDEN = BOULDER.PROJECTILE_VARIANT_GOLDEN

local PROJECTILE_DAMAGE = 40
local PROJECTILE_FRAGMENTS = 3 -- fragments spawned on impact; ordinary tears, no splitting callback attached
local BOULDER_FALL_SPEED_BEAST = 8
local HORIZONTAL_THROW_HEIGHT_OFFSET = -10 -- raises the spawn point when thrown mostly left/right
local FALL_START_HEIGHT = 300
local FALL_START_SPEED = 4
local FALL_ACCELERATION = 1.5
local FALL_STOP_FOLLOW_HEIGHT = 60
local updateFallingBoulder, spawnBoulderProjectile

-- Boulder kinds: which spritesheet + entity variants each rolls (all 3 share one anm2 each; only ReplaceSpritesheet changes the look, variants exist so ProjectileUpdate can tell them apart)
BOULDER.KIND_NORMAL = "Normal"
BOULDER.KIND_GOLDEN = "Golden"
BOULDER.KIND_TINTED = "Tinted"

local GOLDEN_CHANCE = 0.05 -- halved from 0.10
local TINTED_CHANCE = 0.01
local NEHEMIAH_GOLDEN_BONUS = 0.025 -- untainted Nehemiah's golden bonus, halved from 0.05 along with the base so his total drops from 15% to 7.5%
local NEHEMIAH_TINTED_BONUS = 0.05 -- untainted Nehemiah's tinted bonus, unchanged

BOULDER.KIND_DATA = {
    [BOULDER.KIND_NORMAL] = {
        Sheet = "gfx/effects/rock_variation_1.png",
        PickupVariant = BOULDER.PICKUP_VARIANT,
        ProjectileVariant = BOULDER.PROJECTILE_VARIANT,
    },
    [BOULDER.KIND_GOLDEN] = {
        Sheet = "gfx/effects/rock_variation_3.png",
        PickupVariant = BOULDER.PICKUP_VARIANT_GOLDEN,
        ProjectileVariant = BOULDER.PROJECTILE_VARIANT_GOLDEN,
    },
    [BOULDER.KIND_TINTED] = {
        Sheet = "gfx/effects/rock_variation_2.png",
        PickupVariant = BOULDER.PICKUP_VARIANT_TINTED,
        ProjectileVariant = BOULDER.PROJECTILE_VARIANT_TINTED,
    },
}

BOULDER.SheetOverrides = BOULDER.SheetOverrides or {}
BOULDER.SpriteVariantOverrides = BOULDER.SpriteVariantOverrides or {}
BOULDER.HandsFullTests = BOULDER.HandsFullTests or {}

-- Picks the spritesheet for a kind, letting compat files swap it at call time
local function kindSheet(kindData)
    for _, override in ipairs(BOULDER.SheetOverrides) do
        local sheet = override(kindData)
        if sheet then return sheet end
    end
    return kindData.Sheet
end


-- All pickup/projectile variants across all 3 kinds, for room-cap counting across the whole set
BOULDER.ALL_PICKUP_VARIANTS = { BOULDER.PICKUP_VARIANT, BOULDER.PICKUP_VARIANT_GOLDEN, BOULDER.PICKUP_VARIANT_TINTED }
BOULDER.ALL_PROJECTILE_VARIANTS = { BOULDER.PROJECTILE_VARIANT, BOULDER.PROJECTILE_VARIANT_GOLDEN, BOULDER.PROJECTILE_VARIANT_TINTED }

local GOLD_DUST_COUNT = 8
local GOLD_COIN_MIN, GOLD_COIN_MAX = 0, 2
local TINTED_PICKUP_MIN, TINTED_PICKUP_MAX = 0, 2
local TINTED_PICKUP_TABLE = {
    { PickupVariant.PICKUP_KEY,   KeySubType.KEY_NORMAL },
    { PickupVariant.PICKUP_BOMB,  BombSubType.BOMB_NORMAL },
    { PickupVariant.PICKUP_HEART, HeartSubType.HEART_SOUL },
}

local NEHEMIAH_TYPE = POR.PlayerTypes.NEHEMIAH
local TAINTED_NEHEMIAH_TYPE = POR.PlayerTypes.CONDEMNED

-- Anyone but Nehemiah gets a weaker boulder: half damage, no fragment burst, and thinner golden and tinted payouts
local OUTSIDER_DAMAGE_MULT = 0.5
local OUTSIDER_GOLD_COIN_MIN, OUTSIDER_GOLD_COIN_MAX = 0, 1
local OUTSIDER_TINTED_CHANCE = 0.15
local OUTSIDER_TINTED_TABLE = {
    { PickupVariant.PICKUP_HEART, HeartSubType.HEART_SOUL },
    { PickupVariant.PICKUP_KEY,   KeySubType.KEY_NORMAL },
}

local DUST_CLOUD_COUNT = 3 -- puffs left behind wherever a boulder breaks

BOULDER.TintedPickupOverrides = BOULDER.TintedPickupOverrides or {}
local BODY_LANDED_SPEED = 1 -- Tainted Forgotten's body counts as landed below this speed

-- True when the thrower is one of the two Nehemiahs, who alone get the full boulder behaviour
local function isNehemiahWielder(player)
    if not player then return false end
    local playerType = player:GetPlayerType()
    return playerType == NEHEMIAH_TYPE or playerType == TAINTED_NEHEMIAH_TYPE
end

-- True while the Notched Axe or Urn of Souls is out, which count as weapons rather than raised items
local function isItemWeaponOut(player)
    local weapon = player:GetWeapon(0)
    local weaponType = weapon and weapon:GetWeaponType()
    return weaponType == WeaponType.WEAPON_NOTCHED_AXE or weaponType == WeaponType.WEAPON_URN_OF_SOULS
end

-- True while something other than a boulder is in hand: a carried entity, a raised active, or whatever a compat file reports
local function isHoldingOther(player)
    if player:GetHeldEntity() or player:GetItemState() ~= CollectibleType.COLLECTIBLE_NULL or isItemWeaponOut(player) then return true end
    for _, test in ipairs(BOULDER.HandsFullTests) do
        if test(player) then return true end
    end
    return false
end

-- True while Tainted Forgotten's body is carried or in flight, and after landing until the shoot button is let go
local function isBodyWaiting(player)
    if player:GetPlayerType() ~= PlayerType.PLAYER_THEFORGOTTEN_B then return false end
    local pData = player:GetData()
    local soul = player:GetOtherTwin()
    local carried = soul and soul:GetHeldEntity()
    if (carried and GetPtrHash(carried) == GetPtrHash(player)) or player.Velocity:Length() > BODY_LANDED_SPEED then
        pData.POR_BodyWaiting = true
    elseif player:GetShootingJoystick():Length() <= 1e-3 then
        pData.POR_BodyWaiting = false
    end
    return pData.POR_BodyWaiting == true
end

-- Sprite variant numbers, matching Appear1-26 / Idle1-26 in the entities' anm2s
BOULDER.SPRITE_VARIANTS = {
    Basement = 1,
    Cellar = 2,
    BurningBasement = 3,
    Downpour = 4,
    Dross = 5,
    Caves = 6,
    Catacombs = 7,
    FloodedCaves = 8,
    Mines = 9,
    Ashpit = 10,
    Depths = 11,
    Necropolis = 12,
    DankDepths = 13,
    Mausoleum = 14,
    Gehenna = 15,
    Womb = 16,
    Utero = 17,
    ScarredWomb = 18,
    BlueWomb = 19, -- the Hush floor
    Corpse = 20,
    Cathedral = 21,
    Sheol = 22,
    Chest = 23, -- Greed/Greedier
    DarkRoom = 24,
    Home = 25,
    HomeB = 26,
}

-- Maps GetRoomConfigStage()-style stage ids to sprite variants; nil for unrecognized stages (e.g. Void)
BOULDER.STAGE_TO_VARIANT = {
    [1] = BOULDER.SPRITE_VARIANTS.Basement,
    [2] = BOULDER.SPRITE_VARIANTS.Cellar,
    [3] = BOULDER.SPRITE_VARIANTS.BurningBasement,
    [27] = BOULDER.SPRITE_VARIANTS.Downpour,
    [28] = BOULDER.SPRITE_VARIANTS.Dross,
    [4] = BOULDER.SPRITE_VARIANTS.Caves,
    [5] = BOULDER.SPRITE_VARIANTS.Catacombs,
    [6] = BOULDER.SPRITE_VARIANTS.FloodedCaves,
    [29] = BOULDER.SPRITE_VARIANTS.Mines,
    [30] = BOULDER.SPRITE_VARIANTS.Ashpit,
    [7] = BOULDER.SPRITE_VARIANTS.Depths,
    [8] = BOULDER.SPRITE_VARIANTS.Necropolis,
    [9] = BOULDER.SPRITE_VARIANTS.DankDepths,
    [31] = BOULDER.SPRITE_VARIANTS.Mausoleum,
    [32] = BOULDER.SPRITE_VARIANTS.Gehenna,
    [10] = BOULDER.SPRITE_VARIANTS.Womb,
    [11] = BOULDER.SPRITE_VARIANTS.Utero,
    [12] = BOULDER.SPRITE_VARIANTS.ScarredWomb,
    [33] = BOULDER.SPRITE_VARIANTS.Corpse,
    [13] = BOULDER.SPRITE_VARIANTS.BlueWomb,
    [14] = BOULDER.SPRITE_VARIANTS.Sheol,
    [15] = BOULDER.SPRITE_VARIANTS.Cathedral,
    [16] = BOULDER.SPRITE_VARIANTS.DarkRoom,
    [17] = BOULDER.SPRITE_VARIANTS.Chest,
    [35] = BOULDER.SPRITE_VARIANTS.Home,
}

-- Special room types that override the stage-based variant regardless of floor
BOULDER.ROOMTYPE_TO_VARIANT = {
    [RoomType.ROOM_DEVIL] = BOULDER.SPRITE_VARIANTS.Sheol,
    [RoomType.ROOM_ANGEL] = BOULDER.SPRITE_VARIANTS.Cathedral,
    [RoomType.ROOM_CHEST] = BOULDER.SPRITE_VARIANTS.Chest,
    [RoomType.ROOM_BLUE] = BOULDER.SPRITE_VARIANTS.BlueWomb,
    [RoomType.ROOM_ISAACS] = BOULDER.SPRITE_VARIANTS.Home,
    [RoomType.ROOM_BARREN] = BOULDER.SPRITE_VARIANTS.Home,
}

-- Returns a stage config id for picking the sprite variant, or nil if unrecognized
---@function
function BOULDER:GetStageId()
    local level = game:GetLevel()
    local stage = level:GetAbsoluteStage()
    local isAlt = level:IsAltStage()
    local stageType = level:GetStageType()

    if stage == LevelStage.STAGE1_1 or stage == LevelStage.STAGE1_2 or stage == LevelStage.STAGE1_GREED then
        if stageType == StageType.STAGETYPE_REPENTANCE then return 27 end
        if stageType == StageType.STAGETYPE_REPENTANCE_B then return 28 end
        if isAlt and stageType == StageType.STAGETYPE_AFTERBIRTH then return 3 end
        if stageType == StageType.STAGETYPE_ORIGINAL then return 1 end
        return 2
    end

    if stage == LevelStage.STAGE2_1 or stage == LevelStage.STAGE2_2 or stage == LevelStage.STAGE2_GREED then
        if stageType == StageType.STAGETYPE_REPENTANCE then return 29 end
        if stageType == StageType.STAGETYPE_REPENTANCE_B then return 30 end
        if isAlt and stageType == StageType.STAGETYPE_AFTERBIRTH then return 6 end
        if stageType == StageType.STAGETYPE_ORIGINAL then return 4 end
        return 5
    end

    if stage == LevelStage.STAGE3_1 or stage == LevelStage.STAGE3_2 or stage == LevelStage.STAGE3_GREED then
        if stageType == StageType.STAGETYPE_REPENTANCE then return 31 end
        if stageType == StageType.STAGETYPE_REPENTANCE_B then return 32 end
        if isAlt and stageType == StageType.STAGETYPE_AFTERBIRTH then return 9 end
        if stageType == StageType.STAGETYPE_ORIGINAL then return 7 end
        return 8
    end

    if stage == LevelStage.STAGE4_1 or stage == LevelStage.STAGE4_2 or stage == LevelStage.STAGE4_GREED then
        if stageType == StageType.STAGETYPE_REPENTANCE then return 33 end
        if isAlt and stageType == StageType.STAGETYPE_AFTERBIRTH then return 12 end
        if stageType == StageType.STAGETYPE_ORIGINAL then return 10 end
        return 11
    end

    if stage == LevelStage.STAGE4_3 then return 13 end
    if stage == LevelStage.STAGE5_GREED then return 15 end
    if stage == LevelStage.STAGE5 then return isAlt and 15 or 14 end
    if stage == LevelStage.STAGE6 then return isAlt and 17 or 16 end
    if stage == LevelStage.STAGE6_GREED then return 16 end
    if stage == LevelStage.STAGE7 then return 25 end
    if stage == LevelStage.STAGE7_GREED then return 25 end
    if stage == LevelStage.STAGE8 then return 35 end
end

-- Picks the sprite variant to use, honoring compat overrides, then special room types, then floor, then a random fallback
---@function
function BOULDER:GetSpriteVariant()
    for _, override in ipairs(BOULDER.SpriteVariantOverrides) do
        local variant = override()
        if variant then return variant end
    end

    local roomType = game:GetRoom():GetType()
    if BOULDER.ROOMTYPE_TO_VARIANT[roomType] then
        return BOULDER.ROOMTYPE_TO_VARIANT[roomType]
    end

    local stageId = BOULDER:GetStageId()
    if stageId and BOULDER.STAGE_TO_VARIANT[stageId] then
        return BOULDER.STAGE_TO_VARIANT[stageId]
    end

    return math.random(1, 26) -- unrecognized stage (Void); rooms there take a random appearance anyway
end

BOULDER.KindChanceHooks = BOULDER.KindChanceHooks or {}

-- Rolls a boulder kind: 1% tinted, 5% golden, the rest normal -- untainted Nehemiah gets +5% tinted and +2.5% golden; hooks and the optional multipliers scale both
---@param player EntityPlayer?
---@param tintedMult number?
---@param goldenMult number?
---@function
function BOULDER:RollKind(player, tintedMult, goldenMult)
    local tintedChance = TINTED_CHANCE
    local goldenChance = GOLDEN_CHANCE
    if player and player:GetPlayerType() == NEHEMIAH_TYPE then
        tintedChance = tintedChance + NEHEMIAH_TINTED_BONUS
        goldenChance = goldenChance + NEHEMIAH_GOLDEN_BONUS
    end
    tintedChance = tintedChance * (tintedMult or 1)
    goldenChance = goldenChance * (goldenMult or 1)
    for _, hook in ipairs(BOULDER.KindChanceHooks) do
        local tMult, gMult = hook(player)
        tintedChance = tintedChance * (tMult or 1)
        goldenChance = goldenChance * (gMult or 1)
    end

    local roll = math.random()
    if roll < tintedChance then
        return BOULDER.KIND_TINTED
    elseif roll < tintedChance + goldenChance then
        return BOULDER.KIND_GOLDEN
    end
    return BOULDER.KIND_NORMAL
end

-- Counts every boulder pickup on the ground, across all 3 kinds
---@function
function BOULDER:CountBoulders()
    local total = 0
    for _, variant in ipairs(BOULDER.ALL_PICKUP_VARIANTS) do
        total = total + Isaac.CountEntities(nil, EntityType.ENTITY_EFFECT, variant)
    end
    return total
end

-- Finds every boulder pickup on the ground, across all 3 kinds, oldest-spawned first
---@function
function BOULDER:FindAllBoulders()
    local all = {}
    for _, variant in ipairs(BOULDER.ALL_PICKUP_VARIANTS) do
        for _, rock in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, variant)) do
            table.insert(all, rock)
        end
    end
    table.sort(all, function(a, b) return a.FrameCount < b.FrameCount end)
    return all
end

-- PickupInit — sets up a freshly spawned ground boulder pickup; kind must match the spawned variant (SpawnBoulder handles this) or falls back to Normal
---@param effect EntityEffect
---@param kind string?
---@function
function BOULDER:PickupInit(effect, kind)
    local data = effect:GetData()
    local sprite = effect:GetSprite()
    local kindData = BOULDER.KIND_DATA[kind] or BOULDER.KIND_DATA[BOULDER.KIND_NORMAL]

    data.POR_BoulderKind = kind or BOULDER.KIND_NORMAL
    data.POR_BoulderSheet = kindSheet(kindData)
    data.POR_SpriteVariant = BOULDER:GetSpriteVariant()

    sprite:ReplaceSpritesheet(0, data.POR_BoulderSheet)
    sprite:LoadGraphics()
    sprite:Play("Appear" .. data.POR_SpriteVariant, true)

end

-- ENTITY_EFFECT is not covered by native room save and restore, so ground boulders track themselves in POR:RoomSave() keyed by ListIndex

-- RegisterPersistence — records a freshly spawned ground boulder into the save data for the current room; ids are text because number keys with gaps do not save cleanly
-- The id counter lives in the room save beside the records, so a continue cannot restart it at 1 and overwrite a saved boulder
---@param effect EntityEffect
---@function
function BOULDER:RegisterPersistence(effect)
    local roomSave = POR:RoomSave()
    if not roomSave then return end

    local nextId = (roomSave.__POR_BoulderNextId or 0) + 1
    local saveId = tostring(nextId)
    roomSave.__POR_BoulderNextId = nextId
    effect:GetData().POR_BoulderSaveId = saveId

    roomSave.__POR_Boulders = roomSave.__POR_Boulders or {}
    roomSave.__POR_Boulders[saveId] = {
        Kind = effect:GetData().POR_BoulderKind,
        X = effect.Position.X,
        Y = effect.Position.Y,
    }
end

-- UnregisterPersistence — clears the save record for a boulder; call right before removing/collecting it, or it'll keep reappearing on room re-entry
---@param effect EntityEffect
---@function
function BOULDER:UnregisterPersistence(effect)
    local data = effect:GetData()
    local saveId = data.POR_BoulderSaveId
    if not saveId then return end

    local roomSave = POR:RoomSave()
    if roomSave and roomSave.__POR_Boulders then
        roomSave.__POR_Boulders[saveId] = nil
    end
end

-- Respawns boulders recorded for the current room, reusing the save id on each record so it clears the same slot
---@function
function BOULDER:RestorePersistentBoulders()
    local roomSave = POR:RoomSave()
    local records = roomSave and roomSave.__POR_Boulders
    if not records then return end

    for saveId, record in pairs(records) do
        local kindData = BOULDER.KIND_DATA[record.Kind] or BOULDER.KIND_DATA[BOULDER.KIND_NORMAL]
        local pos = Vector(record.X, record.Y)

        local boulder = Isaac.Spawn(EntityType.ENTITY_EFFECT, kindData.PickupVariant, 0, pos, Vector.Zero, nil):ToEffect()
        if boulder then
            BOULDER:PickupInit(boulder, record.Kind)
            boulder:GetData().POR_BoulderSaveId = saveId
            boulder:GetSprite():Play("Idle" .. boulder:GetData().POR_SpriteVariant, true)
        end
    end
end

-- SpawnBoulderOfKind — spawns a specific boulder kind at a given position, bypassing RollKind; for callers that supply the odds table themselves (e.g. the Soul of Nehemiah rune effect in runes.lua)
---@param position Vector
---@param player EntityPlayer
---@param kind string
---@function
function BOULDER:SpawnBoulderOfKind(position, player, kind)
    local kindData = BOULDER.KIND_DATA[kind] or BOULDER.KIND_DATA[BOULDER.KIND_NORMAL]

    local boulder = Isaac.Spawn(EntityType.ENTITY_EFFECT, kindData.PickupVariant, 0, position, Vector.Zero, player):ToEffect()
    if not boulder then return end

    BOULDER:PickupInit(boulder, kind)
    BOULDER:RegisterPersistence(boulder)
    return boulder
end

-- SpawnBoulder — rolls a kind (optionally with scaled tinted/golden odds) and spawns the matching boulder pickup effect at a given position
---@param position Vector
---@param player EntityPlayer
---@param tintedMult number?
---@param goldenMult number?
---@function
function BOULDER:SpawnBoulder(position, player, tintedMult, goldenMult)
    return BOULDER:SpawnBoulderOfKind(position, player, BOULDER:RollKind(player, tintedMult, goldenMult))
end

-- Runs each frame on ground boulders: fall -> idle -> collect, plus Beast/Crawlspace gravity
---@param effect EntityEffect
---@function
function BOULDER:PickupUpdate(effect)
    local data = effect:GetData()
    local sprite = effect:GetSprite()

    if data.POR_RockFallingBeast then
        effect.Position = effect.Position + Vector(0, BOULDER_FALL_SPEED_BEAST)
        if effect.Position.Y > game:GetRoom():GetBottomRightPos().Y then
            BOULDER:UnregisterPersistence(effect)
            effect:Remove()
        end
        return
    end

    local appearAnim = "Appear" .. data.POR_SpriteVariant
    local idleAnim = "Idle" .. data.POR_SpriteVariant
    if sprite:IsPlaying(appearAnim) then
        if sprite:IsFinished(appearAnim) then
            sprite:Play(idleAnim, true)
        end
        return -- can't be collected while still falling
    end

    POR.HammerSynergies.PickupUpdate(effect)

    for _, ent in ipairs(Isaac.FindInRadius(effect.Position, effect.Size, EntityPartition.PLAYER)) do
        local player = ent:ToPlayer()
        if player
            and player.Variant == 0
            and not isHoldingOther(player)
            and player:IsExtraAnimationFinished()
            and not player:IsCoopGhost()
            and not player:GetData().POR_HoldingBoulder
        then
            local pData = player:GetData()
            pData.POR_HoldingBoulder = true
            pData.POR_HoldingBoulderSheet = data.POR_BoulderSheet
            pData.POR_HoldingBoulderKind = data.POR_BoulderKind
            pData.POR_HoldingBoulderVariant = data.POR_SpriteVariant -- floor variant rolled on the ground, so the held sprite matches that floor
            player:AnimatePickup(sprite, false, "LiftItem")
            BOULDER:UnregisterPersistence(effect)
            effect:Remove()
            break
        end
    end
end

-- ThrowBoulder — spawns and launches the thrown projectile
---@param player EntityPlayer
---@param direction Vector
---@function
function BOULDER:ThrowBoulder(player, direction)
    direction = direction:Normalized()
    local vel = direction * player.ShotSpeed * 10 * 2.5 -- 10 is the standard tear base speed; 2.5 is boulder-specific weight
    vel = vel + player:GetTearMovementInheritance(vel) * player.ShotSpeed * 1.1

    local spawnPos = player.Position
    if math.abs(direction.X) > math.abs(direction.Y) then
        spawnPos = spawnPos + Vector(0, HORIZONTAL_THROW_HEIGHT_OFFSET) -- raise it off the floor for sideways throws
    end

    local kind = player:GetData().POR_HoldingBoulderKind or BOULDER.KIND_NORMAL
    local boulder = spawnBoulderProjectile(spawnPos, player, kind, player:GetData().POR_HoldingBoulderSheet)
    boulder:GetData().POR_Velocity = vel

    SFXManager():Stop(SoundEffect.SOUND_TEARS_FIRE)
    POR.HammerSynergies.OnThrow(boulder, player)

    return boulder
end

-- Golden boulder impact: bursts into gold dust, turns the enemy to gold (Midas' Touch flag, also freezes it in place), and drops 0-2 coins
---@param enemy Entity
---@param position Vector
---@param player EntityPlayer?
---@function
local function applyGoldenHitEffect(enemy, position, player)
    for _ = 1, GOLD_DUST_COUNT do
        local velAngle = math.random() * 360
        local vel = Vector.FromAngle(velAngle) * (math.random() * 4 + 2)
        Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.GOLD_PARTICLE, 0, position, vel, player)
    end

    enemy:AddEntityFlags(EntityFlag.FLAG_MIDAS_FREEZE)

    local coinMin, coinMax = GOLD_COIN_MIN, GOLD_COIN_MAX
    if not isNehemiahWielder(player) then
        coinMin, coinMax = OUTSIDER_GOLD_COIN_MIN, OUTSIDER_GOLD_COIN_MAX
    end

    local coinCount = math.random(coinMin, coinMax)
    for _ = 1, coinCount do
        local velAngle = math.random() * 360
        local vel = Vector.FromAngle(velAngle) * (math.random() * 6 + 4)
        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COIN, CoinSubType.COIN_PENNY, position, vel, player)
    end
end

BOULDER.TintedPickupSpawners = BOULDER.TintedPickupSpawners or {}
BOULDER.TintedHitHooks = BOULDER.TintedHitHooks or {}
BOULDER.PayoutRepeatHooks = BOULDER.PayoutRepeatHooks or {}

local HUGE_SCALE = 2
local HUGE_DAMAGE = 100
local HUGE_FRAGMENTS = 6
local COMPRESSED_SCALE = 1.6
local COMPRESSED_DAMAGE_MULT = 1.5
local COMPRESSED_COLOR = Color(0.55, 0.5, 0.5, 1, 0, 0, 0)

-- Tinted boulder impact: splits into 0-2 pickups, each randomly a key, bomb, or soul heart; a spawner hook can take a pickup's place
---@param position Vector
---@param player EntityPlayer?
---@function
local function applyTintedHitEffect(position, player)
    local pickupCount, pickupTable = math.random(TINTED_PICKUP_MIN, TINTED_PICKUP_MAX), TINTED_PICKUP_TABLE
    if not isNehemiahWielder(player) then
        pickupCount = math.random() < OUTSIDER_TINTED_CHANCE and 1 or 0
        pickupTable = OUTSIDER_TINTED_TABLE
    end

    for _ = 1, pickupCount do
        local choice = pickupTable[math.random(1, #pickupTable)]
        for _, override in ipairs(BOULDER.TintedPickupOverrides) do
            choice = override(choice, player) or choice
        end
        local velAngle = math.random() * 360
        local vel = Vector.FromAngle(velAngle) * (math.random() * 6 + 4)
        local handled = false
        for _, spawner in ipairs(BOULDER.TintedPickupSpawners) do
            if spawner(choice, position, vel, player) then
                handled = true
                break
            end
        end
        if not handled then
            Isaac.Spawn(EntityType.ENTITY_PICKUP, choice[1], choice[2], position, vel, player)
        end
    end
end

-- Dispatches the on-hit bonus effect for golden/tinted boulders, once plus any extra payouts the repeat hooks grant, then the tinted break hooks once; no-ops for Normal
---@param kind string
---@param enemy Entity?
---@param position Vector
---@param player EntityPlayer?
---@function
function BOULDER:ApplyKindHitEffect(kind, enemy, position, player)
    if kind ~= BOULDER.KIND_GOLDEN and kind ~= BOULDER.KIND_TINTED then return end

    local payouts = 1
    for _, hook in ipairs(BOULDER.PayoutRepeatHooks) do
        payouts = payouts + (hook(kind, player) or 0)
    end

    for _ = 1, payouts do
        if kind == BOULDER.KIND_GOLDEN and enemy then
            applyGoldenHitEffect(enemy, position, player)
        elseif kind == BOULDER.KIND_TINTED then
            applyTintedHitEffect(position, player)
        end
    end

    if kind == BOULDER.KIND_TINTED then
        for _, hook in ipairs(BOULDER.TintedHitHooks) do
            hook(position, player)
        end
    end
end

-- Fires one rock fragment out of a burst; compressed fragments are bigger, darker and hit harder
local function fireFragment(position, player, compressed)
    local velAngle = math.random() * 360
    local vel = Vector.FromAngle(velAngle) * (math.random() * 10 + 6)
    local fragment = player:FireTear(position, vel)

    fragment.CollisionDamage = player.Damage * 0.75 * (compressed and COMPRESSED_DAMAGE_MULT or 1)
    fragment:ChangeVariant(TearVariant.ROCK)
    fragment.FallingSpeed = -8 * (math.random() * 2 - 0.5)
    fragment.FallingAcceleration = 2 + math.random() * 2
    if compressed then
        fragment.Scale = COMPRESSED_SCALE
        fragment.Color = COMPRESSED_COLOR
    end
end

-- Spawns rock fragments (or rock spiders, tinted ones from a tinted stone, for Birthright Nehemiah) and removes the boulder; a huge stone always bursts into compressed fragments
---@param boulder EntityEffect
---@param player EntityPlayer?
---@function
local function burstBoulder(boulder, player)
    SFXManager():Play(SoundEffect.SOUND_HELLBOSS_GROUNDPOUND)

    for _ = 1, DUST_CLOUD_COUNT do
        local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 2)
        local dust = Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.DUST_CLOUD, 0, boulder.Position, vel, player):ToEffect()
        dust.SpriteScale = Vector(0.5, 0.5)
        dust:SetTimeout(20)
    end

    local data = boulder:GetData()
    if player and data.POR_HugeBoulder then
        for _ = 1, POR.HammerSynergies.FragmentCount(player, HUGE_FRAGMENTS) do
            fireFragment(boulder.Position, player, true)
        end
    elseif player and isNehemiahWielder(player) then
        local spiderCount = 0
        if player:GetPlayerType() == NEHEMIAH_TYPE and player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) then
            spiderCount = math.random(0, PROJECTILE_FRAGMENTS)
        end
        local rockCount = POR.HammerSynergies.FragmentCount(player, PROJECTILE_FRAGMENTS - spiderCount)
        local shell = data.POR_BoulderKind == BOULDER.KIND_TINTED and POR.ROCK_SPIDER_TINTED or POR.ROCK_SPIDER_ROCK

        for _ = 1, spiderCount do
            local velAngle = math.random() * 360
            local vel = Vector.FromAngle(velAngle) * (math.random() * 10 + 6)
            POR.SpawnRockSpider(boulder.Position, vel, player, shell)
        end

        for _ = 1, rockCount do
            fireFragment(boulder.Position, player, false)
        end
    end

    boulder:Remove()
end

-- Hits the first vulnerable enemy touching a boulder at a position with the thrown-stone damage and kind effect, then bursts it; true if it hit
local function strikeEnemyAt(boulder, position, player)
    local huge = boulder:GetData().POR_HugeBoulder
    local radius = huge and boulder.Size * HUGE_SCALE or boulder.Size
    for _, ent in ipairs(Isaac.FindInRadius(position, radius, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
            local damage = isNehemiahWielder(player) and PROJECTILE_DAMAGE or PROJECTILE_DAMAGE * OUTSIDER_DAMAGE_MULT
            if huge then damage = HUGE_DAMAGE end
            damage = POR.HammerSynergies.ImpactDamage(player, damage)
            ent:TakeDamage(damage, 0, EntityRef(player), 0)
            POR.HammerSynergies.OnImpact(ent, player, damage)
            BOULDER:ApplyKindHitEffect(boulder:GetData().POR_BoulderKind, ent, boulder.Position, player)
            burstBoulder(boulder, player)
            return true
        end
    end
    return false
end

-- Drops a boulder from the sky, tracking its target until just before it lands, then strikes whatever is under it like a thrown stone
updateFallingBoulder = function(boulder, data, player)
    local target = data.POR_FallTarget
    if target and target:Exists() and data.POR_FallHeight > FALL_STOP_FOLLOW_HEIGHT then
        boulder.Position = target.Position
    end

    data.POR_FallSpeed = data.POR_FallSpeed + FALL_ACCELERATION
    data.POR_FallHeight = math.max(0, data.POR_FallHeight - data.POR_FallSpeed)
    boulder.SpriteOffset = Vector(0, -data.POR_FallHeight)

    if data.POR_FallHeight > 0 then return end
    game:ShakeScreen(4)
    if not strikeEnemyAt(boulder, boulder.Position, player) then burstBoulder(boulder, player) end
end

-- Spawns a stone projectile of a kind at a position, dressed in that kind's art and the current floor's look
spawnBoulderProjectile = function(position, player, kind, sheet)
    local kindData = BOULDER.KIND_DATA[kind] or BOULDER.KIND_DATA[BOULDER.KIND_NORMAL]
    local boulder = Isaac.Spawn(EntityType.ENTITY_EFFECT, kindData.ProjectileVariant, 0, position, Vector.Zero, player):ToEffect()
    boulder.Velocity = Vector.Zero

    local data = boulder:GetData()
    data.POR_BoulderSpawner = EntityRef(player)
    data.POR_SpriteVariant = BOULDER:GetSpriteVariant()
    data.POR_BoulderKind = kind

    local sprite = boulder:GetSprite()
    sprite:ReplaceSpritesheet(0, sheet or kindSheet(kindData))
    sprite:LoadGraphics()
    sprite:Play("Idle" .. data.POR_SpriteVariant, true)
    return boulder
end

-- Drops a stone of the given kind out of the sky onto a spot, striking like a thrown stone on landing; a huge stone is twice the size and hits far harder
function BOULDER:DropBoulderAt(position, player, kind, huge)
    local boulder = spawnBoulderProjectile(position, player, kind)
    local data = boulder:GetData()
    if huge then
        data.POR_HugeBoulder = true
        boulder.SpriteScale = Vector(HUGE_SCALE, HUGE_SCALE)
    end
    data.POR_FallHeight = FALL_START_HEIGHT
    data.POR_FallSpeed = FALL_START_SPEED
    boulder.SpriteOffset = Vector(0, -FALL_START_HEIGHT)
    return boulder
end

-- Drops a stone of the given kind out of the sky onto a target it follows until just before landing, for items that rain rocks such as Crushing Anxiety
function BOULDER:DropBoulderOn(target, player, kind, huge)
    local boulder = BOULDER:DropBoulderAt(target.Position, player, kind, huge)
    boulder:GetData().POR_FallTarget = target
    return boulder
end

-- ProjectileUpdate — runs every frame on thrown boulders; manual movement and collision
---@param boulder EntityEffect
---@function
function BOULDER:ProjectileUpdate(boulder)
    boulder.Velocity = Vector.Zero -- movement below is fully manual

    local data = boulder:GetData()
    local ref = data.POR_BoulderSpawner
    local player = ref and ref.Entity and ref.Entity:ToPlayer()
    local room = game:GetRoom()
    if data.POR_FallHeight then
        updateFallingBoulder(boulder, data, player)
        return
    end
    POR.HammerSynergies.ProjectileUpdate(boulder, player)
    local vel = data.POR_Velocity or Vector.Zero
    local newPos = boulder.Position + vel

    if room:GetGridCollisionAtPos(newPos) ~= GridCollisionClass.COLLISION_NONE then
        burstBoulder(boulder, player)
        return
    end

    if strikeEnemyAt(boulder, newPos, player) then return end

    boulder.Position = newPos
end

-- BuildHeldSprite — builds the carried-boulder overlay sprite; variant selects Idle1..Idle27 (per-floor look, matching the AppearN crop columns) or nil for the plain "Idle"
---@param sheet string
---@param variant number?
---@return Sprite
---@function
function BOULDER:BuildHeldSprite(sheet, variant)
    local sprite = Sprite()
    sprite:Load("gfx/rock_pickup.anm2", false)
    sprite:ReplaceSpritesheet(0, sheet)
    sprite:LoadGraphics()
    sprite:Play(variant and ("Idle" .. variant) or "Idle", true)
    return sprite
end

-- RestoreHeldBoulderVisual — re-triggers the carry animation on room load (the logical state survives unaided; only the extra-animation overlay needs restarting)
---@param player EntityPlayer
---@function
function BOULDER:RestoreHeldBoulderVisual(player)
    local pData = player:GetData()
    if not pData.POR_HoldingBoulder then return end
    player:AnimatePickup(BOULDER:BuildHeldSprite(pData.POR_HoldingBoulderSheet, pData.POR_HoldingBoulderVariant), false, "LiftItem")
    pData.POR_BoulderFrameCount = 1
end

-- SaveHeldBoulders — records every held boulder in the run save by player number, just before the run exits
---@function
function BOULDER:SaveHeldBoulders()
    local runSave = POR:RunSave()
    if not runSave then return end

    runSave.__POR_HeldBoulders = {}
    for i = 0, game:GetNumPlayers() - 1 do
        local pData = Isaac.GetPlayer(i):GetData()
        if pData.POR_HoldingBoulder then
            runSave.__POR_HeldBoulders[tostring(i)] = {
                Kind = pData.POR_HoldingBoulderKind,
                Sheet = pData.POR_HoldingBoulderSheet,
                Variant = pData.POR_HoldingBoulderVariant,
            }
        end
    end
end

-- RestoreHeldBoulders — puts saved boulders back in the same hands when a run continues
---@param isContinued boolean
---@function
function BOULDER:RestoreHeldBoulders(isContinued)
    local runSave = isContinued and POR:RunSave()
    if not runSave or not runSave.__POR_HeldBoulders then return end

    for i = 0, game:GetNumPlayers() - 1 do
        local record = runSave.__POR_HeldBoulders[tostring(i)]
        if record then
            local player = Isaac.GetPlayer(i)
            local pData = player:GetData()
            pData.POR_HoldingBoulder = true
            pData.POR_HoldingBoulderKind = record.Kind
            pData.POR_HoldingBoulderSheet = record.Sheet
            pData.POR_HoldingBoulderVariant = record.Variant
            BOULDER:RestoreHeldBoulderVisual(player)
        end
    end
    runSave.__POR_HeldBoulders = nil
end

-- PutDown — sets the held boulder back on the floor as a pickup
---@param player EntityPlayer
---@function
function BOULDER:PutDown(player)
    local pData = player:GetData()
    BOULDER:SpawnBoulderOfKind(player.Position, player, pData.POR_HoldingBoulderKind)
    pData.POR_HoldingBoulder = false
    pData.POR_BoulderFrameCount = 0
    pData.POR_BoulderRelift = nil
end

-- PostPlayerUpdate — handles throw-on-shoot, re-playing the carry animation, and letting go when something else is lifted
---@param player EntityPlayer
---@function
function BOULDER:PostPlayerUpdate(player)
    local pData = player:GetData()
    if not pData.POR_BoulderFrameCount then pData.POR_BoulderFrameCount = 0 end
    if pData.POR_HoldingBoulder and isHoldingOther(player) then BOULDER:PutDown(player) end

    if pData.POR_HoldingBoulder then
        local isShooting = not isBodyWaiting(player) and player:GetShootingJoystick():Length() > 1e-3

        if isShooting then
            if pData.POR_BoulderFrameCount > 9 then
                BOULDER:ThrowBoulder(player, player:GetShootingJoystick():Normalized())
                player:AnimatePickup(Sprite(), false, "HideItem")
                pData.POR_HoldingBoulder = false
                pData.POR_BoulderFrameCount = 0
                pData.POR_BoulderRelift = nil
            end
        else
            for _, chest in ipairs(Isaac.FindInRadius(player.Position, 10, EntityPartition.PICKUP)) do
                if chest.Variant == PickupVariant.PICKUP_BIGCHEST then
                    pData.POR_HoldingBoulder = false
                end
            end

            local relift = pData.POR_BoulderRelift and not player:GetSprite():IsPlaying("Hit")
            if relift or player:IsExtraAnimationFinished() then -- re-play the hold animation each time the previous one ends
                player:AnimatePickup(BOULDER:BuildHeldSprite(pData.POR_HoldingBoulderSheet, pData.POR_HoldingBoulderVariant), false, "LiftItem")
                pData.POR_BoulderFrameCount = 1
                pData.POR_BoulderRelift = nil
            end
        end

        pData.POR_BoulderFrameCount = pData.POR_BoulderFrameCount + 1
    end
end

-- StopHolding — makes the player drop the held boulder
---@param player EntityPlayer
---@param playHideAnim boolean?  if true, also plays the HideItem animation
---@function
function BOULDER:StopHolding(player, playHideAnim)
    local pData = player:GetData()
    if pData.POR_HoldingBoulder then
        if playHideAnim then
            player:AnimatePickup(Sprite(), false, "HideItem")
        else
            player:StopExtraAnimation()
        end
        pData.POR_HoldingBoulder = false
        pData.POR_BoulderFrameCount = 0
        pData.POR_BoulderRelift = nil
    end
end

-- Marks a hurt boulder carrier so the carry sprite the hit wiped gets put back once the hit animation ends
---@param entity Entity
---@function
function BOULDER:OnPlayerDamaged(entity)
    local player = entity:ToPlayer()
    if player and player:GetData().POR_HoldingBoulder then
        player:GetData().POR_BoulderRelift = true
    end
end

-- Sets a held boulder down when an item that fills the hands is used
local function setDownForItem(player, playHideAnim)
    if not player:GetData().POR_HoldingBoulder then return end
    BOULDER:PutDown(player)
    if playHideAnim then
        player:AnimatePickup(Sprite(), false, "HideItem")
    else
        player:StopExtraAnimation()
    end
end

-- Exposed on POR for item use callbacks registered in nehemiahscripts/callbacks.lua
POR.stopHoldingRock = function(_, _, _, player) setDownForItem(player) end
POR.stopHoldingHideAnim = function(_, _, _, player) setDownForItem(player, true) end

-- HideRocksOnTrapdoor — drops all held boulders when any player enters a trapdoor
---@function
function BOULDER:HideRocksOnTrapdoor()
    local enteringTrapdoor = POR:ForEachPlayer(function(player)
        local sprite = player:GetSprite()
        return (sprite:IsPlaying("Trapdoor") or sprite:IsPlaying("LightTravel")) and player.ControlsEnabled == false
    end)

    if enteringTrapdoor then
        POR:ForEachPlayer(function(player) BOULDER:StopHolding(player, true) end)
    end
end

-- BedSleptCheck — reserved for future home-stage sprite reset logic; left unregistered until it has a body (hook MC_PRE_PICKUP_COLLISION, PICKUP_BED)
---@function
function BOULDER:BedSleptCheck(bed, player)
end

return BOULDER