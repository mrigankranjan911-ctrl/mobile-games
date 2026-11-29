-- The reign: being King (or the Chancellor who rules for the Queen) is a phase you play.
-- Each season: the treasury comes in and goes out, three royal decrees, two petitions at court,
-- and sometimes a crisis that lasts more than a season. Everything moves five dials - treasury,
-- stability, legitimacy, the people's love and your own stress - and the six great houses.
-- What you build changes the capital you walk through.
local M = {}
local S, SIM, RM, IN

function M.bind(state, simmod, realm, inmod) S, SIM, RM, IN = state, simmod, realm, inmod end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function chance(p) return math.random() < p end
local function irnd(a, b) return math.random(a, b) end
local function pick(t) return t[math.random(#t)] end

function M.G() return S.realm and S.realm.reign end
function M.active() return S and S.realm and S.realm.reign ~= nil end

M.TITLE = { lawful = "King", conqueror = "King", consort = "King-consort", chancellor = "Chancellor", king = "King", usurper = "King" }
function M.title()
	local G = M.G()
	local t = M.TITLE[G.how] or "King"
	if S.player.sex == "f" then t = ({ King = "Queen", ["King-consort"] = "Queen-consort" })[t] or t end
	return t
end

------------------------------------------------------------------------------
-- the reign begins
------------------------------------------------------------------------------
local LEGIT = { lawful = 80, consort = 70, chancellor = 55, king = 75, conqueror = 30, usurper = 25 }
function M.start(how)
	local R = S.realm
	R.reign = {
		how = how, treasury = 1500 + math.floor((S.prov and S.prov.treasury or 0) * 0.5), tax = 2,
		stability = how == "conqueror" and 40 or 60, legitimacy = LEGIT[how] or 50, people = 55, stress = 20,
		seasons = 0, decrees_left = 3, docket = {}, crisis = nil, projects = {}, army = how == "conqueror" and 2200 or 3000,
		chronicle = {}, prosperity = 50, offices = {}, tourneys = 0, hunts = 0,
	}
	R.chancellor = how == "chancellor"
	R.war = nil
	S.rank = 6
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		h.war_side = nil
		if how == "conqueror" and h.opinion < 0 then h.opinion = h.opinion - 10 end
	end
	-- your household moves to the palace
	for _, n in ipairs(S.npcs) do
		if n.alive and (n.status == "spouse" or n.concubine or n.keeper) then n.city = "capital"; n.moved_by_player = true end
	end
	S.city = "capital"
	M.chronicle(({ lawful = "Crowned by law and the seals.", conqueror = "Took the crown at sword-point.", chancellor = "Named Chancellor of the realm.",
		consort = "Crowned beside your wife.", king = "Crowned King of Aurenthal.", usurper = "Seized the throne." })[how] or "Began to rule.")
	M.new_docket()
	return R.reign
end
require("game.realm").start_reign = function(how) return M.start(how) end

function M.chronicle(t)
	local G = M.G()
	table.insert(G.chronicle, { t = t, y = math.floor((S.week - 1) / 52) + 1 })
end

-- dial changes, with the houses on top
local function apply(fx, why)
	local G = M.G()
	local out = {}
	if not fx then return out end
	local function dial(key, name)
		if fx[key] and fx[key] ~= 0 then
			G[key] = clamp(G[key] + fx[key], 0, 100)
			table.insert(out, name .. " " .. (fx[key] > 0 and "+" or "") .. fx[key])
		end
	end
	if fx.treasury and fx.treasury ~= 0 then
		G.treasury = G.treasury + fx.treasury
		table.insert(out, "Treasury " .. (fx.treasury > 0 and "+" or "") .. fx.treasury)
	end
	dial("stability", "Stability"); dial("legitimacy", "Legitimacy"); dial("people", "The people"); dial("stress", "Your stress")
	if fx.prosperity then G.prosperity = clamp(G.prosperity + fx.prosperity, 0, 100) end
	if fx.army then G.army = math.max(0, G.army + fx.army); table.insert(out, "Royal army " .. (fx.army > 0 and "+" or "") .. fx.army) end
	if fx.tags then RM.deed(fx.tags, why) end
	if fx.houses then
		for id, v in pairs(fx.houses) do
			RM.opinion(id, v, why)
			table.insert(out, RM.HOUSES[id].name .. " " .. (v > 0 and "+" or "") .. v)
		end
	end
	if fx.renown then SIM.gain_renown(fx.renown) end
	return out
end
M.apply = apply

------------------------------------------------------------------------------
-- money: what the Crown takes in and spends each season
------------------------------------------------------------------------------
local TAX = { { name = "Light", mult = 0.7, people = 3, houses = 1 }, { name = "Fair", mult = 1, people = 0, houses = 0 }, { name = "Heavy", mult = 1.4, people = -5, houses = -3 } }
M.TAX = TAX
function M.ledger()
	local G = M.G()
	local R = S.realm
	local t = TAX[G.tax]
	local inc, out = {}, {}
	local crown = math.floor(330 * t.mult * (0.6 + G.prosperity / 125))
	table.insert(inc, { "Crown lands", crown })
	local trib = 0
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		if not h.rebel and h.opinion > -40 then trib = trib + math.floor((35 + h.troops / 60) * t.mult * (h.opinion < -10 and 0.5 or 1)) end
	end
	table.insert(inc, { "Tribute of the houses", trib })
	local trade = math.floor((110 + (G.projects.harbour or 0) * 110 + (G.projects.roads or 0) * 70) * (0.7 + G.prosperity / 160))
	table.insert(inc, { "Tolls and harbour", trade })
	table.insert(out, { "The royal household and palace", 300 + (#SIM.spouses() + #RM.concubines()) * 30 + #S.player_children * 10 })
	table.insert(out, { "The royal army", math.floor(G.army / 9) })
	local upkeep = 0
	for _, d in ipairs(M.PROJECTS) do upkeep = upkeep + (G.projects[d.id] or 0) * 15 end
	if upkeep > 0 then table.insert(out, { "Upkeep of great works", upkeep }) end
	local pens = 0
	for _ in pairs(G.offices) do pens = pens + 40 end
	if pens > 0 then table.insert(out, { "Offices and pensions", pens }) end
	local net = 0
	for _, x in ipairs(inc) do net = net + x[2] end
	for _, x in ipairs(out) do net = net - x[2] end
	return inc, out, net
end

------------------------------------------------------------------------------
-- royal decrees (three a season)
------------------------------------------------------------------------------
M.PROJECTS = {
	{ id = "roads", name = "The King's Roads", cost = 500, max = 2, text = "Paved roads between the duchies. More trade; merchants and caravan-lords love it.",
		fx = { prosperity = 6, houses = { goldhaven = 6, southreach = 8 } } },
	{ id = "harbour", name = "The great harbour", cost = 600, max = 2, text = "New quays at Highcrown. More ships, more tolls - you will see them on the water.",
		fx = { prosperity = 8, houses = { goldhaven = 4 } } },
	{ id = "granaries", name = "Royal granaries", cost = 400, max = 1, text = "Grain stores in every duchy. Famine will not break the realm.",
		fx = { people = 6, stability = 4, houses = { greenvale = 8 } } },
	{ id = "cathedral", name = "The cathedral's new spire", cost = 500, max = 1, text = "The tallest spire in the realm, in the Dawn's honour.",
		fx = { legitimacy = 8, people = 4, houses = { greenvale = 6, greymere = 4 } } },
	{ id = "university", name = "A royal university", cost = 550, max = 1, text = "Scholars from four kingdoms. Learned men advise the Crown.",
		fx = { prosperity = 4, stability = 3, houses = { silverwood = 6 } } },
	{ id = "forts", name = "Border forts", cost = 500, max = 2, text = "Stone forts on every border. The Crown's armies hold better.",
		fx = { stability = 5, houses = { stonewatch = 6 } } },
	{ id = "monument", name = "A statue of yourself", cost = 800, max = 1, text = "Bronze, twelve feet high, in the grand market. People will gawk for a hundred years.",
		fx = { renown = 30, people = -2, legitimacy = 4, houses = { greenvale = -6, stonewatch = 4 } } },
}
M.DECREES = {
	{ id = "tourney", name = "Hold a royal tourney", cost = 300, text = "Knights from every duchy, banners, a crowd of thousands. You may ride in it yourself.",
		fx = { people = 6, stress = -6, renown = 8, houses = { stonewatch = 6, silverwood = 3 } } },
	{ id = "feast", name = "Give a royal feast", cost = 200, text = "Every house that is in the capital dines at your table.",
		fx = { stress = -8, stability = 3 } },
	{ id = "hunt", name = "Ride out on a royal hunt", cost = 40, text = "Hounds, horns and a day without petitions.",
		fx = { stress = -16, houses = { stonewatch = 3 } } },
	{ id = "progress", name = "A royal progress", cost = 150, text = "Tour a duchy with the whole court. The house you visit feels honoured.", pick_house = true },
	{ id = "alms", name = "Royal alms for the poor", cost = 250, text = "Bread at every chapel door, in your name.",
		fx = { people = 7, tags = { charity = 1 } } },
	{ id = "arts", name = "Patronage of the arts", cost = 200, text = "Painters, poets and musicians at court.",
		fx = { people = 3, renown = 6, houses = { silverwood = 7, goldhaven = 2 } } },
	{ id = "raise", name = "Raise the royal army (+1000 men)", cost = 400, text = "More men under the stag banner. They cost upkeep.",
		fx = { army = 1000, stability = 3, houses = { stonewatch = 4, greenvale = -3 } } },
	{ id = "disband", name = "Disband 1000 men", cost = 0, text = "Send them home to the fields. Cheaper, and weaker.",
		fx = { army = -1000, people = 2, houses = { stonewatch = -5, greenvale = 3 } } },
	{ id = "pardon", name = "A general pardon", cost = 0, text = "Open the prisons on your name-day.",
		fx = { people = 8, stability = -3, houses = { greymere = -6, greenvale = 5 } } },
	{ id = "office", name = "Grant a house a royal office", cost = 0, text = "Marshal, Treasurer, Admiral... one house rises, the rest watch.", pick_house = true },
	{ id = "betroth", name = "Betroth your child to a house", cost = 0, text = "An alliance in blood. The house will be yours for a generation.", pick_house = true, needs_child = true },
	{ id = "rest", name = "Take a season's rest", cost = 0, text = "Leave the council to itself. You need it.",
		fx = { stress = -25, stability = -2 } },
}
function M.decree_by_id(id)
	for _, d in ipairs(M.DECREES) do if d.id == id then return d end end
	for _, d in ipairs(M.PROJECTS) do if d.id == id then return d end end
end

function M.child_to_betroth()
	for _, id in ipairs(S.player_children) do
		local c = S.npcs[id]
		if c and c.alive and not c.private and (c.age or 0) >= 10 and not c.betrothed then return c end
	end
end

function M.can_decree(d)
	local G = M.G()
	if G.decrees_left <= 0 then return false, "No decrees left this season" end
	if (d.cost or 0) > G.treasury then return false, "Needs " .. d.cost .. " crowns" end
	if d.max and (G.projects[d.id] or 0) >= d.max then return false, "Already built" end
	if d.needs_child and not M.child_to_betroth() then return false, "No child of age (10+) to betroth" end
	if d.id == "disband" and G.army < 1500 then return false, "The army is already small" end
	return true
end

function M.decree(id, house)
	if not M.G() then return "", "info" end
	local G = M.G()
	local d = M.decree_by_id(id)
	local ok, why = M.can_decree(d)
	if not ok then return why, "bad" end
	G.decrees_left = G.decrees_left - 1
	G.treasury = G.treasury - (d.cost or 0)
	local fx = d.fx
	local extra = ""
	if d.max then
		G.projects[d.id] = (G.projects[d.id] or 0) + 1
		M.chronicle("Built " .. d.name:lower() .. ".")
	end
	if id == "progress" then
		fx = { legitimacy = 3, stress = 4, houses = { [house] = 14 } }
		extra = "The court rolls into " .. RM.HOUSES[house].name .. " with a hundred wagons. Every window has a face in it."
	elseif id == "office" then
		local h = {}
		for _, o in ipairs(RM.ORDER) do h[o] = (o == house) and 16 or -3 end
		fx = { houses = h, stability = 2 }
		G.offices[house] = true
		extra = RM.HOUSES[house].name .. " takes a royal office. The others count the honours."
	elseif id == "betroth" then
		local c = M.child_to_betroth()
		c.betrothed = house
		fx = { houses = { [house] = 25 }, stability = 4 }
		extra = c.first .. " is betrothed to the heir of " .. RM.HOUSES[house].name .. ". The wedding will be in a few years; the alliance is now."
		M.chronicle("Betrothed " .. c.first .. " to " .. RM.HOUSES[house].name .. ".")
	elseif id == "feast" then
		local h = {}
		for _, o in ipairs(RM.ORDER) do if RM.visiting(o) then h[o] = 8 end end
		fx = { stress = -8, stability = 3, houses = h }
	elseif id == "tourney" then
		G.tourneys = G.tourneys + 1
		M.chronicle("Held a royal tourney.")
	elseif id == "hunt" then
		G.hunts = G.hunts + 1
		if chance(0.06) then
			fx = { stress = -10 }
			SIM.state().player.hp = math.max(1, math.floor(SIM.state().player.hp * 0.5))
			extra = "Your horse throws you at a ditch. You live, bruised and laughing - the court does not laugh."
		end
	end
	local fx_lines = apply(fx, d.name)
	local text = (extra ~= "" and extra or d.text) .. (#fx_lines > 0 and ("\n\n(" .. table.concat(fx_lines, ", ") .. ")") or "")
	return text, "good"
end

function M.set_tax(i)
	local G = M.G()
	if not G then return end
	if i == G.tax then return end
	local was = G.tax
	G.tax = clamp(i, 1, 3)
	if G.tax > was then RM.deed({ tax = 1 }, "Raised the royal tax") end
end

------------------------------------------------------------------------------
-- petitions at court (two a season): every choice costs someone something
------------------------------------------------------------------------------
M.PETITIONS = {
	{ id = "border", title = "A border quarrel", text = "Greymere and Stonewatch both claim the valley of Harrowdale. Each brings a hundred-year-old map.",
		opts = { { "Give it to Greymere", { houses = { greymere = 10, stonewatch = -12 }, stability = -1 } },
			{ "Give it to Stonewatch", { houses = { stonewatch = 10, greymere = -12 }, stability = -1 } },
			{ "Make it Crown land", { treasury = 80, houses = { stonewatch = -5, greymere = -5 }, legitimacy = 2 } } } },
	{ id = "widow", title = "A widow's petition", text = "A soldier's widow from the Eastmarch asks for her husband's pension. The treasurer says there is no money for pensions.",
		opts = { { "Pay her, and every widow like her (200)", { treasury = -200, people = 7, tags = { charity = 1 } } },
			{ "Pay her alone (20)", { treasury = -20, people = 1 } },
			{ "The law is the law", { people = -4, tags = { cruel = 0.5 } } } } },
	{ id = "merchants", title = "The merchants' charter", text = "The merchant guilds of Goldhaven ask for a monopoly on wine and silk in the capital.",
		opts = { { "Grant it (they pay 300)", { treasury = 300, people = -4, houses = { goldhaven = 10, southreach = -6 } } },
			{ "Refuse: free trade", { houses = { goldhaven = -6 }, people = 3, prosperity = 2 } } } },
	{ id = "heretic", title = "The preacher", text = "A wild preacher in the market says the Dawn has abandoned the Crown. Crowds gather. The cathedral wants him silenced.",
		opts = { { "Silence him", { legitimacy = 3, people = -4, houses = { greymere = 3, greenvale = -3 } } },
			{ "Let him speak", { legitimacy = -3, people = 3, stability = -2 } },
			{ "Invite him to dinner", { stress = 4, people = 2, legitimacy = 1 } } } },
	{ id = "duel", title = "A matter of honour", text = "Two young lords - a Fairholm and an Ironhelm - want royal leave to fight a duel to the death.",
		opts = { { "Forbid it", { houses = { stonewatch = -5 }, stability = 2 } },
			{ "Allow it", { houses = { stonewatch = 4, greenvale = -6 }, stability = -2, people = 2 } },
			{ "Make them joust instead", { houses = { stonewatch = 2, greenvale = 2 }, people = 3, stress = 2 } } } },
	{ id = "sanctuary", title = "Sanctuary", text = "A noble who murdered his steward has fled to the cathedral and claims sanctuary.",
		opts = { { "Drag him out", { legitimacy = -4, people = 5, houses = { greymere = -3 } } },
			{ "Respect sanctuary", { legitimacy = 3, people = -5 } } } },
	{ id = "elves", title = "The elven envoy", text = "Aelthir's envoy asks you to forbid timber-cutting in the forests along the river.",
		opts = { { "Forbid it", { houses = { silverwood = 10, goldhaven = -4 }, prosperity = -2, treasury = -60 } },
			{ "Refuse", { houses = { silverwood = -10 }, prosperity = 2 } } } },
	{ id = "debtors", title = "The debtors' prison", text = "The debtors' prison is full. The bankers want them kept; the families want them home.",
		opts = { { "Free them; the Crown pays (300)", { treasury = -300, people = 8 } },
			{ "Free them; the debts are cancelled", { people = 9, houses = { goldhaven = -10 }, prosperity = -3 } },
			{ "Keep them", { people = -4, houses = { goldhaven = 3 } } } } },
	{ id = "knight", title = "A hero's reward", text = "A sergeant held a bridge alone against forty bandits. The people ask that he be knighted.",
		opts = { { "Knight him", { people = 5, houses = { greymere = -2 }, renown = 4 } },
			{ "A purse of gold instead (80)", { treasury = -80, people = 2 } } } },
	{ id = "orcs", title = "The orc clans", text = "Orc clans from the hills ask for land to farm in Southreach, in return for fighting in your wars.",
		opts = { { "Give them land", { army = 400, houses = { southreach = -6 }, people = -2, stability = 2 } },
			{ "Turn them away", { stability = -2 } } } },
	{ id = "witch", title = "The village witch", text = "Villagers want a herb-woman burned for a sick cow. She has cured half the village.",
		opts = { { "Pardon her", { people = -2, houses = { greenvale = 4, silverwood = 4 }, tags = { justice = 1 } } },
			{ "Let the village decide", { people = 3, tags = { cruel = 1 } } } } },
	{ id = "guild", title = "The builders' strike", text = "The masons on your projects have stopped work. They want double pay.",
		opts = { { "Pay them (200)", { treasury = -200, prosperity = 2 } },
			{ "Break the strike", { people = -6, stability = -2, prosperity = 1 } },
			{ "Meet halfway (100)", { treasury = -100, people = 1 } } } },
	{ id = "salt", title = "The salt tax", text = "The salt miners of Stonewatch say the royal salt tax is starving their families.",
		opts = { { "Cut it", { treasury = -150, houses = { stonewatch = 8 }, people = 4 } },
			{ "Keep it", { houses = { stonewatch = -5 } } } } },
	{ id = "bastard", title = "A claim of blood", text = "A young woman arrives at court claiming to be the old King's daughter by a laundress. She has a ring that might be his.",
		opts = { { "Give her a pension and a quiet house (100)", { treasury = -100, legitimacy = -1, stress = 2 } },
			{ "Have her watched", { stress = 3 } },
			{ "Proclaim her a fraud", { legitimacy = 2, people = -2 } } } },
	{ id = "fair", title = "The great fair", text = "The towns ask for a royal charter for a midsummer fair in the capital.",
		opts = { { "Grant it", { prosperity = 4, people = 3, treasury = 50 } },
			{ "Refuse", { people = -2 } } } },
	{ id = "embassy", title = "An embassy from Varrow", text = "Queen Ragna's ambassador proposes a treaty: lower tolls on northern iron, in return for lower tolls on your grain.",
		opts = { { "Sign", { prosperity = 4, houses = { stonewatch = -4, greenvale = 4 } } },
			{ "Refuse", { houses = { stonewatch = 3 } } } } },
}
function M.new_docket()
	local G = M.G()
	G.docket = {}
	local pool = {}
	for _, p in ipairs(M.PETITIONS) do if p.id ~= G.last_pet1 and p.id ~= G.last_pet2 then table.insert(pool, p) end end
	for _ = 1, 2 do
		if #pool == 0 then break end
		local i = math.random(#pool)
		table.insert(G.docket, pool[i].id)
		table.remove(pool, i)
	end
	G.last_pet1, G.last_pet2 = G.docket[1], G.docket[2]
end
function M.petition(id)
	for _, p in ipairs(M.PETITIONS) do if p.id == id then return p end end
end
function M.judge(id, k)
	if not M.G() then return "", "info" end
	local G = M.G()
	local p = M.petition(id)
	for i, x in ipairs(G.docket) do if x == id then table.remove(G.docket, i) break end end
	local o = p.opts[k]
	local fx = o[2]
	local lines = apply(fx, p.title)
	G.stress = clamp(G.stress + 2, 0, 100)
	return "\"" .. o[1] .. ".\" It is done." .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "info"
end

------------------------------------------------------------------------------
-- crises: they arrive, you choose, and next season you learn how it went
------------------------------------------------------------------------------
M.CRISES = {
	plague = { title = "Plague in Southreach", scene = "ev_funeral",
		text = "Fever in the caravanserais of Southreach. It will reach the capital by spring.",
		opts = {
			{ "Close the roads (trade suffers)", { prosperity = -6, houses = { southreach = -6, goldhaven = -4 } }, good = 0.85, win = "The fever burns out behind closed gates. Southreach curses you and lives.", lose = "It slips through anyway. The capital buries hundreds." },
			{ "Send physicians and gold (400)", { treasury = -400, houses = { southreach = 10 } }, good = 0.7, win = "Your physicians break the fever. Southreach will remember.", lose = "The physicians die with their patients. The fever spreads." },
			{ "Do nothing; pray", {}, good = 0.3, win = "The fever passes. The Dawn was kind.", lose = "The plague reaches Highcrown. The markets are empty for a season." } },
		lose_fx = { people = -10, prosperity = -10, stability = -6, stress = 12 } },
	famine = { title = "The drought", scene = "ev_famine",
		text = "No rain in Greenvale since spring. The realm's breadbasket is empty.",
		opts = {
			{ "Open the royal granaries", {}, good = 0.95, needs = "granaries", win = "The granaries feed the realm. Nobody starves.", lose = "" },
			{ "Buy grain abroad (500)", { treasury = -500 }, good = 0.8, win = "Saltcoast grain ships save the winter.", lose = "The grain arrives rotten. People go hungry." },
			{ "Ration and hope", { people = -4 }, good = 0.35, win = "A thin winter, but the realm endures.", lose = "Famine. Bread riots in three duchies." } },
		lose_fx = { people = -12, stability = -8, stress = 10, houses = { greenvale = -6 } } },
	revolt = { title = "The peasants rise", scene = "ev_raid",
		text = "Peasants in the Crownlands have burned a tax-collector's house. Thousands march on the capital with scythes.",
		opts = {
			{ "Meet them and listen", { stress = 8 }, good = 0.6, stat = "people", win = "You hear them out on the road. They go home with promises - and your name in their songs.", lose = "They jeer you off the road. The march goes on." },
			{ "Cut the tax for a year", { treasury = -350 }, good = 0.85, win = "The tax cut ends it. The treasury groans.", lose = "" },
			{ "Send the army", { people = -8, tags = { cruel = 1 } }, good = 0.9, win = "The army scatters them. There is blood in the fields and silence in the villages.", lose = "" } },
		lose_fx = { stability = -12, people = -6, stress = 12, treasury = -200 } },
	feud = { title = "Stonewatch and Greymere", scene = "ev3_muster",
		text = "Brannoc of Stonewatch and Edric of Greymere have each raised their banners. The old feud is about to become a war inside your realm.",
		opts = {
			{ "Summon both and judge between them", { stress = 6 }, good = 0.55, stat = "legitimacy", win = "They kneel, both of them, and accept your judgement. Grudgingly.", lose = "Brannoc walks out of your hall. Blood is spilled at the border." },
			{ "Back Stonewatch", { houses = { stonewatch = 15, greymere = -20 } }, good = 0.8, win = "Greymere backs down, humiliated.", lose = "" },
			{ "Back Greymere", { houses = { greymere = 15, stonewatch = -20 } }, good = 0.8, win = "Stonewatch backs down, furious.", lose = "" } },
		lose_fx = { stability = -10, houses = { stonewatch = -8, greymere = -8 }, stress = 8 } },
	varrow = { title = "Raiders from Varrow", scene = "ev_raid",
		text = "Varrow's border lords are raiding the north. Queen Ragna says they act without her leave. Nobody believes her.",
		opts = {
			{ "March the royal army north", { stress = 6 }, good = 0.6, army = true, win = "Your army burns their camps. The raids stop.", lose = "A hard, inconclusive season in the snow." },
			{ "Pay Ragna to control her lords (300)", { treasury = -300 }, good = 0.85, win = "The raids stop. Ragna is a businesswoman.", lose = "" },
			{ "Fortify and wait", { treasury = -150 }, good = 0.5, needs_bonus = "forts", win = "They break their teeth on your forts.", lose = "The raids go on. Villages burn." } },
		lose_fx = { stability = -6, people = -6, houses = { stonewatch = -4, greymere = -4 } } },
	assassin = { title = "A knife in the dark", scene = "ev3_arrest",
		text = "Your spymaster has caught a servant with a vial of poison meant for your cup. Someone in a great house paid him.",
		opts = {
			{ "Torture the name out of him", { tags = { cruel = 1 }, stress = 6 }, good = 0.75, win = "He names the house. You know your enemy now - and so does the realm.", lose = "He dies without talking." },
			{ "Double your guard", { treasury = -150, stress = 4 }, good = 0.9, win = "No second attempt comes.", lose = "" },
			{ "Make a show of mercy", { people = 4 }, good = 0.45, win = "Your mercy shames whoever sent him.", lose = "A second assassin nearly succeeds." } },
		lose_fx = { stress = 20, stability = -5 } },
	flood = { title = "The river floods", scene = "ev_famine",
		text = "The spring melt has burst the river. The lower town of Highcrown is under water.",
		opts = {
			{ "Rebuild at the Crown's cost (350)", { treasury = -350, people = 8 }, good = 1, win = "The lower town is rebuilt better than before.", lose = "" },
			{ "Leave it to the guilds", { people = -6 }, good = 0.5, win = "The guilds manage, slowly.", lose = "The lower town rots. Disease follows." } },
		lose_fx = { people = -6, prosperity = -6 } },
	rebel = { title = "Rebellion", scene = "ev3_muster", rebel = true,
		text = "A great house has broken its oath and raised its banners against you.",
		opts = {
			{ "Crush them with the royal army", { stress = 10 }, good = 0.65, army = true, win = "The rebel host breaks at the first charge. Their duke kneels in the mud.", lose = "The rebels hold. The war will go on." },
			{ "Offer terms and an office", { treasury = -200 }, good = 0.55, win = "They take your terms. Peace, for now.", lose = "Your herald comes back without his horse." },
			{ "Turn the other houses against them", { stress = 6 }, good = 0.5, stat = "stability", win = "Their neighbours close in. The rebellion starves.", lose = "No house will move against them." } },
		lose_fx = { stability = -12, legitimacy = -6, stress = 12 } },
}
M.CRISIS_ORDER = { "plague", "famine", "revolt", "feud", "varrow", "assassin", "flood" }

function M.crisis_def(c) return M.CRISES[c.id] end
function M.crisis_choose(k)
	if not M.G() then return "", "info" end
	local G = M.G()
	local c = G.crisis
	local def = M.CRISES[c.id]
	local o = def.opts[k]
	if o.needs and (G.projects[o.needs] or 0) == 0 then return "You have no " .. o.needs .. " to open.", "bad" end
	c.choice = k
	local lines = apply(o[2], def.title)
	return "Your orders go out." .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "info"
end
-- next season: how did it go?
local function crisis_resolve(lines)
	local G = M.G()
	local c = G.crisis
	if not c then return end
	local def = M.CRISES[c.id]
	local k = c.choice or (#def.opts)      -- ignoring a crisis is the worst answer
	local o = def.opts[k]
	local p = o.good
	if o.stat then p = p + (G[o.stat] - 50) / 150 end
	if o.army then p = p + (G.army - 3000) / 10000 end
	if o.needs_bonus and (G.projects[o.needs_bonus] or 0) > 0 then p = p + 0.3 end
	local won = chance(clamp(p, 0.05, 0.98))
	if won then
		table.insert(lines, { t = def.title .. ": " .. o.win, k = "good" })
		apply({ stability = 3, stress = -4 }, def.title)
		if def.rebel and c.house then S.realm.houses[c.house].rebel = nil; RM.opinion(c.house, 15, "Defeated and forgiven") end
		M.chronicle(def.title .. " - weathered.")
		G.crisis = nil
	else
		table.insert(lines, { t = def.title .. ": " .. (o.lose ~= "" and o.lose or "It goes badly."), k = "bad" })
		apply(def.lose_fx, def.title)
		c.rounds = (c.rounds or 1) + 1
		if c.rounds > 2 then
			G.crisis = nil
			M.chronicle(def.title .. " - a hard time.")
		else
			c.choice = nil      -- it goes on: choose again
		end
	end
end

------------------------------------------------------------------------------
-- the season's turn while you rule
------------------------------------------------------------------------------
function M.season()
	local lines = {}
	local G = M.G()
	if not G then return lines end
	G.seasons = G.seasons + 1
	G.decrees_left = 3
	local R = S.realm
	-- money
	local inc, out, net = M.ledger()
	G.treasury = G.treasury + net
	table.insert(lines, { t = "Royal treasury " .. (net >= 0 and "+" or "") .. net .. " (now " .. G.treasury .. ").", k = net >= 0 and "coin" or "bad" })
	local t = TAX[G.tax]
	if t.people ~= 0 then G.people = clamp(G.people + t.people, 0, 100) end
	if t.houses ~= 0 then for _, id in ipairs(RM.ORDER) do RM.opinion(id, t.houses, nil) end end
	if G.treasury < 0 then
		G.stability = clamp(G.stability - 6, 0, 100); G.stress = clamp(G.stress + 8, 0, 100)
		table.insert(lines, { t = "The Crown is in debt. Unpaid soldiers grumble; creditors circle.", k = "bad" })
	end
	-- the crisis in hand
	crisis_resolve(lines)
	-- a house that hates you may rise
	if not G.crisis then
		for _, id in ipairs(RM.ORDER) do
			local h = R.houses[id]
			if not G.crisis and h.opinion <= -45 and not h.rebel and chance(0.3) then
				h.rebel = true
				G.crisis = { id = "rebel", house = id }
				table.insert(lines, { t = RM.HOUSES[id].name .. " rises in rebellion!", k = "bad" })
			end
		end
	end
	-- or something else goes wrong (less often when the realm is steady)
	if not G.crisis and chance(0.22 + (100 - G.stability) / 400) then
		local id = pick(M.CRISIS_ORDER)
		if id == "famine" and (G.projects.granaries or 0) > 0 and chance(0.5) then id = "flood" end
		G.crisis = { id = id }
		table.insert(lines, { t = "A crisis: " .. M.CRISES[id].title .. ".", k = "bad" })
	end
	-- dials settle toward what you have built
	local avg = 0
	for _, id in ipairs(RM.ORDER) do avg = avg + R.houses[id].opinion end
	avg = avg / #RM.ORDER
	local restless = 0
	for _, id in ipairs(RM.ORDER) do if R.houses[id].opinion < -20 then restless = restless + 1 end end
	G.stability = clamp(G.stability - 2 - restless + (avg > 35 and 1 or (avg < 0 and -2 or 0)) + (G.people > 65 and 1 or (G.people < 30 and -3 or 0)), 0, 100)
	-- the houses have short memories for favours and long ones for slights
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		if h.opinion > 25 then h.opinion = h.opinion - 2 end
	end

	-- the dials drift back toward what the realm really is: favours fade, foundations last
	local built = 0
	for _, d in ipairs(M.PROJECTS) do built = built + (G.projects[d.id] or 0) end
	local years = math.floor(G.seasons / 4)
	local legit_base = math.min(95, (LEGIT[G.how] or 50) + years * 3 + ((G.projects.cathedral or 0) * 6))
	local pros_base = math.min(95, 38 + built * 5 + math.floor(G.stability / 8))
	local function drift(key, target, rate) G[key] = clamp(G[key] + math.floor((target - G[key]) * rate + (target > G[key] and 0.5 or -0.5)), 0, 100) end
	drift("legitimacy", legit_base, 0.12)
	drift("prosperity", pros_base, 0.15)
	drift("people", 48 + (G.projects.granaries or 0) * 5, 0.12)
	G.prosperity = clamp(G.prosperity - (G.crisis and 2 or 0), 0, 100)
	-- ruling wears on you every season; crises and debt wear faster
	G.stress = clamp(G.stress + 4 + (G.crisis and 6 or 0) + (G.treasury < 0 and 4 or 0) + #SIM.spouses() + math.floor(#RM.concubines() / 2), 0, 100)
	if G.stress >= 80 then
		local p = S.player
		p.condition = clamp(p.condition - 25, 0, 100)
		table.insert(lines, { t = "You sleep three hours a night. Your hands shake at council. (Stress " .. G.stress .. ")", k = "bad" })
		if G.stress >= 100 and chance(0.4) then
			G.stress = 60
			p.hp = math.max(1, math.floor(p.hp * 0.4))
			table.insert(lines, { t = "You collapse at the council table. For a week the realm runs itself.", k = "bad" })
			G.stability = clamp(G.stability - 8, 0, 100)
		end
	end
	-- the people's patience
	if G.people < 20 and not G.crisis and chance(0.4) then G.crisis = { id = "revolt" }; table.insert(lines, { t = "The commons have had enough.", k = "bad" }) end
	-- the Chancellor serves at the Queen's pleasure
	if G.how == "chancellor" then
		local q = IN.by_role("queen")
		if q and q.alive and q.affection < 15 then table.insert(R.events, { kind = "ending", id = "revoked" }) end
	end
	-- each fourth year, the chronicle
	if G.seasons % 16 == 0 then table.insert(R.events, { kind = "chronicle" }) end
	M.new_docket()
	return lines
end

-- a few words on how the reign is going
function M.verdict()
	local G = M.G()
	local score = G.stability + G.people + G.legitimacy + G.prosperity - G.stress
	if score >= 285 then return "A golden age. They will name a century after you." end
	if score >= 210 then return "A good reign: firm, fair, and mostly solvent." end
	if score >= 130 then return "A troubled reign, but the realm still stands." end
	return "A dark time. Men speak your name quietly, and not kindly."
end

return M
