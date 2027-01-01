---- Path of Ruin ---
-- By Team Ruin

-- Setup
if not REPENTOGON then
    error("This Mod Requires REPENTAGON!!")
end
POR = RegisterMod("Path of Ruin", 1)
POR.game = Game()

-- Includes
-- -- Third-party libraries
-- Must load first: patches the EntityPlayer health methods, so everything else can use them normally.
include("sharedscripts.APIs.customhealthapi.core")

-- Item, trinket, card, player type and entity ids (POR.Items, POR.Trinkets, POR.Cards, POR.PlayerTypes, POR.EntityVariants), needed by nearly every file below
include("sharedscripts.ids")

-- -- Base Case
-- -- -- Helpers
-- NOTE: custom_save_compiler must be first; it sets POR.SaveCompiler as a side effect
include("sharedscripts.APIs.custom_save_compiler")
POR.SaveCallbacks = POR.SaveCompiler.SaveCallbacks
include("sharedscripts.APIs.custom_save_creator")
include("sharedscripts.APIs.custom_scrum_master_schedule")
POR.Incrementor = include("sharedscripts.APIs.custom_incrementor")
include("sharedscripts.APIs.unlocks.unlockmanager")
include("sharedscripts.APIs.unlocks.character_unlock_handling")
include("sharedscripts.items.bomb_bag")
include("sharedscripts.APIs.chargebar_stacking")
include("sharedscripts.APIs.orange_skin")
include("sharedscripts.APIs.shop_raid")
include("sharedscripts.APIs.challenges")
include("sharedscripts.items.spike")
include("sharedscripts.items.orpiment")
include("sharedscripts.items.ammoniac")
include("nehemiahscripts.misc.custom_secret_door")
include("nehemiahscripts.misc.sealed")
include("nehemiahscripts.challenges.beta_timer")

-- -- Nehemiah
-- -- -- Characters
-- Must load first: defines the POR boulder helpers other scripts depend on
include("nehemiahscripts.characters.nehemiah")

-- -- -- Compat
include("sharedscripts.compat.eid")
include("sharedscripts.compat.pog")

-- -- -- Entities
include("nehemiahscripts.entities.ezras_moonlight")
include("nehemiahscripts.entities.nehemiahs_boulder")

-- -- -- Items
include("nehemiahscripts.items.book_of_ezra")
include("nehemiahscripts.items.book_of_nehemiah")
include("nehemiahscripts.misc.secret_room_challenge")
include("nehemiahscripts.items.happy_hour")
include("nehemiahscripts.items.golden_apple")
include("nehemiahscripts.items.woolen_blanket")
include("nehemiahscripts.items.nehemiahs_hammer")
include("nehemiahscripts.items.hammer_synergies")
include("nehemiahscripts.items.pistanthrophobia")
include("nehemiahscripts.items.cursed_ring")
include("nehemiahscripts.items.holy_smokes")
include("nehemiahscripts.items.old_brick")
include("nehemiahscripts.items.gold_brick")
include("nehemiahscripts.items.memoir")
include("nehemiahscripts.items.masons")
include("nehemiahscripts.items.abyss_locusts")

-- Loaded after the files they hook into, so the bomb tests, raid reward override and raid boss swap attach to tables that already exist
include("sharedscripts.compat.fiendfolio")
include("sharedscripts.compat.epiphany")
include("sharedscripts.compat.ashmod")
include("sharedscripts.compat.stageapi")
include("sharedscripts.compat.godsgambit")
include("sharedscripts.compat.old_wardrobe")
include("sharedscripts.compat.andromeda")
include("sharedscripts.compat.anathema")
include("sharedscripts.compat.becky")
include("sharedscripts.compat.birthcake")
include("sharedscripts.compat.otherside")
include("sharedscripts.compat.revelations")
include("sharedscripts.compat.sacred_dreams")
include("sharedscripts.compat.community_remix")
include("sharedscripts.compat.minimapapi")
include("nehemiahscripts.compat.nehemiahs_chisel")

-- The nehemiah_ and nehemiaht_ console commands that toggle completion marks
include("sharedscripts.debug.completion_commands")

include("nehemiahscripts.trinkets.dumb_luck")
include("nehemiahscripts.trinkets.oily_branch")
include("nehemiahscripts.trinkets.butterfly_wings")

-- -- -- Pickups
include("nehemiahscripts.pickups.radiant_cards")
include("nehemiahscripts.pickups.other_cards")
include("nehemiahscripts.pickups.radiant_tarot_cloth")

-- Must load after RadiantCards/OtherCards; reads the card id tables
include("nehemiahscripts.pickups.card_pool")
include("nehemiahscripts.pickups.cement_heart")
include("nehemiahscripts.pickups.runes")

-- Loaded after cement_heart.lua, since it overwrites the clot spritesheet that file registers
include("sharedscripts.compat.slime_clots")


-------------------------------------------------------------------------------------------------------------------------------
-- Initializes Save Handler
POR.SaveCompiler.Init(POR)

-------------------------------------------------------------------------------------------------------------------------------
-- Callbacks; loaded last so every module, compat patch and filter value they reference already exists
include("nehemiahscripts.callbacks")
include("sharedscripts.callbacks")
