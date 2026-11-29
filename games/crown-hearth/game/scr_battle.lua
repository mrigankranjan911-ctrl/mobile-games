-- Act 2B: raids and battles against the Red Hand.
-- "raid" screen: the horde has arrived - choose to fight in the field, hold the walls or pay.
-- "battle" screen: 3 rounds of tactic cards, then (big fights) a champion duel.
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local D = require("game.data")
local C, F = ui.COL, ui.FONT
local SC = app.screens
local W = sim.war

local function S() return sim.state() end
-- the war-chiefs of the Red Hand (art pack v4, sheets G and J)
local CHIEFS = {
	{ p = "p82", name = "Skarra Bloodbraid" }, { p = "p83", name = "Vorek One-Eye" },
	{ p = "p84", name = "Hessa the Torch" }, { p = "p85", name = "Ulfgar Ironjaw" },
}
local GORRAN = { p = "p81", name = "Gorran the Red" }
local function chief(r)
	if not r then return CHIEFS[1] end
	if r.war then return GORRAN end
	return CHIEFS[(r.size or 1) % #CHIEFS + 1]
end

-- the moor before battle; the raiders' own black hills when you carry the war to them
local function bg(dim, r)
	local camp = r and (r.camp or (r.war and r.war >= 2))
	ui.background(camp and "raider_camp" or "battlefield", dim)
end

SC.raid = function(a)
	local st = S()
	local r = st.war and st.war.raid
	if not r then st.pending_battle = nil; app.go("map") return end
	bg(0.5, r)
	local title = r.camp and "Burning a raider camp" or (r.war and ({ "The Red Hand marches", "Into the hills", "Gorran's hill fort" })[r.war] or "Raiders!")
	app.header(title, nil)
	local ch = chief(r)
	ui.panel("parchment", 24, 150, 672, 420)
	ui.portrait(ch.p, 520, 170, 150)
	ui.ink(ch.name, 500, 330, 190, { font = F.small, align = "center", color = vmath.vector4(0.55, 0.12, 0.08, 1) })
	local text
	if r.camp then
		text = "Your column reaches the raider camp at dusk: about " .. r.size * 10 .. " raiders around their fires."
	elseif r.war == 3 then
		text = "The great counterattack. Gorran's fort squats on its hill with about " .. r.size * 10 .. " of the Red Hand behind the palisade."
	elseif r.war then
		text = "About " .. r.size * 10 .. " raiders under Gorran's banner are coming for " .. W.TARGETS[r.target] .. "."
	else
		text = "The horde is here: about " .. r.size * 10 .. " Red Hand raiders, heading for " .. W.TARGETS[r.target] .. "."
	end
	local field, walls = W.strength("field"), W.strength("walls")
	text = text .. "\n\nYour host: " .. W.units() * 10 .. " troops" .. (W.elf_rangers() > 0 and (" and " .. W.elf_rangers() * 10 .. " elven rangers") or "") ..
		".\nStrength in the field " .. field .. ", behind the walls " .. walls .. ". Theirs: about " .. math.floor(r.size * W.RAIDER_POWER) .. "."
	ui.ink(text, 56, 180, 440, { font = F.small })
	local y = 600
	local function opt(label, desc, fn, enabled)
		ui.button(label, 40, y, 640, 86, fn, { enabled = enabled ~= false })
		ui.text(desc, 40, y + 92, 640, { font = F.small, color = C.dim, align = "center" })
		y = y + 150
	end
	local function fight(plan)
		-- a second tap can land after the raid is already settled
		if not (st.war and st.war.raid) then st.pending_battle = nil; app.go("map") return end
		W.battle_new(plan)
		st.pending_battle = nil
		app.save()
		app.go("battle", {})
	end
	opt("Meet them in the field", "Protects whatever they're after. No help from the walls.", function() fight("field") end)
	if not r.camp and r.war ~= 3 then
		opt("Hold the walls", "Walls multiply your strength, but the villages outside may burn.", function() fight("walls") end)
		if not r.war then
			opt("Pay them off (" .. r.size * 6 .. " crowns)", "No battle. They'll come back hungrier.", function()
				local ok, t = W.pay_off()
				if ok then st.pending_battle = nil; app.save(); app.msg(t, "bad", "Tribute to raiders", function() app.go("map") end, "ev_raid")
				else app.msg(t, "bad", "The treasury") end
			end)
		end
	end
end

local function bar(label, v, v0, y, col)
	ui.text(label, 40, y, 640, { font = F.bold })
	ui.bar(40, y + 40, 640, 40, math.max(0, v), math.max(1, v0), col, tostring(v))
end

SC.battle = function(a)
	local st = S()
	local b = st.battle
	if not b then app.go("map") return end
	bg(0.4, st.war and st.war.raid)
	app.header(b.war == 3 and "The great counterattack" or "Battle", nil)
	bar("Your host" .. (b.ally_queen and "  (with Aelthir)" or ""), b.ours, b.ours0, 140, C.good)
	bar("The Red Hand", b.theirs, b.theirs0, 240, C.bad)
	if a.hit then
		ui.shake(14); ui.vibrate(70)
		ui.burst(360, 300, a.good and C.gold or C.bad, 24)
		a.hit = nil
	end
	-- after three rounds: the duel, then the reckoning
	if b.round > 3 then
		if b.duel and not b.duel_done then
			local champ = b.war == 3 and GORRAN or CHIEFS[4]
			local foe = champ.name
			ui.panel("parchment", 24, 360, 672, 300)
			ui.portrait(champ.p, 500, 384, 170)
			ui.ink("The armies pull apart, bloodied. " .. champ.name .. " strides into the gap and roars a challenge. Your soldiers look to you.", 56, 390, 420)
			ui.button("Fight " .. foe, 110, 720, 500, 120, function()
				sim.start_combat(b.war == 3 and "champion" or "deserter", { kind = "duel", name = champ.name, tier = 3 + (b.war or 0) })
				app.go("combat", {})
			end, { font = F.head })
			ui.button("Send your captain instead", 110, 870, 500, 90, function()
				W.duel_result(math.random() < 0.45); app.refresh()
			end, { font = F.small })
			return
		end
		local res = W.battle_end()
		app.save()
		local text = table.concat(res.lines, "\n\n")
		if b.ally_queen then text = "Queen Sylvaine's silver-armoured host fought at your side.\n\n" .. text end
		if b.ally_princess then text = text .. "\n\n" .. b.ally_princess.first .. " rode beside you through the worst of it. That night, in the victory camp, she finds you by the fire." end
		if res.won then ui.sfx("fanfare") else ui.sfx("bad") end
		local scene = res.won and ((st.war and st.war.gorran_dead and b.war == 3) and "st_gorran" or "ev_victory") or "ev_raid"
		app.msg(text, res.won and "level" or "bad", res.won and "Victory" or "Defeat", function() app.go("map") end, scene)
		return
	end
	local mv = W.MOVES[b.move]
	ui.panel("dark", 24, 350, 672, 170)
	ui.text("Round " .. b.round .. " of 3", 50, 366, 620, { font = F.bold, color = C.gold })
	ui.text(mv.tell, 50, 410, 620, { font = F.small })
	for i, c in ipairs(W.CARDS) do
		local x = 24 + ((i - 1) % 2) * 344
		local y = 540 + math.floor((i - 1) / 2) * 276
		ui.button("", x, y, 328, 264, function()
			local good, text = W.battle_card(c.id)
			ui.sfx(good and "strike" or "hit")
			app.go("battle", { hit = true, good = good })
			app.msg(text, good and "good" or "bad", c.name)
		end, { style = "parchment" })
		ui.img(ui.scene_tex("card_" .. i), x + 6, y + 6, 316, 150)
		ui.ink(c.name, x + 14, y + 160, 300, { font = F.bold, align = "center" })
		ui.ink(c.desc, x + 14, y + 196, 300, { font = F.small, align = "center", color = C.ink2 })
	end
	if #b.log > 0 then
		local l = b.log[#b.log]
		ui.text("Last round: you cut down " .. l.dealt * 10 .. ", lost " .. l.taken * 10 .. ".", 24, 1100, 672, { font = F.small, align = "center", color = C.dim })
	end
end
