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
	colleague = { name = "Colleague", close = false },
	friend = { name = "Old friend", close = true },
	report = { name = "Reports to her", close = false },
	rival = { name = "Rival", close = false },
}
local OTHER_SIDE = { colleague = "colleague", friend = "friend", best = "best", sister = "sister", cousin = "cousin", flatmate = "flatmate", mother = "daughter", daughter = "mother", boss = "report", report = "boss", rival = "rival" }

------------------------------------------------------------------ building the web (once per game, the same every load)
local function lcg(seed) local x = seed % 2147483647; if x <= 0 then x = x + 2147483646 end; return function(n) x = (x * 16807) % 2147483647; return (x % n) + 1 end end
local SENIOR = { "Chief", "CEO", "COO", "CFO", "VP", "Head" }
local function senior(w) for _, k in ipairs(SENIOR) do if (w.work or ""):find(k) then return true end end return false end
-- (1.10.3, owner) far fewer ties: in a city of millions, most of these women don't know each other.
-- Mothers and daughters, the people you work with, a few hand-picked friendships, and a handful of others.
M.VERSION = 2
local CURATED = {
	-- the leadership team
	{ "w127", "w94", "colleague" }, { "w94", "w91", "colleague" }, { "w94", "w95", "colleague" }, { "w91", "w92", "colleague" }, { "w94", "w128", "colleague" },
	-- who reports to whom
	{ "w128", "w99", "report" }, { "w129", "w103", "report" }, { "w95", "w96", "report" }, { "w92", "w102", "report" }, { "w92", "w101", "report" },
	{ "w93", "w97", "report" }, { "w91", "w100", "report" },
	-- the global CEO's world: private equity, fintech, and her India CEO
	{ "w127", "w43", "friend" }, { "w127", "w32", "friend" }, { "w94", "w32", "friend" },
}
function M.build(s)
	s.ties, s.ties_v = {}, M.VERSION
	local T = s.ties
	local r = lcg((s.start_year or 2020) * 131 + 7)
	local function n(id) local c = 0; for _ in pairs(T[id] or {}) do c = c + 1 end; return c end
	local function link(a, b, kind, cap)
		if a == b or not W.by_id[a] or not W.by_id[b] then return false end
		T[a] = T[a] or {}; T[b] = T[b] or {}
		if T[a][b] or (cap and (n(a) >= cap or n(b) >= cap)) then return false end
		T[a][b] = { kind = kind }
		T[b][a] = { kind = OTHER_SIDE[kind] }
		return true
	end
	for _, w in ipairs(W.list) do if w.mother then link(w.mother, w.id, "daughter") end end
	for _, c in ipairs(CURATED) do link(c[1], c[2], c[3]) end
	-- a handful of others among the women on the app: nobody with more than one of these
	local free = {}
	for _, w in ipairs(W.list) do if not w.via and not w.mother and not T[w.id] then table.insert(free, w) end end
	local function some(kind, pairs_n, ok)
		local made, tries = 0, 0
		while made < pairs_n and tries < 400 do
			tries = tries + 1
			local a, b = free[r(#free)], free[r(#free)]
			if a ~= b and not T[a.id] and not T[b.id] and ok(a, b) and link(a.id, b.id, kind, 1) then made = made + 1 end
		end
	end
	local foreign = require("game.stories").foreign
	some("best", 3, function(a, b) return math.abs(a.age - b.age) <= 3 and foreign(a) == foreign(b) end)
	some("flatmate", 1, function(a, b) return a.status ~= "married" and b.status ~= "married" and a.age <= 30 and b.age <= 30 and math.abs(a.age - b.age) <= 3 end)
	some("rival", 2, function(a, b) return math.abs(a.age - b.age) <= 4 and (W.has(a, "SEDUCTIVE") or W.has(a, "DRIVEN")) and (W.has(b, "SEDUCTIVE") or W.has(b, "DRIVEN")) end)
	some("cousin", 1, function(a, b) return a.from == b.from and math.abs(a.age - b.age) <= 6 and not foreign(a) end)
end
function M.ties(id) local s = st(); if not s.ties or s.ties_v ~= M.VERSION then M.build(s) end; return s.ties[id] or {} end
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
-- keeping it light: FWB, casual, her yaar. She doesn't advertise it, and she doesn't storm off.
local function light(w, h)
	local r = love.rel(h)
	return r == "fwb" or r == "casual" or love.role(w, h) == "yaar" or h.fwb_mode == "low"
end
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
	if not s.ties or s.ties_v ~= M.VERSION then M.build(s) end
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
						elseif t.kind == "boss" or t.kind == "report" or t.kind == "colleague" then
							sim.gain("rep", -4)
							table.insert(out, "The office knows you're seeing both " .. wa.first .. " and " .. wb.first .. "." .. (t.kind == "colleague" and " They sit in the same leadership meetings." or " One of them is the other's boss.") .. " It's all anyone's talking about.")
						elseif (W.has(wa, "WILD") or W.has(wb, "WILD")) and ha.affection >= 70 and hb.affection >= 70 and chance(0.2) then
							for _, hh in ipairs({ ha, hb }) do hh.pull = clamp((hh.pull or 0) + 5, 0, 100); hh.affection = clamp(hh.affection - 2, 0, 100) end
							table.insert(out, string.format(pick(SHARE), wa.first, k.name:lower(), wb.first))
						elseif t.setup then
							-- (1.10.3, owner) she introduced you herself: nobody is surprised, nobody storms off
							table.insert(out, wa.first .. " and " .. wb.first .. " know about each other. One of them made the introduction; neither is making a scene.")
						else
							-- (1.10.3, owner) a woman who's keeping it light keeps her mouth shut and doesn't storm off.
							-- Only a woman who wanted more is hurt, and only she might leave.
							local la, lb = light(wa, ha), light(wb, hb)
							if la and lb then
								table.insert(out, wa.first .. " and " .. wb.first .. " worked out they're both seeing you. Neither of them wanted more. They let it go.")
							else
								local hurt, hw, other, ow
								if la then hurt, hw, other, ow = hb, wb, ha, wa
								elseif lb then hurt, hw, other, ow = ha, wa, hb, wb
								elseif hb.affection < ha.affection then hurt, hw, other, ow = hb, wb, ha, wa
								else hurt, hw, other, ow = ha, wa, hb, wb end
								local kind_for_hurt = (hurt == ha) and t.kind or s.ties[b][wa.id].kind
								hurt.affection = clamp(hurt.affection - 15, 0, 100)
								sim.gain("stress", 6)
								-- the one who wanted more may go; the light one stays quiet and stays
								if chance((la or lb) and 0.5 or 0.7) then
									hurt.why = "She found out you were seeing her " .. M.KIND[kind_for_hurt].name:lower() .. "."
									love.cheat_mark(hurt)
									love.exit(hurt, sim.sidx() + 12)
									sim.gain("rep", -3)
									table.insert(out, string.format(pick(WARN), ow.first, M.KIND[kind_for_hurt].name:lower(), hw.first, hw.first))
									sim.log(hw.first .. ": " .. hurt.why)
								else
									table.insert(out, hw.first .. " found out about her " .. M.KIND[kind_for_hurt].name:lower() .. ", " .. ow.first .. ". She's hurt, and she's still here. For now.")
								end
							end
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
			-- (1.10.3) only a woman keeping it light would introduce you to her friend
			if ha.affection >= 75 and light(wa, ha) and not ha.set_up and chance(0.08) then
				for b, t in pairs(s.ties[wa.id] or {}) do
					local hb, wb = s.her[b], W.by_id[b]
					if (t.kind == "best" or t.kind == "cousin" or t.kind == "flatmate" or t.kind == "friend") and hb.stage == "pool" and wb.status ~= "married" and not wb.power and W.has_photos(wb) and not hb.met_via then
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
			M.tie(m.id, m.by).setup = true; M.tie(m.by, m.id).setup = true
			return by.first .. " gave her your number. She's already texted."
		end },
		{ "Not now", nil } } }
end

return M
