-- The life itself: home and throne, the land, the court, and you.
local ui = require("game.ui"); local app = require("game.app"); local sim = require("game.sim"); local D = require("game.data"); local W = require("game.women"); local K = require("game.matters")
local C, F = ui.COL, ui.FONT
local S = app.screens

local function end_season()
	local L = sim.end_season(); app.save(); ui.sfx("match")
	app.popup({ title = sim.date(), text = table.concat(L, "\n\n"), mood = "scene", buttons = { { "Go on", function() app.next() end } } })
end
local function end_button(y)
	local st = sim.state(); local left = st.moves > 0; local word = st.phase == 3 and "harvest" or "season"
	ui.button(left and "End the " .. word .. " early" or "End the " .. word, 24, y, 672, 84, function() if left then app.popup({ title = "Already?", text = "You've " .. st.moves .. (st.moves == 1 and " move" or " moves") .. " left.", buttons = { { "End it anyway", end_season }, { "Stay", nil } } }) else end_season() end end, { style = left and "secondary" or "primary" })
end
local function clip(s, w, n) local out, k = {}, 0; for l in (ui.wrap(s, w, F.tiny) .. "\n"):gmatch("(.-)\n") do k = k + 1; if k <= n then out[k] = l end end; if k <= n then return s end; return (table.concat(out, "\n"):gsub("[%s,%.;:]+%S*$", "")) .. "..." end
local function jobs(y, h)
	local st = sim.state()
	for i, id in ipairs(st.jobs) do
		local m = sim.job(id); ui.button("", 24, y, 672, h - 8, function() if st.phase ~= 3 and app.need_move() then return end; app.matter(m, function() app.next() end, nil, function(k) return sim.do_job(id, k) end) end, { style = "card", name = "job " .. i })
		if m.man then app.man(m.man, 32, y + 8, h - 40, h - 24) else ui.icon(st.phase == 3 and "people" or "home", 24 + h / 2 - 8, y + h / 2 - 4, 56, C.gold) end
		ui.text(m.t, h + 18, y + 12, 660 - h, { font = F.bold, fit = true }); local s = m.s; if ui.text_height(s, 660 - h, F.tiny) > (h - 60) then local n = math.floor((h - 60) / ui.line_h(F.tiny)); local _, k = 0, 0; local out = {}; for l in (ui.wrap(s, 660 - h, F.tiny) .. "\n"):gmatch("(.-)\n") do k = k + 1; if k <= n then out[k] = l end end; s = table.concat(out, "\n"):gsub("[%s,%.;:]+%S*$", "") .. "..." end
		ui.text(s, h + 18, y + 46, 662 - h, { font = F.tiny, color = C.dim }); y = y + h
	end
	if #st.jobs == 0 then ui.text("Nobody else is waiting.", 24, y + 10, 672, { font = F.small, color = C.faint }); y = y + 50 end
	return y
end
-- a skill's level, in words; the next one is never shown
function S._skill(t)
	local lv = sim.lvl(t.id); local TT = require("game.traits"); local L = {}; for i, n in ipairs(TT.LV[t.id]) do L[#L + 1] = (i == lv and "> " or "   ") .. n end
	app.popup({ title = t.name .. ": " .. sim.lvname(t.id), text = t.t .. "\n\n" .. table.concat(L, "\n") .. "\n\nNobody can tell you how near the next one is. Past the second, each comes harder.", buttons = { { "Go on" } } })
end
-- what they say about you: earned by doing, and lost the same way
function S._traits()
	local TT = require("game.traits"); local L = {}
	for _, k in ipairs(TT.ORDER) do local l = TT.LADDER[k]; local n = sim.tname(k); L[#L + 1] = l.n .. ": " .. (n ~= "" and n or "nothing yet") .. " (" .. l.e .. ")" end
	app.popup({ title = "What they say about you", small = true, text = table.concat(L, "\n") .. "\n\nEach fight, judgment, prayer or promise kept is a chance of a new name. Fail often enough and you'll lose it.", buttons = { { "Go on" } }, tall = true })
end
-- the five things to do with a move: each a short scene, and how you play it decides what you learn
function S._act(a)
	if app.need_move() then return end; local m = sim.act_scene(a.id); app.save(); ui.sfx("tap")
	m.place = a.place; app.matter(m, function() app.refresh() end)
end
local function train_row(y)
	local st = sim.state(); local w = 128
	for i, a in ipairs(sim.AC.LIST) do local x = 24 + (i - 1) * 136; ui.button("", x, y, w, 118, function() S._act(a) end, { style = "card", name = "act " .. a.id, enabled = st.moves > 0 })
		ui.icon(a.icon, x + w / 2, y + 36, 40, st.moves > 0 and C.gold or C.faint); ui.text(a.n, x + 4, y + 70, w - 8, { font = F.tiny, align = "center", fit = true }) end
	return y + 130
end
local function news(y, y2) local st = sim.state(); if not st.news[1] or y + 30 + ui.text_height(st.news[1].t, 660, F.tiny) > y2 then return end; y = app.section("What they're saying", y); for i = 1, 6 do local n = st.news[i]; if n then local th = ui.text_height(n.t, 660, F.tiny); if y + th > y2 then break end; ui.text(n.t, 30, y, 660, { font = F.tiny, color = n.turn >= st.turn - 1 and C.text or C.faint }); y = y + th + 6 end end end

S.home = function()
	local st = sim.state(); if st.phase == "war" then app.go(st.side and "war" or "side") return end
	ui.background(); local pic = st.phase == 1 and "village" or st.phase == 2 and "rajmahal" or "jharokha"; local H0 = app.HH
	ui.cover(ui.bg_tex(pic), 0, H0, 720, 230, nil, 1, 0.5, st.phase == 3 and 0.32 or 0.52); ui.img(ui.ui_tex("fade"), 0, H0 + 110, 720, 122); app.header(); app.help_button(640, H0 + 12)
	local y = H0 + 190
	if st.phase < 3 then
		y = app.section(st.phase == 1 and "The Babu wants somebody to see to this" or "On your desk", y); y = jobs(y, 156)
		y = app.section("Or work on yourself", y + 4); y = train_row(y); if y < 1030 then news(y, 1066) end
		if st.phase == 1 and st.fame >= 45 and st.flags.offered then ui.button("Take the revenue to Rajmahal", 24, 1076, 330, 84, function() app.popup({ title = "Leave Arrah?", text = "The boat's at the ghat. Your mother's packed enough for nine people.", buttons = { { "Go to Bengal", function() app.bengal(false) end }, { "Not yet", nil } } }) end, { font = F.small }); local l = st.moves > 0; ui.button(l and "End it early" or "End the season", 366, 1076, 330, 84, function() if l then app.popup({ title = "Already?", text = "You've moves left.", buttons = { { "End it anyway", end_season }, { "Stay", nil } } }) else end_season() end end, { style = l and "secondary" or "primary" }) else end_button(1076) end
	else
		sim.court_init(); local dg, _, dtrue = sim.seen_danger(); local f, sure = sim.forecast()
		ui.button("", 24, y - 10, 440, 92, function() local d, t, tru = sim.seen_danger(); local L = {}; table.sort(t, function(a, b) return a[2] > b[2] end); local k = sim.holder("khufia"); for _, v in ipairs(t) do if math.abs(v[2]) >= .5 then L[#L + 1] = tru and ((v[2] > 0 and "+" or "") .. math.floor(v[2] + .5) .. "  " .. v[1]) or ((v[2] < 0 and "Helps" or v[2] >= 10 and "A great deal" or v[2] >= 4 and "Some" or "A little") .. ": " .. v[1]) end end; app.popup({ title = (tru and "Danger " or "Danger about ") .. d .. " of 100", text = (tru and (st.truthpt == st.pt and "You've heard it in the bazaar yourself, so you know.\n\n" or "") or (k and k.name .. "'s newswriters report this. They may be wrong, or may want you to think so.\n\n" or "There's no spymaster, so this is a guess.\n\n")) .. table.concat(L, "\n") .. "\n\nThe chance that somebody moves against you this harvest: " .. (tru and "" or "about ") .. (st.pt < 2 and 0 or tru and sim.coup_chance() or sim.seen_coup()) .. "%.", mood = d >= 45 and "bad" or "scene", buttons = { { "I see" } } }) end, { style = "card", name = "danger" })
		ui.icon("warning", 60, y + 36, 40, dg >= 45 and C.bad or dg >= 28 and C.warn or C.good); ui.text((dtrue and "Danger " or "Danger ~") .. dg, 92, y + 4, 240, { font = F.bold }); ui.bar(92, y + 44, 270, 14, dg, 100, dg >= 45 and C.bad or dg >= 28 and C.warn or C.good); ui.text("Why?", 374, y + 24, 78, { font = F.small, color = C.gold, align = "center" })
		ui.card(474, y - 10, 222, 92); ui.icon("rain", 506, y + 36, 38, f == "failed" and C.bad or f == "thin" and C.warn or C.info); ui.text("Next rains", 534, y + 4, 156, { font = F.tiny, color = C.dim }); ui.text((sure and "" or "Likely ") .. sim.RAIN[f][1], 534, y + 34, 154, { font = F.small, fit = true }); y = y + 96
		if st.camp then y = S._camp_card(y) else ui.button("", 24, y, 672, 92, function() if app.need_move() then return end; sim.jharokha(); app.save(); ui.sfx("fanfare"); app.popup({ place = "jharokha", small = true, title = "The jharokha", text = "They've been there since before it was light. When you step out there's a sound like the sea drawing back. You aren't required to do anything. You're only required to be there.\n\nThe people +4, Danger -2.", mood = "good", buttons = { { "Go in" } } }) end, { style = "card", name = "jharokha", enabled = st.moves > 0 and st.jhd ~= st.pt }); ui.icon("eye", 66, y + 46, 46, C.gold); ui.text("Stand at the window", 106, y + 14, 570, { font = F.bold }); ui.text(st.jhd == st.pt and "They've seen you this harvest." or st.jhar >= 2 and "They haven't seen you for a year. They're starting to say that you're dead." or "Show yourself at dawn. Miss it for too long and they'll think the worst.", 106, y + 50, 576, { font = F.tiny, color = st.jhar >= 2 and C.warn or C.dim, fit = true }); y = y + 102
		end; y = S._outings(y)
		if st.camp then ui.text("The Diwans are heard in Agra while you're away.", 24, y + 6, 672, { font = F.small, color = C.faint }); y = y + 46 else
		y = app.section("Diwan-i Aam: the people", y); y = jobs(y, 104)
		y = app.section("Diwan-i Khas: the great", y); local km = sim.khas_m()
		if km then ui.button("", 24, y, 672, 96, function() app.matter(km, function() app.next() end, nil, function(k) return sim.do_khas(k) end) end, { style = "card", name = "khas" }); if km.man then app.man(km.man, 32, y + 8, 64, 80) else ui.icon("crown", 64, y + 48, 48, C.gold) end; ui.text(km.t, 112, y + 10, 568, { font = F.bold, fit = true }); ui.text(clip(km.s, 568, 2), 112, y + 44, 568, { font = F.tiny, color = C.dim }); y = y + 104
		else ui.text("Nobody's waiting in the Hall of Private Audience.", 24, y + 6, 672, { font = F.small, color = C.faint }); y = y + 46 end end
		if y < 1010 then news(y + 4, 1066) end; end_button(1076)
	end
	app.tabbar("home")
end

------------------------------------------------------------------ the land
local function confirm(t, text, yes, fn, place, mood) app.popup({ title = t, text = text, place = place, small = true, mood = mood or "scene", buttons = { { yes, fn }, { "No", nil } } }) end
local function rate_row(y, opts)
	local st = sim.state(); for i, r in ipairs(opts) do ui.button(r[2], 24 + (i - 1) * 228, y, 216, 62, function() st.rate = r[1]; app.save(); app.refresh() end, { style = "card", selected = st.rate == r[1], font = F.small }) end; return y + 72
end
S.realm = function(a)
	local st = sim.state(); ui.background(); app.header(); local y = app.HH + 12
	if st.phase == 2 then
		local i, c = sim.bengal_income(); ui.card(24, y, 672, 112); ui.text("Bengal, each season", 44, y + 12, 500, { font = F.bold }); ui.text(string.format("It pays in %.0f lakh. Your men cost %.0f. That leaves %.0f.", i, c, i - c), 44, y + 50, 630, { font = F.small, color = i >= c and C.good or C.bad, fit = true }); ui.text("Autumn 1657 is when it'll matter. An army costs money while it waits.", 44, y + 82, 630, { font = F.tiny, color = C.dim, fit = true }); y = y + 126
		y = app.section("What the farmers pay", y); y = rate_row(y, { { 25, "A quarter" }, { 33, "A third" }, { 50, "Half" } })
		y = app.section("Build", y + 4)
		for _, v in ipairs(sim.INV) do local l, cost = st.inv[v.id], sim.inv_cost(v.id); ui.card(24, y, 672, 104); ui.icon(v.icon, 70, y + 52, 54, C.gold); ui.text(v.name .. "  " .. l .. " of 3", 112, y + 10, 380, { font = F.bold, fit = true }); ui.text(v.t, 112, y + 44, 390, { font = F.tiny, color = C.dim, fit = true }); ui.text(v.fx, 112, y + 70, 390, { font = F.tiny, color = C.good, fit = true }); ui.button(l >= 3 and "Done" or cost .. " lakh", 516, y + 20, 164, 64, function() if app.need_move() then return end; sim.invest(v.id); app.save(); ui.sfx("cash"); app.refresh() end, { enabled = l < 3 and st.khaz >= cost, font = F.small, name = "inv " .. v.id, style = "secondary" }); y = y + 114 end
		y = app.section("The army", y + 4); ui.card(24, y, 672, 104); ui.icon("sword", 70, y + 52, 54, C.info); ui.text(string.format("%.1f thousand men", st.men), 112, y + 10, 390, { font = F.bold }); ui.text("Raise two thousand more. They cost half a lakh a season for every thousand.", 112, y + 44, 390, { font = F.tiny, color = C.dim }); ui.button("8 lakh", 516, y + 20, 164, 64, function() if app.need_move() then return end; local n = sim.recruit(); app.save(); ui.sfx("good"); app.msg(string.format("%.1f thousand more. Half of them are cousins.", n), "good", "The drum at the crossroads") end, { enabled = st.khaz >= 8, font = F.small, name = "recruit", style = "secondary" }); y = y + 114
		ui.text("The Prince's trust: " .. math.floor(st.p.shuja) .. (st.men > 9 and not st.fallen and ". A big army makes him nervous." or ""), 24, y + 8, 672, { font = F.small, color = app.mood(st.p.shuja) }); app.tabbar("realm") return
	end
	local tab = a.t or S.rt or "land"; S.rt = tab; y = app.subtabs({ { "land", "Land" }, { "works", "Great works" }, { "reform", "Reform" }, { "laws", "Laws" } }, tab, y, function(t) app.go("realm", { t = t }) end)
	if tab == "land" then
		local b = sim.budget(); ui.card(24, y, 672, 124); local function ln(x, l, v, c) ui.text(l, x, y + 10 + (c or 0) * 26, 200, { font = F.tiny, color = C.dim }); ui.text(app.num(v), x + 90, y + 10 + (c or 0) * 26, 100, { font = F.tiny, align = "right", color = v < 0 and C.bad or C.text }) end
		ui.hit(24, y, 672, 124, function() S._accounts() end, "accounts")
		ln(44, "Crown land", b.land, 0); ln(44, "Arrears in", b.arrin, 1); ln(44, "Trade", b.trade, 2); if b.jizya > 0 then ln(44, "Jizya", b.jizya, 3) end; ln(264, "Army", -b.army, 0); ln(264, "Court", -b.court, 1); ln(264, "Great work", -b.works, 2); ln(264, "Your salary", -b.salary, 3)
		ui.text((b.net >= 0 and "+" or "") .. app.num(b.net), 474, y + 14, 210, { font = F.title, align = "center", color = b.net >= 0 and C.good or C.bad, fit = true }); ui.text("lakh a harvest", 474, y + 72, 210, { font = F.tiny, color = C.dim, align = "center" }); ui.text("The accounts", 474, y + 94, 210, { font = F.tiny, color = C.gold, align = "center" }); y = y + 136
		local MH = 446; ui.clip_begin(0, y, 720, MH); ui.img(ui.bg_tex("empire"), 0, y, 720, MH); for _, p in ipairs(st.prov) do local n, d = sim.pname(p.id); local x, yy = (60 + 38 * d.x - 62.5) / 34 * 720, y + (37.5 - (38 - 32 * d.y)) / 24.5 * MH; local col = p.lost and C.faint or p.order < 35 and C.bad or p.order < 52 and C.warn or C.good; ui.img(ui.ui_tex("circle"), x - 17, yy - 17, 34, 34, vmath.vector4(.12, .06, .06, 1)); ui.img(ui.ui_tex("circle"), x - 12, yy - 12, 24, 24, col); local nm = n:match("^The (%S+)") or n:match("^(%S+)"); ui.panel("bar", x - 52, yy + 18, 104, 26, vmath.vector4(.1, .05, .06, .8)); ui.text(nm, x - 50, yy + 19, 100, { font = F.tiny, align = "center", fit = true }); ui.hit(x - 50, yy - 24, 100, 70, function() S._prov(p) end, "prov " .. p.id) end; ui.clip_end(); y = y + MH + 10
		y = app.section("What the farmers pay", y); y = rate_row(y, { { 25, "A quarter" }, { 33, "A third" }, { 45, "Nearly half" } })
		ui.text("Crown land " .. math.floor(st.crown) .. "%. It shrinks, as everybody's nephew needs some.", 24, y + 4, 440, { font = F.tiny, color = C.dim }); ui.button("Take some back", 476, y, 220, 56, function() if app.need_move() then return end; confirm("Take back " .. sim.RESUME .. "% of the land?", "The Khazana gets more. The Rajputs, Turanis, Iranis and Purabiyas lose some. All of them lose 6 goodwill.", "Take it back", function() sim.resume(); app.save(); app.refresh() end) end, { style = "secondary", font = F.tiny, enabled = st.resumed ~= st.pt })
		ui.button(string.format("Raise men  (30 lakh, about %d thousand)", 4 + st.ppl / 40 + st.f.pur / 40), 24, y + 66, 672, 58, function() if app.need_move() then return end; local n = sim.levy(); app.save(); ui.sfx("good"); app.msg(string.format("%d thousand men. New mansabs are handed out, and the mansabdars keep them from their jagirs, while the jagirs last. Past that, men drift home.", n), "good", "The drums go round") end, { style = "secondary", font = F.small, enabled = st.khaz >= 30 })
	elseif tab == "works" then
		local bl = sim.building(); local w = #bl >= 2
		if #bl == 0 then ui.text("Two at a time. Eight to twelve years each, and the bill comes every harvest. Stop paying and it stands there with its ribs showing.", 24, y, 672, { font = F.small, color = C.dim }); y = y + 92 end
		for _, b in ipairs(bl) do local d = sim.idx(D.WORKS, b.id); local h = #bl == 2 and 130 or 190; ui.cover(ui.bg_tex("monument"), 24, y, 672, h, nil, 1, .5, .5); ui.box(24, y, 672, h, vmath.vector4(.05, .05, .12, .45)); ui.img(ui.ui_tex("fade"), 24, y + h - 150, 672, 150); ui.text(d.name, 44, y + h - 86, 632, { font = F.head, fit = true, shadow = true }); ui.bar(44, y + h - 42, 500, 18, b.n, d.n, C.gold); ui.text(math.floor(b.n * 100 / d.n) .. "%, " .. math.ceil((d.n - b.n) / 2) .. " years", 552, y + h - 46, 130, { font = F.tiny, align = "right", shadow = true }); y = y + h + 12 end
		local y0 = ui.vscroll_begin("works", 0, y, 720, 1168 - y); local yy = y0
		for _, d in ipairs(D.WORKS) do local done = st.works.done[d.id]; local fw = (done or w or sim.building_id(d.id)) and 560 or 400; local th = ui.text_height(d.t, 560, F.tiny) + ui.text_height(d.fx, fw, F.tiny); ui.card(24, yy, 672, th + 92); ui.icon(d.icon, 70, yy + 54, 54, done and C.good or C.gold); ui.text(d.name, 116, yy + 10, 566, { font = F.bold, fit = true }); local _, t1 = ui.text(d.t, 116, yy + 44, 560, { font = F.tiny, color = C.dim }); ui.text(d.fx, 116, yy + 46 + t1, fw, { font = F.tiny, color = C.good }); ui.text(done and "Finished in " .. sim.year_of(done) or math.floor(d.n / 2) .. " years, " .. math.floor(d.cost * 1.5) .. " lakh a harvest, +" .. d.iqb .. " Iqbal", 116, yy + 52 + th, 380, { font = F.tiny, color = C.gold, fit = true })
			if not done and not w and not sim.building_id(d.id) then ui.button("Build", 536, yy + th + 24, 146, 56, function() confirm(d.name, "Lay the first stone? It'll cost " .. math.floor(d.cost * 1.5) .. " lakh every harvest for about " .. math.floor(d.n / 2) .. " years.\n\nThe Khazana's " .. (sim.budget().net >= 0 and "+" or "") .. app.num(sim.budget().net) .. " a harvest now, and would be " .. (sim.budget().net - math.floor(d.cost * 1.5) >= 0 and "+" or "") .. app.num(sim.budget().net - math.floor(d.cost * 1.5)) .. ".", "Lay it", function() sim.start_work(d.id); app.save(); ui.sfx("fanfare"); app.refresh() end, "monument") end, { font = F.small, name = "build " .. d.id }) end; yy = yy + th + 102 end
		ui.vscroll_end(yy - y0 + 10)
	elseif tab == "reform" then
		local y0 = ui.vscroll_begin("reform", 0, y, 720, 1168 - y); local yy = y0
		for _, r in ipairs(D.REFORM) do local l = st.ref[r.id]; local cost = sim.reform_cost(r.id); ui.card(24, yy, 672, 172); ui.icon(r.icon, 70, yy + 52, 54, C.gold); ui.text(r.name, 116, yy + 10, 360, { font = F.bold }); for i = 1, 5 do ui.img(ui.ui_tex("circle"), 560 + i * 22, yy + 18, 16, 16, i <= l and C.gold or vmath.vector4(1, 1, 1, .14)) end; ui.text(r.t, 116, yy + 44, 566, { font = F.tiny, color = C.dim, fit = true }); ui.text(r.fx, 116, yy + 70, 566, { font = F.tiny, color = C.good, fit = true }); ui.text(l < 5 and "Next: " .. r.lv[l + 1] or "There's nothing left to teach them.", 44, yy + 120, 400, { font = F.small, fit = true }); if l < 5 then ui.button(cost .. " lakh", 516, yy + 102, 164, 58, function() if app.need_move() then return end; local n = sim.reform(r.id); app.save(); app.msg(n .. ". It's done, and it'll still be done when nobody remembers who did it." .. (r.hate and "\n\n" .. sim.idx(D.F, r.hate).name .. " aren't pleased." or ""), "good", r.name) end, { font = F.small, enabled = st.khaz >= cost, name = "ref " .. r.id, style = "secondary" }) end; yy = yy + 182 end
		ui.vscroll_end(yy - y0 + 10)
	else
		ui.text("Dharma and Sulh", 24, y, 300, { font = F.bold }); ui.text("Sulh, peace with all", 24, y + 62, 330, { font = F.tiny, color = C.info }); ui.text("Dharma, the old law", 366, y + 62, 330, { font = F.tiny, color = C.ember, align = "right" }); ui.panel("bar", 24, y + 40, 672, 14, vmath.vector4(1, 1, 1, .1)); ui.box(359, y + 36, 2, 22, C.faint); ui.img(ui.ui_tex("circle"), 360 + st.dh * 3.2 - 14, y + 33, 28, 28, C.gold); ui.text(math.abs(st.dh) > 55 and "It's splitting the court." or "The court holds.", 320, y + 4, 376, { font = F.tiny, color = math.abs(st.dh) > 55 and C.bad or C.good, align = "right" }); y = y + 98
		local y0 = ui.vscroll_begin("laws", 0, y, 720, 1168 - y); local yy = y0
		for _, d in ipairs(D.DECREE) do local on = st.dec[d.id]; local th = ui.text_height(d.t, 628, F.tiny); ui.card(24, yy, 672, th + 116, on and C.card3 or C.card); ui.text(d.name, 44, yy + 12, 440, { font = F.bold, fit = true }); if on then ui.text("In force", 500, yy + 16, 176, { font = F.tiny, color = C.good, align = "right" }) end; ui.text(d.t, 44, yy + 48, 628, { font = F.tiny, color = C.dim })
			local l = {}; for _, f in ipairs(D.F) do if d.fx[f.id] then l[#l + 1] = f.short .. " " .. (d.fx[f.id] > 0 and "+" or "") .. d.fx[f.id] end end; if d.fx.ppl then table.insert(l, 1, "People " .. (d.fx.ppl > 0 and "+" or "") .. d.fx.ppl) end; ui.text(table.concat(l, "  "), 44, yy + th + 66, 440, { font = F.tiny, color = C.gold })
			ui.button(on and "Withdraw" or "Proclaim", 510, yy + th + 50, 170, 54, function() if app.need_move() then return end; local function go() local t = sim.decree(d.id); app.save(); app.msg(t, d.id == "jizya" and not on and "bad" or "good", d.name) end; if d.id == "jizya" and not on then confirm("Are you sure?", "A Hindu emperor, taxing Hindus for being Hindus. They'll never forgive it. You'd be doing your enemies' work, and they'd be charging you for it.", "Proclaim it", go, nil, "bad") else go() end end, { font = F.small, style = "secondary", enabled = st.decturn ~= st.pt, name = "law " .. d.id }); yy = yy + th + 126 end
		ui.vscroll_end(yy - y0 + 10)
	end
	app.tabbar("realm")
end
function S._prov(p)
	local st = sim.state(); local n, d = sim.pname(p.id); local who; for _, c in ipairs(st.kids) do if c.post == p.id then who = c.name end end
	if p.lost then local str = 16 + p.jama / 7; app.popup({ title = n, text = "It isn't yours at the moment. " .. (d.g or "") .. ".", buttons = { { string.format("Take it back  (%d thousand, against your %d)", str, sim.strength()), function() if app.need_move() then return end; st.moves = st.moves - 1; sim.battle({ name = "The lords of " .. n, str = str, kind = "retake", arg = p.id, place = n, man = "bhairav" }); app.go("battle") end, enabled = st.moves > 0 }, { "Leave it", nil } } }) return end
	app.popup({ title = n, text = "Known for " .. (d.g or "") .. ".\n\nOrder " .. math.floor(p.order) .. ". Below 27 it rises.\nProsperity " .. math.floor(p.pros) .. ".\nAssessed at " .. p.jama .. " lakh a harvest." .. (who and "\n\nYour child " .. who .. " governs here." or ""), buttons = { { "Send money for wells and walls  (12 lakh)", function() st.khaz = st.khaz - 12; p.order = sim.clamp(p.order + 9); p.pros = sim.clamp(p.pros + 4); app.save(); app.refresh() end, enabled = st.khaz >= 12 }, { "Close", nil } } })
end

------------------------------------------------------------------ the court
S.court = function(a)
	local st = sim.state(); ui.background(); app.header(); local y = app.HH + 12; local tab = a.t or S.ct or "f"; if st.phase ~= 3 and tab == "salt" and #st.ledger == 0 then tab = "f" end; S.ct = tab
	if st.phase ~= 3 and tab == "nine" then tab = "f" end; local tl = { { "f", st.phase == 3 and "Houses" or "The great houses" }, { "x", "Neighbours" }, { "salt", "Namak" .. (#st.ledger > 0 and " (" .. #st.ledger .. ")" or "") } }; if st.phase == 3 then table.insert(tl, 1, { "nine", "The Nine" }); table.insert(tl, 4, { "abroad", "Abroad" }) end; if st.phase ~= 3 and tab == "abroad" then tab = "f" end
	y = app.subtabs(tl, tab, y, function(t) app.go("court", { t = t }) end)
	if tab == "nine" then S._nine(y); app.tabbar("court") return end
	if tab == "abroad" then S._abroad(y); app.tabbar("court") return end
	if tab == "f" then for _, f in ipairs(D.F) do ui.card(24, y, 672, 118); app.man(f.man, 32, y + 8, 88, 102); ui.box(120, y + 10, 4, 98, vmath.vector4(f.col[1], f.col[2], f.col[3], 1)); ui.text(f.name, 138, y + 10, 300, { font = F.bold, fit = true }); ui.text(f.lead, 138, y + 44, 300, { font = F.tiny, color = C.dim, fit = true }); local gv = sim.seen_f(f.id); app.stat(st.backed[f.id] and "Rides with you" or "Goodwill", gv, 138, y + 72, 300, app.mood(gv), (sim.sees_true() and "" or "~") .. gv); ui.text(f.want, 456, y + 14, 226, { font = F.tiny, color = C.dim }); ui.hit(24, y, 672, 118, function() app.go("house", { id = f.id }) end, "house " .. f.id); y = y + 126 end
		if y < 1150 then ui.text(st.phase == 3 and "Please one and its rival cools: Rajputs, Turanis and Iranis watch each other; so do ulama and pandits." or "At 50 goodwill they'll listen to an offer.", 24, y, 672, { font = F.tiny, color = C.faint, fit = true }) end
	elseif tab == "x" then for _, x in ipairs(D.X) do local done = st.xdone[x.id]; ui.card(24, y, 672, 142); app.man(x.man, 32, y + 8, 104, 126); ui.text(x.name, 150, y + 10, 340, { font = F.bold, fit = true }); ui.text(x.t, 150, y + 44, 530, { font = F.tiny, color = C.dim }); if done then ui.text("Part of the empire now.", 150, y + 104, 400, { font = F.tiny, color = C.good }) else app.stat("Goodwill", st.x[x.id], 150, y + 98, 250, app.mood(st.x[x.id]))
			ui.button("Envoy", 420, y + 94, 126, 42, function() if app.need_move() then return end; local ok, g = sim.envoy(x.id); app.save(); app.msg((ok and "They give your man the good carpet. " or "They give your man lunch. ") .. "Goodwill +" .. g .. ".", "good", x.name) end, { style = "secondary", font = F.tiny, name = "envoy " .. x.id, enabled = st.moves > 0 })
			if st.phase == 3 and x.id == "persia" and st.kand then ui.button("Hand back", 554, y + 94, 126, 42, function() confirm("Give Kandahar back?", "The Shah gets his fortress, you get his goodwill and a kinswoman of his house, and the court says you've gone soft. Iqbal -3.", "Give it back", function() sim.kand_return(); app.save(); app.next() end, "b_persia", "scene") end, { style = "secondary", font = F.tiny, name = "kand back" })
			elseif st.phase == 3 and sim.CAMP_X[x.id] then local why = sim.camp_why(x.id); ui.button(st.camp and st.camp.x == x.id and "Marching" or x.id == "persia" and "Kandahar" or "Campaign", 554, y + 94, 126, 42, function() S._camp_setup(x.id) end, { style = "danger", font = F.tiny, name = "war " .. x.id, enabled = not why }) elseif st.phase == 3 then ui.button("War", 554, y + 94, 126, 42, function() if app.need_move() then return end; local str = sim.xstr(x.id); confirm("March on " .. x.name .. "?", string.format("They can put %d thousand into the field. You've %d. Win, and it's a province and 9 Iqbal.", str, sim.strength()), "March", function() st.moves = st.moves - 1; sim.battle({ name = x.name, str = str, kind = "x", arg = x.id, place = sim.idx({ { id = "ahom", n = "Saraighat" }, { id = "arakan", n = "Chittagong" }, { id = "persia", n = "Kandahar" }, { id = "deccan", n = "Bijapur" }, { id = "maratha", n = "Purandar" }, { id = "firangi", n = "Hooghly" } }, x.id).n, man = x.man }); app.go("battle") end, "battle", "bad") end, { style = "danger", font = F.tiny, name = "war " .. x.id, enabled = st.moves > 0 }) end end; y = y + 152 end
	else
		if #st.ledger == 0 then ui.text("You owe nobody anything. It's a wonderful feeling, and it makes people nervous.", 40, y + 60, 640, { align = "center", color = C.dim }) else ui.text(st.phase == 3 and "You've eaten their salt. Each of these has a date on it." or "What you've promised. If you win, it all falls due.", 24, y, 672, { font = F.small, color = C.dim }); y = y + 40 end
		for i, d in ipairs(st.ledger) do local f = sim.idx(D.F, d.f); local late = st.phase == 3 and d.due and st.pt >= d.due; ui.card(24, y, 672, 116, late and vmath.vector4(.24, .1, .1, 1) or C.card); app.man(f.man, 32, y + 8, 86, 100); ui.text(D.OWE[d.k][2], 132, y + 12, 550, { font = F.bold, fit = true }); ui.text("To " .. f.lead, 132, y + 48, 400, { font = F.tiny, color = C.dim, fit = true }); ui.text(st.phase ~= 3 and "Due if you win" or late and "Overdue. He's counting." or "Due in " .. (d.due - st.pt) .. ((d.due - st.pt) == 1 and " harvest" or " harvests"), 132, y + 76, 400, { font = F.tiny, color = late and C.bad or C.gold }); if st.phase == 3 then ui.button("Settle", 548, y + 46, 134, 58, function() S._settle(i) end, { font = F.small, name = "settle " .. i }) end; y = y + 126 end
	end
	app.tabbar("court")
end
function S._settle(i)
	if app.need_move() then return end
	local st = sim.state(); local d = st.ledger[i]; local o, f = sim.debt_options(d)
	local function done(how) return function() local ok, t, bride = sim.settle(i, how); app.save(); app.popup({ manface = f.man, title = f.lead, text = t, mood = ok and (how == "pay" and "good" or "scene") or "bad", buttons = { { "Go on", function() if bride then local w = W.by[bride]; app.popup({ pic = app.pic(bride), title = w.name, text = "She's yours by treaty. She'll be a stranger, for a while. " .. w.meet, mood = "love", buttons = { { "Go on" } } }) end end } } }) end end
	app.popup({ manface = f.man, title = D.OWE[d.k][2], text = "'We spoke of it on the road,' says " .. f.lead .. ".", buttons = { { o.t .. "  (" .. o.r .. ")", done("pay"), style = "secondary", enabled = o.ok }, { "Ask him to wait" .. (d.late and "  (you've done that)" or ""), done("delay"), style = "secondary", enabled = not d.late }, { "Break your word", done("break"), style = "secondary" }, { "Bury him, and the debt" .. sim.otag("sub", 58), done("bury"), style = "danger" } } })
end
S.house = function(a)
	local st = sim.state(); local f = sim.idx(D.F, a.id); ui.background(); app.header(); local y = app.HH + 12
	ui.card(24, y, 672, 300); app.man(f.man, 36, y + 12, 238, 276); ui.text(f.name, 292, y + 14, 390, { font = F.head, fit = true, color = C.gold }); ui.text(f.lead, 292, y + 54, 390, { font = F.small, color = C.dim, fit = true }); app.stat("Goodwill", sim.seen_f(f.id), 292, y + 94, 380, app.mood(sim.seen_f(f.id)), (sim.sees_true() and "" or "~") .. sim.seen_f(f.id)); ui.text(f.power and ("Power: " .. f.power .. ".") or ("Could bring " .. f.men .. " thousand " .. f.bring:lower()), 292, y + 146, 390, { font = F.tiny, color = C.text }); if st.fpow and st.fpow[f.id] then ui.text("Weaker than they were.", 292, y + 198, 390, { font = F.tiny, color = C.warn }) end
	ui.text(st.backed[f.id] and (st.phase == 3 and "They rode with you." or "They'll ride with you.") or st.phase == 3 and "They didn't ride with you." or "Not with you yet.", 292, y + 240, 390, { font = F.small, color = st.backed[f.id] and C.good or C.faint }); y = y + 314
	for _, l in ipairs({ { "They want", f.want }, { "They fear", f.fear }, { "Their way", f.custom } }) do local th = ui.text_height(l[2], 480, F.small); ui.card(24, y, 672, th + 24); ui.text(l[1], 44, y + 13, 130, { font = F.small, color = C.gold }); ui.text(l[2], 186, y + 12, 490, { font = F.small, color = C.dim }); y = y + th + 34 end
	local tr = ({ raj = "mar", ira = "lrn", tur = "mar", pur = "cha", ula = "lrn", pan = "lrn", mer = "cha" })[f.id]; local how = ({ raj = "Ride with them", ira = "Read with them", tur = "Race them", pur = "Eat with them", ula = "Sit and hear the law", pan = "Debate with them", mer = "Take tea, and talk of cotton" })[f.id]
	ui.button(how .. sim.otag(tr, st.phase == 3 and 48 or 40), 24, y + 6, 672, 76, function() if app.need_move() then return end; local ok, g = sim.sit(f.id); app.save(); app.popup({ manface = f.man, title = f.lead, text = (ok and "It goes on long after it needed to. He walks you out himself." or "It's all very polite.") .. "\n\n" .. f.short .. " +" .. math.floor(g + .5) .. ".", mood = "good", buttons = { { "Go on" } } }) end, { name = "sit", enabled = st.moves > 0 })
	if st.phase ~= 1 then ui.button("Send a gift  (" .. sim.gift_cost() .. " lakh)", 24, y + 92, 672, 72, function() sim.gift(f.id); app.save(); ui.sfx("cash"); app.refresh() end, { style = "secondary", enabled = st.khaz >= sim.gift_cost() }) end
	if st.phase == 2 and not st.backed[f.id] then ui.button(st.f[f.id] >= 50 and "Ask them to ride with you" or "They'll listen at 50 goodwill", 24, y + 174, 672, 72, function() if app.need_move() then return end; app.promise(f.id, function() app.refresh() end) end, { style = "secondary", enabled = st.f[f.id] >= 50, name = "ask house" }) end
	ui.button("Back to the court", 24, 1086, 672, 72, function() app.go("court", { t = "f" }) end, { style = "secondary", font = F.small }); app.tabbar("court")
end

------------------------------------------------------------------ you
S.me = function(a)
	local st = sim.state(); ui.background(); app.header(); local y = app.HH + 12; local tab = a.t or S.mt or "you"; if tab == "kids" and st.phase ~= 3 and #st.kids == 0 then tab = "you" end; S.mt = tab
	local T = { { "you", "You" }, { "arms", "Wardrobe" } }; if st.phase == 3 or #st.kids > 0 then T[3] = { "kids", "Children (" .. #st.kids .. ")" } end
	y = app.subtabs(T, tab, y, function(t) app.go("me", { t = t }) end)
	if tab == "you" then
		ui.panel("card", 24, y, 250, 296, C.card); local ph = require("game.photo").tex("me"); if ph then app.my_photo(ph, 28, y + 4, 242, 288) else ui.clip_begin(28, y + 4, 242, 288); app.me(st.face, 20, y - 4, 258); ui.clip_end() end
		ui.text(st.name, 292, y + 6, 404, { font = F.title, fit = true }); ui.text(sim.rank() .. ", " .. sim.age(), 292, y + 66, 404, { font = F.small, color = C.gold, fit = true }); ui.text(sim.idx(D.BIRTH, st.birth).name .. ". " .. sim.idx(D.FLAW, st.flaw).name .. ".", 292, y + 100, 404, { font = F.small, color = C.dim, fit = true }); app.stat("Fame", st.fame, 292, y + 144, 396, C.violet); ui.button(ph and "Move or change your photo" or "Use your own photo", 292, y + 226, 404, 64, function() if ph then app.go("frame") else app.upload() end end, { style = "secondary", font = F.small }); y = y + 310
		for _, t in ipairs(D.TRAITS) do local lv = sim.lvl(t.id); ui.icon(t.icon, 48, y + 22, 34, C.gold); ui.text(t.name, 82, y + 6, 220, { font = F.small, color = C.dim }); ui.text(sim.lvname(t.id), 290, y + 4, 290, { font = F.bold, fit = true, color = C.gold })
			for p = 1, 5 do ui.img(ui.ui_tex("circle"), 592 + (p - 1) * 21, y + 14, 15, 15, p <= lv and C.gold or C.faint) end; ui.hit(24, y, 672, 46, function() S._skill(t) end, "skill " .. t.id); y = y + 48 end
		local tl = sim.traits_list(); local tt = {}; for _, x in ipairs(tl) do tt[#tt + 1] = x.n end
		local t = #tt > 0 and table.concat(tt, ". ") .. "." or "Nobody's decided what you are yet."
		local inc, cost = sim.household(); ui.card(24, y, 672, 148); ui.text(t, 44, y + 14, 560, { font = F.small, color = #tt > 0 and C.text or C.dim }); ui.icon("help", 652, y + 32, 30, C.gold); ui.hit(24, y, 672, 76, function() S._traits() end, "traits"); ui.text("Your own purse: +" .. inc .. ", -" .. cost .. " mohurs " .. (st.phase == 3 and "a harvest" or "a season"), 44, y + 82, 632, { font = F.small, color = inc >= cost and C.good or C.bad, fit = true }); ui.text(string.format("Battles %d, won %d. Debts paid %d, broken %d, buried %d.", st.stats.battles, st.stats.won, st.stats.paid, st.stats.broken, st.stats.buried), 44, y + 114, 632, { font = F.tiny, color = C.faint, fit = true }); y = y + 160
		if st.phase == 3 then y = app.section("What the state pays you: 4 lakh a step, 130 mohurs", y); for i = 0, 3 do ui.button(({ [0] = "Nothing", "Modest", "Royal", "Shameless" })[i], 24 + i * 170, y, 162, 58, function() st.salary = i; app.save(); app.refresh() end, { style = "card", selected = st.salary == i, font = F.small }) end; end
		ui.button("Settings", 24, 1092, 330, 66, function() app.go("settings", { back = "me" }) end, { style = "secondary", font = F.small }); ui.button("Save and leave", 366, 1092, 330, 66, function() app.save(); app.go("title") end, { style = "secondary", font = F.small })
	elseif tab == "arms" then
		local y0 = ui.vscroll_begin("wardrobe", 0, y, 720, 1168 - y); y = S._wardrobe(y0); y = app.section("Your library", y)
		for _, g in ipairs(D.GEAR) do local l = st.gear[g.id]; local n = g.lv[l + 1]; ui.card(24, y, 672, 102); ui.icon(g.icon, 72, y + 51, 54, ({ C.faint, C.info, C.violet, C.gold })[l]); ui.text(g.lv[l][1], 120, y + 8, 390, { font = F.bold, fit = true }); ui.text(g.lv[l][3] or "It'll do.", 120, y + 42, 390, { font = F.tiny, color = C.good, fit = true }); ui.text(n and "Next: " .. n[1] .. ". " .. (n[3] or "") or "There's nothing finer in the world.", 120, y + 69, 390, { font = F.tiny, color = C.dim, fit = true }); if n then ui.button(app.num(n[2]), 526, y + 19, 154, 64, function() local t = sim.buy(g.id); app.save(); ui.sfx("cash"); app.msg("It's yours: " .. t .. ".", "coin", g.name) end, { font = F.small, enabled = st.purse >= n[2], name = "buy " .. g.id, icon = "gem" }) end; y = y + 108 end
		if st.phase == 3 then y = app.section("Your throne", y + 2); ui.card(24, y, 672, 138); ui.icon("crown", 72, y + 62, 62, C.gold); local t = D.THRONE[st.throne]; ui.text(t[1], 120, y + 10, 390, { font = F.bold, fit = true }); ui.text(t[3], 120, y + 44, 390, { font = F.tiny, color = C.dim }); if st.throne < 5 then local n = D.THRONE[5]; ui.button(app.num(n[2]), 526, y + 24, 154, 64, function() confirm(n[1], n[3] .. " It'll be nine years' income, and they'll talk about it for a thousand.", "Commission it", function() sim.buy_throne(5); app.save(); ui.sfx("fanfare"); app.refresh() end, "throne") end, { font = F.small, enabled = st.purse >= n[2], name = "buy throne", icon = "gem" }); ui.text(n[1], 500, y + 98, 190, { font = F.tiny, color = C.gold, align = "center", fit = true }) end; y = y + 150 end
		ui.vscroll_end(y - y0 + 20)
	else
		if st.phase == 3 and #st.kids > 0 then y = S._tutors(y) end
		if #st.kids == 0 then ui.text("No children yet. The astrologers are very tactful about it.", 40, y + 60, 640, { align = "center", color = C.dim }) end
		local y0 = ui.vscroll_begin("kids", 0, y, 720, 1168 - y); local yy = y0
		for i, c in ipairs(st.kids) do local m = W.by[c.mom]; local ch = sim.character(c); ui.card(24, yy, 672, 188); if m then app.photo(app.thumb(c.mom), 34, yy + 10, 96, 112) end; ui.text(c.name .. ", " .. (sim.kid_age(c) < 1 and "newborn" or sim.kid_age(c)) .. (st.heir == i and "  ·  your heir" or ""), 146, yy + 10, 534, { font = F.head, fit = true, color = st.heir == i and C.gold or C.text }); ui.text((c.boy and "Son" or "Daughter") .. (m and " of " .. m.short or ", by choice") .. (sim.legit(c) and "" or ", a concubine's child") .. (c.suba and ". Governor of " .. sim.SUBAS[c.suba][1] or c.post and ". Governs " .. sim.pname(c.post) or "") .. (c.cmd and ". Commands horse" or "") .. (sim.kid_age(c) >= 14 and (sim.able(c) and ". Able" or ". Not yet able") or "") .. (#sim.kid_traits(c) > 0 and (". " .. table.concat(sim.kid_traits(c), ", ")):gsub("%. %l", string.upper) or ""), 146, yy + 50, 534, { font = F.tiny, color = C.dim, fit = true }); ui.text(sim.kid_age(c) >= 5 and sim.CHAR[ch] or "Has your nose, poor thing.", 146, yy + 76, 534, { font = F.tiny, color = (ch == "crue" or ch == "trea") and C.warn or C.good }); app.stat("Loves you", c.love, 34, yy + 136, 180, app.mood(c.love)); app.stat("Able", c.sk, 232, yy + 136, 180, C.info)
			local free = c.tt ~= st.turn; ui.button(free and "Spend time" or "Again next " .. (st.phase == 3 and "harvest" or "season"), 428, yy + 124, 252, 54, function() S._kid(i) end, { style = "secondary", font = F.small, name = "kid " .. i, enabled = free }); yy = yy + 198 end
		ui.vscroll_end(yy - y0 + 10)
	end
	app.tabbar("me")
end
function S._subas(i)
	local st = sim.state(); local c = st.kids[i]; local b = {}
	for _, s in ipairs(sim.free_subas()) do local n = sim.SUBAS[s][1]; b[#b + 1] = { n, function() sim.appoint(i, s); app.save(); app.msg(c.name .. " rides for " .. n .. ", and looks back once.", "good", "Governor of " .. n) end, style = "secondary" } end
	b[#b + 1] = { "Not now", nil, style = "secondary" }; app.popup({ title = "Which governorship?", text = "One son to each. An able governor keeps order; one who doesn't love you is dangerous.", buttons = b, cols = 2 })
end
function S._kid(i)
	local st = sim.state(); local c = st.kids[i]; local b = {}; local age = sim.kid_age(c)
	if age < 4 then app.popup({ title = c.name, text = "You hold " .. (c.boy and "him" or "her") .. " up at the window to see " .. (st.phase == 3 and "the elephants" or "the boats") .. ". You're both sick on the same robe.", mood = "love", buttons = { { "Go on", function() c.tt = st.turn; c.love = sim.clamp(c.love + 12); app.save(); app.refresh() end } } }) return end
	for _, t in ipairs(sim.TEACH) do b[#b + 1] = { t.name, function() local x = sim.teach(i, t.id); app.save(); app.msg(x, "love", c.name) end, style = "secondary" } end
	if age >= 14 and st.heir ~= i and c.boy and sim.legit(c) then b[#b + 1] = { "Name " .. c.name .. " your heir", function() local old = st.heir and st.kids[st.heir]; st.heir = i; if old then old.love = sim.clamp(old.love - 25) end; st.moves = st.moves - 1; c.love = sim.clamp(c.love + 12); for k, o in ipairs(st.kids) do if k ~= i then o.love = sim.clamp(o.love - 6) end end; app.save(); app.msg("It's read out in the Hall of Audience. " .. c.name .. " doesn't smile. The others do, beautifully.", "level", "The heir") end, style = "secondary", enabled = st.moves > 0 } end
	if age >= 18 and c.boy and sim.legit(c) and not c.suba then local fs = sim.free_subas(); b[#b + 1] = { sim.able(c) and ("Make " .. c.name .. " a governor" .. (#fs == 0 and "  (nowhere free)" or "")) or (c.name .. " isn't able enough to govern yet"), function() S._subas(i) end, style = "secondary", enabled = st.moves > 0 and sim.able(c) and #fs > 0 } end
	if age >= 18 and c.boy and not sim.legit(c) and not c.cmd then b[#b + 1] = { "Give " .. c.name .. " a command  (+2k men)", function() sim.command(i); app.save(); app.msg(c.name .. " takes two thousand horse. He's a concubine's son, and he means to make the others notice.", "good", "A command") end, style = "secondary", enabled = st.moves > 0 } end
	b[#b + 1] = { "Not now", nil, style = "secondary" }; app.popup({ title = c.name .. ", " .. age, text = sim.CHAR[sim.character(c)] .. "\n\n" .. (sim.legit(c) and "A wife's child." or "A concubine's child: no claim to the throne, or a governorship.") .. " Time together costs no move. Naming an heir, a governor or a command does.", face = W.by[c.mom] and app.pic(c.mom) or nil, buttons = b, cols = #b > 5 and 2 or nil })
end

-- framing your own photo: put your face in the circle; every other frame follows the same point
-- where the money comes from and goes: assessed, collected, owed, and who keeps the army
function S._accounts()
	local st = sim.state(); local b = sim.budget(); local f = function(v) return app.num(v) end
	local t = "The land is assessed every harvest. " .. math.floor(st.crown) .. "% is crown land, and its revenue comes to the Khazana: " .. f(b.land) .. " lakh this harvest. The rest, " .. f(b.jagir) .. " lakh, is held in jagirs by your mansabdars.\n\n"
		.. "What's assessed and isn't collected, after bad rains or trouble, is still owed. It's carried as arrears: " .. f(st.arrears or 0) .. " lakh. About a fifth comes in each harvest (" .. f(b.arrin) .. " this one), more in good years.\n\n"
		.. "Four men in five are the mansabdars' horse, paid from their jagirs, as the Mughals paid them. This harvest the jagirs can keep " .. math.floor(b.kept * 100 + .5) .. "% of them" .. (b.kept < .85 and ". The rest are drifting home, and the mansabdars are grumbling. More land in jagir, or fewer men, would fix it." or ".") .. " The Khazana pays only its own troops, the ahadis, the guns and the guard: " .. f(b.army) .. " lakh. A campaign costs more, because the march is paid in cash.\n\nIn all: " .. f(b.inn) .. " in, " .. f(b.out) .. " out."
	local bb = { { "Forgive the arrears  (a move)", function() local g, a = sim.remit(); app.save(); app.msg(string.format("%d lakh that nobody was ever going to pay. They read your farman out in every village. The people +%d.", math.floor(a), g), "good", "Remitted") end, style = "secondary", enabled = st.moves > 0 and (st.arrears or 0) >= 5 and st.remitted ~= st.pt }, { "Close" } }
	app.popup({ title = "The accounts", text = t, buttons = bb, tall = true })
end
S.frame = function()
	local photo = require("game.photo"); local t = photo.tex("me"); if not t then app.go("me", { t = "you" }) return end
	local f = app.opts.frame; ui.background(); app.back("me", { t = "you" }); ui.text("Your photo", 110, 22, 500, { font = F.title, align = "center" })
	ui.text("Drag your face into the circle. Zoom with + and -.", 40, 108, 640, { font = F.small, color = C.dim, align = "center", fit = true })
	local x, y, w = 84, 158, 552; local a, b, dw, dh = app.photo_fit(t, w, w); ui.panel("card", x - 8, y - 8, w + 16, w + 16, C.card3)
	ui.clip_begin(x, y, w, w); local n = ui.img(t, x - (dw - w) * a, y - (dh - w) * b, dw, dh); ui.clip_end(); ui.img(ui.ui_tex("ring_big"), x, y, w, w, C.gold); local p0 = gui.get_position(n)
	local function lim(c, d) return d - w < 1 and .5 or math.max(w / 2 / d, math.min(1 - w / 2 / d, c)) end
	local u0, v0 = lim(f.u, dw), lim(f.v, dh)
	local function to(dx, dy) return lim(u0 - dx / dw, dw), lim(v0 + dy / dh, dh) end
	ui.swiper(x, y, w, w, function(dx, dy) local u, v = to(dx, dy); gui.set_position(n, p0 + vmath.vector3((u0 - u) * dw, (v - v0) * dh, 0)) end, function(dx, dy) f.u, f.v = to(dx, dy); app.save_settings(); app.refresh() end)
	local function set(z, u, v) return function() f.z = sim.clamp(z, 1, 5); f.u, f.v = u, v; app.save_settings(); app.refresh() end end
	ui.button("-", 84, 734, 110, 80, set(f.z / 1.2, u0, v0), { style = "secondary", name = "zoom out", enabled = f.z > 1.01 }); ui.button("Centre it", 206, 734, 308, 80, set(f.z, .5, .5), { style = "secondary" }); ui.button("+", 526, 734, 110, 80, set(f.z * 1.2, u0, v0), { style = "secondary", name = "zoom in", enabled = f.z < 4.9 })
	app.my_photo(t, 84, 834, 150, 178); ui.panel("outline", 83, 833, 152, 180, C.line); ui.text("And this is your portrait, on your own page and in battle. The whole photo's kept, so you can come back and move it.", 256, 866, 380, { font = F.small, color = C.dim })
	ui.button("That's me", 84, 1036, 552, 84, function() app.go("me", { t = "you" }) end)
	ui.button("Choose another", 84, 1132, 270, 70, app.upload, { style = "secondary", font = F.small }); ui.button("Drawn face", 366, 1132, 270, 70, function() photo.remove("me"); app.go("me", { t = "you" }) end, { style = "secondary", font = F.small })
end

-- going out: the hunt, the bazaar, the summer in Kashmir
local CT = require("game.court"); local CP = require("game.court_pics")
function S._outings(y)
	local st = sim.state(); local w = 159
	local function cell(i, icon, t, s, fn, on, name) local x = 24 + (i - 1) * (w + 12); ui.button("", x, y, w, 84, fn, { style = "card", enabled = on, name = name }); ui.icon(icon, x + 36, y + 42, 34, on and C.gold or C.faint); ui.text(t, x + 62, y + 12, w - 72, { font = F.small, fit = true, color = on and C.text or C.faint }); ui.text(s, x + 62, y + 46, w - 72, { font = F.tiny, color = C.dim, fit = true }) end
	cell(1, "lamp", "Morning", sim.morning_done() and "Done" or "Free", function() S._morning() end, not sim.morning_done(), "morning")
	cell(2, "spear", "Hunt", st.hunted == st.pt and "Done" or "A move", function() if app.need_move() then return end; S._hunt() end, st.moves > 0 and st.hunted ~= st.pt, "hunt")
	cell(3, "people", "Bazaar", st.camp and "On campaign" or st.bazd == st.pt and "Done" or "A move", function() if app.need_move() then return end; S._bazaar() end, st.moves > 0 and st.bazd ~= st.pt and not st.camp, "bazaar")
	local ok, why = sim.can_kashmir(); cell(4, "landmark", "Kashmir", ok and "Two moves" or why, function() S._kashmir() end, ok, "kashmir")
	return y + 96
end
function S._hunt()
	local st = sim.state(); local b = {}
	for _, h in ipairs(CT.HUNTS) do local en = st.khaz >= h.cost and (h.id ~= "ring" or st.men >= 10); b[#b + 1] = { h.name .. (h.cost > 0 and "  (" .. h.cost .. " lakh)" or ""), function()
		local ok, hurt, fx = sim.hunt_go(h.id); app.save(); ui.sfx(ok and "fanfare" or "deny")
		app.popup({ place = "hunt", small = true, title = h.name, text = (ok and "The day goes well, and the bag is a good one." or "It's a long day for very little.") .. (hurt and " You come back with a gash in your thigh and a story about it." or "") .. (fx ~= "" and "\n\n" .. fx or ""), mood = hurt and "bad" or ok and "good" or "scene", buttons = { { "Go on", function() app.next() end } } }) end, style = "secondary", enabled = en } end
	b[#b + 1] = { "Not today", nil }
	local m = sim.holder("shikar"); app.popup({ place = "hunt", small = true, title = "The hunt", text = (m and m.name .. " has the hunt ready." or "There's no Mir Shikar, so the hunt's arranged by whoever's free.") .. " What will it be?\n\nHawking is safe; a tiger is not. The great ring trains the army, and takes it away for a week.", buttons = b, tall = true })
end
function S._bazaar()
	local function go(dis) return function() local fx, caught = sim.bazaar_go(dis); app.save(); app.popup({ place = "bazaar", small = true, title = dis and "In disguise" or "In state", text = dis and ((caught and "A sweet-seller recognises you and shouts it down the street. The disguise is over, and the story's round Agra by nightfall. " or "Nobody looks at you twice. ") .. "You hear what Agra says when it doesn't know you're listening: this harvest, you'll see the true Danger and the houses' true mood.") or "Elephants, drums and a shower of silver. The bazaar puts on its best face, and so do you.", mood = caught and "bad" or "good", buttons = { { "Go on", function() app.next() end } } }) end end
	app.popup({ place = "bazaar", small = true, title = "The bazaar", text = "In state, the city sees you and loves it. In disguise, you see the city, and nobody bows.", buttons = { { "Ride in state  (people +3, Iqbal +1)", go(false), style = "secondary" }, { "Go in disguise  (hear the truth; a small risk)", go(true), style = "secondary" }, { "Not today", nil } } })
end
function S._kashmir()
	local st = sim.state(); if app.need_move(2) then return end
	app.popup({ place = app.place("kashmir"), small = true, title = "Summer in Kashmir", text = "The court goes up over the Pir Panjal for the summer, as Jahangir and Shah Jahan did: the harem, the nobles, the bazaars, two hundred thousand people.\n\nIt costs 18 lakh and 20 mohurs, and two moves. The harem will love it, and you'll be healthier. Agra will be unwatched, and Danger rises.", buttons = { { "Go up to Kashmir", function() local fx = sim.kashmir_go(); app.save(); ui.sfx("fanfare"); app.popup({ place = app.place("kashmir"), small = true, title = "Kashmir", text = "The camp sets out at the hour the astrologer chose." .. (fx ~= "" and "\n\n" .. fx or ""), mood = "good", buttons = { { "Go on", function() app.next() end } } }) end, style = "primary", enabled = st.khaz >= 18 and st.purse >= 20 }, { "Stay in Agra", nil } } })
end

-- the court: nine offices
local function rep_word(r) return r >= 80 and "said to be brilliant" or r >= 70 and "said to be very able" or r >= 60 and "said to be able" or r >= 50 and "thought ordinary" or "little regarded" end
local function hon_word(h) return h >= .75 and "honest" or h >= .55 and "mostly honest" or "dishonest" end
function S._who(c) local st = sim.state(); if st.known and st.known[c.id] then return "Skill " .. c.sk .. ", " .. hon_word(c.hon), true end; return rep_word(c.rep):gsub("^%l", string.upper), false end
function S._nine(y)
	local st = sim.state(); sim.court_init()
	for _, o in ipairs(CT.OFFICES) do local c = sim.holder(o.id)
		ui.button("", 24, y, 672, 80, function() app.go("office", { id = o.id }) end, { style = "card", name = "office " .. o.id }); ui.icon(o.icon, 62, y + 40, 38, c and C.gold or C.faint)
		ui.text(o.name, 100, y + 10, 250, { font = F.bold, fit = true }); ui.text(o.job, 100, y + 46, 250, { font = F.tiny, color = C.dim, fit = true })
		if c then local w, k = S._who(c); ui.text(c.name, 356, y + 10, 324, { font = F.small, fit = true, align = "right" }); ui.text(w, 356, y + 46, 324, { font = F.tiny, fit = true, align = "right", color = k and (c.hon < .55 and C.bad or C.good) or C.dim }) else ui.text("Empty", 356, y + 24, 324, { font = F.small, align = "right", color = C.warn }) end
		y = y + 86 end
	ui.text(sim.nine() and "The Nine Jewels: every office filled, and well. Iqbal +1 a harvest." or string.format("The officers cost %.1f lakh a harvest. Fill every office with able men, and the bazaar will call them the Nine Jewels.", sim.court_pay()), 24, y + 4, 672, { font = F.tiny, color = sim.nine() and C.good or C.faint })
end
S.office = function(a)
	local st = sim.state(); local o = sim.idx(CT.OFFICES, a.id); local cur = sim.holder(o.id); ui.background(); app.header(); local y = app.HH + 12
	ui.card(24, y, 672, 132); ui.icon(o.icon, 70, y + 66, 52, C.gold); ui.text(o.name .. "  ·  " .. o.job, 120, y + 12, 560, { font = F.bold, fit = true, color = C.gold }); ui.text(o.t, 120, y + 48, 560, { font = F.tiny, color = C.dim }); y = y + 140
	local list = {}; if cur then list[1] = cur end; for _, c in ipairs(CT.MEN) do if c.off == o.id and c ~= cur then list[#list + 1] = c end end
	for _, c in ipairs(list) do local here = c == cur; local w, k = S._who(c); local fac = c.fac and sim.idx(D.F, c.fac).short or "no house"
		ui.card(24, y, 672, 236, here and vmath.vector4(.16, .2, .16, 1) or nil); local px = CP[c.id] and 152 or 44; if CP[c.id] then app.man(c.id, 36, y + 12, 104, 146) end
		ui.text(c.name, px, y + 12, 490 - px, { font = F.bold, fit = true }); ui.text(here and "In office" or "Wants it", 490, y + 14, 186, { font = F.tiny, align = "right", color = here and C.good or C.dim })
		ui.text(w .. "  ·  " .. fac .. "  ·  " .. c.pay .. " lakh a harvest", px, y + 48, 676 - px, { font = F.tiny, fit = true, color = k and (c.hon < .55 and C.bad or C.good) or C.gold }); ui.text(c.t, px, y + 80, 676 - px, { font = F.tiny, color = C.dim })
		if here then
			ui.button("Look into him  (" .. sim.audit_chance(o.id) .. "%)", 44, y + 170, 300, 54, function() if app.need_move() then return end; local ok, m, got = sim.audit(o.id); app.save(); app.msg(ok and ("You go through everything. " .. m.name .. ": skill " .. m.sk .. ", " .. hon_word(m.hon) .. "." .. (got > 0 and " Ten lakh comes back to the Khazana." or "")) or "Nothing's found. That isn't the same as there being nothing.", ok and "good" or "scene", o.name, function() app.refresh() end) end, { style = "secondary", font = F.tiny, enabled = st.moves > 0 and not (st.known and st.known[c.id]), name = "audit" })
			ui.button("Dismiss him", 356, y + 170, 320, 54, function() if app.need_move() then return end; app.popup({ title = "Dismiss " .. c.name .. "?", text = "He'll go home." .. (c.fac and " The " .. fac .. " will take it badly." or ""), small = true, buttons = { { "Dismiss him", function() sim.court_dismiss(o.id); app.save(); app.refresh() end, style = "danger" }, { "Keep him", nil } } }) end, { style = "secondary", font = F.tiny, enabled = st.moves > 0, name = "dismiss" })
		else ui.button(cur and "Give him the office  (a move)" or "Appoint him  (a move)", 44, y + 170, 632, 54, function() if app.need_move() then return end; local old = sim.court_appoint(o.id, c.id); app.save(); ui.sfx("fanfare"); app.msg(c.name .. " takes the seal of the " .. o.name .. "." .. (old and " " .. old.name .. " goes home." or ""), "good", o.name, function() app.refresh() end) end, { font = F.tiny, enabled = st.moves > 0, name = "appoint " .. c.id }) end
		y = y + 242 end
	ui.button("Back to the court", 24, 1086, 672, 72, function() app.go("court", { t = "nine" }) end, { style = "secondary", font = F.small }); app.tabbar("court")
end

-- the morning, and the physician's word on your health
local KH = require("game.khas")
local SKN = { mar = "Command", loo = "Looks", lrn = "Learning", cha = "Charisma", sub = "Subterfuge" }
function S._morning()
	local st = sim.state(); local b = {}
	for _, o in ipairs(KH.MORNING) do local tag = o.spar and "fighting, and Looks" or o.rides and "Looks, and horsemanship" or o.k and SKN[o.k] or o.vice and ((st[o.vice] or 0) >= 40 and "you've come to need it" or "a pleasure") or o.idle and "the harem +" or "Iqbal +1"
		b[#b + 1] = { o.name .. "  (" .. tag .. ")", function() local t, fx = sim.morning(o.id); app.save(); local h, w = sim.health_report()
			app.popup({ title = o.name, small = true, manface = h and CP[h.id] and h.id or nil, place = not (h and CP[h.id]) and app.place("hakim") or nil, mood = o.vice and "love" or "good", text = t .. (fx ~= "" and "\n\n" .. fx or "") .. "\n\n" .. (h and (h.name .. " takes your pulse: your health is " .. w .. ".") or ("With no physician at court, you'd say your health is " .. w .. ".")), buttons = { { "To the Diwan-i Aam", function() app.refresh() end } } }) end, style = o.vice and "danger" or "secondary", font = F.tiny } end
	b[#b + 1] = { "Not yet", nil }
	app.popup({ title = "The morning", place = app.place("morning"), small = true, text = (sim.craving() and "You woke wanting something, and you know what it is. Anything else will go half as well this morning.\n\n" or "The court won't sit for an hour. How will you spend it?"), buttons = b, tall = true })
end

-- the children's tutors: two seats for all of them
local function tw(t) local a = {}; a[#a + 1] = t.str > 0 and "strict" or t.str < 0 and "indulgent" or nil; a[#a + 1] = t.pri > 0 and "proud" or t.pri < 0 and "humble" or nil; return table.concat(a, ", ") end
function S._tutors(y)
	local st = sim.state(); ui.card(24, y, 672, 112); local t1, t2 = sim.tutor(1), sim.tutor(2); if t1 and CP[t1.id] then app.man(t1.id, 34, y + 12, 60, 88) elseif t2 and CP[t2.id] then app.man(t2.id, 34, y + 12, 60, 88) else ui.icon("book", 64, y + 56, 44, C.gold) end; ui.text("Tutors", 104, y + 8, 200, { font = F.bold })
	local L = {}; for s = 1, 2 do local t = sim.tutor(s); L[#L + 1] = t and (t.name .. " (" .. tw(t) .. ")") or "an empty seat" end
	ui.text(L[1] .. "; " .. L[2] .. ". The children become what the two of them add up to.", 104, y + 42, 420, { font = F.tiny, color = C.dim })
	ui.button("Change", 540, y + 26, 140, 60, function() S._tutor_pick() end, { style = "secondary", font = F.small, name = "tutors" })
	return y + 122
end
function S._tutor_pick()
	local st = sim.state(); local b = {}
	for s = 1, 2 do local cur = sim.tutor(s); b[#b + 1] = { "Seat " .. s .. ": " .. (cur and cur.name or "empty"), function()
		local c = {}; for _, t in ipairs(KH.TUTORS) do local other = sim.tutor(3 - s); if not (other and other.id == t.id) and not (cur and cur.id == t.id) then c[#c + 1] = { t.name .. "  (" .. tw(t) .. ")", function() app.popup({ title = t.name, text = t.t .. "\n\nAble " .. t.sk .. "; " .. (tw(t) ~= "" and tw(t) or "even-tempered") .. "; " .. t.pay .. " lakh a harvest.", manface = CP[t.id] and t.id or nil, small = true, buttons = { { "Appoint him (a move)", function() sim.set_tutor(s, t.id); app.save(); app.refresh() end, enabled = st.moves > 0 }, { "Back", nil, style = "secondary" } } }) end, style = "secondary", font = F.tiny } end end
		c[#c + 1] = { "Back", nil }; app.popup({ title = "Seat " .. s, place = app.place("schoolroom"), small = true, text = "Appointing a tutor takes a move. Strict and indulgent cancel out, and so do proud and humble.", buttons = c, tall = true }) end, style = "secondary" } end
	b[#b + 1] = { "Close", nil }
	app.popup({ title = "The children's tutors", text = "Two tutors teach all the children. A good one makes them able; strict ones make them disciplined, indulgent ones idle; proud ones make proud children, humble ones humble.", buttons = b })
end
