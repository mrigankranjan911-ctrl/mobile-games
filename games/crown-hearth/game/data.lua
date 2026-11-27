-- Static tables for Crown & Hearth. Everything here is original content.
local M = {}

M.STATS = { "str", "agi", "endu", "int", "cha", "cun" }
M.STAT_NAMES = {
	str = "Strength", agi = "Agility", endu = "Endurance",
	int = "Intellect", cha = "Charisma", cun = "Cunning",
}

M.RACES = {
	{ id = "human",    name = "Human",       age = { 18, 60 },  bonus = { cha = 1 } },
	{ id = "elf",      name = "Elf",         age = { 60, 380 }, bonus = { agi = 1, int = 1, str = -1 } },
	{ id = "dwarf",    name = "Dwarf",       age = { 30, 190 }, bonus = { endu = 2, agi = -1 } },
	{ id = "orc",      name = "Orc",         age = { 18, 50 },  bonus = { str = 2, cha = -1 } },
	{ id = "halfling", name = "Halfling",    age = { 22, 90 },  bonus = { cun = 1, agi = 1, str = -1 } },
	{ id = "fae",      name = "Fae-blooded", age = { 18, 150 }, bonus = { cha = 1, int = 1, endu = -1 } },
}
M.RACE_BY_ID = {}
for _, r in ipairs(M.RACES) do M.RACE_BY_ID[r.id] = r end

M.CLASSES = {
	{ id = "warrior", name = "Warrior", bonus = { str = 2, endu = 1 }, attack = "str",
	  work = "You hire on as a caravan guard." },
	{ id = "mage",    name = "Mage",    bonus = { int = 2, cha = 1 },  attack = "int",
	  work = "You sell charms and mend tools with small spells." },
	{ id = "ranger",  name = "Ranger",  bonus = { agi = 2, endu = 1 }, attack = "agi",
	  work = "You hunt and sell game at the market." },
	{ id = "rogue",   name = "Rogue",   bonus = { cun = 2, agi = 1 },  attack = "cun",
	  work = "You run 'errands' nobody asks questions about." },
}
M.CLASS_BY_ID = {}
for _, c in ipairs(M.CLASSES) do M.CLASS_BY_ID[c.id] = c end

-- Social ladder (year-one slice ends at Landholder)
M.RANKS = {
	{ name = "Commoner",   renown = 0 },
	{ name = "Adventurer", renown = 12 },
	{ name = "Retainer",   renown = 45 },
	{ name = "Landholder", renown = 100 },
	{ name = "Noble",      renown = 9999 },
}

M.SEASONS = { "Spring", "Summer", "Autumn", "Winter" }

M.NAMES = {
	human    = { m = { "Aldric", "Bram", "Corin", "Edmar", "Gavin", "Hal", "Jory", "Osric", "Rowan", "Tobin", "Wendel", "Piers" },
	             f = { "Adela", "Brenna", "Cass", "Elsa", "Greta", "Ilse", "Maren", "Nell", "Rosalind", "Tamsin", "Wren", "Yara" } },
	elf      = { m = { "Aerith", "Caelan", "Elrion", "Faelar", "Ithil", "Lorien", "Saevel", "Thalion" },
	             f = { "Aelwyn", "Calith", "Elowen", "Faerith", "Ilyra", "Lirael", "Saelis", "Thessaly" } },
	dwarf    = { m = { "Borin", "Dain", "Grum", "Kazrik", "Morn", "Thrain", "Urdo", "Vorn" },
	             f = { "Bera", "Dagna", "Helga", "Kara", "Magda", "Runa", "Thora", "Vigdis" } },
	orc      = { m = { "Grosh", "Kurg", "Morg", "Rukh", "Thrak", "Urzog", "Varg", "Zug" },
	             f = { "Bagha", "Grisha", "Kesha", "Mogra", "Rasha", "Shura", "Ugra", "Zaga" } },
	halfling = { m = { "Bilbert", "Doddo", "Fennick", "Milo", "Perrin", "Pip", "Tam", "Wilco" },
	             f = { "Bella", "Daisy", "Fern", "Lila", "Marigold", "Poppy", "Rosie", "Tilly" } },
	fae      = { m = { "Ash", "Briar", "Corvin", "Lark", "Oberyn", "Quill", "Sable", "Thorne" },
	             f = { "Bryony", "Ember", "Isolde", "Moth", "Nimue", "Pell", "Sorrel", "Vesper" } },
}
M.HOUSES = { "Ashford", "Blackmere", "Crane", "Dunmore", "Elsworth", "Fairholt", "Greaves",
	"Harrow", "Ironwood", "Kestrel", "Larkspur", "Marrow", "Northgate", "Oakheart", "Pell",
	"Quarry", "Redfern", "Stone", "Thorn", "Vance", "Whitlock", "Yarrow" }

-- Professions by social rank (index into RANKS-ish scale 1..5)
M.PROFESSIONS = {
	[1] = { "farmhand", "barmaid/barman", "washer", "shepherd", "miller", "fisher", "stablehand", "weaver" },
	[2] = { "blacksmith", "merchant", "healer", "sellsword", "bard", "innkeeper", "alchemist", "huntsman" },
	[3] = { "knight", "steward", "priest", "guild master", "court mage", "captain of the watch" },
	[4] = { "landholder", "wealthy widow(er)", "baron's heir", "abbot/abbess" },
	[5] = { "Baron/Baroness of Thornmere" },
}

M.TEMPERAMENTS = {
	warm =        { likes = "kindness" },
	proud =       { likes = "renown" },
	shy =         { likes = "patience" },
	fiery =       { likes = "courage" },
	calculating = { likes = "wealth" },
	cheerful =    { likes = "charm" },
	stern =       { likes = "honour" },
	curious =     { likes = "wit" },
}
M.TEMPERAMENT_LIST = { "warm", "proud", "shy", "fiery", "calculating", "cheerful", "stern", "curious" }

M.VALUES = { "wealth", "honour", "faith", "freedom", "family", "power", "learning", "courage" }

-- What a person finds attractive (affects attraction formula)
M.DESIRES = {
	strength = "str", wit = "int", charm = "cha", grace = "agi", wealth = "coin",
	renown = "renown", cunning = "cun", steadiness = "endu",
}
M.DESIRE_LIST = { "strength", "wit", "charm", "grace", "wealth", "renown", "cunning", "steadiness" }

M.SECRETS = {
	"owes a dangerous sum to a smuggler",
	"was once betrothed to someone of noble blood",
	"secretly practises forbidden hedge-magic",
	"is the illegitimate child of a knight",
	"is writing a book of scandalous gossip",
	"buried a fortune somewhere in the Vale",
	"deserted from the Baron's army",
	"carries a letter they have never dared to open",
	"is quietly in love with someone already married",
	"wants to leave the Vale forever",
	"keeps a second family in another town",
	"has a claim to land they have never pursued",
}

M.HAIR = { { 0.12, 0.09, 0.07 }, { 0.35, 0.22, 0.12 }, { 0.65, 0.45, 0.2 }, { 0.85, 0.75, 0.45 },
	{ 0.55, 0.18, 0.1 }, { 0.75, 0.75, 0.75 }, { 0.2, 0.2, 0.25 }, { 0.9, 0.9, 0.85 } }
M.SKIN = {
	human = { { 0.96, 0.82, 0.7 }, { 0.85, 0.65, 0.48 }, { 0.62, 0.44, 0.3 }, { 0.42, 0.28, 0.18 } },
	elf = { { 0.97, 0.9, 0.82 }, { 0.88, 0.76, 0.62 }, { 0.7, 0.55, 0.42 } },
	dwarf = { { 0.92, 0.74, 0.6 }, { 0.78, 0.56, 0.42 }, { 0.55, 0.38, 0.26 } },
	orc = { { 0.45, 0.6, 0.35 }, { 0.38, 0.5, 0.3 }, { 0.55, 0.55, 0.38 } },
	halfling = { { 0.95, 0.8, 0.66 }, { 0.8, 0.6, 0.45 }, { 0.6, 0.42, 0.3 } },
	fae = { { 0.88, 0.85, 0.95 }, { 0.8, 0.9, 0.85 }, { 0.95, 0.8, 0.85 } },
}

M.QUESTS = {
	{ name = "Wolves at the mill",        enemy = "Grey wolf pack",   tier = 1, stat = "agi" },
	{ name = "Bandits on the East Road",  enemy = "Road bandit",      tier = 1, stat = "str" },
	{ name = "The drowned shrine",        enemy = "Bog wight",        tier = 2, stat = "int" },
	{ name = "A smuggler's ledger",       enemy = "Smuggler's bruiser", tier = 1, stat = "cun" },
	{ name = "The boar of Hollow Wood",   enemy = "Great boar",       tier = 2, stat = "endu" },
	{ name = "Escort the tax wagon",      enemy = "Hired blades",     tier = 2, stat = "str" },
	{ name = "The goblin warren",         enemy = "Goblin chieftain", tier = 3, stat = "cun" },
	{ name = "Ashfall's deserters",       enemy = "Deserter captain", tier = 3, stat = "str" },
	{ name = "The witch of Mirefen",      enemy = "Mirefen witch",    tier = 3, stat = "int" },
	{ name = "The troll under Kingsbridge", enemy = "Bridge troll",   tier = 4, stat = "endu" },
	{ name = "The Duke of Ashfall's champion", enemy = "Ashfall champion", tier = 4, stat = "agi" },
}

return M
