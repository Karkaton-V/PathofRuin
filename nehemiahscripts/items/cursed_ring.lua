local CURSEDRING_ITEM_ID = POR.Items.CURSED_RING -- item id of Cursed Ring
-- Costume is fully automatic: the <costume id="..." type="passive"> entry in costumes2.xml matches the <passive id="..."> entry in items.xml

local SEAL_BASE_DURATION = 8 -- seconds, before adding Luck

-- Seals any active, vulnerable enemy that touches a Cursed Ring holder
function POR:CursedRingSeal(npc, collider, low)
    local player = collider:ToPlayer() -- cheapest rejection first, since this runs for every NPC collision in the room
    if not player or not player:HasCollectible(CURSEDRING_ITEM_ID) then return end
    if not npc:IsActiveEnemy() or not npc:IsVulnerableEnemy() then return end

    POR.Sealed.Apply(npc, player, SEAL_BASE_DURATION + player.Luck)
end
