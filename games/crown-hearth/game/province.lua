-- Act 2: governing the Eastmarch. Each turn is a season (13 weeks).
-- Eight building sites go Depleted (1) -> Restoring (2) -> Complete (3); each step takes
-- 2 seasons of work once funded. Province stats feed income, approval and the King's favour.
local M = {}
local S

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end

M.SITES = {
	{ id = "walls", name = "Town walls", cost = { 210, 290 },
	  desc = { "Breached in two places. Raiders walk in.", "Half rebuilt. Fewer guards needed.", "Whole again. Troops cost half as much to keep." } },
	{ id = "hub", name = "Trade hub", cost = { 180, 320 },
	  desc = { "An empty, muddy square.", "Stalls and warehouses rising.", "A grand bazaar. The richest market in the realm." } },
	{ id = "bridge", name = "Border bridge", cost = { 150, 250 },
	  desc = { "The span is broken. No trade crosses.", "A timber span. Caravans trickle across.", "A stone bridge and toll gate. Trade pours in." } },
	{ id = "inn", name = "Caravanserai", cost = { 110, 210 },
	  desc = { "A burned shell.", "Re-roofed and taking guests.", "A busy inn where merchants and envoys stop." } },
	{ id = "farms", name = "Farmland", cost = { 80, 150 },
	  desc = { "Fallow and overgrown.", "Ploughed and planted.", "Golden harvests. Full bellies, happy people." } },
	{ id = "keep", name = "Governor's keep", cost = { 140, 270 },
	  desc = { "Crumbling. Not fit to host a lord.", "Under repair.", "Restored, banners flying. Nobles come to call." } },
	{ id = "barracks", name = "Barracks", cost = { 100, 210 },
	  desc = { "Tumbledown huts.", "A timber yard and drill ground.", "Stone barracks. Your soldiers train every day." } },
	{ id = "temple", name = "Temple", cost = { 80, 180 },
	  desc = { "A roofless ruin.", "Being rebuilt.", "Restored. Order and good cheer return." } },
}
M.SITE_BY_ID = {}
for _, s in ipairs(M.SITES) do M.SITE_BY_ID[s.id] = s end
M.STAGES = { "Depleted", "Restoring", "Complete" }
M.TAX = { { "Low", 0.6, 4 }, { "Fair", 1.0, 0 }, { "Heavy", 1.5, -8 } }
M.WORK = 2   -- seasons per stage

function M.bind(state) S = state end
function M.active() return S and S.act == 2 and S.prov ~= nil end
function M.stage(id) return S.prov.sites[id].stage end
local function st(id) return S.prov.sites[id].stage end
-- benefit factor of a site: 0 depleted, 0.5 restoring, 1 complete
local function f(id) return (st(id) - 1) / 2 end

function M.start()
	S.act = 2
	-- start on the first week of the next season
	S.week = math.floor((S.week - 1) / 13) * 13 + 14
	S.slot = 1
	local sites = {}
	for _, s in ipairs(M.SITES) do sites[s.id] = { stage = 1, work = 0 } end
	S.prov = {
		treasury = 600, tax = 2, approval = 45, order = 40, army = 20, prosperity = 10,
		decrees = 3, seasons = 0, low_approval = 0, in_debt = 0, sites = sites, festival_held = false,
	}
	S.favour = math.max(S.favour or 0, 60)
end

-- income and costs this season, itemised
function M.ledger()
	local P = S.prov
	local tax = math.floor((100 + P.prosperity * 7) * M.TAX[P.tax][2])
	local trade_mult = 0.4 + f("bridge") * 1.6        -- a broken bridge strangles trade
	local trade = math.floor((f("hub") * 260 + f("inn") * 110 + f("bridge") * 130) * trade_mult)
	local upkeep = math.floor(P.army * 1.5 * (1 - f("walls") * 0.5)) + 20
	return { tax = tax, trade = trade, upkeep = upkeep, net = tax + trade - upkeep }
end

function M.defence()
	local P = S.prov
	return math.floor(P.army * (1 + f("walls") * 1.5) + f("barracks") * 10)
end

-- funding the next stage of a site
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
	P.approval = clamp(P.approval + 2, 0, 100)
	return true, "Work begins on the " .. M.SITE_BY_ID[id].name:lower() .. ". It will take two seasons."
end

function M.set_tax(i) S.prov.tax = clamp(i, 1, 3) end

local function use_decree()
	if S.prov.decrees <= 0 then return false end
	S.prov.decrees = S.prov.decrees - 1
	return true
end

function M.festival()
	local P = S.prov
	if P.decrees <= 0 then return false, "No decrees left this season." end
	if P.festival_held then return false, "You already held a festival this season." end
	if P.treasury < 80 then return false, "A festival costs 80 crowns." end
	use_decree()
	P.treasury = P.treasury - 80
	P.festival_held = true
	P.approval = clamp(P.approval + 14 + f("temple") * 6, 0, 100)
	S.favour = clamp((S.favour or 0) + 2, 0, 100)
	return true, "Bonfires, music and roasted oxen. The Eastmarch dances until dawn. (approval up)"
end

function M.tribute()
	local P = S.prov
	if P.decrees <= 0 then return false, "No decrees left this season." end
	if P.treasury < 100 then return false, "Tribute fit for a king costs 100 crowns." end
	use_decree()
	P.treasury = P.treasury - 100
	S.favour = clamp((S.favour or 0) + 8 + f("keep") * 4, 0, 100)
	return true, "A wagon of silver rolls toward Thornmere. The King will hear of your loyalty. (royal favour up)"
end

function M.muster()
	local P = S.prov
	if P.decrees <= 0 then return false, "No decrees left this season." end
	if P.treasury < 60 then return false, "Mustering costs 60 crowns." end
	use_decree()
	P.treasury = P.treasury - 60
	local gain = 8 + math.floor(f("barracks") * 12)
	P.army = P.army + gain
	P.approval = clamp(P.approval - 2, 0, 100)
	return true, "You raise " .. gain * 10 .. " men. (army +" .. gain .. ")"
end

-- petitioner cases: { text, { label, approval, order, treasury } x3 }
M.CASES = {
	{ "A miller is caught selling short measures of flour.",
	  { { "Mercy: a warning", 3, -3, 0 }, { "Law: the stocks", -1, 5, 0 }, { "Coin: a heavy fine", -3, 1, 40 } } },
	{ "Two farmers both claim the same flooded meadow.",
	  { { "Split it between them", 4, 1, 0 }, { "Old deeds: the elder wins", -1, 4, 0 }, { "Sell it to the crown", -4, 0, 60 } } },
	{ "An elven trader is accused of cheating at dice.",
	  { { "Dismiss it: no proof", 1, -1, 0 }, { "Hear witnesses properly", 2, 4, 0 }, { "Confiscate his goods", -3, 2, 50 } } },
	{ "A widow begs relief from this season's tax.",
	  { { "Forgive her tax", 5, 0, -10 }, { "The law is the law", -3, 3, 0 }, { "Give her work at the keep", 3, 1, -5 } } },
	{ "Deserters from your levy are found hiding in a barn.",
	  { { "Pardon them", 3, -4, 0 }, { "Flog and return them", -2, 6, 0 }, { "Fine their families", -5, 3, 30 } } },
	{ "A guild of masons wants a monopoly on town building.",
	  { { "Refuse: open trade", 2, 0, 0 }, { "Grant it for a fee", -2, 1, 70 }, { "Grant it to bind them", 0, 3, 0 } } },
}

function M.new_case()
	if S.prov.decrees <= 0 then return nil, "No decrees left this season." end
	return math.random(#M.CASES)
end

function M.rule(case, choice)
	local c = M.CASES[case][2][choice]
	local P = S.prov
	use_decree()
	P.approval = clamp(P.approval + c[2] * 2, 0, 100)
	P.order = clamp(P.order + c[3] * 2, 0, 100)
	P.treasury = P.treasury + c[4]
	return "It is decided: " .. c[1]:lower() .. "."
end

-- the season ends: build, earn, judge. Returns summary lines and an outcome ("revolt", "recall" or nil)
function M.end_season()
	local P = S.prov
	local out = {}
	local function line(t, k) table.insert(out, { t = t, k = k or "info" }) end
	local L = M.ledger()
	P.treasury = P.treasury + L.net
	if P.treasury > 0 then S.coin = S.coin + 40 end   -- the governor's stipend
	line("Treasury: taxes +" .. L.tax .. ", trade +" .. L.trade .. ", upkeep -" .. L.upkeep .. " (now " .. P.treasury .. " crowns)", L.net >= 0 and "coin" or "bad")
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
	-- the province responds
	local appr = M.TAX[P.tax][3] + math.floor(f("farms") * 6 + f("temple") * 6) + math.floor((50 - P.approval) / 10)
	if P.treasury < 0 then appr = appr - 6 end
	P.approval = clamp(P.approval + appr, 0, 100)
	P.order = clamp(P.order + math.floor(f("temple") * 5 + f("walls") * 4) - (P.army < 15 and 4 or 0) + math.floor((45 - P.order) / 10), 0, 100)
	local before = P.prosperity
	P.prosperity = clamp(P.prosperity + 2 + math.floor(f("farms") * 4 + f("hub") * 6 + f("bridge") * 3 + f("inn") * 2) + (P.order > 60 and 1 or 0) - (P.order < 25 and 3 or 0), 0, 100)
	S.favour = clamp((S.favour or 0) + math.floor(f("keep") * 4) + (P.approval >= 60 and 2 or 0) - (P.approval < 30 and 4 or 0), 0, 100)
	if P.prosperity > before then line("Prosperity rises to " .. P.prosperity .. ".", "good") end
	-- events
	if chance(0.35) then
		if M.defence() < 30 and chance(0.6) then
			local loss = math.min(math.max(0, P.treasury), 40 + math.random(40))
			P.treasury = P.treasury - loss
			P.approval = clamp(P.approval - 6, 0, 100)
			line("Raiders from the border hills slipped through the broken walls and took " .. loss .. " crowns.", "bad")
		elseif st("bridge") >= 2 then
			local g = 30 + math.random(40)
			P.treasury = P.treasury + g
			line("An elven caravan paid handsomely to cross your bridge. (+" .. g .. ")", "coin")
		elseif st("farms") >= 2 then
			P.approval = clamp(P.approval + 4, 0, 100)
			line("A fine harvest. The villages bless your name.", "good")
		end
	end
	-- trouble
	P.low_approval = P.approval < 25 and P.low_approval + 1 or 0
	P.in_debt = P.treasury < 0 and P.in_debt + 1 or 0
	if P.in_debt >= 2 then
		P.army = math.max(5, math.floor(P.army * 0.6))
		line("Unpaid soldiers desert in the night.", "bad")
	end
	P.decrees = 3
	P.festival_held = false
	P.seasons = P.seasons + 1
	local outcome
	if P.low_approval >= 2 then outcome = "revolt"
	elseif (S.favour or 0) < 20 then outcome = "recall" end
	if P.low_approval == 1 then line("The people are on the edge of revolt. Raise approval this season!", "bad") end
	if (S.favour or 0) < 30 and not outcome then line("Whispers at court: the King doubts you.", "bad") end
	return out, outcome
end

-- how complete the province is (0..1), for the journal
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
	S.where = nil
end

return M
