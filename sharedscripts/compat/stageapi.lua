-- Compat with StageAPI; builds and applies the Super Secret Shop backdrop and rocks, checking the StageAPI global when each function runs

local STAGEAPI_COMPAT = {}
POR.StageAPICompat = STAGEAPI_COMPAT

local ssShopGfx = nil

-- Builds the Super Secret Shop backdrop and rocks once StageAPI has loaded
function STAGEAPI_COMPAT.BuildSecretShopGfx()
    if not StageAPI then return end

    local backdrop = StageAPI.BackdropHelper({
        Walls = { "1" },
        NFloors = { "nfloor" },
    }, "gfx/backdrop/ssshop_", ".png")

    local grids = StageAPI.GridGfx()
    grids:SetRocks("gfx/grid/rocks_ssshop.png")

    ssShopGfx = StageAPI.RoomGfx(backdrop, grids)
end

-- Dresses the current room as the Super Secret Shop
function STAGEAPI_COMPAT.DressSecretShop()
    if StageAPI and ssShopGfx then
        StageAPI.ChangeRoomGfx(ssShopGfx)
    end
end

return STAGEAPI_COMPAT
