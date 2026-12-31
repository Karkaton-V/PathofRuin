local GOLDENAPPLE_ITEM_ID = POR.Items.GOLDEN_APPLE -- item id of Golden Apple
-- Costume is fully automatic: the <costume id="..." type="passive"> entry in costumes2.xml matches the <passive id="..."> entry in items.xml

local INVINCIBILITY_FRAMES = 500 -- ~10 seconds, using the empirically-tuned ~50fps conversion

POR.GoldenAppleOnTrigger = POR.GoldenAppleOnTrigger or {}

-- Total effective HP across red/soul/black and bone hearts, in half-heart units
local function getTotalHealth(player)
    return player:GetHearts() + player:GetSoulHearts() + player:GetBoneHearts()
end

-- Grants a golden heart right before a fatal hit, so it absorbs the damage instead
function POR.GoldenAppleTakeDamage(_, entity, amount, damageFlags, source, countdownFrames)
    local player = entity:ToPlayer()
    if not player then return end

    if not player:HasCollectible(GOLDENAPPLE_ITEM_ID) then return end -- checked first so a player without the apple never has damage cancelled here

    if player:HasInvincibility() then return false end -- still within the i-frames from a previous save
    if amount < getTotalHealth(player) then return end -- not fatal; let it through normally

    player:AddGoldenHearts(1)
    player:AddSoulHearts(1)

    player:SetMinDamageCooldown(INVINCIBILITY_FRAMES) -- native invincibility + vanilla flicker animation
    player:UseActiveItem(CollectibleType.COLLECTIBLE_MIDAS_TOUCH, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
    for _, onTrigger in ipairs(POR.GoldenAppleOnTrigger) do onTrigger(player) end
    player:RemoveCollectible(GOLDENAPPLE_ITEM_ID)
end