-- Compat with Sacred Dreams; every function checks the SacredDreams global when it runs, so load order does not matter and each one no-ops when the mod is absent

local SACRED_DREAMS_COMPAT = {}
POR.SacredDreamsCompat = SACRED_DREAMS_COMPAT

local SLEEPY_HEAD_COUNT = 3
local SLEEPY_HEAD_COSTUME = "gfx/characters/5_transformation_Dreamscaper.anm2"
local SOMNOLENCE_CHANCE_MIN = 0.05
local SOMNOLENCE_CHANCE_MAX = 0.40
local SOMNOLENCE_LUCK_CAP = 8

-- How many Sleepy Head items the player carries, counting every entry of the shared list
local function sleepyItemCount(player)
    local count = 0
    for _, item in ipairs(SacredDreams.Pool.SleepyItem) do
        if player:HasCollectible(item, true) then
            count = count + player:GetCollectibleNum(item, true)
        end
    end
    return count
end

-- Sacred Dreams' own Sleepy Head check, reading the shared item list live so Woolen Blanket counts toward it
function SACRED_DREAMS_COMPAT.SleepyHeadUpdate(_, player)
    local data = player:GetData()
    local count = sleepyItemCount(player)
    if not data.hasDreamScaper then
        if count >= SLEEPY_HEAD_COUNT then
            data.hasDreamScaper = true
            POR.game:GetHUD():ShowItemText("Sleepy Head!")
            player:AddNullCostume(Isaac.GetCostumeIdByPath(SLEEPY_HEAD_COSTUME))
            SFXManager():Play(SoundEffect.SOUND_POWERUP_SPEWER)
            Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.POOF01, 0, player.Position, Vector.Zero, player)
        end
    else
        if player.FrameCount % math.random(5, 10) == 0 and SDMod and SDMod.Effect then
            POR.game:SpawnParticles(Vector(player.Position.X + math.random(-10, 10), player.Position.Y + 1.1 - 50), SDMod.Effect.SANDMAN_SPARKLE, 1, 1, Color.Default, 25)
        end
        if count < SLEEPY_HEAD_COUNT then
            data.hasDreamScaper = false
            player:TryRemoveNullCostume(Isaac.GetCostumeIdByPath(SLEEPY_HEAD_COSTUME))
        end
    end
end

-- Woolen Blanket joins the Sleepy Head items and the Sleepy Beggar pool; Sacred Dreams counts the transformation from a private copy of that list, so its check is swapped for one that reads the list live
function SACRED_DREAMS_COMPAT.Register()
    if not SacredDreams or not SacredDreams.Pool or not SacredDreams.Pool.SleepyItem then return end
    local blanket = POR.Items.WOOLEN_BLANKET

    local listed = false
    for _, item in ipairs(SacredDreams.Pool.SleepyItem) do
        if item == blanket then listed = true end
    end
    if not listed then table.insert(SacredDreams.Pool.SleepyItem, blanket) end

    if SacredDreams.dreamScaperUpdate and SacredDreams.dreamScaperUpdate ~= SACRED_DREAMS_COMPAT.SleepyHeadUpdate then
        SacredDreams:RemoveCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, SacredDreams.dreamScaperUpdate)
        SacredDreams.dreamScaperUpdate = SACRED_DREAMS_COMPAT.SleepyHeadUpdate
        SacredDreams:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, SACRED_DREAMS_COMPAT.SleepyHeadUpdate)
    end

    if EID and EID.assignTransformation then
        EID:assignTransformation("collectible", blanket, "SleepyHeadTransform")
    end
end

-- Woolen Blanket: each tear has a 5% chance (40% at 8 Luck) to become Sacred Dreams' sand star tear, which puts enemies it hits into Somnolence through their own status code
function SACRED_DREAMS_COMPAT.BlanketSomnolenceTear(_, tear)
    if not SacredDreams or not SDMod or not SDMod.Tear or not SDMod.Tear.SANDYSTAR then return end
    local player = tear.SpawnerEntity and tear.SpawnerEntity:ToPlayer()
    if not player or not player:HasCollectible(POR.Items.WOOLEN_BLANKET) or tear.Variant == SDMod.Tear.SANDYSTAR then return end

    local luck = math.max(0, math.min(player.Luck, SOMNOLENCE_LUCK_CAP))
    local chance = SOMNOLENCE_CHANCE_MIN + (SOMNOLENCE_CHANCE_MAX - SOMNOLENCE_CHANCE_MIN) * luck / SOMNOLENCE_LUCK_CAP
    if math.random() < chance then
        tear:ChangeVariant(SDMod.Tear.SANDYSTAR)
    end
end

-- Sacred Dreams items the Super Secret Shop can roll, added to its pool once the mods have loaded
function SACRED_DREAMS_COMPAT.SecretShopPool()
    if not SacredDreams then return end
    POR.AddSecretShopItems({ "Dad's Vinyl", "Dreamer's Scroller" })
end

return SACRED_DREAMS_COMPAT
