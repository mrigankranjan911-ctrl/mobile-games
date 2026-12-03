-- The reign: being King (or the Chancellor who rules for the Queen) is a phase you play.
-- Each season: the exchequer, the grain stores and the levies come in and go out, three royal
-- decrees, two petitions at court, troubles in the duchies, and sometimes a crisis that lasts
-- more than a season. You draw a salary into your own purse and spend it on feasts and tourneys.
-- What you build changes the capital you walk through.
local M = {}
local S, SIM, RM, IN

local HB = require("game.hcbuild")
function M.bind(state, simmod, realm, inmod) S, SIM, RM, IN = state, simmod, realm, inmod; HB.bind(state, simmod, M, realm) end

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
		chronicle = {}, prosperity = 50, offices = {}, tourneys = 0, hunts = 0, crowned_age = SIM.player_age(),
	}
	M.fill(R.reign)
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
	M.chronicle("Took the throne at the age of " .. R.reign.crowned_age .. ".")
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
-- 1.1: the realm's business. Two purses: the state exchequer (taxes, dues, trade, the
-- grain stores and the levies) and your own purse (your coin), into which the exchequer
-- pays you a salary. Highcrown lives on trade. Each duchy owes dues. Troubles break out
-- in the duchies; great works take a year to build and last for ever.
------------------------------------------------------------------------------
local TAX = { { name = "Light", mult = 0.8, people = 3, houses = 1 }, { name = "Fair", mult = 1, people = 0, houses = 0 }, { name = "Heavy", mult = 1.3, people = -5, houses = -3 } }
M.TAX = TAX
M.SALARY = { { name = "Modest", v = 100, text = "The people like a frugal king." }, { name = "Fitting", v = 200, text = "What a king is expected to take." },
	{ name = "Lavish", v = 350, text = "Your purse fills; the people and the houses grumble." } }

-- new fields for a reign (and for a reign from a 1.0 save)
function M.fill(G)
	G = G or M.G()
	if not G then return end
	G.projects = G.projects or {}
	G.grain = G.grain or 500
	G.city = G.city or { market = 1, harbour = 1 + math.min(2, G.projects.harbour or 0), warehouses = 0, guildhall = 0, farms = 1 }
	G.np = G.np or {}
	local OLD = { roads = "roads", granaries = "granary", university = "university", forts = "watchtowers" }
	for old, new in pairs(OLD) do if (G.projects[old] or 0) > 0 and not G.np[new] then G.np[new] = { done = true } end end
	G.troubles = G.troubles or {}
	G.captives = G.captives or {}
	G.salary = G.salary or 2
	G.personal = G.personal or {}
	G.solved = G.solved or 0
	if G.decrees_left > 3 + HB.decree_bonus() then G.decrees_left = 3 + HB.decree_bonus() end
	HB.H()
	return G
end

------------------------------------------------------------------------------
-- great works of the realm: a year (four seasons) to build, permanent effects
------------------------------------------------------------------------------
M.WORKS = {
	{ id = "roads", name = "The King's Roads", icon = "np_road", cost = 600, gives = "Trade +12%. Bandits strike half as often. Levies cost 5% less to keep.", houses = { southreach = 6, goldhaven = 4 } },
	{ id = "resthouses", name = "Royal rest houses", icon = "np_resthouse", cost = 350, gives = "Safe beds on every road. Trade +5%, the people +4.", houses = { greenvale = 3 } },
	{ id = "watchtowers", name = "Watchtowers on the roads", icon = "np_watchtower", cost = 450, gives = "Troubles a third less likely. Forces you send +10% to win.", houses = { stonewatch = 4 } },
	{ id = "bridges", name = "Stone bridges", icon = "np_bridge", cost = 500, gives = "Trade +8%. The army marches faster: levies cost 10% less.", houses = { greymere = 3 } },
	{ id = "lighthouses", name = "Lighthouses on the coast", icon = "np_lighthouse", cost = 450, gives = "Pirates and sea raiders half as often. Sea trade +10%.", houses = { goldhaven = 6, greymere = 4 } },
	{ id = "granary", name = "Royal granaries", icon = "np_granary", cost = 400, gives = "The grain store doubles. Famine cannot break the realm. The people +4.", houses = { greenvale = 6 } },
	{ id = "post", name = "Royal post riders", icon = "np_post", cost = 300, gives = "Word of trouble travels fast: forces you send +10% to win. Stability +3." },
	-- (1.4: the mint, the houses of healing and the university are Highcrown's own buildings now - see hcbuild)
	{ id = "barracks", name = "Royal barracks", icon = "np_barracks", cost = 500, gives = "Levies cost 20% less to keep. Forces you send +5% to win.", houses = { stonewatch = 6 } },
	{ id = "walls", name = "New walls for Highcrown", icon = "np_walls", cost = 600, gives = "Stability +5. Rebels need far more men to beat you." },
}
M.WORK_SEASONS, M.MAX_BUILDING = 4, 2
function M.work(id) for _, w in ipairs(M.WORKS) do if w.id == id then return w end end end
function M.built(id)
	local G = M.G()
	if not G then return false end
	if G.np and G.np[id] and G.np[id].done then return true end
	return false
end
function M.building()
	local out = {}
	for _, w in ipairs(M.WORKS) do local x = M.G().np[w.id]; if x and not x.done then table.insert(out, w) end end
	return out
end
function M.can_work(w)
	local G = M.G()
	if G.np[w.id] then return false, G.np[w.id].done and "Built" or ("Building: " .. G.np[w.id].left .. " seasons left") end
	if G.decrees_left <= 0 then return false, "No decrees left this season" end
	if #M.building() >= M.MAX_BUILDING then return false, "Two works are already being built" end
	if G.treasury < w.cost then return false, "Needs " .. w.cost .. " crowns in the exchequer" end
	return true
end
function M.start_work(id)
	if not M.G() then return "", "info" end
	local G, w = M.G(), M.work(id)
	local ok, why = M.can_work(w)
	if not ok then return why, "bad" end
	G.decrees_left = G.decrees_left - 1
	G.treasury = G.treasury - w.cost
	G.np[id] = { left = M.WORK_SEASONS }
	return "The masons break ground. " .. w.name .. " will be finished in a year.\n\n(" .. w.gives .. ")", "good"
end
local function works_tick(lines)
	local G = M.G()
	for _, w in ipairs(M.WORKS) do
		local x = G.np[w.id]
		if x and not x.done then
			x.left = x.left - 1
			if x.left <= 0 then
				G.np[w.id] = { done = true }
				local fx = { houses = w.houses }
				if w.id == "resthouses" or w.id == "granary" then fx.people = 4 end
				if w.id == "hospitals" then fx.people = 5 end
				if w.id == "post" then fx.stability = 3 end
				if w.id == "walls" then fx.stability = 5 end
				if w.id == "university" then fx.prosperity = 6; fx.legitimacy = 4 end
				M.apply(fx, w.name)
				M.chronicle("Built " .. w.name .. ".")
				table.insert(lines, { t = w.name .. " is finished. " .. w.gives, k = "level" })
			end
		end
	end
end

------------------------------------------------------------------------------
-- Highcrown: a trading city with a council of its own
------------------------------------------------------------------------------
M.CITY = {
	{ id = "market", name = "The market halls", base = 40, text = "Covered halls for the grand market. Trade." },
	{ id = "harbour", name = "The caravan yards", base = 50, text = "Yards, stables and bonded sheds for the caravans. Trade from every road - and more wagons in the streets." },
	{ id = "warehouses", name = "Bonded warehouses", base = 25, text = "Goods stored under the Crown's seal. Trade." },
	{ id = "guildhall", name = "The guildhall", base = 25, text = "The guilds meet, fix prices and pay the Crown for the privilege. Trade." },
	{ id = "farms", name = "The Crown farms", text = "Fields and orchards around the city. Grain and rents." },
}
M.CITY_MAX = 3
function M.city_cost(id) return 250 * ((M.G().city[id] or 0) + 1) end
function M.can_improve(id)
	local G = M.G()
	if (G.city[id] or 0) >= M.CITY_MAX then return false, "Finished" end
	if G.decrees_left <= 0 then return false, "No decrees left this season" end
	if G.treasury < M.city_cost(id) then return false, "Needs " .. M.city_cost(id) .. " crowns" end
	return true
end
function M.improve(id)
	if not M.G() then return "", "info" end
	local G = M.G()
	local ok, why = M.can_improve(id)
	if not ok then return why, "bad" end
	G.treasury = G.treasury - M.city_cost(id)
	G.decrees_left = G.decrees_left - 1
	G.city[id] = (G.city[id] or 0) + 1
	G.prosperity = clamp(G.prosperity + 2, 0, 100)
	local def
	for _, c in ipairs(M.CITY) do if c.id == id then def = c end end
	return def.name .. " are enlarged. (Level " .. G.city[id] .. " of " .. M.CITY_MAX .. ")", "good"
end
function M.trade_bonus()
	local b = 0
	if M.built("roads") then b = b + 0.12 end
	if M.built("resthouses") then b = b + 0.05 end
	if M.built("bridges") then b = b + 0.08 end
	if M.built("lighthouses") then b = b + 0.05 end
	return b
end
function M.ships() return math.max(0, (M.G().city.harbour or 1) - 1) end

------------------------------------------------------------------------------
-- the duchies' dues: a baseline of gold, grain and men. Angry dukes pay it, slowly;
-- happy ones pay it and a good deal more.
------------------------------------------------------------------------------
local DUE = { gold = 50, grain = 30, men = 60 }
function M.trouble_in(id)
	for _, t in ipairs(M.G().troubles) do if t.house == id then return t end end
end
function M.dues(id)
	local G = M.G()
	local h = S.realm.houses[id]
	if h.rebel or h.seceded then return { gold = 0, grain = 0, men = 0, mood = h.seceded and "seceded" or "in rebellion" } end
	local size = clamp(RM.HOUSES[id].troops / 1400, 0.7, 1.5)
	local op, mood, mult = h.opinion
	if op < -20 then mood, mult = "grudging", 0.85
	elseif op < 10 then mood, mult = "the baseline", 1
	elseif op < 40 then mood, mult = "generous", 1 + (op - 10) / 60
	else mood, mult = "lavish", 1.5 + math.min(0.3, (op - 40) / 100) end
	if M.trouble_in(id) then mult = mult * 0.6; mood = mood .. ", troubled" end
	if h.dues_cut and S.week < h.dues_cut then mult = mult * 0.5 end
	local tm = TAX[G.tax].mult
	return { gold = math.floor(DUE.gold * size * mult * tm), grain = math.floor(DUE.grain * size * mult), men = math.floor(DUE.men * size * mult), mood = mood }
end

------------------------------------------------------------------------------
-- the ledger: the exchequer's season, and the grain and levies beside it
------------------------------------------------------------------------------
function M.levy_cost_mult()
	local m = 1
	if M.built("barracks") then m = m - 0.2 end
	if M.built("bridges") then m = m - 0.1 end
	if M.built("roads") then m = m - 0.05 end
	return m
end
function M.grain_cap() return M.built("granary") and 1600 or 800 end
function M.ledger()
	local G = M.G()
	M.fill(G)
	local t = TAX[G.tax]
	local inc, out = {}, {}
	local pf = 0.75 + G.prosperity / 220
	table.insert(inc, { "Crown lands and farms", math.floor((240 + 40 * (G.city.farms or 0)) * t.mult * pf) })
	local trade = 0
	for _, c in ipairs(M.CITY) do if c.base then trade = trade + c.base * (G.city[c.id] or 0) end end
	trade = math.floor(trade * pf * (1 + M.trade_bonus()) * (0.85 + 0.15 * G.tax))
	table.insert(inc, { "Highcrown's trade and tolls", trade })
	local gold, grain, men = 0, 0, 0
	for _, id in ipairs(RM.ORDER) do local d = M.dues(id); gold = gold + d.gold; grain = grain + d.grain; men = men + d.men end
	table.insert(inc, { "Dues of the six duchies", gold })
	local east = SIM.province.steward_rents()
	if east > 0 then table.insert(inc, { "The Eastmarch's rents (your steward)", east }) end
	if M.built("mint") then
		local sum = 0
		for _, x in ipairs(inc) do sum = sum + x[2] end
		table.insert(inc, { "The royal mint", math.floor(sum * 0.08) })
	end
	-- 1.4.1: the palace itself (it grows dearer as you rebuild it) and the people who live in it, apart
	local pl = HB.level("palace")
	table.insert(out, { "The palace, its guards and servants", 140 + (pl - 1) * 30 + (HB.built("golden_palace") and 60 or 0) })
	local hh = (#SIM.spouses() + #RM.concubines()) * 20 + #S.player_children * 8 + #G.captives * 8
	if hh > 0 then table.insert(out, { "Your household (wives, children)", hh }) end
	table.insert(out, { "The royal army's pay", math.floor(G.army / 10 * M.levy_cost_mult()) })
	table.insert(out, { "Your salary (to your own purse)", M.SALARY[G.salary].v })
	local upkeep = 0
	for _ in pairs(G.np) do upkeep = upkeep + 10 end
	-- the market, the caravan yards and the guildhall are city buildings now (counted in HB.count)
	upkeep = upkeep + ((G.city.warehouses or 0) + (G.city.farms or 0)) * 10
	upkeep = upkeep + HB.count() * 8
	if upkeep > 0 then table.insert(out, { "Upkeep of the city and the great works", upkeep }) end
	local pens = 0
	for _ in pairs(G.offices) do pens = pens + 40 end
	if pens > 0 then table.insert(out, { "Offices and pensions", pens }) end
	local rents = HB.rents()
	if rents > 0 then table.insert(inc, #inc, { "Rents of the new quarters", rents }) end
	local net = 0
	for _, x in ipairs(inc) do net = net + x[2] end
	for _, x in ipairs(out) do net = net - x[2] end
	-- grain and men
	local g_in = 40 + 60 * (G.city.farms or 0) + grain
	local g_out = 90 + math.floor(G.army / 40)
	return inc, out, net, { grain_in = g_in, grain_out = g_out, men_in = men, dues_grain = grain }
end

------------------------------------------------------------------------------
-- royal decrees (three a season)
------------------------------------------------------------------------------
M.PROJECTS = {
	{ id = "cathedral", name = "The cathedral's new spire", cost = 500, max = 1, text = "The tallest spire in the realm, in the Dawn's honour.",
		fx = { legitimacy = 8, people = 4, houses = { greenvale = 6, greymere = 4 } } },
	{ id = "monument", name = "A statue of yourself", cost = 800, max = 1, text = "Bronze, twelve feet high, in the grand market. People will gawk for a hundred years.",
		fx = { renown = 30, people = -2, legitimacy = 4, houses = { greenvale = -6, stonewatch = 4 } } },
}
M.DECREES = {
	{ id = "progress", name = "A royal progress", cost = 150, text = "Tour a duchy with the whole court. The house you visit feels honoured.", pick_house = true },
	{ id = "alms", name = "Royal alms for the poor", cost = 250, text = "Bread at every chapel door, in your name.",
		fx = { people = 7, tags = { charity = 1 } } },
	{ id = "arts", name = "Patronage of the arts", cost = 200, text = "Painters, poets and musicians at court.",
		fx = { people = 3, renown = 6, houses = { silverwood = 7, goldhaven = 2 } } },
	{ id = "raise", name = "Raise the royal army (+1000 men)", cost = 400, text = "More men under the stag banner. They cost upkeep.",
		fx = { army = 1000, stability = 3, houses = { stonewatch = 4, greenvale = -3 } } },
	{ id = "disband", name = "Disband 1000 men", cost = 0, text = "Send them home to the fields. Cheaper, and weaker.",
		fx = { army = -1000, people = 2, houses = { stonewatch = -5, greenvale = 3 } } },
	{ id = "buy_grain", name = "Buy grain from the Saltcoast (300)", cost = 300, text = "Two hundred and fifty wagonloads of grain for the royal stores.", grain = 250 },
	{ id = "pardon", name = "A general pardon", cost = 0, text = "Open the prisons on your name-day.",
		fx = { people = 8, stability = -3, houses = { greymere = -6, greenvale = 5 } } },
	{ id = "office", name = "Grant a house a royal office", cost = 0, text = "Marshal, Treasurer, Admiral... one house rises, the rest watch.", pick_house = true },
	{ id = "betroth", name = "Betroth your child to a house", cost = 0, text = "An alliance in blood. The house will be yours for a generation.", pick_house = true, needs_child = true },
	{ id = "reconquer", name = "Bring back a house that left the realm", cost = 300, text = "March the royal army on a duchy that has seceded.", pick_house = true, needs_seceded = true },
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
function M.seceded()
	local out = {}
	for _, id in ipairs(RM.ORDER) do if S.realm.houses[id].seceded then table.insert(out, id) end end
	return out
end

function M.can_decree(d)
	local G = M.G()
	if G.decrees_left <= 0 then return false, "No decrees left this season" end
	if (d.cost or 0) > G.treasury then return false, "Needs " .. d.cost .. " crowns" end
	if d.max and (G.projects[d.id] or 0) >= d.max then return false, "Already built" end
	if d.needs_child and not M.child_to_betroth() then return false, "No child of age (10+) to betroth" end
	if d.needs_seceded and #M.seceded() == 0 then return false, "Every house is still in the realm" end
	if d.id == "disband" and G.army < 1500 then return false, "The army is already small" end
	if d.grain and G.grain >= M.grain_cap() then return false, "The stores are full" end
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
	elseif id == "buy_grain" then
		G.grain = math.min(M.grain_cap(), G.grain + d.grain)
		extra = "The grain barges come up the river. The royal stores hold " .. G.grain .. "."
	elseif id == "reconquer" then
		local h = S.realm.houses[house]
		if not h.seceded then G.decrees_left = G.decrees_left + 1; G.treasury = G.treasury + d.cost; return RM.HOUSES[house].name .. " has not left the realm.", "info" end
		local p = clamp(0.3 + (G.army - RM.HOUSES[house].troops * 1.5) / 6000 + (M.built("barracks") and 0.1 or 0), 0.1, 0.9)
		if chance(p) then
			h.seceded = nil; h.angry = 0; h.opinion = math.max(h.opinion, -20)
			fx = { legitimacy = 6, stability = 6, army = -math.floor(G.army * 0.1), stress = 4 }
			extra = "The royal army marches into " .. RM.HOUSES[house].name .. ". Its duke kneels and swears again. The realm is whole."
			M.chronicle("Brought " .. RM.HOUSES[house].name .. " back into the realm.")
		else
			fx = { army = -math.floor(G.army * 0.2), stability = -4, stress = 8 }
			extra = "The campaign fails in the mud. " .. RM.HOUSES[house].name .. " stays its own master. (Chance was " .. math.floor(p * 100) .. "%)"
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
function M.set_salary(i)
	local G = M.G()
	if G then G.salary = clamp(i, 1, 3) end
end

------------------------------------------------------------------------------
-- out of your own purse: feasts, tourneys, hunts and public weddings (once a season each)
------------------------------------------------------------------------------
M.PERSONAL = {
	{ id = "feast", name = "Give a royal feast", cost = 150, scene = "ev_royal_ball", text = "The great houses and the friendly courts ride in and dine at your table.",
		fx = { stress = -8, stability = 2, renown = 3 } },
	{ id = "tourney", name = "Hold a royal tourney", cost = 250, scene = "ev_tourney", text = "Knights from every duchy, banners, a crowd of thousands. You may ride in it yourself.",
		fx = { people = 6, stress = -6, renown = 8, houses = { stonewatch = 6, silverwood = 3 } } },
	{ id = "hunt", name = "Ride out on a royal hunt", cost = 30, scene = "ev3_hunt", text = "Hounds, horns and a day without petitions.",
		fx = { stress = -14, houses = { stonewatch = 3 } } },
	{ id = "wedding", name = "A public royal wedding", cost = 400, scene = "ev3_betrothal", text = "Bells, a procession through Highcrown and wine in the fountains for your newest wife.",
		needs_bride = true },
}
function M.bride()
	for _, n in ipairs(S.npcs) do
		if n.alive and n.status == "spouse" and n.wed_reign and not n.public_wed then return n end
	end
end
function M.can_personal(e)
	local G = M.G()
	if G.personal[e.id] == G.seasons then return false, "Once a season" end
	if S.coin < e.cost then return false, "Needs " .. e.cost .. " coin in your own purse" end
	if e.needs_bride and not M.bride() then return false, "No new wife to celebrate (marry while you reign)" end
	return true
end
function M.personal(id)
	if not M.G() then return "", "info" end
	local G = M.G()
	local e
	for _, x in ipairs(M.PERSONAL) do if x.id == id then e = x end end
	local ok, why = M.can_personal(e)
	if not ok then return why, "bad" end
	S.coin = S.coin - e.cost
	G.personal[id] = G.seasons
	local fx, extra = e.fx, e.text
	-- 1.4.1: the great houses and the friendly kingdoms ride in for it and stay a few weeks
	local came = {}
	if id == "feast" or id == "tourney" or id == "wedding" then came = RM.send_guests() end
	local function guests()
		if #came == 0 then return "" end
		return "\n\nGuests at court for the rest of the season: " .. table.concat(came, ", ") .. "."
	end
	if id == "feast" then
		local h = {}
		for _, o in ipairs(RM.ORDER) do if RM.visiting(o) then h[o] = 8 end end
		fx = { stress = -8, stability = 2, renown = 3, houses = h }
		extra = extra .. guests()
	elseif id == "tourney" then
		G.tourneys = (G.tourneys or 0) + 1
		M.chronicle("Held a royal tourney.")
		local h = {}
		for k, v in pairs(e.fx.houses) do h[k] = v end
		for _, o in ipairs(RM.ORDER) do if RM.visiting(o) then h[o] = (h[o] or 0) + 3 end end
		fx = { people = e.fx.people, stress = e.fx.stress, renown = e.fx.renown, houses = h }
		extra = extra .. guests()
	elseif id == "hunt" then
		G.hunts = (G.hunts or 0) + 1
		if chance(0.06) then
			fx = { stress = -10 }
			S.player.hp = math.max(1, math.floor(S.player.hp * 0.5))
			extra = "Your horse throws you at a ditch. You live, bruised and laughing - the court does not laugh."
		end
	elseif id == "wedding" then
		local n = M.bride()
		n.public_wed = true
		SIM.add_affection(n, 12)
		local h = {}
		if n.duchy then h[n.duchy] = 10 end
		fx = { people = 8, legitimacy = 4, renown = 6, houses = h }
		extra = "All Highcrown turns out for " .. n.first .. ". Rose petals from every window, wine in the fountains, and a kiss on the cathedral steps the city will talk about for a year." .. guests()
		M.chronicle("Wed " .. n.first .. " before the whole city.")
	end
	local lines = apply(fx, e.name)
	return extra .. " (-" .. e.cost .. " coin from your purse)" .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "good"
end

------------------------------------------------------------------------------
-- the duchies' own feasts and tourneys: go, and they will remember it
------------------------------------------------------------------------------
function M.fetes_tick(lines)
	local R = S.realm
	if not R then return end
	R.fetes = R.fetes or {}
	for id, f in pairs(R.fetes) do if S.week > f["until"] then R.fetes[id] = nil end end
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		if not R.fetes[id] and not h.rebel and not h.seceded and h.opinion > -10 and chance(0.08) then
			local kind = chance(0.5) and "tourney" or "feast"
			R.fetes[id] = { kind = kind, ["until"] = S.week + 12 }
			table.insert(lines, { t = RM.HOUSES[id].name .. " holds a " .. (kind == "tourney" and "tourney" or "great feast") .. " this season. You are invited (travel there).", k = "info" })
		end
	end
end
function M.fete(city)
	local R = S.realm
	return R and R.fetes and R.fetes[city]
end
function M.attend_feast(city)
	local f = M.fete(city)
	if not f or f.done then return "The tables have been cleared.", "info" end
	f.done = true
	RM.opinion(city, 8, "You came to their feast")
	local warmed = {}
	for _, n in ipairs(SIM.people_at("castle")) do
		if n.met and SIM.compatible(n) then SIM.add_affection(n, 3); n.attraction = math.min(100, n.attraction + 3); table.insert(warmed, n.first) end
	end
	SIM.gain_renown(2)
	if M.G() then M.G().stress = clamp(M.G().stress - 6, 0, 100) end
	return "Roast swan, a hundred candles and dancing until the small hours. Your host is delighted you came." ..
		(#warmed > 0 and ("\n\n" .. table.concat(warmed, ", ") .. " danced with you.") or "") .. "\n\n(" .. RM.HOUSES[city].name .. " +8)", "love"
end

------------------------------------------------------------------------------
-- troubles in the duchies: ride out yourself, send a force, or leave it to the duke
------------------------------------------------------------------------------
M.TROUBLE_ORDER = { "coven", "pirates", "bandits", "usurper", "invaders", "vampires", "orcs", "cult", "raiders", "wolves" }
local INLAND = { greenvale = true, stonewatch = true, silverwood = true, southreach = true }
local SEA = { goldhaven = true, greymere = true }
M.TROUBLES = {
	coven = { name = "A witches' coven", short = "witches", icon = "ti_witch", scene = "tr_coven", where = INLAND, foe = "witch",
		text = "A coven meets in the deep woods. Cattle sicken, a child is missing, and the duke's own priest won't go near the place.",
		f = { p = "p118", first = "Morwenna", house = "of the Hollow Oak", prof = "Witch of the Hollow Oak", age = 34 },
		m = { p = "p119", first = "Corvin", house = "of the Hollow Oak", prof = "Warlock of the Hollow Oak", age = 41 } },
	pirates = { name = "Pirates on the coast", short = "pirates", icon = "ti_pirate", scene = "tr_pirates", where = SEA, foe = "mercenary",
		text = "Black-sailed ships raid the fishing towns. Merchants won't sail without an escort, and the duke's fleet is in harbour, afraid.",
		f = { p = "p120", first = "Bess", house = "Harrow", prof = "Pirate captain", age = 33 },
		m = { p = "p121", first = "Rafe", house = "Saltmarsh", prof = "Corsair captain", age = 38 } },
	bandits = { name = "Bandits on the roads", short = "bandits", icon = "ti_bandit", scene = "tr_bandits", foe = "bandit",
		text = "An outlaw band holds the forest road. Caravans are robbed, tax wagons vanish, and the peasants half admire them.",
		f = { p = "p122", first = "Maud", house = "of the Greenwood", prof = "Bandit queen", age = 29 },
		m = { p = "p123", first = "Jack", house = "Ashby", prof = "Outlaw captain", age = 32 } },
	usurper = { name = "A usurper", short = "usurper", icon = "ti_usurper", scene = "tr_usurper", foe = "deserter",
		text = "A cousin of the ducal family claims the seat, with forged letters and three hundred hired swords. Half the duchy's knights are waiting to see who wins.",
		f = { p = "p124", first = "Ottilie", house = "Brand", prof = "Pretender to the duchy", age = 31 },
		m = { p = "p125", first = "Gaspard", house = "Brand", prof = "Pretender to the duchy", age = 36 } },
	invaders = { name = "Sea raiders from the north", short = "sea raiders", icon = "ti_longship", scene = "tr_invaders", where = SEA, foe = "champion",
		text = "Longships on the beaches. Foreign raiders burn a town and dig in on the headland as though they mean to stay.",
		f = { p = "p126", first = "Thyra", house = "Ironsail", prof = "Sea-raider warlady", age = 35, race = "human" },
		m = { p = "p127", first = "Halvard", house = "Ironsail", prof = "Jarl of the sea raiders", age = 44 } },
	vampires = { name = "Vampires in the castle", short = "vampires", icon = "ti_bat", scene = "tr_vampires", where = { greymere = true, stonewatch = true }, foe = "wight",
		text = "A ruined castle in the hills is lit again at night. Villagers go missing; the ones who come back are pale and will not speak.",
		f = { p = "p128", first = "Ysolde", house = "Nachtmere", prof = "Vampire countess", age = 300 },
		m = { p = "p129", first = "Valerian", house = "Nachtmere", prof = "Vampire lord", age = 340 } },
	orcs = { name = "An orc warband", short = "orcs", icon = "ti_orc", scene = "tr_orcs", where = { stonewatch = true, southreach = true }, foe = "goblin",
		text = "An orc warband has come down from the hills. They are burning farms - and they say they will stop for gold, or for a fight.",
		f = { p = "p130", first = "Urzga", house = "Skullsplitter", prof = "Orc chieftain", age = 30, race = "orc" },
		m = { p = "p131", first = "Drogath", house = "Skullsplitter", prof = "Orc warlord", age = 37, race = "orc" } },
	cult = { name = "A death cult", short = "cultists", icon = "ti_cult", scene = "tr_cult", foe = "cultist",
		text = "A cult preaches the end of the world in the graveyards. Graves are opened. Something walks at night that should not.",
		f = { p = "p132", first = "Ilsabet", house = "of the Pale Flame", prof = "Priestess of the Pale Flame", age = 33 },
		m = { p = "p133", first = "Malachar", house = "of the Pale Flame", prof = "Necromancer", age = 52 } },
	raiders = { name = "Desert raiders", short = "desert raiders", icon = "ti_raider", scene = "tr_raiders", where = { southreach = true }, foe = "deserter",
		text = "Riders from the deep desert strike the caravan wells and vanish into the dunes. The salt road is closing.",
		f = { p = "p134", first = "Samira", house = "of the Red Sands", prof = "Desert raider princess", age = 25 },
		m = { p = "p135", first = "Tariq", house = "of the Red Sands", prof = "Raider chief", age = 40 } },
	wolves = { name = "Werewolves", short = "werewolves", icon = "ti_wolf", scene = "tr_wolves", where = { greenvale = true, silverwood = true }, foe = "wolf",
		text = "Something hunts the forest villages under the full moon. Shepherds find tracks too big for any wolf.",
		f = { p = "p136", first = "Ylva", house = "of the Moon-pack", prof = "Werewolf huntress", age = 28 },
		m = { p = "p137", first = "Fenrick", house = "of the Moon-pack", prof = "Werewolf pack-leader", age = 39 } },
}
function M.trouble_odds(t, men)
	local p = 0.3 + men / (t.sev * 2600)
	if M.built("watchtowers") then p = p + 0.1 end
	if M.built("post") then p = p + 0.1 end
	if M.built("barracks") then p = p + 0.05 end
	return clamp(p, 0.1, 0.95)
end
M.FORCES = { 800, 2000 }
local function trouble_won(t, how)
	local G = M.G()
	local def = M.TROUBLES[t.id]
	for i, x in ipairs(G.troubles) do if x == t then table.remove(G.troubles, i) break end end
	G.solved = (G.solved or 0) + 1
	local me = how == "personal"
	local h = {}
	for _, o in ipairs(RM.ORDER) do h[o] = (o == t.house) and (me and 14 or 8) or (me and 3 or 1) end
	local lines = apply({ houses = h, people = me and 2 or 1, legitimacy = me and 2 or 1, stress = -2, renown = me and 8 or 3 }, "Ended the " .. def.short .. " in " .. RM.HOUSES[t.house].name)
	M.chronicle("Ended " .. def.name:lower() .. " in " .. RM.HOUSES[t.house].name .. (me and ", sword in hand." or "."))
	-- the leader is taken alive (always, if you fought them yourself)
	if me or chance(0.5) then G.pending_captive = { id = t.id, sex = t.sex, house = t.house } end
	return lines
end
function M.ride_out(i)
	if not M.G() then return nil end
	local G = M.G()
	local t = G.troubles[i]
	if not t or t.rode == G.seasons then return nil end
	t.rode = G.seasons
	local def = M.TROUBLES[t.id]
	local L = def[t.sex]
	SIM.spend_slot()
	local tier = math.max(3, math.floor(S.player.level / 3)) + t.sev - 1
	-- a trouble's leader is a match for you, and more as the trouble grows
	local power = S.player.level + (t.sev - 1) * math.max(2, math.floor(S.player.level / 4))
	SIM.start_combat(def.foe, { kind = "trouble", trouble = i, name = L.first .. ", " .. L.prof:lower(), tier = tier, power = power, portrait = L.p })
	return true
end
-- the combat's outcome (from sim's combat code)
function M.trouble_fought(ctx, won)
	local G = M.G()
	if not G then return "" end
	local t = G.troubles[ctx.trouble]
	if not t then return "" end
	local def = M.TROUBLES[t.id]
	if won then
		local lines = trouble_won(t, "personal")
		return "The " .. def.short .. " break when their leader falls. You ride back with " .. def[t.sex].first .. " in chains." .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or "")
	end
	apply({ stress = 6, houses = { [t.house] = -2 } }, "Beaten by the " .. def.short)
	return "You are carried from the field. The " .. def.short .. " are still out there."
end
function M.send_force(i, men)
	if not M.G() then return "", "info" end
	local G = M.G()
	local t = G.troubles[i]
	if not t then return "", "info" end
	if G.decrees_left <= 0 then return "No decrees left this season.", "bad" end
	if G.army < men then return "You haven't " .. men .. " men to send.", "bad" end
	G.decrees_left = G.decrees_left - 1
	local def = M.TROUBLES[t.id]
	local p = M.trouble_odds(t, men)
	if chance(p) then
		local lost = math.floor(men * (0.08 + math.random() * 0.12))
		G.army = G.army - lost
		local lines = trouble_won(t, "force")
		return "Your captains do the work. The " .. def.short .. " are broken; " .. lost .. " of your men will not come home." .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "good"
	end
	local lost = math.floor(men * (0.25 + math.random() * 0.15))
	G.army = G.army - lost
	apply({ houses = { [t.house] = -4 }, stress = 4 }, "A force beaten by the " .. def.short)
	return "The column is ambushed. " .. lost .. " men are lost and the " .. def.short .. " grow bolder. (" .. RM.HOUSES[t.house].name .. " -4)", "bad"
end
function M.ignore_trouble(i)
	if not M.G() then return "", "info" end
	local G = M.G()
	local t = G.troubles[i]
	if not t then return "", "info" end
	table.remove(G.troubles, i)
	local def = M.TROUBLES[t.id]
	local h = {}
	for _, o in ipairs(RM.ORDER) do h[o] = (o == t.house) and -10 or -3 end
	S.realm.houses[t.house].dues_cut = S.week + 26
	local lines = apply({ houses = h, people = -2 }, "The Crown ignored the " .. def.short .. " in " .. RM.HOUSES[t.house].name)
	return RM.HOUSES[t.house].name .. " deals with the " .. def.short .. " alone, at its own cost - and pays half its dues for two seasons. Every duke takes note." ..
		(#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "bad"
end
local function troubles_tick(lines)
	local G = M.G()
	local R = S.realm
	for i = #G.troubles, 1, -1 do
		local t = G.troubles[i]
		local def = M.TROUBLES[t.id]
		t.age = t.age + 1
		RM.opinion(t.house, -3, "The Crown leaves them to the " .. def.short)
		if t.age % 3 == 0 and t.sev < 3 then
			t.sev = t.sev + 1
			table.insert(lines, { t = "The " .. def.short .. " in " .. RM.HOUSES[t.house].name .. " grow stronger.", k = "bad" })
		end
		if t.age >= 6 then
			table.remove(G.troubles, i)
			apply({ houses = { [t.house] = -10 }, people = -3, prosperity = -3 }, "Left to the " .. def.short .. " for a year and a half")
			table.insert(lines, { t = RM.HOUSES[t.house].name .. " finally deals with the " .. def.short .. " alone. It will not forget who did not come.", k = "bad" })
		end
	end
	-- 1.4.1: new troubles - about one or two a year across the whole realm, not one per duchy per season.
	-- Each season there is one roll for the realm; a bad season (rare) can bring a second. Unhappy houses,
	-- an unsteady realm and open troubles shift the odds; watchtowers, lighthouses and roads lower them.
	local p = 0.3
	if G.stability < 40 then p = p + 0.08 end
	if M.built("watchtowers") then p = p * 0.67 end
	local rolls = chance(p) and 1 or 0
	if rolls == 1 and chance(0.12) then
		rolls = 2
		table.insert(lines, { t = "A bad season: trouble on more than one road.", k = "bad" })
	end
	for _ = 1, rolls do
		if #G.troubles >= 4 then break end
		local pool, total = {}, 0
		for _, id in ipairs(RM.ORDER) do
			local h = R.houses[id]
			if not h.rebel and not h.seceded then
				for _, key in ipairs(M.TROUBLE_ORDER) do
					local def = M.TROUBLES[key]
					local open = false
					for _, t in ipairs(G.troubles) do if t.house == id then open = true end end
					if (not def.where or def.where[id]) and not open then
						local w = 1
						if h.opinion < 0 then w = w * 1.5 end
						if (key == "pirates" or key == "invaders") and M.built("lighthouses") then w = w * 0.5 end
						if key == "bandits" and M.built("roads") then w = w * 0.5 end
						-- a kind that has just been beaten is less likely to come straight back
						if G.last_trouble == key then w = w * 0.3 end
						total = total + w
						table.insert(pool, { id = id, key = key, w = w })
					end
				end
			end
		end
		if total <= 0 then break end
		local r = math.random() * total
		for _, c in ipairs(pool) do
			r = r - c.w
			if r <= 0 then
				local def = M.TROUBLES[c.key]
				table.insert(G.troubles, { id = c.key, house = c.id, sev = 1, age = 0, sex = chance(0.5) and "f" or "m" })
				G.last_trouble = c.key
				table.insert(lines, { t = "Trouble in " .. RM.HOUSES[c.id].name .. ": " .. def.name:lower() .. ".", k = "bad" })
				break
			end
		end
	end
end

------------------------------------------------------------------------------
-- captives: a leader you spare is kept at court. What happens next is up to them.
------------------------------------------------------------------------------
M.CAPTIVE_SCHED = { "castle", "chapel", "market", "tavern", "castle" }
function M.keep_captive()
	local G = M.G()
	local c = G and G.pending_captive
	if not c then return "", "info" end
	G.pending_captive = nil
	local L = M.TROUBLES[c.id][c.sex]
	local n = SIM.new_npc({ p = L.p, first = L.first, house = L.house, race = L.race or "human", sex = c.sex, rank = 3, prof = L.prof, age = L.age })
	n.city = "capital"; n.captive = c.id; n.moved_by_player = true
	n.sched = M.CAPTIVE_SCHED
	if c.sex == "f" then n.likes.m = true end
	n.met = true; n.status = "acquaintance"
	n.affection = -10; n.trust = 0; n.respect = 40
	n.attraction = math.min(100, SIM.base_attraction(n) + 10)
	table.insert(G.captives, n.id)
	RM.deed({ charity = 0.5 }, "Spared " .. L.first)
	return L.first .. " is given rooms in the palace, a guard at the door and the run of the gardens. " ..
		(c.sex == "f" and "She hates you, for now. She also watches you when she thinks you aren't looking." or "He hates you, for now.") ..
		"\n\n(" .. L.first .. " now lives in Highcrown. Win them over the usual way - or don't.)", "love"
end
function M.ransom_captive()
	local G = M.G()
	local c = G and G.pending_captive
	if not c then return "", "info" end
	G.pending_captive = nil
	local L = M.TROUBLES[c.id][c.sex]
	G.treasury = G.treasury + 200
	return L.first .. "'s people pay two hundred crowns and take " .. (c.sex == "f" and "her" or "him") .. " far away. (+200 to the exchequer)", "coin"
end
function M.execute_captive()
	local G = M.G()
	local c = G and G.pending_captive
	if not c then return "", "info" end
	G.pending_captive = nil
	local L = M.TROUBLES[c.id][c.sex]
	local lines = apply({ people = 3, legitimacy = 1, stress = 3, tags = { cruel = 0.5 } }, "Executed " .. L.first)
	return "The crowd in the market square cheers. " .. L.first .. " does not beg." .. (#lines > 0 and ("\n\n(" .. table.concat(lines, ", ") .. ")") or ""), "bad"
end

------------------------------------------------------------------------------
-- rebellion: years of anger, then banners. The other houses choose a side.
------------------------------------------------------------------------------
M.REBEL_SEASONS = 20      -- about five years of sustained anger
local function anger_tick(lines)
	local G = M.G()
	local R = S.realm
	if G.crisis and G.crisis.id == "rebel" then return end
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		if not h.rebel and not h.seceded then
			if h.opinion < -20 then h.angry = (h.angry or 0) + 1 else h.angry = math.max(0, (h.angry or 0) - 2) end
			if h.angry == 12 then table.insert(lines, { t = "Your spies hear " .. RM.HOUSES[id].name .. " talking of rebellion. (Years of anger.)", k = "bad" }) end
			local ready = h.angry >= M.REBEL_SEASONS or (h.opinion <= -70 and h.angry >= 8)
			if ready and not G.crisis then
				h.rebel = true
				local sides = { join = {}, loyal = {}, neutral = {} }
				for _, o in ipairs(RM.ORDER) do
					if o ~= id and not R.houses[o].seceded and not R.houses[o].rebel then
						local op = R.houses[o].opinion
						if op < -10 then R.houses[o].rebel = true; table.insert(sides.join, o)
						elseif op > 15 then table.insert(sides.loyal, o)
						else table.insert(sides.neutral, o) end
					end
				end
				G.crisis = { id = "rebel", house = id, join = sides.join, loyal = sides.loyal, neutral = sides.neutral }
				table.insert(lines, { t = RM.HOUSES[id].name .. " rises in rebellion!", k = "bad" })
			end
		end
	end
end
function M.rebel_text(c)
	local function names(list)
		local t = {}
		for _, o in ipairs(list or {}) do table.insert(t, RM.HOUSES[o].name) end
		return #t > 0 and table.concat(t, ", ") or "none"
	end
	return RM.HOUSES[c.house].name .. " has broken its oath and raised its banners against you." ..
		"\n\nWith the rebels: " .. names(c.join) .. ".\nLoyal to you: " .. names(c.loyal) .. ".\nWaiting to see who wins: " .. names(c.neutral) .. "."
end
function M.rebel_strength(c)
	local R = S.realm
	local mine, theirs = M.G().army, 0
	for _, o in ipairs(c.loyal or {}) do mine = mine + R.houses[o].troops * 0.6 end
	theirs = R.houses[c.house].troops
	for _, o in ipairs(c.join or {}) do theirs = theirs + R.houses[o].troops end
	if M.built("walls") then mine = mine * 1.25 end
	return mine, theirs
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
			{ "Open the royal granaries", {}, good = 0.95, needs = "granary", win = "The granaries feed the realm. Nobody starves.", lose = "" },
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
			{ "Fortify and wait", { treasury = -150 }, good = 0.5, needs_bonus = "watchtowers", win = "They break their teeth on your forts.", lose = "The raids go on. Villages burn." } },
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
	if o.needs and not M.built(o.needs) then return "You have no royal granaries to open.", "bad" end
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
	if o.needs_bonus and M.built(o.needs_bonus) then p = p + 0.3 end
	if def.rebel then
		local mine, theirs = M.rebel_strength(c)
		p = p + (mine - theirs * 1.2) / 12000
	end
	if c.id == "plague" and M.built("hospitals") then p = p + 0.2 end
	local won = chance(clamp(p, 0.05, 0.98))
	if won then
		table.insert(lines, { t = def.title .. ": " .. o.win, k = "good" })
		apply({ stability = 3, stress = -4 }, def.title)
		if def.rebel and c.house then
			for _, o in ipairs(c.join or {}) do S.realm.houses[o].rebel = nil; S.realm.houses[o].angry = 0; RM.opinion(o, 10, "Pardoned after the rebellion") end
			S.realm.houses[c.house].rebel = nil; S.realm.houses[c.house].angry = 0
			RM.opinion(c.house, 15, "Defeated and forgiven")
			for _, o in ipairs(c.loyal or {}) do RM.opinion(o, 8, "Stood by the Crown") end
		end
		M.chronicle(def.title .. " - weathered.")
		G.crisis = nil
	else
		table.insert(lines, { t = def.title .. ": " .. (o.lose ~= "" and o.lose or "It goes badly."), k = "bad" })
		apply(def.lose_fx, def.title)
		c.rounds = (c.rounds or 1) + 1
		if c.rounds > 2 then
			G.crisis = nil
			if def.rebel and c.house then
				-- the rebels cannot be beaten: they leave the realm
				for _, o in ipairs(c.join or {}) do S.realm.houses[o].rebel = nil; S.realm.houses[o].angry = 0 end
				local h = S.realm.houses[c.house]
				h.rebel = nil; h.seceded = true; h.angry = 0
				apply({ legitimacy = -10, stability = -6 }, "Lost a duchy")
				table.insert(lines, { t = RM.HOUSES[c.house].name .. " secedes from the realm. Its duke calls himself a king now. (A decree can bring it back.)", k = "bad" })
				M.chronicle(RM.HOUSES[c.house].name .. " left the realm.")
			else
				M.chronicle(def.title .. " - a hard time.")
			end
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
	M.fill(G)
	G.seasons = G.seasons + 1
	G.decrees_left = 3 + HB.decree_bonus()
	local R = S.realm
	-- the exchequer
	local inc, out, net, food = M.ledger()
	G.treasury = G.treasury + net
	table.insert(lines, { t = "The exchequer " .. (net >= 0 and "+" or "") .. net .. " (now " .. G.treasury .. ").", k = net >= 0 and "coin" or "bad" })
	-- your salary, into your own purse
	local pay = M.SALARY[G.salary].v
	S.coin = S.coin + pay
	table.insert(lines, { t = "Your salary: +" .. pay .. " coin to your own purse.", k = "coin" })
	if G.salary == 3 then G.people = clamp(G.people - 2, 0, 100); G.legitimacy = clamp(G.legitimacy - 1, 0, 100)
	elseif G.salary == 1 then G.people = clamp(G.people + 1, 0, 100) end
	-- grain: the farms and the duchies fill the stores; the city and the army empty them
	G.grain = G.grain + food.grain_in - food.grain_out
	if G.grain > M.grain_cap() then
		local sold = G.grain - M.grain_cap()
		local price = math.floor(sold / 2)
		G.grain = M.grain_cap(); G.treasury = G.treasury + price
		table.insert(lines, { t = "The royal stores are full: " .. sold .. " grain sold at market (+" .. price .. ").", k = "coin" })
	elseif G.grain < 0 then
		G.grain = 0
		G.people = clamp(G.people - 6, 0, 100); G.stability = clamp(G.stability - 4, 0, 100)
		table.insert(lines, { t = "The royal stores are empty. Bread is short in Highcrown and the army goes hungry.", k = "bad" })
	end
	-- the levies: the duchies send men, and men go home
	G.army = math.floor(G.army * 0.9) + food.men_in
	local t = TAX[G.tax]
	if t.people ~= 0 then G.people = clamp(G.people + t.people, 0, 100) end
	if t.houses ~= 0 then for _, id in ipairs(RM.ORDER) do RM.opinion(id, t.houses, nil) end end
	if G.treasury < 0 then
		G.stability = clamp(G.stability - 6, 0, 100); G.stress = clamp(G.stress + 8, 0, 100)
		table.insert(lines, { t = "The Crown is in debt. Unpaid soldiers grumble; creditors circle.", k = "bad" })
	end
	works_tick(lines)
	HB.tick(lines)
	-- the crisis in hand, the troubles in the duchies, and the long anger of the houses
	crisis_resolve(lines)
	troubles_tick(lines)
	anger_tick(lines)
	-- or something else goes wrong (less often when the realm is steady)
	if not G.crisis and chance(0.16 + (100 - G.stability) / 500) then
		local id = pick(M.CRISIS_ORDER)
		if id == "famine" and M.built("granary") and chance(0.5) then id = "flood" end
		if id == "plague" and HB.built("fountains") and chance(0.5) then id = "feud" end
		G.crisis = { id = id }
		table.insert(lines, { t = "A crisis: " .. M.CRISES[id].title .. ".", k = "bad" })
	end
	-- dials settle toward what you have built
	local avg, n = 0, 0
	for _, id in ipairs(RM.ORDER) do if not R.houses[id].seceded then avg = avg + R.houses[id].opinion; n = n + 1 end end
	avg = avg / math.max(1, n)
	local restless = 0
	for _, id in ipairs(RM.ORDER) do if R.houses[id].opinion < -20 then restless = restless + 1 end end
	-- the houses have short memories for favours and long ones for slights
	for _, id in ipairs(RM.ORDER) do
		local h = R.houses[id]
		if h.opinion > 25 then h.opinion = h.opinion - (h.opinion > 50 and 4 or 2) end
	end
	-- the dials drift back toward what the realm really is: favours fade, foundations last
	local built = 0
	for _, w in ipairs(M.WORKS) do if M.built(w.id) then built = built + 1 end end
	for _, c in ipairs(M.CITY) do built = built + math.max(0, (G.city[c.id] or 0) - 1) * 0.5 end
	local years = math.floor(G.seasons / 4)
	local legit_base = math.min(95, (LEGIT[G.how] or 50) + years * 3 + ((G.projects.cathedral or 0) * 6) + (M.built("university") and 4 or 0) + math.min(10, (G.solved or 0)))
	local pros_base = math.min(95, 38 + math.floor(built * 4) + math.floor(G.stability / 8))
	local hb = HB.dial_bonus()
	legit_base, pros_base = math.min(97, legit_base + hb.legit), math.min(97, pros_base + hb.pros)
	local function drift(key, target, rate) G[key] = clamp(G[key] + math.floor((target - G[key]) * rate + (target > G[key] and 0.5 or -0.5)), 0, 100) end
	-- stability: the houses' mood, the troubles on the roads and the walls you have built
	local stab_base = clamp(48 + math.floor(avg / 4) - restless * 4 - #G.troubles * 3 + (G.people > 65 and 4 or (G.people < 30 and -8 or 0)) +
		(M.built("walls") and 5 or 0) + (M.built("post") and 3 or 0) + hb.stab, 5, 95)
	drift("stability", stab_base, 0.2)
	drift("legitimacy", legit_base, 0.12)
	drift("prosperity", pros_base, 0.15)
	drift("people", math.min(95, 48 + (M.built("granary") and 4 or 0) + (M.built("hospitals") and 5 or 0) + (M.built("resthouses") and 3 or 0) + hb.people), 0.12)
	G.prosperity = clamp(G.prosperity - (G.crisis and 2 or 0) - #G.troubles, 0, 100)
	-- ruling wears on you every season; crises, troubles and debt wear faster
	G.stress = clamp(G.stress + 4 + (G.crisis and 6 or 0) + #G.troubles + (G.treasury < 0 and 4 or 0) + #SIM.spouses() + math.floor(#RM.concubines() / 2), 0, 100)
	if M.built("hospitals") then S.player.hp = SIM.maxhp() end
	if HB.built("queens") then
		for _, n in ipairs(SIM.spouses()) do SIM.add_affection(n, 3) end
		for _, n in ipairs(RM.concubines()) do SIM.add_affection(n, 3) end
	end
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
	if score >= 300 then return "A golden age. They will name a century after you." end
	if score >= 225 then return "A good reign: firm, fair, and mostly solvent." end
	if score >= 130 then return "A troubled reign, but the realm still stands." end
	return "A dark time. Men speak your name quietly, and not kindly."
end

return M
