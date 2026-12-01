-- Adds the Tier 0.5 (Dungeon Set 2) chains to Attune.
--
-- Attune keeps its chains in Attune_Data and indexes them at PLAYER_LOGIN.
-- This file runs at load, after Attune (see Dependencies in the .toc), and
-- appends to those tables the same way Attune's own AttuneClassQuests.lua does.
-- Nothing in Attune's folder is edited.
--
-- The chains sit under one heading, TIER 0.5: an overview of the set, then one
-- chain per armor piece. Pieces handed in at the same quest share that quest's
-- chain, so their trees match apart from the piece they are named for.
--
-- Two things at the bottom of this file go past adding data. Both act on these
-- chains only: finished pieces stay under the heading until the set is complete,
-- and the links between chains are brought up to date after a hand-in.

local ADDON, NS = ...

local function warn(msg)
	print("|cffff00ff[Attune Tier 0.5]|r " .. msg)
end

if type(Attune_Data) ~= "table" or type(Attune_Data.attunes) ~= "table"
	or type(Attune_Data.steps) ~= "table" or type(AttuneLang) ~= "table" then
	warn("Attune's data tables were not found, so no chains were added.")
	return
end

local Lang = AttuneLang
local ICONS = "Interface\\Icons\\"
local SCROLL = ICONS .. "inv_scroll_03"
local GROUP = "TIER 0.5"

-- Attune's locale table hands back the key itself for a string it does not have.
local function L(key)
	local text = Lang[key]
	if text == nil or text == "" then return key end
	return text
end

-- Adds a string only where Attune has none, so its own text and translations win.
local function addLang(key, text)
	local have = rawget(Lang, key)
	if have == nil or have == "" or have == key then
		rawset(Lang, key, text)
	end
end

local function addRow(tbl, key, value)
	if tbl ~= nil and tbl[key] == nil then tbl[key] = value end
end

-------------------------------------------------------------------------
-- Steps
-------------------------------------------------------------------------

local function questStep(kind, id, location, dungeon)
	return {
		TYPE = kind, STEP = "", ID_WOWHEAD = tostring(id), LOCATION = location or "",
		ICON = SCROLL, MARKER = dungeon and "dungeon" or nil,
	}
end

local function Quest(id, location, dungeon) return questStep("Quest", id, location, dungeon) end
local function PickUp(id, location, dungeon) return questStep("Pick Up", id, location, dungeon) end
local function TurnIn(id, location, dungeon) return questStep("Turn In", id, location, dungeon) end

-- Every Item step added here, with its item ID. Tooltip.lua reads it to know which
-- of Attune's chain cells are ours.
local itemSteps = {}
NS.itemSteps = itemSteps

-- Whether an item can be in your bags before you are on its quest: a Tier 0 piece,
-- anything tradeable, or one of the two vendor items.
local function ownedAhead(id)
	if NS.SOURCES[id] ~= nil or NS.AHEAD[id] then return true end
	local material = NS.MATERIALS[id]
	return material ~= nil and material[2] == true
end

local function Item(id, count, location, dungeon)
	local item = NS.ITEMS[id]
	local step = {
		TYPE = "Item", STEP = "", ID_WOWHEAD = tostring(id), LOCATION = location or "",
		ICON = ICONS .. item[2], COUNT = (count and count > 1) and count or nil,
		MARKER = dungeon and "dungeon" or nil,
		loose = ownedAhead(id) or nil,
	}
	itemSteps[step] = id
	return step
end

-- A Tier 0 piece. The step names its dungeon where the piece has exactly one.
local function Piece(id)
	local source = NS.SOURCES[id]
	if source and source.zone then
		return Item(id, 1, L(source.zone), true)
	end
	return Item(id)
end

local function Kill(id, location, icon)
	return {
		TYPE = "Kill", STEP = "", ID_WOWHEAD = tostring(id), LOCATION = location or "",
		ICON = ICONS .. icon, MARKER = "dungeon",
	}
end

local function Level(level)
	return {
		TYPE = "Level", STEP = L("Reach level") .. " " .. level, ID_WOWHEAD = tostring(level), LOCATION = "",
		ICON = ICONS .. "spell_holy_innerfire",
	}
end

-- Honored is 9000 into the standing. LOCATION carries the faction ID on a Rep step.
local function ArgentDawnHonored()
	return {
		TYPE = "Rep", STEP = L("Honored with") .. " " .. L("Argent Dawn"), ID_WOWHEAD = "9000", LOCATION = "529",
		ICON = ICONS .. "inv_jewelry_talisman_07", loose = true,
	}
end

-- A step that is done once another chain is complete. Clicking it opens that chain.
local links = {}
local function Link(attune, label)
	local step = { TYPE = "Attune", STEP = label, ID_WOWHEAD = attune.ID, LOCATION = "", ICON = attune.ICON }
	links[#links + 1] = step
	return step
end

-- rows: top to bottom. Every step of a row follows the whole row above it,
-- or any one step of it when that row is marked any = true (pick one of these).
-- Attune draws a row right to left by step ID, so the first step listed gets the highest ID.
--
-- A loose step follows nothing. Attune treats a finished step as proof that every step
-- above it is finished and ticks them all. A Tier 0 piece you already own, a material
-- bought early or a reputation you already hold would tick quests you have not done.
-- So those steps hang off nothing, and only the step below them (the turn-in) follows them.
-- A row must not be all loose, or the chain has a gap: such items share the pick-up's row.
local function addChain(attune, rows)
	local steps = Attune_Data.steps
	local above
	for r, row in ipairs(rows) do
		local follows = "0"
		if above then
			follows = table.concat(above.ids, above.any and "|" or "&")
		end
		local ids = {}
		local count = #row
		for i, step in ipairs(row) do
			step.ID_ATTUNE = attune.ID
			step.ID = tostring(r * 10 + (count - i))
			step.STAGE = tostring(r * 10)
			step.FOLLOWS = step.loose and "0" or follows
			step.loose = nil
			if row.any then step.OR = true end
			steps[#steps + 1] = step
			ids[#ids + 1] = step.ID
		end
		above = { ids = ids, any = row.any }
	end
	steps[#steps + 1] = {
		ID_ATTUNE = attune.ID, ID = tostring((#rows + 1) * 10), TYPE = "End", STEP = "Attuned",
		LOCATION = "", ID_WOWHEAD = "0", ICON = attune.ICON,
		FOLLOWS = table.concat(above.ids, above.any and "|" or "&"), STAGE = tostring((#rows + 1) * 10),
	}
end

-------------------------------------------------------------------------
-- Pieces and the quests that lead to each
-------------------------------------------------------------------------

-- One chain per piece, in the order the game hands them out. A piece's Attune ID
-- is its position here (1 to 8) added to the class and faction's base, and the
-- overview takes 9. Add to the end only, and never reorder.
-- stage: which of the four hand-in quests rewards the piece.
-- short: caption under the icon in Attune's icon view, which is 48 pixels wide.
local PIECES = {
	{ slot = "wrist",     name = "Bracers",   short = "Bracers", stage = 1 },
	{ slot = "belt",      name = "Belt",      short = "Belt",    stage = 2 },
	{ slot = "gloves",    name = "Gloves",    short = "Gloves",  stage = 2 },
	{ slot = "boots",     name = "Boots",     short = "Boots",   stage = 3 },
	{ slot = "legs",      name = "Legs",      short = "Legs",    stage = 3 },
	{ slot = "shoulders", name = "Shoulders", short = "Shldrs",  stage = 3 },
	{ slot = "helm",      name = "Helm",      short = "Helm",    stage = 4 },
	{ slot = "chest",     name = "Chest",     short = "Chest",   stage = 4 },
}

local STAGE_DESC = {
	"Trade your Tier 0 bracers and 20 gold for the Tier 0.5 pair. The bracers are the only Tier 0 piece you need to get started.",
	"Build the Extra-Dimensional Ghost Revealer for Mux Manascrambler, then hand in your Tier 0 piece. Costs 80 gold: 40 for Mux and 40 for the Fel Elemental Rod.",
	"Help the ghost of Anthion Harmon: the 45 minute Stratholme run, a banner from Falrin Treeshaper in Dire Maul, and Theldren's team in Blackrock Depths. Then hand in your Tier 0 piece.",
	"Help Bodley put Lord Valthalak's amulet back together and lay the lord to rest in Upper Blackrock Spire. Then hand in your Tier 0 piece. The Hallowed Brazier costs 120 gold and needs Honored with the Argent Dawn.",
}
local BANK = "\n\nBank spare copies of a Tier 0 piece before you hand it in. The quest can take every copy you carry."

-- Pieces rewarded by the same quest, this one left out.
local function sharedWith(piece)
	local others = {}
	for _, other in ipairs(PIECES) do
		if other.stage == piece.stage and other ~= piece then others[#others + 1] = other end
	end
	return others
end

-- One sentence on the Tier 0 piece a chain hands in.
local function sourceSentence(id)
	local source = NS.SOURCES[id]
	if source == nil then return "" end
	local from
	if source.boss then
		from = "drops from " .. source.boss .. " in " .. source.place
	else
		from = "drops from trash in " .. source.trash
	end
	local text = "\n\nYour Tier 0 piece is " .. NS.ITEMS[id][1] .. ". It "
	if source.boe then
		return text .. "binds when equipped, " .. from .. ", and can be bought on the auction house."
	end
	return text .. "binds when picked up and " .. from .. "."
end

local function pieceDesc(piece, class)
	local desc = STAGE_DESC[piece.stage] .. sourceSentence(NS.SET1[class][piece.slot])
	local names = {}
	for _, other in ipairs(sharedWith(piece)) do names[#names + 1] = other.name end
	if #names > 0 then
		desc = desc .. "\n\nSame quests as " .. table.concat(names, " and ")
			.. ". The last turn-in takes all of these Tier 0 pieces and rewards them together."
	end
	return desc .. BANK
end

-- The quests between the stage before and this stage's hand-in. Stage 1 has none.
-- Built fresh on every call: addChain writes the chain's IDs into the step tables.
local function questRows(stage, faction)
	local f = NS.FACTION[faction]
	local city = L(f.city)
	local tanaris, steppes, plaguelands = L("Tanaris"), L("Burning Steppes"), L("Eastern Plaguelands")
	local winterspring, silithus = L("Winterspring"), L("Silithus")
	local hillsbrad, dustwallow = L("Hillsbrad Foothills"), L("Dustwallow Marsh")
	local mountain, depths = L("Blackrock Mountain"), L("Blackrock Depths")
	local lower, upper = L("Lower Blackrock Spire"), L("Upper Blackrock Spire")
	local stratholme, scholomance, direMaul = L("Stratholme"), L("Scholomance"), L("Dire Maul")

	if stage == 2 then
		return {
			{ Quest(f.device, tanaris) },
			{ PickUp(8921, tanaris) },
			{ Item(16006), Item(16203, 4), Item(13423, 10), Item(22338, 25, steppes) },
			{ TurnIn(8921, tanaris) },
			{ PickUp(8924, tanaris) },
			{ Item(21937, 12, silithus), Item(21936, 12, winterspring), Item(21935, 12, plaguelands) },
			{ TurnIn(8924, tanaris) },
			{ PickUp(8925, tanaris) },
			{ Item(21938, 1, steppes) },
			{ TurnIn(8925, tanaris) },
			{ PickUp(8928, tanaris), Item(21939, 1, winterspring) },
			{ TurnIn(8928, tanaris) },
			{ Quest(f.returnTo, city) },
		}
	elseif stage == 3 then
		return {
			{ Quest(f.anthion, plaguelands) },
			{ PickUp(8945, plaguelands) },
			{ Kill(10440, stratholme, "spell_shadow_raisedead") },
			{ TurnIn(8945, stratholme, true) },
			{ Quest(8946, plaguelands) },
			{ PickUp(8947, plaguelands), Item(11371, 3), Item(12810, 20), Item(14342, 3), Item(15407, 4) },
			{ TurnIn(8947, plaguelands) },
			{ Quest(8948, direMaul, true) },
			{ PickUp(8949, direMaul, true) },
			{ Item(21982, 25, direMaul, true) },
			{ TurnIn(8949, direMaul, true) },
			{ PickUp(8950, direMaul, true) },
			{ Item(22224, 1, direMaul, true), Item(20520, 4), Item(14344, 8) },
			{ TurnIn(8950, direMaul, true) },
			{ PickUp(9015, direMaul, true) },
			{ Kill(16059, depths, "inv_brd_banner"), Item(22047, 1, depths, true) },
			{ TurnIn(9015, plaguelands) },
		}
	elseif stage == 4 then
		return {
			{ Quest(f.bodley, mountain) },
			{ PickUp(8961, mountain) },
			{ Item(21987, 1, depths, true), Item(21988, 1, upper, true), Item(279415, 1, steppes), Item(22014), ArgentDawnHonored() },
			{ TurnIn(8961, mountain) },
			-- Bodley picks one of four at random for each of the next two quests.
			{ any = true, Quest(8963, winterspring), Quest(8962, silithus), Quest(8965, hillsbrad), Quest(8964, plaguelands) },
			{ any = true, Quest(8968, stratholme, true), Quest(8969, scholomance, true), Quest(8966, lower, true), Quest(8967, direMaul, true) },
			{ PickUp(8970, mountain) },
			{ Item(22094, 20, dustwallow) },
			{ TurnIn(8970, mountain) },
			-- And again for the second pair.
			{ any = true, Quest(8985, winterspring), Quest(8986, silithus), Quest(8988, hillsbrad), Quest(8987, plaguelands) },
			{ any = true, Quest(8991, stratholme, true), Quest(8992, scholomance, true), Quest(8989, lower, true), Quest(8990, direMaul, true) },
			{ PickUp(8994, mountain) },
			{ Item(22138, 40, lower, true), Item(13512) },
			{ TurnIn(8994, mountain) },
			{ PickUp(8995, mountain) },
			{ Kill(16042, upper, "inv_jewelry_necklace_27") },
			{ TurnIn(8995, upper, true) },
			{ Quest(8996, mountain) },
			{ Quest(f.beginning, city) },
		}
	end
	return {}
end

-- chains: this class and faction's attune entries, by slot.
local function pieceRows(class, faction, piece, chains)
	local f = NS.FACTION[faction]
	local set = NS.SET1[class]
	local quest = NS.CLASS_QUESTS[faction][class][piece.stage]
	local city = L(f.city)
	local rows = {}

	-- Opens with the level, or with links to every piece of the stage before.
	if piece.stage == 1 then
		rows[1] = { Level(58) }
	else
		local before = {}
		for _, other in ipairs(PIECES) do
			if other.stage == piece.stage - 1 then before[#before + 1] = Link(chains[other.slot], other.name) end
		end
		rows[1] = before
	end

	for _, row in ipairs(questRows(piece.stage, faction)) do
		rows[#rows + 1] = row
	end

	-- The hand-in. This chain's piece comes first, then whatever else the quest takes.
	local pieces = { Piece(set[piece.slot]) }
	for _, other in ipairs(sharedWith(piece)) do
		pieces[#pieces + 1] = Piece(set[other.slot])
	end
	-- Anthion's Parting Words starts with Anthion and ends in the city. The rest start and end there.
	local pickUpAt = piece.stage == 3 and L("Eastern Plaguelands") or city
	if piece.stage == 1 then
		-- The samples only drop on the quest, so they follow the pick-up and carry the chain down.
		pieces[#pieces + 1] = Item(f.sample, 15, L(f.sampleZone))
		rows[#rows + 1] = { PickUp(quest, pickUpAt) }
		rows[#rows + 1] = pieces
	else
		-- Tier 0 pieces only: they sit beside the pick-up.
		table.insert(pieces, 1, PickUp(quest, pickUpAt))
		rows[#rows + 1] = pieces
	end
	rows[#rows + 1] = { TurnIn(quest, city) }
	return rows
end

-- The overview: every piece as a link, one row per hand-in quest. A row opens once
-- the row above it is done. Attune paints a finished link blue and an open one red.
local OVERVIEW_ID = 9
local OVERVIEW_DESC = "All eight Tier 0.5 pieces, in the order they unlock. Each row is one hand-in quest, and a row opens once the row above it is done. Blue pieces are done, red ones are not. Click a piece to open its chain."

local function overviewRows(chains)
	local rows = {}
	for _, piece in ipairs(PIECES) do
		local row = rows[piece.stage]
		if row == nil then
			row = {}
			rows[piece.stage] = row
		end
		row[#row + 1] = Link(chains[piece.slot], piece.name)
	end
	return rows
end

-------------------------------------------------------------------------
-- Quest, item and NPC text
-------------------------------------------------------------------------

-- step ID is "8960" or "9032|8960". Attune names a step by the whole string
-- and reads level, group size and quest giver from the first ID.
local function addQuest(id, name, text, groupSize, giver)
	local key = tostring(id)
	addLang("Q1_" .. key, name)
	addLang("Q2_" .. key, text)
	for part in string.gmatch(key, "%d+") do
		local questID = tonumber(part)
		addLang("Q1_" .. part, name)
		addLang("Q2_" .. part, text)
		addRow(Attune_Data.quests, questID, { 58, groupSize })
		addRow(Attune_Data.questGivers, questID, giver)
	end
end

local function itemName(id)
	return NS.ITEMS[id][1]
end

local function addClassQuests(class, faction)
	local f = NS.FACTION[faction]
	local set = NS.SET1[class]
	local quests = NS.CLASS_QUESTS[faction][class]
	local giver = { f.pin[1], f.pin[2], f.pin[3], f.giver }
	local where = f.giver .. " in " .. f.city

	addQuest(quests[1], "An Earnest Proposition",
		"Bring 15 " .. itemName(f.sample) .. "s, 20 gold and your " .. itemName(set.wrist) .. " to " .. where .. ".\n\n"
		.. f.sampleNote .. "\n\nReward: Tier 0.5 bracers.", 1, giver)
	addQuest(quests[2], "Just Compensation",
		"Bring your " .. itemName(set.belt) .. " and " .. itemName(set.gloves) .. " to " .. where .. ".\n\n"
		.. "Reward: Tier 0.5 belt and gloves.", 1, giver)
	addQuest(quests[3], "Anthion's Parting Words",
		"Bring your " .. itemName(set.boots) .. ", " .. itemName(set.legs) .. " and " .. itemName(set.shoulders) .. " to " .. where .. ".\n\n"
		.. "Reward: Tier 0.5 boots, legs and shoulders.", 1, NS.ANTHION)
	addQuest(quests[4], "Saving the Best for Last",
		"Give " .. f.giver .. " your " .. itemName(set.helm) .. " and " .. itemName(set.chest) .. ".\n\n"
		.. "Reward: Tier 0.5 helm and chest.", 1, giver)
end

local function addSharedText()
	-- Deliana and Mokvar each start their own copy of a shared quest.
	local cityGiver = {}
	for _, faction in ipairs(NS.FACTIONS) do
		local f = NS.FACTION[faction]
		local giver = { f.pin[1], f.pin[2], f.pin[3], f.giver }
		cityGiver[f.device] = giver
		cityGiver[f.anthion] = giver
		for part in string.gmatch(f.bodley, "%d+") do
			-- 8960 sits on both factions' steps. The first ID of a step picks the pin,
			-- so 8960 keeps Deliana and the Horde step leads with 9032.
			if cityGiver[tonumber(part)] == nil then cityGiver[tonumber(part)] = giver end
		end
	end

	for id, q in pairs(NS.QUESTS) do
		local giver = q[4]
		if giver == "city" then giver = cityGiver[id] end
		addQuest(id, q[1], q[2], q[3], giver)
	end
	for _, faction in ipairs(NS.FACTIONS) do
		local f = NS.FACTION[faction]
		local first = tonumber(string.match(f.bodley, "%d+"))
		local q = NS.QUESTS[first]
		addQuest(f.bodley, q[1], q[2], q[3], cityGiver[first])
	end

	for id, item in pairs(NS.ITEMS) do
		addLang("I_" .. id, item[1])
	end

	for id, npc in pairs(NS.NPCS) do
		addLang("N1_" .. id, npc[1])
		addLang("N2_" .. id, npc[2])
		addRow(Attune_Data.npcs, id, { npc[3], L(npc[4]), L(npc[5]) })
	end
end

-------------------------------------------------------------------------
-- Registration
-------------------------------------------------------------------------

-- Attune starts a new heading whenever the group changes from one list entry to the
-- next, so every Tier 0.5 chain goes in as one block. It sits after the last class
-- chain, which puts the heading between the class headings and the ones below them.
local function insertBlock(list)
	local attunes = Attune_Data.attunes
	local at = 0
	for i, a in ipairs(attunes) do
		if a.CLASS ~= nil and a.CLASS ~= "" then at = i end
	end
	for n, a in ipairs(list) do
		table.insert(attunes, at + n, a)
	end
end

-- With "See class quests for all classes" on, the heading lists every class.
-- Another class's chain carries the class name so the entries can be told apart.
local function chainName(name, class)
	local playerClass = UnitClass and select(2, UnitClass("player"))
	if playerClass ~= nil and playerClass ~= class then
		local classNames = LOCALIZED_CLASS_NAMES_MALE
		local className = classNames and classNames[class] or (class:sub(1, 1) .. class:sub(2):lower())
		name = name .. " (" .. className .. ")"
	end
	return name
end

local added = {}
-- Chains that stay under the heading while the set is unfinished, by attune ID.
local keep = {}
-- Hand-in quests, by quest ID.
local handIns = {}

local function register()
	addSharedText()

	-- Attune never shows or records the other faction's chains, and it walks every step
	-- of every chain on each scan, so only this character's faction goes in.
	-- Both go in if the faction cannot be read yet.
	local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
	if playerFaction ~= nil and NS.FACTION[playerFaction] == nil then playerFaction = nil end

	local block = {}
	for classIndex, class in ipairs(NS.CLASSES) do
		for factionIndex, faction in ipairs(NS.FACTIONS) do
			if playerFaction == nil or faction == playerFaction then
			local base = NS.BASE_ID + ((classIndex - 1) * #NS.FACTIONS + (factionIndex - 1)) * NS.ID_BLOCK
			local overview = {
				ID = tostring(base + OVERVIEW_ID),
				NAME = chainName("Tier 0.5", class),
				SHORT = "Set",
				EXPAC = L("World of Warcraft"),
				GROUP = GROUP,
				CLASS = class,
				FACTION = faction,
				ICON = ICONS .. "inv_misc_map_01",
				DESC = OVERVIEW_DESC,
				GROUPSIZE = 1,
				LEVELS = "58",
			}
			block[#block + 1] = overview
			added[#added + 1] = overview.ID
			keep[overview.ID] = true

			local chains = {}
			for index, piece in ipairs(PIECES) do
				local attune = {
					ID = tostring(base + index),
					NAME = chainName("Tier 0.5: " .. piece.name, class),
					SHORT = piece.short,
					EXPAC = L("World of Warcraft"),
					GROUP = GROUP,
					CLASS = class,
					FACTION = faction,
					ICON = ICONS .. NS.ITEMS[NS.SET1[class][piece.slot]][2],
					DESC = pieceDesc(piece, class),
					GROUPSIZE = 1,
					LEVELS = "58",
				}
				chains[piece.slot] = attune
				block[#block + 1] = attune
				added[#added + 1] = attune.ID
				keep[attune.ID] = true
			end
			addClassQuests(class, faction)
			for _, quest in ipairs(NS.CLASS_QUESTS[faction][class]) do
				handIns[quest] = true
			end
			addChain(overview, overviewRows(chains))
			for _, piece in ipairs(PIECES) do
				addChain(chains[piece.slot], pieceRows(class, faction, piece, chains))
			end
			end
		end
	end
	insertBlock(block)
end

local ok, err = pcall(register)
if not ok then
	warn("could not add the chains: " .. tostring(err))
	return
end

-- Attune builds its step index and each character's progress table at login.
-- An addon loaded on demand after that has to ask for both again.
if IsLoggedIn and IsLoggedIn() then
	if type(Attune_DB) == "table" and type(Attune_DB.toons) == "table" then
		for _, toon in pairs(Attune_DB.toons) do
			if type(toon) == "table" and type(toon.attuned) == "table" then
				for _, id in ipairs(added) do
					if toon.attuned[id] == nil then toon.attuned[id] = 0 end
				end
			end
		end
	end
	if type(Attune_BuildStepIndex) == "function" then Attune_BuildStepIndex() end
end

-------------------------------------------------------------------------
-- Finished pieces stay under the heading
-------------------------------------------------------------------------

-- With Attune's "archive completed" setting on, a finished chain moves to the
-- Completed list. For this set that hides which pieces are done, so its chains
-- stay put until the last hand-in (Saving the Best for Last) is turned in, and
-- then all move together.
--
-- Attune_LoadTree has no per-chain switch for this. It asks Attune_IsSkipped about
-- each chain just before it reads the setting, so the setting is turned off for
-- these chains for the length of that one check and put back straight after.
-- If Attune changes how it builds the list, the chains go back to moving when done.

local function setFinished()
	local class = UnitClass and select(2, UnitClass("player"))
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	local quests = class and faction and NS.CLASS_QUESTS[faction] and NS.CLASS_QUESTS[faction][class]
	if quests == nil then return true end
	local last = quests[#quests]
	if type(Attune_QuestFlaggedCompleted) == "function" then
		return Attune_QuestFlaggedCompleted(last) and true or false
	end
	if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
		return C_QuestLog.IsQuestFlaggedCompleted(last) and true or false
	end
	return true
end

if type(Attune_LoadTree) == "function" and type(Attune_IsSkipped) == "function" then
	local loadTree, isSkipped = Attune_LoadTree, Attune_IsSkipped
	local building = false

	function Attune_IsSkipped(attuneId, ...)
		if building then
			Attune_DB.archiveCompleted = not keep[attuneId]
		end
		return isSkipped(attuneId, ...)
	end

	function Attune_LoadTree(...)
		if building or type(Attune_DB) ~= "table" or Attune_DB.archiveCompleted ~= true or setFinished() then
			return loadTree(...)
		end
		building = true
		local ok, err = pcall(loadTree, ...)
		building = false
		Attune_DB.archiveCompleted = true
		if not ok then error(err, 0) end
	end
end

-------------------------------------------------------------------------
-- Links between chains
-------------------------------------------------------------------------

-- Attune marks a link step done only in its login scan. A piece finished during
-- play would leave its links red in the overview and in the chains that need it
-- until the next login, so they are marked here: after a hand-in, and once after
-- login when Attune has read the quest flags.

-- Attune's key for the character being played: "First Last" on Forever, or the bare name.
local function currentToon()
	if type(Attune_DB) ~= "table" or type(Attune_DB.toons) ~= "table" or not UnitName then return nil end
	local name, last = UnitName("player")
	if name == nil or name == "" then return nil end
	local key = name
	if last ~= nil and last ~= "" then key = name .. " " .. last end
	local toon = Attune_DB.toons[key]
	if type(toon) ~= "table" or type(toon.done) ~= "table" or type(toon.attuned) ~= "table" then return nil end
	return toon
end

local function syncLinks()
	local toon = currentToon()
	if toon == nil then return end
	local changed = false
	for _, step in ipairs(links) do
		local key = step.ID_ATTUNE .. "-" .. step.ID
		if not toon.done[key] and (tonumber(toon.attuned[step.ID_WOWHEAD]) or 0) >= 100 then
			toon.done[key] = 1
			changed = true
		end
	end
	if not changed then return end
	-- Closes the overview once its last row is done, then redraws.
	if type(Attune_CheckComplete) == "function" then pcall(Attune_CheckComplete, true, true) end
	if type(Attune_ForceAttuneTabRefresh) == "function" then pcall(Attune_ForceAttuneTabRefresh) end
end

if CreateFrame and C_Timer and C_Timer.After then
	local watcher = CreateFrame("Frame")
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("QUEST_TURNED_IN")
	watcher:SetScript("OnEvent", function(self, event, questID)
		if event == "PLAYER_ENTERING_WORLD" then
			-- Attune reads the quest flags again 3 seconds after this event.
			self:UnregisterEvent("PLAYER_ENTERING_WORLD")
			C_Timer.After(6, syncLinks)
		elseif handIns[tonumber(questID) or 0] then
			C_Timer.After(1.5, syncLinks)
		end
	end)
end
