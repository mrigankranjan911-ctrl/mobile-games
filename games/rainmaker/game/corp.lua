-- Your corporate career at Saptarishi Infotech: performance, appraisals, promotions, office politics.
local U = require("game.util")
local D = require("game.data")
local N = require("game.names")
local W = require("game.world")
local M = {}
-- the game state module, required lazily (a plain require would be a cycle to the build tool)
local SIM_MOD = "game.sim"

local S
function M.bind(st) S = st end

function M.new(title, salary_mult)
	local t = D.TITLES[title]
	local bsex = U.chance(0.2) and "f" or "m"
	local bpt, bname = W.face("firm_senior", bsex)
	local rpt, rname = W.face("firm_junior", "m")
	S.corp = {
		title = title, tq = 0, salary = t.salary * salary_mult, perf = 0, year = {}, vis = 10, deal_credit = 0,
		boss = { name = bname, sex = bsex, opinion = 45, title = D.TITLES[math.min(#D.TITLES - 1, title + 2)].name, pt = bpt },
		rival = { name = rname, title = title, score = 0, pt = rpt },
		ratings = {}, active = true,
	}
end

function M.title_name(t) return D.TITLES[t or S.corp.title].name end

-- quarter-end: score the quarter; at Q4 (Jan-Mar) the annual appraisal
function M.quarter_end(rep)
	local c = S.corp
	local p = S.player
	c.tq = c.tq + 1
	-- a normal quarter is about 6 points of work; stress drags it down
	local q = c.perf
	if p.stress > 75 then q = q * 0.85 end
	table.insert(c.year, q)
	rep.corp = { perf = q, expected = D.PERF_TARGET }
	c.perf = 0
	-- the rival keeps climbing on his own
	c.rival.score = c.rival.score + U.rnd(3.5, 7.5)
	-- savings: salary after tax, minus living costs
	local gross = c.salary / 4
	local tax = gross * U.clamp(0.05 + c.salary / 450, 0.05, 0.32)
	local living = 0.9 + 0.2 * gross
	p.savings = p.savings + gross - tax - living
	rep.pay = { gross = gross, tax = tax, living = living }
	if S.q % 4 == 3 then M.appraisal(rep) end
end

local BONUS = { 0, 0.04, 0.1, 0.18, 0.3 }
local RATING = { "Needs improvement", "Below expectations", "Meets expectations", "Exceeds expectations", "Outstanding" }
function M.appraisal(rep)
	local c = S.corp
	local avg = U.sum(c.year, function(v) return v end) / math.max(1, #c.year)
	-- D.PERF_TARGET a quarter meets expectations; the boss's opinion tilts it
	local score = avg / D.PERF_TARGET * 3 + (c.boss.opinion - 50) / 40
	local rating = U.clamp(math.floor(score + 0.5), 1, 5)
	c.year = {}
	table.insert(c.ratings, rating)
	local bonus = c.salary * BONUS[rating] * (1 + (c.title - 1) * 0.12)
	S.player.savings = S.player.savings + bonus * 0.7
	local a = { rating = rating, text = RATING[rating], bonus = bonus, raise = 0 }
	-- a raise either way, a promotion if you've earned it
	local raise = ({ 0, 0.03, 0.08, 0.12, 0.16 })[rating] * S.econ.wage_index ^ 0.2
	local t = D.TITLES[c.title]
	local need_boss = 48 + c.title * 3
	local need_vis = c.title >= 5 and 40 + (c.title - 5) * 12 or 0
	local need_deals = c.title >= 4 and ({ 0, 0, 0, 150, 400, 900, 2000, 4000 })[c.title] or 0
	local eligible = c.tq >= t.min_q and c.title < #D.TITLES
	local promo = eligible and rating >= 4 and c.boss.opinion >= need_boss and c.vis >= need_vis and c.deal_credit >= need_deals
	if eligible and rating == 3 and c.boss.opinion >= need_boss + 25 and c.vis >= need_vis and c.deal_credit >= need_deals and U.chance(0.4) then promo = true end
	a.needs = { tenure = t.min_q, boss = need_boss, vis = need_vis, deals = need_deals, eligible = eligible }
	if promo then
		c.title = c.title + 1
		c.tq = 0
		local nt = D.TITLES[c.title]
		c.salary = math.max(c.salary * (1 + raise + 0.15), nt.salary * (0.9 + S.player.salary_mult * 0.1))
		c.deal_credit = 0
		c.boss.opinion = U.clamp(c.boss.opinion - 10, 20, 100)
		a.promo = nt.name
		rep.milestones = rep.milestones or {}
		M.on_promotion(rep)
	else
		c.salary = c.salary * (1 + raise)
	end
	a.raise = raise
	-- the rival's appraisal
	if c.rival.title < #D.TITLES - 1 and c.rival.score >= 20 + c.rival.title * 6 then
		c.rival.title = c.rival.title + 1
		c.rival.score = 0
		if c.rival.title > c.title then a.rival = c.rival.name .. " was promoted to " .. D.TITLES[c.rival.title].name .. ", above you." end
	end
	rep.appraisal = a
end

function M.on_promotion(rep)
	local t = S.corp.title
	local sim = require(SIM_MOD)
	sim.milestone("promo_1")
	if t >= 3 then sim.milestone("title_manager") end
	if t >= 5 then sim.milestone("title_director") end
	if t >= 6 then sim.milestone("title_vp") end
	if t >= 8 then sim.milestone("title_cxo") end
	if t >= 9 then sim.milestone("title_ceo") end
end

-- work actions (each is one slot); return a result line
function M.deliver()
	local p, c = S.player, S.corp
	local pts = 1.6 + p.skills.product / 30 + (c.title >= 3 and p.skills.people / 60 or 0)
	c.perf = c.perf + pts
	p.skills.product = math.min(100, p.skills.product + 0.8)
	return pts
end
function M.sell()
	local p, c = S.player, S.corp
	local pts = 1.2 + p.skills.sales / 30 + p.charisma / 80
	c.perf = c.perf + pts
	local credit = (5 + c.title ^ 2 * 6) * U.rnd(0.6, 1.5) * (1 + p.skills.sales / 100)
	c.deal_credit = c.deal_credit + credit
	p.skills.sales = math.min(100, p.skills.sales + 0.8)
	return pts, credit
end
function M.manage_up()
	local p, c = S.player, S.corp
	local d = 6 + p.charisma / 12 + p.skills.people / 20
	c.boss.opinion = U.clamp(c.boss.opinion + d, 0, 100)
	c.perf = c.perf + 0.4
	return d
end
function M.initiative()
	local p, c = S.player, S.corp
	local d = 8 + p.skills.marketing / 15 + p.skills.people / 15
	c.vis = U.clamp(c.vis + d, 0, 100)
	c.perf = c.perf + 1.2
	p.skills.people = math.min(100, p.skills.people + 1)
	return d
end

return M
