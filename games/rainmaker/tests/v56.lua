-- 0.5.6: SIs don't mind software sold direct; services at their own clients do; they warn before they
-- walk. Her read, and watching a woman on the app.
-- Usage: lua5.1 tests/v56.lua <game dir>
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); local city = require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local B = require("game.biz")
local P = require("game.partners")
local R = require("game.romance")
local W = require("game.world")
local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
ui.init()

sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 99 })
local s = sim.state()
s.player.savings = 50000
sim.found("Prodco", "prd_agents", 400, 0)
local co = s.co
co.cash = 50000; co.brand = 80; co.office = 4
for _, pr in ipairs(co.products) do pr.live = true; pr.dev = 100; pr.quality = 80 end
check(#B.live_offerings() > 0, "a live product")

-- incumbency: some big clients have an SI, small ones never
local big, withsi = 0, 0
for _, cl in ipairs(s.clients) do
	if cl.size == "sme" or cl.size == "mid" then check(P.incumbent(cl) == nil, "no SI at small clients") end
	if cl.size == "ent" then big = big + 1; if P.incumbent(cl) then withsi = withsi + 1 end end
end
print("enterprises with an incumbent SI: " .. withsi .. " of " .. big)
check(withsi > big * 0.2 and withsi < big * 0.9, "a sensible share of enterprises have an SI")

-- sign a global SI
local gsi
for _, si in ipairs(P.ensure()) do if si.tier == 3 then gsi = si break end end
gsi.rel = 50; P.meet(gsi)
check(gsi.status == "partner", "signed a global SI")
local start = gsi.rel

-- win software direct at every enterprise they work with: they should be pleased, not annoyed
local n = 0
for _, cl in ipairs(s.clients) do
	if n >= 6 then break end
	if P.incumbent(cl) == gsi and cl.status ~= "client" then
		local d = B.new_deal(cl, "prd_agents", "outbound"); d.ready = true
		B.close(d, 0, "theirs"); n = n + 1
	end
end
print(string.format("%d software wins at their clients: relationship %d -> %d", n, start, gsi.rel))
check(n > 0 and gsi.rel >= start, "software sold direct doesn't annoy the SI")

-- run eight quarters as a pure product company, meeting them every other quarter
local lapsed = false
for q = 1, 8 do
	for _, cl in ipairs(s.clients) do
		if cl.size == "ent" and cl.status ~= "client" and math.random() < 0.15 then
			local d = B.new_deal(cl, "prd_agents", "outbound"); d.ready = true; B.close(d, 0, "theirs")
		end
	end
	if q % 2 == 0 then P.meet(gsi) end
	city.end_quarter(); while app.has_popup() do app.close_popup() end
	if gsi.status ~= "partner" then lapsed = true end
end
print("after 8 quarters as a product company: " .. gsi.status .. ", relationship " .. math.floor(gsi.rel) .. ", deals " .. gsi.deals .. ", won " .. gsi.won)
check(not lapsed, "a product company keeps its SI")
print("why: " .. tostring(P.why(gsi)))

-- services direct at their client: they mind, but the hit is capped per quarter
B.add_offering("svc_data")
local before = gsi.rel
local hits = 0
for _, cl in ipairs(s.clients) do
	if hits >= 5 then break end
	if P.incumbent(cl) == gsi and cl.status ~= "client" then
		local d = B.new_deal(cl, "svc_data", "outbound"); d.ready = true; B.close(d, 0, "theirs"); hits = hits + 1
	end
end
print(string.format("%d services wins at their clients: relationship %d -> %d", hits, before, gsi.rel))
check(hits == 0 or (gsi.rel < before and before - gsi.rel <= 10), "services direct annoys them, capped at 10 a quarter")

-- below 25: a warning first, then they walk a quarter later
gsi.rel = 20; gsi.warned = nil; gsi.touched = s.q
local rep = {}
P.quarter(rep)
check(gsi.status == "partner" and rep.si_warn == gsi.name, "a warning before they walk")
s.q = s.q + 1
rep = {}
P.quarter(rep)
check(gsi.status == "lapsed", "they walk if ignored after the warning")

-- her read and watching her
R.app_profiles()
local w
for _, x in ipairs(s.women) do if x.city == s.city and x.rom.status == "unmet" and x.age and (not w or x.age < w.age) then w = x end end
s.player.age = 41
local read = R.read(w)
print("--- read on " .. w.name .. ", " .. w.age)
for _, l in ipairs(read) do print("  " .. l) end
local txt = table.concat(read, " ")
check(txt:find("usually dates men") and txt:find("likes you back about"), "the read explains age and odds")
-- pull closes the age gap, and past 75 it's gone (0.5.7)
local low = R.gap_factor(w)
s.player.looks, s.player.fitness, s.player.reputation = 95, 95, 100
s.player.charisma = 90
local hi_pull = R.pull()
print(string.format("gap factor: %.2f at low pull, %.2f at pull %d", low, R.gap_factor(w), hi_pull))
check(low < 0.5 and (hi_pull < 75 or R.gap_factor(w) == 1), "enough pull removes the age gap")
check(R.gap_factor(w) > low, "pull softens the gap")
R.watch(w, true)
local list = R.app_profiles()
check(list[1] == w, "a watched woman comes first on the app")
w.passed, w.pass_by = s.q - 3, "her"
rep = {}
R.quarter_end(rep)
check(rep.fav_back and rep.fav_back[1]:find(w.name, 1, true), "you hear when she's back")
-- the swipe screen draws with the new buttons
w.passed = nil
app.go("swipe")
local found = false
for _, b in ipairs(ui._buttons()) do if b.label:find("why?", 1, true) then found = true end end
check(found, "the app card has the why button")
print("v56 ok")
