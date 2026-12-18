-- Compat with God's Gambit; every function checks the GodsGambit global when it runs, so Greed stays the default whenever that mod is absent

local GG_COMPAT = {}
POR.GodsGambitCompat = GG_COMPAT

-- Charity and Super Charity, looked up by name since the mod packs fifty unrelated bosses into the same entity type; nil without God's Gambit
local function charity()
    if not GodsGambit then return nil end
    local charityType = Isaac.GetEntityTypeByName("Charity")
    local variant = Isaac.GetEntityVariantByName("Charity")
    local superVariant = Isaac.GetEntityVariantByName("Super Charity")
    if charityType <= 0 or variant < 0 or superVariant < 0 then return nil end
    return { Type = charityType, Variant = variant, SuperVariant = superVariant }
end

-- Charity stands in for Greed on shop raids
function GG_COMPAT.RaidBoss()
    return charity()
end

-- Swaps Greed and Super Greed in the Super Secret Shop layouts for Charity and Super Charity
function GG_COMPAT.SecretShopEntity(entityType, variant, subType)
    if entityType ~= EntityType.ENTITY_GREED then return nil end
    local boss = charity()
    if not boss then return nil end
    return { boss.Type, variant == 1 and boss.SuperVariant or boss.Variant, subType }
end

return GG_COMPAT
