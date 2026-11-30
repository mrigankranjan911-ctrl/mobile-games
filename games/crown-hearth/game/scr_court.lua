-- Act 2C screens: the Crown tab of the council, the court's events (the spymaster,
-- discovery, the succession, the royal visit) and the endings.
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local C, F = ui.COL, ui.FONT
local SC = app.screens
local IN = sim.intrigue
local PV = sim.province

local function S() return sim.state() end
local RED = vmath.vector4(0.55, 0.12, 0.08, 1)

------------------------------------------------------------------------------
-- events from intrigue.next_event()
------------------------------------------------------------------------------
local function discovery(ev, after, no_blame)
	local t = IN.I()
	local odds, ours, theirs = IN.seize_odds()
	local who = ev.why == "princess" and "his daughter" or "the Queen"
	local btns = {
		{ "Throw yourself on his mercy", function()
			local text = IN.discovery("mercy")
			app.save()
			app.msg(text, "bad", "Disgrace", after)
		end },
		{ "Flee to Aelthir", function() app.go("ending", { id = "exile" }) end, enabled = IN.can_flee() },
		{ "Seize the crown (" .. math.floor(odds * 100) .. "% chance)", function()
			local text, mood, nxt = IN.discovery("seize")
			if nxt == "usurper" then app.go("ending", { id = "usurper" })
			else app.go("death", { cause = text, treason = true }) end
		end },
	}
	if not (no_blame or t.blamed) then
		table.insert(btns, { "Blame someone else (cunning)", function()
			local text, mood, nxt = IN.discovery("blame")
			app.save()
			if nxt == "again" then app.msg(text, "bad", "The plot fails", function() discovery(ev, after, true) end)
			else app.msg(text, mood, "A scapegoat", after) end
		end })
	end
	app.popup({ title = "The King knows", mood = "bad", scene = "ev_audience",
		text = "Guards at your door before dawn. King Aldemar receives you alone, in the empty throne room. He knows about you and " .. who .. ".\n\n" ..
			"Your host could fight (strength " .. ours .. " against the royal army's " .. theirs .. ")." ..
			(IN.can_flee() and " The elves would take you in." or " Aelthir would not shelter you: you need its friendship 50, or an elven lover."),
		buttons = btns })
end

function app.court_event(ev, after)
	local st = S()
	if ev.kind == "inquiry" then
		local btns = {
			{ "Deny everything (charm)", function() local t, m = IN.inquiry("deny"); app.save(); app.msg(t, m, "The spymaster", after) end },
			{ "Pay for his silence (400)", function()
				local t, m, again = IN.inquiry("pay")
				if again then app.msg(t, m, "The treasury", function() app.court_event(ev, after) end) return end
				app.save(); app.msg(t, m, "The spymaster", after)
			end, enabled = st.prov and st.prov.treasury >= 400 },
			{ "End it", function() local t, m = IN.inquiry("end"); app.save(); app.msg(t, m, "The spymaster", after) end },
		}
		app.popup({ title = "The King's spymaster", mood = "bad",
			text = "Master Orrin, the King's spymaster, finds you alone in a corridor. He is all smiles.\n\n\"People talk, my lord. Servants, mostly. About where you sleep when you come to Thornmere. I'm sure it's nothing. Is it nothing?\"\n\n(Whispers at court: " .. IN.I().suspicion .. "/100)",
			buttons = btns })
	elseif ev.kind == "discovery" then
		discovery(ev, after)
	elseif ev.kind == "succession" then
		app.popup({ title = "The King is dead", mood = "info", scene = "ev_funeral",
			text = "King Aldemar dies in his sleep before the year is out, with his daughter's hand in his. They burn him on the hill above Thornmere at dusk.\n\nThe lords look at you. There is only one heir.",
			buttons = { { "Take the crown", function() app.go("ending", { id = "king" }) end } } })
	elseif ev.kind == "ending" then
		app.go("ending", { id = ev.id })
	elseif ev.kind == "royal_visit" then
		app.msg("Banners on the road from the west: the Queen and both princesses have come to stay at Greywatch for the season.\n\n" ..
			"You will find them at the keep and about the town. The King stays in Thornmere.", "love", "A royal visit", after, "ev_royal_ball")
	else
		if after then after() end
	end
end

------------------------------------------------------------------------------
-- the endings
------------------------------------------------------------------------------
SC.ending = function(a)
	local st = S()
	local E = IN.ENDINGS[a.id]
	if not a.reached then
		a.reached = true
		IN.reach(a.id)
		-- the throne is yours now: the reign begins at once (the Throne replaces the Realm button)
		if (a.id == "king" or a.id == "usurper") and st.prov then sim.begin_reign_from_crown() end
		app.save()
		ui.sfx("fanfare"); ui.vibrate(150)
	end
	ui.background("throne_room", 0.7)
	ui.panel("parchment", 24, 30, 672, 1080)
	ui.img(ui.scene_tex(E.scene), 44, 50, 632, 421)
	ui.ink("An ending", 44, 486, 632, { font = F.small, align = "center", color = vmath.vector4(0.45, 0.3, 0.02, 1) })
	ui.ink(E.title, 44, 520, 632, { font = F.head, align = "center" })
	ui.ink(IN.epilogue(a.id), 60, 590, 600, { font = F.small })
	ui.burst(360, 260, C.gold, 40)
	if E.final then
		ui.button("Return to this season's start", 60, 1130, 600, 70, function() app.load_checkpoint(); app.go("map") end, { font = F.small })
		ui.button("New life", 230, 1206, 260, 60, function() app.go("title") end, { font = F.small })
	else
		ui.button("Keep playing", 170, 1130, 380, 100, function() if app.after_week then app.after_week() else app.go("map") end end, { font = F.head })
	end
end

------------------------------------------------------------------------------
-- the Crown tab of the council
------------------------------------------------------------------------------
function app.crown_tab(a, act)
	local st = S()
	local P = st.prov
	local t = IN.I()
	local y = 364
	ui.ink("Whispers at court  " .. t.suspicion .. " / 100", 44, y, 400, { font = F.small, color = t.suspicion >= 40 and RED or C.ink })
	ui.bar(44, y + 32, 632, 22, t.suspicion, 100, t.suspicion >= 70 and C.bad or (t.suspicion >= 40 and C.coin or C.good), "")
	local cover, parts = IN.cover()
	local risk = IN.risk()
	local pl = {}
	for _, p in ipairs(parts) do table.insert(pl, p[1] .. " " .. p[2]) end
	ui.ink("Each season your secrets add " .. risk .. "; " .. (#pl > 0 and table.concat(pl, ", ") or "nothing") .. " keep it quiet (" .. cover .. ").",
		44, y + 62, 632, { font = F.small, color = C.ink2 })
	y = y + 150
	-- who and what you are hiding
	local lovers = IN.secret_lovers()
	local secret = {}
	for _, n in ipairs(lovers) do table.insert(secret, n.first .. (n.pregnant and n.pregnant.with == "P" and " (with your child)" or "")) end
	for _, id in ipairs(t.secret) do local c = st.npcs[id]; if c then table.insert(secret, c.first .. ", " .. c.prof:lower()) end end
	ui.ink(#secret > 0 and ("Your secrets: " .. table.concat(secret, "; ") .. ".") or "You have no secrets at court. Yet.", 44, y, 632, { font = F.small })
	y = y + 70
	local road
	if t.crowned then road = "You wear the crown of Aurenthal."
	elseif t.wed then
		local left = math.max(0, math.ceil(((t.wed_week or 0) + 39 - st.week) / 13))
		road = "Heir to the throne. The old King is failing" .. (left > 0 and (": about " .. left .. (left == 1 and " season." or " seasons.")) or ".")
	else
		road = "The King has no son. The man who marries a princess will be his heir. Win her heart, then ask the King for her hand (from her profile)."
	end
	ui.ink(road, 44, y, 632, { font = F.small, color = C.ink2 })
	y = y + 96
	local function row(title, desc, label, fn, enabled)
		ui.ink(title, 44, y, 420, { font = F.bold })
		ui.ink(desc, 44, y + 36, 430, { font = F.small, color = C.ink2 })
		ui.button(label, 500, y + 4, 180, 76, fn, { enabled = enabled ~= false and P.decrees > 0, font = F.small })
		y = y + 124
	end
	row("Gifts for the court", IN.gift_cost() .. " crowns. Favour up, the royal family warms to you, whispers fade.", "Send", function() act(IN.court_gifts()) end)
	row("Pay the palace servants", IN.HUSH_COST .. " crowns. Whispers -10 now, and a season of silence.", "Pay", function() act(IN.pay_servants()) end)
	local can_inv = IN.can_invite()
	row("Invite the royal family", IN.VISIT_COST .. " crowns. The Queen and princesses stay at Greywatch next season.", "Invite", function() act(IN.invite()) end, can_inv)
	row("The Crown's war chest", IN.CHEST_COST .. " crowns of silver for the King. Favour +12.", "Send", function() act(IN.war_chest()) end)
end
