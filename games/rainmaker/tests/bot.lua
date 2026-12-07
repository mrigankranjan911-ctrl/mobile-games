-- Headless career bot: plays whole careers with simple sensible rules and prints the economics.
-- Usage: lua5.1 tests/bot.lua <game dir> [runs] [quarters] [style]
local dir, runs, quarters, style = arg[1] or ".", tonumber(arg[2] or 20), tonumber(arg[3] or 40), arg[4] or "mixed"
package.path = dir .. "/?.lua;" .. package.path
local sim = require("game.sim")
local A = require("game.actions")
local B = require("game.biz")
local F = require("game.fund")
local W = require("game.world")
local D = require("game.data")
CSM_ON = os.getenv("NO_CSM") == nil
local U = require("game.util")

local function act(id, target)
	local a = A.get(id)
	local ok, why = A.available(a)
	if not ok then return nil, why end
	if a.target and not target then
		local t = A.targets(a)
		if #t == 0 then return nil, "no target" end
		target = t[1].value
	end
	local r = A.run(a, target)
	if r.hire then
		local s = sim.state()
		table.sort(r.hire, function(x, y) return x.talent / x.salary > y.talent / y.salary end)
		B.hire(r.hire[1])
	end
	return r
end

local agg = { folded = 0, founded = 0, rev = {}, val = {}, rounds = {}, cash_min = {}, staff = {}, titles = {}, contracts = {}, quit_q = {}, profit_q = 0, levels = {}, nw = {} }
for run = 1, runs do
	local bg = { school = U.pick({ "govt", "private", "elite" }), ug = U.pick({ "btech", "bcom", "bba", "bsc", "ba" }),
		ug_tier = U.pick({ "t1", "t2", "t3", "foreign" }), mba = U.pick({ "none", "none", "t2", "t1", "foreign" }), seed = run * 7919 }
	sim.new_game(bg)
	local s = sim.state()
	local quit_at = ({ 8, 10, 12, 16, 20 })[run % 5 + 1]
	local kind = style == "mixed" and (run % 2 == 0 and "services" or "product") or style
	local min_cash = 1e9
	for q = 1, quarters do
		if s.phase == "job" then
			for i = 1, 5 do
				local id = ({ "deliver", "sell_corp", "deliver", "manage_up", "initiative" })[i]
				if i == 5 and s.player.stress > 60 then id = "rest" end
				if i == 4 and q % 3 == 0 then id = "event" end
				if not act(id) then act("visit_account") end
			end
			if q >= quit_at and s.player.savings >= 8 then
				local oid = kind == "services" and U.pick({ "svc_data", "svc_cloud", "svc_ai", "svc_sec" }) or U.pick({ "prd_ai", "prd_data", "prd_sec", "prd_cloud" })
				sim.found("Botco" .. run, oid, s.player.savings * 0.9, 0)
				agg.founded = agg.founded + 1
				table.insert(agg.quit_q, q)
				table.insert(agg.titles, s.corp.title)
			end
		elseif sim.founder() then
			local co = s.co
			-- hiring rules
			local monthly = B.payroll_year() / 12
			local runway = co.cash / math.max(1, monthly + 1)
			if co.cash < monthly * 2 and B.credit_limit() > co.loan then B.borrow(monthly * 3) end
			if co.cash > monthly * 12 and co.loan > 0 then B.repay(co.loan) end
			if B.delivery_need() > B.delivery_capacity() + 0.5 and runway > 5 then act("interview", "eng") end
			if #co.products > 0 and not co.products[1].live and #B.staff_of("eng") < 2 and runway > 8 then act("interview", "eng") end
			if #co.contracts >= 1 and #B.staff_of("sales") < 1 + math.floor((co.runrate or 0) / 150) and runway > 6 then act("interview", "sales") end
			if #co.staff >= 15 and #B.staff_of("fin") == 0 and runway > 6 then act("interview", "fin") end
			local book = 0
			for _, k in ipairs(co.contracts) do book = book + B.acv(k) end
			if CSM_ON and book > (#B.staff_of("csm") + 0.6) * D.CSM_BOOK * 0.5 and runway > 6 then act("interview", "csm") end
			for _, s in ipairs(co.staff) do if s.notice and not s.countered and s.talent > 60 then B.retain(s, "counter") end end
			if #co.staff >= 12 and #B.staff_of("mkt") < math.floor(#co.staff / 15) and runway > 8 then act("interview", "mkt") end
			if #co.staff + 1 > B.seats() and co.office < #D.OFFICES and runway > 6 then co.office = co.office + 1 end
			-- negotiate anything ready
			for i = #co.deals, 1, -1 do
				local d = co.deals[i]
				if d and d.ready then B.close(d, 0, co.cash < 20 and "advance" or "theirs") end
			end
			-- term sheets
			for _, f in ipairs(co.raises or {}) do if f.stage == 4 and not f.signed then F.answer(f, "accept") end end
			-- the five slots
			local guard, worked, built = 0, 0, 0
			while sim.slots_left() > 0 and guard < 14 do
				guard = guard + 1
				local done = false
				local pr = co.products[1]
				if pr and not pr.live and built < 3 then done = act("build", pr) ~= nil; built = built + 1 end
				if not done and #B.overdue_by_client() > 0 and co.cash < 15 then done = act("chase") ~= nil end
				if not done and runway < 6 and (co.round or 0) < 6 and guard <= 2 then
					for _, c in ipairs(A.contacts(function(c) return c.kind == "investor" end)) do
						local f = F.raise_for(c.inv)
						local inv = s.investors[c.inv]
						if F.fits(inv) and not (f and f.stage == 4) and not (inv.passed and s.q - inv.passed < 4) then done = act("pitch_vc", c) ~= nil; break end
					end
				end
				if not done and worked < 3 then
					local best
					for _, d in ipairs(co.deals) do if not d.ready and (not best or d.stage * 100 + d.heat > best.stage * 100 + best.heat) then best = d end end
					if best then done = act("work_deal", best) ~= nil; worked = worked + 1 end
				end
				if not done and #co.deals < 6 then done = act("prospect") ~= nil end
				if not done and B.delivery_need() > B.delivery_capacity() then done = act("client_work") ~= nil end
				if not done and #co.contracts > 0 and guard % 2 == 0 then done = act("visit_client") ~= nil end
				if not done and s.player.stress > 70 then done = act("rest") ~= nil end
				if not done then done = act("event") ~= nil or act("rest") ~= nil end
			end
			min_cash = math.min(min_cash, co.cash)
		elseif s.phase == "between" then
			sim.rejoin()
		end
		local rep = sim.end_quarter()
		if rep.mis and rep.mis.ebt and rep.mis.ebt > 0 and rep.mis.rev > 0 then agg.profit_q = agg.profit_q + 1 end
		if rep.fold then agg.folded = agg.folded + 1 end
	end
	if s.co then
		table.insert(agg.rev, s.co.runrate or 0)
		table.insert(agg.val, s.co.folded and 0 or s.co.valuation)
		table.insert(agg.rounds, s.co.round or 0)
		table.insert(agg.cash_min, min_cash)
		table.insert(agg.staff, #s.co.staff)
		table.insert(agg.contracts, s.co.counts.contracts)
		agg.leads = (agg.leads or 0) + s.co.counts.leads; agg.won = (agg.won or 0) + s.co.counts.contracts
		agg.lost = (agg.lost or 0) + s.co.counts.lost; agg.cold = (agg.cold or 0) + s.co.counts.cold
		for _, k in ipairs({ "renew_csm", "walk_csm", "renew_alone", "walk_alone" }) do agg[k] = (agg[k] or 0) + (s.co.counts[k] or 0) end
	end
	table.insert(agg.levels, s.player.level)
	table.insert(agg.nw, sim.net_worth())
	io.write(string.format("run %2d %-8s %-7s %-4s %-7s title %d  co=%-8s run-rate %9s  val %10s  round %d  staff %3d  contracts %3d  cash %9s  lvl %2d  econ %s\n",
		run, bg.ug, bg.ug_tier, bg.mba, kind, s.corp.title, s.co and (s.co.folded and "FOLDED" or "alive") or "-",
		s.co and U.money(s.co.runrate or 0) or "-", s.co and U.money(s.co.valuation or 0) or "-", s.co and s.co.round or 0,
		s.co and #s.co.staff or 0, s.co and s.co.counts.contracts or 0, s.co and U.money(s.co.cash) or "-", s.player.level, s.econ.regime))
end
local function pct(a, b) return (agg[a] or 0) / math.max(1, (agg[a] or 0) + (agg[b] or 0)) * 100 end
print(string.format("renewals: with a CSM %.0f%% of %d, without %.0f%% of %d", pct("renew_csm", "walk_csm"), (agg.renew_csm or 0) + (agg.walk_csm or 0),
	pct("renew_alone", "walk_alone"), (agg.renew_alone or 0) + (agg.walk_alone or 0)))
print(string.format("deals: leads %d, won %d, lost %d, went cold %d", agg.leads or 0, agg.won or 0, agg.lost or 0, agg.cold or 0))
local function med(t) table.sort(t); return t[math.max(1, math.floor(#t / 2 + 0.5))] or 0 end
print(string.format("founded %d, folded %d; median run-rate %s, median valuation %s, median rounds %d, median staff %d, median contracts %d, profitable quarters %d, median level %d, median net worth %s",
	agg.founded, agg.folded, U.money(med(agg.rev)), U.money(med(agg.val)), med(agg.rounds), med(agg.staff), med(agg.contracts), agg.profit_q, med(agg.levels), U.money(med(agg.nw))))
