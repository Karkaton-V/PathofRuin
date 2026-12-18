local WOOLENBLANKET_ITEM_ID = POR.Items.WOOLEN_BLANKET -- item id of Woolen Blanket
-- Costume is fully automatic: the <costume id="..." type="passive"> entry in costumes2.xml matches the <passive id="..."> entry in items.xml

-- Where the once-per-floor flag lives: the run save, so quitting and continuing cannot refresh it, falling back to GetData before the save loads
local function blanketState(player)
    return POR:RunSave(player) or player:GetData()
end

-- Reduces the first hit each floor to exactly half a heart, including the Womb-onward full-heart hits
function POR.WoolenBlanketTakeDamage(_, entity, amount, damageFlags, source, countdownFrames)
    local player = entity:ToPlayer()
    if not player then return end
    if not player:HasCollectible(WOOLENBLANKET_ITEM_ID) then return end

    local pData = player:GetData()
    local state = blanketState(player)
    if not pData.POR_WoolenBlanketApplying and not state.POR_WoolenBlanketUsedThisFloor and POR.EffectiveHitDamage(amount, damageFlags) > 1 then
        state.POR_WoolenBlanketUsedThisFloor = true
        pData.POR_WoolenBlanketApplying = true
        player:TakeDamage(1, damageFlags | DamageFlag.DAMAGE_NO_MODIFIERS, source, countdownFrames)
        pData.POR_WoolenBlanketApplying = false
        return false
    end
end

-- Doubles i-frames from any hit, refreshing the flicker at the midpoint
function POR.WoolenBlanketPlayerUpdate(_, player)
    if not player:HasCollectible(WOOLENBLANKET_ITEM_ID) then return end

    local pData = player:GetData()
    local cooldown = player:GetDamageCooldown()

    if cooldown > 0 and not pData.POR_WoolenBlanketDoubled then
        pData.POR_WoolenBlanketDoubled = true
        player:SetMinDamageCooldown(cooldown * 2)
        POR.scrum_master_schedule.Schedule(cooldown, function()
            if player and player:Exists() then
                player:SetMinDamageCooldown(cooldown) -- replays the flicker for the second half
            end
        end)
    elseif cooldown <= 0 then
        pData.POR_WoolenBlanketDoubled = false
    end
end

-- +2 luck
function POR.WoolenBlanketEvaluateCache(_, player)
    if player:HasCollectible(WOOLENBLANKET_ITEM_ID) then
        player.Luck = player.Luck + 2
    end
end

-- The first-hit reduction resets every new floor
function POR.WoolenBlanketNewLevel()
    POR:ForEachPlayer(function(player)
        blanketState(player).POR_WoolenBlanketUsedThisFloor = nil
    end)
end