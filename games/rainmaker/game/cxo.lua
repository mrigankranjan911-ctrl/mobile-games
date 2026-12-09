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
local function B() return require(BIZ_MOD) end

------------------------------------------------------------------ hiring
-- what a leader costs a year (lakh): more for a bigger company and a better person
function M.market(role, talent)
	local co = S().co
	local size = U.clamp(0.55 + (co and co.runrate or 0) / 40000, 0.55, 2.2)
	if role == "cos" then return (22 + talent * 0.6) * (0.8 + size * 0.2) end
	return (90 + talent * 2.6) * size
end
function M.seat_open(role)
	local co = S().co
	if B().exec_of(role) then return false, "You already have a " .. D.ROLES[role].short .. "." end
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
	return out
end
function M.hired(s)
	sim().milestone("first_exec")
	local all = true
	for _, r in ipairs(D.EXEC_ORDER) do if not B().exec_of(r) then all = false end end
	if all then sim().milestone("full_bench") end
end

------------------------------------------------------------------ the quarter: before the team works
-- CTO: engineers go where the work is. CRO: every deal to the right person, and big accounts himself.
function M.before_work(rep)
	local co = S().co
	local b = B()
	local cto = b.exec_of("cto")
	if cto then
		-- delivery first (best practice match), then products in proportion to what they need
		local engs = b.staff_of("eng")
		local need = b.delivery_need()
		local prods = {}
		for _, pr in ipairs(co.products) do if not pr.retired then table.insert(prods, pr) end end
		table.sort(engs, function(x, y) return x.talent > y.talent end)
		local cap = co.founder_fte or 0
		local left = {}
		for _, s in ipairs(engs) do
			if cap < need then s.assign = "delivery"; cap = cap + (0.6 + s.talent / 125) * (s.ramp or 1)
			else table.insert(left, s) end
		end
		if #prods > 0 then
			-- products still being built, and products with customers, get the most hands
			local w, tot = {}, 0
			for i, pr in ipairs(prods) do w[i] = (pr.live and (1 + b.customers(pr) * 0.4) or 2.5) + (pr.live and b.edge(pr) < 0 and 1.5 or 0); tot = tot + w[i] end
			local i, acc = 1, 0
			for k, s in ipairs(left) do
				while i < #prods and (k - 1) / #left >= (acc + w[i]) / tot do acc = acc + w[i]; i = i + 1 end
				s.assign = prods[i].id
			end
		else
			for _, s in ipairs(left) do s.assign = "delivery" end
		end
	end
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
					if (cl.size == "large" or cl.size == "ent") and cl.status ~= "client" and b.presence(cl.city) then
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
local function hire_cost(role, n, city)
	local b = B()
	local per = b.salary_for(role, 60) * (D.city(city or "delhi").country ~= "IN" and D.city(city).wage * 1.5 or 1)
	return per * n
end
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
		for _, pr in ipairs(co.products) do if not pr.retired then core[pr.id] = pr.live and 2 or 3 end end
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
			rec("cto", "Delivery is short by about " .. U.round(short, 1) .. " engineers, even after moving people off the products. Hire " .. n .. ".", { kind = "hire", role = "eng", n = n, cost = hire_cost("eng", n), short = "Hire " .. n .. " engineers for delivery" })
		elseif b.delivery_need() > 0 and short <= -3 and #co.products == 0 then
			local spare = {}
			local engs = b.staff_of("eng")
			table.sort(engs, function(x, y) return x.talent < y.talent end)
			for i = 1, math.min(#engs, math.floor(-short / 1.2)) do table.insert(spare, engs[i].id) end
			if #spare > 0 then rec("cto", #spare .. " engineers have no client work. Let the weakest go, or start building a product.", { kind = "fire", ids = spare, short = "Let " .. #spare .. " idle engineers go" }) end
		end
		for _, pr in ipairs(co.products) do
			if pr.live and not pr.retired and b.edge(pr) < -5 then
				rec("cto", pr.name .. " is falling behind the market (" .. math.floor(b.edge(pr)) .. "). Two more engineers on it.", { kind = "hire", role = "eng", n = 2, cost = hire_cost("eng", 2), short = "2 engineers for " .. pr.name })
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
			rec("cro", "The " .. D.city(best_c).name .. " pipeline is too big for the team there. Hire " .. n .. " salesperson" .. (n > 1 and "s" or "") .. " in " .. D.city(best_c).name .. ".", { kind = "hire", role = "sales", n = n, city = best_c, cost = hire_cost("sales", n, best_c), short = "Hire " .. n .. " in sales, " .. D.city(best_c).name })
		end
		-- someone who isn't selling
		for _, s in ipairs(b.staff_of("sales")) do
			if S().q - (s.joined or S().q) >= 4 and not s.family then
				local won = 0
				for _, w in ipairs(co.wins or {}) do if w.q >= S().q - 3 and (w.by == s.id or w.closer == s.id) then won = won + w.acv end end
				if won < s.salary * 1.5 then
					rec("cro", s.name .. " won " .. U.money(won) .. " in a year against a cost of " .. U.money(s.salary * 1.12) .. ". Let them go.", { kind = "fire", ids = { s.id }, short = "Let " .. s.name .. " go" })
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
			rec("cco", U.money(loose) .. " a year of accounts have no CSM. Hire " .. n .. ".", { kind = "hire", role = "csm", n = n, cost = hire_cost("csm", n), short = "Hire " .. n .. " CSM" .. (n > 1 and "s" or "") })
		end
		local _, books = b.csm_books()
		for _, bk in pairs(books) do
			if bk.total < D.CSM_BOOK * 0.2 and S().q - (bk.csm.joined or 0) >= 3 and #co.contracts >= 3 then
				rec("cco", bk.csm.name .. " looks after only " .. U.money(bk.total) .. " a year. One CSM too many.", { kind = "fire", ids = { bk.csm.id }, short = "Let " .. bk.csm.name .. " go" })
				break
			end
		end
	end
	-- leaders act on their own calls if you let them (the default); you see what they did in the report
	if co.lead_auto ~= false then
		local done = {}
		for i = #co.recs, 1, -1 do
			local r = co.recs[i]
			local ok = r.kind == "hire" or r.kind == "fire" or r.kind == "raise"
			-- they won't hire into a cash crunch
			if r.kind == "hire" and co.cash < b.payroll_year() / 2 + (r.cost or 0) then ok = false end
			if ok then
				local m = M.approve(r)
				table.insert(done, D.ROLES[r.by].short .. ": " .. (r.short or r.text) .. ". " .. m)
			end
		end
		if #done > 0 then rep.leaders_did = done end
	end
	-- the Chief of Staff's brief for next quarter
	co.brief = M.make_brief()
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
		local cands = b.candidates(r.role, "office", r.n * 3, r.city or "delhi")
		table.sort(cands, function(x, y) return x.talent / x.salary > y.talent / y.salary end)
		local n = 0
		for i = 1, r.n do
			if #co.staff + 1 >= b.seats() then break end
			if cands[i] then b.hire(cands[i]); n = n + 1 end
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
