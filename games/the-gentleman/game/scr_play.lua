-- The game itself: home, town, your women, the debts, the wager and you.
local ui = require("game.ui"); local app = require("game.app"); local sim = require("game.sim")
local W = require("game.women"); local P = require("game.people"); local D = require("game.data")
local C, F = ui.COL, ui.FONT
local S = app.screens
local DARK = vmath.vector4(0.08, 0.05, 0.06, 0.8)

------------------------------------------------------------------ home
local function end_season()
	local rep = sim.end_season(); app.save()
	local t = {}
	for _, l in ipairs(rep.lines) do t[#t + 1] = l[1] end
	app.popup({ title = rep.date, text = table.concat(t, "\n\n"), mood = "scene", buttons = { { "Go on", function() app.next() end } } })
end
local function no_moves() app.msg("You've no moves left this season.", "bad", "Enough for now") end
local VICE = {}
VICE.drink = function() if sim.state().moves < 1 then return no_moves() end; if sim.vice_drink() then app.save(); app.msg("You buy the room a drink, and then another. By two o'clock everybody's told you what they'd really like.\n\nThis season, people in town show what works on them, and jobs go better.", "good", "The room") else app.msg("They've had enough. They'll be back next season.", nil, "The room") end end
VICE.smoke = function() if sim.state().moves < 1 then return no_moves() end; local v = sim.vice_smoke(); app.save(); app.msg("A step, a wall, a policeman on his break. You talk about his daughter's exams. Notice falls by " .. v .. ".", "good", "A quiet smoke") end
VICE.cards = function() if sim.state().moves < 1 then return no_moves() end; app.go("debts", { stake = true }) end
VICE.table = function() if sim.state().moves < 1 then return no_moves() end; app.go("table", { sel = {} }) end
S.home = function()
	local st = sim.state()
	local h = sim.idx(D.HOMES, st.devil.home)
	ui.background()
	ui.cover(ui.bg_tex(h.id), 0, 130, 720, 330, nil, 1, 0.5, 0.6); ui.img(ui.ui_tex("fade"), 0, 310, 720, 153)
	ui.text(h.name, 32, 400, 500, { font = F.head, shadow = true, fit = true })
	app.header(); app.help_button(640, 146)
	-- the five
	local y = 478
	for i, id in ipairs(st.picked) do
		local w, d = st.w[id], W.by_id[id]
		local x = 24 + (i - 1) * 136
		app.photo(app.pic(id), x, y, 128, 186, { fy = 0.12, color = w.gone and vmath.vector4(0.35, 0.3, 0.32, 1) or nil })
		ui.img(ui.ui_tex("fade"), x, y + 86, 128, 100)
		ui.text(d.short, x + 4, y + 130, 120, { font = F.tiny, align = "center", fit = true }); app.pips(x + 20, y + 160, w.rung, 5, C[d.power], 13)
		local gate, call = sim.at_gate(id), sim.call_info(id)
		if gate or call then ui.panel("outline", x - 2, y - 2, 132, 190, C.ember); ui.panel("bar", x + 14, y + 8, 100, 30, C.ember); ui.text(gate and "At a gate" or "The Call", x + 14, y + 12, 100, { font = { name = "tiny", size = 19, m = "inter_medium" }, align = "center", fit = true }) end
		ui.hit(x, y, 128, 186, function() app.go("woman", { id = id }) end, "w " .. id)
	end
	-- what you can do from here
	y = 682
	local acts = {}
	for _, v in ipairs(D.VICES) do if v.id ~= "flesh" and sim.has_vice(v.id) then acts[#acts + 1] = { v.name, v.icon, VICE[v.id], v.id } end end
	acts[#acts + 1] = { "Lie low", "couch", function() if st.moves < 1 then return no_moves() end; sim.lie_low(); app.save(); app.msg("You stay in, and don't answer the door. Notice falls by 10.", "good", "Lying low") end }
	if st.devil.companion then
		local c = sim.idx(D.COMPANIONS, st.devil.companion); local f = c.name:match("^%S+")
		acts[#acts + 1] = { f, "heart", function()
			if st.moves < 1 then return no_moves() end
			sim.evening_home(); app.save()
			local L = { "You cook. You're very good, after all this time. " .. f .. " talks about her day, and wants nothing from you at all. It's extraordinary.", f .. " falls asleep halfway through a film. You watch the end of it, so that you can tell her.", "There's a storm. " .. f .. " counts between the flash and the thunder. You don't tell her that you always know.", f .. " asks if you're happy. You have to look the word up, somewhere at the back." }
			app.popup({ pic = app.pic(c.id), title = "An evening at home", text = L[math.random(#L)] .. "\n\nYou'll have an extra move next season.", mood = "love", buttons = { { "Goodnight", nil } } })
		end }
	end
	local aw = (672 - (#acts - 1) * 8) / #acts
	for i, a in ipairs(acts) do
		local x = 24 + (i - 1) * (aw + 8)
		ui.button("", x, y, aw, 104, a[3], { style = "card", name = a[1] }); ui.icon(a[2], x + aw / 2, y + 38, 40, st.moves > 0 and C.ember or C.faint); ui.text(a[1], x + 4, y + 66, aw - 8, { font = F.tiny, align = "center", fit = true })
	end
	-- the news
	y = app.section("What people are saying", 804, 24, 672)
	ui.card(24, y, 672, 204)
	local ny = y + 14
	for i = 1, 5 do
		local n = st.news[i]
		if n then
			local th = ui.text_height(n.t, 632, F.tiny)
			if ny + th < y + 196 then ui.text(n.t, 44, ny, 632, { font = F.tiny, color = n.turn >= st.turn - 1 and C.text or C.faint }); ny = ny + th + 8 else break end
		end
	end
	local left = st.moves > 0
	ui.button(left and "End the season early" or "End the season", 24, 1060, 672, 92, function()
		if left then app.popup({ title = "Already?", text = "You've " .. st.moves .. (st.moves == 1 and " move" or " moves") .. " left.", buttons = { { "End it anyway", end_season }, { "Stay", nil } } }) else end_season() end
	end, { style = left and "secondary" or "primary" })
	app.tabbar("home")
end

------------------------------------------------------------------ town
S.town = function()
	local st = sim.state()
	ui.background(); app.header()
	ui.text("People who could use a hand", 24, 142, 560, { font = F.head, fit = true })
	if st.devil.home == "hotel" then ui.button("Others", 586, 138, 110, 46, function() if sim.send_for_others() then app.save(); app.refresh() end end, { style = "secondary", font = F.tiny, enabled = not st.resent }) end
	local n = #st.jobs
	local rows = math.max(2, math.ceil(n / 2))
	local ch = (1172 - 196 - 8 - (rows - 1) * 10) / rows
	for i, j in ipairs(st.jobs) do
		local p = P.by_id[j.id]
		local x, y = 24 + ((i - 1) % 2) * 341, 192 + math.floor((i - 1) / 2) * (ch + 10)
		app.person(p, x, y, 331, ch); ui.img(ui.ui_tex("fade"), x, y + ch - 230, 331, 231)
		ui.panel("bar", x + 8, y + 8, 124, 36, DARK); ui.panel("bar", x + 331 - 92, y + 8, 84, 36, DARK); app.power(p.power, x + 18, y + 14, 26); ui.text(D.PNAME[p.power], x + 48, y + 16, 78, { font = F.tiny, fit = true })
		app.pips(x + 331 - 84, y + 21, j.tier, 5, C[p.power], 10)
		ui.text(p.name .. ", " .. p.age, x + 14, y + ch - 92, 304, { font = F.bold, fit = true })
		ui.text(sim.contact_level(p.id) > 0 and p.later or p.who, x + 14, y + ch - 58, 304, { font = F.tiny, color = C.dim })
		ui.hit(x, y, 331, ch, function() app.go("person", { id = p.id }) end, "p " .. p.id)
	end
	if n == 0 then ui.text("Nobody needs you. It's an odd feeling.", 60, 560, 600, { align = "center", color = C.dim }) end
	app.tabbar("town")
	app.tip("town", "How debts are made", "Help somebody here and they owe you. A power (Fame, Money, Law, Faith, State, Muscle) and a size.\n\nYour women will need particular ones. Look at what their next gates want, and then come shopping.")
end
local WAY = { seduce = { "Seduce her", "heart", C.love }, favour = { nil, "handshake", C.gold }, secret = { "Use what you know", "eye", C.info }, dirty = { nil, "flame", C.ember } }
S.person = function(a)
	local st, p = sim.state(), P.by_id[a.id]
	local j; for _, v in ipairs(st.jobs) do if v.id == a.id then j = v end end
	if not j then return S.town() end
	ui.background()
	if p.k == "man" then ui.cover(ui.man_tex(p.id), 0, -60, 720, 720, nil, 1, 0.5, 0.5); ui.img(ui.ui_tex("fade"), 0, 380, 720, 284) else app.photo(app.pic(p.id), 0, -90, 720, 760, { fy = 0.1 }); ui.img(ui.ui_tex("fade"), 0, 400, 720, 273) end
	app.back("town"); app.help_button()
	ui.text(p.name .. ", " .. p.age, 40, 556, 640, { font = F.title, fit = true })
	local lv = sim.contact_level(p.id)
	ui.text(lv > 0 and "You've met before. " .. p.later or p.who, 40, 614, 640, { font = F.small, color = C.gold })
	local _, th = ui.text(p.s, 40, 682, 640, { font = F.small })
	local y = 694 + th
	ui.card(32, y, 656, 92); app.power(p.power, 50, y + 22, 48)
	ui.text("You'd be owed: a " .. D.TIER[j.tier]:lower() .. " " .. D.PNAME[p.power] .. " debt", 114, y + 12, 560, { font = F.small, fit = true }); ui.text(p.owe, 114, y + 42, 560, { font = F.tiny, color = C.dim })
	y = y + 106
	local ways = sim.ways(p)
	for _, way in ipairs(ways) do
		local lab = WAY[way][1] or (way == "favour" and p.fav or p.dirty)
		if way == "secret" and p.k == "man" then lab = "Use what you know" end
		local od = sim.job_odds(p, way)
		local tag = (st.drunk and p.soft == way) and "  · what they want" or ""
		ui.button("", 32, y, 656, 84, function()
			if st.moves < 1 then return no_moves() end
			local ok, t, c = sim.do_job(p.id, way); app.save()
			local more = ok and ("\n\n" .. p.name .. " owes you a " .. app.debt_label(c):lower() .. ".") or ""
			app.go("town")
			local pp = { title = ok and (way == "seduce" and "Before the milk" or "Owed") or "Not today", text = t .. more, mood = ok and (way == "seduce" and "love" or "coin") or "bad", buttons = { { "Go on", nil } } }
			if p.k == "man" then pp.man = p.id else pp.pic = p.id .. (ok and way == "seduce" and not st.janta and "_u1" or "_p") end
			app.popup(pp)
		end, { style = "card", name = "way " .. way })
		ui.icon(WAY[way][2], 72, y + 42, 42, WAY[way][3])
		ui.text(lab, 110, y + 14, 450, { font = F.bold, fit = true })
		ui.text((way == "favour" and "They'll be grateful. Clean." or way == "seduce" and "She'll want you back. A little notice." or way == "secret" and "They'll be afraid, and gone in two years. Some notice." or "It'll work. It'll show. Notice +6.") .. "", 110, y + 48, 450, { font = F.tiny, color = C.dim, fit = true })
		ui.text(od .. "%", 570, y + 24, 100, { font = F.head, align = "right", color = od >= 75 and C.good or (od >= 50 and C.gold or C.warn) })
		if tag ~= "" then ui.panel("bar", 510, y - 12, 164, 28, C.ember); ui.text("what they want", 510, y - 10, 164, { font = F.tiny, align = "center" }) end
		y = y + 96
	end
end

------------------------------------------------------------------ your women
S.women = function()
	local st = sim.state()
	ui.background(); app.header()
	for i, id in ipairs(st.picked) do
		local w, d = st.w[id], W.by_id[id]
		local y = 144 + (i - 1) * 204
		ui.card(24, y, 672, 194)
		app.photo(app.pic(id), 32, y + 8, 140, 178, { fy = 0.1, color = w.gone and vmath.vector4(0.35, 0.3, 0.32, 1) or nil })
		ui.text(d.name, 188, y + 12, 350, { font = F.head, fit = true }); app.power(d.power, 548, y + 16, 30); app.pips(584, y + 24, w.rung, 5, C[d.power], 14)
		ui.text(sim.rung_name(id) .. " · " .. sim.role(id), 188, y + 52, 490, { font = F.tiny, color = C.gold, fit = true })
		if w.gone then ui.text("She's Mrs Vane's now.", 188, y + 100, 490, { font = F.small, color = C.faint })
		else
			local g = sim.gate(id)
			if sim.at_gate(id) then ui.text("At a gate: " .. g.t, 188, y + 80, 490, { font = F.small, color = C.ember, fit = true })
			elseif g then ui.text("Next: " .. g.t .. " (" .. D.TIER[w.rung + 1] .. " " .. D.PNAME[g.need] .. ")", 188, y + 80, 490, { font = F.small, color = C.dim, fit = true })
			else local ok = sim.call_info(id); ui.text(w.called and "She's done what you asked." or (ok and "Ready for the Call" or "At the top. She isn't ready for the Call yet."), 188, y + 80, 490, { font = F.small, color = ok and C.ember or C.dim, fit = true }) end
			ui.bar(188, y + 114, 490, 10, w.rung == 5 and 100 or w.p, 100, C[d.power])
			app.stat("Devotion", w.d, 188, y + 134, 150, C.love); app.stat("Debt", w.o, 358, y + 134, 150, C.gold); app.stat("Resentment", w.r, 528, y + 134, 150, w.r >= 40 and C.bad or C.faint)
		end
		ui.hit(24, y, 672, 194, function() app.go("woman", { id = id }) end, "w " .. id)
	end
	app.tabbar("women")
end

local function small_favour(id)
	local st = sim.state()
	local c = sim.find("any", 1)
	if not c then return app.msg("Nobody owes you anything yet. Go into town.", "bad", "Empty pockets") end
	app.popup({ face = app.pic(id), title = "Smooth something over", text = "A bill, a landlord, a lost form. It'll cost you your smallest debt: " .. c.name .. " (" .. app.debt_label(c):lower() .. "). It moves her on, and she'll owe you a little more.", buttons = {
		{ "Do it", function() sim.small_help(id, c.id); app.save(); ui.sfx("cash"); app.refresh() end }, { "Not now", nil } } })
end
local function evening(id)
	local st, d = sim.state(), W.by_id[id]
	if st.moves < 1 then return no_moves() end
	local w = st.w[id]; w.tried = w.tried or {}
	local b = {}
	for _, how in ipairs({ "listen", "dinner", "advise", "gift", "drink", "honest" }) do
		b[#b + 1] = { how, nil }
	end
	if sim.can_seduce(id) then b[#b + 1] = { "seduce", nil } end
	for i, v in ipairs(b) do
		local how = v[1]
		local t = w.tried[how]
		b[i] = { D.EVE_NAME[how] .. (how == "seduce" and " (" .. sim.seduce_odds(id) .. "%)" or "") .. (t == "like" and "\nShe loves this" or t == "hate" and "\nShe hates this" or ""), function()
			local o = sim.evening(id, how)
			if how ~= "seduce" then w.tried[how] = o.like and "like" or (o.hate and "hate" or "ok") end
			app.save()
			local tail = ""
			if o.photo then tail = "\n\nIn the morning there's a photograph on your phone. She's never sent one to anyone." end
			local btn = { { "Goodnight", nil } }
			if o.photo then btn = { { "See it", function() app.go("viewer", { id = id, pic = id .. "_" .. o.photo, back = "woman" }) end }, { "Later", nil } } end
			app.popup({ pic = app.pic(id), title = o.story == 3 and "Her secret" or d.short, text = o.text .. tail, mood = (o.hate or o.refused) and "bad" or ((how == "seduce" or o.story) and "love" or "good"), buttons = btn })
		end, icon = D.EVE_ICON[how], style = "secondary", color = t == "like" and C.good or (t == "hate" and C.bad or nil) }
	end
	b[#b + 1] = { "Not tonight", nil, style = "secondary" }
	app.popup({ face = app.pic(id), title = "An evening with " .. d.short, text = "It costs a move. What sort of evening?", cols = 2, tall = true, buttons = b })
end
local function ask(id)
	local st, d = sim.state(), W.by_id[id]
	local ok, why, how, cost = sim.ask_info(id)
	if not ok then return app.msg(why, "bad", d.short) end
	if st.moves < 1 then return no_moves() end
	local tier = sim.ask_tier(id)
	app.popup({ face = app.pic(id), title = "Ask her for something", text = why .. " You'd get a " .. D.TIER[tier]:lower() .. " " .. D.PNAME[d.power] .. " debt. It costs a move, and " .. cost .. (how == "love" and " of her devotion." or " of what she owes you, and she'll resent it a little."), buttons = {
		{ "Ask", function() local c = sim.ask(id); app.save(); app.popup({ pic = app.pic(id), title = c.owe, text = how == "love" and "'You only had to ask,' says " .. d.short .. ". You did, though. You both noticed." or d.short .. " does it. She does it well. She doesn't say goodbye before she hangs up.", mood = "coin", buttons = { { "Go on", nil } } }) end }, { "Not now", nil } } })
end
local function call(id)
	local st, d = sim.state(), W.by_id[id]
	local ok, why, how, fits = sim.call_info(id)
	if not ok then return app.msg(why, "bad", "The Call") end
	app.popup({ pic = app.pic(id), title = "The Call", text = why .. "\n\n" .. (fits and "This delivers a commission: " .. D.COMMISSION[d.power][1]:lower() .. "." or "It isn't one of the commissions you still need. You'd get two Grave debts instead.") .. " You can only do this once.", mood = "scene", buttons = {
		{ "Make the Call", function()
			local t = sim.make_call(id); app.save()
			app.popup({ pic = app.pic(id), title = fits and "Delivered" or "It's done", text = t .. "\n\n" .. (how == "love" and "She does it for you. Something in her face closes, quite gently, like a door in another room." or "'We're even,' says " .. d.short .. ". She's never sounded so far away."), mood = "level", buttons = { { "Go on", function() app.next() end } } })
		end }, { "Not yet", nil } } })
end
S.woman = function(a)
	local st, id = sim.state(), a.id
	local w, d = st.w[id], W.by_id[id]
	ui.background()
	app.photo(app.pic(id), 0, -90, 720, 800, { fy = 0.08, color = w.gone and vmath.vector4(0.4, 0.36, 0.38, 1) or nil }); ui.img(ui.ui_tex("fade"), 0, 430, 720, 283)
	app.back(a.back or "women"); app.help_button()
	ui.text(d.name, 32, 546, 656, { font = F.title, fit = true })
	ui.text(sim.rung_name(id) .. ", " .. sim.age(id) .. " · " .. d.from, 32, 604, 656, { font = F.small, color = C.dim, fit = true })
	ui.text(sim.role(id), 32, 636, 420, { font = F.bold, color = C.gold, fit = true }); app.power(d.power, 552, 636, 30); app.pips(590, 644, w.rung, 5, C[d.power], 15)
	if w.gone then
		ui.text("She's with Mrs Vane now. You'd left her alone too long, or asked for too much.", 40, 720, 640, { color = C.dim, align = "center" })
		ui.button("Her story", 110, 900, 500, 84, function() app.go("story", { id = id }) end, { style = "secondary" }); app.tabbar("women") return
	end
	app.stat("Devotion", w.d, 32, 684, 316, C.love); app.stat("She owes you", w.o, 372, 684, 316, C.gold)
	app.stat("Resentment", w.r, 32, 732, 316, w.r >= 40 and C.bad or C.faint); app.stat("Self-belief", w.b, 372, 732, 316, w.b < 25 and C.bad or C.good)
	-- what's next
	local g = sim.gate(id)
	local y = 786
	local atg = sim.at_gate(id)
	ui.card(24, y, 672, 138, atg and C.card3 or C.card)
	if atg then
		ui.panel("outline", 24, y, 672, 138, C.ember)
		ui.text("She's at a gate", 44, y + 12, 400, { font = F.tiny, color = C.ember }); ui.text(g.t, 44, y + 36, 400, { font = F.head, fit = true })
		ui.text("Needs a " .. D.TIER[w.rung + 1]:lower() .. " " .. D.PNAME[g.need] .. " debt, or bigger", 44, y + 78, 400, { font = F.tiny, color = C.dim }); ui.text(#sim.gate_cards(id) > 0 and "You have one." or "You haven't got one.", 44, y + 104, 400, { font = F.tiny, color = #sim.gate_cards(id) > 0 and C.good or C.warn })
		ui.button("Go to her", 468, y + 30, 208, 80, function() app.go("gate", { id = id }) end)
	elseif g then
		ui.text(sim.turn_due(id) and "Something's coming" or "What's next", 44, y + 12, 620, { font = F.tiny, color = C.faint }); ui.text(g.t, 44, y + 36, 400, { font = F.head, fit = true })
		app.power(g.need, 470, y + 34, 34); ui.text(D.TIER[w.rung + 1] .. " " .. D.PNAME[g.need], 512, y + 40, 168, { font = F.small, fit = true })
		ui.bar(44, y + 86, 632, 14, w.p, 100, C[d.power]); ui.text(math.floor(w.p) .. "% of the way there", 44, y + 106, 632, { font = F.tiny, color = C.dim })
	else
		local ok, why, _, fits = sim.call_info(id)
		ui.text("At the very top", 44, y + 12, 620, { font = F.tiny, color = C.gold }); ui.text(w.called and "She's done what you asked" or "The Call", 44, y + 36, 400, { font = F.head, fit = true })
		ui.text(w.called and "She's nothing left to prove, and nothing left to give you but her company." or why, 44, y + 76, ok and 400 or 632, { font = F.tiny, color = C.dim })
		if ok then ui.button("Make it", 468, y + 30, 208, 80, function() call(id) end) end
	end
	-- what you can do
	y = 938
	local mv = st.moves > 0
	local ok = sim.ask_info(id)
	ui.button("See her", 24, y, 331, 76, function() evening(id) end, { icon = "heart", enabled = true, style = mv and "primary" or "secondary" })
	ui.button("Ask her for something", 365, y, 331, 76, function() ask(id) end, { icon = "handshake", style = (ok and mv) and "primary" or "secondary", font = F.small })
	if w.rung < 5 then ui.button("Smooth something over", 24, y + 86, 331, 64, function() small_favour(id) end, { style = "secondary", font = F.small }) else ui.button("Help her anyway", 24, y + 86, 331, 64, function() small_favour(id) end, { style = "secondary", font = F.small }) end
	ui.button("Her story", 365, y + 86, st.janta and 331 or 160, 64, function() app.go("story", { id = id }) end, { style = "secondary", font = F.small })
	if not st.janta then ui.button("Photos", 535, y + 86, 161, 64, function() app.go("photos", { id = id }) end, { style = "secondary", font = F.small }) end
	app.tabbar("women")
	app.tip("woman", "She has her own life", "She climbs at her own pace. See her, and she'll trust you. Open her gates, and she'll owe you.\n\nOnce she's risen, ask her for something. What she can give you is bigger than anything in town, and it's what the next woman needs.")
end

------------------------------------------------------------------ a gate
S.gate = function(a)
	local st, id = sim.state(), a.id
	local w, d, g = st.w[id], W.by_id[id], sim.gate(id)
	if not g or not sim.at_gate(id) then return S.woman({ id = id }) end
	local n = w.rung + 1
	ui.background()
	app.photo(app.pic(id), 0, -90, 720, 640, { fy = 0.08 }); ui.img(ui.ui_tex("fade"), 0, 300, 720, 253)
	app.back("woman", { id = id }); app.help_button()
	ui.text(d.name, 40, 428, 640, { font = F.small, color = C.gold }); ui.text(g.t, 40, 458, 640, { font = F.title, fit = true })
	local _, th = ui.text(g.s, 40, 526, 640, {})
	local y = math.max(700, 546 + th)
	local function opt(icon, col, title, sub, on, way, cid, pc)
		ui.button("", 24, y, 672, 122, function()
			if not on then if way == "clean" then app.go("debts") end return end
			local out = sim.open_gate(id, way, cid); app.save(); app.go("woman", { id = id }); app.gate_popup(id, out)
		end, { style = "card", name = "gate " .. way })
		ui.icon(icon, 70, y + 61, 48, on and col or C.faint); ui.text(title, 116, y + 14, 440, { font = F.bold, color = on and C.text or C.faint, fit = true })
		ui.text(sub, 116, y + 50, pc and 460 or 560, { font = F.tiny, color = C.dim }); if pc then ui.text(pc .. "%", 580, y + 42, 96, { font = F.head, align = "right", color = pc >= 60 and C.good or C.warn }) end
		y = y + 132
	end
	local cl, cr = sim.gate_cards(id)[1], sim.gate_cards(id, true)[1]
	opt("handshake", C.gold, "Open it cleanly", cl and ("Spend " .. cl.name .. " (" .. app.debt_label(cl):lower() .. "). She'll owe you. She'll believe in herself a little less.") or ("You need a " .. D.TIER[n]:lower() .. " " .. D.PNAME[g.need] .. " debt, or bigger. Tap to see your debts."), cl ~= nil, "clean", cl and cl.id, cl and 92)
	opt("flame", C.ember, "Open it crookedly", cr and ("Spend " .. cr.name .. " (" .. app.debt_label(cr):lower() .. "). She'll owe you more. It'll leave a scar, and people will notice.") or ("Any debt of size " .. math.max(1, n - 1) .. " would do. You haven't got one."), cr ~= nil, "crooked", cr and cr.id, cr and 100)
	opt("star", C.good, "Let her try alone", "Costs nothing. If she wins, it's hers, and she'll believe it. If she fails, she starts again from halfway.", true, "alone", nil, sim.alone_odds(id))
	ui.text("She'll wait a year, and then try it by herself.", 40, y + 4, 640, { font = F.tiny, color = C.faint, align = "center" })
end

------------------------------------------------------------------ her story, her photographs
S.story = function(a)
	local st, id = sim.state(), a.id
	local w, d = st.w[id], W.by_id[id]
	ui.background(); ui.text(d.short .. "'s story", 110, 26, 500, { font = F.title, align = "center", fit = true }); app.back("woman", { id = id })
	local y0 = ui.vscroll_begin("story_" .. id, 0, 112, 720, 1168); local y = y0 + 8
	local function block(t, s, col) local th = ui.text_height(s, 612, F.small); ui.card(32, y, 656, th + 72); ui.text(t, 54, y + 14, 612, { font = F.tiny, color = col or C.faint }); ui.text(s, 54, y + 44, 612, { font = F.small }); y = y + th + 84 end
	block("What she wants", d.want, C.gold)
	if w.talk >= 3 then block("Her secret", d.secret, C.ember) else block("Her secret", "She hasn't told you. Spend evenings with her, and earn it.") end
	for i = 1, w.talk do block("An evening", d.talk[i]) end
	if w.turned then block("The turn", d.turn.s .. "\n\n" .. d.turn.o[w.turned][1] .. ". " .. d.turn.o[w.turned][2], C.love) end
	if #w.log > 0 then
		y = app.section("Year by year", y + 4)
		for _, l in ipairs(w.log) do local th = ui.text_height(l.t, 520, F.small); ui.text("Year " .. l.y, 40, y, 110, { font = F.tiny, color = C.faint }); ui.text(l.t, 156, y - 2, 520, { font = F.small, color = C.dim }); y = y + th + 12 end
	end
	ui.vscroll_end(y - y0 + 40)
end
S.photos = function(a)
	local st, id = sim.state(), a.id
	local w, d = st.w[id], W.by_id[id]
	ui.background(); ui.text(d.short, 110, 26, 500, { font = F.title, align = "center", fit = true }); app.back("woman", { id = id })
	local list, night = { app.pic(id):match("_(%w+)$") }, {}
	for k, u in ipairs(sim.PHOTO) do if app.has_photo(id, u) then list[#list + 1] = u; night[#list] = k end end
	for i, s in ipairs(list) do
		local x, y = 24 + ((i - 1) % 2) * 341, 120 + math.floor((i - 1) / 2) * 372
		if i == 1 or w.nights >= night[i] then
			app.photo(id .. "_" .. s, x, y, 331, 362); ui.hit(x, y, 331, 362, function() app.go("viewer", { id = id, pic = id .. "_" .. s, back = "photos" }) end, "see " .. s)
		else ui.card(x, y, 331, 362); ui.icon("lock", x + 165, y + 150, 56, C.faint); ui.text(i == 2 and "After your first night together" or "After another night together", x + 30, y + 206, 271, { font = F.tiny, color = C.faint, align = "center" }) end
	end
	ui.text("She sends them if she feels like it. She never owes you one.", 40, 1240, 640, { font = F.tiny, color = C.faint, align = "center" })
end
S.viewer = function(a)
	ui.box(-200, -400, 1120, 2080, C.bg)
	app.photo(a.pic, 0, 110, 720, 960, { fy = 0.5 }); ui.hit(0, 110, 720, 960, function() app.go(a.back or "photos", { id = a.id }) end, "photo")
	app.back(a.back or "photos", { id = a.id })
end

------------------------------------------------------------------ the debts
S.debts = function(a)
	local st = sim.state()
	S.pick = S.pick or {}
	for i = #S.pick, 1, -1 do if not sim.card(S.pick[i]) then table.remove(S.pick, i) end end
	ui.background(); app.header()
	ui.text(a.stake and "Stake which one?" or "What you're owed", 24, 142, 480, { font = F.head, fit = true })
	if a.stake then ui.button("Never mind", 520, 138, 176, 46, function() app.go("debts") end, { style = "secondary", font = F.tiny }) else app.help_button(640, 136) end
	local cs = {}
	for _, c in ipairs(st.cards) do cs[#cs + 1] = c end
	local ord = {}; for i, p in ipairs(D.POWERS) do ord[p] = i end
	table.sort(cs, function(x, y) if x.power ~= y.power then return ord[x.power] < ord[y.power] end if x.tier ~= y.tier then return x.tier > y.tier end return x.id < y.id end)
	if #cs == 0 then ui.text("Nobody owes you anything. It's a clean, horrible feeling.", 60, 520, 600, { align = "center", color = C.dim }); ui.button("Go into town", 160, 640, 400, 84, function() app.go("town") end) end
	local two = #S.pick == 2 and not a.stake
	local bottom = (#S.pick > 0 and not a.stake) and 1010 or 1166
	local y0 = ui.scroll_begin("debts", 24, 194, 672, bottom - 194)
	local y = y0
	for _, c in ipairs(cs) do
		local on = false; for _, p in ipairs(S.pick) do if p == c.id then on = true end end
		ui.card(24, y, 672, 104, on and C.card3 or C.card); if on then ui.panel("outline", 24, y, 672, 104, C.ember) end
		app.power(c.power, 42, y + 28, 48)
		ui.text(c.name, 108, y + 12, 380, { font = F.bold, fit = true }); ui.text(c.owe, 108, y + 46, 400, { font = F.tiny, color = C.dim })
		app.pips(580, y + 20, c.tier, 5, C[c.power], 14); ui.text(D.TIER[c.tier] .. " " .. D.PNAME[c.power], 508, y + 44, 172, { font = F.tiny, align = "right", fit = true }); ui.text(P.TIE[c.tie] or "", 508, y + 70, 172, { font = F.tiny, color = c.tie == "afraid" and C.warn or C.faint, align = "right", fit = true })
		ui.hit(24, y, 672, 104, function()
			if a.stake then
				if c.tier >= 5 then return app.msg("You can't win anything bigger than Grave.", "bad", "The game") end
				return app.popup({ title = "Stake it?", text = c.name .. ", " .. app.debt_label(c):lower() .. ". Win (" .. sim.stake_odds() .. "%) and it's a size bigger. Lose and it's gone.", buttons = { { "Deal", function()
					local win = sim.vice_cards(c.id); app.save(); app.go("home")
					app.msg(win and "You turn over the card that you need. You always know which it is. You're never quite sure that it'll come." or "A man in a paper hat beats you with a pair of fours. He'll never know what he's won.", win and "coin" or "bad", win and "It comes back bigger" or "Gone")
				end }, { "Walk away", nil } } })
			end
			if on then for i = #S.pick, 1, -1 do if S.pick[i] == c.id then table.remove(S.pick, i) end end else if #S.pick >= 2 then table.remove(S.pick, 1) end; S.pick[#S.pick + 1] = c.id end
			app.refresh()
		end, "card " .. c.id)
		y = y + 112
	end
	ui.scroll_end(y - y0)
	if #S.pick > 0 and not a.stake then
		ui.card(24, 1018, 672, 144, C.card2)
		local c1, c2 = sim.card(S.pick[1]), sim.card(S.pick[2])
		if two then
			local f, t = sim.can_fold(c1, c2), sim.can_trade(c1, c2)
			ui.text(f and "Tie these two together: one " .. D.TIER[c1.tier + 1] .. " debt." or (t and "Trade these two: one " .. D.TIER[c1.tier] .. " debt of any power." or ((c1.power == c2.power and c1.tier == c2.tier) and "Great and Grave debts can't be made. Ask a woman who's risen." or "Pick two of the same size.")), 44, 1030, 632, { font = F.small, color = C.dim, fit = true })
			ui.button("Tie together", 44, 1072, 306, 76, function() local c = sim.fold(c1.id, c2.id); S.pick = {}; app.save(); ui.sfx("cash"); app.msg("You're owed a " .. app.debt_label(c):lower() .. ".", "coin", "Tied together") end, { enabled = f, font = F.small })
			ui.button("Trade", 370, 1072, 306, 76, function()
				local b = {}
				for _, p in ipairs(D.POWERS) do b[#b + 1] = { D.PNAME[p], function() sim.trade(c1.id, c2.id, p); S.pick = {}; app.save(); ui.sfx("cash"); app.refresh() end, icon = D.PICON[p], style = "secondary" } end
				app.popup({ title = "For what?", text = "Two debts, for one of the same size, with whatever power you need.", cols = 2, buttons = b })
			end, { enabled = t, font = F.small, style = "secondary" })
		else
			ui.text("Pick another to tie or trade, or:", 44, 1030, 632, { font = F.small, color = C.dim })
			ui.button("Trip up Mrs Vane", 44, 1072, 306, 76, function() local v = sim.trip_vane(c1.id); S.pick = {}; app.save(); app.msg("Something small goes wrong for Mrs Vane. She knows it's you. She sends a card. She's set back by " .. v .. " points.", "good", "An accident") end, { enabled = c1.tier >= 2 and not st.tripped, font = F.small })
			ui.button("Put it down", 370, 1072, 306, 76, function() S.pick = {}; app.refresh() end, { style = "secondary", font = F.small })
		end
	end
	app.tabbar("debts")
end

------------------------------------------------------------------ dinner for three
S.table = function(a)
	local st = sim.state()
	ui.background(); ui.text("Dinner for three", 110, 26, 500, { font = F.title, align = "center" }); app.back("home")
	ui.text("Pick two. They'll push each other on.", 40, 110, 640, { font = F.small, color = C.dim, align = "center" })
	local l = sim.living()
	for i, id in ipairs(l) do
		local x, y = 24 + ((i - 1) % 2) * 341, 160 + math.floor((i - 1) / 2) * 312
		local on = a.sel[1] == id or a.sel[2] == id
		app.photo(app.pic(id), x, y, 331, 300, { fy = 0.12 }); ui.img(ui.ui_tex("fade"), x, y + 180, 331, 120); ui.text(W.by_id[id].name, x + 12, y + 256, 307, { font = F.bold, fit = true })
		if on then ui.panel("outline", x - 2, y - 2, 335, 304, C.ember) end
		ui.hit(x, y, 331, 300, function()
			local s = {}; for _, v in ipairs(a.sel) do if v ~= id then s[#s + 1] = v end end
			if not on then s[#s + 1] = id end; if #s > 2 then table.remove(s, 1) end
			app.go("table", { sel = s })
		end, "t " .. id)
	end
	ui.button("Book the table", 110, 1120, 500, 90, function()
		local x, y = W.by_id[a.sel[1]].short, W.by_id[a.sel[2]].short
		sim.vice_table(a.sel[1], a.sel[2]); app.save(); app.go("home")
		app.msg("By the main course " .. x .. " and " .. y .. " have stopped talking to you altogether. By the coffee they've each had a better idea than any of yours. You pay. Somebody does.", "good", "Dinner for three")
	end, { enabled = #a.sel == 2 })
end

------------------------------------------------------------------ the wager
S.wager = function()
	local st = sim.state()
	ui.background()
	app.photo("vane_p", 0, 131, 720, 330, { fy = 0.1 }); ui.img(ui.ui_tex("fade"), 0, 260, 720, 204)
	app.header(); app.help_button(640, 146)
	ui.text("Mrs Vane", 32, 366, 400, { font = F.title }); ui.text(st.vane.done .. " of 3 delivered", 32, 424, 400, { font = F.small, color = C.dim })
	for i = 1, 3 do ui.bar(32 + (i - 1) * 222, 468, 212, 16, math.max(0, math.min(100, st.vane.prog - (i - 1) * 100)), 100, C.bad) end
	local rate = sim.vane_rate()
	local left = math.max(0, math.ceil((300 - st.vane.prog) / rate / 4))
	ui.text(st.vane.done >= 3 and "She's finished." or "At this rate she'll finish in about " .. left .. (left == 1 and " year." or " years.") .. " Trip her up with a debt.", 32, 494, 656, { font = F.tiny, color = C.dim })
	if st.vane.poach then ui.text("She's courting " .. W.by_id[st.vane.poach.id].short .. ". Bring her resentment down.", 32, 520, 656, { font = F.tiny, color = C.warn }) end
	local y = app.section("Your three commissions", 556)
	for _, c in ipairs(st.commissions) do
		ui.card(24, y, 672, 152, c.by and C.card3 or C.card); app.power(c.power, 44, y + 22, 52)
		ui.text(D.COMMISSION[c.power][1], 116, y + 14, 560, { font = F.head, fit = true })
		if c.by then ui.text("Delivered by " .. W.by_id[c.by].name .. ".", 116, y + 56, 400, { font = F.small, color = C.good, fit = true }); app.face(app.pic(c.by), 590, y + 52, 86, { bg = C.card3 })
		else
			local x, any, n = 116, false, 0
			for _, id in ipairs(st.picked) do if W.by_id[id].power == c.power then n = n + 1 end end
			local step, fs, ps = math.min(230, 564 / math.max(1, n)), n > 3 and 44 or 76, n > 3 and 8 or 13
			for _, id in ipairs(st.picked) do
				if W.by_id[id].power == c.power then
					any = true; local w = st.w[id]
					app.face(app.pic(id), x, y + 56, fs, { bg = C.card }); ui.text(W.by_id[id].short, x + fs + 6, y + 60, step - fs - 10, { font = F.tiny, fit = true }); app.pips(x + fs + 6, y + 90, w.rung, 5, C[c.power], ps)
					if w.gone or w.called then ui.text(w.gone and "gone" or "called", x + fs + 6, y + 110, step - fs - 10, { font = F.tiny, color = C.faint }) end
					ui.hit(x, y + 52, step - 6, 90, function() app.go("woman", { id = id, back = "wager" }) end, "cw " .. id); x = x + step
				end
			end
			if not any then ui.text("You've backed nobody who can deliver this.", 116, y + 60, 560, { font = F.small, color = C.bad }) end
		end
		y = y + 162
	end
	ui.text(st.endless and "The wager's over. You're playing on." or "It ends at the close of year " .. sim.TURNS / 4 .. ".", 32, y + 4, 656, { font = F.small, color = C.faint, align = "center" })
	app.tabbar("wager")
end

------------------------------------------------------------------ you
S.me = function()
	local st = sim.state()
	local d = st.devil
	ui.background(); app.back("home"); app.help_button()
	app.devil(d, 190, 20, 340)
	ui.text(d.name, 40, 396, 640, { font = F.title, align = "center", fit = true })
	local t = sim.idx(D.TEMPER, d.temper); local v = {}
	for _, x in ipairs(D.VICES) do if sim.has_vice(x.id) then v[#v + 1] = x.name:lower() end end
	ui.text(t.name .. " · " .. table.concat(v, ", "), 40, 456, 640, { font = F.small, color = C.gold, align = "center", fit = true })
	ui.text(t.r, 50, 488, 620, { font = F.tiny, color = C.dim, align = "center" })
	local y = app.section("What you're wearing (once a season)", 552)
	for i, c in ipairs(D.CLOTHES) do
		local x = 32 + ((i - 1) % 3) * 222
		ui.button(c.name, x, y + math.floor((i - 1) / 3) * 62, 212, 54, function() if c.id ~= d.clothes then d.clothes = c.id; st.dressed = st.turn; app.save(); app.refresh() end end, { style = "card", selected = d.clothes == c.id, font = F.tiny, enabled = d.clothes == c.id or st.dressed ~= st.turn })
	end
	y = y + 128; ui.text(sim.idx(D.CLOTHES, d.clothes).r .. " · " .. sim.idx(D.TELLS, d.tell).name .. ": " .. sim.idx(D.TELLS, d.tell).t, 32, y, 656, { font = F.tiny, color = C.dim, fit = true }); y = y + 32
	for i, c in ipairs(D.HATS) do ui.button(c.name, 32 + (i - 1) * 166, y, 158, 50, function() d.hat = c.id; app.save(); app.refresh() end, { style = "card", selected = d.hat == c.id, font = F.tiny }) end
	y = y + 64
	local h = sim.idx(D.HOMES, d.home)
	ui.cover(ui.bg_tex(h.id), 32, y, 323, 170); ui.img(ui.ui_tex("fade"), 32, y + 60, 323, 110); ui.text(h.name, 44, y + 128, 300, { font = F.bold, fit = true })
	if d.companion then local c = sim.idx(D.COMPANIONS, d.companion); ui.card(365, y, 323, 170); app.face(app.pic(c.id), 377, y + 14, 84); ui.text(c.name, 472, y + 18, 206, { font = F.bold, fit = true }); ui.text(st.home_knows and "She knows. She's stayed." or c.who, 472, y + 54, 206, { font = F.tiny, color = C.dim }); app.stat("How she feels about you", st.home_love, 381, y + 112, 292, C.love)
	else ui.card(365, y, 323, 170); ui.text("There's nobody at home.", 385, y + 70, 283, { font = F.small, color = C.faint, align = "center" }) end
	y = y + 184
	ui.text(h.r, 32, y, 656, { font = F.tiny, color = C.dim, fit = true }); y = y + 30
	ui.text(st.stats.jobs .. " helped · " .. st.stats.gates .. " gates · " .. st.stats.asks .. " asked · " .. st.stats.calls .. " Calls" .. (#st.children > 0 and " · " .. #st.children .. (#st.children == 1 and " daughter" or " daughters") or ""), 32, y, 656, { font = F.small, color = C.dim, align = "center" })
	y = 1166
	ui.button("Use my photo", 32, y, 323, 76, function() app.upload() end, { style = "secondary", font = F.small }); ui.button("Settings", 365, y, 323, 76, function() app.go("settings", { back = "me" }) end, { style = "secondary", font = F.small })
end
