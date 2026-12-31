-- Compat with Anathema (Vitiated Characters); every function checks the VTRemaster global when it runs, so load order does not matter and each one no-ops when the mod is absent

local ANATHEMA_COMPAT = {}
POR.AnathemaCompat = ANATHEMA_COMPAT

local EVIDENCE_BOULDER_VARIANT = 21372137
local TARGET_RADIUS = 20

-- The player who dropped an Evidence of Crime boulder: its spawner, else the first holder of the trinket
local function evidenceOwner(effect)
    local player = effect.SpawnerEntity and effect.SpawnerEntity:ToPlayer()
    if player then return player end
    local evidence = Isaac.GetTrinketIdByName("Evidence of crime")
    for i = 0, POR.game:GetNumPlayers() - 1 do
        local p = Isaac.GetPlayer(i)
        if evidence > 0 and p:HasTrinket(evidence) then return p end
    end
    return nil
end

-- Evidence of Crime: with the Hammer or Chisel, its falling boulder becomes a huge Nehemiah stone dropped on the same enemy, which fractures into compressed rock tears
function ANATHEMA_COMPAT.EvidenceBoulderInit(_, effect)
    if not VTRemaster or effect.Variant ~= EVIDENCE_BOULDER_VARIANT then return end
    local player = evidenceOwner(effect)
    if not POR.HammerSynergies.HoldsHammerOrChisel(player) then return end

    local target
    for _, ent in ipairs(Isaac.FindInRadius(effect.Position, TARGET_RADIUS, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
            target = ent
            break
        end
    end

    effect.Visible = false
    effect:Remove()
    if not target then return end
    POR.ROCKTABLE:DropBoulderOn(target, player, POR.ROCKTABLE:RollKind(player), true)
end

-- Vitiated Characters items the Super Secret Shop can roll, added to its pool once the mods have loaded
function ANATHEMA_COMPAT.SecretShopPool()
    if not VTRemaster then return end
    POR.AddSecretShopItems({ "Box of Grapes" })
end

return ANATHEMA_COMPAT
