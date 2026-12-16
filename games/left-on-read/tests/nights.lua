-- 1.0 slice 4: where you spend the night, what her drive wants, and what can go wrong
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women"); local J = require("game.johari")
math.randomseed(6)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 1e9
print("money label: " .. sim.money(12000))
local function places(id) local t = {}; for _, o in ipairs(love.places(id)) do t[#t + 1] = o.id .. (o.tag and ("[" .. o.tag .. "]") or "") end; return table.concat(t, " ") end
local function setup(id, aff)
	local h = love.h(id); h.stage, h.affection, h.intimate, h.dates, h.nights_s, h.preg, h.jo, h.pull, h.busy = "dating", aff or 70, true, 5, 0, nil, {}, 0, nil
	return h
end
for _, id in ipairs({ "w24", "w02", "w35", "w44" }) do
	local w = W.by_id[id]; setup(id)
	print(string.format("%s (%s, %d, %s): drive %s | %s", w.first, w.status, love.age(w), w.from, J.of(w).drive, places(id)))
end
-- matched vs plain place, over many nights
local function avg(id, loc, protect)
	local a, p, n = 0, 0, 200
	for i = 1, n do
		local h = setup(id, 60)
		local ok = love.hookup(id, protect, true, loc)
		a = a + h.affection - 60; p = p + h.pull
	end
	return a / n, p / n
end
local w = W.by_id.w24; local j = J.of(w)
local good = love.NI.WANTS[j.drive].places[1]
print(string.format("Pallavi (drive %s): her place '%s' affection %+.1f pull %.1f | your place affection %+.1f pull %.1f",
	j.drive, good, select(1, avg("w24", good, false)), select(2, avg("w24", good, false)), select(1, avg("w24", "mine", false)), select(2, avg("w24", "mine", false))))
-- a night where she wants it is noted, and her drive found faster
local h = setup("w24", 60)
local ok, text = love.hookup("w24", false, true, good)
print("first matched night: drive known " .. tostring(J.known(h).drive))
print(text)
-- risks: married woman in her marital bed, 500 nights
local caught, left, ended = 0, 0, 0
for i = 1, 500 do
	local hh = setup("w24", 80)
	love.M_dummy = nil
	W.by_id.w24.status = "married"; hh.ov = nil
	local _, t = love.hookup("w24", true, true, "marital")
	if t:find("husband came home") then caught = caught + 1; if hh.stage == "dating" then left = left + 1 else ended = ended + 1 end end
end
print(string.format("marital bed, 500 nights: caught %d (she left him %d, ended it %d)", caught, left, ended))
print("nights ok")
