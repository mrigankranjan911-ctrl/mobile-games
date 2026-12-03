-- Act 3 screens: travel, the realm map (Control / Allegiances / Supply), each house's bottom
-- sheet, the paths to the throne (plot, war, seals), the war room, foreign crowns, the throne
-- (the reign), and the realm's big moments (charter, succession, arrest, battle, endings).
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens
local function S() return sim.state() end
local RM, RG, IN = sim.realm, sim.reign, sim.intrigue
local CT = sim.cities
local WHITE = vmath.vector4(1, 1, 1, 1)
local INK_BAD = vmath.vector4(0.55, 0.12, 0.08, 1)
local INK_GOOD = vmath.vector4(0.15, 0.4, 0.1, 1)
local STANCE_COL = { ally = vmath.vector4(0.45, 0.85, 0.4, 1), crown = vmath.vector4(0.45, 0.65, 1, 1), neutral = vmath.vector4(0.8, 0.78, 0.72, 1) }
local STANCE_ICON = { ally = "ic3_ally", crown = "ic3_crownside", neutral = "ic3_neutral" }

local function money(v) return tostring(math.floor(v)) .. " crowns" end

------------------------------------------------------------------------------
-- TRAVEL
------------------------------------------------------------------------------
SC.travel = function(a)
	local st = S()
	ui.background("realm", 0.55)
	app.header("Travel", function() app.go("map") end)
	local here = st.city or "vale"
	ui.text("The road takes one time slot. You are in " .. sim.city_name(here) .. ".", 30, 150, 660, { font = F.small, color = C.dim })
	local dests = CT.destinations(st)
	local top = 196
	local y = ui.scroll_begin("travel", 0, top, 720, 1060)
	for _, c in ipairs(dests) do
		local L = CT.LIGHT[c]
		local full = CT.is_full(c)
		local banner = (c == "vale" and "hb_crown_jewel") or (c == "east" and "hb_eastmarch") or (c == "capital" and "hb_crown") or (L and L.banner)
		local sub = full and ((c == "vale" and "The Baroness's town. Your first home.") or (c == "east" and "Your march and Greywatch Keep.") or "The royal capital: the palace, the cathedral, the harbour.")
			or (L and L.desc)
		local who = {}
		for _, n in ipairs(st.npcs) do
			if n.alive and n.met and n.city == c and (n.status == "lover" or n.status == "spouse") then table.insert(who, n.first) end
		end
		if #who > 0 then sub = sub .. "  Your " .. (#who == 1 and "love" or "loves") .. " here: " .. table.concat(who, ", ") .. "." end
		local h = math.max(110, ui.text_height(sub, 470, F.small) + 60)
		local cur = c == here
		ui.button("", 30, y, 660, h, function()
			if cur then app.go("map") return end
			local over = sim.travel(c)
			app.save()
			if over then app.end_week() else app.go("map") end
		end, { style = cur and "wood" or "parchment", selected = cur, name = "go_" .. c })
		if banner then ui.icon(banner, 90, y + h / 2, 84, WHITE) end
		ui.ink(sim.city_name(c) .. (cur and "  (you are here)" or ""), 150, y + 14, 520, { font = F.bold, color = cur and C.text or C.ink })
		ui.ink(sub, 150, y + 50, 520, { font = F.small, color = cur and C.dim or C.ink2 })
		y = y + h + 12
	end
	ui.scroll_end(y - top)
end

------------------------------------------------------------------------------
-- THE REALM MAP
------------------------------------------------------------------------------
local LENSES = { { "allegiance", "Allegiances" }, { "control", "Control" }, { "supply", "Supply" } }
local MARKS = { "greymere", "stonewatch", "goldhaven", "silverwood", "greenvale", "southreach" }

local function stance_of(id)
	local st = S()
	local R = st.realm
	if R.war and R.war.control[id] then
		local c = R.war.control[id]
		return c == "you" and "ally" or (c == "crown" and "crown" or "neutral")
	end
	return RM.stance(id)
end

local function marker(id, x, y, label, sub, ring, icon, sel, cb)
	ui.button("", x - 60, y - 60, 120, 132, cb, { style = "ghost", name = "mk_" .. id })
	if ring then
		local r = ui.icon("circle", x, y, 92, ring)
		if sel then gui.animate(r, "scale", vmath.vector3(1.2, 1.2, 1), gui.EASING_INOUTSINE, 0.8, 0, nil, gui.PLAYBACK_LOOP_PINGPONG) end
	end
	ui.icon(icon, x, y, 76, WHITE)
	local lw = math.max(ui.str_w(F.small, label), sub and ui.str_w(F.small, sub) or 0) + 24
	ui.panel("dark", x - lw / 2, y + 40, lw, sub and 64 or 38)
	ui.text(label, x - lw / 2, y + 44, lw, { font = F.small, align = "center", color = C.gold })
	if sub then ui.text(sub, x - lw / 2, y + 72, lw, { font = F.small, align = "center", color = C.text }) end
end

local function realm_bg()
	local base = ui.bg_tex("realm")
	ui.img(base, -120, -213, 960, 1706, vmath.vector4(0.35, 0.33, 0.3, 1))
	ui.img(base, 0, 0, 720, 1280)
end

SC.realm = function(a)
	local st = S()
	local R = st.realm
	if not R then app.go("map") return end
	a.lens = a.lens or "allegiance"
	realm_bg()
	ui.panel("dark", -20, -20, 760, 200)
	ui.text(R.reign and "The Realm" or "The Realm of Aurenthal", 30, 22, 440, { font = F.head, color = C.gold })
	ui.button("Back", 560, 20, 140, 66, function() app.go(a.back or "map") end)
	local left = RM.actions_left()
	ui.text(R.reign and (RG.title() .. " of Aurenthal") or ("Realm actions this season: " .. left .. " / 3"), 30, 64, 520, { font = F.small, color = left > 0 and C.good or C.dim })
	for i, l in ipairs(LENSES) do
		ui.button(l[2], 20 + (i - 1) * 228, 104, 220, 66, function() a.lens = l[1]; app.refresh() end, { selected = a.lens == l[1], font = F.small })
	end
	-- the six houses
	for _, id in ipairs(MARKS) do
		local p = CT.REALM_POS[id]
		local H = RM.HOUSES[id]
		local h = R.houses[id]
		local label, sub, ring = H.name, nil, nil
		local s = stance_of(id)
		if a.lens == "allegiance" then
			sub = RM.STANCE_NAME[s] .. "  " .. (h.opinion >= 0 and "+" or "") .. h.opinion
			ring = STANCE_COL[s]
		elseif a.lens == "control" then
			local r = RM.ruler(id)
			if R.war then sub = ({ you = "Yours", crown = "The Crown's", neutral = "Holding out" })[R.war.control[id]] or ""
			else sub = (r and r.first or "") .. ", " .. h.troops .. " men" end
			ring = R.war and STANCE_COL[s] or vmath.vector4(0.95, 0.8, 0.45, 0.8)
		else
			local friendly = (R.war and R.war.control[id] == "you") or (not R.war and s ~= "crown")
			sub = friendly and "Your army can eat here" or "Hostile: your grain"
			ring = friendly and STANCE_COL.ally or STANCE_COL.crown
		end
		marker(id, p[1], p[2], label, sub, ring, H.banner, a.sel == id, function() a.sel = (a.sel == id) and nil or id; app.refresh() end)
		if a.lens == "allegiance" then ui.icon(STANCE_ICON[s], p[1] + 42, p[2] - 38, 40, WHITE) end
		if RM.visiting(id) then ui.icon("i_crown", p[1] - 42, p[2] - 38, 30, C.gold) end
	end
	-- the Crown, your march and the neighbours
	local cp = CT.REALM_POS.capital
	marker("capital", cp[1], cp[2], "Highcrown", R.reign and "Your capital" or "The King", vmath.vector4(0.95, 0.8, 0.45, 0.9), "hb_crown", a.sel == "capital",
		function() a.sel = (a.sel == "capital") and nil or "capital"; app.refresh() end)
	local ep = CT.REALM_POS.east
	marker("east", ep[1], ep[2], "The Eastmarch", "Yours", STANCE_COL.ally, "hb_eastmarch", false, function() a.sel = nil; app.refresh() end)
	for _, fid in ipairs(RM.FOREIGN_ORDER) do
		local p = CT.REALM_POS[fid]
		local f = R.foreign[fid]
		marker(fid, p[1], p[2], RM.FOREIGN[fid].name, "Relations " .. (f.rel >= 0 and "+" or "") .. f.rel, nil, RM.FOREIGN[fid].banner, a.sel == fid,
			function() a.sel = (a.sel == fid) and nil or fid; app.refresh() end)
	end
	-- armies on the map in time of war
	if R.war then
		for _, ar in ipairs(R.war.armies) do
			if ar.men > 0 and (ar.main or ar.royal) then
				local p = ar.region == "crownlands" and cp or (ar.region == "east" and ep) or CT.REALM_POS[ar.region]
				if p then
					local fig = ar.side == "you" and "army_you_4" or "army_roy_4"
					ui.icon(fig, p[1] + (ar.side == "you" and -70 or 70), p[2] + 10, 70, WHITE)
				end
			end
		end
	end
	if a.sel then
		app.realm_sheet(a)
	else
		local by = 1150
		ui.button("Paths to power", 20, by, 330, 96, function() app.go("paths") end, { font = F.bold, name = "paths" })
		if R.reign then ui.button("The Throne", 370, by, 330, 96, function() app.go("throne") end, { font = F.bold })
		elseif R.war then ui.button("War room", 370, by, 330, 96, function() app.go("warroom") end, { font = F.bold, tint = vmath.vector4(1, 0.7, 0.6, 1) })
		else ui.button("All houses", 370, by, 330, 96, function() app.go("houses") end, { font = F.bold }) end
		if not st.tutorial.realm then
			st.tutorial.realm = true
			app.msg("The realm map. Each banner is a great house. Tap one to see where it stands and why - and what you can do about it.\n\n" ..
				"Lenses: Allegiances (with you, with the Crown, neutral), Control (who holds what) and Supply (where your army can eat).\n\n" ..
				"You have three realm actions a season, on top of the Eastmarch council.", "info", "The realm")
		end
	end
	app.show_toasts()
end

local function act(text, mood, scene)
	app.save()
	app.msg(text, mood, nil, function() app.refresh() end, scene)
end

-- the bottom sheet for a house, a neighbour or the capital
function app.realm_sheet(a)
	local st = S()
	local R = st.realm
	if not R then app.go("map") return end
	local id = a.sel
	local y0 = 700
	ui.panel("parchment", 10, y0, 700, 1280 - y0 + 20)
	ui.button("x", 640, y0 + 10, 60, 60, function() a.sel = nil; app.refresh() end, { style = "parchment", font = F.head })
	-- three realm actions a season, as Duke or as King
	local acts = RM.actions_left() > 0
	if RM.HOUSES[id] then
		local H, h = RM.HOUSES[id], R.houses[id]
		local r = RM.ruler(id)
		if r then ui.portrait(r.p, 34, y0 + 24, 120) end
		ui.ink("House " .. H.family .. " of " .. H.name, 170, y0 + 20, 460, { font = F.bold })
		local s = stance_of(id)
		ui.ink((r and (r.prof .. " " .. r.first) or "") .. "  -  " .. RM.STANCE_NAME[s], 170, y0 + 56, 460, { fit = true, font = F.small, color = s == "ally" and INK_GOOD or (s == "crown" and INK_BAD or C.ink2) })
		ui.ink("Opinion of you " .. h.opinion .. "  -  Loyal to the Crown " .. h.loyalty .. (h.pledged and "  -  Pledged to you" or ""), 170, y0 + 86, 470, { font = F.small, color = C.ink2 })
		local reasons = RM.top_reasons(id, 3)
		local rs = {}
		for _, x in ipairs(reasons) do table.insert(rs, x.t .. " " .. (x.v > 0 and "+" or "") .. x.v) end
		local txt = "Wants: " .. H.demand .. (h.demand_met and " (met)" or "") ..
			"\nMotive: " .. (h.motive_known and H.motive or "unknown - spy, or win a friend in the house") ..
			"\nRed line: " .. ((h.redline_known or h.motive_known) and H.redline or "rumoured...") ..
			"\nBrings: " .. H.brings ..
			(#rs > 0 and ("\nWhy: " .. table.concat(rs, "; ")) or "")
		local th = ui.text_height(txt, 640, F.small)
		ui.ink(txt, 34, y0 + 152, 650, { font = F.small })
		local by = y0 + 162 + th
		if R.reign then
			-- as King: court them, summon their family, or ride there yourself
			local B = {
				{ "Envoy and gift (" .. RM.ENVOY_COST .. ")", function() act(RM.envoy(id)) end, acts and RM.can_pay(RM.ENVOY_COST) },
				{ "Invite to Highcrown (60)", function() act(RM.invite(id)) end, acts and not RM.visiting(id) },
				{ "Travel there", function() local over = sim.travel(id); app.save(); if over then app.end_week() else app.go("map") end end, true },
			}
			for i, b in ipairs(B) do
				local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
				ui.button(b[1], 30 + col * 335, by + row * 86, 325, 76, b[2], { enabled = b[3] ~= false, font = F.small, name = "rs_" .. i })
			end
			return
		end
		local B = {
			{ "Envoy and gift (" .. RM.ENVOY_COST .. ")", function() act(RM.envoy(id)) end, acts and RM.can_pay(RM.ENVOY_COST) },
			{ "Spy on them (" .. RM.SPY_COST .. ")", function()
				if not RM.spymaster() then app.go("spymaster", { back = a }) return end
				act(RM.spy(id)) end, acts },
			{ h.demand_met and "Demand met" or H.fulfil.label, function() act(RM.fulfil(id)) end, acts and not h.demand_met and RM.can_pay(H.fulfil.cost) },
			{ h.pledged and "Pledged to you" or "Seek a secret pledge", function() act(RM.pledge(id)) end, acts and not h.pledged },
			{ "Invite to Highcrown (60)", function() act(RM.invite(id)) end, acts and not RM.visiting(id) },
			{ "Travel there", function() local over = sim.travel(id); app.save(); if over then app.end_week() else app.go("map") end end, true },
		}
		if h.secret then table.insert(B, 5, { "Blackmail (" .. h.secret:sub(1, 14) .. "...)", function() act(RM.blackmail(id)) end, acts }) end
		for i, b in ipairs(B) do
			local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
			ui.button(b[1], 30 + col * 335, by + row * 86, 325, 76, b[2], { enabled = b[3] ~= false, font = F.small, name = "rs_" .. i })
		end
	elseif RM.FOREIGN[id] then
		local Fo, f = RM.FOREIGN[id], R.foreign[id]
		local ruler = Fo.ruler and RM.npc_by_p(Fo.ruler)
		if ruler then ui.portrait(ruler.p, 34, y0 + 24, 120) end
		ui.ink(Fo.name, 170, y0 + 20, 460, { font = F.bold })
		ui.ink("Relations " .. f.rel .. (f.wed and "  -  bound to you by marriage" or ""), 170, y0 + 56, 460, { font = F.small, color = C.ink2 })
		local by = y0 + 160
		for _, o in ipairs(Fo.offers) do
			local th = ui.text_height(o.text, 640, F.small)
			ui.ink(o.label .. ":", 34, by, 640, { font = F.bold })
			ui.ink(o.text, 34, by + 34, 640, { font = F.small })
			by = by + th + 44
		end
		local B = { { "Send an embassy (150)", function() act(RM.foreign_envoy(id)) end, acts and RM.can_pay(150) } }
		for _, o in ipairs(Fo.offers) do
			table.insert(B, { "Accept: " .. o.label, function()
				app.popup({ title = o.label, text = o.text .. "\n\nAccept these terms?", buttons = { { "Accept", function() act(RM.take_aid(id, o.id)) end }, { "No" } } })
			end, acts and RM.aid_ok(id) and not (f.aid and f.aid[o.id]) })
		end
		if id ~= "aelthir" or R.reign then
			table.insert(B, { "Travel there", function() local over = sim.travel(id); app.save(); if over then app.end_week() else app.go("map") end end, true })
		end
		for i, b in ipairs(B) do
			local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
			ui.button(b[1], 30 + col * 335, by + row * 86, 325, 76, b[2], { enabled = b[3] ~= false, font = F.small })
		end
	elseif id == "capital" then
		local king = IN.by_role("king")
		local q = IN.by_role("queen")
		ui.ink(R.reign and "Highcrown, your capital" or "Highcrown, the King's city", 40, y0 + 24, 600, { font = F.bold })
		local lines = {}
		if R.reign then table.insert(lines, RG.verdict())
		else
			if king and king.alive then table.insert(lines, "King Aldemar is " .. (R.king_health > 70 and "hale" or (R.king_health > 40 and "ageing" or "ailing")) .. ". The royal army: about 3200 men under Marshal Gerrold.") end
			if q then table.insert(lines, "Queen " .. q.first .. (q.status == "lover" and " is your lover." or ".")) end
			table.insert(lines, "Whispers at court: " .. IN.I().suspicion .. "/100.")
		end
		ui.ink(table.concat(lines, "\n"), 40, y0 + 70, 640, { font = F.small })
		ui.button("Travel to Highcrown", 40, y0 + 220, 640, 84, function() local over = sim.travel("capital"); app.save(); if over then app.end_week() else app.go("map") end end, { font = F.small })
	end
end

-- a list of all the houses (small screens, small fingers)
SC.houses = function()
	local st = S()
	local R = st.realm
	if not R then app.go("map") return end
	ui.background("throne_room", 0.6)
	app.header("The great houses", function() app.go("realm") end)
	local top = 150
	local y = ui.scroll_begin("houses", 0, top, 720, 1110)
	for _, id in ipairs(RM.ORDER) do
		local H, h = RM.HOUSES[id], R.houses[id]
		local s = RM.stance(id)
		ui.button("", 30, y, 660, 120, function() app.go("realm", { sel = id }) end, { style = "parchment", name = "h_" .. id })
		ui.icon(H.banner, 86, y + 60, 84, WHITE)
		ui.ink(H.name .. " (" .. H.family .. ")", 140, y + 14, 520, { font = F.bold })
		ui.ink(RM.STANCE_NAME[s] .. "  -  opinion " .. h.opinion .. "  -  " .. h.troops .. " men" .. (h.pledged and "  -  pledged" or ""), 140, y + 52, 520,
			{ font = F.small, color = s == "ally" and INK_GOOD or (s == "crown" and INK_BAD or C.ink2) })
		local r = RM.top_reasons(id, 1)[1]
		if r then ui.ink(r.t, 140, y + 84, 520, { font = F.small, color = C.ink2 }) end
		y = y + 132
	end
	ui.scroll_end(y - top)
end

-- choose a spymaster
SC.spymaster = function(a)
	ui.background("loc_hc_inn", 0.6)
	app.header("A spymaster", function() app.go("realm", a.back) end)
	ui.text("Someone clever who trusts you - or Madam Sable of the Low Quarter, for a fee.", 30, 150, 660, { font = F.small })
	local y = 220
	local list = RM.spymaster_candidates()
	if #list == 0 then ui.text("Nobody you trust enough. Win the friendship of Kestra, Hesper, Delphine or Elsa, or find Madam Sable in Highcrown's market.", 30, y, 660, { color = C.dim }) end
	for _, n in ipairs(list) do
		ui.button("", 40, y, 640, 120, function()
			local t, m = RM.hire_spymaster(n); app.save(); app.msg(t, m, "Spymaster", function() app.go("realm", a.back) end)
		end, { style = "parchment" })
		ui.portrait(n.p, 56, y + 12, 96)
		ui.ink(sim.full_name(n), 170, y + 18, 480, { fit = true, font = F.bold })
		ui.ink(n.prof .. (n.role == "poisoner" and " - 300 crowns" or ""), 170, y + 58, 480, { fit = true, font = F.small, color = C.ink2 })
		y = y + 136
	end
end

------------------------------------------------------------------------------
-- PATHS TO POWER: the regency plot, war, marriage and the seals
------------------------------------------------------------------------------
SC.paths = function()
	local st = S()
	local R = st.realm
	if not R then app.go("map") return end
	ui.background("throne_room", 0.62)
	app.header("Paths to power", function() app.go("realm") end)
	local top = 150
	local y = ui.scroll_begin("paths", 0, top, 720, 1110)
	local function card(title, body, buttons, scene)
		local th = ui.text_height(body, 600, F.small)
		local h = th + 120 + (scene and 210 or 0) + (#buttons > 0 and 90 or 0)
		ui.panel("parchment", 30, y, 660, h)
		local yy = y + 20
		if scene then ui.img(ui.scene_tex(scene), 50, yy, 620, 200); yy = yy + 210 end
		ui.ink(title, 60, yy, 600, { font = F.head })
		ui.ink(body, 60, yy + 50, 600, { font = F.small })
		for i, b in ipairs(buttons) do
			ui.button(b[1], 50 + (i - 1) * (620 / #buttons), yy + 60 + th, 620 / #buttons - 10, 78, b[2], { enabled = b[3] ~= false, font = F.small, name = b.name })
		end
		y = y + h + 16
	end
	if R.reign then
		card("You rule", RG.verdict() .. "\n\nThe throne is yours to keep. Watch the houses - a house that hates you will rise.", { { "The Throne", function() app.go("throne") end } }, "ev_coronation")
		ui.scroll_end(y - top)
		return
	end
	-- A: the regency
	local son = RM.queens_son()
	local q = IN.by_role("queen")
	local P = R.plot
	local body
	if R.king_dead then body = "The King is dead."
	elseif P.stage == 1 then body = "The plot is in motion (" .. ({ poison = "poison", hunt = "a hunting accident", fever = "a slow fever" })[P.means] .. "). Odds about " .. math.floor(RM.plot_odds() * 100) .. "%. Whispers at court: " .. IN.I().suspicion .. "/100."
	else
		body = (son and ("Your son " .. son.first .. " is raised as the King's own heir. ") or "You have no son the court believes is the King's. (A child by the Queen, raised as royal.) ") ..
			"If the King died, the Queen would claim the regency; four of seven seals would make it so, and she would make you Chancellor."
	end
	card("The Queen's regency", body, {
		{ P.stage == 1 and "Call it off" or "Plot the King's death", function()
			if P.stage == 1 then local t, m = RM.plot_abort(); app.save(); app.msg(t, m, nil, function() app.refresh() end) else app.go("plot", { step = 1 }) end
		end, not R.king_dead and (P.stage == 1 or RM.actions_left() > 0), name = "plot" },
	}, "ev3_regency")
	-- B: war
	local pledges, allies = 0, 0
	for _, id in ipairs(RM.ORDER) do
		if R.houses[id].pledged then pledges = pledges + 1 end
		if RM.stance(id) == "ally" then allies = allies + 1 end
	end
	card("Open war", R.war and ("The war has begun. Defeat the royal army and hold Highcrown for two seasons.") or
		("Your own army: about " .. RM.your_strength() .. " men" .. ((R.allied_troops or 0) > 0 and (", plus " .. R.allied_troops .. " foreign allies") or "") ..
		". Houses that ride with you bring most of their levies." ..
		" Pledged houses: " .. pledges .. ". Houses with you: " .. allies .. " of six.\n\nWhen you declare, every house chooses: with you, with the Crown, or neutral. Win by beating the royal army and holding Highcrown for two seasons."),
		{ R.war and { "War room", function() app.go("warroom") end } or
			{ "Declare war on the Crown", function()
				app.popup({ title = "Declare war?", text = "There is no going back. Every house will choose a side.", buttons = {
					{ "Raise the banner", function() local t, m, sc = RM.declare(); app.save(); app.msg(t, m, "War", function() app.go("warroom") end, sc) end },
					{ "Not yet" } } })
			end, RM.can_declare() and RM.actions_left() > 0, name = "declare" } }, "ev3_muster")
	-- C: marriage and the seals
	local wives = #sim.spouses()
	local conc = #RM.concubines()
	local votes, yes = RM.seal_vote("abdication")
	local claim = (R.claim or 0) > 0
	for _, n in ipairs(sim.spouses()) do if n.role == "princess" or n.royal_blood then claim = true end end
	card("Marriage and the seals", "Wives " .. wives .. " / " .. RM.MAX_WIVES .. ", concubines " .. conc .. " / 5. " ..
		(claim and "Through your wife you have a claim to the throne. " or "You have no claim yet: marry a princess, or Lady Evangeline of Greymere (royal blood). ") ..
		"\n\nFive seals of seven and a valid claim can make the King lay down his crown without a drop of blood. Seals that would vote with you now: " .. yes .. " / 7.",
		{ { "Call the seals", function()
			local t
			if not claim then t = "Without a claim, the seals have nothing to vote for." elseif yes < 5 then t = "Only " .. yes .. " seals would vote with you. You need five."
			else
				app.popup({ title = "The council of seals", scene = "ev3_council", text = "The seven seals are laid on the table. " .. yes .. " for you.\n\nThe King has no choice.", buttons = {
					{ "Accept the crown", function() RM.reach("lawful"); app.save(); app.realm_ending("lawful") end } } })
				return
			end
			app.msg(t, "bad", "The seals")
		end, not R.king_dead, name = "seals" } }, "ev3_council")
	ui.scroll_end(y - top)
end

-- the plot: means, agent, moment
SC.plot = function(a)
	local st = S()
	ui.background("loc_hc_inn", 0.7)
	app.header("The plot", function() app.go("paths") end)
	local y = 160
	if a.step == 1 then
		ui.text("How will the King die?", 30, y, 660, { font = F.head, color = C.gold }); y = y + 60
		for _, m in ipairs(RM.MEANS) do
			local agents = RM.agent_candidates(m.id)
			ui.button("", 30, y, 660, 150, function() app.go("plot", { step = 2, means = m.id }) end, { style = "parchment", enabled = #agents > 0, name = "means_" .. m.id })
			ui.ink(m.name, 60, y + 18, 600, { font = F.bold })
			ui.ink(m.needs .. ". " .. (#agents > 0 and (#agents .. " who could do it.") or "Nobody you trust can do this."), 60, y + 58, 600, { font = F.small })
			y = y + 166
		end
	elseif a.step == 2 then
		ui.text("Who will do it?", 30, y, 660, { font = F.head, color = C.gold }); y = y + 60
		for _, n in ipairs(RM.agent_candidates(a.means)) do
			ui.button("", 30, y, 660, 120, function() app.go("plot", { step = 3, means = a.means, agent = n.id }) end, { style = "parchment", name = "agent_" .. n.id })
			ui.portrait(n.p, 46, y + 12, 96)
			ui.ink(sim.full_name(n), 160, y + 18, 500, { fit = true, font = F.bold })
			ui.ink(n.prof .. (n.role == "poisoner" and " - 400 crowns, no questions" or (" - loves you (" .. math.floor(n.affection) .. ")")), 160, y + 58, 500, { fit = true, font = F.small })
			y = y + 136
		end
	else
		ui.text("When?", 30, y, 660, { font = F.head, color = C.gold }); y = y + 60
		for _, mo in ipairs(RM.MOMENTS) do
			ui.button("", 30, y, 660, 140, function()
				local t, m = RM.plot_start(a.means, a.agent, mo.id)
				app.save()
				app.msg(t, m, "The plot", function() app.go("paths") end, "ev3_poison")
			end, { style = "parchment", name = "moment_" .. mo.id })
			ui.ink(mo.name, 60, y + 18, 600, { font = F.bold })
			ui.ink(mo.text, 60, y + 58, 600, { font = F.small })
			y = y + 156
		end
		ui.text("Each step raises the whispers at court (now " .. IN.I().suspicion .. "/100).", 30, y + 10, 660, { font = F.small, color = C.bad })
	end
end

------------------------------------------------------------------------------
-- THE WAR ROOM
------------------------------------------------------------------------------
SC.warroom = function()
	local st = S()
	local R = st.realm
	if not R then app.go("map") return end
	local W = R.war
	if not W then app.go("realm") return end
	ui.background("siege_lines", 0.45)
	app.header("War room", function() app.go("realm") end)
	local a = RM.army("you", true)
	local royal = RM.army("crown", true)
	local y = 150
	ui.panel("parchment", 20, y, 680, 300)
	ui.ink("Your army: " .. (a and a.men or 0) .. " men, in " .. (a and RM.REGION_NAME[a.region] or "-"), 44, y + 20, 640, { font = F.bold })
	ui.ink("The royal army: " .. (royal and (royal.men .. " men, in " .. RM.REGION_NAME[royal.region]) or "broken"), 44, y + 60, 640, { font = F.small })
	local lines = {}
	for _, id in ipairs(RM.ORDER) do table.insert(lines, RM.HOUSES[id].name .. ": " .. ({ you = "yours", crown = "the Crown's", neutral = "neutral" })[W.control[id]]) end
	ui.ink(table.concat(lines, ",  "), 44, y + 100, 640, { font = F.small, color = C.ink2 })
	ui.ink("Highcrown held: " .. W.held .. " / 2 seasons. Grain: " .. (st.prov and st.prov.food or 0) .. ". Treasury: " .. RM.purse() .. ".", 44, y + 230, 640, { font = F.small })
	y = y + 320
	if not a then return end
	ui.text("March (one region a season):", 30, y, 660, { font = F.bold, color = C.gold }); y = y + 46
	local adj = RM.ADJ[a.region]
	for i, r in ipairs(adj) do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local sel = W.orders == r
		ui.button(RM.REGION_NAME[r] .. (W.control[r] == "you" and " (yours)" or ""), 20 + col * 345, y + row * 84, 335, 74, function()
			W.orders = r; RM.war_orders(r); app.save(); app.refresh()
		end, { selected = sel, font = F.small, name = "march_" .. r })
	end
	y = y + math.ceil(#adj / 2) * 84 + 20
	if W.control[a.region] ~= "you" and not W.sieges[a.region] then
		ui.text("Lay siege to " .. RM.REGION_NAME[a.region] .. ":", 30, y, 660, { font = F.bold, color = C.gold }); y = y + 46
		for i, sg in ipairs(RM.SIEGE) do
			local col = (i - 1) % 2
			local row = math.floor((i - 1) / 2)
			local x, yy = 20 + col * 345, y + row * 200
			ui.button("", x, yy, 335, 190, function()
				local t, m = RM.siege(a.region, sg.id)
				app.save()
				app.msg(t, m, sg.name, function() app.refresh() end, sg.id == "storm" and "ev3_storm" or "ev3_siege")
			end, { style = "parchment", name = "siege_" .. sg.id })
			ui.img(ui.scene_tex(sg.card), x + 10, yy + 10, 315, 110)
			ui.ink(sg.name, x + 16, yy + 124, 305, { font = F.bold })
			ui.ink(sg.text, x + 16, yy + 156, 305, { font = F.small })
		end
	elseif W.sieges[a.region] then
		ui.text("Your siege lines hold round " .. RM.REGION_NAME[a.region] .. " (" .. W.sieges[a.region].left .. " more season" .. (W.sieges[a.region].left == 1 and "" or "s") .. ").", 30, y, 660, { font = F.small })
	end
end

------------------------------------------------------------------------------
-- THE THRONE: the reign
------------------------------------------------------------------------------
local function dials(y)
	local G = RG.G()
	local st = S()
	local p = st.player
	ui.panel("dark", 10, y, 700, 208)
	ui.text("Exchequer " .. money(G.treasury), 28, y + 10, 360, { font = F.bold, color = G.treasury >= 0 and C.coin or C.bad })
	ui.text("Grain " .. G.grain .. "   Levies " .. G.army, 380, y + 14, 310, { font = F.small, color = C.text, align = "right" })
	ui.text("Your purse " .. st.coin .. "c  -  Health " .. p.hp .. "/" .. sim.maxhp() .. "  -  Age " .. sim.player_age() ..
		"  -  Season " .. G.seasons, 28, y + 48, 660, { font = F.small, color = C.dim })
	local bars = { { "Stability", G.stability, C.info }, { "Legitimacy", G.legitimacy, C.gold }, { "The people", G.people, C.good }, { "Your stress", G.stress, C.bad } }
	for i, b in ipairs(bars) do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		ui.bar(28 + col * 340, y + 88 + row * 58, 322, 46, b[2], 100, b[3], b[1] .. " " .. b[2])
	end
end

-- a row button inside a scroll region: title, text, and why not
local function row_button(y, title, text, ok, why, fn, name, icon, good)
	local tx = icon and 120 or 37
	local tw = icon and 570 or 650
	local body = ok and text or why
	local th = ui.text_height(body, tw - 10, F.small)
	local h = math.max(icon and 104 or 0, th + 66)
	ui.button("", 15, y, 690, h, fn, { style = "parchment", enabled = ok, name = name })
	if icon then ui.img(ui.ui_tex(icon), 26, y + (h - 84) / 2, 84, 84) end
	ui.ink(title, tx, y + 12, tw, { font = F.bold, color = (ok or good) and C.ink or C.ink2 })
	ui.ink(body, tx, y + 48, tw - 10, { font = F.small, color = good and INK_GOOD or (ok and C.ink2 or INK_BAD) })
	return y + h + 12
end

local function section(y, t)
	ui.text(t, 25, y + 6, 680, { font = F.head, color = C.gold })
	return y + 56
end

local function after_msg()
	local G = RG.G()
	if G and G.pending_captive then app.captive_popup() else app.refresh() end
end

-- 1.4: the builder's plans for Greater Highcrown
local function hcb_thumb(name)
	local id = "hcb_" .. name
	return ui.texture(id, "/assets/hcb/" .. name .. ".png"), id
end
SC.build = function(a)
	local st = S()
	local HB = sim.hcbuild
	local G = RG.G()
	ui.background("throne_room", 0.55)
	app.header("Building Highcrown", function()
		if a.back == "throne" then app.go("throne", { tab = "council" }) else app.go("map") end
	end)
	if not G then
		ui.text("Only a king builds the capital.", 30, 200, 660, { color = C.dim })
		return
	end
	local H = HB.H()
	local n = HB.count()
	local era = HB.era() == "marble" and "A city of marble." or ("The marble city at " .. HB.MARBLE_AT .. " builds, with a monument among them.")
	ui.panel("dark", 10, 140, 700, 150)
	ui.text("Exchequer " .. G.treasury .. " crowns.   Built " .. n .. " of " .. HB.TOTAL .. ".   Quarters " .. H.quarters .. " of " .. HB.QUARTERS .. ".", 30, 152, 660, { font = F.small, color = C.gold })
	ui.text(era .. " A new quarter grows with every " .. HB.QUARTER_EVERY .. " builds. Improvements take " .. HB.IMPROVE_SEASONS .. " seasons, new buildings " .. HB.NEW_SEASONS .. ", monuments " .. HB.MONUMENT_SEASONS .. " (one at a time).", 30, 190, 660, { font = F.small })
	local top = 300
	local y = ui.scroll_begin("hc_build", 0, top, 720, 1120 - top)
	local function row(id)
		local d, what, cost, seasons, ok, why = HB.next(id)
		local cur
		if d.kind == "improve" then cur = d.names[HB.level(id)] else cur = d.name end
		local spr = HB.sprite(id) or (d.kind == "improve" and (id .. "_" .. HB.level(id))) or id
		if id == "golden_palace" then spr = "golden_palace" elseif id == "colosseum" then spr = "colosseum" end
		local title, body
		if what and (ok or (why and not why:find("Building") and why ~= "Finished" and why ~= "Built")) then
			title = (d.kind == "improve" and (cur .. "  ->  " .. what) or what) .. "  (" .. cost .. ", " .. seasons .. " seasons)"
			local g = d.kind == "improve" and d.gives[HB.level(id)] or d.gives
			body = ok and g or (why .. ".  " .. g)
		else
			title = cur
			body = why or ""
		end
		local th = ui.text_height(body, 470, F.small)
		local h = math.max(150, th + 70)
		ui.button("", 15, y, 690, h, function()
			local t, m = HB.start(id); app.save(); app.msg(t, m, d.name or cur, function() app.refresh() end)
		end, { style = "parchment", enabled = ok == true, name = "hb_" .. id })
		local tex, tid = hcb_thumb(spr)
		local tw, tth = ui.tex_dims(tid)
		if tex and tw then
			local bw = 170
			local bh = math.min(130, bw * tth / tw)
			bw = bh * tw / tth
			ui.img(tex, 25 + (170 - bw) / 2, y + (h - bh) / 2, bw, bh)
		end
		ui.ink(title, 205, y + 12, 490, { font = F.bold, color = ok and C.ink or C.ink2, fit = true })
		ui.ink(body, 205, y + 52, 480, { font = F.small, color = (why == "Built" or why == "Finished") and INK_GOOD or (ok and C.ink2 or INK_BAD) })
		y = y + h + 10
	end
	y = section(y, "The city's own buildings")
	for _, d in ipairs(HB.IMPROVE) do row(d.id) end
	y = section(y, "New buildings")
	for _, d in ipairs(HB.NEW) do row(d.id) end
	y = section(y, "Monuments")
	for _, d in ipairs(HB.MONUMENTS) do row(d.id) end
	y = y + 20
	ui.scroll_end(y - top)
end

SC.throne = function(a)
	local st = S()
	local G = RG.G()
	if not G then app.go("map") return end
	RG.fill(G)
	a.tab = a.tab or (G.crisis and not G.crisis.choice and "crisis") or (#G.troubles > 0 and "troubles") or "council"
	ui.background("throne_room", 0.5)
	app.header(RG.title() .. "'s desk", function() app.go("map") end)
	dials(144)
	local tabs = { { "council", "Decrees" }, { "troubles", "Troubles" }, { "works", "Works" }, { "court", "Court" }, { "crisis", "Crisis" }, { "ledger", "Ledger" } }
	for i, t in ipairs(tabs) do
		local badge = (t[1] == "court" and #G.docket > 0) or (t[1] == "crisis" and G.crisis and not G.crisis.choice) or (t[1] == "troubles" and #G.troubles > 0)
		local x = 6 + (i - 1) * 118
		ui.button(t[2], x, 360, 112, 64, function() a.tab = t[1]; app.refresh() end, { selected = a.tab == t[1], font = F.small, name = "tab_" .. t[1] })
		if badge then ui.icon("circle", x + 100, 366, 22, C.bad) end
	end
	local top = 434
	local function pick_house(title, text, fn, filter)
		local btns = {}
		for _, id in ipairs(RM.ORDER) do
			if not filter or filter(id) then
				table.insert(btns, { RM.HOUSES[id].name .. " (" .. st.realm.houses[id].opinion .. ")", function() fn(id) end })
			end
		end
		table.insert(btns, { "Never mind" })
		app.popup({ title = title, text = text, buttons = btns })
	end
	if a.tab == "council" then
		ui.text("Decrees left this season: " .. G.decrees_left .. " / " .. (3 + sim.hcbuild.decree_bonus()), 24, top, 680, { font = F.small, color = G.decrees_left > 0 and C.good or C.dim })
		local y = ui.scroll_begin("throne_council", 0, top + 40, 720, 800)
		y = section(y, "Highcrown")
		y = row_button(y, "Build in Highcrown (" .. sim.hcbuild.count() .. " of " .. sim.hcbuild.TOTAL .. " built)", "The palace, the cathedral, the market, new buildings and great monuments: open the builder's plans.", true, nil, function()
			app.go("build", { back = "throne" })
		end, "city_build")
		for _, c in ipairs(RG.CITY) do
		if not (c.id == "market" or c.id == "harbour" or c.id == "guildhall") then
			local lvl = G.city[c.id] or 0
			local ok, why = RG.can_improve(c.id)
			local title = c.name .. "  [" .. lvl .. "/" .. RG.CITY_MAX .. "]" .. (lvl < RG.CITY_MAX and ("  (" .. RG.city_cost(c.id) .. ")") or "")
			y = row_button(y, title, c.text, ok, why == "Finished" and (c.text .. " Fully built.") or why, function()
				local t, m = RG.improve(c.id); app.save(); app.msg(t, m, c.name, after_msg)
			end, "city_" .. c.id)
		end
		end
		y = section(y, "Royal decrees")
		local function decree_row(d)
			local ok, why = RG.can_decree(d)
			local done = d.max and (G.projects[d.id] or 0) >= d.max
			local label = d.name .. ((d.cost or 0) > 0 and not d.id:find("grain") and ("  (" .. d.cost .. ")") or "")
			y = row_button(y, label, d.text, ok, done and "Built." or why, function()
				if d.pick_house then
					pick_house(d.name, d.text, function(id)
						local t, m = RG.decree(d.id, id); app.save(); app.msg(t, m, d.name, after_msg)
					end, d.needs_seceded and function(id) return st.realm.houses[id].seceded end or nil)
					return
				end
				local t, m = RG.decree(d.id); app.save(); app.msg(t, m, d.name, after_msg)
			end, "dec_" .. d.id)
		end
		for _, d in ipairs(RG.DECREES) do decree_row(d) end
		for _, d in ipairs(RG.PROJECTS) do decree_row(d) end
		y = section(y, "From your own purse (" .. st.coin .. " coin)")
		for _, e in ipairs(RG.PERSONAL) do
			local ok, why = RG.can_personal(e)
			y = row_button(y, e.name .. "  (" .. e.cost .. " coin)", e.text, ok, why, function()
				local t, m = RG.personal(e.id); app.save()
				app.msg(t, m, e.name, function()
					if e.id == "tourney" then
						app.popup({ title = "Ride in the joust?", scene = "ev_tourney", text = "The lists are ready. A king who jousts is loved - or carried off on a shield.", buttons = {
							{ "Ride!", function() sim.start_combat("mercenary", { kind = "tourney", name = "A champion of the lists", tier = 3, power = sim.state().player.level + 1 }); app.go("combat", {}) end },
							{ "Watch from the stand" } } })
					else app.refresh() end
				end, e.scene)
			end, "per_" .. e.id)
		end
		ui.scroll_end(y - (top + 40))
	elseif a.tab == "troubles" then
		local y = ui.scroll_begin("throne_troubles", 0, top, 720, 840)
		if #G.troubles == 0 then
			ui.text("No troubles in the duchies. The roads are safe, the dukes content. Enjoy it.", 30, y + 10, 660, { color = C.dim })
			y = y + 80
		end
		for i, t in ipairs(G.troubles) do
			local def = RG.TROUBLES[t.id]
			local L = def[t.sex]
			local th = ui.text_height(def.text, 640, F.small)
			local h = 300 + th + 4 * 84
			ui.panel("parchment", 10, y, 700, h)
			ui.img(ui.scene_tex(def.scene), 30, y + 20, 440, 260)
			ui.portrait(L.p, 486, y + 20, 200)
			ui.img(ui.ui_tex(def.icon), 600, y + 172, 96, 96)
			ui.ink(def.name .. " in " .. RM.HOUSES[t.house].name, 30, y + 290, 660, { font = F.bold })
			ui.ink(L.first .. " " .. L.house .. ", " .. L.prof:lower() .. ".  Strength " .. string.rep("*", t.sev) .. "  -  " .. t.age .. " season" .. (t.age == 1 and "" or "s") .. " old.", 30, y + 324, 660, { font = F.small, color = C.ink2 })
			ui.ink(def.text, 30, y + 360, 640, { font = F.small })
			local by = y + 370 + th
			ui.button(t.rode == G.seasons and "You rode out this season" or "Ride out yourself (a fight, one time slot)", 30, by, 660, 74, function()
				if RG.ride_out(i) then app.save(); app.go("combat", {}) end
			end, { font = F.small, enabled = t.rode ~= G.seasons and st.slot <= st.slots_max, name = "tr_ride_" .. i })
			for k, men in ipairs(RG.FORCES) do
				local odds = math.floor(RG.trouble_odds(t, men) * 100)
				ui.button("Send " .. men .. " men (" .. odds .. "% to win, a decree)", 30, by + k * 84, 660, 74, function()
					local tt, m = RG.send_force(i, men); app.save(); app.msg(tt, m, def.name, after_msg)
				end, { font = F.small, enabled = G.decrees_left > 0 and G.army >= men, name = "tr_send_" .. i .. "_" .. k })
			end
			ui.button("Leave it to the duke (they will remember)", 30, by + 3 * 84, 660, 74, function()
				app.popup({ title = def.name, text = "Leave " .. RM.HOUSES[t.house].name .. " to deal with it alone? The duke pays half his dues for two seasons, and every house sees the Crown look away.",
					buttons = { { "Leave it", function() local tt, m = RG.ignore_trouble(i); app.save(); app.msg(tt, m, def.name, after_msg) end }, { "No" } } })
			end, { font = F.small, name = "tr_ignore_" .. i })
			y = y + h + 16
		end
		ui.text("Ride out yourself for the greatest honour: the leader is always taken alive. A force wins half the time with a captive. Every trouble left alone costs the duchy's love - and its dues.", 30, y + 4, 660, { font = F.small, color = C.dim })
		y = y + 140
		ui.scroll_end(y - top)
	elseif a.tab == "works" then
		ui.text("Great works take a year (four seasons) and a decree to begin. Two at a time.", 24, top, 680, { font = F.small, color = C.dim })
		local y = ui.scroll_begin("throne_works", 0, top + 40, 720, 800)
		for _, w in ipairs(RG.WORKS) do
			local x = G.np[w.id]
			local ok, why = RG.can_work(w)
			local status = x and (x.done and "Built." or ("Building: " .. x.left .. " season" .. (x.left == 1 and "" or "s") .. " left.")) or why
			local icon = x and not x.done and "np_crane" or w.icon
			y = row_button(y, w.name .. (x and "" or ("  (" .. w.cost .. ")")), w.gives, ok, (status or "") .. "\n" .. w.gives, function()
				local t, m = RG.start_work(w.id); app.save(); app.msg(t, m, w.name, after_msg)
			end, "np_" .. w.id, icon, x ~= nil)
			if x and x.done then ui.img(ui.ui_tex("np_laurel"), 640, y - 76, 56, 56) end
		end
		ui.scroll_end(y - (top + 40))
	elseif a.tab == "court" then
		local y = top + 10
		if #G.docket == 0 then ui.text("No petitions are waiting. The court is quiet - for now.", 30, y, 660, { color = C.dim }) end
		for _, pid in ipairs(G.docket) do
			local p = RG.petition(pid)
			local th = ui.text_height(p.text, 640, F.small)
			ui.panel("parchment", 10, y, 700, th + 80 + #p.opts * 84)
			ui.ink(p.title, 30, y + 16, 660, { font = F.bold })
			ui.ink(p.text, 30, y + 54, 660, { font = F.small })
			local by = y + 70 + th
			for k, o in ipairs(p.opts) do
				ui.button(o[1], 30, by, 660, 74, function() local t, m = RG.judge(pid, k); app.save(); app.msg(t, m, p.title, after_msg) end, { font = F.small, name = "pet_" .. k })
				by = by + 84
			end
			y = y + th + 96 + #p.opts * 84
		end
	elseif a.tab == "crisis" then
		local c = G.crisis
		if not c then ui.text("No crisis this season. Enjoy it.", 30, top + 10, 660, { color = C.dim })
		else
			local def = RG.CRISES[c.id]
			local text = def.text
			if c.house then text = RG.rebel_text(c) end
			ui.panel("parchment", 10, top, 700, 840)
			ui.img(ui.scene_tex(def.scene), 30, top + 20, 660, 300)
			ui.ink(def.title, 30, top + 330, 660, { font = F.head })
			local body = text .. (c.choice and ("\n\nYour orders: " .. def.opts[c.choice][1] .. ". You will know next season.") or "")
			ui.ink(body, 30, top + 380, 660, { font = F.small })
			if not c.choice then
				local by = top + 400 + ui.text_height(body, 660, F.small)
				for k, o in ipairs(def.opts) do
					local en = not o.needs or RG.built(o.needs)
					ui.button(o[1], 30, by, 660, 76, function() local t, m = RG.crisis_choose(k); app.save(); app.msg(t, m, def.title, after_msg) end,
						{ enabled = en, font = F.small, name = "cr_" .. k })
					by = by + 86
				end
			end
		end
	else
		local inc, out, net, food = RG.ledger()
		local y = ui.scroll_begin("throne_ledger", 0, top, 720, 840)
		local rows = #inc + #out + 1
		ui.panel("parchment", 10, y, 700, rows * 40 + 150)
		local yy = y + 20
		ui.ink("The exchequer, each season", 40, yy, 620, { font = F.bold }); yy = yy + 44
		for _, x in ipairs(inc) do ui.ink(x[1], 40, yy, 440, { font = F.small }); ui.ink("+" .. x[2], 460, yy, 200, { font = F.small, align = "right", color = INK_GOOD }); yy = yy + 40 end
		for _, x in ipairs(out) do ui.ink(x[1], 40, yy, 440, { font = F.small }); ui.ink("-" .. x[2], 460, yy, 200, { font = F.small, align = "right", color = INK_BAD }); yy = yy + 40 end
		ui.ink("Net", 40, yy + 6, 420, { font = F.bold }); ui.ink((net >= 0 and "+" or "") .. net, 460, yy + 6, 200, { font = F.bold, align = "right" })
		y = y + rows * 40 + 166
		local glines = "Grain: " .. G.grain .. " in the royal stores (room for " .. RG.grain_cap() .. "). +" .. food.grain_in .. " a season from the farms and the duchies, -" .. food.grain_out .. " eaten by the city and the army." ..
			"\n\nLevies: " .. G.army .. " men under arms. The duchies send " .. food.men_in .. " a season; a tenth go home each season."
		local gh = ui.text_height(glines, 640, F.small)
		ui.panel("parchment", 10, y, 700, gh + 50)
		ui.ink(glines, 34, y + 24, 640, { font = F.small })
		y = y + gh + 66
		-- what each duchy owes, and pays
		ui.panel("parchment", 10, y, 700, 70 + #RM.ORDER * 40)
		ui.ink("The duchies' dues (gold / grain / men)", 34, y + 20, 640, { font = F.bold })
		local dy = y + 62
		for _, id in ipairs(RM.ORDER) do
			local d = RG.dues(id)
			ui.ink(RM.HOUSES[id].name, 34, dy, 220, { font = F.small })
			ui.ink(d.gold .. " / " .. d.grain .. " / " .. d.men, 250, dy, 180, { font = F.small })
			ui.ink(d.mood, 430, dy, 250, { font = F.small, color = (d.mood:find("grudging") or d.mood:find("rebel") or d.mood:find("seceded")) and INK_BAD or (d.mood:find("lavish") or d.mood:find("generous")) and INK_GOOD or C.ink2 })
			dy = dy + 40
		end
		y = y + 86 + #RM.ORDER * 40
		ui.text("The royal tax:", 30, y, 660, { font = F.bold, color = C.gold })
		for i, t in ipairs(RG.TAX) do
			ui.button(t.name, 20 + (i - 1) * 230, y + 44, 220, 74, function() RG.set_tax(i); app.save(); app.refresh() end, { selected = G.tax == i, font = F.small, name = "tax_" .. i })
		end
		ui.text("Light taxes win the people and the houses; heavy ones fill the exchequer and empty their patience.", 30, y + 128, 660, { font = F.small, color = C.dim })
		y = y + 200
		ui.text("Your salary (paid into your own purse):", 30, y, 660, { font = F.bold, color = C.gold })
		for i, t in ipairs(RG.SALARY) do
			ui.button(t.name .. " " .. t.v, 20 + (i - 1) * 230, y + 44, 220, 74, function() RG.set_salary(i); app.save(); app.refresh() end, { selected = G.salary == i, font = F.small, name = "sal_" .. i })
		end
		ui.text(RG.SALARY[G.salary].text .. " Your purse pays for feasts, tourneys, hunts, weddings and everything you buy.", 30, y + 128, 660, { font = F.small, color = C.dim })
		y = y + 210
		ui.button("The realm map", 170, y, 380, 86, function() app.go("realm", { back = "throne" }) end, { font = F.small })
		y = y + 110
		ui.scroll_end(y - top)
	end
	app.show_toasts()
end

-- a leader taken alive: what to do with them
function app.captive_popup()
	local G = RG.G()
	local c = G and G.pending_captive
	if not c or app.has_popup() then return end
	local L = RG.TROUBLES[c.id][c.sex]
	local function done(t, m) app.save(); app.msg(t, m, L.first, function() app.refresh() end) end
	app.popup({ title = L.first .. " " .. L.house, portrait = L.p, mood = "info",
		text = L.first .. ", " .. L.prof:lower() .. ", kneels before your throne in chains. " ..
			(c.sex == "f" and "She lifts her chin and stares you down." or "He spits on your carpet.") .. "\n\nWhat is to be done?",
		buttons = {
			{ "Spare " .. (c.sex == "f" and "her" or "him") .. ": keep " .. (c.sex == "f" and "her" or "him") .. " at court", function() done(RG.keep_captive()) end },
			{ "Ransom (+200 to the exchequer)", function() done(RG.ransom_captive()) end },
			{ "Execute in the market square", function() done(RG.execute_captive()) end },
			{ "Send " .. (c.sex == "f" and "her" or "him") .. " to fight in the arena", function() done(sim.hcbuild.captive_to_arena()) end },
		} })
end

------------------------------------------------------------------------------
-- the realm's big moments (from the season's turn)
------------------------------------------------------------------------------
function app.realm_ending(id)
	local E = RM.ENDINGS[id]
	app.go("map")
	app.popup({ title = E.title, scene = E.scene, mood = E.final and "bad" or "level", text = RM.epilogue(id) .. (E.final and "\n\nYour house goes on through your heir - or you can begin a new life." or "\n\nYour reign begins. Open the Throne from the map."),
		buttons = { { E.final and "Go on" or "To the throne", function()
			if E.final then
				local h = sim.heir()
				if h and sim.succeed() then app.save(); app.go("map") else app.go("title") end
			else app.go("throne") end
		end } } })
end

function app.realm_event(ev, after)
	local st = S()
	local R = st.realm
	if ev.kind == "charter" then
		app.popup({ title = "The charter", scene = "ev3_charter", mood = "level",
			text = "The Eastmarch is whole again. In the great hall of Highcrown, before the banners of eight houses, King Aldemar hands you the charter: you are Duke of the Eastmarch, one of the seven seals of the realm.\n\n" ..
				"Then he smiles. \"And now, my lord Duke, the Crown has need of your soldiers. The Red Hand's last bands are in the north. Half your field army, for two seasons.\"",
			buttons = {
				{ "Agree - the Eastmarch rides with the Crown", function() local t, m = RM.charter_choice("agree"); app.save(); app.msg(t, m, "The charter", after) end },
				{ "Negotiate - a third, and silver for the rest", function() local t, m = RM.charter_choice("negotiate"); app.save(); app.msg(t, m, "The charter", after) end },
				{ "Refuse - the Eastmarch has bled enough", function() local t, m = RM.charter_choice("refuse"); app.save(); app.msg(t, m, "The charter", after) end } } })
	elseif ev.kind == "succession" then
		local cl = RM.claimants()
		local btns = {}
		local mine
		for _, c in ipairs(cl) do if c.yours then mine = c end end
		local votes, yes = RM.seal_vote("regency")
		local son = RM.queens_son()
		if mine then
			table.insert(btns, { "Crown your wife, " .. sim.npc(mine.npc).first, function() RM.reach("consort"); app.save(); app.realm_ending("consort") end })
		end
		if son then
			table.insert(btns, { "Back the Queen's regency (" .. yes .. " seals)", function()
				R.last_vote = yes
				if yes >= 4 then RM.reach("chancellor"); app.save(); app.realm_ending("chancellor")
				else
					R.king_dead = "lost_vote"
					app.save()
					app.msg("Only " .. yes .. " seals for the regency. The Princess is crowned, and the Queen retires to a convent. The new Queen remembers whose side you were on.\n\n(The war path is still open.)", "bad", "The seals", after, "ev3_council")
				end
			end })
		end
		table.insert(btns, { "Bend the knee to the new Queen", function()
			RM.deed({ loyal = 2, law = 1 }, "Bent the knee to the lawful heir")
			R.king_dead = "princess"
			app.save()
			app.msg("You kneel with the rest. The Princess is crowned, and remembers who knelt first.", "info", "The succession", after, "ev_coronation")
		end })
		app.popup({ title = "The King is dead", scene = "ev_funeral", mood = "bad",
			text = "The bells of Highcrown toll for King Aldemar" .. (ev.cause == "age" and ", who died in his sleep." or ".") .. " The realm holds its breath.\n\nWho will you back?", buttons = btns })
	elseif ev.kind == "arrest" then
		local agent = sim.npc(ev.agent)
		local odds = math.floor(math.min(0.85, 0.3 + sim.eff("cun") * 0.04 + sim.eff("cha") * 0.02) * 100)
		app.popup({ title = "Arrested", scene = "ev3_arrest", mood = "bad",
			text = (agent and agent.first or "Your agent") .. " is in the King's cells. Master Orrin will have your name by morning.",
			buttons = {
				{ "Deny everything (" .. odds .. "%)", function()
					if math.random() < odds / 100 then
						IN.I().suspicion = math.max(0, IN.I().suspicion - 10)
						if agent then agent.alive = false end
						app.save(); app.msg("Your word against a traitor's. The court believes the Duke. " .. (agent and agent.first or "Your agent") .. " hangs alone.", "info", "Arrested", after)
					else RM.reach("executed"); app.save(); app.realm_ending("executed") end
				end },
				{ "Flee to Aelthir tonight", function() RM.reach("fled"); app.save(); app.realm_ending("fled") end },
				{ "Have the agent silenced (200)", function()
					if RM.can_pay(200) and math.random() < 0.7 then
						RM.pay(200); if agent then agent.alive = false end
						app.save(); app.msg("A guard is paid. The prisoner is found dead in the morning. No names were given.", "bad", "Arrested", after)
					else RM.reach("executed"); app.save(); app.realm_ending("executed") end
				end } } })
	elseif ev.kind == "battle" then
		local W = R.war
		local a = RM.army("you", true)
		local foe = RM.army("crown", true)
		if not (W and a and foe) then after() return end
		local function go(tactic, duel)
			local won, ft, odds, lm, lt = RM.fight(a, foe, tactic, duel)
			local tn = {}
			for _, t in ipairs(RM.TACTICS) do tn[t.id] = t.name end
			if won and foe.men < 400 then W.control[a.region] = "you" end
			app.save()
			ui.shake(16); ui.vibrate(150)
			app.msg((won and "Victory! " or "Defeat. ") .. "You chose " .. tn[tactic] .. "; the Marshal chose " .. tn[ft] .. ".\n\nYou lost " .. lm .. " men; the Crown lost " .. lt .. ".",
				won and "good" or "bad", "The battle of " .. RM.REGION_NAME[a.region], after, won and "ev_victory" or "ev3_storm")
		end
		local btns = {}
		for _, t in ipairs(RM.TACTICS) do
			table.insert(btns, { t.name .. " - " .. t.text, function() go(t.id, ev.duel) end })
		end
		app.popup({ title = "Battle at " .. RM.REGION_NAME[a.region], scene = "ev3_march",
			text = "Your " .. a.men .. " against the Marshal's " .. foe.men .. ". Odds before tactics: about " .. math.floor(RM.battle_odds(a, foe) * 100) .. "%. Gerrold likes to hold his line, and to charge when he has the numbers.",
			buttons = btns })
	elseif ev.kind == "acknowledge" then
		local c, m = sim.npc(ev.child), sim.npc(ev.mother)
		if not c then after() return end
		app.popup({ title = "A child of your blood", portrait = m and m.p, mood = "love",
			text = (m and m.first or "She") .. " has given you a " .. (c.sex == "m" and "son" or "daughter") .. ". Will you acknowledge " .. c.first .. "?\n\nAcknowledged: an heir and a piece on the board - and a scandal. Kept private: no claim, no whispers.",
			buttons = {
				{ "Acknowledge " .. c.first, function()
					c.acknowledged = true
					sim.gain_renown(-3)
					if m and m.duchy then RM.opinion(m.duchy, -6, "A bastard of their blood") end
					app.save(); after()
				end },
				{ "Keep it private", function() c.private = true; app.save(); after() end } } })
	elseif ev.kind == "ending" then
		RM.reach(ev.id)
		app.save()
		app.realm_ending(ev.id)
	elseif ev.kind == "chronicle" then
		local G = RG.G()
		local lines = {}
		for i = math.max(1, #G.chronicle - 7), #G.chronicle do table.insert(lines, "Year " .. G.chronicle[i].y .. ": " .. G.chronicle[i].t) end
		app.popup({ title = "The chronicle of your reign", scene = "ev_new_year", mood = "level",
			text = RG.verdict() .. "\n\n" .. table.concat(lines, "\n"), buttons = { { "Long may it last", after } } })
	else
		after()
	end
end
