-- Act 2: governing the Eastmarch. Each turn is a season (13 weeks).
--
-- The economy, in one breath:
--   PEOPLE make the money. Peasants farm (land tax, food); townsfolk trade (market tax).
--   CARAVANS cross the bridge and walk the roads if the roads are safe and the tolls fair (tolls + trade).
--   MORALE is productivity: each group works 0.7x when miserable, up to 1.25x when thriving.
--   FOOD: harvests (mostly autumn) fill the granary; people and soldiers eat every season.
--   SPENDING: the standing army, upkeep on what you've built, building projects, and the Crown's levy.
--   SEASONS: spring planting, summer caravans and raids, autumn harvest, winter hunger.
--   BUILDINGS earn by lowering costs or raising people, caravans, food or morale.
-- Pure Lua (no Defold calls) so the balance can be tested headlessly.
local M = {}
local S

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function rnd(a, b) return a + math.random() * (b - a) end

M.SITES = {
	{ id = "farms", name = "Farmland", cost = { 90, 170 },
	  desc = { "Fallow and overgrown. Harvests are thin.", "Ploughed and drained. Better yields, room for more families.", "Rich fields and orchards. The best yields in the realm." } },
	{ id = "granary", name = "Granary and mill", cost = { 80, 150 },
	  desc = { "A rotten barn. Little can be stored.", "Dry stores and a working mill.", "Great stone granaries. Bad years hold no fear." } },
	{ id = "roads", name = "Roads", cost = { 100, 180 },
	  desc = { "Mud tracks. Caravans crawl and get stuck.", "Gravelled roads. Caravans move faster.", "Paved roads with waystations. Caravans pour in." } },
	{ id = "bridge", name = "Border bridge", cost = { 150, 250 },
	  desc = { "The span is broken. Only a few caravans risk the ford.", "A timber span. Caravans cross freely.", "A stone bridge and toll gate. The main road of two kingdoms." } },
	{ id = "hub", name = "Trade hub", cost = { 180, 320 },
	  desc = { "An empty, muddy square.", "Stalls and warehouses. Merchants settle in town.", "A grand bazaar. Caravans come from three kingdoms." } },
	{ id = "inn", name = "Caravanserai", cost = { 110, 210 },
	  desc = { "A burned shell. Caravans don't stop here.", "Re-roofed and taking guests.", "A busy inn and stables. Caravans linger and spend." } },
	{ id = "walls", name = "Town walls", cost = { 210, 290 },
	  desc = { "Breached in two places. Raiders walk in.", "Half rebuilt. Fewer guards needed.", "Whole again. The army costs half as much to keep." } },
	{ id = "barracks", name = "Barracks", cost = { 100, 210 },
	  desc = { "Tumbledown huts.", "A timber yard and drill ground. Men-at-arms can train.", "Stone barracks. Knights, and cheaper upkeep." } },
	{ id = "temple", name = "Temple", cost = { 80, 180 },
	  desc = { "A roofless ruin.", "Being rebuilt. Spirits lift.", "Restored. Peasants are content; festivals are grander." } },
	{ id = "keep", name = "Governor's keep", cost = { 140, 270 },
	  desc = { "Crumbling. Not fit to host a lord.", "Under repair.", "Restored, banners flying. Nobles come to call." } },
}
M.SITE_BY_ID = {}
for _, s in ipairs(M.SITES) do M.SITE_BY_ID[s.id] = s end
M.STAGES = { "Depleted", "Restoring", "Complete" }
M.WORK = 2            -- seasons per stage
M.UPKEEP_RATE = 0.03  -- each season, built stages cost this share of what they cost to build

-- land tax: crowns per 100 peasants, peasant morale change per season
M.LAND_TAX = { { "Low", 6, 5 }, { "Fair", 9, 0 }, { "Heavy", 13, -7 } }
-- tolls: crowns per caravan, how many caravans still come, merchant morale change
M.TOLLS = { { "Low", 14, 1.25, 4 }, { "Fair", 24, 1.0, 0 }, { "High", 38, 0.7, -6 } }
-- caravans that set out in each season, and how much the fields yield (spring sowing, summer early crops, autumn harvest)
M.SEASON = {
	{ name = "Spring", caravans = 4, yield = 0.0, land = 0.8 },
	{ name = "Summer", caravans = 7, yield = 0.35, land = 1.0 },
	{ name = "Autumn", caravans = 5, yield = 1.0, land = 1.5 },
	{ name = "Winter", caravans = 1, yield = 0.0, land = 0.6 },
}
M.WEATHER = { { "a bumper year", 1.3, 0.22 }, { "a fair year", 1.0, 0.48 }, { "a poor year", 0.72, 0.22 }, { "blight", 0.45, 0.08 } }
M.FOOD_PRICE = { sell = 10, buy = 22 }

function M.bind(state) S = state end
M.war = nil   -- set by sim (game.war)
function M.active() return S and (S.act or 1) >= 2 and S.prov ~= nil end
function M.stage(id) return S.prov.sites[id].stage end
local function st(id) return S.prov.sites[id].stage end
-- benefit of a site: 0 depleted, 0.5 restoring, 1 complete
local function f(id) return (st(id) - 1) / 2 end
M.f = f
function M.season() return math.floor(((S.week - 1) % 52) / 13) + 1 end
-- morale as productivity: 0.7x at 0, ~1x at 55, 1.25x at 100
function M.mult(m) return 0.7 + 0.55 * m / 100 end

local function roll_weather()
	local r, acc = math.random(), 0
	for i, w in ipairs(M.WEATHER) do acc = acc + w[3]; if r <= acc then return i end end
	return 2
end

function M.start()
	S.act = 2
	S.week = math.floor((S.week - 1) / 13) * 13 + 14   -- start on the first week of the next season
	S.slot = 1
	local sites = {}
	for _, s in ipairs(M.SITES) do sites[s.id] = { stage = 1, work = 0 } end
	S.prov = {
		treasury = 900, food = 20, peasants = 1600, town = 250, m_peasant = 45, m_town = 40, safety = 35,
		land_tax = 2, toll = 2, decrees = 3, seasons = 0, low_morale = 0, in_debt = 0,
		sites = sites, festival_held = false, weather = roll_weather(), loan = nil, crisis = nil,
		last = nil, history = {},
	}
	S.favour = math.max(S.favour or 0, 60)
end

-- quick start into Act 3: a march already rebuilt and rich
function M.complete_all()
	for _, s in ipairs(M.SITES) do S.prov.sites[s.id].stage = 3; S.prov.sites[s.id].work = 0 end
	S.prov.treasury = 2400; S.prov.food = 60; S.prov.peasants = 2600; S.prov.town = 900
	S.prov.m_peasant = 70; S.prov.m_town = 70; S.prov.safety = 70
end

------------------------------------------------------------------------------
-- capacities and flows
------------------------------------------------------------------------------
function M.granary_cap() return math.floor(30 + 40 * f("granary") * 2) end
function M.land_cap() return math.floor(1800 + 1600 * f("farms")) end
-- how many caravans the market and inns can handle in a season
function M.market_cap() return math.floor(6 + 14 * f("hub") + 6 * f("inn")) end
function M.town_cap() return math.floor(300 + 500 * f("hub") + 250 * f("inn") + 150 * f("keep")) end

function M.caravans(season)
	local P = S.prov
	local sn = M.SEASON[season or M.season()]
	local route = ({ 0.25, 0.75, 1.0 })[st("bridge")] * (1 + 0.6 * f("roads"))
	local safe = 0.3 + 0.7 * P.safety / 100
	local draw = 1 + 0.9 * f("hub") + 0.5 * f("inn") + ((S.war and S.war.treaty) and 0.6 or 0)
	local n = math.floor(sn.caravans * route * safe * draw * M.TOLLS[P.toll][3] * 1.15 + 0.5)
	return math.min(n, M.market_cap())
end

function M.food_use()
	local P = S.prov
	return (P.peasants + P.town) / 100 + (M.war and M.war.units() or 0) * 0.15
end

function M.harvest(season, weather)
	local P = S.prov
	local sn = M.SEASON[season]
	if sn.yield == 0 then return 0 end
	local y = 3.6 + 2.6 * f("farms")
	-- levies called up for a war leave the fields short of hands (Act 3)
	return P.peasants / 100 * y * sn.yield * M.WEATHER[weather or P.weather][2] * M.mult(P.m_peasant) * (1 - (P.levy_drain or 0))
end

function M.building_upkeep()
	local u = 0
	for _, s in ipairs(M.SITES) do
		local stg = st(s.id)
		if stg >= 2 then u = u + s.cost[1] end
		if stg >= 3 then u = u + s.cost[2] end
	end
	return math.floor(u * M.UPKEEP_RATE)
end

-- the season's accounts. `season` defaults to now; used for the forecast too.
function M.ledger(season)
	season = season or M.season()
	local P = S.prov
	local sn = M.SEASON[season]
	local L = {}
	L.land = math.floor(P.peasants / 100 * M.LAND_TAX[P.land_tax][2] * sn.land * M.mult(P.m_peasant))
	L.market = math.floor(P.town / 100 * 9 * (1 + f("hub")) * M.mult(P.m_town))
	L.caravans = M.caravans(season)
	L.tolls = P.toll_lost and 0 or L.caravans * M.TOLLS[P.toll][2]
	L.trade = math.floor(L.caravans * 9 * (1 + f("hub") + 0.5 * f("inn")) * M.mult(P.m_town))
	L.income = L.land + L.market + L.tolls + L.trade
	L.army = M.war and M.war.upkeep() or 0
	L.buildings = M.building_upkeep()
	-- the Crown's share (a chartered duchy pays less; a King pays himself nothing)
	L.levy = math.floor(L.income * ((S.realm and S.realm.reign) and 0 or (S.realm and 0.1 or 0.15)))
	L.loan = P.loan and P.loan.payment or 0
	L.spend = L.army + L.buildings + L.levy + L.loan
	L.net = L.income - L.spend
	-- food
	L.harvest = math.floor(M.harvest(season) + 0.5)
	L.eat = math.floor(M.food_use() + 0.5)
	return L
end

-- a 0..100 measure of how rich the Eastmarch looks (raiders and rivals notice)
function M.wealth()
	local L = M.ledger(2)
	return clamp(math.floor(L.income / 30), 0, 100)
end

function M.defence() return M.war.strength("walls") end

------------------------------------------------------------------------------
-- building
------------------------------------------------------------------------------
function M.can_fund(id)
	local P, s = S.prov, S.prov.sites[id]
	if s.stage >= 3 then return false, "Already complete." end
	if s.work > 0 then return false, "Work is already under way." end
	local cost = M.SITE_BY_ID[id].cost[s.stage]
	if P.treasury < cost then return false, "The treasury needs " .. cost .. " crowns." end
	return true, cost
end

function M.fund(id)
	local ok, cost = M.can_fund(id)
	if not ok then return false, cost end
	local P = S.prov
	P.treasury = P.treasury - cost
	P.sites[id].work = M.WORK
	P.m_peasant = clamp(P.m_peasant + 1, 0, 100)   -- building means work and wages
	return true, "Work begins on the " .. M.SITE_BY_ID[id].name:lower() .. ". It will take two seasons."
end

function M.set_land_tax(i) S.prov.land_tax = clamp(i, 1, 3) end
function M.set_toll(i) S.prov.toll = clamp(i, 1, 3) end

-- the Varro merchant house lends; you repay over four seasons with interest
function M.can_borrow()
	local P = S.prov
	if P.loan then return false, "You already owe the Varros." end
	return true
end
function M.borrow()
	local ok, why = M.can_borrow()
	if not ok then return false, why end
	local P = S.prov
	local amount = 600
	P.loan = { left = 4, payment = 180 }
	P.treasury = P.treasury + amount
	return true, "The Varro house lends you 600 crowns. You will repay 180 a season for four seasons."
end

local function use_decree()
	if S.prov.decrees <= 0 then return false end
	S.prov.decrees = S.prov.decrees - 1
	return true
end

function M.festival_cost() return 60 + math.floor((S.prov.peasants + S.prov.town) / 100) * 2 end
function M.festival()
	local P = S.prov
	if P.decrees <= 0 then return false, "No decrees left this season." end
	if P.festival_held then return false, "You already held a festival this season." end
	local cost = M.festival_cost()
	if P.treasury < cost then return false, "A festival costs " .. cost .. " crowns." end
	use_decree()
	P.treasury = P.treasury - cost
	P.festival_held = true
	P.m_peasant = clamp(P.m_peasant + 12 + math.floor(f("temple") * 6), 0, 100)
	P.m_town = clamp(P.m_town + 8, 0, 100)
	S.favour = clamp((S.favour or 0) + 1, 0, 100)
	local sn = M.SEASON[M.season()].name
	return true, (sn == "Winter" and "A midwinter feast: fires, mulled wine and songs in the great hall." or
		sn == "Autumn" and "A harvest fair: dancing in the fields and pies on every table." or
		"Bonfires, music and roasted oxen. The Eastmarch dances until dawn.") .. " (morale up)"
end

function M.tribute()
	local P = S.prov
	if P.decrees <= 0 then return false, "No decrees left this season." end
	local cost = 100 + math.floor(M.wealth() * 3)
	if P.treasury < cost then return false, "A gift worthy of the King: " .. cost .. " crowns." end
	use_decree()
	P.treasury = P.treasury - cost
	S.favour = clamp((S.favour or 0) + 8 + math.floor(f("keep") * 4), 0, 100)
	return true, "A wagon of silver rolls toward Thornmere. The King will hear of your loyalty. (royal favour up)"
end

-- petitioner cases: { text, { label, peasant morale, town morale, safety, crowns } x3 }
M.CASES = {
	{ "A miller is caught selling short measures of flour.",
	  { { "Mercy: a warning", 3, -2, -2, 0 }, { "Law: the stocks", 2, 2, 3, 0 }, { "Coin: a heavy fine", -1, 0, 1, 40 } } },
	{ "Two farmers both claim the same flooded meadow.",
	  { { "Split it between them", 5, 0, 0, 0 }, { "Old deeds: the elder wins", -2, 1, 2, 0 }, { "Sell it to the crown", -5, 0, 0, 60 } } },
	{ "An elven trader is accused of cheating at dice.",
	  { { "Dismiss it: no proof", -1, 3, 0, 0 }, { "Hear witnesses properly", 1, 2, 2, 0 }, { "Confiscate his goods", 2, -6, 1, 50 } } },
	{ "A widow begs relief from this season's tax.",
	  { { "Forgive her tax", 5, 0, 0, -10 }, { "The law is the law", -3, 0, 2, 0 }, { "Give her work at the keep", 3, 0, 0, -5 } } },
	{ "Deserters from your levy are found hiding in a barn.",
	  { { "Pardon them", 4, 0, -4, 0 }, { "Flog and return them", -3, 0, 5, 0 }, { "Fine their families", -6, 0, 2, 30 } } },
	{ "The masons' guild wants a monopoly on town building.",
	  { { "Refuse: open trade", 0, 3, 0, 0 }, { "Grant it for a fee", 0, -3, 0, 70 }, { "Grant it to bind them", 0, 2, 2, 0 } } },
	{ "Merchants complain that the toll clerks take bribes.",
	  { { "Hang the worst of them", -1, 5, 3, 0 }, { "Quietly replace them", 0, 3, 0, -20 }, { "Take a share yourself", 0, -6, -2, 60 } } },
	{ "Villagers beg for soldiers to guard their sheep from wolves and raiders.",
	  { { "Send a patrol", 4, 0, 3, -25 }, { "Arm the villagers", 2, 0, 1, -10 }, { "They must fend for themselves", -6, 0, -3, 0 } } },
}

function M.new_case()
	if S.prov.decrees <= 0 then return nil, "No decrees left this season." end
	return math.random(#M.CASES)
end

function M.rule(case, choice)
	local c = M.CASES[case][2][choice]
	local P = S.prov
	use_decree()
	P.m_peasant = clamp(P.m_peasant + c[2] * 2, 0, 100)
	P.m_town = clamp(P.m_town + c[3] * 2, 0, 100)
	P.safety = clamp(P.safety + c[4] * 2, 0, 100)
	P.treasury = P.treasury + c[5]
	return "It is decided: " .. c[1]:lower() .. "."
end

------------------------------------------------------------------------------
-- a bad harvest: the one food choice the governor makes
------------------------------------------------------------------------------
M.CRISIS = {
	{ id = "buy", name = "Buy grain abroad", desc = "Elven and river merchants sell at a high price. Everyone eats." },
	{ id = "ration", name = "Ration the granary", desc = "Everyone eats less. Peasants grumble; families stop growing." },
	{ id = "market", name = "Let the market decide", desc = "Prices soar. The poor go hungry and some leave the Eastmarch." },
}
function M.crisis_cost() return math.floor((S.prov.crisis or 0) * M.FOOD_PRICE.buy) end
function M.resolve_crisis(id)
	local P = S.prov
	local short = P.crisis or 0
	if id == "buy" then
		local cost = M.crisis_cost()
		if P.treasury < cost then return false, "Grain for everyone would cost " .. cost .. " crowns." end
		P.treasury = P.treasury - cost
		P.food = P.food + short
		P.crisis = nil
		return true, "Barges of grain come up the Silverrun. No one in the Eastmarch goes hungry this winter."
	elseif id == "ration" then
		P.food = P.food + short * 0.6   -- rationing stretches the stores
		P.rationed = 2
		P.m_peasant = clamp(P.m_peasant - 12, 0, 100)
		P.m_town = clamp(P.m_town - 5, 0, 100)
		P.crisis = nil
		return true, "Bread is weighed out at the granary door. Thin months ahead, but no one starves."
	else
		local gone = math.floor(P.peasants * 0.06)
		P.peasants = P.peasants - gone
		P.town = math.floor(P.town * 0.96)
		P.m_peasant = clamp(P.m_peasant - 18, 0, 100)
		P.m_town = clamp(P.m_town - 6, 0, 100)
		P.food = math.max(0, P.food)
		P.crisis = nil
		return true, "Bread prices triple. " .. gone .. " peasants pack their carts and leave for kinder lands."
	end
end

------------------------------------------------------------------------------
-- the season ends
------------------------------------------------------------------------------
-- returns summary lines and an outcome ("revolt", "recall" or nil)
function M.end_season()
	local P = S.prov
	local out = {}
	local function line(t, k) table.insert(out, { t = t, k = k or "info" }) end
	local season = M.season()
	local sn = M.SEASON[season]

	-- an unanswered food crisis resolves itself, badly
	if P.crisis then
		local _, t = M.resolve_crisis("market")
		line(t, "bad")
	end

	-- money
	local L = M.ledger(season)
	P.treasury = P.treasury + L.net
	if P.loan then
		P.loan.left = P.loan.left - 1
		if P.loan.left <= 0 then P.loan = nil; line("The Varro loan is repaid in full.", "good") end
	end
	if P.treasury > 0 then S.coin = S.coin + 40 end   -- the governor's stipend
	line(sn.name .. ": income +" .. L.income .. " (land " .. L.land .. ", market " .. L.market .. ", tolls " .. L.tolls .. ", trade " .. L.trade ..
		" from " .. L.caravans .. " caravans); costs -" .. L.spend .. ". Treasury " .. P.treasury .. ".", L.net >= 0 and "coin" or "bad")

	-- food: harvest in, mouths fed, surplus sold, shortfall becomes a crisis
	local eat = M.food_use() * (P.rationed and P.rationed > 0 and 0.7 or 1)
	P.food = P.food + L.harvest - eat
	if L.harvest > 0 then
		line((season == 3 and ("Harvest: " .. M.WEATHER[P.weather][1] .. ", ") or "Early crops: ") .. L.harvest .. " stores of grain.", P.weather <= 2 and "good" or "bad")
	end
	local cap = M.granary_cap()
	if P.food > cap then
		local sold = math.floor(P.food - cap)
		local g = sold * M.FOOD_PRICE.sell
		P.treasury = P.treasury + g
		P.food = cap
		line("The granary is full: " .. sold .. " stores of surplus grain sold for " .. g .. " crowns.", "coin")
	end
	local fed = true
	if P.food < 0 then
		fed = false
		P.crisis = math.ceil(-P.food)
		P.food = 0
		line("The granary is empty. The Eastmarch is " .. P.crisis .. " stores short. You must decide what to do.", "bad")
	end
	if P.rationed then P.rationed = P.rationed - 1; if P.rationed <= 0 then P.rationed = nil end end

	-- building
	for _, s in ipairs(M.SITES) do
		local site = P.sites[s.id]
		if site.work > 0 then
			site.work = site.work - 1
			if site.work == 0 then
				site.stage = site.stage + 1
				line(s.name .. " is now " .. M.STAGES[site.stage]:lower() .. ".", "level")
			end
		end
	end

	-- safety follows the strength of your army against the threat, and your walls
	local threat = S.war and S.war.threat or 20
	local ratio = math.min(1, (M.war and M.war.strength("field") or 0) / (threat * 1.2 + 15))
	local target = 20 + 45 * ratio + 20 * f("walls") + 10 * f("barracks") + 5 * f("roads")
	P.safety = clamp(math.floor(P.safety + (target - P.safety) * 0.5 + 0.5), 0, 100)

	-- morale drifts toward what people feel about their lives
	local peas = 50 + M.LAND_TAX[P.land_tax][3] * 3 + f("temple") * 12 + (P.safety - 50) / 4
		+ (fed and 4 or -15) + (P.rationed and -8 or 0) + (season == 4 and -6 or 0) + (season == 3 and P.weather == 1 and 6 or 0)
	local town = 50 + M.TOLLS[P.toll][4] * 3 + f("hub") * 10 + (P.safety - 50) / 3 + math.min(10, L.caravans / 2) + (fed and 0 or -10)
	P.m_peasant = clamp(math.floor(P.m_peasant + (peas - P.m_peasant) * 0.35 + 0.5), 0, 100)
	P.m_town = clamp(math.floor(P.m_town + (town - P.m_town) * 0.35 + 0.5), 0, 100)

	-- people come and go
	local pg = 0.012 + (P.m_peasant - 50) / 2500 + (fed and 0.01 or -0.03) + (P.rationed and -0.01 or 0)
	P.peasants = math.floor(clamp(P.peasants * (1 + pg), 300, M.land_cap()))
	local tg = 0.015 + (P.m_town - 50) / 1800 + L.caravans / 400
	P.town = math.floor(clamp(P.town * (1 + tg), 80, M.town_cap()))

	-- the Crown watches
	S.favour = clamp((S.favour or 0) + math.floor(f("keep") * 3) + (P.m_peasant >= 65 and 1 or 0) - (P.m_peasant < 30 and 3 or 0) - (P.treasury < 0 and 3 or 0), 0, 100)

	-- next year's weather is set in spring; summer gives a hint
	if season == 4 then P.weather = roll_weather() end
	if season == 1 then
		local hint = ({ "The fields are green and early - a fine year is coming.", "The crops look ordinary this year.", "A dry spring. The harvest may be poor.", "Black spots on the wheat. Blight." })[P.weather]
		line(hint, P.weather <= 2 and "info" or "bad")
	end

	-- trouble
	P.low_morale = P.m_peasant < 20 and P.low_morale + 1 or 0
	P.in_debt = P.treasury < 0 and P.in_debt + 1 or 0
	if P.in_debt >= 2 then
		for id, n in pairs(S.war.troops) do S.war.troops[id] = math.floor(n * 0.6) end
		M.war.sync()
		line("Unpaid soldiers desert in the night.", "bad")
	end
	P.decrees = 3
	P.festival_held = false
	P.seasons = P.seasons + 1
	P.last = L
	table.insert(P.history, { s = P.seasons, income = L.income, net = L.net, people = P.peasants + P.town })
	while #P.history > 8 do table.remove(P.history, 1) end
	local outcome
	if P.low_morale >= 2 then outcome = "revolt"
	elseif (S.favour or 0) < 20 then outcome = "recall" end
	if P.low_morale == 1 then line("The villages are on the edge of revolt. Lift peasant morale this season!", "bad") end
	if (S.favour or 0) < 30 and not outcome then line("Whispers at court: the King doubts you.", "bad") end
	return out, outcome
end

-- how complete the province is (0..1)
-- what the Eastmarch pays the Crown once you are King (it shows in the exchequer's ledger)
function M.steward_rents()
	if not (S.prov and S.prov.steward) then return 0 end
	return clamp(math.floor(M.ledger().net * 0.25), 180, 300)
end

-- Act 3: a steward runs the Eastmarch for you. No raids to answer, no council to hold:
-- each season he sends the march's surplus and a retinue of trained men.
M.STEWARD = "Sir Aldwin Hale"
function M.steward_season()
	local P = S.prov
	if not P.steward then P.steward = { since = S.week }; M.complete_all() end
	P.crisis = nil
	local W = S.war
	if W then W.raid = nil; W.threat = 0; if W.troops then W.troops.levy = 0 end end
	local L = M.ledger()
	local pay = math.floor(math.max(L.net, 160) * 1.15)
	P.food = math.min(M.granary_cap(), (P.food or 0) + math.max(0, L.harvest - L.eat))
	local reign = S.realm and S.realm.reign
	local out = {}
	if reign then
		-- now it is one duchy among seven: its rents go into the exchequer's books, and a company of men to the army
		reign.army = reign.army + 40
		table.insert(out, { t = M.STEWARD .. " sends the Eastmarch's rents to the exchequer, and 40 trained men.", k = "coin" })
	else
		P.treasury = P.treasury + pay
		if W and W.troops then
			W.troops.men = math.min(160, (W.troops.men or 0) + 4)
			W.troops.archer = math.min(160, (W.troops.archer or 0) + 4)
		end
		table.insert(out, { t = M.STEWARD .. ", your steward, sends the march's surplus: +" .. pay .. " crowns and a retinue (4 men-at-arms, 4 archers).", k = "coin" })
	end
	return out
end

function M.progress()
	local t = 0
	for _, s in ipairs(M.SITES) do t = t + (S.prov.sites[s.id].stage - 1) end
	return t / (#M.SITES * 2)
end

-- losing the province: back to Thornmere as a landholder
function M.depose()
	S.act = 1
	S.prov_lost = (S.prov_lost or 0) + 1
	S.prov = nil
	S.where = nil; S.city = "vale"
end

-- older saves (0.6.x Act 2 never shipped, but keep the dev saves loading)
function M.migrate()
	local P = S.prov
	if not P or P.peasants then return end
	P.food, P.peasants, P.town, P.m_peasant, P.m_town, P.safety = 20, 1600, 250, P.approval or 45, 45, 35
	P.land_tax, P.toll, P.low_morale, P.weather, P.history = P.tax or 2, 2, 0, 2, {}
	for _, s in ipairs(M.SITES) do P.sites[s.id] = P.sites[s.id] or { stage = 1, work = 0 } end
end

return M
