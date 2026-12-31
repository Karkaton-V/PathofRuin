-- Compat with Epiphany; every function checks the Epiphany global when it runs, so load order does not matter and each one no-ops when the mod is absent

local EPIPHANY_COMPAT = {}
POR.EpiphanyCompat = EPIPHANY_COMPAT

local ANCIENT_MARK_CHANCE = 0.33
local COLLAPSE_DAMAGE_MULT = 1.5
local BROKEN_PILLAR_VARIANT = 324
local ROCK_BROKEN_STATE = 2
local ROCK_STANDING_STATE = 1
local PILLAR_STONE_KIND_MULT = 2
local GEOCACHE_TINTED_MULT = 2
local SHEEP_IFRAME_SHARE = 0.75
local BASE_HIT_IFRAMES = 60
local PLAYER_TO_FAMILIAR_FRAMES = 0.5
local ROTTEN_CORE_BOSS_HP_BASE = 100
local ROTTEN_CORE_BOSS_HP_PER_STAGE = 75

-- True if the player carries Nehemiah's Hammer and the named Epiphany item
local function holdsWithHammer(player, itemName)
    if not player or not player:HasCollectible(POR.Items.NEHEMIAHS_HAMMER) then return false end
    local id = Isaac.GetItemIdByName(itemName)
    return id ~= nil and id > 0 and player:HasCollectible(id)
end

-- Ancient One's Mark: a stone hit has a 33% chance to give the enemy Epiphany's Psychic Collapse, sized from the hit like the item's own tears
function EPIPHANY_COMPAT.AncientMarkCollapse(enemy, player, damage)
    local collapse = Epiphany and Epiphany.PSYCHIC_COLLAPSE
    if not collapse or not collapse.AddStack or not holdsWithHammer(player, "Ancient One's Mark") then return end
    if enemy:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) or enemy:HasEntityFlags(EntityFlag.FLAG_CHARM) then return end
    if math.random() >= ANCIENT_MARK_CHANCE then return end

    local mark = Epiphany.Item and Epiphany.Item.ANCIENT_ONES_MARK
    local mult = (mark and mark.DMG_MULTIPLIER) or COLLAPSE_DAMAGE_MULT
    collapse:AddStack(enemy, (damage or player.Damage) * mult)
end

-- Dark Rock: a tinted stone drops a black heart wherever it would have dropped a soul heart
function EPIPHANY_COMPAT.DarkRockTintedPickup(choice, player)
    if not Epiphany or not holdsWithHammer(player, "Dark Rock") then return nil end
    if choice[1] == PickupVariant.PICKUP_HEART and choice[2] == HeartSubType.HEART_SOUL then
        return { PickupVariant.PICKUP_HEART, HeartSubType.HEART_BLACK }
    end
    return nil
end

-- Isaac's own i-frames from a hit, in player frames: doubled by Blind Rage and by Woolen Blanket
local function isaacHitIFrames(player)
    local frames = BASE_HIT_IFRAMES
    if player:HasTrinket(TrinketType.TRINKET_BLIND_RAGE) then frames = frames * 2 end
    if player:HasCollectible(POR.Items.WOOLEN_BLANKET) then frames = frames * 2 end
    return frames
end

-- Woolen Cap + Woolen Blanket: a sheep that survives a hit stays invincible for 75% of Isaac's i-frame time
function EPIPHANY_COMPAT.WoolenCapSheepIFrames(_, entity)
    local cap = Epiphany and Epiphany.Item and Epiphany.Item.WOOLEN_CAP
    if not cap or entity.Variant ~= cap.FAMILIAR_ID or entity:HasMortalDamage() then return end
    local sheep = entity:ToFamiliar()
    local player = sheep and sheep.Player
    if not player or not player:HasCollectible(POR.Items.WOOLEN_BLANKET) then return end

    local data = entity:GetData()
    local frames = math.floor(isaacHitIFrames(player) * SHEEP_IFRAME_SHARE * PLAYER_TO_FAMILIAR_FRAMES)
    data.EP_SheepIFrames = math.max(data.EP_SheepIFrames or 0, frames)
end

-- True if anyone carries Epiphany's Broken Pillar
local function anyoneHasBrokenPillar()
    local pillar = Epiphany and Epiphany.Item and Epiphany.Item.BROKEN_PILLAR
    return pillar ~= nil and PlayerManager.AnyoneHasCollectible(pillar.ID)
end

-- First player carrying the given collectible, or nil
local function firstWith(item)
    for i = 0, POR.game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if player:HasCollectible(item) then return player end
    end
    return nil
end

-- Broken Pillar + Hammer: after Epiphany places its pillars, each one is rebuilt as a Super Special rock, remembered in the room save
function EPIPHANY_COMPAT.PillarsToSuperSpecial()
    if not anyoneHasBrokenPillar() or not firstWith(POR.Items.NEHEMIAHS_HAMMER) then return end

    local room = POR.game:GetRoom()
    local roomSave = POR:RoomSave()
    for index = 0, room:GetGridSize() - 1 do
        local grid = room:GetGridEntity(index)
        if grid and grid:GetType() == GridEntityType.GRID_ROCK and grid:GetVariant() == BROKEN_PILLAR_VARIANT and grid.State ~= ROCK_BROKEN_STATE then
            local seed = grid:GetSaveState().SpawnSeed
            room:RemoveGridEntityImmediate(index, 0, false)
            room:SpawnGridEntity(index, GridEntityType.GRID_ROCK_SS, 0, seed, 0)
            if roomSave then
                roomSave.POR_PillarRocks = roomSave.POR_PillarRocks or {}
                roomSave.POR_PillarRocks[tostring(index)] = true
            end
        end
    end
end

-- Pays out a rebuilt pillar rock once: an extra stone twice as likely to be tinted or fool's gold
local function payPillarRock(saved, index, position)
    saved[index] = nil
    local player = firstWith(POR.Items.NEHEMIAHS_HAMMER) or Isaac.GetPlayer(0)
    POR.ROCKTABLE:SpawnBoulder(POR:FindFreeRockPosition(position), player, PILLAR_STONE_KIND_MULT, PILLAR_STONE_KIND_MULT)
end

-- Broken Pillar: a rebuilt Super Special rock pays out when it breaks; with the Chisel a broken pillar drops stones like a Hammer swing
function EPIPHANY_COMPAT.PillarRockDestroy(_, rock, gridType)
    if not Epiphany then return end
    local rockType = gridType or rock:GetType()
    local roomSave = POR:RoomSave()
    local saved = roomSave and roomSave.POR_PillarRocks
    local index = tostring(rock:GetGridIndex())

    if rockType == GridEntityType.GRID_ROCK_SS and saved and saved[index] then
        payPillarRock(saved, index, rock.Position)
    elseif rockType == GridEntityType.GRID_ROCK and rock:GetVariant() == BROKEN_PILLAR_VARIANT then
        local player = firstWith(POR.Items.NEHEMIAHS_CHISEL)
        if player then POR:DropRocks(player, rock.Position) end
    end
end

-- Broken Pillar: Super Special rocks do not always report breaking, so each frame the rebuilt ones are checked and a broken one pays out
function EPIPHANY_COMPAT.PillarRockWatch()
    local roomSave = Epiphany and POR:RoomSave()
    local saved = roomSave and roomSave.POR_PillarRocks
    if not saved or next(saved) == nil then return end

    local room = POR.game:GetRoom()
    for index in pairs(saved) do
        local grid = room:GetGridEntity(tonumber(index))
        if not grid or grid:GetType() ~= GridEntityType.GRID_ROCK_SS or grid.State ~= ROCK_STANDING_STATE then
            payPillarRock(saved, index, room:GetGridPosition(tonumber(index)))
        end
    end
end

-- Rotten Core + Golden Apple: the apple's rescue throws out maggots the way a boss of this floor would on death
function EPIPHANY_COMPAT.GoldenAppleMaggots(player)
    local core = Epiphany and Epiphany.Item and Epiphany.Item.ROTTEN_CORE
    if not core or not core.ThrowMaggot or not player:HasCollectible(core.ID) then return end

    local bossHp = ROTTEN_CORE_BOSS_HP_BASE + ROTTEN_CORE_BOSS_HP_PER_STAGE * POR.game:GetLevel():GetStage()
    local cap = (core.MAGGOT_DROP_CAP_BOSS or 40) + PlayerManager.GetNumCollectibles(core.ID) * 3
    for _ = 1, math.min(bossHp // 18, cap) do
        core:ThrowMaggot(player.Position, player)
    end
    for _, maggot in ipairs(Isaac.FindByType(EntityType.ENTITY_SMALL_MAGGOT)) do
        local data = maggot:GetData()
        if data.RottenCoreMaggot and data.ThrowTargetPos and maggot.FrameCount == 0 then
            data.POR_AppleMaggot = true
            maggot.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
        end
    end
end

-- Rotten Core + Golden Apple: an apple maggot can only be eaten once it lands, so Isaac does not eat them all mid-throw
function EPIPHANY_COMPAT.AppleMaggotLand(_, npc)
    local data = npc:GetData()
    if not data.POR_AppleMaggot or data.ThrowTargetPos then return end
    data.POR_AppleMaggot = nil
    npc.EntityCollisionClass = EntityCollisionClass.ENTCOLL_PLAYERONLY
end

-- Geocache: with the Hammer or Chisel, Nehemiah stones are twice as likely to be tinted
function EPIPHANY_COMPAT.GeocacheTintedChance(player)
    if not Epiphany or not POR.HammerSynergies.HoldsHammerOrChisel(player) then return end
    local geocache = Epiphany.Item and Epiphany.Item.GEOCACHE
    if geocache and player:HasCollectible(geocache.ID) then return GEOCACHE_TINTED_MULT, 1 end
end

local TARNISHED_JUDAS_FORMS = { "JUDAS1", "JUDAS2", "JUDAS", "JUDAS4", "JUDAS5" }

-- True if the player is in one of Epiphany's Tarnished Judas forms
local function isTarnishedJudas(player)
    local types = Epiphany and Epiphany.PlayerType
    if not types then return false end
    local playerType = player:GetPlayerType()
    for _, name in ipairs(TARNISHED_JUDAS_FORMS) do
        if types[name] == playerType then return true end
    end
    return false
end

-- True while Tarnished Judas holds more blue broken hearts than broken hearts, which only happens while the game puts his broken hearts back after a form swap
local function judasHeartsBeingRestored(player)
    return isTarnishedJudas(player) and Epiphany.GetBlueBrokenHearts ~= nil and Epiphany:GetBlueBrokenHearts(player) > player:GetBrokenHearts()
end

-- Tells Epiphany to leave alone the broken hearts the game puts back on Tarnished Judas after a form swap, so his blue broken hearts survive and he keeps his angel form
function EPIPHANY_COMPAT.JudasRestoreBrokenHearts(_, player, amount)
    if amount <= 0 or not judasHeartsBeingRestored(player) then return end
    local data = player:GetData()
    data.EP_IgnoreBrokenHeartChange = true
    data.POR_JudasIgnoreSet = true
end

-- Clears that skip flag once the hearts are in, in case Epiphany did not use it up, so later red broken hearts still convert as Epiphany intends
function EPIPHANY_COMPAT.JudasRestoreCleanup(_, player)
    local data = player:GetData()
    if not data.POR_JudasIgnoreSet then return end
    data.POR_JudasIgnoreSet = nil
    data.EP_IgnoreBrokenHeartChange = nil
end

return EPIPHANY_COMPAT
