-- Title, making your Devil, the wager, choosing your five, settings, help and the ending.
local ui = require("game.ui"); local app = require("game.app"); local sim = require("game.sim")
local W = require("game.women"); local D = require("game.data")
local C, F = ui.COL, ui.FONT
local S = app.screens

S.title = function()
	ui.img(ui.bg_tex("title"), -40, -110, 800, 1500)
	ui.text("The", 40, 120, 640, { font = F.head, align = "center", color = C.gold })
	ui.text("Gentleman", 20, 156, 680, { font = { name = "title", size = 46, m = "gloock" }, align = "center" })
	ui.text("He only ever wants a small favour.", 40, 226, 640, { font = F.small, align = "center", color = C.dim })
	local y = 930
	if app.has_save() then ui.button("Continue", 110, y, 500, 92, function() app.load(); if sim.state().over then app.go("ending") else app.go("home"); app.next() end end); y = y + 108 end
	ui.button("New wager", 110, y, 500, 92, function()
		if app.has_save() then app.popup({ title = "Start again?", text = "This replaces the wager you're playing.", buttons = { { "Start again", function() S._new() end }, { "Keep playing it", nil } } }) else S._new() end
	end, { style = app.has_save() and "secondary" or "primary" }); y = y + 108
	ui.button("Settings", 110, y, 242, 72, function() app.go("settings", { back = "title" }) end, { style = "secondary", font = F.small })
	ui.button("How it works", 368, y, 242, 72, function() app.go("help", { back = "title" }) end, { style = "secondary", font = F.small })
end
function S._new()
	local L = sys.load(app.LEGACY)
	S.draft = { name = D.NAMES[math.random(#D.NAMES)], temper = "lord", vices = { drink = true, cards = true }, home = "club", clothes = "suit", hat = "fedora", eyes = "ember", tell = "warm", companion = "mira" }
	S.leg = L.n and L or nil
	app.go("make", { step = 1 })
end

------------------------------------------------------------------ making him
local STEPS = { "Who you are", "Your temperament", "Your vices", "Where you live", "Someone at home" }
local function row(opts, y, cur, set, h)
	local w = (656 - (#opts - 1) * 10) / #opts
	for i, o in ipairs(opts) do
		ui.button(o.name, 32 + (i - 1) * (w + 10), y, w, h or 60, function() set(o.id); app.refresh() end, { style = "card", selected = cur == o.id, font = F.tiny })
	end
	return y + (h or 60) + 14
end
local function choice(o, y, h, on, cb, pic)
	local n = ui.panel("card", 32, y, 656, h, on and C.card3 or C.card)
	if on then ui.panel("outline", 32, y, 656, h, C.ember) end
	local x, w = 54, 612
	if pic then pic(40, y + 8, h - 16); x = 40 + h; w = 656 - h - 24 end
	ui.text(o.name, x, y + 14, w, { font = F.head, fit = true })
	local _, th = ui.text(o.t, x, y + 54, w, { font = F.tiny, color = C.dim })
	if o.r then ui.text(o.r, x, y + 58 + th, w, { font = F.tiny, color = C.gold }) end
	ui.hit(32, y, 656, h, cb, "pick " .. o.id)
end
S.make = function(a)
	local d, st = S.draft, a.step
	ui.background()
	ui.text(STEPS[st], 110, 26, 500, { font = F.title, align = "center", fit = true })
	app.back(st == 1 and "title" or "make", st > 1 and { step = st - 1 } or nil)
	app.pips(312, 90, st, 5, C.ember, 12)
	if st == 1 then
		app.devil(d, 170, 116, 380)
		ui.button("Dice", 590, 440, 98, 60, function()
			local r = function(l) return l[math.random(#l)].id end
			d.clothes, d.hat, d.eyes, d.tell, d.name = r(D.CLOTHES), r(D.HATS), r(D.EYES), r(D.TELLS), D.NAMES[math.random(#D.NAMES)]; app.refresh()
		end, { style = "secondary", font = F.small })
		app.text_field("name", 110, 536, 500, 70, function() return d.name end, function(v) d.name = v end, 20)
		local y = app.section("What you wear", 626)
		local a1, a2 = {}, {}
		for i, c in ipairs(D.CLOTHES) do table.insert(i <= 3 and a1 or a2, c) end
		y = row(a1, y, d.clothes, function(v) d.clothes = v end, 54) - 4
		y = row(a2, y, d.clothes, function(v) d.clothes = v end, 54)
		ui.text(sim.idx(D.CLOTHES, d.clothes).r, 32, y - 4, 656, { font = F.tiny, color = C.gold }); y = y + 28
		y = app.section("On your head", y); y = row(D.HATS, y, d.hat, function(v) d.hat = v end, 54)
		y = app.section("Your eyes", y); y = row(D.EYES, y, d.eyes, function(v) d.eyes = v end, 54)
		y = app.section("The one thing that's wrong", y); y = row(D.TELLS, y, d.tell, function(v) d.tell = v end, 54)
	elseif st == 2 then
		for i, t in ipairs(D.TEMPER) do choice(t, 130 + (i - 1) * 190, 178, d.temper == t.id, function() d.temper = t.id; app.refresh() end) end
	elseif st == 3 then
		ui.text("Pick two. Each is something you can do with a move.", 40, 120, 640, { font = F.small, color = C.dim, align = "center" })
		for i, v in ipairs(D.VICES) do
			choice(v, 170 + (i - 1) * 180, 166, d.vices[v.id], function()
				if d.vices[v.id] then d.vices[v.id] = nil else local n = 0; for _ in pairs(d.vices) do n = n + 1 end; if n < 2 then d.vices[v.id] = true else ui.sfx("deny") end end
				app.refresh()
			end, function(x, y, s) ui.icon(v.icon, x + s / 2, y + s / 2, 64, C.ember) end)
		end
	elseif st == 4 then
		for i, h in ipairs(D.HOMES) do
			local x, y = 32 + ((i - 1) % 2) * 333, 124 + math.floor((i - 1) / 2) * 258
			local on = d.home == h.id
			ui.cover(ui.bg_tex(h.id), x, y, 323, 246); ui.img(ui.ui_tex("fade"), x, y + 96, 323, 150)
			if on then ui.panel("outline", x - 2, y - 2, 327, 250, C.ember) end
			ui.text(h.name, x + 14, y + 200, 296, { font = F.bold, fit = true })
			ui.hit(x, y, 323, 246, function() d.home = h.id; app.refresh() end, "pick " .. h.id)
		end
		local h = sim.idx(D.HOMES, d.home)
		local _, th = ui.text(h.t, 40, 908, 640, { font = F.small, color = C.dim, align = "center" })
		ui.text(h.r, 40, 914 + th, 640, { font = F.small, color = C.gold, align = "center" })
	else
		ui.text("She'll owe you nothing. Hers is the only good opinion you can't have arranged.", 40, 116, 640, { font = F.small, color = C.dim, align = "center" })
		for i, c in ipairs(D.COMPANIONS) do
			choice({ id = c.id, name = c.name .. ", " .. c.age, t = c.who .. ". " .. c.t }, 190 + (i - 1) * 222, 210, d.companion == c.id, function() d.companion = c.id; app.refresh() end,
				function(x, y, s) app.photo(app.pic(c.id), x, y, s - 20, s, { fy = 0.15 }) end)
		end
		choice({ id = "nobody", name = "Nobody", t = "You've tried it. You outlive the furniture." }, 862, 120, d.companion == nil, function() d.companion = nil; app.refresh() end)
	end
	local nv = 0; for _ in pairs(d.vices) do nv = nv + 1 end
	ui.button(st < 5 and "Next" or "Meet Mrs Vane", 110, 1150, 500, 90, function()
		if st < 5 then app.go("make", { step = st + 1 }) else
			sim.new(d, S.leg, { chaos = app.opts.chaos, janta = app.opts.janta }); S.sel = {}; app.go("wager_intro")
		end
	end, { enabled = (st ~= 3 or nv == 2) and #d.name > 0 })
end

S.wager_intro = function()
	local st = sim.state()
	ui.background()
	app.photo("vane_p", 0, -60, 720, 600, { fy = 0.1 }); ui.img(ui.ui_tex("fade"), 0, 340, 720, 203)
	ui.text("The wager", 40, 470, 640, { font = F.title, align = "center" })
	local _, th = ui.text(D.VANE.open, 50, 544, 620, { font = F.small, color = C.dim, align = "center" })
	local y = 560 + th
	for _, c in ipairs(st.commissions) do
		ui.card(32, y, 656, 104); app.power(c.power, 52, y + 26, 52)
		ui.text(D.COMMISSION[c.power][1], 124, y + 16, 550, { font = F.bold, fit = true }); ui.text(D.COMMISSION[c.power][2], 124, y + 54, 550, { font = F.tiny, color = C.dim })
		y = y + 114
	end
	ui.button("Choose your five", 110, 1150, 500, 90, function() app.go("choose", { i = 1 }) end)
end

------------------------------------------------------------------ choosing the five: one big portrait at a time
S.choose = function(a)
	local st, i = sim.state(), a.i
	local w = W.list[i]
	local sel, n = S.sel, 0
	for _ in pairs(sel) do n = n + 1 end
	ui.background()
	app.photo(app.pic(w.id), 0, -80, 720, 800, { fy = 0.1 }); ui.img(ui.ui_tex("fade"), 0, 420, 720, 303)
	ui.swiper(0, 80, 720, 560, function() end, function(dx) if math.abs(dx) > 60 then ui.sfx("swipe"); app.go("choose", { i = (i - 1 + (dx < 0 and 1 or -1)) % #W.list + 1 }) end end)
	ui.button("←", 14, 330, 64, 80, function() app.go("choose", { i = (i - 2) % #W.list + 1 }) end, { style = "secondary", name = "prev", tint = vmath.vector4(0.08, 0.05, 0.06, 0.7) })
	ui.button("→", 642, 330, 64, 80, function() app.go("choose", { i = i % #W.list + 1 }) end, { style = "secondary", name = "next", tint = vmath.vector4(0.08, 0.05, 0.06, 0.7) })
	local wants = false
	for _, c in ipairs(st.commissions) do if c.power == w.power then wants = true end end
	ui.text(i .. " of " .. #W.list, 560, 24, 140, { font = F.tiny, align = "right", shadow = true })
	ui.text(w.name, 40, 596, 640, { font = F.title, fit = true })
	ui.text(w.age .. " · " .. w.from, 40, 654, 640, { font = F.small, color = C.dim })
	ui.text(w.line, 40, 690, 640, { font = F.bold, color = C.gold, fit = true })
	local _, th = ui.text(w.hook, 40, 734, 640, { font = F.body })
	local y = 750 + th
	ui.text("What she wants", 40, y, 300, { font = F.tiny, color = C.faint }); local _, t2 = ui.text(w.want, 40, y + 26, 640, { font = F.small, color = C.dim })
	y = y + 42 + t2
	app.power(w.power, 40, y, 36); ui.text("Pays in " .. D.PNAME[w.power] .. (wants and ", which Mrs Vane's wager needs" or ""), 88, y + 5, 580, { font = F.small, color = wants and C.gold or C.dim, fit = true })
	local on = sel[w.id]
	ui.button(on and "Leave her be" or "Back her", 40, 976, 640, 84, function() if on then sel[w.id] = nil else sel[w.id] = true; ui.sfx("good") end; app.refresh() end, { style = on and "secondary" or "primary", enabled = on or n < 5 })
	-- the five so far
	local x = 40
	for _, v in ipairs(W.list) do if sel[v.id] then app.face(app.pic(v.id), x, 1084, 76, { bg = C.bg }); local id = v.id; ui.hit(x, 1084, 76, 76, function() for k, q in ipairs(W.list) do if q.id == id then app.go("choose", { i = k }) end end end, "sel " .. id); x = x + 84 end end
	for _ = n + 1, 5 do ui.img(ui.ui_tex("ring"), x, 1084, 76, 76, C.line); x = x + 84 end
	if n < 5 then ui.button("Choose for me", 470, 1086, 210, 72, function() S.sel = {}; for _, id in ipairs(sim.suggest()) do S.sel[id] = true end; app.refresh() end, { style = "secondary", font = F.small }) end
	-- which commissions are covered
	local miss = {}
	for _, c in ipairs(st.commissions) do local ok = false; for _, v in ipairs(W.list) do if sel[v.id] and v.power == c.power then ok = true end end; if not ok then miss[#miss + 1] = D.PNAME[c.power] end end
	if n == 5 then
		ui.button("Begin", 470, 1080, 210, 84, function()
			local function go() local ids = {}; for _, v in ipairs(W.list) do if S.sel[v.id] then ids[#ids + 1] = v.id end end; sim.begin(ids); app.save(); app.go("home"); S._welcome() end
			if #miss > 0 then app.popup({ title = "You can't win like this", text = "None of your five pays in " .. table.concat(miss, " or ") .. ", and the wager needs it.", buttons = { { "Change someone", nil }, { "Play anyway", go } } }) else go() end
		end)
	end
	ui.text(#miss == 0 and "Your five can deliver all three commissions." or "Still needed for the wager: " .. table.concat(miss, ", ") .. ".", 40, 1190, 640, { font = F.small, color = #miss == 0 and C.good or C.warn, align = "center" })
end
function S._welcome()
	app.popup({ title = "The arrangement", text = "You own nothing. You never have. Whatever you give her is paid for with a favour that somebody else owes you.\n\nSo go into town and be useful. You've three moves a season, and a gentleman's always welcome.", mood = "scene", buttons = { { "Into town", function() app.go("town") end } } })
end

------------------------------------------------------------------ settings and help
S.settings = function(a)
	ui.background()
	ui.text("Settings", 110, 26, 500, { font = F.title, align = "center" }); app.back(a.back or "title")
	local y = 140
	local function toggle(name, t, get, set)
		local th = t and ui.text_height(t, 470, F.tiny) or 0
		local h = math.max(84, 62 + th)
		ui.card(32, y, 656, h); ui.text(name, 54, y + 18, 440, { font = F.bold }); if t then ui.text(t, 54, y + 52, 470, { font = F.tiny, color = C.dim }) end
		ui.button(get() and "On" or "Off", 560, y + h / 2 - 28, 108, 56, function() set(not get()); app.save_settings(); app.refresh() end, { style = get() and "primary" or "secondary", font = F.small, name = name }); y = y + h + 12
	end
	toggle("Music", nil, function() return ui.settings.music end, function(v) ui.settings.music = v; msg.post("main:/audio#music", v and "play_sound" or "stop_sound") end)
	toggle("Sound effects", nil, function() return ui.settings.sfx end, function(v) ui.settings.sfx = v end)
	toggle("Vibration", nil, function() return ui.settings.vibrate end, function(v) ui.settings.vibrate = v end)
	toggle("Janta version", "For showing other people: no seduction, no nights and no private photographs.", function() return app.opts.janta end, function(v) app.opts.janta = v; if sim.state() then sim.state().janta = v end end)
	ui.card(32, y, 656, 150); ui.text("Chaos", 54, y + 16, 400, { font = F.bold }); ui.text("How often things happen, and how good Mrs Vane is.", 54, y + 50, 610, { font = F.tiny, color = C.dim })
	for i, c in ipairs(D.CHAOS) do ui.button(c[2], 54 + (i - 1) * 206, y + 82, 196, 54, function() app.opts.chaos = c[1]; if sim.state() then sim.state().chaos = c[1] end; app.save_settings(); app.refresh() end, { style = "card", selected = app.opts.chaos == c[1], font = F.small }) end
	y = y + 166
	if a.back ~= "title" and sim.state() then
		ui.button("Start a new wager", 110, y, 500, 76, function() app.popup({ title = "Walk away?", text = "Mrs Vane will be insufferable.", buttons = { { "Walk away", function() S._new() end }, { "Stay", nil } } }) end, { style = "secondary" }); y = y + 90
		ui.button("Back to the title", 110, y, 500, 76, function() app.save(); app.go("title") end, { style = "secondary" }); y = y + 90
	end
	S.taps = S.taps or 0
	ui.text("The Gentleman " .. app.VERSION, 40, 1216, 640, { font = F.tiny, color = C.faint, align = "center" })
	ui.hit(160, 1196, 400, 70, function() S.taps = S.taps + 1; if S.taps >= 5 then app.refresh() end end, "version")
	if S.taps >= 5 and a.back ~= "title" and sim.state() then
		for i, yr in ipairs({ 6, 12, 18 }) do ui.button("Jump to year " .. yr, 32 + (i - 1) * 222, 1120, 212, 64, function()
			local auto = require("game.auto"); local s = sim.state(); local g = 0
			while sim.year() < yr and not s.over and g < 80 do auto.season("good"); g = g + 1 end
			s.queue = {}; app.save(); app.go("home")
		end, { style = "secondary", font = F.tiny }) end
	end
end
S.help = function(a)
	ui.background()
	ui.text("How it works", 110, 26, 500, { font = F.title, align = "center" }); app.back(a.back or "title", a.args)
	local y0 = ui.vscroll_begin("help", 0, 112, 720, 1168)
	local y = y0 + 10
	for _, h in ipairs(D.HELP) do
		local th = ui.text_height(h[2], 612, F.small)
		ui.card(32, y, 656, th + 84); ui.text(h[1], 54, y + 18, 612, { font = F.head, color = C.gold }); ui.text(h[2], 54, y + 62, 612, { font = F.small, color = C.dim })
		y = y + th + 98
	end
	ui.vscroll_end(y - y0 + 40)
end

------------------------------------------------------------------ the end
S.ending = function(a)
	local st = sim.state()
	local i = a.i or 0
	ui.background()
	if i == 0 then
		local n = sim.delivered()
		ui.img(ui.bg_tex("title"), -40, -110, 800, 1500, vmath.vector4(0.6, 0.6, 0.6, 1))
		local t, s
		if st.over == "won" then t = "You've won"; s = "Three commissions, year " .. sim.year() .. ". Mrs Vane puts down her glass. 'The usual stakes,' she says, and hands over an umbrella. You'd wondered where that had got to."
		elseif st.over == "lost" then t = "Mrs Vane wins"; s = "'That's three,' she says, 'and you with " .. n .. ".' She's very gracious. She'll be gracious about it for a hundred years. 'Same again?'"
		else t = "Time"; s = "Twenty years, to the day. You've delivered " .. n .. ". She's delivered " .. st.vane.done .. ". 'A draw's so dull,' says Mrs Vane. 'Let's not call it anything.'" end
		ui.text(t, 40, 420, 640, { font = F.title, align = "center", color = st.over == "won" and C.gold or C.text }); ui.text(s, 50, 496, 620, { align = "center" })
		ui.text("You helped " .. st.stats.jobs .. " people in town, opened " .. st.stats.gates .. " gates and asked for " .. st.stats.asks .. " things back." .. (#st.children > 0 and " You've " .. (#st.children == 1 and "a daughter." or #st.children .. " daughters.") or ""), 50, 720, 620, { font = F.small, color = C.dim, align = "center" })
		ui.button("What became of them", 110, 1060, 500, 90, function() app.go("ending", { i = 1 }) end)
		return
	end
	local id = st.picked[i]
	if id then
		local w = W.by_id[id]
		local k, t = sim.fate(id)
		app.photo(app.pic(id), 0, -80, 720, 860, { fy = 0.1 }); ui.img(ui.ui_tex("fade"), 0, 480, 720, 303)
		ui.text(w.name, 40, 690, 640, { font = F.title, fit = true }); ui.text(sim.rung_name(id) .. " · " .. sim.role(id), 40, 750, 640, { font = F.small, color = C.gold, fit = true })
		ui.text(t, 40, 804, 640, {})
		ui.button(i < #st.picked and "Next" or "And you?", 110, 1140, 500, 90, function() app.go("ending", { i = i + 1 }) end)
	else
		local L = sim.legacy_next()
		app.devil(st.devil, 170, 150, 380)
		ui.text(st.devil.name, 40, 570, 640, { font = F.title, align = "center", fit = true })
		ui.text("You put on your hat. Somewhere a telephone's ringing, and somebody on the other end needs something very small.", 50, 640, 620, { align = "center" })
		local t = (L.card and "You keep one debt: " .. L.card.name .. "." or "You keep nothing.") .. (L.daughter and " Your daughter says that she'd like to help." or "") .. " Mrs Vane will be a little faster next time."
		ui.text(t, 50, 800, 620, { font = F.small, color = C.gold, align = "center" })
		ui.button("Same again?", 110, 960, 500, 90, function()
			sys.save(app.LEGACY, L); S.leg = L
			S.draft = st.devil; S.draft.companion = S.draft.companion
			app.go("make", { step = 1 })
		end)
		ui.button("Keep playing this one", 110, 1064, 500, 76, function() sim.keep_playing(); st.ended = nil; app.save(); app.go("home") end, { style = "secondary" })
		ui.button("Back to the title", 110, 1154, 500, 76, function() app.save(); app.go("title") end, { style = "secondary" })
	end
end
