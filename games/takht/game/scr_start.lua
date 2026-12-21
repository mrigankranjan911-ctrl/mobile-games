-- Title, making yourself, settings, help, and the end of a life.
local ui = require("game.ui"); local app = require("game.app"); local sim = require("game.sim"); local D = require("game.data"); local W = require("game.women")
local C, F = ui.COL, ui.FONT
local S = app.screens

S.title = function()
	ui.img(ui.bg_tex("title"), -40, -110, 800, 1556)
	ui.text("Takht", 20, 800, 680, { font = F.title, align = "center", color = C.gold }); ui.text("The throne, or the bier.", 40, 868, 640, { font = F.small, align = "center", color = C.text, shadow = true })
	local y = 950
	if app.has_save() then ui.button("Continue", 110, y, 500, 88, function() app.load(); local s = sim.state(); if s.over then app.go("ending", { p = 1 }) elseif s.bt then app.go("battle") elseif s.phase == "war" then app.go(s.side and "war" or "side") else app.go("home"); app.next() end end); y = y + 102 end
	local function fresh() S.draft = { name = D.NAMES[math.random(#D.NAMES)], birth = "rajput", gift = "cha", flaw = "proud", face = app.random_face() }; app.go("make", { step = 1 }) end
	ui.button("New life", 110, y, 500, 88, function() if app.has_save() then app.popup({ title = "Begin again?", text = "This replaces the life you're living.", buttons = { { "Begin again", fresh }, { "Keep it", nil } } }) else fresh() end end, { style = app.has_save() and "secondary" or "primary" }); y = y + 102
	ui.button("Settings", 110, y, 242, 70, function() app.go("settings", { back = "title" }) end, { style = "secondary", font = F.small }); ui.button("How it works", 368, y, 242, 70, function() app.go("help", { back = "title" }) end, { style = "secondary", font = F.small })
end

local function choice(o, y, h, on, cb)
	ui.panel("card", 24, y, 672, h, on and C.card3 or C.card); if on then ui.panel("outline", 24, y, 672, h, C.gold) end
	ui.text(o.name, 46, y + 12, 628, { font = F.head, fit = true }); local _, th = ui.text(o.t, 46, y + 52, 628, { font = F.tiny, color = C.dim }); if o.r then ui.text(o.r, 46, y + 54 + th, 628, { font = F.tiny, color = C.gold }) end
	ui.hit(24, y, 672, h, cb, "pick " .. o.id)
end
S.make = function(a)
	local d, st = S.draft, a.step; local f = d.face
	ui.background(); app.back(st == 1 and "title" or "make", st > 1 and { step = st - 1 } or nil)
	ui.text(({ "Who you are", "What you were born", "What you've got" })[st], 110, 22, 500, { font = F.title, align = "center", fit = true })
	if st == 1 then
		ui.panel("card", 190, 94, 340, 372, C.card); ui.clip_begin(194, 98, 332, 364); app.me(f, 196, 92, 330); ui.clip_end(); ui.panel("outline", 190, 94, 340, 372, C.line)
		ui.button("Dice", 560, 398, 130, 64, function() d.face = app.random_face(); d.name = D.NAMES[math.random(#D.NAMES)]; app.refresh() end, { style = "secondary", font = F.small })
		app.text_field("name", 110, 478, 500, 66, function() return d.name end, function(v) d.name = v end, 16)
		local y = 560
		for _, r in ipairs(app.FACE) do
			local i = 1; for k, v in ipairs(r.o) do if v == f[r.k] then i = k end end; local function turn(n) f[r.k] = r.o[(i - 1 + n) % #r.o + 1]; app.refresh() end
			ui.button("←", 24, y, 84, 62, function() turn(-1) end, { style = "secondary", name = "prev " .. r.k }); ui.text(r.name, 118, y + 8, 484, { font = F.small, align = "center" }); ui.text(i .. " of " .. #r.o, 118, y + 36, 484, { font = F.tiny, color = C.faint, align = "center" }); ui.button("→", 612, y, 84, 62, function() turn(1) end, { style = "secondary", name = "next " .. r.k }); y = y + 72
		end
		local function sw(label, list, key) ui.text(label, 24, y + 14, 110, { font = F.tiny, color = C.dim }); for i, c in ipairs(list) do local x = 134 + (i - 1) * 70; if f[key] == i then ui.img(ui.ui_tex("circle"), x - 4, y - 2, 60, 60, C.gold) end; ui.img(ui.ui_tex("circle"), x, y + 2, 52, 52, vmath.vector4(c[1], c[2], c[3], 1)); ui.hit(x - 6, y - 4, 66, 64, function() f[key] = i; app.refresh() end, key .. i) end; y = y + 62 end
		sw("Skin", app.SKIN, "skin"); sw("Hair", app.HAIR, "hair"); sw("Turban", app.CLOTH, "cloth"); sw("Robe", app.CLOTH, "robe")
	elseif st == 2 then for i, b in ipairs(D.BIRTH) do choice(b, 110 + (i - 1) * 160, 146, d.birth == b.id, function() d.birth = b.id; app.refresh() end) end
		ui.text("You're eighteen. It's the spring of 1652, and you work for a small landlord near Arrah, in Bihar. Nobody's ever heard of you.", 50, 780, 620, { font = F.small, color = C.dim, align = "center" })
	else
		local y = app.section("A gift: +12", 100)
		for _, g in ipairs(D.GIFT) do local on = d.gift == g.id; ui.panel("card", 24, y, 672, 78, on and C.card3 or C.card); if on then ui.panel("outline", 24, y, 672, 78, C.gold) end; ui.icon(sim.idx(D.TRAITS, g.id).icon, 62, y + 39, 40, C.gold); ui.text(g.name .. "  ·  " .. D.TN[g.id], 100, y + 11, 580, { font = F.bold, fit = true }); ui.text(g.t, 100, y + 44, 580, { font = F.tiny, color = C.dim, fit = true }); ui.hit(24, y, 672, 78, function() d.gift = g.id; app.refresh() end, "pick " .. g.id); y = y + 88 end
		y = app.section("A flaw", y + 12)
		for _, g in ipairs(D.FLAW) do local on = d.flaw == g.id; ui.panel("card", 24, y, 672, 100, on and C.card3 or C.card); if on then ui.panel("outline", 24, y, 672, 100, C.gold) end; ui.text(g.name, 46, y + 10, 620, { font = F.bold }); ui.text(g.t, 46, y + 42, 628, { font = F.tiny, color = C.dim, fit = true }); ui.text(g.r, 46, y + 67, 628, { font = F.tiny, color = C.gold, fit = true }); ui.hit(24, y, 672, 100, function() d.flaw = g.id; app.refresh() end, "pick " .. g.id); y = y + 110 end
	end
	ui.button(st < 3 and "Next" or "Begin", 110, 1180, 500, 84, function()
		if st < 3 then app.go("make", { step = st + 1 }) return end
		local L = sys.load(app.LEGACY); sim.new(d, L.n and L or nil, { chaos = app.opts.chaos, janta = app.opts.janta, childbirth = app.opts.childbirth }); app.save(); app.go("home")
		app.popup({ place = "village", title = "Arrah, 1652", mood = "scene", text = (L.n and "They still tell stories of an emperor called " .. tostring(L.name) .. ", in the old days, or the days to come. Your grandmother says you've his chin.\n\n" or "") .. "An old emperor sits in Delhi. He's built the most beautiful tomb in the world, and his four sons are very polite to one another.\n\nYou've a borrowed sword, one good coat and four moves a season. Work, learn, and be noticed.", buttons = { { "Get up, it's morning" } } })
	end, { enabled = #d.name > 0 })
end

S.settings = function(a)
	ui.background(); app.back(a.back or "title"); ui.text("Settings", 110, 22, 500, { font = F.title, align = "center" }); local s = ui.settings; local y = 130
	local function tog(l, t, v, cb) ui.card(24, y, 672, 104); ui.text(l, 46, y + 16, 440, { font = F.bold }); ui.text(t, 46, y + 54, 460, { font = F.tiny, color = C.dim, fit = true }); ui.button(v and "On" or "Off", 530, y + 20, 144, 64, function() cb(); app.save_settings(); app.refresh() end, { style = v and "good" or "secondary", name = "set " .. l }); y = y + 116 end
	tog("Music", "Sitar, tanpura and pakhawaj", s.music, function() s.music = not s.music; msg.post("main:/audio#music", s.music and "play_sound" or "stop_sound") end); tog("Sounds", "Taps, bells and guns", s.sfx, function() s.sfx = not s.sfx end); tog("Vibration", "On the big moments", s.vibrate, function() s.vibrate = not s.vibrate end)
	tog("Death in childbirth", "Rare, and always warned of. Takes effect at once", app.opts.childbirth, function() app.opts.childbirth = not app.opts.childbirth; if sim.state() then sim.state().cbd = app.opts.childbirth end end)
	tog("Public version", "A royal court, with no private portraits. For the next life", app.opts.janta, function() app.opts.janta = not app.opts.janta end)
	y = app.section("How wild is fate?", y + 12); for i, c in ipairs({ { "calm", "Calm" }, { "normal", "Normal" }, { "wild", "Wild" } }) do ui.button(c[2], 24 + (i - 1) * 228, y, 216, 70, function() app.opts.chaos = c[1]; if sim.state() then sim.state().chaos = c[1] end; app.save_settings(); app.refresh() end, { style = "card", selected = app.opts.chaos == c[1] }) end
	ui.text("Calm: fewer failed rains, plots and raids. Wild: expect them.", 24, y + 84, 672, { font = F.tiny, color = C.dim })
	ui.button("Credits", 24, y + 140, 672, 70, function() app.popup({ title = "Credits", text = "Design and idea: Mrigank Ranjan. Built with Claude. Portraits and places by Nyx (ChatGPT). Miniatures, the map and icons drawn in code. Music and sounds synthesised for this game. Fonts: Gloock and Inter, SIL Open Font License. Made with Defold.\n\nThe princes, Jahanara, Roshanara and a few others lived. What happens to them here is invented.", buttons = { { "Close" } } }) end, { style = "secondary" })
	local dev = ui.text("Takht " .. app.VERSION, 24, 1230, 672, { font = F.tiny, color = C.faint, align = "center" }); ui.hit(200, 1200, 320, 70, function() S.devn = (S.devn or 0) + 1; if S.devn >= 7 then S.devn = 0; app.go("dev") end end, "dev")
end
S.dev = function()
	local auto = require("game.auto"); ui.background(); app.back("title"); ui.text("Jump ahead", 110, 22, 500, { font = F.title, align = "center" }); ui.text("For testing. This replaces the saved life.", 40, 110, 640, { font = F.small, color = C.dim, align = "center" })
	local function jump(stop) for k = 1, 12 do sim.new(auto.person(), nil, { chaos = app.opts.chaos, janta = app.opts.janta }); sim.state().face = app.random_face(); auto.run(.8, stop); if not sim.state().over then break end end; sim.state().queue = {}; app.save(); app.go("home") end
	for i, j in ipairs({ { "Bengal", function(s) return s.phase == 2 end }, { "Bengal, the summer before the war", function(s) return s.phase == 2 and s.mon >= (1657 - (s.cal or 1647)) * 12 + 2 end }, { "The first day of the reign", function(s) return s.phase == 3 end }, { "Ten years on the throne", function(s) return s.phase == 3 and s.pt >= 20 end }, { "An old emperor", function(s) return s.phase == 3 and s.pt >= 43 end } }) do ui.button(j[1], 60, 180 + i * 100, 600, 84, function() jump(j[2]) end, { style = "secondary" }) end
end

S.help = function(a)
	ui.background(); app.back(a.back or "title", a.args); ui.text("How it works", 110, 22, 500, { font = F.title, align = "center" })
	local y0 = ui.vscroll_begin("help", 0, 100, 720, 1180); local y = y0 + 8
	for _, h in ipairs(D.HELP) do local th = ui.text_height(h[2], 628, F.small); ui.card(24, y, 672, th + 76); ui.text(h[1], 46, y + 14, 628, { font = F.head, color = C.gold, fit = true }); ui.text(h[2], 46, y + 56, 628, { font = F.small, color = C.dim }); y = y + th + 90 end
	ui.vscroll_end(y - y0 + 40)
end

------------------------------------------------------------------ the end
local END = {
	ruin = { "river", "The wrong side of the river", "They find your standard in the mud, and your name in the fields for a while, and then they don't. You lived, or somebody very like you did, and keeps a school in a village in Bihar. He's strict about Persian." },
	bier = { "battle", "The bier", "It's a good arrow. You see it coming, and have time to think of a boy in Arrah, and a goat in a wrestling pit. A hundred years from now somebody'll say that if it had missed by an inch, everything would've been different. It's what they said about Hemu." },
	toppled = { "agra", "Out of the window", "You held it for a while. Nobody can say that you didn't hold it. They read the sermon in another man's name on Friday, and by Saturday he's discovered how hard the seat is." },
	nawab = { "rajmahal", "The lord of Bengal", "You let the rest of them have Delhi. They break their teeth on it for forty years. In Bengal the rivers stay where they're told, the cloth goes out like water and nobody's hungry. They don't put you in the long books. They put you in the songs." },
	wazir = { "throne", "The man beside the throne", "You stand one step down from it, on the left, for twenty-six years. He's painted. You're the sleeve at the edge of the painting. Every order in the empire's in your handwriting." },
	nobody = { "throne", "An empty chair", "There's nobody to give it to. The ministers stand round it, not looking at each other. Somebody dusts it. By the end of the week there are nine emperors, and the youngest of them's two." },
	peace = { "crowning", "What you gave away", "You send for {a}, and take the thing off your own head while you're still able to lift it. It's never been done. Nobody in the room knows what to do with their hands. 'It's heavy,' says {a}. 'It's a bench,' you say, 'with gold on it.'" },
	war = { "battle", "What they learned from you", "The drums start before you've finished breathing. {a} has the treasury and {b} has the guns, and they've each a claim, and a saint, and a very good reason. You taught them that a throne's a thing you take. {a} wins. It costs two hundred thousand men. The boy does it exactly as you did." },
	divided = { "agra", "Four quarters", "Each of them takes a piece, and shakes hands on it, and raises a wall. The road that a farmer walked to bring you a hoof has five customs posts on it now. {a} keeps Agra, and your portrait, facing the wall." },
	prisoner = { "prison", "The old man at the window", "{a} is very respectful about it. The rooms are the ones that face the river. There's a guard on the door, and your own cup, and a chessboard. From here you can see everything that you ever built. Down in the city they're shouting a new name, and you know how it'll go, all of it, because you're the only one who's read to the end." },
}
local KID = { merc = "kind", just = "fair", crue = "hard", trea = "careful", quiet = "still a stranger" }
S.ending = function(a)
	local s = sim.state(); local e = END[s.over] or END.ruin; local p = a.p or 1
	ui.img(ui.bg_tex(e[1]), -40, -60, 800, 1200); ui.img(ui.ui_tex("fade"), -40, 380, 800, 500); ui.box(-200, 878, 1120, 900, vmath.vector4(.055, .06, .118, 1))
	local function sb(t) return (t:gsub("{a}", s.overwho or "Your child"):gsub("{b}", s.overwho2 or "the next one")) end
	if p == 1 then
		ui.text(e[2], 40, 640, 640, { font = F.title, align = "center", fit = true, shadow = true }); ui.text(sb(e[3]), 46, 716, 628, { align = "center", color = C.text })
		ui.button("What you left behind", 110, 1150, 500, 88, function() app.go("ending", { p = 2 }) end)
	else
		ui.box(-200, -400, 1120, 2080, vmath.vector4(.04, .045, .09, .88)); ui.text((s.regnal and s.regnal .. " " or "") .. s.name, 40, 40, 640, { font = F.title, align = "center", fit = true, color = C.gold }); ui.text("1629 to " .. sim.year(), 40, 100, 640, { font = F.small, align = "center", color = C.dim })
		local y0 = ui.vscroll_begin("ending", 0, 140, 720, 990); local y = y0 + 10; local function line(t, c) local _, th = ui.text(t, 50, y, 620, { font = F.small, color = c or C.text, align = "center" }); y = y + th + 16 end
		if s.phase == 3 then
			line("You held the throne for " .. math.floor(s.pt / 2) .. " years, at " .. app.num(s.iqb) .. " Iqbal."); local n = 0; for _, w in ipairs(D.WORKS) do if s.works.done[w.id] then n = n + 1; line(w.name .. " is still there.", C.gold) end end
			if s.works.cur then line(sim.idx(D.WORKS, s.works.cur.id).name .. " was never finished. People photograph it at sunset, and say it's better like that.", C.dim) end
			for _, d in ipairs(D.DECREE) do if s.dec[d.id] then line("\"" .. d.name .. "\" outlived you.", C.dim) end end
			for _, c in ipairs(s.kids) do local m = W.by[c.mom]; line(c.name .. (m and ", " .. m.short .. "'s " .. (c.boy and "son" or "daughter") or ", your son") .. ": " .. KID[sim.character(c)] .. "." .. (s.overwho == c.name and s.over ~= "prisoner" and " The next name on the coins." or "")) end
		end
		line(string.format("You settled %d debts of salt, broke %d and buried %d. You fought %d battles and won %d.", s.stats.paid, s.stats.broken, s.stats.buried, s.stats.battles, s.stats.won), C.dim)
		local best; for id, w in pairs(s.w) do if not best or w.love > s.w[best].love then best = id end end
		if best and s.w[best].love >= 60 then y = y + 10; app.photo(app.pic(best), 270, y, 180, 210); y = y + 222; line(s.w[best].gone and W.by[best].short .. " heard, a long way off. She shut the shutters, and nobody was let in till evening." or W.by[best].short .. " outlived you by many years. She never said much about the emperor. She talked about a man who'd once " .. (s.w[best].wish and "kept his word to her." or "stayed until the lamps went out."), C.love) end
		ui.vscroll_end(y - y0 + 30)
		ui.button("And then, in the spring of 1652...", 60, 1150, 600, 88, function() sys.save(app.LEGACY, sim.legacy()); sys.save(app.SAVE, {}); app.go("title") end)
	end
end
