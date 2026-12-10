-- 0.7.0: companies outside IT. Founding in each industry, its clients, plants built from cash and
-- the credit line, supply contracts and projects delivered and billed, field trials, approvals,
-- qualification batches, tenders, every sector event, two industries at once, old saves, screens,
-- and a crude bot per industry to sanity-check the money.
-- Usage: lua5.1 tests/v70.lua <game dir> [out dir for screen dumps]
local dir, outdir = arg[1] or ".", arg[2]
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); local city = require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local B = require("game.biz")
local IND = require("game.industry")
local SX = require("game.sectors")
local E = require("game.econ")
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

local function fresh(seed, oid, savings)
	sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = seed })
	local s = sim.state()
	s.player.savings = savings or 200000
	sim.found("Testco " .. seed, oid, savings and savings * 0.9 or 150000, 0)
	return s, s.co
end
local function hire(role, k) for _, c in ipairs(B.candidates(role, "office", k)) do B.hire(c) end end
-- a client of a given kind in the company's sector
local function client_of(kind)
	for _, cl in ipairs(sim.state().clients) do if cl.buys and cl.buys[sim.state().co.sector] == kind and cl.status ~= "client" then return cl end end
end
local function force_ready(d) d.stage = 5; d.ready = true; d.prog = 0 end

------------------------------------------------------------------ energy: a solar farm and power contracts
local s, co = fresh(701, "en_audit")
check(co.sector == "energy", "an energy company")
check(s.player.milestones.new_industry, "milestone for a company outside IT")
local buyers, made = 0, 0
for _, cl in ipairs(s.clients) do
	if cl.buys and cl.buys.energy then buyers = buyers + 1 end
	if cl.sx_made then made = made + 1 end
end
check(buyers >= 30 and made >= 20, "energy buyers join the world (" .. buyers .. " buyers, " .. made .. " new)")
check(#E.cats_for("energy") == 6 and s.econ.cats.energy_solar, "energy practices have markets")
-- the IT pool never sees the new clients, and energy prospecting only finds energy buyers
hire("eng", 6); hire("sales", 2)
local deals = B.prospect()
for _, d in ipairs(deals) do
	local cl = W.client(d.client)
	check(cl.buys and cl.buys.energy, "prospecting finds energy buyers only: " .. cl.name)
	check(IND.fits(cl, D.offering(d.oid)), "offering fits the client")
end
-- a plant-backed offering is blocked until you start the plant
B.add_offering("en_ppa")
local live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
check(not live.en_ppa and live.en_audit, "power sale needs a solar farm")
check(IND.blocked(D.offering("en_ppa")):find("solar"), "it says why")
co.cash = 20000
local ok, need = IND.can_build("solar_farm", 100)
check(ok, "can afford a fifth of 100 MW")
local cash0 = co.cash
local farm = IND.build("solar_farm", 100)
check(farm.cost >= 30000 and farm.cost <= 35000, "100 MW costs about Rs 300-350 Cr: " .. U.money(farm.cost))
check(math.abs((cash0 - co.cash) - farm.cost * 0.2) < 1, "a fifth paid now")
live = {}
for _, o in ipairs(B.live_offerings()) do live[o.id] = true end
check(live.en_ppa, "sellable once the farm is under way")
-- a power contract with a central agency
local agency = client_of("central")
check(agency and (agency.size == "ent" or agency.size == "large"), "a central power agency")
local d = B.new_deal(agency, "en_ppa", "rolodex", nil, 3)
check(d.oid == "en_ppa" and d.tender, "power sale is a tender")
local pt = d.parts[1]
check(pt.kind == "recurring" and pt.units > 0 and pt.months >= 240, "a 20-25 year contract by the MW: " .. pt.units .. " MW, " .. pt.months .. " months")
print(string.format("energy deal: %s MW at %s/MW/yr = %s a year, %s in all", pt.units, U.money(pt.uprice), U.money(pt.sub), U.money(d.tcv)))
local p_list, p_disc, p_prem = B.win_chance(d, 0), B.win_chance(d, -1), B.win_chance(d, 1)
print(string.format("tender odds: discount %.2f, list %.2f, premium %.2f", p_disc, p_list, p_prem))
check(p_disc - p_list > 0.15 and p_prem < p_list, "in a tender, price swings it")
force_ready(d)
math.randomseed(1)
local won, k
for _ = 1, 30 do
	local dd = U.copy(d); dd.id = W.nid("d"); table.insert(co.deals, dd)
	won, k = B.close(dd, -1, "theirs")
	if won then break end
end
check(won and k.kind == "recurring" and k.sub > 0 and k.crew >= 1, "power contract signed")
local discom
for _, cl in ipairs(s.clients) do if cl.sx_made and (cl.buys or {}).energy == "discoms" then discom = cl end end
check(B.default_net(discom) == 5, "state power companies pay in five months")
-- nothing delivered before the farm is built
co.cash = 50000
local before = co.mis.rev_rec or 0
quarter()
local m1 = sim.state().report.mis
print(string.format("quarter 1: revenue %s (supply %s), farm %s quarters left, paid %s of %s, loan %s",
	U.money(m1.rev), U.money(m1.rev_rec), farm.q_left, U.money(farm.paid), U.money(farm.cost), U.money(co.loan)))
check(farm.built or (m1.rev_rec or 0) == 0, "no power before the farm is built")
for _ = 1, 8 do
	if not farm.built then
		co.cash = math.max(co.cash, 50000)
		city.end_quarter()
		if farm.built then app.go("report"); shot("energy_report") end
		while app.has_popup() do app.close_popup() end
	end
end
check(farm.built, "the farm is commissioned")
app.go("work")
for _, b in ipairs(ui._buttons()) do if b.label == "Offer" then b.cb() end end
app.go("work"); shot("energy_offer")
app.build_popup(); shot("energy_build")
while app.has_popup() do app.close_popup() end
co.cash = math.max(co.cash, 50000)
quarter()
local m2 = sim.state().report.mis
local cov = IND.coverage("solar_farm")
print(string.format("after commissioning: supply revenue %s a quarter, coverage %.2f, cost of sales %s", U.money(m2.rev_rec), cov, U.money(m2.cogs)))
check(m2.rev_rec > 0, "power revenue flows")
app.go("work")
for _, b in ipairs(ui._buttons()) do if b.label == "Money" then b.cb() end end
app.go("work"); shot("energy_money")
check(math.abs(m2.rev_rec - k.sub / 4 * cov) < k.sub * 0.06 + 1, "revenue is the contract times what the farm covers")
check(B.credit_limit() >= farm.paid * 0.7, "the bank lends against the farm")
check(co.valuation >= farm.paid * 0.9 - co.loan - 1, "the farm props up the valuation")
-- a project: build a plant for an industrial group
local ind_cl = client_of("industry")
B.add_offering("en_rooftop")
local pd = B.new_deal(ind_cl, "en_rooftop", "rolodex", nil, 3)
check(pd.parts[1].kind == "project" and pd.parts[1].total > 0, "rooftop solar is a project")
force_ready(pd)
local pk
for _ = 1, 40 do
	local dd = U.copy(pd); dd.id = W.nid("d"); table.insert(co.deals, dd)
	local okk, kk = B.close(dd, -1, "advance")
	if okk then pk = kk break end
end
check(pk and pk.total > 0 and pk.months >= 3, "project signed")
print(string.format("project: %s MW rooftop for %s over %d months, crew %d", pk.units, U.money(pk.total), pk.months, pk.crew))
hire("eng", 10)
local done = false
for _ = 1, 6 do
	co.cash = math.max(co.cash, 50000)
	quarter()
	if not U.find(co.contracts, pk.id) then done = true break end
end
check(done, "the project is delivered and closed")
check(math.abs((pk.done or 0) - pk.months) < 0.02, "all of it was built")
-- events: every energy event runs
for i, fn in ipairs(IND.EVENTS.energy) do local t = fn(); print("  energy event " .. i .. ": " .. tostring(t)) end
check(IND.sxs("energy").capex < 1, "panel crash makes building cheaper")
local q100 = IND.quote("solar_farm", 100)
check(q100 < farm.cost, "cheaper quote after the crash")

------------------------------------------------------------------ defence: trials and approvals
s, co = fresh(702, "def_uavops")
check(co.sector == "defence", "a defence company")
hire("eng", 12); hire("sales", 2)
B.add_offering("def_minuav")
check(IND.blocked(D.offering("def_minuav")), "drones need a plant")
co.cash = 20000
IND.build("drone_plant", 1)
local forces = client_of("forces")
check(forces, "the forces buy")
local td = B.new_deal(forces, "def_minuav", "rolodex", nil, 5)
check(td.gate == "trials", "drones go through field trials")
td.ready = false; td.prog = 0
B.advance(td, B.need(td) + 1, true)
check(td.trial and not td.ready, "into trials instead of ready")
check(B.advance(td, 999, true) == nil, "a deal in trials doesn't move")
local res
for _ = 1, 12 do
	quarter()
	if td.trial_ok then res = "pass" break end
	if not td.trial then td.prog = B.need(td) + 1; B.advance(td, 1, true) end
end
check(res == "pass" and td.ready, "it passes trials eventually")
check(s.player.milestones.trials_passed, "trials milestone")
-- approval for line maintenance
B.add_offering("def_line")
check(IND.blocked(D.offering("def_line")):find("approval"), "maintenance needs approval")
IND.apply_approval("def_line")
for _ = 1, 6 do if not IND.approved(D.offering("def_line")) then quarter(); if not IND.approved(D.offering("def_line")) and not (co.approving or {}).def_line then IND.apply_approval("def_line") end end end
check(IND.approved(D.offering("def_line")), "approved in the end")
-- airlines buy maintenance; a bank doesn't buy drones
local air = client_of("airlines")
check(air and IND.fits(air, D.offering("def_line")) and not IND.fits(air, D.offering("def_minuav")), "airlines buy maintenance, not drones")
for i, fn in ipairs(IND.EVENTS.defence) do local t = fn(); print("  defence event " .. i .. ": " .. tostring(t)) end
-- the probe freezes the biggest deal
local frozen
for _, dd in ipairs(co.deals) do if dd.frozen then frozen = dd end end
if frozen then check(B.advance(frozen, 999, true) == nil, "a frozen deal doesn't move") end
-- screens: the offer tab and a trials deal
app.go("work")
for _, b in ipairs(ui._buttons()) do if b.label == "Offer" then b.cb() end end
shot("defence_offer")

------------------------------------------------------------------ pharma: qualification batches
s, co = fresh(703, "ph_fte")
hire("eng", 10)
B.add_offering("ph_tabs")
co.cash = 30000
local plant = IND.build("dose_plant", 1)
local gen = client_of("generics")
local qd = B.new_deal(gen, "ph_tabs", "rolodex", nil, 5)
force_ready(qd)
local qk
for _ = 1, 40 do
	local dd = U.copy(qd); dd.id = W.nid("d"); table.insert(co.deals, dd)
	local okk, kk = B.close(dd, -1, "theirs")
	if okk then qk = kk break end
end
check(qk and qk.qual and qk.qual >= 6, "tablet supply starts with validation batches")
plant.built = true; plant.q_left = 0
co.cash = 50000
quarter()
local mq = sim.state().report.mis
local cv = IND.coverage("dose_plant")
print(string.format("pharma: validation quarter revenue %s against a full %s (coverage %.2f)", U.money(mq.rev_rec), U.money(qk.sub / 4), cv))
check(mq.rev_rec <= qk.sub / 4 * 0.26 * cv + 1, "a quarter of the price while qualifying")
for i, fn in ipairs(IND.EVENTS.pharma) do local t = fn(); print("  pharma event " .. i .. ": " .. tostring(t)) end

------------------------------------------------------------------ data centres: GPUs and chip generations
s, co = fresh(704, "dc_managed")
hire("eng", 8)
B.add_offering("dc_gpu")
co.cash = 20000
local gpus = IND.build("gpu_cluster", 256)
local lab = client_of("ailabs")
local g1 = B.new_deal(lab, "dc_gpu", "rolodex", nil, 3)
check(g1.parts[1].units >= 8, "GPU deal by the GPU")
local p_before = IND.sxs("dc").gpu_price
IND.EVENTS.dc[1]()
check(IND.sxs("dc").gpu_price < p_before, "a chip generation cuts GPU prices")
for i, fn in ipairs(IND.EVENTS.dc) do local t = fn(); print("  dc event " .. i .. ": " .. tostring(t)) end
-- the IT company and the data centre company help each other
local it_co = co
sim.found("Bitco", "svc_cloud", 500, 0)
check(#sim.state().cos == 2 and sim.state().co.sector == "it", "an IT company too")
check(IND.cross_note("svc_cloud") == nil, "cloud migration links to dc migration, which the data centres don't sell yet")
require("game.late").switch(it_co)
B.add_offering("dc_migrate")
require("game.late").switch(sim.state().cos[2])
check(IND.cross_note("svc_cloud"), "with dc migration in the group, cloud migration gets an edge")
for _ = 1, 3 do for _, cl in ipairs(sim.state().clients) do end end
local it_deals = B.prospect()
for _, dd in ipairs(it_deals) do check(not W.client(dd.client).sx_made, "IT prospecting skips the new industries' clients") end
-- reports and screens with two companies
quarter()
app.go("report")
shot("report")

------------------------------------------------------------------ old saves
local st = sim.state()
for id in pairs(st.econ.cats) do if id:find("_") then st.econ.cats[id] = nil end end
for _, c in ipairs(st.cos) do c.assets = nil; c.approved = nil end
sim.migrate()
check(st.econ.cats.dc_gpu and st.cos[1].assets and st.cos[2].approved, "old saves get sector markets and plant lists")

------------------------------------------------------------------ the found screen
st.player.savings = 100000
app.go("found")
for _, b in ipairs(ui._buttons()) do if b.label == "Clean energy" then b.cb() end end
app.go("found")
shot("found_energy")
local labels = {}
for _, b in ipairs(ui._buttons()) do labels[b.label] = b.enabled end
local solar = false
for l in pairs(labels) do if l:find("^Utility solar") then solar = true end end
check(solar, "energy practices on the found screen")
check(labels["Films (next update)"] == false, "films wait for the next update")

------------------------------------------------------------------ a crude bot per industry
local function bot(seed, sector, first, plant, units)
	local s2, c2 = fresh(seed, first, 30000)
	local sx = SX.get(sector)
	for _, o in ipairs(sx.offerings) do
		if o.practice == D.offering(first).practice or (plant and o.asset == plant) then
			if o.id ~= first and o.gate ~= "film" then B.add_offering(o.id) end
		end
	end
	local built = false
	for q = 1, 16 do
		if #c2.staff < 40 then hire("eng", 3); if q % 2 == 0 then hire("sales", 1) end end
		if plant and not built and c2.cash > 3000 then IND.build(plant, units); built = true end
		for _, o in ipairs(B.live_offerings()) do
			if IND.blocked(o) == nil and o.gate == "approval" and not IND.approved(o) and not (c2.approving or {})[o.id] then IND.apply_approval(o.id) end
		end
		B.prospect()
		for _, dd in ipairs(c2.deals) do if dd.owner == "you" and not dd.ready then B.work_deal(dd) end end
		for i = #c2.deals, 1, -1 do local dd = c2.deals[i]; if dd.ready then B.close(dd, 0, "theirs") end end
		quarter()
		if c2.folded or sim.state().phase ~= "founder" then return string.format("%-8s folded in quarter %d", sector, q) end
	end
	local m = c2.mis_last or {}
	return string.format("%-8s run-rate %s · EBITDA/qtr %s · cash %s · loan %s · valuation %s · staff %d · contracts %d · plants %d",
		sector, U.money(c2.runrate or 0), U.money(m.ebitda or 0), U.money(c2.cash), U.money(c2.loan), U.money(c2.valuation), #c2.staff, #c2.contracts, #IND.assets(c2))
end
print(bot(801, "energy", "en_audit", "solar_farm", 50))
print(bot(802, "defence", "def_uavops", "drone_plant", 1))
print(bot(803, "dc", "dc_managed", "gpu_cluster", 64))
print(bot(804, "pharma", "ph_fte", "rnd_centre", 1))
print("v70 ok")
