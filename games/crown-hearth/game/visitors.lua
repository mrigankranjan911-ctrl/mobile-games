-- The rotating cast (1.3.1). Some people live in town for good - the barkeep, the guildmaster, the
-- priestess, the nobility. Others come for a season or two and go home: traders, farm wives, fishwives,
-- players, pilgrims, from the north, the south, the far isles, the fae hills and the elven woods.
-- The more trade your seat has, the more of them come. Win one's heart (or ask her to stay) and she
-- stays for good; part as friends and she may come back another year.
local VD = require("game.visitors_data")
local CT = require("game.cities")

local M = {}
local S, SIM, PV, RG

function M.bind(s, sim, pv, rg) S, SIM, PV, RG = s, sim, pv, rg end

M.DATA = VD
local by_p = {}
for _, v in ipairs(VD.LIST) do by_p[v.p] = v end
M.BY_P = by_p

local function chance(p) return math.random() < p end

-- how many visitors your seat draws at once
function M.slots(city)
	if city == "vale" then return 0 end   -- a small town keeps its own cast
	if city == "east" then
		if not (PV and PV.active and PV.active()) then return 2 end
		local n = 1 + PV.stage("hub") + ((PV.stage("bridge") >= 2) and 1 or 0) + ((PV.stage("roads") >= 3) and 1 or 0)
		return math.min(7, n)
	end
	if city == "capital" then
		local n = 4
		if S.realm and S.realm.reign and RG and RG.G and RG.G() then
			n = n + RG.ships() + math.floor(RG.trade_bonus() * 10 / 3) + require("game.hcbuild").visitor_bonus()
		end
		return math.min(14, n)
	end
	return 0
end

-- tied to you: she will not go home
function M.bound(n)
	if n.status == "spouse" or n.status == "lover" or n.concubine or n.pregnant or n.moved_by_player or n.role == "steward" then return true end
	for _, cid in ipairs(n.children or {}) do
		local c = S.npcs[cid]
		if c and c.parents then for _, pid in ipairs(c.parents) do if pid == "P" then return true end end end
	end
	return false
end

function M.is_visitor(n) return n.visitor ~= nil end
function M.away(n) return n.visitor ~= nil and n.city == "away" end

local function settle(n, why)
	n.visitor = nil; n.stay_left = nil; n.settled = true; n.circuit = nil
	return why
end

-- a visitor arrives (first time or back again)
local function arrive(city, n, def)
	local back = n ~= nil
	if not n then
		n = SIM.new_npc(def)
		n.visitor = def.from
	end
	n.city = city
	n.stay_left = math.random(1, 2)
	n.away_since = nil
	local where = CT.name(city)
	if back and n.met then
		SIM.log(n.first .. " is back in " .. where .. " for the season" .. (n.affection >= 30 and ", and asks after you." or "."), n.affection >= 30 and "love" or "info")
	else
		SIM.log("New in " .. where .. ": " .. n.first .. ", " .. string.lower(n.prof:sub(1, 1)) .. n.prof:sub(2) .. " from " .. (n.visitor or "afar") .. ".", "info")
	end
	return n
end

-- the turn of a season: some go home, others come
function M.tick(extra)
	if not S or not S.npcs then return end
	-- 1. departures
	for _, n in ipairs(S.npcs) do
		if n.visitor and n.alive and n.circuit then
			M.travel(n)
		elseif n.visitor and n.alive and n.city ~= "away" then
			n.stay_left = (n.stay_left or 1) - 1
			if n.stay_left <= 0 then
				if M.bound(n) then
					local from = n.visitor
					settle(n)
					SIM.log(n.first .. " was meant to go home to " .. from .. " this season. She stays in " .. CT.name(n.city) .. " - for you.", "love")
				else
					local from = n.visitor
					n.city = "away"; n.away_since = S.week
					if n.met then
						SIM.log(n.first .. " has gone home to " .. from .. (n.affection >= 30 and (". " .. (n.sex == "f" and "She" or "He") .. " says " .. (n.sex == "f" and "she" or "he") .. "'ll be back.") or "."), n.affection >= 30 and "love" or "info")
					end
				end
			end
		end
	end
	-- 2. arrivals at your seat
	local city = SIM.seat()
	local want = M.slots(city)
	if want > 0 then want = want + (extra or 0) end
	local here = 0
	for _, n in ipairs(S.npcs) do if n.visitor and n.alive and n.city == city and not n.circuit then here = here + 1 end end
	local made = {}
	for _, n in ipairs(S.npcs) do if n.p then made[n.p] = true end end
	local arrivals = 0
	while here < want and arrivals < 3 do
		local pool, tot = {}, 0
		local function add(w, n, def) table.insert(pool, { w = w, n = n, def = def }); tot = tot + w end
		for _, n in ipairs(S.npcs) do
			if n.visitor and n.alive and not n.circuit and n.city == "away" and S.week - (n.away_since or 0) >= 26 then
				add((n.met and n.affection >= 25) and 4 or 1, n)
			end
		end
		for _, def in ipairs(VD.LIST) do
			if not def.pending and not made[def.p] and not VD.CIRCUITS[def.p] then add(2, nil, def) end
		end
		if tot == 0 then break end
		local r = math.random() * tot
		local pick
		for _, e in ipairs(pool) do r = r - e.w; if r <= 0 then pick = e; break end end
		pick = pick or pool[#pool]
		local n = arrive(city, pick.n, pick.def)
		made[n.p] = true
		here = here + 1; arrivals = arrivals + 1
	end
end

-- 1.3.1 migration: the travelling cast members become visitors (unless they're already yours)
function M.migrate()
	for _, n in ipairs(S.npcs) do
		local cv = n.p and VD.CAST_VISITORS[n.p]
		if cv and not n.settled and n.visitor == nil and not n.visitor_done then
			n.visitor_done = true
			if not M.bound(n) and n.alive then
				n.visitor = cv.from
				n.stay_left = math.random(1, 2)
			end
		end
	end
	-- art pack v10 is in: the first caravan of new faces arrives at once (a little over the usual number)
	if (S.visitors_v or 0) < 2 then
		S.visitors_v = 2
		M.tick_arrivals_only(2)
	end
	-- 1.3.3: Thornmere keeps its own cast; the travellers take to the roads
	if (S.visitors_v or 0) < 3 then
		S.visitors_v = 3
		for _, n in ipairs(S.npcs) do
			if n.p and VD.SETTLED_AGAIN[n.p] and n.visitor then
				n.visitor = nil; n.stay_left = nil; n.away_since = nil
				if n.city == "away" or not n.city then n.city = "vale" end
			elseif n.visitor and n.city == "vale" then
				if M.bound(n) then settle(n) else n.city = "away"; n.away_since = S.week - 26 end
			end
		end
	end
	M.start_travellers()
end

-- the travellers: put each one on the road (once), or turn an old-style visitor into one
function M.start_travellers()
	local have = {}
	for _, n in ipairs(S.npcs) do if n.p then have[n.p] = n end end
	for p, route in pairs(VD.CIRCUITS) do
		local def = by_p[p]
		local n = have[p]
		if def and not def.pending and not (n and (n.circuit or n.settled or not n.alive)) then
			if not n then n = SIM.new_npc(def); n.visitor = def.from end
			if not n.visitor then
				-- already one of yours: she stays put
			else
				n.circuit = route
				local at
				for i, c in ipairs(route) do if c == n.city then at = i end end
				n.leg = at or math.random(#route)
				n.legdir = (math.random() < 0.5) and 1 or -1
				n.city = route[n.leg]
				n.stay_left = math.random(1, 2)
				n.away_since = nil
			end
		end
	end
end

-- which way the road runs from one city to the next, on the realm map
local function heading(a, b)
	local A, B = CT.REALM_POS[a], CT.REALM_POS[b]
	if not (A and B) then return "on" end
	local dx, dy = B[1] - A[1], B[2] - A[2]
	if math.abs(dx) >= math.abs(dy) then return dx < 0 and "west" or "east" end
	return dy < 0 and "north" or "south"
end
M.heading = heading

local function next_leg(n)
	local r = n.circuit
	local i = n.leg + n.legdir
	if i < 1 or i > #r then n.legdir = -n.legdir; i = n.leg + n.legdir end
	return i
end

-- a traveller at the turn of a season: stay another, or move on to the next stop
function M.travel(n)
	if M.bound(n) then
		local was = n.city
		settle(n); n.circuit = nil
		SIM.log(n.first .. " gives up the road and stays in " .. CT.name(was) .. " - for you.", "love")
		return
	end
	n.stay_left = (n.stay_left or 1) - 1
	if n.stay_left > 0 then return end
	local from = n.city
	n.leg = next_leg(n)
	n.city = n.circuit[n.leg]
	n.stay_left = math.random(1, 2)
	local seat = SIM.seat()
	if n.city == seat then
		SIM.log(n.first .. "'s " .. (n.prof:lower():find("trader") and "caravan" or "party") .. " comes into " .. CT.name(seat) .. " from " .. CT.name(from) .. ", bound " .. heading(n.city, n.circuit[next_leg({ circuit = n.circuit, leg = n.leg, legdir = n.legdir })]) .. ".",
			(n.met and n.affection >= 30) and "love" or "info")
	elseif from == seat and n.met then
		SIM.log(n.first .. " takes the road " .. heading(from, n.city) .. " to " .. CT.name(n.city) .. ".", "info")
	end
end

-- fill the town without sending anyone home (a new game, or a save from before 1.3.1)
function M.tick_arrivals_only(extra)
	for _, n in ipairs(S.npcs) do if n.visitor and n.city ~= "away" then n.stay_left = (n.stay_left or 1) + 1 end end
	M.tick(extra)
end

-- "Stay on in town": a visitor you're fond of may agree to make it home
function M.can_ask_stay(n)
	if not n.visitor or n.city == "away" or n.asked_stay == S.week then return false end
	return n.met and n.affection >= 40
end
function M.ask_stay(n)
	n.asked_stay = S.week
	local p = math.min(0.9, (n.affection - 30) / 60 + (n.trust or 0) / 300)
	if chance(p) then
		settle(n)
		SIM.add_affection(n, 4)
		return n.first .. " looks at you for a long moment, then laughs.\n\n\"Why not? The road will keep.\" " .. (n.sex == "f" and "She" or "He") .. " stays in " .. CT.name(n.city) .. " for good.", "love"
	end
	SIM.add_affection(n, -2)
	return n.first .. " shakes " .. (n.sex == "f" and "her" or "his") .. " head gently. \"" .. (n.visitor or "Home") .. " is calling me. Ask me again when I'm back.\"", "info"
end

-- the profile line
function M.profile_line(n)
	if not n.visitor then return nil end
	local she = n.sex == "f" and "She" or "He"
	if n.circuit then
		local stops = {}
		for _, c in ipairs(n.circuit) do table.insert(stops, CT.name(c)) end
		local nx = n.circuit[next_leg({ circuit = n.circuit, leg = n.leg, legdir = n.legdir })]
		return "Travels the road " .. table.concat(stops, " - ") .. ", there and back. Now in " .. CT.name(n.city) .. "; " ..
			((n.stay_left or 1) <= 1 and "moving on " or "staying a while, then on ") .. heading(n.city, nx) .. " to " .. CT.name(nx) .. "."
	end
	if n.city == "away" then return "Gone home to " .. n.visitor .. ". " .. she .. " may come back another year." end
	local left = n.stay_left or 1
	return "Visiting " .. CT.name(n.city) .. " from " .. n.visitor .. (left <= 1 and " - leaving at the end of the season." or " - staying another season or so.")
end

return M
