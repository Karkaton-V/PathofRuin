-- Compat with Community Remix; every function checks the communityRemix global when it runs, so load order does not matter and each one no-ops when the mod is absent

local COMMUNITY_REMIX_COMPAT = {}
POR.CommunityRemixCompat = COMMUNITY_REMIX_COMPAT

-- Community Remix items the Super Secret Shop can roll, added to its pool once the mods have loaded
function COMMUNITY_REMIX_COMPAT.SecretShopPool()
    if not communityRemix then return end
    POR.AddSecretShopItems({ "Mom's Cellphone", "Oven Mitt", "Deck Builder", "Bomb Pack", "Key Pack", "Jack-O-Lantern" })
end

return COMMUNITY_REMIX_COMPAT
