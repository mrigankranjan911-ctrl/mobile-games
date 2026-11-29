-- "Your story": seven multiple-choice questions at the start of a new life. The answers write the
-- player's background (shown on the You screen). Every answer gives something and most take a
-- little away: enough to make you think, never enough to ruin a life.
local M = {}

-- each option: label, the sentence it adds to your story, effects
--   stats = { str = 1 }, coin, potions, gifts = { ids }, items = { ids }, renown, favour, trait, tag
M.QUESTIONS = {
	{ q = "Where were you born?", opts = {
		{ "A farmstead in the Vale", "You were born on a farmstead in the Vale, up before dawn behind the plough.", { stats = { endu = 1 }, trait = "Farm-bred" } },
		{ "The back streets of Thornmere", "You grew up in the back streets of Thornmere, where you learned to spot a lie before you could read.", { stats = { cun = 1 }, trait = "Street-wise" } },
		{ "A fishing town on the Saltcoast", "You were born to the salt and the gulls of the Saltcoast, quick on a wet deck.", { stats = { agi = 1 }, trait = "Sea-born" } },
		{ "A great city, Highcrown", "You were born under the palace walls in Highcrown, where everyone knows someone who knows the King.", { stats = { cha = 1 }, favour = 5, trait = "City-bred" } },
	} },
	{ q = "Who were your family?", opts = {
		{ "Minor nobles: clerks of the Crown", "Your family are small nobles who have kept the Crown's ledgers for four generations: ink on every finger, a seat at the back of every hall.",
			{ stats = { int = 1, cha = 1, str = -1 }, coin = 20, favour = 8, trait = "Clerk's blood" } },
		{ "Soldiers", "Your mother served twenty years in the Baroness's guard and gave you her old parrying dagger - and her barracks manners.",
			{ stats = { str = 1, cha = -1 }, items = { "dagger" }, renown = 5 } },
		{ "Merchants", "Your family sold cloth and spices up and down the river. You can smell a bargain, and the nobility can smell trade on you.",
			{ coin = 70, favour = -5, trait = "Trader" } },
		{ "Healers", "Your father was a healer; the house always smelled of herbs and you never travel without his draughts.", { stats = { int = 1 }, potions = 2 } },
		{ "Smugglers", "Your uncles ran brandy past the toll gates and taught you when to keep your mouth shut. The Crown's men still know the name.",
			{ stats = { cun = 1 }, gifts = { "wine", "wine" }, favour = -5 } },
	} },
	-- the third question depends on your calling
	{ q = "What were your young years?", by_class = {
		warrior = {
			{ "Squire to a hedge knight", "At twelve you were squire to Sir Hadric, a poor knight with a good sword arm, who taught you to ride, to fight and to bow to your betters.",
				{ stats = { str = 1, endu = 1, cun = -1 }, renown = 5, trait = "Knightly" } },
			{ "Pit fighter in the Low Quarter", "You fought in the pits for silver and the crowd's roar. You are hard to knock down and harder to take to dinner.",
				{ stats = { str = 2, cha = -1 }, coin = 20, trait = "Pit-hardened" } },
			{ "The city watch", "You walked the night watch for three years: drunks, thieves and the occasional duke's son who needed carrying home.",
				{ stats = { endu = 1, cun = 1 }, favour = 3 } },
			{ "A mercenary company", "You marched with the Grey Company for pay, and learned that every banner looks the same from the back of a column.",
				{ stats = { str = 1, agi = 1, int = -1 }, coin = 30 } },
		},
		mage = {
			{ "The university at Highcrown", "You read magic at the royal university in Highcrown - and left with a fine mind, soft hands and student debts.",
				{ stats = { int = 2, str = -1 }, coin = -20, trait = "Scholar" } },
			{ "Apprentice to a hedge-witch", "An old hedge-witch took you in: herbs, curses and the moon's moods. Villagers still cross themselves when you pass.",
				{ stats = { int = 1, cun = 1, cha = -1 }, potions = 2, gifts = { "herbs" } } },
			{ "An astrologer's pupil", "You learned the stars from a court astrologer, and how to tell a lady exactly what she wants to hear about her future.",
				{ stats = { int = 1, cha = 1, endu = -1 } } },
			{ "Self-taught from stolen books", "You taught yourself from books you should never have had. Nobody signed your learning, and nobody will.",
				{ stats = { int = 1, cun = 1 }, renown = -5 } },
		},
		ranger = {
			{ "A poacher in the King's forest", "You fed your family on the King's deer and never once got caught - though the foresters have their suspicions.",
				{ stats = { agi = 1, cun = 1 }, favour = -5 } },
			{ "A scout for the border wardens", "You scouted the northern border for the wardens: cold camps, long silences, and the sharpest eyes in the company.",
				{ stats = { agi = 1, endu = 1, cha = -1 }, trait = "Watchful" } },
			{ "Apprenticed to a huntsman", "You learned the hounds and the horn from a lord's huntsman, and more than you wanted about lords.",
				{ stats = { agi = 1, endu = 1, int = -1 }, gifts = { "herbs" } } },
			{ "Trained by an elven archer", "An exiled elf taught you the bow. You shoot like one of them and are about as strong.",
				{ stats = { agi = 2, str = -1 }, trait = "Elf-taught" } },
		},
		rogue = {
			{ "The thieves' guild", "You came up through the guild: locks, rooftops and the code. You are loyal to it still, which the honest find unsettling.",
				{ stats = { cun = 1, agi = 1, cha = -1 }, coin = 20 } },
			{ "Apprentice to a con artist", "You sold fake relics with the great Mistress Vell, and learned that a smile opens more purses than a knife.",
				{ stats = { cha = 1, cun = 1, endu = -1 }, trait = "Silver smile" } },
			{ "A noblewoman's spy", "A lady at court paid you to listen at doors. You know which lords cheat at cards, and with whom.",
				{ stats = { cun = 1, cha = 1, str = -1 }, favour = 5 } },
			{ "A card-sharp on the river boats", "You worked the river boats with marked cards and a fast exit. Fortune smiles; the law doesn't.",
				{ stats = { cun = 2, int = -1 }, coin = 40 } },
		},
	} },
	{ q = "Why did you come to the Vale?", opts = {
		{ "To make my fortune", "You came to the Vale to make your fortune.", { coin = 30, trait = "Ambitious" } },
		{ "To escape a past I won't speak of", "You came to the Vale to outrun a past you never speak of.", { stats = { cun = 1 }, renown = -5, trait = "Secretive" } },
		{ "A letter from a dying aunt", "You came because a dying aunt left you a letter, a silver brooch, and her debts.", { gifts = { "jewel" }, coin = -10 } },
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
		{ "A pretty face", "Your weakness is a pretty face; you have never once walked away from one, and they can tell. It makes you charming, and careless.",
			{ stats = { cha = 1, cun = -1 }, tag = "charmer", trait = "Falls for a pretty face" } },
		{ "Pride", "Your weakness is pride: you never back down, even when you should.", { stats = { str = 1, cha = -1 }, trait = "Proud" } },
		{ "Wine", "Your weakness is wine, which makes you merry company and a poor judge of a bad idea.", { stats = { cha = 1, int = -1 }, gifts = { "wine" }, trait = "Merry" } },
		{ "Gold", "Your weakness is gold, and people can tell.", { coin = 40, stats = { cha = -1 }, trait = "Grasping" } },
		{ "A temper", "Your weakness is your temper: quick to the blade, slow to forgive.", { stats = { str = 1, cun = -1 }, trait = "Hot-blooded" } },
	} },
}

-- the options for question i (the third depends on the class)
function M.opts(i, class)
	local q = M.QUESTIONS[i]
	if q.by_class then return q.by_class[class or "warrior"] or q.by_class.warrior end
	return q.opts
end

-- turn answers (option index per question) into a story and a list of effects
function M.build(answers, class)
	local bio, traits = {}, {}
	local fx = { stats = {}, coin = 0, potions = 0, gifts = {}, items = {}, renown = 0, favour = 0, tags = {} }
	for i = 1, #M.QUESTIONS do
		local opts = M.opts(i, class)
		local o = opts[answers[i] or 1] or opts[1]
		table.insert(bio, o[2])
		local e = o[3]
		for s, v in pairs(e.stats or {}) do fx.stats[s] = (fx.stats[s] or 0) + v end
		fx.coin = fx.coin + (e.coin or 0)
		fx.potions = fx.potions + (e.potions or 0)
		fx.renown = fx.renown + (e.renown or 0)
		fx.favour = fx.favour + (e.favour or 0)
		for _, g in ipairs(e.gifts or {}) do table.insert(fx.gifts, g) end
		for _, it in ipairs(e.items or {}) do table.insert(fx.items, it) end
		if e.trait then table.insert(traits, e.trait) end
		if e.tag then fx.tags[e.tag] = true end
	end
	return { answers = answers, bio = table.concat(bio, " "), traits = traits, fx = fx }
end

function M.random_answers(class)
	local a = {}
	for i = 1, #M.QUESTIONS do a[i] = math.random(#M.opts(i, class)) end
	return a
end

-- a short line describing what an answer gives and takes
function M.fx_text(fx, D)
	local parts = {}
	for _, s in ipairs(D.STATS) do
		local v = fx.stats and fx.stats[s]
		if v and v ~= 0 then table.insert(parts, (v > 0 and "+" or "") .. v .. " " .. D.STAT_NAMES[s]) end
	end
	if (fx.coin or 0) ~= 0 then table.insert(parts, (fx.coin > 0 and "+" or "") .. fx.coin .. " coin") end
	if (fx.potions or 0) > 0 then table.insert(parts, "+" .. fx.potions .. " healing draughts") end
	if (fx.renown or 0) ~= 0 then table.insert(parts, (fx.renown > 0 and "+" or "") .. fx.renown .. " renown") end
	if (fx.favour or 0) ~= 0 then table.insert(parts, (fx.favour > 0 and "+" or "") .. fx.favour .. " royal favour") end
	for _, it in ipairs(fx.items or {}) do table.insert(parts, D.ITEM_BY_ID[it].name) end
	for _, g in ipairs(fx.gifts or {}) do table.insert(parts, D.GIFT_BY_ID[g].name) end
	if fx.tag == "charmer" or (fx.tags and fx.tags.charmer) then table.insert(parts, "people find you more attractive") end
	return table.concat(parts, ", ")
end

return M
