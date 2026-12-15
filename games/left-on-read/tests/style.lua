-- 0.8.0: style, EMIs, repossession, hidden looks, and what they do to different women.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local STYLE = require("game.style")
require("game.meet")
math.randomseed(2)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {},
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
local p = st.player
p.money = 2500000
local naina, farah = W.by_id["w18"], W.by_id["w38"]
local function pulls(tag)
	print(string.format("%-34s style %3d  net worth %-10s Naina %+5.1f  Farah %+5.1f  family %+.2f", tag, STYLE.score(), sim.money(STYLE.net_worth()),
		love.attraction(naina), love.attraction(farah), STYLE.family_odds()))
end
pulls("start")
print(STYLE.buy("bmw3", true))
pulls("BMW on EMI, rented flat")
print("look:", STYLE.mix() and STYLE.mix().name)
-- broke: miss two EMIs
p.money = -10000
for i = 1, 2 do for _, l in ipairs(STYLE.season(p)) do print("  " .. l) end end
pulls("after repossession")
p.money = 20000000
STYLE.buy("seiko"); print(select(2, STYLE.buy("brooks")))
pulls("Seiko + Brooks")
print("living cost renting:", sim.living_cost()); STYLE.buy("dwarka", true); print("living cost owning:", sim.living_cost(), " EMIs:", STYLE.emi_total())
print("style ok")
