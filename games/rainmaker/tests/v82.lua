-- 0.8.2: a film company that works like one. Rights offers instead of discovery and RFPs with CIOs;
-- rights paid without crew and without a second write-off; crews, writer-directors, producers and
-- rights sellers that matter; stopped shoots, co-producers, and films that can't sit in the can.
-- Usage: lua5.1 tests/v82.lua <game dir> [out dir for screen dumps]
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
local function fresh(seed, savings)
	sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = seed })
	local s = sim.state()
	s.player.savings = savings
	sim.found("Studio " .. seed, "fm_ads", savings * 0.9, 0)
	return s, s.co
end
local function hire(role, k) for _, c in ipairs(B.candidates(role, "office", k)) do B.hire(c) end end
local function tab(lbl) app.go("work"); for _, b in ipairs(ui._buttons()) do if b.label == lbl then b.cb() end end; app.go("work") end
local function has_button(pat) for _, b in ipairs(ui._buttons()) do if (b.label or ""):find(pat) then return b end end end
local function film_titles()
	local t = {}
	for _, k in ipairs({ "ott", "tv", "labels", "distrib", "brands", "studios" }) do for _, x in ipairs(IND.TITLES[k]) do t[x] = true end end
	return t
end

------------------------------------------------------------------ rights offers
local s, co = fresh(821, 60000)
check(IND.role_name("pm") == "Writer-director" and IND.role_job("csm"):find("budget"), "film roles have film names and jobs")
local w, a = F.actresses()[2], F.actors()[2]
local f = F.greenlight("mid", "drama", w, a, "hindi")
local offers = 0
local titles = film_titles()
for _, d in ipairs(co.deals) do
	if d.parts[1].film then
		offers = offers + 1
		check(d.ready and d.offer and d.stage == 5, "a rights offer is on the table, not in discovery")
		check(not d.rfp and not d.ask, "no RFP for a film's rights")
		local c = W.contact(d.contact)
		check(c and titles[c.title], "you deal with a buyer of films, not a CIO: " .. tostring(c and c.title))
	end
end
check(offers >= 1, "buyers call on greenlight (" .. offers .. ")")
-- a deal you go after yourself is an offer too
local labels
for _, cl in ipairs(s.clients) do if cl.buys and cl.buys.film == "labels" then labels = cl end end
for i = #co.deals, 1, -1 do if co.deals[i].oid == "fm_music" then table.remove(co.deals, i) end end
local d = B.new_deal(labels, "fm_music", "outbound")
check(d.ready and d.offer and not d.rfp, "a rights deal you find yourself is an offer too")
check(B.win_chance(d, 0, "theirs") >= 0.85 and B.win_chance(d, 1, "theirs") < 0.75, "take the offer and it's signed; push and they may walk")
-- signed: paid with no crew, and not written off a second time
local cogs0, rev0 = co.mis.cogs, co.mis.rev
local ok, k
for _ = 1, 30 do
	local dd = U.copy(d); dd.id = W.nid("d"); table.insert(co.deals, dd)
	ok, k = B.close(dd, 0, "theirs")
	if ok then break end
end
U.remove_id(co.deals, d.id)
check(ok and B.crew(k) == 0, "signed; selling rights takes no crew")
check(#B.staff_of("eng") == 0, "(no crew at all)")
local paid = 0
for _ = 1, 3 do
	co.cash = math.max(co.cash, 30000)
	quarter()
end
check(k.left == 0, "the rights contract paid out with no crew (left " .. tostring(k.left) .. ")")
check(D.offering("fm_music").cogs < 0.05, "a right's cost of sales is small: the film was written off at release")
print("music rights signed and paid: " .. U.money(k.total))

------------------------------------------------------------------ who makes a film
local s2, c2 = fresh(822, 60000)
local bare = F.craft(c2)
local f2 = F.greenlight("mid", "action", F.actresses()[4], F.actors()[3], "hindi")
check(B.delivery_need() >= F.CREW.mid, "a shoot needs its crew: delivery need " .. B.delivery_need())
local no_crew = F.craft(c2)
hire("eng", 3)
for _, st in ipairs(c2.staff) do st.ramp = 1 end
local crew_only = F.craft(c2)
hire("pm", 1)
local full = F.craft(c2)
print(string.format("craft: nothing %.0f, crew %.0f, crew and a writer-director %.0f", no_crew, crew_only, full))
check(crew_only > no_crew + 10 and full > crew_only + 20, "crew, then a writer-director, make films better")
-- producers keep shoots on budget
local function overruns(producers)
	local s3, c3 = fresh(823, 200000)
	if producers then hire("csm", 2) end
	local over, shoots = 0, 0
	for i = 1, 120 do
		local ff = { id = "o" .. i, title = "O", genre = "drama", budget = "mid", market = "hindi", cost = 4000, paid = 1200, q_left = 2, q_total = 2, rights = {}, status = "shooting" }
		c3.films = { ff }
		c3.cash = 100000
		F.quarter({})
		shoots = shoots + 1
		if (ff.over or 0) > 0 then over = over + 1 end
	end
	return over / shoots
end
local without, with = overruns(false), overruns(true)
print(string.format("shoots over budget: %.0f%% without a producer, %.0f%% with", without * 100, with * 100))
check(without > with + 0.07, "producers keep shoots on budget")

------------------------------------------------------------------ a stopped shoot, and a co-producer
local s4, c4 = fresh(824, 12000)
local cheap_w, cheap_a = F.actresses(), F.actors()
table.sort(cheap_w, function(x, y) return F.fee(x, "hindi") < F.fee(y, "hindi") end)
table.sort(cheap_a, function(x, y) return F.actor_fee(x, "hindi") < F.actor_fee(y, "hindi") end)
local f4 = F.greenlight("mid", "comedy", cheap_w[1], cheap_a[1], "hindi")
for i = #c4.deals, 1, -1 do table.remove(c4.deals, i) end    -- no rights money, no bank
c4.cash = 50
local rep = {}
F.quarter(rep)
check(f4.status == "shooting" and f4.stalled, "out of money, the shoot stops and says so")
local todo = {}
app.film_todo(todo)
check(#todo >= 1 and todo[1][1]:find("stopped"), "a stopped shoot is under Needs you")
tab("Offer"); shot("film_offer_stalled")
check(has_button("Co%-producer"), "the slate offers a co-producer")
local left, cut = F.copro_terms(f4)
F.coproduce(f4)
check(f4.paid == f4.cost and f4.copro == cut and not f4.stalled, "a co-producer pays the rest for " .. U.pct(cut, 0) .. " of the box office")
c4.cash = 5000    -- enough for an overrun
F.quarter({}); F.quarter({})
check(f4.status == "ready", "and it finishes")
-- in the can: you're asked to release it; left there, the distributor does
todo = {}
app.film_todo(todo)
check(todo[1][1]:find("in the can"), "a finished film is under Needs you")
tab("Overview"); shot("film_overview_todo")
check(has_button("in the can"), "on the overview")
city.end_quarter(); while app.has_popup() do app.close_popup() end
check(f4.status == "ready", "it wrapped this quarter")
city.end_quarter(); while app.has_popup() do app.close_popup() end
check(f4.status == "ready", "one quarter in the can")
city.end_quarter(); while app.has_popup() do app.close_popup() end
check(f4.status == "released" and f4.gross, "two quarters in the can and the distributor releases it")
check(f4.share < f4.gross * F.market("hindi").share * (1 - cut) + 1, "the co-producer's cut comes off your share")

------------------------------------------------------------------ old saves
local s5, c5 = fresh(825, 60000)
local f5 = F.greenlight("small", "romance", F.actresses()[6], F.actors()[5], "hindi")
local dd = c5.deals[1]
if dd then
	dd.stage, dd.ready, dd.offer, dd.rfp = 3, nil, nil, true
	local c = W.contact(dd.contact); c.title = "VP Engineering"
	sim.migrate()
	check(dd.ready and dd.offer and not dd.rfp, "an old rights deal becomes an offer")
	check(film_titles()[W.contact(dd.contact).title], "an old rights deal is with a film buyer, not a CIO: " .. W.contact(dd.contact).title)
end

------------------------------------------------------------------ IT is unchanged
local s6 = {}
sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 826 })
local st6 = sim.state(); st6.player.savings = 5000
sim.found("Codeworks", "svc_data", 4000, 0)
local ent
for _, cl in ipairs(st6.clients) do if cl.size == "ent" and not cl.sx_made then ent = cl end end
local rfps = 0
for _ = 1, 30 do local x = B.new_deal(ent, st6.co.offerings[1], "outbound"); if x.rfp then rfps = rfps + 1 end; check(not x.offer, "IT deals aren't offers") end
check(rfps > 5, "enterprise IT clients still run RFPs (" .. rfps .. "/30)")

------------------------------------------------------------------ screens
s, co = fresh(827, 60000)
hire("eng", 2); hire("pm", 1)
F.greenlight("mid", "drama", F.actresses()[1], F.actors()[1], "hindi")
tab("Offer"); shot("film_offer_crew")
tab("Pipeline"); shot("film_pipeline_offers")
check(has_button("") ~= nil, "pipeline renders")
tab("Team"); shot("film_team")
local b = has_button("Who does what")
check(b, "the team tab explains the film jobs")
b.cb(); shot("film_roles_popup")
while app.has_popup() do app.close_popup() end
print("v82 ok")
