-- 1.2: her voice in the dynamic you have. Every role has every situation; places and venues override.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women")
math.randomseed(21)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
local VO = love.VO
local n, roles = 0, 0
for r, R in pairs(VO.ROLES) do
	roles = roles + 1
	for _, k in ipairs({ "night_raw", "night_safe", "date", "call" }) do assert(R[k] and #R[k] >= 5, r .. " " .. k); n = n + #R[k] end
	for _, l in pairs(R.at) do assert(#l >= 4, r); n = n + #l end
	for _, l in pairs(R.date_at) do assert(#l >= 4, r); n = n + #l end
end
print(roles .. " dynamics, " .. n .. " lines")
-- the same woman, different dynamics
local h = love.h("w41"); h.stage = "dating"
local function say(label, sit, o) print("  " .. label .. ": " .. tostring(love.voice(W.by_id.w41, h, sit, o))) end
h.her_nick, h.title = "mummy", "indulge"
print("Vandana, you call her mummy:")
say("raw night, hotel", "night", { raw = true, at = "hotel" }); say("protected night", "night", { raw = false }); say("fine dining", "date", { at = "fine" }); say("call", "call")
h.her_nick, h.title = nil, "hubby"
print("Vandana, the husband he never was:")
say("raw night, marital bed", "night", { raw = true, at = "marital" }); say("picnic", "date", { at = "picnic" }); say("call", "call")
h.her_nick, h.title = nil, "detour"
print("Vandana, her detour:")
say("raw, somewhere risky", "night", { raw = true, at = "risky" }); say("drive", "date", { at = "drive" })
-- no repeats until the list runs out
h.her_nick, h.title, h.vlast = nil, "equal", {}
local seen, rep = {}, 0
for i = 1, 5 do local l = love.voice(W.by_id.w41, h, "call"); if seen[l] then rep = rep + 1 end; seen[l] = true end
print("five calls, repeats: " .. rep)
-- no dynamic, no voice
h.her_nick, h.title = nil, nil
print("no dynamic yet: " .. tostring(love.voice(W.by_id.w41, h, "call")))
print("voice ok")
