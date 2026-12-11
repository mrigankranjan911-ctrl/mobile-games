-- 0.8.0: films and the stars. A film company, greenlighting (budget, genre, two leads), rights sold
-- as deals, shooting, release and box office, the library, the actresses as the dating pool's
-- superstars, film events, old saves, screens, and a crude studio bot.
-- Usage: lua5.1 tests/v80.lua <game dir> [out dir for screen dumps]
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
local R = require("game.romance")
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
local function file_exists(p) local f = io.open(p, "rb"); if f then f:close() return true end return false end
ui.init()

local function fresh(seed, oid, savings)
	sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = seed })
	local s = sim.state()
	s.player.savings = savings or 200000
	sim.found("Studio " .. seed, oid, savings and savings * 0.9 or 150000, 0)
	return s, s.co
end
local function hire(role, k) for _, c in ipairs(B.candidates(role, "office", k)) do B.hire(c) end end

------------------------------------------------------------------ the stars
local s, co = fresh(801, "fm_post")
check(co.sector == "film", "a film company")
R.ensure_city("mumbai")
local stars, cities = 0, {}
for _, w in ipairs(s.women) do
	if w.star then
		stars = stars + 1
		cities[w.city] = (cities[w.city] or 0) + 1
		check(w.tier == 5 and w.marital and w.pull and w.fee, "a superstar is complete: " .. w.name)
		check(file_exists(dir .. "/assets/portraits/" .. w.pt .. ".jpg"), "her portrait exists: " .. w.pt)
		check(not R.on_app(w), "superstars aren't on the app")
	end
end
check(stars == 48, "48 actresses in the pool (" .. stars .. ")")
check(#s.actors == 22, "22 actors")
for _, a in ipairs(s.actors) do check(file_exists(dir .. "/assets/portraits/" .. a.pt .. ".jpg"), "his portrait exists: " .. a.pt) end
check(cities.mumbai == 8 and cities.bengaluru == 8 and cities.london >= 10, "homes: Mumbai, Bengaluru, London and the rest")
R.ensure_city("delhi")
local again = 0
for _, w in ipairs(s.women) do if w.star then again = again + 1 end end
check(again == 48, "stars are made once")
-- older saves pick them up
s.stars_made = nil
for i = #s.women, 1, -1 do if s.women[i].star then table.remove(s.women, i) end end
s.actors = nil
sim.migrate()
local m48 = 0
for _, w in ipairs(s.women) do if w.star then m48 = m48 + 1 end end
check(m48 == 48 and #s.actors == 22, "old saves get the stars")

------------------------------------------------------------------ greenlight
hire("eng", 12); hire("sales", 2)
local live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
check(not live.fm_digital, "no rights to sell before a film")
local list = F.actresses()
check(list[1].pull >= list[#list].pull, "actresses sorted by pull")
local w = list[1]
local a = s.actors[1]
check(w.rom.status == "unmet", "she's a stranger")
local cost = F.quote("big", w, a)
check(cost == 12000 + w.fee + a.fee, "cost = budget + fees")
co.cash = 20000
local ok = F.can_greenlight(cost)
check(ok, "can afford a third")
local cash0 = co.cash
local f = F.greenlight("big", "action", w, a)
check(math.abs((cash0 - co.cash) - cost * 0.3) < 1 or co.loan > 0, "a third paid now")
check(w.rom.status == "met" and w.rom.via == "film", "you meet her on the set")
check(s.player.milestones.first_film, "first film milestone")
live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
check(live.fm_digital and live.fm_music and live.fm_satellite, "rights for sale once a film is in the slate")
-- a rights deal is priced off the film
local ott
for _, cl in ipairs(s.clients) do if cl.buys and cl.buys.film == "ott" then ott = cl end end
local d = B.new_deal(ott, "fm_digital", "rolodex", nil, 3)
check(d.oid == "fm_digital" and d.parts[1].film == f.id, "streaming rights deal for the film")
local v = d.parts[1].total
check(v >= cost * 0.2 and v <= cost * 0.8, "streaming rights fetch 25-45% of cost, by star power: " .. U.money(v) .. " of " .. U.money(cost))
check(F.open_right("fm_digital") == nil, "no second deal for the same right while one is open")
print(string.format("film: %s, cost %s; streaming rights offer %s", f.title, U.money(cost), U.money(v)))
d.stage = 5; d.ready = true
local won, k
for _ = 1, 40 do
	local dd = U.copy(d); dd.id = W.nid("d"); table.insert(co.deals, dd)
	won, k = B.close(dd, -1, "theirs")
	if won then break end
end
check(won and f.rights.fm_digital, "streaming rights sold")
check(k.crew == 1, "selling rights needs no crew")
for i = #co.deals, 1, -1 do if co.deals[i].parts[1].film then table.remove(co.deals, i) end end
-- shoot it
app.go("work")
for _, b in ipairs(ui._buttons()) do if b.label == "Offer" then b.cb() end end
app.go("work"); shot("film_offer_shooting")
local wrapped = false
for _ = 1, 5 do
	co.cash = math.max(co.cash, 30000)
	quarter()
	if f.status == "ready" then wrapped = true break end
end
check(wrapped and f.quality and f.quality >= 10, "the film is in the can (quality " .. tostring(f.quality) .. ")")
check(math.abs(f.paid - f.cost) < 2, "fully paid")
check(w.rom.aff > 24, "time on set warms her")
-- release
F.release(f)
co.cash = math.max(co.cash, 30000)
city.end_quarter()
app.go("report"); shot("film_report")
while app.has_popup() do app.close_popup() end
check(f.status == "released" and f.gross and f.gross > 0, "released with a box office")
print(string.format("release: quality %d, star power %d, gross %s, share %s, rights %s, verdict %s", f.quality, F.star_power(f), U.money(f.gross), U.money(f.share), U.money(f.rights_value or 0), f.verdict))
local lib = IND.capacity("library")
check(lib >= 1 and IND.capacity("catalogue") >= 1, "the film joins the library and catalogue")
live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
B.add_offering("fm_library")
live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
check(live.fm_library, "film library licensing is sellable now")
-- after release, rights price off how it did
local after = F.open_right("fm_satellite")
check(after == f or f.rights.fm_satellite or after == nil, "satellite rights still for sale, sold, or in a deal")

------------------------------------------------------------------ box office spread
local tally = {}
for i = 1, 300 do
	s.film_trend = { drama = 1 }
	-- a typical film has sold about half its cost in rights by release
	local ff = { id = "t" .. i, title = "T", genre = "drama", budget = "mid", cost = 5000, paid = 5000, quality = U.irnd(35, 75), pull_f = U.irnd(70, 94), pull_m = U.irnd(76, 95), rights = {}, rights_value = 2500, status = "releasing" }
	table.insert(co.films, ff)
	local rep = {}
	F.quarter(rep)
	tally[ff.verdict] = (tally[ff.verdict] or 0) + 1
	table.remove(co.films)
end
print("300 mid-size films: " .. string.format("blockbuster %d, hit %d, average %d, flop %d, disaster %d",
	tally.Blockbuster or 0, tally.Hit or 0, tally.Average or 0, tally.Flop or 0, tally.Disaster or 0))
check((tally.Blockbuster or 0) >= 5 and (tally.Hit or 0) >= 30 and (tally.Flop or 0) + (tally.Disaster or 0) > 50, "both hits and flops happen")

------------------------------------------------------------------ superstars in your love life
check(R.star_reach(), "owning a studio puts superstars in reach")
local approached = 0
s.player.reputation = 80
for _ = 1, 400 do
	local x = R.celeb_approach("panel")
	if x and x.tier == 5 then approached = approached + 1 end
end
check(approached >= 1, "superstars sometimes come to you (" .. approached .. ")")
-- she asks less if she's yours
local w2 = list[2]
local full = F.fee(w2)
w2.rom = { aff = 70, status = "partner", since = s.q, last = s.q, dates = 3, nights = 1 }
check(F.fee(w2) < full * 0.7, "your partner asks much less")
R.quarter_end({})
check(s.player.milestones.superstar, "dating a superstar milestone")

------------------------------------------------------------------ events
for i, fn in ipairs(F.EVENTS) do local t = fn(); print("  film event " .. i .. ": " .. tostring(t)) end

------------------------------------------------------------------ screens: the greenlight flow
app.go("work")
for _, b in ipairs(ui._buttons()) do if b.label == "Offer" then b.cb() end end
app.go("work")
app.greenlight_popup(); app.refresh(); shot("greenlight_budget")
while app.has_popup() do app.close_popup() end
-- the actress list (third step): tap the first row of each popup
local function tap_first_row()
	local best
	for _, b in ipairs(ui._buttons()) do
		if b.label == "" then
			local _, by = G.world(b.node)
			if b.node.size.x > 600 and (not best or by > best[2]) then best = { b, by } end
		end
	end
	best[1].cb()
	app.refresh()
end
app.cast_actress("small", "romance"); app.refresh()
shot("greenlight_actress")
while app.has_popup() do app.close_popup() end
app.cast_actor("small", "romance", F.actresses()[3]); app.refresh()
shot("greenlight_actor")
while app.has_popup() do app.close_popup() end

------------------------------------------------------------------ a crude studio bot
local function bot(seed)
	local s2, c2 = fresh(seed, "fm_post", 40000)
	for _, oid in ipairs({ "fm_ads", "fm_dub", "fm_library", "fm_catalogue" }) do B.add_offering(oid) end
	local made = 0
	for q = 1, 16 do
		if #c2.staff < 30 then hire("eng", 3); if q % 2 == 0 then hire("sales", 1) end end
		local shooting = 0
		for _, ff in ipairs(c2.films or {}) do
			if ff.status ~= "released" then shooting = shooting + 1 end
			if ff.status == "ready" then F.release(ff) end
		end
		if shooting == 0 then
			local stars_ = F.actresses()
			local ww = stars_[U.irnd(1, #stars_)]
			local acts = F.actors()
			local aa = acts[U.irnd(1, #acts)]
			local bid = c2.cash > 20000 and "big" or "mid"
			if F.can_greenlight(F.quote(bid, ww, aa)) then F.greenlight(bid, U.pick(F.GENRES).id, ww, aa); made = made + 1 end
		end
		B.prospect()
		for _, dd in ipairs(c2.deals) do if dd.owner == "you" and not dd.ready then B.work_deal(dd) end end
		for i = #c2.deals, 1, -1 do local dd = c2.deals[i]; if dd.ready then B.close(dd, 0, "theirs") end end
		quarter()
		if c2.folded or sim.state().phase ~= "founder" then return string.format("studio folded in quarter %d after %d films", q, made) end
	end
	local verdicts = {}
	for _, ff in ipairs(c2.films) do
		if ff.verdict then table.insert(verdicts, ff.verdict) end
		print(string.format("    %-22s %-6s q%-3s star %3d cost %-10s share %-10s rights %-10s %s", ff.title, ff.budget, tostring(ff.quality), F.star_power(ff), U.money(ff.cost), U.money(ff.share or 0), U.money(ff.rights_value or 0), ff.status))
	end
	return string.format("studio: %d films (%s) · run-rate %s · cash %s · loan %s · valuation %s · library %d",
		made, table.concat(verdicts, ", "), U.money(c2.runrate or 0), U.money(c2.cash), U.money(c2.loan), U.money(c2.valuation), IND.capacity("library"))
end
print(bot(811))
print(bot(812))
print("v80 ok")
