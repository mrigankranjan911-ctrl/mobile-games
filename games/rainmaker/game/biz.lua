-- Your company: offerings and products, people, the sales pipeline, contracts, invoices, cash and the MIS.
-- Money is in rupee lakh. Time inside a quarter runs month by month (S.month = months since the start).
local U = require("game.util")
local D = require("game.data")
local N = require("game.names")
local E = require("game.econ")
local W = require("game.world")
local M = {}
-- the game state module, required lazily (a plain require would be a cycle to the build tool)
local SIM_MOD = "game.sim"
local CXO_MOD, PARTNERS_MOD = "game.cxo", "game.partners"   -- lazy: they require biz too
local IND_MOD = "game.industry"                                -- 0.7.0: defence, energy, data centres, pharma
local function IND() return require(IND_MOD) end
local FILMS_MOD = "game.films"                                -- 0.8.0: films (lazy: it requires biz)
local function FILMS() return require(FILMS_MOD) end

local S
function M.bind(st) S = st end
local nid = function(p) return W.nid(p) end
local function sim() return require(SIM_MOD) end

------------------------------------------------------------------ founding
function M.found(name, offering_id, invest, founder_salary)
	local p = S.player
	N.mark_used(name)
	invest = math.min(invest, p.savings)
	p.savings = p.savings - invest
	local co = {
		name = name, founded = S.q, cash = invest, invested = invest, founder_salary = founder_salary or 0,
		offerings = {}, products = {}, staff = {}, deals = {}, contracts = {}, invoices = {}, fundraise = nil,
		brand = 4 + p.reputation / 5, office = 1, mkt_budget = 0, loan = 0, round = 0, founder_pct = 1,
		cap = { { name = "You", pct = 1 } }, history = {}, counts = { contracts = 0, leads = 0, lost = 0, cold = 0 }, revenue_total = 0,
		missed_pay = 0, valuation = 0, runrate = 0, fy_profit = 0, morale = 70, unpaid_salary = 0,
		branches = { delhi = true },
		sector = D.offering(offering_id).sector or "it", assets = {}, approved = {}, approving = {},
	}
	-- 0.6.0: you can own several; the one you had keeps its clients
	require("game.late").add(co)
	IND().ensure_clients(co.sector)
	if co.sector ~= "it" then sim().milestone("new_industry") end
	if #S.cos >= 2 then sim().milestone("second_co") end
	M.add_offering(offering_id)
	if S.corp then S.corp.active = false end
	W.news(name .. " is born: " .. p.name .. " quits " .. D.FIRM .. " to go it alone.", "good")
	sim().milestone("founded")
end

function M.add_offering(oid)
	local o = D.offering(oid)
	local co = S.co
	table.insert(co.offerings, oid)
	if o.kind == "product" then
		table.insert(co.products, { id = nid("pr"), oid = oid, name = o.name, cat = o.cat, dev = 0, quality = 0, live = false, retired = false })
	end
end
function M.live_offerings()
	local out = {}
	for _, oid in ipairs(S.co.offerings) do
		local o = D.offering(oid)
		if o.sector then
			-- plants, approvals and trials (game/industry.lua) decide what's sellable
			if not IND().blocked(o) then table.insert(out, o) end
		elseif o.kind == "services" then table.insert(out, o)
		else
			local pr = M.product_for(oid)
			if pr and pr.live and not pr.retired then table.insert(out, o) end
		end
	end
	return out
end
function M.product_for(oid) for _, pr in ipairs(S.co.products) do if pr.oid == oid then return pr end end end

------------------------------------------------------------------ people
local function band_for(talent) return talent < 45 and 1 or talent < 65 and 2 or talent < 82 and 3 or 4 end
function M.salary_for(role, talent)
	if D.ROLES[role].exec then return require(CXO_MOD).market(role, talent) end
	local b = D.ROLES[role].bands[band_for(talent)]
	local lo, hi = b[1], b[2]
	local tl = ({ 20, 45, 65, 82 })[band_for(talent)]
	local th = ({ 45, 65, 82, 99 })[band_for(talent)]
	return (lo + (hi - lo) * U.clamp((talent - tl) / (th - tl), 0, 1)) * S.econ.wage_index * IND().pay_mult(role)
end
-- candidates for a role. source: "office" (mixed), "campus" (juniors, cheap, raw)
-- faces: art pack v4 staff first (no repeats), then the v1 pools
local PTCAT = { eng = { "v4_eng_young", "v4_eng_senior", "eng_young", "eng_senior" }, pm = { "v4_pm", "eng_senior", "creative" },
	sales = { "v4_sales", "sales_in", "firm_junior" }, mkt = { "v4_ops", "creative", "firm_junior" }, fin = { "v4_ops", "helper", "firm_junior" },
	csm = { "v4_csm", "sales_in", "firm_junior" } }
-- an engineer's practice: mostly what the company sells
function M.spec_pick()
	local w = {}
	for _, oid in ipairs(S.co and S.co.offerings or {}) do
		local c = D.offering(oid).cat
		w[c] = (w[c] or 0) + 3
	end
	local list = {}
	for _, c in ipairs(E.cats_for(S.co and S.co.sector)) do table.insert(list, { c.id, (w[c.id] or 0) + 1 }) end
	return U.wpick(list)
end
-- 0.5.5: a slate of engineers covers every practice you sell, most where delivery is short, plus a
-- couple from elsewhere; returns one practice per seat.
function M.spec_slate(n)
	local co = S.co
	local cats, seen = {}, {}
	for _, oid in ipairs(co and co.offerings or {}) do
		local c = D.offering(oid).cat
		if not seen[c] then seen[c] = true; table.insert(cats, c) end
	end
	if #cats == 0 then local out = {} for i = 1, n do out[i] = M.spec_pick() end return out end
	-- shortfall per practice: signed engineers needed against delivery engineers who know it
	local gap = {}
	for _, c in ipairs(cats) do gap[c] = 0 end
	for _, k in ipairs(co.contracts) do
		if k.kind ~= "product" and k.left > 0 then local c = D.offering(k.oid).cat; if gap[c] then gap[c] = gap[c] + M.crew(k) end end
	end
	for _, s in ipairs(co.staff) do if s.role == "eng" and s.assign == "delivery" and s.spec and gap[s.spec] then gap[s.spec] = gap[s.spec] - 1 end end
	local out = {}
	local others = math.min(2, math.max(0, n - #cats * 2))
	local core = n - others
	-- two seats per practice first (or as many as fit), the rest by shortfall
	local per = math.max(1, math.min(2, math.floor(core / #cats)))
	for _, c in ipairs(cats) do for _ = 1, per do if #out < core then table.insert(out, c) end end end
	while #out < core do
		local w = {}
		for _, c in ipairs(cats) do table.insert(w, { c, 1 + math.max(0, gap[c]) }) end
		table.insert(out, U.wpick(w))
	end
	local all = {}
	for _, c in ipairs(E.cats_for(co.sector)) do if not seen[c.id] then table.insert(all, c.id) end end
	for _ = 1, others do table.insert(out, #all > 0 and all[math.random(#all)] or cats[math.random(#cats)]) end
	return out
end
function M.candidates(role, source, n, city)
	local out = {}
	city = city or "delhi"
	local slate = (role == "eng" and (n or 4) >= 8) and M.spec_slate(n) or nil
	local abroad = D.city(city).country ~= "IN"
	for seat = 1, n or 4 do
		local talent
		if source == "campus" then talent = U.clamp(U.gauss(40, 14), 18, 75)
		elseif source == "senior" then talent = U.clamp(U.gauss(74, 10), 55, 97)
		elseif IND().sector_of() == "film" then talent = IND().film_talent()
		else talent = U.clamp(U.gauss(55, 16), 22, 95) end
		talent = math.floor(talent)
		local sex = U.chance(role == "eng" and 0.25 or 0.35) and "f" or "m"
		local sal = M.salary_for(role, talent) * U.rnd(0.9, 1.12) * (source == "campus" and 0.85 or 1) * (abroad and D.city(city).wage * 1.5 or 1)
		local cats = abroad and (D.city(city).country == "US" and { "v4_us", "sales_us" } or { "v4_uk", "sales_uk" })
			or (source == "campus" and { "v4_eng_young", "eng_young", "creative", "firm_junior" } or PTCAT[role])
		local pt, name, age = W.face(cats, sex, city)
		local c = { name = name, sex = sex, role = role, talent = talent, salary = U.round(sal, 1),
			level = band_for(talent), source = source, city = city, pt = pt, spec = role == "eng" and (slate and slate[seat] or M.spec_pick()) or nil }
		if sex == "f" then c.age = age or U.irnd(24, 36) end
		table.insert(out, c)
	end
	if slate then
		-- grouped by practice, best first within each
		local order = {}
		for i, c in ipairs(E.cats_for(S.co and S.co.sector)) do order[c.id] = i end
		table.sort(out, function(a, b)
			if a.spec ~= b.spec then return (order[a.spec] or 99) < (order[b.spec] or 99) end
			return a.talent > b.talent
		end)
	end
	return out
end
function M.hire(c)
	local co = S.co
	local s = { id = nid("s"), name = c.name, sex = c.sex, role = c.role, talent = c.talent, salary = c.salary, morale = c.morale or 75,
		joined = S.q, ramp = 0.5, assign = nil, deals = 0, city = c.city or "delhi", age = c.age, rom = c.rom,
		pt = c.pt, spec = c.spec, trait = c.trait, exec = c.exec, family = c.family }
	if s.role == "eng" then
		-- new engineers go where the work is
		local pr = nil
		for _, p in ipairs(co.products) do if not p.retired then pr = p end end
		local svc = false
		for _, oid in ipairs(co.offerings) do if D.offering(oid).kind ~= "product" then svc = true end end
		s.assign = (svc and M.delivery_need() > M.delivery_capacity()) and "delivery" or (pr and pr.id) or "delivery"
	end
	table.insert(co.staff, s)
	sim().milestone("first_hire")
	local n = #co.staff
	if n >= 10 then sim().milestone("staff_10") end
	if n >= 50 then sim().milestone("staff_50") end
	if n >= 100 then sim().milestone("staff_100") end
	if n >= 500 then sim().milestone("staff_500") end
	return s
end
function M.fire(id)
	local s = U.remove_id(S.co.staff, id)
	if s then
		S.co.cash = S.co.cash - s.salary / 12 * 2       -- two months' severance
		for _, o in ipairs(S.co.staff) do o.morale = math.max(0, o.morale - 3) end
	end
	return s
end
function M.staff_of(role)
	local out = {}
	for _, s in ipairs(S.co.staff) do if s.role == role then table.insert(out, s) end end
	return out
end
function M.seats() return D.OFFICES[S.co.office].seats + IND().seats() end
function M.payroll_year()
	return U.sum(S.co.staff, function(s) return s.salary end) * 1.12 + S.co.founder_salary
end

-- delivery: engineers assigned to client work, weighted by talent
function M.delivery_capacity()
	local cap = S.co.founder_fte or 0
	for _, s in ipairs(S.co.staff) do
		if s.role == "eng" and s.assign == "delivery" then cap = cap + (0.6 + s.talent / 125) * (s.ramp or 1) end
	end
	return cap
end
function M.delivery_need()
	local n = 0
	for _, k in ipairs(S.co.contracts) do if k.left > 0 then n = n + M.crew(k) end end
	-- 0.8.2: a film being shot needs its crew
	if S.co.sector == "film" then n = n + FILMS().crew_need(S.co) end
	return n
end
-- people a contract needs: services name their engineers; supply and projects need crews (0.7.0)
function M.crew(k)
	if k.kind == "services" then return k.fte or 0 end
	if k.kind == "product" then return 0 end
	-- selling a film's rights takes no crew (0.8.2; older saves cached 1)
	if D.offering(k.oid).gate == "film" then return 0 end
	k.crew = k.crew or IND().crew(k)
	return k.crew
end
function M.delivery_quality()
	local t, n = 0, 0
	for _, s in ipairs(S.co.staff) do if s.role == "eng" and s.assign == "delivery" then t = t + s.talent; n = n + 1 end end
	local _, d_cov, pmt = M.pm_cover()
	return (n > 0 and t / n or 40) + d_cov * (6 + pmt / 12)      -- PMs run delivery tighter
end
-- product managers: each covers about six engineers (product teams first, then delivery)
function M.pm_cover()
	local pms = M.staff_of("pm")
	local cap, tal = 0, 0
	for _, s in ipairs(pms) do cap = cap + D.PM_COVER * (s.ramp or 1); tal = tal + s.talent end
	local prod, deliv = 0, 0
	for _, s in ipairs(S.co.staff) do
		if s.role == "eng" then if s.assign == "delivery" then deliv = deliv + 1 else prod = prod + 1 end end
	end
	local p_cov = prod > 0 and math.min(1, cap / prod) or 0
	local d_cov = deliv > 0 and math.min(1, math.max(0, cap - prod) / deliv) or 0
	return p_cov, d_cov, #pms > 0 and tal / #pms or 0
end
-- a contract's yearly value
function M.acv(k)
	if k.kind == "services" then return k.fee * 12 end
	if k.kind == "project" then return (k.total or 0) * 12 / math.max(1, k.months) end
	return k.sub or 0
end
local function best(role)
	local b = 0
	for _, s in ipairs(S.co.staff) do if s.role == role then b = math.max(b, s.talent) end end
	return b
end
M.best = best

------------------------------------------------------------------ products
function M.product(id) return U.find(S.co.products, id) end
function M.product_capacity(pr)
	local cap = 0
	for _, s in ipairs(S.co.staff) do if s.role == "eng" and s.assign == pr.id then cap = cap + (8 + s.talent * 0.16) * (s.ramp or 1) end end
	local p_cov, _, pmt = M.pm_cover()
	return cap * (1 + p_cov * (0.25 + pmt / 200)) * (1 + 0.3 * M.exec_bonus("cto"))   -- up to ~+75% with a strong PM on every team
end
function M.work_product(pr, pts)
	if not pr.live then
		pr.dev = pr.dev + pts
		if pr.dev >= 100 then
			pr.dev = 100
			pr.live = true
			pr.launched = S.q
			pr.quality = U.clamp(35 + pts * 0.3 + best("pm") * 0.2 + S.player.skills.product * 0.15, 30, 78)
			W.news(S.co.name .. " launches " .. pr.name .. ".", "good")
			sim().toast("Launched: " .. pr.name .. "! You can sell it now.", "good")
			sim().xp(60)
		end
	else
		pr.quality = U.clamp(pr.quality + pts * 0.22, 0, 100)
	end
end
function M.customers(pr)
	local n = 0
	for _, k in ipairs(S.co.contracts) do if k.oid == pr.oid and k.left > 0 then n = n + 1 end end
	return n
end
-- how a product stands against the market (positive: ahead)
function M.edge(pr) return pr.quality - E.bar(S.econ, pr.cat) end

------------------------------------------------------------------ customer success
-- Each CSM looks after about ₹10 Cr a year of accounts: one mega account, or many small ones.
-- Biggest accounts are covered first; returns client id -> CSM, and each CSM's book.
function M.csm_books()
	local csms = M.staff_of("csm")
	local by_client, books = {}, {}
	if #csms == 0 then return by_client, books end
	local acv = {}
	for _, k in ipairs(S.co.contracts) do acv[k.client] = (acv[k.client] or 0) + M.acv(k) end
	local clients = {}
	for id, v in pairs(acv) do table.insert(clients, { id = id, v = v }) end
	table.sort(clients, function(a, b) return a.v > b.v end)
	for _, s in ipairs(csms) do books[s.id] = { csm = s, total = 0, n = 0 } end
	table.sort(csms, function(a, b) return a.talent > b.talent end)
	for _, c in ipairs(clients) do
		local pick
		for _, s in ipairs(csms) do
			local b = books[s.id]
			if b.n == 0 or b.total + c.v <= D.CSM_BOOK * 1.05 then
				if not pick or books[pick.id].total > b.total then pick = s end
			end
		end
		if pick then
			by_client[c.id] = pick
			books[pick.id].total = books[pick.id].total + c.v
			books[pick.id].n = books[pick.id].n + 1
		end
	end
	return by_client, books
end
function M.csm_for(client_id) return (M.csm_books())[client_id] end

------------------------------------------------------------------ brand and leads
-- capability to deliver an offering: product quality, or the delivery team's strength
function M.capability(o)
	if o.kind == "product" then
		local pr = M.product_for(o.id)
		return pr and pr.live and pr.quality or 0
	end
	-- services: the delivery team, and how many of them know this practice (off-practice engineers are weaker at it)
	local t, n, on = 0, 0, 0
	for _, s in ipairs(S.co.staff) do
		if s.role == "eng" and s.assign == "delivery" then
			n = n + 1
			if s.spec == o.cat then t = t + s.talent; on = on + 1 else t = t + s.talent - 14 end
		end
	end
	local q = n > 0 and t / n or 40
	local _, d_cov, pmt = M.pm_cover()
	q = q + d_cov * (6 + pmt / 12) + math.min(8, on * 1.5) + M.exec_bonus("cto") * 8
	return U.clamp(q * 0.6 + S.player.skills.product * 0.2 + 15, 0, 100)
end
-- how strongly an executive seat is filled (0 when empty, about 0.5-1.1 when filled)
function M.exec_of(role)
	for _, s in ipairs(S.co and S.co.staff or {}) do if s.role == role then return s end end
end
function M.exec_bonus(role)
	local s = M.exec_of(role)
	if not s then return 0 end
	return s.talent / 100 * (s.ramp or 1) * D.trait(s.trait).fx * (s.notice and 0.7 or 1)
end

-- where you can do business: a branch, or a client already there
function M.presence(city)
	if S.co.branches[city] then return true end
	for _, k in ipairs(S.co.contracts) do if W.client(k.client).city == city then return true end end
	return false
end
function M.open_branch(city)
	local b = D.BRANCH[D.city(city).country]
	S.co.branches[city] = true
	M.spend(b.setup, "branch")
	if D.city(city).country ~= "IN" then sim().milestone("office_abroad") end
end
local function pick_client(bigness, city)
	-- bigger clients answer only to a bigger name
	local w = { sme = 30, mid = 30, large = 10 + bigness * 0.5, ent = 2 + bigness * 0.35 }
	local pool = {}
	for _, c in ipairs(S.clients) do
		if c.status ~= "client" and (not city or c.city == city) and IND().buyer(c) then
			local busy = false
			for _, d in ipairs(S.co and S.co.deals or {}) do if d.client == c.id then busy = true end end
			if not busy then table.insert(pool, { c, w[c.size] }) end
		end
	end
	if #pool == 0 then return nil end
	return U.wpick(pool)
end

-- One part of a deal: services are people x a monthly rate; software is licences x a yearly price.
-- Big clients start an unknown vendor on a pilot: the size grows with your credibility.
function M.part_value(client, oid, scale)
	local o = D.offering(oid)
	if o.sector then return IND().part_value(client, o, scale, M.credibility()) end
	local sz = D.size(client.size)
	local r = E.r(S.econ)
	local city = D.city(client.city)
	local cred = M.credibility()
	scale = scale or 1
	local pt = { oid = oid, kind = o.kind }
	if o.kind == "services" then
		local want = U.irnd(sz.fte[1], sz.fte[2]) * scale
		pt.fte = math.max(1, math.floor(math.min(want, math.max(sz.fte[1] * 0.5, cred)) + 0.5))
		local onshore = (city.country ~= "IN" and client.size == "ent") and 1.1 or 1
		pt.rate = U.round(U.rnd(sz.rate[1], sz.rate[2]) * city.svc * onshore * (o.prem or 1) * (0.85 + r.size * 0.15) * S.econ.wage_index ^ 0.8, 2)
		pt.fee = U.round(pt.fte * pt.rate, 1)
		pt.acv = pt.fee * 12
	else
		local lr = D.LICENCES[client.size]
		pt.lic = math.max(5, math.floor(U.irnd(lr[1], lr[2]) * scale * U.clamp(cred / 14, 0.25, 1) / 5 + 0.5) * 5)
		pt.lprice = U.round((o.lic or 0.1) * city.prd * r.size * U.rnd(0.9, 1.1), 3)
		pt.sub = U.round(pt.lic * pt.lprice, 1)
		pt.acv = pt.sub
	end
	return pt
end
-- the deal's value: every part for the length of the contract, plus the premium for a stitched platform
function M.stitch(parts)
	local links = 0
	for i = 1, #parts do for j = i + 1, #parts do if D.linked(parts[i].oid, parts[j].oid) then links = links + 1 end end end
	return math.min(0.36, links * 0.12), links
end
function M.price_deal(d)
	local acv, tcv = 0, 0
	-- each part runs for its own term in the other sectors (a 25-year power contract next to a 3-year O&M one)
	for _, pt in ipairs(d.parts) do acv = acv + pt.acv; tcv = tcv + pt.acv * (pt.months or d.months) / 12 end
	d.prem = M.stitch(d.parts)
	local f = (1 + d.prem) * (1 - (d.disc or 0))
	d.acv = acv * f
	d.tcv = U.round(tcv * f, 1)
	-- the lead part's numbers, for older screens
	local lead = d.parts[1]
	d.fte, d.fee, d.sub = lead.fte, lead.fee, lead.sub
end
-- a new deal. source: outbound | inbound | referral | rolodex | upsell | renewal | si
function M.new_deal(client, oid, source, contact, stage)
	local co = S.co
	-- 0.7.0: a client only buys what its kind buys (a bank doesn't buy drones)
	oid = IND().fit_offering(client, oid) or oid
	local o = D.offering(oid)
	local d = { id = nid("d"), client = client.id, oid = oid, kind = o.kind, source = source, stage = stage or 1, prog = 0,
		heat = U.irnd(45, 75), owner = "you", age = 0, created = S.q, worked = S.q }
	d.parts = { M.part_value(client, oid) }
	-- big clients run multi-year RFPs, often for a joined-up platform rather than one product
	d.months = d.parts[1].months or 12
	if o.sector then
		d.tender = U.chance(IND().tender_chance(client, o)) or nil
		if o.gate == "trials" then d.gate = "trials" end
	end
	local rfp = not (o.gate == "film") and D.RFP[client.size]
	if rfp and source ~= "upsell" and source ~= "renewal" and U.chance(rfp[1] * (client.flagship and 1.3 or 1)) then
		d.rfp = true
		if not o.sector then d.months = U.irnd(rfp[2] / 6, rfp[3] / 6) * 6 end
		d.ask = { oid }
		local links = D.links_of(oid)
		local extra = client.size == "ent" and U.irnd(1, 2) or U.irnd(0, 1)
		for _ = 1, extra do
			if #links == 0 then break end
			local i = math.random(#links)
			table.insert(d.ask, links[i]); table.remove(links, i)
		end
		-- you can bid the parts you sell today; the rest of the ask counts against you
		for k = 2, #d.ask do if M.sells(d.ask[k]) then table.insert(d.parts, M.part_value(client, d.ask[k], 0.7)) end end
	end
	M.price_deal(d)
	if not contact then
		local cs = W.contacts_at(client.id)
		-- 0.8.2: in another industry, the person who buys it (a streaming platform's head of content, not its CIO)
		local titles = o.sector and IND().client_title(client)
		if titles then
			local ok = {}
			for _, c in ipairs(cs) do for _, t in ipairs(titles) do if c.title == t then table.insert(ok, c) end end end
			cs = ok
		end
		contact = #cs > 0 and U.pick(cs) or W.meet_client_contact(client)
	end
	d.contact = contact and contact.id
	if source == "inbound" or source == "referral" then d.stage = math.max(d.stage, 2); d.heat = d.heat + 10 end
	if source == "rolodex" and contact then d.heat = U.clamp(30 + contact.rel * 0.6, 30, 95); d.stage = math.max(d.stage, 2) end
	if source == "upsell" or source == "renewal" then d.stage = 3; d.heat = 80 end
	if source == "si" then d.stage = math.max(d.stage, 3); d.heat = math.max(d.heat, 70) end
	-- 0.9.0: a film's rights go through the pipeline like anything else (no RFPs); nothing of yours
	-- this buyer can take in its territory and there's no deal; a friend there starts it further along
	if o.gate == "film" then
		if not d.parts[1].film then d.void = true; return d end
		FILMS().warm_start(d)
	end
	-- where it came from: the city, and who found it
	d.city = client.city
	d.by = (source == "inbound" or source == "referral" or source == "si") and source or "you"
	-- deals under your threshold go straight to sales
	local floor = co.founder_floor or 0
	if floor > 0 and d.tcv < floor and (source == "inbound" or source == "referral" or source == "outbound") then
		local best_s, load = nil, 1e9
		for _, s in ipairs(M.staff_of("sales")) do
			if not s.notice then
				local n = 0
				for _, o in ipairs(co.deals) do if o.owner == s.id then n = n + 1 end end
				if (s.city or "delhi") == client.city then n = n - 2 end
				if n < load then best_s, load = s, n end
			end
		end
		if best_s then d.owner = best_s.id end
	end
	client.status = client.status == "client" and "client" or "prospect"
	table.insert(co.deals, d)
	co.counts.leads = co.counts.leads + 1
	sim().milestone("first_lead")
	return d
end

function M.sells(oid)
	for _, o in ipairs(M.live_offerings()) do if o.id == oid then return true end end
	return false
end
-- what the client asked for that you can't supply
function M.missing(d)
	local out = {}
	for _, oid in ipairs(d.ask or {}) do
		local have = false
		for _, pt in ipairs(d.parts) do if pt.oid == oid then have = true end end
		if not have then table.insert(out, oid) end
	end
	return out
end
-- Propose a stitched platform: add up to two linked offerings you sell. Bigger deal, more work.
function M.platform_options(d)
	local out = {}
	for _, pt in ipairs(d.parts) do
		for _, b in ipairs(D.links_of(pt.oid)) do
			local dup = false
			for _, q in ipairs(d.parts) do if q.oid == b then dup = true end end
			for _, q in ipairs(out) do if q == b then dup = true end end
			if not dup and M.sells(b) then table.insert(out, b) end
		end
	end
	return out
end
function M.can_platform(d) return not d.ready and not d.platformed and d.stage <= 4 and #M.platform_options(d) > 0 end
function M.make_platform(d)
	local cl = W.client(d.client)
	local added = {}
	for _, b in ipairs(M.platform_options(d)) do
		if #added >= 2 then break end
		table.insert(d.parts, M.part_value(cl, b, 0.6)); table.insert(added, D.offering(b).name)
	end
	d.platformed = true
	M.price_deal(d)
	return added
end
-- how many deals a salesperson can work properly at once
function M.rep_slots(s) return 3 + math.floor(s.talent / 25) end
function M.rep_load(s)
	local n = 0
	for _, d in ipairs(S.co.deals) do if d.owner == s.id then n = n + 1 end end
	return n
end
-- the salesperson with most room for this deal: free capacity first, the deal's city second, talent third
function M.best_rep(d)
	local best, bv
	for _, s in ipairs(M.staff_of("sales")) do
		if not s.notice then
			local room = M.rep_slots(s) - M.rep_load(s)
			local v = room * 10 + ((s.city or "delhi") == (d.city or "delhi") and 15 or 0) + s.talent / 10
			if not bv or v > bv then best, bv = s, v end
		end
	end
	return best
end
-- how big a commitment clients will trust you with (engineers' worth)
function M.credibility()
	local co = S.co
	return 2 + M.delivery_capacity() * 1.2 + #co.staff * 0.2 + co.brand / 10 + S.player.reputation / 12 + math.min(6, co.counts.contracts * 0.25)
end

-- outbound prospecting by you: returns the new deals
function M.prospect()
	local p = S.player
	local n = 1 + math.floor((p.skills.sales + p.charisma + math.min(60, #S.contacts)) / 90 + math.random())
	local out = {}
	local offers = M.live_offerings()
	if #offers == 0 then return out end
	for _ = 1, n do
		local cl = pick_client(p.reputation + S.co.brand + #S.contacts / 2, W.city())
		if cl then
			local o = U.pick(offers)
			local d = M.new_deal(cl, o.id, "outbound", nil, 1)
			if not d.void then table.insert(out, d) end
		end
	end
	return out
end

function M.need(d)
	local sz = D.size(M.client_of(d).size)
	local n = 50 * sz.diff
	if d.rfp then n = n * 1.35 end
	if d.parts and #d.parts > 1 then n = n * (1 + 0.15 * (#d.parts - 1)) end
	-- tenders take longer, big-ticket orders longer still; emergency buying is fast
	if d.tender then n = n * 1.15 end
	local tcv = tonumber(d.tcv) or 0
	if tcv > 5000 and D.offering(d.oid).sector then n = n * (1 + 0.12 * math.log10(tcv / 5000)) end
	if d.emergency then n = n * 0.5 end
	if D.offering(d.oid).gate == "film" then n = n * 0.6 end
	return n
end
function M.client_of(d) return W.client(d.client) end
-- 0.9.0: what the stages are called when you're selling a film's rights
local FILM_STAGES = { "Lead", "Interested", "Screening", "Negotiating", "Term sheet", "Signed" }
function M.stage_name(d)
	if D.offering(d.oid).gate == "film" then return FILM_STAGES[d.stage] end
	return D.STAGES[d.stage]
end
function M.skips_rfp(d) return M.client_of(d).size == "sme" and not d.rfp end

-- push a deal forward by pts; returns stage-change text or nil
function M.advance(d, pts, by_you)
	if d.stage >= 6 or d.ready or d.trial or (d.frozen and d.frozen > S.q) then return nil end
	d.prog = d.prog + pts
	d.heat = U.clamp(d.heat + (by_you and 12 or 5), 0, 100)
	d.worked = S.q
	local msg
	while d.prog >= M.need(d) and not d.ready do
		d.prog = d.prog - M.need(d)
		if d.stage == 5 and d.gate == "trials" and not d.trial_ok then
			-- the kit goes into field trials this quarter (game/industry.lua decides the result)
			d.trial = S.q
			d.prog = 0
			msg = "into field trials"
			break
		end
		if d.stage == 5 then
			d.ready = true
			d.prog = 0
			msg = "ready to close"
		else
			d.stage = d.stage + 1
			if d.stage == 4 and M.skips_rfp(d) then d.stage = 5 end
			if d.stage == 4 and not D.offering(d.oid).gate then sim().milestone("first_rfp") end
			msg = M.stage_name(d)
		end
	end
	return msg
end

-- one of your meetings on a deal (one slot)
function M.work_deal(d, bonus)
	local p = S.player
	local c = d.contact and W.contact(d.contact)
	local o = D.offering(d.oid)
	local pts = 30 + p.skills.sales * 0.45 + p.charisma * 0.22 + (c and c.rel * 0.2 or 0) + (bonus or 0)
	if d.stage == 4 then pts = pts + (M.deal_capability(d) - 50) * 0.5 + p.skills.product * 0.15 end
	if p.stress > 75 then pts = pts * 0.8 end
	-- your CEO asked you into this one (0.6.0): your being there counts for more
	if d.ceo_ask == S.q then pts = pts * 1.5 end
	if c then W.touch(c, 6) end
	p.skills.sales = math.min(100, p.skills.sales + 0.6)
	return M.advance(d, math.max(10, pts), true), pts
end

-- the weakest link decides whether a platform convinces them
function M.deal_capability(d)
	local c = 100
	for _, pt in ipairs(d.parts or { { oid = d.oid } }) do c = math.min(c, M.capability(D.offering(pt.oid))) end
	return c
end
-- the chance a proposal wins, given price and terms choices
function M.win_chance(d, price, terms)
	local cl = M.client_of(d)
	local o = D.offering(d.oid)
	-- 0.9.0: a film's rights: who you know there, how big the stars are, how it did, your name
	if o.gate == "film" then
		local F = FILMS()
		local f = d.parts and d.parts[1] and F.film(d.parts[1].film)
		local c = d.contact and W.contact(d.contact)
		local p = 0.5 + (c and (c.rel - 40) / 200 or -0.05) + ((f and F.star_power(f) or 75) - 75) / 150 + S.co.brand / 600 + S.player.reputation / 500 + S.player.skills.sales / 600 + F.sellers() * 0.03
		if f and f.status == "released" then p = p + U.clamp(((f.gross or f.cost) / (f.cost * F.market(f.market).k)) - 1, -0.3, 0.3) * 0.25 end
		if f and f.quality and f.status ~= "shooting" then p = p + (f.quality - 55) / 300 end
		p = p + ({ [-1] = 0.12, [0] = 0, [1] = -0.15 })[price or 0]
		if terms == "net30" then p = p - 0.05 end
		return U.clamp(p, 0.15, 0.95)
	end
	local c = d.contact and W.contact(d.contact)
	local p = 0.5 + (c and (c.rel - 40) / 250 or -0.05) + (M.deal_capability(d) - 55) / 220 + (E.demand(S.econ, o.cat) - 1) * 0.15
	p = p + S.co.brand / 600 + S.player.skills.sales / 500
	p = p * E.r(S.econ).close
	p = p + ({ [-1] = 0.12, [0] = 0, [1] = -0.13 })[price or 0]
	if terms == "net30" then p = p - ((cl.size == "ent" or cl.ind == "psu") and 0.12 or 0.07) end
	if terms == "advance" then p = p - 0.04 end
	if d.source == "renewal" or d.source == "upsell" then p = p + 0.15 end
	-- an SI brings the relationship; a long RFP is a beauty contest; a platform that answers the whole ask wins
	if d.source == "si" then p = p + 0.1 end
	if d.rfp then p = p - 0.04 end
	local miss = #M.missing(d)
	if d.ask then p = p + (miss == 0 and #d.ask > 1 and 0.06 or 0) - miss * 0.06 end
	if d.parts and #d.parts > 1 then
		local _, links = M.stitch(d.parts)
		p = p + (M.deal_capability(d) >= 55 and 0.03 or -0.04) * links
	end
	p = p + M.exec_bonus("cro") * 0.04
	-- 0.7.0: a lowest-price tender cares less who you know and more what you charge
	if d.tender then
		p = p - (c and (c.rel - 40) / 500 or 0) - 0.04
		p = p + ({ [-1] = 0.1, [0] = 0, [1] = -0.17 })[price or 0]
	end
	if d.emergency then p = p + 0.08 end
	if IND().cross_note(d.oid) then p = p + 0.05 end
	-- big companies are wary of small, unknown vendors
	local pen = ({ sme = 0, mid = 0.03, large = 0.1, ent = 0.18 })[cl.size]
	p = p - pen * (1 - math.min(1, (S.co.brand + S.player.reputation) / 80))
	return U.clamp(p, 0.08, 0.93)
end
-- the client's default payment terms (months)
function M.default_net(cl)
	if cl.net and S.co and S.co.sector ~= "it" then return math.min(6, cl.net) end
	return math.min(3, D.size(cl.size).net + (cl.ind == "psu" and 1 or 0))
end

-- close a ready deal with the chosen price (-1 discount, 0 list, 1 premium) and terms (theirs | net30 | advance)
function M.close(d, price, terms)
	local co = S.co
	local p = M.win_chance(d, price, terms)
	local cl = M.client_of(d)
	local new_logo = cl.status ~= "client"
	U.remove_id(co.deals, d.id)
	local c = d.contact and W.contact(d.contact)
	if not U.chance(p) then
		co.counts.lost = co.counts.lost + 1
		if c then W.touch(c, -4) end
		if cl.status == "prospect" then cl.status = "none" end
		if D.offering(d.oid).gate == "film" then return false, cl.name .. " walked away. The rights are yours to sell again." end
		local rival = U.pick(S.rivals)
		return false, "Lost to " .. (rival and rival.name or "a bigger firm") .. "."
	end
	local mult = ({ [-1] = 0.9, [0] = 1, [1] = 1.1 })[price or 0]
	local net = terms == "net30" and 1 or M.default_net(cl)
	local adv = terms == "advance" and 0.2 or 0
	if terms == "advance" then mult = mult * 0.95 end
	-- one contract per part of the deal; the platform premium and any SI discount spread across them
	local parts = d.parts or { { oid = d.oid, kind = d.kind, fte = d.fte, fee = d.fee, sub = d.sub } }
	local share = (1 + (d.prem or 0)) * (1 - (d.disc or 0)) * mult
	local k, total = nil, 0
	for i, pt in ipairs(parts) do
		local km = pt.months or d.months
		local kk = { id = nid("k"), client = d.client, contact = d.contact, oid = pt.oid, kind = pt.kind, start = S.month,
			months = km, left = km, net = net, adv = adv, sat = 65, renewals = 0,
			by = d.by or "you", city = d.city or cl.city, source = d.source, closer = d.owner,
			bundle = #parts > 1 and d.id or nil, si = d.si, rfp = d.rfp }
		if pt.kind == "services" then
			kk.fee = U.round(pt.fee * share, 1); kk.fte = pt.fte; kk.rate = pt.rate
		elseif pt.kind == "recurring" then
			kk.units = pt.units; kk.uprice = pt.uprice; kk.sub = U.round(pt.sub * share, 1); kk.billing = "monthly"
		elseif pt.kind == "project" then
			kk.units = pt.units; kk.uprice = pt.uprice; kk.total = U.round(pt.total * share, 1); kk.done = 0; kk.age = 0
		else
			kk.sub = U.round(pt.sub * share, 1); kk.lic = pt.lic
			kk.billing = (adv > 0 or cl.size == "sme") and "annual" or "quarterly"
		end
		-- a film's right is sold (game/films.lua)
		if pt.film then FILMS().signed(pt) end
		if pt.kind == "recurring" or pt.kind == "project" then
			kk.crew = IND().crew(kk)
			-- a drug's process is transferred and validated before commercial batches pay in full
			if D.offering(pt.oid).gate == "qualification" then kk.qual = U.irnd(6, 12) end
		end
		kk.tcv = kk.kind == "project" and kk.total or M.acv(kk) * kk.months / 12
		total = total + kk.tcv
		table.insert(co.contracts, kk)
		if i == 1 then k = kk end
		if i > 1 then
			if adv > 0 and (kk.kind == "services" or kk.kind == "project") then M.invoice(kk, kk.tcv * adv, S.month, 0, "Advance") end
			if kk.kind == "product" and kk.billing == "annual" then M.invoice(kk, kk.sub, S.month, kk.net, "Licences, year 1") end
		end
	end
	k.deal_tcv = total
	if #parts > 1 then sim().milestone("platform") end
	if d.si then require(PARTNERS_MOD).won(d) end
	-- the record for "where do deals come from"
	co.wins = co.wins or {}
	local finder = U.find(co.staff, k.by)
	table.insert(co.wins, { q = S.q, acv = total * 12 / k.months, by = k.by, by_name = finder and finder.name or nil, by_role = finder and finder.role or nil,
		city = k.city, source = k.source, closer = d.owner, si = d.si })
	if #co.wins > 300 then table.remove(co.wins, 1) end
	cl.status = "client"; cl.since = cl.since or S.q
	if not d.si and IND().is_it() then
		-- 0.5.6: only a new account matters to an SI, and only the services in it (licences are work for them)
		local svc, all = 0, 0
		for _, pt in ipairs(parts) do
			local v = tonumber(pt.acv) or (pt.kind == "services" and (pt.fee or 0) * 12 or (pt.sub or 0))
			all = all + v
			if pt.kind == "services" then svc = svc + v end
		end
		if new_logo then
			local note, mood = require(PARTNERS_MOD).direct_win(cl, all > 0 and svc / all or 0)
			if note then sim().toast(note, mood or "bad") end
		end
	end
	if D.city(cl.city).country ~= "IN" then sim().milestone("client_abroad") end
	local cities = {}
	for _, o in ipairs(co.contracts) do cities[W.client(o.client).city] = true end
	local n8 = 0
	for _ in pairs(cities) do n8 = n8 + 1 end
	if n8 >= 8 then sim().milestone("all_cities") end
	if c then W.touch(c, 10) end
	co.counts.contracts = co.counts.contracts + 1
	local n = co.counts.contracts
	sim().milestone("first_contract")
	if n >= 10 then sim().milestone("contract_10") end
	if n >= 50 then sim().milestone("contract_50") end
	if n >= 100 then sim().milestone("contract_100") end
	if total >= 1000 then sim().milestone("big_deal") end
	if total >= 10000 then sim().milestone("mega_deal") end
	-- an advance is invoiced at signing; annual subscriptions are invoiced up front
	if adv > 0 and (k.kind == "services" or k.kind == "project") then M.invoice(k, k.tcv * adv, S.month, 0, "Advance") end
	if k.kind == "product" and k.billing == "annual" then M.invoice(k, k.sub, S.month, k.net, "Licences, year 1") end
	-- sales incentive (4% of the first year) for a salesperson who owned it
	if d.owner ~= "you" then
		local s = U.find(co.staff, d.owner)
		local year = total * 12 / k.months
		if s then M.spend(year * (s.exec and 0.01 or 0.04), "commission"); s.deals = s.deals + 1; s.morale = math.min(100, s.morale + 6) end
	end
	return true, k
end
-- the value of every contract from one deal
function M.bundle_parts(k)
	if not k.bundle then return { k } end
	local out = {}
	for _, o in ipairs(S.co.contracts) do if o.bundle == k.bundle then table.insert(out, o) end end
	return out
end

------------------------------------------------------------------ invoices and cash
-- issue an invoice: due month = month + net; the real payday adds the client's habits and the economy
function M.invoice(k, amount, month, net, label)
	local cl = W.client(k.client)
	local delay = U.clamp(math.floor(U.gauss(cl.pay * 0.55 + E.r(S.econ).delay, 0.7) + 0.5), 0, 7)
	if k.sat and k.sat < 40 then delay = delay + 1 end
	local inv = { id = nid("i"), k = k.id, client = k.client, amount = U.round(amount, 2), issued = month, due = month + net,
		pay = month + net + delay, label = label or "Services", paid = false }
	table.insert(S.co.invoices, inv)
	return inv
end
function M.receivables()
	local tot, overdue = 0, 0
	for _, i in ipairs(S.co.invoices) do
		if not i.paid then
			tot = tot + i.amount
			if S.month > i.due then overdue = overdue + i.amount end
		end
	end
	return tot, overdue
end
function M.ageing()
	local b = { 0, 0, 0, 0 }   -- not due, 1-30, 31-60, 60+ days late
	for _, i in ipairs(S.co.invoices) do
		if not i.paid then
			local late = S.month - i.due
			local k = late <= 0 and 1 or late == 1 and 2 or late == 2 and 3 or 4
			b[k] = b[k] + i.amount
		end
	end
	return b
end
function M.overdue_by_client()
	local by = {}
	for _, i in ipairs(S.co.invoices) do
		if not i.paid and S.month > i.due then
			by[i.client] = by[i.client] or { client = i.client, amount = 0, oldest = i.due }
			by[i.client].amount = by[i.client].amount + i.amount
			by[i.client].oldest = math.min(by[i.client].oldest, i.due)
		end
	end
	local out = {}
	for _, v in pairs(by) do table.insert(out, v) end
	table.sort(out, function(a, b) return a.amount > b.amount end)
	return out
end
-- chase a client's overdue invoices: pulls their payday earlier
function M.chase(client_id, strength)
	local got = 0
	for _, i in ipairs(S.co.invoices) do
		if not i.paid and i.client == client_id and S.month >= i.due then
			local pull = math.floor(strength + math.random() * 1.5)
			i.pay = math.max(S.month, i.pay - pull)
			if i.pay <= S.month then
				i.paid = true; S.co.cash = S.co.cash + i.amount; got = got + i.amount
				S.co.mis.collect = S.co.mis.collect + i.amount
			end
		end
	end
	return got
end
-- invoice discounting: cash now for a not-yet-due invoice from a big client, at a fee
function M.discount(inv_id)
	local i = U.find(S.co.invoices, inv_id)
	if not i or i.paid then return 0 end
	local months = math.max(1, i.due - S.month)
	local fee = i.amount * (0.012 * months + 0.008)
	i.paid = true; i.factored = true
	local cash = i.amount - fee
	S.co.cash = S.co.cash + cash
	S.co.mis.collect = S.co.mis.collect + cash
	S.co.mis.fin = S.co.mis.fin + fee
	return cash, fee
end
function M.can_discount(i)
	local cl = W.client(i.client)
	return not i.paid and S.month <= i.due and (cl.size == "large" or cl.size == "ent")
end
-- a bank credit line secured on receivables
function M.credit_limit()
	local tot = M.receivables()
	local rev = S.co.runrate or 0
	-- 0.7.0: and against the plants you've paid for (project finance)
	return math.max(0, tot * 0.6 + rev * 0.05 + IND().book() * 0.7)
end
function M.borrow(amount)
	amount = math.min(amount, M.credit_limit() - S.co.loan)
	if amount <= 0 then return 0 end
	S.co.loan = S.co.loan + amount; S.co.cash = S.co.cash + amount
	return amount
end
function M.repay(amount)
	amount = math.min(amount, S.co.loan, math.max(0, S.co.cash))
	S.co.loan = S.co.loan - amount; S.co.cash = S.co.cash - amount
	return amount
end

------------------------------------------------------------------ the quarter
local function new_mis()
	return { rev = 0, rev_svc = 0, rev_prd = 0, rev_rec = 0, rev_prj = 0, capex = 0, cogs = 0, staff = 0, rent = 0, tools = 0, mkt = 0, other = 0, fin = 0, tax = 0,
		collect = 0, paid_out = 0, funding = 0 }
end
M.new_mis = new_mis
function M.begin_quarter()
	S.co.mis = new_mis()
	S.co.cash_start = S.co.cash
end
-- spending during the quarter (actions, dinners, events)
function M.spend(amount, what)
	S.co.cash = S.co.cash - amount
	S.co.mis.other = S.co.mis.other + amount
	S.co.mis.paid_out = S.co.mis.paid_out + amount
end

local function pay(amount, field)
	local co = S.co
	co.cash = co.cash - amount
	co.mis[field] = co.mis[field] + amount
	co.mis.paid_out = co.mis.paid_out + amount
end

-- one month of business
local function month(rep)
	local co = S.co
	local m = S.month
	-- delivery and billing
	local cap, need = M.delivery_capacity(), M.delivery_need()
	local fill = need > 0 and math.min(1, cap / need) or 1
	local q = M.delivery_quality()
	local cover = M.csm_books()
	-- 0.7.0: what the plants can deliver this month, by kind of plant
	local ind = IND()
	local covs = {}
	local function cov_of(aid)
		if not aid then return 1 end
		if covs[aid] == nil then covs[aid] = ind.coverage(aid) end
		return covs[aid]
	end
	local sec = co.sector or "it"
	local cg = ind.COGS[sec] or ind.COGS.defence
	local curtail = sec == "energy" and (ind.sxs("energy").curtail_q or -1) == S.q
	for _, k in ipairs(co.contracts) do
		local csm = cover[k.client]
		local care = csm and (6 + csm.talent / 8) * (csm.ramp or 1) * (1 + 0.3 * M.exec_bonus("cco")) or 0
		-- a CSM keeps in touch with the client's people, so relationships don't wither between your visits
		if csm then
			local cap = 62 + csm.talent / 6 + 10 * M.exec_bonus("cco")
			for _, c in ipairs(S.contacts) do
				if c.company == k.client and c.kind == "client" then
					if c.rel < cap then c.rel = math.min(cap, c.rel + 4 + csm.talent / 20) end
					c.touched = S.q
				end
			end
		end
		if k.left > 0 then
			if k.kind == "services" then
				local billed = k.fee * fill * (1 - k.adv)
				local rec = k.fee * fill
				co.mis.rev = co.mis.rev + rec; co.mis.rev_svc = co.mis.rev_svc + rec
				if billed > 0 then M.invoice(k, billed, m, k.net, "Services, " .. U.mname(m)) end
				-- satisfaction: staffing and quality
				local target = 35 + fill * 30 + (q - 45) * 0.5 + care
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.12, 0, 100)
			elseif k.kind == "recurring" then
				-- supply by the unit: power, racks, batches, seats. Plants must be up to deliver.
				local o = D.offering(k.oid)
				local cv = cov_of(o.asset)
				if curtail and o.asset == "solar_farm" then cv = cv * 0.8 end
				local part = (k.qual and k.qual > 0) and 0.25 or 1
				local rec = k.sub / 12 * cv * part
				co.mis.rev = co.mis.rev + rec; co.mis.rev_rec = (co.mis.rev_rec or 0) + rec
				local cost = rec * (o.cogs or (o.asset and cg.recurring or cg.soft))
				co.mis.cogs = co.mis.cogs + cost
				co.mis.rec_gm = (co.mis.rec_gm or 0) + rec - cost
				co.cash = co.cash - cost; co.mis.paid_out = co.mis.paid_out + cost
				if rec > 0 then M.invoice(k, rec, m, k.net, (k.qual and k.qual > 0) and ("Validation batches, " .. U.mname(m)) or (o.name .. ", " .. U.mname(m))) end
				if k.qual and k.qual > 0 then k.qual = k.qual - 1 end
				local target = 40 + cv * 25 + (q - 45) * 0.4 + fill * 12 + care
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.1, 0, 100)
			elseif k.kind == "project" then
				-- a project is billed as it's built; short crews or a missing plant slow it down
				local o = D.offering(k.oid)
				local eff = o.gate == "film" and 1 or math.min(fill, cov_of(o.asset))
				local step = math.max(0, math.min(eff, k.months - (k.done or 0)))
				k.done = (k.done or 0) + step
				k.age = (k.age or 0) + 1
				local rec = k.total / k.months * step
				co.mis.rev = co.mis.rev + rec; co.mis.rev_prj = (co.mis.rev_prj or 0) + rec
				local cost = rec * (o.cogs or cg.project)
				co.mis.cogs = co.mis.cogs + cost
				co.cash = co.cash - cost; co.mis.paid_out = co.mis.paid_out + cost
				local billed = rec * (1 - k.adv)
				if billed > 0 then M.invoice(k, billed, m, k.net, o.name .. ", " .. U.mname(m)) end
				-- very late: liquidated damages
				if not k.ld and k.age > k.months * 1.3 + 1 then
					k.ld = true
					local ld = U.round(k.total * 0.05, 1)
					pay(ld, "other")
					rep.alerts = rep.alerts or {}
					table.insert(rep.alerts, W.client(k.client).name .. " charges " .. U.money(ld) .. " for the late " .. o.name:lower() .. ".")
				end
				local target = 35 + eff * 35 + (q - 45) * 0.5 + care - (k.age > k.months and 15 or 0)
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.12, 0, 100)
			else
				local pr = M.product_for(k.oid)
				local rec = k.sub / 12
				co.mis.rev = co.mis.rev + rec; co.mis.rev_prd = co.mis.rev_prd + rec
				co.mis.cogs = co.mis.cogs + rec * 0.18
				co.cash = co.cash - rec * 0.18; co.mis.paid_out = co.mis.paid_out + rec * 0.18
				if k.billing == "quarterly" and (m - k.start) % 3 == 2 then M.invoice(k, k.sub / 4, m, k.net, "Licences, quarter to " .. U.mname(m)) end
				if k.billing == "annual" and m > k.start and (m - k.start) % 12 == 0 and k.left > 0 then M.invoice(k, k.sub, m, k.net, "Licences, year " .. math.floor((m - k.start) / 12) + 1) end
				local edge = pr and M.edge(pr) or -30
				local target = 60 + edge * 0.8 + care
				if pr and pr.retired then target = 25 end
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.1, 0, 100)
			end
			if k.kind == "project" then
				k.left = (k.done or 0) >= k.months - 0.01 and 0 or math.max(1, math.ceil(k.months - k.done))
			else
				k.left = k.left - 1
			end
		end
	end
	-- plants cost money to run whether or not they're full
	local upkeep = ind.upkeep_month(co)
	if upkeep > 0 then pay(upkeep, "cogs") end
	-- collections
	for _, i in ipairs(co.invoices) do
		if not i.paid and i.pay <= m then
			i.paid = true
			co.cash = co.cash + i.amount
			co.mis.collect = co.mis.collect + i.amount
		end
	end
	-- costs
	local payroll = U.sum(co.staff, function(s) return s.salary end) / 12 * 1.12 + co.founder_salary / 12
	local office = D.OFFICES[co.office]
	local rent = office.rent > 0 and office.rent or office.rent_seat * math.max(1, #co.staff + 1)
	for city in pairs(co.branches) do if city ~= "delhi" then rent = rent + D.BRANCH[D.city(city).country].rent end end
	local tools = 0.06 * (#co.staff + 1)
	local mkt = co.mkt_budget / 3
	local interest = co.loan * E.interest(S.econ) / 12
	pay(rent, "rent"); pay(tools, "tools"); pay(mkt, "mkt"); pay(interest, "fin")
	if co.cash >= payroll then
		pay(payroll, "staff")
		if co.unpaid_salary > 0 and co.cash >= co.unpaid_salary then pay(co.unpaid_salary, "staff"); co.unpaid_salary = 0 end
		co.missed_pay = 0
	else
		local part = math.max(0, co.cash)
		pay(part, "staff")
		co.unpaid_salary = co.unpaid_salary + (payroll - part)
		co.missed_pay = co.missed_pay + 1
		for _, s in ipairs(co.staff) do s.morale = math.max(0, s.morale - 18) end
		rep.alerts = rep.alerts or {}
		table.insert(rep.alerts, "Salaries delayed in " .. U.mname(m) .. ". Morale is collapsing.")
	end
	co.mis.staff_accrued = (co.mis.staff_accrued or 0) + payroll
	-- product hosting is paid as it accrues
	S.month = m + 1
end

-- staff do their work for the quarter (before the months run)
local function staff_work(rep)
	local co = S.co
	require(CXO_MOD).before_work(rep)
	-- engineers build products
	for _, pr in ipairs(co.products) do
		if not pr.retired then
			local cap = M.product_capacity(pr)
			if cap > 0 then M.work_product(pr, cap) end
			-- every customer adds support and maintenance load: quality slips unless engineers keep up
			if pr.live then
				local p_cov = M.pm_cover()
				pr.quality = math.max(0, pr.quality - (0.9 + 0.55 * math.sqrt(M.customers(pr))) * (1 - 0.4 * p_cov) * (1 - 0.3 * M.exec_bonus("cto")))
			end
		end
	end
	-- salespeople work their deals and find new ones
	local sales = M.staff_of("sales")
	for _, s in ipairs(sales) do
		local slots = M.rep_slots(s)
		local mine = {}
		for _, d in ipairs(co.deals) do if d.owner == s.id then table.insert(mine, d) end end
		-- pick up unowned deals the founder isn't working
		for _, d in ipairs(co.deals) do
			if #mine >= slots then break end
			if d.owner == "you" and not d.ready and (d.worked < S.q or d.tcv < (co.founder_floor or 0)) then d.owner = s.id; table.insert(mine, d) end
		end
		-- they put real time into their best few deals (furthest along, then biggest); the rest get scraps
		table.sort(mine, function(a, b) if (a.ready or false) ~= (b.ready or false) then return a.ready == true end
			if a.stage ~= b.stage then return a.stage > b.stage end return a.tcv > b.tcv end)
		for i, d in ipairs(mine) do
			local pts = (55 + s.talent * 0.9) * (s.ramp or 1) * (0.6 + s.morale / 250) * (s.notice and 0.7 or 1) * (1 + 0.25 * M.exec_bonus("cro"))
			if i > slots then pts = pts * 0.25 end
			if d.stage == 4 then pts = pts + (M.deal_capability(d) - 50) * 0.4 end
			M.advance(d, pts, false)
		end
		local offers = M.live_offerings()
		if #offers > 0 and #mine < slots then
			for _ = 1, U.poisson((0.5 + s.talent / 90) * E.r(S.econ).leads) do
				local cl = pick_client(co.brand + s.talent / 2, s.city or "delhi")
				if cl then local d = M.new_deal(cl, U.pick(offers).id, "outbound"); d.owner = s.id; d.by = s.id end
			end
		end
	end
	-- customer success: find more work inside their accounts, and work those deals
	local cover, books = M.csm_books()
	local offers_now = M.live_offerings()
	for _, k in ipairs(co.contracts) do
		local csm = cover[k.client]
		if csm and #offers_now > 0 and k.sat >= 55 then
			local busy = false
			for _, d in ipairs(co.deals) do if d.client == k.client then busy = true end end
			if not busy and not k.si and U.chance((0.06 + csm.talent / 700) * (csm.ramp or 1) * (k.sat / 80) * (1 + 0.3 * M.exec_bonus("cco"))) then
				local d = M.new_deal(W.client(k.client), U.pick(offers_now).id, "upsell", k.contact and W.contact(k.contact), 3)
				d.owner = csm.id; d.by = csm.id
				rep.upsell = (rep.upsell or 0) + 1
			end
		end
	end
	for _, s in ipairs(M.staff_of("csm")) do
		for _, d in ipairs(co.deals) do
			if d.owner == s.id then M.advance(d, (45 + s.talent * 0.7) * (s.ramp or 1) * (s.notice and 0.7 or 1), false) end
		end
	end
	-- marketing builds the brand; brand fades without it
	local mk = M.staff_of("mkt")
	local gain = U.sum(mk, function(s) return (1.5 + s.talent / 28) * (s.ramp or 1) end) + co.mkt_budget * 0.35 / (1 + co.brand / 40)
	co.brand = U.clamp(co.brand * 0.95 + gain, 0, 100)
	-- inbound leads
	local offers = M.live_offerings()
	if #offers > 0 then
		local n = U.poisson(co.brand / 22 * E.r(S.econ).leads)
		for _ = 1, n do
			local o = U.pick(offers)
			if U.chance(U.clamp(E.demand(S.econ, o.cat) * 0.75, 0.2, 1)) then
				local cities = {}
				for _, c in ipairs(D.CITIES) do if M.presence(c.id) then table.insert(cities, { c.id, c.id == "delhi" and 3 or 1 }) end end
				local cl = pick_client(co.brand * 1.2, U.wpick(cities))
				if cl then M.new_deal(cl, o.id, "inbound"); rep.inbound = (rep.inbound or 0) + 1 end
			end
		end
	end
	-- systems integrators bring their deals (IT only)
	if IND().is_it() then require(PARTNERS_MOD).quarter(rep) end
	-- finance staff chase overdue money
	local fin = best("fin")
	if fin > 0 then
		for _, o in ipairs(M.overdue_by_client()) do M.chase(o.client, fin / 70) end
	end
end

-- deals cool off without attention
local function cool_deals(rep)
	local co = S.co
	for i = #co.deals, 1, -1 do
		local d = co.deals[i]
		d.age = d.age + 1
		local paused = d.trial or (d.frozen and d.frozen > S.q)
		if d.worked < S.q and not paused then d.heat = d.heat - (d.stage <= 1 and 20 or d.stage <= 2 and 13 or 9) end
		-- a keen client runs its own process: evaluations, approvals, procurement
		if d.heat >= 50 and not d.ready and d.stage >= 2 and not paused then M.advance(d, 14, false) end
		if d.heat <= 0 then
			table.remove(co.deals, i)
			local cl = W.client(d.client)
			if cl.status == "prospect" then cl.status = "none" end
			rep.cold = (rep.cold or 0) + 1
			co.counts.cold = co.counts.cold + 1
		end
	end
end

-- contracts ending: renewals, churn, and references
local function happy_client(k, cl, rep)
	if k.sat >= 80 and U.chance(0.12) then
		M.new_deal(cl, k.oid, "upsell", k.contact and W.contact(k.contact), 3)
		rep.upsell = (rep.upsell or 0) + 1
		if U.chance(0.5) then
			local ref = pick_client(S.co.brand + 30, cl.city)
			if ref then M.new_deal(ref, k.oid, "referral"); rep.referrals = (rep.referrals or 0) + 1 end
		end
	end
end
-- the chance a contract renews at the end of its year
function M.renew_chance(k, cover)
	local csm = cover and cover[k.client] or M.csm_for(k.client)
	local p
	if csm then p = 0.61 + k.sat / 400 + csm.talent / 500      -- around 80% with a decent CSM on a happy account
	else p = 0.2 + k.sat / 250 end
	p = p + 0.05 * M.exec_bonus("cco")
	if k.bundle and #M.bundle_parts(k) > 1 then p = p + 0.06 end          -- a stitched platform is hard to rip out
	if k.si then
		local si = require(PARTNERS_MOD).get(k.si)
		p = p + (si and (si.rel - 50) / 400 or -0.1)
	end
	if k.kind == "product" then
		local pr = M.product_for(k.oid)
		if pr and pr.retired then return 0 end
		if pr then p = p + U.clamp(M.edge(pr), -30, 20) / 200 end
	end
	if k.kind == "recurring" then
		local o = D.offering(k.oid)
		-- a plant on a long contract is hard to replace; GPUs in an AI winter are easy to drop
		if o.asset then p = p + 0.08 end
		if o.practice == "gpu" and (IND().sxs("dc").winter_q or -1) > S.q then p = p - 0.25 end
	end
	return U.clamp(p * E.r(S.econ).close ^ 0.5, 0.05, 0.95)
end
local function contracts_review(rep)
	local co = S.co
	local cover = M.csm_books()
	for i = #co.contracts, 1, -1 do
		local k = co.contracts[i]
		local cl = W.client(k.client)
		local gone = false
		local csm = cover[k.client]
		if k.dead then
			-- ended by an event (an airline collapse, a failed drug trial)
			gone = true
			rep.ended = (rep.ended or 0) + 1
		elseif k.kind == "project" and k.left <= 0 then
			-- delivered: no renewal, but a happy client orders again
			gone = true
			rep.completed = (rep.completed or 0) + 1
			W.news(S.co.name .. " delivers " .. cl.name .. "'s " .. D.offering(k.oid).name:lower() .. ".", "good")
			if k.sat >= 60 and U.chance(0.2 + k.sat / 400) then
				M.new_deal(cl, k.oid, "upsell", k.contact and W.contact(k.contact), 3)
				rep.upsell = (rep.upsell or 0) + 1
			end
		elseif k.kind == "project" then
			happy_client(k, cl, rep)
		-- a product (or a supply contract) that keeps failing them: a CSM can usually hold the line
		elseif (k.kind == "product" or k.kind == "recurring") and k.left > 0 and k.sat < (k.kind == "recurring" and 25 or 30) and U.chance(csm and 0.08 or 0.25) then
			gone = true
			rep.churned = (rep.churned or 0) + 1
			W.news(cl.name .. " cancels its " .. D.offering(k.oid).name .. (k.kind == "recurring" and " contract." or " subscription."), "bad")
		elseif k.left <= 0 then
			if U.chance(M.renew_chance(k, cover)) then
				-- the other sectors renew for another full term
				k.left = D.offering(k.oid).sector and k.months or 12; k.renewals = k.renewals + 1
				-- a renewal with someone minding the account usually comes with a small uplift
				local up = csm and 1.05 or 1
				if k.kind == "services" then k.fee = U.round(k.fee * up, 1) else k.sub = U.round(k.sub * up, 1) end
				k.tcv = M.acv(k)
				rep.renewed = (rep.renewed or 0) + 1
				local key = csm and "renew_csm" or "renew_alone"
				co.counts[key] = (co.counts[key] or 0) + 1
				if k.kind == "product" and k.billing == "annual" then M.invoice(k, k.sub, S.month, k.net, "Annual renewal") end
				if csm then csm.deals = (csm.deals or 0) + 1 end
			else
				gone = true
				rep.ended = (rep.ended or 0) + 1
				local key = csm and "walk_csm" or "walk_alone"
				co.counts[key] = (co.counts[key] or 0) + 1
				W.news(cl.name .. " walks away at renewal.", "bad")
			end
		else
			happy_client(k, cl, rep)
		end
		if gone then
			table.remove(co.contracts, i)
			local still = false
			for _, o in ipairs(co.contracts) do if o.client == cl.id then still = true end end
			if not still then cl.status = "former" end
		end
	end
end

-- people: ramp-up, morale, attrition, poaching
local function people(rep)
	local co = S.co
	local r = E.r(S.econ)
	for i = #co.staff, 1, -1 do
		local s = co.staff[i]
		s.ramp = math.min(1, (s.ramp or 1) + 0.5)
		local market = M.salary_for(s.role, s.talent)
		local paygap = (s.salary - market) / market
		local target = 62 + paygap * 60 + (co.morale - 60) * 0.3 + (co.missed_pay > 0 and -30 or 0) + 6 * M.exec_bonus("chro")
		s.morale = U.clamp(s.morale + (target - s.morale) * 0.3, 0, 100)
		local p = r.attr * (s.morale < 40 and 2.2 or s.morale < 55 and 1.4 or 0.8) * (s.talent > 75 and 1.4 or 1)
		if s.exec then p = p * 0.6 * D.trait(s.trait).poach else p = p * (1 - 0.35 * M.exec_bonus("chro")) end
		if co.missed_pay >= 2 then p = p + 0.25 end
		if s.notice and S.q > s.notice then
			-- notice served: gone
			table.remove(co.staff, i)
			for _, d in ipairs(co.deals) do if d.owner == s.id then d.owner = "you" end end
			rep.quit = rep.quit or {}
			table.insert(rep.quit, s.name .. " (" .. D.ROLES[s.role].name .. ")")
		elseif not s.notice and U.chance(p) then
			-- a quarter's notice: time to talk them round
			s.notice = S.q
			s.why = co.missed_pay > 0 and "unpaid" or (paygap < -0.08 and "pay") or (s.morale < 45 and "unhappy") or "offer"
			if s.exec and s.why == "offer" then
				local rv = {}
				for _, x in ipairs(S.rivals) do if x.alive then table.insert(rv, x.name) end end
				s.poached_by = #rv > 0 and U.pick(rv) or "a rival"
			end
			rep.resigned = rep.resigned or {}
			table.insert(rep.resigned, s.name .. " (" .. D.ROLES[s.role].name .. ")")
		end
	end
	co.morale = U.clamp(co.morale + (60 - co.morale) * 0.15, 0, 100)
end

-- Where wins came from over the last four quarters: by who found them, and by city, against what they cost.
function M.origin_report()
	local co = S.co
	local since = S.q - 3
	local by, cities = {}, {}
	local function row(t, key, label)
		t[key] = t[key] or { key = key, label = label, acv = 0, n = 0, cost = 0 }
		return t[key]
	end
	for _, w in ipairs(co.wins or {}) do
		if w.q >= since then
			local key, label = w.by, nil
			if key == "you" then label = "You"
			elseif key == "inbound" then label = "Inbound (brand)"
			elseif key == "referral" then label = "Referrals"
			else
				local s = U.find(co.staff, key)
				label = (s and s.name or w.by_name or "Former staff") .. ((w.by_role == "csm" or (s and s.role == "csm")) and " (CSM)" or "")
			end
			local r = row(by, key, label); r.acv = r.acv + w.acv; r.n = r.n + 1
			local c = row(cities, w.city, D.city(w.city).name); c.acv = c.acv + w.acv; c.n = c.n + 1
		end
	end
	-- a year of what they cost: the person's salary; for a city, its salespeople and its office rent
	for _, s in ipairs(co.staff) do
		if s.role == "sales" or s.role == "csm" then
			local r = row(by, s.id, s.name .. (s.role == "csm" and " (CSM)" or "")); r.cost = s.salary * 1.12
			if s.role == "sales" then local c = row(cities, s.city or "delhi", D.city(s.city or "delhi").name); c.cost = c.cost + s.salary * 1.12 end
		end
	end
	for city in pairs(co.branches) do
		if city ~= "delhi" then local c = row(cities, city, D.city(city).name); c.cost = c.cost + D.BRANCH[D.city(city).country].rent * 12 end
	end
	local a, b = {}, {}
	for _, r in pairs(by) do table.insert(a, r) end
	for _, r in pairs(cities) do table.insert(b, r) end
	table.sort(a, function(x, y) return x.acv > y.acv end)
	table.sort(b, function(x, y) return x.acv > y.acv end)
	return a, b
end

-- someone has resigned: talk (free) or counter-offer (a raise). One try each.
function M.retain(s, how)
	if not s.notice then return true end
	local market = M.salary_for(s.role, s.talent)
	local p
	if how == "talk" then
		if s.talked then return false, "You've already talked." end
		s.talked = true
		p = s.why == "unhappy" and 0.45 or s.why == "offer" and 0.2 or s.why == "unpaid" and 0.1 or 0.15
		p = p + S.player.charisma / 400
	else
		if s.countered then return false, "You've already made an offer." end
		s.countered = true
		local new = U.round(math.max(s.salary * 1.2, market * 1.1), 1)
		s.salary = new
		p = s.why == "pay" and 0.8 or s.why == "offer" and 0.6 or s.why == "unhappy" and 0.45 or 0.3
	end
	if U.chance(p) then
		s.notice, s.why, s.talked, s.countered = nil, nil, nil, nil
		s.morale = math.min(100, s.morale + 25)
		return true
	end
	return false
end

-- valuation: run-rate revenue x the market multiple, adjusted for kind and growth; a floor from the last round
function M.valuation()
	local co = S.co
	local h = co.history
	local rr = (co.mis_last and co.mis_last.rev or 0) * 4
	co.runrate = rr
	local prd = (co.mis_last and co.mis_last.rev_prd or 0) * 4
	-- 0.7.0: long supply contracts are valued well, one-off projects poorly
	local rec = (co.mis_last and co.mis_last.rev_rec or 0) * 4
	local prj = (co.mis_last and co.mis_last.rev_prj or 0) * 4
	local svc = math.max(0, rr - prd - rec - prj)
	local yoy = 0
	if #h >= 5 and h[#h - 4].rev > 0 then yoy = (h[#h].rev / h[#h - 4].rev) - 1 end
	local g = 1 + U.clamp(yoy, -0.5, 2) * 0.6
	local m = S.econ.multiple
	-- supply is valued on what it keeps after its costs (resold power is worth far less than a power plant's own)
	local rec_gm = co.mis_last and co.mis_last.rec_gm and co.mis_last.rec_gm * 4 or rec * 0.8
	local v = (prd * m + rec_gm * m * 0.75 + svc * m * 0.32 + prj * m * 0.18) * g
	-- plants are worth at least most of what they cost; what's borrowed against them isn't yours
	v = math.max(v, IND().book() * 0.9) - (co.loan or 0) * (co.sector ~= "it" and 1 or 0)
	-- before revenue: what the product and team look like
	local floor = 0
	for _, pr in ipairs(co.products) do if not pr.retired then floor = floor + 150 + pr.dev * 3 + pr.quality * 6 end end
	floor = floor + S.player.reputation * 4 + #co.staff * 8
	co.valuation = math.max(v, floor * (0.6 + S.econ.vc_index * 0.4), (co.last_post or 0) * 0.7)
	return co.valuation
end

function M.quarter_end(rep)
	local co = S.co
	rep.biz = true
	staff_work(rep)
	for _ = 1, 3 do month(rep) end
	-- plants being built, approvals, field trials, sector events (game/industry.lua)
	IND().quarter(rep)
	-- tax on profits, paid quarterly
	local mis = co.mis
	local ebitda = mis.rev - mis.cogs - (mis.staff_accrued or 0) - mis.rent - mis.tools - mis.mkt - mis.other
	local ebt = ebitda - mis.fin
	if S.q % 4 == 0 then co.fy_profit = 0 end
	co.fy_profit = co.fy_profit + ebt
	if ebt > 0 and co.fy_profit > 0 then
		local tax = math.min(ebt, co.fy_profit) * 0.25
		pay(tax, "tax")
	end
	mis.ebitda = ebitda; mis.ebt = ebt; mis.net = ebt - mis.tax
	-- salespeople close their own ready deals on the client's terms
	for i = #co.deals, 1, -1 do
		local d = co.deals[i]
		if d.ready and d.owner ~= "you" then
			local ok, k = M.close(d, 0, "theirs")
			rep.closed = rep.closed or {}
			table.insert(rep.closed, { ok = ok, name = W.client(d.client).name, tcv = d.tcv, by = (U.find(co.staff, d.owner) or {}).name })
		end
	end
	co.founder_fte = 0
	cool_deals(rep)
	contracts_review(rep)
	people(rep)
	require(CXO_MOD).after(rep)
	-- history for the MIS
	local rcv, overdue = M.receivables()
	table.insert(co.history, { q = S.q, rev = mis.rev, ebitda = ebitda, net = mis.net, cash = co.cash, collect = mis.collect,
		staff = #co.staff, rcv = rcv, overdue = overdue })
	if #co.history > 24 then table.remove(co.history, 1) end
	co.revenue_total = co.revenue_total + mis.rev
	co.mis_last = mis
	M.valuation()
	rep.mis = mis
	local s = sim()
	if mis.rev > 0 and ebt > 0 then s.milestone("profit_q") end
	if co.revenue_total >= 100 then s.milestone("rev_1cr") end
	if co.revenue_total >= 1000 then s.milestone("rev_10cr") end
	if co.revenue_total >= 10000 then s.milestone("rev_100cr") end
	if co.revenue_total >= 100000 then s.milestone("rev_1000cr") end
	if co.valuation >= 10000 then s.milestone("val_100cr") end
	if co.valuation >= 100000 then s.milestone("val_1000cr") end
	if co.valuation >= 100000 * D.USD / 10 then s.milestone("unicorn") end
	-- broke: the bank won't wait for ever
	if co.missed_pay >= 3 or (co.cash < -20 and co.loan >= M.credit_limit() and co.missed_pay >= 2) then
		rep.fold = true
	end
end

-- the stake you own, at today's valuation
-- 0.6.0: across every company you own
function M.stake_value() return require("game.late").stakes() end

return M
