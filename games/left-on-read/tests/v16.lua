-- 1.6: dynamics with rules, what she shows vs what she thinks, provider and consistency
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local meet = require("game.meet")
local RG = love.RG
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
local function new(age, seed, traits)
	math.randomseed(seed or 5)
	local s = sim.new_game({ first = "Arjun", age = age or 30, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = traits or { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	return s
end
local function dating(s, id, aff)
	local h = s.her[id]
	h.stage, h.matched, h.affection, h.interest, h.dates, h.good = "dating", true, aff or 70, 70, 3, 3
	h.id = id
	return W.by_id[id], h
end
local function ticks(s, n) for i = 1, n do s.tick = (s.tick or 0) + 1; RG.tick(s) end end

------------------------------------------------------------------ consistency
local s = new(30, 3)
local w, h = dating(s, "w22")
s.tick = 100
for i = 1, 6 do
	h.inv = { k = "talk", from = sim.sidx() }; RG.tick(s)
	ticks(s, 1)
	RG.answered(h, "inv"); h.inv = nil
end
local fast = h.cons
check("answering within a week or two makes you dependable", fast >= 85, string.format("%.0f, %s", fast, RG.cons_word(h)))
for i = 1, 6 do
	h.inv = { k = "talk", from = sim.sidx() }; RG.tick(s)
	ticks(s, 10)
	h.inv = nil; RG.tick(s)
end
check("leaving her requests a whole season makes you flaky", h.cons < 30, string.format("%.0f, %s", h.cons, RG.cons_word(h)))
for i = 1, 8 do
	h.inv = { k = "talk", from = sim.sidx() }; RG.tick(s)
	ticks(s, 1); RG.answered(h, "inv"); h.inv = nil
end
check("and you can win it back", h.cons >= 70, string.format("%.0f", h.cons))
-- boss and mummy count it double
local s2 = new(30, 3)
local wb, hb = dating(s2, "w21"); hb.her_nick = "boss lady"
local wn, hn = dating(s2, "w23")
s2.tick = 10
for _, hh in ipairs({ hb, hn }) do hh.cons = 80; hh.inv = { k = "talk" }; RG.tick(s2) end
ticks(s2, 9)
check("the boss lady minds a late answer more", hb.cons < hn.cons, string.format("boss %.0f, other %.0f", hb.cons, hn.cons))

------------------------------------------------------------------ provider
local s3 = new(30, 3)
local rich, poor = W.by_id["w41"], W.by_id["w28"]
local lr, lp = love.background(rich), love.background(poor)
local pr, pp = RG.provider_true(rich), RG.provider_true(poor)
check("the same man looks a better provider to a middle-class woman than to old money", pp > pr, string.format("wealth %d: %.0f, wealth %d: %.0f", lp, pp, lr, pr))
s3.player.money = 30000000
check("savings and assets count", RG.provider_true(poor) > pp, string.format("%.0f -> %.0f", pp, RG.provider_true(poor)))
local sugar, driven
for _, x in ipairs(W.list) do
	if x.sugar and not sugar then sugar = x end
	if W.has(x, "DRIVEN") and not x.sugar and not driven then driven = x end
end
check("some read money well, some are dazzled", RG.accuracy(driven) > RG.accuracy(sugar), string.format("%s %.2f (%s), %s %.2f (%s)", driven.first, RG.accuracy(driven), RG.accuracy_word(driven), sugar.first, RG.accuracy(sugar), RG.accuracy_word(sugar)))

------------------------------------------------------------------ what she shows, what she thinks
local s4 = new(30, 9)
local found
for _, x in ipairs(W.list) do if x.wants == "marriage" and x.status == "single" and love.age(x) >= 24 and x.says == x.wants then found = x; break end end
local wm, hm = dating(s4, found.id, 82)
hm.rel, hm.pull = "fwb", 60
local mm, o, i = RG.mismatch(wm, hm)
check("smitten on the outside, settled for FWB inside", mm == "hiding_less" and o == "forever" and i == "fwb", tostring(mm) .. " " .. o .. " / " .. i)
check("you can't see it at first", not RG.knows(hm, "hint"))
for k = 1, 13 do RG.learn(hm, 2) end
check("a few weeks of messages and something doesn't add up", RG.knows(hm, "hint") and not RG.knows(hm, "inner"))
RG.talk(wm, hm); RG.talk(wm, hm); RG.date(wm, hm, "fine")
check("long talks and dates show you what she really thinks", RG.knows(hm, "inner"), tostring(hm.rd))
-- wedges, then talking it out
math.randomseed(4)
local wedges, aff0 = 0, hm.affection
for k = 1, 10 do
	hm.affection = 82
	local out = RG.season(s4)
	for _, l in ipairs(out) do if l:find(wm.first) and (l:find("snapped") or l:find("quiet") or l:find("fight") or l:find("fine")) then wedges = wedges + 1 end end
	if hm.stage ~= "dating" then hm.stage = "dating" end
end
check("when what she shows isn't what she thinks, it drives wedges", wedges >= 2, wedges .. " in 10 seasons")
check("you can talk about it once you know", RG.can_talk(found.id), tostring(hm.rel) .. " " .. RG.inner(wm, hm) .. " rd " .. tostring(hm.rd) .. " aff " .. hm.affection .. " out " .. RG.outer(wm, hm) .. " st " .. hm.stage)
local ok, line = RG.talk_it_out(found.id)
check("talking it out clears the air for a while", ok and not RG.can_talk(found.id) and line:find("\""), line)
local s5 = new(30, 9, { "intuitive", "charmer" })
local wi, hi = dating(s5, found.id, 82)
for k = 1, 10 do RG.learn(hi, 2) end
check("an intuitive man reads her twice as fast", (hi.rd or 0) == 2 * 20, tostring(hi.rd))
-- her verdict on you
local wv, hv2 = dating(s5, "w33", 70)
hv2.rd, hv2.cons, hv2.cons_n = 90, 20, 6
check("a flake is called a flake", RG.verdict(wv, hv2) == "flake", RG.verdict(wv, hv2))
hv2.cons, hv2.cheat_at = 80, sim.sidx()
check("and a cheat a casanova", RG.verdict(wv, hv2) == "casanova")

------------------------------------------------------------------ before she commits
local s6 = new(26, 9)
local wc, hc = dating(s6, found.id, 95)
hc.stage, hc.rel, hc.prov = "exclusive", "exclusive", 10
s6.player.money = 500000
local ok2, why = love.define(found.id, "propose")
check("a marriage-minded woman won't say yes to a poor provider, and doesn't leave over it", not ok2 and hc.stage == "exclusive" and s6.player.money == 500000, why)
hc.prov, hc.cons, hc.cons_n = 90, 20, 5
ok2, why = love.define(found.id, "propose")
check("nor to a flake", not ok2 and why:find("disappear"), why)

------------------------------------------------------------------ the dynamics
local s7 = new(40, 9)
local wy, hy = dating(s7, "w01", 70)
local ok3 = love.name_her("w01", "babygirl")
local young_ok = hy.her_nick == "baby girl"
local s8 = new(30, 9)
local wz, hz = dating(s8, "w33", 90); hz.pull = 90
love.name_her("w33", "babygirl")
check("\"baby girl\" needs you to be 5+ years older", hz.her_nick ~= "baby girl", tostring(hz.her_nick) .. " at 30 for a " .. love.age(wz) .. "-year-old")
-- daddy: gifts land harder
local s9 = new(40, 9)
local wg, hg = dating(s9, "w12", 50); hg.her_nick = "princess"
local wg2, hg2 = dating(s9, "w13", 50)
check("gifts land half as hard again with his baby girl", RG.gift(wg, hg, 10) == 15 and RG.gift(wg2, hg2, 10) == 10)
-- trouble gets bored
hg2.her_nick = "trouble"; hg2.title_since = sim.sidx() - 3; hg2.pull = 60
RG.season(s9)
check("trouble without a thrill for two seasons loses her pull", hg2.pull < 60, tostring(hg2.pull))
hg2.pull = 60; RG.night(wg2, hg2, "risky"); RG.season(s9)
check("a risky night feeds her", hg2.pull >= 60, tostring(hg2.pull))
-- boss opens doors
local s10 = new(30, 2)
local wbs, hbs = dating(s10, "w21", 70); hbs.her_nick = "boss lady"; hbs.cons, hbs.cons_n = 90, 5
local doors = 0
for k = 1, 30 do s10.player.perf = 0; RG.season(s10); if s10.player.perf > 0 then doors = doors + 1 end end
check("a dependable man gets a boss lady's help at work", doors >= 6, doors .. " of 30 seasons")
-- yaar never gives you away
local s11 = new(30, 2)
local wx, hx = dating(s11, "w20", 70); hx.her_nick = "yaar"
local wex, hex = dating(s11, "w22", 70); hex.stage, hex.rel = "exclusive", "exclusive"
local caught = 0
for k = 1, 200 do hex.stage, hex.affection = "exclusive", 70; hx.stage = "dating"; for _, l in ipairs(love.caught(s11)) do caught = caught + 1 end end
check("your yaar is never the reason you're caught", caught == 0)
-- queen: neglect her and she notices
local s12 = new(30, 2)
local wq, hq = dating(s12, "w12", 70); hq.her_nick = "my queen"
RG.season(s12)
check("a queen left unadored for a season cools", hq.affection < 70, tostring(hq.affection))
-- every role has lines
for id, R in pairs(love.VO.ROLES) do
	local nlines = #R.night_raw + #R.night_safe + #R.date + #R.call
	if nlines < 20 or not RG.DYN[id] then check("role " .. id .. " has lines and a rule", false) end
end
check("all 9 dynamics have lines and a rule", true)

print(fails == 0 and "v16 ok" or ("v16: " .. fails .. " failed"))
