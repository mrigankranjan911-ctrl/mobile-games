-- App shell: navigation, pop-ups, saving, portraits, the header, the tab dock and the queue of things waiting.
local ui = require("game.ui"); local sim = require("game.sim"); local W = require("game.women"); local D = require("game.data"); local K = require("game.matters")
local C, F = ui.COL, ui.FONT
local M = { screens = {}, nav = { name = "title", args = {} }, updater = nil, VERSION = "1.13.0" }
local popups, current = {}, nil
M.SAVE = sys.get_save_file("takht", "save1"); M.SETTINGS = sys.get_save_file("takht", "settings"); M.LEGACY = sys.get_save_file("takht", "legacy")
M.opts = { chaos = "normal", janta = false, childbirth = true, frame = { z = 1, u = .5, v = .3 } }
function M.save() local s = sim.state(); if s then sys.save(M.SAVE, s) end end
function M.has_save() local t = sys.load(M.SAVE); return t and t.v ~= nil end
function M.load() sim.set_state(sys.load(M.SAVE)) end
function M.save_settings() sys.save(M.SETTINGS, { sfx = ui.settings.sfx, music = ui.settings.music, vibrate = ui.settings.vibrate, chaos = M.opts.chaos, janta = M.opts.janta, childbirth = M.opts.childbirth, frame = M.opts.frame }) end

------------------------------------------------------------------ rendering
local renders, rendering, pending = 0, false, false
local function render()
	renders = renders + 1
	if rendering then pending = true return end
	rendering = true
	local guard = 0
	repeat
		pending = false; guard = guard + 1
		local ok, err = pcall(function() ui.clear(); M.updater = nil; M.screens[M.nav.name](M.nav.args) end)
		if not ok then
			print("SCREEN ERROR (" .. tostring(M.nav.name) .. "): " .. tostring(err))
			M.last_error = tostring(err); current, popups = nil, {}
			pcall(M.draw_error, err)
		elseif current and not pending then
			local ok2, err2 = pcall(M.draw_popup, current)
			if not ok2 then print("POPUP ERROR: " .. tostring(err2)); M.last_error = tostring(err2); current = table.remove(popups, 1); pending = true end
		end
	until not pending or guard > 5
	rendering = false
end
function M.draw_error(err)
	ui.clear(); ui.box(-200, -400, 1120, 2080, C.bg)
	ui.text("Something broke on this screen", 40, 360, 640, { font = F.title, align = "center", fit = true })
	ui.text("Your game is saved. Please send Claude a screenshot of this, then tap below.\n\n" .. tostring(M.nav.name) .. ": " .. tostring(err):sub(1, 300), 40, 440, 640, { font = F.small, color = C.dim })
	ui.button("Back", 160, 860, 400, 90, function() M.go(sim.state() and "home" or "title") end)
end
function M.go(name, args)
	if M.text_handler then M.stop_text() end
	M.nav = { name = name, args = args or {} }
	render()
end
function M.refresh() render() end
ui.on_page = function() render() end
ui.modal_open = function() return current ~= nil end

------------------------------------------------------------------ pop-ups
-- { title, text, mood, pic = "nell_p" (a big picture on top), man = "charlie", face = "nell_p", cols = 2, buttons = { { label, fn, style=, enabled= } } }
local function sound_of(m)
	if m == "good" then ui.sfx("good") elseif m == "coin" then ui.sfx("cash") elseif m == "bad" then ui.sfx("bad"); ui.vibrate(40)
	elseif m == "love" then ui.sfx("love"); ui.vibrate(50) elseif m == "scene" then ui.sfx("match") elseif m == "level" then ui.sfx("fanfare"); ui.vibrate(80) end
end
function M.popup(p)
	table.insert(popups, p)
	if not current then current = table.remove(popups, 1); ui.scroll_reset("popup_text"); render(); sound_of(current and current.mood) end
end
function M.msg(text, mood, title, fn) M.popup({ text = text, mood = mood, title = title, buttons = { { "Go on", fn } } }) end
local function close(fn)
	current = table.remove(popups, 1)
	ui.scroll_reset("popup_text")
	local r = renders
	if fn then fn() end
	if renders == r then render() end
	if current then sound_of(current.mood) end
end
M.close_popup = close
function M.has_popup() return current ~= nil end
function M.current_popup() return current end

local MOOD = { bad = C.bad, good = C.good, love = C.love, coin = C.gold, level = C.gold, scene = C.text }
function M.draw_popup(p)
	ui.modal_from = #ui.regions + 1
	ui.box(-200, -400, 1120, 2080, C.shade)
	ui.hit(-200, -400, 1120, 2080, function() end)
	local _, ey = ui.view_extra()
	local tw, lx = 620, 50
	local th = p.text and ui.text_height(p.text, tw, F.body) or 0
	local nb = #(p.buttons or {})
	local rows = p.cols == 2 and math.ceil(nb / 2) or nb
	local rh = p.tall and 100 or 86
	local bh = rows * rh
	local top = (p.pic or p.place) and 24 or 40
	local face = (p.face or p.manface) and 170 or 0
	local fixed = top + (p.title and 62 or 0) + face + bh + 44
	-- a big picture takes whatever the words leave
	local pic_h = 0
	if p.pic or p.place then pic_h = math.max(190, math.min(p.small and 420 or 660, ui.H - fixed - th - 40)) end
	local max_h = ui.H - 60 - pic_h
	local text_h = math.min(th, math.max(120, max_h - fixed))
	local h = fixed + text_h
	local y = ui.H - h
	local g = ui.group_begin()
	if pic_h > 0 then
		local py = y - pic_h + 30
		if p.place then ui.cover(ui.bg_tex(p.place), 0, py, 720, pic_h, nil, 1, 0.5, p.fy or 0.22) else M.photo(p.pic, 0, py, 720, pic_h, { fy = p.fy or 0.03 }) end
		ui.img(ui.ui_tex("fade"), 0, y - 130, 720, 161)
	end
	ui.panel("sheet", 0, y, 720, h + ey + 80, C.card2)
	local ty = y + top
	if face > 0 then
		if p.manface then M.man(p.manface, 285, ty, 150, 150, { circle = true, bg = C.card2 }) else M.face(p.face, 285, ty, 150, { bg = C.card2 }) end
		ty = ty + face
	end
	if p.fx and p.fx ~= "" then th = th end
	if p.title then
		ui.text(p.title, lx, ty, tw, { font = F.head, align = "center", color = MOOD[p.mood] or C.text, fit = true }); ty = ty + 62
	end
	if p.text then
		if text_h < th then
			local sy = ui.scroll_begin("popup_text", lx - 16, ty - 6, tw + 32, text_h + 12, { bg = C.card2 })
			ui.text(p.text, lx, sy + 6, tw, { color = C.dim }); ui.scroll_end(th + 12)
		else ui.text(p.text, lx, ty, tw, { color = C.dim }) end
	end
	local by = y + h - bh - 22
	for i, b in ipairs(p.buttons or {}) do
		local bx, bw, row = 40, 640, i - 1
		if p.cols == 2 then
			row = math.floor((i - 1) / 2)
			if not (i == nb and nb % 2 == 1) then bx, bw = 40 + ((i - 1) % 2) * 328, 312 end
		end
		ui.button(b[1], bx, by + row * rh, bw, rh - 12, function() close(b[2]) end,
			{ enabled = b.enabled ~= false, style = b.style or (i == 1 and "primary" or "secondary"), font = b.font or ((p.cols == 2 or #b[1] > 30) and F.small or nil), icon = b.icon, text_color = b.color })
	end
	ui.group_end()
	if not p._shown then
		p._shown = true
		gui.set_position(g, vmath.vector3(0, -(h + 40), 0))
		gui.animate(g, "position", vmath.vector3(0, 0, 0), gui.EASING_OUTCUBIC, 0.32)
		if p.mood == "love" then ui.burst(360, y + 40, C.love, 22) elseif p.mood == "level" then ui.burst(360, y + 40, C.gold, 36); ui.shake(7) elseif p.mood == "bad" then ui.shake(9) end
	end
end

------------------------------------------------------------------ text entry
function M.stop_text() pcall(gui.hide_keyboard); M.text_handler = nil; M.editing = nil end
function M.text_field(id, x, y, w, h, get, set, maxlen)
	local editing = M.editing == id
	ui.panel("card", x, y, w, h, editing and C.card3 or C.card)
	ui.text((get() or "") .. (editing and "|" or ""), x + 22, y + h / 2 - ui.line_h(F.head) / 2 + 2, w - 44, { font = F.head, fit = true, align = "center" })
	ui.hit(x, y, w, h, function()
		M.editing = id
		M.text_handler = function(kind, t)
			local v = get() or ""
			if kind == "text" then if t:find("\n") then M.stop_text() M.refresh() return end; set((v .. t:gsub("[%c]", "")):sub(1, maxlen or 20))
			elseif kind == "back" then set(v:sub(1, -2)) elseif kind == "enter" then M.stop_text() end
			M.refresh()
		end
		gui.show_keyboard(gui.KEYBOARD_TYPE_DEFAULT, false); M.refresh()
	end, "field " .. id)
end

------------------------------------------------------------------ portraits
local PIC = require("game.pic_index")
function M.photo(name, x, y, w, h, opts)
	opts = opts or {}; local t = ui.photo_tex(name)
	if not t then ui.box(x, y, w, h, C.card3); return false end
	ui.cover(t, x, y, w, h, opts.color, opts.zoom, opts.fx, opts.fy or 0.16); return true
end
-- her painted portrait when there is one; her miniature until then. slot "p" is the private one (never in the public version)
function M.pic(id, slot) local have = PIC[id]; if slot == "p" then if have and have.p and not (sim.state() and sim.state().janta) then return id .. "_p" end; return nil end; return have and have.c and id .. "_c" or id .. "_m" end
-- the small copy, already in the shape the lists use
function M.thumb(id) local have = PIC[id]; return have and have.c and id .. "_t" or id .. "_m" end
local function mask(x, y, size, bg) local m = ui.box(x - 1, y - 1, size + 2, size + 2, bg or C.card); local t = ui.ui_tex("pmask_circle"); if t then gui.set_texture(m, t) end end
function M.face(name, x, y, size, opts) opts = opts or {}; name = name:gsub("_c$", "_t"); M.photo(name, x, y, size, size, { fy = 0.25, zoom = 1.25 }); mask(x, y, size, opts.bg) end
function M.man(id, x, y, w, h, opts) opts = opts or {}; ui.cover(ui.man_tex(id), x, y, w, h, nil, opts.circle and 1.25 or 1, 0.5, 0.25); if opts.circle then mask(x, y, w, opts.bg) end end
-- you, in layers
M.SKIN = { { .95, .78, .62 }, { .86, .66, .48 }, { .74, .54, .38 }, { .62, .43, .3 }, { .48, .33, .23 } }
M.CLOTH = { { .72, .2, .16 }, { .92, .6, .2 }, { .9, .84, .7 }, { .16, .44, .38 }, { .16, .3, .56 }, { .46, .2, .44 }, { .2, .2, .26 }, { .86, .5, .56 } }
M.FACE = { { k = "nose", name = "Nose", o = { "straight", "hawk", "short" } }, { k = "eye", name = "Eyes and brows", o = { "calm", "kohl", "stern" } }, { k = "beard", name = "Beard and moustache", o = { "none", "tash", "tashtip", "trim", "full" } }, { k = "turban", name = "Turban", o = { "atpati", "rajput", "tall", "cap" } }, { k = "jewel", name = "Jewels", o = { "none", "ring", "pearls", "sarpech", "king" } } }
local HAIR = { { .13, .1, .09 }, { .3, .18, .1 }, { .5, .3, .16 } }; M.HAIR = HAIR
function M.random_face() local f = {}; for _, r in ipairs(M.FACE) do f[r.k] = r.o[math.random(#r.o - (r.k == "jewel" and 2 or 0))] end; f.skin = math.random(#M.SKIN); f.robe = math.random(#M.CLOTH); f.cloth = math.random(#M.CLOTH); f.hair = math.random(#HAIR); return f end
local function v4(t) return vmath.vector4(t[1], t[2], t[3], 1) end
function M.me(f, x, y, w)
	local h = w * 560 / 480; local st = sim.state(); local hair = HAIR[f.hair or 1]
	if st and st.phase and M.nav.name ~= "make" then local a = sim.age(); if a > 40 then local k = math.min(1, (a - 40) / 20) * .75; hair = { hair[1] + (.85 - hair[1]) * k, hair[2] + (.84 - hair[2]) * k, hair[3] + (.82 - hair[3]) * k } end end
	local jewel = f.jewel; if st and st.phase == 3 and M.nav.name ~= "make" then jewel = "king" end
	local function l(n, c) local t = ui.layer_tex("me_" .. n); if t then ui.img(t, x, y, w, h, c) end end
	l("robe", v4(M.CLOTH[f.robe or 1])); l("face_" .. (f.nose or "straight"), v4(M.SKIN[f.skin or 3])); l("eye_" .. (f.eye or "calm")); l("beard_" .. (f.beard or "tash"), v4(hair)); l("turban_" .. (f.turban or "atpati"), v4(M.CLOTH[f.cloth or 2])); l("jewel_" .. (jewel or "none")); return h
end
-- your own photo, framed the way you set it: never stretched
-- u, v: the point of the photo (0-1) that sits in the middle of every frame, big or small
function M.photo_fit(t, w, h) local f = M.opts.frame; local iw, ih = ui.tex_dims(t); if not iw then return .5, .3, w, h end
	local sc = math.max(w / iw, h / ih) * f.z; local dw, dh = iw * sc, ih * sc
	local function k(p, d, s) return d - s < 1 and .5 or math.max(0, math.min(1, (p * d - s / 2) / (d - s))) end
	return k(f.u, dw, w), k(f.v, dh, h), dw, dh end
function M.my_photo(t, x, y, w, h) local a, b = M.photo_fit(t, w, h); return ui.cover(t, x, y, w, h, nil, M.opts.frame.z, a, b) end
function M.me_ring(x, y, size, bg)
	local t = require("game.photo").tex("me"); ui.box(x, y, size, size, C.card3)
	if t then M.my_photo(t, x, y, size, size) else ui.clip_begin(x, y, size, size); M.me(sim.state().face, x - size * .42, y - size * .42, size * 1.8); ui.clip_end() end
	mask(x, y, size, bg or C.head_bg); ui.img(ui.ui_tex("ring"), x - 3, y - 3, size + 6, size + 6, C.gold)
end
function M.upload()
	local photo = require("game.photo")
	if not photo.available() then M.msg("Choosing a photo works in the Android app.", nil, "Your photo") return end
	photo.pick("me", function(ok) if ok then ui.sfx("good"); M.opts.frame = { z = 1, u = .5, v = .3 }; M.save_settings(); M.go("frame") end end)
end

------------------------------------------------------------------ small pieces
local DARK = vmath.vector4(0.05, 0.05, 0.1, 0.8)
function M.section(t, y, x, w) ui.text(t:upper(), x or 24, y, w or 672, { font = F.tiny, color = C.gold }); return y + 30 end
function M.stat(label, v, x, y, w, col, note) ui.text(label, x, y, w - 60, { font = F.tiny, color = C.dim, fit = true }); ui.text(note or tostring(math.floor(v)), x, y, w, { font = F.tiny, color = C.text, align = "right" }); ui.bar(x, y + 26, w, 10, v, 100, col or C.gold) end
function M.back(name, args) ui.button("←", 20, 18, 72, 60, function() M.go(name, args) end, { style = "secondary", name = "back", tint = DARK }) end
function M.help_button(x, y) ui.button("?", x or 640, y or 18, 60, 60, function() M.go("help", { back = M.nav.name, args = M.nav.args }) end, { style = "secondary", font = F.head, name = "help", tint = DARK }) end
function M.tip(key, title, text) local S = sim.state(); if S.seen[key] then return end; S.seen[key] = true; M.popup({ title = title, text = text, buttons = { { "I see" } } }) end
function M.subtabs(list, cur, y, cb) local w = (672 - (#list - 1) * 8) / #list; for i, t in ipairs(list) do ui.button(t[2], 24 + (i - 1) * (w + 8), y, w, 58, function() cb(t[1]) end, { style = "card", selected = cur == t[1], font = F.tiny, name = "sub " .. t[1] }) end; return y + 72 end
function M.need_move(n) if sim.state().moves < (n or 1) then ui.sfx("deny"); M.msg("You've no moves left. End the season.", nil, "Enough for now"); return true end end
function M.mood(v) return v >= 62 and C.good or v >= 40 and C.gold or C.bad end
function M.mood_word(v) return v >= 75 and "devoted" or v >= 62 and "warm" or v >= 45 and "content" or v >= 30 and "cool" or "angry" end
function M.num(v) v = math.floor(v); local s, n = tostring(math.abs(v)), 1; while n > 0 do s, n = s:gsub("^(%d+)(%d%d%d)", "%1,%2") end; return (v < 0 and "-" or "") .. s end

------------------------------------------------------------------ header and tabs
M.HH = 176
function M.header()
	local S = sim.state()
	ui.box(-200, -400, 1120, 400 + M.HH, C.head_bg); ui.box(-200, M.HH, 1120, 1, C.hair)
	ui.text(sim.date(), 24, 10, 400, { font = F.head, fit = true }); ui.text(sim.rank() .. (S.phase == 3 and " " .. S.name or "") .. ", " .. sim.age(), 24, 48, 400, { font = F.tiny, color = C.gold, fit = true })
	local mx = sim.moves_max(); for i = 1, math.max(S.moves, mx) do ui.img(ui.ui_tex("circle"), 24 + (i - 1) * 30, 82, 22, 22, i <= S.moves and C.ember or vmath.vector4(1, 1, 1, 0.13)) end
	ui.text(S.moves == 0 and "No moves left" or S.moves .. (S.moves == 1 and " move left" or " moves left"), 34 + math.max(S.moves, mx) * 30, 83, 220, { font = F.tiny, color = C.dim })
	M.me_ring(606, 12, 92); ui.button("", 596, 4, 120, 108, function() M.go("me") end, { style = "ghost", name = "me" })
	local ch = S.phase == 3 and { { "coins", M.num(S.khaz), S.khaz < 0 and C.bad or C.gold, "lakh" }, { "crown", M.num(S.iqb), C.violet, "Iqbal" }, { "gem", M.num(S.purse), C.good, "own" }, { "heart", M.num(S.ppl), M.mood(S.ppl), "people" }, { "sword", M.num(S.men) .. "k", C.info, "men" } } or S.phase == 1 and { { "star", M.num(S.fame), C.violet, "Fame" }, { "gem", M.num(S.purse), C.good, "mohurs" }, { "handshake", M.num(S.trust), M.mood(S.trust), "the Babu" } } or { { "star", M.num(S.fame), C.violet, "Fame" }, { "coins", M.num(S.khaz), C.gold, "lakh" }, { "sword", string.format("%.1fk", S.men), C.info, "men" }, { "heart", M.num(S.ppl), M.mood(S.ppl), "people" }, { "gem", M.num(S.purse), C.good, "own" } }
	local w = 688 / #ch; for i, c in ipairs(ch) do local x = 16 + (i - 1) * w; ui.icon(c[1], x + 18, 143, 28, c[3]); ui.text(c[2], x + 38, 121, w - 42, { font = F.num, fit = true }); ui.text(c[4], x + 38, 148, w - 42, { font = F.tiny, color = C.faint, fit = true }) end
end
function M.tabs() local S = sim.state()
	if S.phase == 1 then return sim.adult() and { { "home", "Arrah", "home" }, { "women", "Women", "heart" }, { "me", "You", "user" } } or { { "home", "Arrah", "home" }, { "me", "You", "user" } } end
	return { { "home", S.phase == 3 and "Throne" or "Home", S.phase == 3 and "crown" or "home" }, { "realm", S.phase == 3 and "Empire" or "Bengal", "palace" }, { "court", "Court", "people" }, { "women", S.phase == 3 and (S.janta and "Household" or "Harem") or "Women", "lotus" }, { "me", "You", "sword" } } end
function M.tabbar(active)
	local T, S = M.tabs(), sim.state(); ui.box(-200, 1172, 1120, 500, C.glass); ui.box(-200, 1172, 1120, 1, C.hair); local w = 720 / #T
	for i, t in ipairs(T) do local x, on = (i - 1) * w, active == t[1]; ui.hit(x, 1172, w, 108, function() M.go(t[1]) end, "tab " .. t[1]); if on then ui.panel("bar", x + w / 2 - 30, 1172, 60, 5, C.gold) end
		ui.icon(t[3], x + w / 2, 1212, 38, on and C.gold or C.faint); ui.text(t[2], x, 1238, w, { font = F.tiny, align = "center", color = on and C.text or C.faint })
		local b = t[1] == "court" and sim.overdue() or 0; if b > 0 then ui.img(ui.ui_tex("circle"), x + w / 2 + 14, 1184, 28, 28, C.ember); ui.text(tostring(b), x + w / 2 + 14, 1186, 28, { font = F.tiny, align = "center" }) end end
end

------------------------------------------------------------------ a matter: somebody wants a decision
local function sub(t, c) if not c then return t end; local w = c.boy and { "him", "he", "him", "He" } or { "her", "she", "her", "She" }; t = t:gsub("{c}", c.name):gsub("{s}", w[1]):gsub("{h}", w[2]):gsub("{o}", w[3]); return (t:gsub("^%l", string.upper):gsub("([%.%?!]['\"]? +)(%l)", function(a, b) return a .. b:upper() end)) end
-- a family matter with its two women's names written in
function M.named(m, q)
	local a, b = W.by[q.id].short, q.r and W.by[q.r].short or "her"; local function f(t) return t and (t:gsub("{w}", a):gsub("{r}", b)) end
	local n = { t = f(m.t), s = f(m.s), w = q.id }; for i, o in ipairs(m) do n[i] = { l = f(o.l), tr = o.tr, d = o.d, g = f(o.g), gx = o.gx, b = f(o.b), bx = o.bx, cost = o.cost, x = o.x or sim.xs(o), need = o.need } end; return n
end
local SCN = require("game.scene_index")
function M.place(n) if not n then return nil end; if SCN.have[n] then return n end; return SCN.instead[n] end
function M.matter(m, after, kid, do_it)
	local b = {}
	for i = 1, #m do local o = m[i]; local tag = o.tr and sim.otag(o.tr, o.d, sim.omix(o)) or o.cost and "  (" .. sim.cost_text(o.cost) .. ")" or ""
		if sim.meets(o.need) then b[#b + 1] = { sub(o.l, kid) .. tag, function()
			local t, fx, ok; if do_it then t, fx, ok = do_it(i) else t, fx, ok = sim.choose(m, i) end; M.save()
			M.popup({ title = ok and sub(m.t, kid) or "It doesn't go well", text = sub(t, kid) .. (fx ~= "" and "\n\n" .. fx or ""), mood = ok and "good" or "bad", manface = m.man, face = m.w and M.pic(m.w), buttons = { { "Go on", after } } })
		end, style = o.need and "primary" or "secondary", enabled = sim.can(o.cost) } end end
	local face = kid and M.pic(kid.mom) or m.w and M.pic(m.w)
	M.popup({ title = sub(m.t, kid), text = sub(m.s, kid), mood = "scene", manface = m.man, face = face, place = not face and not m.man and M.place(m.place) or nil, small = true, buttons = b, tall = true })
end

------------------------------------------------------------------ the queue: whatever's waiting, one at a time
function M.next()
	local S = sim.state(); if current then return end
	local q = table.remove(S.queue, 1)
	if not q then M.save(); if S.over then M.go("ending", { p = 1 }) elseif S.phase == "war" then M.go("war") else M.refresh() end return end
	M.save(); local go = function() M.next() end; local d = q.id and W.by[q.id]
	local function msg(t, text, mood, o) o = o or {}; o.title, o.text, o.mood = t, text, mood; o.buttons = o.buttons or { { "Go on", go } }; M.popup(o) end
	if q.k == "event" then local m = sim.idx(K.events, q.id); if m.t:find("{w}", 1, true) or m.s:find("{w}", 1, true) then m = sim.fill_w(m) end; M.matter(m, go)
	elseif q.k == "arc" then local a = sim.idx(K.arcs, q.a); local b = a.beats[q.n]; local m = { t = b.t, s = b.s, man = a.man, w = a.w }; for i = 1, #b do m[i] = b[i] end; M.matter(m, go)
	elseif q.k == "child" then local c = S.kids[q.i]; S.askkid = q.i; for _, m in ipairs(K.childs) do if m.age == q.age then M.matter(m, function() S.askkid = nil; go() end, c) end end
	elseif q.k == "meet" then msg(d.name, d.meet, "love", { pic = M.pic(q.id), buttons = { { "Remember her", go } } })
	elseif q.k == "chakra" then S.chakra = true; M.matter({ t = K.chakra.t, s = K.chakra.s, place = "crowning", K.chakra[1], K.chakra[2], K.chakra[3] }, go)
	elseif q.k == "passed" then msg(d.short, "She died in her sleep, at " .. q.age .. ". The women of the harem sit with her through the night, as she once sat with each of them.\n\nShe's buried in the garden she liked best.", "bad", { face = M.pic(q.id) })
	elseif q.k == "fest" then M.matter(sim.idx(K.fests, q.id), go)
	elseif q.k == "jubilee" then local j = K.jubilee; M.matter({ t = j.t, s = (j.s:gsub("{n}", tostring(q.n))), place = "jubilee", j[1], j[2], j[3] }, go)
	elseif q.k == "spoils" then local t = sim.spoils(q.x); local x = sim.idx(D.X, q.x); if #t == 0 then go() else local n = {}; for _, id in ipairs(t) do n[#n + 1] = W.by[id].name end
		msg("From " .. x.name, "The new governor's sent a letter, and a train of palanquins. " .. table.concat(n, ", ") .. (#t > 1 and " have" or " has") .. " come to court, of their own accord, to see what kind of emperor has won.\n\nThey're in the harem's guest rooms, waiting to meet you.", "love", { face = M.pic(t[1]) }) end
	elseif q.k == "bride" then local w = W.by[q.id]; local place = d.from:match(" of (.+)$") or d.from
		msg("A coconut from " .. place, "It's come on an elephant, under silk: the old way of asking. " .. d.name .. ", " .. sim.w_age(q.id) .. ". Her father would be honoured. She'd like to meet you first.\n\nAccept, and she comes to court. She'll marry you once she's fond of you, sooner than most.", "love", { face = M.pic(q.id), buttons = {
			{ "Accept the coconut", function() sim.meet(q.id, true); local x = S.w[q.id]; x.promised = true; x.love = sim.clamp(x.love + 14); sim.apply(d.from:find("Rajput") and { raj = 5, iqb = 1 } or { pan = 3, iqb = 1 }); M.save(); msg(d.short, d.meet, "love", { pic = M.pic(q.id), buttons = { { "Remember her", go } } }) end },
			{ "Return it, with gifts  (40 mohurs)", function() S.purse = S.purse - 40; msg("Returned", "With gifts, and a letter that took you three drafts. Nobody's offended. Everybody notices.", "scene") end, style = "secondary", enabled = S.purse >= 40 },
			{ "Send it back", function() sim.apply(d.from:find("Rajput") and { raj = -4 } or { pan = -3 }); msg("Sent back", "The elephant goes home with the coconut. Somebody in " .. place .. " won't forget it.", "bad") end, style = "secondary" } } })
	elseif q.k == "special" then local m = K.special[q.e]; M.matter({ t = m.t, s = m.s, w = q.w, m[1], m[2], m[3] }, go)
	elseif q.k == "lost" then local c = S.kids[q.i]; local t = (K.lost[q.i % #K.lost + 1]:gsub("{w}", d.short)); M.popup({ title = d.short, mood = "bad", text = t .. "\n\n" .. c.name .. " is well, and will be raised by the house.", pic = M.pic(q.id), buttons = {
			{ "Hold the child", function() c.love = sim.clamp(c.love + 15); sim.apply({ merc = 1 }); msg(c.name, "You don't put " .. (c.boy and "him" or "her") .. " down until morning. Nobody asks you to.", "love") end },
			{ "Mourn her before the whole court", function() sim.apply(S.phase == 3 and { fame = 3, ppl = 3, iqb = 2 } or { fame = 3, ppl = 3 }); msg("Mourning", "White for forty days, and no music. People who never met her wear it too. It's the only thing anyone can do, and they do it.", "scene") end, style = "secondary" } } })
	elseif q.k == "tell" then sim.about(q); M.matter(sim.tell_matter(q), go)
	elseif q.k == "womb" then sim.about(q); M.matter(M.named(sim.idx(K.womb, q.e), q), go)
	elseif q.k == "duty" then sim.about(q); M.matter(M.named(K.duty[S.phase == 3 and 3 or S.phase == 1 and 1 or 2], q), go)
	elseif q.k == "birth" then local c = S.kids[q.i]; local him, his = c.boy and "him" or "her", c.boy and "his" or "her"
		local t = q.gone and "It's a letter, and it isn't long. " .. d.short .. "'s well. The child's called " .. c.name .. ". When " .. (c.boy and "he" or "she") .. "'s old enough to ride, " .. (c.boy and "he" or "she") .. "'ll be sent to you, to see what you're like." or c.away and "You come home to it. " .. d.short .. " doesn't get up. She moves the blanket, so that you can see.\n\n" .. c.name .. " looks at you for a long time, politely, as one looks at a visitor."
			or d.short .. " puts " .. him .. " into your arms without a word. " .. (S.phase == 3 and "There are drums on every wall of the city. You don't hear them." or "There aren't any drums. The cook's hitting a pan with a spoon, and crying.") .. "\n\n" .. c.name .. " will be raised " .. (S.phase == 3 and "in the harem, by " .. his .. " mother and everybody else's." or "here, by " .. his .. " mother, the cook, and whoever's passing.")
		msg(c.boy and "A son" or "A daughter", t, "love", { pic = M.pic(q.id) })
	elseif q.k == "leave" then local w = S.w[q.id]; local cost = S.phase == 3 and 80 or 20
		msg(d.short .. " would like to go", "'You haven't done anything,' she says. 'That's rather it. You haven't done anything at all.' Her boxes are by the door.", "bad", { pic = M.pic(q.id), buttons = {
			{ "Ask her to stay" .. sim.otag("cha", 66 - w.love / 3), function() if sim.roll("cha", 66 - w.love / 3) then w.hap = 55; w.love = sim.clamp(w.love + 6); msg("She sits down on the box", "'One season,' she says. She doesn't unpack. Then, one by one, the things come out of the boxes.", "love") else sim.leave(q.id); msg("She's gone", "She hears you out, to the end. Then she kisses your forehead, and goes.", "bad") end end, style = "secondary" },
			{ "Send her off with gold  (" .. cost .. " mohurs)", function() S.purse = S.purse - cost; sim.leave(q.id); sim.apply({ merc = 1, love = 2 }); msg("She goes well", "A house of her own, an income, and an escort. She waves from the bend in the road. You hadn't expected that.", "good") end, style = "secondary", enabled = S.purse >= cost },
			{ "Let her go", function() sim.leave(q.id); sim.apply({ love = -3 }); msg("She's gone", "She takes what she came with. The others watch from the windows, and draw their own conclusions.", "bad") end, style = "secondary" } } })
	elseif q.k == "offer" then msg("The road to Rajmahal", "'Somebody's got to take the revenue to the Prince,' says the Babu. He doesn't look at you. 'Somebody he'll remember. He won't send you back, you know. They never do.'\n\nGo now, or stay and learn more first. At " .. ({ [19] = "nineteen", [20] = "twenty", [23] = "twenty-three" })[sim.arrah_end_age()] .. " you'll have to go in any case.", "scene", { manface = "zamindar", buttons = { { "Go to Bengal", function() M.bengal(false) end }, { "Not yet", go, style = "secondary" } } })
	elseif q.k == "go_bengal" then M.bengal(true)
	elseif q.k == "shuja_takes" then msg("The Prince reviews your troops", "He reviews them so thoroughly that half of them go home with him. 'For safe keeping,' says Shah Shuja, and puts an arm round you. He's had a bit to drink. He isn't drunk.", "bad", { manface = "shuja" })
	elseif q.k == "illness" then sim.start_war(); M.save(); msg("The window stays shut", "6 September 1657. The Emperor doesn't come to the window. By noon the bazaars of Delhi are shut. By the week's end there are four emperors, and all of them are brothers.\n\nIn Rajmahal, Shah Shuja's having coins struck. He'd like you beside him when he tells the city.", "level", { place = "jharokha", buttons = { { "Choose", function() M.go("side") end } } })
	elseif q.k == "second" then sim.start_war(); sim.choose_side("self"); M.save(); msg("Two years is long enough", sim.idx(D.PRINCES, S.war.holder).name .. " sits in Agra, and he's stopped looking east. Your people have had two harvests. Nobody's forgotten you. This is the last time they'll come if you call.", "level", { place = "river", buttons = { { "March again", function() M.go("war") end } } })
	elseif q.k == "famine" then M.matter(sim.famine(), go)
	elseif q.k == "abgift" then local c = sim.AB.by[q.id]; local i, m = sim.ab_present(q.id); M.popup({ title = "A present from " .. c.seat, text = "An embassy from " .. sim.court_ruler(c) .. " comes up the river with elephants, musicians and a list. " .. (i and ("At the head of the list: " .. i.n .. ". " .. i.t .. "\n\n" .. sim.boost_text(i) .. ". It's in your wardrobe.") or ("It's mostly gold: " .. m .. " mohurs, for your own purse.")), mood = "good", buttons = { { "Thank them", go } } })
	elseif q.k == "peshkash" then local f = sim.idx(D.F, q.f); local i, m = sim.peshkash(q.f); M.popup({ title = "Peshkash", manface = f.man, text = f.lead .. " comes to the Hall of Audience with a peshkash, a present that's also a question about his next promotion. " .. (i and (i.n .. ". " .. i.t .. "\n\n" .. sim.boost_text(i) .. ". It's in your wardrobe.") or (m .. " mohurs, in a silk bag, for your own purse.")), mood = "good", buttons = { { "Accept it graciously", go } } })
	elseif q.k == "jeweller" then local o = sim.jeweller_offer(); if #o == 0 then go() else local b = {}; local t = "A jeweller from Europe has come up from Surat with a sealed casket and a letter from the governor. Tavernier sold Aurangzeb jewels this way. He has two things he thinks you'll want:\n\n"; for k, i in ipairs(o) do t = t .. i.n .. ": " .. sim.boost_text(i) .. ". " .. i.t .. "\n\n"; b[#b + 1] = { "Buy " .. i.n .. "  (" .. i.p .. " mohurs)", function() sim.buy_item(i.id); ui.sfx("cash"); M.msg("It's yours, and it's in your wardrobe. He leaves the same afternoon, a richer man.", "coin", i.n, go) end, enabled = S.purse >= i.p, font = F.small } end; b[#b + 1] = { "Send him away", go, style = "secondary" }; M.popup({ title = "A jeweller from Surat", text = t, buttons = b }) end
	elseif q.k == "campev" or q.k == "camparrive" or q.k == "campcouncil" or q.k == "campsettle" or q.k == "camphome" then M.campq(q, go)
	elseif q.k == "kandbride" or q.k == "irani" then M.persian(q, go)
	elseif q.k == "story" then local m = sim.arc_beat(); if m then M.matter(m, go, nil, function(k) return sim.arc_choose(k) end) else go() end
	elseif q.k == "revolt" then M.revolt(q.id, go)
	elseif q.k == "invade" then M.invade(q.id, go)
	elseif q.k == "coup" then local a, st = sim.coup(); local n = {}; for _, f in ipairs(a) do n[#n + 1] = sim.idx(D.F, f).name:gsub("^The ", "the ") end
		msg("They've come in the night", "Zorawar Khan's in the doorway, with the axe. 'Get up, Huzoor. It's " .. table.concat(n, " and ") .. ".' There's smoke in the Hall of Audience. You've your sword, your guard, and whoever's still yours.", "bad", { manface = "guard", buttons = { { "Fight for the palace", function() sim.battle({ name = "The plotters", str = st, kind = "coup", arg = a, place = "Agra", man = sim.idx(D.F, a[1]).man }); M.go("battle") end } } })
	elseif q.k == "work_stage" then local w = sim.idx(D.WORKS, q.id); local L = { "There's a hole in the ground that you could lose an army in. The architect's very proud of it.", "The walls are over a man's head. The masons' children have never lived anywhere else.", "You can see it from the river now. The boatmen have begun to steer by it.", "There's scaffolding to the sky. At night the whole thing's lit with little fires.", "They're polishing. It takes as long as the building did." }; msg(w.name, L[math.min(5, math.floor(q.n / 5))] .. "\n\n" .. math.floor(q.n * 100 / w.n) .. "% built.", "scene", { place = "monument", small = true })
	elseif q.k == "work_done" then local w = sim.idx(D.WORKS, q.id); msg(w.name, "It's finished. The scaffolding comes down in a morning, and for a while nobody in the city says anything. " .. w.t .. "\n\n+" .. w.iqb .. " Iqbal. " .. w.fx, "level", { place = "monument" })
	elseif q.k == "grown" then local c = S.kids[q.i]; msg(c.name .. " is eighteen", sub("{h} comes to the Hall of Audience in {o} first armour, or at any rate in somebody's. ", c):gsub(" him first", " his first") .. sim.CHAR[sim.character(c)] .. "\n\nYou can give " .. c.name .. " a province, or name an heir, from your own page.", "scene", { face = M.pic(c.mom) })
	elseif q.k == "adopt" then msg("A tanner's son", "There's no heir, and the ministers have stopped pretending not to mention it. There's a boy of fourteen, called Kabir, who taught himself Persian from scraps. He's looking at the throne as if it were a difficult sentence.", "scene", { buttons = { { "Make him your son", function() sim.adopt(); msg("Kabir", "He asks if he may finish his book first.", "love") end }, { "Leave it to God", go, style = "secondary" } } })
	elseif q.k == "tired" then msg("You tire easily", "It's only the stairs. It's only since the winter. You see your sons notice, one at a time, and look at each other.\n\nIf there's anything that you'd like settled, settle it. You've perhaps four years.", "bad", { place = "prison", small = true })
	elseif q.k == "dying" then local k, a, b = sim.succession(); sim.over(k, a, b); M.save(); msg("You miss the window", "It's dawn. You can hear them down there, waiting. You tell your legs to get up, and they don't. Somebody shuts the bazaars. It's very quiet, and you know exactly what it means, because you've heard it before, from the other side.", "bad", { place = "jharokha", buttons = { { "Listen", go } } })
	else M.next() end
end
function M.bengal(forced)
	local S = sim.state(); S.queue = {}; sim.to_bengal(forced); M.save()
	M.popup({ place = "rajmahal", title = "Rajmahal, 1" .. (sim.year() - 1000), mood = "level", text = (forced and "Nobody asked you to come. You're " .. ({ [3] = "three", [2] = "two", [5] = "five" })[sim.arrah_end_age() - (sim.state().cal == 1650 and 16 or 18)] .. " years older and you've run out of Arrah. " or "The revenue's all there, to the last cowrie. Nobody in Rajmahal's ever seen that before. ") .. "The Prince looks up from a game of chess. 'You can count?' says Shah Shuja. 'Sit down. Nobody here can count.'\n\nThis is Bengal. There's a war chest to fill, an army to raise and friends to make. The Emperor's sixty. Autumn 1657's when it'll matter.", buttons = { { "Sit down", function() M.go("home") end } } })
end
function M.revolt(id, go)
	local S = sim.state(); local p = sim.idx(S.prov, id); local n = sim.pname(id); local str = 12 + p.jama / 9 + S.pt / 6
	M.popup({ title = n .. " is up", text = "The collector's been sent back to you in a basket, alive, and extremely embarrassed. There's a green flag on the fort, or a saffron one. It depends who's telling it.", mood = "bad", place = "battle", small = true, buttons = {
		{ string.format("March  (%d against your %d, %d lakh)", str, sim.strength(), sim.march_cost()), function() sim.battle({ name = "The rebels of " .. n, str = str, kind = "revolt", arg = id, place = n, man = "bhairav" }); M.go("battle") end },
		{ "Hear them, and give them terms  (25 lakh)", function() S.khaz = S.khaz - 25; p.rebel = nil; p.order = 46; sim.apply({ ppl = 3, merc = 1 }); M.popup({ title = "Terms", text = "It was the salt tax, the collector and somebody's sister. You can put two of them right. They go home.", mood = "good", buttons = { { "Go on", go } } }) end, style = "secondary", enabled = S.khaz >= 25 },
		{ "Let them go", function() p.lost = true; p.rebel = nil; S.iqb = math.max(0, S.iqb - 6); sim.apply({ danger = 6 }); M.popup({ title = n .. " is gone", text = "They strike their own coin. The first one's sent to you, as a courtesy. You can march there later, from the Empire's page.", mood = "bad", buttons = { { "Go on", go } } }) end, style = "secondary" } } })
end
-- a campaign's decisions, as the months bring them (sim.camp_run)
function M.campq(q, go)
	local S = sim.state(); local c = S.camp; local CPL = sim.CP.LANDS
	local function cont() sim.camp_run(); M.save(); go() end
	if q.k == "camphome" then local l = CPL[q.x]; M.popup({ title = q.fail and "Home, with nothing" or "The army comes home", place = M.place(q.fail and "road" or "c_return"), mood = q.fail and "bad" or "good", text = q.fail and ("The army comes back from " .. l.place .. " thinner than it went. Nobody in the bazaar asks how it went, which is how you know they know.") or ("The army comes home from " .. l.place .. " by the Delhi gate, with the booty carts and the elephants. The city's up on its roofs to see.\n\nIqbal +4."), buttons = { { "Go on", go } } }) return end
	if not c then go() return end; local l = CPL[c.x]; local pic = M.place(q.why == "winter" and "c_winter" or c.st == "siege" and (c.how == "mines" and q.k == "campcouncil" and "c_mines" or "b_" .. c.x) or c.st == "home" and "c_return" or "c_march")
	if q.k == "campev" then local e = sim.camp_event(); if not e then go() return end; M.matter({ t = e.t, s = e.s, place = c.st == "siege" and M.place("b_" .. c.x) or M.place(c.st == "march" and "c_march" or "road"), e[1], e[2], e[3] }, go) return end
	local function rule(t)
		local R = sim.camp_rules(); local N = { annex = "Annex it, under your own governor", hybrid = "Keep the king, with your faujdar in the citadel", tributary = "Leave the king on his throne, for tribute" }; local b = {}
		for _, k in ipairs(R) do b[#b + 1] = { N[k], function() sim.camp_rule(k); M.save(); cont() end, style = "secondary", font = F.small } end
		M.popup({ title = "After the victory", place = M.place("c_submit"), small = true, mood = "good", text = t .. "\n\n" .. (c.x == "persia" and "Kandahar becomes a province, with your governor in the citadel. The Shah won't forgive it while you hold it." or "Who rules here once you've gone? Annexed, it pays its whole revenue, needs a full garrison and stays restless. A king with a faujdar beside him pays two-thirds, costs half the garrison and is quieter. A tributary pays you a third and costs nothing, and may stop paying one day."), buttons = b, tall = true })
	end
	if q.k == "campsettle" then local how = ({ sight = "opens its gates", starved = "has starved", surrender = "surrenders", gate = "is opened from inside", terms = "accepts your terms", storm = "falls to the storm" })[c.won] or "is yours"
		M.popup({ title = l.place .. " " .. how, place = M.place("c_submit"), small = true, mood = "good", text = "The keys come out on a cushion. Your soldiers want the city, and your treasurers want its treasury. How much will you take?",
			buttons = { { "Sack it, all of it", function() rule(sim.camp_plunder(1)) end, style = "danger", font = F.small }, { "The usual share", function() rule(sim.camp_plunder(2)) end, style = "secondary", font = F.small }, { "Spare the city", function() rule(sim.camp_plunder(3)) end, style = "secondary", font = F.small } }, tall = true }) return end
	local b = {}
	local function storm(lead) local bt = sim.camp_storm(lead); M.save(); sim.battle(bt); M.go("battle") end
	if q.why == "winter" then
		b[#b + 1] = { "Stay through the winter", function() sim.camp_winter(true); cont() end, style = "danger", font = F.small }
		b[#b + 1] = { "Go home before the passes close", function() sim.camp_winter(false); cont() end, style = "secondary", font = F.small }
	end
	if q.k == "campcouncil" or q.k == "camparrive" then
		if q.k == "camparrive" then local ok = sim.camp_arrive(); M.save()
			if ok then M.popup({ title = "The gates open", place = pic, mood = "good", text = l.place .. " looks at the army on the plain, and thinks better of it. Envoys come out under a white flag before your tents are up.", buttons = { { "Receive them", go } } }) return end end
		for _, h in ipairs({ "mines", "guns", "starve" }) do b[#b + 1] = { ((q.k == "campcouncil" and h == c.how) and "Carry on: " or "") .. sim.CAMP_HOW[h] .. "  (" .. sim.CAMP_COST[h] .. " lakh a month)", function() sim.camp_method(h); cont() end, style = "secondary", font = F.small } end
		b[#b + 1] = { "Storm the walls", function() storm(false) end, style = "danger", font = F.small }
		if sim.meets("fgt>=3") then b[#b + 1] = { "Lead the storm yourself", function() storm(true) end, style = "danger", font = F.small } end
		if q.k == "campcouncil" then
			if c.bribed ~= c.sm then b[#b + 1] = { "Buy a man inside, 8 lakh" .. sim.otag("sub", 46 + l.walls * 8), function() local ok = sim.camp_bribe(); M.save(); M.popup({ title = ok and "A gate, at midnight" or "Nobody's for sale", mood = ok and "good" or "bad", text = ok and "A postern opens at the third hour, as promised. By dawn the citadel's yours." or "The man takes the money and tells his commander. They'll hold out longer now.", buttons = { { "Go on", ok and go or cont } } }) end, style = "secondary", font = F.small } end
			if c.offered ~= c.sm and c.x ~= "persia" then b[#b + 1] = { "Offer terms" .. sim.otag("cha", sim.camp_terms_d()), function() local ok = sim.camp_terms(); M.save(); M.popup({ title = ok and "Terms" or "No terms", mood = ok and "good" or "bad", text = ok and "Their envoys come out under a white flag. They'll keep their throne and pay for it." or "They send your envoy back with his beard cut off. It's a message.", buttons = { { "Go on", ok and go or cont } } }) end, style = "secondary", font = F.small } end
			if q.why ~= "winter" then b[#b + 1] = { "Lift the siege, and go home", function() sim.camp_back(); cont() end, style = "secondary", font = F.tiny } end
		end
		local food = sim.camp_food()
		local text = q.k == "camparrive" and string.format("%d months on the road, and %s's gates are shut. The spies think there's food inside for %d months. How will you take it?", l.march, l.place, food)
			or q.why == "breach" and string.format("There's a breach in the wall at %s wide enough for a column. They may give up now, or you can go in.", l.place)
			or q.why == "winter" and "Snow on the hills above Kandahar. Every army before you went home now. Stay, and the winter takes a fifth of your men."
			or string.format("Month %d before %s. The works are %d%% of the way to a breach; they've food for about %d months. %d thousand of yours have been sick.", c.sm, l.place, math.floor(c.prog), food, c.sick)
		M.popup({ title = q.k == "camparrive" and "Before " .. l.place or q.why == "breach" and "The breach" or q.why == "winter" and "Winter" or "A council of war", place = pic, small = true, text = text, buttons = b, tall = true }) end
end
-- Persian women, by the two roads they really came: from the Shah with a treaty, and from the Irani nobility at court
function M.persian(q, go)
	local d = W.by[q.id]; if not d or not sim.available(q.id) then go() return end; local S = sim.state()
	if q.k == "kandbride" then M.popup({ title = "From Isfahan", face = M.pic(q.id), mood = "love", text = "With the treaty comes a letter in the Shah's own hand, and a kinswoman of his house: " .. d.name .. ", " .. sim.w_age(q.id) .. ". " .. d.look .. "\n\nShe's here as a sign of peace. She'd like to meet you before anything else is decided.", buttons = {
		{ "Receive her", function() sim.ab_take("persia", q.id); M.save(); M.popup({ title = d.short, text = d.meet, mood = "love", pic = M.pic(q.id), buttons = { { "Remember her", go } } }) end },
		{ "Decline, with gifts", function() sim.ab_refuse("persia"); M.save(); go() end, style = "secondary" } } }) return end
	M.popup({ title = "An Irani amir's kinswoman", face = M.pic(q.id), mood = "love", text = "One of the Irani nobles asks leave to bring his kinswoman to the harem's garden, as Mumtaz Mahal's family did: " .. d.name .. ", " .. sim.w_age(q.id) .. ", " .. (d.from:gsub("^%u", string.lower)) .. ". She'd like to meet you first.", buttons = {
		{ "Meet her", function() sim.meet(q.id, true); local w = S.w[q.id]; w.love = sim.clamp(w.love + 12); sim.apply({ ira = 3 }); M.save(); M.popup({ title = d.short, text = d.meet, mood = "love", pic = M.pic(q.id), buttons = { { "Remember her", go } } }) end },
		{ "Thank him, and decline", function() sim.apply({ ira = -2 }); M.save(); go() end, style = "secondary" } } })
end
function M.invade(id, go)
	local S = sim.state(); local x = sim.idx(D.X, id); local str = sim.xstr(id) * .62; local pn = sim.pname(sim.BORDER[id])
	M.popup({ title = x.name .. " crosses the border", text = "It isn't a raid. They've brought tents. They're four days from anything that matters in " .. pn .. ".", mood = "bad", manface = x.man, buttons = {
		{ string.format("Meet them  (%d against your %d, %d lakh)", str, sim.strength(), sim.march_cost()), function() sim.battle({ name = x.name, str = str, kind = "invade", arg = id, place = pn, man = x.man }); M.go("battle") end },
		{ "Pay them to go home  (45 lakh, 3 Iqbal)", function() sim.buy_border(id); M.popup({ title = "They go home", text = "They count it first. Then they go, slowly, admiring everything.", mood = "bad", buttons = { { "Go on", go } } }) end, style = "secondary", enabled = S.khaz >= 45 },
		{ "Give up " .. pn, function() sim.lose_border(id); M.popup({ title = pn .. " is lost", text = "It's a line on a map. You have the map redrawn. The old one's still on the wall in the room where you sleep.", mood = "bad", buttons = { { "Go on", go } } }) end, style = "secondary" } } })
end
return M
