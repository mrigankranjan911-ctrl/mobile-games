-- Tiny immediate-ish GUI toolkit on top of Defold dynamic GUI nodes.
-- Coordinates: x from left, y from TOP (converted internally). Virtual screen 720x1280.
local M = {}

M.W, M.H = 720, 1280
M.COL = {
	bg = vmath.vector4(0.11, 0.09, 0.08, 1),
	panel = vmath.vector4(0.2, 0.16, 0.13, 1),
	panel2 = vmath.vector4(0.27, 0.21, 0.16, 1),
	gold = vmath.vector4(0.88, 0.7, 0.32, 1),
	text = vmath.vector4(0.96, 0.91, 0.8, 1),
	dim = vmath.vector4(0.65, 0.6, 0.52, 1),
	good = vmath.vector4(0.45, 0.78, 0.42, 1),
	bad = vmath.vector4(0.86, 0.36, 0.3, 1),
	love = vmath.vector4(0.9, 0.45, 0.6, 1),
	coin = vmath.vector4(0.95, 0.8, 0.3, 1),
	info = vmath.vector4(0.75, 0.8, 0.9, 1),
	btn = vmath.vector4(0.36, 0.25, 0.16, 1),
	btn_off = vmath.vector4(0.22, 0.19, 0.17, 1),
	shade = vmath.vector4(0, 0, 0, 0.7),
}

M.FONT = {
	body = { name = "body", size = 26 },
	small = { name = "small", size = 21 },
	title = { name = "title", size = 46 },
}
local ADV = 0.602   -- monospace advance (Vera Mono)
local LINE = 1.2

local nodes = {}
local buttons = {}
M.root = nil

local function Y(y) return M.H - y end

function M.init()
	M.root = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(1, 1, 0))
	gui.set_color(M.root, vmath.vector4(0, 0, 0, 0))
end

function M.clear()
	for i = #nodes, 1, -1 do gui.delete_node(nodes[i]) end
	nodes = {}
	buttons = {}
end

local function track(n, parent)
	gui.set_parent(n, parent or M.root)
	table.insert(nodes, n)
	return n
end

-- box with TOP-LEFT anchor at (x,y)
function M.box(x, y, w, h, color, parent)
	local n = gui.new_box_node(vmath.vector3(x + w / 2, Y(y + h / 2), 0), vmath.vector3(w, h, 0))
	gui.set_color(n, color or M.COL.panel)
	return track(n, parent)
end

function M.circle(cx, cy, d, color, parent)
	local n = gui.new_pie_node(vmath.vector3(cx, Y(cy), 0), vmath.vector3(d, d, 0))
	gui.set_perimeter_vertices(n, 40)
	gui.set_color(n, color)
	return track(n, parent)
end

-- word wrap for monospace font; returns string, line count
function M.wrap(str, width, font)
	font = font or M.FONT.body
	local maxc = math.max(4, math.floor(width / (font.size * ADV)))
	local out = {}
	for para in (str .. "\n"):gmatch("(.-)\n") do
		local line = ""
		if para == "" then table.insert(out, "") end
		for word in para:gmatch("%S+") do
			if #line == 0 then line = word
			elseif #line + 1 + #word <= maxc then line = line .. " " .. word
			else table.insert(out, line); line = word end
			while #line > maxc do table.insert(out, line:sub(1, maxc)); line = line:sub(maxc + 1) end
		end
		if #line > 0 then table.insert(out, line) end
	end
	return table.concat(out, "\n"), #out
end

function M.line_h(font) return (font or M.FONT.body).size * LINE end

-- text with top-left anchor; align "left" | "center" | "right"; returns node, height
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
	gui.set_line_break(n, false)
	track(n, opts.parent)
	return n, lines * M.line_h(font)
end

function M.text_height(str, w, font)
	local _, lines = M.wrap(str, w, font)
	return lines * M.line_h(font)
end

-- button: top-left x,y
function M.button(label, x, y, w, h, cb, opts)
	opts = opts or {}
	local enabled = opts.enabled ~= false
	local col = enabled and (opts.color or M.COL.btn) or M.COL.btn_off
	local edge = M.box(x - 2, y - 2, w + 4, h + 4, enabled and (opts.edge or M.COL.gold) or M.COL.panel, opts.parent)
	local b = M.box(x, y, w, h, col, opts.parent)
	local font = opts.font or M.FONT.body
	local lh = M.text_height(label, w - 16, font)
	local t = M.text(label, x + 8, y + (h - lh) / 2 + 2, w - 16,
		{ align = opts.align or "center", font = font, color = enabled and (opts.text_color or M.COL.text) or M.COL.dim, parent = opts.parent })
	table.insert(buttons, { node = edge, inner = b, text = t, cb = cb, enabled = enabled })
	return b
end

function M.bar(x, y, w, h, v, max, color, label)
	M.box(x, y, w, h, vmath.vector4(0.08, 0.07, 0.06, 1))
	local f = math.max(0, math.min(1, v / math.max(1, max)))
	if f > 0 then
		local dark = vmath.vector4(color.x * 0.55, color.y * 0.55, color.z * 0.55, 1)
		M.box(x + 2, y + 2, (w - 4) * f, h - 4, dark)
	end
	if label then
		M.text(label, x + 8, y + (h - M.line_h(M.FONT.small)) / 2 + 1, w - 16, { font = M.FONT.small })
	end
end

------------------------------------------------------------------------------
-- input
------------------------------------------------------------------------------
local pressed
function M.on_input(action)
	if action.pressed then
		pressed = nil
		for i = #buttons, 1, -1 do
			local b = buttons[i]
			if gui.pick_node(b.node, action.x, action.y) then
				pressed = b
				if b.enabled then
					gui.animate(b.node, "scale", vmath.vector3(0.94, 0.9, 1), gui.EASING_OUTQUAD, 0.06)
					gui.animate(b.inner, "scale", vmath.vector3(0.94, 0.9, 1), gui.EASING_OUTQUAD, 0.06)
				end
				break
			end
		end
	elseif action.released and pressed then
		local b = pressed
		pressed = nil
		if gui.pick_node(b.node, action.x, action.y) then
			if b.enabled and b.cb then
				M.sfx("tap")
				b.cb()
			else
				M.sfx("deny")
			end
		end
		-- node may be gone after the callback rebuilt the screen; guard with pcall
		pcall(function()
			gui.animate(b.node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.15)
			gui.animate(b.inner, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.15)
		end)
	end
end

------------------------------------------------------------------------------
-- feel: sound, shake, bursts, pop-in
------------------------------------------------------------------------------
M.settings = { sfx = true, music = true }
function M.sfx(name)
	if M.settings.sfx then msg.post("main:/audio#" .. name, "play_sound") end
end

function M.shake(strength)
	strength = strength or 12
	gui.cancel_animations(M.root, "position")
	gui.set_position(M.root, vmath.vector3(strength, 0, 0))
	gui.animate(M.root, "position", vmath.vector3(0, 0, 0), gui.EASING_OUTELASTIC, 0.45)
end

function M.burst(cx, cy, color, count)
	for _ = 1, count or 24 do
		local s = math.random(8, 16)
		local n = gui.new_box_node(vmath.vector3(cx, Y(cy), 0), vmath.vector3(s, s, 0))
		gui.set_color(n, color)
		gui.set_parent(n, M.root)
		local a = math.random() * math.pi * 2
		local d = math.random(120, 320)
		local to = vmath.vector3(cx + math.cos(a) * d, Y(cy) + math.sin(a) * d, 0)
		gui.animate(n, "position", to, gui.EASING_OUTQUAD, 0.7)
		gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.7, 0, function() gui.delete_node(n) end)
		gui.animate(n, "euler.z", math.random(-360, 360), gui.EASING_LINEAR, 0.7)
	end
end

function M.pop(node)
	gui.set_scale(node, vmath.vector3(0.85, 0.85, 1))
	gui.animate(node, "scale", vmath.vector3(1, 1, 1), gui.EASING_OUTBACK, 0.25)
end

------------------------------------------------------------------------------
-- rough portraits (placeholder until painterly art is approved)
------------------------------------------------------------------------------
local D = require("game.data")
local RANK_BG = {
	vmath.vector4(0.3, 0.28, 0.25, 1), vmath.vector4(0.25, 0.32, 0.4, 1), vmath.vector4(0.35, 0.25, 0.4, 1),
	vmath.vector4(0.45, 0.3, 0.18, 1), vmath.vector4(0.55, 0.42, 0.15, 1),
}
local EYES = { vmath.vector4(0.25, 0.18, 0.1, 1), vmath.vector4(0.2, 0.4, 0.65, 1), vmath.vector4(0.3, 0.5, 0.3, 1), vmath.vector4(0.5, 0.5, 0.55, 1) }

function M.portrait(look, race, sex, rank, cx, cy, d)
	local function c3(t) return vmath.vector4(t[1], t[2], t[3], 1) end
	M.circle(cx, cy, d, RANK_BG[rank or 1] or RANK_BG[1])
	local skin = c3(D.SKIN[race][look.skin] or D.SKIN[race][1])
	local hair = c3(D.HAIR[look.hair])
	local fw, fh = d * 0.5, d * 0.6
	-- hair back (long styles)
	if look.style >= 3 then M.box(cx - fw * 0.62, cy - fh * 0.45, fw * 1.24, fh * (look.style == 4 and 1.2 or 0.95), hair) end
	-- ears
	if race == "elf" or race == "fae" then
		local e1 = M.box(cx - fw * 0.66, cy - fh * 0.25, fw * 0.22, fh * 0.42, skin); gui.set_euler(e1, vmath.vector3(0, 0, -25))
		local e2 = M.box(cx + fw * 0.44, cy - fh * 0.25, fw * 0.22, fh * 0.42, skin); gui.set_euler(e2, vmath.vector3(0, 0, 25))
	end
	local face = gui.new_pie_node(vmath.vector3(cx, Y(cy), 0), vmath.vector3(fw, fh, 0))
	gui.set_color(face, skin); gui.set_perimeter_vertices(face, 32); track(face)
	-- hair top
	local top = gui.new_pie_node(vmath.vector3(cx, Y(cy - fh * 0.18), 0), vmath.vector3(fw * 1.08, fh * 0.75, 0))
	gui.set_fill_angle(top, 180); gui.set_color(top, hair); gui.set_perimeter_vertices(top, 24); track(top)
	-- eyes
	local ew = fw * 0.14
	M.box(cx - fw * 0.22 - ew / 2, cy + fh * 0.02, ew, ew, EYES[look.eyes] or EYES[1])
	M.box(cx + fw * 0.22 - ew / 2, cy + fh * 0.02, ew, ew, EYES[look.eyes] or EYES[1])
	-- mouth
	M.box(cx - fw * 0.15, cy + fh * 0.27, fw * 0.3, fh * 0.04, vmath.vector4(0.5, 0.25, 0.22, 1))
	if race == "orc" then
		M.box(cx - fw * 0.2, cy + fh * 0.2, fw * 0.07, fh * 0.1, vmath.vector4(0.95, 0.92, 0.82, 1))
		M.box(cx + fw * 0.13, cy + fh * 0.2, fw * 0.07, fh * 0.1, vmath.vector4(0.95, 0.92, 0.82, 1))
	end
	if race == "dwarf" and sex == "m" then
		M.box(cx - fw * 0.36, cy + fh * 0.22, fw * 0.72, fh * 0.42, hair)
	end
	-- shoulders
	M.box(cx - fw * 0.75, cy + fh * 0.48, fw * 1.5, fh * 0.28, vmath.vector4(0.3, 0.2, 0.15, 1))
end

function M._buttons() return buttons end
function M._node_count() return #nodes end
return M
