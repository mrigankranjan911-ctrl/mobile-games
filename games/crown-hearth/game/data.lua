-- Crown & Hearth V2 content tables. All original.
local M = {}

M.STATS = { "str", "agi", "endu", "int", "cha", "cun" }
M.STAT_NAMES = { str = "Strength", agi = "Agility", endu = "Endurance", int = "Intellect", cha = "Charisma", cun = "Cunning" }
M.STAT_DESC = {
	str = "Melee damage, labour pay", agi = "Hunting, dodging, ranged", endu = "Health, stamina, resisting harm",
	int = "Magic, investigation, scholarship", cha = "Conversation, romance, haggling", cun = "Tricks, stealth, gambling",
}

M.RACES = {
	{ id = "human", name = "Human", bonus = { cha = 1 } },
	{ id = "elf", name = "Elf", bonus = { agi = 1, int = 1, str = -1 } },
	{ id = "dwarf", name = "Dwarf", bonus = { endu = 2, agi = -1 } },
	{ id = "orc", name = "Orc", bonus = { str = 2, cha = -1 } },
	{ id = "halfling", name = "Halfling", bonus = { cun = 1, agi = 1, str = -1 } },
	{ id = "fae", name = "Fae-blooded", bonus = { cha = 1, int = 1, endu = -1 } },
}
M.RACE_BY_ID = {}
for _, r in ipairs(M.RACES) do M.RACE_BY_ID[r.id] = r end

M.CLASSES = {
	{ id = "warrior", name = "Warrior", bonus = { str = 2, endu = 1 }, attack = "str", desc = "Hits hard, takes hits." },
	{ id = "mage", name = "Mage", bonus = { int = 2, cha = 1 }, attack = "int", desc = "Spells and silver words." },
	{ id = "ranger", name = "Ranger", bonus = { agi = 2, endu = 1 }, attack = "agi", desc = "Bow, blade and the wild." },
	{ id = "rogue", name = "Rogue", bonus = { cun = 2, agi = 1 }, attack = "cun", desc = "Tricks, luck and charm." },
}
M.CLASS_BY_ID = {}
for _, c in ipairs(M.CLASSES) do M.CLASS_BY_ID[c.id] = c end

-- Time: five slots per week
M.SLOTS = { "Morning", "Midday", "Afternoon", "Evening", "Night" }
M.SEASONS = { "Spring", "Summer", "Autumn", "Winter" }

-- Locations (x, y = tap target on the 720x1280 map)
M.LOCATIONS = {
	{ id = "home", name = "Your cottage", x = 175, y = 1035, bg = "loc_home",
	  verb = "Rest", desc = "Rest, change your gear, spend time with your household." },
	{ id = "market", name = "Market square", x = 350, y = 545, bg = "loc_market",
	  verb = "Trade", desc = "Haggle goods for coin. Buy gifts and gear." },
	{ id = "tavern", name = "The Gilded Goose", x = 205, y = 705, bg = "loc_tavern",
	  verb = "Dice", desc = "Gossip, dice and company. Livelier at night." },
	{ id = "guild", name = "Adventurers' Guild", x = 525, y = 590, bg = "loc_guild",
	  verb = "Quests", desc = "Take on quests for coin, renown and experience. Spar to train." },
	{ id = "chapel", name = "Chapel of the Dawn", x = 510, y = 420, bg = "loc_chapel",
	  verb = "Pray", desc = "Pray to recover. Give alms. Weddings are held here." },
	{ id = "castle", name = "Thornmere Castle", x = 370, y = 215, bg = "loc_castle",
	  verb = "Petition", desc = "The Baroness's court. Commoners are turned away at the gate." },
	{ id = "forest", name = "Hollow Wood", x = 600, y = 880, bg = "loc_forest",
	  verb = "Hunt", desc = "Hunt game, gather herbs, risk an encounter." },
}
M.LOC_BY_ID = {}
for i, l in ipairs(M.LOCATIONS) do M.LOC_BY_ID[l.id] = l; l.index = i end

-- Act 2 is switched on: the Eastmarch art (pack v4) is in the game
M.ACT2_READY = true

-- Act 2: the Eastmarch. Same ids as the Vale so activities and schedules carry over.
-- Map positions are on the Eastmarch painting as drawn on the 720x1280 screen (see game/eastmap.lua).
-- bg: the location painting, "_ruin" until the site is complete, then "_done".
M.LOCATIONS_EAST = {
	{ id = "home", name = "Greywatch Keep", x = 169, y = 677, bg = "loc_keep", site = "keep",
	  verb = "Council", desc = "Your seat. Hold council, rest and see your household." },
	{ id = "market", name = "Trade hub", x = 359, y = 530, bg = "loc_hub", site = "hub",
	  verb = "Trade", desc = "Where the cross-border road meets the town." },
	{ id = "tavern", name = "Caravanserai", x = 485, y = 393, bg = "loc_inn", site = "inn",
	  verb = "Dice", desc = "Merchants, envoys and travellers from both sides of the river." },
	{ id = "guild", name = "Barracks", x = 541, y = 878, bg = "loc_barracks", site = "barracks",
	  verb = "Drill", desc = "Your soldiers, your captain, and work for a strong arm." },
	{ id = "chapel", name = "Temple", x = 144, y = 895, bg = "loc_temple", site = "temple",
	  verb = "Pray", desc = "Pray, give alms, and marry." },
	{ id = "forest", name = "Border bridge", x = 380, y = 270, bg = "loc_bridge", site = "bridge",
	  verb = "Patrol", desc = "The river crossing into Aelthir. Hunt and patrol the border." },
	{ id = "road", name = "Road to Thornmere", x = 141, y = 376, bg = "loc_castle",
	  verb = "Ride", desc = "A day's ride to the capital and the royal court." },
}
M.EAST_BY_ID = {}
for i, l in ipairs(M.LOCATIONS_EAST) do M.EAST_BY_ID[l.id] = l; l.index = i end

-- Act 3: Highcrown, the royal capital. 1.4: Greater Highcrown (art pack v11), a map you drag about
-- (1440x2240 map units); the places sit on their building sites (game/hcsites.lua). The tiltyard is gone
-- (tourneys are held in the arena); the guild is the guildhall again; the playhouse, the bathhouse and the
-- Queen's Court open when they are built.
M.LOCATIONS_CAPITAL = {
	{ id = "castle", name = "The royal palace", x = 680, y = 392, bg = "throne_room",
	  verb = "Court", desc = "The throne, the council of the realm and the King's ear." },
	{ id = "queens", name = "The Queen's Court", x = 880, y = 540, bg = "loc_hc_gardens",
	  verb = "Visit", desc = "The palace of the royal household: your wives and concubines gather here each evening." },
	{ id = "chapel", name = "The cathedral", x = 288, y = 582, bg = "loc_hc_cathedral",
	  verb = "Pray", desc = "The great cathedral of the Dawn. Royal weddings are held here." },
	{ id = "gardens", name = "The royal gardens", x = 1225, y = 890, bg = "loc_hc_gardens",
	  verb = "Walk", desc = "Roses, fountains and quiet arbours. Where the court flirts." },
	{ id = "tavern", name = "The Crown & Anchor", x = 568, y = 838, bg = "loc_hc_inn",
	  verb = "Dice", desc = "Sailors, envoys, spies and gamblers. Everyone passes through." },
	{ id = "guild", name = "The guildhall", x = 810, y = 838, bg = "loc_guild",
	  verb = "Contracts", desc = "The guilds' hall: contracts, sparring, and the realm's sellswords looking for work." },
	{ id = "market", name = "Grand market", x = 680, y = 972, bg = "loc_hc_market",
	  verb = "Trade", desc = "The richest market in the realm. Goods from every duchy and beyond." },
	{ id = "home", name = "Your townhouse", x = 380, y = 1040, bg = "loc_hc_townhouse",
	  verb = "Rest", desc = "Your house in the capital. Rest, see your household, receive callers." },
	{ id = "theatre", name = "The playhouse", x = 1150, y = 1100, bg = "loc_hc_theatre",
	  verb = "Watch", desc = "Comedies, tragedies and boxes where nobody watches the stage." },
	{ id = "baths", name = "The bathhouse", x = 1295, y = 1172, bg = "loc_hc_baths",
	  verb = "Bathe", desc = "Hot pools under painted domes. Gossip, rest and discreet meetings." },
	{ id = "arena", name = "The arena", x = 565, y = 1355, bg = "loc_hc_arena",
	  verb = "Games", desc = "Beasts, gladiators, war games and tourneys before a roaring crowd, a different show every season." },
	{ id = "forest", name = "The caravan yards", x = 430, y = 1855, bg = "loc_hc_caravans",
	  verb = "Caravans", desc = "Wagons from every duchy and beyond: silk, salt, iron and news. The road out of the city." },
}
M.CAPITAL_BY_ID = {}
for i, l in ipairs(M.LOCATIONS_CAPITAL) do M.CAPITAL_BY_ID[l.id] = l; l.index = i end

-- groups shown on the Court screen
M.COURT_GROUPS = {
	{ id = "royal", name = "House Aurenthal, the royal family" },
	{ id = "aelthir", name = "Aelthir, the elven royals" },
	{ id = "valcourt", name = "House Valcourt of the Eastmarch" },
	{ id = "sarn", name = "House Sarn of the Saltcoast" },
	{ id = "court", name = "The court" },
	{ id = "nobility", name = "Nobles of Thornmere" },
}

-- Social ladder
M.RANKS = { "Commoner", "Adventurer", "Retainer", "Landholder", "Noble", "Royal" }

-- Conversation tones. Each temperament loves one, likes one, hates one.
M.TONES = { "kind", "witty", "bold", "flattering", "sincere" }
M.TONE_NAMES = { kind = "Kind", witty = "Witty", bold = "Bold", flattering = "Flattering", sincere = "Sincere" }
M.TEMPERAMENTS = {
	warm =        { love = "kind",       like = "sincere",    hate = "bold" },
	proud =       { love = "flattering", like = "bold",       hate = "witty" },
	shy =         { love = "sincere",    like = "kind",       hate = "bold" },
	fiery =       { love = "bold",       like = "witty",      hate = "flattering" },
	calculating = { love = "witty",      like = "sincere",    hate = "flattering" },
	cheerful =    { love = "witty",      like = "kind",       hate = "sincere" },
	stern =       { love = "sincere",    like = "bold",       hate = "witty" },
	curious =     { love = "witty",      like = "sincere",    hate = "flattering" },
}
M.TEMPERAMENT_LIST = { "warm", "proud", "shy", "fiery", "calculating", "cheerful", "stern", "curious" }
M.VALUES = { "wealth", "honour", "faith", "freedom", "family", "power", "learning", "courage" }
M.DESIRES = { strength = "str", wit = "int", charm = "cha", grace = "agi", wealth = "coin", renown = "renown", cunning = "cun", steadiness = "endu" }
M.DESIRE_LIST = { "strength", "wit", "charm", "grace", "wealth", "renown", "cunning", "steadiness" }

-- Gift categories
M.GIFTS = {
	{ id = "flowers", name = "Wildflowers", cost = 3 },
	{ id = "sweets", name = "Honey cakes", cost = 4 },
	{ id = "wine", name = "Bottle of wine", cost = 8 },
	{ id = "book", name = "Book of tales", cost = 12 },
	{ id = "jewel", name = "Silver brooch", cost = 25 },
	{ id = "blade", name = "Fine dagger", cost = 20 },
	{ id = "herbs", name = "Rare herbs", cost = 6 },
	{ id = "silk", name = "Bolt of silk", cost = 18 },
}
M.GIFT_BY_ID = {}
for _, g in ipairs(M.GIFTS) do M.GIFT_BY_ID[g.id] = g end

-- Equipment: slot, name, cost, bonuses, min rank to buy
M.ITEMS = {
	{ id = "club", slot = "main", name = "Cudgel", cost = 0, atk = 1 },
	{ id = "sword", slot = "main", name = "Steel sword", cost = 45, atk = 3 },
	{ id = "staff", slot = "main", name = "Oak staff", cost = 40, atk = 3, int = 1 },
	{ id = "bow", slot = "main", name = "Yew bow", cost = 45, atk = 3, agi = 1 },
	{ id = "warhammer", slot = "main", name = "Dwarven warhammer", cost = 140, atk = 6, rank = 2 },
	{ id = "runeblade", slot = "main", name = "Runeblade", cost = 260, atk = 8, int = 1, rank = 3 },
	{ id = "dagger", slot = "off", name = "Parrying dagger", cost = 30, def = 1, cun = 1 },
	{ id = "shield", slot = "off", name = "Kite shield", cost = 55, def = 3 },
	{ id = "cap", slot = "head", name = "Leather cap", cost = 18, def = 1 },
	{ id = "helm", slot = "head", name = "Steel helm", cost = 70, def = 2, rank = 2 },
	{ id = "circlet", slot = "head", name = "Silver circlet", cost = 120, cha = 2, rank = 3 },
	{ id = "tunic", slot = "body", name = "Padded tunic", cost = 0, def = 1 },
	{ id = "leather", slot = "body", name = "Leather armour", cost = 50, def = 2 },
	{ id = "mail", slot = "body", name = "Chain mail", cost = 120, def = 4, agi = -1, rank = 2 },
	{ id = "finery", slot = "body", name = "Noble finery", cost = 150, cha = 3, rank = 3 },
	{ id = "ring_luck", slot = "ring", name = "Ring of luck", cost = 90, cun = 2 },
	{ id = "ring_might", slot = "ring", name = "Ring of might", cost = 90, str = 2 },
	{ id = "amulet_ward", slot = "amulet", name = "Warding amulet", cost = 100, def = 2, endu = 1 },
	{ id = "amulet_heart", slot = "amulet", name = "Heartstone amulet", cost = 110, cha = 2 },
	-- 1.0: the wider realm's goods (painted with Scenario). shops = which markets sell them
	{ id = "longsword", slot = "main", name = "Longsword", cost = 80, atk = 4, shops = "vale east capital greymere stonewatch" },
	{ id = "sabre", slot = "main", name = "Desert sabre", cost = 110, atk = 4, agi = 1, shops = "southreach amber goldhaven capital" },
	{ id = "rapier", slot = "main", name = "Rapier", cost = 130, atk = 4, cun = 1, cha = 1, shops = "goldhaven saltcoast capital" },
	{ id = "greatsword", slot = "main", name = "Greatsword", cost = 210, atk = 7, agi = -1, rank = 2, shops = "stonewatch capital" },
	{ id = "battleaxe", slot = "main", name = "Battle axe", cost = 170, atk = 6, str = 1, rank = 2, shops = "east stonewatch varrow" },
	{ id = "mace", slot = "main", name = "Flanged mace", cost = 90, atk = 5, shops = "vale greymere stonewatch" },
	{ id = "flail", slot = "main", name = "Morning star", cost = 150, atk = 6, cun = 1, rank = 2, shops = "greymere varrow" },
	{ id = "spear", slot = "main", name = "Boar spear", cost = 60, atk = 4, agi = 1, shops = "vale greenvale east" },
	{ id = "halberd", slot = "main", name = "Halberd", cost = 160, atk = 6, def = 1, rank = 2, shops = "east greymere capital" },
	{ id = "longbow", slot = "main", name = "Longbow", cost = 120, atk = 5, agi = 2, shops = "east greenvale silverwood aelthir" },
	{ id = "crossbow", slot = "main", name = "Heavy crossbow", cost = 150, atk = 6, cun = 1, rank = 2, shops = "east saltcoast capital" },
	{ id = "knives", slot = "off", name = "Throwing knives", cost = 70, def = 1, agi = 1, cun = 1, shops = "southreach amber saltcoast" },
	{ id = "glaive", slot = "main", name = "Elven glaive", cost = 320, atk = 8, agi = 2, rank = 3, shops = "silverwood aelthir" },
	{ id = "royal_sword", slot = "main", name = "Sword of state", cost = 600, atk = 9, cha = 3, rank = 5, shops = "capital" },
	{ id = "rune_hammer", slot = "main", name = "Rune hammer", cost = 420, atk = 10, str = 1, rank = 3, shops = "stonewatch varrow" },
	{ id = "sceptre", slot = "main", name = "Golden sceptre", cost = 900, atk = 3, cha = 5, int = 2, rank = 6, shops = "capital" },
	{ id = "ring_gold", slot = "ring", name = "Gold band", cost = 60, cha = 1, shops = "vale greenvale capital" },
	{ id = "ring_sapphire", slot = "ring", name = "Sapphire ring", cost = 180, int = 2, cha = 1, shops = "goldhaven capital" },
	{ id = "ring_ruby", slot = "ring", name = "Ruby ring", cost = 200, str = 2, cha = 1, shops = "goldhaven capital" },
	{ id = "ring_signet", slot = "ring", name = "Iron signet", cost = 150, cun = 1, cha = 1, def = 1, rank = 3, shops = "east capital greymere" },
	{ id = "ring_serpent", slot = "ring", name = "Serpent ring", cost = 220, cun = 3, shops = "amber saltcoast" },
	{ id = "ring_moon", slot = "ring", name = "Moonstone ring", cost = 260, int = 2, agi = 1, endu = 1, shops = "silverwood aelthir" },
	{ id = "am_sun", slot = "amulet", name = "Sun-disc amulet", cost = 140, endu = 1, cha = 1, def = 1, shops = "southreach amber greenvale" },
	{ id = "am_locket", slot = "amulet", name = "Silver locket", cost = 90, cha = 2, shops = "vale greymere" },
	{ id = "am_talisman", slot = "amulet", name = "Bone talisman", cost = 110, str = 1, cun = 1, endu = 1, shops = "east" },
	{ id = "am_amethyst", slot = "amulet", name = "Amethyst pendant", cost = 240, int = 3, shops = "capital silverwood aelthir" },
	{ id = "am_jade", slot = "amulet", name = "Jade dragon", cost = 260, endu = 2, cun = 1, def = 1, shops = "amber southreach" },
	{ id = "am_pearls", slot = "amulet", name = "Pearl necklace", cost = 300, cha = 4, shops = "goldhaven saltcoast capital" },
	{ id = "brooch_ruby", slot = "amulet", name = "Ruby brooch", cost = 340, cha = 3, str = 1, rank = 3, shops = "goldhaven capital" },
	{ id = "torc", slot = "amulet", name = "Gold torc", cost = 280, str = 2, endu = 2, shops = "stonewatch varrow" },
	{ id = "am_crystal", slot = "amulet", name = "Elf-crystal", cost = 380, int = 3, def = 2, rank = 3, shops = "silverwood aelthir" },
	{ id = "medal_stag", slot = "amulet", name = "Stag medallion", cost = 420, cha = 3, def = 2, rank = 4, shops = "capital greymere" },
	{ id = "hat_feather", slot = "head", name = "Feathered hat", cost = 70, cha = 2, shops = "vale goldhaven greenvale capital" },
	{ id = "helm_great", slot = "head", name = "Great helm", cost = 150, def = 3, agi = -1, rank = 2, shops = "east stonewatch" },
	{ id = "helm_winged", slot = "head", name = "Winged helm", cost = 260, def = 3, cha = 1, rank = 3, shops = "stonewatch" },
	{ id = "crown_royal", slot = "head", name = "The crown of Aurenthal", cost = 3000, cha = 6, def = 1, rank = 6, shops = "capital" },
	{ id = "cowl", slot = "head", name = "Ranger's cowl", cost = 60, agi = 1, cun = 1, shops = "vale greenvale silverwood" },
	{ id = "wizard_hat", slot = "head", name = "Scholar's hat", cost = 120, int = 2, shops = "capital silverwood" },
	{ id = "diadem", slot = "head", name = "Jewelled diadem", cost = 480, cha = 4, int = 1, rank = 4, shops = "capital silverwood" },
	{ id = "noble_cap", slot = "head", name = "Ermine cap", cost = 180, cha = 2, endu = 1, rank = 3, shops = "greymere varrow capital" },
	{ id = "plate", slot = "body", name = "Plate armour", cost = 380, def = 7, agi = -2, rank = 3, shops = "stonewatch greymere varrow capital" },
	{ id = "brigandine", slot = "body", name = "Brigandine", cost = 160, def = 4, shops = "vale east" },
	{ id = "doublet_royal", slot = "body", name = "Royal doublet", cost = 420, cha = 4, def = 1, rank = 5, shops = "capital" },
	{ id = "mantle", slot = "body", name = "Ermine mantle", cost = 1200, cha = 6, endu = 1, rank = 6, shops = "capital" },
	{ id = "scale", slot = "body", name = "Scale hauberk", cost = 220, def = 5, agi = -1, rank = 2, shops = "east stonewatch" },
	{ id = "rogue_coat", slot = "body", name = "Shadow coat", cost = 200, def = 2, cun = 2, agi = 1, shops = "southreach saltcoast" },
	{ id = "silk_robe", slot = "body", name = "Silk robe", cost = 240, int = 2, cha = 2, shops = "southreach amber goldhaven" },
	{ id = "elf_armour", slot = "body", name = "Elven leaf-mail", cost = 520, def = 5, agi = 2, rank = 3, shops = "silverwood aelthir" },
	-- quest rewards (not sold)
	{ id = "ashfall_blade", slot = "main", name = "Blade of Ashfall", cost = 0, atk = 10, str = 1, unique = true,
	  lore = "Taken from the Duke's champion. Men fall silent when they see it." },
	{ id = "wight_charm", slot = "amulet", name = "Bog-wight charm", cost = 0, int = 2, def = 1, unique = true },
	{ id = "goblin_crown", slot = "head", name = "Bone crown", cost = 0, cun = 2, def = 1, unique = true },
	{ id = "witch_ring", slot = "ring", name = "Witch's ring", cost = 0, int = 3, unique = true },
}
M.ITEM_BY_ID = {}
for _, it in ipairs(M.ITEMS) do M.ITEM_BY_ID[it.id] = it end
M.SLOT_NAMES = { main = "Main hand", off = "Off hand", head = "Head", body = "Body", ring = "Ring", amulet = "Amulet" }
M.SLOT_ORDER = { "main", "off", "head", "body", "ring", "amulet" }

-- Perks offered on level-up (pick 1 of 3)
M.PERKS = {
	{ id = "silver_tongue", name = "Silver Tongue", desc = "+30% affection from conversation." },
	{ id = "haggler", name = "Haggler", desc = "+25% coin from trading. Shop prices -10%." },
	{ id = "brawler", name = "Brawler", desc = "+3 damage on every strike." },
	{ id = "eagle_eye", name = "Eagle Eye", desc = "Critical-hit timing window is twice as wide." },
	{ id = "heartbreaker", name = "Heartbreaker", desc = "+20% chance to succeed at flirting and dates." },
	{ id = "lucky", name = "Lady Luck", desc = "One free re-roll at dice. Better loot." },
	{ id = "early_riser", name = "Early Riser", desc = "Gain a 6th time slot every week (dawn)." },
	{ id = "second_wind", name = "Second Wind", desc = "Resting and praying restore twice as much." },
	{ id = "devoted", name = "Devoted", desc = "Partners never lose affection from neglect." },
	{ id = "discreet", name = "Discreet", desc = "Affairs and other lovers are far less likely to be discovered." },
	{ id = "scholar", name = "Scholar", desc = "+50% experience from all sources." },
	{ id = "hunter", name = "Huntsman", desc = "Game in Hollow Wood moves slower and pays more." },
	{ id = "patron", name = "Courtier", desc = "+50% respect gained from everyone." },
	{ id = "thick_skin", name = "Thick Skin", desc = "Take 20% less damage." },
	{ id = "hearth", name = "Hearth and Home", desc = "Much higher chance of conceiving a child." },
	{ id = "renowned", name = "Born for Song", desc = "+30% renown from all sources." },
}
M.PERK_BY_ID = {}
for _, p in ipairs(M.PERKS) do M.PERK_BY_ID[p.id] = p end

-- Enemies. 1.3: every foe has a fixed level (the level of fighter it is an even match for). A wolf stays
-- a wolf: as you grow, the guild board offers you bigger beasts rather than tougher wolves.
M.ENEMIES = {
	wolf = { name = "Grey wolf", tier = 1, level = 1, art = "e01" },
	bandit = { name = "Road bandit", tier = 1, level = 1, art = "e02" },
	bruiser = { name = "Smuggler's bruiser", tier = 1, level = 2, art = "e04" },
	cultist = { name = "Ashen cultist", tier = 2, level = 2, art = "e12" },
	boar = { name = "Great boar", tier = 2, level = 3, art = "e05" },
	wight = { name = "Bog wight", tier = 2, level = 3, art = "e03" },
	mercenary = { name = "Hired blade", tier = 2, level = 4, art = "e06" },
	robber_knight = { name = "Robber knight", tier = 2, level = 4, art = "e13" },
	goblin = { name = "Goblin chieftain", tier = 3, level = 5, art = "e07" },
	spider = { name = "Cave spider", tier = 3, level = 5, art = "e14" },
	witch = { name = "Mirefen witch", tier = 3, level = 6, art = "e09" },
	ghoul = { name = "Plague ghoul", tier = 3, level = 6, art = "e15" },
	deserter = { name = "Deserter captain", tier = 3, level = 7, art = "e08" },
	bear = { name = "Cave bear", tier = 4, level = 7, art = "e16" },
	orc = { name = "Orc reaver", tier = 4, level = 8, art = "e17" },
	troll = { name = "Bridge troll", tier = 4, level = 9, art = "e10" },
	harpy = { name = "Harpy", tier = 5, level = 9, art = "e18" },
	ogre = { name = "Ogre", tier = 5, level = 10, art = "e19" },
	wraith = { name = "Abbey wraith", tier = 6, level = 11, art = "e20" },
	champion = { name = "Ashfall champion", tier = 5, level = 12, art = "e11" },
	assassin = { name = "Masked assassin", tier = 6, level = 12, art = "e21" },
	manticore = { name = "Manticore", tier = 7, level = 13, art = "e22" },
	grave_knight = { name = "Grave knight", tier = 7, level = 14, art = "e23" },
	basilisk = { name = "Basilisk", tier = 8, level = 15, art = "e24" },
	wyvern = { name = "Wyvern", tier = 8, level = 16, art = "e25" },
	giant = { name = "Hill giant", tier = 9, level = 17, art = "e26" },
	minotaur = { name = "Minotaur", tier = 9, level = 18, art = "e27" },
	lich = { name = "The crowned lich", tier = 10, level = 20, art = "e28" },
	golem = { name = "Rune golem", tier = 10, level = 21, art = "e29" },
	frost_giant = { name = "Frost giant", tier = 11, level = 22, art = "e30" },
	dragon = { name = "Young red dragon", tier = 12, level = 24, art = "e31" },
	demon = { name = "Ash demon", tier = 13, level = 26, art = "e32" },
	dummy = { name = "Sparring partner", tier = 1, level = 1, art = nil },
}

-- guild contracts: one per foe (the Ashfall champion is the story's, not the board's)
M.QUESTS = {
	{ id = "q_wolves", name = "Wolves at the mill", foe = "wolf", min_rank = 1, loot = nil },
	{ id = "q_bandits", name = "Bandits on the East Road", foe = "bandit", min_rank = 1 },
	{ id = "q_ledger", name = "A smuggler's ledger", foe = "bruiser", min_rank = 1 },
	{ id = "q_rites", name = "Ashen rites in the ruins", foe = "cultist", min_rank = 1 },
	{ id = "q_shrine", name = "The drowned shrine", foe = "wight", min_rank = 1, loot = "wight_charm" },
	{ id = "q_boar", name = "The boar of Hollow Wood", foe = "boar", min_rank = 1 },
	{ id = "q_escort", name = "Escort the salt wagon", foe = "mercenary", min_rank = 2 },
	{ id = "q_toll", name = "A robber knight on the toll road", foe = "robber_knight", min_rank = 1 },
	{ id = "q_goblins", name = "The goblin warren", foe = "goblin", min_rank = 2, loot = "goblin_crown" },
	{ id = "q_mine", name = "The spider in the old mine", foe = "spider", min_rank = 1 },
	{ id = "q_witch", name = "The witch of Mirefen", foe = "witch", min_rank = 2, loot = "witch_ring" },
	{ id = "q_pit", name = "The ghoul of the plague pit", foe = "ghoul", min_rank = 1 },
	{ id = "q_deserters", name = "Deserters on the Coldbrook road", foe = "deserter", min_rank = 1 },
	{ id = "q_bear", name = "A cave bear in the high pass", foe = "bear", min_rank = 1 },
	{ id = "q_orcs", name = "Orc reavers on the border farms", foe = "orc", min_rank = 1 },
	{ id = "q_troll", name = "The troll under Kingsbridge", foe = "troll", min_rank = 3 },
	{ id = "q_harpy", name = "The harpy of Gull Crag", foe = "harpy", min_rank = 1 },
	{ id = "q_ogre", name = "The ogre of Marrow Ford", foe = "ogre", min_rank = 1 },
	{ id = "q_abbey", name = "The wraith of the drowned abbey", foe = "wraith", min_rank = 1 },
	{ id = "q_knife", name = "A knife in the dark", foe = "assassin", min_rank = 1 },
	{ id = "q_manticore", name = "The manticore of the dry hills", foe = "manticore", min_rank = 1 },
	{ id = "q_barrow", name = "The barrow knight rises", foe = "grave_knight", min_rank = 1 },
	{ id = "q_statues", name = "The cave of stone men", foe = "basilisk", min_rank = 1 },
	{ id = "q_wyvern", name = "A wyvern over the vineyards", foe = "wyvern", min_rank = 1 },
	{ id = "q_giant", name = "The hill giant's toll", foe = "giant", min_rank = 1 },
	{ id = "q_maze", name = "The beast in the labyrinth", foe = "minotaur", min_rank = 1 },
	{ id = "q_lich", name = "The lich of the black tower", foe = "lich", min_rank = 1 },
	{ id = "q_golem", name = "The rune golem of Deepdelve", foe = "golem", min_rank = 1 },
	{ id = "q_frost", name = "The frost giant of the high pass", foe = "frost_giant", min_rank = 1 },
	{ id = "q_dragon", name = "The dragon of Ember Peak", foe = "dragon", min_rank = 1 },
	{ id = "q_demon", name = "The ash demon of the burning vale", foe = "demon", min_rank = 1 },
}

-- Authored cast. p = portrait id. Story roles are fixed; personalities are rolled per playthrough.
-- pending = portrait not exported yet (character skipped until art arrives).
M.CAST = {
	{ p = "p01", first = "Isolde", house = "Thornmere", race = "human", sex = "f", rank = 5, prof = "Baroness of Thornmere", role = "ruler", age = 36 },
	{ p = "p02", first = "Aldric", house = "Vance", race = "human", sex = "m", rank = 4, prof = "Heir of House Vance", role = "suspect", age = 26 },
	{ p = "p03", first = "Saelis", house = "Larkspur", race = "elf", sex = "f", rank = 4, prof = "Widow of Larkspur Hall", age = 212, city = "silverwood" },
	{ p = "p04", first = "Thrain", house = "Ironwood", race = "dwarf", sex = "m", rank = 4, prof = "Lord of Ironwood Holding", age = 98 },
	{ p = "p05", first = "Agnes", house = "Dunmore", race = "human", sex = "f", rank = 4, prof = "Abbess", age = 52, retired = true },
	{ p = "p06", first = "Gavin", house = "Redfern", race = "human", sex = "m", rank = 3, prof = "Knight of the Vale", age = 41 },
	{ p = "p07", first = "Grisha", house = "Ironjaw", race = "orc", sex = "f", rank = 3, prof = "Captain of the Watch", role = "captain", age = 34 },
	{ p = "p08", first = "Caelan", house = "Nightvale", race = "elf", sex = "m", rank = 3, prof = "Court mage", role = "suspect", age = 160 },
	{ p = "p09", first = "Maren", house = "Crane", race = "human", sex = "f", rank = 3, prof = "Castle steward", role = "suspect", age = 45 },
	{ p = "p10", first = "Perrin", house = "Fairholt", race = "halfling", sex = "m", rank = 3, prof = "Guild master", role = "guildmaster", age = 54 },
	{ p = "p11", first = "Nimue", house = "Vesper", race = "fae", sex = "f", rank = 3, prof = "Priestess", role = "priestess", age = 31 },
	{ p = "p12", first = "Helga", house = "Stonebrand", race = "dwarf", sex = "f", rank = 3, prof = "Knight", age = 88, city = "stonewatch" },
	{ p = "p13", first = "Dagna", house = "Anvilheart", race = "dwarf", sex = "f", rank = 2, prof = "Blacksmith", age = 61, city = "stonewatch" },
	{ p = "p14", first = "Osric", house = "Pell", race = "human", sex = "m", rank = 2, prof = "Merchant", age = 42 },
	{ p = "p15", first = "Elowen", house = "Greenbough", race = "elf", sex = "f", rank = 2, prof = "Healer", age = 140, city = "silverwood" },
	{ p = "p16", first = "Kurg", house = "Bloodfist", race = "orc", sex = "m", rank = 2, prof = "Sellsword", age = 30 },
	{ p = "p17", first = "Lark", house = "Quill", race = "fae", sex = "m", rank = 2, prof = "Bard", age = 29 },
	{ p = "p18", first = "Rosalind", house = "Goose", race = "human", sex = "f", rank = 2, prof = "Innkeeper of the Gilded Goose", role = "innkeeper", age = 40 },
	{ p = "p19", first = "Poppy", house = "Brightkettle", race = "halfling", sex = "f", rank = 2, prof = "Alchemist", age = 33, city = "goldhaven" },
	{ p = "p20", first = "Rowan", house = "Ashford", race = "human", sex = "m", rank = 2, prof = "Huntsman", age = 31 },
	{ p = "p21", first = "Tamsin", house = "Harrow", race = "human", sex = "f", rank = 2, prof = "Sellsword", age = 28, city = "stonewatch" },
	{ p = "p22", first = "Milo", house = "Underhill", race = "halfling", sex = "m", rank = 2, prof = "Merchant", age = 36, retired = true },
	{ p = "p23", first = "Bram", house = "Oakheart", race = "human", sex = "m", rank = 2, prof = "Healer", age = 57, retired = true },
	{ p = "p24", first = "Wren", house = "Fairweather", race = "human", sex = "f", rank = 2, prof = "Bard", age = 24 },
	{ p = "p25", first = "Thrak", house = "Emberhand", race = "orc", sex = "m", rank = 2, prof = "Blacksmith", age = 46 },
	{ p = "p26", first = "Ithil", house = "Moonglass", race = "elf", sex = "m", rank = 2, prof = "Alchemist", age = 190 },
	{ p = "p27", first = "Faerith", house = "Copperleaf", race = "elf", sex = "f", rank = 2, prof = "Huntress", age = 95, east = true },
	{ p = "p28", first = "Borin", house = "Barrelbelly", race = "dwarf", sex = "m", rank = 2, prof = "Innkeeper", age = 110 },
	{ p = "p29", first = "Sorrel", house = "Glimmer", race = "fae", sex = "f", rank = 2, prof = "Merchant", age = 34, city = "goldhaven" },
	{ p = "p30", first = "Vorn", house = "Hammerfell", race = "dwarf", sex = "m", rank = 2, prof = "Sellsword", age = 77 },
	{ p = "p31", first = "Tobin", house = "Miller", race = "human", sex = "m", rank = 1, prof = "Farmhand", age = 22 },
	{ p = "p32", first = "Greta", house = "Hale", race = "human", sex = "f", rank = 1, prof = "Barmaid", age = 25 },
	{ p = "p33", first = "Marigold", house = "Puddlefoot", race = "halfling", sex = "f", rank = 1, prof = "Washerwoman", age = 41, retired = true },
	{ p = "p34", first = "Hal", house = "Crook", race = "human", sex = "m", rank = 1, prof = "Shepherd", age = 63, retired = true },
	{ p = "p35", first = "Morn", house = "Flourbeard", race = "dwarf", sex = "m", rank = 1, prof = "Miller", age = 85, retired = true },
	{ p = "p36", first = "Rasha", house = "Netter", race = "orc", sex = "f", rank = 1, prof = "Fisher", age = 35, retired = true },
	{ p = "p37", first = "Cass", house = "Stabler", race = "human", sex = "f", rank = 1, prof = "Stablehand", age = 21 },
	{ p = "p38", first = "Ilyra", house = "Loomwright", race = "elf", sex = "f", rank = 1, prof = "Weaver", age = 120, city = "silverwood" },
	{ p = "p39", first = "Zug", house = "Furrow", race = "orc", sex = "m", rank = 1, prof = "Farmhand", age = 23 },
	{ p = "p40", first = "Wilco", house = "Tapwell", race = "halfling", sex = "m", rank = 1, prof = "Barman", age = 48, retired = true },
	{ p = "p41", first = "Bryony", house = "Thistle", race = "fae", sex = "f", rank = 1, prof = "Shepherd", age = 27, city = "greenvale" },
	{ p = "p42", first = "Adela", house = "Grainger", race = "human", sex = "f", rank = 1, prof = "Miller", age = 37 },
	{ p = "p43", first = "Piers", house = "Marrow", race = "human", sex = "m", rank = 1, prof = "Fisher", age = 46, retired = true },
	{ p = "p44", first = "Pip", house = "Burrows", race = "halfling", sex = "m", rank = 1, prof = "Stablehand", age = 25, retired = true },
	{ p = "p45", first = "Mei", house = "Silkwater", race = "human", sex = "f", rank = 1, prof = "Weaver", age = 50, retired = true },
	{ p = "p46", first = "Ugra", house = "Tubwell", race = "orc", sex = "f", rank = 1, prof = "Washerwoman", age = 51, retired = true },
	{ p = "p47", first = "Priya", house = "Fieldstone", race = "human", sex = "f", rank = 1, prof = "Farmhand", age = 30, city = "greenvale" },
	{ p = "p48", first = "Runa", house = "Fleece", race = "dwarf", sex = "f", rank = 1, prof = "Shepherd", age = 70, retired = true },
	{ p = "p49", first = "Faelar", house = "Tidewater", race = "elf", sex = "m", rank = 1, prof = "Fisher", age = 130 },
	{ p = "p50", first = "Quill", house = "Duskmantle", race = "fae", sex = "m", rank = 2, prof = "Barman", age = 32 },
	{ p = "p51", first = "Arjun", house = "Inkwell", race = "human", sex = "m", rank = 2, prof = "Scholar", age = 30 },
	{ p = "p52", first = "Elsa", house = "Blackmere", race = "human", sex = "f", rank = 3, prof = "Lady-in-waiting to the Queen", group = "court", age = 30, court = true },
	-- keeps your cottage; always at home
	{ p = "p53", first = "Maelis", house = "Emberleaf", race = "elf", sex = "f", rank = 1, prof = "Housekeeper", role = "housekeeper", age = 75 },
	-- Act 2 and the royal court (pending = waiting for portraits from art pack v1 batch B / v2 batch G)
	{ p = "p54", first = "Aldemar", house = "Aurenthal", race = "human", sex = "m", rank = 6, prof = "King of Aurenthal", role = "king", royal = true, group = "royal", age = 54, court = true },
	{ p = "p55", first = "Aveline", house = "Aurenthal", race = "human", sex = "f", rank = 6, prof = "Queen of Aurenthal", role = "queen", royal = true, group = "royal", age = 38, fae = true, court = true },
	{ p = "p56", first = "Elara", house = "Aurenthal", race = "human", sex = "f", rank = 6, prof = "Princess of Aurenthal", role = "princess", royal = true, group = "royal", age = 20, fae = true, court = true },
	{ p = "p57", first = "Liora", house = "Aurenthal", race = "human", sex = "f", rank = 6, prof = "Princess of Aurenthal", role = "princess", royal = true, group = "royal", age = 18, fae = true, court = true },
	{ p = "p58", first = "Cressida", house = "Valcourt", race = "human", sex = "f", rank = 5, prof = "Lady of the Eastmarch Valcourts", group = "valcourt", age = 23, east = true },
	{ p = "p59", first = "Vivienne", house = "Valcourt", race = "human", sex = "f", rank = 5, prof = "Lady of the Eastmarch Valcourts", group = "valcourt", age = 38, east = true },
	{ p = "p60", first = "Oriane", house = "Sarn", race = "elf", sex = "f", rank = 5, prof = "Heir of the Saltcoast Sarns", group = "sarn", age = 26, city = "saltcoast" },
	{ p = "p61", first = "Delphine", house = "Marchbank", race = "human", sex = "f", rank = 4, prof = "Lady-in-waiting to the Queen", group = "court", age = 28, court = true },
	{ p = "p62", first = "Juniper", house = "Hollowell", race = "halfling", sex = "f", rank = 1, prof = "Baker", age = 27, city = "greenvale" },
	{ p = "p63", first = "Brienne", house = "Ashvale", race = "human", sex = "f", rank = 1, prof = "Smith", age = 25 },
	{ p = "p64", first = "Kestra", house = "Nightwind", race = "elf", sex = "f", rank = 2, prof = "Ranger", age = 110, east = true },
	{ p = "p65", first = "Odalys", house = "Vey", race = "human", sex = "f", rank = 1, prof = "Bard", age = 24, city = "capital" },
	{ p = "p66", first = "Senna", house = "Moonwell", race = "fae", sex = "f", rank = 1, prof = "Herbalist", age = 29, city = "greenvale" },
	{ p = "p67", first = "Hilde", house = "Barrowdeep", race = "dwarf", sex = "f", rank = 2, prof = "Brewmistress", age = 88, city = "stonewatch" },
	{ p = "p68", first = "Grukka", house = "Ashmaw", race = "orc", sex = "f", rank = 2, prof = "Chieftain's daughter", age = 26, east = true },
	{ p = "p69", first = "Clemence", house = "Varro", race = "human", sex = "f", rank = 3, prof = "Merchant's widow", age = 37, city = "capital" },
	{ p = "p70", first = "Lucia", house = "Fenwright", race = "human", sex = "f", rank = 2, prof = "Chapel scholar", age = 31, city = "capital" },
	{ p = "p71", first = "Sabine", house = "Dorrel", race = "human", sex = "f", rank = 2, prof = "Guild quartermaster", age = 33, city = "greymere" },
	{ p = "p72", first = "Marisol", house = "Quaye", race = "human", sex = "f", rank = 2, prof = "River captain", age = 34, city = "goldhaven" },
	{ p = "p73", first = "Ingrid", house = "Frostvale", race = "human", sex = "f", rank = 2, prof = "Mercenary captain", age = 30, city = "varrow" },
	{ p = "p74", first = "Sylvaine", house = "of Aelthir", race = "elf", sex = "f", rank = 6, prof = "Queen of Aelthir", role = "elf_queen", royal = true, group = "aelthir", age = 240, east = true },
	{ p = "p75", first = "Ilsevel", temper = "cheerful", value = "power", house = "of Aelthir", race = "elf", sex = "f", rank = 6, prof = "Princess of Aelthir", role = "elf_princess", royal = true, group = "aelthir", age = 70, east = true },
	{ p = "p76", first = "Nimriel", house = "of Aelthir", race = "elf", sex = "f", rank = 6, prof = "Princess of Aelthir", role = "elf_princess", royal = true, group = "aelthir", age = 55, east = true },
	{ p = "p77", first = "Faelora", temper = "shy", value = "family", house = "of Aelthir", race = "elf", sex = "f", rank = 6, prof = "Princess of Aelthir", role = "elf_princess", royal = true, group = "aelthir", age = 45, east = true },
	{ p = "p78", first = "Hesper", house = "Vane", race = "human", sex = "f", rank = 3, prof = "Seneschal of Greywatch", role = "steward", east = true, age = 34 },
	{ p = "p79", first = "Rhea", house = "Thornfield", race = "human", sex = "f", rank = 3, prof = "Captain of the Greywatch guard", role = "guard_captain", east = true, age = 29 },
	{ p = "p80", first = "Lirien", house = "Dawnwhisper", race = "elf", sex = "f", rank = 4, prof = "Envoy of Aelthir", role = "envoy", east = true, age = 130 },
	{ p = "p86", first = "Agathe", house = "of the Temple", race = "human", sex = "f", rank = 3, prof = "Temple mother of Greywatch", east = true, age = 52, retired = true },
	{ p = "p87", first = "Wenna", house = "Millbrook", race = "human", sex = "f", rank = 1, prof = "Miller's daughter", east = true, age = 24 },
	{ p = "p88", first = "Tamsa", house = "Reedholm", race = "halfling", sex = "f", rank = 2, prof = "Tax-reeve of Greywatch", east = true, age = 31 },
	{ p = "p89", first = "Corwin", house = "Ashby", race = "human", sex = "m", rank = 2, prof = "Master builder", east = true, age = 38 },
	-- Act 3: the great houses, the royal household and the neighbouring crowns (art pack v6).
	-- duchy = the house they belong to; city = where they live (they stay there, except on visits).
	{ p = "p90", first = "Aldous", house = "Fairholm", race = "human", sex = "m", rank = 5, prof = "Duke of Greenvale", role = "duke", duchy = "greenvale", city = "greenvale", age = 62 },
	{ p = "p91", first = "Brannoc", house = "Ironhelm", race = "human", sex = "m", rank = 5, prof = "Duke of Stonewatch", role = "duke", duchy = "stonewatch", city = "stonewatch", age = 50 },
	{ p = "p92", first = "Corisande", house = "Marlowe", race = "human", sex = "f", rank = 5, prof = "Duchess of Goldhaven", role = "duke", duchy = "goldhaven", city = "goldhaven", age = 41 },
	{ p = "p93", first = "Aurelie", house = "Silvane", race = "elf", sex = "f", rank = 5, prof = "Duchess of Silverwood", role = "duke", duchy = "silverwood", city = "silverwood", age = 85 },
	{ p = "p94", first = "Edric", house = "Valemont", race = "human", sex = "m", rank = 5, prof = "Duke of Greymere", role = "duke", duchy = "greymere", city = "greymere", age = 58 },
	{ p = "p95", first = "Hamar", house = "Sunmere", race = "human", sex = "m", rank = 5, prof = "Duke of Southreach", role = "duke", duchy = "southreach", city = "southreach", age = 48 },
	{ p = "p96", first = "Orrin", house = "Blackwood", race = "human", sex = "m", rank = 4, prof = "Spymaster of the Crown", role = "spymaster", group = "court", court = true, age = 55 },
	{ p = "p97", first = "Gerrold", house = "Stagwood", race = "human", sex = "m", rank = 4, prof = "Marshal of the royal army", role = "marshal", group = "court", court = true, age = 55 },
	{ p = "p98", first = "Mirabel", house = "Fairholm", race = "human", sex = "f", rank = 5, prof = "Duchess-consort of Greenvale", duchy = "greenvale", city = "greenvale", age = 44 },
	{ p = "p99", first = "Rowena", house = "Fairholm", race = "human", sex = "f", rank = 5, prof = "Lady of Greenvale", duchy = "greenvale", city = "greenvale", age = 22 },
	{ p = "p100", first = "Cerys", house = "Fairholm", race = "human", sex = "f", rank = 5, prof = "Lady of Greenvale", duchy = "greenvale", city = "greenvale", age = 19 },
	{ p = "p101", first = "Sigrun", house = "Ironhelm", race = "human", sex = "f", rank = 5, prof = "War-captain of Stonewatch", duchy = "stonewatch", city = "stonewatch", age = 33 },
	{ p = "p102", first = "Brynja", house = "Ironhelm", race = "human", sex = "f", rank = 5, prof = "Lady of Stonewatch", duchy = "stonewatch", city = "stonewatch", age = 21 },
	{ p = "p103", first = "Isabeau", house = "Marlowe", race = "human", sex = "f", rank = 5, prof = "Lady of Goldhaven", duchy = "goldhaven", city = "goldhaven", age = 23 },
	{ p = "p104", first = "Nerys", house = "Tidewell", race = "human", sex = "f", rank = 4, prof = "Admiral of Goldhaven", duchy = "goldhaven", city = "goldhaven", age = 35 },
	{ p = "p105", first = "Thessaly", house = "Silvane", race = "elf", sex = "f", rank = 5, prof = "Lady of Silverwood", duchy = "silverwood", city = "silverwood", age = 120 },
	{ p = "p106", first = "Margery", house = "Valemont", race = "human", sex = "f", rank = 5, prof = "Duchess-consort of Greymere", duchy = "greymere", city = "greymere", age = 46 },
	{ p = "p107", first = "Evangeline", house = "Valemont", race = "human", sex = "f", rank = 5, prof = "Lady of Greymere", duchy = "greymere", city = "greymere", age = 20, royal_blood = true },
	{ p = "p108", first = "Amani", house = "Sunmere", race = "human", sex = "f", rank = 5, prof = "Duchess-consort of Southreach", duchy = "southreach", city = "southreach", age = 38 },
	{ p = "p109", first = "Zahra", house = "Sunmere", race = "human", sex = "f", rank = 5, prof = "Lady of Southreach", duchy = "southreach", city = "southreach", age = 24 },
	{ p = "p110", first = "Ragna", house = "of Varrow", race = "human", sex = "f", rank = 6, prof = "Queen of Varrow", role = "foreign_ruler", foreign = "varrow", city = "varrow", age = 45 },
	{ p = "p111", first = "Kaija", house = "of Varrow", race = "human", sex = "f", rank = 6, prof = "Princess of Varrow", role = "foreign_princess", foreign = "varrow", city = "varrow", age = 22 },
	{ p = "p112", first = "Nadira", house = "of the Amber Reach", race = "human", sex = "f", rank = 6, prof = "Sultana of the Amber Reach", role = "foreign_ruler", foreign = "amber", city = "amber", age = 40 },
	{ p = "p113", first = "Laleh", house = "of the Amber Reach", race = "human", sex = "f", rank = 6, prof = "Princess of the Amber Reach", role = "foreign_princess", foreign = "amber", city = "amber", age = 21 },
	{ p = "p114", first = "Calla", house = "of the Saltcoast", race = "human", sex = "f", rank = 6, prof = "Admiral-Queen of the Saltcoast", role = "foreign_ruler", foreign = "saltcoast", city = "saltcoast", age = 44 },
	{ p = "p115", first = "Iona", house = "of the Saltcoast", race = "human", sex = "f", rank = 6, prof = "Princess of the Saltcoast", role = "foreign_princess", foreign = "saltcoast", city = "saltcoast", age = 23 },
	{ p = "p116", first = "Sable", house = "of the Low Quarter", race = "human", sex = "f", rank = 2, prof = "Apothecary of the Low Quarter", role = "poisoner", city = "capital", age = 36 },
	{ p = "p117", first = "Rosamund", house = "Ashcombe", race = "human", sex = "f", rank = 4, prof = "Keeper of the Royal Seals", role = "seals", group = "court", court = true, age = 50 },
}

-- Where people spend each slot, by profession keyword: {morning, midday, afternoon, evening, night}
M.SCHEDULES = {
	-- visitors (1.3.1): "yards" is the caravan yards in Highcrown, the border bridge in the Eastmarch, the market elsewhere
	["~trader"] = { "market", "market", "yards", "tavern", "home" },
	["~farmer"] = { "market", "market", "market", "tavern", "home" },
	["~player"] = { "home", "market", "tavern", "tavern", "tavern" },
	["~pilgrim"] = { "chapel", "chapel", "market", "tavern", "home" },
	["~blade"] = { "guild", "yards", "guild", "tavern", "home" },
	["~scholar"] = { "chapel", "market", "chapel", "tavern", "home" },
	King = { "castle", "castle", "castle", "castle", "castle" },
	Queen = { "castle", "chapel", "castle", "castle", "castle" },
	Princess = { "castle", "market", "chapel", "castle", "castle" },
	["Lady of"] = { "castle", "market", "castle", "tavern", "home" },
	["Heir of the"] = { "castle", "chapel", "market", "castle", "home" },
	["Lady-in-waiting to"] = { "castle", "castle", "market", "castle", "castle" },
	Baker = { "market", "market", "market", "tavern", "home" },
	Smith = { "market", "market", "guild", "tavern", "home" },
	Ranger = { "forest", "forest", "guild", "tavern", "home" },
	Bard = { "home", "market", "tavern", "tavern", "tavern" },
	Herbalist = { "forest", "market", "chapel", "home", "home" },
	Brewmistress = { "tavern", "market", "tavern", "tavern", "home" },
	["Chieftain's"] = { "guild", "forest", "guild", "tavern", "home" },
	["Merchant's widow"] = { "market", "market", "chapel", "tavern", "home" },
	["Chapel scholar"] = { "chapel", "chapel", "chapel", "market", "home" },
	["Guild quartermaster"] = { "guild", "guild", "guild", "tavern", "home" },
	["River captain"] = { "market", "tavern", "market", "tavern", "home" },
	["Mercenary captain"] = { "guild", "guild", "tavern", "tavern", "home" },
	Seneschal = { "home", "home", "market", "home", "home" },
	["Temple mother"] = { "chapel", "chapel", "chapel", "market", "chapel" },
	["Miller's daughter"] = { "market", "market", "tavern", "tavern", "home" },
	["Tax-reeve"] = { "home", "market", "market", "tavern", "home" },
	["Master builder"] = { "market", "guild", "market", "tavern", "home" },
	["Captain of the"] = { "guild", "guild", "guild", "tavern", "home" },
	Envoy = { "tavern", "home", "market", "tavern", "tavern" },
	["of Aelthir"] = { "forest", "forest", "forest", "forest", "forest" },
	Housekeeper = { "home", "home", "home", "home", "home" },
	Duke = { "castle", "castle", "market", "castle", "castle" },
	Duchess = { "castle", "chapel", "castle", "castle", "castle" },
	["Duchess-consort"] = { "castle", "market", "chapel", "castle", "castle" },
	["War-captain"] = { "guild", "guild", "castle", "tavern", "castle" },
	Admiral = { "forest", "market", "forest", "tavern", "home" },
	Spymaster = { "castle", "market", "castle", "tavern", "castle" },
	Marshal = { "guild", "castle", "guild", "castle", "castle" },
	["Keeper of the Royal Seals"] = { "castle", "castle", "chapel", "castle", "castle" },
	Apothecary = { "market", "market", "market", "tavern", "tavern" },
	Sultana = { "castle", "castle", "market", "castle", "castle" },
	["Admiral-Queen"] = { "castle", "forest", "castle", "castle", "castle" },
	Baroness = { "castle", "castle", "castle", "castle", "castle" },
	Heir = { "castle", "market", "castle", "tavern", "castle" },
	Widow = { "chapel", "market", "castle", "castle", "home" },
	Lord = { "castle", "guild", "castle", "tavern", "home" },
	Abbess = { "chapel", "chapel", "chapel", "chapel", "chapel" },
	Knight = { "castle", "guild", "castle", "tavern", "castle" },
	Captain = { "castle", "market", "guild", "tavern", "castle" },
	mage = { "castle", "castle", "forest", "castle", "castle" },
	steward = { "castle", "market", "castle", "castle", "castle" },
	Guild = { "guild", "guild", "guild", "tavern", "home" },
	Priestess = { "chapel", "chapel", "forest", "chapel", "chapel" },
	Blacksmith = { "market", "market", "market", "tavern", "home" },
	Merchant = { "market", "market", "market", "tavern", "home" },
	Healer = { "chapel", "market", "forest", "chapel", "home" },
	Sellsword = { "guild", "guild", "forest", "tavern", "tavern" },
	Bard = { "home", "market", "chapel", "tavern", "tavern" },
	Innkeeper = { "tavern", "market", "tavern", "tavern", "tavern" },
	Alchemist = { "market", "forest", "market", "tavern", "home" },
	Hunts = { "forest", "forest", "market", "tavern", "home" },
	Farmhand = { "forest", "market", "market", "tavern", "home" },
	Barmaid = { "market", "tavern", "tavern", "tavern", "tavern" },
	Barman = { "market", "tavern", "tavern", "tavern", "tavern" },
	Washerwoman = { "chapel", "market", "market", "tavern", "home" },
	Shepherd = { "forest", "forest", "market", "tavern", "home" },
	Miller = { "market", "market", "market", "tavern", "home" },
	Fisher = { "forest", "market", "market", "tavern", "home" },
	Stablehand = { "castle", "market", "guild", "tavern", "home" },
	Weaver = { "market", "market", "chapel", "tavern", "home" },
	Scholar = { "chapel", "castle", "market", "tavern", "home" },
	Lady = { "castle", "chapel", "castle", "castle", "castle" },
}

M.SECRETS = {
	"owes a dangerous sum to a smuggler",
	"was once betrothed to someone of noble blood",
	"secretly practises forbidden hedge-magic",
	"is the illegitimate child of a knight",
	"is writing a book of scandalous gossip about the Vale",
	"buried a small fortune somewhere in Hollow Wood",
	"deserted from the Baron's army long ago",
	"carries a letter they have never dared to open",
	"wants to leave the Vale forever",
	"has a claim to land they have never pursued",
}

return M
