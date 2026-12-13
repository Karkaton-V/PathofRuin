-- Shared registry keeping above head chargebars from overlapping; items register the id at load time in render priority order
POR.ChargeBarRegistry = POR.ChargeBarRegistry or {}

function POR.RegisterChargeBarItem(itemId)
    table.insert(POR.ChargeBarRegistry, itemId)
end

-- Vanilla weapons and items that draw their own chargebar in the base slot above the head; add to these if another one overlaps
local VANILLA_CHARGE_WEAPONS = {
    WeaponType.WEAPON_KNIFE,
    WeaponType.WEAPON_BRIMSTONE,
    WeaponType.WEAPON_TECH_X,
    WeaponType.WEAPON_MONSTROS_LUNGS,
    WeaponType.WEAPON_SPIRIT_SWORD,
}
local VANILLA_CHARGE_ITEMS = {
    CollectibleType.COLLECTIBLE_CHOCOLATE_MILK,
    CollectibleType.COLLECTIBLE_CURSED_EYE,
    CollectibleType.COLLECTIBLE_MAW_OF_THE_VOID,
    CollectibleType.COLLECTIBLE_REVELATION,
    CollectibleType.COLLECTIBLE_NEPTUNUS,
}

-- True while the player has a vanilla chargebar, which claims the base slot so every custom bar starts one slot higher
local function hasVanillaChargeBar(player)
    for _, weapon in ipairs(VANILLA_CHARGE_WEAPONS) do
        if weapon and player:HasWeaponType(weapon) then return true end
    end
    for _, item in ipairs(VANILLA_CHARGE_ITEMS) do
        if item and player:HasCollectible(item) then return true end
    end
    return false
end

-- Number of slots this bar is offset upward: one for a vanilla chargebar, plus one per chargebar item registered before itemId that the player also holds
function POR.ChargeBarStackIndex(player, itemId)
    local index = hasVanillaChargeBar(player) and 1 or 0
    for _, registeredId in ipairs(POR.ChargeBarRegistry) do
        if registeredId == itemId then
            break
        end
        if player:HasCollectible(registeredId) then
            index = index + 1
        end
    end
    return index
end
