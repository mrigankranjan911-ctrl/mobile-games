-- The city: the map of places (a 3x4 grid until the painted map arrives), actions, hiring,
-- negotiation and the quarter's end.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local A = require("game.actions")
local B = require("game.biz")
local F = require("game.fund")
local W = require("game.world")
local D = require("game.data")
local U = require("game.util")
local IND = require("game.industry")
local R = require("game.romance")
local L = require("game.life")
local C, FT = ui.COL, ui.FONT

local M = {}

------------------------------------------------------------------ hiring
local function hire_list(cands, role, show)
	local st = sim.state()
	local E = require("game.econ")
	-- engineers: filter the slate by practice (0.5.5)
	local specs, seen = {}, {}
	for _, c in ipairs(cands) do if c.spec and not seen[c.spec] then seen[c.spec] = true; table.insert(specs, c.spec) end end
	if show and not seen[show] then show = nil end
	local list = {}
	local full = #st.co.staff + 2 > B.seats()
	for i, c in ipairs(cands) do
		if not show or c.spec == show then
			local sub = c.exec and (D.trait(c.trait).name .. " · talent " .. c.talent .. " · " .. U.money(c.salary) .. "/yr · " .. D.trait(c.trait).text)
				or ((c.spec and (E.cat(c.spec).name .. " · ") or "") .. D.LEVEL_NAME[c.level] .. " " .. IND.role_name(c.role) .. " · talent " .. c.talent .. " · " .. U.money(c.salary) .. "/yr")
			table.insert(list, { label = c.name, who = c.name, pt = c.pt, sub = sub,
				enabled = not full,
				fn = function()
					B.hire(c)
					if c.exec then require("game.cxo").hired(c); cands = {} end
					table.remove(cands, i)
					app.save()
					ui.sfx("good")
					sim.toast(c.name .. " joins as " .. IND.role_name(c.role) .. ".", "good")
					if #cands > 0 then hire_list(cands, role, show) end
				end })
		end
	end
	local buttons = {}
	if #specs > 1 then
		local idx = 0
		for k, sp in ipairs(specs) do if sp == show then idx = k end end
		local nxt = specs[idx + 1]
		table.insert(buttons, { "Showing: " .. (show and E.cat(show).name or "every practice") .. " · tap to change", function() hire_list(cands, role, nxt) end, style = "secondary" })
	end
	table.insert(buttons, { "Done" })
	app.popup({ title = D.ROLES[role].exec and D.ROLES[role].name or ("Candidates: " .. IND.role_plural(role)), text = D.ROLES[role].exec and (D.EXEC_JOB[role] .. "\nPick one; the other two go back to the search firm.") or full and "Your office is full. Move to a bigger one from the Company tab first." or
		("Payroll now " .. U.money(B.payroll_year()) .. " a year. Cash " .. U.money(st.co.cash) .. "."), list = list, buttons = buttons })
end
M.hire_list = hire_list

------------------------------------------------------------------ the shop
local function shop(kind)
	local st = sim.state()
	if not kind then
		local list = {}
		local kinds = { "home", "car", "watch", "art", "design", "collect", "style", "jet" }
		for _, k in ipairs(kinds) do table.insert(list, { label = D.KIND_NAME[k], portrait = false, sub = "Browse", fn = function() shop(k) end }) end
		app.popup({ title = "The Luxury Mile", text = "Savings " .. U.money(st.player.savings) .. ". Glamour " .. math.floor(L.glamour()) .. ".", list = list, buttons = { { "Done" } } })
		return
	end
	local list = {}
	for _, it in ipairs(D.ITEMS) do
		if it.kind == kind then
			local own = L.owned(it.id) and it.kind ~= "style"
			local sub = U.money(it.price) .. " · glamour +" .. it.glam .. (it.comfort > 0 and (" · comfort +" .. it.comfort) or "") .. (it.upkeep > 0 and (" · upkeep " .. U.money(it.upkeep) .. "/qtr") or "") .. (it.looks and (" · looks +" .. it.looks) or "")
			table.insert(list, { label = it.name .. (own and "  (owned)" or ""), sub = sub, portrait = false, enabled = not own and st.player.savings >= it.price,
				fn = function()
					local ok, msg2 = L.buy(it.id)
					app.save()
					if ok then ui.sfx("cash"); sim.toast(msg2, "good") end
					shop(kind)
				end })
		end
	end
	app.popup({ title = D.KIND_NAME[kind], text = "Savings " .. U.money(st.player.savings) .. ".", list = list, buttons = { { "Back", function() shop() end }, { "Done" } } })
end
M.shop = shop

------------------------------------------------------------------ meeting someone
local function spark_popup(w)
	local p = R.persona(w)
	local intro = w.rom.via == "approach" and (w.name .. " is famous: " .. D.TIERS[4]:lower() .. ". She came over to introduce herself.\n\n") or ""
	app.popup({ title = w.name .. ", " .. w.age, portrait = w.pt, name = w.name, mood = "love",
		text = intro .. (w.student and "An MBA student. " or "") .. p.name .. ". " .. (w.bio or p.text) .. "\n\n" .. R.chance_line(w) .. ".",
		buttons = { { "Get her number", function() sim.toast(w.name .. " is in your phone (Life tab).", "love") end, style = "primary" },
			{ "Not now", function() w.rom = { aff = 0, status = "unmet" } end } } })
end
M.spark_popup = spark_popup

------------------------------------------------------------------ running an action
local function result(r, a)
	if r.night then app.night_flow(r.night) return end
	if r.hire then hire_list(r.hire, r.role) return end
	if r.shop then app.save(); shop() return end
	app.save()
	if r.spark then
		if r.text and a.id ~= "chat_up" then app.popup({ title = a.label, text = r.text, mood = r.mood, buttons = { { "OK" } } }) end
		spark_popup(r.spark)
		return
	end
	if r.negotiate then
		app.popup({ title = "Ready to close", text = r.text, mood = "good", buttons = {
			{ "Negotiate now", function() app.go("negotiate", { deal = r.negotiate.id, back = "city" }) end }, { "Later" } } })
		return
	end
	-- after a good date, the evening can carry on (a night costs no time slot)
	local w = r.woman
	if a.date and w and R.night_ready(w) then
		app.popup({ title = a.label, text = r.text .. "\n\nShe doesn't want the evening to end.", mood = r.mood, portrait = w.pt, name = w.name, buttons = {
			{ "Spend the night", function() app.night_flow(w) end }, { "Call it a night", nil, style = "secondary" } } })
		return
	end
	app.popup({ title = a.label, text = r.text, mood = r.mood, portrait = r.woman and r.woman.pt, name = r.woman and r.woman.name, buttons = { { "OK" } } })
end

-- the roundtable guest list (0.5.3): pick up to 15 from your clients, prospects and SI partners
local guests = {}
app.screens.roundtable = function()
	local st = sim.state()
	local a = A.get("roundtable")
	ui.background()
	ui.text("Your roundtable", 32, 36, 520, { font = FT.title, shadow = false })
	ui.button("Back", 560, 40, 130, 60, function() guests = {}; app.go("city") end, { style = "secondary", font = FT.small })
	local people = {}
	for _, c in ipairs(st.contacts) do
		if c.kind == "client" or c.kind == "partner" then table.insert(people, c) end
	end
	-- the people with the most riding on them first: open deal value, then relationship
	local open = {}
	if st.co then for _, d in ipairs(st.co.deals) do open[d.client] = (open[d.client] or 0) + d.tcv end end
	table.sort(people, function(x, y)
		local vx, vy = open[x.company] or (x.si and 1 or 0), open[y.company] or (y.si and 1 or 0)
		if vx ~= vy then return vx > vy end
		return x.rel > y.rel
	end)
	local n = 0
	for _ in pairs(guests) do n = n + 1 end
	ui.text(n .. " of 15 invited · cost " .. U.money(a.cost and a.cost() or 0) .. " · tap to invite", 32, 108, 656, { font = FT.small, color = C.dim, shadow = false })
	local y0 = ui.scroll_begin("rt", 0, 150, 720, 930)
	local y = y0
	for _, c in ipairs(people) do
		local on = guests[c.id]
		local where = c.si and (require("game.partners").get(c.si) or {}).name or (W.client(c.company) or {}).name or ""
		local deal = open[c.company] and (" · open deals " .. U.money(open[c.company])) or ""
		ui.button("", 24, y, 672, 92, function()
			if on then guests[c.id] = nil elseif n < 15 then guests[c.id] = true end
			app.refresh()
		end, { style = on and "gold" or "card", tint = (not on) and C.card or nil })
		ui.portrait(c.pt, 40, y + 12, 68, { name = c.name })
		ui.text(c.name .. (on and "  · invited" or ""), 124, y + 14, 520, { font = FT.bold, shadow = false, fit = true, color = on and ui.COL.bg or C.text })
		ui.text(c.title .. ", " .. where .. " · relationship " .. math.floor(c.rel) .. deal, 124, y + 52, 556, { font = FT.tiny, shadow = false, fit = true, color = on and ui.COL.bg or C.dim })
		y = y + 102
	end
	ui.scroll_end(y - y0 + 10)
	ui.button(n == 0 and "Pick your guests" or ("Host the roundtable for " .. n), 60, 1160, 600, 84, function()
		if n == 0 then return end
		local list = {}
		for _, c in ipairs(people) do if guests[c.id] then table.insert(list, c) end end
		guests = {}
		app.go("city")
		local r = A.run(a, list)
		result(r, a)
	end, { style = "gold", font = FT.head, enabled = n > 0 and A.available(a) })
end

local function do_action(a)
	if a.id == "roundtable" then app.go("roundtable") return end
	if a.target then
		local ts = A.targets(a)
		if #ts == 0 then app.msg("Nothing to choose from right now.", "bad") return end
		local list = {}
		for _, t in ipairs(ts) do
			table.insert(list, { label = t.label, sub = t.sub, who = t.contact and t.contact.name, pt = t.contact and t.contact.pt, enabled = t.enabled ~= false, fn = function()
				local r = A.run(a, t.value)
				result(r, a)
			end })
		end
		app.popup({ title = a.label, list = list, buttons = { { "Cancel" } } })
	else
		local r = A.run(a)
		result(r, a)
	end
end

local function open_place(pl)
	local st = sim.state()
	if pl.soon then app.msg(pl.soon, nil, pl.name) return end
	local list = {}
	for _, a in ipairs(A.at(pl.id)) do
		local ok, why = A.available(a)
		local vis = true
		if a.when then local w, wr = a.when(); if not w and not wr then vis = false end end
		if vis then
			local cost = a.cost and a.cost() or 0
			local sub = ok and a.desc() or why
			if ok and cost > 0 then sub = U.money(cost) .. " · " .. sub end
			table.insert(list, { label = a.label, sub = sub, enabled = ok, portrait = false, fn = function() do_action(a) end })
		end
	end
	if #list == 0 then app.msg("Nothing to do here right now.", nil, pl.name) return end
	app.popup({ title = pl.name, text = sim.slots_left() > 0 and ("It's " .. sim.slot_name() .. ". Each action uses one slot.") or "The quarter is over. End it to carry on.",
		list = list, buttons = { { "Back" } } })
end
M.open_place = open_place

------------------------------------------------------------------ the city screen
local function press_call()
	local st = sim.state()
	st.press_call = nil
	local list = {}
	for _, c in ipairs(st.contacts) do if c.kind == "press" then table.insert(list, c) end end
	local c = #list > 0 and list[math.random(#list)] or W.meet_random({ { "press", 1 } }, 30)
	if not c then return end
	app.popup({ title = "The press is calling", portrait = c.pt, name = c.name, text = c.name .. " (" .. c.title .. ") wants an interview about you" .. (sim.founder() and (" and " .. st.co.name) or "") .. ".",
		buttons = { { "Give the interview (one slot)", function()
			if sim.slots_left() <= 0 then app.msg("No time left this quarter.") return end
			sim.use_slot()
			W.touch(c, 10)
			local d = 3 + st.player.reputation / 15 + st.player.charisma / 25
			st.player.reputation = st.player.reputation + d
			if sim.founder() then st.co.brand = math.min(100, st.co.brand + d) end
			sim.milestone("press")
			app.save()
			app.msg("The piece runs. Reputation +" .. U.round(d, 1) .. ".", "good")
		end }, { "Not now" } } })
end

app.screens.city = function()
	local st = sim.state()
	ui.background()
	-- the painted city: a 3x4 layout, every place in the same spot in every city
	local mt = ui.texture("map_" .. (st.city or "delhi"), "/assets/maps/" .. (st.city or "delhi") .. ".jpg")
	local my = 150
	if mt then ui.img(mt, 0, my, 720, 1080) end
	local cw, ch = 240, 255
	for _, pl in ipairs(D.PLACES) do
		local x = (pl.col - 1) * cw
		local y = my + 8 + (pl.row - 1) * ch
		local n = 0
		for _, a in ipairs(A.at(pl.id)) do if A.available(a) then n = n + 1 end end
		local cityd = D.city(st.city or "delhi")
		local name = pl.id == "landmark" and cityd.landmark or pl.id == "district" and cityd.district or pl.name
		if pl.id == "office" and sim.founder() then name = st.co.branches[st.city] and st.co.name or "Office space" end
		ui.hit(x, y, cw, ch, function() open_place(pl) end, name)
		-- label
		local lw = math.min(cw - 16, ui.str_w(FT.small, name) + 70)
		local lx = x + (cw - lw) / 2
		local ly = y + 6
		ui.panel("card", lx, ly, lw, 50, n > 0 and vmath.vector4(0.06, 0.1, 0.18, 0.88) or vmath.vector4(0.06, 0.08, 0.12, 0.7))
		ui.icon(pl.icon, lx + 24, ly + 25, 26, n > 0 and C.gold or C.faint)
		ui.text(name, lx + 42, ly + 12, lw - 50, { font = FT.small, fit = true, shadow = false, color = n > 0 and C.text or C.dim })
		if n > 0 then
			ui.img(ui.ui_tex("circle"), lx + lw - 16, ly - 6, 22, 22, C.gold)
			ui.text(tostring(n), lx + lw - 16, ly - 6, 22, { font = FT.tiny, align = "center", color = C.bg, shadow = false, fit = true })
		end
	end
	if not mt then ui.text("(map missing)", 0, 600, 720, { align = "center" }) end
	app.header()
	-- end of quarter
	local left = sim.slots_left()
	ui.button(left > 0 and ("End quarter (" .. left .. " left)") or "End the quarter", 200, 1100, 320, 62, function()
		if left > 0 then
			app.popup({ title = "End the quarter?", text = "You still have " .. left .. " slot" .. (left > 1 and "s" or "") .. " this quarter.", buttons = {
				{ "End it", function() M.end_quarter() end }, { "Keep going" } } })
		else M.end_quarter() end
	end, { style = left > 0 and "secondary" or "gold", font = FT.small })
	app.tabbar("city")
	app.show_toasts()
	if st.levelled then
		local lv = st.levelled
		st.levelled = nil
		app.popup({ title = "Level " .. lv .. "!", mood = "level", text = "You have " .. st.player.points .. " points to spend on your skills.", buttons = {
			{ "Spend them", function() app.go("life") end }, { "Later" } } })
	elseif not app.has_popup() and R.pending_news() then
		app.preg_popup(R.pending_news())
	elseif st.press_call and sim.slots_left() > 0 then
		press_call()
	elseif st.kid_prompt and not app.has_popup() then
		st.kid_prompt = nil
		app.kid_decision()
	end
end

function M.end_quarter()
	local st = sim.state()
	local rep = sim.end_quarter()
	app.save()
	app.go("report")
end

------------------------------------------------------------------ the quarter report
app.screens.report = function()
	local st = sim.state()
	local rep = st.report
	ui.background()
	ui.text(rep.name .. " in review", 32, 36, 656, { font = FT.title, shadow = false, fit = true })
	local y0 = ui.scroll_begin("report", 0, 110, 720, 1030)
	local y = y0 + 6
	local function card(title, lines, col)
		local h = 70
		for _, l in ipairs(lines) do h = h + ui.text_height(l[1], 610, FT.small) + 8 end
		ui.card(24, y, 672, h)
		ui.text(title, 50, y + 18, 620, { font = FT.bold, color = col or C.gold, shadow = false })
		local ly = y + 60
		for _, l in ipairs(lines) do
			ui.text(l[1], 50, ly, 610, { font = FT.small, color = l[2] or C.text, shadow = false })
			ly = ly + ui.text_height(l[1], 610, FT.small) + 8
		end
		y = y + h + 16
	end
	-- the job
	if rep.corp then
		local pc = rep.corp
		local T = D.PERF_TARGET
		local word = pc.perf >= T * 1.35 and "Excellent" or pc.perf >= T and "Solid" or pc.perf >= T * 0.65 and "Patchy" or "Poor"
		local lines = { { "Performance this quarter: " .. word .. " (" .. U.round(pc.perf, 1) .. " points; " .. T .. " meets expectations)." },
			{ "Take-home pay " .. U.money(rep.pay.gross - rep.pay.tax) .. ", living costs " .. U.money(rep.pay.living) .. ". Savings now " .. U.money(st.player.savings) .. "." } }
		card("At " .. D.FIRM, lines)
		if rep.appraisal then
			local a = rep.appraisal
			local l = { { "Rating: " .. a.text .. " (" .. a.rating .. "/5).", a.rating >= 4 and C.good or a.rating <= 2 and C.bad or C.text },
				{ "Bonus " .. U.money(a.bonus) .. ", raise " .. U.pct(a.raise) .. "." } }
			if a.promo then table.insert(l, { "Promoted to " .. a.promo .. "!", C.good })
			elseif a.needs and a.needs.eligible then
				table.insert(l, { "No promotion. Next time you need a rating of 4+, your boss at " .. a.needs.boss .. "+" ..
					(a.needs.vis > 0 and (", visibility " .. a.needs.vis .. "+") or "") .. (a.needs.deals > 0 and (", " .. U.money(a.needs.deals) .. " of deals") or "") .. ".", C.dim })
			else table.insert(l, { "Too soon in the role for a promotion.", C.dim }) end
			if a.rival then table.insert(l, { a.rival, C.bad }) end
			card("Annual appraisal", l, a.promo and C.good or C.gold)
		end
	end
	-- the company
	if rep.mis and st.co and not rep.main_folded then
		local m = rep.mis
		local lines = {
			{ "Revenue " .. U.money(m.rev) .. " · EBITDA " .. U.money(m.ebitda), m.ebitda >= 0 and C.good or C.bad },
			{ "Collected " .. U.money(m.collect) .. " · Spent " .. U.money(m.paid_out) },
			{ "Cash now " .. U.money(st.co.cash) .. (st.co.loan > 0 and (" (credit line " .. U.money(st.co.loan) .. ")") or ""), st.co.cash < 0 and C.bad or C.text },
		}
		local _, od = B.receivables()
		if od > 0 then table.insert(lines, { U.money(od) .. " is overdue from clients.", C.warn }) end
		if rep.raised then table.insert(lines, { "Raised " .. U.money(rep.raised.amount) .. " (" .. rep.raised.round .. ") from " .. rep.raised.inv .. ".", C.good }) end
		if rep.diligence then table.insert(lines, { rep.diligence, C.warn }) end
		card(st.co.name, lines)
		local s = {}
		if rep.closed then for _, c in ipairs(rep.closed) do table.insert(s, { (c.ok and "Won " or "Lost ") .. c.name .. " (" .. U.money(c.tcv) .. ")" .. (c.by and (" by " .. c.by) or ""), c.ok and C.good or C.bad }) end end
		if rep.inbound then table.insert(s, { rep.inbound .. " inbound lead" .. (rep.inbound > 1 and "s" or "") .. " came in." }) end
		if rep.referrals then table.insert(s, { rep.referrals .. " referral" .. (rep.referrals > 1 and "s" or "") .. " from happy clients.", C.good }) end
		if rep.upsell then table.insert(s, { rep.upsell .. " client" .. (rep.upsell > 1 and "s want" or " wants") .. " to buy more.", C.good }) end
		if rep.renewals then table.insert(s, { rep.renewals .. " contract" .. (rep.renewals > 1 and "s are" or " is") .. " up for renewal.", C.text }) end
		if rep.renewed then table.insert(s, { rep.renewed .. " contract" .. (rep.renewed > 1 and "s" or "") .. " renewed.", C.good }) end
		if rep.ended then table.insert(s, { rep.ended .. " client" .. (rep.ended > 1 and "s" or "") .. " walked away at renewal." .. (#B.staff_of("csm") == 0 and " A Customer Success Manager would keep most of them." or ""), C.warn }) end
		if rep.resigned then table.insert(s, { "Resigned, serving a quarter's notice: " .. table.concat(rep.resigned, ", ") .. ". Talk to them on the Team tab.", C.warn }) end
		if rep.churned then table.insert(s, { rep.churned .. " customer" .. (rep.churned > 1 and "s" or "") .. " cancelled.", C.bad }) end
		if rep.cold then table.insert(s, { rep.cold .. " deal" .. (rep.cold > 1 and "s" or "") .. " went cold.", C.warn }) end
		if rep.quit then table.insert(s, { "Left today: " .. table.concat(rep.quit, ", ") .. ".", C.bad }) end
		if rep.leaders_did then for _, l in ipairs(rep.leaders_did) do table.insert(s, { l, C.info }) end end
		if rep.cto_did then table.insert(s, { rep.cto_did, C.info }) end
		if rep.cro_moved then table.insert(s, { "Your CRO moved " .. rep.cro_moved .. " deal" .. (rep.cro_moved > 1 and "s" or "") .. " off overloaded salespeople.", C.info }) end
		if rep.chro_saved then table.insert(s, { "Your CHRO talked " .. table.concat(rep.chro_saved, ", ") .. " out of resigning.", C.good }) end
		if rep.cro_deals then table.insert(s, { "Your CRO opened " .. rep.cro_deals .. " big account" .. (rep.cro_deals > 1 and "s" or "") .. " through his network.", C.good }) end
		if rep.si_deals then table.insert(s, { "Partners brought " .. rep.si_deals .. " deal" .. (rep.si_deals > 1 and "s" or "") .. ".", C.good }) end
		if rep.si_lapsed then table.insert(s, { rep.si_lapsed .. " let the partnership lapse. Meet them more often.", C.bad }) end
		if rep.gossip_hint then table.insert(s, { "Gossip about you is at " .. rep.gossip_hint .. " of 100. Hire a PR firm on Life > Me to kill stories before they run.", C.warn }) end
		if rep.fav_back then table.insert(s, { "Back on the app: " .. table.concat(rep.fav_back, ", ") .. ".", C.love or C.good }) end
		if rep.si_warn then table.insert(s, { rep.si_warn .. " is cooling on you. Meet them this quarter (Business district) or they walk.", C.bad }) end
		local nrec = #require("game.cxo").recs()
		if nrec > 0 then table.insert(s, { nrec .. " decision" .. (nrec > 1 and "s" or "") .. " from your leaders wait for you (Team tab).", C.info }) end
		for _, a in ipairs(rep.alerts or {}) do table.insert(s, { a, C.bad }) end
		if #s > 0 then card("Sales and people", s) end
		-- 0.7.0: plants, approvals, trials, finished projects and the sector's news
		local px = {}
		for _, n in ipairs(rep.built or {}) do table.insert(px, { "Your " .. n:lower() .. " is up and running.", C.good }) end
		for _, n in ipairs(rep.approvals or {}) do table.insert(px, { "Approved to sell " .. n .. ".", C.good }) end
		for _, t in ipairs(rep.trials or {}) do
			table.insert(px, { (t.ok and "Passed" or "Failed") .. " field trials for " .. t.name .. " (" .. t.what .. ")" .. (t.ok and ": ready to close." or ". A stronger team improves the odds next time."), t.ok and C.good or C.bad })
		end
		if rep.completed then table.insert(px, { rep.completed .. " project" .. (rep.completed > 1 and "s" or "") .. " delivered.", C.good }) end
		for _, e in ipairs(rep.sx_events or {}) do table.insert(px, { e.t, e.k == "bad" and C.bad or e.k == "good" and C.good or C.info }) end
		if #px > 0 then card("Plants, projects and the market", px, C.info) end
		-- 0.8.0: films
		local fx = {}
		if rep.film_leads then table.insert(fx, { rep.film_leads .. " buyer" .. (rep.film_leads == 1 and "" or "s") .. " came asking about your films' rights.", C.info }) end
		for _, t in ipairs(rep.wrapped or {}) do table.insert(fx, { t .. " has finished shooting. Release it from Company, then Offer.", C.info }) end
		for _, c in ipairs(rep.credits or {}) do table.insert(fx, { "UK tax credit for " .. c.title .. ": " .. U.money(c.amount) .. ".", C.good }) end
		for _, r in ipairs(rep.releases or {}) do
			table.insert(fx, { r.title .. ": " .. r.verdict .. (r.sleeper and " (a sleeper hit)" or "") .. ". Box office " .. U.money(r.gross) .. ", your share " .. U.money(r.share) ..
				(r.pa and r.pa > 0 and (", marketing " .. U.money(r.pa)) or "") ..
				(r.festival and "; the festival weekend helped" or "") .. (r.leaked and "; the leak hurt" or "") .. ".", r.mood == "bad" and C.bad or C.good })
		end
		if #fx > 0 then card("Box office", fx, C.gold) end
	end
	-- 0.6.0: the owner's desk: your CEO, offers, the listing, the board, the handover, your other companies
	local LT = require("game.late")
	local o = {}
	if rep.ceo_did then table.insert(o, { "Your CEO took " .. (rep.ceo_did.yes + rep.ceo_did.no) .. " routine decision" .. (rep.ceo_did.yes + rep.ceo_did.no > 1 and "s" or "") .. " himself (" .. rep.ceo_did.yes .. " yes, " .. rep.ceo_did.no .. " no).", C.info }) end
	if rep.ceo_deals then table.insert(o, { "Your CEO opened " .. rep.ceo_deals .. " big account" .. (rep.ceo_deals > 1 and "s" or "") .. ".", C.good }) end
	if st.co and st.co.asks and #st.co.asks > 0 and LT.ceo_of() then
		local names = {}
		for _, id in ipairs(st.co.asks) do local d = U.find(st.co.deals, id); if d then table.insert(names, W.client(d.client).name .. " (" .. U.money(d.tcv) .. ")") end end
		if #names > 0 then table.insert(o, { "Your CEO asks you into " .. table.concat(names, " and ") .. ": your time on these counts half as much again this quarter.", C.gold }) end
	end
	if rep.offers then table.insert(o, { rep.offers .. " offer" .. (rep.offers > 1 and "s" or "") .. " to buy " .. (st.co and st.co.name or "your company") .. ". See Funds.", C.gold }) end
	if rep.war_raised then table.insert(o, { rep.war_raised .. " raised its bid in the bidding war.", C.good }) end
	if rep.war_walked then table.insert(o, { rep.war_walked .. " walked away from the bidding war.", C.bad }) end
	if rep.sale_bids then table.insert(o, { "Your bankers have bids in. See Funds.", C.gold }) end
	if rep.ipo then table.insert(o, { "Listed in " .. rep.ipo.ex .. ": raised " .. U.money(rep.ipo.raise) .. " at " .. U.money(rep.ipo.post) .. "; first day " .. (rep.ipo.pop >= 1 and "+" or "–") .. U.pct(math.abs(rep.ipo.pop - 1), 0) .. "." .. (rep.ipo.mine > 0 and (" You sold shares for " .. U.money(rep.ipo.mine) .. " after tax.") or ""), C.good }) end
	if rep.listed then
		local L = rep.listed
		table.insert(o, { (L.beat and "Beat" or "Missed") .. " guidance: grew " .. U.pct(L.g, 1) .. " against " .. U.pct(L.target, 0) .. " promised. Shares " .. (L.change >= 0 and "up " or "down ") .. U.pct(math.abs(L.change), 0) .. "; market value " .. U.money(L.mcap) .. ".", L.beat and C.good or C.bad })
	end
	if rep.board_warn then table.insert(o, { "The board of " .. rep.board_warn .. " is unhappy after two bad quarters. Another could bring a vote: host them, or deliver.", C.bad }) end
	if rep.board_fired_ceo then table.insert(o, { "The board fired your CEO, " .. rep.board_fired_ceo .. ".", C.bad }) end
	if rep.ousted_keep then table.insert(o, { "The board voted you out of " .. rep.ousted_keep .. ". You keep your shares (Funds), but not the company.", C.bad }) end
	if rep.handover then table.insert(o, { "Handover at " .. rep.handover.co .. ": " .. rep.handover.done .. " of " .. rep.handover.need .. " quarters done, " .. rep.handover.left .. " to go. One Handover meeting a quarter at the office.", C.info }) end
	if rep.earnout then table.insert(o, { "Earnout from " .. rep.earnout.co .. ": " .. U.money(rep.earnout.got) .. " of " .. U.money(rep.earnout.of) .. ".", rep.earnout.got >= rep.earnout.of * 0.99 and C.good or C.warn }) end
	for _, sb in ipairs(rep.subs or {}) do
		local m = sb.rep.mis or {}
		table.insert(o, { sb.name .. ": revenue " .. U.money(m.rev or 0) .. ", EBITDA " .. U.money(m.ebitda or 0) .. ", cash " .. U.money(sb.cash or 0) ..
			(sb.decisions > 0 and (" · " .. sb.decisions .. " decision" .. (sb.decisions > 1 and "s" or "")) or "") .. (sb.offers > 0 and " · offers waiting" or "") .. ".", (m.ebitda or 0) >= 0 and C.text or C.warn })
		for _, n in ipairs(sb.rep.built or {}) do table.insert(o, { sb.name .. ": the " .. n:lower() .. " is up and running.", C.good }) end
		for _, t in ipairs(sb.rep.trials or {}) do table.insert(o, { sb.name .. ": " .. (t.ok and "passed" or "failed") .. " field trials for " .. t.name .. ".", t.ok and C.good or C.bad }) end
		for _, e in ipairs(sb.rep.sx_events or {}) do table.insert(o, { sb.name .. ": " .. e.t, e.k == "bad" and C.bad or e.k == "good" and C.good or C.info }) end
		for _, a in ipairs(sb.rep.alerts or {}) do table.insert(o, { sb.name .. ": " .. a, C.bad }) end
	end
	if #o > 0 then card("Owner's desk", o, C.gold) end
	if rep.folded then card("The end of " .. rep.folded, { { "You couldn't make payroll. The company has folded. You can go back to a job, or save up and try again.", C.bad } }, C.bad) end
	-- life
	local lf = {}
	if rep.life and (rep.life.upkeep > 0 or rep.life.family > 0) then table.insert(lf, { "Upkeep " .. U.money(rep.life.upkeep) .. ", family " .. U.money(rep.life.family) .. "." }) end
	if rep.kid_fees then table.insert(lf, { "School and university fees " .. U.money(rep.kid_fees) .. "." }) end
	if rep.pr_fee then table.insert(lf, { "PR retainer " .. U.money(rep.pr_fee) .. "." }) end
	if rep.mistress_upkeep then table.insert(lf, { "Allowances, discreetly paid: " .. U.money(rep.mistress_upkeep) .. ".", C.dim }) end
	for _, e in ipairs(rep.love or {}) do table.insert(lf, { e, C.love }) end
	if rep.flew_home then table.insert(lf, { "You flew home from " .. rep.flew_home .. ".", C.dim }) end
	if rep.stayed then table.insert(lf, { "You start the quarter in " .. rep.stayed .. ", where you have an office.", C.dim }) end
	if #lf > 0 then card("Your life", lf, C.love) end
	-- milestones
	if rep.milestones and #rep.milestones > 0 then
		local l = {}
		for _, id in ipairs(rep.milestones) do table.insert(l, { D.MILESTONES[id][1] .. " (+" .. D.MILESTONES[id][2] .. " XP)", C.violet }) end
		card("Milestones", l, C.violet)
	end
	-- the world
	local h = {}
	for _, n in ipairs(rep.heads) do table.insert(h, { n.t, n.k == "bad" and C.bad or n.k == "good" and C.good or C.dim }) end
	if #h > 0 then card("Headlines", h, C.info) end
	card("You", { { "Net worth " .. U.money(rep.networth) .. " · Level " .. st.player.level .. " · Stress " .. math.floor(st.player.stress) } }, C.info)
	ui.scroll_end(y - y0 + 20)
	ui.button("Next quarter: " .. U.qname(st.q), 60, 1160, 600, 84, function()
		app.go("city")
		if st.co and not st.co.folded and st.co.brief then app.brief_popup() end
		if #require("game.family").pending() > 0 then st.kid_prompt = true end
		if st.phase == "between" then
			app.popup({ title = "What now?", text = "Your company is gone, but your experience isn't. " .. D.FIRM .. " will take you back.", buttons = {
				{ "Go back to a job", function() sim.rejoin(); app.save(); app.go("city") end }, { "Not yet" } } })
		end
	end, { style = "gold", font = FT.head })
	if rep.mis then ui.sfx(rep.mis.ebitda >= 0 and "good" or "notify") end
end

------------------------------------------------------------------ negotiation
local neg = {}
app.screens.negotiate = function(args)
	local st = sim.state()
	local d = U.find(st.co.deals, args.deal)
	if not d then app.go(args.back or "company") return end
	if neg.id ~= d.id then neg = { id = d.id, price = 0, terms = "theirs" } end
	local cl = W.client(d.client)
	local c = d.contact and W.contact(d.contact)
	local o = D.offering(d.oid)
	ui.background()
	ui.text("Close the deal", 32, 36, 656, { font = FT.title, shadow = false })
	ui.card(24, 120, 672, 220)
	ui.portrait(c and c.pt, 48, 144, 120, { name = c and c.name or cl.name })
	ui.text(cl.name, 190, 144, 480, { font = FT.head, shadow = false, fit = true })
	ui.text(D.size(cl.size).name .. " · " .. require("game.names").industry(cl.ind).name, 190, 190, 480, { font = FT.small, color = C.dim, shadow = false, fit = true })
	if c then ui.text(c.name .. ", " .. c.title .. " · relationship " .. math.floor(c.rel), 190, 226, 480, { font = FT.small, color = C.dim, shadow = false, fit = true }) end
	ui.text((d.parts and #d.parts > 1) and ("Platform: " .. #d.parts .. " parts, led by " .. o.name) or o.name, 190, 266, 480, { font = FT.small, color = C.gold, shadow = false, fit = true })
	local y = 370
	-- price
	y = app.section("Price", y)
	local mult = ({ [-1] = 0.9, [0] = 1, [1] = 1.1 })[neg.price] * (neg.terms == "advance" and 0.95 or 1)
	local opts = { { -1, "10% off" }, { 0, "List price" }, { 1, "10% premium" } }
	for i, e in ipairs(opts) do
		ui.button(e[2], 24 + (i - 1) * 226, y, 216, 70, function() neg.price = e[1]; app.refresh() end, { style = neg.price == e[1] and "gold" or "card", font = FT.small })
	end
	y = y + 90
	-- terms
	y = app.section("Payment terms", y)
	local net = B.default_net(cl)
	local topts = { { "theirs", "Their terms (Net " .. net * 30 .. ")" }, { "net30", "Push for Net 30" }, { "advance", "20% advance, 5% off" } }
	for i, e in ipairs(topts) do
		ui.button(e[2], 24 + (i - 1) * 226, y, 216, 70, function() neg.terms = e[1]; app.refresh() end, { style = neg.terms == e[1] and "gold" or "card", font = FT.tiny })
	end
	y = y + 96
	-- what it means
	local tcv = d.tcv * mult
	local fte, lic = 0, 0
	for _, pt in ipairs(d.parts or {}) do fte = fte + (pt.fte or 0); lic = lic + (pt.lic or 0) end
	local p = B.win_chance(d, neg.price, neg.terms)
	ui.card(24, y, 672, 300)
	local yy = y + 20
	yy = app.kv("Contract value", U.money(tcv) .. " over " .. (d.months >= 24 and (math.floor(d.months / 12 * 10 + 0.5) / 10 .. " years") or (d.months .. " months")), yy)
	yy = app.kv("A year", U.money(tcv * 12 / d.months) .. ((fte > 0 and (" · " .. fte .. " engineers") or "") .. (lic > 0 and (" · " .. lic .. " licences") or "")), yy)
	local paydays = neg.terms == "net30" and 30 or neg.terms == "advance" and (net * 30) or net * 30
	yy = app.kv("Paid", (neg.terms == "advance" and "20% at signing, then " or "") .. "~" .. paydays .. " days after each invoice", yy)
	yy = app.kv("Client's habits", ({ "Pays on time", "Usually a bit late", "Often late", "Notoriously slow" })[cl.pay + 1], yy, cl.pay >= 2 and C.warn or C.text)
	yy = yy + 10
	ui.text("Chance they sign", 48, yy, 300, { font = FT.bold, shadow = false })
	ui.text(math.floor(p * 100 + 0.5) .. "%", 400, yy - 8, 272, { font = FT.title, align = "right", color = p >= 0.6 and C.good or p >= 0.4 and C.gold or C.bad, shadow = false })
	y = y + 320
	if fte > 0 and B.delivery_need() + fte > B.delivery_capacity() + 0.5 then
		ui.text("You'll need more engineers on delivery to staff this.", 32, y, 656, { font = FT.small, color = C.warn, shadow = false })
	end
	ui.button("Send the proposal", 60, 1060, 600, 88, function()
		local ok, k = B.close(d, neg.price, neg.terms)
		neg = {}
		app.save()
		app.go(args.back or "company")
		if ok then
			app.popup({ title = "Signed!", mood = "deal", text = cl.name .. " signed for " .. U.money(k.deal_tcv or k.tcv) .. (fte > 0 and (". Make sure you have " .. fte .. " more engineers on delivery.") or "."), buttons = { { "Brilliant" } } })
		else
			app.popup({ title = "Lost", mood = "bad", text = k, buttons = { { "OK" } } })
		end
	end, { style = "gold", font = FT.head })
	ui.button("Not now", 60, 1166, 600, 70, function() app.go(args.back or "company") end, { style = "secondary" })
end

return M
