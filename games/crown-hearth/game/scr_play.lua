local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens

local function S() return sim.state() end
local function st_reign() local st = S(); return st and st.realm and st.realm.reign end
local function back_to_place()
	local st = S()
	if st.here then app.go("location", { loc = st.here }) else app.go("map") end
end


-- intro card so an accidental tap can be undone before anything happens
local function intro(a, title, text, bg)
	if a.started then return false end
	ui.background(bg, 0.45)
	app.header(title, nil)
	ui.panel("parchment", 40, 200, 640, 300)
	ui.ink(text, 70, 236, 580)
	ui.button("Start", 160, 560, 400, 110, function() a.started = true; app.refresh() end, { font = F.head })
	ui.button("Back", 160, 700, 400, 90, back_to_place)
	return true
end

------------------------------------------------------------------------------
-- COMBAT
------------------------------------------------------------------------------
local INTENT_COL = { attack = C.bad, heavy = vmath.vector4(1, 0.3, 0.1, 1), guard = C.info }

SC.combat = function(a)
	local st = S()
	local c = st.combat
	if not c then back_to_place() return end
	if st.visit then st.visit.spent = true end
	local p = st.player
	local bgname = (st.here == "castle" and "loc_castle") or (st.here == "guild" and "loc_guild") or "loc_forest"
	ui.background(bgname, 0.35)
	ui.panel("dark", -20, -20, 760, 120)
	ui.text(c.name, 30, 16, 580, { font = F.head, color = C.gold, fit = true })
	if c.power then ui.text("Level " .. c.power .. ((c.power >= p.level + 2) and "  -  above you" or ""), 30, 58, 520, { font = F.small, color = C.dim }) end
	app.help_button(640, 16)
	-- foe
	local art = (D.ENEMIES[c.foe] and D.ENEMIES[c.foe].art) or "e06"
	local tex = ui.enemy_tex(art)
	if c.ctx.kind == "rival" and st.rival and st.npcs[st.rival] then tex = ui.portrait_tex(st.npcs[st.rival].p) end
	if c.ctx.portrait then tex = ui.portrait_tex(c.ctx.portrait) end
	local foe
	if tex then
		foe = ui.portrait(nil, 170, 130, 380)
		gui.set_texture(foe, tex); gui.set_color(foe, C.white)
	else
		foe = ui.panel("dark", 170, 130, 380, 380)
		ui.text(c.name, 190, 290, 340, { font = F.head, align = "center", color = C.bad })
	end
	if a.dealt and a.dealt > 0 then ui.squash(foe); ui.float("-" .. a.dealt, 360, 300, a.crit and C.gold or C.text, a.crit and F.title or F.head) end
	ui.bar(110, 526, 500, 36, math.max(0, c.ehp), c.emax, C.bad, "Foe " .. math.max(0, c.ehp) .. " / " .. c.emax)
	ui.panel("dark", 60, 574, 600, 64)
	ui.text("The " .. c.name .. " " .. sim.INTENT_TEXT[c.intent], 70, 588, 580, { font = F.bold, align = "center", color = INTENT_COL[c.intent] })
	if a.text then ui.text(a.text, 40, 654, 640, { font = F.small, align = "center" }) end
	ui.bar(110, 790, 500, 36, p.hp, sim.maxhp(), C.good, "You " .. p.hp .. " / " .. sim.maxhp())
	if a.taken and a.taken > 0 then
		ui.shake(16); ui.vibrate(60)
		local fl = ui.box(-200, -400, 1120, 2080, vmath.vector4(0.8, 0, 0, 0.35))
		gui.animate(fl, "color.w", 0, gui.EASING_OUTQUAD, 0.35)
	end
	local function resolve(move, crit)
		if not st.combat then return end
		local ev = sim.combat_move(move, crit)
		if ev.dealt and ev.dealt > 0 then ui.sfx(ev.crit and "fanfare" or "strike") end
		if ev.taken and ev.taken > 0 then ui.sfx("hit") end
		if ev.over then
			if ev.ctx and ev.ctx.kind == "duel" then
				-- a champion duel inside a battle
				sim.war.duel_result(ev.won)
				if not ev.won and math.random() < sim.war.DEATH_CHANCE then
					app.save()
					app.go("death")
					return
				end
				app.save()
				app.msg(ev.won and "The champion falls. A roar goes up from your lines!" or "You are beaten down and dragged back to your lines, bloodied but alive.",
					ev.won and "good" or "bad", ev.won and "Champion slain" or "Wounded", function() app.go("battle", {}) end)
				return
			end
			local title = ev.won and "Victory!" or (ev.fled and "Retreat" or "Defeat")
			local text = ev.text
			if ev.won then
				local r = sim.combat_reward(ev.ctx)
				if r ~= "" then text = text .. "\n\n" .. r end
			end
			app.save()
			app.go("combat_over", { title = title, text = text, won = ev.won })
			return
		end
		app.go("combat", { text = ev.text, dealt = ev.dealt, taken = ev.taken, crit = ev.crit })
	end
	-- strike timing ring
	if a.timing then
		local target = ui.icon("circle", 360, 320, 120, vmath.vector4(1, 0.85, 0.4, 0.35))
		local ring = ui.icon("circle", 360, 320, 320, vmath.vector4(1, 1, 1, 0.5))
		local t = 0
		local window = sim.has_perk("eagle_eye") and 32 or 16
		app.updater = function(dt)
			t = t + dt
			local size = 320 - t * 260
			gui.set_size(ring, vmath.vector3(math.max(10, size), math.max(10, size), 0))
			if size < 40 then app.updater = nil; resolve("strike", false) end
		end
		ui.button("STRIKE NOW!", 110, 960, 500, 150, function()
			local size = 320 - t * 260
			app.updater = nil
			local crit = math.abs(size - 120) <= window
			if crit then ui.burst(360, 320, C.gold, 26); ui.vibrate(50) end
			resolve("strike", crit)
		end, { font = F.title })
		return
	end
	ui.button("Strike", 30, 900, 320, 100, function() app.go("combat", { timing = true }) end, { font = F.head })
	ui.button("Guard", 370, 900, 320, 100, function() resolve("guard") end, { font = F.head })
	ui.button("Trick", 30, 1014, 320, 100, function() resolve("trick") end, { font = F.head })
	ui.button("Draught (" .. st.inventory.potions .. ")", 370, 1014, 320, 100, function() resolve("potion") end, { enabled = st.inventory.potions > 0 })
	ui.button("Flee", 200, 1128, 320, 84, function() resolve("flee") end, { tint = vmath.vector4(0.8, 0.7, 0.7, 1) })
	if not st.tutorial.combat then
		st.tutorial.combat = true
		app.msg("Read what your foe is about to do.\n\nGuard against a HEAVY blow and you'll counter it. Use a Trick when they're guarding. Strike otherwise - and tap again when the ring meets the circle for a critical hit.", "info", "Fighting")
	end
end

SC.combat_over = function(a)
	ui.background("loc_forest", 0.55)
	if a.shown then return end
	a.shown = true
	if a.won then ui.burst(360, 400, C.gold, 40); ui.vibrate(100) end
	app.popup({ title = a.title, text = a.text, mood = a.won and "good" or "bad", buttons = { { "Continue", function()
		-- a trouble's leader taken alive goes before the throne
		local G = st_reign()
		if G and G.pending_captive then app.go("throne", { tab = "troubles" }); app.captive_popup() return end
		back_to_place()
	end } } })
end

------------------------------------------------------------------------------
-- TRADE: haggling push-your-luck
------------------------------------------------------------------------------
local WARES = { { "a bolt of wool", 10 }, { "a sack of apples", 6 }, { "a copper pot", 14 }, { "a pair of boots", 12 }, { "a hunting knife", 16 }, { "a lantern", 9 }, { "a wheel of cheese", 8 } }

SC.mini_trade = function(a)
	local st = S()
	if intro(a, "Haggling", "Three customers. For each, the price climbs - tap SELL to lock it in. Push too high and they walk away. Watch their mood.", "loc_market") then return end
	if not a.buyers then
		a.buyers = {}
		local pool = sim.shuffle({ unpack(WARES) })
		for i = 1, 3 do
			local w = pool[i]
			table.insert(a.buyers, { ware = w[1], base = w[2], max = w[2] * (1.25 + math.random() * 0.75), sold = nil })
		end
		a.i = 1; a.total = 0
	end
	ui.background("loc_market", 0.35)
	app.header("Haggling", nil)
	local b = a.buyers[a.i]
	if not b then
		st.visit.activity_done = true
		local pay = sim.trade_result(a.total)
		app.save()
		app.msg("Sales today came to " .. math.floor(a.total) .. ". With your patter you pocket " .. pay .. " coin.", "coin", "A day's trade", back_to_place)
		return
	end
	ui.panel("parchment", 40, 160, 640, 200)
	ui.ink("Customer " .. a.i .. " of 3 wants " .. b.ware .. ".", 70, 190, 580, { font = F.bold })
	ui.ink("The price climbs. Stop it as high as you dare - push too far and they walk away.", 70, 240, 580, { font = F.small, color = C.ink2 })
	local price = b.base * 0.8
	local label = ui.text("", 40, 420, 640, { font = F.title, align = "center", color = C.coin })
	if b.sold then
		-- this customer is settled (the result pop-up is showing): don't start the price again
		gui.set_text(label, b.sold > 0 and string.format("%.1f coin", b.sold) or "No sale")
		return
	end
	local mood = ui.text("", 40, 500, 640, { font = F.head, align = "center" })
	local barbg = ui.box(80, 580, 560, 40, vmath.vector4(0.06, 0.05, 0.04, 0.85))
	local fill = ui.box(82, 582, 10, 36, C.coin)
	local speed = b.base * (0.55 + a.i * 0.12)
	app.updater = function(dt)
		price = price + speed * dt
		local r = price / b.max
		gui.set_text(label, string.format("%.1f coin", price))
		gui.set_size(fill, vmath.vector3(math.min(556, 556 * (price / (b.base * 2.2))), 36, 0))
		gui.set_position(fill, vmath.vector3(82 + gui.get_size(fill).x / 2, ui.Y(600), 0))
		if r < 0.75 then gui.set_text(mood, "Keen"); gui.set_color(mood, C.good)
		elseif r < 0.92 then gui.set_text(mood, "Hesitating..."); gui.set_color(mood, C.coin)
		else gui.set_text(mood, "Losing patience!"); gui.set_color(mood, C.bad) end
		if price > b.max then
			app.updater = nil
			b.sold = 0; ui.sfx("bad"); ui.shake(8)
			app.msg("\"Too rich for my blood.\" They walk off.", "bad", "No sale", function() a.i = a.i + 1; app.refresh() end)
		end
	end
	ui.button("SELL!", 160, 700, 400, 150, function()
		app.updater = nil
		b.sold = price; a.total = a.total + price
		ui.burst(360, 450, C.coin, 18)
		app.msg(string.format("Sold for %.1f coin.", price) .. ((price / b.max > 0.9) and "\nThey grumble - but pay." or ""), "coin", "Deal!", function() a.i = a.i + 1; app.refresh() end)
	end, { font = F.title })
end

------------------------------------------------------------------------------
-- LABOUR: forge timing
------------------------------------------------------------------------------
SC.mini_labour = function(a)
	local st = S()
	if intro(a, "At the forge", "Five strikes on the hot iron. Tap STRIKE when the marker is in the gold zone. Better work, better pay.", "loc_market") then return end
	a.hits = a.hits or {}
	ui.background("loc_market", 0.4)
	app.header("At the forge", nil)
	if #a.hits >= 5 then
		local q = 0
		for _, h in ipairs(a.hits) do q = q + h end
		q = q / 5
		st.visit.activity_done = true
		local pay = sim.labour_result(q)
		app.save()
		local grade = q > 0.8 and "Masterwork!" or (q > 0.55 and "Good, honest work." or "Serviceable. Just.")
		app.msg(grade .. "\nDagna pays you " .. pay .. " coin.", "coin", "Day's labour", back_to_place)
		return
	end
	ui.panel("parchment", 40, 160, 640, 150)
	ui.ink("Strike the hot iron when the marker is in the gold. Five strikes. (" .. #a.hits .. "/5)", 70, 190, 580, { font = F.small })
	local x0, w = 80, 560
	ui.box(x0, 520, w, 70, vmath.vector4(0.12, 0.07, 0.04, 0.95))
	local zone = 70 - #a.hits * 6
	ui.box(x0 + w / 2 - zone / 2, 520, zone, 70, C.gold)
	ui.box(x0 + w / 2 - zone, 520, zone / 2, 70, vmath.vector4(0.9, 0.5, 0.2, 0.6))
	ui.box(x0 + w / 2 + zone / 2, 520, zone / 2, 70, vmath.vector4(0.9, 0.5, 0.2, 0.6))
	local marker = ui.box(x0, 505, 12, 100, C.white)
	local t = math.random() * 3
	local speed = 1.6 + #a.hits * 0.35
	local pos = 0
	app.updater = function(dt)
		t = t + dt * speed
		pos = (math.sin(t) + 1) / 2
		gui.set_position(marker, vmath.vector3(x0 + pos * w, ui.Y(555), 0))
	end
	for i, h in ipairs(a.hits) do
		ui.icon("i_star", 230 + i * 50, 660, 40, h > 0.8 and C.gold or (h > 0.4 and C.text or vmath.vector4(0.4, 0.35, 0.3, 1)))
	end
	ui.button("STRIKE!", 160, 760, 400, 150, function()
		local d = math.abs(pos - 0.5) * w
		local q = d <= zone / 2 and 1 or (d <= zone and 0.6 or math.max(0, 0.4 - d / w))
		table.insert(a.hits, q)
		ui.sfx(q > 0.5 and "strike" or "hit"); ui.shake(q > 0.8 and 12 or 5); ui.vibrate(25)
		if q > 0.8 then ui.burst(360, 555, vmath.vector4(1, 0.6, 0.2, 1), 22) end
		app.refresh()
	end, { font = F.title })
end

------------------------------------------------------------------------------
-- HUNT: tap the game before it slips away
------------------------------------------------------------------------------
SC.mini_hunt = function(a)
	local st = S()
	if intro(a, a.festival and "The Spring Fair hunt" or "Hunting", "Game appears among the trees for a moment. Tap it before it slips away. You have 14 seconds." ..
		(a.festival and " Catch 9 or more to win the prize." or ""), "loc_forest") then return end
	a.time = a.time or 14
	a.hits = a.hits or 0
	ui.background("loc_forest", 0.1)
	ui.panel("dark", -20, -20, 760, 130)
	ui.text(a.festival and "The Spring Fair hunt" or "Hunting in Hollow Wood", 30, 22, 480, { font = F.head, color = C.gold })
	local tl = ui.text("", 30, 66, 400, { font = F.small })
	ui.text("Caught: " .. a.hits, 460, 40, 240, { font = F.head, align = "right" })
	if not a.target and a.time > 0 then
		a.target = { x = math.random(80, 640), y = math.random(220, 1100), life = (sim.has_perk("hunter") and 1.3 or 0.95) - math.min(0.4, a.hits * 0.03) }
	end
	if a.target then
		local tg = a.target
		ui.button("", tg.x - 70, tg.y - 70, 140, 140, function()
			a.hits = a.hits + 1; a.target = nil
			ui.sfx("strike"); ui.vibrate(20)
			app.refresh()
			ui.burst(tg.x, tg.y, C.gold, 12)
		end, { style = "ghost" })
		local ring = ui.icon("circle", tg.x, tg.y, 110, vmath.vector4(1, 0.85, 0.4, 0.85))
		ui.icon("i_star", tg.x, tg.y, 60, vmath.vector4(0.3, 0.18, 0.05, 1))
		ui.pop(ring, 0.3)
	end
	app.updater = function(dt)
		a.time = a.time - dt
		gui.set_text(tl, string.format("Time: %.0f", math.max(0, a.time)))
		if a.target then
			a.target.life = a.target.life - dt
			if a.target.life <= 0 then a.target = nil; app.refresh() end
		end
		if a.time <= 0 then
			app.updater = nil
			if a.festival then
				local won = a.hits >= 9
				if won then st.coin = st.coin + 25; sim.gain_renown(5); sim.gain_xp(20) end
				app.save()
				app.msg(won and ("You bring in " .. a.hits .. " - the best bag of the fair! +25 coin, +5 renown") or ("You bring in " .. a.hits .. ". Respectable, but the prize goes to a grizzled old trapper."),
					won and "good" or "info", "The Spring Fair", app.after_week)
			else
				st.visit.activity_done = true
				local pay, herb = sim.hunt_result(a.hits)
				app.save()
				app.msg("You bag " .. a.hits .. " head of game and sell it for " .. pay .. " coin." .. (herb and "\nYou also gather rare herbs." or ""), "coin", "The hunt", back_to_place)
			end
		end
	end
end

------------------------------------------------------------------------------
-- DICE at the Gilded Goose
------------------------------------------------------------------------------
local function d6() return math.random(6) end
SC.mini_dice = function(a)
	local st = S()
	ui.background("loc_tavern", 0.35)
	app.header("Dice", function() if not a.mine then back_to_place() end end)
	if not a.bet then
		ui.panel("parchment", 40, 180, 640, 220)
		ui.ink("Three dice each. Beat the house's total. You may hold dice and re-roll the rest once" ..
			(sim.has_perk("lucky") and " (twice, with Lady Luck)" or "") .. ".", 70, 210, 580, { font = F.small })
		local y = 460
		for _, b in ipairs({ 5, 10, 20 }) do
			ui.button("Bet " .. b .. " coin", 160, y, 400, 96, function()
				a.bet = b; a.house = { d6(), d6(), d6() }; a.mine = { d6(), d6(), d6() }; a.hold = {}
				a.rerolls = sim.has_perk("lucky") and 2 or 1
				ui.sfx("strike"); app.refresh()
			end, { enabled = st.coin >= b })
			y = y + 116
		end
		return
	end
	local function sum(t) return t[1] + t[2] + t[3] end
	ui.text("The house rolled  " .. a.house[1] .. "  " .. a.house[2] .. "  " .. a.house[3] .. "   = " .. sum(a.house), 40, 170, 640, { font = F.head, align = "center" })
	for i = 1, 3 do
		local x = 90 + (i - 1) * 200
		ui.button(tostring(a.mine[i]), x, 320, 160, 160, function()
			if a.done then return end
			a.hold[i] = not a.hold[i]; app.refresh()
		end, { style = "parchment", font = F.title, selected = a.hold[i] })
		if a.hold[i] then ui.text("held", x, 490, 160, { font = F.small, align = "center", color = C.gold }) end
	end
	ui.text("Your total: " .. sum(a.mine), 40, 550, 640, { font = F.head, align = "center", color = C.gold })
	local function settle()
		a.done = true
		local h, m = sum(a.house), sum(a.mine)
		local won = (m > h) and true or ((m < h) and false or nil)
		sim.dice_result(won, a.bet)
		st.visit.activity_done = true
		app.save()
		if won then ui.burst(360, 400, C.coin, 30) end
		app.msg(won == true and ("You win " .. a.bet .. " coin!") or (won == false and ("The house takes your " .. a.bet .. " coin.") or "A tie. Bets returned."),
			won == true and "coin" or (won == false and "bad" or "info"), "Dice", back_to_place)
	end
	if a.rerolls > 0 then
		ui.button("Re-roll unheld (" .. a.rerolls .. ")", 120, 660, 480, 100, function()
			for i = 1, 3 do if not a.hold[i] then a.mine[i] = d6() end end
			a.rerolls = a.rerolls - 1
			ui.sfx("strike"); ui.shake(5)
			app.refresh()
		end)
	end
	ui.button("Stand", 120, 790, 480, 100, settle, { font = F.head })
end

------------------------------------------------------------------------------
-- DEATH: play on as the heir, or the line ends
------------------------------------------------------------------------------
SC.death = function(a)
	local st = S()
	ui.background("title", 0.75)
	if a.shown then return end
	a.shown = true
	ui.sfx("bad"); ui.vibrate(200)
	local name = st.player.name
	local heir = sim.heir()
	local cause = a.cause or ("The champion's blade finds the gap in your armour. " .. name .. " dies on the field, in the arms of their soldiers.")
	if heir then
		app.popup({ title = "The death of " .. name, scene = "ev_funeral",
			text = cause .. "\n\n" .. heir.first .. ", eldest of your blood, takes up the house" ..
				(a.treason and ". The King spares the child, but the Eastmarch is lost to your line." or ", the province and the sword."),
			mood = "bad", buttons = { { "Play on as " .. heir.first, function()
				st.battle = nil
				if st.war and st.war.raid and not st.war.raid.war then st.war.raid = nil end
				sim.succeed()
				if a.treason then sim.after_treason() end
				app.save()
				app.go("map")
			end } } })
	else
		app.popup({ title = "The death of " .. name, scene = "ev_funeral",
			text = cause .. "\n\nWith no grown heir, the house ends here. The tale returns to the start of this season.",
			mood = "bad", buttons = { { "Return to the season's start", function()
				app.load_checkpoint()
				if S().pending_battle then app.after_week() else app.go("map") end
			end } } })
	end
end
