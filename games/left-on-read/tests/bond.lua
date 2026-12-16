-- 1.0 slice 5: pull, how she sees you, the fuse and the ultimatum, her gifts
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women"); local J = require("game.johari")
math.randomseed(8)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 1e9
local function setup(id, aff, pull, rel)
	local h = love.h(id); h.stage, h.affection, h.pull, h.rel, h.ask, h.fuse, h.title, h.nick, h.jo, h.night_at, h.delays = "dating", aff, pull, rel, nil, 0, nil, nil, {}, {}, 0
	h.dates_season, h.nights_s = 3, 1
	return h
end
-- titles across a few set-ups
local cases = {
	{ "w43", 65, 30, nil, "Gayatri, 36, driven, older than you" },
	{ "w24", 60, 20, nil, "Pallavi, married" },
	{ "w14", 40, 10, nil, "Ritika, lukewarm" },
}
for _, c in ipairs(cases) do
	local h = setup(c[1], c[2], c[3], c[4])
	love.bond_season(st)
	print(c[5] .. ": " .. tostring(h.title) .. ", calls you " .. tostring(h.nick))
end
-- play house twice with a woman whose drive is house
local house
for _, w in ipairs(W.list) do if J.of(w).drive == "house" and love.age(w) < 35 and w.status == "single" then house = w; break end end
local h = setup(house.id, 70, 40, nil); h.night_at = { house = 2 }
love.bond_season(st)
print(house.first .. " (drive house, 2 nights playing house): " .. tostring(h.title) .. ", calls you " .. tostring(h.nick))
-- the fuse: Ritika wants marriage. How many seasons till she asks, at low and high pull?
for _, pull in ipairs({ 0, 50, 90 }) do
	local hh = setup("w14", 70, pull, "casual")
	local n = 0
	repeat n = n + 1; hh.nights_s = 1; hh.pull = pull; love.bond_season(st) until hh.ask == "toy" or n > 60
	print(string.format("pull %d: she asks 'am I just a toy?' after %d seasons (%.1f years)", pull, n, n / 6))
end
-- the answers
local hh = setup("w14", 70, 90, "casual"); hh.ask = "toy"
print("can delay at pull 90:", love.can_delay("w14"))
print("soon:", select(2, love.answer_toy("w14", "soon")), "fuse now", hh.fuse)
hh.ask = "toy"; print("commit:", select(2, love.answer_toy("w14", "commit")), love.rel(hh))
hh = setup("w14", 70, 10, "casual"); hh.ask = "toy"
print("refuse:", select(2, love.answer_toy("w14", "no")), hh.stage)
-- pull lets a marriage-minded woman accept casual
hh = setup("w14", 70, 60, nil)
print("casual at pull 60:", select(2, love.define("w14", "casual")))
-- her gifts
st.player.style.watch, st.player.style.clothes = "titan", "hm"
local before = st.player.style.watch .. "/" .. st.player.style.clothes
local got = 0
for i = 1, 20 do local g = setup("w43", 70, 30, nil); local out = love.bond_season(st); for _, l in ipairs(out) do if l:find("bought you") then got = got + 1; if got == 1 then print(l) end end end end
print("Gayatri gifts in 20 seasons: " .. got .. "; you went from " .. before .. " to " .. st.player.style.watch .. "/" .. st.player.style.clothes)
print("bond ok")
-- owner's case (1.0.2): four women dated deeply, whole window known, affection 95, pull 80
print("-- four deep relationships")
local function deep(id, rel, night_at)
	local hh = setup(id, 95, 80, rel); hh.jo = { open = true, blind = true, hidden = true, drive = true }; hh.night_at = night_at or {}; hh.talks = 5; hh.nights = 8
	love.bond_season(st); return hh
end
local house2, rebel2, plain2
for _, w in ipairs(W.list) do
	local j = J.of(w)
	if not house2 and j.drive == "house" and w.status == "single" and math.abs(love.age(w) - 28) < 4 then house2 = w end
	if not rebel2 and j.drive == "transgress" and w.status == "married" then rebel2 = w end
end
local a = deep(house2.id, "exclusive", { house = 3 })
local b = deep(rebel2.id, nil, { marital = 4 }); b.dates, b.talks = 1, 0; b.title = nil; love.bond_season(st)
local c = deep("w31", "exclusive")
local d = deep("w14", "casual")
for _, x in ipairs({ { house2, a }, { rebel2, b }, { W.by_id.w31, c }, { W.by_id.w14, d } }) do
	print(string.format("  %s (drive %s, %s): %s, calls you %s", x[1].first, J.of(x[1]).drive, love.rel(x[2]) or "dating", tostring(x[2].title), tostring(x[2].nick)))
end
print("bond ok")
