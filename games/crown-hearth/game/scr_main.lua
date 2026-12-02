local ui = require("game.ui")
local sim = require("game.sim")
local story = require("game.story")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens

local face = require("game.face")
local livemap = require("game.livemap")
local EASTMAP = require("game.eastmap")
local BG = require("game.background")
local FD = require("game.face_data")
local function S() return sim.state() end

-- small shared header for sub-screens
function app.header(title, back)
	ui.panel("dark", -20, -20, 760, 140)
	ui.text(title, 30, 34, 520, { fit = true, font = F.head, color = C.gold })
	if back then ui.button("Back", 560, 24, 140, 70, back) end
end

local function help_button(x, y)
	ui.button("", x, y, 70, 70, function() app.go("help", { back = app.nav }) end, { style = "ghost" })
	ui.icon("i_help", x + 35, y + 35, 54, C.gold)
end
app.help_button = help_button

------------------------------------------------------------------------------
local cr = { sex = "f", race = 1, class = 1, tab = "who" }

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
	ui.button("New life", 170, y, 380, 96, function() cr.quick = nil; app.go("create") end, { font = F.head })
	ui.button("Start as Governor (Act 2)", 40, y + 112, 310, 80, function() cr.quick = true; app.go("create") end, { font = F.small })
	ui.button("Start as Duke (Act 3)", 370, y + 112, 310, 80, function() cr.quick = 3; app.go("create") end, { font = F.small })
	ui.button("How to play", 170, y + 208, 380, 80, function() app.go("help", { back = { name = "title", args = {} } }) end)
	ui.button("", 620, 30, 70, 70, function() app.go("settings", { from = "title" }) end, { style = "ghost" })
	ui.icon("i_gear", 655, 65, 56, C.gold)
	ui.text("Version " .. sys.get_config_string("project.version", ""), 40, 1220, 640, { font = F.small, color = C.dim, align = "center" })
end

SC.help = function(a)
	ui.background("loc_guild", 0.55)
	app.header("How to play", function() app.go(a.back.name, a.back.args) end)
	ui.panel("parchment", 24, 150, 672, 1100)
	local top = 170
	local y = ui.scroll_begin("help", 30, top, 660, 1060) + 14
	for _, h in ipairs(app.HELP) do
		ui.ink(h[1], 56, y, 608, { font = F.bold, color = vmath.vector4(0.45, 0.2, 0.05, 1) })
		y = y + 38
		local _, th = ui.ink(h[2], 56, y, 608, { font = F.small })
		y = y + th + 16
	end
	ui.scroll_end(y - top + 10)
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
local NAMES = {
	m = { "Aldwin", "Bastian", "Cedric", "Dorian", "Edric", "Fenwick", "Garrick", "Leofric", "Roderick", "Tristan" },
	f = { "Aveline", "Brienne", "Celestine", "Elinor", "Genevieve", "Isabeau", "Lysandra", "Morwen", "Rosamund", "Seraphine" },
}
local function new_name() cr.name = NAMES[cr.sex][math.random(#NAMES[cr.sex])] end

local function clean(t) return (t or ""):gsub("[^%w%s'%-]", "") end
local function stop_editing()
	if cr.editing then gui.hide_keyboard() end
	-- commit anything the keyboard was still composing
	if cr.marked and cr.marked ~= "" then cr.name = (cr.name .. clean(cr.marked)):sub(1, 16) end
	cr.marked = nil
	cr.editing = false
	app.text_handler = nil
	cr.name = (cr.name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if cr.name == "" then new_name() end
end

-- a row of colour swatches; list entries are { name, tint } (tint nil = natural)
local NORMS = { hair = 0.8, skin = 0.85 }
local function swatches(label, y, list, key, norm)
	ui.ink(label, 50, y + 12, 150, { font = F.small })
	local n = #list
	local size = math.min(56, math.floor((470 - (n - 1) * 8) / n))
	for i, e in ipairs(list) do
		local x = 200 + (i - 1) * (size + 8)
		local sel = cr.look[key] == i
		ui.button("", x, y, size, size, function() cr.look[key] = i; app.refresh() end, { style = "ghost" })
		if sel then ui.box(x - 4, y - 4, size + 8, size + 8, C.ink) end
		local t = e[2]
		if t then
			ui.box(x, y, size, size, vmath.vector4(math.min(1, t[1] * norm), math.min(1, t[2] * norm), math.min(1, t[3] * norm), 1))
		else
			ui.box(x, y, size, size, vmath.vector4(0.85, 0.78, 0.64, 1))
			ui.ink("N", x, y + size / 2 - 15, size, { font = F.bold, align = "center" })
		end
	end
end

-- accessories: each one on or off (art pack v4)
local function accessories(look, y)
	ui.ink("Accessories", 50, y, 300, { font = F.small })
	for i, a in ipairs(face.ACC) do
		local on = look.acc and look.acc[a.id]
		ui.button(a.name, 30 + (i - 1) * 133, y + 34, 127, 64, function()
			look.acc = look.acc or {}
			look.acc[a.id] = not look.acc[a.id] or nil
			app.refresh()
		end, { selected = on, font = F.small, style = on and "wood" or "parchment" })
	end
end

local function chooser(label, y, value, prev, nxt)
	ui.ink(label, 50, y + 18, 150, { font = F.small })
	ui.button("<", 200, y, 76, 64, prev, { font = F.head })
	ui.ink(value, 276, y + 14, 318, { font = F.bold, align = "center" })
	ui.button(">", 594, y, 76, 64, nxt, { font = F.head })
end

SC.create = function()
	if not cr.name then new_name() end
	local race, cls = D.RACES[cr.race], D.CLASSES[cr.class]
	cr.look = face.fix(cr.look or face.default_look(race.id), race.id)
	ui.background("loc_home", 0.35)
	app.header("A new life", function() stop_editing(); app.go("title") end)
	-- live portrait
	ui.box(195, 135, 330, 330, C.gold)
	face.draw(cr.look, race.id, cr.sex, 200, 140, 320)
	-- tabs
	ui.button("Who you are", 30, 484, 320, 72, function() stop_editing(); cr.tab = "who"; app.refresh() end, { selected = cr.tab == "who", font = F.small })
	ui.button("How you look", 370, 484, 320, 72, function() stop_editing(); cr.tab = "look"; app.refresh() end, { selected = cr.tab == "look", font = F.small })
	ui.panel("parchment", 24, 570, 672, 500)
	if cr.tab == "who" then
		ui.button("", 50, 596, 440, 72, function()
			cr.editing = true
			app.text_handler = function(kind, t)
				if kind == "text" then
					cr.marked = nil
					if t:find("\n") then stop_editing() app.refresh() return end
					cr.name = (cr.name .. clean(t)):sub(1, 16)
				elseif kind == "marked" then cr.marked = t
				elseif kind == "back" then
					if cr.marked and cr.marked ~= "" then cr.marked = cr.marked:sub(1, -2) else cr.name = cr.name:sub(1, -2) end
				elseif kind == "enter" then stop_editing() end
				app.refresh()
			end
			gui.show_keyboard(gui.KEYBOARD_TYPE_DEFAULT, false)
			app.refresh()
		end, { style = "ghost" })
		ui.box(50, 596, 440, 72, cr.editing and vmath.vector4(1, 0.97, 0.88, 1) or vmath.vector4(0.93, 0.87, 0.74, 1))
		ui.ink(cr.name .. clean(cr.marked) .. (cr.editing and "|" or ""), 60, 607, 420, { font = F.head, align = "center" })
		if cr.editing then
			ui.button("Done", 506, 596, 164, 72, function() stop_editing(); app.refresh() end, { font = F.small })
		else
			ui.button("Random", 506, 596, 164, 72, function() new_name(); app.refresh() end, { style = "parchment", font = F.small })
			ui.ink("tap your name to type", 50, 672, 440, { font = F.small, color = C.ink2, align = "center" })
		end
		ui.button("Man", 50, 712, 300, 72, function() stop_editing(); cr.sex = "m"; app.refresh() end, { selected = cr.sex == "m" })
		ui.button("Woman", 370, 712, 300, 72, function() stop_editing(); cr.sex = "f"; app.refresh() end, { selected = cr.sex == "f" })
		chooser("Race", 800, race.name, function() stop_editing(); cr.race = (cr.race - 2) % #D.RACES + 1; app.refresh() end,
			function() stop_editing(); cr.race = cr.race % #D.RACES + 1; app.refresh() end)
		chooser("Discipline", 880, cls.name, function() stop_editing(); cr.class = (cr.class - 2) % #D.CLASSES + 1; app.refresh() end,
			function() stop_editing(); cr.class = cr.class % #D.CLASSES + 1; app.refresh() end)
		local lines = {}
		for _, st in ipairs(D.STATS) do
			table.insert(lines, D.STAT_NAMES[st]:sub(1, 3) .. " " .. (3 + (race.bonus[st] or 0) + (cls.bonus[st] or 0)))
		end
		ui.ink(cls.desc .. "\n" .. table.concat(lines, "   "), 50, 962, 620, { font = F.small, align = "center", color = C.ink2 })
	else
		local st = FD.STYLES[cr.look.style]
		chooser("Hairstyle", 610, st.name, function() cr.look.style = (cr.look.style - 2) % #FD.STYLES + 1; app.refresh() end,
			function() cr.look.style = cr.look.style % #FD.STYLES + 1; app.refresh() end)
		swatches("Hair colour", 710, face.hairs(race.id), "hair", NORMS.hair)
		swatches("Skin", 800, face.skins(race.id), "skin", NORMS.skin)
		accessories(cr.look, 888)
		if cr.sex == "m" then
			local b = cr.look.beard or 0
			chooser("Beard", 996, b == 0 and "Clean-shaven" or face.BEARDS[b], function() cr.look.beard = ((cr.look.beard or 0) - 1) % (#face.BEARDS + 1); app.refresh() end,
				function() cr.look.beard = ((cr.look.beard or 0) + 1) % (#face.BEARDS + 1); app.refresh() end)
		else
			ui.ink(race.name .. ": hair colours and skin tones change with your race, and so do the ears.", 50, 1000, 620, { font = F.small, align = "center", color = C.ink2 })
		end
	end
	ui.button("Randomise", 30, 1090, 210, 96, function()
		stop_editing()
		if cr.tab == "who" then
			cr.sex = math.random() < 0.5 and "m" or "f"; cr.race = math.random(#D.RACES); cr.class = math.random(#D.CLASSES); new_name()
		end
		cr.look = face.random_look(D.RACES[cr.race].id)
		app.refresh()
	end, { font = F.small })
	ui.button("Next: your story", 260, 1090, 430, 96, function()
		stop_editing()
		cr.answers = cr.answers or {}
		app.go("story_q", { i = 1 })
	end, { font = F.bold })
end

local function begin_life()
	local race, cls = D.RACES[cr.race], D.CLASSES[cr.class]
	local bg = BG.build(cr.answers, cls.id)
	sim.new_game({ name = cr.name, sex = cr.sex, race = race.id, class = cls.id, look = cr.look, bg = bg })
	cr.name = nil; cr.look = nil; cr.tab = "who"; cr.answers = nil
	if cr.quick then
		-- quick start: a seasoned Landholder who has already earned the Eastmarch
		local act3 = cr.quick == 3
		cr.quick = nil
		local st = S()
		while st.player.level < 12 do sim.gain_xp(sim.xp_need(st.player.level)) end
		st.rank = 4; st.renown = 200; st.favour = 65; st.coin = 400
		st.story.ch = 6; st.story.done_ch = 6
		local moved = sim.begin_governorship()
		st.toasts = {}
		if act3 then
			-- and has rebuilt it: the King grants the charter at once
			sim.province.complete_all()
			st.coin = 800
			sim.realm.init()
			st.toasts = {}
			app.save()
			app.go("map")
			app.realm_event({ kind = "charter" }, function()
				app.msg("Act 3: The Realm.\n\nYou are Duke of the Eastmarch, one of seven seals. Open the Realm from the map: six great houses, three realm actions a season, and three roads to the throne.\n\n" ..
					"Highcrown, the capital, is one ride away - you have a townhouse there.", "level", "Duke of the Eastmarch", nil, "ev3_council")
			end)
			return
		end
		app.save()
		app.go("map")
		app.msg("Years of service to the Crown, a conspiracy unmasked, and now the King's reward: the Eastmarch.\n\n" ..
			"Greywatch is poorer than you were told. Each turn is now a season. Hold council at the keep: 3 decrees a season to rebuild, tax, judge and feast. " ..
			"Ride the road west to Thornmere for the royal court.\n\nYou have level-ups waiting: spend your points.", "level", "Governor of the Eastmarch", nil, "st_act2")
		return
	end
	app.save()
	app.go("map")
	app.msg("You arrive in the Vale of Thornmere with " .. S().coin .. " coin and a name nobody knows.\n\nEach week has five time slots. Tap a place on the map to spend the morning there.",
		"info", "Welcome")
end

-- "Your story": six questions, one at a time
SC.story_q = function(a)
	local i = a.i or 1
	cr.answers = cr.answers or {}
	local q = BG.QUESTIONS[i]
	ui.background("title", 0.55)
	app.header("Your story", function()
		if i > 1 then app.go("story_q", { i = i - 1 }) else app.go("create") end
	end)
	ui.text("Question " .. i .. " of " .. #BG.QUESTIONS, 40, 150, 640, { font = F.small, align = "center", color = C.dim })
	ui.text(q.q, 40, 196, 640, { font = F.title, align = "center", color = C.gold })
	local cls = D.CLASSES[cr.class].id
	local opts = BG.opts(i, cls)
	local y = 320
	-- each answer shows what it gives and what it costs
	for k, o in ipairs(opts) do
		local chosen = cr.answers[i] == k
		ui.button("", 40, y, 640, 112, function()
			cr.answers[i] = k
			ui.sfx("tap")
			if i < #BG.QUESTIONS then app.go("story_q", { i = i + 1 }) else app.go("story_done") end
		end, { style = "parchment", selected = chosen, name = "bgq_" .. k })
		ui.ink(o[1], 60, y + 16, 600, { font = F.bold, align = "center" })
		ui.ink(BG.fx_text(o[3], D), 60, y + 62, 600, { font = F.small, align = "center", color = vmath.vector4(0.3, 0.22, 0.12, 1) })
		y = y + 124
	end
	ui.button("Choose for me", 160, 1000, 400, 80, function()
		cr.answers = BG.random_answers(cls)
		app.go("story_done")
	end, { style = "ghost", font = F.small })
end

SC.story_done = function()
	local race, cls = D.RACES[cr.race], D.CLASSES[cr.class]
	for i = 1, #BG.QUESTIONS do cr.answers[i] = cr.answers[i] or 1 end
	local bg = BG.build(cr.answers, cls.id)
	ui.background("title", 0.55)
	app.header("Your story", function() app.go("story_q", { i = #BG.QUESTIONS }) end)
	ui.panel("parchment", 24, 140, 672, 900)
	face.draw(cr.look, race.id, cr.sex, 50, 166, 150, { circle = true })
	ui.ink(cr.name or "", 220, 172, 450, { font = F.head })
	ui.ink(race.name .. " " .. cls.name, 220, 230, 450, { font = F.small, color = C.ink2 })
	if #bg.traits > 0 then ui.ink(table.concat(bg.traits, "  -  "), 220, 266, 450, { font = F.small, color = vmath.vector4(0.45, 0.25, 0.08, 1) }) end
	ui.ink(bg.bio, 50, 340, 620, { font = F.small })
	ui.ink("You start with: " .. BG.fx_text(bg.fx, D), 50, 900, 620, { font = F.small, color = vmath.vector4(0.15, 0.35, 0.1, 1) })
	ui.button("Change answers", 40, 1070, 260, 96, function() app.go("story_q", { i = 1 }) end, { style = "ghost", font = F.small })
	ui.button("Begin your life", 320, 1070, 360, 96, begin_life, { font = F.head })
end

-- change your look later (from the character sheet)
SC.restyle = function(a)
	local p = S().player
	p.look = face.fix(p.look or face.default_look(p.race), p.race)
	cr.look = p.look
	ui.background("loc_home", 0.35)
	app.header("Your appearance", function() app.save(); app.go("character", { back = a.back }) end)
	ui.box(195, 135, 330, 330, C.gold)
	face.draw(p.look, p.race, p.sex, 200, 140, 320)
	ui.panel("parchment", 24, 500, 672, 530)
	local FDs = FD.STYLES[p.look.style]
	chooser("Hairstyle", 540, FDs.name, function() p.look.style = (p.look.style - 2) % #FD.STYLES + 1; app.refresh() end,
		function() p.look.style = p.look.style % #FD.STYLES + 1; app.refresh() end)
	swatches("Hair colour", 640, face.hairs(p.race), "hair", NORMS.hair)
	swatches("Skin", 730, face.skins(p.race), "skin", NORMS.skin)
	accessories(p.look, 830)
	if p.sex == "m" then
		local b = p.look.beard or 0
		chooser("Beard", 950, b == 0 and "Clean-shaven" or face.BEARDS[b], function() p.look.beard = ((p.look.beard or 0) - 1) % (#face.BEARDS + 1); app.refresh() end,
			function() p.look.beard = ((p.look.beard or 0) + 1) % (#face.BEARDS + 1); app.refresh() end)
	end
	ui.button("Done", 170, 1060, 380, 96, function() app.save(); app.go("character", { back = a.back }) end, { font = F.head })
end

------------------------------------------------------------------------------
-- MAP (the hub)
------------------------------------------------------------------------------
-- race tints for the player's crest
local CREST = { human = { 0.45, 0.25, 0.15 }, elf = { 0.18, 0.38, 0.26 }, dwarf = { 0.42, 0.3, 0.12 }, orc = { 0.28, 0.36, 0.14 }, halfling = { 0.4, 0.32, 0.18 }, fae = { 0.32, 0.22, 0.45 } }

function app.player_badge(cx, cy, size)
	local st, p = S(), S().player
	local c = CREST[p.race] or CREST.human
	if not p.look then p.look = face.default_look(p.race) end
	ui.icon("circle", cx, cy, size + 10, C.gold)
	ui.icon("circle", cx, cy, size, vmath.vector4(c[1], c[2], c[3], 1))
	face.draw(p.look, p.race, p.sex, cx - size / 2, cy - size / 2, size, { circle = true })
	-- level badge
	local bx, by = cx + size * 0.36, cy + size * 0.36
	ui.icon("circle", bx, by, 52, C.ink)
	ui.icon("circle", bx, by, 46, vmath.vector4(0.55, 0.3, 0.7, 1))
	ui.text(tostring(p.level), bx - 26, by - 17, 52, { font = F.bold, align = "center" })
end

local function hud()
	local st, p = S(), S().player
	ui.panel("dark", -20, -20, 760, 190)
	app.button_badge = nil
	ui.button("", 12, 12, 130, 130, function() app.go("character", { back = "map" }) end, { style = "ghost" })
	app.player_badge(72, 70, 104)
	ui.text(p.name, 150, 16, 300, { font = F.head, color = C.gold })
	ui.text("Lv " .. p.level .. " " .. D.CLASS_BY_ID[p.class].name .. "  -  " .. D.RANKS[st.rank] .. "  -  age " .. sim.player_age(), 150, 56, 330, { font = F.small })
	ui.bar(150, 90, 300, 24, p.xp, sim.xp_need(p.level), C.level, "XP " .. p.xp .. " / " .. sim.xp_need(p.level))
	ui.icon("i_coin", 488, 30, 30, C.coin); ui.text(tostring(st.coin), 508, 14, 100, { font = F.bold })
	ui.icon("i_star", 488, 70, 30, C.gold); ui.text(tostring(st.renown), 508, 54, 100, { font = F.bold })
	ui.icon("i_heart", 488, 110, 26, C.bad); ui.text(p.hp .. "/" .. sim.maxhp(), 508, 96, 110, { font = F.small })
	help_button(640, 12)
	ui.text("Cond " .. p.condition, 612, 96, 100, { font = F.small, color = C.good })
	-- time of day + objective
	for i = 1, st.slots_max do
		local used = i < st.slot
		ui.icon((i >= 4) and "i_moon" or "i_sun", 168 + (i - 1) * 38, 140, 28, used and vmath.vector4(0.35, 0.32, 0.3, 1) or (i == st.slot and C.gold or C.text))
	end
	ui.text(sim.slot_name() .. "  -  " .. sim.date_text(), 168 + st.slots_max * 38, 126, 520, { font = F.small, color = C.dim })
end

-- the line under the HUD: the story in Act 1, the province and the court in Act 2
function app.objective()
	local st = S()
	local PVm, W, IN = sim.province, sim.war, sim.intrigue
	local R = st.realm
	if R and R.reign then
		local G = R.reign
		local tr = G.troubles and #G.troubles or 0
		return sim.reign.title() .. " of Aurenthal. " .. (G.crisis and ("Crisis: " .. sim.reign.CRISES[G.crisis.id].title .. ". ") or "") ..
			(tr > 0 and (tr .. " trouble" .. (tr == 1 and "" or "s") .. " in the duchies. ") or "") ..
			(#G.docket > 0 and (#G.docket .. " petitions wait at court.") or "The court is quiet.")
	elseif R then
		local allies = 0
		for _, id in ipairs(sim.realm.ORDER) do if sim.realm.stance(id) == "ally" then allies = allies + 1 end end
		local left = sim.realm.actions_left()
		return "Duke of the Eastmarch. " .. allies .. " of six houses with you" .. (left > 0 and (", " .. left .. " realm actions left this season.") or ".") ..
			(R.war and " The realm is at war." or "")
	end
	if PVm.active() then
		local t = IN.I()
		local parts = { "The Eastmarch: " .. math.floor(PVm.progress() * 100) .. "% rebuilt" }
		if st.war and not st.war.gorran_dead then table.insert(parts, "break the Red Hand (threat " .. st.war.threat .. ")")
		else table.insert(parts, "the Red Hand is broken") end
		if t.crowned then table.insert(parts, 1, "King of Aurenthal")
		elseif t.wed then table.insert(parts, "heir to the throne") end
		return table.concat(parts, ". ") .. "."
	end
	if st.act >= 2 then return "Ride home to the Eastmarch: your province needs its governor." end
	local done = st.story and (st.story.done_ch or 0) >= 6
	if done then
		local needs = sim.petition_needs()
		if #needs == 0 then return "Petition the King at the castle for a province of your own." end
		return "Earn a province from the King: " .. needs[1] .. "."
	end
	return story.title() .. ": " .. story.objective()
end

-- 1.4: Greater Highcrown - a map to drag about, every great building on its own site, the city growing
-- from stone to marble as the King builds. Returns the living map's updater.
local HS = require("game.hcsites")
local HC_SITE_ORDER = {}
for id, s_ in pairs(HS) do if type(s_) == "table" and s_.w then table.insert(HC_SITE_ORDER, id) end end
table.sort(HC_SITE_ORDER, function(a, b) return HS[a].y < HS[b].y end)
local function hc_img(name, x, y, w, anchor_bottom)
	local tid = "hcb_" .. name
	local t = ui.texture(tid, "/assets/hcb/" .. name .. ".png")
	local tw, th = ui.tex_dims(tid)
	if not (t and tw) then return nil end
	local h = w * th / tw
	ui.img(t, x - w / 2, anchor_bottom and (y - h) or y, w, h)
	return h
end
local function draw_hc_map(st)
	local HB = sim.hcbuild
	local G = st.realm and st.realm.reign
	ui.box(-200, -400, 1120, 2080, vmath.vector4(0.16, 0.14, 0.11, 1))
	-- start the view on the palace and the market
	ui.pan_begin("hc_map", HS.W, HS.H, 690, 700, 0, 200, 720, 930)
	ui.img(ui.bg_tex(HB.era() == "marble" and "hc_marble" or "hc_stone"), 0, 0, HS.W, HS.H)
	local lights = {}
	for _, id in ipairs(HC_SITE_ORDER) do
		local s_ = HS[id]
		local spr, over = HB.sprite(id)
		local by = s_.y + HS.OY
		if spr then
			local h = hc_img(spr, s_.x, by, s_.w, true)
			if h then
				table.insert(lights, { s_.x - s_.w * 0.18, by - h * 0.35 }); table.insert(lights, { s_.x + s_.w * 0.2, by - h * 0.3 })
			end
		end
		if over then hc_img(over, s_.x + s_.w * 0.32, by + 8, math.min(s_.w * 0.45, 140), true) end
		-- an empty site the King may build on: the builder's mark
		if G and not spr and HB.BY[id] then
			local d, what, cost, seasons, ok = HB.next(id)
			if what then
				ui.button("", s_.x - 50, by - 110, 100, 100, function() app.go("build", { site = id }) end, { style = "ghost", name = "site_" .. id })
				local ring = ui.icon("circle", s_.x, by - 60, 56, ok and vmath.vector4(0.95, 0.8, 0.35, 0.9) or vmath.vector4(0.4, 0.36, 0.3, 0.85))
				if ok then gui.animate(ring, "scale", vmath.vector3(1.2, 1.2, 1), gui.EASING_INOUTSINE, 1.1, 0, nil, gui.PLAYBACK_LOOP_PINGPONG) end
				ui.img(ui.ui_tex("np_crane"), s_.x - 20, by - 80, 40, 40)
			end
		end
	end
	-- what the Crown has built shows: more wagons for a bigger caravanserai, crowds when the realm prospers
	local crowd = G and (G.prosperity / 60) or 0.8
	if G and G.crisis and G.crisis.id == "plague" then crowd = 0.2 end
	local H = HB.H()
	return livemap.draw(st.slot, "capital", nil, { crowd = crowd, ships = G and sim.reign.ships() or 0, quarters = H and H.quarters or 0, lights = lights })
end

SC.map = function()
	local st = S()
	if st.slot > st.slots_max then app.end_week() return end
	-- blurred-look fill for tall screens, then the map at exact 720x1280 so targets match the art
	local east = app.on_east()
	local city = app.city()
	local live
	if city == "capital" then
		live = draw_hc_map(st)
	elseif app.on_light() then
		local L = sim.cities.LIGHT[city]
		local base = ui.bg_tex(L.bg)
		ui.img(base, -120, -213, 960, 1706, vmath.vector4(0.35, 0.33, 0.3, 1))
		ui.img(base, 0, 0, 720, 1280)
		live = livemap.draw(st.slot, "light", nil, city)
	elseif east then
		local base = ui.bg_tex("east_1")
		ui.img(base, -120, -213, 960, 1706, vmath.vector4(0.35, 0.33, 0.3, 1))
		ui.img(base, 0, 0, 720, 1280)
		-- each site shows its stage: a patch cut from the same painting, half-built (2) or restored (3)
		local PVm = sim.province
		for _, r in ipairs(EASTMAP.PATCHES) do
			local stg = PVm.active() and PVm.stage(r[1]) or 1
			if stg > 1 then ui.img(ui.texture("bg_es_" .. r[1] .. stg, "/assets/bg/es_" .. r[1] .. "_" .. stg .. ".png"), r[2], r[3], r[4], r[5]) end
		end
		live = livemap.draw(st.slot, "east", function(id) return PVm.active() and PVm.stage(id) or 1 end)
	else
		ui.img(ui.bg_tex("map"), -120, -213, 960, 1706, vmath.vector4(0.35, 0.33, 0.3, 1))
		ui.img(ui.bg_tex("map"), 0, 0, 720, 1280)
		live = livemap.draw(st.slot)
	end
	if city ~= "capital" then hud() end
	local s = story.step()
	for _, l in ipairs(app.locations()) do
		local ok = sim.can_enter(l.id)
		local folk = sim.people_at(l.id)
		local here = #folk
		local wives, concs = 0, 0
		for _, n in ipairs(folk) do
			if n.status == "spouse" then wives = wives + 1 elseif n.concubine then concs = concs + 1 end
		end
		local is_obj = s and ((s.loc == l.id) or (s.kind == "talk" and (function()
			for _, n in ipairs(sim.people_at(l.id)) do if n.role == s.role then return true end end end)()))
		local b = ui.button("", l.x - 60, l.y - 60, 120, 120, function()
			if l.id == "road" then app.go("travel") return end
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
		-- your wives and concubines, on the left end of the label
		local bx = l.x - lw / 2 - 18
		for _, b in ipairs({ { concs, "C", C.love }, { wives, "W", C.gold } }) do
			if b[1] > 0 then
				ui.icon("circle", bx, l.y + 42, 34, b[3])
				ui.text(b[2] .. (b[1] > 1 and b[1] or ""), bx - 22, l.y + 29, 44, { font = F.small, align = "center", color = C.ink, shadow = false, fit = true })
				bx = bx - 36
			end
		end
		if is_obj then
			local st_ = ui.icon("i_star", l.x, l.y - 46, 44, C.gold)
			gui.animate(st_, "position.y", gui.get_position(st_).y + 14, gui.EASING_INOUTSINE, 0.7, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		end
	end
	if city == "capital" then
		ui.pan_end()
		hud()
		-- the King's builder, beside the throne
		if st.realm and st.realm.reign then
			ui.button("", 12, 276, 108, 96, function() app.go("build", {}) end, { style = "ghost", name = "map_build" })
			ui.icon("circle", 66, 314, 70, vmath.vector4(0.12, 0.09, 0.06, 0.85))
			ui.img(ui.ui_tex("np_crane"), 38, 286, 56, 56)
			ui.panel("dark", 8, 346, 116, 34)
			ui.text("Build", 8, 349, 116, { font = F.small, align = "center", color = C.gold })
		end
	end
	-- objective banner (under the HUD, clear of the castle)
	local obj = app.objective()
	local ow = math.min(690, ui.str_w(F.small, obj) + 70)
	local oh = ui.text_height(obj, ow - 40, F.small) + 20
	-- the Eastmarch has its river and bridge up top, so its banner sits above the bottom bar
	local oy = (city == "vale") and 300 or (1128 - oh)
	ui.panel("dark", 360 - ow / 2, oy, ow, oh)
	ui.text(obj, 360 - ow / 2 + 20, oy + 10, ow - 40, { font = F.small, color = C.gold, align = "center" })
	-- travel: Act 2 between Thornmere and the Eastmarch; Act 3 anywhere in the realm and beyond
	if st.act >= 2 then
		local tx, ty = 600, (city == "vale") and 1030 or 168
		if city ~= "vale" and city ~= "east" then ty = 168 end
		if city == "east" then ty = 168 end
		ui.button("", tx, ty, 108, 96, function() app.go("travel") end, { style = "ghost" })
		ui.icon("circle", tx + 54, ty + 38, 70, vmath.vector4(0.12, 0.09, 0.06, 0.85))
		ui.icon("i_book", tx + 54, ty + 38, 40, C.gold)
		ui.panel("dark", tx - 4, ty + 70, 116, 34)
		ui.text("Travel", tx - 4, ty + 73, 116, { font = F.small, align = "center", color = C.gold })
	end
	-- the books at a glance: the King's exchequer, or the Duke's treasury (your own purse is on the HUD)
	if st.realm then
		local G = st.realm.reign
		local line, money_ok
		if G then
			line = "Exchequer " .. G.treasury .. "   Levies " .. G.army .. "   Grain " .. (G.grain or 0)
			money_ok = G.treasury >= 0
		else
			local men = 0
			for _, v in pairs(st.war and st.war.troops or {}) do men = men + v end
			line = "Ducal treasury " .. st.prov.treasury .. "   Troops " .. men .. "   Grain " .. math.floor(st.prov.food or 0)
			money_ok = st.prov.treasury >= 0
		end
		local lw = ui.str_w(F.small, line) + 36
		ui.button("", 360 - lw / 2, 168, lw, 38, function() if G then app.go("throne", { tab = "ledger" }) else app.go("realm") end end, { style = "ghost" })
		ui.panel("dark", 360 - lw / 2, 168, lw, 38)
		ui.text(line, 360 - lw / 2, 173, lw, { font = F.small, align = "center", color = money_ok and C.coin or C.bad })
	end
	if st.realm then
		ui.button("", 12, 168, 108, 96, function() app.go("realm") end, { style = "ghost" })
		ui.icon("circle", 66, 206, 70, vmath.vector4(0.12, 0.09, 0.06, 0.85))
		ui.icon("i_crown", 66, 206, 42, C.gold)
		ui.panel("dark", 8, 238, 116, 34)
		ui.text(st.realm.reign and "Throne" or "Realm", 8, 241, 116, { font = F.small, align = "center", color = C.gold })
		if sim.realm.actions_left() > 0 and not st.realm.reign then
			local d = ui.icon("circle", 106, 180, 26, C.bad)
			gui.animate(d, "scale", vmath.vector3(1.3, 1.3, 1), gui.EASING_INOUTSINE, 0.6, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		end
	end
	-- bottom bar
	local bw = 116
	local bar = { { "Journal", "i_book", "journal" }, { "People", "i_person", "people" }, { "Court", "i_crown", "court" }, { "You", "i_sword", "character" }, { "Bag", "i_bag", "bag" } }
	for i, b in ipairs(bar) do
		local bx = 12 + (i - 1) * (bw + 6)
		ui.button("", bx, 1140, bw, 90, function() app.go(b[3], { back = "map" }) end)
		ui.icon(b[2], bx + bw / 2, 1170, 34, C.gold)
		ui.text(b[1], bx, 1190, bw, { font = F.small, align = "center" })
	end
	local gx = 12 + 5 * (bw + 6)
	ui.button("", gx, 1140, 720 - 12 - gx, 90, function() app.go("settings", { from = "map" }) end)
	ui.icon("i_gear", gx + (720 - 12 - gx) / 2, 1185, 46, C.gold)
	if (st.player.pending_perk or 0) > 0 or st.player.points > 0 then
		local d = ui.icon("circle", 12 + 3 * (bw + 6) + bw - 14, 1150, 26, C.bad)
		gui.animate(d, "scale", vmath.vector3(1.3, 1.3, 1), gui.EASING_INOUTSINE, 0.6, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
	end
	app.updater = live
	app.updater_ambient = true
	app.show_toasts()
	if not st.tutorial.map then
		st.tutorial.map = true
	end
	if (st.player.pending_perk or 0) > 0 and not app.has_popup() then app.go("perk") end
end

------------------------------------------------------------------------------
-- LOCATION
------------------------------------------------------------------------------
local ACTIVITIES_EAST = {
	home = { { "Hold council", "council", free = true }, { "Rest", "rest" }, { "Household", "household", free = true }, { "Change gear", "character", free = true } },
	guild = { { "Spar", "spar" }, { "Quest board", "quests" } },
}
-- Highcrown, and the lighter cities of the realm (castle, inn, market)
local ACTIVITIES_CAPITAL = {
	home = { { "Rest", "rest" }, { "Household", "household", free = true }, { "Change gear", "character", free = true }, { "The realm", "realm", free = true } },
	castle = { { "Pay respects", "respects" }, { "The realm", "realm", free = true } },
	market = { { "Trade (haggle)", "trade" }, { "Shop", "shop", free = true }, { "The workshops", "commission", free = true } },
	tavern = { { "Play dice", "dice" }, { "Hear the gossip", "gossip" } },
	chapel = { { "Pray", "pray" }, { "Give alms (5c)", "alms" } },
	guild = { { "Quest board", "quests" }, { "Spar", "spar" } },
	forest = { { "Watch the caravans", "ships" }, { "Ride abroad", "travel", free = true } },
	queens = { { "Sit with the ladies", "ladies" }, { "Household", "household", free = true } },
	gardens = { { "Walk the rose paths", "stroll" }, { "Cut roses (a gift)", "roses" } },
	arena = { { "Fight in the pit", "pit" }, { "Bet on a bout (10c)", "bet" } },     -- (1.4: replaced by the season's programme)
	baths = { { "Soak in the hot pools", "bathe" }, { "Hear the gossip", "gossip" } },
	theatre = { { "See the play", "play" }, { "Take a private box (20c)", "box" } },
}
local ACTIVITIES_LIGHT = {
	castle = { { "Pay your respects", "court_respects" }, { "The house's standing", "realm_house", free = true } },
	tavern = { { "Play dice", "dice" }, { "Hear the gossip", "gossip" }, { "Take a room (rest)", "rest" } },
	market = { { "Shop", "shop", free = true }, { "Trade (haggle)", "trade" } },
}
local ACTIVITIES = {
	home = { { "Rest", "rest" }, { "Household", "household", free = true }, { "Change gear", "character", free = true } },
	market = { { "Trade (haggle)", "trade" }, { "Labour (forge)", "labour" }, { "Shop", "shop", free = true } },
	tavern = { { "Play dice", "dice" } },
	guild = { { "Quest board", "quests" }, { "Spar", "spar" } },
	chapel = { { "Pray", "pray" }, { "Give alms (5c)", "alms" } },
	castle = { { "Pay respects", "respects" }, { "Petition the King", "petition", free = true } },
	forest = { { "Hunt", "hunt" }, { "Explore", "explore" } },
}

-- 1.4: the arena (the Colosseum, once built) has a programme for each season
local ARENA_BEASTS = { "wolf", "boar", "bear", "spider", "harpy", "ogre", "manticore", "basilisk", "wyvern", "minotaur" }
local function arena_acts()
	local HB = sim.hcbuild
	local p = HB.programme() or HB.PROGRAMME.summer
	local acts
	if p.id == "beasts" then acts = { { "Hunt a beast on the sand", "beast" }, { "Bet on the hunters (10c)", "bet" } }
	elseif p.id == "sea" then acts = { { "Watch the sea-fight", "seafight" }, { "Bet on a galley (10c)", "bet" } }
	elseif p.id == "war" then acts = { { "Lead a side in the war games", "wargames" }, { "Bet on a bout (10c)", "bet" } }
	elseif p.id == "champions" then acts = { { "Ride in the tourney", "joust" }, { "Bet on a knight (10c)", "bet" } }
	else acts = { { "Fight in the games", "pit" }, { "Bet on a bout (10c)", "bet" } } end
	if HB.active() then table.insert(acts, { "Hold the games (" .. (HB.built("colosseum") and 300 or 150) .. " crowns)", "host", free = true }) end
	return acts
end

local function do_activity(loc, id)
	local st = S()
	local v = st.visit
	local function done() v.activity_done = true; v.spent = true; app.save() end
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
		-- a name the court already knows counts for more: rank, renown and charm all raise the favour
		local fav = math.min(10, 2 + math.floor(st.rank * 0.75) + math.floor(st.renown / 75) + math.floor(sim.eff("cha") / 5))
		sim.add_favour(fav)
		if st.rank >= 3 then sim.gain_renown(1) end
		app.msg((#names > 0 and ("You attend the court and make yourself useful. " .. table.concat(names, ", ") .. " take note of you.")
			or "The hall is quiet today, but the chamberlain marks your attendance.") .. "\n\n(Royal favour +" .. fav .. ")", "good", "At court")
	elseif id == "petition" then
		local needs = sim.petition_needs()
		if #needs > 0 then
			app.msg("The chamberlain looks you over. \"His Majesty grants provinces to proven servants of the Crown. Come back when you can show:\"\n\n- " ..
				table.concat(needs, "\n- ") .. "\n\nRoyal favour rises when you pay respects at court, serve the Crown in the story, and give gifts to the royal family.", "info", "Petition the King")
		elseif not D.ACT2_READY then
			app.msg("The chamberlain bows. \"His Majesty will hear your petition when the Eastmarch is ready to receive a governor.\"\n\n(Act 2, the governorship, arrives in the next update. Your progress is kept.)", "info", "Petition the King")
		else
			app.popup({ title = "An audience with the King", portrait = nil, scene = "ev_audience",
				text = "King Aldemar studies you for a long moment. \"The Eastmarch. Poor, broken walls, the elves of Aelthir across the river. Every lord I send there fails. Make it rich, keep the border, and you will have earned more than a title.\"",
				buttons = { { "Accept the Eastmarch", function()
					local moved = sim.begin_governorship()
					sim.leave()
					app.save()
					app.go("map")
					app.msg("You ride east with your household" .. (#moved > 0 and (": " .. table.concat(moved, ", ")) or "") ..
						".\n\nGreywatch is poorer than you were told. Each turn is now a season. Hold council at the keep: 3 decrees a season to rebuild, tax, judge and feast.", "level", "Governor of the Eastmarch", nil, "st_act2")
				end }, { "Not yet" } } })
		end
	elseif id == "council" then app.go("council")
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
	elseif id == "commission" then app.go("commission", {})
	elseif id == "realm" then if st.realm then app.go("realm") else app.msg("The realm's business is for its dukes. (Act 3)", "info") end
	elseif id == "throne" then app.go("throne")
	elseif id == "travel" then app.go("travel")
	elseif id == "realm_house" then
		if st.realm and sim.realm.HOUSES[st.city] then app.go("realm", { sel = st.city }) else app.msg("A foreign court: your envoys deal with it from the realm map.", "info") end
	elseif id == "court_respects" then
		done()
		local id2 = st.city
		if st.realm and sim.realm.HOUSES[id2] then
			local gain = 3 + math.floor(sim.eff("cha") / 3)
			sim.realm.opinion(id2, gain, "You paid your respects at their court")
			app.msg("You are received at " .. sim.cities.LIGHT[id2].seat .. " with courtesy. (" .. sim.realm.HOUSES[id2].name .. " opinion +" .. gain .. ")", "good", "At court")
		elseif st.realm and sim.realm.FOREIGN[id2] then
			local f = st.realm.foreign[id2]
			f.rel = math.min(100, f.rel + 4)
			app.msg("The court of " .. sim.realm.FOREIGN[id2].name .. " receives a duke of Aurenthal with ceremony. (Relations +4)", "good", "At court")
		else
			for _, n in ipairs(sim.people_at("castle")) do sim.add_respect(n, 3) end
			app.msg("You are received politely.", "good", "At court")
		end
	elseif id == "gossip" then
		done()
		local id2 = st.city
		local H = st.realm and sim.realm.HOUSES[id2]
		if H and not st.realm.houses[id2].motive_known and math.random() < 0.5 then
			st.realm.houses[id2].motive_known = true
			app.msg("Over the third cup, a steward's man lets it slip: " .. H.motive, "info", "Gossip")
		else
			local known = sim.known_people()
			local n = known[math.random(math.max(1, #known))]
			sim.gain_xp(4)
			app.msg(n and ("They say " .. n.first .. " " .. (n.partner and "is unhappy at home." or "is lonely these days.")) or "Nothing worth repeating tonight.", "info", "Gossip")
		end
	elseif id == "ships" then
		done(); st.player.condition = math.min(100, st.player.condition + 20)
		app.msg("You watch the caravans roll in at dusk: Goldhaven spice, Saltcoast salt, Varrow iron, silk from the Amber Reach. Camels, mules, shouting drovers - a kingdom's wealth on wheels. (Condition +20)", "good", "The caravan yards")
	elseif id == "joust" then
		done()
		if app.on_capital() then
			sim.start_combat("mercenary", { kind = "tourney", name = "A champion of the lists", tier = 3, power = st.player.level + 1 })
		else
			sim.start_combat("mercenary", { kind = "spar", name = "A knight of the lists", tier = math.max(2, math.floor(st.player.level / 3)) })
		end
		app.go("combat", {})
	elseif id == "beast" then
		-- a beast about your own match, from the bestiary
		done()
		local best, bd
		for _, f in ipairs(ARENA_BEASTS) do
			local d = math.abs(D.ENEMIES[f].level - st.player.level)
			if not bd or d < bd or (d == bd and math.random() < 0.5) then best, bd = f, d end
		end
		sim.start_combat(best, { kind = "pit", name = "The " .. D.ENEMIES[best].name:lower() .. " of the games", power = D.ENEMIES[best].level })
		app.go("combat", {})
	elseif id == "wargames" then
		done()
		sim.start_combat(sim.pick({ "mercenary", "deserter", "orc", "robber_knight" }), { kind = "pit", name = "The other side's captain", tier = 3, power = st.player.level })
		app.go("combat", {})
	elseif id == "seafight" then
		done()
		st.player.condition = math.min(100, st.player.condition + 10)
		if st.realm and st.realm.reign then st.realm.reign.stress = math.max(0, st.realm.reign.stress - 6) end
		sim.gain_renown(3); sim.gain_xp(6)
		app.msg("The river roars through the sluices and the arena becomes a lake. Two galleys ram, grapple and burn while fifty thousand people scream themselves hoarse. Nobody will talk of anything else for a month.\n\n(Condition +10, renown +3" .. (st.realm and st.realm.reign and ", stress -6" or "") .. ")", "good", "A sea-fight")
	elseif id == "host" then
		local t, m = sim.hcbuild.host(); app.save(); app.msg(t, m, "The games")
	elseif id == "ladies" then
		done()
		local warmed = {}
		for _, n in ipairs(sim.people_at(loc)) do
			if n.status == "spouse" or n.concubine then sim.add_affection(n, 3); table.insert(warmed, n.first) end
		end
		if st.realm and st.realm.reign then st.realm.reign.stress = math.max(0, st.realm.reign.stress - 5) end
		app.msg("An evening of music, wine and quarrels gently settled. " .. (#warmed > 0 and (table.concat(warmed, ", ") .. " glow" .. (#warmed == 1 and "s" or "") .. " at the attention.") or "The court is quiet tonight.") .. "\n\n(Affection +3" .. (st.realm and st.realm.reign and ", stress -5" or "") .. ")", "love", "The Queen's Court")
	elseif id == "stroll" or id == "play" or id == "box" then
		-- the gardens and the playhouse: everyone here who might fancy you warms to you a little
		if id == "box" then
			if st.coin < 20 then app.msg("The box-keeper looks at your purse and finds you a seat in the pit instead.", "bad") return end
			st.coin = st.coin - 20
		end
		done()
		local warmed = {}
		local amt = id == "box" and 3 or 2
		for _, n in ipairs(sim.people_at(loc)) do
			if n.met and sim.compatible(n) then
				n.attraction = math.min(100, n.attraction + amt + (id == "box" and 2 or 0)); sim.add_affection(n, amt)
				table.insert(warmed, n.first)
			end
		end
		st.player.condition = math.min(100, st.player.condition + 12)
		if st.realm and st.realm.reign then st.realm.reign.stress = math.max(0, st.realm.reign.stress - 4) end
		sim.gain_xp(4)
		local t = ({ stroll = "You walk the rose paths between the fountains. Fans flutter; heads turn.",
			play = "A bawdy comedy about a king and three milkmaids. You laugh in the right places, which the court notices.",
			box = "A velvet box above the stage, a bottle of wine, and the lamps turned low. Nobody in the box watches the play." })[id]
		app.msg(t .. (#warmed > 0 and ("\n\n" .. table.concat(warmed, ", ") .. " noticed you.") or "") .. "\n\n(Condition +12" .. (st.realm and st.realm.reign and ", stress -4" or "") .. ")", "love", (app.loc_def(loc) or {}).name)
	elseif id == "fete_feast" then
		done(); local t, m = sim.reign.attend_feast(st.city); app.msg(t, m, "The feast")
	elseif id == "fete_tourney" then
		done()
		local f = sim.reign.fete(st.city)
		if f then f.done = true end
		sim.start_combat("mercenary", { kind = "tourney", house = st.city, name = "The champion of " .. sim.city_name(st.city), tier = math.max(3, math.floor(st.player.level / 3)), power = st.player.level + 1 })
		app.go("combat", {})
	elseif id == "roses" then
		done(); table.insert(st.inventory.gifts, "flowers"); table.insert(st.inventory.gifts, "flowers")
		app.msg("The head gardener cuts you two armfuls of the King's own roses. (Two bunches of flowers to give.)", "good", "Roses")
	elseif id == "pit" then
		done()
		local tier = math.max(2, math.floor(st.player.level / 3) + 1)
		sim.start_combat(sim.pick({ "bruiser", "mercenary", "deserter" }), { kind = "pit", name = sim.pick({ "The Butcher of Saltgate", "Red Ulla", "Gorm the Ox", "A masked champion", "Two-Axe Hal" }), tier = tier, power = st.player.level })
		app.go("combat", {})
	elseif id == "bet" then
		if st.coin < 10 then app.msg("You haven't ten coin to wager.", "bad") return end
		done()
		if math.random() < 0.45 then st.coin = st.coin + 15; app.msg("Your man gets up when nobody thinks he will. (+15 coin)", "coin", "The arena")
		else st.coin = st.coin - 10; app.msg("Your man goes down in the second bout. (-10 coin)", "bad", "The arena") end
	elseif id == "bathe" then
		done()
		st.player.condition = math.min(100, st.player.condition + 30)
		st.player.hp = sim.maxhp()
		if st.realm and st.realm.reign then st.realm.reign.stress = math.max(0, st.realm.reign.stress - 8) end
		app.msg("Steam, hot stone and a rub-down with oil. Your wounds stop aching.\n\n(Healed, condition +30" .. (st.realm and st.realm.reign and ", stress -8" or "") .. ")", "good", "The bathhouse")
	elseif id == "household" then app.go("household", { back = "location" })
	elseif id == "character" then app.go("character", { back = "location" })
	end
end

local function marker(n)
	if story.wants(n) then return "!", C.gold end
	if n.request and not n.request.accepted then return "?", C.info end
	return nil
end
-- 1.3.1: who she is to you, in the other corner: W a wife, C a concubine, a heart a lover
local function bond_badge(n)
	if n.status == "spouse" then return "W", C.gold end
	if n.concubine then return "C", C.love end
	if n.status == "lover" then return "<3", C.love end
end

SC.location = function(a)
	local st = S()
	local loc = app.loc_def(a.loc)
	local v = st.visit
	if not v or v.loc ~= a.loc then app.go("map") return end
	ui.background(app.loc_bg(loc), 0.1)
	ui.panel("dark", -20, -20, 760, 150)
	ui.text(loc.name, 30, 24, 560, { font = F.head, color = C.gold })
	ui.text(sim.slot_name() .. "  -  " .. loc.desc, 30, 70, 600, { font = F.small })
	help_button(640, 18)
	-- story on arrival
	if a.fresh then
		a.fresh = false
		local sv = story.on_visit(a.loc)
		if sv then
			v.spent = true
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
			app.msg("Tap a person to talk. Each place also has an activity you can do once per visit.\n\nChanged your mind? Go back to the map for free - time only moves on once you've done something here.", "info", "Out and about")
		end
	end
	-- activities
	local acts
	if app.on_capital() then
		acts = ACTIVITIES_CAPITAL[a.loc] or {}
		if a.loc == "arena" then acts = arena_acts() end
	elseif app.on_light() then
		acts = ACTIVITIES_LIGHT[a.loc] or {}
		-- the house's own feast or tourney, if you came for it
		local fete = sim.reign.fete(st.city)
		if a.loc == "castle" and fete and not fete.done then
			acts = { unpack(acts) }
			table.insert(acts, 1, fete.kind == "tourney" and { "Ride in their tourney", "fete_tourney" } or { "Attend the feast", "fete_feast" })
		end
	elseif app.on_east() then acts = ACTIVITIES_EAST[a.loc] or ACTIVITIES[a.loc] or {}
	else acts = ACTIVITIES[a.loc] or {} end
	if a.loc == "castle" and app.on_capital() and st.realm and st.realm.reign then acts = { { "The Throne", "throne", free = true }, { "The realm", "realm", free = true } } end
	-- people: a scrolling gallery above the activities, however many are here
	local people = sim.people_at(a.loc)
	local rival_here = false
	for _, n in ipairs(people) do if n.rival and (not n.humbled or n.humbled <= st.week) and a.loc == "tavern" and not v.dueled then rival_here = true end end
	local act_rows = math.max(1, math.ceil((#acts + (rival_here and 1 or 0)) / 2))
	local by = 1120 - act_rows * 100
	if #people == 0 then
		ui.panel("dark", 60, 300, 600, 90)
		ui.text("Nobody is about at this hour.", 60, 328, 600, { align = "center", color = C.dim })
	end
	local top = 160
	local gy = ui.scroll_begin("loc_people_" .. a.loc, 0, top, 720, by - 14 - top) + 10
	for i, n in ipairs(people) do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local x, y = 36 + col * 224, gy + row * 300
		local talked = v.talked[n.id]
		ui.button("", x, y, 200, 270, function()
			if talked then app.go("profile", { id = n.id, back = { name = "location", args = { loc = a.loc } } })
			else app.go("talk", { id = n.id, loc = a.loc }) end
		end, { style = "ghost" })
		local pn = ui.portrait(n.p, x + 10, y + 10, 180, { tint = talked and vmath.vector4(0.6, 0.6, 0.6, 1) or nil })
		ui.pop(pn, 0.9)
		-- the plaque: the name on one line (shrunk if long), the calling on up to two
		local ph = ui.str_w(F.small, n.prof) > 184 and 104 or 72
		ui.panel("dark", x, y + 194, 200, ph)
		ui.text(n.first, x + 8, y + 200, 184, { font = F.bold, align = "center", fit = true, color = n.rival and C.bad or C.text })
		ui.text(n.prof, x + 8, y + 234, 184, { font = F.small, align = "center", color = C.dim })
		local m, mc = marker(n)
		if m then
			ui.icon("circle", x + 176, y + 24, 46, mc)
			ui.text(m, x + 153, y + 7, 46, { font = F.bold, align = "center", color = C.ink, shadow = false })
		end
		local bb, bc = bond_badge(n)
		if bb then
			ui.icon("circle", x + 24, y + 24, 46, bc)
			ui.text(bb, x + 1, y + 7, 46, { font = F.bold, align = "center", color = C.ink, shadow = false })
		end
	end
	ui.scroll_end(math.ceil(#people / 3) * 300 + 10)
	for i, ac in ipairs(acts) do
		local en = ac.free or not v.activity_done
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		ui.button(ac[1], 36 + col * 330, by + row * 100, 318, 86, function() do_activity(a.loc, ac[2]) end, { enabled = en })
	end
	-- rival duel
	for _, n in ipairs(people) do
		if n.rival and (not n.humbled or n.humbled <= st.week) and a.loc == "tavern" and not v.dueled then
			local ri = #acts
			ui.button("Challenge " .. n.first, 36 + (ri % 2) * 330, by + math.floor(ri / 2) * 100, 318, 86, function()
				v.dueled = true
				sim.start_combat("mercenary", { kind = "rival", name = n.first .. " (rival)", tier = 1 + st.rank })
				app.go("combat", {})
			end, { tint = vmath.vector4(1, 0.65, 0.6, 1) })
		end
	end
	local last = st.slot >= st.slots_max
	local spent = v.activity_done or v.spent or next(v.talked) ~= nil
	if not spent then
		ui.button("Back to map  (no time spent)", 36, 1130, 648, 96, function()
			sim.go_back(); app.save(); app.go("map")
		end, { font = F.bold })
	else
		ui.button(last and "Leave - end the week" or ("Leave  (ends " .. sim.slot_name() .. ")"), 36, 1130, 648, 96, function()
			local function go_on()
				local week_over = sim.leave()
				app.save()
				if week_over then app.end_week() else app.go("map") end
			end
			if last then
				app.popup({ title = "End the week?", text = "This is your last slot. Leaving ends the week.", buttons = { { "End the week", go_on }, { "Stay a while" } } })
			else go_on() end
		end, { font = F.head })
	end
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
	if sim.province.active() and not st.realm and st.prov.crisis and st.crisis_asked ~= st.week then
		st.crisis_asked = st.week
		app.go("map")
		app.food_crisis(after_week)
		return
	end
	if st.pending_battle then
		if sim.province.active() and not st.realm and st.war and st.war.raid then app.go("raid") return end
		st.pending_battle = nil
	end
	local sc = sim.next_scene()
	if sc then
		app.go("map")
		app.msg(sc.text, sc.mood, sc.title, after_week, sc.scene)
		return
	end
	local ev = sim.intrigue.next_event()
	if ev then
		app.save()
		app.go("map")
		app.court_event(ev, after_week)
		return
	end
	-- Act 3: the charter, then whatever the realm's season brought
	if st.charter_ready and not st.realm then
		st.charter_ready = nil
		sim.realm.init()
		app.save()
		app.go("map")
		app.realm_event({ kind = "charter" }, function()
			app.msg("Act 3: The Realm.\n\nYou are one of seven seals. Six great houses watch you, each with its own demand, motive and red line. " ..
				"Open the Realm from the map: three realm actions a season, on top of your Eastmarch council.\n\n" ..
				"Three roads lead to the throne: the Queen's regency, open war, or marriage and the seals.\n\n" ..
				"Your steward, Sir Aldwin Hale, runs the Eastmarch now and sends you its surplus each season - no more raids to answer. You live in your townhouse in Highcrown, the capital, and your household comes with you.",
				"level", "Duke of the Eastmarch", after_week, "ev3_council")
		end)
		return
	end
	local rev = sim.realm.next_event()
	if rev then
		app.save()
		app.go("map")
		app.realm_event(rev, after_week)
		return
	end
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
		local ch = st.story and st.story.ch
		app.popup({ title = title, text = intro, mood = "info", scene = ch and ch >= 1 and ch <= 6 and ("st_ch" .. ch) or nil, buttons = { { "Continue" } } })
		return
	end
	if st.year_done and not st.year_shown then st.year_shown = true; app.go("year") return end
	app.go("map")
end
app.after_week = after_week

SC.week_end = function(a)
	local summary, ranked = a.summary, a.ranked
	ui.background("loc_tavern", 0.55)
	app.header(S().act >= 2 and "The season passes" or "The week passes", nil)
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
	ui.background(a.kind == "midsummer" and "loc_market" or (a.kind == "midwinter" and "title" or "loc_market"), 0.6)
	app.header(f.title, nil)
	local art = ({ spring = "ev_spring_fair", midsummer = "ev_tourney", harvest = "ev_harvest", midwinter = "ev_midwinter" })[a.kind]
	ui.panel("parchment", 30, 140, 660, 380)
	ui.img(ui.scene_tex(art), 50, 156, 620, 230)
	ui.ink(f.text, 60, 396, 600, { font = F.small })
	ui.burst(360, 260, C.gold, 30)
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
		local y = 580
		ui.text("Choose a partner:", 40, 536, 640)
		for i = 1, math.min(4, #cands) do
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
	ui.panel("parchment", 40, 150, 640, 940)
	ui.img(ui.scene_tex("ev_new_year"), 60, 166, 600, 400)
	local y = 590
	for _, s in ipairs(sim.scores()) do
		ui.ink(s[1], 80, y, 360, { font = F.bold })
		ui.ink(tostring(s[2]), 380, y, 260, { align = "right" })
		y = y + 58
	end
	ui.ink("Your story continues - the Vale is yours to keep shaping.", 60, 1050, 600, { align = "center", font = F.small })
	ui.button("Continue", 170, 1100, 380, 100, function() app.go("map") end, { font = F.head })
end
