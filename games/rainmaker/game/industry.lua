-- Companies outside IT (0.7.0, owner's call 10 Dec 2026): defence & aerospace, clean energy, data
-- centres, pharma contract manufacturing (films follow with the star art). The data is in
-- game/sectors.lua; this is the machinery the IT engine (game/biz.lua) calls into:
--   who buys from each sector (new clients, and the world's companies reused across industries),
--   two new kinds of contract (recurring supply by the unit, and one-off projects billed as built),
--   plants you build with your own cash and the credit line, approvals, field trials,
--   qualification batches, lowest-price tenders, and each sector's events.
local U = require("game.util")
local D = require("game.data")
local E = require("game.econ")
local W = require("game.world")
local SX = require("game.sectors")
local M = {}
local SIM_MOD, BIZ_MOD = "game.sim", "game.biz"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local function B() return require(BIZ_MOD) end
local FILMS_MOD = "game.films"
local function FILMS() return require(FILMS_MOD) end

------------------------------------------------------------------ numbers
-- cost of goods as a share of revenue: materials for projects; power, upkeep and consumables for
-- supply from a plant; "soft" is recurring work with no plant behind it (software, O&M)
M.COGS = {
	defence = { recurring = 0.45, project = 0.5, soft = 0.15 },
	energy = { recurring = 0.1, project = 0.8, soft = 0.15 },
	dc = { recurring = 0.32, project = 0.78, soft = 0.2 },
	pharma = { recurring = 0.45, project = 0.3, soft = 0.18 },
	film = { recurring = 0.2, project = 0.5, soft = 0.2 },
}
-- a year's revenue one person carries (lakh); a plant or a farm does much of the work itself
M.LAB = {
	defence = { recurring = 45, project = 40 }, energy = { recurring = 60, project = 110 }, dc = { recurring = 70, project = 140 },
	pharma = { recurring = 45, project = 35 }, film = { recurring = 60, project = 40 },
}
M.ASSET_LAB = { defence = 1.5, energy = 5, dc = 3, pharma = 1.5, film = 2 }
-- a plant (not sold by the unit) carries this much yearly revenue per rupee it cost
M.TURN = { defence = 1.8, energy = 1, dc = 1, pharma = 1.1, film = 1.5 }
M.KIND_NAME = { services = "Services", product = "Product", recurring = "Supply contract", project = "Project" }
-- titles of the people you meet at each sector's clients
M.TITLES = {
	forces = { "Director General (Procurement)", "Additional Secretary (Defence Production)", "Brigadier, Procurement", "Commodore, Acquisitions" },
	police = { "Inspector General (Modernisation)", "Additional DGP", "Commandant" },
	primes = { "Chief Procurement Officer", "Programme Director", "Head of Supply Chain" },
	oems = { "VP Industrial Partnerships", "Offsets Director", "Head of India Sourcing" },
	airlines = { "Chief Technical Officer", "Head of Engineering", "VP Maintenance" },
	lessors = { "Head of Technical Assets", "Chief Operating Officer" },
	space = { "Programme Director", "Chief Executive", "Head of Missions" },
	export = { "Defence Attache", "Procurement Mission Chief" },
	central = { "Director (Projects)", "Chairman & MD", "Executive Director (Renewables)" },
	discoms = { "Managing Director", "Director (Commercial)", "Chief Engineer" },
	industry = { "Chief Sustainability Officer", "CFO", "Head of Energy" },
	sme = { "Owner", "Plant Head", "Managing Director" },
	oil = { "Director (New Energy)", "Head of Green Hydrogen", "Executive Director" },
	utilities = { "Head of Procurement", "Chief Commercial Officer" },
	transport = { "Managing Director", "Chief Engineer (Electrical)" },
	hyperscalers = { "Head of Capacity Planning", "Director of Infrastructure", "VP Data Centres" },
	banks = { "Chief Information Officer", "Head of Infrastructure" },
	ailabs = { "Founder & CEO", "Head of Compute", "CTO" },
	telcos = { "CTO", "Head of Network", "Chief Digital Officer" },
	gov = { "Mission Director", "Joint Secretary (IT)", "CEO" },
	enterprise = { "CIO", "Head of Infrastructure", "CTO" },
	bigpharma = { "Head of External Manufacturing", "VP Supply Chain", "Head of Sourcing" },
	biotech = { "Founder & CEO", "Head of CMC", "Chief Scientific Officer" },
	generics = { "Head of Supply Chain", "Chief Operating Officer", "Head of Portfolio" },
	midpharma = { "Head of Manufacturing", "VP Operations" },
	-- 0.8.2: film buyers
	ott = { "Head of Content Acquisition", "Director, Original Films", "Chief Content Officer" },
	tv = { "Head of Film Acquisitions", "Head of Programming", "Business Head, Movies" },
	labels = { "Head of Film Music", "Head of A&R", "Chief Executive" },
	distrib = { "Head of Acquisitions", "Managing Director", "Head of Distribution" },
	brands = { "Chief Marketing Officer", "Head of Brand Partnerships", "Marketing Director" },
	studios = { "VFX Producer", "Head of Post-Production", "Head of Vendor Partnerships" },
}

------------------------------------------------------------------ the company's sector
function M.sector_of(co)
	co = co or S().co
	return co and co.sector or "it"
end
function M.is_it(co) return M.sector_of(co) == "it" end
-- what the same jobs are called in each industry (one person, and the team)
local ROLE1 = {
	defence = { eng = "Engineer", sales = "Business developer", csm = "Programme manager", pm = "Product lead" },
	energy = { eng = "Engineer", sales = "Business developer", csm = "Asset manager", pm = "Project manager" },
	dc = { eng = "Facility engineer", sales = "Business developer", csm = "Client success manager", pm = "Build manager" },
	pharma = { eng = "Scientist", sales = "Business developer", csm = "Project manager", pm = "Technical lead" },
	film = { eng = "Crew member", sales = "Rights seller", csm = "Producer", pm = "Development head" },
}
-- 0.8.2: what each of them does, in a sector where the IT words don't fit
local ROLE_JOB = {
	film = {
		eng = "Shoots your films (each needs 2 to 8 crew while it's being made) and does the ad films, post and dubbing you sell. Their talent is the film's craft; short of crew, films come out worse.",
		pm = "Finds and polishes scripts: your best development head lifts every script a little (a writer and a director are hired for each film when you greenlight it).",
		csm = "Runs the set. One producer keeps about two shoots on budget; without one, shoots often run 5-10% over. Also looks after your service clients.",
		sales = "Sells rights, territory by territory: works the deals with platforms, networks, labels and distributors like any salesperson, and finds new buyers in their city. Each seller (up to three) also brings more buyers and about 5% better prices.",
		mkt = "Builds your studio's name, which brings in service work.",
		fin = "Chases what buyers owe you.",
	},
}
-- 0.9.0 (owner's point, 11 Dec): film pay is far below IT pay. Desk research, Dec 2026: film and
-- video editors in Mumbai earn about Rs 2-9 L a year (median Rs 4 L, experienced Rs 8 L, the best
-- Rs 20 L+); line producers and sales people somewhat less than IT's.
local PAY = { film = { eng = 0.3, pm = 0.8, sales = 0.75, csm = 0.7, mkt = 0.7, fin = 0.8 } }
function M.pay_mult(role)
	local p = PAY[M.sector_of()]
	return p and p[role] or 1
end
-- film people at an interview: a real spread, from the very best to the green
function M.film_talent()
	local r = math.random()
	if r < 0.07 then return U.irnd(90, 97) elseif r < 0.22 then return U.irnd(80, 89) elseif r < 0.45 then return U.irnd(70, 79)
	elseif r < 0.8 then return U.irnd(50, 69) end
	return U.irnd(28, 49)
end
function M.role_job(role, co)
	local r = ROLE_JOB[M.sector_of(co)]
	return r and r[role]
end
function M.role_name(role, co)
	local r = ROLE1[M.sector_of(co)]
	return r and r[role] or D.ROLES[role].name
end
function M.role_plural(role, co)
	local s = SX.get(M.sector_of(co))
	return s and s.roles[role] or D.ROLES[role].plural
end
-- the per-sector world state (prices that move with events)
local function sxs(sec)
	local st = S()
	st.sxs = st.sxs or {}
	st.sxs[sec] = st.sxs[sec] or { capex = 1, capex_q = 0, gpu_price = 1 }
	return st.sxs[sec]
end
M.sxs = sxs

------------------------------------------------------------------ clients
local IND_FOR = { forces = "psu", police = "psu", primes = "mfg", oems = "mfg", airlines = "logistics", lessors = "bank", space = "psu", export = "psu",
	central = "psu", discoms = "psu", industry = "mfg", sme = "mfg", oil = "psu", utilities = "psu", transport = "psu",
	hyperscalers = "tech", banks = "bank", ailabs = "tech", telcos = "telecom", gov = "psu", enterprise = "mfg",
	bigpharma = "pharma", biotech = "pharma", generics = "pharma", midpharma = "pharma",
	ott = "telecom", tv = "telecom", labels = "telecom", distrib = "retail", brands = "retail", studios = "tech" }
-- the world's own companies (the IT game's clients) who also buy from a sector, and as what
local REUSE = {
	dc = { bank = "banks", telecom = "telcos", tech = "enterprise", gcc = "enterprise" },
	energy = { mfg = "industry", retail = "sme", logistics = "sme", psu = "industry" },
	pharma = { pharma = "generics" },
	defence = { logistics = "airlines" },
	film = { retail = "brands", telecom = "tv" },
}
-- a sector's buyers join the world the first time you start a company in it. A name that already
-- exists (Saffron Air flies with you and buys from your data centres) is the same company.
function M.ensure_clients(sec)
	if not sec or sec == "it" then return end
	local st = S()
	st.sx_clients = st.sx_clients or {}
	if st.sx_clients[sec] then return end
	st.sx_clients[sec] = true
	local s = SX.get(sec)
	local by_name = {}
	for _, c in ipairs(st.clients) do by_name[c.name] = c end
	for _, kind in ipairs(s.clients) do
		for _, name in ipairs(kind.names) do
			local c = by_name[name]
			if not c then
				local size = kind.tier
				if size == "large" and U.chance(0.3) then size = "ent" elseif size == "mid" and U.chance(0.35) then size = "large" end
				c = { id = W.nid("c"), name = name, ind = IND_FOR[kind.id] or "mfg", size = size, pay = kind.net >= 4 and 3 or U.irnd(0, 2),
					status = "none", city = U.pick(kind.cities), sx_made = true, net = kind.net }
				table.insert(st.clients, c)
				by_name[name] = c
			end
			c.buys = c.buys or {}
			c.buys[sec] = c.buys[sec] or kind.id
		end
	end
	local map = REUSE[sec] or {}
	for _, c in ipairs(st.clients) do
		if not c.sx_made and map[c.ind] and not (c.buys and c.buys[sec]) and (sec ~= "defence" or c.name:find("Airways")) then
			c.buys = c.buys or {}
			c.buys[sec] = map[c.ind]
		end
	end
	if sec == "film" then FILMS().ensure_buyers() end
end
-- does this client buy from the company's sector at all
function M.buyer(cl, co)
	local sec = M.sector_of(co)
	if sec == "it" then return not cl.sx_made end
	return cl.buys ~= nil and cl.buys[sec] ~= nil
end
local TIERS = { "sme", "mid", "large", "ent" }
-- the nearest client tier an offering is sold to
function M.tier(o, size)
	if not o.qty or o.qty[size] then return size end
	local i = 1
	for k, t in ipairs(TIERS) do if t == size then i = k end end
	for d = 1, 3 do
		for _, j in ipairs({ i - d, i + d }) do local t = TIERS[j]; if t and o.qty[t] then return t end end
	end
	return size
end
function M.fits(cl, o)
	if not o.sector then return not cl.sx_made end
	local kid = cl.buys and cl.buys[o.sector]
	if not kid then return false end
	local k = SX.client_kind(o.sector, kid)
	if not k or not k.buys then return true end
	for _, p in ipairs(k.buys) do if p == o.practice then return true end end
	return false
end
-- swap an offering for one this client buys (from what you sell); nil when nothing fits
function M.fit_offering(cl, oid)
	local o = D.offering(oid)
	if not o.sector or M.fits(cl, o) then return oid end
	local ok = {}
	for _, x in ipairs(B().live_offerings()) do if M.fits(cl, x) then table.insert(ok, x.id) end end
	return #ok > 0 and U.pick(ok) or nil
end
function M.client_title(cl)
	-- 0.8.2: what they buy from the company on screen decides who you meet (a bank's CIO buys IT,
	-- its marketing chief buys brand films)
	local sec = M.sector_of()
	local kid = sec ~= "it" and cl.buys and cl.buys[sec]
	if not kid and cl.sx_made then for _, v in pairs(cl.buys or {}) do kid = v end end
	return kid and M.TITLES[kid]
end
-- the client's payment terms in months (state power companies pay in four to six)
function M.net(cl)
	return cl.net
end
-- government and big public buyers run lowest-price tenders
function M.tender_chance(cl, o)
	if o.tender then return 1 end
	local kid = cl.buys and cl.buys[o.sector]
	local k = kid and SX.client_kind(o.sector, kid)
	if k and cl.sx_made then return k.tender end
	return cl.ind == "psu" and 0.8 or 0.15
end

------------------------------------------------------------------ deal parts
function M.part_value(cl, o, scale, cred)
	-- a film's rights are priced off the film (game/films.lua)
	if o.gate == "film" then return FILMS().part_value(cl, o) end
	local st = S()
	local r = E.r(st.econ)
	local city = D.city(cl.city)
	local q = o.qty[M.tier(o, cl.size)] or { 1, 1 }
	scale = scale or 1
	local pt = { oid = o.id, kind = o.kind }
	-- an unknown supplier gets a small first order; it grows with your name and your team
	local start = U.clamp(cred / 18, 0.2, 1)
	if o.kind == "services" then
		local want = U.rnd(q[1], q[2]) * scale
		pt.fte = math.max(1, math.floor(math.min(want, math.max(q[1] * 0.5, cred)) + 0.5))
		pt.rate = U.round(U.rnd(o.price[1], o.price[2]) * city.svc * (o.prem or 1) * (0.85 + r.size * 0.15) * st.econ.wage_index ^ 0.8, 2)
		pt.fee = U.round(pt.fte * pt.rate, 1)
		pt.acv = pt.fee * 12
		pt.months = U.irnd(o.months[1], o.months[2])
		return pt
	end
	-- abroad pays more, but not services-style multiples: kit and power are traded goods
	local abroad = city.country ~= "IN" and (1 + (city.prd - 1) * 0.2) or 1
	local px = (o.practice == "gpu" and sxs("dc").gpu_price or 1)
	pt.uprice = U.round(U.rnd(o.price[1], o.price[2]) * (o.prem or 1) * (0.9 + r.size * 0.1) * abroad * px, 3)
	pt.months = o.kind == "recurring" and U.irnd(o.years[1], o.years[2]) * 12 or U.irnd(o.months[1], o.months[2])
	local floor_u = q[1] * (q[1] >= 2 and 0.5 or 1)
	local units = math.max(floor_u, U.rnd(q[1], q[2]) * scale * start)
	-- clients ask for what your plants (built or being built) can still take
	if o.asset then
		local room = M.room(o.asset)
		if M.per_unit(o.asset) then units = math.min(units, math.max(floor_u * 0.5, room / (o.use or 1)))
		else
			local yearly = pt.uprice * (o.kind == "project" and 12 / pt.months or 1)
			units = math.min(units, math.max(floor_u * 0.5, room / math.max(0.001, yearly)))
		end
	end
	units = units >= 10 and math.floor(units + 0.5) or units >= 1 and math.floor(units * 10 + 0.5) / 10 or math.max(0.01, math.floor(units * 100 + 0.5) / 100)
	pt.units = units
	if o.kind == "recurring" then
		pt.sub = U.round(units * pt.uprice, 1)
		pt.acv = pt.sub
	else
		pt.total = U.round(units * pt.uprice, 1)
		pt.acv = pt.total * 12 / pt.months
	end
	return pt
end
-- people a contract needs to deliver (services: the engineers it names)
function M.crew(k)
	if k.kind == "services" then return k.fte or 0 end
	if k.kind == "product" then return 0 end
	local o = D.offering(k.oid)
	if o.gate == "film" then return 0 end
	local sec = o.sector or "defence"
	local lab = (M.LAB[sec] or M.LAB.defence)[k.kind] or 50
	if o.asset then lab = lab * (M.ASSET_LAB[sec] or 1) end
	local acv = k.kind == "project" and (k.total or 0) * 12 / math.max(1, k.months) or (k.sub or 0)
	return math.max(1, math.floor(acv / lab + 0.5))
end

------------------------------------------------------------------ plants
function M.per_unit(aid) local a = SX.asset(aid); return a and a.per ~= nil end
function M.assets(co) co = co or S().co; co.assets = co.assets or {}; return co.assets end
local function up(x) return x.built and not (x.down and x.down > S().q) and not (x.warning and x.warning > S().q) end
-- what you can supply from plants of one kind: units for farms and halls, yearly revenue for plants
function M.capacity(aid, co)
	local n = 0
	for _, x in ipairs(M.assets(co)) do
		if x.aid == aid and up(x) then
			n = n + (M.per_unit(aid) and x.units or x.cost * (M.TURN[SX.asset(aid).sector] or 1))
		end
	end
	return n
end
function M.planned(aid, co)
	for _, x in ipairs(M.assets(co)) do if x.aid == aid then return true end end
	return false
end
-- what your contracts take from those plants
function M.used(aid, co)
	co = co or S().co
	local n = 0
	for _, k in ipairs(co.contracts) do
		local o = D.offering(k.oid)
		if o.asset == aid and k.left > 0 then
			if M.per_unit(aid) then n = n + (k.units or 0) * (o.use or 1)
			else n = n + (k.kind == "project" and (k.total or 0) * 12 / math.max(1, k.months) or (k.sub or 0)) end
		end
	end
	return n
end
function M.free(aid, co) return math.max(0, M.capacity(aid, co) - M.used(aid, co)) end
-- what's left to sell, counting plants still being built
function M.room(aid, co)
	local n = 0
	for _, x in ipairs(M.assets(co)) do
		if x.aid == aid then n = n + (M.per_unit(aid) and x.units or x.cost * (M.TURN[SX.asset(aid).sector] or 1)) end
	end
	return math.max(0, n - M.used(aid, co))
end
-- the share of what you sold that your plants can actually deliver this month
function M.coverage(aid, co)
	local used = M.used(aid, co)
	if used <= 0 then return 1 end
	return math.min(1, M.capacity(aid, co) / used)
end
function M.unit_name(a) return a.per or "plant" end
function M.quote(aid, units)
	local a = SX.asset(aid)
	local x = sxs(a.sector)
	local mult = (x.capex_q or 0) > S().q and (x.capex or 1) or 1
	local mid = (a.capex[1] + a.capex[2]) / 2
	local cost = U.round(mid * (a.per and units or 1) * mult, 0)
	return cost, math.floor((a.build_q[1] + a.build_q[2]) / 2 + 0.5)
end
-- pay part of a plant: cash first, then the credit line; returns what was paid
function M.pay_capex(x, amount)
	local co = S().co
	amount = math.min(amount, x.cost - x.paid)
	if amount <= 0 then return 0 end
	if co.cash < amount then B().borrow(amount - math.max(0, co.cash)) end
	local can = math.max(0, math.min(amount, co.cash))
	co.cash = co.cash - can
	x.paid = x.paid + can
	co.mis.capex = (co.mis.capex or 0) + can
	co.mis.paid_out = co.mis.paid_out + can
	return can
end
-- a fifth up front, the rest each quarter as it's built
function M.can_build(aid, units)
	local cost = M.quote(aid, units)
	local co = S().co
	local need = cost * 0.2
	return co.cash + math.max(0, B().credit_limit() - co.loan) >= need, need
end
function M.build(aid, units)
	local a = SX.asset(aid)
	local cost, q = M.quote(aid, units)
	local x = { id = W.nid("as"), aid = aid, name = a.name, units = a.per and units or 1, cost = cost, paid = 0, q_left = q, q_total = q, built = false, started = S().q }
	table.insert(M.assets(), x)
	M.pay_capex(x, cost * 0.2)
	sim().milestone("first_plant")
	return x
end
-- the bank lends against plants as well as receivables
function M.book(co)
	local n = 0
	for _, x in ipairs(M.assets(co)) do n = n + x.paid end
	-- and against films being made
	return n + FILMS().book(co or S().co)
end
-- seats for the people who run your plants
function M.seats(co)
	local n = 0
	for _, x in ipairs(M.assets(co)) do
		if x.built then n = n + (M.per_unit(x.aid) and math.floor(x.cost / 1500) or math.max(60, math.floor(x.cost / 150))) end
	end
	return n
end
-- running a plant costs money whether or not it's full
function M.upkeep_month(co)
	local n = 0
	for _, x in ipairs(M.assets(co)) do if x.built then n = n + x.cost * 0.012 / 12 end end
	return n
end
local function asset_quarter(rep)
	local co = S().co
	for _, x in ipairs(M.assets(co)) do
		if not x.built then
			local due = (x.cost - x.paid) / math.max(1, x.q_left)
			local got = M.pay_capex(x, due)
			local a = SX.asset(x.aid)
			if got < due * 0.95 then
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, x.name .. ": construction stalled. You couldn't pay this quarter's " .. U.money(due) .. "; the bank's line is used up.")
			elseif (a.sector == "energy" or a.sector == "dc") and U.chance(0.12) and not x.delayed then
				-- land, grid connection and approvals push commissioning back
				x.delayed = true
				x.q_left = x.q_left + 1
				x.cost = U.round(x.cost * 1.03, 0)
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, x.name .. ": the grid connection slipped a quarter (and costs a little more).")
			else
				x.q_left = x.q_left - 1
				if x.q_left <= 0 then
					x.built = true
					W.news(co.name .. " commissions its " .. x.name:lower() .. (a.per and (" (" .. U.round(x.units, 0) .. " " .. a.per .. ")") or "") .. ".", "good")
					rep.built = rep.built or {}
					table.insert(rep.built, x.name)
					if x.aid == "solar_farm" and M.capacity("solar_farm") >= 1000 then sim().milestone("gigawatt") end
				end
			end
		end
	end
end

------------------------------------------------------------------ what you can sell now
function M.approved(o, co)
	co = co or S().co
	return o.gate ~= "approval" or (co.approved and co.approved[o.id]) == true
end
-- why an offering isn't sellable yet (nil when it is)
function M.blocked(o, co)
	co = co or S().co
	if o.gate == "film" then
		if not FILMS().has_unsold(o.id, co) then return "needs a film in your slate with these rights unsold" end
	end
	if not M.approved(o, co) then
		if co.approving and co.approving[o.id] then return "waiting for the regulator's approval" end
		return "needs the aviation regulator's approval"
	end
	if o.asset and not M.planned(o.asset, co) then return "needs a " .. SX.asset(o.asset).name:lower() end
	return nil
end
M.APPROVAL_FEE = 60
function M.apply_approval(oid)
	local co = S().co
	co.approving = co.approving or {}
	co.approving[oid] = S().q + 1
	B().spend(M.APPROVAL_FEE, "approval")
end
local function approvals_quarter(rep)
	local co = S().co
	for oid, q in pairs(co.approving or {}) do
		if S().q >= q then
			co.approving[oid] = nil
			local o = D.offering(oid)
			if U.chance(0.7 + B().capability(o) / 300) then
				co.approved = co.approved or {}
				co.approved[oid] = true
				rep.approvals = rep.approvals or {}
				table.insert(rep.approvals, o.name)
				W.news(co.name .. " gets regulator approval for " .. o.name:lower() .. ".", "good")
			else
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, "The regulator wants more on " .. o.name .. ". Apply again (a stronger team helps).")
			end
		end
	end
end

------------------------------------------------------------------ field trials
-- a deal that needs trials stops short of "ready" and goes into trials at quarter end
function M.trial_pass_chance(d)
	return U.clamp(0.3 + B().deal_capability(d) / 140, 0.2, 0.92)
end
local function trials_quarter(rep)
	local co = S().co
	for _, d in ipairs(co.deals) do
		if d.trial and d.trial <= S().q then
			d.trial = nil
			local cl = W.client(d.client)
			if U.chance(M.trial_pass_chance(d)) then
				d.trial_ok = true
				d.ready = true
				sim().milestone("trials_passed")
				rep.trials = rep.trials or {}
				table.insert(rep.trials, { ok = true, name = cl.name, what = D.offering(d.oid).name })
			else
				d.prog = 0
				d.heat = d.heat - 30
				rep.trials = rep.trials or {}
				table.insert(rep.trials, { ok = false, name = cl.name, what = D.offering(d.oid).name })
			end
		end
	end
end

------------------------------------------------------------------ cross-sector work
-- with companies in two sectors, what one sells helps the other win (game/sectors.lua M.CROSS)
function M.cross_note(oid)
	local st = S()
	for _, l in ipairs(SX.CROSS) do
		local other = l[1] == oid and l[2] or l[2] == oid and l[1] or nil
		if other then
			for _, co in ipairs(st.cos or {}) do
				if co ~= st.co then
					for _, x in ipairs(co.offerings) do if x == other then return l[3], co end end
				end
			end
		end
	end
end

------------------------------------------------------------------ events
local function contracts_where(co, pred)
	local out = {}
	for _, k in ipairs(co.contracts) do if k.left > 0 and pred(k, D.offering(k.oid)) then table.insert(out, k) end end
	return out
end
local function wave(cat, q, lift)
	local c = S().econ.cats[cat]
	if c then c.wave = math.max(c.wave, q); c.demand = U.clamp(c.demand + (lift or 0.25), 0.35, 1.8) end
end
local function sag(cat, by)
	local c = S().econ.cats[cat]
	if c then c.demand = U.clamp(c.demand - by, 0.35, 1.8) end
end
-- a new deal from one kind of client, if you sell something they buy
local function spawn(kinds, practices, stage, heat)
	local co = S().co
	local offers = {}
	for _, o in ipairs(B().live_offerings()) do
		for _, p in ipairs(practices) do if o.practice == p then table.insert(offers, o) end end
	end
	if #offers == 0 then return nil end
	local pool = {}
	for _, cl in ipairs(S().clients) do
		local kid = cl.buys and cl.buys[co.sector]
		if kid and cl.status ~= "client" then
			for _, k in ipairs(kinds) do if k == kid then table.insert(pool, cl) end end
		end
	end
	if #pool == 0 then return nil end
	local cl = U.pick(pool)
	local ok = {}
	for _, o in ipairs(offers) do if M.fits(cl, o) then table.insert(ok, o) end end
	if #ok == 0 then return nil end
	local d = B().new_deal(cl, U.pick(ok).id, "inbound", nil, stage or 2)
	d.heat = math.max(d.heat, heat or 70)
	return d
end
M.EVENTS = {
	defence = {
		function()
			wave("defence_uav", 4, 0.35); wave("defence_elec", 4, 0.2)
			local d = spawn({ "forces", "police" }, { "uav", "elec" }, 3, 85)
			if d then d.emergency = true; d.heat = 90 end
			return "Border flare-up: the forces are buying drones and counter-drone kit fast, for a year." .. (d and (" " .. W.client(d.client).name .. " has called you.") or ""), "info"
		end,
		function()
			local up_ = U.chance(0.6)
			for _, p in ipairs({ "uav", "elec", "aero", "space", "sim" }) do if up_ then wave("defence_" .. p, 2, 0.08) else sag("defence_" .. p, 0.1) end end
			return up_ and "Defence budget: capital spending is up this year." or "Defence budget: capital spending is cut this year.", up_ and "good" or "bad"
		end,
		function()
			local d = spawn({ "export" }, { "uav", "elec", "sim" }, 2, 75)
			if not d then return nil end
			return "Export breakthrough: " .. W.client(d.client).name .. " asks you for a quote.", "good"
		end,
		function()
			local co = S().co
			local ks = contracts_where(co, function(k) return (W.client(k.client).buys or {}).defence == "airlines" end)
			if #ks == 0 then return nil end
			local k = U.pick(ks)
			local cl = W.client(k.client)
			local lost = 0
			for _, i in ipairs(co.invoices) do
				if not i.paid and i.client == cl.id then lost = lost + i.amount * 0.6; i.amount = U.round(i.amount * 0.4, 2) end
			end
			k.left = 0; k.dead = true
			return cl.name .. " collapses. Your maintenance contract ends and " .. U.money(lost) .. " of what it owes you is gone.", "bad"
		end,
		function()
			local co = S().co
			local big
			for _, d in ipairs(co.deals) do if not d.frozen and (not big or d.tcv > big.tcv) then big = d end end
			if not big or big.tcv < 500 then return nil end
			big.frozen = S().q + U.irnd(2, 4)
			return "Procurement probe: the " .. W.client(big.client).name .. " deal is frozen while it's investigated.", "bad"
		end,
	},
	energy = {
		function()
			local x = sxs("energy")
			x.capex = 0.85; x.capex_q = S().q + 4
			return "Panel prices crash: solar and storage cost 15% less to build for a year.", "good"
		end,
		function()
			local co = S().co
			local hit = {}
			for _, i in ipairs(co.invoices) do
				local cl = W.client(i.client)
				if not i.paid and cl.ind == "psu" and (cl.buys or {}).energy == "discoms" then
					hit[cl.name] = true
					i.pay = i.pay + U.irnd(6, 9)
				end
			end
			local name = next(hit)
			if not name then return nil end
			return "Payment crisis: " .. name .. " has stopped paying its power bills for now. Expect your money in six to nine months.", "bad"
		end,
		function()
			local mw = 0
			for _, x in ipairs(M.assets()) do if x.aid == "solar_farm" and up(x) then mw = mw + x.units end end
			if mw <= 0 then return nil end
			local bonus = U.round(mw * 0.8, 1)
			local co = S().co
			co.cash = co.cash + bonus; co.mis.rev = co.mis.rev + bonus; co.mis.rev_rec = (co.mis.rev_rec or 0) + bonus; co.mis.collect = co.mis.collect + bonus
			return "Heatwave: power exchange prices spike and your spare solar output earns an extra " .. U.money(bonus) .. ".", "good"
		end,
		function()
			local farms = {}
			for _, x in ipairs(M.assets()) do if (x.aid == "solar_farm" or x.aid == "bess") and up(x) then table.insert(farms, x) end end
			if #farms == 0 then return nil end
			local x = U.pick(farms)
			x.down = S().q + 1
			local repair = U.round(x.cost * 0.03 * 0.5, 0)
			B().spend(repair, "repairs")
			return "Cyclone: your " .. x.name:lower() .. " is damaged and offline for a quarter. Insurance pays half the repairs; you pay " .. U.money(repair) .. ".", "bad"
		end,
		function()
			if M.capacity("solar_farm") <= 0 then return nil end
			sxs("energy").curtail_q = S().q + 1
			return "Grid curtailment: the grid can't take all your solar power next quarter (about a fifth is lost).", "bad"
		end,
		function()
			wave("energy_h2", 6, 0.4)
			return "Hydrogen subsidy: the government pays per kilo of green hydrogen. Electrolyser demand jumps.", "info"
		end,
	},
	dc = {
		function()
			local x = sxs("dc")
			x.gpu_price = U.round(x.gpu_price * 0.6, 3)
			return "A new chip generation: older GPUs now rent for about 40% less. New GPU contracts are priced down.", "bad"
		end,
		function()
			wave("dc_gpu", 4, 0.45)
			local d = spawn({ "ailabs", "hyperscalers", "gov" }, { "gpu" }, 2, 80)
			return "AI boom: everyone wants GPUs and chips are scarce." .. (d and (" " .. W.client(d.client).name .. " wants capacity.") or ""), "good"
		end,
		function()
			sag("dc_gpu", 0.45)
			sxs("dc").winter_q = S().q + 4
			return "AI winter: GPU demand halves; contracts won't renew easily for a year.", "bad"
		end,
		function()
			local co = S().co
			local ks = contracts_where(co, function(_, o) return o.asset == "campus" or o.asset == "gpu_cluster" end)
			if #ks == 0 then return nil end
			local k = U.pick(ks)
			k.sat = math.max(0, k.sat - 25)
			local credit = U.round((k.sub or 0) / 12, 1)
			B().spend(credit, "credits")
			return "Outage: a cooling failure takes down " .. W.client(k.client).name .. "'s racks. You pay " .. U.money(credit) .. " in service credits; they're furious.", "bad"
		end,
		function()
			local x = sxs("dc")
			x.capex = 0.85; x.capex_q = S().q + 4
			return "State incentives: cheap power and land for new campuses. Building costs 15% less for a year.", "good"
		end,
		function()
			local d = spawn({ "hyperscalers" }, { "hyper", "colo" }, 2, 80)
			if not d then return nil end
			return "A cloud giant expands in India: " .. W.client(d.client).name .. " is shopping for capacity.", "good"
		end,
	},
	pharma = {
		function()
			wave("pharma_api", 8, 0.3); wave("pharma_doses", 8, 0.2)
			return "A China-plus-one law in the US: drugmakers are moving work out of China. Demand is up for two years.", "good"
		end,
		function()
			local plants = {}
			for _, x in ipairs(M.assets()) do if up(x) and x.aid ~= "rnd_centre" then table.insert(plants, x) end end
			if #plants == 0 then return nil end
			local x = U.pick(plants)
			local q = B().delivery_quality()
			local roll = math.random()
			if roll < 0.55 + q / 400 then
				S().co.brand = math.min(100, S().co.brand + 4)
				return "Inspection: the US regulator inspects your " .. x.name:lower() .. ". Clean. Clients notice.", "good"
			elseif roll < 0.9 then
				return "Inspection: the regulator lists some observations at your " .. x.name:lower() .. ". Fix them before next time.", "info"
			end
			x.warning = S().q + U.irnd(2, 4)
			return "Warning letter: your " .. x.name:lower() .. " can't ship to the US until it's fixed (two to four quarters).", "bad"
		end,
		function()
			local ks = contracts_where(S().co, function(k, o) return k.kind == "recurring" and o.sector == "pharma" and o.asset end)
			if #ks == 0 then return nil end
			local k = U.pick(ks)
			k.units = (k.units or 1) * 3; k.sub = U.round(k.sub * 3, 1); k.crew = M.crew(k)
			return W.client(k.client).name .. "'s drug is approved: your " .. D.offering(k.oid).name:lower() .. " volumes triple.", "good"
		end,
		function()
			local ks = contracts_where(S().co, function(_, o) return o.sector == "pharma" and (o.practice == "research" or o.practice == "bio" or o.practice == "peptides") end)
			if #ks == 0 then return nil end
			local k = U.pick(ks)
			k.left = 0; k.dead = true
			return W.client(k.client).name .. "'s drug fails its trial. Your contract for it ends.", "bad"
		end,
		function()
			sag("pharma_api", 0.25); sag("pharma_doses", 0.25)
			return "Destocking: drugmakers over-bought and cut orders for a year.", "bad"
		end,
		function()
			local d = spawn({ "generics" }, { "api", "doses" }, 2, 80)
			if not d then return nil end
			return "A blockbuster's patent expires: " .. W.client(d.client).name .. " needs capacity fast.", "good"
		end,
	},
}

------------------------------------------------------------------ the quarter
-- called at the end of each company's quarter (after its months)
function M.quarter(rep)
	local st = S()
	local co = st.co
	if M.is_it(co) then return end
	asset_quarter(rep)
	FILMS().quarter(rep)
	approvals_quarter(rep)
	trials_quarter(rep)
	-- one sector event now and then (once a quarter per sector, however many companies you have in it)
	st.sx_event_q = st.sx_event_q or {}
	if st.sx_event_q[co.sector] ~= st.q and U.chance(0.3) then
		st.sx_event_q[co.sector] = st.q
		local list = co.sector == "film" and FILMS().EVENTS or M.EVENTS[co.sector] or {}
		for _ = 1, 3 do
			local fn = U.pick(list)
			local txt, mood = fn and fn()
			if txt then
				W.news(txt, mood or "info")
				rep.sx_events = rep.sx_events or {}
				table.insert(rep.sx_events, { t = txt, k = mood or "info", co = co.name })
				break
			end
		end
	end
end

return M
