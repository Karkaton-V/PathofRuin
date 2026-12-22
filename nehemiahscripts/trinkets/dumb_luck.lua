local DUMBLUCK_TRINKET_ID = POR.Trinkets.WINDFLOWER

local STANDSTILL_FRAMES = 150
local game = POR.game
local MOVE_THRESHOLD = 0.15

-- Triggers Telekinesis after 5 seconds of game time standing still; resets once Isaac moves again
function POR.DumbLuckPlayerUpdate(_, player)
    if not player:HasTrinket(DUMBLUCK_TRINKET_ID) then return end

    local pData = player:GetData()
    local isMoving = player.Velocity:Length() > MOVE_THRESHOLD

    if isMoving then
        pData.POR_DumbLuckStillSince = nil
        pData.POR_DumbLuckActive = false
        return
    end

    local now = game:GetFrameCount()
    pData.POR_DumbLuckStillSince = pData.POR_DumbLuckStillSince or now

    if now - pData.POR_DumbLuckStillSince >= STANDSTILL_FRAMES and not pData.POR_DumbLuckActive then
        pData.POR_DumbLuckActive = true
        player:UseActiveItem(CollectibleType.COLLECTIBLE_TELEKINESIS, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
    end
end