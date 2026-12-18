local PISTANTHROPHOBIA_ITEM_ID = POR.Items.PISTANTHROPHOBIA -- item id of Pistanthrophobia

local DAMAGE_PER_ENEMY = 0.5

-- Counts active, vulnerable enemies currently in the room (same definition as POR:RoomHasEnemies)
local function countRoomEnemies()
    local count = 0
    for _, ent in ipairs(Isaac.GetRoomEntities()) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
            count = count + 1
        end
    end
    return count
end

-- +0.5 damage per enemy currently in the room
function POR.PistanthrophobiaEvaluateCache(_, player)
    if not player:HasCollectible(PISTANTHROPHOBIA_ITEM_ID) then return end

    player.Damage = player.Damage + DAMAGE_PER_ENEMY * countRoomEnemies()
end

local damageStale = false -- set by NPC spawns/deaths, so a room loading ten enemies costs one recount instead of ten

-- Marks the damage stale whenever an NPC spawns or dies; the recount itself waits for PistanthrophobiaUpdate
function POR.RefreshPistanthrophobia()
    damageStale = true
end

-- Re-evaluates damage once per update for any holder, by which point a dying enemy no longer counts as active
function POR.PistanthrophobiaUpdate()
    if not damageStale then return end
    damageStale = false
    if not PlayerManager.AnyoneHasCollectible(PISTANTHROPHOBIA_ITEM_ID) then return end

    POR:ForEachPlayer(function(player)
        if player:HasCollectible(PISTANTHROPHOBIA_ITEM_ID) then
            player:AddCacheFlags(CacheFlag.CACHE_DAMAGE, true)
            player:EvaluateItems()
        end
    end)
end

-- Rendered manually since the aura never renders through the vanilla costume pipeline
local AURA_SPRITE = Sprite()
AURA_SPRITE:Load("gfx/characters/pistanthrophobia_item.anm2", true)
AURA_SPRITE:Play("HeadDown", true)
AURA_SPRITE.Scale = Vector(2, 2)
local auraUpdatedFrame = -1 -- the render callback fires once per player and twice in reflective rooms, so the animation is stepped once per render frame

-- T. Nehemiah is the only exception: keeps the stat effect, not the visual (see nehemiah.lua)
local TAINTED_NEHEMIAH_TYPE = POR.PlayerTypes.CONDEMNED

function POR.PistanthrophobiaRenderAura(_, player, renderOffset)
    if not player:HasCollectible(PISTANTHROPHOBIA_ITEM_ID) then return end
    if player:GetPlayerType() == TAINTED_NEHEMIAH_TYPE then return end

    local frame = Isaac.GetFrameCount()
    if frame ~= auraUpdatedFrame then
        auraUpdatedFrame = frame
        AURA_SPRITE:Update()
    end
    AURA_SPRITE:Render(Isaac.WorldToRenderPosition(player.Position) + renderOffset + Vector(0, 32), Vector.Zero, Vector.Zero)
end
