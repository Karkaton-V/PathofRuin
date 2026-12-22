-- Compat with AshMod (Path of Ruin+: Gootopia); every function checks the POR_DLC global when it runs and no-ops when the mod is absent

local ASH_COMPAT = {}
POR.AshModCompat = ASH_COMPAT

local EARWORM_CHARM_FRAMES = 150

-- Charms every non-boss enemy in the room for 5 seconds when Happy Hour is used while holding Earworm
function ASH_COMPAT.HappyHourEarworm(player)
    if not POR_DLC then return end
    local id = Isaac.GetItemIdByName("Earworm")
    if not id or id <= 0 or not player:HasCollectible(id) then return end

    local ref = EntityRef(player)
    for _, ent in ipairs(Isaac.GetRoomEntities()) do
        local npc = ent:ToNPC()
        if npc and npc:IsActiveEnemy() and npc:IsVulnerableEnemy() and not npc:IsBoss() then
            npc:AddCharmed(ref, EARWORM_CHARM_FRAMES)
        end
    end
end

-- True while a player is holding Gloop's glob, so a boulder cannot be picked up on top of it
function ASH_COMPAT.IsHoldingGloop(player)
    return POR_DLC ~= nil and player:GetData().gloopHolding == true
end

return ASH_COMPAT
