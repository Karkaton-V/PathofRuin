-- Every callback for the shared scripts; included by main.lua after nehemiahscripts/callbacks.lua so stat multipliers keep running after the Nehemiah item adjustments

-- Shop Raid
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, POR.ShopRaid.OnNewLevel)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,    POR.ShopRaid.OnUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,  POR.ShopRaid.OnNewRoom)

-- Challenges; the challenge sync runs before the unlock sweep below, matching the old order
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED,        POR.Challenges.OnGameStarted)
POR:AddCallback(ModCallbacks.MC_POST_COMPLETION_MARK_GET, POR.Challenges.SyncChallengeUnlocks)

-- Unlock Manager, which reads completion marks, so the achievement sweep runs whenever a mark is earned rather than on a boss death
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED,        POR.OnGameStartedApplyUnlockGates)
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED,        POR.SyncUnlockAchievements)
POR:AddCallback(ModCallbacks.MC_POST_COMPLETION_MARK_GET, POR.SyncUnlockAchievements)
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,           POR.OnMomDeathRecordHardKill, EntityType.ENTITY_MOM)

-- Character Unlocks
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,   POR.CharacterUnlocks.OnGideonDeath, POR.EntityTypes.GREAT_GIDEON)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,    POR.CharacterUnlocks.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_SLOT_INIT,   POR.CharacterUnlocks.OnSlotInit,   SlotVariant.HOME_CLOSET_PLAYER)
POR:AddCallback(ModCallbacks.MC_POST_SLOT_UPDATE, POR.CharacterUnlocks.OnSlotUpdate, SlotVariant.HOME_CLOSET_PLAYER)

-- Bag O' Bombs
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.BombBagUse, POR.Items.BAG_O_BOMBS)

-- Orange Skin
POR:AddCallback(ModCallbacks.MC_POST_TRIGGER_COLLECTIBLE_ADDED,   POR.OrangeSkinCollectibleChanged)
POR:AddCallback(ModCallbacks.MC_POST_TRIGGER_COLLECTIBLE_REMOVED, POR.OrangeSkinCollectibleChanged)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,                    POR.OrangeSkinNewRoom)

-- Spike
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,  POR.SpikePlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_RENDER,         POR.SpikeBarRender)
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE,  POR.SpikeEffectUpdate,     POR.EntityVariants.SPIKE_BALL)
POR:AddCallback(ModCallbacks.MC_POST_LASER_UPDATE,   POR.SpikeBrimstoneRecolor, LaserVariant.THICK_RED)
POR:AddCallback(ModCallbacks.MC_PRE_LASER_COLLISION, POR.SpikeBrimstonePetrify, LaserVariant.THICK_RED)

-- Ammoniac
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,  POR.AmmoniacPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_RENDER,         POR.AmmoniacBarRender)
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE,  POR.AmmoniacEffectUpdate,       POR.EntityVariants.PLASMA_PROJECTILE)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,      POR.AmmoniacBrimstoneFireDelay, CacheFlag.CACHE_FIREDELAY)
POR:AddCallback(ModCallbacks.MC_POST_LASER_UPDATE,   POR.AmmoniacBrimstoneSkin,      LaserVariant.THICK_RED)
POR:AddCallback(ModCallbacks.MC_PRE_LASER_COLLISION, POR.AmmoniacBrimstoneStatus,    LaserVariant.THICK_RED)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,  POR.AmmoniacBrimstoneCostume)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,       POR.AmmoniacBrimstoneCostumeNewRoom)

-- Orpiment
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.OrpimentEvaluateCache, CacheFlag.CACHE_TEARFLAG)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.OrpimentEvaluateCache, CacheFlag.CACHE_TEARCOLOR)
POR:AddCallback(ModCallbacks.MC_PRE_TEAR_COLLISION, POR.OrpimentTearCollision)
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,     POR.OrpimentNpcDeath)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.OrpimentClearPoisonedOnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,        POR.OrpimentUpdateGasClouds)

-- Save Creator
POR:AddPriorityCallback(ModCallbacks.MC_POST_NEW_LEVEL, CallbackPriority.LATE, POR.OnNewLevelApplyCacheFlags)

-- Scrum Master Schedule
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,    POR.scrum_master_schedule.OnUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,  POR.scrum_master_schedule.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT,  POR.scrum_master_schedule.OnGameExit)

-- Debug console commands (nehemiah_ / nehemiaht_ completion mark toggles)
POR:AddCallback(ModCallbacks.MC_EXECUTE_CMD, POR.CompletionCommands.OnCommand)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.CompletionCommands.RegisterConsoleCommands)
