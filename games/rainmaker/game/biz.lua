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
	S.co = {
		name = name, founded = S.q, cash = invest, invested = invest, founder_salary = founder_salary or 0,
		offerings = {}, products = {}, staff = {}, deals = {}, contracts = {}, invoices = {}, fundraise = nil,
		brand = 4 + p.reputation / 5, office = 1, mkt_budget = 0, loan = 0, round = 0, founder_pct = 1,
		cap = { { name = "You", pct = 1 } }, history = {}, counts = { contracts = 0, leads = 0, lost = 0, cold = 0 }, revenue_total = 0,
		missed_pay = 0, valuation = 0, runrate = 0, fy_profit = 0, morale = 70, unpaid_salary = 0,
		branches = { delhi = true },
	}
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
		if o.kind == "services" then table.insert(out, o)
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
	local b = D.ROLES[role].bands[band_for(talent)]
	local lo, hi = b[1], b[2]
	local tl = ({ 20, 45, 65, 82 })[band_for(talent)]
	local th = ({ 45, 65, 82, 99 })[band_for(talent)]
	return (lo + (hi - lo) * U.clamp((talent - tl) / (th - tl), 0, 1)) * S.econ.wage_index
end
-- candidates for a role. source: "office" (mixed), "campus" (juniors, cheap, raw)
local PTCAT = { eng = { "eng_young", "eng_senior" }, pm = { "eng_senior", "creative" }, sales = { "sales_in", "firm_junior" },
	mkt = { "creative", "firm_junior" }, fin = { "helper", "firm_junior" } }
function M.candidates(role, source, n, city)
	local out = {}
	city = city or "delhi"
	local abroad = D.city(city).country ~= "IN"
	for _ = 1, n or 4 do
		local talent
		if source == "campus" then talent = U.clamp(U.gauss(40, 14), 18, 75)
		elseif source == "senior" then talent = U.clamp(U.gauss(74, 10), 55, 97)
		else talent = U.clamp(U.gauss(55, 16), 22, 95) end
		talent = math.floor(talent)
		local sex = U.chance(role == "eng" and 0.25 or 0.35) and "f" or "m"
		local sal = M.salary_for(role, talent) * U.rnd(0.9, 1.12) * (source == "campus" and 0.85 or 1) * (abroad and D.city(city).rate * 1.5 or 1)
		local cats = abroad and { D.city(city).country == "US" and "sales_us" or "sales_uk" } or (source == "campus" and { "eng_young", "creative", "firm_junior" } or PTCAT[role])
		local c = { name = N.for_city(sex, city), sex = sex, role = role, talent = talent, salary = U.round(sal, 1),
			level = band_for(talent), source = source, city = city, pt_cats = cats }
		if sex == "f" then c.age = U.irnd(source == "campus" and 21 or 24, source == "campus" and 26 or 38) end
		table.insert(out, c)
	end
	return out
end
function M.hire(c)
	local co = S.co
	local s = { id = nid("s"), name = c.name, sex = c.sex, role = c.role, talent = c.talent, salary = c.salary, morale = 75,
		joined = S.q, ramp = 0.5, assign = nil, deals = 0, city = c.city or "delhi", age = c.age, rom = c.rom,
		pt = c.pt or W.portrait(c.pt_cats or { "firm_junior" }, c.sex) }
	if s.role == "eng" then
		-- new engineers go where the work is
		local pr = nil
		for _, p in ipairs(co.products) do if not p.retired then pr = p end end
		local svc = false
		for _, oid in ipairs(co.offerings) do if D.offering(oid).kind == "services" then svc = true end end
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
function M.seats() return D.OFFICES[S.co.office].seats end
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
	for _, k in ipairs(S.co.contracts) do if k.kind == "services" and k.left > 0 then n = n + k.fte end end
	return n
end
function M.delivery_quality()
	local t, n = 0, 0
	for _, s in ipairs(S.co.staff) do if s.role == "eng" and s.assign == "delivery" then t = t + s.talent; n = n + 1 end end
	return n > 0 and t / n or 40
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
	return cap * (1 + best("pm") / 160)
end
function M.work_product(pr, pts)
	if not pr.live then
		pr.dev = pr.dev + pts
		if pr.dev >= 100 then
			pr.dev = 100
			pr.live = true
			pr.launched = S.q
			pr.quality = U.clamp(35 + pts * 0.3 + best("pm") * 0.15 + S.player.skills.product * 0.15, 30, 75)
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

------------------------------------------------------------------ brand and leads
-- capability to deliver an offering: product quality, or the delivery team's strength
function M.capability(o)
	if o.kind == "product" then
		local pr = M.product_for(o.id)
		return pr and pr.live and pr.quality or 0
	end
	return U.clamp(M.delivery_quality() * 0.6 + S.player.skills.product * 0.2 + 15, 0, 100)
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
		if c.status ~= "client" and (not city or c.city == city) then
			local busy = false
			for _, d in ipairs(S.co and S.co.deals or {}) do if d.client == c.id then busy = true end end
			if not busy then table.insert(pool, { c, w[c.size] }) end
		end
	end
	if #pool == 0 then return nil end
	return U.wpick(pool)
end

-- a new deal. source: outbound | inbound | referral | rolodex | upsell | renewal
function M.new_deal(client, oid, source, contact, stage)
	local co = S.co
	local o = D.offering(oid)
	local sz = D.size(client.size)
	local r = E.r(S.econ)
	local cm = D.city(client.city).rate
	local d = { id = nid("d"), client = client.id, oid = oid, kind = o.kind, source = source, stage = stage or 1, prog = 0,
		heat = U.irnd(45, 75), owner = "you", age = 0, created = S.q, worked = S.q }
	-- big clients start an unknown vendor on a pilot: deal size grows with your credibility
	local cred = M.credibility()
	if o.kind == "services" then
		local want = U.irnd(sz.fte[1], sz.fte[2])
		d.fte = math.max(1, math.floor(math.min(want, math.max(sz.fte[1] * 0.5, cred)) + 0.5))
		d.fee = U.round(d.fte * U.rnd(sz.rate[1], sz.rate[2]) * cm * (0.85 + r.size * 0.15) * S.econ.wage_index ^ 0.8, 1)
		d.months = U.irnd(sz.months[1], sz.months[2])
		d.tcv = d.fee * d.months
	else
		d.sub = U.round(U.rnd(sz.sub[1], sz.sub[2]) * cm * r.size * U.clamp(cred / 10, 0.3, 1), 1)
		d.months = 12
		d.tcv = d.sub
	end
	if not contact then
		local cs = W.contacts_at(client.id)
		contact = #cs > 0 and U.pick(cs) or W.meet_client_contact(client)
	end
	d.contact = contact and contact.id
	if source == "inbound" or source == "referral" then d.stage = math.max(d.stage, 2); d.heat = d.heat + 10 end
	if source == "rolodex" and contact then d.heat = U.clamp(30 + contact.rel * 0.6, 30, 95); d.stage = math.max(d.stage, 2) end
	if source == "upsell" or source == "renewal" then d.stage = 3; d.heat = 80 end
	client.status = client.status == "client" and "client" or "prospect"
	table.insert(co.deals, d)
	co.counts.leads = co.counts.leads + 1
	sim().milestone("first_lead")
	return d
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
			table.insert(out, M.new_deal(cl, o.id, "outbound", nil, 1))
		end
	end
	return out
end

function M.need(d)
	local sz = D.size(M.client_of(d).size)
	return 50 * sz.diff
end
function M.client_of(d) return W.client(d.client) end
function M.skips_rfp(d) return M.client_of(d).size == "sme" end

-- push a deal forward by pts; returns stage-change text or nil
function M.advance(d, pts, by_you)
	if d.stage >= 6 or d.ready then return nil end
	d.prog = d.prog + pts
	d.heat = U.clamp(d.heat + (by_you and 12 or 5), 0, 100)
	d.worked = S.q
	local msg
	while d.prog >= M.need(d) and not d.ready do
		d.prog = d.prog - M.need(d)
		if d.stage == 5 then
			d.ready = true
			d.prog = 0
			msg = "ready to close"
		else
			d.stage = d.stage + 1
			if d.stage == 4 and M.skips_rfp(d) then d.stage = 5 end
			if d.stage == 4 then sim().milestone("first_rfp") end
			msg = D.STAGES[d.stage]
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
	if d.stage == 4 then pts = pts + (M.capability(o) - 50) * 0.5 + p.skills.product * 0.15 end
	if p.stress > 75 then pts = pts * 0.8 end
	if c then W.touch(c, 6) end
	p.skills.sales = math.min(100, p.skills.sales + 0.6)
	return M.advance(d, math.max(10, pts), true), pts
end

-- the chance a proposal wins, given price and terms choices
function M.win_chance(d, price, terms)
	local cl = M.client_of(d)
	local o = D.offering(d.oid)
	local c = d.contact and W.contact(d.contact)
	local p = 0.5 + (c and (c.rel - 40) / 250 or -0.05) + (M.capability(o) - 55) / 220 + (E.demand(S.econ, o.cat) - 1) * 0.15
	p = p + S.co.brand / 600 + S.player.skills.sales / 500
	p = p * E.r(S.econ).close
	p = p + ({ [-1] = 0.12, [0] = 0, [1] = -0.13 })[price or 0]
	if terms == "net30" then p = p - ((cl.size == "ent" or cl.ind == "psu") and 0.12 or 0.07) end
	if terms == "advance" then p = p - 0.04 end
	if d.source == "renewal" or d.source == "upsell" then p = p + 0.15 end
	-- big companies are wary of small, unknown vendors
	local pen = ({ sme = 0, mid = 0.03, large = 0.1, ent = 0.18 })[cl.size]
	p = p - pen * (1 - math.min(1, (S.co.brand + S.player.reputation) / 80))
	return U.clamp(p, 0.08, 0.93)
end
-- the client's default payment terms (months)
function M.default_net(cl) return math.min(3, D.size(cl.size).net + (cl.ind == "psu" and 1 or 0)) end

-- close a ready deal with the chosen price (-1 discount, 0 list, 1 premium) and terms (theirs | net30 | advance)
function M.close(d, price, terms)
	local co = S.co
	local p = M.win_chance(d, price, terms)
	local cl = M.client_of(d)
	U.remove_id(co.deals, d.id)
	local c = d.contact and W.contact(d.contact)
	if not U.chance(p) then
		co.counts.lost = co.counts.lost + 1
		if c then W.touch(c, -4) end
		if cl.status == "prospect" then cl.status = "none" end
		local rival = U.pick(S.rivals)
		return false, "Lost to " .. (rival and rival.name or "a bigger firm") .. "."
	end
	local mult = ({ [-1] = 0.9, [0] = 1, [1] = 1.1 })[price or 0]
	local net = terms == "net30" and 1 or M.default_net(cl)
	local adv = terms == "advance" and 0.2 or 0
	if terms == "advance" then mult = mult * 0.95 end
	local k = { id = nid("k"), client = d.client, contact = d.contact, oid = d.oid, kind = d.kind, start = S.month,
		months = d.months, left = d.months, net = net, adv = adv, sat = 65, renewals = 0 }
	if d.kind == "services" then
		k.fee = U.round(d.fee * mult, 1); k.fte = d.fte; k.tcv = k.fee * k.months
	else
		k.sub = U.round(d.sub * mult, 1); k.tcv = k.sub
		k.billing = (adv > 0 or cl.size == "sme") and "annual" or "quarterly"
	end
	table.insert(co.contracts, k)
	cl.status = "client"; cl.since = cl.since or S.q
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
	if k.tcv >= 1000 then sim().milestone("big_deal") end
	-- an advance is invoiced at signing; annual subscriptions are invoiced up front
	if adv > 0 and k.kind == "services" then M.invoice(k, k.tcv * adv, S.month, 0, "Advance") end
	if k.kind == "product" and k.billing == "annual" then M.invoice(k, k.sub, S.month, k.net, "Annual subscription") end
	-- sales incentive (4% of the first year) for a salesperson who owned it
	if d.owner ~= "you" then
		local s = U.find(co.staff, d.owner)
		local year = k.kind == "services" and k.fee * math.min(12, k.months) or k.sub
		if s then M.spend(year * 0.04, "commission"); s.deals = s.deals + 1; s.morale = math.min(100, s.morale + 6) end
	end
	return true, k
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
	return math.max(0, tot * 0.6 + rev * 0.05)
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
	return { rev = 0, rev_svc = 0, rev_prd = 0, cogs = 0, staff = 0, rent = 0, tools = 0, mkt = 0, other = 0, fin = 0, tax = 0,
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
	for _, k in ipairs(co.contracts) do
		if k.left > 0 then
			if k.kind == "services" then
				local billed = k.fee * fill * (1 - k.adv)
				local rec = k.fee * fill
				co.mis.rev = co.mis.rev + rec; co.mis.rev_svc = co.mis.rev_svc + rec
				if billed > 0 then M.invoice(k, billed, m, k.net, "Services, " .. U.mname(m)) end
				-- satisfaction: staffing and quality
				local target = 35 + fill * 30 + (q - 45) * 0.5
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.12, 0, 100)
			else
				local pr = M.product_for(k.oid)
				local rec = k.sub / 12
				co.mis.rev = co.mis.rev + rec; co.mis.rev_prd = co.mis.rev_prd + rec
				co.mis.cogs = co.mis.cogs + rec * 0.18
				co.cash = co.cash - rec * 0.18; co.mis.paid_out = co.mis.paid_out + rec * 0.18
				if k.billing == "quarterly" and (m - k.start) % 3 == 2 then M.invoice(k, k.sub / 4, m, k.net, "Subscription, quarter to " .. U.mname(m)) end
				local edge = pr and M.edge(pr) or -30
				local target = 60 + edge * 0.8
				if pr and pr.retired then target = 25 end
				k.sat = U.clamp(k.sat + (target - k.sat) * 0.1, 0, 100)
			end
			k.left = k.left - 1
		end
	end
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
	-- engineers build products
	for _, pr in ipairs(co.products) do
		if not pr.retired then
			local cap = M.product_capacity(pr)
			if cap > 0 then M.work_product(pr, cap) end
			-- every customer adds support and maintenance load: quality slips unless engineers keep up
			if pr.live then pr.quality = math.max(0, pr.quality - 1.5 - 0.25 * M.customers(pr)) end
		end
	end
	-- salespeople work their deals and find new ones
	local sales = M.staff_of("sales")
	for _, s in ipairs(sales) do
		local slots = 2 + math.floor(s.talent / 30)
		local mine = {}
		for _, d in ipairs(co.deals) do if d.owner == s.id then table.insert(mine, d) end end
		-- pick up unowned deals the founder isn't working
		for _, d in ipairs(co.deals) do
			if #mine >= slots then break end
			if d.owner == "you" and d.worked < S.q and not d.ready then d.owner = s.id; table.insert(mine, d) end
		end
		for _, d in ipairs(mine) do
			local pts = (55 + s.talent * 0.9) * (s.ramp or 1) * (0.6 + s.morale / 250)
			if d.stage == 4 then pts = pts + (M.capability(D.offering(d.oid)) - 50) * 0.4 end
			M.advance(d, pts, false)
		end
		local offers = M.live_offerings()
		if #offers > 0 then
			for _ = 1, U.poisson((0.5 + s.talent / 90) * E.r(S.econ).leads) do
				local cl = pick_client(co.brand + s.talent / 2, s.city or "delhi")
				if cl then local d = M.new_deal(cl, U.pick(offers).id, "outbound"); d.owner = s.id end
			end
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
		if d.worked < S.q then d.heat = d.heat - (d.stage <= 1 and 20 or d.stage <= 2 and 13 or 9) end
		-- a keen client runs its own process: evaluations, approvals, procurement
		if d.heat >= 50 and not d.ready and d.stage >= 2 then M.advance(d, 14, false) end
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
local function contracts_review(rep)
	local co = S.co
	for i = #co.contracts, 1, -1 do
		local k = co.contracts[i]
		local cl = W.client(k.client)
		local gone = false
		if k.kind == "services" then
			if k.left <= 0 then
				gone = true
				if k.sat >= 55 and U.chance(0.35 + k.sat / 200) then
					M.new_deal(cl, k.oid, "renewal", k.contact and W.contact(k.contact), 3)
					rep.renewals = (rep.renewals or 0) + 1
				else
					rep.ended = (rep.ended or 0) + 1
				end
			else
				happy_client(k, cl, rep)
			end
		else
			local pr = M.product_for(k.oid)
			if (k.sat < 30 and U.chance(0.25)) or (k.left <= 0 and not U.chance(0.45 + k.sat / 150)) or (pr and pr.retired and k.left <= 0) then
				gone = true
				rep.churned = (rep.churned or 0) + 1
				W.news(cl.name .. " cancels its " .. D.offering(k.oid).name .. " subscription.", "bad")
			elseif k.left <= 0 then
				k.left = 12; k.renewals = k.renewals + 1
				rep.renewed = (rep.renewed or 0) + 1
				if k.billing == "annual" then M.invoice(k, k.sub, S.month, k.net, "Annual renewal") end
			else
				happy_client(k, cl, rep)
			end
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
		local target = 62 + paygap * 60 + (co.morale - 60) * 0.3 + (co.missed_pay > 0 and -30 or 0)
		s.morale = U.clamp(s.morale + (target - s.morale) * 0.3, 0, 100)
		local p = r.attr * (s.morale < 40 and 2.2 or s.morale < 55 and 1.4 or 0.8) * (s.talent > 75 and 1.4 or 1)
		if co.missed_pay >= 2 then p = p + 0.25 end
		if U.chance(p) then
			table.remove(co.staff, i)
			for _, d in ipairs(co.deals) do if d.owner == s.id then d.owner = "you" end end
			rep.quit = rep.quit or {}
			table.insert(rep.quit, s.name .. " (" .. D.ROLES[s.role].name .. ")")
		end
	end
	co.morale = U.clamp(co.morale + (60 - co.morale) * 0.15, 0, 100)
end

-- valuation: run-rate revenue x the market multiple, adjusted for kind and growth; a floor from the last round
function M.valuation()
	local co = S.co
	local h = co.history
	local rr = (co.mis_last and co.mis_last.rev or 0) * 4
	co.runrate = rr
	local prd = (co.mis_last and co.mis_last.rev_prd or 0) * 4
	local svc = rr - prd
	local yoy = 0
	if #h >= 5 and h[#h - 4].rev > 0 then yoy = (h[#h].rev / h[#h - 4].rev) - 1 end
	local g = 1 + U.clamp(yoy, -0.5, 2) * 0.6
	local m = S.econ.multiple
	local v = (prd * m + svc * m * 0.32) * g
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
function M.stake_value() return S.co and not S.co.folded and S.co.valuation * S.co.founder_pct or 0 end

return M
