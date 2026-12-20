-- Is the loop closed? Plays whole wagers with three kinds of player. Usage: lua5.1 tests/bot.lua . [runs]
package.path = (arg[1] or ".") .. "/?.lua;" .. package.path
local sim = require("game.sim"); local auto = require("game.auto"); local W = require("game.women"); local D = require("game.data")
local N = tonumber(arg[2] or 200)
local function trial(policy, chaos, dv, legacy)
	local win, lost, time, del, years, rungs, top, gone, falls, cards, notice, jobs, asks = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local fates = {}
	for i = 1, N do
		math.randomseed(i * 7919)
		sim.new(auto.devil(dv), legacy, { chaos = chaos }); sim.begin(sim.suggest())
		auto.run(policy)
		local S = sim.state()
		if S.over == "won" then win = win + 1; years = years + sim.year() elseif S.over == "lost" then lost = lost + 1 else time = time + 1 end
		del = del + sim.delivered(); jobs = jobs + S.stats.jobs; asks = asks + S.stats.asks; notice = notice + S.notice
		for _, id in ipairs(S.picked) do local w = S.w[id]; rungs = rungs + w.rung; if w.rung == 5 then top = top + 1 end; if w.gone then gone = gone + 1 end; local f = sim.fate(id); fates[f] = (fates[f] or 0) + 1 end
	end
	local f = {}; for k, v in pairs(fates) do f[#f + 1] = k .. " " .. math.floor(v / N * 10) / 10 end; table.sort(f)
	print(string.format("%-7s %-6s %-9s won %3d%% (year %4.1f) lost %3d%% time %3d%% | commissions %.1f | rung %.1f, at top %.1f, poached %.1f | jobs %d asks %d notice %d | %s",
		policy, chaos, (dv and (dv.temper or dv.home) or ""), win * 100 / N, win > 0 and years / win or 0, lost * 100 / N, time * 100 / N, del / N, rungs / N / 5, top / N, gone / N, jobs / N, asks / N, notice / N, table.concat(f, ", ")))
	return win / N
end
local good = trial("good", "normal")
local cas = trial("casual", "normal"); trial("casual", "calm"); trial("casual", "wild")
local town = trial("townie", "normal")
local idle = trial("idle", "normal")
trial("good", "calm"); trial("good", "wild"); trial("good", "normal", nil, { n = 3 })
if arg[3] ~= "check" then for _, t in ipairs(D.TEMPER) do trial("good", "normal", { temper = t.id }) end
for _, h in ipairs(D.HOMES) do trial("good", "normal", { home = h.id }) end end
if arg[3] == "check" then assert(cas > 0.4 and cas < 0.85, "casual play"); assert(good > 0.4, "good play"); assert(town < 0.1, "asking must matter"); assert(idle < 0.05, "idling must lose"); print("loop ok") end
