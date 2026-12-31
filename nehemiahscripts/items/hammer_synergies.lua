-- Synergies between Nehemiah's Hammer and vanilla items; each one needs the hammer and the paired item on the same player

local game = POR.game

local SYNERGY = {}
POR.HammerSynergies = SYNERGY

local HAMMER_ID = POR.Items.NEHEMIAHS_HAMMER

local HAMMER_DAMAGE_MULT = 3
local SMALL_ROCK_FRAGMENT_MULT = 2
local SMALL_ROCK_ROOM_STONES = 3
local FLAT_STONE_SPEED_MULT = 0.6
local FLAT_STONE_SKIP_FRAMES = 10
local FLAT_STONE_SKIP_HEIGHT = 14
local FLAT_STONE_SPLASH_RADIUS = 50
local FLAT_STONE_SPLASH_MULT = 0.25
local LODESTONE_RADIUS = 140
local LODESTONE_PULL = 0.8
local LODESTONE_BOSS_PULL = 0.3
local TOOTH_DAMAGE_MULT = 1.25
local TOOTH_BLEED_BASE = 0.10
local TOOTH_BLEED_MAX = 0.80
local TOOTH_BLEED_LUCK_CAP = 8
local TOOTH_BLEED_FRAMES = 150
local TOMB_OLD_CHEST_CHANCE = 0.33
local TOMB_MATCH_RADIUS = 40
local KIN_SPIDERS_MAX = 2
local ROCK_BOTTOM_DOOR_RANGE = 80

local DAMAGE_MULTIPLIER_ITEMS = {
    { CollectibleType.COLLECTIBLE_SACRED_HEART, 2.3 },
    { CollectibleType.COLLECTIBLE_POLYPHEMUS, 2 },
    { CollectibleType.COLLECTIBLE_EVES_MASCARA, 2 },
    { CollectibleType.COLLECTIBLE_IMMACULATE_HEART, 1.2 },
    { CollectibleType.COLLECTIBLE_ODD_MUSHROOM_THIN, 0.9 },
    { CollectibleType.COLLECTIBLE_20_20, 0.8 },
    { CollectibleType.COLLECTIBLE_ALMOND_MILK, 0.3 },
    { CollectibleType.COLLECTIBLE_SOY_MILK, 0.2 },
}
local SHARED_MUSHROOM_MULT = 1.5

local tintedBreaks = {}

-- True when the player holds both the hammer and the paired item
local function holds(player, item)
    return player ~= nil and player:HasCollectible(HAMMER_ID) and player:HasCollectible(item)
end

-- First player holding both the hammer and the paired item, if any
local function firstHolder(item)
    for i = 0, game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if holds(player, item) then return player end
    end
    return nil
end

-- True if the player carries Nehemiah's Hammer or Nehemiah's Chisel
function SYNERGY.HoldsHammerOrChisel(player)
    return player ~= nil and (player:HasCollectible(HAMMER_ID) or player:HasCollectible(POR.Items.NEHEMIAHS_CHISEL))
end

-- First player carrying Nehemiah's Hammer or Nehemiah's Chisel, or nil
function SYNERGY.FirstHammerOrChiselHolder()
    for i = 0, game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if SYNERGY.HoldsHammerOrChisel(player) then return player end
    end
    return nil
end

-- Isaac's damage multiplier from the vanilla items known to multiply damage and from Nehemiah's own 1.15x; Cricket's Head and Magic Mushroom share one 1.5x
function SYNERGY.DamageMultiplier(player)
    local mult = 1
    if player:GetPlayerType() == POR.PlayerTypes.NEHEMIAH then mult = POR.NehemiahDamageMult end
    for _, entry in ipairs(DAMAGE_MULTIPLIER_ITEMS) do
        if player:HasCollectible(entry[1]) then mult = mult * entry[2] end
    end
    if player:HasCollectible(CollectibleType.COLLECTIBLE_CRICKETS_HEAD) or player:HasCollectible(CollectibleType.COLLECTIBLE_MAGIC_MUSHROOM) then
        mult = mult * SHARED_MUSHROOM_MULT
    end
    return mult
end

-- Damage of one hammer hit: 3x Isaac's Damage, times his damage multiplier
function SYNERGY.HammerSwingDamage(player)
    return player.Damage * HAMMER_DAMAGE_MULT * SYNERGY.DamageMultiplier(player)
end

-- Keeper's Kin: 0-2 blue spiders from the first enemy each swing hits
function SYNERGY.OnHammerHit(player, enemy)
    if not holds(player, CollectibleType.COLLECTIBLE_KEEPERS_KIN) then return end
    for _ = 1, math.random(0, KIN_SPIDERS_MAX) do
        player:AddBlueSpider(enemy.Position)
    end
end

-- True when a swing should also break walls into stones
function SYNERGY.HasRockBottom(player)
    return holds(player, CollectibleType.COLLECTIBLE_ROCK_BOTTOM)
end

-- Rock Bottom: a swing next to a hidden secret or super secret door breaks it open, through the custom door gate where it applies
function SYNERGY.BreakSecretDoors(player)
    local room = game:GetRoom()
    for slot = DoorSlot.NO_DOOR_SLOT + 1, DoorSlot.NUM_DOOR_SLOTS - 1 do
        local door = room:GetDoor(slot)
        if door and not door:IsOpen()
            and (door.TargetRoomType == RoomType.ROOM_SECRET or door.TargetRoomType == RoomType.ROOM_SUPERSECRET)
            and player.Position:Distance(door.Position) < ROCK_BOTTOM_DOOR_RANGE
        then
            POR.SecretDoor.ForceOpen(door, player)
        end
    end
end

-- Small Rock: thrown stones burst into twice as many rocks
function SYNERGY.FragmentCount(player, count)
    if holds(player, CollectibleType.COLLECTIBLE_SMALL_ROCK) then return count * SMALL_ROCK_FRAGMENT_MULT end
    return count
end

-- True if the room still has a standing rock of any kind
local function roomHasRocks(room)
    for idx = 0, room:GetGridSize() - 1 do
        local grid = room:GetGridEntity(idx)
        if grid and grid:ToRock() and grid.CollisionClass ~= GridCollisionClass.COLLISION_NONE then return true end
    end
    return false
end

-- Small Rock: the first visit to a room without rocks drops 3 stones in it
function SYNERGY.OnNewRoom()
    local room = game:GetRoom()
    if not room:IsFirstVisit() then return end

    local player = firstHolder(CollectibleType.COLLECTIBLE_SMALL_ROCK)
    if not player or roomHasRocks(room) then return end

    for _ = 1, SMALL_ROCK_ROOM_STONES do
        POR.ROCKTABLE:SpawnBoulder(POR:FindFreeRockPosition(POR:GetRandomRoomTile()), player)
    end
end

-- Pulls enemies near a stone towards it, bosses more weakly
local function pullEnemies(position)
    for _, ent in ipairs(Isaac.FindInRadius(position, LODESTONE_RADIUS, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
            local strength = ent:IsBoss() and LODESTONE_BOSS_PULL or LODESTONE_PULL
            ent:AddVelocity((position - ent.Position):Resized(strength))
        end
    end
end

-- Marks a freshly thrown stone with the synergies its thrower carries; Flat Stone also slows it down
function SYNERGY.OnThrow(boulder, player)
    local data = boulder:GetData()
    data.POR_Lodestone = holds(player, CollectibleType.COLLECTIBLE_LODESTONE)
    if holds(player, CollectibleType.COLLECTIBLE_FLAT_STONE) then
        data.POR_Velocity = data.POR_Velocity * FLAT_STONE_SPEED_MULT
        data.POR_FlatSkip = 0
    end
end

-- Flat Stone hop: splashes 25% of Isaac's Damage around the stone each time it touches down
local function skipSplash(boulder, player)
    for _, ent in ipairs(Isaac.FindInRadius(boulder.Position, FLAT_STONE_SPLASH_RADIUS, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
            ent:TakeDamage(player.Damage * FLAT_STONE_SPLASH_MULT, 0, EntityRef(player), 0)
        end
    end
    local splash = Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.DUST_CLOUD, 0, boulder.Position, Vector.Zero, player):ToEffect()
    splash.SpriteScale = Vector(0.4, 0.4)
    splash:SetTimeout(12)
    SFXManager():Play(SoundEffect.SOUND_STONE_IMPACT, 0.5)
end

-- Runs each frame on a thrown stone: Flat Stone skipping and Lodestone pull
function SYNERGY.ProjectileUpdate(boulder, player)
    local data = boulder:GetData()
    if data.POR_Lodestone then pullEnemies(boulder.Position) end

    if data.POR_FlatSkip and player then
        data.POR_FlatSkip = data.POR_FlatSkip + 1
        local phase = (data.POR_FlatSkip % FLAT_STONE_SKIP_FRAMES) / FLAT_STONE_SKIP_FRAMES
        boulder.SpriteOffset = Vector(0, -math.sin(phase * math.pi) * FLAT_STONE_SKIP_HEIGHT)
        if data.POR_FlatSkip % FLAT_STONE_SKIP_FRAMES == 0 then skipSplash(boulder, player) end
    end
end

-- Lodestone: stones lying on the floor pull enemies in while anyone holds the pair
function SYNERGY.PickupUpdate(effect)
    if firstHolder(CollectibleType.COLLECTIBLE_LODESTONE) then pullEnemies(effect.Position) end
end

SYNERGY.ImpactDamageMultipliers = SYNERGY.ImpactDamageMultipliers or {}

-- Tooth and Nail: thrown stones hit 1.25x harder, multiplied with any multiplier a compat file adds
function SYNERGY.ImpactDamage(player, damage)
    if holds(player, CollectibleType.COLLECTIBLE_TOOTH_AND_NAIL) then damage = damage * TOOTH_DAMAGE_MULT end
    for _, multiplier in ipairs(SYNERGY.ImpactDamageMultipliers) do
        damage = damage * multiplier(player)
    end
    return damage
end

SYNERGY.ImpactHooks = SYNERGY.ImpactHooks or {}

-- Runs every on-hit effect a compat file adds, given the enemy, the thrower and the damage the stone dealt
local function runImpactHooks(enemy, player, damage)
    for _, hook in ipairs(SYNERGY.ImpactHooks) do hook(enemy, player, damage) end
end

-- Tooth and Nail: a stone hit makes the enemy bleed, 10% at 0 Luck rising evenly to 80% at 8 Luck; compat on-hit effects run after
function SYNERGY.OnImpact(enemy, player, damage)
    runImpactHooks(enemy, player, damage)
    if not holds(player, CollectibleType.COLLECTIBLE_TOOTH_AND_NAIL) then return end
    local luck = math.max(0, math.min(player.Luck, TOOTH_BLEED_LUCK_CAP))
    local chance = TOOTH_BLEED_BASE + (TOOTH_BLEED_MAX - TOOTH_BLEED_BASE) * luck / TOOTH_BLEED_LUCK_CAP
    local npc = enemy:ToNPC()
    if npc and npc.AddBleeding and math.random() < chance then
        npc:AddBleeding(EntityRef(player), TOOTH_BLEED_FRAMES)
    end
end

-- Isaac's Tomb: remembers where a tinted rock broke this frame, so a gold chest from it can be swapped
function SYNERGY.OnRockDestroyed(_, rock, gridType)
    if gridType ~= GridEntityType.GRID_ROCKT and gridType ~= GridEntityType.GRID_ROCK_SS then return end
    if not firstHolder(CollectibleType.COLLECTIBLE_ISAACS_TOMB) then return end
    table.insert(tintedBreaks, { Position = rock.Position, Frame = game:GetFrameCount() })
end

-- Isaac's Tomb: a gold chest from a tinted rock has a 33% chance to become an old chest
function SYNERGY.OnLockedChestInit(_, pickup)
    local frame = game:GetFrameCount()
    for i = #tintedBreaks, 1, -1 do
        local record = tintedBreaks[i]
        if frame - record.Frame > 1 then
            table.remove(tintedBreaks, i)
        elseif pickup.Position:Distance(record.Position) < TOMB_MATCH_RADIUS then
            table.remove(tintedBreaks, i)
            if math.random() < TOMB_OLD_CHEST_CHANCE then
                pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_OLDCHEST, 0, true, true, false)
            end
            return
        end
    end
end

-- Forgets tinted rock breaks from the previous room
function SYNERGY.ClearTintedBreaks()
    tintedBreaks = {}
end

return SYNERGY
