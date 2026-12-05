-- Title, help, settings and the background creator.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local D = require("game.data")
local U = require("game.util")
local C, F = ui.COL, ui.FONT

------------------------------------------------------------------ title
app.screens.title = function()
	ui.background()
	ui.img(ui.ui_tex("glow"), 60, 150, 600, 600, vmath.vector4(0.25, 0.55, 1, 0.35))
	ui.icon("chart", 360, 380, 150, C.gold)
	ui.text("RAINMAKER", 0, 500, 720, { font = F.title, align = "center", color = C.text })
	ui.text("From fresher to founder to legend", 0, 566, 720, { font = F.body, align = "center", color = C.dim, shadow = false })
	local y = 700
	if app.has_save() then
		ui.button("Continue", 160, y, 400, 90, function() app.load(); app.go("city") end, { style = "gold", font = F.head })
		y = y + 110
	end
	ui.button("New career", 160, y, 400, 84, function()
		if app.has_save() then
			app.popup({ title = "Start over?", text = "Your current career will be replaced.", buttons = {
				{ "Start a new career", function() app.go("create") end, style = "danger" }, { "Keep playing" } } })
		else app.go("create") end
	end, { style = app.has_save() and "secondary" or "gold", font = F.head })
	y = y + 104
	ui.button("How to play", 160, y, 400, 76, function() app.go("help", { back = "title" }) end, { style = "card", icon = "help" })
	y = y + 92
	ui.button("Settings", 160, y, 400, 76, function() app.go("settings", { back = "title" }) end, { style = "card", icon = "gear" })
	ui.text("v0.1 · core loop preview", 0, 1220, 720, { font = F.tiny, align = "center", color = C.faint, shadow = false })
end

------------------------------------------------------------------ help
app.screens.help = function(args)
	ui.background()
	ui.text("How to play", 32, 40, 560, { font = F.title, shadow = false })
	ui.button("Back", 560, 40, 130, 64, function() app.go(args.back or "city") end, { style = "secondary", font = F.small })
	local y0 = ui.scroll_begin("help", 0, 130, 720, 1120)
	local y = y0 + 10
	for _, h in ipairs(app.HELP) do
		local th = ui.text_height(h[2], 610, F.small)
		ui.card(24, y, 672, th + 90)
		ui.text(h[1], 50, y + 20, 620, { font = F.bold, color = C.gold, shadow = false })
		ui.text(h[2], 50, y + 62, 620, { font = F.small, color = C.text, shadow = false })
		y = y + th + 108
	end
	ui.scroll_end(y - y0 + 40)
end

------------------------------------------------------------------ settings
app.screens.settings = function(args)
	ui.background()
	ui.text("Settings", 32, 40, 560, { font = F.title, shadow = false })
	ui.button("Back", 560, 40, 130, 64, function() app.go(args.back or "you") end, { style = "secondary", font = F.small })
	local y = 180
	local function toggle(label, key, after)
		ui.card(24, y, 672, 96)
		ui.text(label, 54, y + 30, 400, { font = F.bold, shadow = false })
		local on = ui.settings[key]
		ui.button(on and "On" or "Off", 520, y + 16, 150, 64, function()
			ui.settings[key] = not ui.settings[key]
			app.save_settings()
			if after then after(ui.settings[key]) end
			app.refresh()
		end, { style = on and "good" or "secondary" })
		y = y + 116
	end
	toggle("Music", "music", function(on)
		if on then msg.post("main:/audio#music", "play_sound") else msg.post("main:/audio#music", "stop_sound") end
	end)
	toggle("Sound effects", "sfx")
	toggle("Vibration", "vibrate", function(on) if on then ui.vibrate(60) end end)
	y = y + 20
	ui.text("Your portrait photo (shown top right) arrives in the polish update.", 48, y, 624, { font = F.small, color = C.dim, shadow = false })
	if sim.state() and sim.state().player then
		ui.button("Save and go to the title screen", 60, 1040, 600, 80, function() app.save(); app.go("title") end, { style = "secondary" })
	end
end

------------------------------------------------------------------ the background creator
local cr
local function reset()
	cr = { name = "", school = "private", ug = "btech", ug_tier = "t2", mba = "none" }
end
local function row(label, y, list, key)
	ui.text(label, 32, y, 400, { font = F.tiny, color = C.faint, shadow = false })
	y = y + 32
	local n = #list
	local w = (656 - (n - 1) * 8) / n
	for i, e in ipairs(list) do
		ui.button(e.name, 32 + (i - 1) * (w + 8), y, w, 70, function() cr[key] = e.id; app.refresh() end,
			{ style = cr[key] == e.id and "gold" or "card", font = F.tiny })
	end
	local sel
	for _, e in ipairs(list) do if e.id == cr[key] then sel = e end end
	ui.text(sel and sel.desc or "", 32, y + 78, 656, { font = F.tiny, color = C.dim, shadow = false })
	return y + 120
end

app.screens.create = function()
	if not cr then reset() end
	ui.background()
	ui.text("Your story so far", 32, 36, 656, { font = F.title, shadow = false })
	ui.text("Where you studied sets where you start. Nothing here locks you out of anything.", 32, 98, 656, { font = F.small, color = C.dim, shadow = false })
	local y = 160
	ui.text("YOUR NAME", 32, y, 300, { font = F.tiny, color = C.faint, shadow = false })
	app.text_field("name", 32, y + 32, 656, 72, function() return cr.name end, function(v) cr.name = v end, 22)
	if cr.name == "" and app.editing ~= "name" then ui.text("Tap to type (default: Arjun Mehra)", 52, y + 56, 600, { font = F.small, color = C.faint, shadow = false }) end
	y = y + 124
	y = row("School", y, D.SCHOOL, "school")
	y = row("Undergraduate degree", y, D.UG, "ug")
	y = row("College", y, D.UG_TIER, "ug_tier")
	y = row("MBA", y, D.MBA, "mba")
	-- preview
	local b = sim.background(cr)
	ui.card(24, y + 4, 672, 190, C.card)
	ui.text("You start at " .. D.FIRM .. ", Gurgaon, aged " .. b.age .. ", as", 48, y + 22, 624, { font = F.small, color = C.dim, shadow = false })
	ui.text(D.TITLES[b.title].name .. " · " .. U.money(b.salary) .. " a year", 48, y + 54, 624, { font = F.bold, color = C.gold, shadow = false, fit = true })
	local sk = b.skills
	local line = string.format("Product %d · Sales %d · Marketing %d · Finance %d · Leadership %d", sk.product, sk.sales, sk.marketing, sk.finance, sk.people)
	ui.text(line, 48, y + 96, 624, { font = F.tiny, shadow = false, fit = true })
	ui.text(string.format("Charisma %d · Network %d contacts · Savings %s", b.charisma, 2 + math.floor(b.network / 6), U.money(b.savings)), 48, y + 130, 624, { font = F.tiny, color = C.dim, shadow = false, fit = true })
	ui.button("Start my career", 120, 1150, 480, 92, function()
		app.stop_text()
		local opts = U.copy(cr)
		sim.new_game(opts)
		reset()
		app.save()
		app.go("city")
		app.popup({ title = "Day one", portrait = sim.state().corp.boss.pt, name = sim.state().corp.boss.name, text = "Welcome to " .. D.FIRM .. ". I'm " .. sim.state().corp.boss.name .. ", your boss. " ..
			"Deliver, help us win deals, and you'll go far. The annual appraisal is in Q4, January to March.\n\nEach quarter you get five time slots. Tap a place on the map to spend one.",
			buttons = { { "Let's go" } } })
	end, { style = "gold", font = F.head })
	ui.button("Back", 24, 1166, 84, 60, function() app.stop_text(); app.go("title") end, { style = "secondary", font = F.tiny })
end
