-- Compat with TBOI Otherside Retempered; every function checks the Otherside global when it runs, so load order does not matter and each one no-ops when the mod is absent

local OTHERSIDE_COMPAT = {}
POR.OthersideCompat = OTHERSIDE_COMPAT

-- The Transmitter: pairs Nehemiah's Hammer with Nehemiah's Chisel so either pedestal flips into the other, as Tainted Treasure Rooms pairs them
function OTHERSIDE_COMPAT.Register()
    if not Otherside or not Otherside.AddTransform then return end
    Otherside.AddTransform(POR.Items.NEHEMIAHS_HAMMER, POR.Items.NEHEMIAHS_CHISEL)
end

return OTHERSIDE_COMPAT
