-- A headless stand-in for Defold's gui/vmath/sys APIs, so screens can be built, tapped and
-- dumped to JSON for tests/render.py to draw. Enforces the 128-texture GUI limit.
local G = { dir = ".", nodes = {}, textures = {}, ntex = 0, dims = {} }
local NODE = 0

vmath = {}
local V = {}
V.__index = V
V.__add = function(a, b) return vmath.vector3(a.x + b.x, a.y + b.y, (a.z or 0) + (b.z or 0)) end
V.__sub = function(a, b) return vmath.vector3(a.x - b.x, a.y - b.y, (a.z or 0) - (b.z or 0)) end
function vmath.vector3(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, V) end
function vmath.vector4(x, y, z, w) return setmetatable({ x = x or 0, y = y or 0, z = z or 0, w = w or 0 }, V) end

local function new(kind, pos, extra)
	NODE = NODE + 1
	local n = { id = NODE, kind = kind, pos = vmath.vector3(pos.x, pos.y, 0), color = vmath.vector4(1, 1, 1, 1), scale = vmath.vector3(1, 1, 1),
		children = {}, pivot = "center", alive = true }
	for k, v in pairs(extra or {}) do n[k] = v end
	G.nodes[n.id] = n
	return n
end
local function world(n)
	local x, y = n.pos.x, n.pos.y
	local p = n.parent
	while p do x = x + p.pos.x; y = y + p.pos.y; p = p.parent end
	return x, y
end
G.world = world

gui = {
	PIVOT_CENTER = "center", PIVOT_NW = "nw", PIVOT_N = "n", PIVOT_NE = "ne", PIVOT_W = "w", PIVOT_E = "e",
	EASING_OUTQUAD = 0, EASING_INQUAD = 0, EASING_OUTBACK = 0, EASING_OUTELASTIC = 0, CLIPPING_MODE_STENCIL = 1,
	KEYBOARD_TYPE_DEFAULT = 0,
}
function gui.new_box_node(pos, size) return new("box", pos, { size = { x = size.x, y = size.y } }) end
function gui.new_text_node(pos, text) return new("text", pos, { text = text, size = { x = 0, y = 0 } }) end
function gui.set_color(n, c) n.color = vmath.vector4(c.x, c.y, c.z, c.w) end
function gui.get_color(n) return n.color end
function gui.set_position(n, p) n.pos = vmath.vector3(p.x, p.y, p.z) end
function gui.set_enabled(n, on) n.off = not on end
function gui.is_enabled(n) return not n.off end
function gui.get_position(n) return vmath.vector3(n.pos.x, n.pos.y, 0) end
function gui.set_size(n, s) n.size = { x = s.x, y = s.y } end
function gui.set_scale(n, s) n.scale = vmath.vector3(s.x, s.y, 1) end
function gui.set_pivot(n, p) n.pivot = p end
function gui.set_font(n, f) n.font = f end
function gui.set_shadow() end
function gui.set_outline() end
function gui.set_line_break() end
function gui.set_texture(n, t)
	assert(G.textures[t], "texture not loaded: " .. tostring(t))
	n.texture = t
end
function gui.set_slice9(n, v) n.slice = { v.x, v.y, v.z, v.w } end
function gui.set_clipping_mode(n, m) n.clip = true end
function gui.set_clipping_visible() end
function gui.set_parent(n, p, keep)
	if n.parent then
		for i, c in ipairs(n.parent.children) do if c == n then table.remove(n.parent.children, i) break end end
	end
	if keep and p then
		local px, py = world(p)
		local nx, ny = world(n)
		n.parent = p
		n.pos = vmath.vector3(nx - px, ny - py, 0)
	else
		n.parent = p
	end
	if p then table.insert(p.children, n) end
end
function gui.delete_node(n)
	if not n.alive then return end
	n.alive = false
	for _, c in ipairs(n.children) do gui.delete_node(c) end
	if n.parent then for i, c in ipairs(n.parent.children) do if c == n then table.remove(n.parent.children, i) break end end end
	G.nodes[n.id] = nil
end
function gui.animate(n, prop, to, ease, dur, delay, done)
	-- jump straight to the end (alpha fades and deletions included)
	if prop == "scale" or prop == "position" then return end
	if done then done(nil, n) end
end
function gui.cancel_animations() end
function gui.cancel_animation() end
-- a real hit test when G.strict_pick is on (box size around its pivot, world position, no scale)
function gui.pick_node(n, x, y)
	if not G.strict_pick then return true end
	if not n.alive or not n.size then return false end
	local q = n
	while q do if q.off then return false end q = q.parent end
	x, y = x * (G.pick_kx or 1), y * (G.pick_ky or 1)    -- action coords are stretched per axis; the GUI isn't
	local wx, wy = world(n)
	local w, h = n.size.x, n.size.y
	local px = (n.pivot == "nw" or n.pivot == "w") and 0 or (n.pivot == "ne" or n.pivot == "e") and -w or -w / 2
	local py = (n.pivot == "nw" or n.pivot == "n" or n.pivot == "ne") and -h or -h / 2
	return x >= wx + px and x <= wx + px + w and y >= wy + py and y <= wy + py + h
end
function gui.new_texture(id, w, h, typ, buf)
	if G.textures[id] then return false end
	if G.ntex >= 128 then return false end
	G.textures[id] = { w = w, h = h }
	G.tex_paths[id] = buf
	G.ntex = G.ntex + 1
	return true
end
function gui.delete_texture(id) if G.textures[id] then G.textures[id] = nil; G.ntex = G.ntex - 1 end end
function gui.show_keyboard() end
function gui.hide_keyboard() end

image = {}
local function be(s, i, n) local v = 0; for k = 0, n - 1 do v = v * 256 + s:byte(i + k) end return v end
local function dims(path)
	local f = io.open(G.dir .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close()
	if s:sub(2, 4) == "PNG" then return be(s, 17, 4), be(s, 21, 4) end
	local i = 3
	while i < #s do
		if s:byte(i) ~= 0xFF then return nil end
		local m = s:byte(i + 1)
		local len = be(s, i + 2, 2)
		if m >= 0xC0 and m <= 0xC3 then return be(s, i + 7, 2), be(s, i + 5, 2) end
		i = i + 2 + len
	end
end
function image.load(data)
	-- data is the path (see sys.load_resource below)
	local w, h = dims(data)
	if not w then return nil end
	return { width = w, height = h, type = "rgba", buffer = data }
end

local saves = {}
sys = {}
function sys.get_save_file(a, b) return a .. "/" .. b end
function sys.save(f, t) saves[f] = t; return true end
function sys.load(f) return saves[f] or {} end
function sys.load_resource(path)
	local f = io.open(G.dir .. path, "rb")
	if not f then return nil end
	f:close()
	G.missing = G.missing or {}
	return path
end
msg = { post = function() end }
window = { set_listener = function() end, get_size = function() return 720, 1280 end }
sound = { set_group_gain = function() end }
function hash(s) return s end
socket = { gettime = os.clock }

-- dump the visible node tree in draw order
local function esc(s) return (s or ""):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") end
function G.dump(path, root)
	local out = {}
	local function walk(n, clip)
		if not n.alive or n.off then return end
		local x, y = world(n)
		local myclip = clip
		if n.clip then
			local w, h = n.size.x, n.size.y
			myclip = { x - w / 2, y - h / 2, x + w / 2, y + h / 2 }
			-- a stencil inside a stencil shows only where both do, as on the device
			if clip then myclip = { math.max(myclip[1], clip[1]), math.max(myclip[2], clip[2]), math.min(myclip[3], clip[3]), math.min(myclip[4], clip[4]) } end
		end
		if not n.clip and (n.color.w or 1) > 0.002 then
			table.insert(out, string.format('{"k":"%s","x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f,"c":[%.3f,%.3f,%.3f,%.3f],"t":"%s","f":"%s","p":"%s","s":%.3f,"tex":"%s","sl":%s,"clip":%s}',
				n.kind, x, y, n.size.x or 0, n.size.y or 0, n.color.x, n.color.y, n.color.z, n.color.w or 1, esc(n.text), n.font or "", n.pivot,
				n.scale.x, n.texture and G.tex_paths[n.texture] or "", n.slice and ("[" .. table.concat(n.slice, ",") .. "]") or "null",
				myclip and string.format("[%.1f,%.1f,%.1f,%.1f]", myclip[1], myclip[2], myclip[3], myclip[4]) or "null"))
		end
		for _, c in ipairs(n.children) do walk(c, myclip) end
	end
	walk(root, nil)
	local f = io.open(path, "w")
	f:write("[\n" .. table.concat(out, ",\n") .. "\n]\n")
	f:close()
end
G.tex_paths = {}
return G
