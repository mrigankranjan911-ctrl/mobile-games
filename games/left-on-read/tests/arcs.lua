-- 0.6.0: the story women's lives, played through 5 years.
-- Together with Zoya, Radhika, Shreya and Naina from the start (answering with option 1);
-- never met the other four. Prints what happens, and checks ages, returns and long distance.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
math.randomseed(tonumber(arg[1] or "7"))
local st = sim.new_game({ first = "Arjun", age = 30, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "zen", "casanova" },
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 5000000
st.chaos = 1
local mine = { "w13", "w31", "w17", "w18" }
for _, id in ipairs(mine) do
	local h = st.her[id]
	h.stage, h.affection, h.interest, h.dates, h.met_year = "dating", 90, 80, 4, st.year
end
local seen = {}
for season = 1, 30 do
	local this = st.season + st.year * 10
	while sim.can_act(1) and st.season + st.year * 10 == this do
		for _, id in ipairs(mine) do
			local h = st.her[id]
			if h.ask == "arc" then
				local q = love.arc_q(id)
				local ok, t = love.arc_answer(id, 1)
				print(string.format("  y%d s%d  %s asked: %s\n      -> %s", st.year, st.season, W.by_id[id].first, q.ask.q, (t:gsub("\n\n", " | "))))
			elseif h.ask == "preg" then love.preg_decide(id, "in")
			elseif h.ask then love.answer_ask(id, true) end
			if love.together(id) and h.dates_season == 0 then h.dates_season = 2 end    -- keep her happy
		end
		sim.do_action("work")
		st.season_report = nil
	end
	for _, l in ipairs(st.log or {}) do
		if not seen[l] then seen[l] = true end
	end
end
print("\nstory log (newest first):")
for i, l in ipairs(st.log) do if i <= 40 then print("  " .. l.y .. " s" .. l.s .. "  " .. l.t) end end
print("\nwhere they are after 5 years:")
for id in pairs(love.ARCS) do
	local w, h = W.by_id[id], st.her[id]
	print(string.format("  %-8s age %d (was %d)  %-9s %s%s  work: %s  status: %s%s%s", w.first, love.age(w), w.age, h.stage,
		h.away and "(away) " or "", h.rel or "", w.work, w.status, w.kid and ("  kid: " .. w.kid) or "", love.badge(id) and ("  badge: " .. love.badge(id)) or ""))
end
-- a pool woman nobody matched stays her profile age; new women aren't on the app without photos
print("\npool woman age static:", love.age(W.by_id["w45"]) == W.by_id["w45"].age, " new woman visible:", love.visible(W.by_id["w60"]))
-- save, reload: overrides come back
local saved = sim.state()
love.restore_all()
sim.on_load(saved)
print("after reload, Radhika's work:", W.by_id["w31"].work)
print("arcs ok")
