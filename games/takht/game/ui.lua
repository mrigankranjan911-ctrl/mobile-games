-- GUI toolkit for Takht (from The Gentleman / Left on Read / Rainmaker): dynamic nodes, textures, proportional text wrap.
-- Coordinates: x from left, y from TOP. Virtual screen 720x1280.
local FM = require("game.fontmetrics")
local M = {}

M.W, M.H = 720, 1280
local function v4(r, g, b, a) return vmath.vector4(r, g, b, a or 1) end
-- "Rainmaker Dark": near-black surfaces, hairline edges, an electric violet-to-cyan accent, mint for money
local function hex(h, a) return v4(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a) end
M.COL = {
	bg = hex("0E0F1E"), card = hex("191A2C"), card2 = hex("20213A"), card3 = hex("30304E"),
	line = hex("6A5636"), hair = v4(0.93, 0.76, 0.42, 0.17),
	text = hex("F7EEDC"), dim = hex("C8BBA4"), faint = hex("8E836F"),
	gold = hex("E9B95A"), good = hex("86C89A"), bad = hex("F0604C"), warn = hex("F2A04C"),
	info = hex("7FA8E0"), love = hex("E8728A"), ember = hex("E07840"), violet = hex("B49AE0"),
	primary = hex("B03A28"), white = v4(1, 1, 1), shade = v4(0.02, 0.02, 0.06, 0.82), clear = v4(1, 1, 1, 0),
	btn_off = hex("171828"), btn_sel = hex("F0DDB0"), glass = hex("0C0D1A", 0.95), head_bg = hex("0E0F1E"),
}

M.FONT = {
	title = { name = "title", size = 46, m = "gloock" },
	head = { name = "head", size = 30, m = "gloock" },
	body = { name = "body", size = 26, m = "inter" },
	bold = { name = "bold", size = 26, m = "inter_semibold" },
	small = { name = "small", size = 22, m = "inter" },
	tiny = { name = "tiny", size = 19, m = "inter_medium" },
	num = { name = "num", size = 24, m = "gloock" },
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
local clip_stack = {}
-- inside a scroll region new nodes hang off its moving content node (keeping their screen position)
local cur_parent, cur_clip

function M.clear()
	for i = #nodes, 1, -1 do gui.delete_node(nodes[i]) end
	nodes = {}
	buttons = {}
	frame_used = {}
	cur_parent, cur_clip = nil, nil
	clip_stack = {}
	group = nil
	M.regions = {}
	M.modal_from = 1
	M.swipers = {}
end
-- a drag area (the swipe card): on_move(dx, dy) while the finger moves, on_release(dx, dy) when it lifts
M.swipers = {}
function M.swiper(x, y, w, h, on_move, on_release)
	local n = M.box(x, y, w, h, vmath.vector4(1, 1, 1, 0.001))
	table.insert(M.swipers, { node = n, move = on_move, release = on_release })
	return n
end
-- everything drawn between group_begin and group_end hangs off one node, so it can slide as one
function M.group_begin()
	local g = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(1, 1, 0))
	gui.set_color(g, M.COL.clear)
	gui.set_parent(g, M.root)
	table.insert(nodes, g)
	group = g
	return g
end
function M.group_end() group = nil end

local group   -- a sheet being drawn: its nodes move together
local function track(n, parent)
	if parent then gui.set_parent(n, parent)
	elseif cur_parent then
		-- remember where each row part sits on the page, so scroll_end can hide other pages' rows
		if cur_clip and cur_clip.all and cur_parent == cur_clip.content and not cur_clip.seen[n] then
			local ly = M.H - gui.get_position(n).y - cur_clip.y
			table.insert(cur_clip.all, { n, ly, ly, center = true })
		end
		gui.set_parent(n, cur_parent, true)
	elseif group then gui.set_parent(n, group, true)
	else gui.set_parent(n, M.root) end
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

function M.scroll_begin(id, x, y, w, h, opts)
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
	local r = { id = id, clip = clip, content = content, base = base, st = st, x = x, y = y, w = w, h = h,
		hard = {}, soft = {}, all = {}, seen = {}, opts = opts or {} }
	table.insert(M.regions, r)
	cur_parent, cur_clip = content, r
	-- Rows are attached keeping their on-screen place, so the content must sit at zero while they
	-- are drawn; the page offset is applied in scroll_end. (Offsetting it here cancelled out: every
	-- row was drawn unscrolled, so lists snapped back on each refresh and Next did nothing.)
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
	gui.set_color(r.bar, vmath.vector4(1, 1, 1, 0.12 + 0.45 * st.bar_a))
end

-- Lists are paged (0.4.0): when the rows don't fit, the region shows one page at a time, broken
-- between rows, with Previous / Next under it. No dragging, so nothing depends on the finger.
local BAR_H = 64
local function page_starts(r, content_h, vh)
	local starts = { 0 }
	local s = 0
	local guard = 0
	while s + vh < content_h - 2 and guard < 200 do
		guard = guard + 1
		local limit = s + vh
		local function first_cut(items)
			local best
			for _, it in ipairs(items) do
				if it[1] > s + 20 and it[1] <= limit and it[2] > limit + 1 then
					if not best or it[1] < best then best = it[1] end
				end
			end
			return best
		end
		local nxt = first_cut(r.hard) or first_cut(r.soft) or limit
		if nxt <= s + 40 then nxt = limit end
		-- keep a section heading with the card under it: a short line sitting just above the cut moves over too
		-- (only a standalone line: never one that sits inside a card or a row)
		local function inside_row(it)
			for _, c in ipairs(r.hard) do
				if c ~= it and c[1] <= it[1] + 1 and c[2] >= it[2] - 1 and c[2] - c[1] > it[2] - it[1] + 4 then return true end
			end
			return false
		end
		for _, list in ipairs({ r.hard, r.soft }) do
			for _, it in ipairs(list) do
				if it[2] <= nxt + 1 and it[2] >= nxt - 24 and it[2] - it[1] <= 40 and it[1] > s + 40 and it[1] < nxt and not inside_row(it) then nxt = it[1] end
			end
		end
		s = nxt
		table.insert(starts, s)
	end
	return starts
end
-- content_h: how tall the laid-out rows are
function M.scroll_end(content_h)
	local r = cur_clip
	cur_parent, cur_clip = nil, nil
	if not r then return end
	local st = r.st
	st.vel = 0
	if content_h <= r.h + 2 then
		st.max, st.off, st.pages, st.page = 0, 0, nil, 1
		gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y, r.base.z))
		return
	end
	local vh = r.h - BAR_H
	local starts = page_starts(r, content_h, vh)
	st.pages = starts
	st.page = math.max(1, math.min(#starts, st.page or 1))
	st.off = starts[st.page]
	st.max = 0                -- nothing to drag
	gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + st.off, r.base.z))
	-- rows from other pages are hidden and can't be tapped (no half rows peeking under the bar)
	local s0, e0 = starts[st.page], starts[st.page + 1] or math.huge
	local hidden = {}
	for _, it in ipairs(r.all) do
		local out
		if it.center then out = it[2] >= e0 or it[2] < s0
		else out = it[2] >= e0 - 0.5 or it[3] <= s0 + 1.5 end    -- a row the page cut allowed to overhang by a pixel stays on its page
		if out then gui.set_enabled(it[1], false); hidden[it[1]] = true end
	end
	for i = #buttons, 1, -1 do if hidden[buttons[i].node] then table.remove(buttons, i) end end
	-- the page bar covers the last strip of the region
	local by = r.y + r.h - BAR_H
	M.box(r.x, by, r.w, BAR_H + 2, r.opts.bg or M.COL.head_bg)
	M.box(r.x, by, r.w, 1, vmath.vector4(1, 1, 1, 0.07))
	M.hit(r.x, by, r.w, BAR_H + 2, function() end)      -- rows hidden under the bar can't be tapped
	local id = r.id
	local function go(d)
		local s2 = M.scrolls[id]
		s2.page = math.max(1, math.min(#starts, (s2.page or 1) + d))
		M.sfx("tap")
		if M.on_page then M.on_page() end
	end
	local bw = math.min(190, (r.w - 40) / 3)
	M.button("← Prev", r.x + 12, by + 6, bw, BAR_H - 14, function() go(-1) end, { style = "secondary", font = M.FONT.small, enabled = st.page > 1 })
	M.text("Page " .. st.page .. " of " .. #starts, r.x + 12 + bw, by + 20, r.w - 24 - bw * 2, { font = M.FONT.small, align = "center", color = M.COL.dim })
	M.button("Next →", r.x + r.w - 12 - bw, by + 6, bw, BAR_H - 14, function() go(1) end, { style = "secondary", font = M.FONT.small, enabled = st.page < #starts })
end
function M.scroll_reset(id) M.scrolls[id] = nil end

-- a free-scrolling page (profiles, her notes): drag it up and down, flick it, it keeps its place across refreshes.
-- Draw between vscroll_begin and vscroll_end at normal page coordinates, starting from the y it returns.
M.vscrolls = {}
local vs_cur
function M.vscroll_begin(id, x, y, w, h)
	local st = M.vscrolls[id] or { off = 0 }
	M.vscrolls[id] = st
	local clip = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(clip, vmath.vector4(1, 1, 1, 1))
	gui.set_clipping_mode(clip, gui.CLIPPING_MODE_STENCIL)
	gui.set_clipping_visible(clip, false)
	track(clip)
	local content = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(1, 1, 0))
	gui.set_color(content, M.COL.clear)
	gui.set_parent(content, clip, true)
	table.insert(nodes, content)
	vs_cur = { id = id, st = st, clip = clip, content = content, base = gui.get_position(content), x = x, y = y, w = w, h = h,
		prev = { cur_parent, cur_clip } }
	cur_parent, cur_clip = content, { clip = clip }
	return y
end
function M.vscroll_end(content_h)
	local r = vs_cur
	vs_cur = nil
	cur_parent, cur_clip = r.prev[1], r.prev[2]
	local st = r.st
	local max = math.max(0, content_h - r.h)
	st.off = math.max(0, math.min(max, st.off))
	local function place(off) gui.set_position(r.content, vmath.vector3(r.base.x, r.base.y + off, 0)) end
	place(st.off)
	-- a slim bar while there's more to see
	local bar
	if max > 0 then
		local bh = math.max(60, r.h * r.h / content_h)
		bar = M.box(r.x + r.w - 8, r.y, 5, bh, vmath.vector4(1, 1, 1, 0.22))
		local function bar_at(off)
			local f = math.max(0, math.min(1, off / max))
			gui.set_position(bar, vmath.vector3(r.x + r.w - 5.5, Y(r.y + (r.h - bh) * f + bh / 2), 0))
		end
		bar_at(st.off)
		r.bar_at = bar_at
	end
	local last_dy, last_t, vel = 0, 0, 0
	M.swiper(r.x, r.y, r.w, r.h, function(dx, dy)
		local now = socket.gettime()
		if now > last_t then vel = (dy - last_dy) / math.max(0.008, now - last_t) end
		last_dy, last_t = dy, now
		local off = st.off + dy
		if off < 0 then off = off * 0.35 elseif off > max then off = max + (off - max) * 0.35 end
		place(off)
		if r.bar_at then r.bar_at(off) end
	end, function(dx, dy)
		-- a flick keeps going for a moment
		local fling = (socket.gettime() - last_t < 0.08) and vel * 0.28 or 0
		st.off = math.max(0, math.min(max, st.off + dy + fling))
		last_dy, last_t, vel = 0, 0, 0
		pcall(gui.cancel_animation, r.content, "position")
		gui.animate(r.content, "position", vmath.vector3(r.base.x, r.base.y + st.off, 0), gui.EASING_OUTCUBIC, 0.35)
		if r.bar_at then r.bar_at(st.off) end
	end)
end
function M.vscroll_reset(id) M.vscrolls[id] = nil end

-- a clipped window: whatever is drawn until clip_end only shows inside (x, y, w, h). Used to crop photos.
function M.clip_begin(x, y, w, h)
	local clip = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(clip, vmath.vector4(1, 1, 1, 1))
	gui.set_clipping_mode(clip, gui.CLIPPING_MODE_STENCIL)
	gui.set_clipping_visible(clip, false)
	track(clip)
	table.insert(clip_stack, { cur_parent, cur_clip })
	cur_parent, cur_clip = clip, nil
	return clip
end
function M.clip_end()
	local prev = table.remove(clip_stack)
	if prev then cur_parent, cur_clip = prev[1], prev[2] else cur_parent, cur_clip = nil, nil end
end
-- an image scaled to cover (x, y, w, h) and cropped to it; returns the node
function M.cover(tex, x, y, w, h, color, zoom, fx, fy)
	local iw, ih = M.tex_dims(tex)
	-- the right shape already: no clipper (the phone's stencil only has room for so many on one page)
	if iw and (zoom or 1) == 1 and math.abs((w / h) / (iw / ih) - 1) < 0.03 then return M.img(tex, x, y, w, h, color) end
	local clip = M.clip_begin(x, y, w, h)
	local n
	if iw and ih then
		local sc = math.max(w / iw, h / ih) * (zoom or 1)
		local dw, dh = iw * sc, ih * sc
		local cx = x + w / 2 - (dw - w) * ((fx or 0.5) - 0.5)
		local cy = y + h / 2 - (dh - h) * ((fy or 0.4) - 0.5)
		n = M.img(tex, cx - dw / 2, cy - dh / 2, dw, dh, color)
	else
		n = M.img(tex, x, y, w, h, color)
	end
	M.clip_end()
	return n, clip
end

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

-- called every frame from main.gui_script: only the map glides. Lists are paged and never move
-- between renders (0.4.3: the old list glide/spring ran here every frame and undid each page).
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
		end
	end
end

------------------------------------------------------------------------------
-- textures (loaded on demand from bundled resources)
------------------------------------------------------------------------------
-- The GUI holds at most 128 textures (max_dynamic_textures in main.gui). Keep well under it:
-- drop the oldest textures the current screen isn't using, paintings first, then UI icons.
local SOFT_CAP, HARD_CAP = 60, 100
-- and a memory budget: a full-screen painting is 3.5 MB of texture, so count bytes as well as textures
local BUDGET = 72 * 1024 * 1024
local tex_bytes, bytes_total = {}, 0
local tex_dims = {}
function M.set_dims(id, w, h) tex_dims[id] = { w, h } end
function M.tex_dims(id) local d = tex_dims[id]; if d then return d[1], d[2] end end
local CHROME = { ui_bar = true, ui_card = true, ui_card_edge = true, ui_btn = true, ui_btn_grad = true, ui_hair = true, ui_sheet = true, ui_sheet_hair = true,
	ui_pmask = true, ui_pmask_circle = true, ui_tile_grad = true, ui_pill = true, ui_outline = true, ui_round = true, ui_circle = true, ui_ring = true, ui_glow = true }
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
local no_file = {}
function M.texture(id, path)
	frame_used[id] = true
	if textures[id] then return id end
	if no_file[path] then return nil end
	local ok, data = pcall(sys.load_resource, path)
	if not ok or not data then no_file[path] = true return nil end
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
function M.bg_tex(name) return M.texture("bg_" .. name, "/assets/scenes/" .. name .. ".jpg") end
function M.layer_tex(name) return M.texture("ly_" .. name, "/assets/scenes/" .. name .. ".png") end
-- small copies (assets/women_t, 480 px) for anything drawn small; the full photo only where it's drawn big
function M.man_tex(p) return M.texture("mn_" .. p, "/assets/men/" .. p .. ".jpg") end
function M.item_tex(p) return M.texture("it_" .. p, "/assets/items/" .. p .. ".jpg") end
function M.photo_tex(p) return M.texture("ph_" .. p, "/assets/women/" .. p .. ".jpg") end

------------------------------------------------------------------------------
-- primitives
------------------------------------------------------------------------------
function M.box(x, y, w, h, color, parent)
	local n = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(n, color or M.COL.white)
	if cur_clip and not parent and cur_clip.all then table.insert(cur_clip.all, { n, y - cur_clip.y, y - cur_clip.y + h }); cur_clip.seen[n] = true end
	return track(n, parent)
end

function M.img(tex, x, y, w, h, color)
	local n = M.box(x, y, w, h, color)
	if tex then gui.set_texture(n, tex) end
	return n
end

-- items drawn inside a paged region, so pages can break between rows instead of through them
local function note_item(kind, y, h)
	local r = cur_clip
	if not r or r.pan or not r.hard then return end
	table.insert(kind == "hard" and r.hard or r.soft, { y - r.y, y - r.y + h })
end
M.note_item = note_item
local HARD_KIND = { card = true, card_edge = true, btn = true, btn_grad = true, outline = true }
local SLICE = { card = 24, card_edge = 24, btn = 24, btn_grad = 24, pill = 30, outline = 24, hair = 24, bar = 7, sheet = 40 }
local function lum(c) return c and (0.3 * c.x + 0.59 * c.y + 0.11 * c.z) or 1 end
function M.panel(kind, x, y, w, h, color, opts)
	if HARD_KIND[kind] then note_item("hard", y, h) end
	local n = M.box(x, y, w, h, color)
	local t = ui_tex(kind)
	if t then
		gui.set_texture(n, t)
		local s = SLICE[kind] or 24
		s = math.min(s, math.floor(math.min(w, h) / 2))
		gui.set_slice9(n, vmath.vector4(s, s, s, s))
	end
	-- dark surfaces get a faint light edge, which is what makes them read as glass and not mud
	if (kind == "card" or kind == "sheet") and lum(color) < 0.25 and (not color or color.w > 0.5) and not (opts and opts.flat) then
		local e = M.box(x, y, w, h, M.COL.hair)
		local et = ui_tex(kind == "sheet" and "sheet_hair" or "hair")
		if et then
			gui.set_texture(e, et)
			local s = math.min(SLICE[kind] or 24, math.floor(math.min(w, h) / 2))
			gui.set_slice9(e, vmath.vector4(s, s, s, s))
		end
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
	local n = M.img(M.bg_tex(name or "bg"), -120, -213, 960, 1706)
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
		gui.set_shadow(n, opts.shadow == true and vmath.vector4(0, 0, 0, 0.85) or vmath.vector4(0, 0, 0, 0))
		gui.set_outline(n, vmath.vector4(0, 0, 0, 0))
		gui.set_line_break(n, false)
		track(n, opts.parent)
		note_item("soft", y, M.line_h(font))
		if cur_clip and cur_clip.all and not opts.parent then table.insert(cur_clip.all, { n, y - cur_clip.y, y - cur_clip.y + M.line_h(font) }); cur_clip.seen[n] = true end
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
	gui.set_shadow(n, opts.shadow == true and vmath.vector4(0, 0, 0, 0.85) or vmath.vector4(0, 0, 0, 0))
	gui.set_outline(n, vmath.vector4(0, 0, 0, 0))
	gui.set_line_break(n, false)
	track(n, opts.parent)
	note_item("soft", y, lines * M.line_h(font))
	if cur_clip and cur_clip.all and not opts.parent then table.insert(cur_clip.all, { n, y - cur_clip.y, y - cur_clip.y + lines * M.line_h(font) }); cur_clip.seen[n] = true end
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
	primary = { "btn_grad", "white" }, secondary = { "btn", "card3" }, gold = { "btn", "btn_sel" },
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
		local kind, tint = st[1], opts.tint or M.COL[st[2]]
		if kind == "btn_grad" and opts.tint then kind = "btn" end
		if opts.selected then kind, tint = "btn", M.COL.btn_sel end
		if not enabled then kind, tint = "btn", M.COL.btn_off end
		b = M.panel(kind, x, y, w, h, tint)
		if not enabled then
			local e = M.box(x, y, w, h, M.COL.hair)
			local et = ui_tex("hair")
			if et then gui.set_texture(e, et); local s = math.min(24, math.floor(math.min(w, h) / 2)); gui.set_slice9(e, vmath.vector4(s, s, s, s)) end
		end
	end
	local font = opts.font or M.FONT.bold
	local dark = (style == "gold" or style == "good" or opts.selected) and enabled
	local tcol = opts.text_color or (dark and M.COL.bg or M.COL.text)
	if not enabled then tcol = M.COL.faint end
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
	table.insert(buttons, { node = b, cb = cb, enabled = enabled, label = (label ~= "" and label) or opts.name or "", name = opts.name, clip = cur_clip and cur_clip.clip })
	return b
end

-- a tappable area with no look of its own (cards, rows)
function M.hit(x, y, w, h, cb, name)
	local b = M.box(x, y, w, h, vmath.vector4(1, 1, 1, 0.001))
	table.insert(buttons, { node = b, cb = cb, enabled = true, label = name or "", clip = cur_clip and cur_clip.clip })
	return b
end

function M.bar(x, y, w, h, v, max, color, label)
	M.panel("bar", x, y, w, h, vmath.vector4(1, 1, 1, 0.07))
	local f = math.max(0, math.min(1, v / math.max(1e-9, max)))
	if f > 0 then M.panel("bar", x, y, math.max(14, w * f), h, color) end
	if label then M.text(label, x + 12, y + (h - M.line_h(M.FONT.tiny)) / 2 + 1, w - 24, { font = M.FONT.tiny }) end
end

local PCOL = { {0.49,0.36,1.0}, {0.13,0.78,0.9}, {1.0,0.45,0.55}, {0.18,0.85,0.62}, {1.0,0.66,0.3}, {0.36,0.55,1.0}, {0.85,0.4,0.9} }
local function initials(name)
	local a, b = (name or "?"):match("^(%S)%S*%s+(%S)")
	if a then return (a .. b):upper() end
	return (name or "?"):sub(1, 1):upper()
end
-- a headshot with rounded corners (or a circle): a mask in the colour of whatever is behind it.
-- opts: name (for initials), tex (a texture id to use instead), circle, bg (colour behind), tint
function M.portrait(p, x, y, size, opts)
	opts = opts or {}
	local t = opts.tex or nil
	local n
	if t then
		n = M.img(t, x, y, size, size, opts.tint)
	else
		local h = 0
		for c in (opts.name or p or "?"):gmatch(".") do h = (h * 31 + c:byte()) % 9973 end
		local c = PCOL[h % #PCOL + 1]
		n = M.box(x, y, size, size, vmath.vector4(c[1], c[2], c[3], 1))
		local g = ui_tex("tile_grad")
		if g then gui.set_texture(n, g) end
		local f = size >= 90 and M.FONT.head or M.FONT.bold
		M.text(initials(opts.name or p), x, y + size / 2 - M.line_h(f) / 2 + 2, size, { font = f, align = "center", fit = true })
	end
	local m = M.box(x - 1, y - 1, size + 2, size + 2, opts.bg or M.COL.card)
	local mt = ui_tex(opts.circle and "pmask_circle" or "pmask")
	if mt then
		gui.set_texture(m, mt)
		if not opts.circle then local s = math.min(24, math.floor(size / 2)); gui.set_slice9(m, vmath.vector4(s, s, s, s)) end
	else gui.set_color(m, M.COL.clear) end
	return n
end

------------------------------------------------------------------------------
-- input
------------------------------------------------------------------------------
local pressed, drag
local DRAG_START = 7
-- Finger movement in GUI units, 1:1 with what's drawn. Defold stretches action.x/y to the project's
-- 720x1280 separately on each axis, but the GUI keeps its shape (fit), so on a tall phone a list moved
-- only ~80% as far as the finger. Scale action.x/y back by (window / project) / GUI scale per axis.
-- (Only differences of these are used, so the origin doesn't matter.)
local kx, ky = 1, 1
local function refresh_k()
	local ok, ww, wh = pcall(window.get_size)
	if not ok or not ww or ww <= 0 or not wh or wh <= 0 then kx, ky = 1, 1 return end
	local s = math.min(ww / M.W, wh / M.H)
	kx, ky = (ww / M.W) / s, (wh / M.H) / s
end
local function fx(action) return action.x * kx end
local function fy(action) return action.y * ky end
function M.on_input(action)
	if not action.x or not action.y then return false end
	if action.pressed then
		refresh_k()
		pressed, drag = nil, nil
		M.swiping = nil
		if not M.modal_open or not M.modal_open() then
			for _, sw in ipairs(M.swipers or {}) do
				if gui.pick_node(sw.node, action.x, action.y) then
					M.swiping = { sw = sw, x0 = fx(action), y0 = fy(action), dx = 0, dy = 0 }
				end
			end
		end
		local caught = false
		-- under a pop-up, only the pop-up's own regions scroll
		for i, r in ipairs(M.regions) do
			if i >= (M.modal_from or 1) and r.pan and gui.pick_node(r.clip, action.x, action.y) then
				if math.abs(r.st.velx) + math.abs(r.st.vely) > 80 then caught = true end
				r.st.velx, r.st.vely = 0, 0
				drag = { r = r, x0 = fx(action), y0 = fy(action), ox0 = r.st.offx, oy0 = r.st.offy, moving = false, samples = { { now(), fx(action), fy(action) } } }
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
	elseif action.released and M.swiping then
		local sw = M.swiping
		M.swiping = nil
		local dx, dy = fx(action) - sw.x0, fy(action) - sw.y0
		-- a tap on the card (no real movement) falls through to whatever button sits under the finger
		if math.abs(dx) < 12 and math.abs(dy) < 12 and pressed then
			local b = pressed
			pressed = nil
			if b.enabled and b.cb then M.sfx("tap"); b.cb() end
			return true
		end
		if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
		pressed = nil
		sw.sw.release(dx, dy)
		return true
	elseif M.swiping and action.x and not action.pressed then
		local sw = M.swiping
		sw.dx, sw.dy = fx(action) - sw.x0, fy(action) - sw.y0
		sw.sw.move(sw.dx, sw.dy)
		return true
	elseif action.released then
		local d = drag
		drag = nil
		dragging_region = nil
		if d and d.moving and d.r.pan then
			local smp = d.samples
			local t1, x1, y1 = now(), fx(action), fy(action)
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
			local t1, y1 = now(), fy(action)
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
		local dx, dy = fx(action) - drag.x0, fy(action) - drag.y0
		if not drag.moving and (dx * dx + dy * dy) > DRAG_START * DRAG_START * 2 then
			drag.moving = true
			drag.x0, drag.y0 = fx(action), fy(action)
			drag.ox0, drag.oy0 = drag.r.st.offx, drag.r.st.offy
			dx, dy = 0, 0
			if pressed then pcall(function() gui.animate(pressed.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.18) end) end
		end
		if drag.moving then
			local smp = drag.samples
			table.insert(smp, { now(), fx(action), fy(action) })
			if #smp > 12 then table.remove(smp, 1) end
			local st = drag.r.st
			local x, y = drag.ox0 - dx, drag.oy0 + dy
			-- past the map's edges it stretches with resistance
			if x < st.minx then x = st.minx + (x - st.minx) * STRETCH elseif x > st.maxx then x = st.maxx + (x - st.maxx) * STRETCH end
			if y < st.miny then y = st.miny + (y - st.miny) * STRETCH elseif y > st.maxy then y = st.maxy + (y - st.maxy) * STRETCH end
			set_pan(drag.r, x, y)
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
