-- The living map: villagers on the roads, a carriage to the castle, the river
-- glinting, chimney smoke, birds, drifting leaves, eyes in the Hollow Wood, and
-- the light changing from golden morning to blue night with lit windows.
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
-- the Eastmarch: its own roads, traced from the art pack v4 map
local EM = require("game.eastmap")
for k, r in pairs(EM.ROUTES) do
	ROUTES["e_" .. k] = r
	local s, t = measure(r); LEN["e_" .. k] = { seg = s, total = t }
end

local function point_on(route, d)
	local r, L = ROUTES[route], LEN[route]
	if d <= 0 then return r[1][1], r[1][2], r[2][1] - r[1][1] end
	for i, l in ipairs(L.seg) do
		if d <= l then
			local f = d / l
			return r[i][1] + (r[i + 1][1] - r[i][1]) * f, r[i][2] + (r[i + 1][2] - r[i][2]) * f, r[i + 1][1] - r[i][1]
		end
		d = d - l
	end
	local n = #r
	return r[n][1], r[n][2], r[n][1] - r[n - 1][1]
end

local function fade_alpha(d, total, edge)
	return math.min(1, d / edge, (total - d) / edge)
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
	local walkers = {}
	for i = 1, count do
		local route = routes[(i - 1) % #routes + 1]
		local P = PEOPLE[math.random(#PEOPLE)]
		local h = P[3] * 0.9
		table.insert(walkers, { route = route, d = rnd(0, LEN[route].total), dir = (math.random() < 0.5) and 1 or -1,
			speed = rnd(8, 13), bob = rnd(0, 6), lift = h / 2, n = sprite(P[1], 0, 0, h * P[2], h, vmath.vector4(1, 1, 1, 0)) })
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
		carts[i] = { route = V[4], d = rnd(0, LEN[V[4]].total), dir = (math.random() < 0.5) and 1 or -1, speed = V[5],
			lift = h / 2 - 2, n = sprite(V[1], 0, 0, w, h, vmath.vector4(1, 1, 1, 0)) }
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
		local function move(a)
			local L = LEN[a.route].total
			a.d = a.d + a.dir * a.speed * dt
			if a.d > L or a.d < 0 then a.dir = -a.dir; a.d = math.max(0, math.min(L, a.d)) end
			local x, y, dx = point_on(a.route, a.d)
			local bob = a.bob and math.abs(math.sin(t * 9 + a.bob)) * 1.5 or 0
			gui.set_position(a.n, v3(x, y - bob - a.lift))
			gui.set_scale(a.n, vmath.vector3((dx * a.dir) >= 0 and 1 or -1, 1, 1))
			gui.set_color(a.n, vmath.vector4(1, 1, 1, fade_alpha(a.d, L, 18)))
		end
		for _, w in ipairs(walkers) do move(w) end
		for _, c in ipairs(carts) do move(c) end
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

function M.draw(slot, mode, stage)
	slot = math.min(slot or 2, 6)
	if mode == "east" then return draw_east(slot, stage) end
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

	-- villagers and a carriage
	local walkers = {}
	local count = deep and 1 or (night and 4 or 10)
	for i = 1, count do
		local route = WALK_ROUTES[(i - 1) % #WALK_ROUTES + 1]
		local P = PEOPLE[math.random(#PEOPLE)]
		local h = P[3]
		local w = {
			route = route, d = rnd(0, LEN[route].total), dir = (math.random() < 0.5) and 1 or -1,
			speed = rnd(9, 14), bob = rnd(0, 6), lift = h / 2,
			n = sprite(P[1], 0, 0, h * P[2], h, vmath.vector4(1, 1, 1, 0)),
		}
		table.insert(walkers, w)
	end
	local carts = {}
	if not night then
		for _, V in ipairs(VEHICLES) do
			local w, h = V[2], V[2] * V[3]
			table.insert(carts, { route = V[4], d = rnd(0, LEN[V[4]].total), dir = (math.random() < 0.5) and 1 or -1, speed = V[5],
				lift = h / 2 - 2, n = sprite(V[1], 0, 0, w, h, vmath.vector4(1, 1, 1, 0)) })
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
		local function move(a)
			local L = LEN[a.route].total
			a.d = a.d + a.dir * a.speed * dt
			if a.d > L or a.d < 0 then
				-- reached the end: turn round after a pause, sometimes take another road
				a.dir = -a.dir
				a.d = math.max(0, math.min(L, a.d))
			end
			local x, y, dx = point_on(a.route, a.d)
			local bob = a.bob and math.abs(math.sin(t * 9 + a.bob)) * 1.5 or 0
			gui.set_position(a.n, v3(x, y - bob - a.lift))
			local face = (dx * a.dir) >= 0 and 1 or -1
			gui.set_scale(a.n, vmath.vector3(face, 1, 1))
			gui.set_color(a.n, vmath.vector4(1, 1, 1, fade_alpha(a.d, L, 18)))
		end
		for _, w in ipairs(walkers) do move(w) end
		for _, c in ipairs(carts) do move(c) end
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
