-- Compat with Old Wardrobe and Old Wardrobe +; checks the DefaultCostumes global when it runs and no-ops when the mod is absent

local OWR_COMPAT = {}
POR.OldWardrobeCompat = OWR_COMPAT

-- Lists each Nehemiah's hair as his default costume, so the wardrobe's Default Costume entry puts it back after a wipe
function OWR_COMPAT.RegisterDefaults()
    if type(DefaultCostumes) ~= "table" then return end
    for playerType, costume in pairs(POR.NehemiahHairCostumes or {}) do
        if costume > 0 then DefaultCostumes[playerType] = costume end
    end
end
