-- "Your story": six multiple-choice questions at the start of a new life. The answers write the
-- player's background (shown on the You screen) and give small starting bonuses and quirks.
local M = {}

-- each option: label, the sentence it adds to your story, effects
--   stats = { str = 1 }, coin, potions, gifts = { ids }, items = { ids }, renown, trait
M.QUESTIONS = {
	{ q = "Where were you born?", opts = {
		{ "A farmstead in the Vale", "You were born on a farmstead in the Vale, up before dawn behind the plough.", { stats = { endu = 1 }, trait = "Farm-bred" } },
		{ "The back streets of Thornmere", "You grew up in the back streets of Thornmere, where you learned to spot a lie before you could read.", { stats = { cun = 1 }, trait = "Street-wise" } },
		{ "A fishing town on the Saltcoast", "You were born to the salt and the gulls of the Saltcoast, quick on a wet deck.", { stats = { agi = 1 }, trait = "Sea-born" } },
		{ "A noble house fallen on hard times", "You are the last hope of a minor noble house that has sold everything but its name.", { stats = { cha = 1 }, coin = 40, trait = "Blue blood" } },
	} },
	{ q = "What did your family do?", opts = {
		{ "Soldiers", "Your mother served twenty years in the Baroness's guard and gave you her old parrying dagger.", { stats = { str = 1 }, items = { "dagger" } } },
		{ "Merchants", "Your family sold cloth and spices up and down the river, and you can smell a bargain.", { coin = 60, trait = "Trader" } },
		{ "Healers", "Your father was a healer; the house always smelled of herbs and you never travel without his draughts.", { stats = { int = 1 }, potions = 2 } },
		{ "Smugglers", "Your uncles ran brandy past the toll gates and taught you when to keep your mouth shut.", { stats = { cun = 1 }, gifts = { "wine", "wine" } } },
	} },
	{ q = "Why did you come to the Vale?", opts = {
		{ "To make my fortune", "You came to the Vale to make your fortune.", { coin = 30, trait = "Ambitious" } },
		{ "To escape a past I won't speak of", "You came to the Vale to outrun a past you never speak of.", { stats = { cun = 1 }, trait = "Secretive" } },
		{ "A letter from a dying aunt", "You came because a dying aunt left you a letter, a silver brooch, and her debts.", { gifts = { "jewel" } } },
		{ "For glory", "You came for glory, and a name the bards will sing.", { renown = 10, trait = "Glory-hound" } },
	} },
	{ q = "How do you settle a quarrel?", opts = {
		{ "With my fists", "When a quarrel starts, you finish it with your fists.", { stats = { str = 1 }, trait = "Brawler" } },
		{ "With a joke", "When a quarrel starts, you laugh it away, and usually win the room.", { stats = { cha = 1 }, trait = "Wit" } },
		{ "With a clever lie", "When a quarrel starts, a clever lie ends it.", { stats = { cun = 1 }, trait = "Silver-tongued" } },
		{ "I listen first", "When a quarrel starts, you listen first and strike only when you understand.", { stats = { int = 1 }, trait = "Patient" } },
	} },
	{ q = "What do you want most?", opts = {
		{ "Love, and a family of my own", "More than anything, you want love and a family of your own.", { stats = { cha = 1 }, trait = "Romantic" } },
		{ "Power", "More than anything, you want power, and the crown is not out of the question.", { renown = 10, trait = "Power-hungry" } },
		{ "Wealth", "More than anything, you want to be rich.", { coin = 50, trait = "Greedy" } },
		{ "Freedom", "More than anything, you want to answer to no one.", { stats = { agi = 1 }, trait = "Free spirit" } },
	} },
	{ q = "And your weakness?", opts = {
		{ "Pride", "Your weakness is pride: you never back down, even when you should.", { stats = { str = 1, cha = -1 } } },
		{ "Wine", "Your weakness is wine, which makes you charming and careless in equal measure.", { stats = { cha = 1, endu = -1 } } },
		{ "Gold", "Your weakness is gold, and people can tell.", { coin = 40, stats = { cha = -1 } } },
		{ "A beautiful face", "Your weakness is a beautiful face; you have never once walked away from one.", { stats = { cha = 1, int = -1 }, trait = "Smitten" } },
	} },
}

-- turn answers (option index per question) into a story and a list of effects
function M.build(answers)
	local bio, traits = {}, {}
	local fx = { stats = {}, coin = 0, potions = 0, gifts = {}, items = {}, renown = 0 }
	for i, q in ipairs(M.QUESTIONS) do
		local o = q.opts[answers[i] or 1]
		table.insert(bio, o[2])
		local e = o[3]
		for s, v in pairs(e.stats or {}) do fx.stats[s] = (fx.stats[s] or 0) + v end
		fx.coin = fx.coin + (e.coin or 0)
		fx.potions = fx.potions + (e.potions or 0)
		fx.renown = fx.renown + (e.renown or 0)
		for _, g in ipairs(e.gifts or {}) do table.insert(fx.gifts, g) end
		for _, it in ipairs(e.items or {}) do table.insert(fx.items, it) end
		if e.trait then table.insert(traits, e.trait) end
	end
	return { answers = answers, bio = table.concat(bio, " "), traits = traits, fx = fx }
end

function M.random_answers()
	local a = {}
	for i, q in ipairs(M.QUESTIONS) do a[i] = math.random(#q.opts) end
	return a
end

-- a short line describing the bonuses, for the summary screen
function M.fx_text(fx, D)
	local parts = {}
	for _, s in ipairs(D.STATS) do
		local v = fx.stats[s]
		if v and v ~= 0 then table.insert(parts, (v > 0 and "+" or "") .. v .. " " .. D.STAT_NAMES[s]) end
	end
	if fx.coin > 0 then table.insert(parts, "+" .. fx.coin .. " coin") end
	if fx.potions > 0 then table.insert(parts, "+" .. fx.potions .. " healing draughts") end
	if fx.renown > 0 then table.insert(parts, "+" .. fx.renown .. " renown") end
	for _, it in ipairs(fx.items) do table.insert(parts, D.ITEM_BY_ID[it].name) end
	for _, g in ipairs(fx.gifts) do table.insert(parts, D.GIFT_BY_ID[g].name) end
	return table.concat(parts, ", ")
end

return M
