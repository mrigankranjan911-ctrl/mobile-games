-- 1.3: background, body count, her confidence, how far she follows your lead, your window, date pacing
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women")
math.randomseed(31)
local st = sim.new_game({ first = "Arjun", age = 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = {}, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
st.player.money = 1e9
-- the cast
local virgins, vstrong, expflex = 0, 0, 0
for _, w in ipairs(W.list) do
	local bc, sg, m = love.body_count(w), love.strength(w), love.mould(w)
	if bc == 0 then virgins = virgins + 1; if sg >= 60 then vstrong = vstrong + 1 end end
	if bc >= 3 and m >= 50 then expflex = expflex + 1 end
end
print(string.format("%d women: %d virgins (%d of them very sure of what they like), %d experienced women (3+) who still follow your lead", #W.list, virgins, vstrong, expflex))
for _, id in ipairs({ "w01", "w04", "w30", "w44", "w75", "w37", "w02", "w43", "w24", "w17" }) do
	local w = W.by_id[id]; local lv, bg = love.background(w)
	print(string.format("  %-8s %2d %-28s wealth %d | body count %2d | confidence %2d | %s (%d)", w.first, w.age, bg, lv, love.body_count(w), love.strength(w), love.mould_word(w), love.mould(w)))
end
-- twelve nights playing house, raw, with a woman who doesn't want either: who takes to it?
local function run(id)
	local h = love.h(id)
	h.stage, h.affection, h.intimate, h.pull, h.adopt_place, h.adopt_raw, h.adopt_role, h.mo, h.nights, h.title, h.her_nick = "dating", 75, true, 60, nil, nil, nil, nil, 0, nil, nil
	local first
	for i = 1, 12 do
		h.nights_s, h.preg, h.busy = 0, nil, nil
		local ok, t = love.hookup(id, false, true, "house")
		if not first and (h.adopt_place and h.adopt_place.house) then first = i end
	end
	return first, h.adopt_raw
end
print("twelve nights playing house, raw (50 runs each): took to it by night")
for _, id in ipairs({ "w30", "w44", "w37", "w34" }) do
	local took, raw, sum = 0, 0, 0
	for r = 1, 50 do local f, rw = run(id); if f then took = took + 1; sum = sum + f end; if rw then raw = raw + 1 end end
	print(string.format("  %-8s (%s): took to playing house in %d%% of runs (around night %.1f); stopped wanting protection in %d%%", W.by_id[id].first, love.mould_word(W.by_id[id]), took * 2, took > 0 and sum / took or 0, raw * 2))
end
-- your window, over seasons
st.player.his = nil
local h = love.h("w30"); h.stage, h.her_nick, h.affection, h.intimate = "dating", "wifey", 80, true
for season = 1, 4 do
	for i = 1, 4 do h.nights_s, h.preg = 0, nil; love.hookup("w30", false, true, "house") end
	local out = love.his_window(st)
	local sv, seen = love.his_view()
	print(string.format("season %d: you see yourself as %s%s", season, tostring(sv), #out > 0 and ("   [" .. out[1] .. "]") or ""))
end
-- her date requests: never two within two slots
local asks, close = 0, 0
local last
local hh = love.h("w31"); hh.stage, hh.affection, hh.dates = "dating", 80, 4
for t = 1, 400 do
	st.tick = t; hh.inv, hh.inv_n = nil, 0
	love.invites(st)
	if hh.inv and hh.inv.k == "date" then asks = asks + 1; if last and t - last < 2 then close = close + 1 end; last = t end
end
print(string.format("date requests over 400 slots: %d, %d within two slots of the last", asks, close))
print("mould ok")
