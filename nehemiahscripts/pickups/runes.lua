-- Rune effects
local game = POR.game

-- Isaac.GetCardIdByName looks the rune up by the hud= attribute in pocketitems.xml, "SoulOfNehemiah" attribute, not the display name
local SOUL_OF_NEHEMIAH_ID = POR.Cards.SOUL_OF_NEHEMIAH

-- HUD icon, through the same POR.SetCardFront the radiant tarot cards use (radiant_cards.lua)
POR.SetCardFront(SOUL_OF_NEHEMIAH_ID, "SoulOfNehemiah")
POR.RegisterCardPickupSprite(SOUL_OF_NEHEMIAH_ID, "gfx/nehemiah_soul.anm2")

local SOUL_MAX_BOULDERS = 3
local SOUL_GOLDEN_CHANCE = 0.75
local SOUL_TINTED_CHANCE = 0.50 -- rolled independently, only checked if the golden roll fails

-- Uses ToRock() to catch all rock subtypes (same check as canDestroyGridEntity in nehemiahs_hammer.lua, kept local here since it is a one-liner)
local function canDestroyGridEntity(gridEntity)
    return gridEntity:ToRock() ~= nil
        and gridEntity.CollisionClass ~= GridCollisionClass.COLLISION_NONE
end

-- Rolls a boulder kind for the Soul of Nehemiah boulders: 75% golden, else 50% tinted, else normal
local function rollSoulKind()
    if math.random() < SOUL_GOLDEN_CHANCE then
        return POR.ROCKTABLE.KIND_GOLDEN
    elseif math.random() < SOUL_TINTED_CHANCE then
        return POR.ROCKTABLE.KIND_TINTED
    end
    return POR.ROCKTABLE.KIND_NORMAL
end

-- Soul of Nehemiah //rune: destroys every rock in the room, then spawns up to 3 boulders (capped by the room limit) at much better odds than a hammer-dropped boulder
function POR:SoulOfNehemiahUse(card, player, useFlags)
    local room = game:GetRoom()

    for i = 0, room:GetGridSize() - 1 do
        local gridEntity = room:GetGridEntity(i)
        if gridEntity and canDestroyGridEntity(gridEntity) then
            gridEntity:Destroy(true)
        end
    end

    local existingBoulders = POR.ROCKTABLE:CountBoulders()
    local roomCap = POR:GetMaxRocksInRoom(player)
    local boulderCount = math.min(SOUL_MAX_BOULDERS, math.max(0, roomCap - existingBoulders))

    for _ = 1, boulderCount do
        local pos = POR:FindFreeRockPosition(POR:GetRandomRoomTile())
        POR.ROCKTABLE:SpawnBoulderOfKind(pos, player, rollSoulKind())
    end
end
