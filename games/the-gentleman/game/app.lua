-- App shell: navigation, pop-ups (bottom sheets and full scenes), saving, pictures, the header and the tab dock.
local ui = require("game.ui")
local sim = require("game.sim")
local W = require("game.women")
local P = require("game.people")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local M = { screens = {}, nav = { name = "title", args = {} }, updater = nil, VERSION = "1.0.2" }
local popups, current = {}, nil

M.SAVE = sys.get_save_file("thegentleman", "save1")
M.SETTINGS = sys.get_save_file("thegentleman", "settings")
M.LEGACY = sys.get_save_file("thegentleman", "legacy")
M.opts = { chaos = "normal", janta = false }

function M.save() local s = sim.state(); if s and s.picked and #s.picked > 0 then sys.save(M.SAVE, s) end end
function M.has_save() local t = sys.load(M.SAVE); return t and t.v ~= nil and t.picked ~= nil and #t.picked > 0 end
function M.load() sim.set_state(sys.load(M.SAVE)) end
function M.save_settings()
	sys.save(M.SETTINGS, { sfx = ui.settings.sfx, music = ui.settings.music, vibrate = ui.settings.vibrate, chaos = M.opts.chaos, janta = M.opts.janta })
end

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
	local top = (p.pic or p.man) and 24 or 40
	local face = (p.face or p.manface) and 170 or 0
	local fixed = top + (p.title and 62 or 0) + face + bh + 44
	-- a big picture takes whatever the words leave
	local pic_h = 0
	if p.pic or p.man then pic_h = math.max(190, math.min(p.man and 460 or 700, ui.H - fixed - th - 40)) end
	local max_h = ui.H - 60 - pic_h
	local text_h = math.min(th, math.max(120, max_h - fixed))
	local h = fixed + text_h
	local y = ui.H - h
	local g = ui.group_begin()
	if pic_h > 0 then
		local py = y - pic_h + 30
		if p.man then
			M.man(p.man, 0, py, 720, pic_h)
		else M.photo(p.pic, 0, py, 720, pic_h, { fy = p.fy or 0.22 }) end
		ui.img(ui.ui_tex("fade"), 0, y - 130, 720, 161)
	end
	ui.panel("sheet", 0, y, 720, h + ey + 80, C.card2)
	local ty = y + top
	if face > 0 then
		if p.manface then M.man(p.manface, 285, ty, 150, 150, { circle = true, bg = C.card2 }) else M.face(p.face, 285, ty, 150, { bg = C.card2 }) end
		ty = ty + face
	end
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
			{ enabled = b.enabled ~= false, style = b.style or (i == 1 and "primary" or "secondary"), font = (p.cols == 2 or #b[1] > 40) and F.small or nil, icon = b.icon, text_color = b.color })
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

------------------------------------------------------------------ pictures
function M.photo(name, x, y, w, h, opts)
	opts = opts or {}
	local t = ui.photo_tex(name, w <= 400 and h <= 540)
	if not t then ui.box(x, y, w, h, C.card3); ui.icon("user", x + w / 2, y + h / 2, math.min(w, h) * 0.3, C.faint); return false end
	ui.cover(t, x, y, w, h, opts.color, opts.zoom, opts.fx, opts.fy or 0.22)
	return true
end
-- her portrait as she is now: it ages as she rises (and never goes back, even if she falls)
local PIC = require("game.pic_index")
function M.pic(id)
	local st = sim.state()
	local w, have = st and st.w and st.w[id], PIC[id]
	if not w or not have then return id .. "_p" end
	local best = math.max(w.best or 0, w.rung)
	if best >= 4 and have.t then return id .. "_t" end
	if best >= 2 and have.m then return id .. "_m" end
	return id .. "_p"
end
function M.has_photo(id, slot) return PIC[id] and PIC[id][slot] == true end
local function mask(x, y, size, bg)
	local m = ui.box(x - 1, y - 1, size + 2, size + 2, bg or C.card)
	local t = ui.ui_tex("pmask_circle"); if t then gui.set_texture(m, t) end
end
function M.face(name, x, y, size, opts) opts = opts or {}; M.photo(name, x, y, size, size, { fy = 0.12, zoom = 1.15 }); mask(x, y, size, opts.bg) end
function M.man(id, x, y, w, h, opts)
	opts = opts or {}
	ui.cover(ui.man_tex(id), x, y, w, h, nil, 1, 0.5, 0.25)
	if opts.circle then mask(x, y, w, opts.bg) end
end
-- a person in town, man or woman
function M.person(p, x, y, w, h) if p.k == "man" then M.man(p.id, x, y, w, h) else M.photo(M.pic(p.id), x, y, w, h) end end
-- the Devil, dressed: clothes, hat and eyes are layers; his face stays in shadow
function M.devil(dv, x, y, w)
	local h = w * 520 / 480
	ui.img(ui.layer_tex("d_" .. dv.clothes), x, y, w, h)
	if dv.hat ~= "none" then ui.img(ui.layer_tex("h_" .. dv.hat), x, y, w, h) end
	local e = sim.idx(D.EYES, dv.eyes).c
	ui.img(ui.layer_tex("eyes"), x, y, w, h, vmath.vector4(e[1], e[2], e[3], 1))
	return h
end
function M.devil_ring(x, y, size, bg)
	local S = sim.state()
	local photo = require("game.photo")
	local t = photo.tex("me")
	ui.box(x, y, size, size, C.card3)
	if t then ui.cover(t, x, y, size, size) else
		ui.clip_begin(x, y, size, size); M.devil(S.devil, x - size * 0.42, y - size * 0.12, size * 1.84); ui.clip_end()
	end
	mask(x, y, size, bg or C.head_bg)
	ui.img(ui.ui_tex("ring"), x - 3, y - 3, size + 6, size + 6, C.ember)
end
function M.upload()
	local photo = require("game.photo")
	if not photo.available() then M.msg("Choosing a photo works in the Android app. This build has no photo picker.", nil, "Your photo") return end
	photo.pick("me", function(ok) if ok then ui.sfx("good"); M.refresh() else M.msg("No photo was chosen.", nil, "Your photo") end end)
end

------------------------------------------------------------------ small widgets
function M.pips(x, y, n, max, col, s)
	s = s or 14
	for i = 1, max do ui.img(ui.ui_tex("circle"), x + (i - 1) * (s + 5), y, s, s, i <= n and col or vmath.vector4(1, 1, 1, 0.16)) end
	return max * (s + 5)
end
function M.power(pw, x, y, size) ui.icon(D.PICON[pw], x + size / 2, y + size / 2, size, C[pw]) end
function M.section(t, y, x, w) ui.text(t:upper(), x or 32, y, w or 656, { font = F.tiny, color = C.faint }); return y + 32 end
function M.stat(label, v, x, y, w, col)
	ui.text(label, x, y, w - 50, { font = F.tiny, color = C.dim }); ui.text(tostring(math.floor(v)), x, y, w, { font = F.tiny, color = C.text, align = "right" })
	ui.bar(x, y + 26, w, 10, v, 100, col)
end
function M.back(name, args, label) ui.button(label or "←", 20, 18, 72, 60, function() M.go(name, args) end, { style = "secondary", name = "back", tint = vmath.vector4(0.08, 0.05, 0.06, 0.8) }) end
function M.help_button(x, y) ui.button("?", x or 640, y or 18, 60, 60, function() M.go("help", { back = M.nav.name, args = M.nav.args }) end, { style = "secondary", font = F.head, name = "help", tint = vmath.vector4(0.08, 0.05, 0.06, 0.8) }) end
function M.tip(key, title, text)
	local S = sim.state()
	if S.seen[key] then return end
	S.seen[key] = true
	M.popup({ title = title, text = text, buttons = { { "I see" } } })
end
function M.debt_label(c) return D.TIER[c.tier] .. " " .. D.PNAME[c.power] .. " debt" end

------------------------------------------------------------------ header and tabs
function M.header()
	local S = sim.state()
	ui.box(-200, -400, 1120, 530, C.head_bg); ui.box(-200, 130, 1120, 1, C.hair)
	ui.text(sim.date(), 28, 14, 400, { font = F.head, fit = true })
	for i = 1, math.max(S.moves, 3) do ui.img(ui.ui_tex("circle"), 28 + (i - 1) * 30, 66, 22, 22, i <= S.moves and C.ember or vmath.vector4(1, 1, 1, 0.13)) end
	ui.text(S.moves == 0 and "No moves left" or (S.moves == 1 and "1 move left" or S.moves .. " moves left"), 28, 96, 300, { font = F.tiny, color = C.dim })
	local n = math.floor(S.notice)
	ui.text("Notice " .. n, 380, 22, 190, { font = F.tiny, color = n >= 70 and C.bad or (n >= 40 and C.warn or C.dim), align = "right" })
	ui.bar(400, 50, 170, 12, n, 100, n >= 70 and C.bad or (n >= 40 and C.warn or C.gold))
	ui.text(#S.cards .. " of " .. sim.HOLD .. " debts held", 350, 72, 220, { font = F.tiny, color = #S.cards > sim.HOLD and C.warn or C.faint, align = "right" })
	M.devil_ring(596, 14, 100)
	ui.button("", 590, 6, 120, 118, function() M.go("me") end, { style = "ghost", name = "me" })
end
M.TABS = { { id = "home", label = "Home", icon = "home" }, { id = "town", label = "Town", icon = "people" }, { id = "women", label = "Women", icon = "star" }, { id = "debts", label = "Debts", icon = "handshake" }, { id = "wager", label = "Wager", icon = "flame" } }
function M.waiting()
	local S, n = sim.state(), 0
	for _, id in ipairs(S.picked) do if sim.at_gate(id) or (sim.call_info(id)) then n = n + 1 end end
	return n
end
function M.tabbar(active)
	ui.box(-200, 1172, 1120, 500, C.glass); ui.box(-200, 1172, 1120, 1, C.hair)
	local w = 720 / #M.TABS
	for i, t in ipairs(M.TABS) do
		local x, on = (i - 1) * w, active == t.id
		ui.hit(x, 1172, w, 108, function() M.go(t.id) end, "tab " .. t.id)
		if on then ui.panel("bar", x + w / 2 - 30, 1172, 60, 5, C.ember) end
		ui.icon(t.icon, x + w / 2, 1212, 38, on and C.text or C.faint)
		ui.text(t.label, x, 1238, w, { font = F.tiny, align = "center", color = on and C.text or C.faint })
		local b = t.id == "women" and M.waiting() or 0
		if b > 0 then ui.img(ui.ui_tex("circle"), x + w / 2 + 14, 1184, 28, 28, C.ember); ui.text(tostring(b), x + w / 2 + 14, 1186, 28, { font = F.tiny, align = "center" }) end
	end
end

------------------------------------------------------------------ the queue: everything the season throws up, one at a time
local function done() local S = sim.state(); table.remove(S.queue, 1); M.save() end
local function then_next() M.next() end
function M.gate_popup(id, out)
	local d = W.by_id[id]
	M.popup({ pic = M.pic(id), title = out.ok and d.rungs[sim.state().w[id].rung + 1] or "Not this time", mood = out.ok and "level" or "bad",
		text = (out.how and out.how .. "\n\n" or "") .. out.text, buttons = { { "Go on", then_next } } })
end
function M.next()
	local S = sim.state()
	if current then return end
	local q = S.queue[1]
	if not q then
		M.save()
		if S.over and not S.ended then S.ended = true; M.save(); M.go("ending") else M.refresh() end
		return
	end
	local d = q.id and W.by_id[q.id]
	if q.k == "gate_result" then done(); M.gate_popup(q.id, q.out)
	elseif q.k == "turn" then
		if S.w[q.id].turned then done() return M.next() end
		local b = {}
		for i, o in ipairs(d.turn.o) do
			b[i] = { o[1], function()
				local t = sim.take_turn(q.id, i); done()
				M.popup({ pic = M.pic(q.id), title = d.short, text = t, mood = "scene", buttons = { { "Go on", then_next } } })
			end, style = "secondary" }
		end
		M.popup({ pic = M.pic(q.id), title = d.short .. "'s turn", text = d.turn.s, mood = "scene", buttons = b })
	elseif q.k == "event" then
		local e = sim.idx(D.EVENTS, q.id)
		local b = {}
		for i = 1, #e do
			local o = e[i]
			local can = not o[4] or sim.find(o[4], o[5] or 1) ~= nil
			local tag = o[4] and (o[4] == "any" and "  (any debt)" or "  (a " .. D.PNAME[o[4]] .. " debt)") or ""
			b[i] = { o[1] .. tag, function()
				local t = sim.event_choose(q.id, i); done()
				M.popup({ title = e.t, text = t, mood = "good", buttons = { { "Go on", then_next } } })
			end, style = "secondary", enabled = can }
		end
		M.popup({ title = e.t, text = e.s, mood = "scene", buttons = b })
	elseif q.k == "pair" then
		local e = D.PAIRS[q.i]
		local b = {}
		for i = 1, #e do b[i] = { e[i][1], function() local t = sim.pair_choose(q.i, i); done(); M.popup({ face = M.pic(e.b), title = e.t, text = t, mood = "good", buttons = { { "Go on", then_next } } }) end, style = "secondary" } end
		M.popup({ face = M.pic(e.a), title = e.t, text = e.s, mood = "scene", buttons = b })
	elseif q.k == "knows" then
		local b = {}
		for i, o in ipairs(D.KNOWS.o) do b[i] = { o[1], function() sim.apply(q.id, o[3]); done(); M.popup({ pic = M.pic(q.id), title = d.short, text = (o[2]:gsub("{n}", d.short)), mood = "love", buttons = { { "Go on", then_next } } }) end, style = "secondary" } end
		M.popup({ pic = M.pic(q.id), title = "She's done the sum", text = (D.KNOWS.s:gsub("{n}", d.short)), mood = "scene", buttons = b })
	elseif q.k == "child" then done(); M.popup({ face = M.pic(q.id), title = q.age == 1 and "A daughter" or "Your daughter", text = (D.CHILD[q.age]:gsub("{n}", d.short)), mood = "love", buttons = { { "Go on", then_next } } })
	elseif q.k == "poached" then done(); M.popup({ pic = "vane_p", title = "Mrs Vane sends her regards", text = "'" .. d.short .. "'s with me now,' says Mrs Vane. 'You'd left her alone for so long. I only listened.'", mood = "bad", buttons = { { "Go on", then_next } } })
	elseif q.k == "fall" then
		done(); local a, b = sim.idx(D.HOMES, q.from), sim.idx(D.HOMES, q.to)
		M.popup({ title = "Everybody knows your face", text = "There's a crowd outside " .. a.name:lower() .. ". You leave by the back, with what you can carry. " .. q.lost .. " debts are gone. By the weekend you've a new name, and " .. b.name:lower() .. ".", mood = "bad", buttons = { { "Start again", then_next } } })
	elseif q.k == "left" then done(); local c = sim.idx(D.COMPANIONS, q.who); M.popup({ face = M.pic(c.id), title = c.name:match("^%S+") .. "'s gone", text = "There's a note. It says that she isn't angry. It says that she waited for you to notice. There's a second loaf in the kitchen, still warm. You can't eat it.", mood = "bad", buttons = { { "Go on", then_next } } })
	elseif q.k == "home_knows" then
		local c = sim.idx(D.COMPANIONS, S.devil.companion or "mira"); local f = c.name:match("^%S+")
		M.popup({ pic = M.pic(c.id), title = f .. " has a question", text = "'I'm going to ask you this once,' says " .. f .. ", 'and whatever you say, I'll make the coffee. What are you?'", mood = "scene", buttons = {
			{ "Tell her", function() done(); S.home_love = 100; S.home_knows = true; S.notice = math.max(0, S.notice - 10); M.popup({ pic = M.pic(c.id), title = f, text = "She listens to all of it. It takes until morning. She makes the coffee. 'Well,' she says, 'you could have told me before I bought you a scarf.'", mood = "love", buttons = { { "Go on", then_next } } }) end, style = "secondary" },
			{ "'I'm in imports'", function() done(); S.home_love = math.max(5, S.home_love - 35); M.popup({ pic = M.pic(c.id), title = f, text = "She makes the coffee. She doesn't ask again. You'd give a Grave debt for her to ask again.", mood = "bad", buttons = { { "Go on", then_next } } }) end, style = "secondary" } } })
	elseif q.k == "phase" then
		done()
		if q.n == 2 then M.popup({ pic = "vane_p", title = "A table for two", text = "An invitation, on very good paper. Mrs Vane has ordered for you. 'One of yours is doing rather well,' she says. 'It stops being charity about now, doesn't it? Do be careful. They start to find out about each other.'\n\nPeople in town now bring bigger problems.", mood = "level", buttons = { { "Go on", then_next } } })
		else M.popup({ pic = "vane_p", title = "The view from the top", text = "'They'll come for you now,' says Mrs Vane, almost kindly. 'Everyone's so very careful with a man who helps, until they notice how much he's owed.'\n\nFrom here it's about keeping them up there, and making the Calls.", mood = "level", buttons = { { "Go on", then_next } } }) end
	else done(); M.next() end
end
return M
