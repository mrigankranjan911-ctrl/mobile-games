-- Smoke test for the personal-life layer: meet, date, marry, children, scandals, shopping, travel.
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. package.path
local sim = require("game.sim")
local A = require("game.actions")
local R = require("game.romance")
local L = require("game.life")
local B = require("game.biz")
local U = require("game.util")
math.randomseed(3)
for run = 1, 30 do
	sim.new_game({ school = "elite", ug = "bba", ug_tier = "foreign", mba = "foreign", seed = run })
	local s = sim.state()
	s.player.savings = 5000
	if run % 2 == 0 then sim.found("Lovco" .. run, "svc_ai", 2000, 50) end
	for q = 1, 24 do
		-- a busy social life
		for _ = 1, 5 do
			local ids = { "chat_up", "date_dinner", "invite", "date_club", "workout", "walk", "event", "fly", "date_gala", "child", "family", "shop" }
			local a = A.get(U.pick(ids))
			if a and A.available(a) then
				local t = nil
				if a.target then local ts = A.targets(a); if #ts > 0 then t = ts[1].value end end
				if not a.target or t then
					local r = A.run(a, t)
					if r.shop then L.buy(U.pick({ "c2", "h1", "w2", "s1", "a1" })) end
				end
			end
		end
		for _, w in ipairs(R.known()) do
			local st = w.rom.status
			if st == "dating" then R.ask_exclusive(w) elseif st == "partner" then R.propose(w) elseif st == "engaged" then R.wed(w) end
		end
		local apps = R.app_profiles()
		for i = 1, math.min(3, #apps) do R.swipe(apps[i], true) end
		-- workplace and client romance
		if sim.founder() then
			if #s.co.staff == 0 then for _, c in ipairs(B.candidates("sales", "office", 3)) do if c.sex == "f" then B.hire(c) end end end
			for _, st2 in ipairs(s.co.staff) do if st2.sex == "f" and not st2.rom then R.ask_out(st2); if st2.rom and st2.rom.status == "met" then R.date(st2, "dinner"); R.night(st2) end end end
		end
		for _, c in ipairs(s.contacts) do if c.sex == "f" and not c.rom then R.ask_out(c) break end end
		sim.end_quarter()
	end
	io.write(string.format("run %2d: known %2d, wife %s, kids %d, gossip %3d, items %d, glamour %3d, looks %3d, savings %s\n", run, #R.known(),
		R.wife() and R.wife().name or "-", #s.family.kids, math.floor(s.gossip), #s.player.items, math.floor(L.glamour()), math.floor(s.player.looks), U.money(s.player.savings)))
end
print("love ok")
