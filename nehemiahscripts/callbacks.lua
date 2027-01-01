-- Every callback for the Nehemiah scripts; included by main.lua after all modules and compat files have loaded, so every handler and filter below already exists

-- Characters
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT,     POR.NehemiahInit)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT,     POR.TaintedNehemiahInit)
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED,    POR.NehemiahStartingPill)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,   POR.NehemiahLostSkin)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,   POR.NehemiahKeepHair)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,     POR.OldWardrobeCompat.RegisterDefaults)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER,   POR.NehemiahLostSheet)
POR:AddCallback(ModCallbacks.MC_USE_ITEM,             POR.NehemiahRestoreAfterReroll, CollectibleType.COLLECTIBLE_D4)
POR:AddCallback(ModCallbacks.MC_USE_ITEM,             POR.NehemiahRestoreAfterReroll, CollectibleType.COLLECTIBLE_D100)
POR:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE, POR.OnAddCollectibleBirthrightSwap)
POR:AddCallback(ModCallbacks.MC_PRE_FAMILIAR_COLLISION, POR.RockSpiderCollision, FamiliarVariant.BLUE_SPIDER)
POR:AddPriorityCallback(ModCallbacks.MC_EVALUATE_CACHE, CallbackPriority.LATE, POR.NehemiahDamageMultiplier, CacheFlag.CACHE_DAMAGE)
POR:AddPriorityCallback(ModCallbacks.MC_EVALUATE_CACHE, CallbackPriority.LATE, POR.TaintedNehemiahStats)

-- Active item uses
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.NehemiahHammerUse, POR.Items.NEHEMIAHS_HAMMER)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.BookofEzraUse,     POR.Items.BOOK_OF_EZRA)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.BookofNehemiahUse, POR.Items.BOOK_OF_NEHEMIAH)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.HappyHourUse,      POR.Items.HAPPY_HOUR)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.GoldBrickUse,      POR.Items.GOLD_BRICK)

-- Great Gideon finishers (Mama Mega / Giga Bomb once his waves are done)
POR:AddCallback(ModCallbacks.MC_USE_ITEM,        POR.MamaMegaGideonFinisher, CollectibleType.COLLECTIBLE_MAMA_MEGA)
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, POR.GigaBombGideonFinisher, POR.EntityTypes.GREAT_GIDEON)

-- Rock / Boulder, registered once per kind since Normal/Tinted/Golden are separate variants and the filter matches one at a time
for _, variant in ipairs(POR.ROCKTABLE.ALL_PICKUP_VARIANTS) do
    POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, POR.ROCKTABLE.PickupUpdate, variant)
end
for _, variant in ipairs(POR.ROCKTABLE.ALL_PROJECTILE_VARIANTS) do
    POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, POR.ROCKTABLE.ProjectileUpdate, variant)
end
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.ROCKTABLE.PostPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_ENTITY_TAKE_DMG, POR.ROCKTABLE.OnPlayerDamaged, EntityType.ENTITY_PLAYER)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,        POR.ROCKTABLE.HideRocksOnTrapdoor)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.ROCKTABLE.RestorePersistentBoulders)
POR:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT,      POR.ROCKTABLE.SaveHeldBoulders)
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED,  POR.ROCKTABLE.RestoreHeldBoulders)
-- Wrapped since RestoreHeldBoulderVisual is colon-defined but ForEachPlayer calls func(player, i) directly
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
    POR:ForEachPlayer(function(player) POR.ROCKTABLE:RestoreHeldBoulderVisual(player) end)
end)
for _, item in ipairs({
    CollectibleType.COLLECTIBLE_CANDLE,
    CollectibleType.COLLECTIBLE_RED_CANDLE,
    CollectibleType.COLLECTIBLE_BOBS_ROTTEN_HEAD,
    CollectibleType.COLLECTIBLE_BAG_OF_CRAFTING,
}) do
    POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.stopHoldingRock, item)
end
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.stopHoldingHideAnim, CollectibleType.COLLECTIBLE_URN_OF_SOULS)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.stopHoldingHideAnim, CollectibleType.COLLECTIBLE_NOTCHED_AXE)

-- Ezra's Moonlight
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, POR.EzrasMoonlight.MoonlightUpdate, POR.MOONLIGHT_VARIANT)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.EzrasMoonlight.OnPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.EzrasMoonlight.OnEvaluateCache)

-- Nehemiah's Hammer
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.NehemiahHammerEvaluateCache, CacheFlag.CACHE_WEAPON)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.NehemiahHammerSwapSprite)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,        POR.NehemiahHammerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.NehemiahHammerNewRoom)
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG,     POR.NehemiahHammerTakeDamage)

-- Nehemiah's Hammer synergies
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.HammerSynergies.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.HammerSynergies.ClearTintedBreaks)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ROCK_DESTROY, POR.HammerSynergies.OnRockDestroyed)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT,   POR.HammerSynergies.OnLockedChestInit, PickupVariant.PICKUP_LOCKEDCHEST)

-- Book of Ezra; the death hook is filtered to the raid boss type, read here since compat files may have swapped it
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,        POR.BookofEzraGreedDeath)
POR:AddCallback(ModCallbacks.MC_PRE_ROOM_ENTITY_SPAWN, POR.BookofEzraGraveEntity)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,        POR.BookofEzraNewLevel)

-- Beta Test challenge timer
POR:AddCallback(ModCallbacks.MC_POST_RENDER,    POR.BetaTimer.OnRender)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, POR.BetaTimer.OnNewLevel)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,    POR.BetaTimer.OnUpdate)

-- Book of Nehemiah
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,              POR.BookofNehemiahGreedDeath)
POR:AddCallback(ModCallbacks.MC_PRE_ROOM_ENTITY_SPAWN,       POR.BookofNehemiahShopEntity)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.BookofNehemiahLoadRooms)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,               POR.BookofNehemiahNewRoom)
POR:AddCallback(ModCallbacks.MC_PRE_GET_COLLECTIBLE,         POR.SecretShopPoolFallback)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.AnathemaCompat.SecretShopPool)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.BeckyCompat.SecretShopPool)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.CommunityRemixCompat.SecretShopPool)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.RevelationsCompat.SecretShopPool)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,            POR.SacredDreamsCompat.SecretShopPool)
POR:AddCallback(ModCallbacks.MC_PRE_BACKDROP_CHANGE,         POR.BookofNehemiahBackdrop)
POR:AddCallback(ModCallbacks.MC_PRE_GRID_ENTITY_DOOR_RENDER, POR.BookofNehemiahDoorRender)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ENTITY_DOOR_UPDATE, POR.BookofNehemiahDoorUpdate)

-- The Masons
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,       POR.MasonsEvaluateCache, CacheFlag.CACHE_FAMILIARS)
POR:AddCallback(ModCallbacks.MC_FAMILIAR_INIT,        POR.MasonsFamiliarInit,   POR.EntityVariants.MASONS)
POR:AddCallback(ModCallbacks.MC_FAMILIAR_UPDATE,      POR.MasonsFamiliarUpdate, POR.EntityVariants.MASONS)
POR:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE, POR.MasonsAddCollectible)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,          POR.MasonsUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,        POR.MasonsNewRoom)

-- Cursed Ring
POR:AddCallback(ModCallbacks.MC_PRE_NPC_COLLISION, POR.CursedRingSeal)

-- Gold Brick
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.GoldBrickTearColor, CacheFlag.CACHE_TEARCOLOR)
POR:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR,     POR.GoldBrickFireTear)
POR:AddCallback(ModCallbacks.MC_PRE_TEAR_COLLISION, POR.GoldBrickTearCollision)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.GoldBrickClearAll)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,     POR.GoldBrickClearAll)

-- Golden Apple; filtered to players so enemy damage never reaches it
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, POR.GoldenAppleTakeDamage, EntityType.ENTITY_PLAYER)
POR:AddCallback(ModCallbacks.MC_PRE_TEAR_COLLISION, POR.GoldenAppleRazorGold)

-- Abyss locusts
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, POR.AbyssLocusts.OnNewLevel)
POR:AddCallback(ModCallbacks.MC_USE_ITEM, POR.AbyssLocusts.OnAbyssUse, CollectibleType.COLLECTIBLE_ABYSS)
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, POR.AbyssLocusts.OnTakeDamage)

-- Happy Hour
POR:AddPriorityCallback(ModCallbacks.MC_EVALUATE_CACHE, CallbackPriority.LATE, POR.HappyHourEvaluateCache)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,  POR.HappyHourClearAll)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, POR.HappyHourClearAll)

-- Holy Smokes!
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,       POR.HolySmokesNewLevel)
POR:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE, POR.HolySmokesAddCollectible)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,    POR.HolySmokesBurnAura)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER,    POR.HolySmokesRenderAura)

-- Old Brick
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.OldBrickEvaluateCache, CacheFlag.CACHE_RANGE)
POR:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR,     POR.OldBrickFireTear)
POR:AddCallback(ModCallbacks.MC_PRE_TEAR_COLLISION, POR.OldBrickTearCollision)
POR:AddCallback(ModCallbacks.MC_POST_TEAR_UPDATE,   POR.OldBrickTearUpdate)

-- Pistanthrophobia; NPC spawns and deaths only mark the damage stale, the recount runs once per update
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.PistanthrophobiaEvaluateCache, CacheFlag.CACHE_DAMAGE)
POR:AddCallback(ModCallbacks.MC_POST_NPC_INIT,      POR.RefreshPistanthrophobia)
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,     POR.RefreshPistanthrophobia)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE,        POR.PistanthrophobiaUpdate)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER, POR.PistanthrophobiaRenderAura)

-- Woolen Blanket
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG,    POR.WoolenBlanketTakeDamage, EntityType.ENTITY_PLAYER)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.WoolenBlanketPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.WoolenBlanketEvaluateCache, CacheFlag.CACHE_LUCK)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,     POR.WoolenBlanketNewLevel)

-- The Memoir
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,     POR.MemoirEvaluateCache)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.MemoirRefreshAura)

-- Trinkets
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, POR.DumbLuckPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR,     POR.OilyBranchFireTear)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,      POR.ButterflyWingsNewRoom)

-- Card Pool (unlock-gated Tarot/Reverse Tarot/Suit/Special/Rune swaps, on fresh card rolls only)
POR:AddCallback(ModCallbacks.MC_GET_CARD, POR.CardPool.OnGetCard)
POR:AddCallback(ModCallbacks.MC_PRE_ADD_COLLECTIBLE,  POR.CardPool.OnBoosterPackAdd)
POR:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE, POR.CardPool.OnBoosterPackAdded, CollectibleType.COLLECTIBLE_BOOSTER_PACK)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT,    POR.CardPool.OnBoosterPackCardInit, PickupVariant.PICKUP_TAROTCARD)

-- Cement Heart
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT,      POR.CementHeart.FixPickupSprite, PickupVariant.PICKUP_HEART)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE,    POR.CementHeart.OnPickupUpdate,  PickupVariant.PICKUP_HEART)
POR:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION,  POR.CementHeart.OnPickupCollide, PickupVariant.PICKUP_HEART)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, POR.CementHeart.OnHeartInit, PickupVariant.PICKUP_HEART)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ROCK_DESTROY, POR.CementHeart.OnTintedRockDestroyed)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, POR.CementHeart.OnTintedRockHeartInit, PickupVariant.PICKUP_HEART)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, POR.CementHeart.ClearTintedRockBreaks)
table.insert(POR.ROCKTABLE.TintedPickupOverrides, POR.CementHeart.TintedStonePickup)

-- Cement Heart, Custom Health API hooks
CustomHealthAPI.Library.AddCallback(POR, CustomHealthAPI.Enums.Callbacks.PRE_HEALTH_DAMAGED, CustomHealthAPI.Enums.CallbackPriorities.EARLY, POR.CementHeart.OnHealthDamaged)
CustomHealthAPI.Library.AddCallback(POR, CustomHealthAPI.Enums.Callbacks.PRE_HEALTH_RENDER, CustomHealthAPI.Enums.CallbackPriorities.EARLY, POR.CementHeart.OnRenderHeart)
CustomHealthAPI.Library.AddCallback(POR, CustomHealthAPI.Enums.Callbacks.POST_SUMPTORIUM_CLOT_INIT, CustomHealthAPI.Enums.CallbackPriorities.LATE, POR.CementHeart.OnClotInit, POR.CementHeart.KEY)
POR:AddCallback(CustomHealthAPI.Enums.Callbacks.ON_SAVE, POR.CementHeart.OnHealthSave)
POR:AddCallback(CustomHealthAPI.Enums.Callbacks.ON_LOAD, POR.CementHeart.OnHealthLoad)

-- Other Cards (Misprinted Hierophant/Justice, Suicide King, King of Clubs, Jack of Diamonds, Graceful/Disgraceful Charity)
POR:AddCallback(ModCallbacks.MC_USE_CARD,             POR.OtherCards.OnUseCard)
POR:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE, POR.OtherCards.OnAddCollectible)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,        POR.OtherCards.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,       POR.OtherCards.OnNewLevel)

-- Custom card world pickups (every Radiant/Other card shares one sprite handler, see radiant_cards.lua)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT,     POR.CardPickupInit,    PickupVariant.PICKUP_TAROTCARD)
POR:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE,   POR.CardPickupUpdate,  PickupVariant.PICKUP_TAROTCARD)
POR:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, POR.CardPickupCollide, PickupVariant.PICKUP_TAROTCARD)

-- Custom card/rune announcer voice lines
POR:AddCallback(ModCallbacks.MC_USE_CARD, POR.PlayCardAnnouncer)

-- Radiant Cards (the 22 Fool..World swaps)
POR:AddCallback(ModCallbacks.MC_USE_CARD,             POR.RadiantCards.OnUseCard)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,       POR.RadiantCards.OnEvaluateCache)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,   POR.RadiantCards.OnPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,        POR.RadiantCards.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,       POR.RadiantCards.OnNewLevel)

-- Tarot Cloth synergies for the radiant and misprinted cards; the replacement check runs inside the card handlers, the extras after them
table.insert(POR.CardHandlerReplacements, POR.RadiantTarotCloth.ReplaceCard)
POR:AddCallback(ModCallbacks.MC_USE_CARD,             POR.RadiantTarotCloth.OnUseCard)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,       POR.RadiantTarotCloth.OnEvaluateCache)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE,   POR.RadiantTarotCloth.OnPlayerUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,        POR.RadiantTarotCloth.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_PRE_LEVEL_INIT,       POR.RadiantTarotCloth.OnLevelInit)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,       POR.RadiantTarotCloth.OnNewLevel)
POR:AddCallback(ModCallbacks.MC_POST_CURSE_EVAL,      POR.RadiantTarotCloth.OnCurseEval)

-- Runes (Soul of Nehemiah)
POR:AddCallback(ModCallbacks.MC_USE_CARD, POR.SoulOfNehemiahUse, POR.Cards.SOUL_OF_NEHEMIAH)

-- Secret Door (the Secret/Super Secret Room reveal for Tainted Nehemiah)
POR:AddCallback(ModCallbacks.MC_POST_BOMB_UPDATE,             POR.SecretDoor.OnBombUpdate)
POR:AddCallback(ModCallbacks.MC_PRE_BOMB_GRID_COLLISION,      POR.SecretDoor.OnBombGridCollision)
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_INIT,             POR.SecretDoor.OnEffectInit, EffectVariant.BOMB_EXPLOSION)
POR:AddCallback(ModCallbacks.MC_PRE_GRID_ENTITY_DOOR_RENDER,  POR.SecretDoor.OnDoorRender)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ENTITY_DOOR_UPDATE, POR.SecretDoor.OnDoorUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,               POR.SecretDoor.OnNewLevel)

-- Sealed status effect
POR:AddCallback(ModCallbacks.MC_NPC_UPDATE, POR.Sealed.OnNpcUpdate)
POR:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, POR.Sealed.OnPlayerTakeDamage, EntityType.ENTITY_PLAYER)

-- Secret Room Challenge
POR:AddCallback(ModCallbacks.MC_POST_NPC_INIT,     POR.SecretRoomChallenge.OnNpcInit)
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, POR.SecretRoomChallenge.OnGameStarted)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,     POR.SecretRoomChallenge.OnNewRoom)
POR:AddCallback(ModCallbacks.MC_POST_NPC_DEATH,    POR.SecretRoomChallenge.OnNpcDeath)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,    POR.SecretRoomChallenge.OnNewLevel)

-- Nehemiah's Chisel (Tainted Treasure Rooms compat); every hook checks the TaintedTreasure global at call time
POR:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, POR.NehemiahsChisel.OnGameStarted)
POR:AddCallback(ModCallbacks.MC_USE_ITEM,          POR.NehemiahsChiselUse, POR.Items.NEHEMIAHS_CHISEL)
POR:AddCallback(ModCallbacks.MC_EVALUATE_CACHE,    POR.NehemiahsChisel.OnEvaluateCache, CacheFlag.CACHE_WEAPON)
POR:AddCallback(ModCallbacks.MC_POST_KNIFE_UPDATE, POR.NehemiahsChisel.OnKnifeUpdate)
POR:AddCallback(ModCallbacks.MC_POST_NEW_ROOM,     POR.NehemiahsChisel.OnNewRoom)

-- Fiend Folio compat
table.insert(POR.SecretDoor.OneShotBombTests, POR.FiendFolioCompat.CopperBombTest)
table.insert(POR.RaidRewardOverrides,         POR.FiendFolioCompat.GolemSubwayRaidReward)
table.insert(POR.ROCKTABLE.SheetOverrides,    POR.FiendFolioCompat.BoulderSheet)
table.insert(POR.ROCKTABLE.SpriteVariantOverrides, POR.FiendFolioCompat.SubwayStoneVariant)
table.insert(POR.HappyHourWormSources,        POR.FiendFolioCompat.HappyHourWorms)
table.insert(POR.HappyHourExtraWorms,         POR.FiendFolioCompat.HappyHourKingWorm)
POR:AddCallback(ModCallbacks.MC_PRE_SLOT_COLLISION, POR.FiendFolioCompat.MiningMachineStone)
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, POR.FiendFolioCompat.CrushingAnxietyStone)
table.insert(POR.HammerSynergies.ImpactDamageMultipliers, POR.FiendFolioCompat.BigRockStoneDamage)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.FiendFolioCompat.WrapNursingHeal)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.FiendFolioCompat.RegisterEID)

-- Epiphany compat
table.insert(POR.HammerSynergies.ImpactHooks,     POR.EpiphanyCompat.AncientMarkCollapse)
table.insert(POR.ROCKTABLE.TintedPickupOverrides, POR.EpiphanyCompat.DarkRockTintedPickup)

-- AshMod compat
table.insert(POR.HappyHourOnUse,           POR.AshModCompat.HappyHourEarworm)
table.insert(POR.ROCKTABLE.HandsFullTests, POR.AshModCompat.IsHoldingGloop)

-- MinimapAPI compat (Super Secret Shop map icon)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.MinimapAPICompat.Register)
POR:AddCallback(ModCallbacks.MC_POST_RENDER,      POR.MinimapAPICompat.KeepShopIcon)
POR:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL,   POR.MinimapAPICompat.ForgetShopRoom)

-- StageAPI compat (leaves the Super Secret Shop backdrop alone)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.StageAPICompat.RegisterCallbacks)

-- God's Gambit compat (Charity in place of Greed)
table.insert(POR.ShopRaid.BossOverrides,      POR.GodsGambitCompat.RaidBoss)
table.insert(POR.SecretShopEntityOverrides,   POR.GodsGambitCompat.SecretShopEntity)
-- Epiphany compat (Woolen Cap, Broken Pillar, Rotten Core, Geocache, Tarnished Judas angel form)
POR:AddPriorityCallback(ModCallbacks.MC_POST_ENTITY_TAKE_DMG, CallbackPriority.LATE, POR.EpiphanyCompat.WoolenCapSheepIFrames, EntityType.ENTITY_FAMILIAR)
POR:AddPriorityCallback(ModCallbacks.MC_POST_NEW_ROOM, CallbackPriority.LATE + 2, POR.EpiphanyCompat.PillarsToSuperSpecial)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ROCK_DESTROY, POR.EpiphanyCompat.PillarRockDestroy)
POR:AddCallback(ModCallbacks.MC_POST_UPDATE, POR.EpiphanyCompat.PillarRockWatch)
POR:AddCallback(ModCallbacks.MC_NPC_UPDATE, POR.EpiphanyCompat.AppleMaggotLand, EntityType.ENTITY_SMALL_MAGGOT)
POR:AddPriorityCallback(ModCallbacks.MC_PRE_PLAYER_ADD_HEARTS, CallbackPriority.IMPORTANT, POR.EpiphanyCompat.JudasRestoreBrokenHearts, AddHealthType.BROKEN)
POR:AddCallback(ModCallbacks.MC_POST_PLAYER_ADD_HEARTS, POR.EpiphanyCompat.JudasRestoreCleanup, AddHealthType.BROKEN)
table.insert(POR.GoldenAppleOnTrigger,     POR.EpiphanyCompat.GoldenAppleMaggots)
table.insert(POR.ROCKTABLE.KindChanceHooks, POR.EpiphanyCompat.GeocacheTintedChance)

-- Andromeda compat (Moon Stone, Euclidean Stone)
table.insert(POR.ROCKTABLE.TintedHitHooks, POR.AndromedaCompat.MoonStoneTintedStone)
POR:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, POR.AndromedaCompat.EuclideanStoneUpdate)

-- Anathema compat (Evidence of Crime)
POR:AddCallback(ModCallbacks.MC_POST_EFFECT_INIT, POR.AnathemaCompat.EvidenceBoulderInit)

-- BeckyMod compat (Defiled Chalice)
POR:AddPriorityCallback(ModCallbacks.MC_POST_NPC_DEATH, CallbackPriority.LATE, POR.BeckyCompat.ChaliceRandomCreep)

-- Birthcake: Rebaked compat (both Nehemiahs' cakes and their Mom's Box upgrades)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.BirthcakeCompat.Register)
POR:AddCallback(ModCallbacks.MC_POST_NPC_INIT, POR.BirthcakeCompat.RockSpiderInit, EntityType.ENTITY_ROCK_SPIDER)
table.insert(POR.CementHeart.BreakHandlers, POR.BirthcakeCompat.ConcreteMites)
POR:AddCallback(ModCallbacks.MC_FAMILIAR_UPDATE, POR.BirthcakeCompat.RockSpiderSeekFire, FamiliarVariant.BLUE_SPIDER)

-- TBOI Otherside Retempered compat (The Transmitter)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.OthersideCompat.Register)

-- Revelations compat (Wandering Soul, Death Mask, Mirror Bombs, Geode, Cursed Grail, Archaeology)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED,   POR.RevelationsCompat.Register)
POR:AddCallback(ModCallbacks.MC_NPC_UPDATE,         POR.RevelationsCompat.WanderingSoulNehemiah)
POR:AddCallback(ModCallbacks.MC_POST_BOMB_UPDATE,   POR.RevelationsCompat.MirrorBombSecretShop)
POR:AddCallback(ModCallbacks.MC_POST_GRID_ROCK_DESTROY, POR.RevelationsCompat.GeodeTintedRockBreak)
table.insert(POR.ROCKTABLE.TintedPickupSpawners, POR.RevelationsCompat.GeodeTintedStonePickup)
table.insert(POR.HappyHourOnUse,                 POR.RevelationsCompat.HappyHourCursedGrail)
table.insert(POR.ROCKTABLE.PayoutRepeatHooks,    POR.RevelationsCompat.ArchaeologyStonePayout)

-- Sacred Dreams compat (Sleepy Head, Sleepy Beggar, Somnolence tears)
POR:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, POR.SacredDreamsCompat.Register)
POR:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR,   POR.SacredDreamsCompat.BlanketSomnolenceTear)
