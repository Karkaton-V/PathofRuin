-- Abyss locusts for Path of Ruin items; their looks, sizes and plain status effects live in content/locusts.xml, and the effects that depend on the run are applied here

local ABYSS_LOCUSTS = {}
POR.AbyssLocusts = ABYSS_LOCUSTS

local HAPPY_HOUR_MIN, HAPPY_HOUR_MAX = 0.33, 2
local GOLD_COIN_STEP = 100
local GOLD_MAX_MULT = 9.99
local BOOK_START_MULT = 1.5
local BOOK_FLOOR_STEP = 0.1
local SEAL_BASE_SECONDS = 8
local ORPIMENT_POISON_MULT = 3

local GOLD_ITEMS = {
    [POR.Items.GOLD_BRICK] = true,
    [POR.Items.GOLDEN_APPLE] = true,
}
local BOOK_ITEMS = {
    [POR.Items.BOOK_OF_EZRA] = true,
    [POR.Items.BOOK_OF_NEHEMIAH] = true,
}
local SEAL_ITEMS = {
    [POR.Items.CURSED_RING] = true,
    [POR.Items.PISTANTHROPHOBIA] = true,
}

-- The run-wide count of floors entered, so a Book locust knows how many floors it has lived through
local function floorsEntered()
    return POR:RunSave(nil, true).POR_AbyssFloorsEntered or 0
end

-- Counts each new floor once, keyed on the floor itself so a Continue on the same floor does not count again
function ABYSS_LOCUSTS.OnNewLevel()
    local level = POR.game:GetLevel()
    local stage = level:GetStage()
    local key = stage .. ":" .. level:GetStageType() .. ":" .. POR.game:GetSeeds():GetStageSeed(stage) .. ":" .. tostring(level:IsAscent())
    local save = POR:RunSave(nil, true)
    if save.POR_AbyssLastFloorKey == key then return end
    save.POR_AbyssLastFloorKey = key
    save.POR_AbyssFloorsEntered = (save.POR_AbyssFloorsEntered or 0) + 1
end

-- Notes the floor each Book locust was gained on, a frame after Abyss is used; a later locust of the same Book restarts its fade
function ABYSS_LOCUSTS.OnAbyssUse(_, _, _, player)
    POR.scrum_master_schedule.Schedule(1, function()
        if not player or not player:Exists() then return end
        local counts = {}
        for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_FAMILIAR, FamiliarVariant.ABYSS_LOCUST)) do
            local locust = ent:ToFamiliar()
            if locust and BOOK_ITEMS[locust.SubType] and GetPtrHash(locust.Player) == GetPtrHash(player) then
                counts[locust.SubType] = (counts[locust.SubType] or 0) + 1
            end
        end
        local save = POR:RunSave(player, true)
        save.POR_AbyssBooks = save.POR_AbyssBooks or {}
        for subType, count in pairs(counts) do
            local key = tostring(subType)
            local record = save.POR_AbyssBooks[key]
            if not record or count > record.Count then
                save.POR_AbyssBooks[key] = { Floor = floorsEntered(), Count = count }
            end
        end
    end)
end

-- Book locust multiplier: 1.5x, losing 0.1 for each floor since it was gained, down to 1x
local function bookMult(player, subType)
    local books = POR:RunSave(player, true).POR_AbyssBooks
    local record = books and books[tostring(subType)]
    local floors = record and math.max(0, floorsEntered() - record.Floor) or 0
    return math.max(1, BOOK_START_MULT - BOOK_FLOOR_STEP * floors)
end

-- Gold locust multiplier: 1x plus 0.01x per coin held, up to 9.99x
local function goldMult(player)
    return math.min(GOLD_MAX_MULT, 1 + player:GetNumCoins() / GOLD_COIN_STEP)
end

-- Applies each Path of Ruin locust's hit: Happy Hour rolls 33-200% damage per hit, gold locusts scale with coins, Book locusts fade by floor, Cursed Ring and Pistanthrophobia locusts seal, and Orpiment locusts give Orpiment's own poison from 3x Isaac's tear damage, so its death burst and gas cloud follow even once Abyss has eaten the item
function ABYSS_LOCUSTS.OnTakeDamage(_, entity, amount, flags, source)
    if flags & DamageFlag.DAMAGE_CLONES ~= 0 then return end
    local locust = source and source.Entity
    if not locust or locust.Type ~= EntityType.ENTITY_FAMILIAR or locust.Variant ~= FamiliarVariant.ABYSS_LOCUST then return end
    local familiar = locust:ToFamiliar()
    local player = familiar and familiar.Player
    if not player then return end
    local subType = locust.SubType

    local npc = entity:ToNPC()
    if npc and npc:IsVulnerableEnemy() then
        if SEAL_ITEMS[subType] then
            POR.Sealed.Apply(npc, player, math.max(1, SEAL_BASE_SECONDS + player.Luck))
        elseif subType == POR.Items.ORPIMENT then
            POR.OrpimentPoison(npc, player, player.Damage * ORPIMENT_POISON_MULT)
        end
    end

    local mult
    if subType == POR.Items.HAPPY_HOUR then
        mult = HAPPY_HOUR_MIN + (HAPPY_HOUR_MAX - HAPPY_HOUR_MIN) * player:GetCollectibleRNG(subType):RandomFloat()
    elseif GOLD_ITEMS[subType] then
        mult = goldMult(player)
    elseif BOOK_ITEMS[subType] then
        mult = bookMult(player, subType)
    end
    if mult and mult ~= 1 then
        return { Damage = amount * mult }
    end
end

return ABYSS_LOCUSTS
