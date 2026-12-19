-- 1.7: your own startup, and the deeper Me page
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local SU = require("game.startup")
local STYLE = require("game.style")
local DS = love.DS
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
local function new(age, seed)
	math.randomseed(seed or 5)
	return sim.new_game({ first = "Arjun", age = age or 30, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 2 })
end
local function play_season(s, act)
	local start = sim.sidx()
	local n = 0
	while sim.sidx() == start and n < 20 do sim.do_action(act); s.season_report = nil; n = n + 1 end
end

------------------------------------------------------------------ the startup
local s = new(30, 7)
s.player.money = 500000
check("you need savings to start", not SU.can_found())
s.player.money = 3000000
local rung0, pay0 = s.player.rung, sim.pay()
local ok, t = SU.found("saas")
check("founding: quit, put money in, founder's salary", ok and s.player.money == 2000000 and sim.pay() == 600000 and sim.title():find("Founder"), sim.title())
check("your stake counts in your net worth", STYLE.net_worth() >= 2000000 + 0.6 * SU.SEED_VAL)
-- hustle every slot for a few years
local peak = 0
for i = 1, 18 do
	if not SU.active() then break end
	play_season(s, "hustle")
	peak = math.max(peak, SU.stake())
	s.player.stress = 40
end
check("hustling grows it", SU.active() and SU.co().val > SU.SEED_VAL, SU.active() and sim.money(SU.co().val) or "shut down")
check("no promotion reviews while you're a founder", s.player.rung == rung0)
local raised = SU.active() and SU.co().round > 0
check("big enough, it raises a round and dilutes you", not raised or SU.co().equity < 1, raised and (SU.co().round .. " rounds, " .. math.floor(SU.co().equity * 100) .. "%") or "no round yet")
if SU.active() then
	local offer = SU.offer()
	local m0 = s.player.money
	local ok2, line = SU.sell("job")
	check("selling pays your share and puts you back in a job", ok2 and s.player.money == m0 + offer and not SU.active() and not sim.title():find("Founder"), line)
	check("a big exit makes you hireable a level up", offer < 10 * 10000000 or s.player.rung == rung0 + 1)
end
-- slacking kills it
local s2 = new(30, 11)
s2.player.money = 3000000
SU.found("ai")
local shut = false
for i = 1, 24 do play_season(s2, "netflix"); s2.player.stress = 30; if not SU.active() then shut = true; break end end
check("a founder who doesn't work gets shut down", shut)
check("and goes back to work", not SU.active() and s2.player.past_cos and #s2.player.past_cos == 1)

------------------------------------------------------------------ the Me page
local s3 = new(30, 3)
check("nothing to say about a man with no history", DS.your_type() == nil and DS.intimacy() == nil)
local ids = { "w41", "w44", "w48", "w30" }   -- married, older women
for _, id in ipairs(ids) do
	local h = s3.her[id]; h.stage, h.nights, h.dates, h.since, h.id = "dating", 3, 2, sim.sidx() - 4, id
end
local ty = DS.your_type()
check("your type: older, married", ty and ty:find("married"), ty)
-- nights: she chose her marital bed; you chose the hotel
local w, h = W.by_id["w41"], s3.her["w41"]
for i = 1, 4 do DS.night(w, h, false, "marital", true, false, true) end
for i = 1, 2 do DS.night(w, h, false, "hotel", false, false, false) end
local rows = DS.intimacy()
local got = {}
for _, r in ipairs(rows) do got[r[1]] = r[2] end
check("what you choose is told apart from what she wanted", got["What you choose"] and got["What you choose"]:lower():find("hotel") and got["What you go along with"]:lower():find("husband"), (got["What you choose"] or "") .. " / " .. (got["What you go along with"] or ""))
check("and it admits when most nights were her idea", got["The truth"] ~= nil)
local sv = DS.seen_vs_real()
check("how they see you against how you are", sv and sv.real:find("4 women"), sv and (sv.seen .. " | " .. sv.real))
s3.her["w30"].stage, s3.her["w30"].why, s3.her["w30"]["until"] = "pool", "You ended it.", sim.sidx()
local rec = DS.record()
check("your record counts relationships and who ended them", rec and rec.n == 4 and rec.you == 1, rec and (rec.n .. " / you ended " .. rec.you))
local ex = DS.exes()
check("an ex has something to say", #ex == 1, ex[1] and ex[1][2])
check("profile honesty needs enough history", DS.profile_honesty() == nil or type(DS.profile_honesty()) == "string")

print(fails == 0 and "v17 ok" or ("v17: " .. fails .. " failed"))
