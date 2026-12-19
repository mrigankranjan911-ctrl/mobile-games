-- Your own startup (1.7, owner: "keep it simple: valuation and salary; effort grows revenue, revenue grows
-- valuation; sell it and go back to work, or start another").
-- Work slots still earn work points. A startup needs one more point a season than a job to stand still,
-- pays a founder's salary, costs stress, and can make you very rich on paper, then in cash when you sell.
local sim = require("game.sim")
local M = {}
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function rnd(a, b) return math.random(a, b) end
local CR = 10000000

M.SECTORS = {
	{ id = "saas", name = "B2B software", mult = 10, growth = 0.05, risk = 0.22, line = "Software companies pay for, every month." },
	{ id = "d2c", name = "A D2C brand", mult = 3, growth = 0.08, risk = 0.25, line = "Instagram ads, a warehouse in Manesar, and hope." },
	{ id = "fintech", name = "Fintech", mult = 8, growth = 0.06, risk = 0.3, line = "Payments, loans, a compliance officer who never sleeps." },
	{ id = "edtech", name = "Edtech", mult = 6, growth = 0.06, risk = 0.28, line = "Parents will pay anything for marks." },
	{ id = "ai", name = "An AI company", mult = 14, growth = 0.05, risk = 0.38, line = "Everyone wants it, nobody knows what it's worth." },
	{ id = "kitchen", name = "Cloud kitchens", mult = 2.5, growth = 0.09, risk = 0.2, line = "Biryani at scale. Margins thin as a roomali roti." },
}
M.BY = {}
for _, x in ipairs(M.SECTORS) do M.BY[x.id] = x end
M.COST = 1000000            -- what you put in from your savings
M.SEED_VAL = 1 * CR         -- what it's worth on day one, on paper
M.NAMES = { "Kaafi", "Jugaad Labs", "Chai Point Zero", "Dhanda", "Bas Karo", "Seedhi Baat", "Tez", "Kal Tak", "Paisa Vasool", "Theek Hai" }
M.ROUNDS = {
	{ at = 10 * CR, keep = 0.8, salary = 1500000, name = "Series A" },
	{ at = 50 * CR, keep = 0.85, salary = 3000000, name = "Series B" },
	{ at = 250 * CR, keep = 0.88, salary = 6000000, name = "Series C" },
}

function M.co() return st().player.startup end
function M.active() return st().player.startup ~= nil end
function M.stake() local c = M.co(); return c and c.equity * c.val or 0 end
function M.title() local c = M.co(); return c and ("Founder and CEO, " .. c.name) or nil end

function M.can_found()
	local p = st().player
	if p.startup then return false, "You already run one." end
	if p.money < M.COST then return false, "You need " .. sim.money(M.COST) .. " of your own to start." end
	return true
end
function M.found(sector)
	local p = st().player
	local ok, why = M.can_found()
	if not ok then return false, why end
	local sc = M.BY[sector]
	p.money = p.money - M.COST
	p.corp = p.corp or { rung = p.rung, tenure = p.tenure }
	local used = {}
	for _, c in ipairs(p.past_cos or {}) do used[c.name] = true end
	local name
	for _ = 1, 20 do name = M.NAMES[math.random(#M.NAMES)]; if not used[name] then break end end
	p.startup = { name = name, sector = sector, equity = 1, val = M.SEED_VAL, rev = 0, salary = 600000, round = 0,
		since = sim.sidx(), bad = 0, peak = M.SEED_VAL, hist = {} }
	sim.log("You quit your job and started " .. name .. ": " .. sc.name:lower() .. ".")
	sim.gain("fame", 2)
	return true, "You've quit. " .. name .. " is real now: " .. sc.line .. " " .. sim.money(M.COST) .. " of your savings is in it. Your salary is " .. sim.money(600000) .. " a year."
end

-- the season: effort grows revenue; revenue (and hype) sets the valuation
function M.season(report)
	local p = st().player
	local c = p.startup
	if not c then return end
	local sc = M.BY[c.sector]
	local effort = p.perf or 0
	local skill = ((p.stats.intel - 50) + (p.stats.charisma - 50)) / 1000
	local luck = (math.random() * 2 - 1) * sc.risk
	local g
	if c.rev <= 0 then
		g = 0
		if effort >= 3 then c.rev = 200000 * (1 + effort / 8) * (sc.mult >= 8 and 0.8 or 1.2) end
	else
		-- effort helps, with diminishing returns: 4 points a season stands still, 8 is a lot, 12 isn't 3x
		local e = math.min(effort, 14)
		g = sc.growth + (math.sqrt(e) - 2) * 0.1 + skill + luck
		if effort < 3 then g = math.min(g, -0.15) end
		-- the market: now and then a shock, now and then a windfall
		local r = math.random()
		if r < 0.05 then g = g - 0.4; table.insert(report, c.name .. ": a big client walked, or the market turned. A brutal season.")
		elseif r < 0.09 then g = g + 0.5; table.insert(report, c.name .. ": a deal you'd given up on came through.") end
		c.rev = math.max(50000, c.rev * (1 + g))
	end
	local hype = 1 + p.stats.fame / 200
	-- the idea alone is worth something, for a while
	local young = c.round == 0 and sim.sidx() - c.since < 6
	local val = math.max(c.rev * 4 * sc.mult * hype, young and M.SEED_VAL * 0.6 or 0)
	c.idle = effort < 3 and (c.idle or 0) + 1 or 0
	local before = c.val
	c.val = math.floor(val)
	c.peak = math.max(c.peak, c.val)
	table.insert(c.hist, c.val)
	while #c.hist > 12 do table.remove(c.hist, 1) end
	-- the work rating, founder-style: one point more than a job to stand still
	local verdict = effort >= 7 and "a great season" or (effort >= 5 and "a good season" or (effort >= 4 and "treading water" or "slipping"))
	table.insert(report, c.name .. ": " .. verdict .. ". Revenue " .. sim.money(c.rev) .. " a season; valued at " .. sim.money(c.val) .. " (your " .. math.floor(c.equity * 100 + 0.5) .. "%: " .. sim.money(M.stake()) .. ").")
	-- founders don't sleep
	sim.gain("stress", 5)
	-- funding rounds as the valuation crosses each line
	local nxt = M.ROUNDS[c.round + 1]
	if nxt and c.val >= nxt.at then
		c.round = c.round + 1
		c.equity = c.equity * nxt.keep
		c.salary = nxt.salary
		sim.gain("fame", 5); sim.gain("rep", 2)
		sim.log(c.name .. " raised its " .. nxt.name .. ".")
		table.insert(report, c.name .. " raised its " .. nxt.name .. ". You own " .. math.floor(c.equity * 100 + 0.5) .. "% now, and pay yourself " .. sim.money(c.salary) .. " a year.")
	end
	-- running out of road
	if c.val < before then c.bad = c.bad + 1 else c.bad = 0 end
	if (c.bad >= 2 and c.val < 0.8 * M.SEED_VAL and math.random() < 0.35) or (c.idle >= 3 and math.random() < 0.5) then
		table.insert(report, c.name .. " ran out of money. You shut it down. Back to a job.")
		sim.log(c.name .. " shut down.")
		sim.gain("stress", 10); sim.gain("rep", -3)
		M.close(0)
	end
end

-- what a buyer would pay for your share today (they haggle; a hot company sells closer to its value)
function M.offer()
	local c = M.co()
	if not c then return 0 end
	local k = c.bad == 0 and 0.9 or 0.7
	return math.floor(c.equity * c.val * k)
end
function M.close(cash)
	local p = st().player
	local c = p.startup
	if not c then return end
	p.money = p.money + (cash or 0)
	p.past_cos = p.past_cos or {}
	table.insert(p.past_cos, { name = c.name, sector = c.sector, sold = cash or 0, peak = c.peak, seasons = sim.sidx() - c.since })
	p.startup = nil
	local back = p.corp and p.corp.rung or p.rung
	-- a real exit makes you hireable a level up
	if (cash or 0) >= 10 * CR then back = math.min(10, back + 1) end
	p.rung, p.tenure, p.corp = back, 0, nil
end
function M.sell(then_what)
	local c = M.co()
	if not c then return false, "" end
	local cash = M.offer()
	local name = c.name
	M.close(cash)
	sim.gain("stress", -15); sim.gain("fame", cash >= 10 * CR and 6 or 2)
	sim.log("You sold your stake in " .. name .. " for " .. sim.money(cash) .. ".")
	local line = "You sold your stake in " .. name .. " for " .. sim.money(cash) .. "."
	if then_what == "again" then
		local ok, t = M.found(c.sector)
		return true, line .. "\n\n" .. (t or "")
	end
	return true, line .. " You're back in a job: " .. sim.title() .. "."
end

sim.on_startup = M.season
return M
