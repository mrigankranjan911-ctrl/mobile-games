-- 1.9: nights with texture: the scene, the spark, the after, the morning text, her requests, the work cost
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local J = require("game.johari")
local SC = love.SC
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
local function new(seed)
	math.randomseed(seed or 5)
	return sim.new_game({ first = "Arjun", age = 30, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 2 })
end
local function lover(s, id)
	local h = s.her[id]
	h.stage, h.matched, h.affection, h.interest, h.dates, h.good, h.id = "dating", true, 80, 80, 4, 4, id
	h.intimate, h.nights, h.ready_after = true, 2, 0
	return W.by_id[id], h
end
local function find(pred) for _, w in ipairs(W.list) do if W.has_photos(w) and w.status ~= "married" and pred(w) then return w end end end

local s = new(3)
local fire = find(function(w) return SC.kind(w, s.her[w.id]) == "fire" end)
local comfort = find(function(w) return SC.kind(w, s.her[w.id]) == "comfort" end)
local wf, hf = lover(s, fire.id)
local ok, t = love.hookup(fire.id, true, true, "mine")
local paras = 0; for _ in t:gmatch("\n\n") do paras = paras + 1 end
check("a night is a scene: arrival, meeting, the fade, how it felt", ok and paras >= 4, t:sub(1, 160) .. "...")
check("and then the after is yours to choose", s.after_night and s.after_night.id == fire.id)
-- the same night over and over: fire fades
for i = 1, 6 do s.tick = (s.tick or 0) + 3; hf.nights_s = 0; love.hookup(fire.id, true, true, "mine") end
local wword = SC.spark_word(hf, wf)
check("the same night again and again: a woman who wants fire goes flat", hf.spark < 45 and wword == "Going flat", hf.spark .. " " .. wword)
local sp = hf.spark
s.tick = s.tick + 3; hf.nights_s = 0; love.hookup(fire.id, false, true, "hotel")
check("something new brings it back", hf.spark > sp, sp .. " -> " .. hf.spark)
-- comfort women turn sameness into comfort
local wc, hc = lover(s, comfort.id)
for i = 1, 8 do s.tick = (s.tick or 0) + 3; hc.nights_s = 0; love.hookup(comfort.id, true, true, "mine") end
local cword = SC.spark_word(hc, wc)
check("a woman who wants comfort builds it from sameness", (hc.comfort or 0) >= 40 and (cword == "Comfortable" or cword == "Warm"), cword .. ", comfort " .. (hc.comfort or 0))
-- a season apart rekindles
hf.spark, hf.nights_s = 30, 0
SC.season(s)
check("a season apart rekindles a little", hf.spark > 30, tostring(hf.spark))
-- the after
local a0 = hc.affection
SC.after_choose(comfort.id, "talk")
check("talking till it's light feeds her heart", hc.affection == math.min(100, a0 + 3))
a0 = hc.affection
SC.after_choose(comfort.id, "go")
check("leaving before morning hurts a woman who wants more", hc.affection == a0 - 3)
-- the morning text
hf.morning = "Still thinking about last night."
local feed0 = #(s.feed or {})
love.tick(s)
check("her morning text arrives the next slot", #(s.feed or {}) > feed0 and hf.morning == nil)
-- her requests for next time
hf.req_next = { loc = "hers", by = (s.tick or 0) + 3 }
local tagged = false
for _, o in ipairs(love.places(fire.id)) do if o.id == "hers" and o.tag == "she asked for this" then tagged = true end end
check("what she asked for is tagged when you choose where", tagged)
local spk, aff = hf.spark, hf.affection
hf.nights_s = 0; s.player.money = 1000000
love.hookup(fire.id, true, true, "hers")
check("giving her what she asked for lights her up", hf.req_next == nil and hf.spark >= spk + 10, spk .. " -> " .. hf.spark)
hf.req_next = { loc = "risky", by = s.tick }
s.tick = s.tick + 2
aff = hf.affection
love.tick(s)
check("forgetting it costs a little", hf.req_next == nil and hf.affection == aff - 2)
-- too many nights: no work cost any more (1.10.2, owner)
s.player.perf = 2
hf.nights_s = 6
local _, txt = love.hookup(fire.id, true, true, "mine")
check("late nights no longer cost work points", s.player.perf == 2 and not txt:find("at work tomorrow"), tostring(s.player.perf))
-- nothing explicit: the scenes are fade-to-black
local banned = { "naked", "nude", "topless", "orgasm" }
local clean = true
for _, list in pairs(SC.ARRIVE) do for _, l in ipairs(list) do for _, b in ipairs(banned) do if l:lower():find(b) then clean = false end end end end
for _, l in ipairs(SC.FADE) do for _, b in ipairs(banned) do if l:lower():find(b) then clean = false end end end
check("fade-to-black: no explicit words in the scenes", clean)

print(fails == 0 and "v19 ok" or ("v19: " .. fails .. " failed"))
