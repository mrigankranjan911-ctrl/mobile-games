-- 0.8.4: leaving rules. Nobody leaves the game before year 3 (except after cheating),
-- she asks before she ends it, winning her back after cheating, married pregnancies.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
require("game.meet")
math.randomseed(3)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {},
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
local function her(id, stage, aff, rel, good, nights)
	local h = love.h(id); h.stage, h.affection, h.rel, h.good, h.nights, h.ask, h.why = stage, aff, rel, good or 0, nights or 0, nil, nil
	h.met_year = st.year; return h
end
-- 1. early: a lukewarm woman ends it -> back on the app, not gone
local h = her("w35", "dating", 30)
love.breakup(W.by_id["w35"], h, "test", sim.sidx() + 8, 30)
print("year 1, lukewarm breakup ->", h.stage, "(back in " .. (h.back - sim.sidx()) .. " seasons)")
-- 2. she cares: she asks first; odds by love, status and momentum
for _, c in ipairs({ { 90, "engaged", 6, 8 }, { 70, "exclusive", 3, 3 }, { 45, "casual", 1, 1 } }) do
	local wins = 0
	for i = 1, 400 do
		local hh = her("w35", "dating", c[1], c[2], c[3], c[4])
		love.breakup(W.by_id["w35"], hh, "test", sim.sidx() + 8, c[1])
		if hh.ask == "stay" and select(1, love.convince("w35", true)) then wins = wins + 1 end
	end
	print(string.format("convince: love %d, %s, %d good dates + %d nights -> stays %d%% (shown as %s)", c[1], c[2], c[3], c[4], wins / 4,
		(function() local hh = her("w35", "dating", c[1], c[2], c[3], c[4]); hh.stay = { aff = c[1] }; return love.stay_odds("w35") end)()))
end
-- 3. cheated: gone, and win-back
local e = her("w35", "dating", 80, "exclusive", 5, 6)
love.cheat_mark(e); e.stage, e.why, e.back = "gone", "She caught you cheating and told the others.", sim.sidx() + 12
print("can win back straight away:", love.can_win_back("w35"))
e.cheat_at = sim.sidx() - 1
st.player.money = 1e6
local res = {}
for i = 1, 3 do if love.can_win_back("w35") then local ok, t = love.win_back("w35"); res[#res + 1] = tostring(ok); e.winback_next = sim.sidx() end end
print("win-back tries:", table.concat(res, ", "), " stage now:", e.stage, e.blocked and "(blocked)" or "")
-- 4. married pregnancy: deep -> she stays, illicit child; shallow -> she ends it
local m = her("w30", "dating", 85, "fwb", 4, 6)
print("married, deep:", select(2, love.preg_decide("w30", "support")), "| stage", m.stage)
local m2 = her("w41", "dating", 50, "casual", 1, 1)
print("married, shallow:", select(2, love.preg_decide("w41", "support")), "| stage", m2.stage)
for _, k in ipairs(st.player.kids) do k.born = sim.sidx() end
print("children:", love.kids_born(), "illicit:", love.kids_illicit())
print("leave ok")
-- 5. an unanswered goodbye: two seasons later she goes
local q = her("w35", "dating", 70, "exclusive", 2, 2)
love.breakup(W.by_id["w35"], q, "You were never around. She ended it.", sim.sidx() + 6, 70)
q.ask_from = sim.sidx() - 3
love.her_asks(st)
print("unanswered goodbye ->", q.stage, q.ask)
