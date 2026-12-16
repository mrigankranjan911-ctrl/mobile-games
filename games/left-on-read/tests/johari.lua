-- 1.0 slice 1: every woman has a window; triggers land, the hidden side backfires early and pays later
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local J = require("game.johari")
math.randomseed(5)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {},
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
-- variety across the cast
local combos, drives, bad = {}, {}, 0
for _, w in ipairs(W.list) do
	local j = J.of(w)
	if j.blind == j.open or j.hidden == j.open or j.hidden == j.blind or not J.DRIVE_NAME[j.drive] then bad = bad + 1 end
	combos[j.open .. j.blind .. j.hidden] = true
	drives[j.drive] = (drives[j.drive] or 0) + 1
end
local n = 0; for _ in pairs(combos) do n = n + 1 end
print(#W.list .. " women, " .. n .. " different windows, " .. bad .. " broken")
local dl = {}; for d, c in pairs(drives) do dl[#dl + 1] = d .. " " .. c end; table.sort(dl); print("drives: " .. table.concat(dl, ", "))
-- chat: a matched woman; blind tone vs her open tone, over many runs
local function trial(tone, aff, stage)
	local tot = 0
	for i = 1, 300 do
		local h = love.h("w35")
		h.stage, h.affection, h.interest, h.exch, h.turn, h.jo, h.last_tone, h.talks = stage or "matched", aff or 30, 50, 4, "me", {}, nil, 0
		love.reply("w35", tone)
		tot = tot + h.interest - 50
	end
	return tot / 300
end
local j = J.of(W.by_id.w35)
print("Emma: open " .. j.open .. ", blind " .. j.blind .. ", hidden " .. j.hidden .. ", drive " .. j.drive)
print(string.format("interest change: open %.1f | blind %.1f | hidden early %.1f | hidden trusted %.1f", trial(j.open), trial(j.blind), trial(j.hidden), trial(j.hidden, 70, "dating")))
-- discovery
local h = love.h("w35"); h.stage, h.jo, h.exch, h.turn, h.notes = "matched", {}, 0, "me", {}
for i = 1, 8 do h.turn = "me"; love.reply("w35", (i % 2 == 0) and j.blind or j.open) end
local k = J.known(h)
print("after 8 replies: open known " .. tostring(k.open) .. ", blind " .. tostring(k.blind), "tag:", love.tone_tag("w35", j.blind))
for _, nn in ipairs(h.notes) do print("  note: " .. nn) end
print("johari ok")
