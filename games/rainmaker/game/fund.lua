-- Raising money: investors are worked like clients (intro, pitch, partner meeting, term sheet).
local U = require("game.util")
local D = require("game.data")
local E = require("game.econ")
local W = require("game.world")
local B = require("game.biz")
local M = {}
-- the game state module, required lazily (a plain require would be a cycle to the build tool)
local SIM_MOD = "game.sim"

local S
function M.bind(st) S = st end
local function sim() return require(SIM_MOD) end

M.STAGES = { "Intro", "Pitch", "Partner meeting", "Term sheet" }
-- what each round wants (run-rate revenue, lakh a year) and the lowest pre-money it will price at
M.NEED = { 0, 25, 800, 4000, 15000, 50000 }
M.FLOOR = { 400, 1500, 6000, 25000, 80000, 200000 }
-- typical round sizes (lakh)
M.SIZE = { { 25, 200 }, { 150, 800 }, { 800, 4000 }, { 3000, 15000 }, { 10000, 50000 }, { 30000, 200000 } }

-- The round a company of this size raises (0.5.0): a ₹1,600 Cr business doesn't go back to seed.
-- It's the next round up, or the round that fits the revenue and valuation, whichever is later.
function M.round_for_size()
	local co = S.co
	local rr, v = co.runrate or 0, co.valuation or 0
	local fit = 1
	for r = 2, 6 do
		if rr >= M.NEED[r] * 0.7 or v >= M.FLOOR[r] * 1.5 then fit = r end
	end
	return fit
end
function M.next_round() return math.min(6, math.max((S.co.round or 0) + 1, M.round_for_size())) end

-- how ready the company looks for its next round (0..1+)
function M.traction()
	local co = S.co
	local r = M.next_round()
	local rr = co.runrate or 0
	local launched = false
	for _, pr in ipairs(co.products) do if pr.live then launched = true end end
	if r == 1 then
		local p = S.player
		return U.clamp(0.4 + p.reputation / 80 + (p.ug_tier == "t1" and 0.2 or 0) + (p.mba == "t1" and 0.15 or 0) + (p.mba == "foreign" and 0.2 or 0)
			+ (launched and 0.3 or 0) + math.min(0.4, rr / 100), 0, 2)
	end
	local need = M.NEED[r]
	local t = rr / need + (launched and r <= 3 and 0.25 or 0)
	local h = co.history
	if #h >= 5 and h[#h - 4].rev > 0 then t = t + U.clamp(h[#h].rev / h[#h - 4].rev - 1.3, -0.4, 0.6) end
	return U.clamp(t, 0, 2.5)
end

function M.fits(inv)
	local r = M.next_round()
	return r >= inv.stage[1] and r <= inv.stage[2]
end

function M.raise_for(inv_i)
	for _, f in ipairs(S.co.raises or {}) do if f.inv == inv_i then return f end end
end
function M.start(inv_i)
	S.co.raises = S.co.raises or {}
	local f = M.raise_for(inv_i)
	if f then return f end
	local inv = S.investors[inv_i]
	if inv.passed and S.q - inv.passed < 4 then return nil, "They passed recently. Try again in " .. (4 - (S.q - inv.passed)) .. " quarters." end
	if not M.fits(inv) then
		local r = M.next_round()
		return nil, inv.name .. " doesn't do " .. D.ROUNDS[r] .. " rounds (" .. D.ROUNDS[inv.stage[1]] .. " to " .. D.ROUNDS[inv.stage[2]] .. ")."
	end
	local c = inv.contact and W.contact(inv.contact)
	f = { inv = inv_i, stage = 1, prog = 0, heat = c and U.clamp(30 + c.rel * 0.5, 30, 90) or 40, worked = S.q, round = M.next_round() }
	table.insert(S.co.raises, f)
	return f
end

local function need(f) return 50 * (1 + f.round * 0.3) end

-- a pitch meeting (one slot); bonus from where it happens
function M.pitch(f, bonus)
	local p = S.player
	local inv = S.investors[f.inv]
	local c = inv.contact and W.contact(inv.contact)
	local pts = 25 + p.charisma * 0.3 + p.skills.finance * 0.25 + (c and c.rel * 0.2 or 0) + M.traction() * 20 + (bonus or 0)
	if c then W.touch(c, 7) end
	f.heat = U.clamp(f.heat + 10, 0, 100)
	f.worked = S.q
	f.prog = f.prog + pts
	local msg
	while f.prog >= need(f) and f.stage < 4 do
		f.prog = f.prog - need(f)
		if f.stage == 3 then
			-- the partner meeting decides it
			local interest = U.clamp((0.2 + 0.45 * M.traction()) * S.econ.vc_index + (c and c.rel / 400 or 0), 0.03, 0.92)
			if not M.fits(inv) then interest = interest * 0.35 end
			if U.chance(interest) then
				f.stage = 4
				M.term_sheet(f)
				msg = "term sheet"
			else
				for i, o in ipairs(S.co.raises) do if o == f then table.remove(S.co.raises, i) break end end
				inv.passed = S.q
				if c then W.touch(c, -3) end
				return "passed", pts
			end
		else
			f.stage = f.stage + 1
			msg = M.STAGES[f.stage]
		end
	end
	return msg, pts
end

function M.term_sheet(f)
	local inv = S.investors[f.inv]
	local v = B.valuation()
	local pre = math.max(v * U.rnd(0.9, 1.25), M.FLOOR[f.round] * U.rnd(0.8, 1.3) * (0.7 + S.econ.vc_index * 0.3))
	local sz = M.SIZE[f.round]
	local amt = U.clamp(pre * U.rnd(0.18, 0.3), sz[1], sz[2])
	amt = U.clamp(amt, inv.cheque[1], math.max(inv.cheque[1], inv.cheque[2]))
	amt = math.min(amt, pre * 0.45)
	f.ts = { pre = U.round(pre, 0), amount = U.round(amt, 0) }
	sim().toast(inv.name .. " sent a term sheet: " .. U.money(amt) .. " at " .. U.money(pre) .. " pre-money.", "good")
end

-- the founder's answer to a term sheet: accept | counter | decline
function M.answer(f, choice)
	local inv = S.investors[f.inv]
	if choice == "decline" then
		for i, o in ipairs(S.co.raises) do if o == f then table.remove(S.co.raises, i) break end end
		return "You turned " .. inv.name .. " down."
	elseif choice == "counter" then
		if U.chance(0.5 * S.econ.vc_index) then
			f.ts.pre = U.round(f.ts.pre * 1.15, 0)
			f.countered = true
			return inv.name .. " agreed to " .. U.money(f.ts.pre) .. " pre-money."
		end
		for i, o in ipairs(S.co.raises) do if o == f then table.remove(S.co.raises, i) break end end
		inv.passed = S.q
		return inv.name .. " walked away."
	else
		f.signed = true
		return "Signed. The money lands at the end of the quarter, after due diligence."
	end
end

-- quarter end: signed rounds close; neglected processes cool off
function M.quarter_end(rep)
	local co = S.co
	for i = #(co.raises or {}), 1, -1 do
		local f = co.raises[i]
		local inv = S.investors[f.inv]
		if f.signed then
			-- diligence: a messy book costs you
			local _, overdue = B.receivables()
			local cut = 1
			if overdue > (co.runrate or 0) * 0.15 and overdue > 20 then cut = 0.9; rep.diligence = "Diligence flagged your overdue receivables: the valuation was cut 10%." end
			local pre = f.ts.pre * cut
			local post = pre + f.ts.amount
			local keep = pre / post
			for _, h in ipairs(co.cap) do h.pct = h.pct * keep end
			table.insert(co.cap, { name = inv.name, pct = f.ts.amount / post, round = D.ROUNDS[f.round] })
			co.founder_pct = co.cap[1].pct
			co.cash = co.cash + f.ts.amount
			co.mis.funding = co.mis.funding + f.ts.amount
			co.round = f.round
			co.secondary_done = false
			co.last_post = post
			co.valuation = math.max(co.valuation or 0, post)
			table.remove(co.raises, i)
			rep.raised = { inv = inv.name, amount = f.ts.amount, post = post, round = D.ROUNDS[f.round] }
			W.news(co.name .. " raises " .. U.money(f.ts.amount) .. " (" .. D.ROUNDS[f.round] .. ") from " .. inv.name .. " at a " .. U.money(post) .. " valuation.", "good")
			local s = sim()
			s.milestone("first_round")
			if f.round >= 3 then s.milestone("series_a") end
			if f.round >= 4 then s.milestone("series_b") end
			if f.round >= 5 then s.milestone("series_c") end
		elseif f.stage < 4 then
			if f.worked < S.q then f.heat = f.heat - 18 end
			if f.heat <= 0 then table.remove(co.raises, i); rep.inv_cold = (rep.inv_cold or 0) + 1 end
		else
			-- an unanswered term sheet expires after a quarter
			f.ts_age = (f.ts_age or 0) + 1
			if f.ts_age >= 2 then table.remove(co.raises, i); rep.ts_expired = inv.name end
		end
	end
end

return M
