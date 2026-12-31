-- Compat with StageAPI; keeps StageAPI from repainting the Super Secret Shop, whose backdrop comes from content/backdrops.xml, checking the StageAPI global when each function runs

local STAGEAPI_COMPAT = {}
POR.StageAPICompat = STAGEAPI_COMPAT

-- Skips StageAPI's room gfx swap while in the Super Secret Shop
local function skipRoomGfx(_, usingGfx)
    if usingGfx and POR.InSecretShop() then return true end
end

-- Skips StageAPI's grid gfx update on the Super Secret Shop's first frames
local function skipGridGfx()
    if POR.game:GetRoom():GetFrameCount() <= 1 and POR.InSecretShop() then return true end
end

-- Registers the StageAPI callbacks once StageAPI has loaded
function STAGEAPI_COMPAT.RegisterCallbacks()
    if not StageAPI or not StageAPI.AddCallback then return end
    StageAPI.AddCallback("Path of Ruin", "PRE_CHANGE_ROOM_GFX", -1, skipRoomGfx)
    StageAPI.AddCallback("Path of Ruin", "PRE_UPDATE_GRID_GFX", -1, skipGridGfx)
end

return STAGEAPI_COMPAT
