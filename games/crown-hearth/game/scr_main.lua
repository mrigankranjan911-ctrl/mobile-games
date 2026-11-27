local ui = require("game.ui")
local sim = require("game.sim")
local story = require("game.story")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens

local function S() return sim.state() end

-- small shared header for sub-screens
function app.header(title, back)
	ui.panel("dark", -20, -20, 760, 140)
	ui.text(title, 30, 34, 520, { font = F.head, color = C.gold })
	if back then ui.button("Back", 560, 24, 140, 70, back) end
end

local function help_button(x, y)
	ui.button("", x, y, 70, 70, function() app.go("help", { back = app.nav }) end, { style = "ghost" })
	ui.icon("i_help", x + 35, y + 35, 54, C.gold)
end
app.help_button = help_button

------------------------------------------------------------------------------
SC.title = function()
	ui.background("title")
	local t = ui.text("CROWN\n& HEARTH", 40, 120, 640, { font = F.title, color = C.gold, align = "center" })
	ui.pop(t, 0.7)
	ui.text("A life in the Vale of Thornmere", 40, 250, 640, { font = F.body, align = "center" })
	local y = 760
	if app.has_save() then
		ui.button("Continue", 170, y, 380, 96, function() app.load(); app.go("map") end, { font = F.head })
		y = y + 116
	end
	ui.button("New life", 170, y, 380, 96, function() app.go("create") end, { font = F.head })
	ui.button("How to play", 170, y + 116, 380, 84, function() app.go("help", { back = { name = "title", args = {} } }) end)
	ui.button("", 620, 30, 70, 70, function() app.go("settings", { from = "title" }) end, { style = "ghost" })
	ui.icon("i_gear", 655, 65, 56, C.gold)
	ui.text("V2 preview", 40, 1220, 640, { font = F.small, color = C.dim, align = "center" })
end

SC.help = function(a)
	ui.background("loc_guild", 0.55)
	app.header("How to play", function() app.go(a.back.name, a.back.args) end)
	local y = 150
	ui.panel("parchment", 24, y, 672, 1090)
	y = y + 34
	for _, h in ipairs(app.HELP) do
		ui.ink(h[1], 56, y, 608, { font = F.bold, color = vmath.vector4(0.45, 0.2, 0.05, 1) })
		y = y + 38
		local _, th = ui.ink(h[2], 56, y, 608, { font = F.small })
		y = y + th + 16
	end
end

SC.settings = function(a)
	ui.background("loc_home", 0.5)
	local back = function() if a.from == "map" then app.go("map") else app.go("title") end end
	app.header(a.from == "map" and "Paused" or "Settings", back)
	local y = 200
	local s = ui.settings
	local function toggle(label, key, extra)
		ui.button(label .. ": " .. (s[key] and "On" or "Off"), 150, y, 420, 90, function()
			s[key] = not s[key]
			if extra then extra(s[key]) end
			app.save_settings(); app.refresh()
		end, { selected = s[key] })
		y = y + 115
	end
	toggle("Music", "music", function(on) msg.post("main:/audio#music", on and "play_sound" or "stop_sound") end)
	toggle("Sound effects", "sfx")
	toggle("Vibration", "vibrate", function(on) if on then ui.vibrate(60) end end)
	if a.from == "map" then
		y = y + 40
		ui.button("Resume", 150, y, 420, 90, back); y = y + 115
		ui.button("Restart (new life)", 150, y, 420, 90, function() app.go("create") end, { tint = vmath.vector4(1, 0.6, 0.55, 1) }); y = y + 115
		ui.button("Save and quit", 150, y, 420, 90, function() app.save(); app.go("title") end)
	end
end

------------------------------------------------------------------------------
-- CHARACTER CREATION (identity + discipline; the painted face creator plugs in here)
------------------------------------------------------------------------------
local cr = { sex = "f", race = 1, class = 1 }
local NAMES = {
	m = { "Aldwin", "Bastian", "Cedric", "Dorian", "Edric", "Fenwick", "Garrick", "Leofric", "Roderick", "Tristan" },
	f = { "Aveline", "Brienne", "Celestine", "Elinor", "Genevieve", "Isabeau", "Lysandra", "Morwen", "Rosamund", "Seraphine" },
}
local function new_name() cr.name = NAMES[cr.sex][math.random(#NAMES[cr.sex])] end

SC.create = function()
	if not cr.name then new_name() end
	ui.background("loc_home", 0.35)
	app.header("A new life", function() app.go("title") end)
	ui.panel("parchment", 30, 150, 660, 900)
	local race, cls = D.RACES[cr.race], D.CLASSES[cr.class]
	ui.ink(cr.name, 60, 186, 600, { font = F.title, align = "center" })
	ui.button("New name", 230, 260, 260, 64, function() new_name(); app.refresh() end, { style = "parchment", font = F.small })
	local y = 360
	ui.button("Man", 60, y, 290, 80, function() cr.sex = "m"; new_name(); app.refresh() end, { selected = cr.sex == "m" })
	ui.button("Woman", 370, y, 290, 80, function() cr.sex = "f"; new_name(); app.refresh() end, { selected = cr.sex == "f" })
	y = 470
	ui.button("<", 60, y, 90, 80, function() cr.race = (cr.race - 2) % #D.RACES + 1; app.refresh() end)
	ui.ink(race.name, 150, y + 20, 420, { font = F.head, align = "center" })
	ui.button(">", 570, y, 90, 80, function() cr.race = cr.race % #D.RACES + 1; app.refresh() end)
	y = 570
	ui.button("<", 60, y, 90, 80, function() cr.class = (cr.class - 2) % #D.CLASSES + 1; app.refresh() end)
	ui.ink(cls.name, 150, y + 20, 420, { font = F.head, align = "center" })
	ui.button(">", 570, y, 90, 80, function() cr.class = cr.class % #D.CLASSES + 1; app.refresh() end)
	ui.ink(cls.desc, 60, 668, 600, { font = F.small, align = "center", color = C.ink2 })
	local lines = {}
	for _, s in ipairs(D.STATS) do
		local v = 3 + (race.bonus[s] or 0) + (cls.bonus[s] or 0)
		table.insert(lines, D.STAT_NAMES[s] .. " " .. v)
	end
	ui.ink(table.concat(lines, "    "), 70, 730, 580, { font = F.body, align = "center" })
	ui.button("Randomise", 230, 900, 260, 70, function()
		cr.sex = math.random() < 0.5 and "m" or "f"; cr.race = math.random(#D.RACES); cr.class = math.random(#D.CLASSES); new_name(); app.refresh()
	end, { style = "parchment", font = F.small })
	ui.button("Begin", 170, 1090, 380, 100, function()
		sim.new_game({ name = cr.name, sex = cr.sex, race = race.id, class = cls.id })
		cr.name = nil
		app.save()
		app.go("map")
		app.msg("You arrive in the Vale of Thornmere with 30 coin and a name nobody knows.\n\nEach week has five time slots. Tap a place on the map to spend the morning there.",
			"info", "Welcome")
	end, { font = F.head })
end

------------------------------------------------------------------------------
-- MAP (the hub)
------------------------------------------------------------------------------
local function hud()
	local st, p = S(), S().player
	ui.panel("dark", -20, -20, 760, 200)
	ui.text(p.name, 30, 22, 330, { font = F.head, color = C.gold })
	ui.text("Level " .. p.level .. "  " .. D.RANKS[st.rank], 30, 64, 330, { font = F.small })
	ui.bar(30, 98, 300, 22, p.xp, sim.xp_need(p.level), C.level)
	ui.icon("i_coin", 370, 40, 34, C.coin); ui.text(tostring(st.coin), 392, 24, 120, { font = F.bold })
	ui.icon("i_star", 370, 82, 34, C.gold); ui.text(tostring(st.renown), 392, 66, 120, { font = F.bold })
	ui.icon("i_heart", 500, 40, 30, C.bad); ui.text(p.hp .. "/" .. sim.maxhp(), 522, 24, 120, { font = F.small })
	ui.text("Cond " .. p.condition, 498, 68, 140, { font = F.small, color = C.good })
	help_button(640, 12)
	-- time pips
	ui.text(sim.date_text(), 30, 134, 400, { font = F.small, color = C.dim })
	for i = 1, st.slots_max do
		local used = i < st.slot
		local icon = (i >= 4) and "i_moon" or "i_sun"
		ui.icon(icon, 452 + (i - 1) * 46, 146, 34, used and vmath.vector4(0.35, 0.32, 0.3, 1) or (i == st.slot and C.gold or C.text))
	end
end

SC.map = function()
	local st = S()
	if st.slot > st.slots_max then app.end_week() return end
	ui.background("map")
	hud()
	local s = story.step()
	for _, l in ipairs(D.LOCATIONS) do
		local ok = sim.can_enter(l.id)
		local here = #sim.people_at(l.id)
		local is_obj = s and ((s.loc == l.id) or (s.kind == "talk" and (function()
			for _, n in ipairs(sim.people_at(l.id)) do if n.role == s.role then return true end end end)()))
		local b = ui.button("", l.x - 60, l.y - 60, 120, 120, function()
			local can, why = sim.can_enter(l.id)
			if not can then app.msg(why, "bad", l.name) return end
			sim.arrive(l.id)
			app.go("location", { loc = l.id, fresh = true })
		end, { style = "ghost" })
		local ring = ui.icon("circle", l.x, l.y, 30, ok and C.gold or vmath.vector4(0.5, 0.45, 0.4, 1))
		gui.animate(ring, "scale", vmath.vector3(1.35, 1.35, 1), gui.EASING_INOUTSINE, 1.2, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		local lw = ui.str_w(F.small, l.name) + 30
		ui.panel("dark", l.x - lw / 2, l.y + 22, lw, 40)
		ui.text(l.name, l.x - lw / 2, l.y + 28, lw, { font = F.small, align = "center" })
		if here > 0 then
			ui.icon("i_person", l.x + lw / 2 - 2, l.y + 18, 26, C.text)
			ui.text(tostring(here), l.x + lw / 2 + 10, l.y + 4, 40, { font = F.small })
		end
		if is_obj then
			local st_ = ui.icon("i_star", l.x, l.y - 46, 44, C.gold)
			gui.animate(st_, "position.y", gui.get_position(st_).y + 14, gui.EASING_INOUTSINE, 0.7, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		end
	end
	-- objective banner
	local obj = story.objective()
	ui.panel("dark", 20, 1050, 680, 74)
	ui.text(story.title() .. ": " .. obj, 40, 1060, 640, { font = F.small, color = C.gold })
	-- bottom bar
	local bw = 136
	local bar = { { "Journal", "i_book", "journal" }, { "People", "i_person", "people" }, { "You", "i_sword", "character" }, { "Bag", "i_bag", "bag" } }
	for i, b in ipairs(bar) do
		ui.button(b[1], 20 + (i - 1) * (bw + 8), 1140, bw, 90, function() app.go(b[3], { back = "map" }) end, { icon = b[2], font = F.small })
	end
	ui.button("", 20 + 4 * (bw + 8), 1140, 120, 90, function() app.go("settings", { from = "map" }) end)
	ui.icon("i_gear", 20 + 4 * (bw + 8) + 60, 1185, 50, C.gold)
	if (st.player.pending_perk or 0) > 0 or st.player.points > 0 then
		local d = ui.icon("circle", 20 + 2 * (bw + 8) + bw - 14, 1150, 26, C.bad)
		gui.animate(d, "scale", vmath.vector3(1.3, 1.3, 1), gui.EASING_INOUTSINE, 0.6, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
	end
	app.show_toasts()
	if not st.tutorial.map then
		st.tutorial.map = true
	end
	if (st.player.pending_perk or 0) > 0 and not app.has_popup() then app.go("perk") end
end

------------------------------------------------------------------------------
-- LOCATION
------------------------------------------------------------------------------
local ACTIVITIES = {
	home = { { "Rest", "rest" }, { "Household", "household", free = true }, { "Change gear", "character", free = true } },
	market = { { "Trade (haggle)", "trade" }, { "Labour (forge)", "labour" }, { "Shop", "shop", free = true } },
	tavern = { { "Play dice", "dice" } },
	guild = { { "Quest board", "quests" }, { "Spar", "spar" } },
	chapel = { { "Pray", "pray" }, { "Give alms (5c)", "alms" } },
	castle = { { "Pay respects", "respects" } },
	forest = { { "Hunt", "hunt" }, { "Explore", "explore" } },
}

local function do_activity(loc, id)
	local st = S()
	local v = st.visit
	local function done() v.activity_done = true; app.save() end
	if id == "rest" then done(); app.msg(sim.rest(), "good", "Rest")
	elseif id == "pray" then done(); app.msg(sim.pray(), "good", "Prayer")
	elseif id == "alms" then
		if st.coin < 5 then app.msg("You have nothing to give.", "bad") return end
		st.coin = st.coin - 5; done()
		for _, n in ipairs(st.npcs) do if n.met and (n.value == "faith" or n.temperament == "warm") then sim.add_respect(n, 3); sim.add_affection(n, 2) end end
		sim.gain_renown(1); sim.gain_xp(4)
		app.msg("The almoner thanks you. The kind-hearted and the faithful of the Vale take note.", "good", "Alms")
	elseif id == "respects" then
		done()
		local here = sim.people_at("castle")
		local names = {}
		for _, n in ipairs(here) do
			if n.rank >= 3 then
				local gain = 3 + math.floor(sim.eff("cha") * 0.6) + st.rank
				sim.add_respect(n, gain); table.insert(names, n.first)
			end
		end
		sim.gain_xp(6)
		app.msg(#names > 0 and ("You attend the court and make yourself useful. " .. table.concat(names, ", ") .. " take note of you. (respect up)")
			or "The hall is quiet today. You wait, and no one important passes.", "good", "At court")
	elseif id == "quests" then app.go("quests")
	elseif id == "spar" then done(); sim.start_combat("dummy", { kind = "spar", name = "Sparring partner", tier = math.max(1, math.floor(st.player.level / 3) + 1) }); app.go("combat", {})
	elseif id == "trade" or id == "labour" or id == "hunt" or id == "dice" then app.go("mini_" .. id, { loc = loc })
	elseif id == "explore" then
		done()
		for _, n in ipairs(st.npcs) do
			if n.request and n.request.accepted and n.request.kind == "slay" then
				app.popup({ title = "Hollow Wood", text = "You track the " .. D.ENEMIES[n.request.foe].name:lower() .. " that has been troubling " .. n.first .. ".",
					buttons = { { "Fight", function() sim.start_combat(n.request.foe, { kind = "request", npc = n.id }); app.go("combat", {}) end } } })
				return
			end
		end
		local r = math.random()
		if r < 0.4 then
			local foe = sim.pick({ "wolf", "boar", "bandit" })
			app.popup({ title = "Hollow Wood", text = "Something moves between the trees - a " .. D.ENEMIES[foe].name:lower() .. "!",
				buttons = { { "Fight", function() sim.start_combat(foe, { kind = "spar", name = D.ENEMIES[foe].name, tier = D.ENEMIES[foe].tier }); app.go("combat", {}) end },
					{ "Slip away", function() app.go("location", { loc = loc }) end } } })
		elseif r < 0.7 then
			local c = math.random(6, 18); st.coin = st.coin + c; sim.gain_xp(6)
			app.msg("Under a fallen oak you find an old purse with " .. c .. " coin.", "coin", "Lucky find")
		else
			table.insert(st.inventory.gifts, "herbs"); sim.gain_xp(4)
			app.msg("You gather rare herbs from a hidden glade.", "good", "Foraging")
		end
	elseif id == "shop" then app.go("shop", { tab = "gear" })
	elseif id == "household" then app.go("household", { back = "location" })
	elseif id == "character" then app.go("character", { back = "location" })
	end
end

local function marker(n)
	if story.wants(n) then return "!", C.gold end
	if n.request and not n.request.accepted then return "?", C.info end
	if n.status == "lover" or n.status == "spouse" then return "<3", C.love end
	return nil
end

SC.location = function(a)
	local st = S()
	local loc = D.LOC_BY_ID[a.loc]
	local v = st.visit
	if not v or v.loc ~= a.loc then app.go("map") return end
	ui.background(loc.bg, 0.1)
	ui.panel("dark", -20, -20, 760, 150)
	ui.text(loc.name, 30, 24, 560, { font = F.head, color = C.gold })
	ui.text(sim.slot_name() .. "  -  " .. loc.desc, 30, 70, 600, { font = F.small })
	help_button(640, 18)
	-- story on arrival
	if a.fresh then
		a.fresh = false
		local sv = story.on_visit(a.loc)
		if sv then
			if sv.kind == "fight" then
				app.popup({ title = story.title(), text = sv.pre or "Your foe awaits.", buttons = { { "Fight!", function() story.start_fight(sv); app.go("combat", {}) end } } })
			else
				local opts, text = story.choice_options()
				local btns = {}
				for i, o in ipairs(opts) do
					table.insert(btns, { o, function()
						local res = story.choose(i)
						app.save()
						app.msg(res, "good", story.title(), function() app.go("location", { loc = a.loc }) end)
					end })
				end
				app.popup({ title = story.title(), text = text, buttons = btns })
			end
		elseif not st.tutorial.location then
			st.tutorial.location = true
			app.msg("Tap a person to talk. Each place also has an activity you can do once per visit.\n\nWhen you're done, Leave - that moves time on to the next slot.", "info", "Out and about")
		end
	end
	-- people
	local people = sim.people_at(a.loc)
	if #people == 0 then
		ui.panel("dark", 60, 300, 600, 90)
		ui.text("Nobody is about at this hour.", 60, 328, 600, { align = "center", color = C.dim })
	end
	for i, n in ipairs(people) do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local x, y = 36 + col * 224, 170 + row * 300
		local talked = v.talked[n.id]
		ui.button("", x, y, 200, 270, function()
			if talked then app.go("profile", { id = n.id, back = { name = "location", args = { loc = a.loc } } })
			else app.go("talk", { id = n.id, loc = a.loc }) end
		end, { style = "ghost" })
		local pn = ui.portrait(n.p, x + 10, y + 10, 180, { tint = talked and vmath.vector4(0.6, 0.6, 0.6, 1) or nil })
		ui.pop(pn, 0.9)
		ui.panel("dark", x, y + 194, 200, 72)
		ui.text(n.first, x + 8, y + 200, 184, { font = F.bold, align = "center", color = n.rival and C.bad or C.text })
		ui.text(n.prof, x + 8, y + 234, 184, { font = F.small, align = "center", color = C.dim })
		local m, mc = marker(n)
		if m then
			ui.icon("circle", x + 176, y + 24, 46, mc)
			ui.text(m, x + 153, y + 7, 46, { font = F.bold, align = "center", color = C.ink, shadow = false })
		end
	end
	-- activities
	local acts = ACTIVITIES[a.loc] or {}
	local by = 820
	for i, ac in ipairs(acts) do
		local en = ac.free or not v.activity_done
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		ui.button(ac[1], 36 + col * 330, by + row * 100, 318, 86, function() do_activity(a.loc, ac[2]) end, { enabled = en })
	end
	-- rival duel
	for _, n in ipairs(people) do
		if n.rival and (not n.humbled or n.humbled <= st.week) and a.loc == "tavern" and not v.dueled then
			ui.button("Challenge " .. n.first, 366, by + 100, 318, 86, function()
				v.dueled = true
				sim.start_combat("mercenary", { kind = "rival", name = n.first .. " (rival)", tier = 1 + st.rank })
				app.go("combat", {})
			end, { tint = vmath.vector4(1, 0.65, 0.6, 1) })
		end
	end
	local last = st.slot >= st.slots_max
	ui.button(last and "Leave - end the week" or ("Leave  (ends " .. sim.slot_name() .. ")"), 36, 1130, 648, 96, function()
		local week_over = sim.leave()
		app.save()
		if week_over then app.end_week() else app.go("map") end
	end, { font = F.head })
	app.show_toasts()
end

------------------------------------------------------------------------------
-- WEEK END, FESTIVALS, STORY, YEAR
------------------------------------------------------------------------------
local FEST = {
	spring = { title = "The Spring Fair", text = "Ribbons, pies and a hunting contest on the green. Will you compete?",
		a = "Enter the hunting contest", b = "Just enjoy the fair" },
	midsummer = { title = "Midsummer Dance", text = "Lanterns over the market square, fiddles and dancing until dawn. Who will you dance with?" },
	harvest = { title = "Harvest Feast", text = "The whole Vale gathers to share the harvest. A generous gift to the feast would be remembered.",
		a = "Donate 30 coin", b = "Bring a song instead" },
	midwinter = { title = "Midwinter", text = "Snow on the castle walls, bonfires in the square. The year turns." },
}

local function after_week()
	local st = S()
	local f = sim.festival()
	if f and st.fest_done ~= st.week then
		st.fest_done = st.week
		app.go("festival", { kind = f })
		return
	end
	local title, intro = story.check_new_chapter()
	if title then
		app.save()
		app.go("map")
		app.popup({ title = title, text = intro, mood = "info", buttons = { { "Continue" } } })
		return
	end
	if st.year_done and not st.year_shown then st.year_shown = true; app.go("year") return end
	app.go("map")
end
app.after_week = after_week

SC.week_end = function(a)
	local summary, ranked = a.summary, a.ranked
	ui.background("loc_tavern", 0.55)
	app.header("The week passes", nil)
	ui.text(sim.date_text(), 30, 140, 660, { color = C.gold })
	ui.panel("parchment", 24, 190, 672, 860)
	local y = 220
	local INK = { bad = vmath.vector4(0.55, 0.12, 0.08, 1), love = vmath.vector4(0.6, 0.15, 0.3, 1), good = vmath.vector4(0.15, 0.4, 0.1, 1),
		level = vmath.vector4(0.35, 0.1, 0.5, 1), coin = vmath.vector4(0.45, 0.3, 0.02, 1), quest = vmath.vector4(0.45, 0.3, 0.02, 1) }
	for _, e in ipairs(summary) do
		local _, h = ui.ink("- " .. e.t, 56, y, 608, { font = F.small, color = INK[e.k] })
		y = y + h + 8
		if y > 1000 then break end
	end
	if ranked and not a.celebrated then
		a.celebrated = true
		ui.burst(360, 600, C.gold, 40); ui.sfx("fanfare"); ui.vibrate(120)
	end
	ui.button("Continue", 170, 1100, 380, 100, after_week, { font = F.head })
end

SC.festival = function(a)
	local st = S()
	local f = FEST[a.kind]
	ui.background(a.kind == "midsummer" and "loc_market" or (a.kind == "midwinter" and "title" or "loc_market"), 0.4)
	app.header(f.title, nil)
	ui.panel("parchment", 30, 170, 660, 300)
	ui.ink(f.text, 60, 200, 600)
	ui.burst(360, 300, C.gold, 30)
	local function finish(text, mood) app.save(); app.msg(text, mood or "good", f.title, after_week) end
	if a.kind == "spring" then
		ui.button(f.a, 90, 560, 540, 96, function() app.go("mini_hunt", { festival = true }) end)
		ui.button(f.b, 90, 680, 540, 96, function() st.player.condition = 100; finish("You eat too much pie and feel wonderful. (Condition restored)") end)
	elseif a.kind == "harvest" then
		ui.button(f.a, 90, 560, 540, 96, function()
			if st.coin < 30 then app.msg("You can't spare 30 coin.", "bad") return end
			st.coin = st.coin - 30; sim.gain_renown(8)
			for _, n in ipairs(st.npcs) do if n.met then sim.add_affection(n, 3) end end
			finish("Your name is toasted at every table. (+8 renown, everyone warms to you)")
		end, { enabled = st.coin >= 30 })
		ui.button(f.b, 90, 680, 540, 96, function()
			local ok = math.random() < 0.3 + sim.eff("cha") * 0.06
			if ok then sim.gain_renown(4); finish("The hall falls silent, then roars for more. (+4 renown)")
			else finish("A polite smattering of applause. Ah well.", "info") end
		end)
	elseif a.kind == "midsummer" then
		local cands = sim.known_people("close")
		if #cands == 0 then cands = sim.known_people() end
		local y = 520
		ui.text("Choose a partner:", 40, 480, 640)
		for i = 1, math.min(5, #cands) do
			local n = cands[i]
			ui.button(sim.full_name(n), 90, y, 540, 86, function()
				sim.add_affection(n, 15); n.attraction = sim.clamp(n.attraction + (sim.compatible(n) and 10 or 0), 0, 100)
				for _, o in ipairs(sim.partners()) do if o ~= n and o.jealousy > 55 then sim.add_affection(o, -10) end end
				sim.gain_xp(15)
				finish("You dance with " .. n.first .. " until the lanterns gutter out." ..
					((#sim.partners() > 0 and not (n.status == "lover" or n.status == "spouse")) and "\n\nNot everyone you love was pleased to see it." or ""), "love")
			end)
			y = y + 100
		end
		ui.button("Dance with everyone", 90, y, 540, 86, function()
			for _, n in ipairs(cands) do sim.add_affection(n, 4) end
			finish("You dance with half the Vale and laugh until your sides hurt.")
		end)
	else
		ui.button("Raise a cup to the year", 90, 560, 540, 96, function()
			st.player.condition = 100; st.player.hp = sim.maxhp()
			for _, n in ipairs(sim.partners()) do sim.add_affection(n, 6) end
			finish("Warm hands, warm hearth. The year turns.")
		end)
	end
end

SC.year = function()
	ui.background("title", 0.45)
	app.header("Year One ends", nil)
	ui.burst(360, 300, C.gold, 40)
	ui.panel("parchment", 40, 170, 640, 720)
	local y = 210
	for _, s in ipairs(sim.scores()) do
		ui.ink(s[1], 80, y, 360, { font = F.bold })
		ui.ink(tostring(s[2]), 380, y, 260, { align = "right" })
		y = y + 70
	end
	ui.text("Your story continues - the Vale is yours to keep shaping.", 40, 920, 640, { align = "center" })
	ui.button("Continue", 170, 1100, 380, 100, function() app.go("map") end, { font = F.head })
end
