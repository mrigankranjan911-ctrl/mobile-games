-- Act 2: the governor's council. Province stats, the treasury, taxes, building sites and decrees.
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local C, F = ui.COL, ui.FONT
local SC = app.screens
local PV = sim.province

local function S() return sim.state() end

local function stat_bar(label, v, x, y, col)
	ui.bar(x, y, 316, 32, math.max(0, v), 100, col, label .. " " .. v)
end

local function act(ok, text)
	if ok then ui.sfx("good"); app.save(); app.msg(text, "good", "Decree", function() app.refresh() end)
	else app.msg(text, "bad", "Council") end
end

SC.council = function(a)
	local st = S()
	if not PV.active() then app.go("map") return end
	local P = st.prov
	a.tab = a.tab or "realm"
	ui.background("loc_castle", 0.65)
	app.header("Council of the Eastmarch", function() app.go("location", { loc = "home" }) end)
	-- treasury and decrees
	ui.panel("dark", 24, 136, 672, 116)
	ui.icon("i_coin", 52, 168, 34, C.coin)
	ui.text(P.treasury .. " crowns", 80, 150, 300, { font = F.bold, color = P.treasury >= 0 and C.text or C.bad })
	local L = PV.ledger()
	ui.text("Next season: tax +" .. L.tax .. ", trade +" .. L.trade .. ", upkeep -" .. L.upkeep, 40, 196, 640, { font = F.small, color = C.dim })
	ui.text("Decrees left: " .. P.decrees .. " / 3", 400, 150, 280, { font = F.bold, color = C.gold, align = "right" })
	local tabs = { { "realm", "Realm" }, { "build", "Build" }, { "decree", "Decrees" } }
	for i, t in ipairs(tabs) do
		ui.button(t[2], 24 + (i - 1) * 228, 262, 216, 70, function() a.tab = t[1]; app.refresh() end, { selected = a.tab == t[1], font = F.small })
	end
	ui.panel("parchment", 24, 344, 672, 890)
	if a.tab == "realm" then
		local y = 372
		stat_bar("Approval", P.approval, 44, y, C.good); stat_bar("Prosperity", P.prosperity, 368, y, C.coin)
		stat_bar("Order", P.order, 44, y + 44, C.info); stat_bar("Royal favour", st.favour or 0, 368, y + 44, C.gold)
		ui.ink("Army: " .. P.army * 10 .. " men   -   Defence " .. PV.defence(), 44, y + 98, 640, { font = F.bold })
		ui.ink("Rebuilt: " .. math.floor(PV.progress() * 100) .. "% of the Eastmarch", 44, y + 140, 640, { font = F.small, color = C.ink2 })
		ui.ink("Tax rate", 44, y + 200, 300, { font = F.bold })
		for i, t in ipairs(PV.TAX) do
			ui.button(t[1], 44 + (i - 1) * 212, y + 240, 200, 76, function() PV.set_tax(i); app.save(); app.refresh() end, { selected = P.tax == i, font = F.small })
		end
		ui.ink("Low tax pleases the people; heavy tax fills the treasury but costs approval every season.", 44, y + 330, 620, { font = F.small, color = C.ink2 })
		local warn = {}
		if P.approval < 30 then table.insert(warn, "Approval is dangerously low. Two seasons below 25 means revolt.") end
		if (st.favour or 0) < 30 then table.insert(warn, "The King's favour is slipping. Below 20, he recalls you.") end
		if P.treasury < 0 then table.insert(warn, "The treasury is in debt. Soldiers will desert.") end
		if #warn > 0 then ui.ink(table.concat(warn, "\n"), 44, y + 420, 620, { font = F.small, color = vmath.vector4(0.55, 0.12, 0.08, 1) }) end
	elseif a.tab == "build" then
		local y = 360
		for _, site in ipairs(PV.SITES) do
			local s = P.sites[site.id]
			ui.ink(site.name, 44, y, 300, { font = F.bold })
			local stage = PV.STAGES[s.stage] .. (s.work > 0 and ("  (work: " .. s.work .. (s.work == 1 and " season" or " seasons") .. " left)") or "")
			ui.ink(stage, 44, y + 34, 420, { font = F.small, color = s.stage == 3 and vmath.vector4(0.15, 0.4, 0.1, 1) or C.ink2 })
			ui.ink(site.desc[s.stage], 44, y + 62, 440, { font = F.small, color = C.ink2 })
			if s.stage < 3 and s.work == 0 then
				local cost = site.cost[s.stage]
				local can = PV.can_fund(site.id)
				ui.button((s.stage == 1 and "Restore " or "Complete ") .. cost, 500, y + 10, 180, 72, function() act(PV.fund(site.id)) end, { enabled = can, font = F.small })
			end
			y = y + 106
		end
		ui.ink("Building costs crowns, not decrees. Each step takes two seasons.", 44, 1196, 620, { font = F.small, color = C.ink2 })
	else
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
		row("Festival", "80 crowns. A big boost to approval, and a little royal favour.", "Feast!", function() act(PV.festival()) end, not P.festival_held)
		row("Tribute to the King", "100 crowns of silver sent to Thornmere. Royal favour up.", "Send", function() act(PV.tribute()) end)
		row("Muster troops", "60 crowns. More soldiers, stronger defence (better with barracks).", "Muster", function() act(PV.muster()) end)
		ui.ink("Unused decrees are lost when the season ends. End the season by using your time slots.", 44, y + 10, 620, { font = F.small, color = C.ink2 })
	end
end
