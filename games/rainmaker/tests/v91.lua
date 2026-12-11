-- 0.9.1: art pack v6 (32 young actresses, a mix of stars, rising stars and newcomers) and careers
-- that move with every film. Usage: lua5.1 tests/v91.lua <game dir> [out dir for screen dumps]
local dir, outdir = arg[1] or ".", arg[2]
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local F = require("game.films")
local D = require("game.data")
local U = require("game.util")
local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
local function shot(name) if outdir then G.dump(outdir .. "/" .. name .. ".json", ui.root) end end
ui.init()
sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 911 })
local s = sim.state()
s.player.savings = 60000
sim.found("Reel", "fm_ads", 50000, 0)
app.go("work")

local all = F.actresses()
check(#all == 80, "80 actresses (" .. #all .. ")")
local rows, ages = { 0, 0, 0 }, {}
for _, w in ipairs(all) do
	if w.star > 48 then
		rows[w.row] = rows[w.row] + 1
		check(w.age >= 19 and w.age <= 24, w.name .. " is 19-24")
		local fh = io.open(dir .. "/assets/portraits/" .. w.pt .. ".jpg"); check(fh, "portrait " .. w.pt); fh:close()
		check(D.WANTS[w.wants], "a known want")
		local ok = false
		for _, p in ipairs(D.PERSONAS) do if p.id == w.persona then ok = true end end
		check(ok, "a known persona: " .. tostring(w.persona))
	end
end
check(rows[1] == 8 and rows[2] == 12 and rows[3] == 12, "the new 32: 8 stars, 12 rising, 12 newcomers")
-- older games get them too
for i = #s.women, 1, -1 do if s.women[i].star and s.women[i].star > 48 then table.remove(s.women, i) end end
local n48 = 0
for _, x in ipairs(s.women) do if x.star then n48 = n48 + 1 end end
check(n48 == 48, "(an older game)")
sim.migrate()
check(#F.actresses() == 80, "an older game gets the new 32")
-- careers
local nw
for _, w in ipairs(F.actresses()) do if w.row == 3 and not nw then nw = w end end
local p0, f0 = nw.pull, nw.fee
F.career_move(nw, "Hit")
check(nw.pull == p0 + 7 and nw.fee > f0 * 1.7, "a hit makes a newcomer: pull +7, fee nearly doubles (" .. U.money(f0) .. " -> " .. U.money(nw.fee) .. ")")
F.career_move(nw, "Blockbuster")
check(nw.row == 2, "two hits and she's a rising star (pull " .. nw.pull .. ")")
local guard = 0
while nw.row ~= 1 and guard < 10 do F.career_move(nw, "Hit"); guard = guard + 1 end
check(nw.row == 1, "a run of hits makes her a star after " .. guard .. " more")
print(string.format("%s: newcomer at pull %d (%s) -> star at %d (%s) after %d films", nw.name, p0, U.money(f0), nw.pull, U.money(nw.fee), nw.films))
local star
for _, w in ipairs(F.actresses()) do if w.row == 1 and w.star <= 48 and not star then star = w end end
local sp = star.pull
F.career_move(star, "Hit")
check(star.pull == sp + 1, "a hit barely moves a star")
star.pull = 80
F.career_move(star, "Flop")
check(star.row == 2 and star.pull == 77, "a flop knocks a fading star off the A-list")
-- in a real release
local w = F.actresses()[60]
local a = F.actors()[3]
local f = F.greenlight("small", "romance", w, a, "hindi", F.creatives("director")[2], F.creatives("writer")[2])
f.status, f.quality, f.paid = "releasing", 90, f.cost
local wp = w.pull
F.quarter({})
check(w.films == 1 and w.last == f.verdict, "her career records the film: " .. f.verdict .. ", pull " .. wp .. " -> " .. w.pull)
-- the casting list
app.go("work")
app.cast_actress("mid", "drama", "hindi"); app.refresh(); shot("cast_all")
while app.has_popup() do app.close_popup() end
app.cast_actress("mid", "drama", "hindi", 3); app.refresh(); shot("cast_newcomers")
local saw = 0
local filt = false
for _, b in ipairs(ui._buttons()) do if b.label == "" then saw = saw + 1 end; if b.label == "Show everyone" then filt = true end end
check(saw >= 5 and filt, "newcomers listed, with a way back to everyone")
print("v91 ok")
