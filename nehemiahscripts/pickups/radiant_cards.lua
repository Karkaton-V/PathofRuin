local game = POR.game

local RADIANT_CARDS = {}
POR.RadiantCards = RADIANT_CARDS

-- Card ids, looked up by the "hud" attribute in pocketitems.xml
RADIANT_CARDS.FOOL_ID       = POR.Cards.RADIANT_FOOL
RADIANT_CARDS.MAGICIAN_ID   = POR.Cards.RADIANT_MAGICIAN
RADIANT_CARDS.PRIESTESS_ID  = POR.Cards.RADIANT_HIGH_PRIESTESS
RADIANT_CARDS.EMPRESS_ID    = POR.Cards.RADIANT_EMPRESS
RADIANT_CARDS.EMPEROR_ID    = POR.Cards.RADIANT_EMPEROR
RADIANT_CARDS.HIEROPHANT_ID = POR.Cards.RADIANT_HIEROPHANT
RADIANT_CARDS.LOVERS_ID     = POR.Cards.RADIANT_LOVERS
RADIANT_CARDS.CHARIOT_ID    = POR.Cards.RADIANT_CHARIOT
RADIANT_CARDS.JUSTICE_ID    = POR.Cards.RADIANT_JUSTICE
RADIANT_CARDS.HERMIT_ID     = POR.Cards.RADIANT_HERMIT
RADIANT_CARDS.FORTUNE_ID    = POR.Cards.RADIANT_WHEEL_OF_FORTUNE
RADIANT_CARDS.STRENGTH_ID   = POR.Cards.RADIANT_STRENGTH
RADIANT_CARDS.HANGED_ID     = POR.Cards.RADIANT_HANGED_MAN
RADIANT_CARDS.DEATH_ID      = POR.Cards.RADIANT_DEATH
RADIANT_CARDS.TEMPERANCE_ID = POR.Cards.RADIANT_TEMPERANCE
RADIANT_CARDS.DEVIL_ID      = POR.Cards.RADIANT_DEVIL
RADIANT_CARDS.TOWER_ID      = POR.Cards.RADIANT_TOWER
RADIANT_CARDS.STAR_ID       = POR.Cards.RADIANT_STAR
RADIANT_CARDS.MOON_ID       = POR.Cards.RADIANT_MOON
RADIANT_CARDS.SUN_ID        = POR.Cards.RADIANT_SUN
RADIANT_CARDS.JUDGEMENT_ID  = POR.Cards.RADIANT_JUDGEMENT
RADIANT_CARDS.WORLD_ID      = POR.Cards.RADIANT_WORLD

--#region Custom card pickups, shared by every custom card (other_cards.lua and runes.lua load after this file and use these)

-- Re-applies the HUD icon for a card from ui_cardfronts.anm2, in case the native hud= link desyncs
function POR.SetCardFront(cardId, animName)
    if not cardId or cardId == 0 then return end
    local cardConfig = Isaac.GetItemConfig():GetCard(cardId)
    if not cardConfig or not cardConfig.ModdedCardFront then return end
    cardConfig.ModdedCardFront:Load("gfx/ui_cardfronts.anm2", true)
    cardConfig.ModdedCardFront:Play(animName, true)
end

-- Card id -> world-pickup anm2; custom cards have no entities2.xml entries, so the sprite is set by hand
local CARD_PICKUP_ANM2 = {}

function POR.RegisterCardPickupSprite(cardId, anm2)
    if cardId and cardId ~= 0 then CARD_PICKUP_ANM2[cardId] = anm2 end
end

-- Loads the sprite and restores collision physics manually, since dynamically-assigned CardType ids never match an entities2.xml entry and would otherwise get zeroed walk-through collision
local function initCardPickup(pickup, anm2)
    pickup:GetSprite():Load(anm2, true)
    pickup:GetSprite():Play("Appear", true)

    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_ALL
    pickup.GridCollisionClass = EntityGridCollisionClass.GRIDCOLL_GROUND
    pickup:SetSize(12, pickup.SizeMulti, 24)
    pickup.Friction = 1
    pickup.Mass = 3

    pickup:GetData().POR_CardInitialized = true
end

function POR.CardPickupInit(_, pickup)
    local anm2 = CARD_PICKUP_ANM2[pickup.SubType]
    if anm2 then initCardPickup(pickup, anm2) end
end

-- Falls back to initializing here too (SubType isn't always set yet on MC_POST_PICKUP_INIT), then handles Appear -> looping Idle
function POR.CardPickupUpdate(_, pickup)
    local anm2 = CARD_PICKUP_ANM2[pickup.SubType]
    if not anm2 then return end

    if not pickup:GetData().POR_CardInitialized then
        initCardPickup(pickup, anm2)
        return
    end

    local sprite = pickup:GetSprite()
    if sprite:IsPlaying("Appear") and sprite:IsFinished("Appear") then
        sprite:Play("Idle", true)
    end
end

-- Plays the Collect flourish the moment the player touches the card
function POR.CardPickupCollide(_, pickup, collider)
    if not CARD_PICKUP_ANM2[pickup.SubType] then return end
    if not collider:ToPlayer() then return end
    if pickup:GetData().POR_CardCollectAnimPlayed then return end

    pickup:GetData().POR_CardCollectAnimPlayed = true
    pickup:GetSprite():Play("Collect", true)
end

-- Custom announcer lines, played the way the game plays its own card and rune announcers; a card listed here should have no announcer= in pocketitems.xml
local CARD_ANNOUNCERS = {
    [POR.Cards.RADIANT_SUN]      = POR.Sounds.ANNOUNCER_THE_SUN,
    [POR.Cards.KING_OF_CLUBS]    = POR.Sounds.ANNOUNCER_KING_OF_CLUBS,
    [POR.Cards.JACK_OF_DIAMONDS] = POR.Sounds.ANNOUNCER_JACK_OF_DIAMONDS,
    [POR.Cards.SOUL_OF_NEHEMIAH] = POR.Sounds.ANNOUNCER_SOUL_OF_NEHEMIAH,
}
local ANNOUNCER_DELAY_FRAMES = 30 -- ~1 second after use, roughly where the game's own announcer speaks; tune to taste
local ANNOUNCER_RANDOM_CHANCE = 0.5 -- how often the line plays when the Announcer Voice option is set to Random

-- Follows the Announcer Voice option (Random / Off / Always) and skips silent uses such as USE_NOANNOUNCER
local function shouldAnnounce(useFlags)
    if useFlags and useFlags & UseFlag.USE_NOANNOUNCER ~= 0 then return false end

    local mode = Options.AnnouncerVoiceMode
    if mode == 1 then return false end -- Off
    if mode == 2 then return true end -- Always
    return math.random() < ANNOUNCER_RANDOM_CHANCE -- Random
end

function POR.PlayCardAnnouncer(_, card, player, useFlags)
    local sound = CARD_ANNOUNCERS[card]
    if not sound or sound <= 0 or not shouldAnnounce(useFlags) then return end

    POR.scrum_master_schedule.Schedule(ANNOUNCER_DELAY_FRAMES, function()
        SFXManager():Play(sound)
    end)
end

--#endregion

local SetCardFront = POR.SetCardFront

SetCardFront(RADIANT_CARDS.FOOL_ID, "FFool")
SetCardFront(RADIANT_CARDS.MAGICIAN_ID, "FMagician")
SetCardFront(RADIANT_CARDS.PRIESTESS_ID, "FHighPriestess")
SetCardFront(RADIANT_CARDS.EMPRESS_ID, "FEmpress")
SetCardFront(RADIANT_CARDS.EMPEROR_ID, "FEmperor")
SetCardFront(RADIANT_CARDS.HIEROPHANT_ID, "FHierophant")
SetCardFront(RADIANT_CARDS.LOVERS_ID, "FLovers")
SetCardFront(RADIANT_CARDS.CHARIOT_ID, "FChariot")
SetCardFront(RADIANT_CARDS.JUSTICE_ID, "FJustice")
SetCardFront(RADIANT_CARDS.HERMIT_ID, "FHermit")
SetCardFront(RADIANT_CARDS.FORTUNE_ID, "FWheelOfFortune")
SetCardFront(RADIANT_CARDS.STRENGTH_ID, "FStrength")
SetCardFront(RADIANT_CARDS.HANGED_ID, "FHangedMan")
SetCardFront(RADIANT_CARDS.DEATH_ID, "FDeath")
SetCardFront(RADIANT_CARDS.TEMPERANCE_ID, "FTemperance")
SetCardFront(RADIANT_CARDS.DEVIL_ID, "FDevil")
SetCardFront(RADIANT_CARDS.TOWER_ID, "FTower")
SetCardFront(RADIANT_CARDS.STAR_ID, "FStar")
SetCardFront(RADIANT_CARDS.MOON_ID, "FMoon")
SetCardFront(RADIANT_CARDS.SUN_ID, "FSun")
SetCardFront(RADIANT_CARDS.JUDGEMENT_ID, "FJudgement")
SetCardFront(RADIANT_CARDS.WORLD_ID, "FWorld")

local JUSTICE_PICKUPS = {
    { PickupVariant.PICKUP_BOMB, BombSubType.BOMB_DOUBLEPACK },
    { PickupVariant.PICKUP_KEY, KeySubType.KEY_DOUBLEPACK },
    { PickupVariant.PICKUP_COIN, CoinSubType.COIN_DOUBLEPACK },
    { PickupVariant.PICKUP_HEART, HeartSubType.HEART_DOUBLEPACK },
}

-- Temporary-item flags are mirrored into the run save, since GetData() is wiped by exit-and-continue and the granted items would otherwise never be taken back
local function setTempFlag(player, key, value)
    player:GetData()[key] = value or nil
    local save = POR:RunSave(player)
    if save then save[key] = value or nil end
end

-- True if the flag is set in either place, so a continued run still clears items granted before it was saved
local function hasTempFlag(player, key)
    if player:GetData()[key] then return true end
    local save = POR:RunSave(player)
    return save ~= nil and save[key] == true
end

local TELEPORT_PRIORITY = {
    RoomType.ROOM_MINIBOSS,  -- MiniBoss Room
    RoomType.ROOM_CHALLENGE, -- Challenge Room
    RoomType.ROOM_SACRIFICE, -- Sacrifice Room
    RoomType.ROOM_CURSE,     -- Cursed Room
}

-- Forget Me Now, then Removes Curses
function RADIANT_CARDS:Fool(player)
    player:UseActiveItem(CollectibleType.COLLECTIBLE_FORGET_ME_NOW, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)

    local level = game:GetLevel()
    level:RemoveCurses(level:GetCurses() & ~LevelCurse.CURSE_OF_LABYRINTH)
end

local MAGICIAN_CACHE_FLAGS = CacheFlag.CACHE_RANGE | CacheFlag.CACHE_FIREDELAY

-- Gives Continuum, doubles range, and triples tears; all removed on room/floor change
function RADIANT_CARDS:Magician(player)
    player:AddCollectible(CollectibleType.COLLECTIBLE_CONTINUUM, 0, false)
    setTempFlag(player, "POR_MagicianActive", true)
    player:AddCacheFlags(MAGICIAN_CACHE_FLAGS, true)
    player:EvaluateItems()
end

-- Applies the Magician range/tears bonus while active
function RADIANT_CARDS.MagicianCache(player, cacheFlag)
    if not player:GetData().POR_MagicianActive then return end

    if cacheFlag == CacheFlag.CACHE_RANGE then
        player.TearRange = player.TearRange * 2
    elseif cacheFlag == CacheFlag.CACHE_FIREDELAY then
        player.MaxFireDelay = player.MaxFireDelay / 3
    end
end

-- Clears the Magician Continuum, range, and tears bonus
function RADIANT_CARDS.ClearMagician(player)
    if hasTempFlag(player, "POR_MagicianActive") then
        setTempFlag(player, "POR_MagicianActive", false)
        player:RemoveCollectible(CollectibleType.COLLECTIBLE_CONTINUUM)
        player:AddCacheFlags(MAGICIAN_CACHE_FLAGS, true)
        player:EvaluateItems()
    end
end

-- Summons Mom's Hand in a top corner of the room
function RADIANT_CARDS:Priestess(player)
    local room = game:GetRoom()
    local useLeft = math.random() < 0.5
    local cornerX = useLeft and room:GetTopLeftPos().X or room:GetBottomRightPos().X
    local insetX = useLeft and 60 or -60
    local pos = Vector(cornerX + insetX, room:GetTopLeftPos().Y + 60)

    Isaac.Spawn(213, 0, 0, pos, Vector.Zero, player)
end

-- Gives Abaddon, removed on room/floor change
function RADIANT_CARDS:Empress(player)
    player:AddCollectible(CollectibleType.COLLECTIBLE_ABADDON, 0, false)
    setTempFlag(player, "POR_EmpressActive", true)
end

-- Clears the Empress Abaddon
function RADIANT_CARDS.ClearEmpress(player)
    if hasTempFlag(player, "POR_EmpressActive") then
        setTempFlag(player, "POR_EmpressActive", false)
        player:RemoveCollectible(CollectibleType.COLLECTIBLE_ABADDON)
    end
end

-- Teleports to the first Boss Challenge, Challenge, Sacrifice, or Cursed Room found
function RADIANT_CARDS:Emperor(player)
    local rooms = game:GetLevel():GetRooms()

    for _, roomType in ipairs(TELEPORT_PRIORITY) do
        for i = 0, #rooms - 1 do
            local roomDesc = rooms:Get(i)
            if roomDesc.GridIndex ~= -1 and roomDesc.Data and roomDesc.Data.Type == roomType then
                game:StartRoomTransition(roomDesc.SafeGridIndex, Direction.NO_DIRECTION, RoomTransitionAnim.TELEPORT)
                return
            end
        end
    end
end

-- Spawns 2 Gold Hearts around Isaac, offset to either side rather than directly on top of him
function RADIANT_CARDS:Hierophant(player)
    local room = game:GetRoom()

    for i = 1, 2 do
        local angle = (i - 1) * 180 + math.random() * 60 - 30
        local offset = Vector.FromAngle(angle) * 40
        local pos = room:FindFreePickupSpawnPosition(player.Position + offset, 40)
        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, HeartSubType.HEART_GOLDEN, pos, Vector.Zero, player)
    end
end
-- Mimics Yum Heart, then spawns The Heart item pedestal nearby
function RADIANT_CARDS:Lovers(player)
    player:UseActiveItem(CollectibleType.COLLECTIBLE_YUM_HEART, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)

    local room = game:GetRoom()
    local pos = room:FindFreePickupSpawnPosition(player.Position, 40)
    Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, CollectibleType.COLLECTIBLE_HEART, pos, Vector.Zero, player)
end
-- Gives Leo (without the costume) and Mars for the room; pre-grant SpriteScale is snapshotted and force-restored since the Leo size boost isn't a costume layer
function RADIANT_CARDS:Chariot(player)
    local pData = player:GetData()
    pData.POR_ChariotBaseScale = player.SpriteScale

    player:AddCollectible(CollectibleType.COLLECTIBLE_LEO, 0, false)
    player:AddCollectible(CollectibleType.COLLECTIBLE_MARS, 0, false)
    player:TryRemoveCollectibleCostume(CollectibleType.COLLECTIBLE_LEO, false)
    setTempFlag(player, "POR_ChariotActive", true)
end

-- Defensively keeps the Leo costume suppressed and the size increase reverted each tick, in case either reapplies unprompted
function RADIANT_CARDS.ChariotSuppressCostume(player)
    local pData = player:GetData()
    if pData.POR_ChariotActive then
        player:TryRemoveCollectibleCostume(CollectibleType.COLLECTIBLE_LEO, false)
        if pData.POR_ChariotBaseScale then
            player.SpriteScale = pData.POR_ChariotBaseScale
        end
    end
end

-- Clears the Chariot Leo and Mars
function RADIANT_CARDS.ClearChariot(player)
    if hasTempFlag(player, "POR_ChariotActive") then
        setTempFlag(player, "POR_ChariotActive", false)
        player:GetData().POR_ChariotBaseScale = nil
        player:RemoveCollectible(CollectibleType.COLLECTIBLE_LEO)
        player:RemoveCollectible(CollectibleType.COLLECTIBLE_MARS)
    end
end
-- Spawns a Bomb, Key, Coin, and Heart Doublepack spread around Isaac
function RADIANT_CARDS:Justice(player)
    local room = game:GetRoom()

    for i, pickupData in ipairs(JUSTICE_PICKUPS) do
        local angle = (i - 1) * 90 + math.random() * 30 - 15
        local offset = Vector.FromAngle(angle) * 40
        local pos = room:FindFreePickupSpawnPosition(player.Position + offset, 40)
        Isaac.Spawn(EntityType.ENTITY_PICKUP, pickupData[1], pickupData[2], pos, Vector.Zero, player)
    end
end
-- Summons a trapdoor to the Member Card (secret) shop
function RADIANT_CARDS:Hermit(player)
    game:GetRoom():TrySpawnSecretShop(true)
end
-- Spawns a Crane Game below Isaac
function RADIANT_CARDS:Fortune(player)
    local room = game:GetRoom()
    local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 40), 40)
    Isaac.Spawn(EntityType.ENTITY_SLOT, SlotVariant.CRANE_GAME, 0, pos, Vector.Zero, player)
end
-- Mimics Mega Mush
function RADIANT_CARDS:Strength(player)
    player:UseActiveItem(CollectibleType.COLLECTIBLE_MEGA_MUSH, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
end
-- Mimics Keeper's Box 3 times, 5 frames apart
function RADIANT_CARDS:Hanged(player)
    for i = 0, 2 do
        POR.scrum_master_schedule.Schedule(i * 5, function()
            if player and player:Exists() then
                player:UseActiveItem(CollectibleType.COLLECTIBLE_KEEPERS_BOX, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
            end
        end)
    end
end
RADIANT_CARDS.DeathItems = {
    CollectibleType.COLLECTIBLE_DEATHS_LIST,
    CollectibleType.COLLECTIBLE_DEATHS_TOUCH,
}

-- Gives every Death! item (Death's List, Death's Touch and any compat adds), removed on room/level change
function RADIANT_CARDS:Death(player)
    for _, item in ipairs(RADIANT_CARDS.DeathItems) do
        if item and item > 0 then player:AddCollectible(item, 0, false) end
    end
    setTempFlag(player, "POR_DeathActive", true)
end

-- Clears every Death! item
function RADIANT_CARDS.ClearDeath(player)
    if hasTempFlag(player, "POR_DeathActive") then
        setTempFlag(player, "POR_DeathActive", false)
        for _, item in ipairs(RADIANT_CARDS.DeathItems) do
            if item and item > 0 then player:RemoveCollectible(item) end
        end
    end
end
-- Spawns a Confessional below Isaac
function RADIANT_CARDS:Temperance(player)
    local room = game:GetRoom()
    local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 40), 40)
    Isaac.Spawn(EntityType.ENTITY_SLOT, SlotVariant.CONFESSIONAL, 0, pos, Vector.Zero, player)
end
-- Mimics Lemegeton 3 times, 5 frames apart
function RADIANT_CARDS:Devil(player)
    for i = 0, 2 do
        POR.scrum_master_schedule.Schedule(i * 5, function()
            if player and player:Exists() then
                player:UseActiveItem(CollectibleType.COLLECTIBLE_LEMEGETON, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
            end
        end)
    end
end
-- Spawns 3 live Giga Bombs at random positions in the room
function RADIANT_CARDS:Tower(player)
    for _ = 1, 3 do
        local pos = POR:GetRandomRoomTile()
        Isaac.Spawn(4, 17, 0, pos, Vector.Zero, player)
    end
end
-- Teleports to the Planetarium
function RADIANT_CARDS:Star(player)
    Isaac.ExecuteCommand("goto s.planetarium.0")
end
-- Force-opens the door to the Super Secret Room, then teleports there
function RADIANT_CARDS:Moon(player)
    local room = game:GetRoom()
    for slot = DoorSlot.NO_DOOR_SLOT + 1, DoorSlot.NUM_DOOR_SLOTS - 1 do
        local door = room:GetDoor(slot)
        if door and door.TargetRoomType == RoomType.ROOM_SUPERSECRET then
            door:Open()
        end
    end

    local rooms = game:GetLevel():GetRooms()
    for i = 0, #rooms - 1 do
        local roomDesc = rooms:Get(i)
        if roomDesc.GridIndex ~= -1 and roomDesc.Data and roomDesc.Data.Type == RoomType.ROOM_SUPERSECRET then
            game:StartRoomTransition(roomDesc.SafeGridIndex, Direction.NO_DIRECTION, RoomTransitionAnim.TELEPORT)
            return
        end
    end
end
-- +2 soul hearts, reveals the map, clears Lost/Blind, and gives Star of Bethlehem for the floor
function RADIANT_CARDS:Sun(player)
    player:AddSoulHearts(4) -- 1 unit = half a heart

    local level = game:GetLevel()
    local rooms = level:GetRooms()
    for i = 0, #rooms - 1 do
        local roomDesc = rooms:Get(i)
        if roomDesc.GridIndex ~= -1 then
            roomDesc.DisplayFlags = 0xFFFF
        end
    end

    level:RemoveCurses(level:GetCurses() & (LevelCurse.CURSE_OF_THE_LOST | LevelCurse.CURSE_OF_BLIND))

    player:AddCollectible(CollectibleType.COLLECTIBLE_STAR_OF_BETHLEHEM, 0, false)
    setTempFlag(player, "POR_SunActive", true)
end

-- Clears Star of Bethlehem at the start of the next level
function RADIANT_CARDS.ClearSun(player)
    if hasTempFlag(player, "POR_SunActive") then
        setTempFlag(player, "POR_SunActive", false)
        player:RemoveCollectible(CollectibleType.COLLECTIBLE_STAR_OF_BETHLEHEM)
    end
end
-- Spawns a Battery Bum, with a 5% chance to spawn a Rotten Beggar instead
function RADIANT_CARDS:Judgement(player)
    local room = game:GetRoom()
    local pos = room:FindFreePickupSpawnPosition(player.Position, 40)

    local variant = 13 -- Battery Bum
    if math.random() < 0.05 then
        variant = 18 -- Rotten Beggar
    end

    Isaac.Spawn(6, variant, 0, pos, Vector.Zero, player)
end
-- Force opens all doors in the room and spawns an unlocked trapdoor south of Isaac
function RADIANT_CARDS:World(player)
    local room = game:GetRoom()

    for slot = DoorSlot.NO_DOOR_SLOT + 1, DoorSlot.NUM_DOOR_SLOTS - 1 do
        local door = room:GetDoor(slot)
        if door then
            door:Open()
        end
    end

    local pos = player.Position + Vector(0, 80)
    Isaac.GridSpawn(GridEntityType.GRID_TRAPDOOR, 0, pos, true)
end

-- Maps each card id to the handler function
local CARD_HANDLERS = {
    [RADIANT_CARDS.FOOL_ID]       = RADIANT_CARDS.Fool,
    [RADIANT_CARDS.MAGICIAN_ID]   = RADIANT_CARDS.Magician,
    [RADIANT_CARDS.PRIESTESS_ID]  = RADIANT_CARDS.Priestess,
    [RADIANT_CARDS.EMPRESS_ID]    = RADIANT_CARDS.Empress,
    [RADIANT_CARDS.EMPEROR_ID]    = RADIANT_CARDS.Emperor,
    [RADIANT_CARDS.HIEROPHANT_ID] = RADIANT_CARDS.Hierophant,
    [RADIANT_CARDS.LOVERS_ID]     = RADIANT_CARDS.Lovers,
    [RADIANT_CARDS.CHARIOT_ID]    = RADIANT_CARDS.Chariot,
    [RADIANT_CARDS.JUSTICE_ID]    = RADIANT_CARDS.Justice,
    [RADIANT_CARDS.HERMIT_ID]     = RADIANT_CARDS.Hermit,
    [RADIANT_CARDS.FORTUNE_ID]    = RADIANT_CARDS.Fortune,
    [RADIANT_CARDS.STRENGTH_ID]   = RADIANT_CARDS.Strength,
    [RADIANT_CARDS.HANGED_ID]     = RADIANT_CARDS.Hanged,
    [RADIANT_CARDS.DEATH_ID]      = RADIANT_CARDS.Death,
    [RADIANT_CARDS.TEMPERANCE_ID] = RADIANT_CARDS.Temperance,
    [RADIANT_CARDS.DEVIL_ID]      = RADIANT_CARDS.Devil,
    [RADIANT_CARDS.TOWER_ID]      = RADIANT_CARDS.Tower,
    [RADIANT_CARDS.STAR_ID]       = RADIANT_CARDS.Star,
    [RADIANT_CARDS.MOON_ID]       = RADIANT_CARDS.Moon,
    [RADIANT_CARDS.SUN_ID]        = RADIANT_CARDS.Sun,
    [RADIANT_CARDS.JUDGEMENT_ID]  = RADIANT_CARDS.Judgement,
    [RADIANT_CARDS.WORLD_ID]      = RADIANT_CARDS.World,
}

POR.CardHandlerReplacements = POR.CardHandlerReplacements or {}

-- True when another file, such as the Tarot Cloth synergies, has already handled the card in place of its own effect
function POR.CardHandlerReplaced(card, player)
    for _, replace in ipairs(POR.CardHandlerReplacements) do
        if replace(card, player) then return true end
    end
    return false
end

-- Dispatches to the effect stub for the matching card on use
function RADIANT_CARDS.UseCard(card, player)
    local handler = CARD_HANDLERS[card]
    if handler and not POR.CardHandlerReplaced(card, player) then
        handler(RADIANT_CARDS, player)
    end
end

-- Clears all room-scoped card buffs
function RADIANT_CARDS.ClearRoomBuffs(player)
    RADIANT_CARDS.ClearMagician(player)
    RADIANT_CARDS.ClearEmpress(player)
    RADIANT_CARDS.ClearChariot(player)
    RADIANT_CARDS.ClearDeath(player)
end

for _, id in ipairs({
    RADIANT_CARDS.FOOL_ID, RADIANT_CARDS.MAGICIAN_ID, RADIANT_CARDS.PRIESTESS_ID, RADIANT_CARDS.EMPRESS_ID,
    RADIANT_CARDS.EMPEROR_ID, RADIANT_CARDS.HIEROPHANT_ID, RADIANT_CARDS.LOVERS_ID, RADIANT_CARDS.CHARIOT_ID,
    RADIANT_CARDS.JUSTICE_ID, RADIANT_CARDS.HERMIT_ID, RADIANT_CARDS.FORTUNE_ID, RADIANT_CARDS.STRENGTH_ID,
    RADIANT_CARDS.HANGED_ID, RADIANT_CARDS.DEATH_ID, RADIANT_CARDS.TEMPERANCE_ID, RADIANT_CARDS.DEVIL_ID,
    RADIANT_CARDS.TOWER_ID, RADIANT_CARDS.STAR_ID, RADIANT_CARDS.MOON_ID, RADIANT_CARDS.SUN_ID,
    RADIANT_CARDS.JUDGEMENT_ID, RADIANT_CARDS.WORLD_ID,
}) do
    POR.RegisterCardPickupSprite(id, "gfx/radiant_cards.anm2")
end

function RADIANT_CARDS.OnUseCard(_, card, player)
    RADIANT_CARDS.UseCard(card, player)
end

function RADIANT_CARDS.OnEvaluateCache(_, player, cacheFlag)
    RADIANT_CARDS.MagicianCache(player, cacheFlag)
end

function RADIANT_CARDS.OnPlayerUpdate(_, player)
    RADIANT_CARDS.ChariotSuppressCostume(player)
end

function RADIANT_CARDS.OnNewRoom()
    POR:ForEachPlayer(RADIANT_CARDS.ClearRoomBuffs)
end

function RADIANT_CARDS.OnNewLevel()
    POR:ForEachPlayer(RADIANT_CARDS.ClearRoomBuffs)
    POR:ForEachPlayer(RADIANT_CARDS.ClearSun)
end

return RADIANT_CARDS