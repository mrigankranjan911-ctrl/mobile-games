-- App shell: navigation, pop-ups, toasts, text entry, the header and tab dock, saving, photos, help.
local ui = require("game.ui")
local sim = require("game.sim")
local love = require("game.love")
local D = require("game.data")
local W = require("game.women")
local meet = require("game.meet")
local C, F = ui.COL, ui.FONT

local M = { screens = {}, nav = { name = "title", args = {} }, updater = nil }
local popups = {}
local current

M.SAVE = sys.get_save_file("leftonread", "save1")
M.SETTINGS = sys.get_save_file("leftonread", "settings")

function M.save()
	local st = sim.state()
	if st and st.player then sys.save(M.SAVE, st) end
end
function M.has_save()
	local t = sys.load(M.SAVE)
	return t and t.version and t.player ~= nil
end
function M.load()
	local t = sys.load(M.SAVE)
	sim.set_state(t)
	sim.migrate()
	t.pending_matches = t.pending_matches or {}
	return t
end
function M.save_settings() sys.save(M.SETTINGS, ui.settings) end

local renders = 0
local rendering, pending = false, false
local function render()
	renders = renders + 1
	if rendering then pending = true return end
	rendering = true
	local guard = 0
	repeat
		pending = false
		guard = guard + 1
		local ok, err = pcall(function()
			ui.clear()
			M.updater = nil
			M.screens[M.nav.name](M.nav.args)
		end)
		if not ok then
			print("SCREEN ERROR (" .. tostring(M.nav.name) .. "): " .. tostring(err))
			current, popups = nil, {}
			pcall(M.draw_error, err)
		elseif current and not pending then
			local ok2, err2 = pcall(M.draw_popup, current)
			if not ok2 then
				print("POPUP ERROR: " .. tostring(err2))
				current = table.remove(popups, 1)
				pending = true
				M.last_error = tostring(err2)
			end
		end
	until not pending or guard > 5
	rendering = false
end
function M.draw_error(err)
	M.last_error = tostring(err)
	ui.clear()
	ui.box(0, 0, 720, 1280, C.bg)
	ui.text("Something broke on this screen", 40, 360, 640, { font = F.title, align = "center", fit = true })
	ui.text("Your game is saved. Please send Claude a screenshot of this, then tap below to carry on.\n\n" ..
		tostring(M.nav.name) .. ": " .. tostring(err):sub(1, 300), 40, 440, 640, { font = F.small, color = C.dim })
	ui.button("Back home", 160, 860, 400, 90, function() M.go("life") end, { style = "primary" })
end

function M.go(name, args)
	if M.text_handler then M.stop_text() end
	M.nav = { name = name, args = args or {} }
	render()
end
function M.refresh() render() end
ui.on_page = function() render() end
ui.modal_open = function() return current ~= nil end

------------------------------------------------------------------ pop-ups (bottom sheets)
-- popup { title=, text=, mood=, photo = {id, slot}, buttons = { {label, fn, style=}, ... } }
function M.popup(p)
	table.insert(popups, p)
	if not current then
		current = table.remove(popups, 1)
		ui.scroll_reset("popup_text")
		render()
		M.mood_sound(current.mood)
	end
end
function M.mood_sound(m)
	if m == "good" then ui.sfx("good") elseif m == "coin" then ui.sfx("cash") elseif m == "bad" then ui.sfx("bad"); ui.vibrate(40)
	elseif m == "love" then ui.sfx("love"); ui.vibrate(50) elseif m == "match" then ui.sfx("match"); ui.vibrate(80)
	elseif m == "level" then ui.sfx("fanfare"); ui.vibrate(80) end
end
function M.msg(text, mood, title, on_close)
	M.popup({ text = text, mood = mood, title = title, buttons = { { "OK", on_close } } })
end
local function close(fn)
	current = table.remove(popups, 1)
	ui.scroll_reset("popup_text")
	local r = renders
	if fn then fn() end
	if renders == r then render() end
	if current then M.mood_sound(current.mood) end
end
M.close_popup = close
function M.has_popup() return current ~= nil end

function M.draw_popup(p)
	ui.modal_from = #ui.regions + 1
	ui.box(-200, -400, 1120, 2080, C.shade)
	ui.hit(-200, -400, 1120, 2080, function() end)
	local _, ey = ui.view_extra()
	local tw, lx0 = 600, 60
	local has_pt = p.photo ~= nil
	local th = p.text and ui.text_height(p.text, tw, F.body) or 0
	-- (1.6) p.cols = 2 lays the buttons out in two columns (a last odd one spans both)
	local nb = #(p.buttons or {})
	local rows_n = p.cols == 2 and math.ceil(nb / 2) or nb
	local bh = rows_n * 88
	local fixed = 92 + bh + (p.title and 62 or 0) + (has_pt and 200 or 0)
	local max_h = ui.H - 90
	local text_h = th
	if fixed + th > max_h then text_h = math.max(120, max_h - fixed) end
	local h = math.max(260, text_h + fixed)
	local y = ui.H - h
	local g = ui.group_begin()
	ui.panel("sheet", 0, y, 720, h + ey + 80, C.card2)
	ui.panel("pill", 332, y + 14, 56, 6, vmath.vector4(1, 1, 1, 0.18))
	local ty = y + 40
	if has_pt then
		M.face(p.photo[1], ui.W / 2 - 88, ty, 176, { circle = true, bg = C.card2, slot = p.photo[2] })
		ty = ty + 200
	end
	if p.title then
		local col = (p.mood == "bad" and C.bad) or ((p.mood == "good") and C.good) or ((p.mood == "love" or p.mood == "match") and C.love)
			or (p.mood == "coin" and C.gold) or (p.mood == "level" and C.violet) or C.text
		ui.text(p.title, lx0, ty, tw, { font = F.head, align = "center", color = col })
		ty = ty + 62
	end
	if p.text then
		if text_h < th then
			local sy = ui.scroll_begin("popup_text", lx0 - 16, ty - 6, tw + 32, text_h + 12, { bg = C.card2 })
			ui.text(p.text, lx0, sy + 6, tw, { color = C.dim })
			ui.scroll_end(th + 12)
		else
			ui.text(p.text, lx0, ty, tw, { color = C.dim })
		end
	end
	local by = y + h - bh - 26
	for i, b in ipairs(p.buttons or {}) do
		local bx, bw, row = 40, 640, i - 1
		if p.cols == 2 then
			row = math.floor((i - 1) / 2)
			if not (i == nb and nb % 2 == 1) then bx, bw = 40 + ((i - 1) % 2) * 328, 312 end
		end
		ui.button(b[1], bx, by + row * 88, bw, 76, function() close(b[2]) end,
			{ enabled = b.enabled ~= false, style = b.style or (i == 1 and "primary" or "secondary"), fit = p.cols == 2 or nil })
	end
	ui.group_end()
	if not p._shown then
		p._shown = true
		gui.set_position(g, vmath.vector3(0, -(h + 40), 0))
		gui.animate(g, "position", vmath.vector3(0, 0, 0), gui.EASING_OUTCUBIC, 0.32)
		if p.mood == "match" then ui.burst(360, y + 120, C.love, 40); ui.shake(8)
		elseif p.mood == "love" then ui.burst(360, y + 80, C.love, 24)
		elseif p.mood == "level" then ui.burst(360, y + 60, C.violet, 34) end
	end
end

-- (1.7) starting a company: pick what it does
function M.found_popup()
	local SU = require("game.startup")
	local btns = {}
	for _, sc in ipairs(SU.SECTORS) do
		table.insert(btns, { sc.name, function()
			local ok, t = SU.found(sc.id); M.save()
			M.popup({ title = ok and "You're a founder" or "Not yet", text = t, mood = ok and "level" or "bad", buttons = { { "OK" } } })
		end })
	end
	table.insert(btns, { "Not now", nil, style = "secondary" })
	M.popup({ title = "Start your own company", text = "You quit your job and put " .. sim.money(SU.COST) .. " in. Pay drops to a founder's salary and it takes one more work point a season than a job to stand still. Effort grows revenue, revenue grows the valuation, and luck does the rest. Sell any time.", buttons = btns, cols = 2 })
end

------------------------------------------------------------------ toasts
function M.show_toasts()
	local st = sim.state()
	if not st or #st.toasts == 0 then return end
	local y = 168
	for i = 1, math.min(3, #st.toasts) do
		local t = st.toasts[i]
		local col = C[t.k] or C.text
		local th = ui.text_height(t.t, 600, F.small)
		local n = ui.panel("card", 40, y, 640, th + 28, C.card3)
		ui.text(t.t, 60, y + 14, 600, { font = F.small, color = col })
		gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.6, 2.8 + i * 0.4)
		y = y + th + 36
		if t.k == "level" then ui.sfx("fanfare") end
	end
	st.toasts = {}
end

------------------------------------------------------------------ text entry
function M.stop_text()
	pcall(gui.hide_keyboard)
	M.text_handler = nil
	M.editing = nil
end
local function clean(s) return (s or ""):gsub("[%c]", "") end
function M.text_field(id, x, y, w, h, get, set, maxlen)
	local editing = M.editing == id
	ui.panel("card", x, y, w, h, editing and C.card3 or C.card)
	ui.text((get() or "") .. (editing and "|" or ""), x + 20, y + h / 2 - ui.line_h(F.bold) / 2 + 2, w - 40, { font = F.bold, fit = true })
	ui.hit(x, y, w, h, function()
		M.editing = id
		M.text_handler = function(kind, t)
			local v = get() or ""
			if kind == "text" then
				if t:find("\n") then M.stop_text() M.refresh() return end
				set((v .. clean(t)):sub(1, maxlen or 24))
			elseif kind == "back" then set(v:sub(1, -2))
			elseif kind == "enter" then M.stop_text() end
			M.refresh()
		end
		gui.show_keyboard(gui.KEYBOARD_TYPE_DEFAULT, false)
		M.refresh()
	end, "field " .. id)
end

------------------------------------------------------------------ her photos
-- her photo as a cropped card; missing files show her initials on a gradient, clearly marked
function M.photo(id, slot, x, y, w, h, opts)
	opts = opts or {}
	local fid = love.photo_id(id, slot)
	local small = w <= 420 and h <= 560
	local t = ui.photo_tex(fid, small)
	-- a public photo that hasn't arrived yet: show another of her public photos rather than a blank
	if not t and not love.UNLOCK[slot] and not opts.exact then
		for _, alt in ipairs({ "p1", "p2", "p3" }) do
			t = ui.photo_tex(love.photo_id(id, alt), small)
			if t then break end
		end
	end
	if t then
		ui.cover(t, x, y, w, h, nil, opts.zoom, opts.fx, opts.fy)
		return true
	end
	local wm = W.by_id[id]
	local hsh = 0
	for c in id:gmatch(".") do hsh = (hsh * 31 + c:byte()) % 997 end
	local cols = { { 0.62, 0.2, 0.45 }, { 0.42, 0.24, 0.68 }, { 0.7, 0.32, 0.3 }, { 0.25, 0.35, 0.6 }, { 0.55, 0.3, 0.55 } }
	local c = cols[hsh % #cols + 1]
	local n = ui.box(x, y, w, h, vmath.vector4(c[1], c[2], c[3], 1))
	local g = ui.ui_tex("tile_grad")
	if g then gui.set_texture(n, g) end
	local f = w >= 300 and F.title or (w >= 120 and F.head or F.bold)
	local ini = wm.first:sub(1, 1) .. wm.last:sub(1, 1)
	ui.text(ini, x, y + h / 2 - ui.line_h(f) / 2 - (w >= 300 and 20 or 0), w, { font = f, align = "center", fit = true })
	if w >= 300 and not opts.no_label then
		ui.text("Photo coming soon", x, y + h / 2 + 30, w, { font = F.small, align = "center", color = vmath.vector4(1, 1, 1, 0.7) })
	end
	return false
end
-- a round face (her first photo, or another slot)
function M.face(id, x, y, size, opts)
	opts = opts or {}
	M.photo(id, opts.slot or "p1", x, y, size, size, { no_label = true, fy = 0.3 })
	local m = ui.box(x - 1, y - 1, size + 2, size + 2, opts.bg or C.card)
	local mt = ui.ui_tex(opts.circle == false and "pmask" or "pmask_circle")
	if mt then
		gui.set_texture(m, mt)
		if opts.circle == false then local s = math.min(24, math.floor(size / 2)); gui.set_slice9(m, vmath.vector4(s, s, s, s)) end
	end
end

M.PHOTO_ICON = { cool = "star", nerdy = "book", gym = "gym", travel = "airport", suited = "briefcase", dog = "heart", guitar = "flame", cooking = "restaurant" }
-- one of your own profile photos: the picture you uploaded for it, or a tile
function M.my_photo(pid, x, y, w, h, selected)
	local photo = require("game.photo")
	local t = photo.tex(pid) or ui.texture("pp_" .. pid, "/assets/player/" .. pid .. ".jpg")
	if t then
		ui.cover(t, x, y, w, h)
		ui.img(ui.ui_tex("fade"), x, y + h * 0.6, w, h * 0.4, vmath.vector4(1, 1, 1, 0.8))
		ui.text(D.PHOTO[pid].name, x + 6, y + h - 36, w - 12, { font = F.tiny, align = "center", fit = true })
	else
		ui.panel("card", x, y, w, h, selected and C.card3 or C.card2)
		ui.icon(M.PHOTO_ICON[pid] or "user", x + w / 2, y + h / 2 - 16, math.min(w, h) * 0.36, selected and C.love or C.dim)
		ui.text(D.PHOTO[pid].name, x + 6, y + h - 40, w - 12, { font = F.tiny, align = "center", color = selected and C.text or C.dim, fit = true })
	end
end

------------------------------------------------------------------ chrome: header and tab dock
function M.header()
	local st = sim.state()
	local p = st.player
	ui.box(-200, -300, 1120, 450, C.glass)
	ui.box(-200, 150, 1120, 1, vmath.vector4(1, 1, 1, 0.07))
	ui.text(D.SEASONS[st.season].name .. " " .. st.year .. " · " .. D.SEASONS[st.season].months, 28, 16, 380, { font = F.head, fit = true })
	ui.text("Age " .. p.age .. " · " .. sim.title(), 28, 60, 400, { font = F.small, color = C.dim, fit = true })
	-- the season's slots
	local n = st.slots_this
	local sw = (372 - (n - 1) * 6) / n
	for i = 1, n do
		local used, cur = i < st.slot, i == st.slot
		local x = 28 + (i - 1) * (sw + 6)
		if cur then ui.panel("btn_grad", x, 104, sw, 10, C.white)
		else ui.panel("bar", x, 104, sw, 10, used and vmath.vector4(1, 1, 1, 0.08) or vmath.vector4(1, 1, 1, 0.32)) end
	end
	local left = sim.slots_left()
	ui.text(left .. " of " .. n .. " slots left · " .. sim.evening_note(), 28, 120, 372, { font = F.tiny, color = C.faint, fit = true })
	-- money and stress
	ui.text(sim.money(p.money), 410, 16, 168, { font = F.head, color = p.money < 0 and C.bad or C.money, align = "right", fit = true })
	local sname, sk = sim.stress_state()
	ui.text("Stress " .. math.floor(p.stress) .. " · " .. sname, 410, 60, 168, { font = F.tiny, color = C[sk] or C.text, align = "right", fit = true })
	ui.bar(428, 96, 150, 10, p.stress, 100, p.stress >= 70 and C.bad or (p.stress >= 40 and C.warn or C.good))
	ui.text(st.swipes .. " swipes left", 410, 120, 168, { font = F.tiny, color = C.love, align = "right", fit = true })
	-- you, in a ring (tap for Me)
	M.me_ring(596, 22, 100)
	ui.button("", 590, 10, 120, 130, function() M.go("me") end, { style = "ghost", name = "me" })
end

-- your main photo in a pink ring, or your initial
function M.me_ring(x, y, size)
	local photo = require("game.photo")
	local st = sim.state()
	local name = st and st.player and st.player.first or "You"
	ui.img(ui.ui_tex("ring"), x, y, size, size, C.love)
	local pad = math.floor(size * 0.08)
	local t = photo.tex("me")
	if t then
		ui.cover(t, x + pad, y + pad, size - pad * 2, size - pad * 2)
	else
		local n = ui.box(x + pad, y + pad, size - pad * 2, size - pad * 2, vmath.vector4(0.55, 0.22, 0.45, 1))
		local g = ui.ui_tex("tile_grad")
		if g then gui.set_texture(n, g) end
		local f = size >= 140 and F.title or F.head
		ui.text(name:sub(1, 1):upper(), x, y + size / 2 - ui.line_h(f) / 2, size, { font = f, align = "center" })
	end
	local m = ui.box(x + pad - 1, y + pad - 1, size - pad * 2 + 2, size - pad * 2 + 2, C.head_bg)
	local mt = ui.ui_tex("pmask_circle")
	if mt then gui.set_texture(m, mt) end
end

-- choose a picture from the phone for one of your photos
function M.upload(key)
	local photo = require("game.photo")
	if not photo.available() then
		M.msg("Choosing a photo works in the Android app. This build has no photo picker.", nil, "Your photo")
		return
	end
	photo.pick(key, function(ok)
		if ok then ui.sfx("good"); M.refresh()
		else M.msg("No photo was chosen. Try again and pick a picture from your gallery.", nil, "Your photo") end
	end)
end

M.TABS = {
	{ id = "life", label = "Life", icon = "home" },
	{ id = "swipe", label = "App", icon = "flame" },
	{ id = "chats", label = "Chats", icon = "chat" },
	{ id = "people", label = "Her notes", icon = "eye" },
	{ id = "me", label = "Me", icon = "user" },
}
function M.tabbar(active)
	local st = sim.state()
	ui.panel("pill", 16, 1178, 688, 88, C.glass)
	ui.panel("outline", 16, 1178, 688, 88, vmath.vector4(1, 1, 1, 0.07))
	local w = 672 / #M.TABS
	for i, t in ipairs(M.TABS) do
		local x = 24 + (i - 1) * w
		local on = active == t.id
		if on then ui.panel("pill", x + 6, 1186, w - 12, 72, vmath.vector4(1, 0.25, 0.5, 0.22)) end
		ui.hit(x, 1174, w, 106, function() M.go(t.id) end, "tab " .. t.id)
		ui.icon(t.icon, x + w / 2, 1210, 34, on and C.white or C.faint)
		ui.text(t.label, x, 1232, w, { font = F.tiny, align = "center", color = on and C.white or C.faint })
		local badge = 0
		if t.id == "chats" then
			for _, wm in ipairs(love.active()) do
				local h = love.h(wm.id)
				if h.turn == "me" and not h.ghost then badge = badge + 1 end
			end
		elseif t.id == "swipe" then badge = (st.swipes > 0 and love.top()) and st.swipes or 0 end
		if badge > 0 then
			ui.img(ui.ui_tex("circle"), x + w / 2 + 10, 1184, 30, 30, C.love)
			ui.text(tostring(badge), x + w / 2 + 10, 1187, 30, { font = F.tiny, align = "center" })
		end
	end
end

-- after any action: the season report, then matches and toasts
-- before a night in: with or without protection
-- 1.0: where, then protection. fn(protect, place)
function M.night_then(id, fn)
	local btns = {}
	for _, o in ipairs(love.places(id)) do
		local label = o.blocked and (o.name .. ": " .. o.blocked) or o.name
		if o.cost then label = label .. " · " .. sim.money(o.cost) end
		if o.tag then label = label .. "  ·  " .. o.tag end
		if o.blocked then
			table.insert(btns, { label, function() M.popup({ title = "Not there", text = "\"He's home this week. Not there.\" She suggests somewhere else.", photo = { id, "p1" }, buttons = { { "OK", function() M.night_then(id, fn) end } } }) end, style = "danger" })
		else
			table.insert(btns, { label, function() M.protect_then(id, function(pr) fn(pr, o.id) end, love.raw_tag(id)) end, style = o.tag and "primary" or "secondary" })
		end
	end
	table.insert(btns, { "Cancel", nil, style = "secondary" })
	M.popup({ title = "Where tonight?", text = "Where you are changes everything. Some places she'll love; some come with a risk.", buttons = btns })
end
function M.protect_then(id, fn, hint)
	M.popup({ title = "Protection?", photo = { id, "p1" },
		text = (hint and (hint .. "\n\n") or "") .. "Without it there's a real chance she gets pregnant. Some women won't go without it.",
		buttons = { { "With protection", function() fn(true) end }, { "Without", function() fn(false) end, style = "secondary" }, { "Cancel", nil, style = "secondary" } } })
end

function M.after()
	local st = sim.state()
	-- women you've met off the app: work, nights out, friends, your mother's rishtas
	for _ = 1, 3 do
		local m = meet.next_meet()
		if not m then break end
		local btns = {}
		for i, b in ipairs(m.buttons) do
			local fn = b[2]
			table.insert(btns, { b[1], function()
				local txt = fn and fn() or nil
				M.save()
				if txt then M.popup({ title = m.title, text = txt, photo = m.photo, buttons = { { "OK" } } }) end
			end, style = i > 1 and "secondary" or nil })
		end
		M.popup({ title = m.title, text = m.text, photo = m.photo, mood = "love", buttons = btns })
	end
	-- a close call after a night: someone's coming
	local cc = love.close_call()
	if cc then
		local spec = love.BO.CLOSE[cc.risk]
		local btns = {}
		for i, o in ipairs(spec.opts) do
			table.insert(btns, { o.label, function()
				local txt, mood = love.close_choose(o.id)
				M.save()
				if txt then M.popup({ title = mood == "love" and "Close one" or "Caught", text = txt, photo = { cc.id, "p1" }, mood = mood, buttons = { { "OK", function() M.refresh() end } } }) end
			end, style = i == #spec.opts and "secondary" or nil })
		end
		M.popup({ title = spec.title, text = spec.text, photo = { cc.id, "p1" }, mood = "bad", buttons = btns })
	end
	-- (1.9) the after: hold her and talk, sleep, or go
	if cc then st.after_night = nil end
	local an = st.after_night
	if an and not cc then
		local SC = love.SC
		local btns = {}
		for i, o in ipairs(SC.AFTER) do
			table.insert(btns, { o.label, function()
				local txt = SC.after_choose(an.id, o.id)
				M.save()
				M.popup({ title = "After", text = txt, photo = { an.id, "p1" }, mood = o.id == "go" and nil or "love", buttons = { { "OK", function() M.refresh() end } } })
			end, style = i > 1 and "secondary" or nil })
		end
		M.popup({ title = "After", text = "What now?", photo = { an.id, "p1" }, buttons = btns })
	end
	-- private photos she's just sent you
	local fresh = love.fresh_unlocks()
	if st.quiet_unlocks then st.quiet_unlocks = nil; fresh = {} end
	for _, u in ipairs(fresh) do
		local w = W.by_id[u.id]
		M.popup({ title = w.first .. " sent you a photo", text = "Just for you. (" .. love.UNLOCK[u.slot][3] .. ")", photo = { u.id, u.slot }, mood = "love",
			buttons = { { "See it", function() M.go("viewer", { id = u.id, slot = u.slot, back = "her", args = { id = u.id } }) end }, { "Later", nil, style = "secondary" } } })
	end
	M.save()
	if st.over then M.go("ending") return end
	if st.season_report then
		local r = st.season_report
		st.season_report = nil
		M.popup({ title = r.title, text = table.concat(r.lines, "\n"), mood = "level", buttons = { { "Next season" } } })
	end
end

-- "?" on the main screens
function M.help_button(topic)
	ui.button("?", 640, 170, 56, 56, function() M.go("help", { back = M.nav.name, topic = topic }) end, { style = "secondary", font = F.head, name = "help" })
end

-- the first visit to a tab: a short tip, once
function M.tip(key, title, text)
	local st = sim.state()
	if st.seen_help[key] then return end
	st.seen_help[key] = true
	M.popup({ title = title, text = text, buttons = { { "Got it" } } })
end

------------------------------------------------------------------ small widgets
function M.section(title, y, x, w)
	ui.text(title:upper(), x or 32, y, w or 656, { font = F.tiny, color = C.faint })
	return y + 34
end
function M.kv(k, v, y, col, x, w)
	x = x or 48; w = w or 624
	ui.text(k, x, y, w * 0.6, { font = F.small, color = C.dim })
	ui.text(v, x + w * 0.4, y, w * 0.6, { font = F.num, color = col or C.text, align = "right", fit = true })
	return y + 36
end
-- a row with a small five-step bar: her background and how wealthy (1.3)
function M.kv_bar(k, v, level, y, x, w)
	x = x or 48; w = w or 624
	ui.text(k, x, y, w * 0.35, { font = F.small, color = C.dim })
	local bx = x + w - 5 * 18 + 6
	for i = 1, 5 do
		ui.img(ui.ui_tex("circle"), bx + (i - 1) * 18, y + 6, 14, 14, i <= level and C.gold or vmath.vector4(1, 1, 1, 0.3))
	end
	ui.text(v, x + w * 0.3, y, w * 0.7 - 5 * 18 - 8, { font = F.num, color = C.text, align = "right", fit = true })
	return y + 36
end
function M.segments(list, active, y, on)
	local w = (720 - 48) / #list
	for i, s in ipairs(list) do
		ui.button(s[2], 24 + (i - 1) * w + 3, y, w - 6, 56, function() on(s[1]) end,
			{ style = active == s[1] and "gold" or "card", font = F.small, tint = active ~= s[1] and C.card or nil })
	end
	return y + 76
end

M.HELP = {
	{ "Your goal", "Live your twenties and thirties in Delhi. Build a career, look after yourself, and find what you want from love: a string of flings, something steady, or the one. The game ends at 50, or whenever you choose to end your story." },
	{ "Time", "A year has six seasons. Each season has eight day slots. Working, the gym, reading or a night out with friends take a slot. Evenings are for her: dates, nights in, long talks and meeting her people. There's no limit on evenings. Swiping and texting are free. When the slots run out, the season ends: you're paid, rent goes out, and your work is rated." },
	{ "How she sees you", "Every woman shows you one face and may think something else: smitten on the outside, settled for less inside. Messages, dates and long talks reveal what she really thinks, and her verdict on you. She also rates you as a provider and on how fast you answer her: a week or two is dependable, a whole season is flaky. Both decide whether she'll move in or marry you." },
	{ "Her people and her life", "Every woman has people: a best friend, sisters, a flatmate, a boss, a rival, sometimes a mother or daughter. Long talks and meeting her friends and family tell you who they are. Word travels: see two friends and they may warn each other off; rivals compete; a happy woman sets you up with her friend; a woman you hurt tells her people. Her life moves too: promotions, layoffs, family pressure, a sister's wedding. Being there when she needs you counts." },
	{ "Nights", "Each night is a scene, and afterwards you choose: talk till it's light (her heart), sleep, or leave before morning. The spark wears with sameness: some women want fire and get bored of the same night twice; others turn it into comfort. Something new, or a season apart, brings it back. She texts the morning after, sometimes asking for something next time; give it to her within a few weeks. Too many late nights and work notices." },
	{ "Your own company", "On Me, you can quit your job and start a company with ₹10 L of your savings. Work slots grow its revenue; it takes 4 work points a season just to stand still. The valuation follows revenue, rounds dilute your stake, and you can sell it any time and go back to a job, or start again." },
	{ "Risks", "Nights without protection can mean a pregnancy, and what happens next is her call as much as yours. Gifts drain your account and mean less the more you give. A woman who wants something real won't stay happy with nights and no dates. Debt and children both cost you every season." },
	{ "She reaches out", "Once she's comfortable, she starts things herself: come over, a hint about a gift, a long talk, a date somewhere she likes. It depends on who she is. Answer on her notes. Saying no costs a little; ignoring her costs more." },
	{ "Stress", "Work, chasing promotions, chasing media and juggling women raise stress. Netflix, reading, the gym, good dates and nights together bring it down. Above 70, dates go worse, work slows and your health slips. Above 90 you burn out and lose slots." },
	{ "Work", "Earn work points each season (Work: 1, Hustle late: 2). Five or more is a strong season. Strong years and a good mind, charm and looks get you promoted at the end of the year (Wedding season)." },
	{ "The app", "You get eight swipes a season. Her profile shows her age, work, three prompts, three photos and what she says she wants. About a third of profiles lie: a bold profile can hide a sweet, shy woman, and the other way round. Photos don't lie, and every lying profile keeps one honest answer. Tap a card to see her whole profile." },
	{ "Matches", "You never see why she matched or didn't. Your looks, charm, mind, career, money, fame, reputation, education, your photos, your prompts and what you're looking for all count, but each woman weighs them differently. Being too much can count against you too: a woman who wants something lasting may decide you'll never settle." },
	{ "Chatting", "Reply in one of five tones: warm, witty, flirty, curious or direct. Each woman likes some tones and dislikes others. Her replies take time (slots), depending on how interested she is and how busy she is. Leave her waiting too long and she goes cold. After a few good exchanges you can ask her out, or she'll ask you." },
	{ "Her notes", "Every strong reaction teaches you something about who she really is. Her notes page keeps your read on her, what she lets slip about what she wants, and the date spots she loved or hated." },
	{ "Dates", "Pick a venue: movies, cheap eats, fine dining, a long drive, a picnic or a weekend getaway. Then handle a few moments. How it goes depends on her, the venue, your choices, your looks and charm, and your stress. When she's ready is her own clock, not her type." },
	{ "Relationships", "Talking, dating, exclusive. Women you're dating want an evening every season; exclusive partners want two. See more than one woman while you're exclusive and she may find out: she might leave quietly, call you out online, tell the others, or stay because she's in too deep. Women have their own lives: they get busy, move cities, or meet someone else." },
	{ "Photos", "Each woman has three profile photos and five private ones she sends you as things grow: after your first good date, your first night, when you make it official, your fifth good date and your fifth night. Her photos say something about her, but not always the truth. Tap any photo to view it full screen; tap again to zoom, and drag to look around." },
}

return M
