-- Tier 0.5 (Dungeon Set 2) quest data for WoW Forever.
--
-- Quest IDs: QuestieDB's Forever database and wowhead.com/forever.
-- Forever runs the class hand-in quests on IDs 84147-84210, with 97411-97414
-- (Horde paladin) and 97447-97450 (Alliance shaman) added. The quests in
-- between keep their 1.12 IDs. Deliana is NPC 230319 and Mokvar is NPC 230317.
-- Three Kings of Flame (8961) asks for the Ash of Asharell in place of the
-- Cinder of Cynders, so the Silithus summon is gone.

local ADDON, NS = ...

-- Attune IDs are worked out from a class's position in this list, and saved
-- progress is stored under those IDs. Add to the end only. Never reorder.
NS.CLASSES = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
NS.FACTIONS = { "Alliance", "Horde" }

-- First attune ID is BASE_ID + 1. Attune's own IDs stop at 5298.
-- Each class and faction gets a block of ID_BLOCK IDs: 1 to 8 for the pieces, 9 for the overview.
-- 7501-7572 belonged to version 0.1.0, which had four chains per class. Leave that range
-- unused: progress saved under it would land on the wrong chains.
-- 7601-7744 and 7801-7979 were earlier layouts of 0.2.0. Same rule.
NS.BASE_ID = 8000
NS.ID_BLOCK = 10

-- Class hand-in quests, one per reward stage:
-- An Earnest Proposition, Just Compensation, Anthion's Parting Words, Saving the Best for Last.
NS.CLASS_QUESTS = {
	Alliance = {
		DRUID   = { 84147, 84163, 84179, 84195 },
		HUNTER  = { 84148, 84164, 84180, 84196 },
		MAGE    = { 84149, 84165, 84181, 84197 },
		PALADIN = { 84150, 84166, 84182, 84198 },
		PRIEST  = { 84151, 84167, 84183, 84199 },
		ROGUE   = { 84152, 84168, 84184, 84200 },
		SHAMAN  = { 97447, 97448, 97449, 97450 },
		WARLOCK = { 84153, 84169, 84185, 84201 },
		WARRIOR = { 84154, 84170, 84186, 84202 },
	},
	Horde = {
		DRUID   = { 84155, 84171, 84187, 84203 },
		HUNTER  = { 84156, 84172, 84188, 84204 },
		MAGE    = { 84157, 84173, 84189, 84205 },
		PALADIN = { 97411, 97412, 97413, 97414 },
		PRIEST  = { 84158, 84174, 84190, 84206 },
		ROGUE   = { 84159, 84175, 84191, 84207 },
		SHAMAN  = { 84160, 84176, 84192, 84208 },
		WARLOCK = { 84161, 84177, 84193, 84209 },
		WARRIOR = { 84162, 84178, 84194, 84210 },
	},
}

-- Per faction: quest giver, city, sample item and the faction's copy of each shared quest.
-- Mokvar hands out Bodley's Unfortunate Fate as 8960 on Forever. 9032 is the 1.12 Horde ID
-- and stays as a second ID on the step in case it is still in use.
NS.FACTION = {
	Alliance = {
		giver = "Deliana", giverNpc = 230319, city = "Ironforge", pin = { 1455, 43.6, 52.6 },
		sample = 21928, sampleZone = "Winterspring",
		sampleNote = "The samples drop from the frostsabers and bears of Winterspring.",
		device = 8922, returnTo = 8977, anthion = 8929, bodley = "8960", beginning = 8997,
	},
	Horde = {
		giver = "Mokvar", giverNpc = 230317, city = "Orgrimmar", pin = { 1454, 35.0, 38.3 },
		sample = 22381, sampleZone = "Silithus",
		sampleNote = "The samples drop from the spiders and scorpions of Silithus.",
		device = 8923, returnTo = 8978, anthion = 8930, bodley = "9032|8960", beginning = 8998,
	},
}

-- Quest givers away from the two cities: { uiMapID, x, y, name }.
-- No map ID means the giver stands inside a dungeon.
local MUX     = { 1446, 52.5, 27.2, "Mux Manascrambler" }
local ANTHION = { 1423, 26.1, 11.3, "Anthion Harmon" }
local BODLEY  = { 1428, 32.2, 25.5, "Bodley" }
local YSIDA   = { nil, nil, nil, "Ysida Harmon" }
local FALRIN  = { nil, nil, nil, "Falrin Treeshaper" }
local SPIRIT  = { nil, nil, nil, "Spirit of Lord Valthalak" }
NS.ANTHION = ANTHION

-- Shared quests: [questID] = { name, text, group size, quest giver }.
-- A giver of "city" is filled in with Deliana or Mokvar.
local PICK_ONE = "\n\nBodley offers one of four versions of this quest at random."
local ANY_BOSS = "\n\nThe amulet piece drops from any of the four summoned bosses, but the kill has to be the boss your own quest names."

NS.QUESTS = {
	-- Belt and gloves
	[8922] = { "A Supernatural Device", "Take the Sealed Blood Container to Mux Manascrambler in Gadgetzan.", 1, "city" },
	[8923] = { "A Supernatural Device", "Take the Sealed Venom Container to Mux Manascrambler in Gadgetzan.", 1, "city" },
	[8921] = { "The Ectoplasmic Distiller", "Bring Mux Manascrambler 1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, 25 Volcanic Ash and 40 gold.\n\nVolcanic Ash is gathered from ash piles all over the Burning Steppes. It cannot be collected before you have the quest.", 1, MUX },
	[8924] = { "Hunting for Ectoplasm", "Collect 12 Scorched Ectoplasm in Silithus, 12 Frozen Ectoplasm in Winterspring and 12 Stable Ectoplasm in the Eastern Plaguelands, then return to Mux with the Ectoplasmic Distiller.\n\nPlacing the distiller uses 1 Goblin Rocket Fuel and it lasts 5 minutes. You and the ghost both have to be within 20 yards of it when the ghost dies. Mux gives you 8 fuel. Bring more.", 1, MUX },
	[8925] = { "A Portable Power Source", "Kill Magma Lord Bokk in the Burning Steppes (35.7, 56.2) and bring his Magma Core to Mux.", 1, MUX },
	[8928] = { "A Shifty Merchant", "Buy a Fel Elemental Rod from Vi'el and return to Mux.\n\nVi'el is an imp in a cave at the entrance to Darkwhisper Gorge in Winterspring (58, 78), with level 60 elites around him. The rod costs 40 gold. Players report the price goes up once you are on this quest, so buy it beforehand.", 1, MUX },
	[8977] = { "Return to Deliana", "Take the Extra-Dimensional Ghost Revealer to Deliana in Ironforge.", 1, MUX },
	[8978] = { "Return to Mokvar", "Take the Extra-Dimensional Ghost Revealer to Mokvar in Orgrimmar.", 1, MUX },

	-- Boots, legs and shoulders
	[8929] = { "In Search of Anthion", "Use the Extra-Dimensional Ghost Revealer at the main gate of Stratholme and speak with the ghost of Anthion Harmon. He walks the bridge outside the entrance.", 1, "city" },
	[8930] = { "In Search of Anthion", "Use the Extra-Dimensional Ghost Revealer at the main gate of Stratholme and speak with the ghost of Anthion Harmon. He walks the bridge outside the entrance.", 1, "city" },
	[8945] = { "Dead Man's Plea", "Go into Stratholme through the service gate and rescue Ysida Harmon from Baron Rivendare.\n\nThis is the 45 minute run. You have to be fighting the Baron before the timer runs out.", 5, ANTHION },
	[8946] = { "Proof of Life", "Bring Ysida's Locket to Anthion Harmon outside Stratholme.", 1, YSIDA },
	[8947] = { "Anthion's Strange Request", "Bring Anthion Harmon 3 Dark Iron Bars, 20 Enchanted Leather, 3 Mooncloth and 4 Cured Rugged Hides.", 1, ANTHION },
	[8948] = { "Anthion's Old Friend", "Take the Incomplete Banner of Provocation to Falrin Treeshaper in the Athenaeum, the library of Dire Maul.\n\nThe library door needs the Crescent Key from Pusillin in Dire Maul East.", 5, ANTHION },
	[8949] = { "Falrin's Vendetta", "Collect 25 Ogre Warbeads from the ogres of Dire Maul or Blackrock Spire and return to Falrin Treeshaper.", 5, FALRIN },
	[8950] = { "The Instigator's Enchantment", "Bring Falrin Treeshaper 1 Jeering Spectre's Essence, 4 Dark Runes and 8 Large Brilliant Shards.\n\nThe essence drops from the Eldreth ghosts in Dire Maul West.", 5, FALRIN },
	[9015] = { "The Challenge", "Place the Banner of Provocation in the middle of the Ring of the Law in Blackrock Depths as High Justice Grimstone sentences you. Defeat Theldren and his gladiators, then bring the Top Piece of Lord Valthalak's Amulet to Anthion Harmon outside Stratholme.", 5, FALRIN },

	-- Helm and chest
	[8960] = { "Bodley's Unfortunate Fate", "Travel to Blackrock Mountain and use the Extra-Dimensional Ghost Revealer to find Bodley outside the entrance to Blackrock Spire.", 1, "city" },
	[9032] = { "Bodley's Unfortunate Fate", "Travel to Blackrock Mountain and use the Extra-Dimensional Ghost Revealer to find Bodley outside the entrance to Blackrock Spire.", 1, "city" },
	[8961] = { "Three Kings of Flame", "Bring Bodley the Incendicite of Incendius, the Ember of Emberseer, the Ash of Asharell and a Hallowed Brazier.\n\nLord Incendius is in Blackrock Depths and Pyroguard Emberseer in Upper Blackrock Spire. Executor Asharell is summoned at the Forgotten Brazier, in a cave in the Burning Steppes. He is an elite, so bring a group.\n\nThe Hallowed Brazier costs 120 gold from an Argent Dawn quartermaster and needs Honored.", 5, BODLEY },
	[8962] = { "Components of Importance", "Bring Bodley Druidical Remains.\n\nThey drop from the silithid of Hive'Regal in Silithus." .. PICK_ONE, 1, BODLEY },
	[8963] = { "Components of Importance", "Bring Bodley a Starbreeze Village Relic.\n\nIt drops from the Frostmaul giants of Frostwhisper Gorge in Winterspring." .. PICK_ONE, 1, BODLEY },
	[8964] = { "Components of Importance", "Bring Bodley a Brilliant Sword of Zealotry.\n\nIt drops from the Scarlet Praetorians of Tyr's Hand in the Eastern Plaguelands." .. PICK_ONE, 1, BODLEY },
	[8965] = { "Components of Importance", "Bring Bodley Soul Ashes of the Banished.\n\nThey drop from the undead on Purgation Isle, off the coast of Hillsbrad Foothills." .. PICK_ONE, 1, BODLEY },
	[8966] = { "The Left Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in War Master Voone's room in Lower Blackrock Spire to summon Mor Grayhoof. Kill him and bring Bodley the Left Piece of Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8967] = { "The Left Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Alzzin the Wildshaper's room in Dire Maul East to summon Isalien. Kill her and bring Bodley the Left Piece of Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8968] = { "The Left Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Balnazzar's room in Stratholme to summon Jarien and Sothos. Kill them and bring Bodley the Left Piece of Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8969] = { "The Left Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Ras Frostwhisper's room in Scholomance to summon Kormok. Kill him and bring Bodley the Left Piece of Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8970] = { "I See Alcaz Island In Your Future...", "Gather 20 Bloodkelp from the Strashaz naga on Alcaz Island in Dustwallow Marsh and return to Bodley.\n\nThe island is full of elites. Two or three players make it manageable.", 5, BODLEY },
	[8985] = { "More Components of Importance", "Bring Bodley a Starbreeze Village Relic.\n\nIt drops from the Frostmaul giants of Frostwhisper Gorge in Winterspring." .. PICK_ONE, 1, BODLEY },
	[8986] = { "More Components of Importance", "Bring Bodley Druidical Remains.\n\nThey drop from the silithid of Hive'Regal in Silithus." .. PICK_ONE, 1, BODLEY },
	[8987] = { "More Components of Importance", "Bring Bodley a Brilliant Sword of Zealotry.\n\nIt drops from the Scarlet Praetorians of Tyr's Hand in the Eastern Plaguelands." .. PICK_ONE, 1, BODLEY },
	[8988] = { "More Components of Importance", "Bring Bodley Soul Ashes of the Banished.\n\nThey drop from the undead on Purgation Isle, off the coast of Hillsbrad Foothills." .. PICK_ONE, 1, BODLEY },
	[8989] = { "The Right Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in War Master Voone's room in Lower Blackrock Spire to summon Mor Grayhoof. Kill him and bring Bodley the recombined Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8990] = { "The Right Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Alzzin the Wildshaper's room in Dire Maul East to summon Isalien. Kill her and bring Bodley the recombined Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8991] = { "The Right Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Balnazzar's room in Stratholme to summon Jarien and Sothos. Kill them and bring Bodley the recombined Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8992] = { "The Right Piece of Lord Valthalak's Amulet", "Use the Brazier of Beckoning in Ras Frostwhisper's room in Scholomance to summon Kormok. Kill him and bring Bodley the recombined Lord Valthalak's Amulet." .. PICK_ONE .. ANY_BOSS, 5, BODLEY },
	[8994] = { "Final Preparations", "Bring Bodley 40 Blackrock Bracers and a Flask of Supreme Power.\n\nThe bracers drop from the orcs of Lower and Upper Blackrock Spire.", 5, BODLEY },
	[8995] = { "Mea Culpa, Lord Valthalak", "Use the Brazier of Beckoning in The Beast's room in Upper Blackrock Spire to summon Lord Valthalak. Kill him, use Lord Valthalak's Amulet on the corpse, and hand the amulet to the Spirit of Lord Valthalak.", 10, BODLEY },
	[8996] = { "Return to Bodley", "Return to Bodley in Blackrock Mountain with the Brazier of Beckoning.\n\nHe trades it for the Brazier of Invocation, which summons any boss of this chain and is yours to keep.", 1, SPIRIT },
	[8997] = { "Back to the Beginning", "Speak with Deliana at the High Seat in Ironforge.", 1, BODLEY },
	[8998] = { "Back to the Beginning", "Speak with Mokvar in Grommash Hold, in Orgrimmar's Valley of Wisdom.", 1, BODLEY },
}

-- Kill steps: [npcID] = { name, note, level, rank, type }.
NS.NPCS = {
	[10440] = { "Baron Rivendare", "The last boss of the undead side of Stratholme.", "62", "Boss", "Undead" },
	[16059] = { "Theldren", "Summoned by placing the Banner of Provocation in the Ring of the Law in Blackrock Depths. He fights alongside four gladiators.", "60", "Elite", "Humanoid" },
	[16042] = { "Lord Valthalak", "Summoned with the Brazier of Beckoning in The Beast's room in Upper Blackrock Spire.", "??", "Boss", "Humanoid" },
}

-- Dungeon Set 1 pieces handed in, by slot. Order inside a class: belt, wrist, gloves, boots, shoulders, helm, chest, legs.
NS.SET1 = {
	DRUID = { belt = 16716, wrist = 16714, gloves = 16717, boots = 16715, shoulders = 16718, helm = 16720, chest = 16706, legs = 16719 },
	HUNTER = { belt = 16680, wrist = 16681, gloves = 16676, boots = 16675, shoulders = 16679, helm = 16677, chest = 16674, legs = 16678 },
	MAGE = { belt = 16685, wrist = 16683, gloves = 16684, boots = 16682, shoulders = 16689, helm = 16686, chest = 16688, legs = 16687 },
	PALADIN = { belt = 16723, wrist = 16722, gloves = 16724, boots = 16725, shoulders = 16729, helm = 16727, chest = 16726, legs = 16728 },
	PRIEST = { belt = 16696, wrist = 16697, gloves = 16692, boots = 16691, shoulders = 16695, helm = 16693, chest = 16690, legs = 16694 },
	ROGUE = { belt = 16713, wrist = 16710, gloves = 16712, boots = 16711, shoulders = 16708, helm = 16707, chest = 16721, legs = 16709 },
	SHAMAN = { belt = 16673, wrist = 16671, gloves = 16672, boots = 16670, shoulders = 16669, helm = 16667, chest = 16666, legs = 16668 },
	WARLOCK = { belt = 16702, wrist = 16703, gloves = 16705, boots = 16704, shoulders = 16701, helm = 16698, chest = 16700, legs = 16699 },
	WARRIOR = { belt = 16736, wrist = 16735, gloves = 16737, boots = 16734, shoulders = 16733, helm = 16731, chest = 16730, legs = 16732 },
}

-- [itemID] = { English name, icon }. Names and icons from wowhead.com/forever.
NS.ITEMS = {
	-- Quest materials and drops
	[21928] = { "Winterspring Blood Sample", "spell_shadow_lifedrain" },
	[22381] = { "Silithus Venom Sample", "inv_misc_slime_01" },
	[16006] = { "Delicate Arcanite Converter", "inv_gizmo_07" },
	[16203] = { "Greater Eternal Essence", "inv_enchant_essenceeternallarge" },
	[13423] = { "Stonescale Oil", "inv_potion_68" },
	[22338] = { "Volcanic Ash", "inv_misc_dust_02" },
	[21937] = { "Scorched Ectoplasm", "inv_potion_33" },
	[21936] = { "Frozen Ectoplasm", "inv_potion_20" },
	[21935] = { "Stable Ectoplasm", "inv_potion_29" },
	[21938] = { "Magma Core", "inv_misc_gem_bloodstone_02" },
	[21939] = { "Fel Elemental Rod", "inv_staff_18" },
	[11371] = { "Dark Iron Bar", "inv_ingot_mithril" },
	[12810] = { "Enchanted Leather", "inv_misc_rune_05" },
	[14342] = { "Mooncloth", "inv_fabric_moonrag_01" },
	[15407] = { "Cured Rugged Hide", "inv_misc_pelt_bear_03" },
	[21982] = { "Ogre Warbeads", "inv_jewelry_necklace_19" },
	[22224] = { "Jeering Spectre's Essence", "inv_poison_mindnumbing" },
	[14344] = { "Large Brilliant Shard", "inv_enchant_shardbrilliantlarge" },
	[20520] = { "Dark Rune", "spell_shadow_sealofkings" },
	[22047] = { "Top Piece of Lord Valthalak's Amulet", "inv_jewelry_necklace_28" },
	[21987] = { "Incendicite of Incendius", "inv_ore_thorium_01" },
	[21988] = { "Ember of Emberseer", "inv_ammo_firetar" },
	[279415] = { "Ash of Asharell", "inv_misc_ashenpigment" },
	[22014] = { "Hallowed Brazier", "inv_misc_enggizmos_21" },
	[22094] = { "Bloodkelp", "inv_misc_herb_11a" },
	[13512] = { "Flask of Supreme Power", "inv_potion_41" },
	[22138] = { "Blackrock Bracer", "inv_bracer_15" },
	-- Druid
	[16716] = { "Wildheart Belt", "inv_belt_15" },
	[16714] = { "Wildheart Bracers", "inv_bracer_09" },
	[16717] = { "Wildheart Gloves", "inv_gauntlets_17" },
	[16715] = { "Wildheart Boots", "inv_boots_08" },
	[16718] = { "Wildheart Spaulders", "inv_shoulder_01" },
	[16720] = { "Wildheart Cowl", "inv_helmet_27" },
	[16706] = { "Wildheart Vest", "inv_chest_plate06" },
	[16719] = { "Wildheart Kilt", "inv_pants_08" },
	-- Hunter
	[16680] = { "Beaststalker's Belt", "inv_belt_28" },
	[16681] = { "Beaststalker's Bindings", "inv_bracer_17" },
	[16676] = { "Beaststalker's Gloves", "inv_gauntlets_10" },
	[16675] = { "Beaststalker's Boots", "inv_boots_plate_07" },
	[16679] = { "Beaststalker's Mantle", "inv_shoulder_10" },
	[16677] = { "Beaststalker's Cap", "inv_helmet_24" },
	[16674] = { "Beaststalker's Tunic", "inv_chest_chain_03" },
	[16678] = { "Beaststalker's Pants", "inv_pants_03" },
	-- Mage
	[16685] = { "Magister's Belt", "inv_belt_08" },
	[16683] = { "Magister's Bindings", "inv_jewelry_ring_23" },
	[16684] = { "Magister's Gloves", "inv_gauntlets_17" },
	[16682] = { "Magister's Boots", "inv_boots_02" },
	[16689] = { "Magister's Mantle", "inv_shoulder_23" },
	[16686] = { "Magister's Crown", "inv_crown_02" },
	[16688] = { "Magister's Robes", "inv_chest_cloth_25" },
	[16687] = { "Magister's Leggings", "inv_pants_06" },
	-- Paladin
	[16723] = { "Lightforge Belt", "inv_belt_11" },
	[16722] = { "Lightforge Bracers", "inv_bracer_14" },
	[16724] = { "Lightforge Gauntlets", "inv_gauntlets_19" },
	[16725] = { "Lightforge Boots", "inv_boots_plate_03" },
	[16729] = { "Lightforge Spaulders", "inv_shoulder_10" },
	[16727] = { "Lightforge Helm", "inv_helmet_08" },
	[16726] = { "Lightforge Breastplate", "inv_chest_plate03" },
	[16728] = { "Lightforge Legplates", "inv_pants_04" },
	-- Priest
	[16696] = { "Devout Belt", "inv_belt_10" },
	[16697] = { "Devout Bracers", "inv_belt_31" },
	[16692] = { "Devout Gloves", "inv_gauntlets_14" },
	[16691] = { "Devout Sandals", "inv_boots_05" },
	[16695] = { "Devout Mantle", "inv_shoulder_02" },
	[16693] = { "Devout Crown", "inv_crown_01" },
	[16690] = { "Devout Robe", "inv_chest_cloth_11" },
	[16694] = { "Devout Skirt", "inv_pants_08" },
	-- Rogue
	[16713] = { "Shadowcraft Belt", "inv_belt_03" },
	[16710] = { "Shadowcraft Bracers", "inv_bracer_07" },
	[16712] = { "Shadowcraft Gloves", "inv_gauntlets_24" },
	[16711] = { "Shadowcraft Boots", "inv_boots_08" },
	[16708] = { "Shadowcraft Spaulders", "inv_shoulder_07" },
	[16707] = { "Shadowcraft Cap", "inv_helmet_41" },
	[16721] = { "Shadowcraft Tunic", "inv_chest_leather_07" },
	[16709] = { "Shadowcraft Pants", "inv_pants_02" },
	-- Shaman
	[16673] = { "Cord of Elements", "inv_belt_16" },
	[16671] = { "Bindings of Elements", "inv_bracer_02" },
	[16672] = { "Gauntlets of Elements", "inv_gauntlets_11" },
	[16670] = { "Boots of Elements", "inv_boots_wolf" },
	[16669] = { "Pauldrons of Elements", "inv_shoulder_29" },
	[16667] = { "Coif of Elements", "inv_helmet_04" },
	[16666] = { "Vest of Elements", "inv_chest_chain_11" },
	[16668] = { "Kilt of Elements", "inv_pants_03" },
	-- Warlock
	[16702] = { "Dreadmist Belt", "inv_belt_12" },
	[16703] = { "Dreadmist Bracers", "inv_bracer_13" },
	[16705] = { "Dreadmist Wraps", "inv_gauntlets_32" },
	[16704] = { "Dreadmist Sandals", "inv_boots_05" },
	[16701] = { "Dreadmist Mantle", "inv_misc_bone_taurenskull_01" },
	[16698] = { "Dreadmist Mask", "inv_helmet_29" },
	[16700] = { "Dreadmist Robe", "inv_chest_cloth_49" },
	[16699] = { "Dreadmist Leggings", "inv_pants_08" },
	-- Warrior
	[16736] = { "Belt of Valor", "inv_belt_34" },
	[16735] = { "Bracers of Valor", "inv_bracer_18" },
	[16737] = { "Gauntlets of Valor", "inv_gauntlets_26" },
	[16734] = { "Boots of Valor", "inv_boots_plate_03" },
	[16733] = { "Spaulders of Valor", "inv_shoulder_30" },
	[16731] = { "Helm of Valor", "inv_helmet_02" },
	[16730] = { "Breastplate of Valor", "inv_chest_plate03" },
	[16732] = { "Legplates of Valor", "inv_pants_04" },
}

-- Where each Tier 0 piece comes from. Sources: the Wowhead guide's per-class tables, checked against
-- QuestieDB's drop lists. Bind type: the item's Wowhead tooltip.
-- boe: binds when equipped, so it can be traded. boss + place, or trash for a zone drop.
-- zone: the dungeon shown on the chain's step, where there is exactly one.
NS.SOURCES = {
	[16680] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Beaststalker's Belt
	[16681] = { boe = true, trash = "Blackrock Spire and Stratholme" }, -- Beaststalker's Bindings
	[16676] = { boe = true, boss = "War Master Voone", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Beaststalker's Gloves
	[16675] = { boe = false, boss = "Nerub'enkan", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Beaststalker's Boots
	[16679] = { boe = false, boss = "Overlord Wyrmthalak", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Beaststalker's Mantle
	[16677] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Beaststalker's Cap
	[16674] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Beaststalker's Tunic
	[16678] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Beaststalker's Pants
	[16685] = { boe = true, trash = "Blackrock Spire, Stratholme and Scholomance" }, -- Magister's Belt
	[16683] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Magister's Bindings
	[16684] = { boe = true, boss = "Doctor Theolen Krastinov", place = "Scholomance", zone = "Scholomance" }, -- Magister's Gloves
	[16682] = { boe = false, boss = "Hearthsinger Forresten", place = "Stratholme (live side)", zone = "Stratholme" }, -- Magister's Boots
	[16689] = { boe = false, boss = "Ras Frostwhisper", place = "Scholomance", zone = "Scholomance" }, -- Magister's Mantle
	[16686] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Magister's Crown
	[16688] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Magister's Robes
	[16687] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Magister's Leggings
	[16716] = { boe = true, trash = "Blackrock Spire and Scholomance" }, -- Wildheart Belt
	[16714] = { boe = true, trash = "Scholomance and Stratholme" }, -- Wildheart Bracers
	[16717] = { boe = true, boss = "The Unforgiven", place = "Stratholme (live side)", zone = "Stratholme" }, -- Wildheart Gloves
	[16715] = { boe = false, boss = "Mother Smolderweb", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Wildheart Boots
	[16718] = { boe = false, boss = "Gizrul the Slavener", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Wildheart Spaulders
	[16720] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Wildheart Cowl
	[16706] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Wildheart Vest
	[16719] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Wildheart Kilt
	[16736] = { boe = true, trash = "Blackrock Spire and Stratholme" }, -- Belt of Valor
	[16735] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Bracers of Valor
	[16737] = { boe = true, boss = "Ramstein the Gorger", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Gauntlets of Valor
	[16734] = { boe = false, boss = "Kirtonos the Herald", place = "Scholomance", zone = "Scholomance" }, -- Boots of Valor
	[16733] = { boe = false, boss = "Warchief Rend Blackhand", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Spaulders of Valor
	[16731] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Helm of Valor
	[16730] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Breastplate of Valor
	[16732] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Legplates of Valor
	[16696] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Devout Belt
	[16697] = { boe = true, trash = "Stratholme", zone = "Stratholme" }, -- Devout Bracers
	[16692] = { boe = true, boss = "Archivist Galford", place = "Stratholme (live side)", zone = "Stratholme" }, -- Devout Gloves
	[16691] = { boe = false, boss = "Maleki the Pallid", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Devout Sandals
	[16695] = { boe = false, boss = "Solakar Flamewreath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Devout Mantle
	[16693] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Devout Crown
	[16690] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Devout Robe
	[16694] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Devout Skirt
	[16702] = { boe = true, trash = "Stratholme and Scholomance" }, -- Dreadmist Belt
	[16703] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Dreadmist Bracers
	[16705] = { boe = true, trash = "Scholomance", zone = "Scholomance" }, -- Dreadmist Wraps
	[16704] = { boe = false, boss = "Baroness Anastari", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Dreadmist Sandals
	[16701] = { boe = false, boss = "Jandice Barov", place = "Scholomance", zone = "Scholomance" }, -- Dreadmist Mantle
	[16698] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Dreadmist Mask
	[16700] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Dreadmist Robe
	[16699] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Dreadmist Leggings
	[16723] = { boe = true, trash = "Stratholme", zone = "Stratholme" }, -- Lightforge Belt
	[16722] = { boe = true, trash = "Scholomance", zone = "Scholomance" }, -- Lightforge Bracers
	[16724] = { boe = true, boss = "Timmy the Cruel", place = "Stratholme (live side)", zone = "Stratholme" }, -- Lightforge Gauntlets
	[16725] = { boe = false, boss = "Balnazzar", place = "Stratholme (live side)", zone = "Stratholme" }, -- Lightforge Boots
	[16729] = { boe = false, boss = "The Beast", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Lightforge Spaulders
	[16727] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Lightforge Helm
	[16726] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Lightforge Breastplate
	[16728] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Lightforge Legplates
	[16713] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Shadowcraft Belt
	[16710] = { boe = true, trash = "Scholomance", zone = "Scholomance" }, -- Shadowcraft Bracers
	[16712] = { boe = true, boss = "Shadow Hunter Vosh'gajin", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Shadowcraft Gloves
	[16711] = { boe = false, boss = "Rattlegore", place = "Scholomance", zone = "Scholomance" }, -- Shadowcraft Boots
	[16708] = { boe = false, boss = "Cannon Master Willey", place = "Stratholme (live side)", zone = "Stratholme" }, -- Shadowcraft Spaulders
	[16707] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Shadowcraft Cap
	[16721] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Shadowcraft Tunic
	[16709] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Shadowcraft Pants
	[16673] = { boe = true, trash = "Blackrock Spire", zone = "Blackrock Spire" }, -- Cord of Elements
	[16671] = { boe = true, trash = "Stratholme", zone = "Stratholme" }, -- Bindings of Elements
	[16672] = { boe = true, boss = "Pyroguard Emberseer", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Gauntlets of Elements
	[16670] = { boe = false, boss = "Highlord Omokk", place = "Lower Blackrock Spire", zone = "Lower Blackrock Spire" }, -- Boots of Elements
	[16669] = { boe = false, boss = "Gyth", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Pauldrons of Elements
	[16667] = { boe = false, boss = "Darkmaster Gandling", place = "Scholomance", zone = "Scholomance" }, -- Coif of Elements
	[16666] = { boe = false, boss = "General Drakkisath", place = "Upper Blackrock Spire", zone = "Upper Blackrock Spire" }, -- Vest of Elements
	[16668] = { boe = false, boss = "Baron Rivendare", place = "Stratholme (undead side)", zone = "Stratholme" }, -- Kilt of Elements
}

-- Everything else the quests ask for: [itemID] = { where it comes from, true if it can be traded }.
NS.MATERIALS = {
	[21928] = { "Drops from the frostsabers and bears of Winterspring.", false }, -- Winterspring Blood Sample
	[22381] = { "Drops from the spiders and scorpions of Silithus.", false }, -- Silithus Venom Sample
	[16006] = { "Made by engineers from 1 Arcanite Bar and 1 Ironweb Spider Silk.", true }, -- Delicate Arcanite Converter
	[16203] = { "Comes from disenchanting.", true }, -- Greater Eternal Essence
	[13423] = { "Made by alchemists from Stonescale Eel.", true }, -- Stonescale Oil
	[22338] = { "Gathered from ash piles all over the Burning Steppes, once you have the quest.", false }, -- Volcanic Ash
	[21937] = { "Kill Tortured Sentinels and Tortured Druids in Silithus within 20 yards of your Ectoplasmic Distiller.", false }, -- Scorched Ectoplasm
	[21936] = { "Kill Anguished and Suffering Highborne in Winterspring within 20 yards of your Ectoplasmic Distiller.", false }, -- Frozen Ectoplasm
	[21935] = { "Kill the ghosts of the Eastern Plaguelands (Unseen Servant, Hate Shrieker, Eyeless Watcher, Death Singer) within 20 yards of your Ectoplasmic Distiller.", false }, -- Stable Ectoplasm
	[21938] = { "Drops from Magma Lord Bokk in the Burning Steppes (35.7, 56.2).", false }, -- Magma Core
	[21939] = { "Sold by Vi'el in Darkwhisper Gorge, Winterspring (58, 78), for 40 gold.", false }, -- Fel Elemental Rod
	[11371] = { "Smelted by miners from Dark Iron Ore, 8 ore a bar.", true }, -- Dark Iron Bar
	[12810] = { "Made by enchanters from 1 Rugged Leather and 1 Lesser Eternal Essence.", true }, -- Enchanted Leather
	[14342] = { "Made by tailors from 2 Felcloth.", true }, -- Mooncloth
	[15407] = { "Made by leatherworkers from Rugged Hide and Refined Deeprock Salt.", true }, -- Cured Rugged Hide
	[21982] = { "Drops from the ogres of Dire Maul and Blackrock Spire.", false }, -- Ogre Warbeads
	[22224] = { "Drops from the Eldreth ghosts in Dire Maul West.", false }, -- Jeering Spectre's Essence
	[14344] = { "Comes from disenchanting.", true }, -- Large Brilliant Shard
	[20520] = { "A world drop.", true }, -- Dark Rune
	[22047] = { "Drops from Theldren's team in the Ring of the Law, Blackrock Depths.", false }, -- Top Piece of Lord Valthalak's Amulet
	[21987] = { "Drops from Lord Incendius in Blackrock Depths.", false }, -- Incendicite of Incendius
	[21988] = { "Drops from Pyroguard Emberseer in Upper Blackrock Spire.", false }, -- Ember of Emberseer
	[279415] = { "Drops from Executor Asharell, summoned at the Forgotten Brazier in a cave in the Burning Steppes.", false }, -- Ash of Asharell
	[22014] = { "Sold by the Argent Dawn quartermasters for 120 gold. Needs Honored.", false }, -- Hallowed Brazier
	[22094] = { "Drops from the Strashaz naga on Alcaz Island, Dustwallow Marsh.", false }, -- Bloodkelp
	[13512] = { "Made by alchemists from 30 Dreamfoil, 10 Mountain Silversage and 1 Black Lotus.", true }, -- Flask of Supreme Power
	[22138] = { "Drops from the orcs of Lower and Upper Blackrock Spire.", false }, -- Blackrock Bracer
}

-- Not tradeable, but sold by a vendor at any time, so they can be bought before the quest.
NS.AHEAD = {
	[21939] = true, -- Fel Elemental Rod
	[22014] = true, -- Hallowed Brazier
}
