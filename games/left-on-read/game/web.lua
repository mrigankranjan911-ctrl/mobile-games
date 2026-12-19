-- Her people (1.8, owner): every woman has 2-4 named ties to other women in the cast: a best friend, a sister
-- or cousin, a flatmate, her boss or her report, a rival, her mother or daughter. You find them out by talking,
-- meeting her friends and family, or seeing two women who know each other. News about you travels along
-- them: friends warn each other off, rivals compete, a happy woman sets you up with her friend, and a woman
-- you hurt makes sure her people hear about it.
local sim = require("game.sim")
local W = require("game.women")
local M = {}
local love
function M.bind(l) love = l end
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end

M.KIND = {
	best = { name = "Best friend", close = true },
	sister = { name = "Sister", close = true },
	cousin = { name = "Cousin", close = true },
	flatmate = { name = "Flatmate", close = true },
	mother = { name = "Mother", close = true },
	daughter = { name = "Daughter", close = true },
	boss = { name = "Her boss", close = false },
	report = { name = "Reports to her", close = false },
	rival = { name = "Rival", close = false },
}
local OTHER_SIDE = { best = "best", sister = "sister", cousin = "cousin", flatmate = "flatmate", mother = "daughter", daughter = "mother", boss = "report", report = "boss", rival = "rival" }

------------------------------------------------------------------ building the web (once per game, the same every load)
local function lcg(seed) local x = seed % 2147483647; if x <= 0 then x = x + 2147483646 end; return function(n) x = (x * 16807) % 2147483647; return (x % n) + 1 end end
local SENIOR = { "Chief", "CEO", "COO", "CFO", "VP", "Head" }
local function senior(w) for _, k in ipairs(SENIOR) do if (w.work or ""):find(k) then return true end end return false end
function M.build(s)
	s.ties = s.ties or {}
	local T = s.ties
	local r = lcg((s.start_year or 2020) * 131 + 7)
	local function n(id) local c = 0; for _ in pairs(T[id] or {}) do c = c + 1 end; return c end
	local function link(a, b, kind)
		if a == b then return end
		T[a] = T[a] or {}; T[b] = T[b] or {}
		if T[a][b] or n(a) >= 4 or n(b) >= 4 then return end
		T[a][b] = { kind = kind }
		T[b][a] = { kind = OTHER_SIDE[kind] }
	end
	local list = W.list
	-- mothers and daughters
	for _, w in ipairs(list) do if w.mother then link(w.mother, w.id, "daughter") end end
	-- sisters and cousins: the same family name, close enough in age
	for i, a in ipairs(list) do
		for j = i + 1, #list do
			local b = list[j]
			if a.last == b.last and not (a.mother == b.id or b.mother == a.id) and math.abs(a.age - b.age) <= 12 then
				link(a.id, b.id, math.abs(a.age - b.age) <= 5 and r(2) == 1 and "sister" or "cousin")
			end
		end
	end
	-- the office: juniors report to a senior woman
	local seniors, juniors = {}, {}
	for _, w in ipairs(list) do if w.via == "work" then table.insert(senior(w) and seniors or juniors, w) end end
	if #seniors > 0 then for _, w in ipairs(juniors) do link(seniors[r(#seniors)].id, w.id, "report") end end
	-- flatmates: single women in their twenties
	local flat = {}
	for _, w in ipairs(list) do if w.status ~= "married" and w.age >= 22 and w.age <= 30 and not w.mother then table.insert(flat, w) end end
	for i = 1, math.floor(#flat * 0.3) do
		local a, b = flat[r(#flat)], flat[r(#flat)]
		if math.abs(a.age - b.age) <= 4 then link(a.id, b.id, "flatmate") end
	end
	-- rivals: two of a kind, close in age
	local hot = {}
	for _, w in ipairs(list) do if W.has(w, "SEDUCTIVE") or W.has(w, "DRIVEN") or W.has(w, "BOLD") then table.insert(hot, w) end end
	for i = 1, 30 do
		local a, b = hot[r(#hot)], hot[r(#hot)]
		if a ~= b and math.abs(a.age - b.age) <= 5 then link(a.id, b.id, "rival") end
	end
	-- everyone has a best friend, and at least two people
	for pass = 1, 3 do
		for _, a in ipairs(list) do
			if n(a.id) < 2 then
				for _ = 1, 30 do
					local b = list[r(#list)]
					if b ~= a and math.abs(a.age - b.age) <= 5 and n(b.id) < 4 then link(a.id, b.id, "best"); break end
				end
			end
		end
	end
end
function M.ties(id) local s = st(); if not s.ties then M.build(s) end; return s.ties[id] or {} end
function M.tie(a, b) return M.ties(a)[b] end

------------------------------------------------------------------ finding out who's who
local function reveal(a, b, how)
	local t, u = M.tie(a, b), M.tie(b, a)
	if not t or t.known then return nil end
	t.known, u.known = true, true
	local wa, wb = W.by_id[a], W.by_id[b]
	local line = string.format(how or "%s mentioned %s: her %s.", wa.first, wb.first, M.KIND[t.kind].name:lower())
	return line
end
local REVEAL_TALK = { "She talked about %s for an hour: her %s.", "\"You'd like %s,\" she said. Her %s.", "Half her stories have %s in them. Her %s." }
-- a long talk: half the time she tells you about one of her people
function M.on_talk(id)
	if not chance(0.5) then return nil end
	for b, t in pairs(M.ties(id)) do
		if not t.known then
			t.known = true; M.tie(b, id).known = true
			local wb = W.by_id[b]
			return string.format(pick(REVEAL_TALK), wb.first, M.KIND[t.kind].name:lower())
		end
	end
end
-- meeting her friends shows you her best friend and flatmate; her family, her sisters, cousins, mother, daughter
function M.on_meet(id, who)
	local out = {}
	local want = who == "friends" and { best = 1, flatmate = 1, rival = 1 } or { sister = 1, cousin = 1, mother = 1, daughter = 1 }
	for b, t in pairs(M.ties(id)) do
		if want[t.kind] and not t.known then
			t.known = true; M.tie(b, id).known = true
			table.insert(out, W.by_id[b].first .. " was there: her " .. M.KIND[t.kind].name:lower() .. ".")
		end
	end
	return #out > 0 and table.concat(out, " ") or nil
end
-- what her page shows: the people you know about
function M.known_line(id)
	local s = st()
	local parts = {}
	for b, t in pairs(M.ties(id)) do
		if t.known then
			local hb = s.her[b]
			local you = (hb.stage == "dating" or hb.stage == "exclusive") and " (you're seeing her)" or ""
			table.insert(parts, M.KIND[t.kind].name .. ": " .. W.by_id[b].first .. you)
		end
	end
	table.sort(parts)
	local total = 0; for _ in pairs(M.ties(id)) do total = total + 1 end
	if #parts == 0 then return nil, total end
	return table.concat(parts, "; "), total - #parts
end

------------------------------------------------------------------ word travels
local function involved(h) return h.stage == "dating" or h.stage == "exclusive" end
local WARN = {
	"%s found out you're seeing her %s, %s. They talked. %s ended it.",
	"%s and her %s %s compared notes about you. It didn't go well. %s is done.",
}
local SHARE = { "%s and her %s %s found out about each other. They laughed about it. Neither is giving you up." }
local COMPETE = { "%s found out you're seeing %s, her rival. Now it's a competition, and she intends to win.", "%s knows about %s. She's not leaving. She's competing." }
local CATFIGHT = { "%s and %s had it out at a party. Loudly. About you.", "%s and %s nearly came to blows at a wedding. Everyone knows why." }
local SETUP_LINE = { "%s wants you to meet her %s, %s. \"You two would be perfect. Trust me.\"" }
function M.season(s)
	local out = {}
	if not s.ties then M.build(s) end
	local done = {}
	for _, wa in ipairs(W.list) do
		local ha = s.her[wa.id]
		if involved(ha) then
			for b, t in pairs(s.ties[wa.id] or {}) do
				local hb = s.her[b]
				local key = wa.id < b and (wa.id .. b) or (b .. wa.id)
				if involved(hb) and not done[key] and t.kind ~= "mother" and t.kind ~= "daughter" then
					done[key] = true
					local wb = W.by_id[b]
					local k = M.KIND[t.kind]
					-- you're seeing two women who know each other
					if not t.known and chance(0.4) then t.known = true; s.ties[b][wa.id].known = true end
					if not t.found and chance(k.close and 0.35 or 0.2) then
						t.found = true; s.ties[b][wa.id].found = true
						t.known = true; s.ties[b][wa.id].known = true
						if t.kind == "rival" then
							for _, hh in ipairs({ ha, hb }) do hh.affection = clamp(hh.affection + 4, 0, 100); hh.pull = clamp((hh.pull or 0) + 5, 0, 100) end
							table.insert(out, string.format(pick(COMPETE), wa.first, wb.first))
						elseif t.kind == "boss" or t.kind == "report" then
							sim.gain("rep", -4)
							s.player.perf = math.max(0, (s.player.perf or 0) - 1)
							table.insert(out, "The office knows you're seeing both " .. wa.first .. " and " .. wb.first .. ". One of them is the other's boss. It's all anyone's talking about.")
						elseif (W.has(wa, "WILD") or W.has(wb, "WILD")) and ha.affection >= 70 and hb.affection >= 70 and chance(0.2) then
							for _, hh in ipairs({ ha, hb }) do hh.pull = clamp((hh.pull or 0) + 5, 0, 100); hh.affection = clamp(hh.affection - 2, 0, 100) end
							table.insert(out, string.format(pick(SHARE), wa.first, k.name:lower(), wb.first))
						else
							-- they warn each other off: the one who cares less goes, the other is badly hurt
							local lo, hi, wlo, whi = ha, hb, wa, wb
							if hb.affection < ha.affection then lo, hi, wlo, whi = hb, ha, wb, wa end
							lo.why = "She found out you were seeing her " .. M.KIND[(lo == ha) and t.kind or s.ties[b][wa.id].kind].name:lower() .. "."
							love.cheat_mark(lo)
							love.exit(lo, sim.sidx() + 12)
							hi.affection = clamp(hi.affection - 15, 0, 100)
							sim.gain("rep", -3); sim.gain("stress", 6)
							table.insert(out, string.format(pick(WARN), whi.first, k.name:lower(), wlo.first, wlo.first))
							sim.log(wlo.first .. ": " .. lo.why)
						end
					elseif t.found and t.kind == "rival" and chance(0.15) then
						sim.gain("rep", -2); sim.gain("stress", 4)
						table.insert(out, string.format(pick(CATFIGHT), wa.first, wb.first))
						local lo = ha.affection < hb.affection and ha or hb
						if chance(0.3) then lo.why = "She was tired of fighting over you."; love.exit(lo, sim.sidx() + 8) end
					end
				end
			end
			-- a happy woman sets you up with one of her single people
			if ha.affection >= 75 and not ha.set_up and chance(0.08) then
				for b, t in pairs(s.ties[wa.id] or {}) do
					local hb, wb = s.her[b], W.by_id[b]
					if (t.kind == "best" or t.kind == "cousin" or t.kind == "flatmate") and hb.stage == "pool" and wb.status ~= "married" and W.has_photos(wb) and not hb.met_via then
						ha.set_up = true
						s.meets = s.meets or {}
						table.insert(s.meets, { id = b, how = "tie", by = wa.id, kind = t.kind })
						break
					end
				end
			end
		end
	end
	-- a woman you hurt makes sure her people hear; a happy one tells them you're a catch
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		local bad = h.stage ~= "dating" and h.stage ~= "exclusive" and h.why and (h.why:find("cheat") or h.why:find("found out") or h.why:find("hurt") or h.why:find("left"))
		local good = involved(h) and h.affection >= 80
		if (bad and not h.told_bad) or (good and not h.told_good) then
			if bad then h.told_bad = true else h.told_good = true end
			for b, t in pairs(s.ties[w.id] or {}) do
				local hb = s.her[b]
				if M.KIND[t.kind].close and hb.stage == "pool" then hb.heard = bad and "bad" or "good" end
			end
		end
	end
	return out
end
-- what she's heard about you changes how she sees your profile
function M.attraction(h)
	if h.heard == "bad" then return -10 elseif h.heard == "good" then return 6 end
	return 0
end
-- the popup when a woman sets you up with her friend
function M.setup_popup(m, connect)
	local w, by = W.by_id[m.id], W.by_id[m.by]
	local h = love.h(m.id)
	return { title = w.first, text = string.format(SETUP_LINE[1], by.first, M.KIND[m.kind].name:lower(), w.first), photo = { m.id, "p1" }, buttons = {
		{ "Meet her", function()
			if h.heard == "bad" then h.back = sim.sidx() + 6; return "She'd heard things about you. She said no." end
			connect(w, "friends")
			M.tie(m.id, m.by).known = true; M.tie(m.by, m.id).known = true
			return by.first .. " gave her your number. She's already texted."
		end },
		{ "Not now", nil } } }
end

return M
