-- Compat with Revelations; every function checks the REVEL global when it runs, so load order does not matter and each one no-ops when the mod is absent

local REVELATIONS_COMPAT = {}
POR.RevelationsCompat = REVELATIONS_COMPAT

local NEHEMIAH_TYPE = POR.PlayerTypes.NEHEMIAH
local SOUL_CHARACTER_COUNT = 9
local SOUL_HAIR_ANM2 = "gfx/characters/nehemiah_addon.anm2"
local SOUL_SPEED = 6
local GEODE_SPIDER_CHANCE = 0.15
local GEODE_PICKUP_RADIUS = 40
local GEODE_PICKUP_AGE = 2
local MIRROR_BOMB_SPIDERS = 3
local MIRROR_BOMB_FETUS_ODDS = 11
local CURSED_GRAIL_CHANCE = 0.15
local CURSED_GRAIL_FULL = 6
local ARCHAEOLOGY_CHANCE = 0.3

-- The id of a Revelations item or trinket entry, or nil when Revelations or the entry is missing
local function revId(key)
    local entry = REVEL and REVEL.ITEM and REVEL.ITEM[key]
    return entry and entry.id
end

-- True if the player carries the Revelations collectible
local function hasRev(player, key)
    local id = revId(key)
    return id ~= nil and id > 0 and player:HasCollectible(id)
end

-- Death Mask joins the items XIII - Death! hands out and takes back, once every mod has loaded
function REVELATIONS_COMPAT.Register()
    local deathMask = revId("DEATH_MASK")
    if deathMask and deathMask > 0 then
        table.insert(POR.RadiantCards.DeathItems, deathMask)
    end
end

-- True if another of the player's souls already took Nehemiah's form
local function playerHasNehemiahSoul(player, soul)
    local souls = REVEL.GetData(player).souls or {}
    for _, other in ipairs(souls) do
        local otherEntity = other.Entity or other
        if GetPtrHash(otherEntity) ~= GetPtrHash(soul) then
            local soulData = REVEL.GetData(otherEntity).WanderingSoul
            if soulData and soulData.Character == NEHEMIAH_TYPE then return true end
        end
    end
    return false
end

-- Wandering Soul: on its first update a new soul has an equal share with the vanilla nine of taking Nehemiah's form instead
function REVELATIONS_COMPAT.WanderingSoulNehemiah(_, soul)
    local soulEnt = REVEL and REVEL.ENT and REVEL.ENT.SOUL
    if not soulEnt or soul.Type ~= soulEnt.id or soul.Variant ~= soulEnt.variant then return end
    local data = REVEL.GetData(soul)
    local soulData = data.WanderingSoul
    if not soulData or data.POR_SoulRolled then return end
    data.POR_SoulRolled = true

    local player = soulData.Player
    if not player or math.random(1, SOUL_CHARACTER_COUNT + 1) ~= 1 or playerHasNehemiahSoul(player, soul) then return end

    soulData.Character = NEHEMIAH_TYPE
    soulData.Speed = SOUL_SPEED
    soulData.HairSprite = Sprite()
    soulData.HairOffset = Vector(0, 13.5)
    soulData.HairSprite.Color = Color(1, 1, 1, 0.9, 0, 0, 0)
    soulData.HairSprite:Load(SOUL_HAIR_ANM2, true)
    soulData.HairSprite:SetFrame("HeadDown", 0)
end

-- Mirror Bombs in the Super Secret Shop: it reflects a secret room, but the spiders come out as rock blue spiders, each as likely to be tinted or Fool's Gold as a Nehemiah stone is tinted or golden
function REVELATIONS_COMPAT.MirrorBombSecretShop(_, bomb)
    if not REVEL or not bomb:IsDead() or not POR.InSecretShop() then return end
    local data = REVEL.GetData(bomb)
    local player = data.__player
    if not player or data.POR_MirrorSpidersDone or not hasRev(player, "MIRROR_BOMBS") then return end
    data.POR_MirrorSpidersDone = true

    if bomb.IsFetus and math.random(MIRROR_BOMB_FETUS_ODDS) ~= 1 then return end
    local shards = 0
    if REVEL.GetCollectibleSum then
        shards = REVEL.GetCollectibleSum(revId("MIRROR") or 0) + REVEL.GetCollectibleSum(revId("MIRROR2") or 0)
    end
    for _ = 1, MIRROR_BOMB_SPIDERS + 2 * shards do
        local kind = POR.ROCKTABLE:RollKind(player)
        local shell = POR.ROCK_SPIDER_ROCK
        if kind == POR.ROCKTABLE.KIND_TINTED then
            shell = POR.ROCK_SPIDER_TINTED
        elseif kind == POR.ROCKTABLE.KIND_GOLDEN then
            shell = POR.ROCK_SPIDER_GOLD
        end
        local vel = RandomVector() * (math.random() * 4 + 2)
        POR.SpawnRockSpider(bomb.Position, vel, player, shell)
    end
end

-- First player carrying Geode alongside the Hammer or Chisel, or nil
local function geodeHolder()
    for i = 0, POR.game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if POR.HammerSynergies.HoldsHammerOrChisel(player) and hasRev(player, "GEODE") then return player end
    end
    return nil
end

-- Spawns the friendly Tinted Rock Blue Spider that a Geode roll puts in a pickup's place
local function spawnGeodeSpider(position, velocity, player)
    POR.SpawnRockSpider(position, velocity, player, POR.ROCK_SPIDER_TINTED)
end

-- Geode + tinted stone: each pickup the stone drops has a 15% chance to be a Tinted Rock Blue Spider instead
function REVELATIONS_COMPAT.GeodeTintedStonePickup(choice, position, velocity, player)
    if not REVEL or not POR.HammerSynergies.HoldsHammerOrChisel(player) or not hasRev(player, "GEODE") then return false end
    if math.random() >= GEODE_SPIDER_CHANCE then return false end
    spawnGeodeSpider(position, velocity, player)
    return true
end

-- Geode + tinted rock: a frame after the rock breaks, each fresh pickup it dropped has a 15% chance to become a Tinted Rock Blue Spider
function REVELATIONS_COMPAT.GeodeTintedRockBreak(_, rock, gridType)
    if not REVEL then return end
    local rockType = gridType or rock:GetType()
    if rockType ~= GridEntityType.GRID_ROCKT and rockType ~= GridEntityType.GRID_ROCK_SS then return end
    local player = geodeHolder()
    if not player then return end

    local position = rock.Position
    POR.scrum_master_schedule.Schedule(1, function()
        for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP)) do
            local pickup = ent:ToPickup()
            if pickup and pickup.FrameCount <= GEODE_PICKUP_AGE and pickup.Position:Distance(position) <= GEODE_PICKUP_RADIUS
                and pickup.Variant ~= PickupVariant.PICKUP_COLLECTIBLE
                and not pickup:GetData().POR_GeodeRolled then
                pickup:GetData().POR_GeodeRolled = true
                if math.random() < GEODE_SPIDER_CHANCE then
                    spawnGeodeSpider(pickup.Position, pickup.Velocity, player)
                    pickup:Remove()
                end
            end
        end
    end)
end

-- Happy Hour + Cursed Grail: a use has a 15% chance to fill the player's grail by one stage, as a Sacrifice Room hit does
function REVELATIONS_COMPAT.HappyHourCursedGrail(player)
    local grail = REVEL and REVEL.ENT and REVEL.ENT.CURSED_GRAIL
    if not grail or math.random() >= CURSED_GRAIL_CHANCE then return end

    for _, ent in ipairs(Isaac.FindByType(grail.id, grail.variant, -1, false, false)) do
        local familiar = ent:ToFamiliar()
        if familiar and familiar.Player and GetPtrHash(familiar.Player) == GetPtrHash(player) and familiar.Hearts < CURSED_GRAIL_FULL then
            familiar.Hearts = math.max(1, familiar.Hearts + 1)
            familiar:GetSprite():Play("Stage" .. familiar.Hearts .. "Fill", true)
            player:AddCacheFlags(CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FAMILIARS)
            player:EvaluateItems()
            return
        end
    end
end

-- Archaeology: a golden or tinted stone pays out a second time on a 30% roll, the same odds the trinket gives rocks
function REVELATIONS_COMPAT.ArchaeologyStonePayout(kind, player)
    local archaeology = revId("ARCHAEOLOGY")
    if not archaeology or archaeology <= 0 then return 0 end
    for i = 0, POR.game:GetNumPlayers() - 1 do
        if Isaac.GetPlayer(i):HasTrinket(archaeology) then
            return math.random() < ARCHAEOLOGY_CHANCE and 1 or 0
        end
    end
    return 0
end

-- Revelations items the Super Secret Shop can roll, added to its pool once the mods have loaded
function REVELATIONS_COMPAT.SecretShopPool()
    if not REVEL then return end
    POR.AddSecretShopItems({ "Music Box" })
end

return REVELATIONS_COMPAT
