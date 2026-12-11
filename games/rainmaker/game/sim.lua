-- Rainmaker: the game state and the turn. A turn is a quarter with eight slots.
local U = require("game.util")
local D = require("game.data")
local N = require("game.names")
local E = require("game.econ")
local W = require("game.world")
local C = require("game.corp")
local B = require("game.biz")
local F = require("game.fund")
local R = require("game.romance")
local L = require("game.life")
local LT = require("game.late")
local M = {}

M.VERSION = 1
local S
function M.state() return S end
local function bind()
	W.bind(S); C.bind(S); B.bind(S); F.bind(S); R.bind(S); L.bind(S)
end
function M.set_state(t) S = t; if S then bind() end end

------------------------------------------------------------------ a new career
local function choice(list, id) for _, e in ipairs(list) do if e.id == id then return e end end return list[1] end

-- what a background gives you (used by the creator's preview too)
function M.background(opts)
	local p = { skills = { product = 8, sales = 8, marketing = 8, finance = 8, people = 8 }, charisma = 30, network = 0 }
	local parts = { choice(D.SCHOOL, opts.school), choice(D.UG, opts.ug), choice(D.UG_TIER, opts.ug_tier), choice(D.MBA, opts.mba) }
	for _, part in ipairs(parts) do
		for k, v in pairs(part.fx) do
			if p.skills[k] then p.skills[k] = p.skills[k] + v
			elseif k == "charisma" then p.charisma = p.charisma + v
			elseif k == "network" then p.network = p.network + v end
		end
	end
	-- a tier-one BTech is a stronger engineer than a tier-three one
	local tier = choice(D.UG_TIER, opts.ug_tier)
	local mba = choice(D.MBA, opts.mba)
	p.title = mba.title
	p.age = 22 + mba.age
	p.salary_mult = (tier.salary or 1) * (mba.salary or 1)
	p.salary = D.TITLES[p.title].salary * p.salary_mult
	p.savings = ({ govt = 0.8, private = 2.5, elite = 8 })[opts.school] or 1
	if opts.mba ~= "none" then p.savings = math.max(0.5, p.savings - 1) end
	return p
end

function M.new_game(opts)
	math.randomseed(opts.seed or os.time())
	N.reset()
	S = { version = M.VERSION, q = 0, slot = 0, month = 0, next_id = 0, toasts = {}, news = {}, contacts = {},
		phase = "job", log = {}, city = "delhi", women = {}, family = { kids = {} }, gossip = 0 }
	bind()
	local b = M.background(opts)
	S.player = {
		name = (opts.name and opts.name ~= "") and opts.name or "Arjun Mehra", age = b.age, school = opts.school, ug = opts.ug,
		ug_tier = opts.ug_tier, mba = opts.mba, skills = b.skills, charisma = b.charisma, reputation = 0, fitness = 45,
		stress = 20, savings = b.savings, xp = 0, level = 1, points = 0, milestones = {}, salary_mult = b.salary_mult,
		age_q = 0, looks = U.irnd(38, 58) + (opts.school == "elite" and 4 or 0), items = {},
	}
	S.econ = E.new()
	S.investors = {}
	for _, inv in ipairs(N.INVESTORS) do table.insert(S.investors, { name = inv.name, kind = inv.kind, stage = inv.stage, cheque = inv.cheque }) end
	W.make_clients()
	W.make_flagships()
	S.v050 = true
	W.make_rivals(22)
	C.new(b.title, b.salary_mult)
	-- the people you already know: classmates and a couple of clients, more with a better network
	local n = 2 + math.floor(b.network / 6)
	for _ = 1, n do W.meet_random({ { "client", 2 }, { "peer", 3 }, { "investor", b.network > 15 and 1 or 0 } }, U.irnd(20, 40)) end
	W.news("You join " .. D.FIRM .. ", Gurgaon, as " .. D.TITLES[b.title].name .. ".", "info")
	for _, h in ipairs({ "Indian IT services growth steady as GCCs expand.", "AI spending is the talk of every boardroom." }) do W.news(h, "info") end
	return S
end

------------------------------------------------------------------ feedback
function M.toast(t, k) table.insert(S.toasts, { t = t, k = k or "info" }) end

local function xp_for(level) return 120 * level * (level + 1) / 2 end
M.xp_for = xp_for
function M.xp(n)
	local p = S.player
	p.xp = p.xp + n
	while p.xp >= xp_for(p.level) do
		p.level = p.level + 1
		p.points = p.points + 3
		S.levelled = p.level
		M.toast("Level " .. p.level .. "! You have 3 points to spend on yourself (Life tab).", "level")
	end
end
function M.milestone(id)
	local p = S.player
	if p.milestones[id] then return false end
	local m = D.MILESTONES[id]
	if not m then return false end
	p.milestones[id] = S.q
	S.new_milestones = S.new_milestones or {}
	table.insert(S.new_milestones, id)
	M.toast("Milestone: " .. m[1] .. " (+" .. m[2] .. " XP)", "level")
	M.xp(m[2])
	return true
end
function M.spend_point(what)
	local p = S.player
	if p.points <= 0 then return false end
	p.points = p.points - 1
	if p.skills[what] then p.skills[what] = math.min(100, p.skills[what] + 3)
	elseif what == "charisma" then p.charisma = math.min(100, p.charisma + 3) end
	return true
end

------------------------------------------------------------------ money: who pays for an action
function M.founder() return S.co ~= nil and not S.co.folded end
function M.purse() return M.founder() and S.co.cash or S.player.savings end
function M.pay(amount)
	if amount <= 0 then return end
	if M.founder() then B.spend(amount) else S.player.savings = S.player.savings - amount end
end
function M.can_pay(amount) return amount <= 0 or M.purse() >= amount end

function M.net_worth()
	local v = 0
	for _, it in ipairs(L.items()) do v = v + it.price * (it.kind == "home" and 1 or 0.6) end
	return S.player.savings + B.stake_value() + LT.holdings_value() + v
end

------------------------------------------------------------------ the turn
function M.slots_left() return D.SLOT_COUNT - S.slot end
function M.slot_name() return D.SLOTS[math.min(D.SLOT_COUNT, S.slot + 1)] end
function M.use_slot()
	S.slot = S.slot + 1
	return S.slot >= D.SLOT_COUNT
end

-- stress: work piles it on, rest takes it off
function M.stress(d) S.player.stress = U.clamp(S.player.stress + d, 0, 100) end

function M.end_quarter()
	local rep = { q = S.q, name = U.qname(S.q), heads = {} }
	S.new_milestones = {}
	local p = S.player
	if S.phase == "job" then C.quarter_end(rep)
	elseif M.founder() then
		-- 0.6.0: every company you own has its quarter; the one on screen writes the main report
		local main = S.co
		local fs, folded = 0, {}
		rep.subs = {}
		LT.each(function(co)
			local r = co == main and rep or { q = S.q, name = rep.name, heads = {} }
			F.quarter_end(r)
			B.quarter_end(r)
			LT.quarter_end(r)
			fs = fs + (co.founder_salary or 0) / 4
			if r.fold then table.insert(folded, co); if co == main then rep.main_folded = true end end
			if co ~= main then table.insert(rep.subs, { name = co.name, rep = r, cash = co.cash, decisions = #(co.recs or {}), offers = #(co.offers or {}) }) end
		end)
		-- a founder's own pay; living costs; with no pay and no savings you move back in with your parents
		p.savings = math.max(math.min(p.savings, 0), p.savings + fs * 0.75 - (0.9 + 0.15 * fs))
		for _, co in ipairs(folded) do
			co.folded = true
			W.news(co.name .. " shuts down. " .. p.name .. " couldn't make payroll.", "bad")
			rep.folded = co.name
			LT.remove(co)
		end
		LT.settle_ousted(rep)
		if #LT.list() == 0 then S.phase = "between" end
	else
		p.savings = math.max(math.min(p.savings, 0), p.savings - 1.2)
	end
	-- after a sale: the handover and the earnout; shares in companies you no longer run
	LT.handover_quarter(rep)
	LT.holdings_quarter()
	-- your life
	L.quarter_end(rep)
	R.quarter_end(rep)
	require("game.family").quarter(rep)
	-- 0.9.0 (owner's point, 11 Dec): you start the next quarter wherever one of your companies has an
	-- office; anywhere else, you fly home to Delhi
	if S.city ~= "delhi" then
		if M.office_in(S.city) then rep.stayed = D.city(S.city).name
		else rep.flew_home = D.city(S.city).name; S.city = "delhi" end
	end
	-- the rest of the world moves
	W.decay_contacts()
	local heads = E.step(S.econ)
	W.step_rivals(heads)
	for _, h in ipairs(heads) do W.news(h.t, h.k); table.insert(rep.heads, h) end
	-- body and mind
	M.stress(-14)
	p.fitness = U.clamp(p.fitness - 2, 0, 100)
	if S.corp and S.phase == "job" then
		S.corp.vis = math.max(0, S.corp.vis - 3)
		S.corp.boss.opinion = S.corp.boss.opinion + (50 - S.corp.boss.opinion) * 0.08
	end
	p.reputation = math.max(0, p.reputation - 0.5)
	-- age and the calendar
	S.q = S.q + 1
	S.slot = 0
	p.age_q = p.age_q + 1
	if p.age_q % 4 == 0 then
		p.age = p.age + 1
		-- everyone else ages too
		-- women you know age with you; the city's unmet singles keep the age of their photo (new
		-- people keep arriving in a city, so the pool you can meet moves along with your own age)
		for _, w in ipairs(S.women or {}) do if w.rom.status ~= "unmet" then w.age = w.age + 1 end end
		for _, c in ipairs(S.contacts) do if c.age then c.age = c.age + 1 end end
		for _, co in ipairs(LT.list()) do for _, s in ipairs(co.staff) do if s.age then s.age = s.age + 1 end end end
	end
	if S.phase == "job" then S.month = S.q * 3 end
	if M.founder() then LT.each(function() B.begin_quarter() end) end
	-- milestones that look at totals
	local nw = M.net_worth()
	if nw >= 100 then M.milestone("networth_1cr") end
	if nw >= 10000 then M.milestone("networth_100cr") end
	if nw >= 100000 then M.milestone("networth_1000cr") end
	if #S.contacts >= 25 then M.milestone("contacts_25") end
	if #S.contacts >= 100 then M.milestone("contacts_100") end
	rep.milestones = S.new_milestones
	rep.networth = nw
	S.report = rep
	return rep
end

-- quitting the job to found a company
function M.found(name, oid, invest, salary)
	S.phase = "founder"
	S.month = S.q * 3
	B.found(name, oid, invest, salary)
	B.begin_quarter()
end
-- after a company folds: back to a job, a level below where you'd be
function M.rejoin()
	local c = S.corp
	local yrs = math.floor((S.q - (S.co and S.co.founded or S.q)) / 4)
	local t = U.clamp(c.title + math.floor(yrs / 2), 1, #D.TITLES - 2)
	c.title = t; c.tq = 0; c.salary = D.TITLES[t].salary * S.player.salary_mult; c.active = true; c.perf = 0; c.year = {}
	c.boss.opinion = 45; c.vis = 20
	S.phase = "job"
	W.news(S.player.name .. " returns to " .. D.FIRM .. " as " .. D.TITLES[t].name .. ".", "info")
end

-- one of your companies has an office in this city
function M.office_in(city)
	if not M.founder() then return false end
	for _, co in ipairs(S.cos or { S.co }) do if co and not co.folded and co.branches and co.branches[city] then return true end end
	return false
end
-- flying somewhere (the action pays the fare)
function M.fare(city)
	if L.has_jet() then return 0 end
	local a, b = D.city(S.city).fly, D.city(city).fly
	return math.max(0.08, math.abs(a - b) + math.min(a, b) * 0.3)
end
function M.fly(city)
	S.city = city
	if D.city(city).country ~= "IN" and M.founder() then M.milestone("first_abroad") end
end

------------------------------------------------------------------ saves
function M.migrate()
	if not S then return end
	-- 0.6.0: you can own several companies
	LT.ensure()
	-- 0.7.0: the other sectors' markets, plants and clients
	E.ensure(S.econ)
	-- 0.8.0: the film stars (actresses join the dating pool as superstars)
	require("game.films").ensure_stars()
	-- 0.9.0: some actresses wanted "romance", which isn't a want (her card failed)
	for _, w in ipairs(S.women or {}) do if w.wants and not D.WANTS[w.wants] then w.wants = "commitment" end end
	-- 0.9.0: writers and directors; film buyers by territory
	require("game.films").ensure_creatives()
	require("game.films").ensure_buyers()
	-- 0.8.2: film buyers' people had IT titles (a music label's "VP Engineering"); rights offers
	-- went through discovery and RFPs
	local IN = require("game.industry")
	for _, c in ipairs(S.contacts or {}) do
		local cl = c.kind == "client" and W.client(c.company)
		local kid = cl and cl.sx_made and cl.buys and cl.buys.film
		local t = kid and IN.TITLES[kid]
		if t then
			local ok = false
			for _, x in ipairs(t) do if x == c.title then ok = true end end
			if not ok then c.title = U.pick(t) end
		end
	end
	for _, co in ipairs(S.cos) do
		for _, d in ipairs(co.deals or {}) do
			if d.parts and d.parts[1] and d.parts[1].film then
				d.rfp = nil; d.ask = nil
				-- the person on the other side is a film buyer
				local cl = W.client(d.client)
				local t = cl and cl.buys and cl.buys.film and IN.TITLES[cl.buys.film]
				local c = d.contact and W.contact(d.contact)
				if t and c then
					local ok = false
					for _, x in ipairs(t) do if x == c.title then ok = true end end
					if not ok then
						local nc
						for _, o in ipairs(W.contacts_at(cl.id)) do for _, x in ipairs(t) do if o.title == x then nc = o end end end
						if not nc then nc = U.copy(c); nc.id = nil; nc.title = U.pick(t); nc = W.add_contact(nc) end
						d.contact = nc.id
					end
				end
			end
		end
	end
	for _, co in ipairs(S.cos) do
		co.assets = co.assets or {}; co.approved = co.approved or {}; co.approving = co.approving or {}
		if co.sector ~= "it" then require("game.industry").ensure_clients(co.sector) end
	end
	S.toasts = S.toasts or {}
	S.city = S.city or "delhi"
	S.women = S.women or {}
	S.family = S.family or { kids = {} }
	S.player.items = S.player.items or {}
	S.player.looks = S.player.looks or 45
	-- older saves: give pool women the name and age that match their portrait
	local WD = require("game.women_data")
	for _, w in ipairs(S.women) do
		if w.kind == "pool" and not w.eth then
			local n = tonumber(w.pt:match("_(%d+)$"))
			local wd = WD[w.city] and WD[w.city][n]
			if wd then w.eth = wd[1]; w.name = N.eth_name(wd[1], "f"); w.age = wd[2] end
		end
		-- 0.3.4: women you haven't met go back to the age in their photo
		if w.kind == "pool" and w.rom and w.rom.status == "unmet" then
			local n = tonumber(w.pt:match("_(%d+)$"))
			local wd = WD[w.city] and WD[w.city][n]
			if wd and w.pt:find("^w_" .. w.city .. "_") then w.age = wd[2] end
		end
	end
	bind()
	require("game.romance").migrate()
	-- 0.5.0: married women of 35+, the new companies, engineers' practices, deals with parts, SIs
	if not S.v050 then
		S.v050 = true
		R.married_older_fix()
		W.make_flagships()
		if S.co then
			for _, s in ipairs(S.co.staff) do if s.role == "eng" and not s.spec then s.spec = B.spec_pick() end end
			for _, d in ipairs(S.co.deals) do
				if not d.parts then
					d.parts = { { oid = d.oid, kind = d.kind, fte = d.fte, fee = d.fee, sub = d.sub, acv = d.kind == "services" and (d.fee or 0) * 12 or (d.sub or 0),
						rate = d.fte and d.fee and d.fee / math.max(1, d.fte) or nil } }
				end
			end
		end
	end
	require("game.partners").ensure()
	-- 0.5.6: partners who walked over software sold direct (no longer a sin) are easier to win back
	if not S.v056 then
		S.v056 = true
		for _, si in ipairs(S.sis or {}) do if si.status == "lapsed" then si.rel = math.max(si.rel, 45) end end
	end
	-- 0.5.5: repair any deal carried over from older versions with fields missing (one froze the pipeline)
	if not S.v055 and S.co then
		S.v055 = true
		local keep = {}
		for _, d in ipairs(S.co.deals) do
			local cl = W.client(d.client)
			if cl then
				d.months = tonumber(d.months) or 12
				d.stage = tonumber(d.stage) or 1
				d.prog = tonumber(d.prog) or 0
				d.heat = tonumber(d.heat) or 50
				d.source = d.source or "outbound"
				d.owner = d.owner or "you"
				if not d.parts or #d.parts == 0 then d.parts = { B.part_value(cl, d.oid) } end
				for i, pt in ipairs(d.parts) do
					local bad = pt.kind == "services" and not (pt.fte and pt.rate) or pt.kind ~= "services" and not (pt.lic and pt.lprice)
					if bad or not tonumber(pt.acv) then d.parts[i] = B.part_value(cl, pt.oid or d.oid) end
				end
				B.price_deal(d)
				table.insert(keep, d)
			end
		end
		S.co.deals = keep
	end
	-- 0.5.3: the market model changed (maturity means slower growth, not a smaller market); pull
	-- over-matured categories back so mature practices are big steady markets again
	if not S.v053 then
		S.v053 = true
		for id, c in pairs(S.econ.cats or {}) do
			c.maturity = math.min(c.maturity, id == "erp" and 0.72 or 0.68)
		end
	end
end

return M
