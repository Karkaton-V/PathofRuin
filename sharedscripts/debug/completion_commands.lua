-- Debug console commands that toggle the completion marks for both Nehemiahs, since the marks are save data no run can reach; a picks Nehemiah, b picks Tainted Nehemiah; nehemiah_excavate_all unlocks every Path of Ruin achievement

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

local EXCAVATE_COMMAND = "nehemiah_excavate_all"
local OWN_ACHIEVEMENT = "POR_Nehemiah" -- any achievement of ours, read only to learn which mod the achievements.xml entries come from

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

-- Unlocks every achievement in this mod's achievements.xml without popups, read from the game's own list so new achievements are covered; marks and save flags are left alone
local function excavateAll()
    if type(XMLData) ~= "table" or type(XMLData.GetEntryById) ~= "function" then
        return "POR: XMLData is unavailable, so the achievements cannot be listed"
    end
    local own = XMLData.GetEntryById(XMLNode.ACHIEVEMENT, Isaac.GetAchievementIdByName(OWN_ACHIEVEMENT))
    if not own or not own.sourceid then
        return "POR: could not find this mod's achievements"
    end

    local data = Isaac.GetPersistentGameData()
    local total, unlocked = 0, 0
    for id = Achievement.DEAD_GOD + 1, XMLData.GetNumEntries(XMLNode.ACHIEVEMENT) do
        local entry = XMLData.GetEntryById(XMLNode.ACHIEVEMENT, id)
        if entry and entry.sourceid == own.sourceid then
            total = total + 1
            if not data:Unlocked(id) then
                data:TryUnlock(id, true)
                unlocked = unlocked + 1
            end
        end
    end
    return "POR: unlocked " .. unlocked .. " of " .. total .. " Path of Ruin achievements; item and trinket pools follow from the next run"
end

-- Handles every nehemiah_ command and its shorthands, reporting what changed and for whom back to the console
function COMMANDS.OnCommand(_, command, args)
    if string.lower(command or "") == EXCAVATE_COMMAND then return excavateAll() end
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
    pcall(Console.RegisterCommand, EXCAVATE_COMMAND, "Unlocks every Path of Ruin achievement, however it is normally earned", EXCAVATE_COMMAND, false, AutocompleteType and AutocompleteType.NONE or 0)
end


return COMMANDS
