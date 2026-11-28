-- GUI toolkit for Crown & Hearth V2: dynamic nodes, painted textures, proportional text wrap.
-- Coordinates: x from left, y from TOP. Virtual screen 720x1280.
local FM = require("game.fontmetrics")
local M = {}

M.W, M.H = 720, 1280
local function v4(r, g, b, a) return vmath.vector4(r, g, b, a or 1) end
M.COL = {
	ink = v4(0.2, 0.13, 0.08), ink2 = v4(0.38, 0.27, 0.17),
	text = v4(0.97, 0.92, 0.82), dim = v4(0.75, 0.68, 0.56),
	gold = v4(0.95, 0.76, 0.36), good = v4(0.5, 0.82, 0.45), bad = v4(0.92, 0.42, 0.34),
	love = v4(0.95, 0.5, 0.65), coin = v4(1, 0.84, 0.35), info = v4(0.72, 0.82, 0.95),
	level = v4(0.85, 0.65, 1), quest = v4(0.95, 0.76, 0.36),
	white = v4(1, 1, 1), shade = v4(0, 0, 0, 0.72), clear = v4(1, 1, 1, 0),
	wood_off = v4(0.45, 0.42, 0.4), wood_sel = v4(1.3, 1.1, 0.7),
}

M.FONT = {
	title = { name = "title", size = 46, m = "cinzel_bold" },
	head = { name = "head", size = 30, m = "cinzel_bold" },
	body = { name = "body", size = 28, m = "alegreya" },
	bold = { name = "bold", size = 28, m = "alegreya_bold" },
	small = { name = "small", size = 23, m = "alegreya" },
}
local LINE = 1.22

local nodes, buttons = {}, {}
local textures = {}
M.root = nil

local function Y(y) return M.H - y end

function M.init()
	M.root = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(1, 1, 0))
	gui.set_color(M.root, M.COL.clear)
end

-- the texture cache's bookkeeping lives up here so clear() resets the real table
-- (it was declared below clear(), so clear() reset a stray global and nothing was ever unloaded)
local tex_order = {}
local frame_used = {}
-- inside a scroll region new nodes hang off its moving content node (keeping their screen position)
local cur_parent, cur_clip

function M.clear()
	for i = #nodes, 1, -1 do gui.delete_node(nodes[i]) end
	nodes = {}
	buttons = {}
	frame_used = {}
	cur_parent, cur_clip = nil, nil
	M.regions = {}
end

local function track(n, parent)
	if parent or not cur_parent then gui.set_parent(n, parent or M.root)
	else gui.set_parent(n, cur_parent, true) end
	table.insert(nodes, n)
	return n
end

------------------------------------------------------------------------------
-- scroll regions: drag a list up and down; the offset survives refreshes (keyed by id)
------------------------------------------------------------------------------
M.scrolls = {}
M.regions = {}
function M.scroll_begin(id, x, y, w, h)
	local st = M.scrolls[id] or { off = 0, max = 0 }
	M.scrolls[id] = st
	local clip = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(clip, vmath.vector4(1, 1, 1, 1))
	gui.set_clipping_mode(clip, gui.CLIPPING_MODE_STENCIL)
	gui.set_clipping_visible(clip, false)
	track(clip)
	local content = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(1, 1, 0))
	gui.set_color(content, M.COL.clear)
	gui.set_parent(content, clip, true)
	table.insert(nodes, content)
	local base = gui.get_position(content)
	local r = { id = id, clip = clip, content = content, base = base, st = st, x = x, y = y, w = w, h = h }
	table.insert(M.regions, r)
	cur_parent, cur_clip = content, r
	gui.set_position(content, vmath.vector3(base.x, base.y + st.off, base.z))
	return y      -- lay rows out from here, as if unscrolled
end
-- content_h: how tall the laid-out rows are; shows a thin bar when there is more to see
function M.scroll_end(content_h)
	local r = cur_clip
	cur_parent, cur_clip = nil, nil
	if not r then return end
	r.st.max = math.max(0, content_h - r.h)
	if r.st.off > r.st.max then
		r.st.off = r.st.max
		gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + r.st.off, r.base.z))
	end
	if r.st.max > 0 then
		local bh = math.max(60, r.h * r.h / content_h)
		local by = r.y + (r.h - bh) * (r.st.off / r.st.max)
		r.bar = M.box(r.x + r.w - 8, by, 6, bh, vmath.vector4(1, 0.85, 0.5, 0.55))
		r.bar_h = bh
		M.text("drag to scroll", r.x, r.y + r.h + 4, r.w, { font = M.FONT.small, align = "center", color = vmath.vector4(1, 1, 1, 0.45) })
	end
end
function M.scroll_reset(id) M.scrolls[id] = nil end
local function set_off(r, off)
	r.st.off = math.max(0, math.min(r.st.max, off))
	gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + r.st.off, r.base.z))
	if r.bar and r.st.max > 0 then
		local by = r.y + (r.h - r.bar_h) * (r.st.off / r.st.max)
		local p = gui.get_position(r.bar)
		gui.set_position(r.bar, vmath.vector3(p.x, Y(by + r.bar_h / 2), p.z))
	end
end

------------------------------------------------------------------------------
-- textures (loaded on demand from bundled resources)
------------------------------------------------------------------------------
-- The GUI holds at most 128 textures (max_dynamic_textures in main.gui). Keep well under it:
-- drop the oldest textures the current screen isn't using, paintings first, then UI icons.
local SOFT_CAP, HARD_CAP = 70, 110
local CHROME = { ui_parchment = true, ui_dark = true, ui_wood = true, ui_frame = true, ui_round = true, ui_circle = true, ui_vignette = true }
local function evict(cap, include_ui)
	local i = 1
	while #tex_order > cap and i <= #tex_order do
		local old = tex_order[i]
		local is_ui = old:sub(1, 3) == "ui_"
		if not frame_used[old] and not CHROME[old] and (include_ui or not is_ui) then
			gui.delete_texture(old); textures[old] = nil; table.remove(tex_order, i)
		else
			i = i + 1
		end
	end
end
M.texture_count = function() return #tex_order end
function M.texture(id, path)
	frame_used[id] = true
	if textures[id] then return id end
	local ok, data = pcall(sys.load_resource, path)
	if not ok or not data then return nil end
	local img = image.load(data, { premultiply_alpha = true })
	if not img then return nil end
	evict(SOFT_CAP, false)
	evict(HARD_CAP - 1, true)
	local made = gui.new_texture(id, img.width, img.height, img.type, img.buffer, false)
	if not made then
		-- full anyway: free everything this screen doesn't need and try once more
		evict(0, true)
		made = gui.new_texture(id, img.width, img.height, img.type, img.buffer, false)
		if not made then return nil end
	end
	textures[id] = true
	table.insert(tex_order, id)
	return id
end
local function ui_tex(name) return M.texture("ui_" .. name, "/assets/ui/" .. name .. ".png") end
M.ui_tex = ui_tex
function M.bg_tex(name) return M.texture("bg_" .. name, "/assets/bg/" .. name .. ".jpg") end
function M.portrait_tex(p) return M.texture("pt_" .. p, "/assets/portraits/" .. p .. ".jpg") end
function M.scene_tex(name) return M.texture("sc_" .. name, "/assets/scenes/" .. name .. ".jpg") end
function M.enemy_tex(e) return e and M.texture("en_" .. e, "/assets/enemies/" .. e .. ".jpg") end

------------------------------------------------------------------------------
-- primitives
------------------------------------------------------------------------------
function M.box(x, y, w, h, color, parent)
	local n = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(n, color or M.COL.white)
	return track(n, parent)
end

function M.img(tex, x, y, w, h, color)
	local n = M.box(x, y, w, h, color)
	if tex then gui.set_texture(n, tex) end
	return n
end

local SLICE = { parchment = 40, dark = 28, wood = 26 }
function M.panel(kind, x, y, w, h, color)
	local n = M.box(x, y, w, h, color)
	local t = ui_tex(kind)
	if t then
		gui.set_texture(n, t)
		local s = SLICE[kind] or 24
		gui.set_slice9(n, vmath.vector4(s, s, s, s))
	end
	return n
end

-- painted item / gift tile (top-left x, y)
function M.item_icon(id, x, y, size)
	local t = M.texture("ui_it_" .. id, "/assets/ui/it_" .. id .. ".png")
	return M.img(t, x, y, size, size)
end

function M.icon(name, cx, cy, size, color)
	local n = M.box(cx - size / 2, cy - size / 2, size, size, color or M.COL.gold)
	local t = ui_tex(name)
	if t then gui.set_texture(n, t) end
	return n
end

-- full-screen painting, oversized so tall or short phones are covered (720x1280 art, 9:16)
function M.background(name, dim)
	local n = M.img(M.bg_tex(name), -120, -213, 960, 1706)
	M.img(ui_tex("vignette"), -120, -213, 960, 1706)
	if dim then M.box(-200, -400, 1120, 2080, vmath.vector4(0, 0, 0, dim)) end
	return n
end

------------------------------------------------------------------------------
-- text with proportional word wrap
------------------------------------------------------------------------------
local function char_w(font, c)
	local adv = FM[font.m]
	local b = c:byte()
	if b and b >= 32 and b <= 126 then return adv[b - 31] * font.size end
	return 0.5 * font.size
end
local function str_w(font, s)
	local w = 0
	for i = 1, #s do w = w + char_w(font, s:sub(i, i)) end
	return w
end
M.str_w = str_w

function M.wrap(str, width, font)
	font = font or M.FONT.body
	local out = {}
	local space = char_w(font, " ")
	for para in (str .. "\n"):gmatch("(.-)\n") do
		local line, lw = "", 0
		if para == "" then table.insert(out, "") end
		for word in para:gmatch("%S+") do
			local ww = str_w(font, word)
			if lw == 0 then line, lw = word, ww
			elseif lw + space + ww <= width then line, lw = line .. " " .. word, lw + space + ww
			else table.insert(out, line); line, lw = word, ww end
		end
		if lw > 0 then table.insert(out, line) end
	end
	return table.concat(out, "\n"), #out
end

function M.line_h(font) return (font or M.FONT.body).size * LINE end
function M.text_height(str, w, font)
	local _, n = M.wrap(str, w, font)
	return n * M.line_h(font)
end

function M.text(str, x, y, w, opts)
	opts = opts or {}
	local font = opts.font or M.FONT.body
	local s, lines = M.wrap(str, w, font)
	local pivot, px = gui.PIVOT_NW, x
	if opts.align == "center" then pivot, px = gui.PIVOT_N, x + w / 2
	elseif opts.align == "right" then pivot, px = gui.PIVOT_NE, x + w end
	local n = gui.new_text_node(vmath.vector3(px, Y(y), 0), s)
	gui.set_font(n, font.name)
	gui.set_pivot(n, pivot)
	gui.set_color(n, opts.color or M.COL.text)
	gui.set_shadow(n, opts.shadow ~= false and vmath.vector4(0, 0, 0, 0.85) or vmath.vector4(0, 0, 0, 0))
	gui.set_outline(n, vmath.vector4(0, 0, 0, 0))
	gui.set_line_break(n, false)
	track(n, opts.parent)
	return n, lines * M.line_h(font)
end

function M.ink(str, x, y, w, opts)
	opts = opts or {}
	opts.color = opts.color or M.COL.ink
	opts.shadow = false
	return M.text(str, x, y, w, opts)
end

------------------------------------------------------------------------------
-- buttons
------------------------------------------------------------------------------
function M.button(label, x, y, w, h, cb, opts)
	opts = opts or {}
	local enabled = opts.enabled ~= false
	local style = opts.style or "wood"
	local tint = enabled and (opts.selected and M.COL.wood_sel or (opts.tint or M.COL.white)) or M.COL.wood_off
	local b
	if style == "ghost" then
		b = M.box(x, y, w, h, vmath.vector4(1, 1, 1, 0.001))
	else
		b = M.panel(style, x, y, w, h, tint)
	end
	local font = opts.font or M.FONT.bold
	local dark_text = style == "parchment"
	local tcol = opts.text_color or (dark_text and M.COL.ink or M.COL.text)
	if not enabled then tcol = vmath.vector4(0.72, 0.68, 0.64, 1) end
	local tx, tw = x + 14, w - 28
	if opts.icon then
		M.icon(opts.icon, x + 32, y + h / 2, 34, enabled and M.COL.gold or M.COL.dim)
		tx, tw = x + 58, w - 70
	end
	if label ~= "" then
		local th = M.text_height(label, tw, font)
		M.text(label, tx, y + (h - th) / 2 + 1, tw, { align = opts.align or (opts.icon and "left" or "center"), font = font,
			color = tcol, shadow = not dark_text })
	end
	table.insert(buttons, { node = b, cb = cb, enabled = enabled, label = (label ~= "" and label) or opts.name or "", clip = cur_clip and cur_clip.clip })
	return b
end

function M.bar(x, y, w, h, v, max, color, label)
	M.box(x, y, w, h, vmath.vector4(0.06, 0.05, 0.04, 0.85))
	local f = math.max(0, math.min(1, v / math.max(1, max)))
	if f > 0 then M.box(x + 2, y + 2, (w - 4) * f, h - 4, color) end
	if label then M.text(label, x + 10, y + (h - M.line_h(M.FONT.small)) / 2 + 2, w - 20, { font = M.FONT.small }) end
end

function M.portrait(p, x, y, size, opts)
	opts = opts or {}
	local t = p and M.portrait_tex(p)
	local n = M.img(t, x, y, size, size, opts.tint)
	if not t then gui.set_color(n, vmath.vector4(0.25, 0.2, 0.15, 1)) end
	local f = ui_tex("frame")
	if f then
		local fr = M.box(x - 5, y - 5, size + 10, size + 10, opts.frame_color or M.COL.white)
		gui.set_texture(fr, f)
		gui.set_slice9(fr, vmath.vector4(20, 20, 20, 20))
	end
	return n
end

------------------------------------------------------------------------------
-- input
------------------------------------------------------------------------------
local pressed, drag
local DRAG_START = 14
function M.on_input(action)
	if action.pressed then
		pressed, drag = nil, nil
		for _, r in ipairs(M.regions) do
			if r.st.max > 0 and gui.pick_node(r.clip, action.x, action.y) then drag = { r = r, y0 = action.y, off0 = r.st.off, moving = false } end
		end
		for i = #buttons, 1, -1 do
			local b = buttons[i]
			-- a button scrolled out of its region can't be pressed through whatever covers it
			if gui.pick_node(b.node, action.x, action.y) and (not b.clip or gui.pick_node(b.clip, action.x, action.y)) then
				pressed = b
				if b.enabled then gui.animate(b.node, "scale", vmath.vector3(0.95, 0.9, 1), gui.EASING_OUTQUAD, 0.06) end
				break
			end
		end
		return pressed ~= nil or drag ~= nil
	elseif action.released then
		local d = drag
		drag = nil
		if d and d.moving then
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
			pressed = nil
			return true
		end
		if not pressed then return d ~= nil end
		local b = pressed
		pressed = nil
		if gui.pick_node(b.node, action.x, action.y) then
			if b.enabled and b.cb then M.sfx("tap"); b.cb() else M.sfx("deny") end
		end
		pcall(function() gui.animate(b.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end)
		return true
	elseif drag and action.y then
		-- finger moving: past a small threshold it's a scroll, not a tap
		local dy = action.y - drag.y0
		if not drag.moving and math.abs(dy) > DRAG_START then
			drag.moving = true
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
		end
		if drag.moving then set_off(drag.r, drag.off0 + dy) end
		return true
	end
	return false
end

------------------------------------------------------------------------------
-- feel
------------------------------------------------------------------------------
M.settings = { sfx = true, music = true, vibrate = true }
function M.sfx(name)
	if M.settings.sfx then msg.post("main:/audio#" .. name, "play_sound") end
end
M.vibrate = function() end

function M.shake(strength)
	strength = strength or 14
	gui.cancel_animations(M.root, "position")
	gui.set_position(M.root, vmath.vector3(strength, -strength * 0.4, 0))
	gui.animate(M.root, "position", vmath.vector3(0, 0, 0), gui.EASING_OUTELASTIC, 0.5)
end

function M.burst(cx, cy, color, count)
	local t = ui_tex("circle")
	for _ = 1, count or 24 do
		local s = math.random(8, 18)
		local n = gui.new_box_node(vmath.vector3(cx, Y(cy), 0), vmath.vector3(s, s, 0))
		if t then gui.set_texture(n, t) end
		gui.set_color(n, color)
		gui.set_parent(n, M.root)
		local a = math.random() * math.pi * 2
		local d = math.random(120, 340)
		gui.animate(n, "position", vmath.vector3(cx + math.cos(a) * d, Y(cy) + math.sin(a) * d - 60, 0), gui.EASING_OUTQUAD, 0.8)
		gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.8, 0, function() gui.delete_node(n) end)
	end
end

function M.pop(node, from)
	gui.set_scale(node, vmath.vector3(from or 0.85, from or 0.85, 1))
	gui.animate(node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.28)
end

function M.squash(node)
	gui.set_scale(node, vmath.vector3(1.12, 0.88, 1))
	gui.animate(node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTELASTIC, 0.5)
end

function M.float(text, cx, cy, color, font)
	local n = gui.new_text_node(vmath.vector3(cx, Y(cy), 0), text)
	gui.set_font(n, (font or M.FONT.head).name)
	gui.set_color(n, color or M.COL.gold)
	gui.set_shadow(n, vmath.vector4(0, 0, 0, 0.9))
	gui.set_parent(n, M.root)
	gui.animate(n, "position.y", Y(cy) + 90, gui.EASING_OUTQUAD, 0.9)
	gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.9, 0.2, function() gui.delete_node(n) end)
end

-- raw node creation for animated minigame pieces (caller owns lifetime via clear)
function M.track(n) return track(n) end
-- register a node already parented elsewhere so clear() removes it (children first)
function M.track_child(n) table.insert(nodes, n); return n end
M.Y = Y

function M._buttons() return buttons end
function M._node_count() return #nodes end
return M
