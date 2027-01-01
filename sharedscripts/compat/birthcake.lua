-- Compat with Birthcake: Rebaked; every function checks the BirthcakeRebaked global when it runs, so load order does not matter and each one no-ops when the mod is absent

local BIRTHCAKE_COMPAT = {}
POR.BirthcakeCompat = BIRTHCAKE_COMPAT

local NEHEMIAH_TYPE = POR.PlayerTypes.NEHEMIAH
local TAINTED_NEHEMIAH_TYPE = POR.PlayerTypes.CONDEMNED

local UPGRADED_MULT = 2
local CONCRETE_MITES_MIN, CONCRETE_MITES_MAX = 1, 3
local CONCRETE_MITES_COAL_MULT = 1.25
local FIRE_SEEK_ENEMY_RADIUS = 120
local FIRE_REACH = 12
local FIRE_FIELD_REFRESH_FRAMES = 15
local FIRE_ENEMY_CHECK_FRAMES = 6
local FIRE_BURST_STEPS = 3
local FIRE_NEIGHBOURS = { {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1} }

local ROCK_SPIDER_SHELLS = {
    [0] = POR.ROCK_SPIDER_ROCK,
    [1] = POR.ROCK_SPIDER_TINTED,
    [2] = POR.ROCK_SPIDER_COAL,
}

-- True when Mom's Box or a golden cake upgrades this character's cake, the way Birthcake Rebaked upgrades its own
local function cakeUpgraded(player, playerType)
    return BirthcakeRebaked:PlayerTypeHasBirthcake(player, playerType) and BirthcakeRebaked:GetTrinketMult(player) >= UPGRADED_MULT
end

-- EID line shown in gold only while the cake is upgraded, like Birthcake Rebaked's own
local function upgradedLine(text)
    return function(descObj)
        local cakeEID = BirthcakeRebaked.EID
        if not cakeEID or not cakeEID.TrinketMulti then return "" end
        local player = cakeEID:ClosestPlayerTo(descObj.Entity)
        if not player or cakeEID:TrinketMulti(player, descObj.ObjSubType) < UPGRADED_MULT then return "" end
        return "#{{ColorGold}}" .. text .. "{{CR}}"
    end
end

-- Registers both Nehemiahs' cake names, pickup text, sprites and EID lines once every mod has loaded
function BIRTHCAKE_COMPAT.Register()
    local api = BirthcakeRebaked and BirthcakeRebaked.API
    if not api then return end

    api:AddBirthcakePickupText(NEHEMIAH_TYPE, "Secret Friends", "Nehemiah's")
    api:AddTaintedBirthcakePickupText(TAINTED_NEHEMIAH_TYPE, "Concrete Mites", NEHEMIAH_TYPE, "Tainted Nehemiah's", "The Condemned's")
    api:AddBirthcakeSprite(NEHEMIAH_TYPE, { SpritePath = "gfx/items/trinkets/nehemiah_birthcake.png" })
    api:AddBirthcakeSprite(TAINTED_NEHEMIAH_TYPE, { SpritePath = "gfx/items/trinkets/nehemiahb_birthcake.png" })
    pcall(api.AddEIDDescription, api, NEHEMIAH_TYPE, { en_us = {
        "Rock Spiders, Tinted Rock Spiders and Coal Spiders are replaced with friendly Rock, Tinted Rock and Coal Rock Blue Spiders",
        upgradedLine("Rock Blue Spiders walk into lit fires to become Coal Blue Spiders"),
    } })
    pcall(api.AddEIDDescription, api, TAINTED_NEHEMIAH_TYPE, { en_us = {
        "{{CementHeart}} A Cement Heart breaking spawns 1-3 Rock Blue Spiders",
        upgradedLine("They are 1.25x as likely to be Coal Blue Spiders"),
    } })
end

-- First Nehemiah carrying the Birthcake, or nil
local function nehemiahWithCake()
    for i = 0, POR.game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if BirthcakeRebaked:PlayerTypeHasBirthcake(player, NEHEMIAH_TYPE) then return player end
    end
    return nil
end

-- Nehemiah's cake: an enemy Rock, Tinted Rock or Coal Spider is replaced on spawn by a friendly rock blue spider of the same kind
function BIRTHCAKE_COMPAT.RockSpiderInit(_, npc)
    if not BirthcakeRebaked or npc:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) then return end
    local shell = ROCK_SPIDER_SHELLS[npc.Variant]
    if not shell then return end
    local player = nehemiahWithCake()
    if not player then return end

    local position = npc.Position
    npc:Remove()
    POR.SpawnRockSpider(position, Vector.Zero, player, shell)
end

-- Tainted Nehemiah's cake, Concrete Mites: a breaking Cement Heart spawns 1-3 Rock Blue Spiders, 1.25x as likely to be Coal with the cake upgraded
function BIRTHCAKE_COMPAT.ConcreteMites(player)
    if not BirthcakeRebaked or not BirthcakeRebaked:PlayerTypeHasBirthcake(player, TAINTED_NEHEMIAH_TYPE) then return end
    local coalMult = cakeUpgraded(player, TAINTED_NEHEMIAH_TYPE) and CONCRETE_MITES_COAL_MULT or 1
    for _ = 1, math.random(CONCRETE_MITES_MIN, CONCRETE_MITES_MAX) do
        local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 4 + 2)
        POR.SpawnRockSpider(player.Position, vel, player, nil, coalMult)
    end
end

local fireField = { RoomKey = nil, NextRefresh = 0, Dist = nil, Fires = nil }

-- Lit fireplaces in the room; a put-out fire sits at 1 hit point or less
local function litFires()
    local fires = {}
    for _, fire in ipairs(Isaac.FindByType(EntityType.ENTITY_FIREPLACE)) do
        if fire.HitPoints > 1 and not fire:IsDead() then fires[#fires + 1] = fire end
    end
    return fires
end

-- True if a spider can walk through this grid cell
local function walkable(room, index)
    return room:GetGridCollision(index) == GridCollisionClass.COLLISION_NONE
end

-- Walking distance from each cell to the nearest lit fire, shared by all spiders and rebuilt every few frames
local function refreshFireField()
    local room = POR.game:GetRoom()
    local level = POR.game:GetLevel()
    local roomKey = level:GetCurrentRoomIndex() .. ":" .. room:GetDecorationSeed()
    local frame = POR.game:GetFrameCount()
    if fireField.RoomKey == roomKey and frame < fireField.NextRefresh then return fireField end
    fireField.RoomKey = roomKey
    fireField.NextRefresh = frame + FIRE_FIELD_REFRESH_FRAMES

    local fires = litFires()
    fireField.Fires = fires
    if #fires == 0 then
        fireField.Dist = nil
        return fireField
    end

    local width, size = room:GetGridWidth(), room:GetGridSize()
    local dist, queue, head = {}, {}, 1
    for _, fire in ipairs(fires) do
        local index = room:GetGridIndex(fire.Position)
        if index >= 0 and not dist[index] then
            dist[index] = 0
            queue[#queue + 1] = index
        end
    end
    while head <= #queue do
        local index = queue[head]
        head = head + 1
        local x, y = index % width, index // width
        for _, step in ipairs(FIRE_NEIGHBOURS) do
            local nx, ny = x + step[1], y + step[2]
            local nextIndex = ny * width + nx
            local diagonalClear = step[1] == 0 or step[2] == 0
                or (walkable(room, y * width + nx) and walkable(room, ny * width + x))
            if nx >= 0 and nx < width and nextIndex >= 0 and nextIndex < size and not dist[nextIndex]
                and diagonalClear and walkable(room, nextIndex) then
                dist[nextIndex] = dist[index] + 1
                queue[#queue + 1] = nextIndex
            end
        end
    end
    fireField.Dist = dist
    return fireField
end

-- Next tile on the way to the nearest lit fire, or the fire itself once beside it; nil if none can be reached
local function nextFireStep(field, position)
    local room = POR.game:GetRoom()
    local index = room:GetGridIndex(position)
    local here = index >= 0 and field.Dist[index]
    if not here then return nil end

    local best, bestDist = nil, here
    local width = room:GetGridWidth()
    local x, y = index % width, index // width
    for _, step in ipairs(FIRE_NEIGHBOURS) do
        local nextIndex = (y + step[2]) * width + (x + step[1])
        local d = field.Dist[nextIndex]
        if d and d < bestDist then best, bestDist = nextIndex, d end
    end
    if bestDist == 0 or not best then
        local nearest, nearestDist = nil, math.huge
        for _, fire in ipairs(field.Fires) do
            local d = fire.Position:DistanceSquared(position)
            if d < nearestDist then nearest, nearestDist = fire, d end
        end
        return nearest and nearest.Position
    end
    return room:GetGridPosition(best)
end

-- Where one burst should go: the furthest of the next few tiles on the route that the spider can reach in a straight line
local function burstTarget(field, position)
    local room = POR.game:GetRoom()
    local target = nextFireStep(field, position)
    if not target then return nil end
    local point = target
    for _ = 2, FIRE_BURST_STEPS do
        local nextPoint = nextFireStep(field, point)
        if not nextPoint or nextPoint:Distance(point) < 1 or not room:CheckLine(position, nextPoint, 0) then break end
        point = nextPoint
    end
    return point
end

-- True if the spider has walked into a lit fire
local function touchingFire(field, spider)
    for _, fire in ipairs(field.Fires) do
        if fire:Exists() and fire.HitPoints > 1 and fire.Position:Distance(spider.Position) <= fire.Size + spider.Size + FIRE_REACH then return true end
    end
    return false
end

-- True if an enemy is close, checked every few frames per spider
local function enemyNear(spider, data)
    if not data.POR_FireSeekEnemyCheck or spider.FrameCount >= data.POR_FireSeekEnemyCheck then
        data.POR_FireSeekEnemyCheck = spider.FrameCount + FIRE_ENEMY_CHECK_FRAMES
        data.POR_FireSeekEnemyNear = false
        for _, ent in ipairs(Isaac.FindInRadius(spider.Position, FIRE_SEEK_ENEMY_RADIUS, EntityPartition.ENEMY)) do
            if ent.Type ~= EntityType.ENTITY_FIREPLACE and ent:IsVulnerableEnemy() and not ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) then
                data.POR_FireSeekEnemyNear = true
                break
            end
        end
    end
    return data.POR_FireSeekEnemyNear
end

-- Nehemiah's upgraded cake: Rock Blue Spiders walk into lit fires and become Coal Blue Spiders, unless an enemy is close; the spider keeps its own rests and bursts, and only where a burst goes changes, aimed at the route to the fire on the frame the burst begins
function BIRTHCAKE_COMPAT.RockSpiderSeekFire(_, spider)
    if not BirthcakeRebaked then return end
    local data = spider:GetData()
    if data.POR_RockShell ~= POR.ROCK_SPIDER_ROCK then return end
    local player = spider.Player
    if not player or not cakeUpgraded(player, NEHEMIAH_TYPE) then return end

    local hasTarget = spider.TargetPosition:LengthSquared() > 0
    local burstStart = hasTarget and not data.POR_FireSeekHadTarget
    data.POR_FireSeekHadTarget = hasTarget

    local field = refreshFireField()
    if not field.Dist then return end
    if touchingFire(field, spider) then
        POR.SetRockSpiderShell(spider, POR.ROCK_SPIDER_COAL)
        Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.POOF01, 0, spider.Position, Vector.Zero, spider)
        SFXManager():Play(SoundEffect.SOUND_FIREDEATH_HISS, 0.6)
        return
    end
    if not burstStart or enemyNear(spider, data) then return end

    local target = burstTarget(field, spider.Position)
    if not target then return end
    spider.TargetPosition = target
end

return BIRTHCAKE_COMPAT
