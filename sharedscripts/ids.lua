-- Every id this mod looks up by name, resolved once at load and shared through POR tables instead of loose globals

POR.PlayerTypes = {
    NEHEMIAH  = Isaac.GetPlayerTypeByName("Nehemiah", false),
    CONDEMNED = Isaac.GetPlayerTypeByName("Nehemiah", true), -- Tainted Nehemiah
}

POR.Items = {
    -- Nehemiah
    NEHEMIAHS_HAMMER = Isaac.GetItemIdByName("Nehemiah's Hammer"),
    BOOK_OF_EZRA     = Isaac.GetItemIdByName("Book of Ezra"),
    BOOK_OF_NEHEMIAH = Isaac.GetItemIdByName("Book of Nehemiah"),
    HAPPY_HOUR       = Isaac.GetItemIdByName("Happy Hour"),
    GOLDEN_APPLE     = Isaac.GetItemIdByName("Golden Apple"),
    WOOLEN_BLANKET   = Isaac.GetItemIdByName("Woolen Blanket"),
    PISTANTHROPHOBIA = Isaac.GetItemIdByName("Pistanthrophobia"),
    CURSED_RING      = Isaac.GetItemIdByName("Cursed Ring"),
    HOLY_SMOKES      = Isaac.GetItemIdByName("Holy Smokes!"),
    OLD_BRICK        = Isaac.GetItemIdByName("Old Brick"),
    GOLD_BRICK       = Isaac.GetItemIdByName("Gold Brick"),
    MEMOIR           = Isaac.GetItemIdByName("The Memoir"),
    MASONS           = Isaac.GetItemIdByName("The Masons"),
    NEHEMIAHS_CHISEL = Isaac.GetItemIdByName("Nehemiah's Chisel"), -- Tainted Treasure Rooms compat

    -- Shared
    SPIKE       = Isaac.GetItemIdByName("Spike"),
    AMMONIAC    = Isaac.GetItemIdByName("Ammoniac"),
    ORPIMENT    = Isaac.GetItemIdByName("Orpiment"),
    BAG_O_BOMBS = Isaac.GetItemIdByName("Bag O' Bombs"), -- name must match items.xml exactly
}

POR.Trinkets = {
    WINDFLOWER      = Isaac.GetTrinketIdByName("Windflower"), -- scripted as dumb_luck.lua
    OILY_BRANCH     = Isaac.GetTrinketIdByName("Oily Branch"),
    BUTTERFLY_WINGS = Isaac.GetTrinketIdByName("Butterfly Wings"),
}

-- Card ids, looked up by the "hud" attribute in pocketitems.xml rather than the display name
POR.Cards = {
    RADIANT_FOOL             = Isaac.GetCardIdByName("FFool"),
    RADIANT_MAGICIAN         = Isaac.GetCardIdByName("FMagician"),
    RADIANT_HIGH_PRIESTESS   = Isaac.GetCardIdByName("FHighPriestess"),
    RADIANT_EMPRESS          = Isaac.GetCardIdByName("FEmpress"),
    RADIANT_EMPEROR          = Isaac.GetCardIdByName("FEmperor"),
    RADIANT_HIEROPHANT       = Isaac.GetCardIdByName("FHierophant"),
    RADIANT_LOVERS           = Isaac.GetCardIdByName("FLovers"),
    RADIANT_CHARIOT          = Isaac.GetCardIdByName("FChariot"),
    RADIANT_JUSTICE          = Isaac.GetCardIdByName("FJustice"),
    RADIANT_HERMIT           = Isaac.GetCardIdByName("FHermit"),
    RADIANT_WHEEL_OF_FORTUNE = Isaac.GetCardIdByName("FWheelOfFortune"),
    RADIANT_STRENGTH         = Isaac.GetCardIdByName("FStrength"),
    RADIANT_HANGED_MAN       = Isaac.GetCardIdByName("FHangedMan"),
    RADIANT_DEATH            = Isaac.GetCardIdByName("FDeath"),
    RADIANT_TEMPERANCE       = Isaac.GetCardIdByName("FTemperance"),
    RADIANT_DEVIL            = Isaac.GetCardIdByName("FDevil"),
    RADIANT_TOWER            = Isaac.GetCardIdByName("FTower"),
    RADIANT_STAR             = Isaac.GetCardIdByName("FStar"),
    RADIANT_MOON             = Isaac.GetCardIdByName("FMoon"),
    RADIANT_SUN              = Isaac.GetCardIdByName("FSun"),
    RADIANT_JUDGEMENT        = Isaac.GetCardIdByName("FJudgement"),
    RADIANT_WORLD            = Isaac.GetCardIdByName("FWorld"),

    MISPRINTED_HIEROPHANT = Isaac.GetCardIdByName("MPHierophant"),
    MISPRINTED_JUSTICE    = Isaac.GetCardIdByName("MPJustice"),
    SUICIDE_KING          = Isaac.GetCardIdByName("SRSuicideKing"),
    KING_OF_CLUBS         = Isaac.GetCardIdByName("SRKingofClubs"),
    JACK_OF_DIAMONDS      = Isaac.GetCardIdByName("SRJackofDiamonds"),
    GRACEFUL_CHARITY      = Isaac.GetCardIdByName("GracefulCharity"),
    DISGRACEFUL_CHARITY   = Isaac.GetCardIdByName("DisgracefulCharity"),

    SOUL_OF_NEHEMIAH = Isaac.GetCardIdByName("SoulOfNehemiah"),
}

-- Custom entity variants from entities2.xml that more than one file needs
POR.EntityVariants = {
    MASONS            = Isaac.GetEntityVariantByName("The Masons"), -- familiar variant 3564
    SPIKE_BALL        = Isaac.GetEntityVariantByName("Spike Ball"), -- effect, fully custom AI
    PLASMA_PROJECTILE = Isaac.GetEntityVariantByName("Plasma Projectile"), -- effect, art at resources/gfx/plasma.anm2
}

-- Entity types with no EntityType constant exposed
POR.EntityTypes = {
    GREAT_GIDEON = 907, -- id from the StageAPI boss table
}

-- Custom sounds from content/sounds.xml
POR.Sounds = {
    ANNOUNCER_JACK_OF_DIAMONDS = Isaac.GetSoundIdByName("POR Announcer Jack of Diamonds"),
    ANNOUNCER_KING_OF_CLUBS    = Isaac.GetSoundIdByName("POR Announcer King of Clubs"),
    ANNOUNCER_SOUL_OF_NEHEMIAH = Isaac.GetSoundIdByName("POR Announcer Soul of Nehemiah"),
    ANNOUNCER_THE_SUN          = Isaac.GetSoundIdByName("POR Announcer The Sun"),
}
