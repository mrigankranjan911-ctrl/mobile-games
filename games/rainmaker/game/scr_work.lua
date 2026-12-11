-- The Work tab: your corporate career, or your company (overview, pipeline, team, products, money, funding).
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local B = require("game.biz")
local F = require("game.fund")
local W = require("game.world")
local E = require("game.econ")
local N = require("game.names")
local D = require("game.data")
local U = require("game.util")
local city = require("game.scr_city")
require("game.scr_lead")
require("game.scr_late")
local LT = require("game.late")
local SX = require("game.sectors")
local IND = require("game.industry")
require("game.scr_films")
local C, FT = ui.COL, ui.FONT
-- 0.7.0: the industries you can start a company in
local SECTORS = { { "it", "IT services" }, { "defence", "Defence & aerospace" }, { "energy", "Clean energy" },
	{ "dc", "Data centres & AI" }, { "pharma", "Pharma manufacturing" }, { "film", "Films & streaming" } }
-- what selling an offering is like, in a sentence or three
function app.offering_blurb(o)
	local t
	if o.kind == "services" then t = "Services: bill clients monthly for your people's time. Cash from day one of a contract, but you need people to deliver and clients pay late."
	elseif o.kind == "product" then t = "Product: build it first (a few quarters), then sell licences with high margins. Investors pay much more for product revenue."
	elseif o.kind == "recurring" then t = "Supply contract: clients pay every month for " .. (o.unit or "units") .. " over several years. Steady revenue that investors value well."
	else t = "Project: a one-off order (" .. (o.unit or "units") .. ") billed as you build it. Big tickets and thinner margins; when it's done you need the next order." end
	if o.asset then t = t .. " You must build a " .. SX.asset(o.asset).name:lower() .. " first, from cash and the bank's credit line." end
	if o.gate == "trials" then t = t .. " The kit goes through field trials before the final stage." end
	if o.gate == "approval" then t = t .. " Needs the aviation regulator's approval (a quarter)." end
	if o.gate == "qualification" then t = t .. " New contracts start with validation batches at a quarter of the price (two to four quarters)." end
	if o.tender then t = t .. " Usually sold by lowest-price tender." end
	if o.gate == "film" then t = t .. " Sold per film: greenlight a film (Company, then Offer) and buyers pay for its rights before or after release." end
	return t
end

local tab = "overview"

local function bar_row(label, v, max, col, y, txt)
	ui.text(label, 48, y + 4, 240, { font = FT.small, color = C.dim, shadow = false })
	ui.bar(290, y, 380, 34, v, max, col, txt)
	return y + 48
end

------------------------------------------------------------------ the corporate career
local function career()
	local st = sim.state()
	local c = st.corp
	local p = st.player
	local y = 170
	ui.card(24, y, 672, 240)
	ui.text(D.TITLES[c.title].name, 48, y + 20, 620, { font = FT.head, color = C.gold, shadow = false, fit = true })
	ui.text(D.FIRM .. ", Gurgaon · " .. c.tq .. " quarter" .. (c.tq == 1 and "" or "s") .. " in the role", 48, y + 64, 620, { font = FT.small, color = C.dim, shadow = false })
	local yy = y + 104
	yy = app.kv("Salary", U.money(c.salary) .. " a year", yy)
	yy = app.kv("This quarter's performance", U.round(c.perf, 1) .. " (" .. D.PERF_TARGET .. " meets expectations)", yy, c.perf >= D.PERF_TARGET and C.good or C.text)
	yy = app.kv("Savings", U.money(p.savings), yy)
	y = y + 260
	y = app.section("Getting promoted", y)
	ui.card(24, y, 672, 330)
	yy = y + 20
	yy = bar_row("Boss: " .. c.boss.name, c.boss.opinion, 100, C.info, yy, "opinion " .. math.floor(c.boss.opinion))
	yy = bar_row("Visibility", c.vis, 100, C.teal, yy, math.floor(c.vis) .. (c.title >= 4 and "" or " (matters from Director)"))
	yy = bar_row("Deals you helped win", c.deal_credit, math.max(100, ({ 0, 0, 0, 150, 400, 900, 2000, 4000, 9999 })[c.title]), C.gold, yy, U.money(c.deal_credit))
	local t = D.TITLES[c.title]
	local nxt = D.TITLES[c.title + 1]
	local need = "Next: " .. (nxt and nxt.name or "the top") .. ". At the Q4 appraisal you need a rating of 4+ (Exceeds), at least " .. t.min_q .. " quarters in role and your boss's opinion at " .. (48 + c.title * 3) .. "+"
	if c.title >= 5 then need = need .. ", visibility " .. (40 + (c.title - 5) * 12) .. "+" end
	if c.title >= 4 then need = need .. ", and " .. U.money(({ 0, 0, 0, 150, 400, 900, 2000, 4000 })[c.title] or 0) .. " of deals" end
	ui.text(need .. ".", 48, yy + 4, 624, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + 350
	if #c.ratings > 0 then
		local r = {}
		for _, v in ipairs(c.ratings) do table.insert(r, tostring(v)) end
		ui.text("Past ratings: " .. table.concat(r, ", "), 32, y, 656, { font = FT.small, color = C.dim, shadow = false })
		y = y + 40
	end
	ui.text("Your batchmate " .. c.rival.name .. " is " .. D.TITLES[c.rival.title].name .. ".", 32, y, 656, { font = FT.small, color = c.rival.title > c.title and C.bad or C.dim, shadow = false })
	y = y + 60
	ui.button("Quit and start your company", 60, 1060, 600, 88, function() app.go("found") end, { style = "gold", font = FT.head, icon = "rocket" })
end

------------------------------------------------------------------ founding
local fd
app.screens.found = function()
	local st = sim.state()
	local p = st.player
	if not fd then fd = { name = N.startup(), oid = "svc_data", invest = 1, salary = 0 } end
	ui.background()
	ui.text("Start your company", 32, 36, 656, { font = FT.title, shadow = false })
	ui.button("Back", 560, 40, 130, 60, function() app.stop_text(); fd = nil; app.go("work") end, { style = "secondary", font = FT.small })
	local y0 = ui.scroll_begin("found", 0, 110, 720, 1020)
	local y = y0 + 10
	y = app.section("Company name", y)
	app.text_field("coname", 24, y, 672, 72, function() return fd.name end, function(v) fd.name = v end, 24)
	y = y + 92
	-- 0.7.0: the industry first
	y = app.section("Industry", y)
	fd.sector = fd.sector or (D.offering(fd.oid).sector or "it")
	for i, e in ipairs(SECTORS) do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local soon = false
		ui.button(e[2], 24 + col * 228, y + row * 66, 216, 56, function()
			if fd.sector == e[1] then return end
			fd.sector = e[1]
			-- start on something you can sell on day one (no plant, no film needed)
			fd.oid = nil
			for _, o in ipairs(D.offerings_of(e[1])) do if not o.asset and not o.gate and not fd.oid then fd.oid = o.id end end
			fd.oid = fd.oid or D.offerings_of(e[1])[1].id
			fd.cat = D.offering(fd.oid).cat
			app.refresh()
		end, { style = fd.sector == e[1] and "gold" or "card", font = FT.tiny, enabled = not soon })
	end
	y = y + 2 * 66 + 6
	local sx = SX.get(fd.sector)
	if sx then
		ui.text(sx.why, 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + ui.text_height(sx.why, 656, FT.tiny) + 14
	end
	y = app.section("What you'll sell first", y)
	-- first the practice (6 chips, with where the market is heading), then one of its offerings
	local cur_o = D.offering(fd.oid)
	fd.cat = fd.cat or cur_o.cat
	for i, c in ipairs(E.cats_for(fd.sector)) do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local dem = E.demand(st.econ, c.id) / E.r(st.econ).leads
		local hot = dem >= 1.15 and " ↑" or dem <= 0.8 and " ↓" or ""
		ui.button(c.name .. hot, 24 + col * 228, y + row * 66, 216, 56, function()
			fd.cat = c.id
			if D.offering(fd.oid).cat ~= c.id then
				local pick
				for _, o in ipairs(D.offerings_of(fd.sector)) do if o.cat == c.id and not o.asset and not o.gate and not pick then pick = o.id end end
				for _, o in ipairs(D.offerings_of(fd.sector)) do if o.cat == c.id and not pick then pick = o.id end end
				fd.oid = pick or fd.oid
			end
			app.refresh()
		end, { style = fd.cat == c.id and "gold" or "card", font = FT.tiny })
	end
	y = y + 2 * 66 + 10
	local n = 0
	local KIND_ORDER = { "services", "recurring", "project", "product" }
	for _, kind in ipairs(KIND_ORDER) do
		for _, o in ipairs(D.offerings_of(fd.sector)) do
			if o.cat == fd.cat and o.kind == kind then
				local col, row = n % 2, math.floor(n / 2)
				local tag = o.kind == "product" and " (product)" or o.gate == "film" and " (needs a film)" or o.asset and " (needs a plant)" or o.gate == "approval" and " (needs approval)" or ""
				ui.button(o.name .. tag, 24 + col * 342, y + row * 66, 330, 56, function() fd.oid = o.id; app.refresh() end, { style = fd.oid == o.id and "gold" or "card", font = FT.tiny })
				n = n + 1
			end
		end
	end
	y = y + math.ceil(n / 2) * 66 + 4
	local o = D.offering(fd.oid)
	local blurb = app.offering_blurb(o) .. " ↑ a hot market, ↓ a cooling one."
	ui.text(blurb, 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + ui.text_height(blurb, 656, FT.tiny) + 16
	y = app.section("Put in from your savings (" .. U.money(p.savings) .. ")", y)
	-- 0.6.0: a rich founder puts in a slice, not everything
	local inv = p.savings > 10000 and { { 0.02, "2%" }, { 0.05, "5%" }, { 0.15, "15%" } } or { { 0.5, "50%" }, { 0.75, "75%" }, { 1, "All of it" } }
	if fd.invest > inv[3][1] then fd.invest = inv[1][1] end
	for i, e in ipairs(inv) do
		ui.button(e[2], 24 + (i - 1) * 226, y, 216, 64, function() fd.invest = e[1]; app.refresh() end, { style = fd.invest == e[1] and "gold" or "card", font = FT.small })
	end
	y = y + 84
	y = app.section("Your own salary", y)
	local cur = st.corp.salary
	local sal = { { 0, "Nothing" }, { 0.25, "A quarter of now" }, { 0.5, "Half of now" } }
	for i, e in ipairs(sal) do
		ui.button(e[2], 24 + (i - 1) * 226, y, 216, 64, function() fd.salary = e[1]; app.refresh() end, { style = fd.salary == e[1] and "gold" or "card", font = FT.tiny })
	end
	y = y + 84
	local money = math.max(0, p.savings * fd.invest)
	ui.text("Starting cash " .. U.money(money) .. ". Your pay " .. U.money(cur * fd.salary) .. " a year, from company cash.", 32, y, 656, { font = FT.small, shadow = false })
	y = y + 50
	ui.scroll_end(y - y0)
	local in_job = st.phase == "job"
	ui.button((in_job and "Resign and found " or "Found ") .. (fd.name ~= "" and fd.name or "it"), 60, 1150, 600, 88, function()
		if fd.name == "" then app.msg("Give your company a name.", "bad") return end
		app.stop_text()
		app.popup({ title = "Are you sure?", text = in_job and ("You'll resign from " .. D.FIRM .. " and put " .. U.money(money) .. " into " .. fd.name .. ". There's no going back to this role.") or
			("You'll put " .. U.money(money) .. " of your savings into " .. fd.name .. "."), buttons = {
			{ "Do it", function()
				sim.found(fd.name, fd.oid, money, cur * fd.salary)
				local o2 = D.offering(fd.oid)
				fd = nil
				app.save()
				tab = "overview"
				app.go("work")
				local first = o2.kind == "product" and "First, build the product (Office) and hire an engineer or two."
					or o2.sector == "film" and "Greenlight your first film from Company, then Offer: pick its size, genre and two stars, and sell its rights while you shoot. Ad films and post-production pay the bills meanwhile."
					or o2.asset and ("First, build your " .. SX.asset(o2.asset).name:lower() .. ": Company, then Offerings, then Build a plant. A fifth is paid now; the rest each quarter, from cash and the bank's credit line.")
					or o2.gate == "approval" and "First, apply for the regulator's approval (Company, then Offerings). It takes a quarter."
					or "Find your first client: prospect in Cyber City and pitch the people you know. Hire people when you win work."
				app.popup({ title = "Day one", mood = "level", text = "You're a founder. " .. first ..
					"\n\nWatch your cash on the Money tab: salaries go out every month; clients pay when they feel like it.", buttons = { { "Let's go" } } })
			end, style = "gold" }, { "Not yet" } } })
	end, { style = "gold", font = FT.head })
end

------------------------------------------------------------------ company: overview
local function overview()
	local st = sim.state()
	local co = st.co
	local y = 250
	local monthly = B.payroll_year() / 12 + (D.OFFICES[co.office].rent > 0 and D.OFFICES[co.office].rent or 0.5) + co.mkt_budget / 3
	local runway = co.cash / math.max(0.5, monthly)
	ui.card(24, y, 672, 270)
	local yy = y + 20
	yy = app.kv("Cash", U.money(co.cash), yy, co.cash < monthly * 2 and C.bad or C.text)
	yy = app.kv("Monthly costs", U.money(monthly) .. " · runway " .. (runway > 36 and "3 yrs+" or (math.floor(runway) .. " months")), yy, runway < 4 and C.bad or runway < 8 and C.warn or C.text)
	yy = app.kv("Revenue run-rate", U.money(co.runrate or 0) .. " a year", yy)
	yy = app.kv("Valuation", U.money(co.valuation or 0) .. " · you own " .. U.pct(co.founder_pct), yy)
	yy = app.kv("Rank among startups", "#" .. (W.my_rank() or "?") .. " of " .. #W.ranking(), yy)
	y = y + 290
	y = app.section("Health", y)
	ui.card(24, y, 672, 170)
	yy = y + 20
	yy = bar_row("Brand", co.brand, 100, C.teal, yy, math.floor(co.brand))
	yy = bar_row("Team morale", co.morale, 100, C.good, yy, math.floor(co.morale))
	yy = bar_row("Your stress", st.player.stress, 100, st.player.stress > 75 and C.bad or C.warn, yy, math.floor(st.player.stress))
	y = y + 190
	-- needs attention
	local todo = {}
	for _, d in ipairs(co.deals) do if d.ready and (d.owner == "you" or not d.offer) then table.insert(todo, { W.client(d.client).name .. (d.offer and " made an offer for your film's rights." or " is ready to close."), function() app.go("negotiate", { deal = d.id, back = "work" }) end }) end end
	for _, f in ipairs(co.raises or {}) do if f.stage == 4 and not f.signed then table.insert(todo, { st.investors[f.inv].name .. " sent a term sheet.", function() tab = "funding"; app.refresh() end }) end end
	if B.delivery_need() > B.delivery_capacity() + 0.3 then table.insert(todo, { "Delivery is short: " .. U.round(B.delivery_capacity(), 1) .. " of " .. B.delivery_need() .. " engineers.", function() tab = "team"; app.refresh() end }) end
	local _, od = B.receivables()
	if od > 0 then table.insert(todo, { U.money(od) .. " overdue from clients.", function() tab = "money"; app.refresh() end }) end
	if #co.staff + 2 > B.seats() then table.insert(todo, { "The office is full.", nil }) end
	for _, s in ipairs(co.staff) do
		if s.notice then table.insert(todo, { s.name .. " has resigned. Talk them round?", function() tab = "team"; app.refresh() end }) end
	end
	local nrec = #require("game.cxo").recs()
	if nrec > 0 then table.insert(todo, 1, { nrec .. " decision" .. (nrec > 1 and "s" or "") .. " from your leaders.", function() app.recs_popup() end }) end
	if co.brief then table.insert(todo, 1, { "Read your Chief of Staff's brief.", function() app.brief_popup() end }) end
	app.film_todo(todo)
	if #todo > 0 then
		y = app.section("Needs you", y)
		for _, t in ipairs(todo) do
			if y > 1090 then break end
			ui.button(t[1], 24, y, 672, 62, t[2] or function() end, { style = "card", align = "left", font = FT.small, icon = "warning", icon_color = C.warn })
			y = y + 70
		end
	end
	-- settings for the quarter
	if y < 1000 then
		y = app.section("Marketing budget a quarter", y + 6)
		local opts = { 0, 2, 5, 10, 25, 50 }
		for i, v in ipairs(opts) do
			ui.button(v == 0 and "None" or U.money(v), 24 + (i - 1) * 112, y, 104, 56, function() co.mkt_budget = v; app.refresh() end, { style = co.mkt_budget == v and "gold" or "card", font = FT.tiny })
		end
	end
end

------------------------------------------------------------------ company: pipeline
local function deal_popup(d)
	local st = sim.state()
	local cl = W.client(d.client)
	local c = d.contact and W.contact(d.contact)
	local owner = d.owner == "you" and "You" or ((U.find(st.co.staff, d.owner) or {}).name or "You")
	local finder = d.by == "inbound" and "inbound lead (brand)" or d.by == "referral" and "a referral" or d.by == "you" and "you"
		or ((U.find(st.co.staff, d.by) or {}).name or "a former colleague")
	local shape = {}
	for _, pt in ipairs(d.parts or {}) do
		local o = D.offering(pt.oid)
		if pt.kind == "services" then
			local fte = pt.fte or 1
			table.insert(shape, o.name .. ": " .. fte .. " engineers × " .. U.money(pt.rate or ((pt.fee or 0) / math.max(1, fte))) .. " a month")
		elseif pt.lic and pt.lprice then table.insert(shape, o.name .. ": " .. pt.lic .. " licences × " .. U.money(pt.lprice) .. " a year")
		elseif pt.units and pt.kind == "recurring" then
			table.insert(shape, o.name .. ": " .. pt.units .. " " .. o.unit .. " × " .. U.money(pt.uprice) .. " a year, for " .. math.floor(pt.months / 12) .. " years")
		elseif pt.units then
			table.insert(shape, o.name .. ": " .. pt.units .. " " .. o.unit .. " × " .. U.money(pt.uprice) .. ", built over " .. pt.months .. " months")
		else table.insert(shape, o.name .. ": " .. U.money(pt.acv or pt.sub or 0) .. " a year") end
	end
	local years = d.months >= 24 and (math.floor(d.months / 12 * 10 + 0.5) / 10 .. " years") or (d.months .. " months")
	local extra = ""
	if d.prem and d.prem > 0 then extra = extra .. "\nStitched platform: +" .. math.floor(d.prem * 100) .. "% for parts that work together" end
	local miss = B.missing(d)
	if #miss > 0 then
		local names = {}
		for _, m in ipairs(miss) do table.insert(names, D.offering(m).name) end
		extra = extra .. "\nThey also want " .. table.concat(names, ", ") .. ", which you don't sell. That counts against you."
	elseif d.ask and #d.ask > 1 then extra = extra .. "\nYou cover everything in their RFP." end
	-- 0.7.0: tenders, field trials, probes
	if d.tender then extra = extra .. "\nLowest-price tender: your price counts for more than who you know." end
	if d.emergency then extra = extra .. "\nEmergency buying: it moves fast." end
	if d.frozen and d.frozen > st.q then extra = extra .. "\nFrozen by a procurement probe until " .. U.qname(d.frozen) .. "." end
	if d.gate == "trials" then
		local pc = math.floor(IND.trial_pass_chance(d) * 100)
		if d.trial then extra = extra .. "\nIn field trials now: the result comes at quarter end (about " .. pc .. "% to pass)."
		elseif d.trial_ok then extra = extra .. "\nPassed field trials."
		else extra = extra .. "\nField trials come before it can close: about " .. pc .. "% to pass, from your team's quality." end
	end
	local cross = IND.cross_note(d.oid)
	if cross then extra = extra .. "\nGroup edge: " .. cross .. "." end
	if d.si then
		local si = require("game.partners").get(d.si)
		extra = extra .. "\nThrough " .. (si and si.name or "a partner") .. ", who keeps " .. math.floor((d.disc or 0) * 100) .. "%."
	end
	if d.offer then
		local pt = d.parts[1]
		local f = require("game.films").film(pt.film)
		shape = { D.offering(pt.oid).name .. " to " .. (f and f.title or "your film") .. ": they offer " .. U.money(pt.total * (1 + (d.prem or 0))) .. ", paid over " .. pt.months .. " month" .. (pt.months == 1 and "" or "s") .. "." }
		extra = "\nNo pitching needed: sign it, or push for about 10% more (they may walk away). A rights seller signs offers for you at quarter end."
		years = "A buyer's offer"
	end
	local txt = (d.rfp and ("Multi-year RFP · " .. years) or years) .. "\n" .. table.concat(shape, "\n") .. "\nValue " .. U.money(tonumber(d.tcv) or 0) ..
		(d.months > 12 and (" (" .. U.money((tonumber(d.tcv) or 0) * 12 / d.months) .. " a year)") or "") .. extra ..
		"\nStage: " .. (d.ready and "Ready to close" or d.trial and "In field trials" or (D.STAGES[d.stage] .. ", " .. math.floor(d.prog / B.need(d) * 100) .. "% through")) ..
		"\nHeat " .. math.floor(d.heat) .. " (deals go cold without attention)" ..
		"\nOrigin: " .. D.city(d.city or cl.city).name .. ", found by " .. finder .. " (" .. d.source .. ")" ..
		"\nOwner: " .. owner .. (c and ("\nContact: " .. c.name .. ", " .. c.title .. " (relationship " .. math.floor(c.rel) .. ")") or "")
	local buttons = {}
	if d.ready then table.insert(buttons, { "Negotiate", function() app.go("negotiate", { deal = d.id, back = "work" }) end }) end
	if B.can_platform(d) then
		local opts = B.platform_options(d)
		local names = {}
		for i = 1, math.min(2, #opts) do table.insert(names, D.offering(opts[i]).name) end
		table.insert(buttons, { "Propose a platform: add " .. table.concat(names, " + "), function()
			local added = B.make_platform(d); app.save()
			app.msg("The proposal now covers " .. table.concat(added, " and ") .. " too. Worth " .. U.money(d.tcv) .. "; it will take more work to close.", "good", "A bigger deal")
		end, style = "secondary" })
	end
	local sales = B.staff_of("sales")
	if #sales > 0 then
		table.insert(buttons, { d.owner == "you" and "Hand it to sales" or "Take it over yourself", function()
			if d.owner == "you" then
				local s = B.best_rep(d)
				if s then d.owner = s.id; sim.toast("Handed to " .. s.name .. " (now " .. B.rep_load(s) .. " deals)", "info") end
			else d.owner = "you" end
			app.save()
		end, style = "secondary" })
	end
	table.insert(buttons, { "Drop this deal", function() U.remove_id(st.co.deals, d.id); app.save() end, style = "danger" })
	table.insert(buttons, { "Close" })
	app.popup({ title = cl.name, portrait = c and c.pt, name = c and c.name or cl.name, text = txt, buttons = buttons })
end

local pfilter, psort = 0, "stage"
local PFILTERS = { { 0, "All" }, { 50, "₹50L+" }, { 100, "₹1 Cr+" }, { 500, "₹5 Cr+" } }
local FLOORS = { 0, 50, 100, 500 }
local function pipeline()
	local st = sim.state()
	local co = st.co
	local y = 250
	local won, lost, cold = co.counts.contracts, co.counts.lost, co.counts.cold
	ui.text(#co.deals .. " open · won " .. won .. " · lost " .. lost .. " · went cold " .. cold, 32, y, 656, { font = FT.small, color = C.dim, shadow = false, fit = true })
	y = y + 38
	-- size filter and order
	local fw = 672 / (#PFILTERS + 1)
	for i, f in ipairs(PFILTERS) do
		ui.button(f[2], 24 + (i - 1) * fw + 2, y, fw - 4, 50, function() pfilter = f[1]; ui.scroll_reset("pipeline"); app.refresh() end,
			{ style = pfilter == f[1] and "gold" or "card", tint = pfilter ~= f[1] and C.card or nil, font = FT.tiny })
	end
	ui.button(psort == "stage" and "By stage" or "Biggest", 24 + #PFILTERS * fw + 2, y, fw - 4, 50, function()
		psort = psort == "stage" and "size" or "stage"; ui.scroll_reset("pipeline"); app.refresh() end, { style = "secondary", font = FT.tiny })
	y = y + 60
	-- what you handle yourself
	local floor = co.founder_floor or 0
	local fi = 1
	for i, v in ipairs(FLOORS) do if v == floor then fi = i end end
	local nxt = FLOORS[fi % #FLOORS + 1]
	ui.button(floor == 0 and "You take every deal · tap: sales takes deals under ₹50L" or ("Sales takes deals under " .. U.money(floor) .. " · tap to change"), 24, y, 672, 48, function()
		co.founder_floor = nxt; app.save(); app.refresh() end, { style = "card", tint = C.card, font = FT.tiny, enabled = #B.staff_of("sales") > 0 })
	y = y + 58
	local list = {}
	-- 0.5.5: a deal with a missing or broken value can't break the order (that froze the game)
	local function v(d) local x = tonumber(d.tcv) or 0; return x == x and x or 0 end
	for _, d in ipairs(co.deals) do if v(d) >= pfilter then table.insert(list, d) end end
	local rank = {}
	for i, d in ipairs(list) do rank[d] = i end
	table.sort(list, function(a, b)
		if psort ~= "size" then
			local ra, rb = a.ready and 1 or 0, b.ready and 1 or 0
			if ra ~= rb then return ra > rb end
			local sa, sb = tonumber(a.stage) or 0, tonumber(b.stage) or 0
			if sa ~= sb then return sa > sb end
		end
		if v(a) ~= v(b) then return v(a) > v(b) end
		return rank[a] < rank[b]
	end)
	if #list == 0 then
		ui.text(#co.deals == 0 and "No deals. Prospect in Cyber City, pitch someone you know, or build the brand for inbound leads." or "No deals that size.", 32, y + 20, 656, { font = FT.body, color = C.dim, shadow = false })
		return
	end
	local y0 = ui.scroll_begin("pipeline", 0, y, 720, 1160 - y)
	local yy = y0
	for _, d in ipairs(list) do
		local cl = W.client(d.client)
		ui.button("", 24, yy, 672, 120, function() deal_popup(d) end, { style = "card", tint = d.ready and C.card3 or C.card })
		ui.text(cl.name, 48, yy + 14, 430, { font = FT.bold, shadow = false, fit = true })
		ui.text(U.money(v(d)), 470, yy + 14, 200, { font = FT.num, align = "right", color = C.gold, shadow = false })
		local own = d.owner ~= "you" and U.find(co.staff, d.owner)
		local stage = (own and (own.name:match("^(%S+)") .. " · ") or "") .. (d.offer and (own and "signs it at quarter end" or "Rights offer: tap to sign") or d.ready and "Ready to close" or d.trial and "In field trials" or D.STAGES[d.stage]) .. (d.tender and " · tender" or "") .. (d.rfp and (d.months >= 12 and (" · " .. math.floor(d.months / 12 + 0.5) .. "-yr RFP") or " · RFP") or "") ..
			((d.parts and #d.parts > 1) and " · platform" or "") .. (d.si and " · partner" or "")
		local who = d.owner == "you" and "you" or ((U.find(co.staff, d.owner) or {}).name or "sales"):match("^(%S+)")
		ui.text(stage .. " · " .. D.city(d.city or cl.city).name .. " · " .. who, 48, yy + 52, 430, { font = FT.tiny, color = d.ready and C.good or C.dim, shadow = false, fit = true })
		for s = 1, 5 do ui.panel("bar", 48 + (s - 1) * 52, yy + 88, 44, 14, s < d.stage and C.teal or (s == d.stage and C.gold or C.card3)) end
		ui.bar(470, yy + 82, 200, 26, d.heat, 100, d.heat > 50 and C.warn or C.info, "heat")
		yy = yy + 132
	end
	ui.scroll_end(yy - y0 + 20)
end

------------------------------------------------------------------ company: team
local function staff_popup(s)
	local st = sim.state()
	local buttons = {}
	local extra = ""
	if s.notice then
		local why = ({ pay = "says she's paid below the market", offer = "has a better offer", unhappy = "is unhappy here", unpaid = "hasn't been paid on time" })[s.why or "offer"]
		why = s.sex == "m" and why:gsub("she's", "he's") or why
		extra = extra .. "\nHAS RESIGNED: leaves at the end of " .. U.qname(s.notice + 1) .. ". " .. s.name:match("^(%S+)") .. " " .. why .. "."
		if not s.talked then table.insert(buttons, { "Talk it out", function()
			local ok = B.retain(s, "talk"); app.save()
			app.msg(ok and (s.name .. " is staying.") or (s.name .. " has made up their mind... for now."), ok and "good" or "bad")
		end }) end
		if not s.countered then
			local offer = U.round(math.max(s.salary * 1.2, B.salary_for(s.role, s.talent) * 1.1), 1)
			table.insert(buttons, { "Counter-offer: " .. U.money(offer) .. "/yr", function()
				local ok = B.retain(s, "counter"); app.save()
				app.msg(ok and (s.name .. " accepts and stays.") or (s.name .. " turns it down. The raise stands until they leave."), ok and "good" or "bad")
			end, style = "secondary" })
		end
	end
	if s.exec then
		extra = extra .. "\n" .. D.trait(s.trait).name .. ": " .. D.trait(s.trait).text .. "\n" .. D.EXEC_JOB[s.role]
		if s.poached_by and s.notice then extra = extra .. "\n" .. s.poached_by .. " has offered " .. (s.sex == "f" and "her" or "him") .. " a job." end
	end
	if s.role == "eng" and s.spec then extra = extra .. "\nPractice: " .. E.cat(s.spec).name end
	if s.role == "csm" then
		local _, books = B.csm_books()
		local b = books[s.id]
		extra = extra .. "\nLooks after " .. (b and b.n or 0) .. " account" .. ((b and b.n == 1) and "" or "s") .. " worth " .. U.money(b and b.total or 0) .. " a year (capacity " .. U.money(D.CSM_BOOK) .. ")"
	end
	if s.role == "sales" or s.role == "csm" then
		local found, won = 0, 0
		for _, w in ipairs(st.co.wins or {}) do if w.q >= st.q - 3 and w.by == s.id then found = found + 1; won = won + w.acv end end
		extra = extra .. "\nLast 4 quarters: found " .. found .. " won deal" .. (found == 1 and "" or "s") .. " worth " .. U.money(won) .. " a year" ..
			(s.salary > 0 and (" (" .. U.round(won / (s.salary * 1.12), 1) .. "x their cost)") or "")
	end
	if s.role == "eng" then
		local opts = { { "delivery", "Client delivery" } }
		for _, pr in ipairs(st.co.products) do if not pr.retired then table.insert(opts, { pr.id, "Build " .. pr.name }) end end
		for _, o in ipairs(opts) do
			table.insert(buttons, { (s.assign == o[1] and "• " or "") .. o[2], function() s.assign = o[1]; s.pin = B.exec_of("cto") and true or nil; app.save() end, style = s.assign == o[1] and "gold" or "secondary" })
		end
		if B.exec_of("cto") then
			extra = extra .. (s.pin and "\nYou placed them yourself; your CTO leaves them there." or "\nYour CTO decides where engineers work each quarter. Placing this one yourself keeps them there.")
			if s.pin then table.insert(buttons, { "Let the CTO decide", function() s.pin = nil; app.save() end, style = "secondary" }) end
		end
	end
	table.insert(buttons, { "Give a 15% raise", function() s.salary = U.round(s.salary * 1.15, 1); s.morale = math.min(100, s.morale + 15); app.save() end, style = "secondary" })
	table.insert(buttons, { "Let go (2 months' pay)", function()
		app.popup({ title = "Let " .. s.name .. " go?", text = "Severance is two months' pay; the team's morale dips.", buttons = {
			{ "Let go", function() B.fire(s.id); app.save() end, style = "danger" }, { "Keep" } } })
	end, style = "danger" })
	local gap_note = ""
	if s.sex == "f" and (not s.rom or s.rom.status == "unmet") then
		table.insert(buttons, { "Ask her out", function() app.ask_out(s) end, style = "secondary" })
		local note = require("game.romance").gap_note(s)
		if note then gap_note = "\n" .. note end
	end
	table.insert(buttons, { "Close" })
	local market = B.salary_for(s.role, s.talent)
	app.popup({ title = s.name, portrait = s.pt, name = s.name, text = IND.role_name(s.role) .. " · talent " .. s.talent .. " · " .. D.city(s.city or "delhi").name .. "\nSalary " .. U.money(s.salary) .. " (market " .. U.money(market) .. ")\nMorale " .. math.floor(s.morale) ..
		(s.role == "sales" and ("\nDeals closed " .. s.deals) or "") .. ((s.ramp or 1) < 1 and "\nStill ramping up" or "") .. (IND.role_job(s.role) and ("\n\n" .. IND.role_job(s.role)) or "") .. extra .. gap_note, buttons = buttons })
end
app.staff_popup = staff_popup
function app.roles_popup()
	local out = {}
	for _, r in ipairs(D.ROLE_ORDER) do
		local j = IND.role_job(r)
		if j then table.insert(out, IND.role_plural(r) .. " (" .. #B.staff_of(r) .. "): " .. j) end
	end
	app.popup({ title = "Who does what", text = table.concat(out, "\n\n"), buttons = { { "Close" } } })
end
function app.origin_popup()
	local by, cities = B.origin_report()
	local list = {}
	table.insert(list, { label = "BY WHO FOUND THEM", sub = "a year's value won · their yearly cost", header = true })
	for _, r in ipairs(by) do
		table.insert(list, { label = r.label .. ": " .. U.money(r.acv), sub = r.n .. " deal" .. (r.n == 1 and "" or "s") ..
			(r.cost > 0 and (" · costs " .. U.money(r.cost) .. " · " .. U.round(r.acv / r.cost, 1) .. "x") or ""), portrait = false, info = true })
	end
	table.insert(list, { label = "BY CITY", sub = "a year's value won · salespeople + office there", header = true })
	for _, r in ipairs(cities) do
		table.insert(list, { label = r.label .. ": " .. U.money(r.acv), sub = r.n .. " deal" .. (r.n == 1 and "" or "s") ..
			(r.cost > 0 and (" · costs " .. U.money(r.cost) .. " · " .. U.round(r.acv / r.cost, 1) .. "x") or ""), portrait = false, info = true })
	end
	app.popup({ title = "Where deals come from", text = "Contracts won in the last four quarters, by who found them and where. Roughly 3x their cost or better pays for itself.", list = list, buttons = { { "Close" } } })
end
local function team()
	local st = sim.state()
	local co = st.co
	local y = 250
	ui.card(24, y, 672, 150)
	local yy = y + 18
	yy = app.kv("People", #co.staff .. " + you · office " .. D.OFFICES[co.office].name .. " (" .. B.seats() .. " seats)", yy)
	yy = app.kv("Payroll", U.money(B.payroll_year()) .. " a year", yy)
	yy = app.kv("Delivery", U.round(B.delivery_capacity(), 1) .. " staffed of " .. B.delivery_need() .. " needed", yy, B.delivery_need() > B.delivery_capacity() + 0.3 and C.bad or C.good)
	y = y + 166
	-- office moves
	local nxt = D.OFFICES[co.office + 1]
	if nxt then
		ui.button("Move to: " .. nxt.name .. " (" .. U.money(nxt.rent) .. "/mo)", 24, y, 672, 60, function()
			co.office = co.office + 1; B.spend(nxt.rent * 2, "deposit"); app.save(); app.refresh()
		end, { style = "secondary", font = FT.tiny })
		y = y + 72
	end
	ui.button("Where deals come from (last 4 quarters)", 24, y, 672, 56, function() app.origin_popup() end, { style = "card", tint = C.card, font = FT.small, icon = "chart" })
	y = y + 66
	-- the leadership team: five seats
	local filled = 0
	for _, r in ipairs(D.EXEC_ORDER) do if B.exec_of(r) then filled = filled + 1 end end
	local nrec = #require("game.cxo").recs()
	ui.button("Leadership " .. filled .. "/" .. #D.EXEC_ORDER .. (nrec > 0 and (" · " .. nrec .. " decision" .. (nrec > 1 and "s" or "")) or ""), 24, y, 672, 56,
		function() app.leaders_popup() end, { style = nrec > 0 and "gold" or "card", tint = nrec == 0 and C.card or nil, font = FT.small, icon = "people" })
	y = y + 66
	ui.text("Hire at the Office (interviews) or the Campus (graduates).", 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + 36
	if IND.role_job("eng") then
		ui.button("Who does what in your studio", 24, y, 672, 52, function() app.roles_popup() end, { style = "card", font = FT.small, icon = "help" })
		y = y + 62
	end
	local y0 = ui.scroll_begin("team", 0, y, 720, 1160 - y)
	local yy2 = y0
	local list = {}
	for _, s in ipairs(co.staff) do table.insert(list, s) end
	table.sort(list, function(a, b)
		if (a.exec or false) ~= (b.exec or false) then return a.exec == true end
		if a.role ~= b.role then return a.role < b.role end return a.talent > b.talent end)
	for _, s in ipairs(list) do
		ui.button("", 24, yy2, 672, 96, function() staff_popup(s) end, { style = "card" })
		ui.portrait(s.pt, 40, yy2 + 12, 72, { name = s.name })
		ui.text(s.name, 128, yy2 + 12, 360, { font = FT.bold, shadow = false, fit = true })
		local where = s.role == "eng" and ((s.assign == "delivery" and "delivery" or ((B.product(s.assign) or {}).name or "unassigned")) ..
			(s.spec and (" · " .. E.cat(s.spec).name) or "")) or s.exec and D.trait(s.trait).name or D.city(s.city or "delhi").name
		ui.text(s.notice and ("Resigned · leaves end of " .. U.qname(s.notice + 1)) or (IND.role_name(s.role) .. " · " .. where), 128, yy2 + 52, 360,
			{ font = FT.tiny, color = s.notice and C.bad or C.dim, shadow = false, fit = true })
		ui.text("talent " .. s.talent, 490, yy2 + 14, 180, { font = FT.num, align = "right", shadow = false })
		ui.text(U.money(s.salary) .. "/yr", 490, yy2 + 52, 180, { font = FT.tiny, align = "right", color = s.morale < 45 and C.bad or C.dim, shadow = false })
		yy2 = yy2 + 106
	end
	ui.scroll_end(yy2 - y0 + 20)
end

------------------------------------------------------------------ company: products
-- 0.7.0: building a plant (sizes for the ones sold by the unit)
local function build_confirm(a, units)
	local cost, q = IND.quote(a.id, units)
	local ok, need = IND.can_build(a.id, units)
	local what = a.per and (U.round(units, 0) .. " " .. a.per .. " " .. a.name:lower()) or a.name:lower()
	app.popup({ title = "Build a " .. what .. "?", mood = "coin",
		text = "It costs about " .. U.money(cost) .. " and takes about " .. q .. " quarters. A fifth (" .. U.money(need) .. ") goes now; the rest each quarter as it's built, " ..
			"from cash first and then the bank, which lends against what you've paid for." .. (a.makes and ("\n\n" .. a.makes:sub(1, 1):upper() .. a.makes:sub(2) .. ".") or "") ..
			(ok and "" or "\n\nYou can't raise the first fifth right now."),
		buttons = { { "Build it", function()
			local x = IND.build(a.id, units)
			app.save()
			app.msg(x.name .. " is under way. Contracts that need it can be sold now; they deliver once it's built.", "good", "Ground broken")
		end, enabled = ok, style = "gold" }, { "Not now" } } })
end
function app.build_popup(only)
	local co = sim.state().co
	local sx = SX.get(co.sector)
	local list = {}
	for _, a in ipairs(sx and sx.assets or {}) do
		if (a.capex[2] or 0) > 0 and (not only or only == a.id) then
			if a.per then
				for _, u in ipairs(SX.SIZES[a.id] or { 1 }) do
					local cost, q = IND.quote(a.id, u)
					local ok = IND.can_build(a.id, u)
					table.insert(list, { label = a.name .. " · " .. u .. " " .. a.per, portrait = false, enabled = ok,
						sub = U.money(cost) .. " · " .. q .. " quarters to build", fn = function() build_confirm(a, u) end })
				end
			else
				local cost, q = IND.quote(a.id, 1)
				local ok = IND.can_build(a.id, 1)
				table.insert(list, { label = a.name, portrait = false, enabled = ok, sub = U.money(cost) .. " · " .. q .. " quarters to build" .. (a.makes and (" · " .. a.makes) or ""),
					fn = function() build_confirm(a, 1) end })
			end
		end
	end
	app.popup({ title = "Build a plant", text = "You can borrow against plants as you pay for them. Running costs are about 1.2% of the cost a year, full or empty.", list = list, buttons = { { "Cancel" } } })
end
local function plant_line(o)
	local a = SX.asset(o.asset)
	if not IND.planned(o.asset) then return "Needs a " .. a.name:lower() .. ".", C.warn end
	local cap = IND.capacity(o.asset)
	if cap <= 0 then return a.name .. " being built: you can sell now, and deliver once it's up.", C.dim end
	if a.per then
		return a.name .. ": " .. U.round(IND.used(o.asset), 1) .. " of " .. U.round(cap, 1) .. " " .. a.per .. " sold", IND.used(o.asset) > cap and C.warn or C.dim
	end
	return a.name .. ": " .. math.floor(IND.used(o.asset) / math.max(1, cap) * 100) .. "% used", IND.used(o.asset) > cap and C.warn or C.dim
end
local function products()
	local st = sim.state()
	local co = st.co
	local it = IND.is_it(co)
	local y0 = ui.scroll_begin("offer", 0, 250, 720, 910)
	local y = y0
	-- 0.8.0: a film company's slate comes first
	if co.sector == "film" then y = app.slate_panel(y) end
	for _, oid in ipairs(co.offerings) do
		local o = D.offering(oid)
		local pr = B.product_for(oid)
		local h = 140
		ui.card(24, y, 672, h)
		ui.icon(o.kind == "product" and "product" or o.kind == "recurring" and "bolt" or o.kind == "project" and "briefcase" or "people", 70, y + 50, 50, C.gold)
		ui.text(o.name, 110, y + 18, 560, { font = FT.bold, shadow = false, fit = true })
		local dem = E.demand(st.econ, o.cat)
		local sub = E.cat(o.cat).name .. " · demand " .. (dem >= 1.15 and "hot" or dem >= 0.9 and "steady" or "weak") .. (it and "" or (" · " .. IND.KIND_NAME[o.kind]:lower()))
		ui.text(sub, 110, y + 56, 560, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
		if pr then
			if pr.retired then ui.text("Retired", 110, y + 92, 300, { font = FT.small, color = C.faint, shadow = false })
			elseif pr.live then
				local bar = E.bar(st.econ, pr.cat)
				ui.bar(110, y + 90, 380, 32, pr.quality, 100, pr.quality >= bar and C.good or C.bad, "quality " .. math.floor(pr.quality) .. " · market bar " .. math.floor(bar))
				ui.text(B.customers(pr) .. " customers", 500, y + 94, 170, { font = FT.tiny, align = "right", shadow = false })
			else
				ui.bar(110, y + 90, 380, 32, pr.dev, 100, C.info, math.floor(pr.dev) .. "% built")
				ui.text(U.round(B.product_capacity(pr), 0) .. " pts/qtr from team", 500, y + 94, 170, { font = FT.tiny, align = "right", color = C.dim, shadow = false })
			end
		elseif o.gate == "film" then
			-- 0.8.0: rights are sold film by film
			local left = 0
			for _, f in ipairs(co.films or {}) do if not f.rights[o.id] then left = left + 1 end end
			ui.text(left > 0 and ("Unsold on " .. left .. " of your films") or "Every film's rights sold; greenlight another", 110, y + 92, 560,
				{ font = FT.tiny, color = left > 0 and C.dim or C.warn, shadow = false, fit = true })
		elseif o.sector and not IND.approved(o) then
			local waiting = co.approving and co.approving[o.id]
			ui.text(waiting and "Waiting for the regulator (decides at quarter end)." or "Needs the aviation regulator's approval.", 110, y + 92, 390, { font = FT.tiny, color = C.warn, shadow = false })
			if not waiting then
				ui.button("Apply " .. U.money(IND.APPROVAL_FEE), 510, y + 80, 170, 50, function() IND.apply_approval(o.id); app.save() end, { style = "gold", font = FT.tiny })
			end
		elseif o.asset then
			local t, col = plant_line(o)
			ui.text(t, 110, y + 92, IND.planned(o.asset) and 560 or 390, { font = FT.tiny, color = col, shadow = false, fit = true })
			if not IND.planned(o.asset) then
				ui.button("Build", 530, y + 80, 150, 50, function() app.build_popup(o.asset) end, { style = "gold", font = FT.tiny })
			end
		else
			ui.text("Quality comes from your delivery team (" .. math.floor(B.capability(o)) .. ").", 110, y + 92, 560, { font = FT.tiny, color = C.dim, shadow = false })
		end
		y = y + h + 14
	end
	-- 0.7.0: plants
	if not it then
		y = app.section("Plants", y + 6)
		local any = false
		for _, x in ipairs(IND.assets(co)) do
			any = true
			local a = SX.asset(x.aid)
			ui.card(24, y, 672, 110)
			ui.icon("office", 70, y + 55, 46, x.built and C.good or C.info)
			ui.text(x.name .. (a.per and (" · " .. U.round(x.units, 0) .. " " .. a.per) or ""), 110, y + 16, 560, { font = FT.bold, shadow = false, fit = true })
			local line
			if x.warning and x.warning > st.q then line = "Warning letter: no US shipments for now"
			elseif x.down and x.down > st.q then line = "Offline after damage; back next quarter"
			elseif x.built then
				local cap, used = IND.capacity(x.aid), IND.used(x.aid)
				line = "Running · " .. (cap > 0 and (math.floor(math.min(9.99, used / cap) * 100) .. "% of capacity sold") or "") .. " · cost " .. U.money(x.cost)
			else line = "Being built: " .. x.q_left .. " quarter" .. (x.q_left == 1 and "" or "s") .. " left · paid " .. U.money(x.paid) .. " of " .. U.money(x.cost) end
			ui.text(line, 110, y + 60, 570, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
			y = y + 124
		end
		if not any then
			ui.text("No plants yet. Offerings marked with a plant need one before you can sell them.", 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
			y = y + 50
		end
		ui.button("Build a plant", 24, y, 672, 68, function() app.build_popup() end, { style = "gold", icon = "office" })
		y = y + 86
		ui.text("Credit line " .. U.money(B.credit_limit()) .. " · borrowed " .. U.money(co.loan), 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + 44
	else
		ui.text("Products age as the market moves: keep engineers on them, or retire them and build the next one.", 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + 60
	end
	ui.button("Add an offering", 24, y, it and 330 or 672, 72, function()
		local list = {}
		local have = {}
		for _, x in ipairs(co.offerings) do have[x] = true end
		for _, cat in ipairs(E.cats_for(co.sector)) do
			local rows = {}
			for _, o in ipairs(D.offerings_of(co.sector)) do
				if o.cat == cat.id and not have[o.id] and o.gate ~= "film" then
					-- what it stitches to that you already sell
					local links = {}
					for _, b in ipairs(D.links_of(o.id)) do if have[b] then table.insert(links, D.offering(b).name) end end
					local kind = o.kind == "product" and "Product (build it first)" or o.kind == "services" and ("Services" .. (o.prem and " · specialist rates" or ""))
						or IND.KIND_NAME[o.kind]
					if o.asset then kind = kind .. " · needs a " .. SX.asset(o.asset).name:lower() end
					if o.gate == "approval" then kind = kind .. " · needs approval" end
					table.insert(rows, { label = o.name, portrait = false,
						sub = kind .. (#links > 0 and (" · links with " .. table.concat(links, ", ")) or ""),
						fn = function() B.add_offering(o.id); app.save() end })
				end
			end
			if #rows > 0 then
				table.insert(list, { label = cat.name:upper(), header = true })
				for _, r in ipairs(rows) do table.insert(list, r) end
			end
		end
		app.popup({ title = "Add an offering", text = "Offerings that link together can be sold as one platform: bigger deals that clients keep longer.", list = list, buttons = { { "Cancel" } } })
	end, { style = "secondary" })
	if it then ui.button("Partners (SIs)", 366, y, 330, 72, function() app.partners_popup() end, { style = "card", tint = C.card, font = FT.small }) end
	local live = {}
	for _, pr in ipairs(co.products) do if not pr.retired then table.insert(live, pr) end end
	if #live > 0 then
		ui.button("Retire a product", 120, y + 86, 480, 64, function()
			local list = {}
			for _, pr in ipairs(live) do table.insert(list, { label = pr.name, sub = B.customers(pr) .. " customers will churn at renewal", portrait = false, fn = function()
				pr.retired = true
				for _, s in ipairs(co.staff) do if s.assign == pr.id then s.assign = "delivery" end end
				app.save()
			end }) end
			app.popup({ title = "Retire which?", list = list, buttons = { { "Cancel" } } })
		end, { style = "card", font = FT.small })
		y = y + 86
	end
	ui.scroll_end(y + 90 - y0)
end

------------------------------------------------------------------ company: money (the MIS)
local function neg(v) return v > 0.005 and ("–" .. U.money(v)) or "—" end
local function money()
	local st = sim.state()
	local co = st.co
	local m = co.mis_last
	local y0 = ui.scroll_begin("money", 0, 250, 720, 910)
	local y = y0
	-- P&L
	y = app.section("Last quarter: profit and loss", y)
	ui.card(24, y, 672, 440)
	local yy = y + 16
	if m then
		yy = app.kv("Revenue (earned)", U.money(m.rev), yy, C.good)
		if IND.is_it(co) then
			yy = app.kv("   services · product", U.money(m.rev_svc) .. " · " .. U.money(m.rev_prd), yy, C.dim)
			yy = app.kv("Hosting & support", neg(m.cogs), yy)
		else
			yy = app.kv("   services · supply · projects", U.money(m.rev_svc) .. " · " .. U.money(m.rev_rec or 0) .. " · " .. U.money(m.rev_prj or 0), yy, C.dim)
			yy = app.kv("Materials, power & plant upkeep", neg(m.cogs), yy)
		end
		yy = app.kv("Salaries", neg(m.staff_accrued or 0), yy)
		yy = app.kv("Rent & tools", neg(m.rent + m.tools), yy)
		yy = app.kv("Marketing", neg(m.mkt), yy)
		yy = app.kv("Travel, events, commissions", neg(m.other), yy)
		yy = app.kv("EBITDA", U.money(m.ebitda), yy, m.ebitda >= 0 and C.good or C.bad)
		yy = app.kv("Interest & bank fees", neg(m.fin), yy)
		yy = app.kv("Tax", neg(m.tax), yy)
		yy = app.kv("Net profit", U.money(m.net), yy, m.net >= 0 and C.good or C.bad)
	else
		ui.text("Your first quarter's numbers appear here at quarter end.", 48, yy, 620, { font = FT.small, color = C.dim, shadow = false })
	end
	y = y + 456
	-- cash
	y = app.section("Cash this quarter so far", y)
	local plants = (co.mis.capex or 0) > 0 or (co.mis_last and (co.mis_last.capex or 0) > 0)
	ui.card(24, y, 672, plants and 244 or 200)
	yy = y + 16
	local cm = co.mis
	yy = app.kv("Opening cash", U.money(co.cash_start or co.cash), yy)
	yy = app.kv("Collected from clients", U.money(cm.collect), yy, C.good)
	yy = app.kv("Spent so far (actions)", neg(cm.other), yy)
	if plants then yy = app.kv("Plants paid for (last quarter)", neg(co.mis_last and co.mis_last.capex or 0), yy) end
	yy = app.kv("Cash now", U.money(co.cash), yy, co.cash < 0 and C.bad or C.text)
	ui.text("Salaries and rent go out monthly at quarter end.", 48, yy, 620, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + (plants and 260 or 216)
	-- receivables
	local tot, od = B.receivables()
	y = app.section("Receivables (owed to you)", y)
	local ag = B.ageing()
	ui.card(24, y, 672, 200)
	yy = y + 16
	yy = app.kv("Not yet due", U.money(ag[1]), yy)
	yy = app.kv("Up to 30 days late", U.money(ag[2]), yy, ag[2] > 0 and C.warn or C.text)
	yy = app.kv("31-60 days late", U.money(ag[3]), yy, ag[3] > 0 and C.warn or C.text)
	yy = app.kv("Over 60 days late", U.money(ag[4]), yy, ag[4] > 0 and C.bad or C.text)
	y = y + 216
	-- invoices you can discount
	local disc = {}
	for _, i in ipairs(co.invoices) do if B.can_discount(i) then table.insert(disc, i) end end
	if #disc > 0 then
		ui.button("Discount an invoice with the bank (" .. #disc .. ")", 24, y, 672, 64, function()
			local list = {}
			for _, i in ipairs(disc) do
				local months = math.max(1, i.due - st.month)
				local fee = i.amount * (0.012 * months + 0.008)
				table.insert(list, { label = W.client(i.client).name .. " · " .. U.money(i.amount), sub = "Due in " .. months .. " month" .. (months > 1 and "s" or "") .. ". Get " .. U.money(i.amount - fee) .. " now (fee " .. U.money(fee) .. ")", portrait = false,
					fn = function() local got = B.discount(i.id); app.save(); app.popup({ title = "Cash in", mood = "coin", text = U.money(got) .. " is in the bank.", buttons = { { "OK" } } }) end })
			end
			app.popup({ title = "Invoice discounting", text = "The bank pays you now and collects from the client later.", list = list, buttons = { { "Cancel" } } })
		end, { style = "secondary", font = FT.small })
		y = y + 78
	end
	-- credit line
	y = app.section("Bank credit line", y)
	ui.card(24, y, 672, 170)
	yy = y + 16
	local lim = B.credit_limit()
	yy = app.kv("Limit (against receivables)", U.money(lim), yy)
	yy = app.kv("Drawn · interest", U.money(co.loan) .. " · " .. U.pct(E.interest(st.econ), 1) .. " a year", yy)
	ui.button("Draw " .. U.money(math.max(0, (lim - co.loan) / 2)), 48, yy + 6, 300, 56, function() B.borrow((lim - co.loan) / 2); app.save(); app.refresh() end, { style = "secondary", font = FT.tiny, enabled = lim - co.loan > 1 })
	ui.button("Repay " .. U.money(math.min(co.loan, math.max(0, co.cash))), 372, yy + 6, 300, 56, function() B.repay(co.loan); app.save(); app.refresh() end, { style = "secondary", font = FT.tiny, enabled = co.loan > 0 and co.cash > 0 })
	y = y + 186
	-- your own pay
	y = app.section("Paying yourself", y)
	ui.card(24, y, 672, 136)
	ui.text("Your salary: " .. U.money(co.founder_salary) .. " a year (from next month). The board notices if it's out of line with the company.", 48, y + 12, 624, { font = FT.tiny, color = C.dim, shadow = false })
	local SAL = { 0, 24, 50, 100, 200, 500, 1000 }
	for i, v in ipairs(SAL) do
		ui.button(v == 0 and "Nil" or U.money(v), 40 + (i - 1) * 90, y + 70, 84, 52, function()
			co.founder_salary = v
			-- investors frown at a founder paying himself more than the business can carry
			if co.round > 0 and v > math.max(24, (co.runrate or 0) * 0.08) then
				for _, f in ipairs(co.cap) do f.mood = (f.mood or 0) - 1 end
				sim.toast("Your investors raise an eyebrow at your salary.", "bad")
			end
			app.save(); app.refresh()
		end, { style = co.founder_salary == v and "gold" or "card", tint = co.founder_salary ~= v and C.card or nil, font = FT.tiny })
	end
	y = y + 150
	ui.card(24, y, 672, 130)
	ui.text("Or take money out as a bonus (taxed at 30%).", 48, y + 14, 624, { font = FT.tiny, color = C.dim, shadow = false })
	for i, amt in ipairs({ 10, 50, 200, 1000 }) do
		ui.button(U.money(amt), 48 + (i - 1) * 156, y + 62, 144, 54, function()
			app.popup({ title = "Pay yourself " .. U.money(amt) .. "?", text = "You keep " .. U.money(amt * 0.7) .. " after tax. Cash left in the company: " .. U.money(co.cash - amt) .. ".", buttons = {
				{ "Pay me", function() B.spend(amt, "bonus"); st.player.savings = st.player.savings + amt * 0.7; app.save() end, style = "gold" }, { "No" } } })
		end, { style = "secondary", font = FT.tiny, enabled = co.cash > amt * 1.5 })
	end
	y = y + 146
	-- history
	if #co.history > 1 then
		y = app.section("Revenue by quarter", y)
		ui.card(24, y, 672, 220)
		local n = math.min(8, #co.history)
		local mx = 1
		for i = #co.history - n + 1, #co.history do mx = math.max(mx, co.history[i].rev, math.abs(co.history[i].net)) end
		for k = 1, n do
			local h = co.history[#co.history - n + k]
			local bx = 48 + (k - 1) * 78
			local bh = 140 * h.rev / mx
			ui.box(bx, y + 170 - bh, 34, math.max(2, bh), C.teal)
			local nh = 140 * math.abs(h.net) / mx
			ui.box(bx + 36, y + 170 - nh, 20, math.max(2, nh), h.net >= 0 and C.good or C.bad)
			ui.text(U.qname(h.q):sub(1, 2), bx - 4, y + 180, 70, { font = FT.tiny, color = C.dim, shadow = false })
		end
		y = y + 236
	end
	ui.scroll_end(y - y0 + 30)
end

------------------------------------------------------------------ company: funding
local function funding()
	local st = sim.state()
	local co = st.co
	local y0 = ui.scroll_begin("funding", 0, 250, 720, 910)
	local y = y0
	-- 0.6.0: the owner's desk once the company is worth something, or anything late-game is going on
	if (co.valuation or 0) >= 10000 or co.listed or co.ipo or #(co.offers or {}) > 0 or LT.ceo_of() or #LT.list() > 1 or co.war or co.sale then
		y = app.owner_panel(y)
	end
	ui.card(24, y, 672, 160)
	local yy = y + 16
	yy = app.kv("Next round", D.ROUNDS[F.next_round()], yy, C.gold)
	local t = F.traction()
	yy = app.kv("How it looks to investors", t >= 1.2 and "Hot" or t >= 0.8 and "Fundable" or t >= 0.5 and "Promising" or "Too early", yy, t >= 0.8 and C.good or C.warn)
	yy = app.kv("Funding climate", E.describe(st.econ).vc, yy)
	y = y + 176
	-- live processes
	if co.raises and #co.raises > 0 then
		y = app.section("In progress", y)
		for _, f in ipairs(co.raises) do
			local inv = st.investors[f.inv]
			if f.stage == 4 and f.ts then
				ui.card(24, y, 672, 250, C.card3)
				ui.text(inv.name, 48, y + 16, 620, { font = FT.bold, shadow = false, fit = true })
				ui.text("Term sheet: " .. U.money(f.ts.amount) .. " at " .. U.money(f.ts.pre) .. " pre-money", 48, y + 56, 620, { font = FT.small, color = C.gold, shadow = false, fit = true })
				local post = f.ts.pre + f.ts.amount
				ui.text("They'd own " .. U.pct(f.ts.amount / post, 1) .. "; you'd go from " .. U.pct(co.founder_pct, 1) .. " to " .. U.pct(co.founder_pct * f.ts.pre / post, 1) .. ".", 48, y + 92, 620, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
				if f.signed then
					ui.text("Signed. Closes at the end of the quarter.", 48, y + 140, 620, { font = FT.small, color = C.good, shadow = false })
				else
					ui.button("Accept", 48, y + 140, 190, 70, function() local r = F.answer(f, "accept"); app.save(); app.msg(r, "good") end, { style = "good" })
					ui.button("Counter +15%", 254, y + 140, 210, 70, function() local r = F.answer(f, "counter"); app.save(); app.msg(r) end, { style = "secondary", font = FT.small, enabled = not f.countered })
					ui.button("Decline", 480, y + 140, 190, 70, function() local r = F.answer(f, "decline"); app.save(); app.msg(r) end, { style = "danger" })
				end
				y = y + 266
			else
				ui.card(24, y, 672, 100)
				ui.text(inv.name, 48, y + 14, 420, { font = FT.bold, shadow = false, fit = true })
				ui.text(F.STAGES[f.stage] .. " · " .. math.floor(f.prog) .. " pts", 48, y + 54, 420, { font = FT.tiny, color = C.dim, shadow = false })
				ui.bar(470, y + 34, 200, 30, f.heat, 100, C.warn, "heat")
				y = y + 112
			end
		end
	end
	-- a secondary: sell a slice of your stake to the latest investor
	if (co.round or 0) >= 2 and co.last_post and not co.secondary_done and co.founder_pct > 0.15 then
		local slice = co.founder_pct * 0.05
		local val = co.last_post * slice * 0.9
		ui.button("Sell 5% of your stake (~" .. U.money(val * 0.8) .. " after tax)", 24, y, 672, 66, function()
			app.popup({ title = "Secondary sale", text = "Investors buy " .. U.pct(slice, 1) .. " of the company from you at a 10% discount to the last round. You get " .. U.money(val * 0.8) .. " after tax. Once per round.", buttons = {
				{ "Sell", function()
					co.founder_pct = co.founder_pct - slice
					co.cap[1].pct = co.founder_pct
					co.cap[#co.cap].pct = co.cap[#co.cap].pct + slice
					st.player.savings = st.player.savings + val * 0.8
					co.secondary_done = true
					app.save()
				end, style = "gold" }, { "Keep it all" } } })
		end, { style = "gold", font = FT.small })
		y = y + 82
	end
	-- cap table
	y = app.section("Who owns " .. co.name, y)
	ui.card(24, y, 672, 40 + #co.cap * 40)
	yy = y + 16
	for _, h in ipairs(co.cap) do yy = app.kv(h.name .. (h.round and (" (" .. h.round .. ")") or ""), U.pct(h.pct, 1), yy) end
	y = y + 56 + #co.cap * 40
	-- investors you know
	y = app.section("Investors you know", y)
	local any = false
	for _, c in ipairs(st.contacts) do
		if c.kind == "investor" then
			any = true
			local inv = st.investors[c.inv]
			local fits = F.fits(inv)
			ui.card(24, y, 672, 90)
			ui.text(inv.name, 48, y + 12, 440, { font = FT.bold, shadow = false, fit = true })
			ui.text(c.name .. " · " .. D.ROUNDS[inv.stage[1]] .. " to " .. D.ROUNDS[inv.stage[2]] .. (fits and "" or " · not your stage"), 48, y + 50, 600, { font = FT.tiny, color = fits and C.dim or C.faint, shadow = false, fit = true })
			ui.text("rel " .. math.floor(c.rel), 500, y + 14, 170, { font = FT.num, align = "right", shadow = false })
			y = y + 100
		end
	end
	if not any then ui.text("Meet investors at the Convention Centre and the Golf Club. Pitch them from the Office, over dinner or on the course.", 32, y, 656, { font = FT.small, color = C.dim, shadow = false }); y = y + 80 end
	ui.scroll_end(y - y0 + 30)
end

------------------------------------------------------------------ the tab
app.screens.work = function(args)
	local st = sim.state()
	ui.background()
	app.header()
	if st.phase == "job" then
		career()
	elseif sim.founder() then
		local segs = { { "overview", "Overview" }, { "pipeline", "Pipeline" }, { "team", "Team" }, { "product", "Offer" }, { "money", "Money" }, { "funding", "Funds" } }
		app.segments(segs, tab, 168, function(t) tab = t; app.refresh() end)
		if tab == "overview" then overview() elseif tab == "pipeline" then pipeline() elseif tab == "team" then team()
		elseif tab == "product" then products() elseif tab == "money" then money() else funding() end
	else
		local y0 = ui.scroll_begin("between", 0, 170, 720, 990)
		local y = y0 + 20
		ui.text(st.exits and #st.exits > 0 and "Between companies" or "Between jobs", 32, y, 656, { font = FT.head, shadow = false })
		ui.text("Savings " .. U.money(st.player.savings) .. " · net worth " .. U.money(sim.net_worth()) .. ".", 32, y + 60, 656, { font = FT.body, color = C.dim, shadow = false, fit = true })
		y = y + 120
		y = app.between_panel(y)
		local ok, why = LT.can_found_another()
		ui.button("Start another company", 60, y + 10, 600, 84, function() app.go("found") end, { style = "gold", enabled = ok and st.player.savings >= 3 })
		if not ok then ui.text(why, 60, y + 104, 600, { font = FT.tiny, color = C.dim, shadow = false }) end
		y = y + 150
		ui.button("Go back to " .. D.FIRM, 60, y, 600, 84, function() sim.rejoin(); app.save(); app.go("work") end, { style = "secondary", enabled = not (st.handover and st.q < st.handover.until_q) })
		ui.scroll_end(y + 100 - y0)
	end
	app.tabbar("work")
	app.show_toasts()
end
