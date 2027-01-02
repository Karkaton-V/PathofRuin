-- Swaps unlocked custom cards into fresh vanilla card rolls

local CARD_POOL = {}
POR.CardPool = CARD_POOL

local TAROT_CHANCE         = 0.005 -- 0.5%
local REVERSE_TAROT_CHANCE = 0.10  -- 10%
local SUIT_CHANCE          = 0.05  -- 5%
local SPECIAL_CHANCE       = 0.05  -- 5%
local RUNE_CHANCE          = 0.05  -- 5%

-- Vanilla Card id ranges (see the Card enum)
local TAROT_MIN, TAROT_MAX                 = 1, 22   -- CARD_FOOL .. CARD_WORLD
local SUIT_MIN, SUIT_MAX                   = 23, 31  -- CARD_CLUBS_2 .. CARD_JOKER
local RUNE_MIN, RUNE_MAX                   = 32, 41  -- RUNE_HAGALAZ .. RUNE_BLACK
local SPECIAL_MIN, SPECIAL_MAX             = 42, 54  -- CARD_CHAOS .. CARD_ERA_WALK
local REVERSE_TAROT_MIN, REVERSE_TAROT_MAX = 56, 77  -- CARD_REVERSE_FOOL .. CARD_REVERSE_WORLD

-- From POR.Cards (sharedscripts/ids.lua), so this file has no load-order dependency on runes.lua
local SOUL_OF_NEHEMIAH_ID = POR.Cards.SOUL_OF_NEHEMIAH

-- Custom cards eligible for the Tarot/Reverse Tarot swap; Radiant Cards roll on their own through their pocketitems.xml weight and achievement, and King of Clubs and Disgraceful Charity use the dedicated pools below
local ALL_CARD_IDS = {}
for _, id in ipairs({
    POR.OtherCards.MISPRINTED_HIEROPHANT_ID, POR.OtherCards.MISPRINTED_JUSTICE_ID,
    POR.OtherCards.SUICIDE_KING_ID, POR.OtherCards.JACK_OF_DIAMONDS_ID, POR.OtherCards.GRACEFUL_CHARITY_ID,
}) do
    if id and id ~= 0 then
        table.insert(ALL_CARD_IDS, id)
    end
end

-- Dedicated candidate pools for the Suit/Special/Rune ranges, which nothing previously hooked
local SUIT_CARD_IDS, SPECIAL_CARD_IDS, RUNE_CARD_IDS = {}, {}, {}
if POR.OtherCards.KING_OF_CLUBS_ID and POR.OtherCards.KING_OF_CLUBS_ID ~= 0 then
    table.insert(SUIT_CARD_IDS, POR.OtherCards.KING_OF_CLUBS_ID)
end
if POR.OtherCards.DISGRACEFUL_CHARITY_ID and POR.OtherCards.DISGRACEFUL_CHARITY_ID ~= 0 then
    table.insert(SPECIAL_CARD_IDS, POR.OtherCards.DISGRACEFUL_CHARITY_ID)
end
if SOUL_OF_NEHEMIAH_ID and SOUL_OF_NEHEMIAH_ID ~= 0 then
    table.insert(RUNE_CARD_IDS, SOUL_OF_NEHEMIAH_ID)
end

-- Unlock requirements for individually-gated cards; anything not listed here is always available
local CARD_REQUIRES = {
    [POR.RadiantCards.MAGICIAN_ID]          = { "Mother_Any" },
    [POR.OtherCards.GRACEFUL_CHARITY_ID]    = { "UltraGreedier_Hard" },
    [POR.OtherCards.KING_OF_CLUBS_ID]       = { "MegaSatan_Any" },
    [POR.OtherCards.DISGRACEFUL_CHARITY_ID] = { "UltraGreedier_Any" },
    [SOUL_OF_NEHEMIAH_ID]                   = { "Hush_Any", "BossRush_Any" },
}
-- Every Radiant Card without a gate of its own falls back to the bulk Mom-lock; the Magician, Chariot and Hermit each carry their own instead
local RADIANT_BULK_REQUIRES = { "MomHard" }

-- Achievement each card unlock awards, published so unlockmanager.lua can grant them from the same flags gating the pool
POR.CardUnlockAchievements = {
    [POR.RadiantCards.MAGICIAN_ID]          = { Requires = CARD_REQUIRES[POR.RadiantCards.MAGICIAN_ID],          Achievement = "POR_Magician" },
    [POR.OtherCards.GRACEFUL_CHARITY_ID]    = { Requires = CARD_REQUIRES[POR.OtherCards.GRACEFUL_CHARITY_ID],    Achievement = "POR_Graceful" },
    [POR.OtherCards.KING_OF_CLUBS_ID]       = { Requires = CARD_REQUIRES[POR.OtherCards.KING_OF_CLUBS_ID],       Achievement = "POR_KClubs" },
    [POR.OtherCards.DISGRACEFUL_CHARITY_ID] = { Requires = CARD_REQUIRES[POR.OtherCards.DISGRACEFUL_CHARITY_ID], Achievement = "POR_Disgraceful" },
    [SOUL_OF_NEHEMIAH_ID]                   = { Requires = CARD_REQUIRES[SOUL_OF_NEHEMIAH_ID],                   Achievement = "POR_SoulNehemiah" },
    RadiantBulk                             = { Requires = RADIANT_BULK_REQUIRES,                                Achievement = "POR_RCards" },
}
for _, id in ipairs({
    POR.RadiantCards.FOOL_ID, POR.RadiantCards.PRIESTESS_ID, POR.RadiantCards.EMPRESS_ID,
    POR.RadiantCards.EMPEROR_ID, POR.RadiantCards.HIEROPHANT_ID, POR.RadiantCards.LOVERS_ID,
    POR.RadiantCards.JUSTICE_ID, POR.RadiantCards.FORTUNE_ID, POR.RadiantCards.STRENGTH_ID,
    POR.RadiantCards.HANGED_ID, POR.RadiantCards.DEATH_ID, POR.RadiantCards.TEMPERANCE_ID, POR.RadiantCards.DEVIL_ID,
    POR.RadiantCards.TOWER_ID, POR.RadiantCards.STAR_ID, POR.RadiantCards.MOON_ID, POR.RadiantCards.SUN_ID,
    POR.RadiantCards.JUDGEMENT_ID, POR.RadiantCards.WORLD_ID,
}) do
    if id and id ~= 0 then
        CARD_REQUIRES[id] = RADIANT_BULK_REQUIRES
    end
end

-- Cards a challenge reward gates, keyed to the achievement that challenge awards since no boss kill flag ever covers them
local CARD_ACHIEVEMENT_REQUIRES = {
    [POR.OtherCards.MISPRINTED_JUSTICE_ID]    = "POR_MJustice",
    [POR.OtherCards.MISPRINTED_HIEROPHANT_ID] = "POR_MHierophant",
}

-- True if the card's own achievement is unlocked, or if `id` clears both gates: every required flag set, and the prerequisite achievement earned where it names one
local function isCardUnlocked(id)
    local unlockDef = POR.CardUnlockAchievements[id]
    if unlockDef and POR.AchievementUnlocked and POR.AchievementUnlocked(unlockDef.Achievement) then return true end
    local achievement = CARD_ACHIEVEMENT_REQUIRES[id]
    if achievement and not (POR.AchievementUnlocked and POR.AchievementUnlocked(achievement)) then return false end

    local requires = CARD_REQUIRES[id]
    return not requires or POR:UnlockMet(requires)
end

-- Picks a random currently-unlocked candidate from `candidates`, or nil if every candidate is locked
local function pickUnlockedCandidate(candidates, rng)
    local pool = {}
    for _, id in ipairs(candidates) do
        if isCardUnlocked(id) then
            table.insert(pool, id)
        end
    end
    if #pool == 0 then return nil end
    return pool[rng:RandomInt(#pool) + 1]
end

-- The game never rolls modded tarot_reverse cards: a reversed tarot only appears by flipping a rolled tarot to its own reverse, about 1 roll in 8 (measured 148 of 1183)
local REVERSE_FLIP_CHANCE = 0.125
local VANILLA_REVERSE_COUNT = REVERSE_TAROT_MAX - REVERSE_TAROT_MIN + 1
local DEFAULT_RADIANT_WEIGHT = 0.667
local RADIANT_IDS = {}
for key, id in pairs(POR.RadiantCards) do
    if type(key) == "string" and key:sub(-3) == "_ID" and type(id) == "number" and id > 0 then
        table.insert(RADIANT_IDS, id)
    end
end
table.sort(RADIANT_IDS)

local radiantWeights

-- Each Radiant Card's weight= from pocketitems.xml, read once; weight 1 would make it as common as one vanilla reversed tarot
local function getRadiantWeights()
    if radiantWeights then return radiantWeights end
    radiantWeights = {}
    for _, id in ipairs(RADIANT_IDS) do
        local entry = XMLData and XMLData.GetEntryById and XMLData.GetEntryById(XMLNode.CARD, id)
        radiantWeights[id] = tonumber(entry and entry.weight) or DEFAULT_RADIANT_WEIGHT
    end
    return radiantWeights
end

-- On a tarot roll each unlocked Radiant Card comes up weight times as often as one vanilla reversed tarot does; locked ones drop out without raising the rest
local function rollRadiant(rng)
    local weights, pool = getRadiantWeights(), {}
    local config = Isaac.GetItemConfig()
    for _, id in ipairs(RADIANT_IDS) do
        local card = config:GetCard(id)
        if card and card:IsAvailable() then
            table.insert(pool, { id = id, weight = weights[id] })
        end
    end
    if #pool == 0 then return nil end
    local roll = rng:RandomFloat() * VANILLA_REVERSE_COUNT / REVERSE_FLIP_CHANCE
    for _, entry in ipairs(pool) do
        if roll < entry.weight then return entry.id end
        roll = roll - entry.weight
    end
    return nil
end

-- Rolls a chance to swap a freshly rolled vanilla card for a Radiant Card or a random unlocked custom card of the same category
function CARD_POOL.OnGetCard(_, rng, card)
    if (card >= TAROT_MIN and card <= TAROT_MAX) or (card >= REVERSE_TAROT_MIN and card <= REVERSE_TAROT_MAX) then
        local radiant = rollRadiant(rng)
        if radiant then return radiant end
    end

    local chance, candidates
    if card >= TAROT_MIN and card <= TAROT_MAX then
        chance, candidates = TAROT_CHANCE, ALL_CARD_IDS
    elseif card >= REVERSE_TAROT_MIN and card <= REVERSE_TAROT_MAX then
        chance, candidates = REVERSE_TAROT_CHANCE, ALL_CARD_IDS
    elseif card >= SUIT_MIN and card <= SUIT_MAX then
        chance, candidates = SUIT_CHANCE, SUIT_CARD_IDS
    elseif card >= SPECIAL_MIN and card <= SPECIAL_MAX then
        chance, candidates = SPECIAL_CHANCE, SPECIAL_CARD_IDS
    elseif card >= RUNE_MIN and card <= RUNE_MAX then
        chance, candidates = RUNE_CHANCE, RUNE_CARD_IDS
    else
        return
    end

    if #candidates == 0 or rng:RandomFloat() >= chance then return end

    return pickUnlockedCandidate(candidates, rng)
end

local BOOSTER_PACK_SHIFT = 35
local BOOSTER_PACK_WARMUP = 3
local boosterPackFrame

-- Booster Pack spawns its cards inside the pickup itself without the card roll callback, so the frame it opens is marked for the card inits that follow
function CARD_POOL.OnBoosterPackAdd(_, collectible)
    if collectible ~= CollectibleType.COLLECTIBLE_BOOSTER_PACK then return end
    boosterPackFrame = Game():GetFrameCount()
end

-- Closes the Booster Pack window once the pack is held, so no later card counts as one of its own
function CARD_POOL.OnBoosterPackAdded()
    boosterPackFrame = nil
end

-- Gives each card the Booster Pack spawns the same swap as a normal card roll, seeded from the card itself and only while the pack opens, so nothing re-rolls on re-entry or Continue; cards that are not vanilla, or spawn outside the pack, stay as they are
function CARD_POOL.OnBoosterPackCardInit(_, pickup)
    if boosterPackFrame ~= Game():GetFrameCount() then return end
    local rng = RNG()
    rng:SetSeed(math.max(pickup.InitSeed, 1), BOOSTER_PACK_SHIFT)
    for _ = 1, BOOSTER_PACK_WARMUP do rng:Next() end
    local card = CARD_POOL.OnGetCard(nil, rng, pickup.SubType)
    if card and card ~= pickup.SubType then
        pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_TAROTCARD, card, true, true, true)
    end
end

return CARD_POOL
