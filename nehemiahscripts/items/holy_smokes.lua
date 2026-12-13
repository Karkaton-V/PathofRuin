local HOLYSMOKES_ITEM_ID = POR.Items.HOLY_SMOKES -- item id of Holy Smokes!

local ANGEL_CHANCE_BONUS = 0.2 -- +20% Angel Room chance; the level stores chances as 0-1, the old +20 on MC_PRE_DEVIL_APPLY_ITEMS guaranteed a deal room every floor

-- Adds the angel chance to the current floor once, tracked in the floor save since the level resets its angel chance every floor
local function applyAngelChance()
    if not PlayerManager.AnyoneHasCollectible(HOLYSMOKES_ITEM_ID) then return end

    local floor = POR:FloorSave()
    if floor and floor.POR_HolySmokesApplied then return end

    POR.game:GetLevel():AddAngelRoomChance(ANGEL_CHANCE_BONUS)
    if floor then floor.POR_HolySmokesApplied = true end
end

function POR.HolySmokesNewLevel()
    applyAngelChance()
end

-- Covers picking the item up mid-floor
function POR.HolySmokesAddCollectible(_, itemId)
    if itemId == HOLYSMOKES_ITEM_ID then applyAngelChance() end
end

-- Burn aura radius matches the glow sprite in holy_smokes_item.anm2
local AURA_RADIUS = 96
local BURN_DURATION = 30 -- frames; matches the docs' own 1-tick-per-second example
local BURN_DAMAGE = 1

-- Burns every enemy inside the aura each frame, letting FindInRadius do the radius and enemy filtering natively rather than scanning the whole room
function POR.HolySmokesBurnAura(_, player)
    if not player:HasCollectible(HOLYSMOKES_ITEM_ID) then return end

    for _, ent in ipairs(Isaac.FindInRadius(player.Position, AURA_RADIUS, EntityPartition.ENEMY)) do
        local npc = ent:ToNPC()
        if npc and npc:IsActiveEnemy() and npc:IsVulnerableEnemy() then
            npc:AddBurn(EntityRef(player), BURN_DURATION, BURN_DAMAGE)
        end
    end
end

-- Rendered manually since the aura never renders through the vanilla costume pipeline
local AURA_SPRITE = Sprite()
AURA_SPRITE:Load("gfx/characters/holy_smokes_item.anm2", true)
AURA_SPRITE:Play("HeadDown", true)
AURA_SPRITE.Scale = Vector(3, 3)
local auraUpdatedFrame = -1 -- the render callback fires once per player and twice in reflective rooms, so the animation is stepped once per render frame

function POR.HolySmokesRenderAura(_, player, renderOffset)
    if not player:HasCollectible(HOLYSMOKES_ITEM_ID) then return end

    local frame = Isaac.GetFrameCount()
    if frame ~= auraUpdatedFrame then
        auraUpdatedFrame = frame
        AURA_SPRITE:Update()
    end
    AURA_SPRITE:Render(Isaac.WorldToRenderPosition(player.Position) + renderOffset + Vector(0, 48), Vector.Zero, Vector.Zero)
end
