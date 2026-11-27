-- Layered painted faces for the player.
-- Layers (all 384x384, same eye positions): base head, skin tint, brows, lips, irises, hair,
-- and for long styles a face cut-out drawn back over the hair so it falls behind the face.
local ui = require("game.ui")
local FD = require("game.face_data")

local M = {}
local CROP_X, CROP_Y, CROP = 32, 4, 320     -- visible window inside the 384 canvas

local function tex(name, ext)
	return ui.texture("fc_" .. name, "/assets/face/" .. name .. (ext or ".png"))
end

function M.default_look(race)
	local skins = FD.SKIN[race] or FD.SKIN.human
	return {
		style = math.random(2, #FD.STYLES), hair = math.random(1, 8), brow = 1,
		eyes = math.random(1, #FD.EYES), lips = 1, skin = 1,
	}
end

function M.random_look(race)
	local skins = FD.SKIN[race] or FD.SKIN.human
	return {
		style = math.random(1, #FD.STYLES), hair = math.random(1, #FD.HAIR), brow = 1,
		eyes = math.random(1, #FD.EYES), lips = math.random(1, #FD.LIPS), skin = math.random(1, #skins),
	}
end

-- clamp a look to valid indices (e.g. after a race change)
function M.fix(look, race)
	local skins = FD.SKIN[race] or FD.SKIN.human
	look.style = math.max(1, math.min(look.style or 1, #FD.STYLES))
	look.hair = math.max(1, math.min(look.hair or 1, #FD.HAIR))
	look.brow = math.max(1, math.min(look.brow or 1, #FD.BROW))
	look.eyes = math.max(1, math.min(look.eyes or 1, #FD.EYES))
	look.lips = math.max(1, math.min(look.lips or 1, #FD.LIPS))
	look.skin = math.max(1, math.min(look.skin or 1, #skins))
	return look
end

local function col(t) return vmath.vector4(t[1], t[2], t[3], 1) end

-- Draw the face with top-left (x, y) and edge `size`. opts.circle crops to a circle.
function M.draw(look, race, sex, x, y, size, opts)
	opts = opts or {}
	local head = race .. "_" .. sex
	local H = FD.HEADS[head]
	if not H then return nil end
	look = M.fix(look or M.default_look(race), race)
	local s = size / CROP
	-- clipping frame
	local cx, cy = x + size / 2, ui.Y(y + size / 2)
	local clip
	if opts.circle then
		clip = gui.new_pie_node(vmath.vector3(cx, cy, 0), vmath.vector3(size, size, 0))
		gui.set_perimeter_vertices(clip, 48)
	else
		clip = gui.new_box_node(vmath.vector3(cx, cy, 0), vmath.vector3(size, size, 0))
	end
	gui.set_clipping_mode(clip, gui.CLIPPING_MODE_STENCIL)
	gui.set_color(clip, vmath.vector4(0.2, 0.15, 0.1, 1))
	ui.track(clip)
	-- add one layer covering canvas rect (lx, ly, lw, lh) in 384-space
	local function layer(t, lx, ly, lw, lh, tint)
		if not t then return end
		local w, h = lw * s, lh * s
		local ax = x + (lx - CROP_X) * s + w / 2
		local ay = y + (ly - CROP_Y) * s + h / 2
		local n = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(w, h, 0))
		gui.set_texture(n, t)
		gui.set_color(n, tint and col(tint) or vmath.vector4(1, 1, 1, 1))
		gui.set_parent(n, clip)
		gui.set_position(n, vmath.vector3(ax - cx, ui.Y(ay) - cy, 0))
		ui.track_child(n)
	end
	local function full(name, tint) layer(tex(name), 0, 0, 384, 384, tint) end
	local skin = (FD.SKIN[race] or FD.SKIN.human)[look.skin][2]
	local brow_t = look.brow == 1 and FD.BROW[look.hair + 1][2] or FD.BROW[look.brow][2]
	local function features()
		full(head .. "_brow", brow_t)
		if FD.LIPS[look.lips][2] then full(head .. "_lip", FD.LIPS[look.lips][2]) end
		if FD.EYES[look.eyes][2] then full(head .. "_iris", FD.EYES[look.eyes][2]) end
	end
	layer(tex(head, ".jpg"), 0, 0, 384, 384)
	if skin then full(head .. "_skin", skin) end
	local st = FD.STYLES[look.style]
	-- scalp layer in the hair colour, so partings and gaps never show bare skin (not for the shaved-side mohawk)
	if st.id and st.id ~= 9 then full(head .. "_cap", FD.HAIR[look.hair][2]) end
	if not st.behind then features() end
	if st.id then
		local sc = H.w * st.k / st.opening
		local hw, hh = st.w * sc, st.h * sc
		local line = H.top + (H.brow - H.top) * st.f
		local hy = line - st.hairline * sc
		local hx = H.cx - st.cx * sc + st.dx * H.w
		layer(tex("hair_" .. st.id), hx, hy, hw, hh, FD.HAIR[look.hair][2])
	end
	if st.behind then
		full(head .. "_face")
		if skin then full(head .. "_skinface", skin) end
		features()
	end
	return clip
end

return M
