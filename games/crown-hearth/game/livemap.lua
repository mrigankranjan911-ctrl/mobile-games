-- The living map: villagers on the roads, a carriage to the castle, the river
-- glinting, chimney smoke, birds, drifting leaves, eyes in the Hollow Wood, and
-- the light changing from golden morning to blue night with lit windows.
-- 1.0: people walk with a real gait (a step bob, a sway, a little squash), cast shadows, stop
-- to chat, turn round instead of flipping, and grow smaller up the map; carts jolt over ruts
-- and raise dust; boats bob, roll and leave a wake. Highcrown and the lighter cities too.
local ui = require("game.ui")
local PTS = require("game.mapfx_pts")

local M = {}

-- roads, traced from the dirt paths on the 720x1280 map art
local ROUTES = {
	castle = { { 358, 525 }, { 400, 433 }, { 433, 400 }, { 458, 367 }, { 442, 333 }, { 400, 308 }, { 358, 292 }, { 317, 275 }, { 333, 250 }, { 383, 217 }, { 392, 200 }, { 398, 180 } },
	chapel = { { 350, 525 }, { 400, 500 }, { 450, 475 }, { 500, 450 }, { 512, 432 } },
	guild = { { 350, 583 }, { 375, 633 }, { 433, 610 }, { 500, 598 } },
	south = { { 350, 545 }, { 350, 583 }, { 375, 633 }, { 342, 658 }, { 358, 683 }, { 350, 717 }, { 300, 742 }, { 233, 775 }, { 167, 808 }, { 150, 833 } },
	bridge = { { 150, 833 }, { 183, 842 }, { 250, 875 }, { 317, 900 }, { 358, 925 } },
	tavern = { { 300, 742 }, { 250, 722 }, { 215, 712 } },
	cottage = { { 150, 833 }, { 135, 880 }, { 150, 960 }, { 178, 1012 } },
}
-- painted sprites (art pack batch D), all facing right: name, width/height ratio, height on the map
local PEOPLE = {
	{ "fx_p1", 38 / 72, 30 }, { "fx_p2", 40 / 72, 30 }, { "fx_p3", 42 / 72, 30 }, { "fx_p4", 36 / 72, 31 },
	{ "fx_p5", 39 / 72, 30 }, { "fx_p6", 41 / 72, 30 }, { "fx_p7", 50 / 72, 22 }, { "fx_p8", 47 / 72, 30 },
}
local VEHICLES = {
	{ "fx_coach", 64, 116 / 200, "castle", 16 },
	{ "fx_knight", 40, 229 / 200, "castle", 22 },
	{ "fx_wagon", 62, 118 / 200, "south", 13 },
	{ "fx_oxcart", 58, 107 / 200, "cottage", 9 },
}
local WALK_ROUTES = { "castle", "chapel", "guild", "south", "south", "bridge", "tavern", "cottage", "chapel", "guild" }

local WINDOWS = {
	{ 275, 425 }, { 330, 400 }, { 385, 430 }, { 318, 442 }, { 170, 490 }, { 210, 510 }, { 245, 540 }, { 285, 565 },
	{ 425, 550 }, { 452, 520 }, { 500, 622 }, { 535, 610 }, { 495, 440 }, { 200, 665 }, { 240, 690 }, { 160, 685 },
	{ 350, 170 }, { 380, 160 }, { 410, 165 }, { 195, 1052 }, { 215, 1068 },
}
local CHIMNEYS = { { 157, 645 }, { 145, 1025 }, { 305, 365 }, { 220, 455 } }
local EYES = { { 560, 800 }, { 660, 770 }, { 600, 950 }, { 690, 905 }, { 545, 1010 }, { 655, 1060 }, { 700, 830 }, { 610, 1150 } }

-- light by time of day (slot 1..5; 6 = late night)
local TINT = {
	{ 1.0, 0.82, 0.5, 0.13 },
	{ 1.0, 1.0, 1.0, 0.0 },
	{ 1.0, 0.72, 0.42, 0.12 },
	{ 0.5, 0.28, 0.45, 0.32 },
	{ 0.06, 0.1, 0.3, 0.52 },
	{ 0.04, 0.07, 0.24, 0.58 },
}

local function v3(x, y) return vmath.vector3(x, ui.H - y, 0) end
local function tex(name) return ui.texture("ui_" .. name, "/assets/ui/" .. name .. ".png") end
local function sprite(name, x, y, w, h, color, add)
	local n = ui.box(x - w / 2, y - h / 2, w, h, color or vmath.vector4(1, 1, 1, 1))
	local t = tex(name)
	if t then gui.set_texture(n, t) end
	if add then gui.set_blend_mode(n, gui.BLEND_ADD) end
	return n
end
local function rnd(a, b) return a + math.random() * (b - a) end

-- Highcrown's streets and every town's waters (traced on the paintings, 720x1280)
local EXTRA = {
-- Highcrown streets: traced along the paving by tools/roadpath.py (A* on the cobble mask), hand-checked
	hc_gate = { { 358, 1000 }, { 360, 932 }, { 332, 904 }, { 330, 860 } },
	hc_west = { { 300, 560 }, { 274, 562 }, { 220, 616 }, { 210, 616 }, { 192, 598 }, { 170, 600 }, { 164, 578 }, { 148, 564 }, { 150, 520 } },
	hc_cathedral = { { 300, 548 }, { 300, 532 }, { 288, 524 }, { 288, 514 }, { 258, 484 }, { 230, 470 }, { 224, 452 }, { 214, 444 }, { 214, 432 }, { 168, 386 }, { 160, 370 } },
	hc_east = { { 412, 560 }, { 492, 558 }, { 530, 520 } },
	hc_palace = { { 358, 540 }, { 354, 478 }, { 430, 398 }, { 424, 382 }, { 394, 350 } },
	hc_bath = { { 414, 582 }, { 426, 586 }, { 440, 578 }, { 448, 586 }, { 448, 602 }, { 500, 660 }, { 528, 660 }, { 544, 676 }, { 562, 678 }, { 580, 690 } },
	hc_theatre = { { 354, 600 }, { 354, 640 }, { 364, 650 } },
	hc_lbridge = { { 170, 600 }, { 170, 686 }, { 184, 704 }, { 184, 784 }, { 190, 790 }, { 182, 796 }, { 182, 824 }, { 150, 860 } },
	hc_rbridge = { { 500, 660 }, { 498, 788 }, { 504, 794 }, { 516, 782 }, { 550, 798 }, { 554, 874 }, { 560, 880 } },
	hc_gardens = { { 470, 444 }, { 488, 444 }, { 518, 414 }, { 534, 408 }, { 600, 410 } },
	hc_plaza = { { 300, 545 }, { 328, 532 }, { 355, 528 }, { 385, 533 }, { 412, 545 }, { 422, 565 }, { 412, 588 }, { 385, 600 }, { 355, 604 }, { 325, 598 }, { 298, 582 }, { 292, 562 }, { 300, 545 } },
	hc_tilt = { { 70, 905 }, { 150, 893 }, { 225, 880 } },
	hc_yards = { { 420, 900 }, { 500, 912 }, { 600, 905 } },
	-- Thornmere's lower river: out from under the old bridge, under the new one (hidden there), down to the falls
	w_vale_low = { { 345, 828 }, { 318, 848 }, { 290, 872 }, { 262, 900 }, { 254, 945 }, { 285, 990 }, { 341, 1030 }, { 390, 1070 }, { 440, 1105 } },
	w_vale_up = { { 100, 515 }, { 121, 470 }, { 183, 430 }, { 237, 392 }, { 193, 350 }, { 145, 312 } },
	-- the Eastmarch river: boats keep to the near side of the water, passing in front of the bridge piers
	w_east = { { -60, 316 }, { 100, 314 }, { 240, 320 }, { 400, 322 }, { 560, 318 }, { 780, 314 } },
}

-- where a boat slips under a bridge, it is hidden: { x0, y0, x1, y1 }
local HIDE = {
	w_vale_low = { { 206, 868, 302, 926 } },
}
local function hidden(route, x, y)
	local H = HIDE[route]
	if not H then return 1 end
	local f = 1
	for _, r in ipairs(H) do
		local d = math.min(x - r[1], r[3] - x, y - r[2], r[4] - y)
		if d > -14 then f = math.min(f, math.max(0, math.min(1, -d / 14))) end
	end
	return f
end

-- precompute route lengths
local function measure(r)
	local seg, total = {}, 0
	for i = 1, #r - 1 do
		local dx, dy = r[i + 1][1] - r[i][1], r[i + 1][2] - r[i][2]
		local l = math.sqrt(dx * dx + dy * dy)
		seg[i] = l; total = total + l
	end
	return seg, total
end
local LEN = {}
for k, r in pairs(ROUTES) do local s, t = measure(r); LEN[k] = { seg = s, total = t } end
for k, r in pairs(EXTRA) do ROUTES[k] = r; local s2, t2 = measure(r); LEN[k] = { seg = s2, total = t2 } end
-- the Eastmarch: its own roads, traced from the art pack v4 map
local EM = require("game.eastmap")
for k, r in pairs(EM.ROUTES) do
	ROUTES["e_" .. k] = r
	local s, t = measure(r); LEN["e_" .. k] = { seg = s, total = t }
end

local function point_on(route, d)
	local r, L = ROUTES[route], LEN[route]
	if d <= 0 then return r[1][1], r[1][2], r[2][1] - r[1][1], r[2][2] - r[1][2] end
	for i, l in ipairs(L.seg) do
		if d <= l then
			local f = d / l
			return r[i][1] + (r[i + 1][1] - r[i][1]) * f, r[i][2] + (r[i + 1][2] - r[i][2]) * f, r[i + 1][1] - r[i][1], r[i + 1][2] - r[i][2]
		end
		d = d - l
	end
	local n = #r
	return r[n][1], r[n][2], r[n][1] - r[n - 1][1], r[n][2] - r[n - 1][2]
end

local function fade_alpha(d, total, edge)
	return math.max(0, math.min(1, d / edge, (total - d) / edge))
end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

------------------------------------------------------------------------------
-- actors: walkers, carts and boats share one mover
------------------------------------------------------------------------------
local SHADOW = vmath.vector4(0, 0, 0, 0.22)
-- further up the painting is further away
local function depth(y) return 0.84 + 0.28 * (clamp(y, 0, 1280) / 1280) end

local function new_actor(kind, name, w, h, route, speed, opts)
	opts = opts or {}
	local a = { kind = kind, route = route, d = rnd(0, LEN[route].total), dir = (math.random() < 0.5) and 1 or -1, speed = speed,
		w = w, h = h, face = 1, ph = rnd(0, 6), pause = 0, next_pause = rnd(4, 12), pool = opts.pool, scale = opts.scale or 1, dust_t = rnd(0, 0.5) }
	if kind ~= "boat" then a.sh = sprite("circle", 0, -40, w * 0.85, math.max(5, h * 0.16), vmath.vector4(0, 0, 0, 0)) end
	if kind == "boat" then
		a.wake = {}
		for i = 1, 4 do a.wake[i] = { n = sprite("fx_streak", -80, 0, w * 0.45, 7, vmath.vector4(1, 1, 1, 0), true), life = (i - 1) * 0.45, x = 0, y = 0 } end
	end
	a.n = sprite(name, 0, -40, w, h, vmath.vector4(1, 1, 1, 0))
	a.face = a.dir
	return a
end

-- a small pool of dust puffs for carts on dry roads
local function new_dust(n)
	local pool = { i = 1 }
	for k = 1, n do pool[k] = { n = sprite("fx_puff", -60, 0, 16, 16, vmath.vector4(0.85, 0.75, 0.6, 0)), life = 99, x = 0, y = 0 } end
	return pool
end
local function dust_emit(pool, x, y)
	if not pool or #pool == 0 then return end
	local p = pool[pool.i]
	pool.i = pool.i % #pool + 1
	p.life, p.x, p.y = 0, x + rnd(-4, 4), y + rnd(-2, 2)
end
local function dust_update(pool, dt)
	if not pool then return end
	for _, p in ipairs(pool) do
		if p.life < 1.2 then
			p.life = p.life + dt
			local f = p.life / 1.2
			gui.set_position(p.n, v3(p.x, p.y - f * 8))
			gui.set_scale(p.n, vmath.vector3(0.5 + f * 1.4, 0.5 + f * 1.0, 1))
			gui.set_color(p.n, vmath.vector4(0.85, 0.75, 0.6, (1 - f) * 0.45))
		end
	end
end

local links, joined
-- street junctions: which streets meet the start or end of this one
local function near(p, q) return math.abs(p[1] - q[1]) + math.abs(p[2] - q[2]) < 34 end
local LINKS = {}
links = function(pool, route, at_end)
	local key = tostring(pool) .. route .. (at_end and "e" or "s")
	if LINKS[key] then return LINKS[key] end
	local r = ROUTES[route]
	local p = at_end and r[#r] or r[1]
	local out = {}
	for _, k in ipairs(pool) do
		local q = ROUTES[k]
		if k ~= route or q[1][1] == q[#q][1] then
			if near(p, q[1]) then table.insert(out, { k, 1 }) elseif near(p, q[#q]) then table.insert(out, { k, -1 }) end
		end
	end
	LINKS[key] = out
	return out
end
joined = function(pool, route) return #links(pool, route, false) > 0, #links(pool, route, true) > 0 end

local function actor_update(a, dt, t, dust, night)
	local L = LEN[a.route].total
	if a.kind == "walker" and a.pause > 0 then
		a.pause = a.pause - dt
	else
		if a.kind == "walker" then
			a.next_pause = a.next_pause - dt
			if a.next_pause <= 0 then a.pause = rnd(0.8, 2.8); a.next_pause = rnd(5, 15) end
		end
		a.d = a.d + a.dir * a.speed * dt
	end
	if a.d > L or a.d < 0 then
		if a.pool then
			-- at a junction, carry on down a street that meets this one; at a dead end, someone new comes along
			local nxt = links(a.pool, a.route, a.d > L)
			if #nxt > 0 and math.random() < 0.9 then
				local pickd = nxt[math.random(#nxt)]
				a.route = pickd[1]
				L = LEN[a.route].total
				a.dir = pickd[2]
				a.d = a.dir > 0 and 0 or L
			else
				a.route = a.pool[math.random(#a.pool)]
				L = LEN[a.route].total
				a.dir = (math.random() < 0.5) and 1 or -1
				a.d = a.dir > 0 and 0 or L
			end
		else
			a.dir = -a.dir
			a.d = clamp(a.d, 0, L)
		end
	end
	local x, y, dx, dy = point_on(a.route, a.d)
	local sc = depth(y) * a.scale
	local want = (dx * a.dir) >= 0 and 1 or -1
	a.face = a.face + (want - a.face) * math.min(1, dt * 9)
	local fx = a.face
	if math.abs(fx) < 0.12 then fx = (fx < 0) and -0.12 or 0.12 end
	-- fade only where a road really ends (not at a junction), and under bridges
	local edge = a.kind == "boat" and 40 or 22
	local alpha = 1
	if a.pool then
		local js, je = joined(a.pool, a.route)
		if not js then alpha = math.min(alpha, a.d / edge) end
		if not je then alpha = math.min(alpha, (L - a.d) / edge) end
		alpha = clamp(alpha, 0, 1)
	else
		alpha = fade_alpha(a.d, L, edge)
	end
	alpha = alpha * hidden(a.route, x, y)
	if a.kind == "walker" then
		local moving = a.pause <= 0
		a.ph = a.ph + (moving and a.speed * dt * 0.55 or 0)
		local step = math.sin(a.ph)
		local bob = moving and math.abs(step) * 2.4 or math.abs(math.sin(t * 1.5 + a.ph)) * 0.5
		local tilt = moving and step * 4.5 or math.sin(t * 1.3 + a.ph) * 1.4
		local sq = moving and (1 + math.abs(step) * 0.04) or (1 + math.sin(t * 2 + a.ph) * 0.01)
		gui.set_position(a.n, v3(x, y - a.h * sc / 2 - bob))
		gui.set_scale(a.n, vmath.vector3(fx * sc * (2 - sq), sc * sq, 1))
		gui.set_rotation(a.n, vmath.vector3(0, 0, tilt * (a.face >= 0 and -1 or 1)))
		gui.set_color(a.n, vmath.vector4(1, 1, 1, alpha))
		gui.set_position(a.sh, v3(x, y))
		gui.set_scale(a.sh, vmath.vector3(sc * (1 - bob * 0.05), sc, 1))
		gui.set_color(a.sh, vmath.vector4(0, 0, 0, (night and 0.12 or 0.24) * alpha))
	elseif a.kind == "cart" then
		local bump = math.sin(a.d * 0.9) * 0.7 + math.sin(a.d * 2.3) * 0.4
		local slope = math.atan2(dy, math.abs(dx) + 0.001) * 57.3 * 0.25
		gui.set_position(a.n, v3(x, y - a.h * sc / 2 + 2 - math.abs(bump)))
		gui.set_scale(a.n, vmath.vector3(fx * sc, sc, 1))
		gui.set_rotation(a.n, vmath.vector3(0, 0, clamp(-slope * (want > 0 and 1 or -1), -7, 7) + bump * 0.9))
		gui.set_color(a.n, vmath.vector4(1, 1, 1, alpha))
		gui.set_position(a.sh, v3(x, y + 1))
		gui.set_scale(a.sh, vmath.vector3(sc, sc, 1))
		gui.set_color(a.sh, vmath.vector4(0, 0, 0, (night and 0.12 or 0.26) * alpha))
		if dust and not night and alpha > 0.5 then
			a.dust_t = a.dust_t - dt
			if a.dust_t <= 0 then a.dust_t = rnd(0.22, 0.45); dust_emit(dust, x - want * a.w * sc * 0.45, y - 2) end
		end
	else
		local bob = math.sin(t * 1.4 + a.ph) * 1.6
		local roll = math.sin(t * 0.9 + a.ph) * 2.4
		gui.set_position(a.n, v3(x, y - a.h * sc * 0.38 + bob))
		gui.set_scale(a.n, vmath.vector3(fx * sc, sc, 1))
		gui.set_rotation(a.n, vmath.vector3(0, 0, roll))
		gui.set_color(a.n, vmath.vector4(1, 1, 1, alpha))
		for _, wk in ipairs(a.wake) do
			wk.life = wk.life + dt
			if wk.life > 1.8 then wk.life = 0; wk.x, wk.y = x - want * a.w * sc * 0.42, y + 2 end
			local f = wk.life / 1.8
			gui.set_position(wk.n, v3(wk.x - want * f * 14, wk.y + f * 3))
			gui.set_scale(wk.n, vmath.vector3(0.5 + f, 1 - f * 0.4, 1))
			gui.set_color(wk.n, vmath.vector4(1, 1, 1, (1 - f) * 0.5 * alpha * (night and 0.5 or 1)))
		end
	end
end

-- boats on a town's waters: { sprite, width on the map, route, speed }
local BOAT_H = { fx_boat_rowboat = 0.55, fx_boat_fishing = 1.0, fx_boat_barge = 0.42, fx_boat_cog = 0.95, fx_boat_galleon = 1.05,
	fx_boat_warship = 1.05, fx_boat_swan = 0.9, fx_boat_longship = 0.62 }
local function boats(list)
	local out = {}
	for _, b in ipairs(list) do
		local name, w, route, speed = b[1], b[2], b[3], b[4]
		local a = new_actor("boat", name, w, w * (BOAT_H[name] or 0.8), route, speed)
		table.insert(out, a)
	end
	return out
end

-- the Eastmarch: river mist, smoke from whatever has been rebuilt, more people on the road as it prospers
local function draw_east(slot, stage)
	stage = stage or function() return 1 end
	local night, deep = slot >= 4, slot >= 5
	local t = 0
	local function built(site) return stage(site) >= 2 end
	local glints = {}
	for i = 1, 14 do
		local p = EM.RIVER[math.random(#EM.RIVER)]
		table.insert(glints, { n = sprite("fx_spark", p[1], p[2], 18, 18, vmath.vector4(1, 1, 1, 0), true), life = rnd(0, 1.6), dur = rnd(0.9, 1.8) })
	end
	local mist = {}
	for _, m in ipairs(EM.MIST) do
		table.insert(mist, { n = sprite("fx_puff", m[1], m[2], 180, 70, vmath.vector4(1, 1, 1, 0)), x = m[1], y = m[2], ph = rnd(0, 6), sp = rnd(5, 10) })
	end
	local puffs = {}
	for ci, c in ipairs(EM.CHIMNEYS) do
		if built(c[3]) then
			for k = 1, 3 do
				table.insert(puffs, { n = sprite("fx_puff", c[1], c[2], 20, 20, vmath.vector4(1, 1, 1, 0)), c = c, life = (k - 1) * 1.2 + ci * 0.3, dur = 3.6 })
			end
		end
	end
	-- people: a trickle on a ruined march, a crowd once the road, market and bridge are mended
	local busy = 0
	for _, s in ipairs({ "roads", "hub", "bridge", "inn", "farms" }) do busy = busy + stage(s) - 1 end
	local routes = { "e_north", "e_south", "e_south", "e_west", "e_guild", "e_chapel", "e_keep" }
	if stage("bridge") >= 3 then table.insert(routes, "e_bridge"); table.insert(routes, "e_bridge") end
	local count = deep and 1 or (night and 2 or (3 + busy))
	-- boats on the river: elven craft from Aelthir, and barges once the bridge is mended
	local fleet = {}
	if not deep then
		local list = { { "fx_boat_swan", 62, "w_east", 8 } }
		if stage("bridge") >= 2 then table.insert(list, { "fx_boat_barge", 66, "w_east", 6 }) end
		if stage("bridge") >= 3 and not night then table.insert(list, { "fx_boat_fishing", 44, "w_east", 10 }) end
		fleet = boats(list)
	end
	local dust = new_dust(8)
	local walkers = {}
	for i = 1, count do
		local route = routes[(i - 1) % #routes + 1]
		local P = PEOPLE[math.random(#PEOPLE)]
		local h = P[3] * 0.9
		table.insert(walkers, new_actor("walker", P[1], h * P[2], h, route, rnd(8, 13), { pool = routes }))
	end
	local carts = {}
	if not night then
		if stage("roads") >= 2 then table.insert(carts, { "fx_oxcart", 54, 107 / 200, "e_south", 9 }) end
		if stage("hub") >= 2 then table.insert(carts, { "fx_wagon", 58, 118 / 200, "e_south", 12 }) end
		if stage("bridge") >= 3 then table.insert(carts, { "fx_wagon", 56, 118 / 200, "e_bridge", 11 }) end
		if stage("keep") >= 3 then table.insert(carts, { "fx_knight", 36, 229 / 200, "e_keep", 18 }) end
	end
	for i, V in ipairs(carts) do
		local w, h = V[2], V[2] * V[3]
		carts[i] = new_actor("cart", V[1], w, h, V[4], V[5])
	end
	local birds = {}
	if not night then
		for i = 1, 5 do
			table.insert(birds, { n = sprite("fx_bird", -60, 0, 18, 9, vmath.vector4(0.85, 0.85, 0.9, 0.85)), ox = i * 20 + rnd(-6, 6), oy = (i % 2) * 12 + rnd(-4, 4), ph = rnd(0, 6) })
		end
	end
	local flock = { x = -120, y = rnd(220, 520), vx = 34, wait = rnd(1, 4) }
	local tc = TINT[slot]
	if tc[4] > 0 then ui.box(-200, -400, 1120, 2080, vmath.vector4(tc[1], tc[2], tc[3], tc[4] + 0.04)) end
	local windows = {}
	if night then
		for _, w in ipairs(EM.WINDOWS) do
			if built(w[3]) or w[3] == "keep" then
				table.insert(windows, { n = sprite("fx_glow", w[1], w[2], deep and 22 or 18, deep and 22 or 18, vmath.vector4(1, 0.72, 0.3, 0.8), true), ph = rnd(0, 6), sp = rnd(1.5, 3.5) })
			end
		end
	end
	return function(dt)
		t = t + dt
		for _, g in ipairs(glints) do
			g.life = g.life + dt
			if g.life > g.dur then
				g.life = 0; g.dur = rnd(0.9, 1.8)
				local p = EM.RIVER[math.random(#EM.RIVER)]
				gui.set_position(g.n, v3(p[1], p[2]))
			end
			local a = math.sin(g.life / g.dur * math.pi)
			gui.set_color(g.n, vmath.vector4(1, 1, 1, a * (night and 0.4 or 0.8)))
			gui.set_scale(g.n, vmath.vector3(0.5 + a * 0.7, 0.5 + a * 0.7, 1))
		end
		for _, m in ipairs(mist) do
			gui.set_position(m.n, v3(m.x + math.sin(t / m.sp + m.ph) * 30, m.y + math.cos(t / (m.sp * 1.3) + m.ph) * 6))
			gui.set_color(m.n, vmath.vector4(1, 1, 1, (night and 0.12 or 0.22) * (0.6 + 0.4 * math.sin(t / 4 + m.ph))))
		end
		for _, p in ipairs(puffs) do
			p.life = p.life + dt
			if p.life > p.dur then p.life = p.life - p.dur end
			local f = p.life / p.dur
			gui.set_position(p.n, v3(p.c[1] + f * 18 + math.sin(f * 5) * 4, p.c[2] - 6 - f * 40))
			local sc = 0.5 + f * 1.3
			gui.set_scale(p.n, vmath.vector3(sc, sc, 1))
			gui.set_color(p.n, vmath.vector4(1, 1, 1, math.sin(f * math.pi) * 0.7))
		end
		for _, b in ipairs(fleet) do actor_update(b, dt, t, nil, night) end
		for _, w in ipairs(walkers) do actor_update(w, dt, t, nil, night) end
		for _, c in ipairs(carts) do actor_update(c, dt, t, dust, night) end
		dust_update(dust, dt)
		if #birds > 0 then
			if flock.wait > 0 then flock.wait = flock.wait - dt
			else
				flock.x = flock.x + flock.vx * dt
				if flock.x > 860 then flock.x = -120; flock.y = rnd(220, 520); flock.wait = rnd(5, 12) end
			end
			for _, b in ipairs(birds) do
				gui.set_position(b.n, v3(flock.x - b.ox, flock.y + b.oy + math.sin(t * 2 + b.ph) * 4))
				gui.set_scale(b.n, vmath.vector3(1, 0.6 + 0.4 * math.abs(math.sin(t * 8 + b.ph)), 1))
			end
		end
		for _, w in ipairs(windows) do
			gui.set_color(w.n, vmath.vector4(1, 0.72, 0.3, 0.62 + 0.25 * math.sin(t * w.sp + w.ph)))
		end
	end
end

-- Highcrown: a crowded plaza, carriages to the palace, knights at the tiltyard, wagons in the caravan yards
local HC_WALK = { "hc_plaza", "hc_plaza", "hc_west", "hc_cathedral", "hc_east", "hc_palace", "hc_bath", "hc_theatre", "hc_lbridge", "hc_rbridge", "hc_gardens", "hc_gate" }
local HC_WINDOWS = { { 330, 290 }, { 380, 288 }, { 430, 290 }, { 360, 320 }, { 405, 320 }, { 120, 332 }, { 150, 330 }, { 570, 520 },
	{ 620, 520 }, { 660, 530 }, { 90, 640 }, { 130, 642 }, { 330, 692 }, { 400, 690 }, { 560, 692 }, { 620, 692 }, { 450, 862 },
	{ 520, 862 }, { 260, 482 }, { 450, 482 }, { 500, 602 }, { 300, 622 }, { 200, 752 } }
local HC_CHIMNEYS = { { 590, 470 }, { 640, 466 }, { 610, 610 }, { 640, 620 }, { 95, 600 }, { 600, 840 } }
local function draw_capital(slot, opts)
	opts = opts or {}
	local night, deep = slot >= 4, slot >= 5
	local t = 0
	local crowd = opts.crowd or 1
	local wagons = opts.ships or 0
	-- an inland city: no ships, only the river glinting under its bridges
	local fleet = {}
	local glints = {}
	for i = 1, 8 do
		table.insert(glints, { n = sprite("fx_spark", 0, 0, 18, 18, vmath.vector4(1, 1, 1, 0), true), life = rnd(0, 1.6), dur = rnd(0.9, 1.8) })
	end
	local function water_pt()
		local x = rnd(10, 710)
		if x < 175 then return x, rnd(760, 776) elseif x < 520 then return x, rnd(800, 828) end
		return x, rnd(782, 800)
	end
	local puffs = {}
	for ci, c in ipairs(HC_CHIMNEYS) do
		for k = 1, 3 do table.insert(puffs, { n = sprite("fx_puff", c[1], c[2], 20, 20, vmath.vector4(1, 1, 1, 0)), c = c, life = (k - 1) * 1.2 + ci * 0.3, dur = 3.6 }) end
	end
	local dust = new_dust(8)
	local count = deep and 2 or (night and 5 or math.floor(9 + 5 * crowd))
	local walkers = {}
	for i = 1, count do
		local route = HC_WALK[(i - 1) % #HC_WALK + 1]
		local P = PEOPLE[math.random(#PEOPLE)]
		local h = P[3] * 0.85
		table.insert(walkers, new_actor("walker", P[1], h * P[2], h, route, rnd(8, 13), { pool = HC_WALK }))
	end
	local carts = {}
	if not night then
		table.insert(carts, new_actor("cart", "fx_coach", 54, 54 * 116 / 200, "hc_palace", 14))
		table.insert(carts, new_actor("cart", "fx_wagon", 50, 50 * 118 / 200, "hc_rbridge", 11))
		table.insert(carts, new_actor("cart", "fx_knight", 34, 34 * 229 / 200, "hc_tilt", 16))
		-- the caravan yards: more wagons as the Crown builds them up
		for k = 0, wagons do table.insert(carts, new_actor("cart", "fx_wagon", 44, 44 * 118 / 200, k % 2 == 0 and "hc_yards" or "hc_rbridge", 10)) end
	end
	-- birds over the gardens by day
	local birds = {}
	if not night then
		for i = 1, 4 do table.insert(birds, { n = sprite("fx_bird", -60, 0, 18, 9, vmath.vector4(1, 1, 1, 0.9)), ph = rnd(0, 6), r = rnd(40, 90), cx = rnd(300, 600), cy = rnd(300, 480), sp = rnd(0.25, 0.5) }) end
	end
	local tc = TINT[slot]
	if tc[4] > 0 then ui.box(-200, -400, 1120, 2080, vmath.vector4(tc[1], tc[2], tc[3], tc[4])) end
	local windows = {}
	if night then
		for _, w in ipairs(HC_WINDOWS) do
			table.insert(windows, { n = sprite("fx_glow", w[1], w[2], deep and 24 or 18, deep and 24 or 18, vmath.vector4(1, 0.72, 0.3, 0.8), true), ph = rnd(0, 6), sp = rnd(1.5, 3.5) })
		end
	end
	return function(dt)
		t = t + dt
		for _, g in ipairs(glints) do
			g.life = g.life + dt
			if g.life > g.dur then g.life = 0; g.dur = rnd(0.9, 1.8); local x, y = water_pt(); gui.set_position(g.n, v3(x, y)) end
			local a = math.sin(g.life / g.dur * math.pi)
			gui.set_color(g.n, vmath.vector4(1, 1, 1, a * (night and 0.4 or 0.85)))
			gui.set_scale(g.n, vmath.vector3(0.5 + a * 0.7, 0.5 + a * 0.7, 1))
		end
		for _, p in ipairs(puffs) do
			p.life = p.life + dt
			if p.life > p.dur then p.life = p.life - p.dur end
			local f = p.life / p.dur
			gui.set_position(p.n, v3(p.c[1] + f * 18 + math.sin(f * 5) * 4, p.c[2] - 6 - f * 40))
			gui.set_scale(p.n, vmath.vector3(0.5 + f * 1.3, 0.5 + f * 1.3, 1))
			gui.set_color(p.n, vmath.vector4(1, 1, 1, math.sin(f * math.pi) * 0.6))
		end
		for _, b in ipairs(fleet) do actor_update(b, dt, t, nil, night) end
		for _, w in ipairs(walkers) do actor_update(w, dt, t, nil, night) end
		for _, c in ipairs(carts) do actor_update(c, dt, t, dust, night) end
		dust_update(dust, dt)
		for _, b in ipairs(birds) do
			local a = t * b.sp + b.ph
			gui.set_position(b.n, v3(b.cx + math.cos(a) * b.r, b.cy + math.sin(a) * b.r * 0.35))
			gui.set_scale(b.n, vmath.vector3(math.sin(a) > 0 and -1 or 1, 0.6 + 0.4 * math.abs(math.sin(t * 7 + b.ph)), 1))
		end
		for _, w in ipairs(windows) do gui.set_color(w.n, vmath.vector4(1, 0.72, 0.3, 0.62 + 0.25 * math.sin(t * w.sp + w.ph))) end
	end
end

-- the lighter cities: their painting comes alive a little (motes in the light, birds, the hour)
local function draw_light(slot, city)
	local night = slot >= 4
	local t = 0
	local motes = {}
	for i = 1, 14 do
		table.insert(motes, { n = sprite("fx_glow", 0, 0, 10, 10, night and vmath.vector4(1, 0.8, 0.4, 0.6) or vmath.vector4(1, 0.95, 0.8, 0.5), true),
			x = rnd(20, 700), y = rnd(300, 1100), vx = rnd(-6, 6), vy = rnd(-10, -3), ph = rnd(0, 6) })
	end
	local birds = {}
	if not night then
		for i = 1, 5 do table.insert(birds, { n = sprite("fx_bird", -60, 0, 18, 9, vmath.vector4(0.2, 0.2, 0.25, 0.8)), ox = i * 22 + rnd(-6, 6), oy = (i % 2) * 12 + rnd(-4, 4), ph = rnd(0, 6) }) end
	end
	local flock = { x = -120, y = rnd(160, 420), vx = 36, wait = rnd(1, 4) }
	local tc = TINT[slot]
	if tc[4] > 0 then ui.box(-200, -400, 1120, 2080, vmath.vector4(tc[1], tc[2], tc[3], tc[4] * 0.9)) end
	return function(dt)
		t = t + dt
		for _, m in ipairs(motes) do
			m.x = m.x + (m.vx + math.sin(t + m.ph) * 4) * dt
			m.y = m.y + m.vy * dt
			if m.y < 260 then m.y = rnd(900, 1150); m.x = rnd(20, 700) end
			gui.set_position(m.n, v3(m.x, m.y))
			gui.set_color(m.n, night and vmath.vector4(1, 0.8, 0.4, 0.35 + 0.35 * math.sin(t * 2 + m.ph)) or vmath.vector4(1, 0.95, 0.8, 0.25 + 0.25 * math.sin(t * 1.5 + m.ph)))
		end
		if #birds > 0 then
			if flock.wait > 0 then flock.wait = flock.wait - dt
			else
				flock.x = flock.x + flock.vx * dt
				if flock.x > 860 then flock.x = -120; flock.y = rnd(160, 420); flock.wait = rnd(5, 12) end
			end
			for _, b in ipairs(birds) do
				gui.set_position(b.n, v3(flock.x - b.ox, flock.y + b.oy + math.sin(t * 2 + b.ph) * 4))
				gui.set_scale(b.n, vmath.vector3(1, 0.6 + 0.4 * math.abs(math.sin(t * 8 + b.ph)), 1))
			end
		end
	end
end

function M.draw(slot, mode, stage, extra)
	slot = math.min(slot or 2, 6)
	if mode == "east" then return draw_east(slot, stage) end
	if mode == "capital" then return draw_capital(slot, extra) end
	if mode == "light" then return draw_light(slot, extra) end
	local night = slot >= 4
	local deep = slot >= 5
	local actors = {}
	local t = 0

	-- river: glints that sparkle in and out, and slow flow streaks
	local glints = {}
	for i = 1, 16 do
		local p = PTS.river[math.random(#PTS.river)]
		local n = sprite("fx_spark", p[1], p[2], 20, 20, vmath.vector4(1, 1, 1, 0), true)
		table.insert(glints, { n = n, life = rnd(0, 1.6), dur = rnd(0.9, 1.8) })
	end
	local streaks = {}
	for i = 1, 8 do
		local p = PTS.river[math.random(#PTS.river)]
		local n = sprite("fx_streak", p[1], p[2], 34, 6, vmath.vector4(1, 1, 1, 0), true)
		table.insert(streaks, { n = n, x = p[1], y = p[2], life = rnd(0, 2.5), dur = rnd(2, 3) })
	end

	-- chimney smoke
	local puffs = {}
	for ci, c in ipairs(CHIMNEYS) do
		for k = 1, 4 do
			local n = sprite("fx_puff", c[1], c[2], 22, 22, vmath.vector4(1, 1, 1, 0))
			table.insert(puffs, { n = n, c = c, life = (k - 1) * 0.9 + ci * 0.3, dur = 3.6 })
		end
	end

	-- a rowing boat on the river below the bridges, a fisherman above
	local fleet = {}
	if not deep then fleet = boats({ { "fx_boat_rowboat", 38, "w_vale_low", 7 }, { "fx_boat_rowboat", 30, "w_vale_up", 6 } }) end
	local dust = new_dust(8)
	-- villagers and a carriage
	local walkers = {}
	local count = deep and 1 or (night and 4 or 10)
	for i = 1, count do
		local route = WALK_ROUTES[(i - 1) % #WALK_ROUTES + 1]
		local P = PEOPLE[math.random(#PEOPLE)]
		local h = P[3]
		table.insert(walkers, new_actor("walker", P[1], h * P[2], h, route, rnd(9, 14), { pool = WALK_ROUTES }))
	end
	local carts = {}
	if not night then
		for _, V in ipairs(VEHICLES) do
			local w, h = V[2], V[2] * V[3]
			table.insert(carts, new_actor("cart", V[1], w, h, V[4], V[5]))
		end
	end

	-- birds over the hills by day
	local birds = {}
	if not night then
		for i = 1, 4 do
			table.insert(birds, { n = sprite("fx_bird", -60, 0, 20, 10, vmath.vector4(1, 1, 1, 0.85)), ox = i * 22 + rnd(-6, 6), oy = (i % 2) * 12 + rnd(-4, 4), ph = rnd(0, 6) })
		end
	end
	local flock = { x = -120, y = rnd(140, 420), vx = 38, wait = rnd(1, 4) }

	-- leaves drifting over the Hollow Wood
	local leaves = {}
	for i = 1, 7 do
		table.insert(leaves, { n = sprite(i % 2 == 0 and "fx_leaf2" or "fx_leaf1", 0, 0, 10, 10, vmath.vector4(1, 1, 1, 0.9)),
			x = rnd(440, 720), y = rnd(640, 1240), vx = rnd(-14, -6), vy = rnd(10, 18), ph = rnd(0, 6) })
	end

	-- the light
	local tc = TINT[slot]
	if tc[4] > 0 then ui.box(-200, -400, 1120, 2080, vmath.vector4(tc[1], tc[2], tc[3], tc[4])) end

	-- lit windows in the evening and night
	local windows = {}
	if night then
		for _, w in ipairs(WINDOWS) do
			local n = sprite("fx_glow", w[1], w[2], deep and 26 or 20, deep and 26 or 20, vmath.vector4(1, 0.72, 0.3, 0.8), true)
			table.insert(windows, { n = n, ph = rnd(0, 6), sp = rnd(1.5, 3.5) })
		end
	end

	-- eyes in the Hollow Wood: more of them after dark
	local eyes = {}
	for i = 1, night and 4 or 2 do
		local n = sprite("fx_eye", 0, 0, 28, 14, vmath.vector4(1, 1, 1, 0), true)
		table.insert(eyes, { n = n, life = rnd(0, 3), dur = rnd(3.5, 6), wait = rnd(0.5, 3) })
	end

	-- fireflies over the meadows at night
	local flies = {}
	if night then
		for i = 1, 12 do
			local home = (i % 2 == 0) and { rnd(30, 300), rnd(930, 1230) } or { rnd(30, 260), rnd(520, 640) }
			table.insert(flies, { n = sprite("fx_glow", home[1], home[2], 14, 14, vmath.vector4(0.85, 1, 0.45, 0.8), true), hx = home[1], hy = home[2], ph = rnd(0, 6), r = rnd(8, 22) })
		end
	end

	local function place_eye(e)
		local p = EYES[math.random(#EYES)]
		e.x, e.y = p[1] + rnd(-12, 12), p[2] + rnd(-12, 12)
		gui.set_position(e.n, v3(e.x, e.y))
	end
	for _, e in ipairs(eyes) do place_eye(e) end

	return function(dt)
		t = t + dt
		for _, g in ipairs(glints) do
			g.life = g.life + dt
			if g.life > g.dur then
				g.life = 0; g.dur = rnd(0.9, 1.8)
				local p = PTS.river[math.random(#PTS.river)]
				gui.set_position(g.n, v3(p[1], p[2]))
			end
			local a = math.sin(g.life / g.dur * math.pi)
			gui.set_color(g.n, vmath.vector4(1, 1, 1, a * (night and 0.45 or 0.95)))
			gui.set_scale(g.n, vmath.vector3(0.5 + a * 0.7, 0.5 + a * 0.7, 1))
		end
		for _, s in ipairs(streaks) do
			s.life = s.life + dt
			if s.life > s.dur then
				s.life = 0; s.dur = rnd(2, 3)
				local p = PTS.river[math.random(#PTS.river)]
				s.x, s.y = p[1], p[2]
			end
			local f = s.life / s.dur
			gui.set_position(s.n, v3(s.x + f * 14, s.y + f * 10))
			gui.set_color(s.n, vmath.vector4(1, 1, 1, math.sin(f * math.pi) * (night and 0.25 or 0.55)))
		end
		for _, p in ipairs(puffs) do
			p.life = p.life + dt
			if p.life > p.dur then p.life = p.life - p.dur end
			local f = p.life / p.dur
			gui.set_position(p.n, v3(p.c[1] + f * 22 + math.sin(f * 5) * 4, p.c[2] - 6 - f * 46))
			local sc = 0.5 + f * 1.4
			gui.set_scale(p.n, vmath.vector3(sc, sc, 1))
			gui.set_color(p.n, vmath.vector4(1, 1, 1, math.sin(f * math.pi) * 0.75))
		end
		for _, b in ipairs(fleet) do actor_update(b, dt, t, nil, night) end
		for _, w in ipairs(walkers) do actor_update(w, dt, t, nil, night) end
		for _, c in ipairs(carts) do actor_update(c, dt, t, dust, night) end
		dust_update(dust, dt)
		if #birds > 0 then
			if flock.wait > 0 then flock.wait = flock.wait - dt
			else
				flock.x = flock.x + flock.vx * dt
				if flock.x > 860 then flock.x = -120; flock.y = rnd(140, 420); flock.wait = rnd(5, 12) end
			end
			for _, b in ipairs(birds) do
				gui.set_position(b.n, v3(flock.x - b.ox, flock.y + b.oy + math.sin(t * 2 + b.ph) * 4))
				gui.set_scale(b.n, vmath.vector3(1, 0.6 + 0.4 * math.abs(math.sin(t * 8 + b.ph)), 1))
			end
		end
		for _, l in ipairs(leaves) do
			l.x = l.x + (l.vx + math.sin(t * 1.7 + l.ph) * 10) * dt
			l.y = l.y + l.vy * dt
			if l.y > 1260 or l.x < 420 then l.x = rnd(500, 740); l.y = rnd(620, 900) end
			gui.set_position(l.n, v3(l.x, l.y))
			gui.set_rotation(l.n, vmath.vector3(0, 0, (t * 90 + l.ph * 60) % 360))
		end
		for _, w in ipairs(windows) do
			gui.set_color(w.n, vmath.vector4(1, 0.72, 0.3, 0.62 + 0.25 * math.sin(t * w.sp + w.ph)))
		end
		for _, e in ipairs(eyes) do
			if e.wait > 0 then
				e.wait = e.wait - dt
				if e.wait <= 0 then place_eye(e); e.life = 0 end
			else
				e.life = e.life + dt
				local f = e.life / e.dur
				local a = math.min(1, f * 4, (1 - f) * 4)
				local blink = (math.sin(e.life * 2.3) > 0.97) and 0.1 or 1
				gui.set_color(e.n, vmath.vector4(1, 1, 1, math.max(0, a) * (night and 1 or 0.75)))
				gui.set_scale(e.n, vmath.vector3(1, blink, 1))
				if f >= 1 then e.wait = rnd(1.5, 5); gui.set_color(e.n, vmath.vector4(1, 1, 1, 0)) end
			end
		end
		for _, f in ipairs(flies) do
			local x = f.hx + math.sin(t * 0.7 + f.ph) * f.r
			local y = f.hy + math.cos(t * 0.9 + f.ph * 1.3) * f.r * 0.6
			gui.set_position(f.n, v3(x, y))
			gui.set_color(f.n, vmath.vector4(0.85, 1, 0.45, 0.35 + 0.55 * math.max(0, math.sin(t * 2.2 + f.ph))))
		end
	end
end

return M
