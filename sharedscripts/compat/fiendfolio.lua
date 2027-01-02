-- Compat with Fiend Folio; every function checks the FiendFolio global when it runs, so load order does not matter and each one no-ops when the mod is absent

local FF_COMPAT = {}
POR.FiendFolioCompat = FF_COMPAT

local TAINTED_NEHEMIAH_TYPE = POR.PlayerTypes.CONDEMNED
local HAPPY_HOUR_WORM_NAMES = { "Trinity Worm", "Fortune Worm", "Tan Worm", "Rock Worm" }

local BOULDER_SHEETS_FF = {
    ["gfx/effects/rock_variation_1.png"] = "gfx/effects/rock_variation_1_ff.png",
    ["gfx/effects/rock_variation_2.png"] = "gfx/effects/rock_variation_2_ff.png",
    ["gfx/effects/rock_variation_3.png"] = "gfx/effects/rock_variation_3_ff.png",
}

-- True if either trinket slot holds one of the Golem rock trinkets, using the Fiend Folio definition of the set
local function holdsRockTrinket(player)
    for slot = 0, 1 do
        if FiendFolio.IsRockTrinket(player:GetTrinket(slot)) then return true end
    end
    return false
end

-- True once Fiend Folio has built the subway map, which the spawn call indexes unconditionally
local function subwayMapExists()
    if not FiendFolio.ShouldSpawnGolemSubway() then return false end

    local defaultMap = StageAPI.GetDefaultLevelMap()
    local subwayRoomData = defaultMap and defaultMap:GetRoomDataFromRoomID("GolemSubway")
    local subwayRoom = subwayRoomData and defaultMap:GetRoom(subwayRoomData)
    return subwayRoom ~= nil and subwayRoom.PersistentData ~= nil and subwayRoom.PersistentData.Connections ~= nil
end

-- Copper Bombs break the secret doors for The Condemned in one blast, matching the giga bomb test in custom_secret_door.lua
function FF_COMPAT.CopperBombTest(bomb)
    if not FiendFolio or not FiendFolio.CopperBombVariants then return false end
    return FiendFolio.CopperBombVariants[bomb.Variant] == true
end

-- Sends The Condemned to Golem's Subway after a raid while holding a rock trinket, ahead of the Member Card reward
function FF_COMPAT.GolemSubwayRaidReward(player)
    if not FiendFolio or not StageAPI then return false end
    if player:GetPlayerType() ~= TAINTED_NEHEMIAH_TYPE or not holdsRockTrinket(player) then return false end
    if not subwayMapExists() then return false end

    POR.ShopRaid.ClearTrapdoors()
    FiendFolio:TrySpawnGolemSubwayTrapdoor(true)
    return true
end

-- Swaps boulders onto the Fiend Folio rock art
function FF_COMPAT.BoulderSheet(kindData)
    if not FiendFolio then return nil end
    return BOULDER_SHEETS_FF[kindData.Sheet]
end

-- Gives stones the Mines rock art while in Golem's Subway, which Fiend Folio dresses as the Mines
function FF_COMPAT.SubwayStoneVariant()
    if not FiendFolio or not StageAPI or StageAPI.GetCurrentRoomID() ~= "GolemSubway" then return nil end
    return POR.ROCKTABLE.SPRITE_VARIANTS.Mines
end

-- Fiend Folio's worm trinkets that exist in the loaded version, for the Happy Hour pool
function FF_COMPAT.HappyHourWorms()
    local worms = {}
    if not FiendFolio then return worms end
    for _, name in ipairs(HAPPY_HOUR_WORM_NAMES) do
        local id = Isaac.GetTrinketIdByName(name)
        if id and id > 0 then table.insert(worms, id) end
    end
    return worms
end

-- One extra Happy Hour worm while holding King Worm
function FF_COMPAT.HappyHourKingWorm(player)
    if not FiendFolio then return 0 end
    local id = Isaac.GetItemIdByName("King Worm")
    if id and id > 0 and player:HasCollectible(id) then return 1 end
    return 0
end

-- Rarity odds out of 1000 for each stone kind fed to the Mining Machine, using Fiend Folio's tiers: -2 unobtainable, -1 extremely rare, 0 common, 1 rare, 2 fiendish
local MINING_ODDS = {
    Normal = { { 0, 895 }, { 1, 90 }, { 2, 10 }, { -2, 5 } },
    Tinted = { { 0, 700 }, { 1, 250 }, { 2, 50 } },
    Golden = { { 0, 500 }, { 1, 400 }, { 2, 98 }, { -1, 2 } },
}

-- True for Golem and Tainted Golem
local function isGolem(player)
    local playerType = player:GetPlayerType()
    return playerType == FiendFolio.PLAYER.GOLEM or playerType == FiendFolio.PLAYER.BOLEM
end

-- The machine's own rng, seeded once from its drop seed so each grind rolls something new
local function machineRng(slot)
    local data = slot:GetData()
    if not data.POR_MiningRng then
        data.POR_MiningRng = RNG()
        data.POR_MiningRng:SetSeed(math.max(slot.DropSeed, 1), 35)
    end
    return data.POR_MiningRng
end

-- Rolls a rarity tier from a stone kind's odds table
local function rollRarity(odds, rng)
    local roll = rng:RandomInt(1000)
    for _, entry in ipairs(odds) do
        if roll < entry[2] then return entry[1] end
        roll = roll - entry[2]
    end
    return 0
end

-- Picks an unlocked rock trinket that never enters the Golem pool, or nil if none is available
local function pickUnobtainableRock(rng)
    local list = {}
    for id, rarity in pairs(FiendFolio.RockTrinkets) do
        local config = Isaac.GetItemConfig():GetTrinket(id)
        if rarity == -2 and config and config:IsAvailable() then table.insert(list, id) end
    end
    if #list == 0 then return nil end
    table.sort(list)
    return list[rng:RandomInt(#list) + 1]
end

-- Picks a rock trinket of the rolled tier through Fiend Folio's own Golem pool, with its golden roll
local function pickRockTrinket(rarity, rng)
    local trinket = rarity == -2 and pickUnobtainableRock(rng) or FiendFolio.GetGolemTrinket({ rarity == -2 and 0 or rarity })
    if FiendFolio.tryMakeTrinketGolden then trinket = FiendFolio.tryMakeTrinketGolden(trinket) end
    return trinket
end

-- Lets Golem feed a held stone to the Mining Machine, which grinds it like a rock trinket and pays out a rock trinket of a rarity set by the stone kind
function FF_COMPAT.MiningMachineStone(_, slot, collider)
    if not FiendFolio or not FiendFolio.GetGolemTrinket or not FiendFolio.FF then return end
    if slot.Variant ~= FiendFolio.FF.MiningMachine.Var then return end

    local player = collider:ToPlayer()
    if not player or player:IsCoopGhost() or not isGolem(player) then return end

    local pData = player:GetData()
    local sprite = slot:GetSprite()
    if not pData.POR_HoldingBoulder or not sprite:IsPlaying("Idle") then return end

    local rng = machineRng(slot)
    local odds = MINING_ODDS[pData.POR_HoldingBoulderKind] or MINING_ODDS.Normal
    local trinket = pickRockTrinket(rollRarity(odds, rng), rng)

    POR.ROCKTABLE:StopHolding(player, true)
    SFXManager():Play(SoundEffect.SOUND_COIN_SLOT)

    FiendFolio:GetEntityData(slot).GrindingTrinket = nil
    if pData.POR_HoldingBoulderSheet then
        sprite:ReplaceSpritesheet(5, pData.POR_HoldingBoulderSheet)
        sprite:LoadGraphics()
    end
    sprite:Play("Initiate", true)
    slot.SubType = trinket
end

local ANXIETY_STONE_CHANCE = 0.15
local BIG_ROCK_STONE_MULT = 3

-- True if the player carries Nehemiah's Hammer or Nehemiah's Chisel
local function holdsNehemiahTool(player)
    return player:HasCollectible(POR.Items.NEHEMIAHS_HAMMER) or player:HasCollectible(POR.Items.NEHEMIAHS_CHISEL)
end

-- The Big Rock: Nehemiah's Stones hit 3x harder while the player also has the Hammer, the only tool that makes stones
function FF_COMPAT.BigRockStoneDamage(player)
    if not FiendFolio or not player then return 1 end
    local id = Isaac.GetItemIdByName("The Big Rock")
    if id and id > 0 and player:HasCollectible(id) and player:HasCollectible(POR.Items.NEHEMIAHS_HAMMER) then return BIG_ROCK_STONE_MULT end
    return 1
end

-- Crushing Anxiety: each falling rock has a 15% chance to be one of Nehemiah's Stones instead, dropped on the same enemy and striking like a thrown stone
function FF_COMPAT.CrushingAnxietyStone(_, effect)
    local anxiety = FiendFolio and FiendFolio.FF and FiendFolio.FF.CrushingAnxiety
    if not anxiety or effect.Variant ~= anxiety.Var or effect.SubType ~= anxiety.Sub then return end
    local data = effect:GetData()
    if data.POR_AnxietyChecked then return end
    data.POR_AnxietyChecked = true

    local player = effect.SpawnerEntity and effect.SpawnerEntity:ToPlayer()
    local target = effect.Parent
    if not player or not target or not holdsNehemiahTool(player) then return end

    local id = Isaac.GetItemIdByName("Crushing Anxiety")
    if player:GetCollectibleRNG(id):RandomFloat() >= ANXIETY_STONE_CHANCE then return end

    POR.ROCKTABLE:DropBoulderOn(target, player, POR.ROCKTABLE:RollKind(player))
    effect:Remove()
end

-- Golden Apple + Green Apple: each time a Nursing enemy heals Isaac, it also drops him 1 coin; wraps Fiend Folio's own heal once every mod has loaded, since nothing else marks that moment
function FF_COMPAT.WrapNursingHeal()
    if not FiendFolio or not FiendFolio.nursingHeal or FF_COMPAT.NursingHealWrapped then return end
    FF_COMPAT.NursingHealWrapped = true
    local nursingHeal = FiendFolio.nursingHeal
    FiendFolio.nursingHeal = function(self, player, src, ...)
        local result = nursingHeal(self, player, src, ...)
        local greenApple = FiendFolio.ITEM and FiendFolio.ITEM.COLLECTIBLE and FiendFolio.ITEM.COLLECTIBLE.GREEN_APPLE
        if player and greenApple and player:HasCollectible(POR.Items.GOLDEN_APPLE) and player:HasCollectible(greenApple) then
            player:AddCoins(1)
        end
        return result
    end
end

-- Adds the EID lines for the Fiend Folio synergies once every mod has loaded
function FF_COMPAT.RegisterEID()
    if not FiendFolio or not EID then return end
    local greenApple = FiendFolio.ITEM and FiendFolio.ITEM.COLLECTIBLE and FiendFolio.ITEM.COLLECTIBLE.GREEN_APPLE
    if greenApple and greenApple > 0 then
        EID:addSynergyCondition(POR.Items.GOLDEN_APPLE, greenApple, "{{Coin}} Each time a Nursing enemy heals Isaac, it also gives 1 coin")
    end
end

return FF_COMPAT
