local ui = require("game.ui")
local sim = require("game.sim")
local story = require("game.story")
local BIOS = require("game.bios")
local talk = require("game.talk")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens

local function S() return sim.state() end
local TONE_COL = {
	kind = vmath.vector4(0.2, 0.45, 0.2, 1), witty = vmath.vector4(0.2, 0.3, 0.6, 1), bold = vmath.vector4(0.6, 0.15, 0.1, 1),
	flattering = vmath.vector4(0.55, 0.35, 0.05, 1), sincere = vmath.vector4(0.4, 0.2, 0.5, 1),
}
local VERDICT_COL = { love = C.love, like = C.good, meh = C.dim, hate = C.bad }

local function status_text(n)
	local s = n.status
	if n.rival then s = s .. ", rival" end
	if n.grudge then s = s .. ", holds a grudge" end
	return s
end

------------------------------------------------------------------------------
-- TALK
------------------------------------------------------------------------------
SC.talk = function(a)
	local st = S()
	local n = sim.npc(a.id)
	if not st.visit or st.visit.loc ~= a.loc then app.go("map") return end
	local loc = app.loc_def(a.loc)
	ui.background(app.loc_bg(loc), 0.45)
	if not a.c then
		st.visit.talked[n.id] = true
		if (n.status == "lover" or n.status == "spouse") and not a.chat then
			-- your partners skip the small talk: straight to what you came for
			a.c = { quick = true }
			a.phase = "actions"
			if n.talk_week ~= st.week then sim.add_affection(n, 2); n.trust = math.min(100, n.trust + 1); sim.gain_xp(2) end
			n.talk_week = st.week; n.seen_week = st.week
			a.greet = sim.pick({ n.first .. " brightens the moment you walk in.", n.first .. " slips a hand into yours.",
				"\"There you are.\" " .. n.first .. " smiles.", n.first .. " pulls you close for a moment." })
		else
			a.c = talk.start(n)
			a.phase = "open"
		end
		local lines = story.on_talk(n)
		for _, l in ipairs(sim.request_progress(n)) do table.insert(lines, l) end
		if #lines > 0 then
			app.save()
			app.popup({ title = n.first, portrait = n.p, text = table.concat(lines, "\n\n"), mood = "info", buttons = { { "Continue" } } })
		end
	end
	local c = a.c
	-- portrait & name
	local pn = ui.portrait(n.p, 210, 40, 300)
	if a.react_verdict == "hate" then ui.squash(pn) elseif a.react_verdict then ui.pop(pn, 1.06) end
	ui.panel("dark", 120, 352, 480, 74)
	ui.text(sim.full_name(n), 120, 358, 480, { fit = true, font = F.head, align = "center", color = C.gold })
	ui.text(n.prof .. "  -  " .. status_text(n), 120, 394, 480, { fit = true, font = F.small, align = "center", color = C.dim })
	ui.bar(120, 432, 480, 24, math.max(0, n.affection), 100, C.love)
	local by = 480
	if a.phase == "open" then
		local th = ui.text_height(c.open, 600, F.body)
		ui.panel("parchment", 40, by, 640, th + 60)
		ui.ink("\"" .. c.open .. "\"", 60, by + 30, 600, { font = F.body })
		local y = by + th + 90
		for i, ch in ipairs(c.choices) do
			local known = n.known[ch.tone]
			local hint = known and ("  (" .. known .. "s this)") or ""
			if known == "meh" then hint = "" end
			local label = D.TONE_NAMES[ch.tone] .. hint
			local h = ui.text_height(ch.line, 560, F.small) + 64
			ui.button("", 40, y, 640, h, function()
				local react, delta, verdict = talk.answer(c, i)
				a.react, a.delta, a.react_verdict = react, delta, verdict
				a.phase = "react"
				app.save()
				app.refresh()
				ui.float((delta >= 0 and "+" or "") .. delta, 360, 300, VERDICT_COL[verdict])
				if verdict == "love" then ui.sfx("love"); ui.burst(360, 190, C.love, 14) elseif verdict == "hate" then ui.sfx("bad"); ui.shake(8) end
			end, { style = "parchment" })
			ui.ink(label, 64, y + 14, 590, { font = F.bold, color = TONE_COL[ch.tone] })
			ui.ink(ch.line, 64, y + 46, 590, { font = F.small })
			y = y + h + 14
		end
	elseif a.phase == "react" then
		local th = ui.text_height(a.react, 600, F.body)
		ui.panel("parchment", 40, by, 640, th + 60)
		ui.ink(a.react, 60, by + 30, 600)
		ui.button("Continue", 170, by + th + 100, 380, 90, function()
			a.react_verdict = nil
			if talk.next_round(c) then a.phase = "open"
			else
				local secret = talk.finish(c)
				a.phase = "actions"
				a.req = sim.maybe_request(n)
				if secret then app.msg(secret, "info", "A confidence") end
			end
			app.save()
			app.refresh()
		end, { font = F.head })
	else
		-- actions after the conversation
		local y = by
		ui.panel("dark", 40, y, 640, 60)
		ui.text(a.greet or talk.known_text(n), 60, y + 14, 600, { font = F.small, color = a.greet and C.love or C.dim })
		y = y + 80
		local function btn(label, fn, en)
			ui.button(label, 40 + ((a._col or 0) * 330), y, 310, 84, fn, { enabled = en ~= false, font = F.small })
			a._col = ((a._col or 0) + 1) % 2
			if a._col == 0 then y = y + 98 end
		end
		a._col = 0
		if n.request and not n.request.accepted then
			btn("Hear their request", function()
				app.popup({ title = n.first .. " asks a favour", portrait = n.p, text = "\"" .. n.request.text .. "\"", buttons = {
					{ "I'll do it", function()
						local t, ok = sim.accept_request(n)
						app.save()
						app.msg(t, ok and "good" or "bad", n.first, function() app.refresh() end)
					end },
					{ "Not now", function() sim.decline_request(n); app.save(); app.refresh() end } } })
			end)
		end
		btn("Give a gift", function() app.go("gift", { id = n.id, back = a }) end, #st.inventory.gifts > 0 and not st.visit.acted[n.id .. "gift"])
		for _, o in ipairs(sim.romance_options(n)) do
			local done = st.visit.acted[n.id .. o.id]
			btn(o.label, function()
				if o.id == "move" then
					local btns = {}
					for _, c in ipairs({ "vale", "east", "capital" }) do
						if c ~= n.city and sim.has_home(c) then
							table.insert(btns, { "To " .. sim.city_name(c), function()
								if st.visit then st.visit.acted[n.id .. o.id] = true end
								local text, mood = sim.realm.ask_move(n, c)
								app.save()
								app.msg(text, mood, n.first, function() app.refresh() end)
							end })
						end
					end
					table.insert(btns, { "Never mind" })
					local pct = math.floor(sim.realm.move_chance(n, "vale") * 100)
					app.popup({ title = "Come and live with me", portrait = n.p, text = "Ask " .. n.first .. " to leave " .. sim.city_name(n.city) ..
						" and live in one of your houses. She may say no.\n\n(Chance she agrees: about " .. pct .. "%)", buttons = btns })
					return
				end
				st.visit.acted[n.id .. o.id] = true
				local text, mood, scene = sim.romance(n, o.id)
				app.save()
				app.msg(text, mood, n.first, function() if app.after_event_check then app.after_event_check() else app.refresh() end end, scene)
			end, o.enabled and not done)
		end
		if a.c.quick then btn("Talk a while", function() app.go("talk", { id = n.id, loc = a.loc, chat = true }) end) end
		btn("Profile", function() app.go("profile", { id = n.id, back = { name = "talk", args = a } }) end)
		if a._col == 1 then y = y + 98 end
		ui.button("Goodbye", 170, math.max(y + 10, 1110), 380, 90, function() app.go("location", { loc = a.loc }) end, { font = F.head })
	end
	app.show_toasts()
end

SC.gift = function(a)
	local st = S()
	if not st.visit then app.go("map") return end
	local n = sim.npc(a.id)
	ui.background("loc_market", 0.5)
	app.header("A gift for " .. n.first, function() app.go("talk", a.back) end)
	local counts, order = {}, {}
	for i, g in ipairs(st.inventory.gifts) do
		if not counts[g] then counts[g] = { n = 0, idx = i }; table.insert(order, g) end
		counts[g].n = counts[g].n + 1
	end
	local y = 170
	for _, g in ipairs(order) do
		local known = n.known_gift and n.known_gift[g]
		local hint = known and ("  - they " .. (known == "ok" and "don't mind it" or (known .. " it"))) or ""
		ui.button("           " .. D.GIFT_BY_ID[g].name .. " x" .. counts[g].n .. hint, 60, y, 600, 86, function()
			st.visit.acted[n.id .. "gift"] = true
			local text, mood = sim.give_gift(n, counts[g].idx)
			app.save()
			app.msg(text, mood, n.first, function() app.go("talk", a.back) end)
		end, { align = "left", font = F.small })
		ui.item_icon("g_" .. g, 70, y + 8, 70)
		y = y + 100
	end
end

------------------------------------------------------------------------------
-- PROFILE
------------------------------------------------------------------------------
SC.profile = function(a)
	local st = S()
	local n = sim.npc(a.id)
	ui.background("loc_home", 0.6)
	local back = a.back or { name = "people", args = { tab = "all", page = 1 } }
	app.header(n.first .. " " .. n.house, function() app.go(back.name, back.args) end)
	ui.portrait(n.p, 30, 150, 230)
	local x = 290
	ui.text(n.prof, x, 150, 410, { fit = true, font = F.bold, color = C.gold })
	ui.text(D.RACE_BY_ID[n.race].name .. ", " .. n.age .. " - " .. (n.sex == "m" and "man" or "woman"), x, 186, 400, { font = F.small })
	ui.text("Status: " .. status_text(n), x, 218, 400, { font = F.small })
	ui.text("Temperament: " .. n.temperament, x, 250, 400, { font = F.small, color = C.dim })
	ui.text("Values: " .. n.value, x, 280, 400, { font = F.small, color = C.dim })
	ui.text(n.trust >= 30 and ("Drawn to: " .. n.desire) or "Drawn to: ? (trust 30)", x, 310, 400, { font = F.small, color = C.dim })
	ui.text(sim.compatible(n) and ("Courtship potential: " .. sim.potential(n)) or "Not attracted to you", x, 342, 400, { font = F.small, color = C.love })
	local y = 410
	ui.bar(30, y, 320, 34, math.max(0, n.affection), 100, C.good, "Affection " .. n.affection)
	ui.bar(370, y, 320, 34, n.attraction, 100, C.love, "Attraction " .. n.attraction)
	ui.bar(30, y + 44, 320, 34, n.trust, 100, C.info, "Trust " .. n.trust)
	ui.bar(370, y + 44, 320, 34, n.respect, 100, C.coin, "Respect " .. n.respect)
	y = y + 100
	local lines = {}
	local bio = BIOS.bio(n)
	if bio then table.insert(lines, bio) end
	table.insert(lines, talk.known_text(n))
	if n.known_gift then
		local g = {}
		for k, v in pairs(n.known_gift) do table.insert(g, D.GIFT_BY_ID[k].name:lower() .. " (" .. (v == "ok" and "fine" or v) .. ")") end
		if #g > 0 then table.insert(lines, "Gifts: " .. table.concat(g, ", ") .. ".") end
	end
	if n.partner then
		local o = sim.npc(n.partner)
		if o then table.insert(lines, (n.married and "Married to " or "Courting ") .. sim.full_name(o) .. ".") end
	elseif n.status == "spouse" then table.insert(lines, "Married to you.") end
	local kids = {}
	for _, cid in ipairs(n.children) do local c = sim.npc(cid) if c then table.insert(kids, c.first) end end
	if #kids > 0 then table.insert(lines, "Children: " .. table.concat(kids, ", ") .. ".") end
	if n.pregnant then table.insert(lines, "Expecting a child.") end
	if n.heir then table.insert(lines, "An heir - their family expects a political match.") end
	if n.secret_known then table.insert(lines, "Secret: they " .. n.secret .. ".") end
	if n.request and n.request.accepted then table.insert(lines, "Your promise: " .. n.request.text) end
	local where = {}
	if n.sched then
		local city = n.city or "vale"
		for i, l in ipairs(n.sched) do
			local r = sim.cities.remap(city, l, i, n.id)
			local def = r and sim.cities.loc_def(city, r)
			table.insert(where, D.SLOTS[i]:sub(1, 3) .. ": " .. ((l == "home" or not def) and "at home" or def.name))
		end
		local vl = sim.visitors.profile_line(n)
		if vl then table.insert(lines, vl .. (n.city ~= "away" and (" Usually: " .. table.concat(where, ", ")) or ""))
		else table.insert(lines, "Lives in " .. sim.city_name(city) .. (n.concubine and " (your concubine)" or "") .. ". Usually: " .. table.concat(where, ", ")) end
	end
	-- their story first, then what you know: scrolls if it runs long
	ui.panel("parchment", 24, y, 672, 1250 - y)
	local body = table.concat(lines, "\n\n")
	local sy = ui.scroll_begin("profile_" .. n.id, 30, y + 20, 660, 1250 - y - 40)
	ui.ink(body, 54, sy + 10, 612, { font = F.small })
	ui.scroll_end(ui.text_height(body, 612, F.small) + 30)
end

------------------------------------------------------------------------------
-- PEOPLE LIST
------------------------------------------------------------------------------
-- the great houses: royals, ducal families, elven royals and the court
SC.court = function(a)
	a.page = a.page or 1
	local st = S()
	ui.background("throne_room", 0.55)
	app.header("Court", function() app.go("map") end)
	ui.icon("i_crown", 44, 160, 34, C.gold)
	ui.text("Royal favour " .. (st.favour or 0) .. " / 100", 70, 142, 400, { font = F.bold, color = C.gold })
	-- flatten the groups into rows (headers + people)
	local rows = {}
	for _, g in ipairs(D.COURT_GROUPS) do
		local members = {}
		for _, n in ipairs(st.npcs) do
			if n.alive and sim.is_adult(n) then
				local grp = n.group or ((n.rank >= 4 and not n.east) and "nobility" or nil)
				if grp == g.id then table.insert(members, n) end
			end
		end
		if #members > 0 then
			table.sort(members, function(x, y) if x.rank ~= y.rank then return x.rank > y.rank end return x.id < y.id end)
			table.insert(rows, { head = g.name })
			for _, n in ipairs(members) do table.insert(rows, { n = n }) end
		end
	end
	if #rows == 0 then ui.text("No great houses yet.", 40, 220, 640, { color = C.dim }) return end
	-- never leave a house name alone at the foot of a page
	local per = 9
	local i = per
	while i < #rows do
		if rows[i].head then table.insert(rows, i, { pad = true }) end
		i = i + per
	end
	local pages = math.max(1, math.ceil(#rows / per))
	local page = math.min(a.page, pages)
	local y = 200
	for i = (page - 1) * per + 1, math.min(#rows, page * per) do
		local r = rows[i]
		if r.pad then
		elseif r.head then
			ui.text(r.head, 30, y + 14, 660, { font = F.bold, color = C.gold })
			y = y + 60
		else
			local n = r.n
			ui.button("", 24, y, 672, 100, function()
				if n.met then app.go("profile", { id = n.id, back = { name = "court", args = { page = page } } })
				else app.msg(n.first .. " " .. n.house .. ", " .. n.prof:lower() .. ". You have not been introduced yet." ..
					(n.east and " Seek them in the Eastmarch." or " Seek them at court in Thornmere."), "info", "Not yet met") end
			end, { style = "parchment" })
			local pnode = ui.portrait(n.p, 40, y + 10, 80)
			ui.ink(sim.full_name(n), 140, y + 10, 420, { fit = true, font = F.bold })
			ui.ink(n.prof .. (n.met and (" - " .. status_text(n)) or " - not yet met"), 140, y + 50, 440, { fit = true, font = F.small, color = C.ink2 })
			if n.met then
				ui.ink(tostring(n.affection), 590, y + 26, 90, { font = F.head, align = "right", color = n.affection >= 0 and vmath.vector4(0.15, 0.4, 0.1, 1) or vmath.vector4(0.55, 0.12, 0.08, 1) })
			end
			y = y + 108
		end
	end
	if pages > 1 then
		ui.button("<", 24, 1140, 140, 90, function() app.go("court", { page = math.max(1, page - 1) }) end, { enabled = page > 1 })
		ui.text("Page " .. page .. " / " .. pages, 180, 1166, 360, { align = "center" })
		ui.button(">", 556, 1140, 140, 90, function() app.go("court", { page = math.min(pages, page + 1) }) end, { enabled = page < pages })
	end
end

SC.people = function(a)
	a.tab = a.tab or "all"; a.page = a.page or 1
	ui.background("loc_tavern", 0.6)
	app.header("People", function() app.go("map") end)
	local tabs = { { "all", "Known" }, { "close", "Close" }, { "partners", "Partners" } }
	for i, t in ipairs(tabs) do
		ui.button(t[2], 24 + (i - 1) * 228, 140, 216, 70, function() app.go("people", { tab = t[1], page = 1 }) end, { selected = a.tab == t[1], font = F.small })
	end
	local list = sim.known_people(a.tab)
	local per = 7
	local pages = math.max(1, math.ceil(#list / per))
	local page = math.min(a.page, pages)
	if #list == 0 then ui.text("No one yet. Visit places to meet people.", 40, 260, 640, { color = C.dim }) end
	for i = 1, per do
		local n = list[(page - 1) * per + i]
		if not n then break end
		local y = 228 + (i - 1) * 122
		ui.button("", 24, y, 672, 110, function() app.go("profile", { id = n.id, back = { name = "people", args = a } }) end, { style = "parchment" })
		ui.portrait(n.p, 40, y + 12, 86)
		ui.ink(sim.full_name(n), 146, y + 14, 400, { fit = true, font = F.bold })
		ui.ink(n.prof .. " - " .. (sim.visitors.away(n) and ("gone home to " .. n.visitor) or status_text(n)), 146, y + 54, 440, { fit = true, font = F.small, color = C.ink2 })
		ui.ink(tostring(n.affection), 590, y + 30, 90, { font = F.head, align = "right", color = n.affection >= 0 and vmath.vector4(0.15, 0.4, 0.1, 1) or vmath.vector4(0.55, 0.12, 0.08, 1) })
	end
	if pages > 1 then
		ui.button("<", 24, 1100, 140, 90, function() app.go("people", { tab = a.tab, page = math.max(1, page - 1) }) end, { enabled = page > 1 })
		ui.text("Page " .. page .. " / " .. pages, 180, 1126, 360, { align = "center" })
		ui.button(">", 556, 1100, 140, 90, function() app.go("people", { tab = a.tab, page = page + 1 }) end, { enabled = page < pages })
	end
end

SC.household = function(a)
	local st = S()
	ui.background(app.on_east() and (sim.province.active() and sim.province.stage("keep") >= 3 and "loc_keep_done" or "loc_keep_ruin") or "loc_home", 0.5)
	app.header("Household", function() if a.back == "location" then app.go("location", { loc = st.here }) else app.go("map") end end)
	local y = ui.scroll_begin("household", 0, 150, 720, 1080) + 10
	local top = y
	local function row(n, sub, call)
		ui.button("", 30, y, 660, 104, function() if n.met then app.go("profile", { id = n.id, back = { name = "household", args = a } }) end end, { style = "parchment" })
		if n.p then ui.portrait(n.p, 46, y + 10, 84) end
		ui.ink(sim.full_name(n), 150, y + 14, call and 360 or 520, { fit = true, font = F.bold })
		ui.ink(sub, 150, y + 54, call and 360 or 520, { fit = true, font = F.small, color = C.ink2 })
		if call then
			local here = sim.is_called(n)
			ui.button(here and "Expected" or "Call home", 520, y + 18, 156, 68, function()
				local text, mood = sim.call_home(n)
				app.save()
				app.msg(text, mood, n.first, function() app.refresh() end)
			end, { enabled = not here, font = F.small })
		end
		y = y + 116
	end
	local any = false
	for _, n in ipairs(sim.partners()) do
		any = true
		row(n, (n.status == "spouse" and "Spouse" or "Lover") .. (n.partner and " - an affair" or "") .. (n.pregnant and " - expecting" or ""), true)
	end
	if st.player.pregnant then
		local o = sim.npc(st.player.pregnant.with)
		ui.text("You are expecting a child with " .. (o and o.first or "?") .. ".", 40, y + 10, 640, { color = C.love }); y = y + 60
	end
	-- the children have their own page now: one line here
	local kids = #st.player_children
	if kids > 0 then
		any = true
		ui.button("Your children (" .. kids .. ")", 30, y, 660, 90, function() app.go("family", { back = { name = "household", args = a } }) end, { font = F.bold })
		y = y + 104
	end
	if not any then
		ui.panel("dark", 30, y, 660, 120)
		ui.text("Your cottage is quiet. For now.", 30, y + 40, 660, { align = "center", color = C.dim })
		y = y + 130
	end
	ui.scroll_end(y - top)
end

------------------------------------------------------------------------------
-- FAMILY: every child you have, how old, who their mother is, what they're doing
------------------------------------------------------------------------------
SC.family = function(a)
	local st = S()
	ui.background(app.on_east() and "loc_keep_done" or "loc_home", 0.55)
	app.header("Your children", function()
		local b = a.back
		if b then app.go(b.name, b.args) else app.go("map") end
	end)
	local kids = sim.children_summary()
	local heir = sim.heir()
	ui.panel("dark", 24, 146, 672, 96)
	ui.text(kids.total .. (kids.total == 1 and " child: " or " children: ") .. kids.sons .. (kids.sons == 1 and " son, " or " sons, ") .. kids.daughters ..
		(kids.daughters == 1 and " daughter" or " daughters") .. (kids.grown > 0 and (", " .. kids.grown .. " grown") or ""), 44, 158, 632, { font = F.small })
	ui.text(heir and ("Your heir: " .. heir.first .. ", " .. heir.age) or "No heir yet: the eldest child of 18 or more inherits.", 44, 196, 632,
		{ font = F.small, color = heir and C.gold or C.dim })
	if kids.total == 0 then
		ui.text("No children yet.", 40, 400, 640, { align = "center", color = C.dim })
		return
	end
	local y = ui.scroll_begin("family", 0, 256, 720, 980) + 6
	local top = y
	for _, c in ipairs(sim.children_sorted()) do
		local mom = sim.child_mother(c)
		local tag, tagc = sim.child_tag(c, heir)
		ui.panel("parchment", 24, y, 672, 150)
		ui.portrait(sim.child_portrait(c), 40, y + 14, 96)
		ui.ink(c.first .. " " .. c.house, 152, y + 12, 400, { font = F.bold })
		ui.ink(c.age .. (c.sex == "m" and " - son" or " - daughter"), 520, y + 16, 160, { font = F.small, align = "right", color = C.ink2 })
		ui.ink((mom and mom.sex == "m" and "Father: " or "Mother: ") .. (mom and sim.full_name(mom) or "unknown") .. (mom and not mom.alive and " (died)" or ""), 152, y + 50, 528, { font = F.small, color = C.ink2 })
		ui.ink(sim.child_story(c), 152, y + 82, 528, { font = F.small })
		if tag then ui.ink(tag, 152, y + 114, 528, { font = F.small, color = tagc }) end
		y = y + 162
	end
	ui.scroll_end(y - top)
end

------------------------------------------------------------------------------
-- JOURNAL
------------------------------------------------------------------------------
SC.journal = function()
	local st = S()
	ui.background("loc_chapel", 0.6)
	app.header("Journal", function() app.go("map") end)
	ui.panel("parchment", 24, 150, 672, 1090)
	local y = 184
	local function head(t) ui.ink(t, 56, y, 608, { font = F.head, color = vmath.vector4(0.45, 0.2, 0.05, 1) }); y = y + 48 end
	local function line(t, col) local _, h = ui.ink(t, 56, y, 608, { font = F.small, color = col }); y = y + h + 8 end
	head("The story: " .. story.title())
	line(story.objective())
	y = y + 16
	head("Next station: " .. (D.RANKS[st.rank + 1] or "-"))
	for _, g in ipairs(sim.rank_goals()) do
		line((g[2] and "[x] " or "[  ] ") .. g[1], g[2] and vmath.vector4(0.15, 0.4, 0.1, 1) or nil)
	end
	y = y + 16
	local reqs = sim.open_requests()
	head("Promises (" .. #reqs .. ")")
	if #reqs == 0 then line("None. Talk to friends - they may ask favours.", C.ink2) end
	for _, n in ipairs(reqs) do line(n.first .. ": " .. n.request.text) end
	y = y + 16
	head("Recent")
	for i = 1, math.min(6, #st.history) do
		if y > 1180 then break end
		line("W" .. st.history[i].w .. ": " .. st.history[i].t, C.ink2)
	end
end

------------------------------------------------------------------------------
-- CHARACTER
------------------------------------------------------------------------------
SC.character = function(a)
	local st, p = S(), S().player
	ui.background("loc_guild", 0.6)
	app.header(p.name, function() if a.back == "location" then app.go("location", { loc = st.here }) else app.go("map") end end)
	app.player_badge(80, 168, 70)
	ui.button("Change look", 540, 222, 150, 40, function() app.go("restyle", { back = a.back }) end, { font = F.small })
	if #st.player_children > 0 then
		ui.button("Children", 220, 222, 150, 40, function() app.go("family", { back = { name = "character", args = a } }) end, { font = F.small })
	end
	if p.bg then
		ui.button("Your story", 380, 222, 150, 40, function()
			app.msg(p.bg.bio .. (#p.bg.traits > 0 and ("\n\n" .. table.concat(p.bg.traits, " - ")) or ""), "info", p.name)
		end, { font = F.small })
	end
	ui.text("Level " .. p.level .. " " .. D.RACE_BY_ID[p.race].name .. " " .. D.CLASS_BY_ID[p.class].name .. "  -  " .. D.RANKS[st.rank] .. "  -  age " .. sim.player_age(), 140, 136, 560, { font = F.bold, color = C.gold })
	ui.bar(140, 180, 550, 28, p.xp, sim.xp_need(p.level), C.level, "XP " .. p.xp .. " / " .. sim.xp_need(p.level))
	-- push the attribute panel down a little to make room for the look button
	ui.panel("parchment", 24, 270, 672, 400)
	ui.ink(p.points > 0 and ("Points to spend: " .. p.points) or "Attributes", 56, 286, 460, { font = F.bold, color = p.points > 0 and vmath.vector4(0.5, 0.15, 0.1, 1) or C.ink })
	local y = 326
	for _, s in ipairs(D.STATS) do
		local g = sim.gear_bonus(s)
		ui.ink(D.STAT_NAMES[s] .. "  " .. p.stats[s] .. (g ~= 0 and ((g > 0 and " +" or " ") .. g) or ""), 56, y, 360, { font = F.body })
		ui.ink(D.STAT_DESC[s], 56, y + 32, 480, { font = F.small, color = C.ink2 })
		if p.points > 0 then
			ui.button("+", 600, y, 64, 52, function() sim.spend_point(s); app.save(); app.refresh() end, { enabled = p.stats[s] < 15 })
		end
		y = y + 56
	end
	-- equipment
	ui.panel("parchment", 24, 680, 672, 400)
	ui.ink("Equipment (tap to change)", 56, 700, 600, { font = F.bold })
	y = 744
	for _, slot in ipairs(D.SLOT_ORDER) do
		local id = p.equip[slot]
		local it = id and D.ITEM_BY_ID[id]
		local desc = it and it.name or "- empty -"
		if it then
			local b = {}
			for _, k in ipairs({ "atk", "def", "str", "agi", "endu", "int", "cha", "cun" }) do
				if it[k] then table.insert(b, (it[k] > 0 and "+" or "") .. it[k] .. " " .. (k == "atk" and "attack" or (k == "def" and "defence" or k))) end
			end
			desc = desc .. "  (" .. table.concat(b, ", ") .. ")"
		end
		ui.button("", 40, y, 640, 52, function()
			local owned = {}
			for _, x in ipairs(st.inventory.items) do if D.ITEM_BY_ID[x].slot == slot then table.insert(owned, x) end end
			table.insert(owned, false)
			local idx = #owned
			for i, x in ipairs(owned) do if x == id then idx = i end end
			local nxt = owned[idx % #owned + 1]
			if nxt then sim.equip(nxt) else sim.unequip(slot) end
			app.save(); app.refresh()
		end, { style = "ghost" })
		ui.ink(D.SLOT_NAMES[slot] .. ":", 56, y + 10, 160, { font = F.small, color = C.ink2 })
		if it then ui.item_icon(id, 196, y + 3, 46) end
		ui.ink(desc, 250, y + 10, 430, { font = F.small })
		y = y + 54
	end
	-- perks
	local perks = {}
	for id, _ in pairs(p.perks) do table.insert(perks, D.PERK_BY_ID[id].name) end
	ui.panel("dark", 24, 1094, 672, 140)
	ui.text("Perks: " .. (#perks > 0 and table.concat(perks, ", ") or "none yet - gain a level"), 50, 1110, 620, { font = F.small, color = C.gold })
end

local function stat_text(it)
	local b = {}
	for _, k in ipairs({ "atk", "def", "str", "agi", "endu", "int", "cha", "cun" }) do
		if it[k] then table.insert(b, (it[k] > 0 and "+" or "") .. it[k] .. " " .. (k == "atk" and "attack" or (k == "def" and "defence" or D.STAT_NAMES[k] or k))) end
	end
	return table.concat(b, ", ")
end

SC.bag = function()
	local st = S()
	local p = st.player
	ui.background("loc_market", 0.6)
	app.header("Bag", function() app.go("map") end)
	ui.panel("parchment", 24, 150, 672, 1080)
	local T, G = 112, 14
	local function tile(id, x, y, count, on_tap, glow)
		ui.button("", x, y, T, T, on_tap, { style = "ghost" })
		if glow then ui.box(x - 4, y - 4, T + 8, T + 8, C.gold) end
		ui.item_icon(id, x, y, T)
		if count and count > 1 then
			ui.box(x + T - 40, y + T - 34, 40, 34, vmath.vector4(0.12, 0.08, 0.05, 0.9))
			ui.text("x" .. count, x + T - 40, y + T - 34, 40, { font = F.small, align = "center" })
		end
	end
	local function grid(list, y0)
		local y = y0
		for i, e in ipairs(list) do
			local col = (i - 1) % 5
			if i > 1 and col == 0 then y = y + T + G end
			tile(e.id, 50 + col * (T + G), y, e.count, e.tap, e.glow)
		end
		return y + T + G
	end
	local y = 176
	ui.ink("Healing draughts and gifts", 56, y, 600, { font = F.bold }); y = y + 44
	local list = {}
	if st.inventory.potions > 0 then
		table.insert(list, { id = "potion", count = st.inventory.potions, tap = function()
			app.msg("Drink one in combat to restore 45% of your health. You have " .. st.inventory.potions .. ".", "info", "Healing draught") end })
	end
	local counts, order = {}, {}
	for _, g in ipairs(st.inventory.gifts) do if not counts[g] then counts[g] = 0; table.insert(order, g) end counts[g] = counts[g] + 1 end
	for _, g in ipairs(order) do
		table.insert(list, { id = "g_" .. g, count = counts[g], tap = function()
			app.msg("A gift. Give it while talking to someone. Everyone has favourites.", "info", D.GIFT_BY_ID[g].name) end })
	end
	if #list == 0 then ui.ink("Nothing yet. The market sells draughts and gifts.", 56, y, 600, { font = F.small, color = C.ink2 }); y = y + 50
	else y = grid(list, y) end
	y = y + 6
	ui.ink("Gear (gold = worn)", 56, y, 600, { font = F.bold }); y = y + 44
	list = {}
	for _, id in ipairs(st.inventory.items) do
		local it = D.ITEM_BY_ID[id]
		local worn = p.equip[it.slot] == id
		table.insert(list, { id = id, glow = worn, tap = function()
			local body = D.SLOT_NAMES[it.slot] .. ". " .. stat_text(it) .. "." .. (it.lore and ("\n\n" .. it.lore) or "")
			if worn then body = body .. "\n\nYou are wearing it." end
			app.msg(body, it.unique and "love" or "info", it.name)
		end })
	end
	if #list == 0 then ui.ink("Nothing but the clothes on your back.", 56, y, 600, { font = F.small, color = C.ink2 })
	else grid(list, y) end
	ui.ink("Change what you wear from the You screen.", 56, 1180, 600, { font = F.small, color = C.ink2, align = "center" })
end

-- (the market screen lives in game/scr_shop.lua)

------------------------------------------------------------------------------
-- PERK CHOICE
------------------------------------------------------------------------------
SC.perk = function(a)
	local st = S()
	if not a.choices then a.choices = sim.perk_choices() end
	ui.background("title", 0.55)
	app.header("Level " .. st.player.level .. "!", nil)
	ui.burst(360, 200, C.gold, 30)
	ui.text("Choose a perk. You also gained 2 attribute points - spend them on your character sheet.", 40, 150, 640, { align = "center" })
	local y = 300
	for _, pk in ipairs(a.choices) do
		if pk then
			ui.button("", 40, y, 640, 220, function()
				sim.take_perk(pk.id); app.save()
				if (st.player.pending_perk or 0) > 0 then app.go("perk", {}) else app.go("character", { back = "map" }) end
			end, { style = "parchment" })
			ui.ink(pk.name, 70, y + 40, 580, { font = F.head, align = "center", color = vmath.vector4(0.45, 0.2, 0.05, 1) })
			ui.ink(pk.desc, 70, y + 100, 580, { align = "center" })
			y = y + 250
		end
	end
end

------------------------------------------------------------------------------
-- QUEST BOARD
------------------------------------------------------------------------------
SC.quests = function()
	local st = S()
	ui.background("loc_guild", 0.45)
	app.header("Quest board", function() app.go("location", { loc = "guild" }) end)
	if #st.quests == 0 then
		ui.panel("dark", 40, 200, 640, 120)
		ui.text("The board is bare. New notices go up each week.", 60, 236, 600, { align = "center", color = C.dim })
	end
	local y = 180
	for i, q in ipairs(st.quests) do
		ui.panel("parchment", 30, y, 660, 260)
		-- the foe's portrait, framed in the corner of the notice
		local fe = D.ENEMIES[q.foe]
		local ft = fe and ui.enemy_tex(fe.art)
		if ft then
			ui.box(546, y + 22, 122, 122, vmath.vector4(0.3, 0.18, 0.08, 1))
			ui.img(ft, 550, y + 26, 114, 114)
		end
		ui.ink(q.name, 60, y + 30, 480, { font = F.head, color = vmath.vector4(0.45, 0.2, 0.05, 1), fit = true })
		local g = q.grade and sim.GRADES[({ routine = 1, dangerous = 2, deadly = 3 })[q.grade]]
		local GC = { routine = vmath.vector4(0.2, 0.42, 0.12, 1), dangerous = vmath.vector4(0.6, 0.38, 0.05, 1), deadly = vmath.vector4(0.62, 0.1, 0.06, 1) }
		local WARN = { routine = "Honest work. Expect a bruise or two.", dangerous = "A real fight. You will bleed.", deadly = "It may well beat you. Bring healing draughts." }
		ui.ink((g and (g.name .. "  " .. string.rep("*", g.stars) .. "   ") or "") .. "Foe: " .. (q.foe_name or D.ENEMIES[q.foe].name) .. (q.power and ("  (level " .. q.power .. ")") or ""), 60, y + 82, 480,
			{ fit = true, font = F.small, color = g and GC[q.grade] or C.ink })
		ui.ink("Reward: " .. q.coin .. " coin, " .. q.renown .. " renown, " .. q.xp .. " XP" .. (q.loot and ", and a rare find" or ""), 60, y + 116, 480, { fit = true, font = F.small, color = C.ink2 })
		if g then ui.ink(WARN[q.grade], 60, y + 150, 330, { font = F.small, color = C.ink2 }) end
		ui.button("Take the job", 400, y + 170, 270, 72, function()
			table.remove(st.quests, i)
			st.visit.activity_done = true
			sim.start_combat(q.foe, { kind = "quest", quest = q })
			app.go("combat", {})
		end)
		y = y + 280
	end
end
