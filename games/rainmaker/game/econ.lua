-- The economy: our own cycle, shaped by 2006-2026 (see claude/rainmaker-design.md section 6).
-- A regime (crash, slowdown, recovery, expansion, boom) sets demand, deal flow, payment delays,
-- wages, attrition, VC appetite and the valuation multiple. Technology waves lift some product
-- categories and age others.
local U = require("game.util")
local M = {}

-- multiple = median public SaaS EV/revenue the regime pulls toward (2008 crash <2x, 2016 ~5x,
-- 2019 ~9x, late-2021 peak ~17-18x, late-2022 low ~6x, 2025 ~5x)
M.REGIMES = {
	crash = { name = "Crash", it = -0.03, leads = 0.6, close = 0.72, size = 0.8, delay = 1.6, wage = 0.02, attr = 0.025,
		vc = 0.25, multiple = 2.4, rate = 0.075, dur = { 2, 5 }, next = { { "recovery", 1 } } },
	slowdown = { name = "Slowdown", it = 0.03, leads = 0.82, close = 0.86, size = 0.92, delay = 0.9, wage = 0.05, attr = 0.035,
		vc = 0.55, multiple = 5.5, rate = 0.065, dur = { 2, 5 }, next = { { "recovery", 0.55 }, { "crash", 0.45 } } },
	recovery = { name = "Recovery", it = 0.07, leads = 0.95, close = 0.95, size = 0.97, delay = 0.6, wage = 0.07, attr = 0.045,
		vc = 0.8, multiple = 6.5, rate = 0.06, dur = { 3, 6 }, next = { { "expansion", 0.85 }, { "slowdown", 0.15 } } },
	expansion = { name = "Expansion", it = 0.1, leads = 1.05, close = 1.0, size = 1.0, delay = 0.45, wage = 0.09, attr = 0.055,
		vc = 1.0, multiple = 8.5, rate = 0.06, dur = { 6, 14 }, next = { { "boom", 0.45 }, { "slowdown", 0.55 } } },
	boom = { name = "Boom", it = 0.16, leads = 1.28, close = 1.1, size = 1.15, delay = 0.3, wage = 0.13, attr = 0.08,
		vc = 1.45, multiple = 15, rate = 0.045, dur = { 3, 7 }, next = { { "slowdown", 0.6 }, { "crash", 0.4 } } },
}
M.ORDER = { "crash", "slowdown", "recovery", "expansion", "boom" }

-- product / practice categories. hype: current wave strength; age: how mature the category is
M.CATEGORIES = {
	{ id = "data", name = "Data & Analytics" },
	{ id = "cloud", name = "Cloud & DevOps" },
	{ id = "security", name = "Cybersecurity" },
	{ id = "erp", name = "ERP & Enterprise Apps" },
	{ id = "ai", name = "AI & Automation" },
	{ id = "digital", name = "Digital & Mobile" },
}
-- 0.7.0: the other sectors' practices are categories too (kept apart so IT lists stay IT)
M.SECTOR_CATS = {}
do
	local SX = require("game.sectors")
	for _, s in ipairs(SX.LIST) do
		for _, p in ipairs(s.practices) do table.insert(M.SECTOR_CATS, { id = p.cat, name = p.name, sector = s.id, start = SX.START[p.cat] }) end
	end
end
function M.cat(id)
	for _, c in ipairs(M.CATEGORIES) do if c.id == id then return c end end
	for _, c in ipairs(M.SECTOR_CATS) do if c.id == id then return c end end
	return { id = id, name = id }
end
function M.cats_for(sector)
	if not sector or sector == "it" then return M.CATEGORIES end
	local out = {}
	for _, c in ipairs(M.SECTOR_CATS) do if c.sector == sector then table.insert(out, c) end end
	return out
end
-- older saves and new games: every sector category has a market
function M.ensure(e)
	for _, c in ipairs(M.SECTOR_CATS) do
		if not e.cats[c.id] then
			local st = c.start or { 1.1, 0.4 }
			e.cats[c.id] = { demand = st[1], maturity = st[2], wave = 0 }
		end
	end
end

function M.new()
	local e = { regime = U.pick({ "recovery", "expansion", "expansion" }), q = 0, left = 6, multiple = 7.5, wage_index = 1,
		it_index = 1, vc_index = 1, history = {}, news = {}, cats = {} }
	-- 2026-ish starting point: AI hot and young; ERP mature but enormous (the S/4HANA migration wave);
	-- security growing for good
	local start = { data = { 1.05, 0.5 }, cloud = { 1.05, 0.55 }, security = { 1.15, 0.4 }, erp = { 1.05, 0.7 }, ai = { 1.35, 0.15 }, digital = { 0.95, 0.65 } }
	for id, v in pairs(start) do e.cats[id] = { demand = v[1], maturity = v[2], wave = 0 } end
	M.ensure(e)
	local r = M.REGIMES[e.regime]
	e.left = U.irnd(r.dur[1], r.dur[2])
	e.multiple = r.multiple * U.rnd(0.85, 1.1)
	return e
end

function M.r(e) return M.REGIMES[e.regime] end

-- advance one quarter; returns a list of headline strings
function M.step(e)
	local heads = {}
	e.q = e.q + 1
	e.left = e.left - 1
	if e.left <= 0 then
		local old = e.regime
		e.regime = U.wpick(M.REGIMES[old].next)
		local r = M.REGIMES[e.regime]
		e.left = U.irnd(r.dur[1], r.dur[2])
		local line = ({
			crash = "Markets crash. Clients freeze IT budgets and investors stop writing cheques.",
			slowdown = "The economy is slowing. Deals are taking longer and CFOs are squeezing vendors.",
			recovery = "Green shoots: budgets are thawing and the funding market is reopening.",
			expansion = "Steady growth: enterprises are spending on technology again.",
			boom = "Boom times! Valuations are soaring, talent is scarce and every client wants to transform.",
		})[e.regime]
		table.insert(heads, { t = line, k = (e.regime == "crash" or e.regime == "slowdown") and "bad" or "good", big = true })
	end
	local r = M.REGIMES[e.regime]
	-- the multiple drifts toward the regime's level, with noise (bubbles overshoot)
	local target = r.multiple * (e.regime == "boom" and U.rnd(0.9, 1.25) or U.rnd(0.9, 1.1))
	e.multiple = U.clamp(e.multiple + (target - e.multiple) * 0.35 + U.gauss(0, 0.25), 1.6, 22)
	e.wage_index = e.wage_index * (1 + r.wage / 4)
	e.it_index = e.it_index * (1 + r.it / 4)
	e.vc_index = U.clamp(e.vc_index + (r.vc - e.vc_index) * 0.4, 0.15, 1.8)
	-- technology waves: categories mature; every few years a new wave lifts one
	-- (0.5.3) Maturity is about growth, not size: a mature category is a vast, steady market (hundreds of
	-- billions of dollars of ERP and cloud work don't vanish because the hype has moved on). Demand holds
	-- near normal for most of a category's life, young ones run hot, and only the very mature dip a little.
	for id, c in pairs(e.cats) do
		c.maturity = U.clamp(c.maturity + 0.005, 0, 1)
		if c.wave > 0 then c.wave = c.wave - 1 end
		local hype = c.wave > 0 and 0.25 or 0
		local young = math.max(0, 0.35 - c.maturity) * 0.9
		local late = math.max(0, c.maturity - 0.85) * 1.2
		local base = 1.0 + young - late + (id == "security" and 0.08 or 0) + hype
		c.demand = U.clamp(c.demand + (base - c.demand) * 0.25 + U.gauss(0, 0.03), 0.35, 1.8)
	end
	if U.chance(0.06) then
		-- IT waves make the news; the other sectors have their own events (game/industry.lua)
		local ids = {}
		for _, c in ipairs(M.CATEGORIES) do table.insert(ids, c.id) end
		local id = U.pick(ids)
		local c = e.cats[id]
		c.wave = U.irnd(6, 12)
		c.maturity = math.max(0.1, c.maturity - 0.25)
		table.insert(heads, { t = "A new wave in " .. M.cat(id).name .. ": analysts call it the next big thing.", k = "info", big = true })
	end
	table.insert(e.history, { q = e.q, regime = e.regime, multiple = e.multiple })
	if #e.history > 40 then table.remove(e.history, 1) end
	return heads
end

-- demand multiplier for a category right now (regime x category wave)
function M.demand(e, cat)
	local c = e.cats[cat]
	return (c and c.demand or 1) * M.r(e).leads
end
-- market bar a product must keep up with (rises every quarter; faster in hot categories)
function M.bar(e, cat) local c = e.cats[cat]; return 30 + (c and c.maturity or 0.5) * 45 end
function M.interest(e) return M.r(e).rate + 0.035 end   -- bank lending rate for a small firm

function M.describe(e)
	local r = M.r(e)
	return {
		regime = r.name, multiple = e.multiple,
		vc = e.vc_index > 1.2 and "Frothy" or e.vc_index > 0.85 and "Open" or e.vc_index > 0.5 and "Cautious" or "Frozen",
		demand = r.it >= 0.12 and "Hot" or r.it >= 0.07 and "Healthy" or r.it >= 0.02 and "Soft" or "Shrinking",
		pay = r.delay >= 1.2 and "Very late" or r.delay >= 0.8 and "Late" or r.delay >= 0.5 and "Normal" or "Prompt",
		talent = r.attr >= 0.07 and "War for talent" or r.attr >= 0.05 and "Tight" or "Easy",
	}
end

return M
