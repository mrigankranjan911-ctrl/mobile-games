-- 1.0 slice 3: six moments, four options, her window decides, she remembers, tags show what you know
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women"); local J = require("game.johari")
local MO = require("game.moments")
math.randomseed(4)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 1e9
-- every moment has four options in four different tones
local n = 0
local function chk(m) n = n + 1; assert(#m[3] == 4, m[1]); local seen = {}; for _, o in ipairs(m[3]) do assert(J.TONE_WORD[o[2]], m[1]); assert(not seen[o[2]], m[1] .. " repeats " .. o[2]); seen[o[2]] = true end end
for _, m in ipairs(MO.GENERAL) do chk(m) end
for _, v in pairs(MO.VENUE) do for _, m in ipairs(v) do chk(m) end end
chk(MO.DOOR)
print(n .. " moments checked")
-- a date has 6 moments, one from the venue
local w = W.by_id.w35; local h = love.h("w35"); local j = J.of(w)
h.stage, h.yes, h.affection, h.jo = "dating", nil, 40, { blind = true }
local d = love.start_date("w35", "fine")
print("moments: " .. #d.beats .. ", venue moment: " .. d.beats[5][1] .. ", last: " .. d.beats[6][1])
-- tags on the first moment
local tags = {}
for i, o in ipairs(d.beats[1][3]) do tags[#tags + 1] = o[2] .. "=" .. tostring((love.option_tag(d, i))) end
print("tags: " .. table.concat(tags, ", "))
-- pick her trigger wherever it's offered, otherwise option 1
local trig = 0
for k = 1, #d.beats do
	local pick = 1
	for i, o in ipairs(d.beats[d.step][3]) do if o[2] == j.blind then pick = i end end
	local dd, react = love.date_pick(d, pick)
	if d.beats[d.step - 1][3][pick][2] == j.blind then trig = trig + 1 end
end
local r = love.finish_date(d)
print("trigger used " .. trig .. " times, result " .. r.res)
local m = 0; for _ in pairs(h.mem or {}) do m = m + 1 end
print("she remembers " .. m .. " moments")
-- a remembered moment shows its tag next time
for key, v in pairs(h.mem) do
	local id, i = key:match("^(.-)#(%d)$")
	local beat
	for _, x in ipairs(MO.GENERAL) do if x[1] == id then beat = x end end
	if beat and beat[3][tonumber(i)][2] ~= j.blind and beat[3][tonumber(i)][2] ~= j.hidden then
		local fake = { id = "w35", beats = { beat }, step = 1, trig = 0 }
		print("remembered: " .. beat[2] .. " / " .. beat[3][tonumber(i)][1] .. " -> " .. tostring((love.option_tag(fake, tonumber(i)))))
		break
	end
end
print("dates ok")
