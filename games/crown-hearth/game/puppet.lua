-- Cut-out puppets for the living map (art pack v9): painted bodies, arms, legs, wheels, oars and
-- sails, each turning about its own joint. The rigs come from tools/v9_rig.py (game/pp_rigs.lua);
-- the maths here matches that tool's preview, so what was tuned there is what plays here.
-- Every part lives in one atlas ("pp" in main.gui), so a street full of people draws in a batch or two.
local ui = require("game.ui")
local RIGS = require("game.pp_rigs")

local M = {}
M.RIGS = RIGS

local sin, cos, abs, rad = math.sin, math.cos, math.abs, math.rad
local POS = vmath.vector3()
local ROT = vmath.vector3()
local SCL = vmath.vector3(1, 1, 1)

local function part_node(parent, tex, w, h, tint)
	local n = ui.box(0, 0, w, h, vmath.vector4(tint, tint, tint * 1.04, 1), parent)
	gui.set_texture(n, "pp")
	gui.play_flipbook(n, tex)
	gui.set_size_mode(n, gui.SIZE_MODE_MANUAL)
	gui.set_size(n, vmath.vector3(w, h, 0))
	gui.set_inherit_alpha(n, true)
	return n
end

-- build a puppet: an empty root (moved, scaled and faded as one), its shadow, then its parts back to front
function M.new(name)
	local R = RIGS[name]
	assert(R, "no rig " .. tostring(name))
	local root = ui.box(-200, 0, 0, 0, vmath.vector4(1, 1, 1, 0))
	-- the root takes the atlas too (zero-sized, so nothing shows) to keep the batch unbroken
	gui.set_texture(root, "pp")
	gui.play_flipbook(root, "pp_shadow")
	gui.set_size_mode(root, gui.SIZE_MODE_MANUAL)
	gui.set_size(root, vmath.vector3(0, 0, 0))
	local p = { rig = R, root = root, nodes = {}, pose = {}, ph = math.random() * 6.28, dist = 0 }
	local sw = R.kind == "boat" and 0 or R.w * (R.kind == "walker" and 0.9 or 0.8)
	if sw > 0 then
		p.shadow = part_node(root, "pp_shadow", sw, math.max(4, math.min(sw * 0.22, 7)), 0)
		gui.set_color(p.shadow, vmath.vector4(0, 0, 0, 0.24))
		gui.set_position(p.shadow, vmath.vector3(0, 0, 0))
	end
	for i, q in ipairs(R.parts) do
		p.nodes[i] = part_node(root, q.tex, q.w, q.h, q.tint)
		p.pose[i] = { 0, 0, 0 }
	end
	return p
end

-- one animation channel: angle (degrees), lift, x stretch
local function channel(q, ph, t, dist)
	local A = q.anim
	if not A then return 0, 0, 1 end
	local k = A[1]
	if k == "swing" then return A[4] + A[2] * sin(ph + A[3]), 0, 1
	elseif k == "plant" then
		return 0, A[4] * (cos(rad(A[2] * sin(ph))) - 1) + 0.4 * (1 - abs(sin(ph))), 1
	elseif k == "sway" then return A[2] * sin(ph), A[4] * abs(cos(ph)), 1
	elseif k == "bob" then return A[4] * sin(ph + A[3]), A[2] * abs(sin(ph + A[3])), 1
	elseif k == "wheel" then return -math.deg(dist / (q.h / 2)), 0, 1
	elseif k == "row" then return A[4] + A[2] * sin(t * 2.6 + A[3]), 0, 1
	elseif k == "sail" then return A[2] * sin(t * 1.3), 0, 1 + 0.05 * sin(t * 1.3 + 0.6)
	elseif k == "jolt" then
		local b = sin(dist * 0.9) * 0.7 + sin(dist * 2.3) * 0.4
		return b * 0.9, -abs(b) * A[2] * 0.6, 1
	end
	return 0, 0, 1
end

-- advance the gait: moved = distance travelled this frame (map px); still = standing about
function M.step(p, moved, dt, still)
	local R = p.rig
	p.dist = p.dist + moved
	if R.stride > 0 then
		if still then
			-- come to rest with the feet together
			local target = math.floor(p.ph / math.pi + 0.5) * math.pi
			p.ph = p.ph + (target - p.ph) * math.min(1, dt * 6)
		else
			p.ph = p.ph + moved * 6.2832 / R.stride
		end
	end
end

-- pose every part (parents come first in the rig, so one pass will do) and write the nodes
function M.pose(p, t)
	local R, pose = p.rig, p.pose
	for _, i in ipairs(R.order) do
		local q = R.parts[i]
		local a, dy, sx = channel(q, p.ph, t, p.dist)
		local PX, PY, PA = 0, 0, 0
		if q.parent > 0 then
			local pp = pose[q.parent]
			PX, PY, PA = pp[1], pp[2], pp[3]
		end
		local c, s = cos(rad(PA)), sin(rad(PA))
		local ax, ay = q.ax, q.ay + dy
		local px, py = PX + ax * c - ay * s, PY + ax * s + ay * c
		local A = PA + a
		local c2, s2 = cos(rad(A)), sin(rad(A))
		local ox, oy = q.ox * sx, q.oy
		local o = pose[i]
		o[1], o[2], o[3] = px - (ox * c2 - oy * s2), py - (ox * s2 + oy * c2), A
		local n = p.nodes[i]
		POS.x, POS.y = o[1], o[2]
		gui.set_position(n, POS)
		ROT.z = A
		gui.set_rotation(n, ROT)
		if sx ~= 1 then SCL.x = sx; gui.set_scale(n, SCL) end
	end
end

-- place the whole puppet: ground point (map coords, y down), facing (-1..1), scale, tilt, alpha
function M.place(p, x, y, face, sc, tilt, alpha, shadow_a)
	POS.x, POS.y = x, ui.H - y
	gui.set_position(p.root, POS)
	SCL.x, SCL.y = face * sc, sc
	gui.set_scale(p.root, SCL)
	SCL.x, SCL.y = 1, 1
	ROT.z = tilt or 0
	gui.set_rotation(p.root, ROT)
	gui.set_color(p.root, vmath.vector4(1, 1, 1, alpha))
	if p.shadow and shadow_a then gui.set_color(p.shadow, vmath.vector4(0, 0, 0, shadow_a)) end
end

-- keep nearer figures in front: sort roots by how far down the map they stand
function M.sort(list)
	table.sort(list, function(a, b) return a.y < b.y end)
	for i = 2, #list do gui.move_above(list[i].pp.root, list[i - 1].pp.root) end
end

return M
