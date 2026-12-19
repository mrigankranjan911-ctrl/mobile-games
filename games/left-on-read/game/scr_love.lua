-- The dating screens: the app (swiping), her profile, chats, her notes, dates, the photo viewer.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local love = require("game.love")
local J = require("game.johari")
local meet = require("game.meet")
local D = require("game.data")
local P = require("game.prompts")
local W = require("game.women")
local L = require("game.lines")
local C, F = ui.COL, ui.FONT

local LOOK_NAME = { casual = "Something casual", long = "Long-term", marriage = "Marriage", friends = "Friends first",
	fwb = "Friends with benefits", unsure = "Not sure yet", discreet = "Something discreet" }
local STATUS = { married = "Married", divorced = "Divorced", separated = "Separated" }

local function her_line(w)
	local st = love.age(w) .. " · " .. w.work
	return st
end

------------------------------------------------------------------ matches: the pop-up
local function show_matches()
	for _, id in ipairs(love.take_matches()) do
		local w = W.by_id[id]
		app.popup({ title = "It's a match!", photo = { id, "p1" }, mood = "match",
			text = "You and " .. w.first .. " liked each other." .. (love.h(id).turn == "her" and " She might message first." or " Say hi before she forgets you."),
			buttons = { { "Send a message", function() app.go("chat", { id = id }) end }, { "Keep swiping" } } })
	end
end

------------------------------------------------------------------ the app: one card at a time
app.screens.swipe = function()
	local st = sim.state()
	ui.background()
	app.header()
	ui.button("Filter", 500, 170, 130, 56, function() app.go("filter") end, { style = "secondary", font = F.small })
	ui.button(love.paused() and "Resume" or "Pause", 360, 170, 130, 56, function()
		local on = not love.paused()
		love.set_paused(on)
		app.save()
		app.msg(on and "The app is paused. Nobody new arrives, nobody leaves the app, matches stop drifting. The women you're seeing carry on." or "The app is back on.", on and nil or "love")
		app.refresh()
	end, { style = love.paused() and "gold" or "secondary", font = F.small })
	app.help_button("app")
	if love.paused() then
		ui.card(24, 260, 672, 420)
		ui.icon("clock", 360, 360, 90, C.gold)
		ui.text("The app is paused", 60, 440, 600, { font = F.head, align = "center" })
		ui.text("Nobody new arrives and nobody on the app leaves while it's paused. Your chats and the women you're seeing carry on as usual.", 60, 500, 600, { font = F.small, align = "center", color = C.dim })
		ui.button("Resume the app", 160, 720, 400, 80, function() love.set_paused(false); app.save(); app.refresh() end, { style = "primary" })
		app.tabbar("swipe")
		app.show_toasts()
		return
	end
	local id = love.top()
	if st.swipes <= 0 or not id then
		ui.card(24, 260, 672, 400)
		ui.icon("flame", 360, 360, 90, C.faint)
		ui.text(st.swipes <= 0 and "No swipes left this season" or "You've seen everyone in your filter", 60, 440, 600, { font = F.head, align = "center" })
		ui.text(st.swipes <= 0 and "Eight more arrive next season. Your matches are in Chats." or "Widen your age range, or wait for new faces next season.", 60, 500, 600, { font = F.small, align = "center", color = C.dim })
		ui.button("Go to Chats", 160, 700, 400, 80, function() app.go("chats") end, { style = "primary" })
		app.tabbar("swipe")
		app.show_toasts()
		show_matches()
		app.tip("app", "The app", "Swipe right to like, left to pass. Tap the card to see her whole profile. You get eight swipes a season, and about a third of profiles aren't quite honest.")
		return
	end
	local w = W.by_id[id]
	local h = love.h(id)
	local cx, cy, cw, chh = 24, 240, 672, 820
	local g = ui.group_begin()
	ui.panel("card", cx - 2, cy - 2, cw + 4, chh + 4, C.card3)
	app.photo(id, h.profile.photos[1], cx, cy, cw, chh, { fy = 0.35 })
	-- darken the foot so the name reads
	ui.img(ui.ui_tex("fade"), cx, cy + chh - 360, cw, 360, vmath.vector4(1, 1, 1, 0.92))
	local badge = love.badge(id)
	if badge then ui.text(badge, cx + 30, cy + chh - 222, cw - 60, { font = F.small, color = C.love, fit = true }) end
	ui.text(w.first .. ", " .. love.age(w), cx + 30, cy + chh - 180, cw - 60, { font = F.title, fit = true })
	ui.text(w.work .. " · " .. D.height(w.height) .. " · " .. love.km(id) .. " km away", cx + 30, cy + chh - 114, cw - 60, { font = F.bold, fit = true })
	ui.text("Looking for: " .. LOOK_NAME[w.says] .. (STATUS[w.status] and (" · " .. STATUS[w.status]) or ""), cx + 30, cy + chh - 74, cw - 60, { font = F.small, color = C.dim, fit = true })
	local like = ui.text("LIKE", cx + 40, cy + 50, 300, { font = F.title, color = vmath.vector4(0.18, 0.9, 0.65, 0) })
	local nope = ui.text("NOPE", cx + cw - 340, cy + 50, 300, { font = F.title, color = vmath.vector4(1, 0.36, 0.48, 0), align = "right" })
	ui.group_end()
	local function decide(right)
		ui.sfx("swipe")
		love.swipe(right)
		app.save()
		app.refresh()
		show_matches()
	end
	ui.swiper(cx, cy, cw, chh, function(dx, dy)
		gui.set_position(g, vmath.vector3(dx, dy * 0.25, 0))
		pcall(gui.set_rotation, g, vmath.vector3(0, 0, -dx * 0.03))
		gui.set_color(like, vmath.vector4(0.18, 0.9, 0.65, math.max(0, math.min(1, dx / 140))))
		gui.set_color(nope, vmath.vector4(1, 0.36, 0.48, math.max(0, math.min(1, -dx / 140))))
	end, function(dx, dy)
		if math.abs(dx) < 12 and math.abs(dy) < 12 then app.go("profile", { id = id, from = "swipe" }) return end
		if dx > 150 then decide(true) elseif dx < -150 then decide(false)
		else
			gui.set_position(g, vmath.vector3(0, 0, 0))
			pcall(gui.set_rotation, g, vmath.vector3(0, 0, 0))
			gui.set_color(like, vmath.vector4(0.18, 0.9, 0.65, 0)); gui.set_color(nope, vmath.vector4(1, 0.36, 0.48, 0))
		end
	end)
	-- buttons for those who'd rather tap
	ui.button("", 150, 1074, 96, 96, function() decide(false) end, { style = "secondary", name = "Pass" })
	ui.icon("x", 198, 1122, 44, C.bad)
	ui.button("", 474, 1074, 96, 96, function() decide(true) end, { style = "primary", name = "Like" })
	ui.icon("heart", 522, 1122, 46, C.white)
	ui.button("Profile", 282, 1090, 156, 64, function() app.go("profile", { id = id, from = "swipe" }) end, { style = "card", font = F.small })
	app.tabbar("swipe")
	app.show_toasts()
	show_matches()
	app.tip("app", "The app", "Swipe right to like, left to pass. Tap the card to see her whole profile. You get eight swipes a season, and about a third of profiles aren't quite honest.")
end

------------------------------------------------------------------ her full profile
app.screens.profile = function(args)
	local id = args.id
	local w, h = W.by_id[id], love.h(id)
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go(args.from == "her" and "her" or (args.from or "swipe"), { id = id }) end, { style = "secondary", font = F.small })
	ui.text(w.first .. ", " .. love.age(w), 170, 32, 340, { font = F.head, fit = true })
	local watching = love.watching(id)
	ui.button(watching and "Watching" or "Watch her", 526, 24, 170, 60, function()
		local on = love.toggle_watch(id)
		app.save()
		app.msg(on and ("You're watching " .. w.first .. ". You'll hear three seasons before she leaves the game.") or ("Stopped watching " .. w.first .. "."), on and "love" or nil)
		app.refresh()
	end, { style = watching and "gold" or "secondary", font = F.small, icon = "eye" })
	local bottom = args.from == "swipe" and 980 or 1080
	local y0 = ui.vscroll_begin("profile_" .. id, 0, 100, 720, bottom)
	local y = y0 + 6
	local function photo(slot)
		-- the photo at its own shape (landscape shots aren't cropped to a tall card)
		local t = ui.photo_tex(love.photo_id(id, slot))
		local ph = 800
		if t then
			local iw, ih = ui.tex_dims(t)
			if iw and ih then ph = math.max(380, math.min(900, math.floor(672 * ih / iw))) end
		end
		app.photo(id, slot, 24, y, 672, ph)
		ui.hit(24, y, 672, ph, function() app.go("viewer", { id = id, slot = slot, back = "profile", args = args }) end, "photo " .. slot)
		y = y + ph + 16
	end
	local function prompt(i)
		local pr = h.profile.prompts[i]
		if not pr then return end
		local a = P.list[pr.q].a[pr.a][1]
		local th = ui.text_height(a, 610, F.head)
		ui.card(24, y, 672, th + 90)
		ui.text(P.list[pr.q].q, 52, y + 20, 610, { font = F.small, color = C.love })
		ui.text(a, 52, y + 56, 610, { font = F.head })
		y = y + th + 106
	end
	if watching then
		local n = love.leaving_in(id)
		if n and n <= 3 then
			ui.card(24, y, 672, 70, C.card3)
			ui.text(n == 0 and "She's leaving the game this season." or ("She leaves the game in " .. n .. (n == 1 and " season." or " seasons.")), 48, y + 20, 620, { font = F.bold, color = C.warn, fit = true })
			y = y + 86
		end
	end
	photo(h.profile.photos[1])
	local rows = 6 + (STATUS[w.status] and 1 or 0) + (w.kid and 1 or 0)
	local ch = 18 + rows * 36 + 14
	ui.card(24, y, 672, ch)
	local yy = y + 18
	yy = app.kv("Height", D.height(w.height), yy, nil, 48, 624)
	yy = app.kv("Distance", love.km(id) .. " km away", yy, nil, 48, 624)
	if w.kid then yy = app.kv("Kids", w.kid, yy, nil, 48, 624) end
	yy = app.kv("Work", w.work, yy, nil, 48, 624)
	yy = app.kv("Education", w.edu, yy, nil, 48, 624)
	do local lv, bg = love.background(w); yy = app.kv_bar("Background", bg, lv, yy, 48, 624) end
	yy = app.kv("Looking for", LOOK_NAME[w.says], yy, C.love, 48, 624)
	if STATUS[w.status] then yy = app.kv("Status", STATUS[w.status], yy, C.warn, 48, 624) end
	y = y + ch + 16
	prompt(1)
	photo(h.profile.photos[2])
	prompt(2)
	photo(h.profile.photos[3])
	prompt(3)
	ui.vscroll_end(y - y0 + 10)
	if args.from == "swipe" and love.top() == id and sim.state().swipes > 0 then
		local function decide(right)
			ui.sfx("swipe")
			love.swipe(right)
			app.save()
			app.go("swipe")
			show_matches()
		end
		ui.button("", 150, 1110, 96, 96, function() decide(false) end, { style = "secondary", name = "Pass" })
		ui.icon("x", 198, 1158, 44, C.bad)
		ui.button("", 474, 1110, 96, 96, function() decide(true) end, { style = "primary", name = "Like" })
		ui.icon("heart", 522, 1158, 46, C.white)
	end
end

------------------------------------------------------------------ chats: everyone you're talking to
local function status_line(w)
	local h = love.h(w.id)
	if h.ghost then return "She's gone quiet…", C.faint end
	if h.yes then return "Said yes to a date. Plan it!", C.good end
	if h.turn == "me" then return "Your turn", C.love end
	if h.turn == "her" then return "Waiting for her reply", C.dim end
	return love.stage_name(h), C.dim
end

app.screens.chats = function()
	ui.background()
	app.header()
	ui.text("Chats", 32, 180, 400, { font = F.title })
	app.help_button("chat")
	local list = love.active()
	if #list == 0 then
		ui.card(24, 280, 672, 260)
		ui.text("No matches yet", 60, 320, 600, { font = F.head, align = "center" })
		ui.text("Swipe on the app. Matches show up here.", 60, 380, 600, { font = F.small, align = "center", color = C.dim })
		ui.button("Open the app", 160, 440, 400, 76, function() app.go("swipe") end, { style = "primary" })
	else
		local y0 = ui.scroll_begin("chats", 0, 250, 720, 920)
		local y = y0 + 4
		for _, w in ipairs(list) do
			local h = love.h(w.id)
			local s, col = status_line(w)
			ui.button("", 24, y, 672, 120, function() h.unread = false; app.go("chat", { id = w.id }) end, { style = "card", name = "chat " .. w.first })
			app.face(w.id, 44, y + 16, 88, { bg = C.card2 })
			ui.text(w.first .. ", " .. love.age(w), 152, y + 16, 380, { font = F.bold, fit = true })
			ui.text(love.stage_name(h), 520, y + 18, 156, { font = F.tiny, color = C.violet, align = "right", fit = true })
			local last = h.msgs[#h.msgs]
			ui.text(last and ((last.f == "me" and "You: " or "") .. last.t) or "New match. Say hi!", 152, y + 52, 520, { font = F.small, color = C.dim, fit = true })
			ui.text(s, 152, y + 84, 520, { font = F.tiny, color = col, fit = true })
			if h.turn == "me" and not h.ghost then ui.img(ui.ui_tex("circle"), 116, y + 20, 18, 18, C.love) end
			y = y + 130
		end
		ui.scroll_end(y - y0)
	end
	app.tabbar("chats")
	app.show_toasts()
	app.tip("chats", "Chats", "Reply in a tone: warm, witty, flirty, curious or direct. Each woman likes different ones, so watch how she reacts. Her replies take time; spend your day slots and they arrive. Dates use your evenings.")
end

------------------------------------------------------------------ one chat
local function bubble(text, mine, y)
	local tw = 470
	local th = ui.text_height(text, tw, F.small)
	local bw = math.min(tw, ui.str_w(F.small, text)) + 40
	local x = mine and (696 - bw) or 24
	ui.panel("card", x, y, bw, th + 26, mine and vmath.vector4(0.85, 0.22, 0.5, 1) or C.card3, { flat = true })
	ui.text(text, x + 20, y + 13, bw - 36, { font = F.small, color = C.text })
	return th + 26
end

app.screens.chat = function(args)
	local id = args.id
	local st = sim.state()
	local w, h = W.by_id[id], love.h(id)
	h.unread = false
	ui.background()
	-- top bar
	ui.box(-200, -300, 1120, 420, C.glass)
	ui.button("Back", 20, 24, 120, 60, function() app.go("chats") end, { style = "secondary", font = F.small })
	app.face(id, 158, 16, 76, { bg = C.head_bg })
	ui.text(w.first .. ", " .. love.age(w), 250, 20, 300, { font = F.bold, fit = true })
	ui.text(love.stage_name(h), 250, 58, 300, { font = F.tiny, color = C.violet })
	ui.button("Her notes", 540, 24, 156, 60, function() app.go("her", { id = id, back = "chat" }) end, { style = "card", font = F.small })
	ui.box(-200, 118, 1120, 1, vmath.vector4(1, 1, 1, 0.07))
	if love.waiting(id) then
		ui.button(w.first .. (h.inv and not h.ask and " messaged you. Answer on her notes." or " asked you something. Answer on her notes."), 24, 132, 672, 60, function() app.go("her", { id = id, back = "chat" }) end, { style = "primary", font = F.small })
	end
	-- what you can do now
	local opts, actions = {}, {}
	local mode
	if h.ghost then mode = "ghost"
	elseif h.yes or ((h.stage == "dating" or h.stage == "exclusive") and h.turn ~= "her") then mode = "date" end
	if h.turn == "me" and not h.ghost then opts = love.options(id) end
	-- the bottom panel's height
	local panel_h = 0
	local opt_h = {}
	for i, o in ipairs(opts) do
		o.tag, o.tcol = love.tone_tag(id, o.tone)
		opt_h[i] = math.max(ui.text_height(o.text, 520, F.small) + 30, o.tag and 74 or 0)
		panel_h = panel_h + opt_h[i] + 8
	end
	if love.can_ask(id) then panel_h = panel_h + 72 end
	if love.can_date(id) then panel_h = panel_h + 72 end
	if h.turn == "her" or h.ghost or (#opts == 0 and not love.can_date(id)) then panel_h = panel_h + 100 end
	panel_h = panel_h + 40
	local top = 1270 - panel_h
	-- the conversation, newest at the bottom, as much as fits
	local y = top - 20
	local shown = 0
	for i = #h.msgs, 1, -1 do
		local m = h.msgs[i]
		local th = ui.text_height(m.t, 470, F.small) + 26
		if y - th < (love.waiting(id) and 204 or 140) then break end
		y = y - th - 12
		bubble(m.t, m.f == "me", y)
		shown = shown + 1
	end
	if #h.msgs == 0 then
		ui.text("You matched with " .. w.first .. ". Say something.", 60, top - 120, 600, { font = F.small, color = C.dim, align = "center" })
	end
	-- the bottom panel
	ui.panel("sheet", 0, top, 720, 1400 - top, C.card2)
	local py = top + 24
	if #opts > 0 then
		for i, o in ipairs(opts) do
			ui.button("", 24, py, 672, opt_h[i], function()
				love.reply(id, o.tone)
				love.pump(id)
				ui.sfx("msg")
				app.save()
				app.refresh()
			end, { style = "card", tint = C.card3, name = "tone " .. o.tone })
			ui.text(L.TONE_NAME[o.tone], 40, py + 16, 110, { font = F.tiny, color = C.love })
			if o.tag then ui.text(o.tag, 40, py + 42, 116, { font = F.tiny, color = C[o.tcol], fit = true }) end
			ui.text(o.text, 160, py + 15, 520, { font = F.small })
			py = py + opt_h[i] + 8
		end
	end
	if love.can_ask(id) then
		ui.button("Ask her out", 24, py, 672, 62, function()
			love.ask_out(id); love.pump(id); ui.sfx("msg"); app.save(); app.refresh()
		end, { style = "primary", font = F.bold })
		py = py + 72
	end
	if love.can_date(id) then
		ui.button(h.yes and "Plan the date" or "Plan a date", 24, py, 672, 62, function() app.go("date_pick", { id = id }) end, { style = h.yes and "primary" or "secondary", font = F.bold })
		py = py + 72
	end
	if h.ghost then
		ui.text("She hasn't replied in a while. It happens.", 40, py + 20, 640, { font = F.small, color = C.dim, align = "center" })
	elseif h.turn == "her" then
		ui.text("She'll reply when she replies. Spend a slot and check back.", 40, py + 6, 640, { font = F.small, color = C.dim, align = "center", fit = true })
		ui.button("Back to Life", 210, py + 42, 300, 50, function() app.go("life") end, { style = "secondary", font = F.small })
	end
	app.show_toasts()
end

------------------------------------------------------------------ her notes: everyone you've met
local ORDER = { exclusive = 1, dating = 2, matched = 3, gone = 4, pool = 5 }
app.screens.people = function()
	local st = sim.state()
	ui.background()
	app.header()
	ui.text("Her notes", 32, 180, 400, { font = F.title })
	app.help_button("notes")
	local list = {}
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		-- women who've left only show if you'd been in touch (0.8.4)
		local touched = h.exch > 0 or h.dates > 0 or h.met_year ~= nil
		if (h.stage ~= "pool" and h.stage ~= "gone") or (touched and (h.stage ~= "pool" or h.exch > 0 or h.dates > 0)) or (love.watching(w.id) and love.visible(w)) then table.insert(list, w) end
	end
	table.sort(list, function(a, b) return ORDER[love.h(a.id).stage] < ORDER[love.h(b.id).stage] end)
	if #list == 0 then
		ui.card(24, 280, 672, 200)
		ui.text("Nobody yet", 60, 320, 600, { font = F.head, align = "center" })
		ui.text("Women you match with get a page here: your read on her, what she wants, the photos she's shared.", 60, 380, 600, { font = F.small, align = "center", color = C.dim })
	else
		local y0 = ui.scroll_begin("people", 0, 250, 720, 920)
		local y = y0 + 4
		for i, w in ipairs(list) do
			local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
			local x, yy = 24 + c * 228, y + r * 292
			local h = love.h(w.id)
			local only_watch = h.stage == "pool" and love.watching(w.id)
			ui.button("", x, yy, 216, 280, function()
				if only_watch then app.go("profile", { id = w.id, from = "people" }) else app.go("her", { id = w.id, back = "people" }) end
			end, { style = "card", name = "her " .. w.first })
			app.face(w.id, x + 20, yy + 16, 176, { circle = false, bg = C.card2 })
			ui.text(w.first, x + 10, yy + 200, 196, { font = F.bold, align = "center", fit = true })
			local lbl = only_watch and "Watching" or love.stage_name(h)
			local ln = love.watching(w.id) and love.leaving_in(w.id)
			if ln and ln <= 3 then lbl = "Leaves in " .. ln .. (ln == 1 and " season" or " seasons") end
			ui.text(lbl, x + 10, yy + 238, 196, { font = F.tiny, align = "center", color = (ln and ln <= 3) and C.warn or (h.stage == "gone" and C.faint or (only_watch and C.gold or C.love)), fit = true })
		end
		ui.scroll_end(math.ceil(#list / 3) * 292 + 10)
	end
	app.tabbar("people")
	app.show_toasts()
end

------------------------------------------------------------------ her page
local function feel(h)
	local a = math.max(h.affection, h.interest * 0.7)
	if h.stage == "gone" then return "Gone", C.faint end
	if a >= 85 then return "Smitten", C.love elseif a >= 65 then return "Into you", C.love
	elseif a >= 45 then return "Warm", C.good elseif a >= 25 then return "Lukewarm", C.warn end
	return "Cold", C.bad
end

app.screens.her = function(args)
	local id = args.id
	local st = sim.state()
	local w, h = W.by_id[id], love.h(id)
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go(args.back or "people", { id = id }) end, { style = "secondary", font = F.small })
	ui.text(w.first .. " " .. w.last, 170, 32, 520, { font = F.head, fit = true })
	local y0 = ui.vscroll_begin("her_" .. id, 0, 100, 720, 1180)
	local y = y0 + 6
	-- photos: three on her profile, five she sends you
	local slots = {}
	for _, s in ipairs(love.PUBLIC) do table.insert(slots, s) end
	for _, s in ipairs(love.LOCKED) do table.insert(slots, s) end
	for i, s in ipairs(slots) do
		local c, r = (i - 1) % 4, math.floor((i - 1) / 4)
		local x, yy = 24 + c * 170, y + r * 218
		if love.can_see(id, s) then
			app.photo(id, s, x, yy, 162, 210, { no_label = true, fy = 0.25 })
			ui.hit(x, yy, 162, 210, function() app.go("viewer", { id = id, slot = s, back = "her", args = args }) end, "photo " .. s)
		else
			ui.panel("card", x, yy, 162, 210, C.card2)
			ui.icon("lock", x + 81, yy + 76, 40, C.faint)
			local earned = love.earned(h, s)
			ui.text(st.janta and earned and "Hidden" or love.UNLOCK[s][3], x + 8, yy + 128, 146, { font = F.tiny, align = "center", color = C.faint })
		end
	end
	y = y + 2 * 218 + 10
	-- where things stand
	local fname, fcol = feel(h)
	local tt, pw = love.title(id), love.pull_word(h)
	local knows_past0 = (h.nights or 0) >= 2 or ((h.talks or 0) >= 3 and love.trusts(h))
	local frows = 5 + (pw and 1 or 0) + (tt and 1 or 0) + (h.nick and 1 or 0) + (h.her_nick and 1 or 0) + ((w.status == "married" and h.hub and h.stage ~= "pool") and 1 or 0)
		+ (knows_past0 and 1 or 0) + ((h.nights or 0) >= 2 and 1 or 0)
		+ ((function() local a, b, c = love.kids_with(id); return (a + b + c > 0) and 1 or 0 end)())
		+ (love.family_line(id) and 1 or 0)
		+ (love.LIFE.mood(h) and 1 or 0)
		+ (((h.nights or 0) >= 2 and h.spark) and 1 or 0)
	-- (1.8) her people, wrapped under the facts
	local people, unknown = love.WEB.known_line(id)
	local ptext = people and (people .. (unknown > 0 and (" · " .. unknown .. " more you haven't met") or "")) or ((unknown or 0) > 0 and (unknown .. " people in her life you haven't heard about yet") or nil)
	local pth = ptext and ui.text_height(ptext, 624, F.small) or 0
	local pextra = ptext and (pth + 44) or 0
	ui.card(24, y, 672, 32 + frows * 36 + pextra)
	local yy = y + 18
	yy = app.kv("Age · height", love.age(w) .. " · " .. D.height(w.height), yy, nil, 48, 624)
	yy = app.kv("Where you are", love.stage_name(h), yy, C.violet, 48, 624)
	yy = app.kv("How she feels", fname, yy, fcol, 48, 624)
	if pw then yy = app.kv("Her pull to you", pw, yy, C.love, 48, 624) end
	if tt then yy = app.kv("She sees you as", tt.name, yy, C.gold, 48, 624) end
	if h.nick then yy = app.kv("She calls you", h.nick, yy, nil, 48, 624) end
	if h.her_nick then yy = app.kv("You call her", h.her_nick, yy, nil, 48, 624) end
	do local lv, bg = love.background(w); yy = app.kv_bar("Background", bg, lv, yy, 48, 624) end
	local knows_past = (h.nights or 0) >= 2 or ((h.talks or 0) >= 3 and love.trusts(h))
	if knows_past then
		local bc = love.body_count(w)
		yy = app.kv("Body count", bc == 0 and "None before you" or tostring(bc), yy, nil, 48, 624)
	end
	if (h.nights or 0) >= 2 then yy = app.kv("In bed", love.mould_word(w), yy, C.violet, 48, 624) end
	if (h.nights or 0) >= 2 and h.spark then local sw, sk = love.SC.spark_word(h, w); yy = app.kv("The spark", sw, yy, sk == "flat" and C.bad or (sk == "fire" and C.love or C.gold), 48, 624) end
	local fk, fv = love.family_line(id)
	if fk then yy = app.kv(fk, fv, yy, C.gold, 48, 624) end
	local kb, ki, kc = love.kids_with(id)
	if kb + ki + kc > 0 then
		local parts = {}
		if kb + ki > 0 then table.insert(parts, tostring(kb + ki)) end
		if ki > 0 then table.insert(parts, "(" .. ki .. " raised as his)") end
		if kc > 0 then table.insert(parts, (kb + ki > 0 and "· " or "") .. kc .. " on the way") end
		yy = app.kv("Babies with you", table.concat(parts, " "), yy, C.love, 48, 624)
	end
	if w.status == "married" and h.hub and h.stage ~= "pool" then yy = app.kv("Her husband", love.husband_home(w, h) and "Home this week" or "Away this week", yy, love.husband_home(w, h) and C.bad or C.good, 48, 624) end
	do local mid, md = love.LIFE.mood(h); if md then yy = app.kv("This season", md.name, yy, md.good and C.good or (md.bad and C.bad or C.gold), 48, 624) end end
	yy = app.kv("Dates", tostring(h.dates), yy, nil, 48, 624)
	if ptext then
		ui.text("Her people", 48, yy + 4, 624, { font = F.tiny, color = C.dim })
		ui.text(ptext, 48, yy + 34, 624, { font = F.small, color = people and C.text or C.faint })
	end
	y = y + 48 + frows * 36 + pextra
	-- (1.6) how she really sees you: what she shows, what she's settled for, her verdict, and how she rates you
	if h.stage == "dating" or h.stage == "exclusive" then
		local RG = love.RG
		local rows = {}
		local r, dyn = RG.dyn(w, h)
		if dyn then table.insert(rows, { "Your dynamic: " .. dyn.name, dyn.rule, C.gold }) end
		table.insert(rows, { "What she shows", RG.OUTER[RG.outer(w, h)], C.text })
		local mm, _, inner = RG.mismatch(w, h)
		if RG.knows(h, "inner") then
			table.insert(rows, { "What she really thinks", RG.INNER[inner].name .. (mm == "hiding_less" and ". It isn't what she shows." or (mm == "hiding_more" and ". More than she shows." or ".")), mm and C.bad or C.good })
		elseif RG.knows(h, "hint") then
			table.insert(rows, { "What she really thinks", mm and "Something doesn't add up. Keep talking." or "She seems to mean what she shows. Keep talking.", mm and C.bad or C.dim })
		else
			table.insert(rows, { "What she really thinks", "You don't know her well enough yet. Messages, dates and long talks tell you.", C.faint })
		end
		if RG.knows(h, "verdict") then table.insert(rows, { "Her verdict on you", RG.VERDICT[RG.verdict(w, h)], C.violet })
		else table.insert(rows, { "Her verdict on you", "Not yet. Get to know her better.", C.faint }) end
		local hgt = 32
		for _, rw in ipairs(rows) do rw.th = ui.text_height(rw[2], 624, F.small); hgt = hgt + 30 + rw.th + 12 end
		local bars = (h.prov and (h.dates or 0) >= 1) and 1 or 0
		local cbar = (h.cons_n or 0) >= 2 and 1 or 0
		hgt = hgt + (bars + cbar) * 36
		ui.card(24, y, 672, hgt)
		local yy = y + 18
		for _, rw in ipairs(rows) do
			ui.text(rw[1], 48, yy, 624, { font = F.tiny, color = C.dim })
			ui.text(rw[2], 48, yy + 30, 624, { font = F.small, color = rw[3] })
			yy = yy + 30 + rw.th + 12
		end
		if bars == 1 then yy = app.kv_bar("As a provider", RG.accuracy_word(w), RG.dots(h.prov), yy, 48, 624) end
		if cbar == 1 then yy = app.kv_bar("Consistency", RG.cons_word(h), RG.dots(h.cons), yy, 48, 624) end
		y = y + hgt + 16
		if RG.can_talk(id) then
			ui.button("Talk about where this is really going", 24, y, 672, 70, function()
				local ok, t = RG.talk_it_out(id); app.save()
				app.popup({ title = w.first, text = t, photo = { id, "p1" }, mood = "love", buttons = { { "OK" } } }); app.after()
			end, { style = "primary", font = F.small, icon = "chat" })
			y = y + 84
		end
	end
	if h.why then
		ui.card(24, y, 672, 80, C.card2)
		ui.text(h.why, 48, y + 24, 624, { font = F.small, color = C.dim, fit = true })
		y = y + 96
	end
	-- actions
	if h.stage ~= "gone" and h.stage ~= "pool" then
		ui.button("Chat", 24, y, 214, 70, function() app.go("chat", { id = id }) end, { style = "secondary", icon = "chat", font = F.small })
		ui.button("Plan a date", 252, y, 214, 70, function() app.go("date_pick", { id = id }) end, { style = "primary", font = F.small, enabled = love.can_date(id) })
		ui.button("Profile", 480, y, 216, 70, function() app.go("profile", { id = id, from = "her" }) end, { style = "secondary", font = F.small })
		y = y + 84
	end
	local function result(ok, txt, unlock, title)
		app.save()
		local t = txt or ""
		app.popup({ title = title, text = t, photo = { id, "p1" }, mood = ok and "love" or "bad", buttons = { { "OK" } } })
		app.after()
	end
	local function ask_card(head, line, btns)
		local th = ui.text_height(line, 620, F.body)
		local bh = #btns == 0 and 0 or (#btns > 2 and (#btns * 66) or 66)
		ui.card(24, y, 672, th + 70 + bh, C.card3)
		ui.text(head, 48, y + 16, 600, { font = F.tiny, color = C.love })
		ui.text(line, 48, y + 46, 620, { font = F.body })
		local by = y + th + 60
		for i, b in ipairs(btns) do
			if #btns > 2 then
				ui.button(b[1], 48, by + (i - 1) * 66, 624, 56, b[2], { style = i == 1 and "primary" or "secondary", font = F.small, fit = true })
			else
				ui.button(b[1], 48 + (i - 1) * 324, by, 300, 56, b[2], { style = i == 1 and "primary" or "secondary", font = F.small })
			end
		end
		y = y + th + 86 + bh
	end
	-- she's pregnant
	if h.ask == "preg" then
		local btns = {}
		for _, a in ipairs(L.PREG_ANSWERS) do
			table.insert(btns, { a[2], function()
				local ok, txt = love.preg_decide(id, a[1])
				result(ok, txt, nil, w.first)
			end })
		end
		ask_card(w.first .. " has news", L.HER_ASK.preg, btns)
	end
	-- the rishta clock
	if h.rishta then
		local left = h.rishta.by - sim.sidx()
		if h.rishta.phase == "engage" then
			ask_card("Rishta", "The families want an answer " .. (left <= 1 and "this season" or "within " .. left .. " seasons") .. ". Engagement means a ring (₹2 L) and a wedding two seasons later (₹10 L).", {
				{ "Get engaged", function() local ok, t = meet.rishta_answer(id, true); result(ok, t, nil, w.first) end },
				{ "Say no", function() local ok, t = meet.rishta_answer(id, false); result(ok, t, nil, w.first) end },
			})
		else
			ask_card("Rishta", "Engaged. The wedding is " .. (left <= 1 and "this season" or "in " .. left .. " seasons") .. ".", {})
		end
	end
	-- she's about to leave you
	-- she's away this season, or going next season
	do
		local tr = love.on_trip(h)
		if tr then
			ask_card(tr.kind == "work" and "Away for work" or "On holiday", "Where: " .. tr.where .. ". " .. (tr.half == 1 and "Back halfway through the season." or "Back when the season ends.") .. " You can still message her; dates and nights wait till she's back.", {})
		elseif h.trip and h.trip.till >= sim.sidx() and h.trip.half == 2 then
			ask_card("Later this season", "Second half of the season: " .. h.trip.where .. ".", {})
		elseif h.trip_plan then
			ask_card("Next season", (h.trip_plan.kind == "work" and "Away for work: " or "On holiday: ") .. h.trip_plan.where .. ". Make the most of this season.", {})
		end
	end
	-- should she leave him?
	if h.ask == "leave" then
		ask_card(w.first .. ": \"Should I leave him?\"", "You've been the husband he never was. If she leaves, she'll want marriage and children with you.", {
			{ "\"Leave him. Be with me.\"", function() local ok, t = love.answer_leave(id, "yes"); result(ok, t, nil, w.first) end },
			{ "\"Not yet.\"", function() local ok, t = love.answer_leave(id, "wait"); result(ok, t, nil, w.first) end },
			{ "\"Stay with him.\"", function() local ok, t = love.answer_leave(id, "no"); result(ok, t, nil, w.first) end },
		})
	end
	-- she's started calling you something
	if h.nick_new and h.nick then
		ask_card("She calls you " .. h.nick .. " now", "What do you do with it?", {
			{ "Lean into it", function() local ok, t = love.nick_answer(id, "lean"); result(ok, t, nil, w.first) end },
			{ "Laugh it off", function() local ok, t = love.nick_answer(id, "laugh"); result(ok, t, nil, w.first) end },
			{ "Ask her not to", function() local ok, t = love.nick_answer(id, "stop"); result(ok, t, nil, w.first) end },
		})
	end
	-- she wants to know if she's just a toy to you
	if h.ask == "toy" then
		local btns = {
			{ w.wants == "marriage" and "Propose (" .. sim.money(200000) .. " ring)" or "Make it official", function() local ok, t = love.answer_toy(id, "commit"); result(ok, t, nil, w.first) end },
		}
		if love.can_delay(id) then table.insert(btns, { "\"Soon. I promise.\"", function() local ok, t = love.answer_toy(id, "soon"); result(ok, t, nil, w.first) end }) end
		table.insert(btns, { "\"I can't give you that.\"", function() local ok, t = love.answer_toy(id, "no"); result(ok, t, nil, w.first) end })
		ask_card(w.first .. ": \"Am I just a toy to you?\"", "She wants " .. (w.wants == "marriage" and "to marry you" or "something real") .. ". You've kept it " .. love.stage_name(h):lower() .. ". If you promise and don't deliver, she won't ask a second time.", btns)
	end
	if h.ask == "stay" then
		ask_card(w.first .. " wants to end it", "Talk her round? It takes an evening. Your chances look " .. love.stay_odds(id) .. ": they depend on how she feels, what you are to each other, and how much you've shared.", {
			{ "Convince her to stay", function() local ok, t = love.convince(id, true); result(ok, t, nil, w.first) end },
			{ "Let her go", function() local ok, t = love.convince(id, false); result(ok, t, nil, w.first) end },
		})
	end
	-- she left because you cheated
	if love.can_win_back(id) then
		local p = love.win_back_odds(id)
		ask_card("Win her back", "She left because you cheated. A grand gesture costs an evening and ₹25,000. Your chances look " .. (p >= 0.5 and "fair" or (p >= 0.25 and "slim" or "very slim")) .. "; each failed try makes the next harder, and three is the limit.", {
			{ "Try", function() local ok, t = love.win_back(id); result(ok, t, nil, w.first) end },
		})
	end
	-- she's gone quiet
	if meet.can_unmatch(id) then
		ask_card("Gone quiet", "She hasn't replied in four months. Unmatch, and she goes back into the pool: you can try again later.", {
			{ "Unmatch", function() meet.unmatch(id); app.save(); app.go("people") end },
		})
	end
	-- her life asked you something
	local ab = love.arc_q(id)
	if ab then
		local btns = {}
		for i, o in ipairs(ab.ask.opts) do
			table.insert(btns, { o[1], function() local ok, txt = love.arc_answer(id, i); result(ok, txt, nil, w.first) end })
		end
		ask_card(w.first .. " needs an answer", ab.ask.q, btns)
	end
	-- long distance
	if h.away then
		ask_card("Long distance", "You're still together. Dates and nights wait till she's home.", {})
	end
	-- she's reached out
	if h.inv and love.together(id) then
		local k = h.inv.k
		local yes = ({ come = "Go over", gift = "Pick a gift", talk = "Call her", date = "Plan it", plusone = "Go (" .. sim.money(love.LIFE.PLUSONE_COST) .. " gift)" })[k]
		local no = ({ come = "Not tonight", gift = "Ignore it", talk = "Not tonight", date = "Not this week", plusone = "Can't make it" })[k]
		ask_card(w.first .. " messaged:", h.inv.t, {
			{ yes, function()
				if k == "come" then
					app.night_then(id, function(pr, loc) local ok, t, u = love.answer_invite(id, true, pr, loc); result(ok, t, u, ok and "Tonight" or "Not tonight") end)
				elseif k == "gift" then love.answer_invite(id, true); app.go("gift", { id = id })
				elseif k == "date" then love.answer_invite(id, true); app.go("date_pick", { id = id, back = "her" })
				else local ok, t = love.answer_invite(id, true); result(ok, t, nil, k == "plusone" and "The wedding" or "A long talk") end
			end },
			{ no, function() local ok, t = love.answer_invite(id, false); result(ok, t, nil, w.first) end },
		})
	end
	-- she's asked you something
	if h.ask and h.ask ~= "preg" and h.ask ~= "arc" and h.ask ~= "stay" and h.ask ~= "toy" and h.ask ~= "leave" and love.together(id) then
		local line = L.HER_ASK[h.ask]
		local th = ui.text_height(line, 600, F.body)
		ui.card(24, y, 672, th + 130, C.card3)
		ui.text(w.first .. " asks:", 48, y + 16, 600, { font = F.tiny, color = C.love })
		ui.text(line, 48, y + 46, 620, { font = F.body })
		local yes = h.ask == "gift" and "Pick a gift" or "Yes"
		ui.button(yes, 48, y + th + 60, 300, 56, function()
			if h.ask == "gift" then love.answer_ask(id, true); app.go("gift", { id = id }) return end
			local ok, txt = love.answer_ask(id, true)
			app.save()
			app.popup({ title = ok and "Yes" or "Not quite", text = txt, photo = { id, "p1" }, mood = ok and "love" or "bad", buttons = { { "OK" } } })
		end, { style = "primary", font = F.small })
		ui.button(h.ask == "gift" and "Not now" or "Not yet", 372, y + th + 60, 300, 56, function()
			local ok, txt = love.answer_ask(id, false)
			app.save()
			app.popup({ title = w.first, text = txt, photo = { id, "p1" }, mood = "bad", buttons = { { "OK" } } })
		end, { style = "secondary", font = F.small })
		y = y + th + 146
	end
	-- together: what you can do once you're seeing each other
	if love.together(id) then
		y = app.section("Together · " .. sim.evening_note(), y + 6)
		local acts = {
			{ "Invite her over", "flame", function()
				app.night_then(id, function(pr, loc) local ok, t, u = love.hookup(id, pr, false, loc); result(ok, t, u, ok and "Tonight" or "Not tonight") end)
			end, not st.janta },
			{ "Give a gift", "star", function() app.go("gift", { id = id }) end, true },
			{ "A long talk", "chat", function() local ok, t = love.deep_talk(id); result(ok, t, nil, "A long talk") end, true },
			{ "Meet her friends", "user", function() local ok, t = love.meet_friends(id); result(ok, t, nil, "Her friends") end, h.dates >= 2 },
			{ "Meet her family", "home", function() local ok, t = love.meet_family(id); result(ok, t, nil, "Her family") end, h.stage == "exclusive" },
			{ "What are we?", "ringgem", function() app.go("define", { id = id }) end, true },
			{ "Call her something", "heart", function()
				local btns = {}
				for _, n in ipairs(love.BO.HER_NAMES) do
					table.insert(btns, { "\"" .. n.name:sub(1, 1):upper() .. n.name:sub(2) .. "\"", function() local ok, t = love.name_her(id, n.id); result(ok, t, nil, w.first) end })
				end
				table.insert(btns, { "Never mind", nil, style = "secondary" })
				app.popup({ title = "What do you call her?", text = "Get it right and it becomes yours. Get it wrong and she'll let you know.", buttons = btns, cols = 2 })
			end, love.can_name(id) },
		}
		local shown = {}
		for _, a in ipairs(acts) do if a[4] ~= false then table.insert(shown, a) end end
		for i, a in ipairs(shown) do
			local c, r = (i - 1) % 2, math.floor((i - 1) / 2)
			ui.button(a[1], 24 + c * 340, y + r * 84, 332, 72, a[3], { style = "card", icon = a[2], font = F.small })
		end
		y = y + math.ceil(#shown / 2) * 84 + 6
		local note = "No limit on evenings. Gifts cost only money."
		ui.text(note, 32, y, 656, { font = F.tiny, color = C.faint })
		y = y + ui.text_height(note, 656, F.tiny) + 16
	end
	-- her Johari window
	y = app.section("Her window", y + 6)
	do
		local j, k = love.jo(id)
		local cells = {
			{ "She shows", k.open and J.TONE_WORD[j.open] or nil, "Chat a little" },
			{ "She doesn't see", k.blind == true and J.TONE_WORD[j.blind] or nil, (type(k.blind) == "number") and "Something got under her guard" or "Find what reaches her" },
			{ "She hides", k.hidden and J.TONE_WORD[j.hidden] or nil, (k.backfire or 0) > 0 and "You got too close, too soon" or "Earn her trust" },
			{ "Neither of you knows", k.drive and J.DRIVE_NAME[j.drive] or nil, "Only time together shows it" },
		}
		for i, c in ipairs(cells) do
			local cx = 24 + ((i - 1) % 2) * 340
			local cy = y + math.floor((i - 1) / 2) * 128
			ui.card(cx, cy, 332, 120, c[2] and C.card3 or C.card)
			ui.text(c[1]:upper(), cx + 18, cy + 14, 300, { font = F.tiny, color = C.faint })
			if c[2] then
				ui.text(c[2]:sub(1, 1):upper() .. c[2]:sub(2), cx + 18, cy + 46, 300, { font = F.bold, color = i == 2 and C.good or C.text, fit = true })
			else
				ui.text("?", cx + 18, cy + 40, 40, { font = F.head, color = C.faint })
				ui.text(c[3], cx + 52, cy + 48, 266, { font = F.tiny, color = C.dim, fit = true })
			end
		end
		y = y + 264
		if love.can_guess(id) then
			ui.button("What gets to her?", 24, y, 672, 60, function()
				local btns = {}
				for _, t in ipairs(J.TONES) do
					table.insert(btns, { "She melts when you're " .. J.TONE_WORD[t], function()
						local ok, txt = love.guess(id, t)
						app.save()
						app.popup({ title = ok and "You've read her" or "Not quite", text = txt, photo = { id, "p1" }, mood = ok and "love" or nil, buttons = { { "OK", function() app.refresh() end } } })
					end })
				end
				table.insert(btns, { "Not yet", nil, style = "secondary" })
				app.popup({ title = "What gets to her?", text = "Think about her stories: the people who got through to her. What did they have in common?", photo = { id, "p1" }, buttons = btns })
			end, { style = "primary", font = F.bold })
			y = y + 76
		end
	end
	-- her life before you: it comes out once you've really talked
	do
		local past = love.past(id)
		if past and h.stage ~= "pool" then
			y = app.section("Her life before you", y + 6)
			local line = (h.talks or 0) >= 1 and past or "Have a long talk with her. This is the kind of thing that comes out."
			local th = ui.text_height(line, 620, F.small)
			ui.card(24, y, 672, th + 36, C.card)
			ui.text(line, 48, y + 18, 620, { font = F.small, color = (h.talks or 0) >= 1 and C.text or C.dim })
			y = y + th + 48
		end
	end
	-- her stories
	if h.tales and #h.tales > 0 then
		y = app.section("Her stories", y + 6)
		for i = #h.tales, 1, -1 do
			local tl = h.tales[i]
			local line = "\"" .. tl.t .. "\""
			local th = ui.text_height(line, 620, F.small)
			local head = tl.q == "hidden" and 34 or 0
			ui.card(24, y, 672, th + 36 + head, C.card)
			if head > 0 then ui.text("SHE'S NEVER TOLD ANYONE THIS", 48, y + 16, 600, { font = F.tiny, color = C.love }) end
			ui.text(line, 48, y + 18 + head, 620, { font = F.small })
			y = y + th + 48 + head
		end
	end
	-- your read on her
	y = app.section("Your read on her", y + 6)
	local shown = w.shows or w.traits
	local said = {}
	for _, t in ipairs(shown) do table.insert(said, L.TRAIT_WORD[t]) end
	ui.text("Her profile comes across as: " .. table.concat(said, ", "), 32, y, 656, { font = F.small, color = C.dim })
	y = y + 40
	local read = love.read(id)
	if #read == 0 then
		ui.text("Nothing yet. Watch how she reacts to what you say.", 32, y, 656, { font = F.small, color = C.faint })
		y = y + 40
	else
		for _, r in ipairs(read) do
			local sure = r.n >= 2 and "sure" or "a hunch"
			ui.panel("pill", 32, y, 300, 46, r.n >= 2 and vmath.vector4(1, 0.3, 0.55, 0.25) or vmath.vector4(1, 1, 1, 0.08))
			ui.text(L.TRAIT_WORD[r.t] .. " · " .. sure, 32, y + 10, 300, { font = F.small, align = "center" })
			y = y + 54
		end
	end
	if #h.notes > 0 then
		y = y + 6
		for _, n in ipairs(h.notes) do
			local line = "• " .. n
			local th = ui.text_height(line, 630, F.small)
			ui.text(line, 40, y, 630, { font = F.small })
			y = y + th + 12
		end
	end
	y = y + 10
	y = app.section("What she wants", y)
	local want = h.want_known and L.WANT_SLIP[w.wants] or ("She says: " .. LOOK_NAME[w.says] .. ". You don't know yet if that's true.")
	ui.text(want, 32, y, 656, { font = F.small, color = h.want_known and C.text or C.dim })
	y = y + ui.text_height(want, 656, F.small) + 20
	if h.venues and next(h.venues) then
		y = app.section("Date spots", y)
		for _, v in ipairs(L.VENUES) do
			local r = h.venues[v.id]
			if r then
				ui.text(v.name .. ": she " .. r .. " it", 32, y, 656, { font = F.small, color = r == "loved" and C.good or (r == "hated" and C.bad or C.dim) })
				y = y + 36
			end
		end
	end
	ui.vscroll_end(y - y0 + 20)
end

------------------------------------------------------------------ planning a date
app.screens.date_pick = function(args)
	local id = args.id
	local st = sim.state()
	local w, h = W.by_id[id], love.h(id)
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go(args.back or "chat", { id = id }) end, { style = "secondary", font = F.small })
	ui.text("A date with " .. w.first, 170, 30, 520, { font = F.head, fit = true })
	ui.text(sim.evening_note() .. " · " .. sim.money(st.player.money), 170, 70, 520, { font = F.small, color = C.dim, fit = true })
	local y = 130
	for _, v in ipairs(L.VENUES) do
		local can = st.player.money >= v.cost
		ui.button("", 24, y, 672, 150, function()
			local date, why = love.start_date(id, v.id)
			if not date then app.msg(why, "bad") return end
			app.go("date", { date = date })
		end, { style = "card", enabled = can, name = "venue " .. v.id })
		ui.icon(v.icon, 80, y + 75, 56, can and C.love or C.faint)
		ui.text(v.name, 140, y + 20, 360, { font = F.bold })
		ui.text(v.line, 140, y + 58, 520, { font = F.small, color = C.dim })
		ui.text(sim.money(v.cost) .. " · " .. v.slots .. (v.slots == 1 and " evening" or " evenings"), 140, y + 98, 400, { font = F.tiny, color = C.faint })
		local known = h.venues and h.venues[v.id]
		if h.want_venue == v.id then ui.text("She asked for this", 460, y + 20, 210, { font = F.tiny, align = "right", color = C.love })
		elseif known then ui.text("She " .. known .. " it", 500, y + 98, 170, { font = F.tiny, align = "right", color = known == "loved" and C.good or (known == "hated" and C.bad or C.dim) }) end
		y = y + 160
	end
end

------------------------------------------------------------------ the date itself
app.screens.date = function(args)
	local date = args.date
	local w = W.by_id[date.id]
	ui.background()
	app.photo(date.id, "p1", 0, 0, 720, 580, { no_label = true })
	ui.img(ui.ui_tex("fade"), 0, 300, 720, 290, vmath.vector4(0.06, 0.03, 0.06, 1))
	ui.text(date.venue.name .. " with " .. w.first, 32, 420, 656, { font = F.title, fit = true })
	local n = #date.beats
	ui.text("Moment " .. math.min(date.step, n) .. " of " .. n, 32, 482, 300, { font = F.small, color = C.dim })
	if date.last then
		local col = date.last.d >= 3 and C.good or (date.last.d <= -2 and C.bad or C.dim)
		ui.text(date.last.text, 32, 520, 656, { font = F.small, color = col, fit = true })
	end
	local beat = date.beats[date.step]
	local bh = ui.text_height(beat[2], 616, F.head) + 44
	ui.card(24, 568, 672, bh)
	ui.text(beat[2], 52, 588, 616, { font = F.head })
	local y = 568 + bh + 14
	local avail = 1266 - y
	local oh = math.min(150, math.floor((avail - 3 * 10) / 4))
	for i, o in ipairs(beat[3]) do
		local tag, tcol = love.option_tag(date, i)
		ui.button("", 24, y, 672, oh, function()
			local d = love.date_pick(date, i)
			if d >= 3 then ui.sfx("good") elseif d <= -2 then ui.sfx("bad") else ui.sfx("tap") end
			if date.step > n then
				local r = love.finish_date(date)
				app.save()
				app.go("her", { id = date.id, back = "chat" })
				local text = date.last.text .. "\n\n" .. r.text
				if r.night then text = text .. "\n\n" .. r.night end
				if r.ended then text = text .. "\n\n" .. r.ended end
				local mood = (r.res == "great" or r.res == "good") and "love" or (r.res == "bad" and "bad" or nil)
				local title = ({ great = "A great date", good = "A good date", meh = "An okay date", bad = "A bad date" })[r.res]
				app.popup({ title = title, text = text, photo = { date.id, "p1" }, mood = mood, buttons = { { "OK" } } })
				app.after()
			else
				app.refresh()
			end
		end, { style = "card", tint = C.card3, name = "opt " .. i })
		local th = ui.text_height(o[1], 620, F.body)
		local ty = y + math.floor((oh - th - (tag and 30 or 0)) / 2)
		ui.text(o[1], 50, ty, 620, { font = F.body })
		if tag then ui.text(tag, 50, ty + th + 6, 620, { font = F.tiny, color = C[tcol] }) end
		y = y + oh + 10
	end
end

------------------------------------------------------------------ full-screen photos
app.screens.viewer = function(args)
	local id, slot = args.id, args.slot
	local zoom = args.zoom or 1
	args.ox, args.oy = args.ox or 0, args.oy or 0
	ui.box(-200, -400, 1120, 2080, vmath.vector4(0, 0, 0, 1))
	local fid = love.photo_id(id, slot)
	local t = ui.photo_tex(fid)
	local node
	if t then
		local iw, ih = ui.tex_dims(t)
		local sc = math.min(720 / iw, 1280 / ih) * zoom
		local dw, dh = iw * sc, ih * sc
		-- keep the photo covering the screen when zoomed
		local mx, my = math.max(0, (dw - 720) / 2), math.max(0, (dh - 1280) / 2)
		args.ox = math.max(-mx, math.min(mx, args.ox)); args.oy = math.max(-my, math.min(my, args.oy))
		node = ui.img(t, 360 - dw / 2 + args.ox, 640 - dh / 2 + args.oy, dw, dh)
	else
		app.photo(id, slot, 0, 240, 720, 800)
	end
	local base = node and gui.get_position(node)
	ui.swiper(0, 0, 720, 1280, function(dx, dy)
		if node and zoom > 1 then gui.set_position(node, vmath.vector3(base.x + dx, base.y + dy, 0)) end
	end, function(dx, dy)
		if math.abs(dx) < 12 and math.abs(dy) < 12 then
			args.zoom = zoom > 1 and 1 or 2.2
			args.ox, args.oy = 0, 0
		elseif zoom > 1 then
			args.ox, args.oy = args.ox + dx, args.oy - dy
		else
			-- swipe sideways for the next photo she lets you see
			local all = {}
			for _, s in ipairs(love.PUBLIC) do table.insert(all, s) end
			for _, s in ipairs(love.LOCKED) do if love.can_see(id, s) then table.insert(all, s) end end
			local k = 1
			for i, s in ipairs(all) do if s == slot then k = i end end
			if dx < -80 then k = k % #all + 1 elseif dx > 80 then k = (k - 2) % #all + 1 end
			args.slot = all[k]
		end
		app.refresh()
	end)
	ui.button("Close", 540, 40, 150, 64, function() app.go(args.back, args.args) end, { style = "secondary", font = F.small })
	ui.text("Tap to zoom · swipe for the next photo", 0, 1210, 720, { font = F.tiny, align = "center", color = vmath.vector4(1, 1, 1, 0.6) })
end

------------------------------------------------------------------ gifts
app.screens.gift = function(args)
	local id = args.id
	local st = sim.state()
	local w = W.by_id[id]
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go("her", { id = id }) end, { style = "secondary", font = F.small })
	ui.text("A gift for " .. w.first, 170, 30, 520, { font = F.head, fit = true })
	ui.text("You have " .. sim.money(st.player.money) .. ". Gifts cost only money.", 170, 70, 520, { font = F.small, color = C.dim, fit = true })
	local y = 130
	for _, g in ipairs(L.GIFTS) do
		local can = st.player.money >= g.cost
		ui.button("", 24, y, 672, 110, function()
			local ok, txt = love.gift(id, g.id)
			app.save()
			app.go("her", { id = id })
			app.popup({ title = g.name, text = txt, photo = { id, "p1" }, mood = ok and "love" or "bad", buttons = { { "OK" } } })
		end, { style = "card", enabled = can, name = "gift " .. g.id })
		ui.icon("star", 80, y + 55, 44, can and C.love or C.faint)
		ui.text(g.name, 140, y + 20, 520, { font = F.bold })
		ui.text(sim.money(g.cost), 140, y + 62, 520, { font = F.small, color = can and C.gold or C.faint })
		y = y + 120
	end
	ui.text("Every woman likes different things. Each extra gift in a season means less, and the same one twice means half.", 32, y + 10, 656, { font = F.tiny, color = C.faint })
end

------------------------------------------------------------------ what are we?
app.screens.define = function(args)
	local id = args.id
	local w, h = W.by_id[id], love.h(id)
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go("her", { id = id }) end, { style = "secondary", font = F.small })
	ui.text("You and " .. w.first, 170, 30, 520, { font = F.head, fit = true })
	ui.text("Right now: " .. love.stage_name(h), 170, 70, 520, { font = F.small, color = C.violet })
	local y = 140
	ui.text("What do you want this to be? She'll answer honestly, and she may not want the same thing.", 32, y, 656, { font = F.small, color = C.dim })
	y = y + 80
	for _, o in ipairs(love.define_options(id)) do
		local open = o[4] ~= false
		ui.button("", 24, y, 672, 104, function()
			local function go()
				local ok, txt = love.define(id, o[1])
				app.save()
				app.go("her", { id = id })
				app.popup({ title = o[2], text = txt, photo = { id, "p1" }, mood = ok and "love" or "bad", buttons = { { "OK" } } })
			end
			if o[1] == "end" or o[1] == "propose" then
				app.popup({ title = o[2] .. "?", text = o[1] == "end" and ("End things with " .. w.first .. "?") or ("Propose to " .. w.first .. "? The ring costs " .. sim.money(200000) .. "."),
					buttons = { { "Yes", go, style = o[1] == "end" and "danger" or "primary" }, { "Not now" } } })
			else go() end
		end, { style = "card", enabled = open, name = "define " .. o[1] })
		ui.text(o[2], 52, y + 18, 600, { font = F.bold, color = o[1] == "end" and C.bad or (open and C.text or C.faint), fit = true })
		ui.text(o[3], 52, y + 60, 600, { font = F.small, color = C.dim, fit = true })
		y = y + 114
	end
end
