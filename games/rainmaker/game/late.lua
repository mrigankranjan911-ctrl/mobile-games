-- The late game (0.6.0, owner's design 10 Dec 2026): more than one company, a CEO so you can move up to
-- Chairman, buyout offers and bidding wars, a sale process, selling a stake, listing in India, the US
-- or the UK, a share price that answers to your guidance, and a board that matters once you own little.
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local M = {}
local SIM_MOD, BIZ_MOD, CXO_MOD = "game.sim", "game.biz", "game.cxo"
local IND_MOD = "game.industry"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local function B() return require(BIZ_MOD) end

M.TAX = 0.125            -- capital gains on shares held long
local CR = 100           -- one crore, in lakh

------------------------------------------------------------------ several companies
-- S.cos holds every company you own and run; S.co is the one on screen. A client's status
-- (prospect, client, former) belongs to a company, so it travels with the company when you switch.
function M.ensure()
	local st = S()
	if not st.cos then
		st.cos = {}
		if st.co and not st.co.folded then table.insert(st.cos, st.co) end
	end
	for _, co in ipairs(st.cos) do
		if not co.id then st.co_seq = (st.co_seq or 0) + 1; co.id = "co" .. st.co_seq end
		co.sector = co.sector or "it"
	end
	return st.cos
end
function M.list() return M.ensure() end
local function stash(co)
	co.cl = {}
	for _, c in ipairs(S().clients) do
		if c.status ~= "none" or c.since then co.cl[c.id] = { c.status, c.since } end
	end
end
local function unstash(co)
	for _, c in ipairs(S().clients) do
		local e = co and co.cl and co.cl[c.id]
		c.status = e and e[1] or "none"
		c.since = e and e[2] or nil
	end
	if co then co.cl = nil end
end
function M.switch(co)
	local st = S()
	if st.co == co then return end
	if st.co and not st.co.gone then stash(st.co) end
	st.co = co
	unstash(co)
end
-- run fn with each company you own on screen in turn, then put the one you had back
function M.each(fn)
	local st = S()
	local was = st.co
	for _, co in ipairs(M.list()) do
		M.switch(co)
		fn(co)
	end
	if was and not was.gone then M.switch(was) elseif #M.list() > 0 then M.switch(M.list()[1]) else st.co = nil end
end
-- a new company: the old one keeps its clients
function M.add(co)
	local st = S()
	M.ensure()
	if st.co and not st.co.gone then stash(st.co) end
	st.co_seq = (st.co_seq or 0) + 1
	co.id = "co" .. st.co_seq
	co.sector = co.sector or "it"
	table.insert(st.cos, co)
	st.co = co
	unstash(co)
end
-- a company leaves your hands (sold, folded): it stops being yours to run
function M.remove(co)
	local st = S()
	U.remove_value(M.list(), co)
	co.gone = true
	if st.co == co then
		st.co = nil
		if #st.cos > 0 then unstash(st.cos[1]); st.co = st.cos[1] else unstash(nil) end
	end
	if #st.cos == 0 and st.phase == "founder" then st.phase = "between" end
end
-- what all your stakes are worth
function M.stakes()
	local v = 0
	for _, co in ipairs(M.list()) do if not co.folded then v = v + (co.valuation or 0) * (co.founder_pct or 0) end end
	return v
end
-- can you start another company now? Only when the ones you have can run without you.
function M.can_found_another()
	local st = S()
	if st.handover and st.handover.noncompete and S().q < st.handover.until_q then
		return false, "Your sale's non-compete runs until " .. U.qname(st.handover.until_q) .. "."
	end
	for _, co in ipairs(M.list()) do
		if not M.ceo_of(co) then return false, co.name .. " needs a CEO first, so it runs without you." end
	end
	return true
end

------------------------------------------------------------------ the CEO
function M.ceo_of(co)
	co = co or S().co
	if not co then return nil end
	for _, s in ipairs(co.staff) do if s.role == "ceo" then return s end end
end
function M.chairman() return M.ceo_of() ~= nil end
-- with a CEO, the leaders' routine papers go to him; only big ones reach you
function M.escalate(r, co)
	local payroll = B().payroll_year()
	if r.kind == "fire" then
		for _, id in ipairs(r.ids or {}) do local s = U.find(co.staff, id); if s and (s.exec or s.family) then return true end end
		return #(r.ids or {}) >= 5
	end
	return (r.cost or 0) > payroll * 0.05
end
-- after the leaders write their papers: the CEO takes the routine ones himself
function M.ceo_decide(rep)
	local co = S().co
	local ceo = M.ceo_of(co)
	if not ceo then return end
	local X = require(CXO_MOD)
	local tr = D.trait(ceo.trait)
	local did = { yes = 0, no = 0 }
	for i = #(co.recs or {}), 1, -1 do
		local r = co.recs[i]
		if not M.escalate(r, co) then
			-- most papers are sound; a better CEO backs more of the good ones and fewer of the bad
			local p = 0.45 + ceo.talent / 250
			if ceo.trait == "cautious" and r.kind == "hire" then p = p - 0.2 end
			if ceo.trait == "rainmaker" and r.by == "cro" then p = p + 0.15 end
			if ceo.trait == "operator" and r.kind == "fire" then p = p + 0.1 end
			if r.wrong then p = p - (ceo.talent - 40) / 120 end
			if U.chance(U.clamp(p, 0.1, 0.95)) then X.approve(r); did.yes = did.yes + 1
			else X.dismiss(r); did.no = did.no + 1 end
		else r.escalated = true end
	end
	if did.yes + did.no > 0 then rep.ceo_did = did end
	-- a CEO's tone sets the company's
	co.morale = U.clamp(co.morale + (ceo.talent - 70) / 12 + (tr.morale or 0), 0, 100)
end
-- the CEO's own work, before the team's: he runs the biggest deals and asks you into a couple
function M.ceo_work(rep)
	local st = S()
	local co = st.co
	local ceo = M.ceo_of(co)
	if not ceo then return end
	local b = B()
	-- he opens a big account or two a quarter through his network
	local offers = b.live_offerings()
	local tr = D.trait(ceo.trait)
	if #offers > 0 then
		for _ = 1, U.poisson((0.8 + ceo.talent / 80) * (tr.deals or 1)) do
			local pool = {}
			for _, cl in ipairs(st.clients) do
				if (cl.size == "large" or cl.size == "ent") and cl.status ~= "client" and b.presence(cl.city) and require(IND_MOD).buyer(cl) then
					local busy = false
					for _, d in ipairs(co.deals) do if d.client == cl.id then busy = true break end end
					if not busy then table.insert(pool, cl) end
				end
			end
			if #pool > 0 then
				local d = b.new_deal(U.pick(pool), U.pick(offers).id, "outbound", nil, 2)
				d.owner = ceo.id; d.by = ceo.id
				rep.ceo_deals = (rep.ceo_deals or 0) + 1
			end
		end
	end
	for _, d in ipairs(co.deals) do
		if d.owner == ceo.id and not d.ready then b.advance(d, (70 + ceo.talent * 1.2) * (ceo.ramp or 1), false) end
	end
	-- the two biggest open deals: he asks you to come in (your time there counts for half as much again)
	local big = {}
	for _, d in ipairs(co.deals) do if not d.ready and d.stage >= 2 then table.insert(big, d) end end
	table.sort(big, function(x, y) return (x.tcv or 0) > (y.tcv or 0) end)
	co.asks = {}
	for i = 1, math.min(2, #big) do
		big[i].ceo_ask = st.q
		table.insert(co.asks, big[i].id)
	end
end
-- firing the CEO: a year's pay
function M.fire_ceo()
	local co = S().co
	local ceo = M.ceo_of(co)
	if not ceo then return "No CEO." end
	local cost = U.round(ceo.salary, 1)
	B().spend(cost, "severance")
	U.remove_value(co.staff, ceo)
	co.morale = math.max(0, co.morale - 6)
	W.news(co.name .. " parts ways with its CEO, " .. ceo.name .. ".", "bad")
	return ceo.name .. " is out. Severance: a year's pay, " .. U.money(cost) .. ". You run " .. co.name .. " again."
end
-- your children who work at the company can be considered for CEO
function M.family_candidates()
	local out = {}
	local co = S().co
	for _, s in ipairs(co and co.staff or {}) do
		if s.family and (s.age or 0) >= 27 and s.role ~= "ceo" then
			local X = require(CXO_MOD)
			table.insert(out, { name = s.name, sex = s.sex, role = "ceo", talent = math.floor(math.min(97, s.talent + 8)), salary = U.round(X.market("ceo", s.talent) * 0.8, 1),
				source = "family", city = "delhi", pt = s.pt, exec = true, trait = "loyal", level = 4, age = s.age, family = true, was = s.id })
		end
	end
	return out
end

------------------------------------------------------------------ buyers and offers
M.STRATEGIC = { "Helix Systems", "Summit Software Group", "Meridian Enterprise", "Atlas Digital Holdings", "Orion Technologies", "Pinnacle Data Corp" }
local function buyers()
	local out = {}
	for _, si in ipairs(require("game.partners").ensure()) do
		if si.tier >= 2 then table.insert(out, { name = si.name, kind = "it" }) end
	end
	for _, inv in ipairs(S().investors or {}) do
		if inv.stage and inv.stage[2] >= 6 then table.insert(out, { name = inv.name, kind = "pe" }) end
	end
	for _, n in ipairs(M.STRATEGIC) do table.insert(out, { name = n, kind = "strategic" }) end
	return out
end
M.KIND = { it = "IT services firm", pe = "Private equity", strategic = "Strategic buyer" }
local function make_offer(co, by, source, floor)
	local v = math.max(co.valuation or 0, 1)
	local prem = by.kind == "strategic" and U.rnd(1.1, 1.45) or by.kind == "it" and U.rnd(1.0, 1.3) or U.rnd(0.9, 1.2)
	local mood = 0.8 + 0.2 * (S().econ.vc_index or 1)
	local o = { id = W.nid("of"), buyer = by.name, kind = by.kind, source = source, q = S().q, pct = 1 }
	o.price = U.round(math.max(v * prem * mood, floor or 0), 0)
	-- private equity often buys a stake and leaves you in charge
	if by.kind == "pe" and U.chance(0.45) and not co.listed then
		o.pct = U.pick({ 0.2, 0.26, 0.3, 0.4, 0.49 })
		o.pct = math.min(o.pct, math.max(0.05, (co.founder_pct or 0) - 0.01))
	end
	if o.pct >= 1 then
		o.stay = by.kind == "strategic" and U.pick({ 0, 0, 4 }) or by.kind == "it" and U.pick({ 4, 8, 12 }) or U.pick({ 4, 8 })
		o.earnout = o.stay == 0 and 0 or (by.kind == "it" and U.pick({ 0.1, 0.15, 0.2, 0.25 }) or U.pick({ 0, 0.05, 0.1 }))
	end
	return o
end
function M.offers() local co = S().co; co.offers = co.offers or {}; return co.offers end
-- what you'd take home from an offer, now and later
function M.proceeds(o, co)
	co = co or S().co
	local mine = o.pct >= 1 and (co.founder_pct or 0) or o.pct
	local gross = o.price * mine
	local later = gross * (o.earnout or 0)
	local now = (gross - later) * (1 - M.TAX)
	return now, later * (1 - M.TAX), gross
end
function M.describe(o)
	local now, later = M.proceeds(o)
	local t = (o.pct >= 1 and ("Buy the whole company for " .. U.money(o.price)) or ("Buy " .. U.pct(o.pct, 0) .. " from you, valuing the company at " .. U.money(o.price))) .. "."
	if o.pct >= 1 then
		t = t .. (o.stay > 0 and (" They want you to stay " .. o.stay .. " quarters for the handover.") or " You'd be free to go at once.")
		if (o.earnout or 0) > 0 then t = t .. " " .. math.floor(o.earnout * 100) .. "% of your share is paid at the end of the handover, if you've done it." end
	else
		t = t .. " You keep running it; they take a board seat."
	end
	t = t .. "\nYou'd get " .. U.money(now) .. " after tax now" .. (later > 0 and (", and up to " .. U.money(later) .. " later") or "") .. "."
	return t
end
-- each quarter: a big enough company hears from buyers
function M.quarter_offers(rep)
	local co = S().co
	local st = S()
	local offers = M.offers()
	-- old offers lapse after two quarters
	for i = #offers, 1, -1 do if st.q - offers[i].q >= 2 then table.remove(offers, i); rep.offer_lapsed = true end end
	local v = co.valuation or 0
	local all = buyers()
	local function new(source, floor)
		local taken = {}
		for _, o in ipairs(offers) do taken[o.buyer] = true end
		local pool = {}
		for _, b in ipairs(all) do if not taken[b.name] then table.insert(pool, b) end end
		if #pool == 0 then return end
		local o = make_offer(co, U.pick(pool), source, floor)
		table.insert(offers, o)
		rep.offers = (rep.offers or 0) + 1
		return o
	end
	-- a bidding war you started: rivals bid above the best, and the first bidder may raise or walk
	if co.war and co.war.q < st.q then
		local best = co.war.price
		for _ = 1, U.irnd(1, 3) do local o = new("war", best * U.rnd(1.02, 1.2)); if o then o.pct = 1; o.stay = o.stay or 4; o.earnout = o.earnout or 0.1 end end
		for _, o in ipairs(offers) do
			if o.id == co.war.offer then
				if U.chance(0.25) then U.remove_value(offers, o); rep.war_walked = o.buyer
				elseif U.chance(0.6) then o.price = U.round(o.price * U.rnd(1.05, 1.12), 0); o.q = st.q; rep.war_raised = o.buyer end
				break
			end
		end
		co.war = nil
		rep.war_done = true
	end
	-- a sale process with bankers: several bids, a little higher than walk-ins
	if co.sale and co.sale.q < st.q then
		for _ = 1, U.irnd(2, 4) do local o = new("process", v * 1.05); if o and o.pct < 1 then o.pct = 1; o.stay = 4; o.earnout = 0.1 end end
		co.sale = nil
		rep.sale_bids = true
	end
	-- walk-ins: from about Rs 200 Cr, much likelier past Rs 1,000 Cr
	if v >= 200 * CR and #offers < 3 then
		local p = math.min(0.5, 0.05 + v / (400000 * 1.0) * 0.4 + (v >= 1000 * CR and 0.12 or 0))
		if U.chance(p) then new("inbound") end
	end
end
function M.counter(o)
	local co = S().co
	local p = o.kind == "strategic" and 0.6 or o.kind == "it" and 0.5 or 0.4
	if o.countered then return "They've already moved once." end
	o.countered = true
	if U.chance(p * (0.7 + 0.3 * (S().econ.vc_index or 1))) then
		o.price = U.round(o.price * 1.1, 0); o.q = S().q
		return o.buyer .. " comes up 10% to " .. U.money(o.price) .. "."
	end
	U.remove_value(M.offers(), o)
	return o.buyer .. " won't move and walks away."
end
function M.bidding_war(o)
	local co = S().co
	co.war = { q = S().q, price = o.price, offer = o.id }
	return "Your bankers quietly let the market know " .. o.buyer .. " has bid. Rival bids should arrive next quarter. " ..
		o.buyer .. " might raise, or might walk."
end
function M.start_sale()
	local co = S().co
	co.sale = { q = S().q }
	return "Bankers are running a sale process. Bids arrive next quarter; their fee is 1.5% of the price when a deal closes."
end
function M.decline(o) U.remove_value(M.offers(), o); return "You turned " .. o.buyer .. " down." end
-- yes. A stake sale: you sell part of your shares and keep running it. A full sale: it's theirs.
function M.accept(o)
	local st = S()
	local co = st.co
	local p = st.player
	local now, later, gross = M.proceeds(o, co)
	local fee = (o.source == "process" or o.source == "war") and gross * 0.015 or 0
	if o.pct < 1 then
		co.founder_pct = (co.founder_pct or 0) - o.pct
		co.cap[1].pct = co.founder_pct
		table.insert(co.cap, { name = o.buyer, pct = o.pct, round = "Stake" })
		co.board_seats = (co.board_seats or 0) + 1
		p.savings = p.savings + now
		U.remove_value(M.offers(), o)
		W.news(o.buyer .. " buys " .. U.pct(o.pct, 0) .. " of " .. co.name .. " from " .. p.name .. ", valuing it at " .. U.money(o.price) .. ".", "good")
		sim().milestone("stake_sale")
		return "Done. " .. U.money(now) .. " lands in your account after tax. " .. o.buyer .. " takes a board seat; you still run " .. co.name .. "."
	end
	p.savings = p.savings + now - fee
	st.exits = st.exits or {}
	table.insert(st.exits, { name = co.name, buyer = o.buyer, price = o.price, q = st.q, take = now - fee })
	if (o.stay or 0) > 0 then
		st.handover = { co = co.name, buyer = o.buyer, until_q = st.q + o.stay, need = o.stay, done = 0, earn = later,
			salary = math.max(co.founder_salary or 0, 150), noncompete = true }
	else
		st.handover = nil
	end
	W.news(o.buyer .. " buys " .. co.name .. " for " .. U.money(o.price) .. ". " .. p.name .. " walks away with " .. U.money(now) .. ".", "good")
	sim().milestone("exit")
	if now >= 1000 * CR then sim().milestone("exit_1000cr") end
	M.remove(co)
	return "Sold. " .. U.money(now - fee) .. " lands in your account after tax" .. (fee > 0 and " and the bankers' fee" or "") .. "." ..
		((o.stay or 0) > 0 and ("\n\nYou stay on for " .. o.stay .. " quarters to hand over: one Handover meeting a quarter in the Business district keeps your earnout (" .. U.money(later) .. ") safe, and you're paid " .. U.money(st.handover.salary) .. " a year.") or "")
end
-- the handover after a sale: a salary, and the earnout if you did the work
function M.handover_quarter(rep)
	local st = S()
	local h = st.handover
	if not h then return end
	if st.q < h.until_q then
		st.player.savings = st.player.savings + h.salary / 4 * 0.7
		if h.met == st.q then h.done = h.done + 1 end
		rep.handover = { co = h.co, left = h.until_q - st.q - 1, done = h.done, need = h.need }
	end
	if st.q + 1 >= h.until_q and not h.paid then
		h.paid = true
		local share = math.min(1, h.done / math.max(1, h.need))
		local pay = h.earn * share
		st.player.savings = st.player.savings + pay
		rep.earnout = { got = pay, of = h.earn, co = h.co }
		h.noncompete = false
	end
end

------------------------------------------------------------------ listing
M.EXCHANGES = {
	{ id = "in", name = "India (Mumbai exchange)", short = "India", prep = 2, fee = 0.03, lock = 6, mult = 1.15, pop = { 0.98, 1.4 }, swing = 1.0 },
	{ id = "us", name = "United States (New York exchange)", short = "US", prep = 3, fee = 0.07, lock = 2, mult = 0.95, pop = { 0.95, 1.3 }, swing = 1.5, product_bonus = 0.45 },
	{ id = "uk", name = "United Kingdom (London exchange)", short = "UK", prep = 2, fee = 0.045, lock = 4, mult = 0.9, pop = { 0.95, 1.15 }, swing = 0.9 },
}
function M.exchange(id) for _, x in ipairs(M.EXCHANGES) do if x.id == id then return x end end end
local function product_share(co)
	local m = co.mis_last
	if not m or (m.rev or 0) <= 0 then return 0 end
	return U.clamp((m.rev_prd or 0) / m.rev, 0, 1)
end
function M.ex_mult(co, x)
	return x.mult + (x.product_bonus or 0) * product_share(co)
end
-- ready to list? revenue Rs 100 Cr a year, worth Rs 1,000 Cr, and profitable over the last year
function M.can_list()
	local co = S().co
	if co.listed then return false, "Already listed." end
	if co.ipo then return false, "Getting ready to list." end
	local why = {}
	if (co.runrate or 0) < 100 * CR then table.insert(why, "revenue of " .. U.money(100 * CR) .. " a year (you're at " .. U.money(co.runrate or 0) .. ")") end
	if (co.valuation or 0) < 1000 * CR then table.insert(why, "a valuation of " .. U.money(1000 * CR) .. " (you're at " .. U.money(co.valuation or 0) .. ")") end
	local h, prof = co.history, 0
	for i = math.max(1, #h - 3), #h do prof = prof + (h[i].ebitda or 0) end
	if #h < 4 or prof <= 0 then table.insert(why, "a profit over the last four quarters") end
	if #why > 0 then return false, "Listing needs " .. table.concat(why, ", ") .. "." end
	return true
end
function M.start_ipo(ex)
	local co = S().co
	local x = M.exchange(ex)
	local cost = U.round(math.max(200, (co.valuation or 0) * 0.002), 0)
	B().spend(cost, "ipo")
	co.ipo = { ex = ex, ready_q = S().q + x.prep, fresh = 0.15, ofs = 0.05 }
	return "Bankers, lawyers and auditors are on it (retainer " .. U.money(cost) .. "). You can list in " .. x.prep .. " quarters. Choose how much new stock to sell, and how much of yours, on the Funds tab."
end
-- the listing itself, at the end of the quarter it's ready
local function list_now(rep)
	local st = S()
	local co = st.co
	local ipo = co.ipo
	local x = M.exchange(ipo.ex)
	local pre = (co.valuation or 0) * M.ex_mult(co, x) * U.rnd(0.9, 1.1)
	local fresh = ipo.fresh
	local raise = pre * fresh / (1 - fresh)
	local post = pre + raise
	for _, h in ipairs(co.cap) do h.pct = h.pct * (1 - fresh) end
	table.insert(co.cap, { name = "Public shareholders", pct = fresh, round = "IPO" })
	co.cash = co.cash + raise * (1 - x.fee)
	co.mis.funding = (co.mis.funding or 0) + raise * (1 - x.fee)
	-- your offer for sale
	local ofs = math.min(ipo.ofs, math.max(0, co.cap[1].pct - 0.05))
	local mine = 0
	if ofs > 0 then
		mine = post * ofs * (1 - M.TAX)
		co.cap[1].pct = co.cap[1].pct - ofs
		co.cap[#co.cap].pct = co.cap[#co.cap].pct + ofs
		st.player.savings = st.player.savings + mine
	end
	co.founder_pct = co.cap[1].pct
	local pop = U.rnd(x.pop[1], x.pop[2])
	local mcap = post * pop
	local issue = 500
	co.listed = { ex = x.id, q = st.q, shares = post * 1e5 / issue, issue = issue, mcap = mcap, lock_q = st.q + x.lock,
		guide = "steady", hist = { mcap }, beats = 0, misses = 0 }
	co.valuation = mcap
	co.ipo = nil
	rep.ipo = { ex = x.short, raise = raise, post = post, pop = pop, mine = mine }
	W.news(co.name .. " lists in " .. x.short .. ", raising " .. U.money(raise) .. "; the shares close the first day " .. (pop >= 1 and "up " or "down ") .. U.pct(math.abs(pop - 1), 0) .. ".", pop >= 1 and "good" or "bad")
	sim().milestone("ipo")
end
function M.price(co) co = co or S().co; return co.listed and co.listed.mcap * 1e5 / co.listed.shares or 0 end
M.GUIDE = { cautious = { 0.02, "Cautious", "Promise 2% growth a quarter" }, steady = { 0.05, "Steady", "Promise 5%" }, bold = { 0.09, "Bold", "Promise 9%: a richer price if you hit it" } }
M.GUIDE_ORDER = { "cautious", "steady", "bold" }
-- each quarter the market marks you to your results and against what you promised
local function mark(rep)
	local st = S()
	local co = st.co
	local L = co.listed
	local x = M.exchange(L.ex)
	local h = co.history
	local g = 0
	if #h >= 2 and (h[#h - 1].rev or 0) > 0 then g = h[#h].rev / h[#h - 1].rev - 1 end
	local gd = M.GUIDE[L.guide or "steady"]
	local target = gd[1]
	local beat = g >= target
	local fund = (co.valuation_base or co.valuation or 0) * M.ex_mult(co, x) * (L.guide == "bold" and beat and 1.06 or 1)
	local surprise = U.clamp((g - target) * (L.guide == "bold" and 2.8 or 2), -0.3, 0.3)
	local was = L.mcap
	local new = was * 0.45 + fund * (1 + surprise) * 0.55
	new = new * (1 + (U.rnd(-0.06, 0.06) + (st.econ.vc_index - 1) * 0.05) * x.swing)
	L.mcap = math.max(new, fund * 0.25)
	table.insert(L.hist, L.mcap)
	if #L.hist > 16 then table.remove(L.hist, 1) end
	if beat then L.beats = L.beats + 1 else L.misses = L.misses + 1 end
	co.valuation = L.mcap
	rep.listed = { beat = beat, g = g, target = target, change = L.mcap / was - 1, mcap = L.mcap }
	return beat
end
-- selling shares once the lock-in is over: a block deal at a small discount, and the price dips
function M.sell_shares(frac)
	local st = S()
	local co = st.co
	local L = co.listed
	if st.q < L.lock_q then return "Your shares are locked in until " .. U.qname(L.lock_q) .. "." end
	frac = math.min(frac, co.founder_pct - 0.01)
	if frac <= 0 then return "You've nothing left to sell." end
	local gross = L.mcap * frac * 0.95
	co.founder_pct = co.founder_pct - frac
	co.cap[1].pct = co.founder_pct
	for _, hh in ipairs(co.cap) do if hh.name == "Public shareholders" then hh.pct = hh.pct + frac end end
	L.mcap = L.mcap * (1 - 2 * frac)
	co.valuation = L.mcap
	local net = gross * (1 - M.TAX)
	st.player.savings = st.player.savings + net
	W.news(st.player.name .. " sells " .. U.pct(frac, 1) .. " of " .. co.name .. " in a block deal.", "info")
	return "Sold " .. U.pct(frac, 1) .. " of " .. co.name .. ": " .. U.money(net) .. " after tax. The price slipped " .. U.pct(2 * frac, 1) .. " on the news. You own " .. U.pct(co.founder_pct, 1) .. "."
end

------------------------------------------------------------------ the board
-- how safe your chair is: you're untouchable with half the company; below about a quarter, two bad
-- quarters in a row can bring a vote (owner's call: the board only bites once you've sold a lot)
function M.control(co)
	co = co or S().co
	local p = co.founder_pct or 0
	return p >= 0.5 and "safe" or p >= 0.26 and "comfortable" or "exposed"
end
M.CONTROL = { safe = "Safe: you own half or more", comfortable = "Comfortable: the board listens to you", exposed = "Exposed: two bad quarters in a row and the board can vote you out" }
function M.has_board(co) co = co or S().co; return co.listed or #(co.cap or {}) > 1 end
function M.host_board()
	local co = S().co
	co.board_loyal = math.min(100, (co.board_loyal or 30) + 18)
	return "Dinner with the board. They leave liking you more (loyalty " .. math.floor(co.board_loyal) .. ")."
end
local function board_quarter(rep, bad)
	local st = S()
	local co = st.co
	co.board_loyal = math.max(0, (co.board_loyal or 30) - 4)
	co.bad_q = bad and (co.bad_q or 0) + 1 or 0
	if not M.has_board(co) or M.control(co) ~= "exposed" or co.bad_q < 2 then return end
	local p = U.clamp((0.26 - co.founder_pct) * 3 + 0.12, 0.05, 0.6) * (1 - (co.board_loyal or 30) / 150)
	if not U.chance(p) then rep.board_warn = co.name; return end
	-- they act: a CEO is the first to go; with none, it's you
	local ceo = M.ceo_of(co)
	if ceo and not ceo.family and U.chance(0.6) then
		U.remove_value(co.staff, ceo)
		co.bad_q = 0
		rep.board_fired_ceo = ceo.name
		W.news("The board of " .. co.name .. " fires CEO " .. ceo.name .. ".", "bad")
		return
	end
	co.ousted = true
	rep.ousted = co.name
	W.news("The board of " .. co.name .. " votes out " .. st.player.name .. " as chairman.", "bad")
end

------------------------------------------------------------------ each quarter, for each company
-- before the team works (after the leaders): the CEO's deals
function M.before_work(rep) M.ceo_work(rep) end
-- at the end of the company's quarter
function M.quarter_end(rep)
	local co = S().co
	co.valuation_base = co.valuation       -- what the business itself is worth, before the market's mood
	-- the listing, once it's ready
	if co.ipo and S().q + 1 >= co.ipo.ready_q then list_now(rep)
	elseif co.listed then
		local beat = mark(rep)
		board_quarter(rep, not beat or (co.mis_last and (co.mis_last.ebt or 0) < 0))
	else
		board_quarter(rep, co.mis_last and (co.mis_last.ebt or 0) < 0 and (co.history[#co.history - 1] or {}).net and (co.history[#co.history - 1].net or 0) < 0)
	end
	M.quarter_offers(rep)
end
-- a company whose board threw you out: you keep your shares, but not the company. They become a
-- holding that moves with the market, which you can sell whenever you like.
function M.settle_ousted(rep)
	local st = S()
	local all = {}
	for i, c in ipairs(M.list()) do all[i] = c end
	for _, co in ipairs(all) do
		if co.ousted then
			st.holdings = st.holdings or {}
			table.insert(st.holdings, { name = co.name, pct = co.founder_pct or 0, val = (co.valuation or 0) * (co.founder_pct or 0), listed = co.listed ~= nil })
			rep.ousted_keep = co.name
			M.remove(co)
		end
	end
end
-- shares you hold in companies you no longer run
function M.holdings_value()
	local v = 0
	for _, h in ipairs(S().holdings or {}) do v = v + h.val end
	return v
end
function M.holdings_quarter()
	local st = S()
	for _, h in ipairs(st.holdings or {}) do h.val = h.val * U.rnd(0.96, 1.07) * (0.97 + 0.03 * (st.econ.vc_index or 1)) end
end
function M.sell_holding(h)
	local st = S()
	local net = h.val * (h.listed and 0.97 or 0.85) * (1 - M.TAX)
	st.player.savings = st.player.savings + net
	U.remove_value(st.holdings, h)
	return "Sold your " .. U.pct(h.pct, 1) .. " of " .. h.name .. " for " .. U.money(net) .. " after tax" .. (h.listed and "." or " (a private stake sells at a discount).")
end

return M
