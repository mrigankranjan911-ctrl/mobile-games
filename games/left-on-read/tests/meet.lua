-- 0.7.0: meeting women off the app. Plays 4 years, says yes to every meeting, and to every rishta engagement.
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local meet = require("game.meet")
W.has_photos = function() return true end        -- the new women's photos may not be in yet
math.randomseed(tonumber(arg[1] or "4"))
local st = sim.new_game({ first = "Arjun", age = 27, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
	photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 4000000
local count, results = {}, {}
for k = 1, 8 * 6 * 4 do
	sim.do_action(k % 4 == 0 and "friends" or "work")
	st.season_report = nil
	while true do
		local m = meet.next_meet()
		if not m then break end
		local how = (m.title == "A rishta") and "rishta" or "?"
		local r = m.buttons[1][2] and m.buttons[1][2]() or "(no choice)"
		results[#results + 1] = string.format("%d s%d  %s | %s", st.year, st.season, m.text:sub(1, 70), r)
	end
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		if h.rishta then h.dates_season = 2; h.affection = math.max(h.affection, 60) end
		if h.rishta and h.rishta.phase == "engage" then
			h.affection = math.max(h.affection, 40)
			print(string.format("  %d s%d  rishta with %s -> %s", st.year, st.season, w.first, select(2, meet.rishta_answer(w.id, true))))
		end
	end
end
for i = 1, math.min(14, #results) do print("  " .. results[i]) end
local by = {}
for _, w in ipairs(W.list) do
	local h = love.h(w.id)
	if h.met_via then by[h.met_via] = (by[h.met_via] or 0) + 1 end
end
for k, v in pairs(by) do print("met via " .. k .. ": " .. v) end
for _, w in ipairs(W.list) do
	local h = love.h(w.id)
	if h.rel == "married" or h.rel == "engaged" then print("  " .. w.first .. " " .. h.rel .. " (" .. tostring(h.met_via) .. ")") end
end
-- unmatch: a woman who's been silent 4 months
local w = W.by_id["w11"]; local h = love.h("w11")
h.stage, h.turn, h.last_her_tick = "matched", "her", st.tick - 20
print("can unmatch Kavya after 20 slots of silence:", meet.can_unmatch("w11"))
meet.unmatch("w11"); print("after unmatch:", h.stage)
print("meet ok")
