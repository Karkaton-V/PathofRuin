-- Compat with MinimapAPI; every function checks the MinimapAPI global when it runs, so the vanilla minimap is left alone whenever that mod is absent

local MINIMAPAPI_COMPAT = {}
POR.MinimapAPICompat = MINIMAPAPI_COMPAT

local ICON_ID = "PoRSuperSecretShop"
local ICON_ANM2 = "gfx/ui/minimapapi/nehemiah_minimapapi.anm2"
local ICON_ANIMATION = "SuperSecretShop"
local SCAN_FRAMES = 15

local iconAdded = false
local shopRoom = nil
local nextScan = 0

-- Registers the Super Secret Shop icon with MinimapAPI once every mod has loaded
function MINIMAPAPI_COMPAT.Register()
    if not MinimapAPI or iconAdded then return end
    local sprite = Sprite()
    sprite:Load(ICON_ANM2, true)
    sprite:SetFrame(ICON_ANIMATION, 0)
    MinimapAPI:AddIcon(ICON_ID, sprite)
    iconAdded = true
end

-- MinimapAPI's map room for the floor's Super Secret Shop, or nil if this floor has none yet
local function findShopRoom()
    local level = POR.game:GetLevel()
    local rooms = level:GetRooms()
    for i = 0, rooms.Size - 1 do
        local desc = rooms:Get(i)
        if POR.IsSecretShopDesc(desc) then
            return MinimapAPI:GetRoomAtPosition(MinimapAPI:GridIndexToVector(desc.SafeGridIndex))
        end
    end
    return nil
end

-- Keeps the shop icon on the Super Secret Shop's map room every frame, since MinimapAPI resets room icons from the room type whenever it refreshes them
function MINIMAPAPI_COMPAT.KeepShopIcon()
    if not MinimapAPI or not iconAdded then return end
    if POR.game:GetLevel():GetDimension() ~= Dimension.NORMAL then return end

    if shopRoom and not (shopRoom.Descriptor and POR.IsSecretShopDesc(shopRoom.Descriptor) and MinimapAPI:GetRoomByIdx(shopRoom.Descriptor.SafeGridIndex) == shopRoom) then
        shopRoom = nil
    end
    if not shopRoom then
        local frame = POR.game:GetFrameCount()
        if frame < nextScan then return end
        nextScan = frame + SCAN_FRAMES
        shopRoom = findShopRoom()
        if not shopRoom then return end
    end

    local icons = shopRoom.PermanentIcons or {}
    if icons[1] ~= ICON_ID or #icons ~= 1 then
        shopRoom.PermanentIcons = { ICON_ID }
        shopRoom.LockedIcons = { ICON_ID }
    end
end

-- Forgets the shop's map room on a new floor, where MinimapAPI builds a fresh map
function MINIMAPAPI_COMPAT.ForgetShopRoom()
    shopRoom = nil
    nextScan = 0
end

return MINIMAPAPI_COMPAT
