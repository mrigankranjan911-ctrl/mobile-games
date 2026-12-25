-- Takht: the wardrobe, the courts abroad and the long campaigns
local app = require("game.app"); local ui = require("game.ui"); local sim = require("game.sim"); local D = require("game.data"); local W = require("game.women")
local C, F = ui.COL, ui.FONT
local S = app.screens
local IP = require("game.item_pics"); local CPX = require("game.court_pics")
local SICON = { dress = "loom", head = "crown", armour = "shield", main = "sword", side = "spear", jewel = "gem" }
local function item_pic(i, x, y, s) if IP[i.id] then ui.panel("card", x, y, s, s, C.card); ui.cover(ui.item_tex(i.id), x + 2, y + 2, s - 4, s - 4) else ui.icon(SICON[i.s] or "gem", x + s / 2, y + s / 2, s * .5, C.gold) end end
local SL = { dress = "Dress", head = "Headgear", armour = "Armour", main = "First weapon", side = "Second weapon", j1 = "Jewel", j2 = "Jewel" }
local function item_card(i, x, y, w, h, sel, lab)
	ui.card(x, y, w, h, sel and vmath.vector4(.2, .17, .09, 1) or nil); local ps = math.min(h - 20, 86); item_pic(i, x + 10, y + 10, ps); local tx = x + ps + 24; local tw = w - ps - 40
	ui.text(i.n, tx, y + 10, tw, { font = F.bold, fit = true, color = sel and C.gold or C.text })
	ui.text((lab and lab .. "  ·  " or "") .. sim.boost_text(i) .. "  ·  " .. sim.grand_word(i.g), tx, y + 46, tw, { font = F.tiny, color = C.good, fit = true })
	ui.text(i.t, tx, y + 74, tw, { font = F.tiny, color = C.dim })
end

------------------------------------------------------------------ the wardrobe tab (inside the You page's scroll)
function S._wardrobe(y)
	local st = sim.state(); local wh = S.wwhich or "court"
	for i, t in ipairs({ { "court", "Court" }, { "field", "Field" } }) do ui.button(t[2], 24 + (i - 1) * 340, y, 332, 58, function() S.wwhich = t[1]; app.refresh() end, { style = "card", selected = wh == t[1], font = F.small, name = "outfit " .. t[1] }) end; y = y + 70
	if wh == "court" then local name, txt, g = sim.image("court"); ui.card(24, y, 672, 104); ui.text("Your image: " .. name .. "  (" .. (g > 0 and "+" or "") .. g .. ")", 44, y + 12, 632, { font = F.bold, fit = true, color = C.gold }); ui.text(txt, 44, y + 48, 632, { font = F.tiny, color = C.dim }); y = y + 114
	else ui.card(24, y, 672, 86); ui.text("Worn in battle and on campaign.", 44, y + 12, 632, { font = F.bold, fit = true }); ui.text("Arrows: " .. sim.gear_safe("field") .. " of " .. sim.SAFE_CAP .. " protection. Martial skill +" .. sim.gear_b("mar", "field") .. ".", 44, y + 48, 632, { font = F.tiny, color = C.dim, fit = true }); y = y + 96 end
	local tot = {}; for _, k in ipairs({ "mar", "loo", "cha", "sub", "lrn" }) do local v = sim.gear_b(k, wh); if v ~= 0 then tot[#tot + 1] = "+" .. v .. " " .. D.TN[k] end end
	ui.text("From what you wear: " .. (#tot > 0 and table.concat(tot, ", ") or "nothing yet") .. ". At most +" .. sim.GEAR_CAP .. " to a skill.", 24, y, 672, { font = F.tiny, color = C.dim, fit = true }); y = y + 34
	local o = sim.outfit(wh)
	for _, sl in ipairs(sim.SLOTS) do local i = o[sl[1]] and sim.IT.by[o[sl[1]]]; ui.button("", 24, y, 672, 88, function() app.go("wear", { slot = sl[1], which = wh }) end, { style = "card", name = "slot " .. sl[1] })
		if i and IP[i.id] then item_pic(i, 30, y + 8, 72) else ui.icon(sl[3], 66, y + 44, 40, i and C.gold or C.faint) end; ui.text(sl[2], 108, y + 10, 200, { font = F.tiny, color = C.dim }); ui.text(i and i.n or "Nothing", 108, y + 34, 560, { font = F.small, fit = true, color = i and C.text or C.faint }); if i then ui.text(sim.boost_text(i), 108, y + 62, 560, { font = F.tiny, color = C.good, fit = true }) end; y = y + 96 end
	ui.card(24, y, 672, 88); ui.icon("ringgem", 66, y + 44, 40, C.gold); ui.text("Ring", 108, y + 10, 200, { font = F.tiny, color = C.dim }); ui.text("Your signet ring", 108, y + 34, 560, { font = F.small }); ui.text("+1 Charisma. It seals every farman, and it never comes off.", 108, y + 62, 560, { font = F.tiny, color = C.good, fit = true }); y = y + 100
	ui.button("Wear the best I own", 24, y, 332, 66, function() sim.dress_best(wh); app.save(); ui.sfx("tap"); app.refresh() end, { style = "secondary", font = F.small, name = "dress best" })
	ui.button("The karkhanas", 366, y, 330, 66, function() app.go("toshakhana") end, { font = F.small, name = "toshakhana", icon = "gem" }); y = y + 78
	ui.text("You own " .. sim.owned_n() .. " of " .. #sim.IT.list .. " pieces. The rest come as peshkash from the houses, from jewellers, from courts abroad and as booty.", 24, y, 672, { font = F.tiny, color = C.faint, fit = true }); return y + 40
end

------------------------------------------------------------------ choosing what goes in a slot
S.wear = function(a)
	local st = sim.state(); ui.background(); app.back("me", { t = "arms" }); ui.text(SL[a.slot] .. ((a.which or "court") == "field" and ", for the field" or ", for court"), 110, 24, 560, { font = F.title, fit = true })
	local o = sim.outfit(a.which); local list = sim.items_for(a.slot); local y0 = ui.vscroll_begin("wear", 0, 110, 720, 1058); local y = y0
	if a.slot == "side" or a.slot == "j1" or a.slot == "j2" or a.slot == "head" then ui.button("Nothing", 24, y, 672, 66, function() sim.wear_item(a.which, a.slot, nil); app.save(); app.go("me", { t = "arms" }) end, { style = "secondary", font = F.small, name = "wear none" }); y = y + 76 end
	for _, i in ipairs(list) do item_card(i, 24, y, 672, 128, o[a.slot] == i.id); ui.hit(24, y, 672, 128, function() sim.wear_item(a.which, a.slot, i.id); app.save(); ui.sfx("tap"); app.go("me", { t = "arms" }) end, "wear " .. i.id); y = y + 136 end
	if #list == 0 then ui.text("You've nothing for this yet. Try the toshakhana.", 40, y + 30, 640, { align = "center", color = C.dim }); y = y + 90 end
	ui.vscroll_end(y - y0 + 20)
end

------------------------------------------------------------------ the toshakhana's dealers
S.toshakhana = function(a)
	local st = sim.state(); ui.background(); app.back("me", { t = "arms" }); ui.text("The karkhanas", 110, 24, 500, { font = F.title, fit = true })
	ui.text("The imperial workshops send up what they've made this " .. (st.phase == 3 and "harvest" or "season") .. ": everyday clothes and arms. Finer things come as peshkash from the great houses, from jewellers, from courts abroad and from the battlefield. Your purse: " .. app.num(math.floor(st.purse)) .. " mohurs.", 24, 108, 672, { font = F.small, color = C.dim })
	local y = 236; local list = sim.shop()
	for _, i in ipairs(list) do item_card(i, 24, y, 500, 132, nil, SL[i.s] or "Jewel"); ui.button(app.num(i.p), 534, y + 34, 162, 64, function() sim.buy_item(i.id); local o = sim.outfit("court"); app.save(); ui.sfx("cash"); app.popup({ title = i.n, text = "It's yours, and it's in your wardrobe. " .. i.t, mood = "good", buttons = { { "Wear it now", function() sim.wear_item("court", i.s == "jewel" and (o.j1 and "j2" or "j1") or i.s, i.id); app.save(); app.go("toshakhana") end }, { "Put it away", function() app.go("toshakhana") end, style = "secondary" } } }) end, { font = F.small, enabled = st.purse >= i.p, name = "buy " .. i.id, icon = "gem" }); y = y + 142 end
	if #list == 0 then ui.text("You've bought everything they have. They're going to retire on you.", 40, 300, 640, { align = "center", color = C.dim }) end
	app.tabbar("me")
end

------------------------------------------------------------------ the courts abroad (a tab of the court page)
local CI = { persia = "palace", uzbek = "horse", ottoman = "moon", ava = "temple", siam = "lotus", aceh = "ship", kandy = "gem", china = "scroll" }
function S._abroad(y)
	local st = sim.state(); ui.text("One embassy a year to each court, and it doesn't cost a move.", 24, y, 672, { font = F.tiny, color = C.dim, fit = true }); y = y + 34
	local y0 = ui.vscroll_begin("abroad", 0, y, 720, 1168 - y); local yy = y0
	for _, c in ipairs(sim.AB.COURTS) do local r = math.floor(sim.ab_rel(c.id)); local ready = sim.ab_ready(c.id)
		ui.button("", 24, yy, 672, 122, function() S._court_pop(c.id) end, { style = "card", name = "abroad " .. c.id })
		if CPX["e_" .. c.id] then app.man("e_" .. c.id, 32, yy + 8, 78, 106) else ui.icon(CI[c.id] or "landmark", 70, yy + 52, 48, ready and C.gold or C.faint) end; ui.text(c.name, 118, yy + 10, 400, { font = F.bold, fit = true }); ui.text(sim.court_ruler(c) .. ", at " .. c.seat, 118, yy + 44, 560, { font = F.tiny, color = C.dim, fit = true })
		app.stat("Goodwill", r, 118, yy + 72, 280, app.mood(r)); local tl = sim.ab_trade_lv(c.id)
		ui.text((ready and "An embassy this year" or "Next year") .. (tl > 0 and string.format("  ·  treaty, %.1f lakh", sim.ab_trade_val(c.id)) or ""), 418, yy + 80, 262, { font = F.tiny, color = ready and C.gold or C.faint, fit = true, align = "right" }); yy = yy + 130 end
	ui.vscroll_end(yy - y0 + 10)
end
local function offer_line(id) local d = W.by[id]; return d.from .. ". " .. d.look end
function S._court_pop(id)
	local st = sim.state(); local c = sim.AB.by[id]; local ready = sim.ab_ready(id); local why_t = sim.ab_trade_why(id); local why_b = sim.ab_bride_why(id)
	local function done(t, mood) app.save(); app.popup({ title = c.name, text = t, mood = mood or "good", buttons = { { "Go on", function() app.refresh() end } } }) end
	local b = {
		{ "Send gifts  (" .. sim.AB_GIFT .. " mohurs)", function() local ok, g = sim.ab_gift(id); ui.sfx("cash"); done((ok and "Your envoy's received in the great hall, and the presents are admired out loud." or "The presents are accepted, and counted.") .. " Goodwill +" .. g .. ".") end, enabled = ready and st.purse >= sim.AB_GIFT, style = "secondary" },
		{ "Seek a trade treaty  (8 lakh" .. (why_t and ", " .. why_t:lower() or "") .. ")", function() local ok = sim.ab_trade(id); done(ok and string.format("They sign. Their merchants will come to Surat and Hooghly, and yours to %s. The customs should bring about %.1f lakh a harvest at first, and twice that in ten years if you stay friends. Below 30 goodwill it lapses.", c.seat, sim.ab_trade_base(id)) or "They'll think about it, which means no.", ok and "coin" or "scene") end, enabled = ready and not why_t and st.khaz >= 8, style = "secondary" },
		{ "Exchange scholars", function() local ok, t = sim.ab_scholars(id); done((ok and c.sch or "A few come, and argue about the food.") .. (t ~= "" and "\n\n" .. t or "")) end, enabled = ready, style = "secondary" },
		{ "Ask for a bride" .. (why_b and "  (" .. why_b:lower() .. ")" or ""), function() S._brides(id) end, enabled = ready and not why_b },
		{ "Close", nil, style = "secondary" } }
	app.popup({ title = c.name, manface = CPX["e_" .. id] and "e_" .. id or nil, text = c.t .. "\n\n" .. sim.court_ruler(c) .. " rules from " .. c.seat .. ". Goodwill " .. math.floor(sim.ab_rel(id)) .. "." .. (sim.ab_treaty(id) and string.format(" The treaty brings %.1f lakh a harvest.", sim.ab_trade_val(id)) or string.format(" A treaty would bring about %.1f lakh a harvest at first.", sim.ab_trade_base(id))) .. (ready and "" or "\n\nYou've sent an embassy this year already."), buttons = b })
end
function S._brides(id)
	local c = sim.AB.by[id]; local t = sim.ab_ask(id); app.save()
	if #t == 0 then app.msg("They write that there's nobody they can send just now. It sounds true.", nil, c.name) return end
	local txt = "Their envoy describes " .. (#t == 1 and "one lady" or "two ladies") .. " who'd come to Agra, if you ask for her:\n\n"
	for i, w in ipairs(t) do txt = txt .. i .. ". " .. offer_line(w) .. "\n\n" end
	local b = {}; for i, w in ipairs(t) do b[#b + 1] = { (#t == 1 and "Ask for her" or i == 1 and "Ask for the first" or "Ask for the second"), function() sim.ab_take(id, w); app.save(); app.msg(W.by[w].name .. " arrives with the next embassy. " .. (sim.can_wed(w) and "She's come to be your wife, if you can win her." or "She'll be at court; whether she stays with you is up to her, and you."), "love", c.name, function() app.refresh() end) end } end
	b[#b + 1] = { "Neither", function() sim.ab_refuse(id); app.save(); app.refresh() end, style = "secondary" }
	app.popup({ title = "From " .. c.seat, text = txt, buttons = b })
end

------------------------------------------------------------------ the long campaigns
local function qword(q) return q >= .6 and "able" or q >= .4 and "fair" or "weak" end
function S._camp_setup(x)
	local st = sim.state(); local l = sim.CP.LANDS[x]; local b = {}
	for _, r in ipairs(sim.camp_regents()) do b[#b + 1] = { "Leave " .. r.n .. " in Agra  (" .. qword(r.q) .. ")", function() S._camp_with(x, r, {}) end, style = "secondary" } end
	b[#b + 1] = { "Not now", nil, style = "secondary" }
	app.popup({ title = l.t, text = l.s .. string.format("\n\nAbout %d lakh a harvest for the army, and the siege works on top. A regent hears the petitions; you have two moves a harvest; Danger rises while you're gone, less with a good regent. What you do on the march makes the siege shorter.%s\n\nWho rules in Agra?", sim.camp_cost(), x == "persia" and " The Shah will know the day you march, and won't forgive it while you hold Kandahar." or ""), buttons = b })
end
function S._camp_with(x, reg, with)
	local st = sim.state(); local b = {}; local cand = {}
	for _, id in ipairs(sim.harem()) do local taken = false; for _, w in ipairs(with) do if w == id then taken = true end end; if not taken then cand[#cand + 1] = id end end
	table.sort(cand, function(p, q) return st.w[p].love > st.w[q].love end)
	if #with < 2 then for k = 1, math.min(5, #cand) do local id = cand[k]; local w = st.w[id]; b[#b + 1] = { "Take " .. W.by[id].short .. (w.dm and "  (with child: a risk)" or ""), function() local t = {}; for _, w2 in ipairs(with) do t[#t + 1] = w2 end; t[#t + 1] = id; S._camp_with(x, reg, t) end, style = "secondary", font = F.small } end end
	b[#b + 1] = { "March  (a move)", function() sim.camp_start(x, reg, with); app.save(); ui.sfx("fanfare"); app.go("home") end }
	b[#b + 1] = { "Not now", nil, style = "secondary" }
	local names = {}; for _, w in ipairs(with) do names[#names + 1] = W.by[w].short end
	app.popup({ title = "Who rides with you?", text = "Mumtaz Mahal went everywhere with Shah Jahan, and died in childbirth in camp at Burhanpur. Up to two ladies of the harem can come; only they'll have your evenings while you're away." .. (#names > 0 and "\n\nWith you: " .. table.concat(names, " and ") .. "." or ""), buttons = b })
end
function S._camp_card(y)
	local st = sim.state(); local c = st.camp; local l = sim.CP.LANDS[c.x]; local names = {}; for _, w in ipairs(c.with) do names[#names + 1] = W.by[w].short end
	ui.card(24, y, 672, 196); ui.icon("sword", 66, y + 50, 46, C.gold); ui.text("On campaign: " .. l.t, 110, y + 12, 570, { font = F.bold, fit = true, color = C.gold })
	local m = function(n) return n .. (n == 1 and " month" or " months") end
	local line = c.st == "march" and string.format("On the march to %s: %s to go.", l.place, m(c.left)) or c.st == "siege" and string.format("The siege of %s, month %d: the works %d%% done, %s.", l.place, c.sm, math.floor(c.prog), sim.CAMP_HOW[c.how]:lower()) or c.st == "home" and string.format("Marching home: %s to Agra.", m(c.left)) or "Settling the conquest."
	ui.text(line, 110, y + 48, 570, { font = F.small, fit = true })
	ui.text(string.format("%s rules in Agra. %s", c.reg and c.reg.n or "The council", #names > 0 and "With you: " .. table.concat(names, ", ") .. "." or "You rode alone."), 110, y + 84, 570, { font = F.tiny, color = C.dim })
	if c.st ~= "home" then ui.button("Turn back", 450, y + 128, 230, 56, function() app.popup({ title = "Turn back?", text = "The army comes home, and the land you went for is exactly where it was. Iqbal -3.", buttons = { { "Turn back", function() sim.camp_back(); app.save(); app.refresh() end }, { "Stay", nil, style = "secondary" } } }) end, { style = "danger", font = F.small, name = "camp back" }) end
	return y + 206
end
