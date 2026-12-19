-- 1.5: pausing the app, rishta ages and rates, mothers and daughters, visitors going home, the two kinds of FWB
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local meet = require("game.meet")
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
-- the new women's photos aren't in yet: pretend they are, so arrivals can be tested
local real_has = W.has_photos
W.has_photos = function(w) return true end

local function new(age, seed)
	math.randomseed(seed or 7)
	local s = sim.new_game({ first = "Arjun", age = age or 27, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	s.player.money = 4000000
	return s
end
local function season(s, seen)
	local start = sim.sidx()
	local n = 0
	while sim.sidx() == start and n < 40 do
		sim.do_action("work"); s.season_report = nil; n = n + 1
		for _, m in ipairs(s.meets or {}) do if seen and m.how == "rishta" then seen[#seen + 1] = m.id end end
		while meet.next_meet() do end
	end
end

------------------------------------------------------------------ pause
local s = new(27, 11)
local daughters, temps = 0, 0
for _, w in ipairs(W.list) do
	if w.mother then
		daughters = daughters + 1
		local m = W.by_id[w.mother]
		if not (m and love.age(m) >= 37 and love.age(w) <= 20 and love.age(m) - love.age(w) >= 17) then check("daughter " .. w.first .. " is 19-20 and her mother 37+", false) end
	end
	if w.temp then temps = temps + 1 end
end
check("6 daughters, 10 visitors", daughters == 6 and temps == 10, daughters .. " / " .. temps)

season(s)
local function arrived()
	local n = 0
	for _, w in ipairs(W.list) do if s.her[w.id].late and love.visible(w) then n = n + 1 end end
	return n
end
local before = arrived()
local waits = {}
for _, w in ipairs(W.list) do local h = s.her[w.id]; if h.arrive and h.arrive > sim.sidx() then waits[w.id] = h.arrive end end
love.set_paused(true)
check("pause is on", love.paused())
local swiped = love.swipe(true)
check("swiping does nothing while paused", swiped == nil)
for i = 1, 4 do season(s) end
check("nobody new arrives while paused", arrived() == before, before .. " -> " .. arrived())
local shifted = true
for id, a in pairs(waits) do if s.her[id].arrive ~= a + 4 then shifted = false end end
check("every waiting arrival moved back four seasons", shifted)
check("pause counted for the story clocks", (s.pause_n or 0) == 4, tostring(s.pause_n))
love.set_paused(false)
check("resumed", not love.paused())
for i = 1, 30 do season(s) end
check("arrivals resume after the pause", arrived() > before, before .. " -> " .. arrived())

------------------------------------------------------------------ visitors go home
local stayed_long, left = 0, 0
for _, w in ipairs(W.list) do
	if w.temp then
		local h = s.her[w.id]
		if h.arrive and h.arrive + 13 + (s.pause_n or 0) < sim.sidx() then
			if h.stage == "gone" then left = left + 1 else stayed_long = stayed_long + 1 end
		end
	end
end
check("visitors go home within two years", stayed_long == 0 and left > 0, left .. " left, " .. stayed_long .. " overstayed")

------------------------------------------------------------------ daughters in year 3
local early = 0
for _, w in ipairs(W.list) do
	local h = s.her[w.id]
	if w.joins == "y3" and h.arrive and h.arrive < (s.arc0 or 0) + 12 then early = early + 1 end
end
check("year-3 daughters don't arrive before year 3", early == 0)

-- discovery: enough long talks and you work it out
local d = W.by_id["w111"]
local m = W.by_id[d.mother]
local hd, hm = s.her[d.id], s.her[m.id]
check("before any talk you know nothing", love.family_line(d.id) == nil)
hd.stage, hd.exch, hd.talks = "dating", 5, 2
local k, v = love.family_line(d.id)
check("a hint after two talks", k == "Her mother" and v and not v:find(m.first), tostring(v))
hd.talks = 4; hm.stage, hm.exch = "dating", 3
math.randomseed(1)
local out = love.family_season(s)
check("four talks and it clicks", hd.fam_known and hm.fam_known, out[1])
k, v = love.family_line(d.id)
check("now she's named", v == m.first, tostring(v))
-- caught seeing both
local caught = 0
for i = 1, 200 do
	hd.fam_caught, hm.fam_caught, hm.affection, hd.affection = nil, nil, 80, 80
	love.family_season(s)
	if hm.fam_caught then caught = caught + 1 end
end
check("seeing mother and daughter gets found out about a quarter of the time", caught > 30 and caught < 75, caught .. "/200")

------------------------------------------------------------------ friends with benefits
local function fwb(w, mode, pull)
	local h = s.her[w.id]
	h.stage, h.rel, h.fwb_mode, h.pull, h.affection = "dating", "fwb", mode, pull, 60
	h.tame_until, h.other_man, h.walk_back = nil, nil, nil
	return h
end
local pool = {}
for _, w in ipairs(W.list) do
	if w.status == "single" and not w.temp and not w.mother and love.age(w) >= 27 then pool[#pool + 1] = w end
	if #pool >= 40 then break end
end
-- high: she gives it 3-4 seasons, then settles or drifts
local settled, drifted, curious = 0, 0, 0
for i, w in ipairs(pool) do
	local h = fwb(w, "high", 50)
	h.tame_until = sim.sidx()
	h.other_man = 99999 -- keep the someone-else path out of this check
	love.fwb_season(s)
	h.other_man = nil
	if h.fwb_mode == "low" and h.stage == "dating" then settled = settled + 1 elseif h.stage ~= "dating" then drifted = drifted + 1 end
	if h.walk_back == "curious" then curious = curious + 1 end
end
check("a high-intensity FWB settles or drifts once her 3-4 seasons are up", settled + drifted >= #pool - 4, settled .. " settled, " .. drifted .. " drifted, " .. curious .. " may walk back")
check("both outcomes happen", settled > 0 and drifted > 0)
-- low: invisible to the exclusive one
local a, b = pool[1], pool[2]
fwb(a, "low", 60)
local hb = s.her[b.id]; hb.stage, hb.rel, hb.fwb_mode = "exclusive", "exclusive", nil
local c3 = s.her[pool[4].id]; c3.stage, c3.rel, c3.fwb_mode = "dating", nil, nil
local spotted = 0
for i = 1, 100 do
	hb.stage, hb.rel, s.her[a.id].stage = "exclusive", "exclusive", "dating"
	local r = love.caught(s)
	for _, l in ipairs(r) do if type(l) == "string" and l:find(a.first) then spotted = spotted + 1 end end
end
check("a low-key FWB never gets you caught by the exclusive one", spotted == 0)
-- someone else: keep you quietly, or a clean break and back married
local kept, broke, back_married = 0, 0, 0
for i = 1, 400 do
	local w = pool[(i % #pool) + 1]
	local h = fwb(w, "low", 60)
	w.status = "single"; if h.ov then h.ov.status = nil end
	love.fwb_season(s)
	if h.other_man then kept = kept + 1 end
	if h.stage == "gone" and h.why and h.why:find("married") then broke = broke + 1; if h.walk_back == "married" then back_married = back_married + 1 end end
end
check("someone else comes along now and then", kept + broke > 5 and kept + broke < 60, kept .. " kept you, " .. broke .. " clean breaks (" .. back_married .. " to come back married)")
check("both ways happen", kept > 0 and broke > 0)
-- the walk-back
local w = pool[3]
local h = fwb(w, "low", 60)
h.stage, h.back, h.walk_back, h.why = "gone", sim.sidx(), "married", "She's getting married."
season(s)
check("she walks back in, married and discreet", h.stage == "matched" and w.status == "married", h.stage .. " / " .. tostring(w.status))

------------------------------------------------------------------ rishtas: age and rate
local function rishtas(age, seasons, seed)
	local s2 = new(age, seed)
	s2.arc0 = sim.sidx() - 6
	local n, bad, ages = 0, 0, {}
	for i = 1, seasons do
		s2.player.age = age
		local seen = {}
		season(s2, seen)
		for _, id in ipairs(seen) do
			local w = W.by_id[id]
			n = n + 1
			local a = love.age(w); ages[#ages + 1] = a
			if a < 22 or a > age + 1 then bad = bad + 1 end
		end
	end
	return n, bad, ages
end
for _, case in ipairs({ { 23, 0.08 }, { 30, 0.5 }, { 40, 0.17 } }) do
	local age, want = case[1], case[2]
	local n, bad, ages = rishtas(age, 36, age)
	local per = n / 36
	check(string.format("rishtas at %d: %.2f a season (aim %.2f), none older than %d", age, per, want, age + 1),
		bad == 0 and math.abs(per - want) < math.max(0.13, want * 0.5), table.concat(ages, " "))
end

W.has_photos = real_has
print(fails == 0 and "v15 ok" or ("v15: " .. fails .. " failed"))
