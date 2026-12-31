-- Debug console commands that toggle the completion marks for both Nehemiahs, since the marks are save data no run can reach; a picks Nehemiah, b picks Tainted Nehemiah; nehcards unlocks the Radiant and Misprinted cards

local COMMANDS = {}
POR.CompletionCommands = COMMANDS

local NEHEMIAH_TYPE = POR.PlayerTypes.NEHEMIAH
local CONDEMNED_TYPE = POR.PlayerTypes.CONDEMNED

local UNTAINTED_PREFIX = "nehemiah_"
local SHORTHANDS = { nehmar = "marks", nehall = "all" }
local CHARACTER_ARGS = { a = NEHEMIAH_TYPE, b = CONDEMNED_TYPE }
local ALL_TOKEN = "all"
local REPORT_TOKEN = "marks"
local HARD_VALUE = 2 -- what a toggle sets a mark to, matching the hard mode value the full marks challenge gates in challenges.lua require

-- Console token for each mark, paired with the field name both completion mark functions use
local MARKS = {
    { Token = "heart",      Field = "MomsHeart" },
    { Token = "isaac",      Field = "Isaac" },
    { Token = "satan",      Field = "Satan" },
    { Token = "bossrush",   Field = "BossRush" },
    { Token = "bluebaby",   Field = "BlueBaby" },
    { Token = "lamb",       Field = "Lamb" },
    { Token = "megasatan",  Field = "MegaSatan" },
    { Token = "ultragreed", Field = "UltraGreed" },
    { Token = "hush",       Field = "Hush" },
    { Token = "delirium",   Field = "Delirium" },
    { Token = "mother",     Field = "Mother" },
    { Token = "beast",      Field = "Beast" },
}

local CARDS_COMMAND = "nehcards"
-- Achievement each Radiant and Misprinted card is gated on in pocketitems.xml; each one unlocks cards and nothing else
local CARD_ACHIEVEMENTS = { "POR_RCards", "POR_Magician", "POR_Chariot", "POR_Hermit", "POR_MJustice", "POR_MHierophant" }

local MARK_BY_TOKEN = {}
for _, mark in ipairs(MARKS) do
    MARK_BY_TOKEN[mark.Token] = mark
end

-- Current marks for a character, or nil when the REPENTOGON lookup is unavailable so a caller reports that rather than writing a blank set
local function readMarks(playerType)
    if type(Isaac.GetCompletionMarks) ~= "function" then return nil end

    local ok, marks = pcall(Isaac.GetCompletionMarks, playerType)
    if not ok or type(marks) ~= "table" then return nil end
    return marks
end

-- Writes a whole mark set back, as SetCompletionMarks takes one table per character rather than a single mark
local function writeMarks(playerType, marks)
    if type(Isaac.SetCompletionMarks) ~= "function" then return false end

    local payload = { PlayerType = playerType }
    for _, mark in ipairs(MARKS) do
        payload[mark.Field] = marks[mark.Field] or 0
    end
    return (pcall(Isaac.SetCompletionMarks, payload))
end

-- The token after the nehemiah_ prefix, or the one a shorthand stands for; nil for any other command
local function parseCommand(command)
    if SHORTHANDS[command] then return SHORTHANDS[command] end
    if command:sub(1, #UNTAINTED_PREFIX) == UNTAINTED_PREFIX then
        return command:sub(#UNTAINTED_PREFIX + 1)
    end
    return nil
end

-- Reads the optional 0-2 value and a/b character from the arguments, in either order
local function parseArgs(args)
    local value, playerType
    for word in string.gmatch(string.lower(args or ""), "%S+") do
        if CHARACTER_ARGS[word] then
            playerType = CHARACTER_ARGS[word]
        elseif tonumber(word) then
            value = math.max(0, math.min(HARD_VALUE, math.floor(tonumber(word))))
        end
    end
    return value, playerType
end

-- Lists every mark and the value it holds, or only the marks at one value when given one
local function reportMarks(marks, onlyValue)
    local parts = {}
    for _, mark in ipairs(MARKS) do
        local value = marks[mark.Field] or 0
        if not onlyValue or value == onlyValue then
            parts[#parts + 1] = mark.Token .. "=" .. tostring(value)
        end
    end
    if #parts == 0 then return "none" end
    return table.concat(parts, " ")
end

-- Flips one mark between cleared and earned, or to an explicit value when the command was given one
local function applyOne(marks, mark, requested)
    local current = marks[mark.Field] or 0
    local value = requested or ((current > 0) and 0 or HARD_VALUE)
    marks[mark.Field] = value
    return value
end

-- Flips every mark together, clearing them only once all of them are already earned so a partial set fills in first
local function applyAll(marks, requested)
    local complete = true
    for _, mark in ipairs(MARKS) do
        if (marks[mark.Field] or 0) <= 0 then complete = false end
    end

    local value = requested or (complete and 0 or HARD_VALUE)
    for _, mark in ipairs(MARKS) do
        marks[mark.Field] = value
    end
    return value
end

-- Unlocks every Radiant and Misprinted card achievement, or locks them all again when given 0, leaving marks and every other unlock alone
local function setCardAchievements(args)
    local lock = string.match(args or "", "^%s*0%s*$") ~= nil
    local data = Isaac.GetPersistentGameData()
    local changed = 0
    for _, name in ipairs(CARD_ACHIEVEMENTS) do
        local id = Isaac.GetAchievementIdByName(name)
        if id and id > Achievement.DEAD_GOD then
            if lock and data:Unlocked(id) then
                Isaac.ExecuteCommand("lockachievement " .. id)
                changed = changed + 1
            elseif not lock and data:TryUnlock(id) then
                changed = changed + 1
            end
        end
    end
    return "POR: " .. (lock and "locked " or "unlocked ") .. changed .. " card achievement(s) of " .. #CARD_ACHIEVEMENTS
end

-- Handles every nehemiah_ command and its shorthands, reporting what changed and for whom back to the console
function COMMANDS.OnCommand(_, command, args)
    if string.lower(command or "") == CARDS_COMMAND then return setCardAchievements(args) end
    local token = parseCommand(string.lower(command or ""))
    if not token then return end

    local requested, playerType = parseArgs(args)
    if not playerType then
        return "POR: add a (Nehemiah) or b (Tainted Nehemiah), e.g. nehall a"
    end
    local who = (playerType == CONDEMNED_TYPE) and "Tainted Nehemiah" or "Nehemiah"

    if not playerType or playerType <= 0 then
        return "POR: " .. who .. " is not registered, so the marks cannot be reached"
    end

    local marks = readMarks(playerType)
    if not marks then
        return "POR: Isaac.GetCompletionMarks is unavailable, so the marks cannot be read"
    end

    if token == REPORT_TOKEN then
        return "POR " .. who .. " marks: " .. reportMarks(marks, requested)
    end

    local label
    if token == ALL_TOKEN then
        label = "all marks -> " .. tostring(applyAll(marks, requested))
    else
        local mark = MARK_BY_TOKEN[token]
        if not mark then
            return "POR: unknown mark \"" .. token .. "\", try " .. ALL_TOKEN .. ", " .. REPORT_TOKEN .. ", or a boss name"
        end
        label = mark.Token .. " -> " .. tostring(applyOne(marks, mark, requested))
    end

    if not writeMarks(playerType, marks) then
        return "POR: Isaac.SetCompletionMarks refused the write"
    end
    return "POR " .. who .. ": " .. label
end

-- Lists the commands in REPENTOGON's console autocomplete, where that console is available
function COMMANDS.RegisterConsoleCommands()
    if type(Console) ~= "table" or type(Console.RegisterCommand) ~= "function" then return end

    local usage = " [0-2] [a|b]   a = Nehemiah, b = Tainted Nehemiah"
    local entries = {
        { "nehemiah_marks", "Lists a Nehemiah's completion marks, or only those at the given value" },
        { "nehmar", "Shorthand for nehemiah_marks" },
        { "nehemiah_all", "Toggles or sets every completion mark for a Nehemiah" },
        { "nehall", "Shorthand for nehemiah_all" },
    }
    for _, mark in ipairs(MARKS) do
        entries[#entries + 1] = { UNTAINTED_PREFIX .. mark.Token, "Toggles or sets the " .. mark.Token .. " completion mark for a Nehemiah" }
    end
    for _, entry in ipairs(entries) do
        pcall(Console.RegisterCommand, entry[1], entry[2], entry[1] .. usage, false, AutocompleteType and AutocompleteType.NONE or 0)
    end
    pcall(Console.RegisterCommand, CARDS_COMMAND, "Unlocks every Radiant and Misprinted card, or locks them again with 0", CARDS_COMMAND .. " [0]", false, AutocompleteType and AutocompleteType.NONE or 0)
end


return COMMANDS
