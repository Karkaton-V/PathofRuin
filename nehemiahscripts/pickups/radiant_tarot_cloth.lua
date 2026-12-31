local game = POR.game

local TAROT_CLOTH = {}
POR.RadiantTarotCloth = TAROT_CLOTH

local CARDS = POR.Cards
local SILENT_USE = UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED

local FLOOR_GROUP = "POR_CLOTH_FLOOR"
local ROOM_GROUP = "POR_CLOTH_ROOM"
local MUSH_GROUP = "POR_CLOTH_MUSH"
local DREAM_GROUP = "POR_CLOTH_DREAM"

local BOSS_CHALLENGE_SUBTYPE = 1
local STAIRWAY_LADDER_SUBTYPE = 1
local WOODEN_NICKEL_USES = 10
local WOODEN_NICKEL_GAP = 4
local BLACK_LOCUSTS = 5
local EXTRA_GIGA_BOMBS = 2
local BROKEN_HEARTS = 3
local MISPRINTED_JUSTICE_CHESTS = 4
local DREAM_CATCHER_LINGER = 30
local MUSH_START_GRACE = 30

local labyrinthBlocked = false
local dreamCatcherPending = false
local zodiacPending = false

-- True if the player holds Tarot Cloth
local function hasCloth(player)
    return player:HasCollectible(CollectibleType.COLLECTIBLE_TAROT_CLOTH)
end

-- Spawns a pickup on a free spot next to the player
local function spawnNear(player, variant, subType)
    local pos = game:GetRoom():FindFreePickupSpawnPosition(player.Position, 40)
    return Isaac.Spawn(EntityType.ENTITY_PICKUP, variant, subType, pos, Vector.Zero, player)
end

-- Re-evaluates every stat and familiar after an innate item comes or goes
local function refreshItems(player)
    player:AddCacheFlags(CacheFlag.CACHE_ALL)
    player:EvaluateItems()
end

-- Grants an item with no pedestal until its group is cleared
local function grantInnate(player, item, group, costume)
    player:AddInnateCollectible(item, 1, group, -1, costume)
    refreshItems(player)
end

-- Takes back every item granted under a group
local function clearInnate(player, group)
    player:ClearInnateItemGroup(group)
    refreshItems(player)
end

-- Fool!: lifts Curse of the Labyrinth, including on the floor Forget Me Now rebuilds, and lends Dream Catcher for that floor change
function TAROT_CLOTH.Fool(player)
    labyrinthBlocked = true
    game:GetLevel():RemoveCurses(LevelCurse.CURSE_OF_LABYRINTH)
    dreamCatcherPending = true
    grantInnate(player, CollectibleType.COLLECTIBLE_DREAM_CATCHER, DREAM_GROUP, false)
end

-- Magician!: boomerang tears for as long as the card's room buff lasts
function TAROT_CLOTH.Magician(player)
    player:GetData().POR_ClothBoomerang = true
    player:AddCacheFlags(CacheFlag.CACHE_TEARFLAG)
    player:EvaluateItems()
end

-- Priestess!: Night Light for the floor, then Curse of Darkness laid on after it
function TAROT_CLOTH.Priestess(player)
    grantInnate(player, CollectibleType.COLLECTIBLE_NIGHT_LIGHT, FLOOR_GROUP, true)
    game:GetLevel():AddCurse(LevelCurse.CURSE_OF_DARKNESS, false)
end

-- Empress!: Lil' Abaddon for the floor
function TAROT_CLOTH.Empress(player)
    grantInnate(player, CollectibleType.COLLECTIBLE_LIL_ABADDON, FLOOR_GROUP, true)
end

-- Emperor!: the Boss Challenge Room goes ahead of the card's own teleport order; false lets the card's order run when the floor has none
function TAROT_CLOTH.Emperor(player)
    local rooms = game:GetLevel():GetRooms()
    for i = 0, #rooms - 1 do
        local desc = rooms:Get(i)
        local data = desc.Data
        if desc.GridIndex ~= -1 and data and data.Type == RoomType.ROOM_CHALLENGE and data.Subtype == BOSS_CHALLENGE_SUBTYPE then
            game:StartRoomTransition(desc.SafeGridIndex, Direction.NO_DIRECTION, RoomTransitionAnim.TELEPORT)
            return true
        end
    end
    return false
end

-- Hierophant!: one more Gold Heart
function TAROT_CLOTH.Hierophant(player)
    spawnNear(player, PickupVariant.PICKUP_HEART, HeartSubType.HEART_GOLDEN)
end

-- Lovers!: Hypercoagulation for the room
function TAROT_CLOTH.Lovers(player)
    grantInnate(player, CollectibleType.COLLECTIBLE_HYPERCOAGULATION, ROOM_GROUP, true)
end

-- Chariot!: drops Callus
function TAROT_CLOTH.Chariot(player)
    spawnNear(player, PickupVariant.PICKUP_TRINKET, TrinketType.TRINKET_CALLUS)
end

-- Justice!: a Mega Battery
function TAROT_CLOTH.Justice(player)
    spawnNear(player, PickupVariant.PICKUP_LIL_BATTERY, BatterySubType.BATTERY_MEGA)
end

-- Hermit!: The Stairway's ladder to the angel shop in place of the Member Card trapdoor
function TAROT_CLOTH.Hermit(player)
    local pos = game:GetRoom():FindFreePickupSpawnPosition(player.Position + Vector(0, 40), 40)
    Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.TALL_LADDER, STAIRWAY_LADDER_SUBTYPE, pos, Vector.Zero, player)
    return true
end

-- Fortune!: a Nickel
function TAROT_CLOTH.Fortune(player)
    spawnNear(player, PickupVariant.PICKUP_COIN, CoinSubType.COIN_NICKEL)
end

-- Strength!: Bloody Gust for as long as the Mega Mush form lasts
function TAROT_CLOTH.Strength(player)
    local pData = player:GetData()
    pData.POR_ClothMushFrame = game:GetFrameCount()
    pData.POR_ClothMushSeen = false
    grantInnate(player, CollectibleType.COLLECTIBLE_BLOODY_GUST, MUSH_GROUP, false)
end

-- Takes Bloody Gust back once the Mega Mush form ends
function TAROT_CLOTH.WatchMegaMush(player)
    local pData = player:GetData()
    if not pData.POR_ClothMushFrame then return end

    if player:GetEffects():HasCollectibleEffect(CollectibleType.COLLECTIBLE_MEGA_MUSH) then
        pData.POR_ClothMushSeen = true
        return
    end
    if not pData.POR_ClothMushSeen and game:GetFrameCount() - pData.POR_ClothMushFrame < MUSH_START_GRACE then return end

    pData.POR_ClothMushFrame = nil
    pData.POR_ClothMushSeen = nil
    clearInnate(player, MUSH_GROUP)
end

-- Hanged Man!: Wooden Nickel 10 times in quick succession
function TAROT_CLOTH.Hanged(player)
    for i = 0, WOODEN_NICKEL_USES - 1 do
        POR.scrum_master_schedule.Schedule(i * WOODEN_NICKEL_GAP, function()
            if player and player:Exists() then
                player:UseActiveItem(CollectibleType.COLLECTIBLE_WOODEN_NICKEL, SILENT_USE)
            end
        end)
    end
end

-- Death!: 5 black Locusts of Death
function TAROT_CLOTH.Death(player)
    for _ = 1, BLACK_LOCUSTS do
        Isaac.Spawn(EntityType.ENTITY_FAMILIAR, FamiliarVariant.BLUE_FLY, LocustSubtypes.LOCUST_OF_DEATH, player.Position, Vector.Zero, player)
    end
end

-- Temperance!: 3 Broken Hearts
function TAROT_CLOTH.Temperance(player)
    player:AddBrokenHearts(BROKEN_HEARTS)
end

-- Devil!: a Vengeful Spirit wisp
function TAROT_CLOTH.Devil(player)
    player:AddWisp(CollectibleType.COLLECTIBLE_VENGEFUL_SPIRIT, player.Position)
end

-- Tower!: 2 more live Giga Bombs
function TAROT_CLOTH.Tower(player)
    for _ = 1, EXTRA_GIGA_BOMBS do
        Isaac.Spawn(EntityType.ENTITY_BOMB, BombVariant.BOMB_GIGA, 0, POR:GetRandomRoomTile(), Vector.Zero, player)
    end
end

-- Stars!: marks the planetarium the card sends Isaac to, so Zodiac is offered there on arrival
function TAROT_CLOTH.Star(player)
    zodiacPending = true
end

-- Puts Zodiac beside the room's items as a take-one choice, or alone when the room has none
local function offerZodiac()
    local items = {}
    for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE)) do
        if ent.SubType == CollectibleType.COLLECTIBLE_ZODIAC then return end
        if ent.SubType ~= 0 then table.insert(items, ent:ToPickup()) end
    end

    local room = game:GetRoom()
    local anchor = items[1] and items[1].Position + Vector(80, 0) or room:GetCenterPos()
    local pos = room:FindFreePickupSpawnPosition(anchor, 0, true)
    local zodiac = Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, CollectibleType.COLLECTIBLE_ZODIAC, pos, Vector.Zero, nil):ToPickup()
    game:GetItemPool():RemoveCollectible(CollectibleType.COLLECTIBLE_ZODIAC)
    if #items == 0 then return end

    local optionsIndex = zodiac:SetNewOptionsPickupIndex()
    for _, item in ipairs(items) do item.OptionsPickupIndex = optionsIndex end
end

-- Moon!: turns the Super Secret Room into the Super Secret Shop and teleports there; false lets the card's plain teleport run if that fails
function TAROT_CLOTH.Moon(player)
    local rooms = game:GetLevel():GetRooms()
    for i = 0, #rooms - 1 do
        local desc = rooms:Get(i)
        if desc.GridIndex ~= -1 and desc.Data and desc.Data.Type == RoomType.ROOM_SUPERSECRET then
            return POR.TurnRoomIntoSecretShop(player, desc.SafeGridIndex, RoomTransitionAnim.TELEPORT)
        end
    end
    return false
end

-- Sun!: full red health and every curse lifted but the Labyrinth
function TAROT_CLOTH.Sun(player)
    player:AddHearts(player:GetEffectiveMaxHearts())
    local level = game:GetLevel()
    level:RemoveCurses(level:GetCurses() & ~LevelCurse.CURSE_OF_LABYRINTH)
end

-- Judgement!: a Rotten Beggar every time
function TAROT_CLOTH.Judgement(player)
    local pos = game:GetRoom():FindFreePickupSpawnPosition(player.Position, 40)
    Isaac.Spawn(EntityType.ENTITY_SLOT, SlotVariant.ROTTEN_BEGGAR, 0, pos, Vector.Zero, player)
end

-- World!: Stop Watch for the room
function TAROT_CLOTH.World(player)
    grantInnate(player, CollectibleType.COLLECTIBLE_STOP_WATCH, ROOM_GROUP, false)
end

-- Misprinted Hierophant!: one more Cement Heart
function TAROT_CLOTH.MisprintedHierophant(player)
    spawnNear(player, PickupVariant.PICKUP_HEART, POR.CementHeart.SUBTYPE_SINGLE)
end

-- Misprinted Justice!: always 4 chests, in place of the card's 2-4
function TAROT_CLOTH.MisprintedJustice(player)
    POR.OtherCards.MisprintedJustice(POR.OtherCards, player, MISPRINTED_JUSTICE_CHESTS)
    return true
end

-- Synergies that run on top of the card's own effect
local EXTRAS = {
    [CARDS.RADIANT_FOOL]             = TAROT_CLOTH.Fool,
    [CARDS.RADIANT_MAGICIAN]         = TAROT_CLOTH.Magician,
    [CARDS.RADIANT_HIGH_PRIESTESS]   = TAROT_CLOTH.Priestess,
    [CARDS.RADIANT_EMPRESS]          = TAROT_CLOTH.Empress,
    [CARDS.RADIANT_HIEROPHANT]       = TAROT_CLOTH.Hierophant,
    [CARDS.RADIANT_LOVERS]           = TAROT_CLOTH.Lovers,
    [CARDS.RADIANT_CHARIOT]          = TAROT_CLOTH.Chariot,
    [CARDS.RADIANT_JUSTICE]          = TAROT_CLOTH.Justice,
    [CARDS.RADIANT_WHEEL_OF_FORTUNE] = TAROT_CLOTH.Fortune,
    [CARDS.RADIANT_STRENGTH]         = TAROT_CLOTH.Strength,
    [CARDS.RADIANT_HANGED_MAN]       = TAROT_CLOTH.Hanged,
    [CARDS.RADIANT_DEATH]            = TAROT_CLOTH.Death,
    [CARDS.RADIANT_TEMPERANCE]       = TAROT_CLOTH.Temperance,
    [CARDS.RADIANT_DEVIL]            = TAROT_CLOTH.Devil,
    [CARDS.RADIANT_TOWER]            = TAROT_CLOTH.Tower,
    [CARDS.RADIANT_STAR]             = TAROT_CLOTH.Star,
    [CARDS.RADIANT_SUN]              = TAROT_CLOTH.Sun,
    [CARDS.RADIANT_JUDGEMENT]        = TAROT_CLOTH.Judgement,
    [CARDS.RADIANT_WORLD]            = TAROT_CLOTH.World,
    [CARDS.MISPRINTED_HIEROPHANT]    = TAROT_CLOTH.MisprintedHierophant,
}

-- Synergies that stand in for the card's own effect when they return true
local REPLACEMENTS = {
    [CARDS.RADIANT_EMPEROR]    = TAROT_CLOTH.Emperor,
    [CARDS.RADIANT_HERMIT]     = TAROT_CLOTH.Hermit,
    [CARDS.RADIANT_MOON]       = TAROT_CLOTH.Moon,
    [CARDS.MISPRINTED_JUSTICE] = TAROT_CLOTH.MisprintedJustice,
}

-- Asked by the card handlers before they run; true means Tarot Cloth already handled the card
function TAROT_CLOTH.ReplaceCard(card, player)
    local replace = REPLACEMENTS[card]
    return replace ~= nil and hasCloth(player) and replace(player) == true
end

-- Runs a card's extra Tarot Cloth effect after the card's own
function TAROT_CLOTH.OnUseCard(_, card, player)
    local extra = EXTRAS[card]
    if extra and hasCloth(player) then extra(player) end
end

-- Adds the Magician! boomerang tears while they are active
function TAROT_CLOTH.OnEvaluateCache(_, player, cacheFlag)
    if cacheFlag == CacheFlag.CACHE_TEARFLAG and player:GetData().POR_ClothBoomerang then
        player.TearFlags = player.TearFlags | TearFlags.TEAR_BOOMERANG
    end
end

-- Keeps the Strength! Bloody Gust in step with the Mega Mush form
function TAROT_CLOTH.OnPlayerUpdate(_, player)
    TAROT_CLOTH.WatchMegaMush(player)
end

-- Ends the room synergies for one player
local function clearRoomSynergies(player)
    clearInnate(player, ROOM_GROUP)
    if player:GetData().POR_ClothBoomerang then
        player:GetData().POR_ClothBoomerang = nil
        player:AddCacheFlags(CacheFlag.CACHE_TEARFLAG)
        player:EvaluateItems()
    end
end

-- Ends the room synergies and offers Zodiac on arriving from Stars!
function TAROT_CLOTH.OnNewRoom()
    POR:ForEachPlayer(clearRoomSynergies)
    if zodiacPending then
        zodiacPending = false
        offerZodiac()
    end
end

-- Ends the floor synergies before the next floor is built
function TAROT_CLOTH.OnLevelInit()
    POR:ForEachPlayer(function(player) clearInnate(player, FLOOR_GROUP) end)
end

-- Lets the Labyrinth back in after the Fool! floor, and takes Dream Catcher back once its floor change has played out
function TAROT_CLOTH.OnNewLevel()
    labyrinthBlocked = false
    if not dreamCatcherPending then return end

    dreamCatcherPending = false
    POR.scrum_master_schedule.Schedule(DREAM_CATCHER_LINGER, function()
        POR:ForEachPlayer(function(player) clearInnate(player, DREAM_GROUP) end)
    end)
end

-- Keeps Curse of the Labyrinth off the floor Fool! rebuilds
function TAROT_CLOTH.OnCurseEval(_, curses)
    if labyrinthBlocked then return curses & ~LevelCurse.CURSE_OF_LABYRINTH end
end

return TAROT_CLOTH
