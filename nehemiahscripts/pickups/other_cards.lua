local game = POR.game

local OTHER_CARDS = {}
POR.OtherCards = OTHER_CARDS

-- Card ids, looked up by the "hud" attribute in pocketitems.xml
OTHER_CARDS.MISPRINTED_HIEROPHANT_ID = POR.Cards.MISPRINTED_HIEROPHANT
OTHER_CARDS.MISPRINTED_JUSTICE_ID    = POR.Cards.MISPRINTED_JUSTICE
OTHER_CARDS.SUICIDE_KING_ID          = POR.Cards.SUICIDE_KING
OTHER_CARDS.KING_OF_CLUBS_ID         = POR.Cards.KING_OF_CLUBS
OTHER_CARDS.JACK_OF_DIAMONDS_ID      = POR.Cards.JACK_OF_DIAMONDS
OTHER_CARDS.GRACEFUL_CHARITY_ID      = POR.Cards.GRACEFUL_CHARITY
OTHER_CARDS.DISGRACEFUL_CHARITY_ID   = POR.Cards.DISGRACEFUL_CHARITY

local SetCardFront = POR.SetCardFront -- defined in radiant_cards.lua, which loads first

SetCardFront(OTHER_CARDS.MISPRINTED_HIEROPHANT_ID, "MPHierophant")
SetCardFront(OTHER_CARDS.MISPRINTED_JUSTICE_ID, "MPJustice")
SetCardFront(OTHER_CARDS.SUICIDE_KING_ID, "SRSuicideKing")
SetCardFront(OTHER_CARDS.KING_OF_CLUBS_ID, "SRKingofClubs")
SetCardFront(OTHER_CARDS.JACK_OF_DIAMONDS_ID, "SRJackofDiamonds")
SetCardFront(OTHER_CARDS.GRACEFUL_CHARITY_ID, "GracefulCharity")
SetCardFront(OTHER_CARDS.DISGRACEFUL_CHARITY_ID, "DisgracefulCharity")

-- Spawns 2 Cement Hearts below Isaac
function OTHER_CARDS:MisprintedHierophant(player)
    local room = game:GetRoom()

    for i = 1, 2 do
        local offset = Vector((i == 1) and -20 or 20, 0)
        local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 40) + offset, 40)
        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, POR.CementHeart.SUBTYPE_SINGLE, pos, Vector.Zero, player)
    end
end
-- Spawns 2-4 chests, or the given count: mostly Old Chests, sometimes Chests, rarely Haunted
function OTHER_CARDS:MisprintedJustice(player, count)
    local room = game:GetRoom()
    count = count or math.random(2, 4)

    for i = 1, count do
        local variant = PickupVariant.PICKUP_OLDCHEST
        if math.random() < 0.5 then
            variant = PickupVariant.PICKUP_CHEST
            if math.random() < 0.5 then
                variant = PickupVariant.PICKUP_HAUNTEDCHEST
            end
        end

        local angle = (i - 1) * (360 / count) + math.random() * 20 - 10
        local offset = Vector.FromAngle(angle) * 40
        local pos = room:FindFreePickupSpawnPosition(player.Position + offset, 40)
        Isaac.Spawn(EntityType.ENTITY_PICKUP, variant, 0, pos, Vector.Zero, player)
    end
end
-- Spawns 4 pedestal items; once 2 are taken, clears the rest and triggers Plan C
function OTHER_CARDS:SuicideKing(player)
    local room = game:GetRoom()
    local pool = game:GetItemPool()
    local seed = room:GetSpawnSeed()

    local pedestals = {}
    local items = {}
    for i = 1, 4 do
        local itemId = pool:GetCollectible(ItemPoolType.POOL_TREASURE, true, seed + i, CollectibleType.COLLECTIBLE_NULL)
        local angle = (i - 1) * 90 + math.random() * 20 - 10
        local offset = Vector.FromAngle(angle) * 50
        local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 60) + offset, 40)
        local pedestal = Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, itemId, pos, Vector.Zero, player)
        table.insert(pedestals, GetPtrHash(pedestal))
        table.insert(items, pedestal.SubType) -- the real, engine-assigned item (itemId may still be rerolled)
    end

    player:GetData().POR_SuicideKingPedestals = pedestals
    player:GetData().POR_SuicideKingItems = items
    player:GetData().POR_SuicideKingCollectedCount = 0
end

-- Clears every pedestal still tracked in `hashes` on a best-effort basis, spawning the poof effect in the same frame as the removal so the puff reads as the moment it disappears
local function RemoveTrackedPedestals(hashes)
    if not hashes or #hashes == 0 then return end
    local existing = Isaac.FindByType(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE)
    for _, hash in ipairs(hashes) do
        for _, ent in ipairs(existing) do
            if GetPtrHash(ent) == hash then
                Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.POOF01, 0, ent.Position, Vector.Zero, nil)
                ent:Remove()
            end
        end
    end
end

-- Collection is detected via the item landing in inventory, since watching the pedestal disappear is unreliable
function OTHER_CARDS.OnSuicideKingItemAdded(player, collectibleType)
    local pData = player:GetData()
    local items = pData.POR_SuicideKingItems
    if not items then return end

    for i, itemId in ipairs(items) do
        if itemId == collectibleType then
            table.remove(items, i)
            pData.POR_SuicideKingCollectedCount = (pData.POR_SuicideKingCollectedCount or 0) + 1
            break
        end
    end

    if pData.POR_SuicideKingCollectedCount >= 2 then
        RemoveTrackedPedestals(pData.POR_SuicideKingPedestals)
        pData.POR_SuicideKingPedestals = nil
        pData.POR_SuicideKingItems = nil
        pData.POR_SuicideKingCollectedCount = nil
        player:UseActiveItem(CollectibleType.COLLECTIBLE_PLAN_C, UseFlag.USE_NOANNOUNCER | UseFlag.USE_NOANIM | UseFlag.USE_OWNED)
    end
end

-- Clears Suicide King/Graceful Charity tracking on room or floor change, since the pedestals become unreachable
function OTHER_CARDS.ClearPedestalTracking(player)
    local pData = player:GetData()
    pData.POR_SuicideKingPedestals = nil
    pData.POR_SuicideKingItems = nil
    pData.POR_SuicideKingCollectedCount = nil
    pData.POR_GracefulCharityPedestals = nil
    pData.POR_GracefulCharityItems = nil
end
-- Destroys all pickups in the room; each has a 20% chance to become a live Giga Bomb instead
function OTHER_CARDS:KingOfClubs(player)
    for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP)) do
        local pos = ent.Position
        ent:Remove()
        if math.random() < 0.2 then
            Isaac.Spawn(4, 17, 0, pos, Vector.Zero, player)
        end
    end
end
-- Turns every coin (and any Quarter pedestal) into a Nickel, then spawns a Penny
function OTHER_CARDS:JackOfDiamonds(player)
    for _, ent in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP)) do
        local pickup = ent:ToPickup()
        if pickup then
            if pickup.Variant == PickupVariant.PICKUP_COIN then
                pickup.SubType = CoinSubType.COIN_NICKEL
            elseif pickup.Variant == PickupVariant.PICKUP_COLLECTIBLE and pickup.SubType == CollectibleType.COLLECTIBLE_QUARTER then
                pickup:Morph(PickupVariant.PICKUP_COIN, CoinSubType.COIN_NICKEL, true, true, true)
            end
        end
    end

    local room = game:GetRoom()
    local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 40), 40)
    Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COIN, CoinSubType.COIN_PENNY, pos, Vector.Zero, player)
end
-- Spawns 3 pedestal items; once 1 is taken, removes the other 2. Pulls from POOL_TREASURE directly since GetPoolForRoom only maps special rooms.
function OTHER_CARDS:GracefulCharity(player)
    local room = game:GetRoom()
    local pool = game:GetItemPool()
    local seed = room:GetSpawnSeed()

    local pedestals = {}
    local items = {}
    for i = 1, 3 do
        local itemId = pool:GetCollectible(ItemPoolType.POOL_TREASURE, true, seed + i, CollectibleType.COLLECTIBLE_NULL)
        local angle = (i - 1) * 120 + math.random() * 20 - 10
        local offset = Vector.FromAngle(angle) * 50
        local pos = room:FindFreePickupSpawnPosition(player.Position + Vector(0, 60) + offset, 40)
        local pedestal = Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, itemId, pos, Vector.Zero, player)
        table.insert(pedestals, GetPtrHash(pedestal))
        table.insert(items, pedestal.SubType)
    end

    player:GetData().POR_GracefulCharityPedestals = pedestals
    player:GetData().POR_GracefulCharityItems = items
end

-- Called from MC_POST_ADD_COLLECTIBLE; once any Graceful Charity item lands in the inventory, removes the rest
function OTHER_CARDS.OnGracefulCharityItemAdded(player, collectibleType)
    local pData = player:GetData()
    local items = pData.POR_GracefulCharityItems
    if not items then return end

    local matched = false
    for _, itemId in ipairs(items) do
        if itemId == collectibleType then
            matched = true
            break
        end
    end
    if not matched then return end

    RemoveTrackedPedestals(pData.POR_GracefulCharityPedestals)
    pData.POR_GracefulCharityPedestals = nil
    pData.POR_GracefulCharityItems = nil
end
-- Snapshots the Isaac key/coin/bomb counts on floor entry, for DisgracefulCharity to diff against
function OTHER_CARDS.SnapshotDisgracefulCharity(player)
    player:GetData().POR_DisgracefulCharitySnapshot = {
        Keys = player:GetNumKeys(),
        Coins = player:GetNumCoins(),
        Bombs = player:GetNumBombs(),
    }
end

-- Refunds only the shortfall below the floor-entry snapshot per resource (e.g. enter with 20 coins/10 keys/5 bombs, later at 25/4/0 -> +6 keys, +5 bombs), so repeat uses just top up further spending
function OTHER_CARDS:DisgracefulCharity(player)
    local snapshot = player:GetData().POR_DisgracefulCharitySnapshot
    if not snapshot then return end

    local keysShort = snapshot.Keys - player:GetNumKeys()
    local coinsShort = snapshot.Coins - player:GetNumCoins()
    local bombsShort = snapshot.Bombs - player:GetNumBombs()

    if keysShort > 0 then player:AddKeys(keysShort) end
    if coinsShort > 0 then player:AddCoins(coinsShort) end
    if bombsShort > 0 then player:AddBombs(bombsShort) end
end

-- Maps each card id to the handler function
local CARD_HANDLERS = {
    [OTHER_CARDS.MISPRINTED_HIEROPHANT_ID] = OTHER_CARDS.MisprintedHierophant,
    [OTHER_CARDS.MISPRINTED_JUSTICE_ID]    = OTHER_CARDS.MisprintedJustice,
    [OTHER_CARDS.SUICIDE_KING_ID]          = OTHER_CARDS.SuicideKing,
    [OTHER_CARDS.KING_OF_CLUBS_ID]         = OTHER_CARDS.KingOfClubs,
    [OTHER_CARDS.JACK_OF_DIAMONDS_ID]      = OTHER_CARDS.JackOfDiamonds,
    [OTHER_CARDS.GRACEFUL_CHARITY_ID]      = OTHER_CARDS.GracefulCharity,
    [OTHER_CARDS.DISGRACEFUL_CHARITY_ID]   = OTHER_CARDS.DisgracefulCharity,
}

-- Dispatches to the effect stub for the matching card on use
function OTHER_CARDS.UseCard(card, player)
    local handler = CARD_HANDLERS[card]
    if handler and not POR.CardHandlerReplaced(card, player) then
        handler(OTHER_CARDS, player)
    end
end

-- World-pickup art per card, handled by the shared card pickup callbacks in radiant_cards.lua
for _, id in ipairs({ OTHER_CARDS.MISPRINTED_HIEROPHANT_ID, OTHER_CARDS.MISPRINTED_JUSTICE_ID }) do
    POR.RegisterCardPickupSprite(id, "gfx/radiant_cards.anm2")
end
for _, id in ipairs({ OTHER_CARDS.SUICIDE_KING_ID, OTHER_CARDS.KING_OF_CLUBS_ID, OTHER_CARDS.JACK_OF_DIAMONDS_ID }) do
    POR.RegisterCardPickupSprite(id, "gfx/foil_cards.anm2")
end
for _, id in ipairs({ OTHER_CARDS.GRACEFUL_CHARITY_ID, OTHER_CARDS.DISGRACEFUL_CHARITY_ID }) do
    POR.RegisterCardPickupSprite(id, "gfx/yugioh.anm2")
end

--#region Callbacks

function OTHER_CARDS.OnUseCard(_, card, player)
    OTHER_CARDS.UseCard(card, player)
end

function OTHER_CARDS.OnAddCollectible(_, collectibleType, charge, firstTime, slot, varData, player)
    OTHER_CARDS.OnSuicideKingItemAdded(player, collectibleType)
    OTHER_CARDS.OnGracefulCharityItemAdded(player, collectibleType)
end

function OTHER_CARDS.OnNewRoom()
    POR:ForEachPlayer(OTHER_CARDS.ClearPedestalTracking)
end

function OTHER_CARDS.OnNewLevel()
    POR:ForEachPlayer(OTHER_CARDS.ClearPedestalTracking)
    POR:ForEachPlayer(OTHER_CARDS.SnapshotDisgracefulCharity)
end

--#endregion

return OTHER_CARDS