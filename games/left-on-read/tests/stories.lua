-- 1.0 slice 2: the story bank. Every set is full, fills read right, long talks and chat tell them, the guess works.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local J = require("game.johari")
local ST = require("game.stories")
math.randomseed(9)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {},
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
local n, words = 0, 0
for _, q in ipairs({ "open", "blind", "hidden" }) do
	for _, t in ipairs(J.TONES) do
		assert(#ST[q][t] == 10, q .. " " .. t .. " has " .. #ST[q][t])
		for _, x in ipairs(ST[q][t]) do n = n + 1; local _, c = x[1]:gsub("%S+", ""); words = words + c end
	end
end
print(n .. " stories, " .. words .. " words")
-- fills: no braces left, capitals right, for every woman
local bad = 0
for _, w in ipairs(W.list) do
	for _, q in ipairs({ "open", "blind", "hidden" }) do
		for _, t in ipairs(J.TONES) do
			for _, i in ipairs(ST.order(w, q, t, love.age(w))) do
				local s = ST.fill(w, ST[q][t][i][1])
				if s:find("[{}]") or s:find("^my ") or s:find("%. my ") then bad = bad + 1; print("BAD", w.id, s) end
			end
		end
	end
end
print("fills checked, " .. bad .. " bad")
-- the youngest never tell work stories
local young = W.by_id.w02
for _, q in ipairs({ "open", "blind", "hidden" }) do
	for _, t in ipairs(J.TONES) do for _, i in ipairs(ST.order(young, q, t, 19)) do assert(not ST[q][t][i].a or ST[q][t][i].a <= 19) end end
end
-- a dating woman: long talks
local h = love.h("w13"); h.stage, h.affection, h.want_known, h.talks, h.talk_s, h.tales, h.told, h.jo = "dating", 40, true, 0, 0, nil, nil, {}
for i = 1, 6 do h.talk_s = 0; local ok, t = love.deep_talk("w13"); print("talk " .. i .. ": " .. t:sub(1, 90):gsub("\n", " ")) end
print("told:", h.told.open, h.told.blind, h.told.hidden, "can guess:", love.can_guess("w13"))
print("wrong guess:", select(2, love.guess("w13", "witty")), love.can_guess("w13"))
print("right guess:", select(2, love.guess("w13", J.of(W.by_id.w13).blind)))
h.affection = 70
for i = 1, 3 do h.talk_s = 0; local ok, t = love.deep_talk("w13") end
print("trusted, told hidden:", h.told.hidden, "hidden known:", J.known(h).hidden)
print("stories ok")
