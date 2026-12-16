-- 1.1: titles from her life and what you are to her; their consequences; close calls; naming both ways
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women"); local J = require("game.johari")
math.randomseed(12)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 1e9
local function setup(id, t)
	local h = love.h(id)
	h.stage, h.rel, h.ask, h.title, h.nick, h.fuse, h.detour_end, h.title_since, h.leave_next = "dating", nil, nil, nil, nil, 0, nil, nil, nil
	h.affection, h.pull, h.dates, h.talks, h.nights, h.night_at, h.gift_spent, h.jo = t.aff or 70, t.pull or 30, t.dates or 0, t.talks or 0, t.nights or 0, t.na or {}, t.gifts or 0, {}
	h.nights_s = 1; h.ov = nil
	return h
end
-- Natasha, 30, married: three ways it can go
local N = "w30"
print("Natasha, married, 30 (you're 29):")
local h = setup(N, { aff = 80, dates = 6, talks = 4, nights = 5, na = { marital = 3 } }); love.bond_season(st)
print("  dates, long talks, raw in the marital bed -> " .. love.BO.TITLES[h.title].name .. " (" .. tostring(h.nick) .. ")")
print("  protection screen: " .. tostring(love.raw_tag(N)))
h = setup(N, { aff = 65, dates = 1, talks = 0, nights = 5, na = { marital = 2, risky = 3 } }); love.bond_season(st)
print("  nights, hardly any dates -> " .. love.BO.TITLES[h.title].name .. ", ends at season +" .. (h.detour_end - sim.sidx()))
h = setup(N, { aff = 70, dates = 2, talks = 6, nights = 2 }); love.bond_season(st)
print("  long talks more than nights -> " .. love.BO.TITLES[h.title].name)
-- an older married woman, rich: she spoils you
st.player.age = 26
h = setup("w41", { aff = 70, dates = 2, nights = 3 }); love.bond_season(st)
print("Vandana, married, 38 (you're 26) -> " .. tostring(h.title and love.BO.TITLES[h.title].name) .. " (" .. tostring(h.nick) .. ")")
st.player.age = 29
-- sticky: once she's decided, a little more of something else doesn't flip it
h = setup(N, { aff = 80, dates = 6, talks = 4, nights = 5, na = { marital = 3 } }); love.bond_season(st)
h.talks = 9; love.bond_season(st)
print("still " .. h.title .. " after more long talks")
-- the husband he never was: six seasons on, "should I leave him?"
for i = 1, 7 do sim.state().sidx_override = nil; h.title_since = sim.sidx() - 6; love.bond_season(st) end
print("leave ask: " .. tostring(h.ask))
print("  yes: " .. select(2, love.answer_leave(N, "yes")) .. " -> status " .. W.by_id[N].status .. ", wants " .. W.by_id[N].wants .. ", " .. love.rel(h))
love.restore_all()
-- detour ends
h = setup(N, { aff = 65, dates = 1, nights = 5, na = { risky = 3 } }); love.bond_season(st)
h.detour_end = sim.sidx()
local out = love.bond_season(st)
print("detour over: " .. (out[#out] or "?") .. " | stage " .. h.stage)
-- close calls
local res = { hide = { 0, 0 }, run = { 0, 0 }, face = { 0, 0 } }
for i = 1, 300 do
	for _, o in ipairs({ "hide", "run", "face" }) do
		local hh = setup(N, { aff = 70, nights = 3 }); W.by_id[N].status = "married"; hh.ov = nil
		st.close_call = { id = N, risk = "husband" }
		local txt, mood = love.close_choose(o)
		res[o][mood == "love" and 1 or 2] = res[o][mood == "love" and 1 or 2] + 1
	end
end
for _, o in ipairs({ "hide", "run", "face" }) do print(string.format("husband home, %s: got away %d%%", o, res[o][1] / 3)) end
love.restore_all()
-- naming her
print("naming:")
for _, c in ipairs({ { "wifey", 85, 60, "hubby" }, { "wifey", 55, 10, "mistake" },  { "baby", 75, 40, "first" }, { "boss", 70, 40, "equal" } }) do
	local hh = setup(N, { aff = c[2], pull = c[3] }); hh.title = c[4]
	local ok, t = love.name_her(N, c[1])
	print(string.format("  %s (affection %d, pull %d, she sees you as %s): %s", c[1], c[2], c[3], c[4], t))
end
st.player.age = 26
for _, c in ipairs({ { 80, 50, "indulge" }, { 50, 10, "detour" } }) do
	local hh = setup("w41", { aff = c[1], pull = c[2] }); hh.title = c[3]
	print(string.format("  mummy, Vandana 38 (affection %d, sees you as %s): %s", c[1], c[3], select(2, love.name_her("w41", "mummy"))))
end
st.player.age = 29
-- she names you; you answer
local hh = setup("w14", { aff = 80, pull = 40 }); hh.nick, hh.nick_new = "mister", true
print("lean into 'mister': " .. select(2, love.nick_answer("w14", "lean")))
hh.nick, hh.nick_new = "mister", true
print("ask her not to: " .. select(2, love.nick_answer("w14", "stop")) .. " | nick now " .. tostring(hh.nick))
print("psyche ok")
