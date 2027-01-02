-- Cement Heart pickup: an overlay like a Gold Heart; the first hit on the heart beneath cracks it, the second breaks it, explosions break it at once, and every one of those hits is absorbed

local CEMENT_HEART = {}
POR.CementHeart = CEMENT_HEART

CEMENT_HEART.KEY = "CEMENT_HEART"
CEMENT_HEART.SUBTYPE_SINGLE = 100
CEMENT_HEART.SUBTYPE_DOUBLE = 101

CEMENT_HEART.CLOT_SUBTYPE = 3565 -- above the 0-7 basegame range and the 907+ overlap block, so Custom Health API treats the clot as fully custom
CEMENT_HEART.CLOT_ANM2 = "gfx/cement_heart_clot.anm2"
CEMENT_HEART.CLOT_SHEET = "gfx/familiars/cement_clot.png" -- swapped by compat/slime_clots.lua when the slime replacement mod is loaded
CEMENT_HEART.CLOT_LAYERS = 2 -- body and head in cement_heart_clot.anm2; the head carries every frame, so replacing layer 0 alone changes nothing

--#region Registration

-- An overlay like a Gold Heart, on its own layer so it never takes a Gold Heart's place; the 2 HP are full and cracked
CEMENT_HEART.MAX_HP = 2
CEMENT_HEART.CRACKED_HP = 1

CustomHealthAPI.Library.RegisterHealthOverlay(CEMENT_HEART.KEY, {
    MaxHP = CEMENT_HEART.MAX_HP,
    AnimationFilename = "gfx/cement_heart_ui.anm2",
    AnimationName = { "CrackingHeartOverlay", "CementHeartOverlay" },
    OverlayLayerOrder = 1,
    AllowSharedOverlayLayer = false,
    OverlayFlags = CustomHealthAPI.Enums.OverlayFlagSets.GOLDEN,
    SortOrder = 0,
    AddPriority = 0,
    HealFlashRO = 150 / 255,
    HealFlashGO = 150 / 255,
    HealFlashBO = 150 / 255,
    IgnoreBleeding = true,
    SumptoriumSubType = CEMENT_HEART.CLOT_SUBTYPE,
})

CEMENT_HEART.BreakHandlers = {}

-- Runs every handler in CEMENT_HEART.BreakHandlers when a Cement Heart is broken
local function onCementBreak(player)
    for _, handler in ipairs(CEMENT_HEART.BreakHandlers) do
        handler(player)
    end
end

-- Runs the break handlers once for each hit that breaks Cement Hearts; overlays lost for want of a heart to sit on were not hit, so they break quietly
function CEMENT_HEART.OnOverlayBroken(player, key, _, wasDamage)
    if key ~= CEMENT_HEART.KEY or not wasDamage then return end
    onCementBreak(player)
end

-- Dresses a clot extracted from a Cement Heart, as the API spawns every clot on the vanilla Blood Baby sprite and never loads art of its own; Custom Health API callbacks get no mod argument
function CEMENT_HEART.OnClotInit(familiar, key)
    if key ~= CEMENT_HEART.KEY then return end

    local sprite = familiar:GetSprite()
    sprite:Load(CEMENT_HEART.CLOT_ANM2, false)
    for layer = 0, CEMENT_HEART.CLOT_LAYERS - 1 do
        sprite:ReplaceSpritesheet(layer, CEMENT_HEART.CLOT_SHEET)
    end
    sprite:LoadGraphics()
    sprite:Play("Idle", true)
end

--#endregion

--#region Damage

-- The Cement Heart on one heart of a damage stream, while it still holds HP
local function cementOn(entry)
    for _, overlay in ipairs(entry and entry.Overlays or {}) do
        if overlay.Key == CEMENT_HEART.KEY and overlay.HP > 0 then return overlay end
    end
end

-- True when the next hit of these flags would land on a Cement Heart and be absorbed, so effects that save a fatal hit can stand aside; empty containers at the front of the stream are passed over
function CEMENT_HEART.WouldAbsorb(player, flags)
    if flags & DamageFlag.DAMAGE_FAKE ~= 0 or flags & DamageFlag.DAMAGE_RED_HEARTS ~= 0 or player:HasTrinket(TrinketType.TRINKET_CROW_HEART) then return false end
    if CustomHealthAPI.Helper.PlayerIsIgnored(player) then return false end
    local red, soul, bone = CustomHealthAPI.Helper.GetDamageStreams(player)
    local stream = (red and #red > 0 and red) or (soul and #soul > 0 and soul) or bone or {}
    local otherMasks = CustomHealthAPI.Helper.GetSavedata(player).OtherHealthMasks
    for _, entry in ipairs(stream) do
        if cementOn(entry) then return true end
        local other = entry.Other and otherMasks[entry.Other[1]][entry.Other[2]]
        if entry.Red or (other and other.HP > 0) then return false end
    end
    return false
end

local streamContext

-- The library's own functions before this file wrapped them, kept across luamod reloads so a reload wraps them once, not twice
local function original(name)
    CustomHealthAPI.POR_CementOriginals = CustomHealthAPI.POR_CementOriginals or {}
    local originals = CustomHealthAPI.POR_CementOriginals
    originals[name] = originals[name] or CustomHealthAPI.Helper[name]
    return originals[name]
end

-- Removes one overlay from the player's overlay layers
local function removeOverlay(player, target)
    local data = CustomHealthAPI.Helper.GetSavedata(player)
    for _, layer in ipairs(data and data.OverlayHealthMaskLayers or {}) do
        for maskIndex, indexInMask, overlay in CustomHealthAPI.Helper.GetHealthMasksIterator(layer, true) do
            if overlay == target then
                table.remove(layer[maskIndex], indexInMask)
                data.Cached = {}
                return true
            end
        end
    end
end

-- Pairs each Cement Heart in a red-only stream with the red health it covers
local function coveredRed(player, stream)
    local data = CustomHealthAPI.Helper.GetSavedata(player)
    local covered = {}
    for _, entry in ipairs(stream or {}) do
        local cement = cementOn(entry)
        local red = cement and entry.Red and data.RedHealthMasks[entry.Red[1]][entry.Red[2]]
        if red then covered[#covered + 1] = { Cement = cement, Red = red } end
    end
    return covered
end

-- Each hit on a heart under a Cement Heart is cut to exactly the cement's share after every other mod has had its say: 1 HP for a normal hit, all of it for an explosion, so the heart beneath takes nothing; red-only hits skip it, like a Gold Heart
local function hookDamage()
    local originalDamageHealthStream = original("DamageHealthStream")
    local originalRunPreHealthDamaged = original("RunPreHealthDamagedCallback")

    CustomHealthAPI.Helper.DamageHealthStream = function(player, amount, flags, source, countdown, prioritizeEternal, healthStream, isForcedRedDamage)
        local previous = streamContext
        streamContext = { Stream = healthStream or {}, Position = 0, Forced = isForcedRedDamage, Flags = flags }
        local covered = isForcedRedDamage and coveredRed(player, healthStream) or {}
        local results = table.pack(originalDamageHealthStream(player, amount, flags, source, countdown, prioritizeEternal, healthStream, isForcedRedDamage))
        streamContext = previous

        local heartsBroken = results[3]
        for _, pair in ipairs(covered) do
            if pair.Red.HP <= 0 and removeOverlay(player, pair.Cement) and heartsBroken then
                heartsBroken[CEMENT_HEART.KEY] = (heartsBroken[CEMENT_HEART.KEY] or 0) + 1
            end
        end
        return table.unpack(results, 1, results.n)
    end

    CustomHealthAPI.Helper.RunPreHealthDamagedCallback = function(iter, player, flags, redKey, redHP, otherKey, otherHP, amountToRemove)
        local result = originalRunPreHealthDamaged(iter, player, flags, redKey, redHP, otherKey, otherHP, amountToRemove)
        local context = streamContext
        if iter ~= nil or not context then return result end
        context.Position = context.Position + 1
        if result == true or context.Forced or type(result) ~= "number" or result <= 0 then return result end

        local cement = cementOn(context.Stream[context.Position])
        if not cement then return result end
        if flags & DamageFlag.DAMAGE_EXPLOSION ~= 0 then return cement.HP end
        return 1
    end
end

hookDamage()

--#endregion

--#region Placement and saves

-- The left-most heart container, the one Tainted Nehemiah's starting Cement Heart is fixed to
local function leftMostContainer(data)
    for _, _, health in CustomHealthAPI.Helper.GetHealthMasksIterator(data.OtherHealthMasks or {}, false) do
        local def = CustomHealthAPI.PersistentData.HealthDefinitions[health.Key]
        if def and def.Type == CustomHealthAPI.Enums.HealthTypes.CONTAINER and def.KindContained ~= CustomHealthAPI.Enums.HealthKinds.NONE then
            return health
        end
    end
end

-- Gives a player one Cement Heart fixed over the left-most heart; once that heart is empty it moves like any other
function CEMENT_HEART.AddOnLeftMostHeart(player)
    CustomHealthAPI.Library.AddHealth(player, CEMENT_HEART.KEY, CEMENT_HEART.MAX_HP)
    local data = CustomHealthAPI.Helper.GetSavedata(player)
    local layer = data and data.OverlayHealthMaskLayers[CustomHealthAPI.PersistentData.HealthDefinitions[CEMENT_HEART.KEY].OverlayLayerIndex]
    local mask = layer and layer[CustomHealthAPI.PersistentData.HealthDefinitions[CEMENT_HEART.KEY].MaskIndex]
    local overlay = mask and mask[#mask]
    local container = leftMostContainer(data)
    if not overlay or not container then return end
    overlay.POR_StickLeft = true
    overlay.Sticky = container
    overlay.StickFailed = nil
    data.Cached = {}
end

-- The Cement Heart HP an older save's red Cement Heart becomes: 3 full, 2 cracked, and the hidden 1 none
local function legacyOverlayHP(hp)
    if hp >= 3 then return CEMENT_HEART.MAX_HP end
    if hp == 2 then return CEMENT_HEART.CRACKED_HP end
end

-- Turns the red Cement Hearts of saves made before the overlay into full red hearts, each under a Cement Heart of the same state, and re-sorts red health into the current mask layout
local function convertLegacyRed(savedata, overlayMask)
    local entries, found = {}, false
    for _, mask in ipairs(savedata.RedHealthMasks or {}) do
        for _, health in ipairs(mask) do
            if health.Key == CEMENT_HEART.KEY then
                found = true
                entries[#entries + 1] = { Key = "RED_HEART", HP = 2 }
                local hp = legacyOverlayHP(health.HP or 0)
                if hp then overlayMask[#overlayMask + 1] = { Key = CEMENT_HEART.KEY, HP = hp } end
            else
                entries[#entries + 1] = health
            end
        end
    end
    if not found then return end

    local masks = {}
    for i = 1, #CustomHealthAPI.Helper.GetRedHealthOrder() do masks[i] = {} end
    for _, health in ipairs(entries) do
        local def = CustomHealthAPI.PersistentData.HealthDefinitions[health.Key]
        if def and masks[def.MaskIndex] then table.insert(masks[def.MaskIndex], health) end
    end
    savedata.RedHealthMasks = masks
end

-- Brings saved health up to date as it is restored: older red Cement Hearts convert, the Cement Heart layer is added where missing, and a starting Cement Heart is fixed to the left-most heart again, as saves cannot keep that link
function CEMENT_HEART.NormalizeSavedata(savedata)
    if type(savedata) ~= "table" or not savedata.OtherHealthMasks then return end
    savedata.OverlayHealthMaskLayers = savedata.OverlayHealthMaskLayers or {}
    for i, order in ipairs(CustomHealthAPI.Helper.GetOverlayHealthLayerOrders()) do
        savedata.OverlayHealthMaskLayers[i] = savedata.OverlayHealthMaskLayers[i] or {}
        for j = 1, #order do
            savedata.OverlayHealthMaskLayers[i][j] = savedata.OverlayHealthMaskLayers[i][j] or {}
        end
    end

    local def = CustomHealthAPI.PersistentData.HealthDefinitions[CEMENT_HEART.KEY]
    local overlayMask = savedata.OverlayHealthMaskLayers[def.OverlayLayerIndex][def.MaskIndex]
    convertLegacyRed(savedata, overlayMask)

    local container = leftMostContainer(savedata)
    for _, overlay in ipairs(overlayMask) do
        if overlay.POR_StickLeft and overlay.Sticky then
            overlay.Sticky = container
            overlay.StickFailed = container == nil or nil
        end
    end
    savedata.Cached = {}
end

-- Wraps the one place saved health is handed back, covering both this mod's saves and Fiend Folio's
local function hookSavedata()
    local originalSetSavedata = original("SetSavedata")
    CustomHealthAPI.Helper.SetSavedata = function(player, savedata)
        CEMENT_HEART.NormalizeSavedata(savedata)
        return originalSetSavedata(player, savedata)
    end
end

hookSavedata()

--#endregion

--#region Sprite and collision setup

-- the registration in entities2.xml doesn't reliably apply (other mods share this variant), so sprite/collision are set directly in Lua
local CEMENT_HEART_ANM2 = {
    [CEMENT_HEART.SUBTYPE_SINGLE] = "gfx/cement_heart_pickup.anm2",
    [CEMENT_HEART.SUBTYPE_DOUBLE] = "gfx/cement_heart_pickup_double.anm2",
}

local function InitCementHeartPickup(pickup)
    local anm2 = CEMENT_HEART_ANM2[pickup.SubType]
    if not anm2 then return end

    local sprite = pickup:GetSprite()
    sprite:Load(anm2, true)
    sprite:Play("Appear", true)

    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_ALL
    pickup.GridCollisionClass = EntityGridCollisionClass.GRIDCOLL_GROUND
    pickup:SetSize(12, pickup.SizeMulti, 24)
    pickup.Friction = 1
    pickup.Mass = 3

    pickup:GetData().POR_CementHeartInitialized = true
end

function CEMENT_HEART.FixPickupSprite(_, pickup)
    InitCementHeartPickup(pickup)
end

-- Initializes here too in case SubType was unset at pickup init, then settles into the idle loop
function CEMENT_HEART.OnPickupUpdate(_, pickup)
    if not CEMENT_HEART_ANM2[pickup.SubType] then return end

    if not pickup:GetData().POR_CementHeartInitialized then
        InitCementHeartPickup(pickup)
        return
    end

    local sprite = pickup:GetSprite()
    if sprite:IsPlaying("Appear") and sprite:IsFinished("Appear") then
        sprite:Play("Idle", true)
    end
end

--#endregion

--#region Pickup collection

-- The player's cracked Cement Hearts, in no particular order
local function crackedCements(player)
    local data = CustomHealthAPI.Helper.GetSavedata(player)
    local def = CustomHealthAPI.PersistentData.HealthDefinitions[CEMENT_HEART.KEY]
    local mask = data and data.OverlayHealthMaskLayers[def.OverlayLayerIndex] and data.OverlayHealthMaskLayers[def.OverlayLayerIndex][def.MaskIndex]
    local cracked = {}
    for _, overlay in ipairs(mask or {}) do
        if overlay.HP > 0 and overlay.HP < CEMENT_HEART.MAX_HP then cracked[#cracked + 1] = overlay end
    end
    return cracked, data
end

-- The player's Cement Hearts in the order hits reach them, right-most first
local function cementsInHitOrder(player)
    CustomHealthAPI.Helper.GetSavedata(player).Cached = {}
    local red, soul, bone = CustomHealthAPI.Helper.GetDamageStreams(player)
    local first = (red and #red > 0 and red) or (soul and #soul > 0 and soul) or bone or {}
    local seen, order = {}, {}
    for _, stream in ipairs({ first, red or {}, soul or {}, bone or {} }) do
        for _, entry in ipairs(stream) do
            local cement = cementOn(entry)
            if cement and not seen[cement] then
                seen[cement] = true
                order[#order + 1] = cement
            end
        end
    end
    return order
end

-- The cracked Cement Heart the next hit would reach first
local function firstCrackedToBeHit(player)
    for _, cement in ipairs(cementsInHitOrder(player)) do
        if cement.HP < CEMENT_HEART.MAX_HP then return cement end
    end
end

-- Moves cracked Cement Hearts to the right of full ones, so the newest full one sits further left; only the cement moves, never the heart beneath
local function crackedToTheRight(player)
    local order = cementsInHitOrder(player)
    local hps = {}
    for i, cement in ipairs(order) do hps[i] = cement.HP end
    table.sort(hps)
    for i, cement in ipairs(order) do cement.HP = hps[i] end
end

-- One Cement Heart from a pickup: a full new one on a free heart, with cracked ones pushed to its right; with no free heart it mends the cracked one that would be hit first, with nothing left over
local function gainFromPickup(player)
    local cracked, data = crackedCements(player)
    if CustomHealthAPI.Library.CanPickKey(player, CEMENT_HEART.KEY) then
        local crackedHP = {}
        for i, overlay in ipairs(cracked) do
            crackedHP[i] = overlay.HP
            overlay.HP = CEMENT_HEART.MAX_HP
        end
        CustomHealthAPI.Library.AddHealth(player, CEMENT_HEART.KEY, CEMENT_HEART.MAX_HP)
        for i, overlay in ipairs(cracked) do overlay.HP = crackedHP[i] end
        crackedToTheRight(player)
    else
        local target = firstCrackedToBeHit(player) or cracked[1]
        if not target then return end
        target.HP = CEMENT_HEART.MAX_HP
    end
    data.Cached = {}
end

-- Collects a Cement Heart where a Gold Heart could go, or where a cracked one can be mended once no heart is free, so one with nowhere to go stays on the floor
function CEMENT_HEART.OnPickupCollide(_, pickup, collider, low)
    if pickup.SubType ~= CEMENT_HEART.SUBTYPE_SINGLE and pickup.SubType ~= CEMENT_HEART.SUBTYPE_DOUBLE then
        return
    end

    local player = collider:ToPlayer()
    if not player then return end
    if pickup:GetData().POR_CementHeartCollected then return end
    if not pickup:GetSprite():IsPlaying("Idle") then return end -- only react on a fresh touch
    if not CustomHealthAPI.Library.CanPickKey(player, CEMENT_HEART.KEY) and #crackedCements(player) == 0 then return false end

    pickup:GetData().POR_CementHeartCollected = true
    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
    pickup:GetSprite():Play("Collect", true)
    SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE, 0.8, 0, false, 1.4) -- placeholder pickup sound

    for _ = 1, (pickup.SubType == CEMENT_HEART.SUBTYPE_DOUBLE) and 2 or 1 do
        gainFromPickup(player)
    end

    POR.scrum_master_schedule.Schedule(20, function()
        if pickup and pickup:Exists() then
            pickup:Remove()
        end
    end)

    return true -- block the vanilla heart-pickup effect; 100/101 aren't real HeartSubTypes
end

--#endregion

--#region Nehemiah-track completion reward

-- Once the Nehemiah track is complete, Soul Hearts have a 10% chance to spawn as a Cement Heart
local SOUL_HEART_REPLACE_CHANCE = 0.10
local SOUL_HEART_REPLACE_SHIFT = 35
local SOUL_HEART_REPLACE_WARMUP = 3

-- Rolls from the heart's own final seed when it spawns, so the same heart gives the same result on re-entry and Continue; a swapped heart is saved as a Cement Heart and never rolls again
function CEMENT_HEART.OnHeartInit(_, pickup)
    if pickup.SubType ~= HeartSubType.HEART_SOUL and pickup.SubType ~= HeartSubType.HEART_HALF_SOUL then return end
    if not POR:IsNehemiahTrackComplete() then return end
    local rng = RNG()
    rng:SetSeed(math.max(pickup.InitSeed, 1), SOUL_HEART_REPLACE_SHIFT)
    for _ = 1, SOUL_HEART_REPLACE_WARMUP do rng:Next() end
    if rng:RandomFloat() >= SOUL_HEART_REPLACE_CHANCE then return end

    pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE, true, true, true)
end

--#endregion

--#region Breaking

local BREAK_DUST_COUNT = 3
local BREAK_PARTICLE_COUNT = 8
local BREAK_PARTICLE_SPEED = 5
local GOLEM_TONES = {
    { 151, 138, 138 },
    { 114, 102, 102 },
    { 66, 61, 61 },
}
local TONE_LIFT = 1.8

-- One of Golem's body tones from Fiend Folio, light to dark, as a colorize lifted so it still reads over the effect's own grey shading
local function golemTone(index)
    local tone = GOLEM_TONES[index]
    local color = Color(1, 1, 1, 1)
    color:SetColorize(tone[1] / 255 * TONE_LIFT, tone[2] / 255 * TONE_LIFT, tone[3] / 255 * TONE_LIFT, 1)
    return color
end
local PETRIFY_RADIUS = 100
local PETRIFY_FRAMES = 90

-- Bursts stone dust and chips in Golem's tones at the player when a Cement Heart breaks, the way a Gold Heart scatters gold
function CEMENT_HEART.BreakDust(player)
    SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE, 1, 0, false, 0.9)
    local game = Game()
    for index = 1, #GOLEM_TONES do
        game:SpawnParticles(player.Position, EffectVariant.ROCK_PARTICLE, math.ceil(BREAK_PARTICLE_COUNT / #GOLEM_TONES), BREAK_PARTICLE_SPEED, golemTone(index))
    end
    for i = 1, BREAK_DUST_COUNT do
        local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 2)
        local dust = Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.DUST_CLOUD, 0, player.Position, vel, player):ToEffect()
        dust.SpriteScale = Vector(0.6, 0.6)
        dust.Color = golemTone((i - 1) % #GOLEM_TONES + 1)
        dust:SetTimeout(25)
    end
end

-- As Tainted Nehemiah, a breaking Cement Heart petrifies enemies near him for 3 seconds, with bosses under the game's own status limits
function CEMENT_HEART.BreakPetrify(player)
    if player:GetPlayerType() ~= POR.PlayerTypes.CONDEMNED then return end
    for _, ent in ipairs(Isaac.FindInRadius(player.Position, PETRIFY_RADIUS, EntityPartition.ENEMY)) do
        if ent:IsActiveEnemy(false) and ent:IsVulnerableEnemy() then
            ent:AddFreeze(EntityRef(player), PETRIFY_FRAMES)
        end
    end
end

table.insert(CEMENT_HEART.BreakHandlers, CEMENT_HEART.BreakDust)
table.insert(CEMENT_HEART.BreakHandlers, CEMENT_HEART.BreakPetrify)

--#endregion

--#region Tainted Nehemiah's tinted rocks

local TINTED_DROP_RADIUS = 40
local tintedRockBreaks = {}
local freshSoulHearts = {}

-- True for a soul or half soul heart subtype
local function isSoulHeart(subType)
    return subType == HeartSubType.HEART_SOUL or subType == HeartSubType.HEART_HALF_SOUL
end

-- Turns a soul heart into a Cement Heart in place
local function cementFromSoul(pickup)
    pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE, true, true, true)
end

-- Drops records older than one frame from a list of { Frame = ... } entries
local function pruneOld(list, frame)
    for i = #list, 1, -1 do
        if frame - list[i].Frame > 1 then table.remove(list, i) end
    end
end

-- A tinted or super special rock breaking while Tainted Nehemiah is in the run turns the soul hearts it just dropped into Cement Hearts; the rock spawns its drop before this callback, so hearts from this frame are matched here and later ones by the record
function CEMENT_HEART.OnTintedRockDestroyed(_, rock, gridType)
    if gridType ~= GridEntityType.GRID_ROCKT and gridType ~= GridEntityType.GRID_ROCK_SS then return end
    if not PlayerManager.AnyoneIsPlayerType(POR.PlayerTypes.CONDEMNED) then return end
    local frame = Game():GetFrameCount()
    pruneOld(freshSoulHearts, frame)
    for i = #freshSoulHearts, 1, -1 do
        local heart = freshSoulHearts[i].Pickup
        if heart:Exists() and isSoulHeart(heart.SubType) and heart.Position:Distance(rock.Position) < TINTED_DROP_RADIUS then
            table.remove(freshSoulHearts, i)
            cementFromSoul(heart)
        end
    end
    table.insert(tintedRockBreaks, { Position = rock.Position, Frame = frame })
end

-- Notes each soul heart as it spawns, and turns it into a Cement Heart at once if a tinted rock just broke beside it; saved pickups never match again
function CEMENT_HEART.OnTintedRockHeartInit(_, pickup)
    if not isSoulHeart(pickup.SubType) or not PlayerManager.AnyoneIsPlayerType(POR.PlayerTypes.CONDEMNED) then return end
    local frame = Game():GetFrameCount()
    pruneOld(tintedRockBreaks, frame)
    for _, record in ipairs(tintedRockBreaks) do
        if pickup.Position:Distance(record.Position) < TINTED_DROP_RADIUS then
            cementFromSoul(pickup)
            return
        end
    end
    pruneOld(freshSoulHearts, frame)
    table.insert(freshSoulHearts, { Pickup = pickup, Frame = frame })
end

-- Forgets tinted rock breaks and fresh hearts from the previous room
function CEMENT_HEART.ClearTintedRockBreaks()
    tintedRockBreaks = {}
    freshSoulHearts = {}
end

-- Tainted Nehemiah's own tinted stones drop a Cement Heart where they would drop a soul heart
function CEMENT_HEART.TintedStonePickup(choice, player)
    if not player or player:GetPlayerType() ~= POR.PlayerTypes.CONDEMNED then return end
    if choice[1] ~= PickupVariant.PICKUP_HEART or not isSoulHeart(choice[2]) then return end
    return { PickupVariant.PICKUP_HEART, CEMENT_HEART.SUBTYPE_SINGLE }
end

--#endregion

--#region Saving

-- Custom Health API leaves saving to the mod that bundles it, so without Fiend Folio nothing kept Cement Hearts across Exit and Continue; the backup goes in this run's save
function CEMENT_HEART.OnHealthSave(_, backup)
    POR:RunSave(nil, true).CustomHealthBackup = backup
end

-- Hands the saved backup back to Custom Health API when a run is continued
function CEMENT_HEART.OnHealthLoad()
    return POR:RunSave(nil, true).CustomHealthBackup
end

--#endregion

return CEMENT_HEART
