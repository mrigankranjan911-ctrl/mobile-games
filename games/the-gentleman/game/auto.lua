-- A player who plays itself: used by the tests to prove the loop, and by the hidden "jump ahead" in Settings.
-- policy "good" closes the loop (asks the women who've risen); "townie" never asks them; "idle" does almost nothing.
local W = require("game.women")
local P = require("game.people")
local D = require("game.data")
local sim = require("game.sim")
local M = {}

local function want(S)     -- what the gates ahead need, nearest first
	local out = {}
	for _, id in ipairs(sim.living()) do
		local w = S.w[id]
		if w.rung < 5 then
			local fits = 0
			for _, c in ipairs(S.commissions) do if c.power == W.by_id[id].power and not c.by then fits = 1 end end
			out[#out + 1] = { id = id, need = sim.gate(id).need, n = w.rung + 1, key = fits * 60 + w.rung * 20 + w.p * 0.3 }
		end
	end
	table.sort(out, function(a, b) if a.key ~= b.key then return a.key > b.key end return a.id < b.id end)
	return out
end
local function shape(S, need, n)    -- fold and trade towards one gate
	for _ = 1, 12 do
		if sim.find(need, n) then return true end
		local did = false
		for i = 1, #S.cards do
			for j = i + 1, #S.cards do
				local a, b = S.cards[i], S.cards[j]
				if not did and a.tier < n and sim.can_fold(a, b) then sim.fold(a.id, b.id); did = true end
			end
		end
		if not did then
			for i = 1, #S.cards do
				for j = i + 1, #S.cards do
					local a, b = S.cards[i], S.cards[j]
					if not did and a.tier <= n and a.tier >= 2 and sim.can_trade(a, b) and a.power ~= need and b.power ~= need then sim.trade(a.id, b.id, need); did = true end
				end
			end
		end
		if not did then return false end
	end
end
function M.resolve(S)      -- answer every waiting scene
	while #S.queue > 0 do
		local q = table.remove(S.queue, 1)
		if q.k == "turn" and not S.w[q.id].turned then sim.take_turn(q.id, math.random(3))
		elseif q.k == "event" then
			local i = math.random(3)
			local e = sim.idx(D.EVENTS, q.id)
			if not e[i] or not sim.event_choose(q.id, i) then sim.event_choose(q.id, e[3] and 3 or 2) end
		elseif q.k == "pair" then sim.pair_choose(q.i, math.random(2))
		elseif q.k == "knows" then sim.apply(q.id, D.KNOWS.o[math.random(3)][3]) end
	end
end
function M.season(policy)
	local S = sim.state()
	M.resolve(S)
	local guard = 0
	local function gates()
		for _, g in ipairs(want(S)) do
			local w = S.w[g.id]
			if sim.at_gate(g.id) then
				if policy ~= "idle" then shape(S, g.need, g.n) end
				local c = sim.gate_cards(g.id)[1]
				if c then sim.open_gate(g.id, "clean", c.id)
				elseif sim.alone_odds(g.id) >= 50 then sim.open_gate(g.id, "alone")
				elseif (w.wait or 0) >= 3 and policy ~= "idle" and w.scars < 3 and S.notice < 70 then
					local x = sim.gate_cards(g.id, true)[1]
					if x then sim.open_gate(g.id, "crooked", x.id) end
				end
			end
		end
		for _, id in ipairs(sim.living()) do local ok, _, _, fits = sim.call_info(id); if ok and fits then sim.make_call(id) end end
	end
	gates()
	while S.moves > 0 and guard < 12 and not S.over do
		guard = guard + 1
		local moved = false
		-- a casual player spends a third of their moves on whatever looks nice
		if policy == "casual" and math.random() < 0.35 then
			local l = sim.living()
			local ways = { "listen", "dinner", "gift", "drink", "advise", "honest", "seduce" }
			if #l > 0 and math.random() < 0.6 then local id, h = l[math.random(#l)], ways[math.random(7)]; if h ~= "seduce" or sim.can_seduce(id) then sim.evening(id, h); moved = true end
			elseif #S.jobs > 0 then local j = S.jobs[math.random(#S.jobs)]; local w = sim.ways(P.by_id[j.id]); sim.do_job(j.id, w[math.random(#w)]); moved = true end
		end
		if not moved and S.notice >= 75 then sim.lie_low(); moved = true end
		-- spare big debts go into tripping Mrs Vane when she's ahead
		if policy == "good" and S.vane.prog > 100 * sim.delivered() + 110 then
			local n = #S.cards
			if n >= 7 then local c = sim.find("any", 2); if c then sim.trip_vane(c.id) end end
		end
		if not moved then
			for _, id in ipairs(sim.living()) do
				local w = S.w[id]
				local near = w.rung == 5 and not w.called
				if not moved and (w.r >= 38 or (near and w.d < 72 and w.o < 45) or (w.d < 30 and math.random() < 0.25)) then
					local how = next(W.by_id[id].likes); if how == "seduce" and not sim.can_seduce(id) then how = "dinner" end
					if near and w.r < 38 then if sim.find("any", 1) then sim.small_help(id, sim.find("any", 1).id) end end
					sim.evening(id, how); moved = true
				end
			end
		end
		if not moved and (policy == "good" or policy == "casual") then
			local best
			for _, id in ipairs(sim.living()) do
				local w = S.w[id]
				if sim.ask_info(id) and w.r < 45 and not (w.rung == 5 and not w.called) and (not best or w.rung > S.w[best].rung) then best = id end
			end
			if best and S.w[best].rung >= 2 then sim.ask(best); moved = true end
		end
		if not moved and policy ~= "idle" and #S.jobs > 0 then
			local needs = {}
			for i, g in ipairs(want(S)) do needs[g.need] = math.max(needs[g.need] or 0, 30 - i * 5) end
			local bj, bw, bs
			for _, j in ipairs(S.jobs) do
				local p = P.by_id[j.id]
				for _, way in ipairs(sim.ways(p)) do
					local s = sim.job_odds(p, way) + (needs[p.power] or 0) + j.tier * 25 - (way == "dirty" and 25 or way == "secret" and 8 or 0)
					if not bs or s > bs then bj, bw, bs = j.id, way, s end
				end
			end
			sim.do_job(bj, bw); moved = true
		end
		if not moved then break end
		gates()
	end
	if not S.over then sim.end_season() end
end
function M.run(policy, turns)
	local n = 0
	while not sim.state().over and n < (turns or 999) do M.season(policy); n = n + 1 end
	M.resolve(sim.state())
end
function M.devil(t)
	local d = { name = "Mr Vesper", temper = "gambler", vices = { drink = true, smoke = true }, home = "members", clothes = "suit", hat = "none", eyes = "ember", tell = "warm", companion = nil }
	for k, v in pairs(t or {}) do d[k] = v end
	return d
end
return M
