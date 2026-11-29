-- The player's painted face (creator v2).
-- One painted head per sex. Every hairstyle was painted onto that same head, so hair always
-- sits right. Layers: the painting for the chosen style, a skin layer tinted to the skin tone,
-- a hair layer tinted to the hair colour, then the race's ears on top.
local ui = require("game.ui")
local FD = require("game.face_data")
local R = require("game.face2_rects")
local ACC = require("game.face_acc")
local WEAR = require("game.face_wear")

local M = {}
local SIZE = R.SIZE

local function tex(name, ext)
	return ui.texture("f2_" .. name, "/assets/face2/" .. name .. (ext or ".png"))
end

local function skins(race) return FD.SKIN[race] or FD.SKIN.human end
local function hairs(race) return FD.HAIR[race] or FD.HAIR.human end
M.skins, M.hairs = skins, hairs

function M.default_look(race)
	return { v = 2, style = math.random(2, #FD.STYLES), hair = math.random(1, #hairs(race)), skin = 1 }
end

function M.random_look(race)
	local acc = {}
	for _, a in ipairs(ACC.LIST) do if math.random() < 0.15 then acc[a.id] = true end end
	return { v = 2, style = math.random(1, #FD.STYLES), hair = math.random(1, #hairs(race)), skin = math.random(1, #skins(race)), acc = acc,
		beard = math.random() < 0.5 and math.random(1, #WEAR.BEARDS) or 0 }
end
M.BEARDS = WEAR.BEARDS
M.ACC = ACC.LIST

-- clamp a look to valid indices (after a race change, or from an older save)
function M.fix(look, race)
	look = look or M.default_look(race)
	if look.v ~= 2 then
		-- creator v1 used the same order (1 = bald ... 8 = bob, 9 = mohawk): only the colours change
		look.v = 2
		look.brow, look.eyes, look.lips = nil, nil, nil
	end
	look.style = math.max(1, math.min(look.style or 1, #FD.STYLES))
	look.hair = math.max(1, math.min(look.hair or 1, #hairs(race)))
	look.skin = math.max(1, math.min(look.skin or 1, #skins(race)))
	look.acc = look.acc or {}
	look.beard = math.max(0, math.min(look.beard or 0, #WEAR.BEARDS))
	return look
end

local function col(t) return vmath.vector4(t[1], t[2], t[3], 1) end

-- Draw the face with top-left (x, y) and edge `size`. opts.circle crops to a circle.
function M.draw(look, race, sex, x, y, size, opts)
	opts = opts or {}
	sex = (sex == "m") and "m" or "f"
	local L = R.LAYERS[sex]
	look = M.fix(look, race)
	local n = FD.STYLES[look.style].n
	local s = size / SIZE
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
	local function layer(t, rect, tint, mult)
		if not t or not rect then return end
		local w, h = rect[3] * s, rect[4] * s
		local ax = x + rect[1] * s + w / 2
		local ay = y + rect[2] * s + h / 2
		local nd = gui.new_box_node(vmath.vector3(0, 0, 0), vmath.vector3(w, h, 0))
		gui.set_texture(nd, t)
		gui.set_color(nd, tint and col(tint) or vmath.vector4(1, 1, 1, 1))
		if mult then gui.set_blend_mode(nd, gui.BLEND_MULT) end
		gui.set_parent(nd, clip)
		gui.set_position(nd, vmath.vector3(ax - cx, ui.Y(ay) - cy, 0))
		ui.track_child(nd)
	end
	local skin = skins(race)[look.skin][2]
	local hair = hairs(race)[look.hair][2]
	local st = L.styles[n]
	layer(tex(sex .. "_" .. n, ".jpg"), { 0, 0, SIZE, SIZE })
	if skin then layer(tex(sex .. "_" .. n .. "_skin"), st.skin, skin) end
	-- skin marks darken whatever skin is beneath; the rest sit on top of hair and ears
	for _, a in ipairs(ACC.LIST) do
		if a.mult and look.acc[a.id] then layer(tex(sex .. "_acc_" .. a.id), ACC.RECT[sex][a.id], nil, true) end
	end
	-- a beard (men), tinted to the hair colour like the hair itself
	if sex == "m" and (look.beard or 0) > 0 then
		local b = look.beard
		layer(tex("m_beard_" .. b), WEAR.RECT.m.beard[b], hair)
	end
	if n > 0 then layer(tex(sex .. "_" .. n .. "_hair"), st.hair, hair) end
	local ear = FD.EARS[race]
	if ear then
		local e = L.ears[ear]
		layer(tex(sex .. "_ear_" .. ear), e.orig)
		if skin then layer(tex(sex .. "_ear_" .. ear .. "_skin"), e.skin, skin) end
	end
	for _, a in ipairs(ACC.LIST) do
		if not a.mult and look.acc[a.id] then layer(tex(sex .. "_acc_" .. a.id), ACC.RECT[sex][a.id]) end
	end
	return clip
end

return M
