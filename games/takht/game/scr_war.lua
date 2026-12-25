-- Choosing a side, the march on Agra, battles and the crown.
local ui = require("game.ui"); local app = require("game.app"); local sim = require("game.sim"); local D = require("game.data")
local C, F = ui.COL, ui.FONT
local S = app.screens
local KIND = { raj = { "rank", "marriage" }, ira = { "rank", "gold" }, tur = { "gold", "land" }, pur = { "land", "marriage" }, ula = { "faith", "gold" }, pan = { "faith", "land" }, mer = { "gold", "rank" } }
function app.promise(id, after)
	local f = sim.idx(D.F, id); local b = {}
	for _, k in ipairs(KIND[id]) do b[#b + 1] = { "Promise: " .. D.OWE[k][2], function() sim.promise(id, k); app.save(); app.popup({ manface = f.man, title = "You've eaten their salt", text = "'We'll ride,' says " .. f.lead .. ". 'And afterwards you'll remember.' It isn't a question.", mood = "good", buttons = { { "Go on", after } } }) end, style = "secondary" } end
	b[#b + 1] = { "Not yet", after, style = "secondary" }
	app.popup({ manface = f.man, title = f.name .. " will ride with you", text = "They'd bring about " .. math.floor(f.men * (.12 + (sim.state().f[id] + 22) / 170) + .5) .. " thousand men. They'll want something for it. If you win, it all falls due in the first years of your reign.", buttons = b, tall = true })
end

S.side = function()
	local st = sim.state(); ui.img(ui.bg_tex("rajmahal"), -40, -60, 800, 1200); ui.box(-200, -400, 1120, 2080, vmath.vector4(.04, .045, .09, .72))
	ui.text("Whose empire?", 40, 40, 640, { font = F.title, align = "center" }); local o, a = sim.forces(); ui.text("Four brothers. And you, with " .. math.floor(o + .5) .. " thousand of your own" .. (a >= 1 and " and " .. math.floor(a + .5) .. " from your allies." or "."), 40, 104, 640, { font = F.small, align = "center", color = C.dim })
	local y = 160
	for _, q in ipairs(D.PRINCES) do if q.id ~= "murad" then ui.card(24, y, 672, 168); app.man(q.man, 36, y + 12, 124, 144); ui.text("Back " .. q.name, 176, y + 14, 380, { font = F.head, fit = true }); ui.text(q.t, 176, y + 54, 504, { font = F.tiny, color = C.dim }); ui.text(math.floor(st.pstr[q.id]) .. " thousand men", 176, y + 130, 300, { font = F.tiny, color = C.gold })
		ui.hit(24, y, 672, 168, function() app.popup({ manface = q.man, title = "Fight for " .. q.name .. "?", text = "He lends you his name and most of his army. When it's over, he'll be emperor, unless you've changed your mind by then.", buttons = { { "Kneel", function() sim.choose_side(q.id); app.save(); app.go("war") end }, { "No", nil } } }) end, "side " .. q.id); y = y + 180 end end
	ui.button("Hold Bengal, and let them fight", 24, y + 6, 672, 78, function() app.popup({ title = "Hold Bengal?", text = "You'll have to beat Shuja here and then whoever wins Agra, when he comes for you. But you'd be fighting at home.", buttons = { { "Bengal's enough", function() sim.choose_side("hold"); S._shuja() end }, { "No", nil } } }) end, { style = "secondary" })
	ui.button("Claim it yourself", 24, y + 96, 672, 100, function() app.popup({ place = "throne", small = true, title = "The Hemu path", mood = "level", text = "A Hindu, with no royal blood, from a village near Arrah. It's been done once. It lasted for weeks, and then there was an arrow. Say it out loud, and see how it sounds.", buttons = { { "It sounds all right", function() sim.choose_side("self"); S._shuja() end }, { "Not yet", nil } } }) end)
	ui.text("The old Emperor's alive. You can still hear the river.", 40, y + 218, 640, { font = F.tiny, align = "center", color = C.faint })
end
function S._shuja()
	local st = sim.state(); local d = 78 - st.p.shuja / 2; app.save()
	local function away() st.fate = st.fate or {}; st.fate.shuja = "fled"; st.pstr.shuja = 0; app.save(); app.go("war") end
	local function fight() sim.battle({ name = "Shah Shuja", str = st.pstr.shuja * .55, kind = "shuja", place = "Rajmahal", man = "shuja" }); app.go("battle") end
	app.popup({ manface = "shuja", title = "But first, the Prince", text = "He's been good to you, on the whole. He's standing between you and the boats, with twelve thousand men and a glass in his hand. 'You?' says Shah Shuja. He looks delighted. Then he looks again.", buttons = {
		{ "Talk him into a ship, and a pension" .. sim.otag("cha", d), function() if sim.roll("cha", d) then st.men = st.men + 4; app.popup({ manface = "shuja", title = "Shuja sails", text = "He's always rather wanted to see Mecca. He embraces you at the water's edge. He leaves you four thousand men, and the bill.", mood = "good", buttons = { { "Upriver, then", away } } }) else app.popup({ manface = "shuja", title = "He puts the glass down", text = "'No,' he says. 'I don't think so. I've been second all my life.'", mood = "bad", buttons = { { "Fight", fight } } }) end end, style = "secondary" },
		{ "Slip away by night with your army" .. sim.otag("sub", 56), function() if sim.roll("sub", 56) then st.p.shuja = 0; app.popup({ title = "Forty miles by dawn", text = "He wakes up to an empty camp and a polite letter. By the time he's read it, his own brothers are at his door.", mood = "good", buttons = { { "Upriver", away } } }) else app.popup({ title = "A dog barks", text = "Only one. It's enough.", mood = "bad", buttons = { { "Fight", fight } } }) end end, style = "secondary" },
		{ "Fight him", fight, style = "secondary" } } })
end

------------------------------------------------------------------ the march
local RX = { .7316 * 1, .6605, .6053, .5763, .4737, .4526 }
local RY = { .4063, .3875, .3969, .3938, .3375, .2906 }
S.war = function()
	local st = sim.state(); local w = st.war; ui.background()
	ui.box(-200, -400, 1120, 530, C.head_bg); ui.text(sim.date(), 24, 12, 420, { font = F.head, fit = true }); ui.text(st.side == "self" and "Your own claim" or st.side == "hold" and "Holding Bengal" or "For " .. sim.idx(D.PRINCES, st.side).name, 24, 50, 420, { font = F.tiny, color = C.gold }); app.help_button(636, 16)
	for i, c in ipairs({ { "coins", app.num(st.khaz), "lakh", C.gold }, { "sword", (function() local o, a = sim.forces(); return a >= 1 and string.format("%d+%dk", math.floor(o + .5), math.floor(a + .5)) or string.format("%dk", math.floor(o + .5)) end)(), "yours + allies", C.info }, { "shield", app.num(sim.strength()), "strength", C.ember }, { "heart", app.num(st.ppl), "people", C.love } }) do local x = 16 + (i - 1) * 172; ui.icon(c[1], x + 18, 101, 28, c[4]); ui.text(c[2], x + 40, 78, 126, { font = F.num, fit = true }); ui.text(c[3], x + 40, 104, 126, { font = F.tiny, color = C.faint, fit = true }) end
	-- the road: the map, close in on the Ganga
	local mw, mh, ox, oy = 1800, 1900, -700, -505; ui.clip_begin(0, 132, 720, 360); ui.img(ui.bg_tex("map"), ox, 132 + oy, mw, mh)
	local function pos(i) return ox + RX[i] * mw, 132 + oy + RY[i] * mh end
	for i = 1, 5 do local x, y = pos(i); local x2, y2 = pos(i + 1); for k = 0, 9 do local t = k / 10; ui.img(ui.ui_tex("circle"), x + (x2 - x) * t - 4, y + (y2 - y) * t - 4, 8, 8, i < st.pos and C.ember or vmath.vector4(.2, .12, .1, .55)) end end
	for i, n in ipairs(sim.ROAD) do local x, y = pos(i); ui.img(ui.ui_tex("circle"), x - 13, y - 13, 26, 26, vmath.vector4(.2, .1, .08, 1)); ui.img(ui.ui_tex("circle"), x - 9, y - 9, 18, 18, i <= st.pos and C.ember or vmath.vector4(.95, .88, .72, 1)); local up = i % 2 == 1; ui.panel("bar", x - 56, up and y - 48 or y + 18, 112, 28, vmath.vector4(.1, .06, .06, .85)); ui.text(n, x - 54, up and y - 46 or y + 20, 108, { font = F.tiny, align = "center", fit = true }) end
	do local x, y = pos(st.pos); app.me_ring(x - 30, y - (st.pos % 2 == 1 and -20 or 84), 60, vmath.vector4(.78, .64, .45, 1)) end
	ui.clip_end(); ui.box(0, 492, 720, 1, C.hair)
	-- the others
	local y = app.section("Who's left", 504); local f = sim.foes(); local hold = w.holder
	if #f == 0 then ui.text("Nobody who matters. The road's open.", 24, y, 672, { font = F.small, color = C.good }) end
	for i, id in ipairs(f) do if i <= 4 then local q = sim.idx(D.PRINCES, id); local x = 24 + (i - 1) * 170; ui.card(x, y, 162, 132, id == hold and C.card3 or C.card); app.man(q.man, x + 8, y + 8, 52, 62); ui.text(q.name:match("^%S+") == "Shah" and "Shuja" or q.name:match("^%S+"), x + 66, y + 26, 90, { font = F.tiny, fit = true }); ui.text(math.floor(st.pstr[id]) .. " thousand", x + 10, y + 78, 144, { font = F.tiny, color = C.gold, fit = true }); ui.text(id == hold and "Holds Agra" or "In the field", x + 10, y + 102, 144, { font = F.tiny, color = id == hold and C.ember or C.faint, fit = true }) end end
	y = 680; ui.card(24, y, 672, 84); ui.text(w.last or "Every month costs money. They're fighting each other, though, and that's free.", 42, y + 12, 636, { font = F.tiny, color = C.dim })
	local function month() local o = sim.war_month(); w.last = table.concat(o, " "); if st.side == "hold" and w.m >= 8 then local h = sim.foes()[1]; if not h then app.save(); sim.over("nawab"); app.go("ending", { p = 1 }) return end; app.popup({ manface = sim.idx(D.PRINCES, h).man, title = sim.idx(D.PRINCES, h).name .. " is coming", text = "He's won, and he's run out of brothers. He's at Patna, and there's nobody else left to be afraid of.", mood = "bad", buttons = { { "Meet him at the river", function() sim.battle({ name = sim.idx(D.PRINCES, h).name, str = st.pstr[h] * .85, kind = "hold", arg = h, place = "Teliyagarhi pass", man = sim.idx(D.PRINCES, h).man }); app.go("battle") end } } }) end; app.save(); app.refresh() end
	local function act(a) local t = sim.war_act(a); month(); app.popup({ title = a == "march" and sim.ROAD[st.pos] or "A month goes by", text = t .. "\n\n" .. w.last, mood = "good", buttons = { { "Go on", function() app.next() end } } }) end
	local foe = st.pos == 5 and hold ~= "you" and hold or st.pos == 6 and sim.foes()[1] or nil; if foe == st.ally then foe = nil end
	y = 778
	if st.side == "hold" then ui.text("Whoever wins will come for you. Get ready.", 24, y + 14, 672, { font = F.small, color = C.gold, align = "center" })
	elseif foe and st.pstr[foe] > 12 then local q = sim.idx(D.PRINCES, foe); ui.button("Give battle to " .. q.name .. "  (" .. math.floor(sim.strength()) .. " against " .. math.floor(st.pstr[foe]) .. ")", 24, y, 672, 80, function() sim.battle({ name = q.name, str = st.pstr[foe], kind = "prince", arg = foe, place = sim.ROAD[st.pos], man = q.man }); app.go("battle") end)
	elseif st.pos == 6 or (st.pos == 5 and #sim.foes() == 0) or (st.ally and st.pos >= 5) then ui.button(st.ally and "It's won" or "Take the throne", 24, y, 672, 80, function() if st.ally then S._kingmaker() else app.go("crown", {}) end end)
	else ui.button("March on " .. sim.ROAD[st.pos + 1], 24, y, 672, 80, function() act("march") end) end
	local o = { { "recruit", "Call for men", "8 lakh", "people", st.khaz >= 8 }, { "drill", "Drill them", "+6% strength", "shield", st.drill < 6 }, { "scout", "Scout", st.scout and "Done" or "See their plan", "eye", not st.scout }, { "alms", "Pay for what you eat", "4 lakh, people +9", "heart", st.khaz >= 4 } }
	for i, v in ipairs(o) do local x, yy = 24 + ((i - 1) % 2) * 340, 870 + math.floor((i - 1) / 2) * 84; ui.button("", x, yy, 332, 76, function() act(v[1]) end, { style = "card", name = v[2], enabled = v[5] }); ui.icon(v[4], x + 36, yy + 38, 36, v[5] and C.gold or C.faint); ui.text(v[2], x + 66, yy + 12, 258, { font = F.small, fit = true, color = v[5] and C.text or C.faint }); ui.text(v[3], x + 66, yy + 42, 258, { font = F.tiny, color = C.dim, fit = true }) end
	y = app.section("Great houses you could win over, for a promise", 1042); local n = 0
	for _, g in ipairs(D.F) do if not st.backed[g.id] and n < 4 then local ok = st.f[g.id] >= 46; local x = 24 + n * 170; ui.button("", x, y, 162, 92, function() app.promise(g.id, function() app.refresh() end) end, { style = "card", name = "promise " .. g.id, enabled = ok }); ui.text(g.short, x + 8, y + 14, 146, { font = F.small, align = "center", fit = true, color = ok and C.text or C.faint }); ui.text(ok and "Will listen" or "Cold: " .. math.floor(st.f[g.id]) .. " of 46", x + 8, y + 50, 146, { font = F.tiny, align = "center", fit = true, color = ok and C.good or C.faint }); n = n + 1 end end
	if n == 0 then ui.text("They're all riding with you. May God help you afterwards.", 24, y + 20, 672, { font = F.small, color = C.gold }) end
	ui.button("Wait a month", 24, 1192, 672, 70, month, { style = "secondary", font = F.small })
end
function S._kingmaker()
	local st = sim.state(); local q = sim.idx(D.PRINCES, st.ally)
	app.popup({ place = "throne", small = true, title = "The Emperor " .. q.name, mood = "level", text = "He sits down. It's a good moment, and you've your hand on the arm of the thing. Every soldier in the room was paid by you. 'Wazir,' he says, smiling. 'What would you like?'", buttons = {
		{ "Wazir will do", function() sim.over("wazir"); app.save(); app.go("ending", { p = 1 }) end, style = "secondary" },
		{ "'Your seat'" .. sim.otag("sub", 62), function() if sim.roll("sub", 62) then st.fate = st.fate or {}; st.fate[st.ally] = "caught"; st.pstr[st.ally] = 0; st.les.trea = 2; st.dtemp = 12; st.ally = nil; app.popup({ title = "Nobody moves", text = "He looks round the room, from face to face, and they all look at you. He gets up. He's still holding his glass of water. You'll always know now how quickly it can be done.", mood = "level", buttons = { { "Sit down", function() app.go("crown", {}) end } } }) else app.popup({ title = "Somebody laughs", text = "It's him. Then nobody's laughing.", mood = "bad", buttons = { { "Run", function() st.war.losses = 2; S._lost("ruin") end } } }) end end, style = "secondary" } } })
end

------------------------------------------------------------------ battle
S.battle = function()
	local st = sim.state(); local b = st.bt; if not b then app.go("home") return end
	ui.img(ui.bg_tex("battle"), -40, -60, 800, 1200); ui.box(-200, -400, 1120, 2080, vmath.vector4(.06, .04, .05, .55))
	ui.text(b.place or "The field", 40, 24, 640, { font = F.title, align = "center", fit = true, shadow = true })
	local function side(x, w, name, v, full, col, right) ui.text(name, x, 222, w, { font = F.small, fit = true, align = right and "right" or nil, shadow = true }); ui.bar(x, 256, w, 22, v, full, col); ui.text(math.floor(v + .5) .. " thousand", x, 284, w, { font = F.tiny, color = C.dim, align = right and "right" or nil, shadow = true }) end
	ui.box(24, 96, 112, 120, C.card3); local t = require("game.photo").tex("me"); if t then app.my_photo(t, 24, 96, 112, 120) else ui.clip_begin(24, 96, 112, 120); app.me(st.face, -6, 78, 172); ui.clip_end() end; app.man(b.man or "bhairav", 584, 96, 112, 120)
	b.split = b.split or { sim.forces() }; side(24, 320, b.split[2] >= 1 and string.format("You: %d + %d allies", math.floor(b.split[1] * b.you / b.yfull + .5), math.floor(b.split[2] * b.you / b.yfull + .5)) or "You", b.you, b.yfull, C.good); side(376, 320, b.name, b.str, b.full, C.bad, true)
	if b.round == 1 and not b.over then
		ui.card(24, 326, 672, 118); ui.text("Where will you lead from?", 44, 338, 630, { font = F.tiny, color = C.dim })
		for i, l in ipairs({ { "horse", "A horse" }, { "elephant", "An elephant: +14%" } }) do ui.button(l[2], 44 + (i - 1) * 320, 368, 310, 60, function() b.lead = l[1]; app.refresh() end, { style = "card", selected = b.lead == l[1], font = F.small }) end
	else local l = b.log[#b.log]; ui.card(24, 326, 672, 118, l.how == "win" and vmath.vector4(.1, .2, .14, .95) or l.how == "lose" and vmath.vector4(.26, .09, .09, .95) or C.card); ui.text((l.how == "win" and "Yours. " or l.how == "lose" and "Theirs. " or "Nobody's. ") .. l.t, 44, 342, 632, { font = F.small }) end
	ui.text("The chance that the arrow finds you, each time: " .. sim.arrow() .. "%", 24, 456, 672, { font = F.tiny, align = "center", color = b.lead == "elephant" and C.warn or C.dim, shadow = true })
	if not b.over then
		ui.card(24, 496, 672, 150); ui.text("Clash " .. b.round .. " of 3", 44, 508, 300, { font = F.tiny, color = C.gold }); ui.text(sim.TELL[b.tell[b.round]], 44, 540, 632, { font = F.bold }); ui.text(b.sure and "Your scouts are certain." or "Your scouts think so. They're right two times in three.", 44, 612, 632, { font = F.tiny, color = b.sure and C.good or C.faint })
		for i, tac in ipairs(sim.TAC) do local y = 668 + (i - 1) * 138; ui.button("", 24, y, 672, 126, function() sim.fight(tac.id); ui.sfx("match"); ui.vibrate(60); app.save(); app.refresh(); ui.shake(10) end, { style = "card", name = tac.id }); ui.icon(tac.icon, 84, y + 63, 72, C.ember); ui.text(tac.name, 150, y + 26, 520, { font = F.head }); ui.text(tac.t, 150, y + 70, 520, { font = F.small, color = C.dim }) end
	else
		local won = b.over == "won"
		ui.text(won and "The field's yours" or b.arrow and "The arrow" or "It's lost", 40, 560, 640, { font = F.title, align = "center", color = won and C.gold or C.bad, shadow = true })
		ui.text(won and "The drums change. It takes a while before anybody believes them. You ride along the line and can't hear what they're shouting. It's your name." or b.arrow and "You never see it. There's a blow, and the sky, and somebody saying that he's down, he's down, and forty thousand men turning round at once." or "You hold the ford until dark, so that the rest of them can get over it. You're the last across.", 50, 640, 620, { align = "center", shadow = true })
		ui.button("Go on", 110, 1100, 500, 92, function() S._after(sim.after_battle()) end)
	end
end
local function home() app.save(); app.go("home"); app.next() end
function S._lost(code)
	local st = sim.state()
	if code == "ruin" and not st.fallen and st.phase == "war" and st.side ~= "hold" then app.save(); app.popup({ place = "river", small = true, title = "Home, by water", mood = "bad", text = "There's a boat at Allahabad, and eleven men in it, and you're one of them. Nobody speaks until Patna.\n\nYou've still got Bengal. Give it two years. They'll come once more, if you call them.", buttons = { { "Go home", function() sim.back_to_bengal(); home() end }, { "It's over", function() sim.over("ruin"); app.save(); app.go("ending", { p = 1 }) end, style = "secondary" } } })
	else sim.over(code); app.save(); app.go("ending", { p = 1 }) end
end
function S._after(c)
	local st = sim.state(); app.save()
	if c == "bier" or c == "ruin" then S._lost(c)
	elseif c == "nawab" then sim.over("nawab"); app.save(); app.go("ending", { p = 1 })
	elseif c == "toppled" then app.popup({ place = "agra", small = true, title = "Out by the water gate", mood = "bad", text = "Zorawar Khan holds the stairs. You get to the boats with your women, your children and a sword. Behind you they're already arguing about the chair.\n\nBengal still remembers you.", buttons = { { "Go east", function() st.holder = "aurangzeb"; local kids, w = st.kids, st.w; sim.back_to_bengal(); st.kids, st.w = kids, w; st.ledger = {}; st.backed = {}; home() end }, { "It's over", function() sim.over("toppled"); app.save(); app.go("ending", { p = 1 }) end, style = "secondary" } } })
	elseif c == "war_lost" then app.go("war"); app.popup({ title = "You fall back", text = "You've lost the field and not the army. One more like it and it's finished.", mood = "bad", buttons = { { "Count the men" } } })
	elseif c == "shuja_won" then app.go("war"); app.popup({ manface = "shuja", title = "Shuja takes ship", text = "His best regiments don't go with him. They've seen you fight, and they'd like, they say, to see some more.", mood = "good", buttons = { { "Upriver" } } })
	elseif c == "prince_won" then local id; for k, v in pairs(st.fate) do if v == "caught" then id = k end end; S._fate(id)
	elseif st.phase == 3 then local T = { coup_won = { "The morning after", "There are gaps in the Hall of Audience, where men used to stand. The others have moved up to fill them. Nobody owes you anything this morning, and they're all very keen to say so.", "level" }, revolt_won = { "It's quiet again", "You hang three men and hire thirty. The rest go back to the harvest. It's late, but there's some.", "good" }, revolt_lost = { "It's gone", "Your army comes home by a different road. There's a new flag, and a new coin, and a province less.", "bad" }, x_won = { "A new province", "The gates open. Somebody gives you a key on a cushion. You've no idea what it opens. The map has to be painted again, bigger.", "level" }, x_lost = { "You come home", "It was the hills, or the rain, or the food. It's always something. They'll sing about it over there.", "bad" }, storm_won = { "Over the walls", "The column goes in through the breach with the drums behind it. By noon your flag's on the citadel, and the fighting's down to the alleys.", "good" }, storm_lost = { "Thrown back", "The ditch is full of your men, and the wall's still theirs. The siege goes on, thinner.", "bad" } }; local t = T[c] or T.revolt_won; app.go("home"); app.popup({ title = t[1], text = t[2], mood = t[3], place = (c == "x_won" or c == "storm_won") and "agra" or nil, small = true, buttons = { { "Go on", home } } })
	else home() end
end
-- what becomes of a beaten prince
function S._fate(id)
	local st = sim.state(); local q = sim.idx(D.PRINCES, id); local function done(f, t, fx, mood) st.fate[id] = f; local x = sim.apply(fx); app.save(); app.popup({ manface = q.man, title = q.name, text = t .. (x ~= "" and "\n\n" .. x or ""), mood = mood, buttons = { { "Go on", function() app.go("war") end } } }) end
	app.popup({ manface = q.man, title = q.name .. " is in your tent", mood = "scene", text = "They've taken his sword, and not his rings. He won't sit. Outside, they've all gone quiet, to hear what kind of king you'll be.", buttons = {
		{ "Give him a garden, a guard and a library", function() done("kept", id == "dara" and "He asks which books. You read him the list. He cries at the Upanishads." or "He laughs at you, quite kindly. 'You'll be sorry,' he says. He isn't threatening you. He's only better informed.", { merc = 2, danger = 4, iqb = 3, w_jahanara = 10 }, "good") end, style = "secondary" },
		{ "Send him to Mecca", function() done("fled", "He goes by sea, with one servant. It's a long way. People come back from Mecca, sometimes.", { just = 1, danger = 2, ula = 5 }, "good") end, style = "secondary" },
		{ "End it tonight", function() done("killed", "It's done with a bowstring, as they do for royal blood. Somebody's holding your horse when you come out. He's very young, and he's looking at you.", { crue = 2, trea = 1, danger = -6, w_jahanara = -20, tur = 4, ppl = -3 }, "bad") end, style = "secondary" } } })
end

S.crown = function(a)
	local st = sim.state(); ui.img(ui.bg_tex("crowning"), -40, -60, 800, 1200); ui.img(ui.ui_tex("fade"), -40, 300, 800, 500); ui.box(-200, 798, 1120, 900, vmath.vector4(.055, .06, .118, 1)); S.rg = S.rg or "Vikramaditya"
	ui.text("How will you be crowned?", 40, 560, 640, { font = F.title, align = "center", fit = true, shadow = true }); local y = 636
	for _, r in ipairs({ { "mughal", "As they were", "The sermon's read in your name, the coin's struck and you sit down. The Iranis, Turanis and ulama are relieved." }, { "hindu", "By fire and water", "The rajyabhisheka, with the seven rivers poured over you. The Rajputs, the pandits and the villages weep. The mosques are very quiet." }, { "both", "Both, on the same day", "It's never been done, and it takes nineteen hours. Everyone's half pleased, and they never forget it." } }) do local on = (a.rite or "both") == r[1]; ui.panel("card", 24, y, 672, 112, on and C.card3 or C.card); if on then ui.panel("outline", 24, y, 672, 112, C.gold) end; ui.text(r[2], 44, y + 10, 630, { font = F.bold }); ui.text(r[3], 44, y + 44, 630, { font = F.tiny, color = C.dim }); ui.hit(24, y, 672, 112, function() app.go("crown", { rite = r[1] }) end, "rite " .. r[1]); y = y + 122 end
	y = app.section("And the name on the coins", y + 2); for i, n in ipairs(D.REGNAL) do ui.button(n, 24 + ((i - 1) % 2) * 340, y + math.floor((i - 1) / 2) * 60, 332, 52, function() S.rg = n; app.refresh() end, { style = "card", selected = S.rg == n, font = F.small }) end
	ui.button("Sit down", 110, 1186, 500, 80, function() local lg = #st.ledger; sim.crown(a.rite or "both", S.rg); app.save(); app.go("home"); app.popup({ place = "throne", title = S.rg .. " " .. st.name, mood = "level", text = "It's colder than you'd thought, and you can feel every jewel in it.\n\n" .. (lg > 0 and "You owe " .. lg .. (lg == 1 and " great house" or " great houses") .. " for this, and they've come to watch you sit. " or "") .. "From now on each turn's a harvest, half a year, with four moves in it. Look at the Danger first, every time.", buttons = { { "Begin", function() app.next() end } } }) end)
end
