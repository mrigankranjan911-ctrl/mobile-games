-- 1.2: her life before you, holidays and work away, her husband's week
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women")
math.randomseed(14)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
local missing = 0
for _, w in ipairs(W.list) do if not love.past(w.id) then missing = missing + 1; print("no past: " .. w.id) end end
print(#W.list .. " women, " .. missing .. " without a past")
-- ten years of trips: how many seasons away, by kind of woman
local away, work, hol, seasons = {}, {}, {}, 60
for i = 1, seasons do
	love.plan_trips(st)
	for _, w in ipairs(W.list) do
		local h = st.her[w.id]
		if love.on_trip(h) then
			away[w.id] = (away[w.id] or 0) + 1
			if h.trip.kind == "work" then work[w.id] = (work[w.id] or 0) + 1 else hol[w.id] = (hol[w.id] or 0) + 1 end
		end
	end
	st.season = st.season + 1; if st.season > 6 then st.season = 1; st.year = st.year + 1 end
end
local function show(id) local w = W.by_id[id]; print(string.format("  %-9s %2d %-9s %s: %d seasons away in 10 years (%d holiday, %d work)", w.first, love.age(w), w.status, w.work, away[id] or 0, hol[id] or 0, work[id] or 0)) end
for _, id in ipairs({ "w02", "w15", "w21", "w26", "w30", "w35", "w44", "w50", "w89", "w28" }) do show(id) end
local groups = { married = { 0, 0 }, ["19-21"] = { 0, 0 }, ["22-29"] = { 0, 0 }, ["30-44"] = { 0, 0 }, ["45+"] = { 0, 0 } }
for _, w in ipairs(W.list) do
	local a = love.age(w)
	local g = w.status == "married" and "married" or (a <= 21 and "19-21" or (a <= 29 and "22-29" or (a <= 44 and "30-44" or "45+")))
	groups[g][1] = groups[g][1] + (away[w.id] or 0); groups[g][2] = groups[g][2] + 1
end
for _, g in ipairs({ "19-21", "22-29", "30-44", "45+", "married" }) do print(string.format("  %-8s average %.1f seasons a year away", g, groups[g][1] / groups[g][2] / 10)) end
-- her husband's week
local nat = st.her.w30
local home = 0
for i = 1, 200 do love.plan_trips(st); st.slot = (i % 8) + 1; if love.husband_home(W.by_id.w30, nat) then home = home + 1 end end
print("Natasha's husband home " .. home / 2 .. "% of the time (her life says he's always travelling)")
nat.stage, nat.affection, nat.intimate = "dating", 80, true
nat.hub = { true, true }; st.slot = 2
local blocked
for _, o in ipairs(love.places("w30")) do if o.id == "marital" then blocked = o.tag end end
print("marital bed while he's home: " .. tostring(blocked) .. " | night there: " .. select(2, love.hookup("w30", true, true, "marital")))
print("lives ok")
