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

return FF_COMPAT
