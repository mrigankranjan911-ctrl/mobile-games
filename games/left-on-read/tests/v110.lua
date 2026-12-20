-- 1.10: power women at your company, and the children counter
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local meet = require("game.meet")
local POWER = love.POWER
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
local real_has = W.has_photos
W.has_photos = function() return true end     -- the three new women's photos aren't in yet
local function new(age, seed)
	math.randomseed(seed or 5)
	return sim.new_game({ first = "Arjun", age = age or 28, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 2 })
end

check("six power women", #POWER.list() == 6, (function() local t = {} for _, w in ipairs(POWER.list()) do t[#t + 1] = w.first .. " (" .. w.work .. ")" end return table.concat(t, ", ") end)())
-- they never come through the ordinary office route
local s = new(28, 3)
local office = 0
for i = 1, 400 do
	s.meets = {}
	meet.season(s)
	for _, m in ipairs(s.meets or {}) do if m.how == "work" and W.by_id[m.id].power then office = office + 1 end end
end
check("power women don't turn up as ordinary office meetings", office == 0)
-- a high performer: the simmer rises and she eventually makes a move
local function run(perf, seasons, seed)
	local s2 = new(28, seed)
	s2.player.rung = 5
	local beats, moved, when = {}, nil, nil
	for i = 1, seasons do
		s2.season = (i - 1) % 6 + 1
		s2.player.ratings = { perf }
		s2.meets = {}
		POWER.season(s2)
		for _, m in ipairs(s2.meets) do
			if m.how == "power" then
				beats[m.beat] = (beats[m.beat] or 0) + 1
				local pop = POWER.popup(m, meet.connect)
				if m.beat == "move" and not moved then pop.buttons[1][2](); moved = m.id; when = i
				elseif m.beat ~= "move" then pop.buttons[m.beat == "simmer" and 1 or 3][2]() end
			end
		end
	end
	return beats, moved, s2, when
end
local beats, moved, s2, when = run(5, 24, 4)
check("an outstanding young man gets noticed, then it simmers, then she moves", (beats.notice or 0) > 0 and (beats.simmer or 0) > 0 and moved ~= nil,
	string.format("notice %d, simmer %d; %s moved in season %s", beats.notice or 0, beats.simmer or 0, moved and W.by_id[moved].first or "nobody", tostring(when)))
check("and it takes about a year", when and when >= 4 and when <= 8, tostring(when))
check("and then she's in your life like anyone else", moved and s2.her[moved].stage == "dating" and s2.her[moved].met_via == "work")
local b2, m2 = run(2, 24, 4)
local b3, m3, _, w3 = run(4, 24, 4)
check("a man who just exceeds gets there slower", m3 == nil or w3 > (when or 0), tostring(w3))
check("a poor performer never gets there", m2 == nil and (b2.move or 0) == 0, string.format("notice %d, simmer %d", b2.notice or 0, b2.simmer or 0))
-- the global CEO is only in India twice a year
local s3 = new(28, 5)
local cat = W.by_id["w127"]
s3.season = 2; local in2 = POWER.in_india(cat)
s3.season = 3; local in3 = POWER.in_india(cat)
s3.her["w127"].id = "w127"
check("Catherine is in India in Spring and the Festive season only", in2 and not in3 and love.on_trip(s3.her["w127"]) ~= nil)
-- running your own company: they cool
local s4 = new(28, 6)
s4.her["w94"].simmer = 50
s4.player.startup = { name = "X" }
POWER.season(s4)
check("leave for your own company and they cool", s4.her["w94"].simmer < 50)

------------------------------------------------------------------ children
local s5 = new(30, 7)
local rashmi = W.by_id["w44"]
local line, yours = love.kids_line(rashmi)
check("Rashmi has two children of her own", line == "2 of her own" and not yours, line)
s5.player.kids = { { mom = "w44", born = sim.sidx() - 1, illicit = true }, { mom = "w44", born = sim.sidx() + 2 } }
line, yours = love.kids_line(rashmi)
check("and the counter adds yours", line:find("2 of her own") and line:find("1 with you") and line:find("on the way") and yours, line)
local none = 0
for _, w in ipairs(W.list) do if love.kids_line(w) == "None" then none = none + 1 end end
check("most women have none", none > #W.list * 0.8, none .. " of " .. #W.list)

------------------------------------------------------------------ (1.10.3) one pregnancy at a time
local s8 = new(30, 12)
local wp = W.by_id["w30"]                       -- married: no pill, no insisting
local hp = s8.her["w30"]
hp.stage, hp.matched, hp.affection, hp.dates, hp.good, hp.intimate, hp.nights, hp.ready_after, hp.id = "dating", true, 90, 5, 5, true, 3, 0, "w30"
s8.player.money = 5000000
local second, kept = 0, false
for i = 1, 400 do
	hp.nights_s, hp.stage = 0, "dating"
	love.hookup("w30", false, true, "hers")
	if hp.preg and not kept then
		-- she tells you, keeps it: the flag clears but the baby is 4 seasons away
		love.preg_decide("w30", "in"); kept = true
	elseif hp.preg and kept then second = second + 1; hp.preg = nil end
end
local due = 0
for _, k in ipairs(s8.player.kids or {}) do if k.mom == "w30" then due = due + 1 end end
check("a woman expecting your child can't get pregnant again before the birth", kept and second == 0 and due == 1, "kept " .. tostring(kept) .. ", second " .. second .. ", babies " .. due)
check("and is carrying until two seasons after the birth", love.carrying("w30"))

W.has_photos = real_has
print(fails == 0 and "v110 ok" or ("v110: " .. fails .. " failed"))
