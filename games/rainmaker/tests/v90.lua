-- 0.9.0: writers and directors hired per film (a real spread of ratings and fees), film pay, a
-- spread of talent at interviews, rights sold territory by territory through the sales engine,
-- buyers' buzz from your name, careers that move with the box office, and starting the quarter
-- wherever you have an office.
-- Usage: lua5.1 tests/v90.lua <game dir> [out dir for screen dumps]
local dir, outdir = arg[1] or ".", arg[2]
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); local city = require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local B = require("game.biz")
local IND = require("game.industry")
local F = require("game.films")
local W = require("game.world")
local U = require("game.util")
local D = require("game.data")
local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
local function quarter() city.end_quarter(); while app.has_popup() do app.close_popup() end end
local n = 0
local function shot(name)
	if not outdir then return end
	n = n + 1
	G.dump(string.format("%s/%02d_%s.json", outdir, n, name), ui.root)
end
ui.init()
local function fresh(seed, savings, oid)
	sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = seed })
	local s = sim.state()
	s.player.savings = savings
	sim.found("Studio " .. seed, oid or "fm_ads", savings * 0.9, 0)
	app.go("work")
	return s, s.co
end
local function hire(role, k) for _, c in ipairs(B.candidates(role, "office", k)) do B.hire(c) end end

------------------------------------------------------------------ writers and directors
local s, co = fresh(901, 100000)
local dirs, wris = F.creatives("director"), F.creatives("writer")
check(#dirs == 36 and #wris == 36, "36 directors and 36 writers")
local function bands(list)
	local b = { 0, 0, 0, 0, 0 }
	for _, c in ipairs(list) do
		local r = c.rating
		local i = r >= 90 and 1 or r >= 80 and 2 or r >= 70 and 3 or r >= 50 and 4 or 5
		b[i] = b[i] + 1
		check(c.pt and c.name, "a face and a name")
	end
	return b
end
local bd = bands(dirs)
check(bd[1] == 4 and bd[2] == 7 and bd[3] == 8 and bd[4] == 11 and bd[5] == 6, "ratings spread: 4 at 90+, 7 in the 80s, 8 in the 70s, 11 from 50, 6 below")
local top, green = dirs[1], dirs[#dirs]
print(string.format("directors: %s (%d) %s · %s (%d) %s · writers: %s (%d) %s · %s (%d) %s",
	top.name, top.rating, U.money(F.creative_fee(top, "hindi")), green.name, green.rating, U.money(F.creative_fee(green, "hindi")),
	wris[1].name, wris[1].rating, U.money(F.creative_fee(wris[1], "hindi")), wris[#wris].name, wris[#wris].rating, U.money(F.creative_fee(wris[#wris], "hindi"))))
local india_top
for _, c in ipairs(dirs) do if F.region(c) == "india" and c.rating >= 90 then india_top = india_top or c end end
check(not india_top or (F.creative_fee(india_top, "hindi") >= 1500 and F.creative_fee(india_top, "hindi") <= 6000), "a master Indian director takes Rs 15-60 Cr")
check(F.creative_fee(green, "hindi") <= 60, "a green one Rs 60 L or less")
check(F.creative_fee(wris[1], "hindi") <= 800 and F.creative_fee(wris[#wris], "hindi") >= 5, "writers: Rs 5 L to Rs 8 Cr")
local glob
for _, c in ipairs(dirs) do if F.region(c) == "global" and c.rating >= 80 then glob = glob or c end end
if glob then check(F.creative_fee(glob, "hollywood") > F.creative_fee(glob, "hindi") * 2, "Hollywood pays more") end
-- quality follows who makes it
hire("eng", 4); for _, x in ipairs(co.staff) do x.ramp = 1; x.talent = 72 end
local function avg_quality(dr, wr)
	local t = 0
	for i = 1, 60 do
		local f = { id = "q" .. i, genre = "drama", budget = "mid", q_total = 2, q_left = 0, craft = 2 * F.craft(co), director = dr.id, writer = wr.id }
		t = t + F.quality(f, co)
	end
	return t / 60
end
local hiq, loq = avg_quality(dirs[1], wris[1]), avg_quality(dirs[#dirs], wris[#wris])
print(string.format("quality: best director and writer %.0f, worst %.0f (same crew)", hiq, loq))
check(hiq - loq > 25, "the director and the writer make the film")
-- hire them for a film; while it shoots, they're busy
local w, a = F.actresses()[5], F.actors()[4]
local cost0 = F.quote("mid", w, a, "hindi")
local f = F.greenlight("mid", "thriller", w, a, "hindi", dirs[3], wris[3])
check(f.director == dirs[3].id and f.writer == wris[3].id, "the film has its director and writer")
check(math.abs(f.cost - (cost0 + F.creative_fee(dirs[3], "hindi") + F.creative_fee(wris[3], "hindi"))) < 1, "their fees are in the cost")
check(F.busy(dirs[3]) == f, "the director is busy while it shoots")

------------------------------------------------------------------ territories
local sold, nr = F.rights_count(f)
check(nr == 9 and sold == 0, "a Hindi film has 9 rights: India streaming, TV, music, brands; worldwide streaming; four overseas territories")
co.branches.losangeles = true
local hf = F.greenlight("small", "action", F.actresses()[30], F.actors()[12], "hollywood", dirs[20], wris[20])
local _, hn = F.rights_count(hf)
check(hn == 8 and F.split(hf, "fm_overseas", "na") == 0, "a Hollywood film distributes itself at home")
for _, cl in ipairs(s.clients) do
	if cl.buys and (cl.buys.film == "distrib" or cl.buys.film == "ott") then check(F.terr(cl, "fm_overseas") ~= nil, "every buyer has a territory") end
end
local uk
for _, cl in ipairs(s.clients) do if cl.buys and cl.buys.film == "distrib" and F.terr(cl, "fm_overseas") == "uk" then uk = cl end end
for i = #co.deals, 1, -1 do table.remove(co.deals, i) end
local d = B.new_deal(uk, "fm_overseas", "outbound", nil, 1)
check(not d.void and d.parts[1].terr == "uk", "a UK distributor buys the UK")
check(B.stage_name(d) == "Lead" and not d.rfp and not d.ready, "rights go through the pipeline: " .. B.stage_name(d))
d.stage = 4
check(B.stage_name(d) == "Negotiating", "with film words")
-- a friend there: it starts further along
local friend = W.contact(d.contact); friend.rel = 80
U.remove_id(co.deals, d.id)
local d2 = B.new_deal(uk, "fm_overseas", "rolodex", friend, 2)
check(d2.stage >= 4, "a friend at a distributor starts the deal at Negotiating")
local warm = B.win_chance(d2, 0, "theirs"); friend.rel = 30
check(warm > B.win_chance(d2, 0, "theirs") + 0.15, "and closes it more often"); friend.rel = 80
-- selling India streaming leaves worldwide streaming
for _, oid in ipairs({ "fm_digital" }) do
	f.rights["fm_digital@india"] = true
	check(F.open_right("fm_digital", nil, "global") ~= nil, "worldwide streaming is still for sale")
end
-- a buyer with nothing left in its territory makes no deal
local gulf
for _, cl in ipairs(s.clients) do if cl.buys and cl.buys.film == "distrib" and F.terr(cl, "fm_overseas") == "gulf" then gulf = cl end end
for _, ff in ipairs(co.films) do ff.rights["fm_overseas@gulf"] = true end
local before = #co.deals
local dv = B.new_deal(gulf, "fm_overseas", "outbound", nil, 1)
check(dv.void and #co.deals == before, "no deal when there's nothing to sell there")
-- buzz: your name brings buyers
local r0 = F.buzz_rate()
s.player.reputation = 90; co.brand = 60
check(F.buzz_rate() > r0 + 1, "reputation and the studio's name bring more buyers")
for i = #co.deals, 1, -1 do table.remove(co.deals, i) end
local leads = 0
for _ = 1, 4 do leads = leads + F.buzz({}) end
check(leads >= 4, "buyers come asking (" .. leads .. " in four quarters)")

for _, x in ipairs(F.actresses()) do check(D.WANTS[x.wants], "every actress wants something the game knows: " .. tostring(x.wants)) end
local st0 = sim.state(); st0.women[1].wants = "romance"; sim.migrate()
check(D.WANTS[st0.women[1].wants], "old saves are repaired")

------------------------------------------------------------------ careers move with the box office
local pull0, fee0, rat0 = w.pull, w.fee, dirs[3].rating
f.status = "releasing"; f.quality = 95; f.paid = f.cost
s.film_trend = { thriller = 1.4 }
local tries = 0
repeat
	tries = tries + 1
	f.status = "releasing"; w.pull = pull0; w.fee = fee0; dirs[3].rating = rat0
	F.quarter({})
until f.verdict == "Hit" or f.verdict == "Blockbuster" or tries > 30
check(w.pull > pull0 and w.fee > fee0 and dirs[3].rating > rat0, "a hit lifts her pull and fee, and the director's rating")
print(string.format("after a %s: her pull %d -> %d, fee %s -> %s; director %d -> %d", f.verdict, pull0, w.pull, U.money(fee0), U.money(w.fee), rat0, dirs[3].rating))

------------------------------------------------------------------ film pay and a spread at interviews
local cands = B.candidates("eng", "office", 400)
local hi, top80, low, sal = 0, 0, 0, {}
for _, c in ipairs(cands) do
	if c.talent >= 90 then hi = hi + 1 elseif c.talent >= 80 then top80 = top80 + 1 elseif c.talent < 50 then low = low + 1 end
	table.insert(sal, c.salary)
end
table.sort(sal)
print(string.format("film crew at interview: %d%% at 90+, %d%% in the 80s, %d%% below 50; median pay %s a year", hi / 4, top80 / 4, low / 4, U.money(sal[200])))
check(hi >= 12 and top80 >= 36 and low >= 50, "a real spread of talent")
check(sal[200] <= 8 and sal[200] >= 3, "a crew member earns about Rs 3-8 L a year")
local s2 = fresh(902, 5000, "svc_data")
local it = B.candidates("eng", "office", 200)
local isal = {}
for _, c in ipairs(it) do table.insert(isal, c.salary) end
table.sort(isal)
check(isal[100] > 12, "IT engineers still earn IT pay (" .. U.money(isal[100]) .. ")")

------------------------------------------------------------------ start the quarter where you have an office
s, co = fresh(903, 100000)
co.branches.mumbai = true
sim.fly("mumbai")
quarter()
check(s.city == "mumbai", "with an office in Mumbai you start the quarter there")
sim.fly("london")
quarter()
check(s.city == "delhi", "without one in London you fly home")

------------------------------------------------------------------ screens
s, co = fresh(904, 100000)
hire("eng", 3); hire("pm", 1)
app.go("work")
app.cast_actor("mid", "romance", F.actresses()[2], "hindi"); app.refresh(); shot("pick_actor")
while app.has_popup() do app.close_popup() end
app.pick_creative("director", { "mid", "romance", F.actresses()[2], F.actors()[3], "hindi" }); app.refresh(); shot("pick_director")
while app.has_popup() do app.close_popup() end
app.pick_creative("writer", { "mid", "romance", F.actresses()[2], F.actors()[3], "hindi" }, F.creatives("director")[5]); app.refresh(); shot("pick_writer")
while app.has_popup() do app.close_popup() end
local f4 = F.greenlight("mid", "romance", F.actresses()[2], F.actors()[3], "hindi", F.creatives("director")[5], F.creatives("writer")[9])
app.go("work"); for _, b in ipairs(ui._buttons()) do if b.label == "Offer" then b.cb() end end; app.go("work"); shot("slate")
app.go("work"); for _, b in ipairs(ui._buttons()) do if b.label == "Pipeline" then b.cb() end end; app.go("work"); shot("pipeline")

------------------------------------------------------------------ a studio bot with writers and directors
local function bot(seed)
	local s3, c3 = fresh(seed, 40000, "fm_post")
	local made = 0
	for q = 1, 16 do
		if #c3.staff < 24 then hire("eng", 2); if q % 3 == 1 then hire("sales", 1) end end
		if q == 1 then hire("pm", 1); hire("csm", 1) end
		local busy = 0
		for _, ff in ipairs(c3.films or {}) do
			if ff.status ~= "released" then busy = busy + 1 end
			if ff.status == "ready" then F.release(ff) end
		end
		if busy == 0 then
			local ws, as = F.actresses(), F.actors()
			table.sort(ws, function(x, y) return F.draw(x, "hindi") > F.draw(y, "hindi") end)
			local ww, aa = ws[U.irnd(1, 12)], as[U.irnd(1, 8)]
			local dr, wr
			for _, c in ipairs(F.creatives("director")) do if not dr and not F.busy(c) and c.rating < 90 and F.region(c) == "india" then dr = c end end
			for _, c in ipairs(F.creatives("writer")) do if not wr and c.rating < 90 and F.region(c) == "india" then wr = c end end
			local bid = c3.cash > 25000 and "big" or "mid"
			if F.can_greenlight(F.quote(bid, ww, aa, "hindi", dr, wr)) then F.greenlight(bid, U.pick(F.GENRES).id, ww, aa, "hindi", dr, wr); made = made + 1 end
		end
		B.prospect()
		for _, dd in ipairs(c3.deals) do if dd.owner == "you" and not dd.ready then B.work_deal(dd) end end
		for i = #c3.deals, 1, -1 do local dd = c3.deals[i]; if dd.ready then B.close(dd, 0, "theirs") end end
		quarter()
		if c3.folded or sim.state().phase ~= "founder" then return string.format("studio folded in quarter %d after %d films", q, made) end
	end
	local v, rights = {}, 0
	for _, ff in ipairs(c3.films) do
		if ff.verdict then table.insert(v, ff.verdict .. " q" .. ff.quality) end
		rights = rights + (F.rights_count(ff))
	end
	return string.format("studio: %d films (%s) · %d rights sold · run-rate %s · cash %s · valuation %s · payroll %s",
		made, table.concat(v, ", "), rights, U.money(c3.runrate or 0), U.money(c3.cash), U.money(c3.valuation), U.money(B.payroll_year()))
end
print(bot(911))
print(bot(912))
print("v90 ok")
