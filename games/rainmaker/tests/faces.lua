-- Every person's name should fit the face's ethnicity; romance only within the age window.
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. package.path
local sim = require("game.sim")
local W = require("game.world")
local R = require("game.romance")
local B = require("game.biz")
local D = require("game.data")
sim.new_game({ school = "private", ug = "btech", ug_tier = "t2", mba = "none", seed = 5 })
local s = sim.state()
for _, city in ipairs(D.CITIES) do
	s.city = city.id
	for _ = 1, 6 do W.meet_random({ { "client", 3 }, { "investor", 1 }, { "press", 1 }, { "peer", 1 } }) end
end
local n = 0
for _, c in ipairs(s.contacts) do
	local info = W.pt_info(c.pt)
	n = n + 1
	if n <= 30 then print(string.format("%-28s %-8s %-18s %s", c.name, c.kind, info and info.eth or "?", c.age and ("age " .. c.age) or "")) end
end
for _, cand in ipairs(B.candidates("sales", "office", 6, "london")) do print("candidate", cand.name, W.pt_info(cand.pt).eth, cand.age or "") end
for _, city in ipairs(D.CITIES) do
	R.ensure_city(city.id)
	s.city = city.id
	local eligible = #R.app_profiles()
	print(city.id, "eligible on the app at age " .. s.player.age .. ": " .. eligible)
end
for i = 1, 12 do local w = s.women[i * 30] print(w.name, w.eth, w.age, w.city) end
s.player.age = 45
s.city = "delhi"
print("at 45, eligible in Delhi:", #R.app_profiles())
