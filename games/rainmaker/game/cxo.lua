-- The leadership team (0.5.0): a CRO, CTO, Chief Customer Officer and CHRO who run their parts of the
-- company, and a Chief of Staff who briefs you. They act on routine work themselves and bring the big
-- calls (hiring, cutting, raises) to you as recommendations you approve in one tap. They are people:
-- good at some things, wrong now and then, expensive, and rivals try to poach them.
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local M = {}
local SIM_MOD = "game.sim"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local BIZ_MOD, FUND_MOD = "game.biz", "game.fund"     -- lazy: biz requires this module
local IND_MOD = "game.industry"
local function B() return require(BIZ_MOD) end

------------------------------------------------------------------ hiring
-- what a leader costs a year (lakh): more for a bigger company and a better person
function M.market(role, talent)
	local co = S().co
	local size = U.clamp(0.55 + (co and co.runrate or 0) / 40000, 0.55, 2.2)
	if role == "cos" then return (22 + talent * 0.6) * (0.8 + size * 0.2) end
	if role == "ceo" then return (220 + talent * 5.5) * size end
	return (90 + talent * 2.6) * size
end
function M.seat_open(role)
	local co = S().co
	if B().exec_of(role) then return false, "You already have a " .. D.ROLES[role].short .. "." end
	-- a CEO (0.6.0): from 40 people, or once the company is worth Rs 250 Cr
	if role == "ceo" and (#co.staff >= D.EXEC_STAFF.ceo or (co.valuation or 0) >= 25000) then return true end
	if #co.staff < D.EXEC_STAFF[role] then return false, "Makes sense from " .. D.EXEC_STAFF[role] .. " people (you have " .. #co.staff .. ")." end
	return true
end
-- a search firm's fee: a fifth of the first year's pay, paid when you start the search
function M.search_fee(role) return U.round(M.market(role, 75) * 0.2, 1) end
local CATS = { cos = { "v4_cos", "firm_junior", "creative" }, other = { "v4_exec_in", "v4_exec_gl", "firm_senior", "eng_senior", "sales_in" } }
function M.candidates(role, n)
	local out = {}
	for _ = 1, n or 3 do
		local talent = math.floor(U.clamp(U.gauss(role == "cos" and 66 or 72, 12), 48, 97))
		local sex = U.chance(role == "chro" and 0.5 or role == "cos" and 0.5 or 0.28) and "f" or "m"
		local pt, name, age = W.face(role == "cos" and CATS.cos or CATS.other, sex, "delhi")
		local tr = U.pick(D.EXEC_TRAITS).id
		local sal = U.round(M.market(role, talent) * U.rnd(0.9, 1.15) * (tr == "mercenary" and 1.15 or 1), 1)
		local c = { name = name, sex = sex, role = role, talent = talent, salary = sal, source = "search", city = "delhi", pt = pt,
			exec = true, trait = tr, level = 4 }
		c.age = age or (role == "cos" and (U.chance(0.5) and U.irnd(26, 29) or U.irnd(33, 37)) or U.irnd(40, 56))
		table.insert(out, c)
	end
	-- your own children at the company can be considered for CEO
	if role == "ceo" then for _, c in ipairs(require("game.late").family_candidates()) do table.insert(out, c) end end
	return out
end
function M.hired(s)
	sim().milestone("first_exec")
	local all = true
	for _, r in ipairs({ "cos", "cro", "cto", "cco", "chro" }) do if not B().exec_of(r) then all = false end end
	if all then sim().milestone("full_bench") end
	if s.role == "ceo" then
		sim().milestone("chairman")
		if s.family then
			sim().milestone("kid_ceo")
			-- they move up: their old job goes
			if s.was then U.remove_id(S().co.staff, s.was) end
		end
		W.news(S().co.name .. " names " .. s.name .. " CEO; " .. S().player.name .. " becomes Chairman.", "good")
	end
end

------------------------------------------------------------------ the quarter: before the team works
-- 0.5.5: product teams. What a product needs: one being built gets enough people to launch in about
-- two quarters; a live one keeps a core, more with customers or when it's behind the market.
function M.product_core(pr) return pr.live and (B().customers(pr) > 0 and 2 or 1) or 2 end
function M.product_target(pr)
	local b = B()
	if not pr.live then return U.clamp(math.ceil((100 - pr.dev) / 30), 2, 5) end
	return math.min(8, 2 + math.floor(b.customers(pr) / 3) + (b.edge(pr) < 0 and 2 or 0))
end
-- The CTO staffs engineers every quarter: each product's core team first (so nothing stalls), then
-- client delivery to what's signed (people who know the practice first), then products up to what
-- they need, and anyone left where they help most. Engineers you placed yourself stay put.
function M.staff_engineers(rep)
	local co = S().co
	local b = B()
	local prods = {}
	for _, pr in ipairs(co.products) do if not pr.retired then table.insert(prods, pr) end end
	local free, team = {}, {}
	for _, pr in ipairs(prods) do team[pr.id] = 0 end
	local cap = co.founder_fte or 0
	local function fte(s) return (0.6 + s.talent / 125) * (s.ramp or 1) end
	for _, s in ipairs(b.staff_of("eng")) do
		if s.pin and (s.assign == "delivery" or team[s.assign]) then
			if s.assign == "delivery" then cap = cap + fte(s) else team[s.assign] = team[s.assign] + 1 end
		else s.pin = nil; table.insert(free, s) end
	end
	table.sort(free, function(x, y) return x.talent > y.talent end)
	-- what delivery needs, by practice
	local need = b.delivery_need()
	local pneed = {}
	for _, k in ipairs(co.contracts) do
		if k.kind ~= "product" and k.left > 0 then local c = D.offering(k.oid).cat; pneed[c] = (pneed[c] or 0) + b.crew(k) end
	end
	local function take(pred)
		for i, s in ipairs(free) do if pred(s) then return table.remove(free, i) end end
	end
	local function to_product(pr)
		-- someone from the product's practice, else someone delivery doesn't need, else anyone
		local s = take(function(x) return x.spec == pr.cat and (pneed[x.spec] or 0) <= 0 end)
			or take(function(x) return (pneed[x.spec] or 0) <= 0 end) or take(function(x) return x.spec == pr.cat end) or take(function() return true end)
		if s then s.assign = pr.id; team[pr.id] = team[pr.id] + 1 end
		return s
	end
	-- 1. every product keeps its core
	for _, pr in ipairs(prods) do
		while team[pr.id] < M.product_core(pr) and to_product(pr) do end
	end
	-- 2. delivery, to what's signed
	while cap < need and #free > 0 do
		local s = take(function(x) return (pneed[x.spec] or 0) > 0 end) or take(function() return true end)
		s.assign = "delivery"; cap = cap + fte(s)
		if pneed[s.spec] then pneed[s.spec] = pneed[s.spec] - 1 end
	end
	-- 3. products up to what they need (ones being built first)
	table.sort(prods, function(x, y) if (x.live and 1 or 0) ~= (y.live and 1 or 0) then return not x.live end return x.dev > y.dev end)
	local more = true
	while more and #free > 0 do
		more = false
		for _, pr in ipairs(prods) do
			if team[pr.id] < M.product_target(pr) and #free > 0 then to_product(pr); more = true end
		end
	end
	-- 4. anyone left: products behind the market or with customers, else a delivery bench
	for _, s in ipairs(free) do
		local best, bw = nil, 0
		for _, pr in ipairs(prods) do
			local w = (pr.live and (b.customers(pr) * 0.4 + (b.edge(pr) < 0 and 1.5 or 0)) or 2.5) / (1 + team[pr.id])
			if w > bw then best, bw = pr, w end
		end
		if best and bw > 0.15 then s.assign = best.id; team[best.id] = team[best.id] + 1 else s.assign = "delivery"; cap = cap + fte(s) end
	end
	-- for the report
	local line = {}
	for _, pr in ipairs(prods) do
		table.insert(line, pr.name .. " " .. team[pr.id] .. (pr.live and "" or (" (building, " .. math.floor(pr.dev) .. "%)")))
	end
	local nd = 0
	for _, s in ipairs(b.staff_of("eng")) do if s.assign == "delivery" then nd = nd + 1 end end
	rep.cto_did = "Your CTO put " .. nd .. " engineer" .. (nd == 1 and "" or "s") .. " on client work (signed work needs about " .. math.floor(need + 0.5) .. ")" ..
		(#line > 0 and ("; products: " .. table.concat(line, ", ")) or "") .. "."
end

-- CTO: engineers go where the work is. CRO: every deal to the right person, and big accounts himself.
function M.before_work(rep)
	local co = S().co
	local b = B()
	local cto = b.exec_of("cto")
	if cto then M.staff_engineers(rep) end
	local cro = b.exec_of("cro")
	if cro then
		local e = b.exec_bonus("cro")
		local sales = {}
		for _, s in ipairs(b.staff_of("sales")) do if not s.notice then table.insert(sales, s) end end
		-- every deal below your threshold goes to the best-placed salesperson: same city, lightest load
		local load, cap = {}, {}
		for _, s in ipairs(sales) do load[s.id] = 0; cap[s.id] = b.rep_slots(s) end
		for _, d in ipairs(co.deals) do if load[d.owner] then load[d.owner] = load[d.owner] + 1 end end
		-- first, take deals off anyone carrying more than they can work (newest, least advanced first)
		local moved = 0
		for _, s in ipairs(sales) do
			if load[s.id] > cap[s.id] then
				local theirs = {}
				for _, d in ipairs(co.deals) do if d.owner == s.id and not d.ready then table.insert(theirs, d) end end
				table.sort(theirs, function(x, y) if x.stage ~= y.stage then return x.stage < y.stage end return x.tcv < y.tcv end)
				for _, d in ipairs(theirs) do
					if load[s.id] <= cap[s.id] then break end
					local to, room = nil, 0
					for _, o in ipairs(sales) do
						local r = cap[o.id] - load[o.id] + ((o.city or "delhi") == (d.city or "delhi") and 1 or 0)
						if o ~= s and r > room then to, room = o, r end
					end
					if not to then break end
					d.owner = to.id; load[s.id] = load[s.id] - 1; load[to.id] = load[to.id] + 1; moved = moved + 1
				end
			end
		end
		if moved > 0 then rep.cro_moved = moved end
		for _, d in ipairs(co.deals) do
			local floor = co.founder_floor or 0
			local mine = d.owner == "you" and (d.worked == S().q or (floor > 0 and d.tcv >= floor and d.worked >= S().q - 1))
			local own = d.owner ~= "you" and U.find(co.staff, d.owner)
			local keep = own and (own.role == "csm" or own.exec)
			if not mine and not keep and not d.ready and (d.owner == "you" or not load[d.owner]) and d.owner ~= cro.id then
				local best, bv = nil, -1e9
				for _, s in ipairs(sales) do
					local v = s.talent / 10 + (cap[s.id] - load[s.id]) * 6 + ((s.city or "delhi") == (d.city or "delhi") and 6 or 0)
					if v > bv then best, bv = s, v end
				end
				if best then d.owner = best.id; load[best.id] = load[best.id] + 1
				elseif d.owner == "you" and d.worked < S().q then d.owner = cro.id end
			end
		end
		-- the CRO's own book: the biggest accounts, opened through his network
		local offers = b.live_offerings()
		local tr = D.trait(cro.trait)
		if #offers > 0 then
			for _ = 1, U.poisson((0.6 + 1.4 * e) * (tr.deals or 1)) do
				local pool = {}
				for _, cl in ipairs(S().clients) do
					if (cl.size == "large" or cl.size == "ent") and cl.status ~= "client" and b.presence(cl.city) and require(IND_MOD).buyer(cl) then
						local busy = false
						for _, d in ipairs(co.deals) do if d.client == cl.id then busy = true end end
						if not busy then table.insert(pool, cl) end
					end
				end
				if #pool > 0 then
					local d = b.new_deal(U.pick(pool), U.pick(offers).id, "outbound", nil, 2)
					d.owner = cro.id; d.by = cro.id
					rep.cro_deals = (rep.cro_deals or 0) + 1
				end
			end
		end
		for _, d in ipairs(co.deals) do
			if d.owner == cro.id and not d.ready then b.advance(d, (60 + cro.talent) * (cro.ramp or 1) * (cro.notice and 0.7 or 1), false) end
		end
	end
	require("game.late").before_work(rep)
end

------------------------------------------------------------------ recommendations
local function rec(by, text, act)
	local co = S().co
	co.recs = co.recs or {}
	act.id = W.nid("rec"); act.by = by; act.text = text; act.q = S().q
	table.insert(co.recs, act)
end
-- now and then a leader gets it wrong: the worse they are, the more often
local function wrong(s)
	return U.chance((1 - s.talent / 115) * 0.5 * (D.trait(s.trait).err or 1))
end
-- A shortlist of named people for a hire (0.5.4). With a CHRO, HR negotiates each offer down toward
-- the market without souring the person: a better CHRO finds more room (3-10% off the ask). Without
-- one, offers go out at what candidates ask.
function M.shortlist(role, n, city, spec)
	local b = B()
	local cands = b.candidates(role, "office", n * 4 + 4, city or "delhi")
	-- engineers: people from the practice the work is in come first
	if spec then for i = 1, math.min(#cands, math.ceil(n * 0.8) + 1) do cands[i].spec = spec end end
	table.sort(cands, function(x, y)
		if spec and (x.spec == spec) ~= (y.spec == spec) then return x.spec == spec end
		return x.talent ^ 1.4 / x.salary > y.talent ^ 1.4 / y.salary end)    -- value, leaning to quality
	local e = b.exec_bonus("chro")
	local out = {}
	for i = 1, math.min(n, #cands) do
		local c = cands[i]
		c.ask = c.salary
		if e > 0 then
			local market = b.salary_for(role, c.talent) * (D.city(c.city or "delhi").country ~= "IN" and D.city(c.city).wage * 1.5 or 1)
			c.salary = U.round(math.max(market * 0.92, c.ask * (1 - (0.03 + 0.07 * math.min(1, e)))), 1)
			if c.salary > c.ask then c.salary = c.ask end
		end
		c.morale = 75
		table.insert(out, c)
	end
	return out
end
local function total(list) local t = 0 for _, c in ipairs(list) do t = t + c.salary end return t end
function M.after(rep)
	local co = S().co
	local b = B()
	co.recs = {}
	-- the CHRO talks to anyone who has resigned, before you even hear about it
	local chro = b.exec_of("chro")
	if chro then
		local e = b.exec_bonus("chro")
		for _, s in ipairs(co.staff) do
			if s.notice and not s.talked and s ~= chro then
				s.talked = true
				local p = (s.why == "unhappy" and 0.45 or s.why == "offer" and 0.25 or 0.15) + 0.2 * e
				if U.chance(p) then
					s.notice, s.why = nil, nil
					s.morale = math.min(100, s.morale + 20)
					rep.chro_saved = rep.chro_saved or {}
					table.insert(rep.chro_saved, s.name)
				end
			end
		end
		local tr = D.trait(chro.trait)
		if tr.morale then co.morale = math.max(0, co.morale + tr.morale) end
		-- underpaid people who matter
		local list, cost = {}, 0
		for _, s in ipairs(co.staff) do
			if not s.exec and s.talent >= 68 and not s.notice then
				local m = b.salary_for(s.role, s.talent)
				if s.salary < m * 0.95 then table.insert(list, s.id); cost = cost + (m * 1.03 - s.salary) end
			end
		end
		if #list > 0 then
			rec("chro", #list .. " strong performer" .. (#list > 1 and "s are" or " is") .. " paid below the market. Bring them up to it: " .. U.money(cost) .. " a year.", { kind = "raise", ids = list, cost = cost, short = "Raise pay for " .. #list .. " key " .. (#list > 1 and "people" or "person") })
		end
		local rev = (co.runrate or 0)
		if rev > 0 and b.payroll_year() > rev * 0.85 then
			rec("chro", "Payroll is " .. math.floor(b.payroll_year() / rev * 100) .. "% of revenue. Hold hiring until revenue catches up.", { kind = "note", short = "Payroll is " .. math.floor(b.payroll_year() / rev * 100) .. "% of revenue" })
		end
	end
	-- CTO: people for delivery and products
	local cto = b.exec_of("cto")
	if cto then
		-- engineers he can move: everyone beyond a core team on each product (two on a live one, three building)
		local movable = 0
		local core = {}
		for _, pr in ipairs(co.products) do if not pr.retired then core[pr.id] = M.product_target(pr) end end
		for _, st in ipairs(b.staff_of("eng")) do
			if st.assign ~= "delivery" then
				if core[st.assign] and core[st.assign] > 0 then core[st.assign] = core[st.assign] - 1
				else movable = movable + (0.6 + st.talent / 125) * (st.ramp or 1) end
			end
		end
		local short = b.delivery_need() - b.delivery_capacity() - movable
		local ok = not wrong(cto)
		if not ok then short = short + U.irnd(-3, 3) end
		if short >= 1.5 then
			local n = math.ceil(short / 0.95)
			-- which practice the signed work is in, against the engineers who know it
			local need, have = {}, {}
			for _, k in ipairs(co.contracts) do
				if k.kind ~= "product" and k.left > 0 then
					local c = D.offering(k.oid).cat
					need[c] = (need[c] or 0) + b.crew(k)
				end
			end
			for _, st in ipairs(b.staff_of("eng")) do if st.assign == "delivery" and st.spec then have[st.spec] = (have[st.spec] or 0) + 1 end end
			local gap_c, gap = nil, 0
			for c, x in pairs(need) do if x - (have[c] or 0) > gap then gap_c, gap = c, x - (have[c] or 0) end end
			local sl = M.shortlist("eng", n, nil, gap_c)
			rec("cto", "Signed work needs about " .. math.floor(b.delivery_need() + 0.5) .. " engineers on delivery; we have the equivalent of " .. math.floor(b.delivery_capacity() + 0.5) ..
				(movable >= 0.5 and (", and only " .. U.round(movable, 1) .. " could come off the products without hurting them") or ", and nobody can come off the products without hurting them") .. ". Short by " .. U.round(short, 1) ..
				". Late delivery costs satisfaction and renewals." .. (gap_c and (" Most of the gap is in " .. require("game.econ").cat(gap_c).name .. ", so the shortlist leads with people from that practice.") or ""), { kind = "hire", role = "eng", n = #sl, cands = sl, cost = total(sl), short = "Hire " .. #sl .. " engineers for delivery" })
		elseif b.delivery_need() > 0 and short <= -3 and #co.products == 0 then
			local spare = {}
			local engs = b.staff_of("eng")
			table.sort(engs, function(x, y) return x.talent < y.talent end)
			for i = 1, math.min(#engs, math.floor(-short / 1.2)) do table.insert(spare, engs[i].id) end
			if #spare > 0 then rec("cto", "About " .. U.round(-short, 1) .. " engineers' worth of capacity has no client work and there's no product to put them on. These are the weakest. Or keep them and start building a product.", { kind = "fire", ids = spare, short = "Let " .. #spare .. " idle engineers go" }) end
		end
		-- a product being built with too few people: say what it would take to get it out
		local spare_eng = math.max(0, b.delivery_capacity() - b.delivery_need())
		for _, pr in ipairs(co.products) do
			if not pr.live and not pr.retired then
				local on, pts = 0, b.product_capacity(pr)
				for _, st in ipairs(b.staff_of("eng")) do if st.assign == pr.id then on = on + 1 end end
				local per = on > 0 and pts / on or 20
				local goal = (100 - pr.dev) / 2          -- out within about two quarters
				if pts < goal and spare_eng < 1 then
					local n = U.clamp(math.ceil((goal - pts) / per), 1, 6)
					local q_now = pts > 0 and math.ceil((100 - pr.dev) / pts) or nil
					local q_new = math.ceil((100 - pr.dev) / math.max(1, pts + per * n))
					local sl = M.shortlist("eng", n, nil, pr.cat)
					rec("cto", pr.name .. (pr.dev < 1 and " hasn't started, with " or (" is " .. math.floor(pr.dev) .. "% built with ")) .. on .. " engineer" .. (on == 1 and "" or "s") .. (pr.dev < 1 and "" or " on it") ..
						(q_now and (", so it launches in about " .. q_now .. " quarter" .. (q_now == 1 and "" or "s")) or ", so it isn't moving") ..
						". Client work needs everyone else. With " .. n .. " more it launches in about " .. q_new .. " quarter" .. (q_new == 1 and "" or "s") ..
						"; you can't sell it until then. The shortlist is people from " .. require("game.econ").cat(pr.cat).name .. ".",
						{ kind = "hire", role = "eng", n = #sl, cands = sl, cost = total(sl), short = n .. " engineers to finish " .. pr.name, product = pr.id })
					break
				end
			end
		end
		for _, pr in ipairs(co.products) do
			if pr.live and not pr.retired and b.edge(pr) < -5 then
				local sl = M.shortlist("eng", 2)
				rec("cto", pr.name .. " is " .. math.floor(-b.edge(pr)) .. " points behind the market and losing ground; behind the market, customers churn and new ones are hard to win. Two more engineers on it.", { kind = "hire", role = "eng", n = #sl, cands = sl, cost = total(sl), short = "2 engineers for " .. pr.name, product = pr.id })
				break
			end
		end
	end
	-- CRO: sales headcount, where the pipeline needs it
	local cro = b.exec_of("cro")
	if cro then
		local by_city = {}
		for _, d in ipairs(co.deals) do by_city[d.city or "delhi"] = (by_city[d.city or "delhi"] or 0) + 1 end
		local reps = {}
		for _, s in ipairs(b.staff_of("sales")) do reps[s.city or "delhi"] = (reps[s.city or "delhi"] or 0) + 1 end
		local best_c, best_r = nil, 0
		for city, n in pairs(by_city) do
			if co.branches[city] then
				local ratio = n / ((reps[city] or 0) + 0.5)
				if ratio > best_r then best_c, best_r = city, ratio end
			end
		end
		if wrong(cro) and best_c then best_r = best_r + 3 end
		if best_c and best_r >= 5 then
			local n = math.max(1, math.floor(best_r / 5))
			local sl = M.shortlist("sales", n, best_c)
			rec("cro", D.city(best_c).name .. " has " .. by_city[best_c] .. " open deals for " .. (reps[best_c] or 0) .. " salespeople, more than they can work; the extra deals cool and are lost.", { kind = "hire", role = "sales", n = #sl, city = best_c, cands = sl, cost = total(sl), short = "Hire " .. #sl .. " in sales, " .. D.city(best_c).name })
		end
		-- someone who isn't selling
		for _, s in ipairs(b.staff_of("sales")) do
			if S().q - (s.joined or S().q) >= 4 and not s.family then
				local won = 0
				for _, w in ipairs(co.wins or {}) do if w.q >= S().q - 3 and (w.by == s.id or w.closer == s.id) then won = won + w.acv end end
				if won < s.salary * 1.5 then
					rec("cro", s.name .. " won " .. U.money(won) .. " in a year against a cost of " .. U.money(s.salary * 1.12) .. " (salary plus overheads). Let them go.", { kind = "fire", ids = { s.id }, short = "Let " .. s.name .. " go" })
					break
				end
			end
		end
	end
	-- CCO: CSM coverage
	local cco = b.exec_of("cco")
	if cco then
		local cover = b.csm_books()
		local loose = 0
		for _, k in ipairs(co.contracts) do if not cover[k.client] and not k.si then loose = loose + b.acv(k) end end
		if wrong(cco) then loose = loose * U.rnd(0.5, 1.6) end
		if loose >= D.CSM_BOOK * 0.6 then
			local n = math.max(1, math.floor(loose / D.CSM_BOOK + 0.4))
			local sl = M.shortlist("csm", n)
			rec("cco", U.money(loose) .. " a year of contracts have no CSM. Without one, about half of an account's renewals walk away; with one, about four in five stay. A CSM looks after about " .. U.money(D.CSM_BOOK) .. " a year.", { kind = "hire", role = "csm", n = #sl, cands = sl, cost = total(sl), short = "Hire " .. #sl .. " CSM" .. (#sl > 1 and "s" or "") })
		end
		local _, books = b.csm_books()
		for _, bk in pairs(books) do
			if bk.total < D.CSM_BOOK * 0.2 and S().q - (bk.csm.joined or 0) >= 3 and #co.contracts >= 3 then
				rec("cco", bk.csm.name .. " looks after only " .. U.money(bk.total) .. " a year. One CSM too many.", { kind = "fire", ids = { bk.csm.id }, short = "Let " .. bk.csm.name .. " go" })
				break
			end
		end
	end
	-- people decisions (hire, cut, pay) always come to you, the CEO, as a yes or no (owner's call, 0.5.4)
	-- 0.6.0: with a CEO in the seat, he takes the routine papers himself and only the big ones reach you
	require("game.late").ceo_decide(rep)
	-- the Chief of Staff's brief for next quarter
	co.brief = M.make_brief()
end
-- everything you need for a yes or no
function M.paper(r)
	local b = B()
	local co = S().co
	local lines = { r.text }
	if r.escalated then table.insert(lines, 1, "Your CEO sends this one up to you as Chairman.") end
	if r.kind == "hire" and r.cands then
		table.insert(lines, "")
		table.insert(lines, "THE SHORTLIST")
		local ask, offer = 0, 0
		for _, c in ipairs(r.cands) do
			ask = ask + (c.ask or c.salary); offer = offer + c.salary
			table.insert(lines, c.name .. ": " .. D.ROLES[c.role].name .. (c.spec and (", " .. require("game.econ").cat(c.spec).name) or "") ..
				", talent " .. c.talent .. ". Asked " .. U.money(c.ask or c.salary) .. ((c.ask and U.money(c.ask) ~= U.money(c.salary)) and (", HR's offer " .. U.money(c.salary)) or "") .. " a year.")
		end
		table.insert(lines, "")
		if b.exec_of("chro") and ask > offer then
			table.insert(lines, "HR negotiated " .. U.money(ask - offer) .. " a year off the asks, within what each will accept happily: they join at normal morale.")
		elseif not b.exec_of("chro") then
			table.insert(lines, "No CHRO, so offers go out at what they ask.")
		end
		table.insert(lines, "Cost " .. U.money(offer) .. " a year (" .. U.money(offer / 12) .. " a month), " .. math.floor(offer / math.max(1, b.payroll_year()) * 100 + 0.5) .. "% more on payroll. Cash in the bank " .. U.money(co.cash) .. ".")
		if #co.staff + #r.cands >= b.seats() then table.insert(lines, "The office can't seat them all: move to a bigger office first.") end
	elseif r.kind == "fire" and r.ids then
		table.insert(lines, "")
		table.insert(lines, "WHO WOULD GO")
		local sev = 0
		for _, id in ipairs(r.ids) do
			local s = U.find(co.staff, id)
			if s then
				sev = sev + s.salary / 6
				local won = 0
				for _, w in ipairs(co.wins or {}) do if w.q >= S().q - 3 and (w.by == s.id or w.closer == s.id) then won = won + w.acv end end
				table.insert(lines, s.name .. ": " .. D.ROLES[s.role].name .. ", talent " .. s.talent .. ", " .. U.money(s.salary) .. " a year, with you " ..
					math.max(0, S().q - (s.joined or S().q)) .. " quarters" .. (s.role == "sales" and (", won " .. U.money(won) .. " in the last year") or "") .. ".")
			end
		end
		table.insert(lines, "")
		table.insert(lines, "Severance " .. U.money(sev) .. " (two months' pay). Everyone else's morale dips a little.")
	elseif r.kind == "raise" and r.ids then
		table.insert(lines, "")
		for _, id in ipairs(r.ids) do
			local s = U.find(co.staff, id)
			if s then
				local m = b.salary_for(s.role, s.talent)
				table.insert(lines, s.name .. ": " .. D.ROLES[s.role].name .. ", talent " .. s.talent .. ", paid " .. U.money(s.salary) .. ", market " .. U.money(m) .. ".")
			end
		end
	end
	return table.concat(lines, "\n")
end
function M.recs()
	local co = S().co
	return co and co.recs or {}
end
function M.dismiss(r) U.remove_id(S().co.recs, r.id) end
-- yes: carry it out. Returns what happened.
function M.approve(r)
	local b = B()
	local co = S().co
	U.remove_id(co.recs, r.id)
	if r.kind == "hire" then
		local cands = r.cands or M.shortlist(r.role, r.n, r.city)
		local n = 0
		for _, c in ipairs(cands) do
			if #co.staff + 1 >= b.seats() then break end
			local h = b.hire(c); n = n + 1
			if r.product and b.product(r.product) then h.assign = r.product end
		end
		return n > 0 and ("Hired " .. n .. " " .. (n > 1 and D.ROLES[r.role].plural:lower() or D.ROLES[r.role].name:lower()) .. ".") or "The office is full: move first."
	elseif r.kind == "fire" then
		local n = 0
		for _, id in ipairs(r.ids) do if b.fire(id) then n = n + 1 end end
		return n .. " let go."
	elseif r.kind == "raise" then
		for _, id in ipairs(r.ids) do
			local s = U.find(co.staff, id)
			if s then s.salary = U.round(math.max(s.salary, b.salary_for(s.role, s.talent) * 1.03), 1); s.morale = math.min(100, s.morale + 12) end
		end
		return "Raises done. Morale up."
	end
	return "Noted."
end

------------------------------------------------------------------ the Chief of Staff's brief
-- items: { t = text, k = "lead" | "person" | "risk" | "leader" | "money" }
function M.make_brief()
	local st = S()
	local co = st.co
	local b = B()
	local cos = b.exec_of("cos")
	if not cos then return nil end
	local out = {}
	local n = 3 + math.floor(cos.talent / 22)
	-- where the money is: the city with the most open value
	local by_city = {}
	for _, d in ipairs(co.deals) do
		local c = d.city or "delhi"
		by_city[c] = by_city[c] or { v = 0, n = 0, rfp = 0 }
		by_city[c].v = by_city[c].v + d.tcv; by_city[c].n = by_city[c].n + 1
		if d.rfp then by_city[c].rfp = by_city[c].rfp + 1 end
	end
	local best, bv = nil, 0
	for c, x in pairs(by_city) do if c ~= "delhi" and x.v > bv then best, bv = c, x.v end end
	if best and bv >= 200 then
		local x = by_city[best]
		table.insert(out, { k = "lead", t = D.city(best).name .. " has " .. x.n .. " deal" .. (x.n > 1 and "s" or "") .. " worth " .. U.money(x.v) .. " open" ..
			(x.rfp > 0 and (", " .. x.rfp .. " of them multi-year RFPs") or "") .. ". Worth a trip: fly out and work them in person." })
	end
	-- who to see: the biggest deal that is cooling
	local cool
	for _, d in ipairs(co.deals) do
		if not d.ready and d.heat < 55 and d.tcv >= 100 and (not cool or d.tcv > cool.tcv) then cool = d end
	end
	if cool then
		local c = cool.contact and W.contact(cool.contact)
		table.insert(out, { k = "person", t = (c and (c.name .. " (" .. c.title .. ")") or W.client(cool.client).name) .. ": the " .. U.money(cool.tcv) ..
			" " .. W.client(cool.client).name .. " deal is cooling (heat " .. math.floor(cool.heat) .. "). Take them to dinner or golf." })
	end
	-- a contact whose company is shaping something big
	local shaping
	for _, d in ipairs(co.deals) do if d.rfp and d.stage <= 3 and (not shaping or d.tcv > shaping.tcv) then shaping = d end end
	if shaping and shaping ~= cool then
		local c = shaping.contact and W.contact(shaping.contact)
		table.insert(out, { k = "person", t = W.client(shaping.client).name .. " is shaping a " .. math.floor(shaping.months / 12) .. "-year RFP worth " .. U.money(shaping.tcv) ..
			". " .. (c and ("Get in front of " .. c.name .. " before it's written.") or "Get in front of them before it's written.") })
	end
	-- accounts at risk
	local risk
	for _, k in ipairs(co.contracts) do if k.sat < 45 and (not risk or b.acv(k) > b.acv(risk)) then risk = k end end
	if risk then
		table.insert(out, { k = "risk", t = W.client(risk.client).name .. " is unhappy (satisfaction " .. math.floor(risk.sat) .. ") on " .. U.money(b.acv(risk)) .. " a year. Visit them." })
	end
	-- people
	for _, s in ipairs(co.staff) do
		if s.notice and s.exec then
			table.insert(out, { k = "risk", t = "Your " .. D.ROLES[s.role].short .. ", " .. s.name .. ", has resigned" .. (s.poached_by and (": " .. s.poached_by .. " came calling") or "") .. ". Make a counter-offer?" })
		end
	end
	-- money
	local F = require(FUND_MOD)
	if F.traction() >= 1 and not co.raises then
		table.insert(out, { k = "money", t = "The numbers support a " .. D.ROUNDS[F.next_round()] .. " round. Investors will take your calls." })
	end
	local _, od = b.receivables()
	if od > (co.runrate or 0) * 0.1 and od > 50 then
		table.insert(out, { k = "money", t = U.money(od) .. " is overdue. A morning on the books would bring some of it in." })
	end
	-- the leaders, in a line each
	for _, r in ipairs({ "cro", "cto", "cco", "chro" }) do
		local s = b.exec_of(r)
		if s then
			local mine = 0
			for _, x in ipairs(M.recs()) do if x.by == r then mine = mine + 1 end end
			table.insert(out, { k = "leader", t = D.ROLES[r].short .. " " .. s.name:match("^(%S+)") .. ": " ..
				(mine > 0 and (mine .. " recommendation" .. (mine > 1 and "s" or "") .. " for you.") or "nothing needs you.") ..
				(s.notice and " Has resigned." or (s.morale < 45 and " Seems unhappy." or "")) })
		end
	end
	-- a weaker chief of staff misses things, and now and then points you the wrong way
	while #out > n do table.remove(out, #out - 1) end
	if U.chance((1 - cos.talent / 110) * 0.3) and #out > 1 then table.remove(out, 1) end
	return out
end

return M
