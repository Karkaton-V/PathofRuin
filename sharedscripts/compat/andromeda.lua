-- Compat with Andromeda; every function checks the ANDROMEDA global when it runs, so load order does not matter and each one no-ops when the mod is absent

local ANDROMEDA_COMPAT = {}
POR.AndromedaCompat = ANDROMEDA_COMPAT

local MOON_STONE_RUNE_CHANCE = 0.1
local RUNE_ROLL_TRIES = 50
local EUCLIDEAN_STONES_MIN, EUCLIDEAN_STONES_MAX = 5, 9
local EUCLIDEAN_DROP_GAP_MIN, EUCLIDEAN_DROP_GAP_MAX = 8, 20
local EUCLIDEAN_TRIGGER_FRAME = 16 * 60 * 30
local EUCLIDEAN_TRIGGER_WINDOW = 2

-- A random rune from the pool, rerolling the soul stones and other objects the pool hands out alongside runes
local function randomRune()
    local pool, config = POR.game:GetItemPool(), Isaac.GetItemConfig()
    for _ = 1, RUNE_ROLL_TRIES do
        local card = pool:GetCard(math.max(1, Random()), false, true, true)
        local data = config:GetCard(card)
        if data and data.CardType == ItemConfig.CARDTYPE_RUNE then return card end
    end
    return Card.RUNE_HAGALAZ
end

-- Moon Stone: when a tinted stone breaks and drops its loot, there is a 10% chance of one extra rune on top
function ANDROMEDA_COMPAT.MoonStoneTintedStone(position, player)
    if not ANDROMEDA or not POR.HammerSynergies.HoldsHammerOrChisel(player) then return end
    local moonStone = Isaac.GetTrinketIdByName("Moon Stone")
    if not moonStone or moonStone <= 0 or not player:HasTrinket(moonStone) then return end
    if math.random() >= MOON_STONE_RUNE_CHANCE then return end

    Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_TAROTCARD, randomRune(), position, RandomVector() * 4, player)
end

-- A random living enemy to drop a stone on, or nil
local function randomEnemy()
    local enemies = {}
    for _, ent in ipairs(Isaac.GetRoomEntities()) do
        if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then enemies[#enemies + 1] = ent end
    end
    if #enemies == 0 then return nil end
    return enemies[math.random(1, #enemies)]
end

-- Rains 5-9 Nehemiah stones from the ceiling a few frames apart, each onto a random enemy (or a random tile), striking and fracturing like Crushing Anxiety's stones
function ANDROMEDA_COMPAT.RainStones(player)
    local time = 0
    for _ = 1, math.random(EUCLIDEAN_STONES_MIN, EUCLIDEAN_STONES_MAX) do
        POR.scrum_master_schedule.ScheduleForRoom(time, function()
            if not player or not player:Exists() then return end
            local kind = POR.ROCKTABLE:RollKind(player)
            local target = randomEnemy()
            if target then
                POR.ROCKTABLE:DropBoulderOn(target, player, kind)
            else
                POR.ROCKTABLE:DropBoulderAt(POR:GetRandomRoomTile(), player, kind)
            end
        end)
        time = time + math.random(EUCLIDEAN_DROP_GAP_MIN, EUCLIDEAN_DROP_GAP_MAX)
    end
end

-- Euclidean Stone: the moment Andromeda grants the trinket's stats (its effect going off), a Hammer or Chisel holder gets a rain of Nehemiah stones
function ANDROMEDA_COMPAT.EuclideanStoneUpdate(_, player)
    if not ANDROMEDA then return end
    local statsId = Isaac.GetItemIdByName("Euclidean Stone Stats")
    if not statsId or statsId <= 0 then return end

    local data = player:GetData()
    local count = player:GetEffects():GetCollectibleEffectNum(statsId)
    local last = data.POR_EuclideanCount
    data.POR_EuclideanCount = count
    local onTime = math.abs(POR.game:GetFrameCount() - EUCLIDEAN_TRIGGER_FRAME) <= EUCLIDEAN_TRIGGER_WINDOW
    if last and count > last and onTime and POR.HammerSynergies.HoldsHammerOrChisel(player) then
        ANDROMEDA_COMPAT.RainStones(player)
    end
end

return ANDROMEDA_COMPAT
