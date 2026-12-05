-- GUI toolkit for Rainmaker (from Crown & Hearth): dynamic nodes, textures, proportional text wrap.
-- Coordinates: x from left, y from TOP. Virtual screen 720x1280.
local FM = require("game.fontmetrics")
local M = {}

M.W, M.H = 720, 1280
local function v4(r, g, b, a) return vmath.vector4(r, g, b, a or 1) end
M.COL = {
	bg = v4(0.05, 0.08, 0.14), card = v4(0.11, 0.16, 0.25), card2 = v4(0.15, 0.21, 0.32), card3 = v4(0.2, 0.27, 0.4),
	line = v4(0.3, 0.38, 0.52),
	text = v4(0.95, 0.96, 0.98), dim = v4(0.62, 0.68, 0.78), faint = v4(0.42, 0.48, 0.58),
	gold = v4(0.96, 0.74, 0.3), good = v4(0.33, 0.83, 0.62), bad = v4(0.96, 0.43, 0.4),
	info = v4(0.45, 0.7, 1.0), teal = v4(0.25, 0.78, 0.76), violet = v4(0.68, 0.55, 1.0), love = v4(0.98, 0.5, 0.68),
	coin = v4(0.96, 0.74, 0.3), level = v4(0.68, 0.55, 1.0),
	primary = v4(0.2, 0.52, 0.95), primary2 = v4(0.16, 0.66, 0.74), warn = v4(1.0, 0.66, 0.25),
	white = v4(1, 1, 1), shade = v4(0.01, 0.02, 0.05, 0.78), clear = v4(1, 1, 1, 0),
	btn_off = v4(0.22, 0.26, 0.33), btn_sel = v4(0.96, 0.74, 0.3),
}

M.FONT = {
	title = { name = "title", size = 44, m = "montserrat_bold" },
	head = { name = "head", size = 30, m = "montserrat_bold" },
	body = { name = "body", size = 27, m = "lato" },
	bold = { name = "bold", size = 27, m = "lato_bold" },
	small = { name = "small", size = 22, m = "lato" },
	tiny = { name = "tiny", size = 19, m = "lato" },
	num = { name = "num", size = 22, m = "lato_bold" },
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
	M.modal_from = 1
end

local function track(n, parent)
	if parent or not cur_parent then gui.set_parent(n, parent or M.root)
	else gui.set_parent(n, cur_parent, true) end
	table.insert(nodes, n)
	return n
end

------------------------------------------------------------------------------
-- scroll regions: drag a list up and down; the offset survives refreshes (keyed by id).
-- Feel: the list follows the finger, keeps gliding after a flick and slows smoothly, stretches a
-- little past either end and springs back; a slim bar shows where you are while it moves.
------------------------------------------------------------------------------
M.scrolls = {}
M.regions = {}
local FRICTION = 2.3        -- glide decay per second (higher = stops sooner)
local SPRING = 14           -- pull back from an over-stretch
local STRETCH = 0.42        -- how far past the ends the finger can pull (resistance)
local function now() return socket and socket.gettime and socket.gettime() or os.clock() end

function M.scroll_begin(id, x, y, w, h)
	local st = M.scrolls[id] or { off = 0, max = 0, vel = 0, bar_a = 0 }
	st.vel = st.vel or 0; st.bar_a = st.bar_a or 0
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

local function bar_place(r)
	if not r.bar then return end
	local st = r.st
	local f = st.max > 0 and math.max(0, math.min(1, st.off / st.max)) or 0
	-- the bar shrinks a little while the list is stretched past an end
	local over = st.off < 0 and -st.off or (st.off > st.max and st.off - st.max or 0)
	local bh = math.max(40, r.bar_h - over * 0.6)
	local by = r.y + 4 + (r.h - 8 - bh) * f
	gui.set_position(r.bar, vmath.vector3(r.x + r.w - 7, Y(by + bh / 2), 0))
	gui.set_size(r.bar, vmath.vector3(5, bh, 0))
	gui.set_color(r.bar, vmath.vector4(1, 0.85, 0.5, 0.18 + 0.6 * st.bar_a))
end

-- content_h: how tall the laid-out rows are; shows a thin bar when there is more to see
function M.scroll_end(content_h)
	local r = cur_clip
	cur_parent, cur_clip = nil, nil
	if not r then return end
	r.st.max = math.max(0, content_h - r.h)
	if r.st.off > r.st.max and r.st.vel == 0 then
		r.st.off = r.st.max
		gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + r.st.off, r.base.z))
	end
	if r.st.max > 0 then
		r.bar_h = math.max(60, (r.h - 8) * r.h / content_h)
		r.bar = M.box(r.x + r.w - 10, r.y, 5, r.bar_h, vmath.vector4(1, 0.85, 0.5, 0.2))
		bar_place(r)
	end
end
function M.scroll_reset(id) M.scrolls[id] = nil end

------------------------------------------------------------------------------
-- 1.4: a pan region - a map bigger than the screen, dragged in any direction (Greater Highcrown).
-- Draw the map in its own units between pan_begin and pan_end: (0,0) is its top-left corner.
-- The viewport (vx, vy, vw, vh, screen units) is where drags start and where its buttons can be pressed.
------------------------------------------------------------------------------
-- how much of the 720x1280 layout the window really shows (tall phones show more above and below)
function M.view_extra()
	local ok, w, h = pcall(function() return window.get_size() end)
	if not ok or not w or w <= 0 or not h or h <= 0 then return 0, 0 end
	local sc = math.min(w / 720, h / M.H)
	return math.max(0, (w / sc - 720) / 2), math.max(0, (h / sc - M.H) / 2)
end
local function pan_limits(st)
	local ex, ey = M.view_extra()
	st.minx, st.maxx = ex, math.max(ex, st.mw - 720 - ex)
	-- a little past the map's edges, so its top clears the header and its foot clears the bottom bar
	st.miny, st.maxy = ey - 150, math.max(ey - 150, st.mh - M.H - ey + 140)
end
function M.pan_begin(id, mw, mh, cx, cy, vx, vy, vw, vh)
	local st = M.scrolls[id]
	if not st then
		st = { pan = true, offx = (cx or mw / 2) - 360, offy = (cy or mh / 2) - M.H / 2, velx = 0, vely = 0, off = 0, max = 0, vel = 0, bar_a = 0 }
		M.scrolls[id] = st
	end
	st.mw, st.mh = mw, mh
	pan_limits(st)
	st.offx = math.max(st.minx, math.min(st.maxx, st.offx))
	st.offy = math.max(st.miny, math.min(st.maxy, st.offy))
	local pick = gui.new_box_node(vmath.vector3(vx + vw / 2, Y(vy + vh / 2), 0), vmath.vector3(vw, vh, 0))
	gui.set_color(pick, M.COL.clear)
	track(pick)
	local content = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(0, 0, 0))
	gui.set_color(content, M.COL.clear)
	gui.set_parent(content, M.root)
	table.insert(nodes, content)
	local r = { id = id, pan = true, clip = pick, content = content, st = st }
	table.insert(M.regions, r)
	cur_parent, cur_clip = content, r
	return r
end
local function set_pan(r, x, y)
	local st = r.st
	st.offx, st.offy = x, y
	gui.set_position(r.content, vmath.vector3(-x, y, 0))
end
function M.pan_end()
	local r = cur_clip
	cur_parent, cur_clip = nil, nil
	if r and r.pan then set_pan(r, r.st.offx, r.st.offy) end
end
-- jump the view so a map point is centred (keeps within the map)
function M.pan_to(id, x, y)
	local st = M.scrolls[id]
	if not st then return end
	st.offx = math.max(st.minx or 0, math.min(st.maxx or 0, x - 360))
	st.offy = math.max(st.miny or 0, math.min(st.maxy or 0, y - M.H / 2))
	st.velx, st.vely = 0, 0
end

local function set_off(r, off, free)
	local st = r.st
	if not free then off = math.max(0, math.min(st.max, off)) end
	st.off = off
	gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + off, r.base.z))
	bar_place(r)
end

-- called every frame from main.gui_script: glide, spring back, fade the bar
local dragging_region
function M.update(dt)
	for _, r in ipairs(M.regions) do
		local st = r.st
		if r.pan then
			if r ~= dragging_region then
				local x, y, moved = st.offx, st.offy, false
				if st.velx ~= 0 or st.vely ~= 0 then
					x = x + st.velx * dt; y = y + st.vely * dt
					local k = math.exp(-FRICTION * dt)
					st.velx, st.vely = st.velx * k, st.vely * k
					if math.abs(st.velx) < 8 then st.velx = 0 end
					if math.abs(st.vely) < 8 then st.vely = 0 end
					moved = true
				end
				local tx = math.max(st.minx, math.min(st.maxx, x))
				local ty = math.max(st.miny, math.min(st.maxy, y))
				if tx ~= x or ty ~= y then
					x = x + (tx - x) * math.min(1, SPRING * dt); y = y + (ty - y) * math.min(1, SPRING * dt)
					if math.abs(x - tx) < 0.6 then x = tx; st.velx = 0 end
					if math.abs(y - ty) < 0.6 then y = ty; st.vely = 0 end
					moved = true
				end
				if moved then set_pan(r, x, y) end
			end
		elseif r ~= dragging_region then
			local moved = false
			if st.vel ~= 0 then
				st.off = st.off + st.vel * dt
				st.vel = st.vel * math.exp(-FRICTION * dt)
				if math.abs(st.vel) < 8 then st.vel = 0 end
				moved = true
			end
			if st.off < 0 or st.off > st.max then
				local target = st.off < 0 and 0 or st.max
				st.vel = st.vel * math.exp(-10 * dt)
				st.off = st.off + (target - st.off) * math.min(1, SPRING * dt)
				if math.abs(st.off - target) < 0.6 then st.off = target; st.vel = 0 end
				moved = true
			end
			if moved then
				st.bar_a = 1
				set_off(r, st.off, true)
			elseif st.bar_a > 0 then
				st.bar_a = math.max(0, st.bar_a - dt * 1.6)
				bar_place(r)
			end
		end
	end
end

------------------------------------------------------------------------------
-- textures (loaded on demand from bundled resources)
------------------------------------------------------------------------------
-- The GUI holds at most 128 textures (max_dynamic_textures in main.gui). Keep well under it:
-- drop the oldest textures the current screen isn't using, paintings first, then UI icons.
local SOFT_CAP, HARD_CAP = 70, 110
-- and a memory budget: a full-screen painting is 3.5 MB of texture, so count bytes as well as textures
local BUDGET = 110 * 1024 * 1024
local tex_bytes, bytes_total = {}, 0
local tex_dims = {}
function M.tex_dims(id) local d = tex_dims[id]; if d then return d[1], d[2] end end
local CHROME = { ui_bar = true, ui_card = true, ui_card_edge = true, ui_btn = true, ui_pill = true, ui_outline = true, ui_round = true, ui_circle = true, ui_ring = true, ui_glow = true }
local function evict(cap, include_ui)
	local i = 1
	while #tex_order > cap and i <= #tex_order do
		local old = tex_order[i]
		local is_ui = old:sub(1, 3) == "ui_"
		if not frame_used[old] and not CHROME[old] and (include_ui or not is_ui) then
			gui.delete_texture(old); textures[old] = nil; table.remove(tex_order, i)
			bytes_total = bytes_total - (tex_bytes[old] or 0); tex_bytes[old] = nil
		else
			i = i + 1
		end
	end
end
M.texture_count = function() return #tex_order end
M.texture_bytes = function() return bytes_total end
-- free the oldest textures this screen doesn't use until a new one of this size fits the budget
local function evict_bytes(need)
	local i = 1
	while bytes_total + need > BUDGET and i <= #tex_order do
		local old = tex_order[i]
		if not frame_used[old] and not CHROME[old] then
			gui.delete_texture(old); textures[old] = nil; table.remove(tex_order, i)
			bytes_total = bytes_total - (tex_bytes[old] or 0); tex_bytes[old] = nil
		else
			i = i + 1
		end
	end
end
function M.texture(id, path)
	frame_used[id] = true
	if textures[id] then return id end
	local ok, data = pcall(sys.load_resource, path)
	if not ok or not data then return nil end
	local img = image.load(data, { premultiply_alpha = true })
	if not img then return nil end
	evict(SOFT_CAP, false)
	evict(HARD_CAP - 1, true)
	local need = (img.width or 0) * (img.height or 0) * 4
	evict_bytes(need)
	local made = gui.new_texture(id, img.width, img.height, img.type, img.buffer, false)
	if not made then
		-- full anyway: free everything this screen doesn't need and try once more
		evict(0, true)
		made = gui.new_texture(id, img.width, img.height, img.type, img.buffer, false)
		if not made then return nil end
	end
	textures[id] = true
	tex_dims[id] = { img.width, img.height }
	table.insert(tex_order, id)
	tex_bytes[id] = need; bytes_total = bytes_total + need
	return id
end
local function ui_tex(name) return M.texture("ui_" .. name, "/assets/ui/" .. name .. ".png") end
M.ui_tex = ui_tex
function M.bg_tex(name) return M.texture("bg_" .. name, "/assets/ui/" .. name .. ".jpg") end
function M.portrait_tex(p) return M.texture("pt_" .. p, "/assets/portraits/" .. p .. ".jpg") end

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

local SLICE = { card = 24, card_edge = 24, btn = 24, pill = 30, outline = 24, bar = 7 }
function M.panel(kind, x, y, w, h, color)
	local n = M.box(x, y, w, h, color)
	local t = ui_tex(kind)
	if t then
		gui.set_texture(n, t)
		local s = SLICE[kind] or 24
		s = math.min(s, math.floor(math.min(w, h) / 2))
		gui.set_slice9(n, vmath.vector4(s, s, s, s))
	end
	return n
end
function M.card(x, y, w, h, color) return M.panel("card", x, y, w, h, color or M.COL.card) end

function M.icon(name, cx, cy, size, color)
	local n = M.box(cx - size / 2, cy - size / 2, size, size, color or M.COL.gold)
	local t = ui_tex("ic_" .. name)
	if t then gui.set_texture(n, t) else gui.set_color(n, M.COL.clear) end
	return n
end

-- the app background: a navy gradient, oversized so tall or short phones are covered
function M.background(name, dim)
	local n = M.img(M.bg_tex(name or "bg_app"), -120, -213, 960, 1706)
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
	-- fit: one line, shrunk (never below 60%) to sit inside its plaque
	if opts.fit then
		local sw = M.str_w(font, str)
		local sc = sw > w and math.max(0.6, w / sw) or 1
		local pivot, px = gui.PIVOT_NW, x
		if opts.align == "center" then pivot, px = gui.PIVOT_N, x + w / 2
		elseif opts.align == "right" then pivot, px = gui.PIVOT_NE, x + w end
		local n = gui.new_text_node(vmath.vector3(px, Y(y + (1 - sc) * M.line_h(font) * 0.4), 0), str)
		gui.set_font(n, font.name)
		gui.set_pivot(n, pivot)
		gui.set_scale(n, vmath.vector3(sc, sc, 1))
		gui.set_color(n, opts.color or M.COL.text)
		gui.set_shadow(n, opts.shadow ~= false and vmath.vector4(0, 0, 0, 0.85) or vmath.vector4(0, 0, 0, 0))
		gui.set_outline(n, vmath.vector4(0, 0, 0, 0))
		gui.set_line_break(n, false)
		track(n, opts.parent)
		return n, M.line_h(font)
	end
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
	opts.color = opts.color or M.COL.dim
	opts.shadow = false
	return M.text(str, x, y, w, opts)
end

------------------------------------------------------------------------------
-- buttons
------------------------------------------------------------------------------
local STYLE = {
	primary = { "btn", "primary" }, secondary = { "btn", "card3" }, gold = { "btn", "gold" },
	danger = { "btn", "bad" }, good = { "btn", "good" }, card = { "card", "card2" }, outline = { "outline", "line" },
}
function M.button(label, x, y, w, h, cb, opts)
	opts = opts or {}
	local enabled = opts.enabled ~= false
	local style = opts.style or "primary"
	local b
	if style == "ghost" then
		b = M.box(x, y, w, h, vmath.vector4(1, 1, 1, 0.001))
	else
		local st = STYLE[style] or STYLE.primary
		local tint = opts.tint or M.COL[st[2]]
		if opts.selected then tint = M.COL.btn_sel end
		if not enabled then tint = M.COL.btn_off end
		b = M.panel(st[1], x, y, w, h, tint)
	end
	local font = opts.font or M.FONT.bold
	local dark = (style == "gold" or opts.selected) and enabled
	local tcol = opts.text_color or (dark and M.COL.bg or M.COL.text)
	if not enabled then tcol = vmath.vector4(0.55, 0.58, 0.64, 1) end
	local tx, tw = x + 14, w - 28
	if opts.icon then
		M.icon(opts.icon, x + 30, y + h / 2, 30, enabled and (opts.icon_color or tcol) or M.COL.faint)
		tx, tw = x + 54, w - 64
	end
	if label ~= "" then
		local th = M.text_height(label, tw, font)
		M.text(label, tx, y + (h - th) / 2 + 1, tw, { align = opts.align or (opts.icon and "left" or "center"), font = font,
			color = tcol, shadow = false })
	end
	table.insert(buttons, { node = b, cb = cb, enabled = enabled, label = (label ~= "" and label) or opts.name or "", clip = cur_clip and cur_clip.clip })
	return b
end

-- a tappable area with no look of its own (cards, rows)
function M.hit(x, y, w, h, cb, name)
	local b = M.box(x, y, w, h, vmath.vector4(1, 1, 1, 0.001))
	table.insert(buttons, { node = b, cb = cb, enabled = true, label = name or "", clip = cur_clip and cur_clip.clip })
	return b
end

function M.bar(x, y, w, h, v, max, color, label)
	M.panel("bar", x, y, w, h, vmath.vector4(0.04, 0.06, 0.1, 0.9))
	local f = math.max(0, math.min(1, v / math.max(1e-9, max)))
	if f > 0 then M.panel("bar", x, y, math.max(14, w * f), h, color) end
	if label then M.text(label, x + 12, y + (h - M.line_h(M.FONT.tiny)) / 2 + 1, w - 24, { font = M.FONT.tiny }) end
end

local PCOL = { {0.36,0.5,0.85}, {0.25,0.66,0.6}, {0.8,0.5,0.3}, {0.62,0.42,0.8}, {0.75,0.38,0.45}, {0.4,0.6,0.35}, {0.55,0.55,0.6} }
local function initials(name)
	local a, b = (name or "?"):match("^(%S)%S*%s+(%S)")
	if a then return (a .. b):upper() end
	return (name or "?"):sub(1, 1):upper()
end
-- a headshot; until the portrait art lands, a coloured tile with initials
function M.portrait(p, x, y, size, opts)
	opts = opts or {}
	local t = p and M.portrait_tex(p)
	if t then
		local n = M.img(t, x, y, size, size, opts.tint)
		return n
	end
	local h = 0
	for c in (opts.name or p or "?"):gmatch(".") do h = (h * 31 + c:byte()) % 9973 end
	local c = PCOL[h % #PCOL + 1]
	local n = M.panel("card", x, y, size, size, vmath.vector4(c[1], c[2], c[3], 1))
	local f = size >= 90 and M.FONT.head or M.FONT.bold
	M.text(initials(opts.name or p), x, y + size / 2 - M.line_h(f) / 2 + 2, size, { font = f, align = "center", fit = true })
	return n
end

------------------------------------------------------------------------------
-- input
------------------------------------------------------------------------------
local pressed, drag
local DRAG_START = 7
function M.on_input(action)
	if action.pressed then
		pressed, drag = nil, nil
		local caught = false
		-- under a pop-up, only the pop-up's own regions scroll
		for i, r in ipairs(M.regions) do
			if i >= (M.modal_from or 1) and r.pan and gui.pick_node(r.clip, action.x, action.y) then
				if math.abs(r.st.velx) + math.abs(r.st.vely) > 80 then caught = true end
				r.st.velx, r.st.vely = 0, 0
				drag = { r = r, x0 = action.x, y0 = action.y, ox0 = r.st.offx, oy0 = r.st.offy, moving = false, samples = { { now(), action.x, action.y } } }
				dragging_region = r
			elseif i >= (M.modal_from or 1) and not r.pan and r.st.max > 0 and gui.pick_node(r.clip, action.x, action.y) then
				-- a touch on a gliding list stops it, and is not a tap
				if math.abs(r.st.vel) > 60 then caught = true end
				r.st.vel = 0
				drag = { r = r, y0 = action.y, off0 = r.st.off, moving = false, samples = { { now(), action.y } } }
				dragging_region = r
			end
		end
		if caught then drag.moving = true; return true end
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
		dragging_region = nil
		if d and d.moving and d.r.pan then
			local smp = d.samples
			local t1, x1, y1 = now(), action.x, action.y
			local t0, x0, y0 = t1, x1, y1
			for i = #smp, 1, -1 do
				t0, x0, y0 = smp[i][1], smp[i][2], smp[i][3]
				if t1 - t0 > 0.09 then break end
			end
			local vx, vy = 0, 0
			if (t1 - t0) > 0.005 and t1 - smp[#smp][1] <= 0.16 then
				vx = -(x1 - x0) / (t1 - t0) * 1.1; vy = (y1 - y0) / (t1 - t0) * 1.1
			end
			d.r.st.velx = math.max(-5000, math.min(5000, vx)); d.r.st.vely = math.max(-5000, math.min(5000, vy))
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
			pressed = nil
			return true
		end
		if d and d.moving then
			-- fling: the finger's speed over its last ~90 ms carries on
			local smp = d.samples
			local t1, y1 = now(), action.y
			local t0, y0 = t1, y1
			for i = #smp, 1, -1 do
				t0, y0 = smp[i][1], smp[i][2]
				if t1 - t0 > 0.09 then break end
			end
			local v = (t1 - t0) > 0.005 and (y1 - y0) / (t1 - t0) * 1.15 or 0
			if t1 - smp[#smp][1] > 0.16 then v = 0 end      -- held still before letting go
			d.r.st.vel = math.max(-6000, math.min(6000, v))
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
	elseif drag and drag.r.pan and action.x then
		local dx, dy = action.x - drag.x0, action.y - drag.y0
		if not drag.moving and (dx * dx + dy * dy) > DRAG_START * DRAG_START * 2 then
			drag.moving = true
			drag.x0, drag.y0 = action.x, action.y
			drag.ox0, drag.oy0 = drag.r.st.offx, drag.r.st.offy
			dx, dy = 0, 0
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
		end
		if drag.moving then
			local smp = drag.samples
			table.insert(smp, { now(), action.x, action.y })
			if #smp > 12 then table.remove(smp, 1) end
			local st = drag.r.st
			local x, y = drag.ox0 - dx, drag.oy0 + dy
			-- past the map's edges it stretches with resistance
			if x < st.minx then x = st.minx + (x - st.minx) * STRETCH elseif x > st.maxx then x = st.maxx + (x - st.maxx) * STRETCH end
			if y < st.miny then y = st.miny + (y - st.miny) * STRETCH elseif y > st.maxy then y = st.maxy + (y - st.maxy) * STRETCH end
			set_pan(drag.r, x, y)
		end
		return true
	elseif drag and action.y then
		-- finger moving: past a small threshold it's a scroll, not a tap
		local dy = action.y - drag.y0
		if not drag.moving and math.abs(dy) > DRAG_START then
			drag.moving = true
			drag.y0 = action.y - (dy > 0 and DRAG_START or -DRAG_START)   -- no jump when the drag kicks in
			dy = action.y - drag.y0
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
		end
		if drag.moving then
			local smp = drag.samples
			table.insert(smp, { now(), action.y })
			if #smp > 12 then table.remove(smp, 1) end
			local r = drag.r
			local off = drag.off0 + dy
			-- past either end the list stretches with resistance
			if off < 0 then off = off * STRETCH elseif off > r.st.max then off = r.st.max + (off - r.st.max) * STRETCH end
			r.st.bar_a = 1
			set_off(r, off, true)
		end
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
