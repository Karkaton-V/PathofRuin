local game = POR.game

local NEHEMIAH_TYPE = POR.PlayerTypes.NEHEMIAH
local TAINTED_NEHEMIAH_TYPE = POR.PlayerTypes.CONDEMNED
local NEHEMIAH_COSTUME = Isaac.GetCostumeIdByPath("gfx/characters/nehemiah_addon.anm2")
local NEHEMIAHB_COSTUME = Isaac.GetCostumeIdByPath("gfx/characters/nehemiahb_addon.anm2")
local NEHEMIAHSHAMMER_ITEM_ID = POR.Items.NEHEMIAHS_HAMMER
local BOOKOFEZRA_ITEM_ID = POR.Items.BOOK_OF_EZRA
local BOOKOFNEHEMIAH_ITEM_ID = POR.Items.BOOK_OF_NEHEMIAH

-- Lost art per character, keyed by player type; the Lost Curse leaves the type alone, so a live lookup still identifies them
local LOST_SHEETS = {}
if NEHEMIAH_TYPE and NEHEMIAH_TYPE > 0 then
    LOST_SHEETS[NEHEMIAH_TYPE] = "gfx/characters/costumes_nehemiah/NehemiahLost.png"
end
if TAINTED_NEHEMIAH_TYPE and TAINTED_NEHEMIAH_TYPE > 0 then
    LOST_SHEETS[TAINTED_NEHEMIAH_TYPE] = "gfx/characters/costumes_nehemiahb/CondemnedLost.png"
end

-- Character Inits
--- @param player EntityPlayer
function POR:NehemiahInit(player)
    if player:GetPlayerType() ~= NEHEMIAH_TYPE then
        return -- If not Nehemiah, exits
    end
    local sprite = player:GetSprite()

    sprite:Load("gfx/characters/nehemiah.anm2", true)
    player:AddNullCostume(NEHEMIAH_COSTUME)
    player:SetPocketActiveItem(NEHEMIAHSHAMMER_ITEM_ID, ActiveSlot.SLOT_POCKET, true) -- KeepInPools must stay true; false crashes the game when continuing a run
    player:AddTrinket(62, true)     -- 62 is TrinketType: SHINY_ROCK

    local pool = game:GetItemPool()
    pool:RemoveCollectible(NEHEMIAHSHAMMER_ITEM_ID)

end

function POR:TaintedNehemiahInit(player)
    if player:GetPlayerType() ~= TAINTED_NEHEMIAH_TYPE then
        return -- If not Tainted Nehemiah, exits
    end
    local sprite = player:GetSprite()
    local pool = game:GetItemPool()

    sprite:Load("gfx/characters/nehemiahb.anm2", true)
    player:AddNullCostume(NEHEMIAHB_COSTUME)

    player:SetPocketActiveItem(BOOKOFEZRA_ITEM_ID, ActiveSlot.SLOT_POCKET, true)
    pool:RemoveCollectible(BOOKOFEZRA_ITEM_ID)

    player:AddCollectible(POR.Items.PISTANTHROPHOBIA, 0, false)
    pool:RemoveCollectible(POR.Items.PISTANTHROPHOBIA)

    CustomHealthAPI.Library.AddHealth(player, POR.CementHeart.KEY, POR.CementHeart.MAX_HP) -- replaces the vanilla armor players.xml no longer grants
end

POR.NehemiahDamageMult = 1.15

-- Nehemiah's 1.15x character damage multiplier, applied after the flat damage ups
function POR.NehemiahDamageMultiplier(_, player)
    if player:GetPlayerType() ~= NEHEMIAH_TYPE then return end
    player.Damage = player.Damage * POR.NehemiahDamageMult
end

local TAINTED_TEARS_MULT = 0.9
local TAINTED_SHOT_SPEED_BONUS = 0.3

-- Tainted Nehemiah's 0.9x tears multiplier, applied after the flat tears ups, and his 1.3 base shot speed
function POR.TaintedNehemiahStats(_, player, cacheFlag)
    if player:GetPlayerType() ~= TAINTED_NEHEMIAH_TYPE then return end
    if cacheFlag == CacheFlag.CACHE_FIREDELAY then
        local tears = 30 / (player.MaxFireDelay + 1)
        player.MaxFireDelay = 30 / (tears * TAINTED_TEARS_MULT) - 1
    elseif cacheFlag == CacheFlag.CACHE_SHOTSPEED then
        player.ShotSpeed = player.ShotSpeed + TAINTED_SHOT_SPEED_BONUS
    end
end

-- Gives Nehemiah a Bombs Are Key pill at the start of each new run once the BET4 T3ST reward is earned, outside challenges
function POR.NehemiahStartingPill(_, isContinued)
    if isContinued or Isaac.GetChallenge() ~= Challenge.CHALLENGE_NULL then return end
    if not (POR.AchievementUnlocked and POR.AchievementUnlocked("POR_NehemiahPill")) then return end

    for i = 0, game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if player:GetPlayerType() == NEHEMIAH_TYPE then
            player:AddPill(game:GetItemPool():ForceAddPillEffect(PillEffect.PILLEFFECT_BOMBS_ARE_KEYS))
        end
    end
end

-- Puts the character anm2 and costume back a frame after a reroll item such as D4 or D100 rebuilds the player's costumes
function POR.NehemiahRestoreAfterReroll(_, _, _, player)
    POR.scrum_master_schedule.Schedule(1, function()
        if not player or not player:Exists() then return end

        local playerType = player:GetPlayerType()
        local costume, anm2
        if playerType == NEHEMIAH_TYPE then
            costume, anm2 = NEHEMIAH_COSTUME, "gfx/characters/nehemiah.anm2"
        elseif playerType == TAINTED_NEHEMIAH_TYPE then
            costume, anm2 = NEHEMIAHB_COSTUME, "gfx/characters/nehemiahb.anm2"
        else
            return
        end

        local sprite = player:GetSprite()
        if sprite:GetFilename() ~= anm2 then sprite:Load(anm2, true) end
        player:TryRemoveNullCostume(costume)
        player:AddNullCostume(costume)
    end)
end

local HAIR_COSTUMES = {}
if NEHEMIAH_TYPE and NEHEMIAH_TYPE > 0 then HAIR_COSTUMES[NEHEMIAH_TYPE] = NEHEMIAH_COSTUME end
if TAINTED_NEHEMIAH_TYPE and TAINTED_NEHEMIAH_TYPE > 0 then HAIR_COSTUMES[TAINTED_NEHEMIAH_TYPE] = NEHEMIAHB_COSTUME end
POR.NehemiahHairCostumes = HAIR_COSTUMES

-- True when the player wears the given null costume
local function wearsNullCostume(player, costume)
    for _, desc in ipairs(player:GetCostumeSpriteDescs()) do
        local config = desc:GetItemConfig()
        if config.Type == ItemType.ITEM_NULL and config.ID == costume then return true end
    end
    return false
end

-- Puts Nehemiah's hair costume back whenever an item costume, a continue or another mod's costume wipe strips it
function POR.NehemiahKeepHair(_, player)
    if player.FrameCount % 15 ~= 0 then return end
    local costume = HAIR_COSTUMES[player:GetPlayerType()]
    if costume and costume > 0 and not wearsNullCostume(player, costume) then
        player:AddNullCostume(costume)
    end
end

-- True for the two layers that carry the body art, which is all the Lost curse repaints
local function isSkinLayer(layer)
    local name = layer:GetName():lower()
    return name:sub(1, 4) == "body" or name:sub(1, 4) == "head"
end

-- Paints the skin layers with a sheet, remembering what each one wore so the swap can be undone exactly
local function wearSheet(sprite, pData, sheet)
    local originals = pData.POR_LostSheetOriginals or {}
    local changed = false

    for _, layer in ipairs(sprite:GetAllLayers()) do
        if isSkinLayer(layer) and layer:GetSpritesheetPath() ~= sheet then
            local id = layer:GetLayerID()
            originals[id] = originals[id] or layer:GetSpritesheetPath()
            sprite:ReplaceSpritesheet(id, sheet)
            changed = true
        end
    end

    pData.POR_LostSheetOriginals = originals
    return changed
end

-- Puts back the sheets recorded before the curse, which the anm2 default cannot supply since a character's skin is applied over it at runtime
local function dropSheet(sprite, pData)
    local originals = pData.POR_LostSheetOriginals
    if not originals then return false end

    for id, path in pairs(originals) do
        sprite:ReplaceSpritesheet(id, path)
    end

    pData.POR_LostSheetOriginals = nil
    return true
end

-- Gives each Nehemiah his own Lost art while the curse is on him, rather than the shared white sprite the effect would otherwise apply
function POR.NehemiahLostSheet(_, player)
    local sheet = LOST_SHEETS[player:GetPlayerType()]
    if not sheet then return end

    local sprite = player:GetSprite()
    local pData = player:GetData()
    local cursed = player:GetEffects():HasNullEffect(NullItemID.ID_LOST_CURSE)
    local changed = cursed and wearSheet(sprite, pData, sheet) or (not cursed and dropSheet(sprite, pData))

    if changed then
        sprite:LoadGraphics()
    end
end

-- The Lost sheet a player should be wearing, remembering the character on the way past so a Missing Poster swap can still be traced back to them
local function lostSheetFor(player)
    local sheet = LOST_SHEETS[player:GetPlayerType()]

    if sheet then
        player:GetData().POR_LostSheet = sheet
        if player:GetEffects():HasNullEffect(NullItemID.ID_LOST_CURSE) then return sheet end
        return nil
    end

    if player:GetPlayerType() == PlayerType.PLAYER_THELOST then
        return player:GetData().POR_LostSheet
    end
    return nil
end

-- Repaints the skin layers with the character's own Lost art, comparing case and separator insensitively so an already applied sheet is not reloaded every frame
function POR.NehemiahLostSkin(_, player)
    local sheet = lostSheetFor(player)
    if not sheet then return end

    local sprite = player:GetSprite()
    local target = sheet:lower()
    local changed = false

    for _, layer in ipairs(sprite:GetAllLayers()) do
        local current = (layer:GetSpritesheetPath():lower():gsub("\\", "/"))
        if isSkinLayer(layer) and current ~= target then
            sprite:ReplaceSpritesheet(layer:GetLayerID(), sheet)
            changed = true
        end
    end

    if changed then
        sprite:LoadGraphics()
    end
end

local GREAT_GIDEON_TYPE = POR.EntityTypes.GREAT_GIDEON
local GIDEON_ALT_SHEET = "gfx/bosses/gideonAlt.png"
local CHAOS_CARD_DAMAGE = 99999 -- what a Chaos Card carries, high enough that no boss health bar survives contact
local GIDEON_POST_WAVE_STATE = 16 -- read off a live fight: state 1 while he cycles waves, 16 once they are done

-- True once Gideon has finished his waves, keyed on his state because he never reports himself as a vulnerable enemy
local function gideonWavesDone(npc)
    return npc.State == GIDEON_POST_WAVE_STATE
end

-- Repaints Gideon in the alternate sheet, covering every layer since his anm2 splits him across several
local function reskinGideon(npc)
    local sprite = npc:GetSprite()
    local target = GIDEON_ALT_SHEET:lower()
    local changed = false

    for _, layer in ipairs(sprite:GetAllLayers()) do
        local current = (layer:GetSpritesheetPath():lower():gsub("\\", "/"))
        if current ~= target then
            sprite:ReplaceSpritesheet(layer:GetLayerID(), GIDEON_ALT_SHEET)
            changed = true
        end
    end

    if changed then
        sprite:LoadGraphics()
    end
end

-- Deals the Chaos Card's damage and then forces the death, since his health already reads zero by this phase and damage alone leaves him standing
local function dealFinishingBlow(npc, player)
    npc:TakeDamage(CHAOS_CARD_DAMAGE, 0, EntityRef(player), 0)
    npc:Kill()
end

-- Mama Mega finishes Great Gideon off once his waves are done, which is the shortcut this challenge leans on
function POR.MamaMegaGideonFinisher(_, itemId, rng, player)
    for _, entity in ipairs(Isaac.FindByType(GREAT_GIDEON_TYPE, 0)) do
        local npc = entity:ToNPC()
        if npc and gideonWavesDone(npc) then
            reskinGideon(npc)
            dealFinishingBlow(npc, player)
        end
    end
end

-- True for a giga bomb, matching the test custom_secret_door.lua already uses for its one blast breaks
local function isGigaBomb(bomb)
    return bomb.Variant == BombVariant.BOMB_GIGA or bomb:HasTearFlags(TearFlags.TEAR_GIGA_BOMB)
end

-- A giga bomb finishes Gideon the same way Mama Mega does, so both shortcuts land on the same ending
function POR.GigaBombGideonFinisher(_, entity, amount, flags, source, countdown)
    local npc = entity:ToNPC()
    if not npc or npc.Type ~= GREAT_GIDEON_TYPE or not gideonWavesDone(npc) then return end

    local bomb = source and source.Entity and source.Entity:ToBomb()
    if not bomb or not isGigaBomb(bomb) then return end

    local player = bomb.SpawnerEntity and bomb.SpawnerEntity:ToPlayer() or Isaac.GetPlayer()
    reskinGideon(npc)
    dealFinishingBlow(npc, player)
end

local BLUE_SPIDER_ANM2 = "gfx/003.073_blue spider.anm2"
local BLUE_SPIDER_DAMAGE_MULT = 2
local ROCK_SHELL_GRACE_FRAMES = 10
local ROCK_SHELL_PARTICLES = 4
local COAL_FIRE_TIMEOUT = 90

POR.ROCK_SPIDER_ROCK = "Rock"
POR.ROCK_SPIDER_TINTED = "Tinted"
POR.ROCK_SPIDER_COAL = "Coal"
POR.ROCK_SPIDER_GOLD = "FoolsGold"

local ROCK_SPIDER_SHELLS = {
    [POR.ROCK_SPIDER_ROCK]   = { Anm2 = "gfx/818.000_rock spider 1.anm2" },
    [POR.ROCK_SPIDER_TINTED] = { Anm2 = "gfx/818.001_tinted rock spider 1.anm2" },
    [POR.ROCK_SPIDER_COAL]   = { Anm2 = "gfx/818.002_coal spider 1.anm2" },
    [POR.ROCK_SPIDER_GOLD]   = { Anm2 = "gfx/818.000_rock spider 1.anm2", Color = Color(1, 0.85, 0.35, 1, 0.25, 0.18, 0) },
}

-- Dresses a spider in a shell's sprite and colour, playing the given animation
local function dressShell(spider, shell, animation)
    local shellData = ROCK_SPIDER_SHELLS[shell]
    local sprite = spider:GetSprite()
    sprite:Load(shellData.Anm2, true)
    sprite:Play(animation, true)
    sprite.Color = shellData.Color or Color.Default
    spider:GetData().POR_RockShell = shell
end

-- Rolls a shell the way a thrown stone rolls its kind, so the same hooks count: Fool's Gold at the golden chance, Coal at the tinted chance scaled by coalMult, Rock otherwise
function POR.RollRockSpiderShell(player, coalMult)
    local kind = POR.ROCKTABLE:RollKind(player, coalMult)
    if kind == POR.ROCKTABLE.KIND_GOLDEN then return POR.ROCK_SPIDER_GOLD end
    if kind == POR.ROCKTABLE.KIND_TINTED then return POR.ROCK_SPIDER_COAL end
    return POR.ROCK_SPIDER_ROCK
end

-- Spawns a friendly blue spider dressed as a Rock, Tinted Rock, Coal or Fool's Gold Spider, whose shell takes its first fatal hit; with no shell given it rolls one
function POR.SpawnRockSpider(position, velocity, player, shell, coalMult)
    if not ROCK_SPIDER_SHELLS[shell] then
        shell = POR.RollRockSpiderShell(player, coalMult)
    end
    local spider = Isaac.Spawn(EntityType.ENTITY_FAMILIAR, FamiliarVariant.BLUE_SPIDER, 0, position, velocity, player)
    dressShell(spider, shell, "Appear")
    return spider
end

-- Swaps a shelled spider's shell for another kind in place, keeping the animation it was playing
function POR.SetRockSpiderShell(spider, shell)
    if not ROCK_SPIDER_SHELLS[shell] or not spider:GetData().POR_RockShell then return end
    local animation = spider:GetSprite():GetAnimation()
    dressShell(spider, shell, animation ~= "" and animation or "Appear")
end

-- The shell's own payout when it cracks: a tinted shell pays out like a tinted stone, a Fool's Gold shell like a golden stone on the enemy it hit, a coal shell leaves a fire that burns enemies
local function shellPayout(shell, spider, enemy)
    local player = spider.SpawnerEntity and spider.SpawnerEntity:ToPlayer()
    if shell == POR.ROCK_SPIDER_TINTED then
        POR.ROCKTABLE:ApplyKindHitEffect(POR.ROCKTABLE.KIND_TINTED, nil, spider.Position, player)
    elseif shell == POR.ROCK_SPIDER_GOLD and enemy then
        POR.ROCKTABLE:ApplyKindHitEffect(POR.ROCKTABLE.KIND_GOLDEN, enemy, spider.Position, player)
    elseif shell == POR.ROCK_SPIDER_COAL then
        local fire = Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.HOT_BOMB_FIRE, 0, spider.Position, Vector.Zero, player):ToEffect()
        fire:SetTimeout(COAL_FIRE_TIMEOUT)
    end
end

-- Cracks the shell off a spider the way a vanilla Rock Spider breaks (rock poof, dust poof, rock gibs, crumble) and turns it back into a plain blue spider
local function breakRockShell(spider, enemy)
    local data = spider:GetData()
    local shell = data.POR_RockShell
    data.POR_RockShell = nil
    data.POR_RockShellGraceUntil = spider.FrameCount + ROCK_SHELL_GRACE_FRAMES
    shellPayout(shell, spider, enemy)

    Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.ROCK_POOF, 0, spider.Position, Vector.Zero, spider)
    Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.POOF01, 0, spider.Position, Vector.Zero, spider)
    for _ = 1, ROCK_SHELL_PARTICLES do
        local vel = Vector.FromAngle(math.random() * 360) * (math.random() * 3 + 2)
        Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.ROCK_PARTICLE, 0, spider.Position, vel, spider)
    end
    SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE, 0.6)

    local sprite = spider:GetSprite()
    sprite:Load(BLUE_SPIDER_ANM2, true)
    sprite:Play("Walk", true)
    sprite.Color = Color.Default
end

-- The shelled spider deals its usual blue spider hit and loses the shell instead of dying; it ignores enemies briefly after so the same touch cannot kill it
function POR.RockSpiderCollision(_, spider, collider)
    local data = spider:GetData()
    if data.POR_RockShellGraceUntil and spider.FrameCount < data.POR_RockShellGraceUntil and collider:IsVulnerableEnemy() then return true end
    if not data.POR_RockShell or not collider:IsVulnerableEnemy() then return end

    local player = spider.SpawnerEntity and spider.SpawnerEntity:ToPlayer()
    local damage = (player and player.Damage or 3.5) * BLUE_SPIDER_DAMAGE_MULT
    collider:TakeDamage(damage, 0, EntityRef(spider), 0)
    breakRockShell(spider, collider)
    return true
end

-- Swaps Book of Ezra for Book of Nehemiah once Tainted Nehemiah picks up Birthright
function POR.OnAddCollectibleBirthrightSwap(_, collectibleType, charge, firstTime, slot, varData, player)
    if collectibleType ~= CollectibleType.COLLECTIBLE_BIRTHRIGHT then return end
    if player:GetPlayerType() ~= TAINTED_NEHEMIAH_TYPE then return end

    player:SetPocketActiveItem(BOOKOFNEHEMIAH_ITEM_ID, ActiveSlot.SLOT_POCKET, true)
end

-- Custom GetAimDirection that doesn't reset between rooms and also accounts for Marked
---@param player EntityPlayer
---@return Vector
---@function
function POR:GetAimDirection(player)
	local isMouseEnabled = Options.MouseControl
	local aimVector = Vector.Zero

	if isMouseEnabled and Input.IsMouseBtnPressed(0) and player.ControllerIndex == 0 then -- 0 is left button
		local mousePos = Input.GetMousePosition(true)
		local direction = (mousePos - player.Position):Normalized()
		aimVector = direction
	end

	if not isMouseEnabled and player.ControllerIndex ~= 0 then -- they are using a controller
		local input = player:GetShootingJoystick()
		aimVector = input
	end

	if aimVector:Length() < 1e-3 then
		if player:AreOpposingShootDirectionsPressed() then
			aimVector = player:GetAimDirection()
		else
			aimVector = player:GetShootingJoystick()
		end
	end

	if player:HasCollectible(CollectibleType.COLLECTIBLE_MARKED) and POR.TryGetMarkedTargetAimVector then -- helper was never ported from Epiphany; guarded so Marked cannot crash this
		local targetAimVector = POR:TryGetMarkedTargetAimVector(player)
		if targetAimVector then
			aimVector = targetAimVector
		end
	end
	return aimVector
end

---@param player EntityPlayer
---@return Vector
---@function
function POR:GetAttackDirection(player)
	local angle = POR:GetAimDirection(player):GetAngleDegrees()

	if not player:HasCollectible(CollectibleType.COLLECTIBLE_ANALOG_STICK) and not player:HasCollectible(CollectibleType.COLLECTIBLE_MARKED) then
		angle = ((angle + 45) // 90) * 90
	end

	return Vector.FromAngle(angle)
end

---Returns true if the player aim direction vector length is greater than 0
function POR:IsShooting(player)

	if player:HasCollectible(CollectibleType.COLLECTIBLE_KIDNEY_STONE) then
		return true
	end

	return POR:GetAimDirection(player):Length() > 1e-3
end


-- Max boulders allowed on the ground in this room at once: 5 for untainted Nehemiah, 3 otherwise
---@param player EntityPlayer
---@function
function POR:GetMaxRocksInRoom(player)
	if player and player:GetPlayerType() == NEHEMIAH_TYPE then
		return 5
	end
	return 3
end

---Returns true only for Crawlspaces and The Beast fight room — the only rooms with gravity
---@function
function POR:RoomHasGravity()
	local roomType = game:GetRoom():GetType()
	local isHomeStage = game:GetLevel():GetStage() == LevelStage.STAGE8
	return roomType == RoomType.ROOM_DUNGEON or isHomeStage
end

---Returns true if any active, vulnerable enemy is currently in the room
---@function
function POR:RoomHasEnemies()
	for _, ent in ipairs(Isaac.GetRoomEntities()) do
		if ent:IsActiveEnemy() and ent:IsVulnerableEnemy() then
			return true
		end
	end
	return false
end

---@param pos Vector
---@function
function POR:FindFreeRockPosition(pos)
	local room = game:GetRoom()
	local newPos = room:FindFreePickupSpawnPosition(pos)

	for _, effect in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, POR.ROCKTABLE.PICKUP_EFFECT_VARIANT)) do
		if effect.Position:Distance(newPos) < 20 then
			return room:FindFreePickupSpawnPosition(pos, 40) -- try again
		end
	end

	local blockedByPlayer = POR:ForEachPlayer(function(player)
		return player.Position:Distance(newPos) < 20
	end)
	if blockedByPlayer then
		return room:FindFreePickupSpawnPosition(pos, 40) -- try again
	end

	return newPos
end

---Finds a random walkable tile somewhere in the current room
---@function
function POR:GetRandomRoomTile()
	local room = game:GetRoom()
	for _ = 1, 20 do
		local gridIndex = math.random(0, room:GetGridSize() - 1)
		if room:GetGridCollision(gridIndex) == GridCollisionClass.COLLISION_NONE then
			local pos = room:GetGridPosition(gridIndex)
			if room:IsPositionInRoom(pos, 0) then
				return pos
			end
		end
	end
	return room:GetCenterPos() -- fallback if no free tile was found after 20 tries
end

--- Spawn a rock, but not more than the allowed maximum
---@param player EntityPlayer
---@param position? Vector @If given, spawns at this position instead of a random room tile
---@param tag? string What extra data should be attached to the rock?
---@function
function POR:DropRocks(player, position, tag)
	if not POR:RoomHasEnemies() then return end

	local rockCount = POR.ROCKTABLE:CountBoulders()
	local rocksToSpawn = math.min(2, POR:GetMaxRocksInRoom(player) - rockCount)
	local room = game:GetRoom()

	if rocksToSpawn == 0 then
		local spawnedRocks = 0
		local rocks = POR.ROCKTABLE:FindAllBoulders()
		POR.Incrementor.inverseiforeach(rocks, function(rock)
			if spawnedRocks == 1 then return end

			POR.ROCKTABLE:UnregisterPersistence(rock)
			rock:Remove()
			Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.POOF01, 0, rock.Position, Vector.Zero, nil)
			spawnedRocks = spawnedRocks + 1
		end)

		SFXManager():Play(SoundEffect.SOUND_ROCK_CRUMBLE)
		rocksToSpawn = 1
	end

	for _ = 1, rocksToSpawn do
		local pos = position or POR:GetRandomRoomTile()
		pos = POR:FindFreeRockPosition(pos)

		local gravityExists = POR:RoomHasGravity()
		local isBeastFight = game:GetLevel():GetStage() == LevelStage.STAGE8 and gravityExists
		if gravityExists and not isBeastFight then
			local bottomPos = room:GetBottomRightPos().Y
			for y = pos.Y, bottomPos, 15 do -- 15 is how much it moves between each check.
				local collision = room:GetGridCollisionAtPos(Vector(pos.X, y))
				if collision ~= GridCollisionClass.COLLISION_NONE then
					pos = Vector(pos.X, y - 15) -- 15 is an offset to make it look like the rock is on the ground and not in the ground
					break
				end
			end
		elseif isBeastFight then
			pos = Vector(pos.X, room:GetTopLeftPos().Y + 5) -- 5 is an arbitrary offset so that it doesn't spawn in the ceiling
		end

		local rockPickup = POR.ROCKTABLE:SpawnBoulder(pos, player) -- rolls Normal/Tinted/Golden and spawns the matching variant plus PickupInit
		if rockPickup then
			rockPickup:GetData().POR_RockFallingBeast = isBeastFight
			rockPickup:GetData().POR_RockTag = tag
		end
	end
end