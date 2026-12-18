local game = POR.game

local BOMBBAG_ITEM_ID = POR.Items.BAG_O_BOMBS -- item id of Bag O' Bombs (name must match items.xml exactly)

local THROWABLE_BOMB_VARIANT = 41 -- EntityType.ENTITY_PICKUP (5), Variant 41 = "Throwable Bomb" pickup (5.41.0)
local HELD_BOMB_TYPE, HELD_BOMB_VARIANT = EntityType.ENTITY_BOMB, 13 -- 4.13 = the live bomb Isaac is currently carrying overhead

-- SOUND_BAGOFCRAFTING_SUCK does not exist in the SoundEffect enum and resolved to nil, so SOUND_INHALE is used as the closest real constant
local BAG_OF_CRAFTING_GRAB_SOUND = SoundEffect.SOUND_INHALE

-- Returns the player who actually lifts things, which is the Soul when Tainted Forgotten's body uses the item
local function getCarrier(player)
    if player:GetPlayerType() == PlayerType.PLAYER_THEFORGOTTEN_B and player:GetOtherTwin() then
        return player:GetOtherTwin()
    end
    return player
end

-- Finds the red bomb being held overhead by the player or the Soul, if any
local function findHeldBomb(player)
    for _, p in ipairs({ player, getCarrier(player) }) do
        local held = p:GetHeldEntity()
        if held and held.Type == HELD_BOMB_TYPE and held.Variant == HELD_BOMB_VARIANT then
            return held
        end
    end
    return nil
end

-- True while the Soul is carrying Tainted Forgotten's body, since it can't lift a red bomb then
local function isCarryingBody(player)
    local held = getCarrier(player):GetHeldEntity()
    return held ~= nil and held.Type == EntityType.ENTITY_PLAYER
end

-- Spawns a Throwable Bomb pickup under whoever can lift it, nudged off the exact hitbox so it doesn't get instantly re-collected the instant it appears
local function spawnThrowableBomb(player)
    local pos = game:GetRoom():FindFreePickupSpawnPosition(getCarrier(player).Position, 40)
    Isaac.Spawn(EntityType.ENTITY_PICKUP, THROWABLE_BOMB_VARIANT, 0, pos, Vector.Zero, player)
end

-- Pockets the live bomb Isaac is holding if he has one; otherwise spends a bomb to spawn a throwable one under him, or does nothing if he has neither
function POR:BombBagUse(_, _, player)
    local held = findHeldBomb(player)
    if held then
        held:Remove()
        if BAG_OF_CRAFTING_GRAB_SOUND then SFXManager():Play(BAG_OF_CRAFTING_GRAB_SOUND) end
        player:AddBombs(1)
        return true
    end

    if isCarryingBody(player) then return false end
    if player:GetNumBombs() <= 0 then return false end -- not holding a bomb and none to spend; do nothing

    player:AddBombs(-1)
    spawnThrowableBomb(player)
    return true
end
