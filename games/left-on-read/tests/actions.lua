-- 1.4: the number on the tile is exactly what you get
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local D = require("game.data")
math.randomseed(2)
local bad = 0
for _, traits in ipairs({ {}, { "bookworm", "gymrat" }, { "charismatic", "zen" }, { "workaholic" } }) do
	sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = traits, hobbies = { "reading", "music" }, ambition = "famous",
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	local st = sim.state(); st.player.money = 1e9
	for round = 1, 3 do
		for _, a in ipairs(D.ACTIONS) do
			if sim.can_act(1) then
				local e = sim.action_effects(a.id)
				local before = {}; for k, v in pairs(st.player.stats) do before[k] = v end
				local sb = st.player.stress
				local season0 = st.season
				sim.do_action(a.id)
				local same = st.season == season0
				for k, v in pairs(same and e.g or {}) do
					local want = math.max(0, math.min(100, before[k] + v))
					if math.abs(st.player.stats[k] - want) > 0.001 then bad = bad + 1; print("MISMATCH", a.id, k, v, st.player.stats[k] - before[k]) end
				end
				if e.stress and same then
					local want = math.max(0, math.min(100, sb + e.stress))
					-- the season end can also move stress; only check when no season ended
					if math.abs(st.player.stress - want) > 0.001 then bad = bad + 1; print("STRESS", a.id, e.stress, st.player.stress - sb) end
				end
			end
		end
	end
end
local e = sim.action_effects("read")
print("read now shows Intelligence +" .. tostring(e.g.intel) .. ", and gives exactly that")
print(bad == 0 and "actions ok" or ("actions FAILED " .. bad))
