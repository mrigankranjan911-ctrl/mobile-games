-- Is the game closed, winnable and losable? lua5.1 tests/bot.lua . [runs] [check]
package.path = (arg[1] or ".") .. "/?.lua;" .. package.path
local sim = require("game.sim"); local auto = require("game.auto"); local D = require("game.data")
local N = tonumber(arg[2] or 200)
local function trial(sk, chaos, idle)
	local ends, crowned, first, sum, n3 = {}, 0, 0, {}, 0
	local function add(k, v) sum[k] = (sum[k] or 0) + v end
	for i = 1, N do math.randomseed(i * 7919); sim.new(auto.person(), nil, { chaos = chaos }); local S = sim.state()
		if idle then local g = 0; while not S.over and g < 200 do g = g + 1; S.moves = 0; sim.end_season(); if not auto.queue(0) then break end end
		else auto.run(sk) end
		ends[S.over or "none"] = (ends[S.over or "none"] or 0) + 1
		add("fame5", S.fame); add("mx", S.mx or 0)
		if S.phase == 3 then crowned = crowned + 1; if not S.ruined then first = first + 1 end; add("pt", S.pt); add("iqb", S.iqb); add("khaz", S.khaz); add("ppl", S.ppl); add("danger", sim.danger()); add("works", S.stats.works); add("kids", #S.kids); add("harem", #sim.harem()); add("men", S.men); add("coups", S.coups or 0); add("purse", S.purse); add("camps", S.camps or 0); add("campwon", S.campwon or 0); add("chakra", S.chakra == true and 1 or 0); add("items", sim.owned_n()); local ab = 0; for _, c in ipairs(sim.AB.COURTS) do ab = ab + sim.ab_rel(c.id) end; add("abroad", ab / #sim.AB.COURTS); local r = 0; for _, v in pairs(S.ref) do r = r + v end; add("ref", r) end end
	local e = {}; for k, v in pairs(ends) do e[#e + 1] = k .. " " .. math.floor(v * 100 / N) .. "%" end; table.sort(e)
	io.write(string.format("%-6s %-6s crowned %d%% (first try %d%%), strength %d | ", idle and "idle" or sk, chaos, crowned * 100 / N, first * 100 / N, sum.mx / N)); if crowned > 0 then for _, k in ipairs({ "pt", "iqb", "khaz", "ppl", "danger", "works", "ref", "kids", "harem", "men", "coups", "purse", "camps", "campwon", "chakra", "items", "abroad" }) do io.write(k .. " " .. math.floor(sum[k] / crowned * 10) / 10 .. " ") end end
	print("| " .. table.concat(e, ", ")); return first / N, ends
end
local c = trial(.5, "normal"); local g = trial(1, "normal"); local lo = trial(0, "normal"); trial(.5, "calm"); trial(.5, "wild"); local id = trial(0, "normal", true); auto.heart = -3; trial(.9, "normal"); auto.heart = 1
if arg[3] == "check" then assert(c > .4 and c < .9, "casual"); assert(g > c, "skill must matter"); assert(id < .1, "idling must lose"); print("loop ok") end
