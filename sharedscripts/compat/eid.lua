if EID then
    
    EID:setModIndicatorName("Path of Ruin")

    local sprite = Sprite()
    sprite:Load("gfx/ui/ruin_eid.anm2")

    -- Stand-in for a Sprite that draws its own copy of an anm2 at a fraction of EID's icon size, nudged by offset; EID resets .Scale on every icon it draws, so the shrink is applied inside Render
    local function scaledIconSprite(anm2, factor, offset)
        offset = offset or Vector.Zero
        local inner = Sprite()
        inner:Load(anm2, true)

        local proxy = { Scale = Vector.One, Color = Color(1, 1, 1, 1, 0, 0, 0) }
        function proxy:SetFrame(...) return inner:SetFrame(...) end
        function proxy:Play(...) return inner:Play(...) end
        function proxy:IsPlaying(...) return inner:IsPlaying(...) end
        function proxy:IsFinished(...) return inner:IsFinished(...) end
        function proxy:Update() return inner:Update() end
        function proxy:Render(position, topLeftClamp, bottomRightClamp)
            inner.Scale = self.Scale * factor
            inner.Color = self.Color
            inner:Render(position + offset * self.Scale.X, topLeftClamp, bottomRightClamp)
        end
        return proxy
    end

    -- "Shortcut" / "Anim Name" / "Frame Number" / "Width" / "Height" / "Offset L" / "Offset Top" / "Sprite"
    EID:addIcon("RuinIcon", "Logo", -1, 31, 11, -1, 0, sprite)
    EID:addIcon("CementHeart", "CementHeart", -1, 16, 16, -1, 0, sprite)
    EID:addIcon("RadiantCard", "Radiant", -1, 16, 16, -1, 0, sprite)
    EID:addIcon("YugiohCard", "Yugioh", -1, 16, 16, -1, 0, sprite)
    EID:addIcon("SoulofNehemiah", "NehemiahSoul", -1, 16, 16, -1, 0, sprite)
    EID:addIcon("Sealed", "AllStatsDown", -1, 16, 16, -1, 0, sprite)
    EID:addIcon("ThrowBomb", "RedBomb", -1, 16, 16, -1, 0, scaledIconSprite("gfx/ui/ruin_eid.anm2", 0.5))

    EID:setModIndicatorIcon("RuinIcon")

    local cementHeartText = "{{CementHeart}} Armor over one of Isaac's hearts, like a Gold Heart#The first hit on that heart cracks it and the second breaks it, and neither does damage; an explosion breaks it at once#Breaking scatters stone dust#{{Player" .. POR.PlayerTypes.CONDEMNED .. "}} As The Condemned, breaking it petrifies nearby enemies for 3 seconds, and tinted rocks drop Cement Hearts instead of soul hearts"
    EID:addEntity(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, 100, "Cement Heart", cementHeartText)
    EID:addEntity(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_HEART, 101, "Double Cement Heart", "Gives 2 Cement Hearts#" .. cementHeartText)

    -- Both Nehemiahs' co-op menu heads, shrunk to the size of EID's own player icons, used by EID wherever it shows a player icon, like the Birthright header
    local playerIcons = Sprite()
    playerIcons:Load("gfx/eid_player_icons_por.anm2", true)
    EID:addIcon("Player" .. POR.PlayerTypes.NEHEMIAH, "Nehemiah", 0, 15, 12, 2, 1, playerIcons)
    EID:addIcon("Player" .. POR.PlayerTypes.CONDEMNED, "Condemned", 0, 15, 12, 2, 1, playerIcons)

    -- Card-front icons for modded cards, which EID would otherwise show as a blank card
    local cardFronts = scaledIconSprite("gfx/ui_cardfronts.anm2", 0.5, Vector(3, 8))
    for _, card in pairs(POR.Cards) do
        local config = Isaac.GetItemConfig():GetCard(card)
        if card == POR.Cards.SOUL_OF_NEHEMIAH then
            EID:addIcon("Card" .. card, "NehemiahSoul", -1, 16, 16, -1, 0, sprite)
        elseif config and config.HudAnim ~= "" then
            EID:addIcon("Card" .. card, config.HudAnim, -1, 9, 9, -1, 0, cardFronts)
        end
    end




    -- Birthrights
    EID:addBirthright(POR.PlayerTypes.NEHEMIAH, "{{CementHeart}} Rock chunks thrown by Nehemiah have a chance to break up into rock spiders#{{Indent}} Rock spiders act like blue spiders, but their rock shell takes the first hit, leaving a blue spider behind#{{Indent}} Some are Tinted Rock Spiders, which pay out like a tinted rock, or Coal Spiders, which leave a fire", "Nehemiah")
    EID:addBirthright(POR.PlayerTypes.CONDEMNED, "{{SoulofNehemiah}} {{Collectible" .. POR.Items.BOOK_OF_EZRA .. "}} Book of Ezra becomes {{Collectible" .. POR.Items.BOOK_OF_NEHEMIAH .. "}} Book of Nehemiah#Let loose the chains of fate and reclaim your rightful glory", "The Condemned")

    -- Active Items
    EID:addCollectible(POR.Items.HAPPY_HOUR, "{{ArrowUp}} All stats up +10% for the current room#Isaac also gets the effect of a random worm trinket for the room#Stacks with repeated uses", "Happy Hour")
    EID:addCollectible(POR.Items.NEHEMIAHS_HAMMER, "Gives Isaac a one-use melee weapon#Breaking rocks with the hammer dislodges chunks of stone that Isaac can throw at enemies", "Nehemiah's Hammer")
    EID:addCollectible(POR.Items.GOLD_BRICK, "For the current room, Isaac shoots golden rock tears#50% chance to turn hit enemies to gold like {{Collectible202}} Midas' Touch, making them drop coins", "Gold Brick")
    EID:addCollectible(POR.Items.BOOK_OF_EZRA, "Summons a ray of moonlight in the current room#{{ArrowUp}} Walking into it grants up to +50% all stats, fading over time#Moonlights stack, each fading on its own#{{Shop}} As The Condemned in a shop, raids it instead: clears the stock and summons Greed (once per floor)#{{Indent}} Killing Greed spawns a trapdoor to the {{Collectible602}} Member Card shop", "Book of Ezra")
    EID:addCollectible(POR.Items.BOOK_OF_NEHEMIAH, "{{Collectible" .. POR.Items.BOOK_OF_EZRA .. "}} Book of Ezra + {{Collectible160}} Crack the Sky#The moonlight also dispels all curses except Labyrinth#{{Shop}} As The Condemned in a shop, raids it with Super Greed instead (once per floor)#{{Indent}} Killing it turns the shop into a Super Secret Shop, with better stock the more luck Isaac has", "Book of Nehemiah")
    EID:addCollectible(POR.Items.BAG_O_BOMBS, "Turns {{Bomb}} bombs into {{ThrowBomb}} throwable bombs, and back again", "Bag O' Bombs")

    -- Passive Items
    EID:addCollectible(POR.Items.GOLDEN_APPLE, "{{Freezing}} Instead of taking fatal damage, Isaac turns nearby enemies to gold like {{Collectible202}} Midas' Touch and gains a long period of invincibility#The apple is used up", "Golden Apple")
    EID:addCollectible(POR.Items.HOLY_SMOKES, "{{ArrowUp}} Angel room chance +20%#{{Burning}} Isaac gains an aura that burns enemies inside it", "Holy Smokes!")
    EID:addCollectible(POR.Items.WOOLEN_BLANKET, "{{ArrowUp}} +2 Luck#{{HolyMantleSmall}} The first damage taken each floor is reduced to half a heart#Invincibility after every hit lasts twice as long", "Woolen Blanket")
    EID:addCollectible(POR.Items.MEMOIR, "{{ArrowDown}} Damage -0.4#{{ArrowDown}} Tears -0.4#{{ArrowUp}} 3 random stats +15%, rolled once per run#Isaac gains a permanent tear-repelling aura like {{Collectible522}} Telekinesis", "The Memoir")
    EID:addCollectible(POR.Items.OLD_BRICK, "{{ArrowDown}} Range -1.5#15% chance to shoot a large compacted rock tear that lobs like {{Collectible149}} Ipecac#{{Indent}} Shatters into 4 rocks on impact", "Old Brick")
    EID:addCollectible(POR.Items.CURSED_RING, "Enemies that touch Isaac become {{Sealed}}{{ColorPurple}}Sealed{{ColorText}} for 8 seconds (+1 per luck)#{{Indent}} {{Slow}} {{ColorOlive}}Slowed{{ColorText}} and deal half contact damage", "Cursed Ring")
    EID:addCollectible(POR.Items.PISTANTHROPHOBIA, "{{ArrowUp}} Damage +0.5 for each enemy in the room#Scales back {{ArrowDown}} down as enemies are killed", "Pistanthrophobia")
    EID:addCollectible(POR.Items.SPIKE, "Isaac gains a chargebar#Release at full charge to roll a spike ball that pierces enemies, smashes rocks and bounces off walls#{{Indent}} Bursts into 2 rock tears (+1 per luck) when it stops", "Spike")
    EID:addCollectible(POR.Items.AMMONIAC, "Isaac gains a slow chargebar that fires automatically when full#Fires 3 piercing plasma projectiles in a spread that deal no damage#{{Indent}} Each enemy hit is evenly likely to be {{Burning}} burned, {{Confusion}} confused or {{Freezing}} frozen#{{Indent}} Each projectile leaves a friendly fire where it ends", "Ammoniac")
    EID:addCollectible(POR.Items.ORPIMENT, "{{Poison}} All tears become poison tears, dealing 3x tear damage as poison#Poisoned enemies burst into {{Poison}} poison creep when they die#{{Indent}} Deals the same damage to nearby enemies#{{Indent}} 20% chance to poison them too, scaling with luck#{{Indent}} 33% chance to leave a gas cloud that explodes if touched by fire", "Orpiment")

    -- Familiars
    EID:addCollectible(POR.Items.MASONS, "Gives a familiar that changes form every time a room is cleared:#{{Indent}} A small Nehemiah that follows Isaac and shoots nail tears#{{Indent}} A lanky mason that follows Isaac and shoots compacted rock tears#{{Indent}} A buff wrecker that bounces around the room and throws spike balls at nearby enemies#{{Indent}} An old man that follows Isaac and shoots splitting rock tears", "The Masons")


    -- Trinkets
    EID:addTrinket(POR.Trinkets.WINDFLOWER, "Standing still for 5 seconds grants a temporary tear-repelling aura#{{Indent}} Works like {{Collectible522}} Telekinesis", "Windflower")
    EID:addTrinket(POR.Trinkets.OILY_BRANCH, "{{Charm}} Tears have a 10% chance to charm an enemy#{{Indent}} Up to 80% at 10 luck", "Oily Branch")
    EID:addTrinket(POR.Trinkets.BUTTERFLY_WINGS, "Each room has a 0.2% chance to turn one of its rocks into a tinted rock#{{Indent}} Up to 2% at 10 luck", "Butterfly Wings")

    -- Pickups
    EID:addCard(POR.Cards.RADIANT_FOOL, "{{RadiantCard}} Uses {{Collectible127}} Forget-Me-Now#{{RadiantCard}} Dispels all curses except Labyrinth")
    EID:addCard(POR.Cards.RADIANT_MAGICIAN, "For the current room:#{{RadiantCard}} {{ArrowUp}} Range x2#{{RadiantCard}} {{ArrowUp}} Tears x3#{{RadiantCard}} Grants {{Collectible369}} Continuum")
    EID:addCard(POR.Cards.RADIANT_HIGH_PRIESTESS, "{{RadiantCard}} Summons a {{MomBossSmall}} Mom's Hand on Isaac")
    EID:addCard(POR.Cards.RADIANT_EMPRESS, "{{RadiantCard}} Grants {{Collectible230}}{{ColorBlack}} Abaddon{{ColorText}} for the current room")
    EID:addCard(POR.Cards.RADIANT_EMPEROR, "{{RadiantCard}} Teleports Isaac to the floor's {{MiniBoss}} miniboss, {{ChallengeRoom}} challenge, {{SacrificeRoom}} sacrifice or {{CursedRoom}} cursed room, checked in that order")
    EID:addCard(POR.Cards.RADIANT_HIEROPHANT, "{{RadiantCard}} Spawns 2 {{GoldenHeart}}{{ColorYellow}} golden hearts")
    EID:addCard(POR.Cards.RADIANT_LOVERS, "{{RadiantCard}} Uses {{Collectible45}} Yum Heart#{{RadiantCard}} Spawns {{Collectible15}} <3")
    EID:addCard(POR.Cards.RADIANT_CHARIOT, "{{RadiantCard}} Grants {{Collectible593}} Mars and {{Collectible302}} Leo for the current room")
    EID:addCard(POR.Cards.RADIANT_JUSTICE, "{{RadiantCard}} Spawns a {{Bomb}} double bomb, {{Key}} double key, {{Coin}} double coin and {{Heart}} double heart")
    EID:addCard(POR.Cards.RADIANT_HERMIT, "{{RadiantCard}} Spawns a trapdoor to the {{Collectible602}} VIP shop")
    EID:addCard(POR.Cards.RADIANT_WHEEL_OF_FORTUNE, "{{RadiantCard}} Spawns a {{CraneGame}} crane game")
    EID:addCard(POR.Cards.RADIANT_STRENGTH, "{{RadiantCard}} Uses {{Collectible625}} Mega Mush")
    EID:addCard(POR.Cards.RADIANT_HANGED_MAN, "{{RadiantCard}} Uses {{Collectible719}} Keeper's Box 3 times in quick succession")
    EID:addCard(POR.Cards.RADIANT_DEATH, "{{RadiantCard}} Grants {{Collectible237}} Death's Touch and {{Collectible530}} Death's List for the current room")
    EID:addCard(POR.Cards.RADIANT_TEMPERANCE, "{{RadiantCard}} Spawns a {{Confessional}} confessional")
    EID:addCard(POR.Cards.RADIANT_DEVIL, "{{RadiantCard}} Uses {{Collectible712}} Lemegeton 3 times in quick succession")
    EID:addCard(POR.Cards.RADIANT_TOWER, "{{RadiantCard}} Drops 3 live {{Bomb}}{{ColorRed}} giga bombs{{ColorText}} around the room")
    EID:addCard(POR.Cards.RADIANT_MOON, "{{RadiantCard}} Teleports Isaac to the {{SuperSecretRoom}} super secret room")
    EID:addCard(POR.Cards.RADIANT_SUN, "{{RadiantCard}} +2 {{SoulHeart}} soul hearts#{{RadiantCard}} Reveals the whole map#{{RadiantCard}} Dispels {{CurseLost}} Curse of the Lost and {{CurseBlind}} Curse of the Blind#{{RadiantCard}} Grants {{Collectible651}} Star of Bethlehem for the rest of the floor")
    EID:addCard(POR.Cards.RADIANT_JUDGEMENT, "{{RadiantCard}} Spawns a {{BatteryBeggar}} battery beggar#{{Indent}} 5% chance for a {{RottenBeggar}} rotten beggar instead")
    EID:addCard(POR.Cards.RADIANT_WORLD, "{{RadiantCard}} Opens all doors#{{RadiantCard}} Spawns a {{LadderRoom}} trapdoor")
    EID:addCard(POR.Cards.MISPRINTED_HIEROPHANT, "{{RadiantCard}} Spawns 2 {{CementHeart}} cement hearts")
    EID:addCard(POR.Cards.MISPRINTED_JUSTICE, "{{RadiantCard}} Spawns 2-4 {{DirtyChest}} old, {{Chest}} regular or {{HauntedChest}} haunted chests")
    EID:addCard(POR.Cards.SUICIDE_KING, "{{RedCard}} Spawns 4 items from the {{TreasureRoom}} treasure room pool#{{Warning}} Taking 2 makes the others vanish and uses {{Collectible475}}{{ColorRed}} Plan C")
    EID:addCard(POR.Cards.KING_OF_CLUBS, "{{RedCard}}{{Warning}} Destroys all pickups in the current room#{{Indent}} Each has a 20% chance to become a {{Bomb}}{{ColorRed}} giga bomb{{ColorText}} instead")
    EID:addCard(POR.Cards.JACK_OF_DIAMONDS, "{{RedCard}} Spawns a {{Coin}} coin and turns all other coins into nickels")
    EID:addCard(POR.Cards.GRACEFUL_CHARITY, "{{YugiohCard}} Spawns 3 items from the {{TreasureRoom}} treasure room pool#{{Warning}} Taking one makes the others vanish")
    EID:addCard(POR.Cards.DISGRACEFUL_CHARITY, "{{YugiohCard}} Returns the difference if Isaac has fewer pickups than when he entered the floor")
    EID:addCard(POR.Cards.SOUL_OF_NEHEMIAH, "{{SoulofNehemiah}} Breaks all rocks in the room and spawns up to 5 rock chunks#{{Indent}} 75% chance for each to be golden, otherwise tinted")

    -- Tarot Cloth synergies, shown while Isaac holds Tarot Cloth
    if EID.addTarotClothBuffsCondition then
        local CLOTH_LINES = {
            [POR.Cards.RADIANT_FOOL] = "Also dispels {{CurseLabyrinth}} Curse of the Labyrinth#Uses {{Collectible566}} Dream Catcher on the new floor",
            [POR.Cards.RADIANT_MAGICIAN] = "Also grants boomerang tears for the room",
            [POR.Cards.RADIANT_HIGH_PRIESTESS] = "Grants {{Collectible425}} Night Light for the floor, then applies {{CurseDarkness}} Curse of Darkness",
            [POR.Cards.RADIANT_EMPRESS] = "Grants {{Collectible679}} Lil' Abaddon for the floor",
            [POR.Cards.RADIANT_EMPEROR] = "The {{BossRushRoom}} boss challenge room comes first",
            [POR.Cards.RADIANT_HIEROPHANT] = "Spawns 1 more {{GoldenHeart}} golden heart",
            [POR.Cards.RADIANT_LOVERS] = "Grants {{Collectible724}} Hypercoagulation for the room",
            [POR.Cards.RADIANT_CHARIOT] = "Drops {{Trinket14}} Callus",
            [POR.Cards.RADIANT_JUSTICE] = "Spawns a {{Battery}} mega battery",
            [POR.Cards.RADIANT_HERMIT] = "Spawns {{Collectible586}} The Stairway's ladder to the angel shop instead of the trapdoor",
            [POR.Cards.RADIANT_WHEEL_OF_FORTUNE] = "Spawns a {{Nickel}} nickel",
            [POR.Cards.RADIANT_STRENGTH] = "Grants {{Collectible695}} Bloody Gust while the Mega Mush form lasts",
            [POR.Cards.RADIANT_HANGED_MAN] = "Uses {{Collectible349}} Wooden Nickel 10 times in quick succession",
            [POR.Cards.RADIANT_DEATH] = "Spawns 5 black locusts",
            [POR.Cards.RADIANT_TEMPERANCE] = "{{BrokenHeart}} +3 broken hearts",
            [POR.Cards.RADIANT_DEVIL] = "Grants a {{Collectible702}} Vengeful Spirit wisp",
            [POR.Cards.RADIANT_TOWER] = "Drops 2 more live {{Bomb}} giga bombs",
            [POR.Cards.RADIANT_STAR] = "Offers {{Collectible392}} Zodiac beside the planetarium item; taking one removes the other",
            [POR.Cards.RADIANT_MOON] = "Turns the {{SuperSecretRoom}} super secret room into the Super Secret Shop",
            [POR.Cards.RADIANT_SUN] = "Fully heals Isaac and dispels every curse except {{CurseLabyrinth}} Labyrinth",
            [POR.Cards.RADIANT_JUDGEMENT] = "Always spawns a {{RottenBeggar}} rotten beggar too",
            [POR.Cards.RADIANT_WORLD] = "Grants {{Collectible232}} Stop Watch for the room",
            [POR.Cards.MISPRINTED_HIEROPHANT] = "Spawns 1 more {{CementHeart}} cement heart",
            [POR.Cards.MISPRINTED_JUSTICE] = "Always spawns 4 chests",
        }
        for card, text in pairs(CLOTH_LINES) do
            EID:addTarotClothBuffsCondition(card, text)
        end
    end

    EID:addSynergyCondition(POR.Items.GOLDEN_APPLE, CollectibleType.COLLECTIBLE_APPLE, "Razor blade tears have a 50% chance to turn enemies to gold")

    local ABYSS_LINES = {
        [POR.Items.HAPPY_HOUR] = "1 burgundy locust that deals 33-200% of Isaac's damage, rolled each hit",
        [POR.Items.GOLD_BRICK] = "1 gold locust that deals 1x Isaac's damage plus 0.01x per coin held, up to 9.99x",
        [POR.Items.GOLDEN_APPLE] = "1 gold locust that deals 1x Isaac's damage plus 0.01x per coin held, up to 9.99x",
        [POR.Items.BOOK_OF_EZRA] = "1 white locust that deals 1.5x Isaac's damage, 0.1x less each floor, down to 1x",
        [POR.Items.BOOK_OF_NEHEMIAH] = "1 white locust that deals 1.5x Isaac's damage, 0.1x less each floor, down to 1x",
        [POR.Items.HOLY_SMOKES] = "1 orange locust that burns enemies",
        [POR.Items.CURSED_RING] = "1 dark purple locust that {{Sealed}} seals enemies",
        [POR.Items.PISTANTHROPHOBIA] = "1 dark purple locust that {{Sealed}} seals enemies",
        [POR.Items.SPIKE] = "1 big fast brown locust",
        [POR.Items.ORPIMENT] = "1 small light green locust that {{Poison}} poisons enemies, dealing 3x tear damage as poison#{{Indent}} Poisoned enemies burst into {{Poison}} poison creep when they die, dealing the same damage to nearby enemies with a 20% chance to poison them too, scaling with luck#{{Indent}} 33% chance to leave a gas cloud that explodes if touched by fire",
        [POR.Items.AMMONIAC] = "3 small locusts: an orange one that burns, a grey one that confuses and a light blue one that freezes",
    }
    for item, text in pairs(ABYSS_LINES) do
        EID:addAbyssSynergiesCondition(item, text)
    end

    -- Transformation Pointers
    EID:assignTransformation("collectible", POR.Items.BOOK_OF_EZRA, EID.TRANSFORMATION["BOOKWORM"])




    -- Compat
    if ANDROMEDA then
        EID:addCard(POR.Cards.RADIANT_STAR, "{{RadiantCard}} Teleports Isaac to the {{Planetarium}} planetarium#{{Indent}} Redirects to an {{AbPlanetarium}} abandoned planetarium if the item room was already visited")
    else
        EID:addCard(POR.Cards.RADIANT_STAR, "{{RadiantCard}} Teleports Isaac to the {{Planetarium}} planetarium")
    end

end