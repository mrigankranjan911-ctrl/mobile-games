-- Act 2: the governor's council. Province stats, the treasury, taxes, building sites and decrees.
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local C, F = ui.COL, ui.FONT
local SC = app.screens
local PV = sim.province
local W = sim.war

local function S() return sim.state() end

-- label above, bar below (labels inside thin bars are unreadable)
local function stat_bar(label, v, x, y, col)
	ui.ink(label .. "  " .. v, x, y, 316, { font = F.small })
	ui.bar(x, y + 32, 300, 22, math.max(0, v), 100, col, "")
end

local function act(ok, text, scene)
	if ok then ui.sfx("good"); app.save(); app.msg(text, "good", "Decree", function() app.refresh() end, scene)
	else app.msg(text, "bad", "Council") end
end

-- the one food decision: what to do when the granary runs dry
function app.food_crisis(after)
	local st = S()
	local P = st.prov
	if not P or not P.crisis then if after then after() end return end
	local btns = {}
	for _, c in ipairs(PV.CRISIS) do
		local label = c.name .. (c.id == "buy" and (" (" .. PV.crisis_cost() .. ")") or "")
		table.insert(btns, { label, function()
			local ok, t = PV.resolve_crisis(c.id)
			if not ok then app.msg(t, "bad", "The treasury", function() app.food_crisis(after) end) return end
			app.save()
			app.msg(t, c.id == "buy" and "good" or "bad", c.name, function() if after then after() else app.refresh() end end)
		end })
	end
	app.popup({ title = "The granary is empty", mood = "bad", scene = "ev_famine",
		text = "The Eastmarch is " .. P.crisis .. " stores of grain short." ..
			"\n\n" .. PV.CRISIS[1].desc .. "\n" .. PV.CRISIS[2].desc .. "\n" .. PV.CRISIS[3].desc,
		buttons = btns })
end

SC.council = function(a)
	local st = S()
	if not PV.active() then app.go("map") return end
	local P = st.prov
	a.tab = a.tab or "realm"
	ui.background(PV.stage("keep") >= 3 and "loc_keep_done" or "loc_keep_ruin", 0.65)
	app.header("Council of the Eastmarch", function() app.go("location", { loc = "home" }) end)
	-- treasury, food and decrees
	ui.panel("dark", 24, 136, 672, 116)
	ui.img(ui.ui_tex("ic_crowns"), 30, 144, 48, 48)
	ui.text(P.treasury .. " crowns", 80, 150, 300, { font = F.bold, color = P.treasury >= 0 and C.text or C.bad })
	ui.text("Grain " .. math.floor(P.food) .. " / " .. PV.granary_cap() .. " stores   -   " .. PV.SEASON[PV.season()].name, 40, 196, 640, { font = F.small, color = C.dim })
	ui.text("Decrees left: " .. P.decrees .. " / 3", 400, 150, 280, { font = F.bold, color = C.gold, align = "right" })
	local tabs = { { "realm", "Realm", "morale" }, { "ledger", "Ledger", "ledger" }, { "build", "Build", "hub" }, { "decree", "Decree", "decree" },
		{ "army", "Army", "men" }, { "elves", "Elves", "aelthir" }, { "crown", "Crown", "royal" } }
	for i, t in ipairs(tabs) do
		local bx = 24 + (i - 1) * 97
		ui.button("", bx, 258, 91, 80, function() a.tab = t[1]; app.refresh() end, { selected = a.tab == t[1], name = t[2] })
		ui.img(ui.ui_tex("ic_" .. t[3]), bx + 25, 262, 42, 42)
		ui.text(t[2], bx, 304, 91, { font = F.small, align = "center" })
	end
	ui.panel("parchment", 24, 344, 672, 890)
	local red = vmath.vector4(0.55, 0.12, 0.08, 1)
	if a.tab == "realm" then
		local y = 368
		if P.crisis then
			ui.button("Food crisis: " .. P.crisis .. " stores short. Decide now!", 44, y, 632, 70, function() app.food_crisis() end, { font = F.small })
			y = y + 84
		end
		ui.ink("Peasants: " .. P.peasants .. " (room for " .. PV.land_cap() .. ")   Townsfolk: " .. P.town .. " (room for " .. PV.town_cap() .. ")", 44, y, 640, { font = F.small })
		stat_bar("Peasant morale", P.m_peasant, 44, y + 44, C.good); stat_bar("Merchant morale", P.m_town, 368, y + 44, C.coin)
		stat_bar("Safety", P.safety, 44, y + 112, C.info); stat_bar("Royal favour", st.favour or 0, 368, y + 112, C.gold)
		ui.ink("Morale is productivity: miserable people work at 70%, thriving ones at 125%.", 44, y + 182, 630, { font = F.small, color = C.ink2 })
		ui.ink("Army " .. W.units() * 10 .. "  -  Red Hand threat " .. st.war.threat .. "  -  Rebuilt " .. math.floor(PV.progress() * 100) .. "%", 44, y + 250, 640, { font = F.small })
		y = y + 300
		ui.ink("Land tax (peasants)", 44, y, 300, { font = F.bold })
		for i, t in ipairs(PV.LAND_TAX) do
			ui.button(t[1], 44 + (i - 1) * 212, y + 36, 200, 64, function() PV.set_land_tax(i); app.save(); app.refresh() end, { selected = P.land_tax == i, font = F.small })
		end
		ui.ink("Tolls (caravans)", 44, y + 116, 300, { font = F.bold })
		for i, t in ipairs(PV.TOLLS) do
			ui.button(t[1] .. " " .. t[2], 44 + (i - 1) * 212, y + 152, 200, 64, function() PV.set_toll(i); app.save(); app.refresh() end, { selected = P.toll == i, font = F.small })
		end
		ui.ink("Heavy land tax angers peasants. High tolls earn more per caravan, but fewer come and merchants sulk.", 44, y + 228, 630, { font = F.small, color = C.ink2 })
		local warn = {}
		if P.m_peasant < 30 then table.insert(warn, "Peasants are close to revolt: two seasons below 20 and the villages rise.") end
		if (st.favour or 0) < 30 then table.insert(warn, "The King's favour is slipping. Below 20, he recalls you.") end
		if P.treasury < 0 then table.insert(warn, "The treasury is in debt. Unpaid soldiers will desert.") end
		if #warn > 0 then ui.ink(table.concat(warn, "\n"), 44, y + 300, 630, { font = F.small, color = red }) end
	elseif a.tab == "ledger" then
		local function col(L, x, title)
			local y = 368
			ui.ink(title, x, y, 300, { font = F.bold }); y = y + 44
			local rows = {
				{ "Land tax", L.land }, { "Market tax", L.market }, { "Tolls (" .. L.caravans .. " caravans)", L.tolls }, { "Caravan trade", L.trade },
				{ "Army upkeep", -L.army }, { "Building upkeep", -L.buildings }, { "The King's share", -L.levy }, { "Varro loan", -L.loan },
			}
			for _, r in ipairs(rows) do
				if r[2] ~= 0 then
					ui.ink(r[1], x, y, 210, { font = F.small })
					ui.ink((r[2] > 0 and "+" or "") .. r[2], x + 200, y, 100, { font = F.small, align = "right", color = r[2] >= 0 and C.ink or red })
					y = y + 36
				end
			end
			ui.ink("Net", x, y + 8, 200, { font = F.bold })
			ui.ink((L.net >= 0 and "+" or "") .. L.net, x + 200, y + 8, 100, { font = F.bold, align = "right", color = L.net >= 0 and C.ink or red })
			ui.ink("Grain: +" .. L.harvest .. " harvest, -" .. L.eat .. " eaten", x, y + 56, 310, { font = F.small, color = C.ink2 })
		end
		col(PV.ledger(), 44, "This season (forecast)")
		if P.last then col(P.last, 370, "Last season") end
		ui.ink("Spring: sowing. Summer: caravans and raids. Autumn: the harvest. Winter: snowed-in roads and hungry mouths. " ..
			"Surplus grain beyond the granary is sold; a shortfall forces a choice.", 44, 900, 630, { font = F.small, color = C.ink2 })
		local ok = PV.can_borrow()
		ui.button(P.loan and ("Varro loan: " .. P.loan.left .. " payments left") or "Borrow 600 from the Varro house", 44, 1080, 632, 80, function() act(PV.borrow()) end, { enabled = ok, font = F.small })
		ui.ink("Repay 180 a season for four seasons.", 44, 1170, 630, { font = F.small, color = C.ink2, align = "center" })
	elseif a.tab == "build" then
		local y = 352
		for _, site in ipairs(PV.SITES) do
			local s = P.sites[site.id]
			local stage = PV.STAGES[s.stage] .. (s.work > 0 and ("  (" .. s.work .. (s.work == 1 and " season" or " seasons") .. " of work left)") or "")
			ui.img(ui.ui_tex("ic_" .. site.id), 34, y + 6, 60, 60)
			ui.ink(site.name .. ":  " .. stage, 102, y, 400, { font = F.small, color = s.stage == 3 and vmath.vector4(0.15, 0.4, 0.1, 1) or C.ink })
			ui.ink(site.desc[s.stage], 102, y + 28, s.stage < 3 and s.work == 0 and 400 or 580, { font = F.small, color = C.ink2 })
			if s.stage < 3 and s.work == 0 then
				local cost = site.cost[s.stage]
				local can = PV.can_fund(site.id)
				ui.button((s.stage == 1 and "Restore " or "Complete ") .. cost, 510, y + 8, 170, 66, function() act(PV.fund(site.id)) end, { enabled = can, font = F.small })
			end
			y = y + 88
		end
	elseif a.tab == "decree" then
		local y = 372
		local function row(title, desc, label, fn, enabled)
			ui.ink(title, 44, y, 420, { font = F.bold })
			ui.ink(desc, 44, y + 36, 430, { font = F.small, color = C.ink2 })
			ui.button(label, 500, y + 4, 180, 76, fn, { enabled = enabled ~= false and P.decrees > 0, font = F.small })
			y = y + 130
		end
		row("Hold court", "Judge a petitioner's case. Mercy, law or coin.", "Hear case", function()
			local case = PV.new_case()
			if not case then return end
			local c = PV.CASES[case]
			local btns = {}
			for i, o in ipairs(c[2]) do
				table.insert(btns, { o[1], function() local t = PV.rule(case, i); app.save(); app.msg(t, "good", "Judgement", function() app.refresh() end) end })
			end
			app.popup({ title = "A petitioner", text = c[1], buttons = btns })
		end)
		row("Festival", PV.festival_cost() .. " crowns. Lifts peasant and merchant morale.", "Feast!", function() act(PV.festival()) end, not P.festival_held)
		row("Gift to the King", "Silver for Thornmere, beyond his usual share. Royal favour up.", "Send", function() act(PV.tribute()) end)
		row("Scout the hills", "25 crowns. A far better read on the next raid: its size and target.", "Scout", function() act(W.scout()) end)
		row("Burn a raider camp", "Take the fight to them. Loot, renown, and lower threat. Needs 60+ standing troops.", "March", function()
			local ok, why = W.counter_raid()
			if not ok then app.msg(why, "bad", "Council") return end
			st.pending_battle = true; app.save(); app.go("raid")
		end, W.counter_raid_ready())
		ui.ink("Unused decrees are lost when the season ends. End the season by using your time slots.", 44, y + 10, 620, { font = F.small, color = C.ink2 })
	elseif a.tab == "army" then
		local y = 364
		-- intelligence first: what is coming?
		local e = W.estimate()
		local intel
		if st.war.raid and st.war.raid.war then intel = "WAR: Gorran the Red's horde, about " .. st.war.raid.size * 10 .. " strong."
		elseif e then intel = "Next raid: " .. e.lo .. "-" .. e.hi .. " raiders, striking " .. e.target .. " at the end of this season."
		elseif st.war.raid then intel = "Something is stirring in the hills, but your scouts can't see it. Scout to find out."
		else intel = "No raid is gathering yet." end
		ui.ink(intel, 44, y, 620, { font = F.bold, color = (e or (st.war.raid and st.war.raid.war)) and vmath.vector4(0.55, 0.12, 0.08, 1) or C.ink })
		ui.ink("Scouting accuracy " .. math.floor(W.scout_accuracy() * 100) .. "%. Your strength: field " .. W.strength("field") .. ", walls " .. W.strength("walls") ..
			". Raiders fight at about " .. W.RAIDER_POWER .. " per 10 men.", 44, y + 70, 620, { font = F.small, color = C.ink2 })
		y = y + 150
		for _, t in ipairs(W.TROOPS) do
			local n = st.war.troops[t.id] or 0
			ui.img(ui.ui_tex("ic_" .. t.id), 36, y, 72, 72)
			ui.ink(t.name .. ": " .. n * 10, 118, y, 340, { font = F.bold })
			ui.ink("Power " .. t.power .. " per 10, " .. (t.upkeep > 0 and ("upkeep " .. t.upkeep) or "no upkeep") .. ". " .. t.desc, 118, y + 36, 340, { font = F.small, color = C.ink2 })
			local can = W.can_recruit(t.id, 5)
			ui.button("+50  (" .. t.cost * 5 .. ")", 470, y, 210, 66, function() act(W.recruit(t.id, 5)) end, { enabled = can, font = F.small })
			if n > 0 and t.id ~= "levy" then
				ui.button("Dismiss 50", 470, y + 74, 210, 56, function() act(W.dismiss(t.id, 5)) end, { style = "ghost", font = F.small })
			end
			y = y + 160
		end
		ui.ink("Army upkeep: " .. W.upkeep() .. " crowns a season (restored walls halve it).", 44, 1196, 620, { font = F.small, color = C.ink2 })
	elseif a.tab == "crown" then
		app.crown_tab(a, act)
	else
		local y = 372
		stat_bar("Friendship with Aelthir", st.war.aelthir, 44, y, C.info)
		ui.ink(st.war.treaty and "Trade treaty: signed (bridge income doubled)." or "Trade treaty: not yet. Needs friendship 50 and a usable bridge.", 44, y + 60, 620, { font = F.small })
		ui.ink(W.elf_rangers() > 0 and ("Elven rangers at your side: " .. W.elf_rangers() * 10 .. ". They also sharpen your scouting.") or
			"Above friendship 50, elven rangers will fight beside you.", 44, y + 100, 620, { font = F.small })
		ui.ink("For the great counterattack on Gorran's fort, Queen Sylvaine will march with you at friendship 70 if she likes you. A princess who loves you will ride at your side.", 44, y + 150, 620, { font = F.small, color = C.ink2 })
		ui.ink("Courting the elven royals raises friendship every season. Meet them at the border bridge.", 44, y + 250, 620, { font = F.small, color = C.ink2 })
		local function row(title, desc, label, fn, enabled)
			ui.ink(title, 44, y + 330, 420, { font = F.bold })
			ui.ink(desc, 44, y + 366, 430, { font = F.small, color = C.ink2 })
			ui.button(label, 500, y + 334, 180, 76, fn, { enabled = enabled ~= false and P.decrees > 0, font = F.small })
			y = y + 130
		end
		row("Send an envoy", "40 crowns of gifts. Friendship up.", "Send", function() act(W.envoy()) end)
		row("Sign a trade treaty", "Doubles bridge trade, and the elves watch your border.", "Sign", function() local ok, t = W.treaty(); act(ok, t, ok and "ev_caravan" or nil) end, not st.war.treaty)
	end
end
