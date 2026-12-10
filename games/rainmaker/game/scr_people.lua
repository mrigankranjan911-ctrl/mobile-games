-- The Rolodex, the News and You.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local A = require("game.actions")
local B = require("game.biz")
local W = require("game.world")
local E = require("game.econ")
local D = require("game.data")
local U = require("game.util")
local C, FT = ui.COL, ui.FONT

------------------------------------------------------------------ rolodex
local filter = "all"
local KIND = { client = "Client", investor = "Investor", peer = "Peer", press = "Press", talent = "Talent" }
local function contact_popup(c)
	local st = sim.state()
	local where = c.kind == "client" and W.client(c.company).name or c.kind == "investor" and st.investors[c.inv].name or c.title
	local lines = { c.title .. (c.kind ~= "peer" and c.kind ~= "press" and (", " .. where) or ""), "Relationship " .. math.floor(c.rel) .. "/100 · met " .. U.qname(c.met) }
	if c.kind == "client" then
		local cl = W.client(c.company)
		table.insert(lines, D.size(cl.size).name .. " · " .. require("game.names").industry(cl.ind).name)
		local status = ({ none = "Not a client", prospect = "In your pipeline", client = "Your client", former = "Former client" })[cl.status] or ""
		if sim.founder() then table.insert(lines, status) end
	end
	table.insert(lines, "\nRelationships fade if you don't stay in touch. Dinner (Restaurant) or golf (Golf Club) keeps them warm" ..
		(sim.founder() and c.kind == "client" and "; pitch them in Cyber City." or "."))
	local buttons = {}
	if c.sex == "f" and (not c.rom or c.rom.status == "unmet") then
		table.insert(buttons, { "Ask her out", function() app.ask_out(c) end, style = "secondary" })
		local note = R.gap_note(c)
		if note then table.insert(lines, note) end
	end
	if c.rom and c.rom.status ~= "unmet" then table.insert(buttons, { "Love life", function() app.woman_popup(c) end, style = "secondary" }) end
	table.insert(buttons, { "Close" })
	app.popup({ title = c.name, portrait = c.pt, name = c.name, text = table.concat(lines, "\n"), buttons = buttons })
end
app.screens.rolodex = function()
	local st = sim.state()
	ui.background()
	app.header()
	app.segments({ { "all", "All" }, { "client", "Clients" }, { "investor", "Investors" }, { "other", "Others" } }, filter, 168, function(f) filter = f; app.refresh() end)
	local list = A.contacts(function(c)
		if filter == "all" then return true end
		if filter == "other" then return c.kind ~= "client" and c.kind ~= "investor" end
		return c.kind == filter
	end)
	ui.text(#st.contacts .. " people in your rolodex", 32, 252, 656, { font = FT.small, color = C.dim, shadow = false })
	local y0 = ui.scroll_begin("rolodex", 0, 290, 720, 870)
	local y = y0
	for _, c in ipairs(list) do
		ui.button("", 24, y, 672, 100, function() contact_popup(c) end, { style = "card" })
		ui.portrait(c.pt, 40, y + 14, 72, { name = c.name })
		ui.text(c.name, 128, y + 12, 380, { font = FT.bold, shadow = false, fit = true })
		local where = c.kind == "client" and W.client(c.company).name or c.kind == "investor" and st.investors[c.inv].name or c.title
		ui.text((c.kind == "client" and (c.title .. " · ") or "") .. where, 128, y + 54, 400, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
		ui.text(KIND[c.kind] or "", 530, y + 14, 140, { font = FT.tiny, align = "right", color = c.kind == "investor" and C.violet or c.kind == "client" and C.info or C.dim, shadow = false })
		ui.bar(540, y + 52, 130, 24, c.rel, 100, c.rel >= 60 and C.good or c.rel >= 30 and C.warn or C.bad)
		y = y + 110
	end
	if #list == 0 then ui.text("Nobody here yet. Events, golf, the bar and client work all bring new people.", 32, y + 20, 656, { font = FT.body, color = C.dim, shadow = false }) y = y + 120 end
	ui.scroll_end(y - y0 + 20)
	app.tabbar("rolodex")
	app.show_toasts()
end

------------------------------------------------------------------ news
local ntab = "news"
app.screens.news = function()
	local st = sim.state()
	ui.background()
	app.header()
	app.segments({ { "news", "Headlines" }, { "economy", "Economy" }, { "rank", "Rankings" } }, ntab, 168, function(t) ntab = t; app.refresh() end)
	local y0 = ui.scroll_begin("news_" .. ntab, 0, 250, 720, 910)
	local y = y0
	if ntab == "news" then
		for _, n in ipairs(st.news) do
			local th = ui.text_height(n.t, 610, FT.small)
			ui.card(24, y, 672, th + 64)
			ui.text(U.qname(n.q), 48, y + 12, 300, { font = FT.tiny, color = C.faint, shadow = false })
			ui.text(n.t, 48, y + 40, 610, { font = FT.small, color = n.k == "bad" and C.bad or n.k == "good" and C.good or C.text, shadow = false })
			y = y + th + 76
		end
	elseif ntab == "economy" then
		local d = E.describe(st.econ)
		ui.card(24, y, 672, 300)
		local yy = y + 18
		yy = app.kv("The cycle", d.regime, yy, (d.regime == "Crash" or d.regime == "Slowdown") and C.bad or C.good)
		yy = app.kv("IT spending", d.demand, yy)
		yy = app.kv("Clients paying", d.pay, yy)
		yy = app.kv("Talent market", d.talent, yy)
		yy = app.kv("Funding", d.vc, yy)
		yy = app.kv("SaaS revenue multiple", U.round(st.econ.multiple, 1) .. "x", yy, C.gold)
		yy = app.kv("Bank lending rate", U.pct(E.interest(st.econ), 1), yy)
		y = y + 316
		y = app.section("Demand by category", y)
		for _, cat in ipairs(E.CATEGORIES) do
			local dem = st.econ.cats[cat.id].demand
			ui.text(cat.name, 48, y + 4, 300, { font = FT.small, color = C.dim, shadow = false })
			ui.bar(330, y, 340, 32, dem, 1.8, dem >= 1.15 and C.good or dem >= 0.8 and C.warn or C.bad, (dem >= 1.15 and "hot" or dem >= 0.8 and "steady" or "cooling") .. (st.econ.cats[cat.id].wave > 0 and " · wave" or ""))
			y = y + 46
		end
		y = y + 10
		-- the multiple over time
		local h = st.econ.history
		if #h > 1 then
			y = app.section("Valuation multiple, recent quarters", y)
			ui.card(24, y, 672, 200)
			local n = math.min(16, #h)
			for k = 1, n do
				local e = h[#h - n + k]
				local bh = 150 * e.multiple / 20
				ui.box(48 + (k - 1) * 39, y + 175 - bh, 28, bh, ({ crash = C.bad, slowdown = C.warn, recovery = C.info, expansion = C.good, boom = C.gold })[e.regime])
			end
			y = y + 216
		end
	else
		local list = W.ranking()
		ui.text("Startups by valuation", 32, y, 656, { font = FT.small, color = C.dim, shadow = false })
		y = y + 36
		for i, e in ipairs(list) do
			if i > 40 then break end
			ui.card(24, y, 672, 64, e.you and C.card3 or C.card)
			ui.text("#" .. i, 40, y + 16, 70, { font = FT.num, color = e.you and C.gold or C.faint, shadow = false })
			ui.text(e.name .. (e.you and "  (you)" or ""), 110, y + 16, 360, { font = FT.bold, color = e.you and C.gold or C.text, shadow = false, fit = true })
			ui.text(U.money(e.val), 470, y + 16, 200, { font = FT.num, align = "right", shadow = false })
			y = y + 72
		end
	end
	ui.scroll_end(y - y0 + 20)
	app.tabbar("news")
	app.show_toasts()
end

------------------------------------------------------------------ life: me, love, stuff, family
local R = require("game.romance")
local L = require("game.life")
local city = require("game.scr_city")
local ltab = "me"

local function me(y)
	local st = sim.state()
	local p = st.player
	ui.card(24, y, 672, 220)
	ui.portrait(nil, 44, y + 22, 132, { name = p.name, tex = require("game.photo").tex(), circle = true, bg = C.card })
	ui.button(require("game.photo").has() and "Change photo" or "Add your photo", 196, y + 150, 250, 48, app.pick_photo, { style = "secondary", font = FT.small, icon = "user" })
	ui.text(p.name, 196, y + 22, 480, { font = FT.head, shadow = false, fit = true })
	ui.text("Age " .. p.age .. " · Level " .. p.level .. " · " .. p.xp .. " XP (next at " .. sim.xp_for(p.level) .. ")", 196, y + 66, 480, { font = FT.small, color = C.dim, shadow = false, fit = true })
	ui.text("Net worth " .. U.money(sim.net_worth()) .. " · savings " .. U.money(p.savings), 196, y + 104, 480, { font = FT.bold, color = C.money, shadow = false, fit = true })
	y = y + 236
	if p.points > 0 then
		ui.text("You have " .. p.points .. " point" .. (p.points > 1 and "s" or "") .. " to spend: tap + (3 per point).", 32, y, 656, { font = FT.small, color = C.violet, shadow = false })
		y = y + 40
	end
	y = app.section("Skills", y)
	local function stat(label, v, key, col)
		ui.text(label, 48, y + 6, 230, { font = FT.small, color = C.dim, shadow = false })
		ui.bar(270, y, 320, 36, v, 100, col or C.info, tostring(math.floor(v)))
		if key and p.points > 0 then ui.button("+", 604, y - 4, 72, 44, function() sim.spend_point(key); app.save(); app.refresh() end, { style = "gold", font = FT.bold }) end
		y = y + 50
	end
	for _, k in ipairs(D.SKILLS) do stat(D.SKILL_NAME[k], p.skills[k], k) end
	stat("Charisma", p.charisma, "charisma", C.love)
	y = y + 6
	y = app.section("You", y)
	stat("Looks", p.looks, nil, C.love)
	stat("Glamour", L.glamour(), nil, C.gold)
	stat("Reputation", math.min(100, p.reputation), nil, C.gold)
	stat("Fitness", p.fitness, nil, C.good)
	stat("Stress", p.stress, nil, p.stress > 75 and C.bad or C.warn)
	y = y + 10
	y = app.section("PR firm (gossip " .. math.floor(st.gossip or 0) .. ")", y)
	local cur = R.pr()
	for i, x in ipairs(R.PR) do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local label = x.cost == 0 and "None" or (x.name .. " · " .. U.money(R.pr_cost(x)) .. "/qtr")
		ui.button(label, 24 + col * 342, y + row * 66, 330, 56, function() R.set_pr(x.id); app.save(); app.refresh() end,
			{ style = cur.id == x.id and "gold" or "card", tint = cur.id ~= x.id and C.card or nil, font = FT.tiny })
	end
	y = y + 2 * 66 + 4
	local prtxt = cur.cost == 0 and "Stories about your private life fade slowly on their own. A PR firm kills them before they run and builds your name." or
		("Kills about " .. cur.cut .. " points of gossip a quarter, cuts the chance of a tabloid story by " .. math.floor((1 - cur.tab) * 100) .. "% and of word reaching your partner by " .. math.floor((1 - cur.found) * 100) .. "%, and adds reputation. Paid from your savings.")
	ui.text(prtxt, 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + ui.text_height(prtxt, 656, FT.tiny) + 16
	y = app.section("Milestones", y)
	local all = {}
	for id, m in pairs(D.MILESTONES) do table.insert(all, { id = id, m = m }) end
	table.sort(all, function(a, b) return a.m[2] < b.m[2] end)
	local got = 0
	for _, e in ipairs(all) do if p.milestones[e.id] then got = got + 1 end end
	ui.text(got .. " of " .. #all .. " earned", 48, y, 600, { font = FT.small, color = C.dim, shadow = false })
	y = y + 40
	for _, e in ipairs(all) do
		local done = p.milestones[e.id]
		ui.icon(done and "check" or "star", 60, y + 16, 26, done and C.good or C.card3)
		ui.text(e.m[1], 90, y, 470, { font = FT.small, color = done and C.text or C.faint, shadow = false, fit = true })
		ui.text("+" .. e.m[2] .. " XP", 560, y, 110, { font = FT.tiny, align = "right", color = done and C.violet or C.faint, shadow = false })
		y = y + 40
	end
	y = y + 20
	ui.button("How to play", 24, y, 324, 70, function() app.go("help", { back = "life" }) end, { style = "card", icon = "help", font = FT.small })
	ui.button("Settings", 372, y, 324, 70, function() app.go("settings", { back = "life" }) end, { style = "card", icon = "gear", font = FT.small })
	return y + 90
end

local STATUS = { met = "Just met", dating = "Dating", partner = "Your girlfriend", fwb = "Friends with benefits", engaged = "Engaged", wife = "Your wife", ex = "Ex", rejected = "Not interested", mistress = "Your mistress" }
function app.woman_popup(w)
	local st = sim.state()
	local p = R.persona(w)
	local r = w.rom
	local ms = R.marital_label(w)
	local lines = { (w.age and (w.age .. " · ") or "") .. R.where(w) .. " · " .. D.city(w.city or "delhi").name .. (ms and (" · " .. ms) or ""),
		p.name .. ": " .. p.text, "Wants: " .. D.WANTS[w.wants or "fun"],
		STATUS[r.status] .. " · affection " .. math.floor(r.aff) .. " · dates " .. (r.dates or 0),
		R.chance_line(w) .. "." }
	if w.preg and w.preg.stage == "keeping" then table.insert(lines, "Expecting your child: due " .. U.qname(w.preg.due) .. ".") end
	if r.back then table.insert(lines, "She came back to you, years after it ended.") end
	if (w.tier or 1) >= 4 and w.kind == "pool" then table.insert(lines, "A celebrity: she warms to money and fame.") end
	if r.status == "mistress" then table.insert(lines, "Your mistress since " .. U.qname(r.since or st.q) .. ". Allowance " .. U.money(R.upkeep(w)) .. " a quarter.") end
	if r.status == "ex" or r.status == "rejected" then
		table.insert(lines, r.how == "never" and "She asked you never to contact her. Years from now, maybe." or
			"It's over, for now. If your life changes a lot, and your fortune most of all, she may get in touch.")
	end
	if w.from_city then table.insert(lines, "Moved to Delhi from " .. D.city(w.from_city).name .. " for you.") end
	if w.visiting then table.insert(lines, "Visiting from " .. D.city(w.visiting).name .. " this quarter.") end
	local can_visit, visit_why = R.can_visit(w)
	if not can_visit and visit_why then table.insert(lines, "Invite her to Delhi: " .. visit_why) end
	local can_inv, inv_why = R.can_invite(w)
	if not can_inv and inv_why and not visit_why then table.insert(lines, "Ask her to move to Delhi: " .. inv_why) end
	table.insert(lines, "\nTake her out from the Restaurant, Lounge Bar, Convention Centre, Luxury Mile or Airport. A night together takes no time slot.")
	local buttons = {}
	if r.status ~= "ex" and r.status ~= "rejected" then
		if (r.texted or -1) < st.q then
			table.insert(buttons, { "Message her", function() r.texted = st.q; r.aff = math.min(100, r.aff + 3); r.last = st.q; app.save(); sim.toast(w.name .. " replied with a smile.", "love") end })
		end
		if R.night_ready(w) then
			table.insert(buttons, { "Spend the night", function() app.night_flow(w) end, style = "secondary" })
		end
		if R.can_try_baby(w) then
			table.insert(buttons, { "Ask her: a baby?", function()
				local ok, t = R.try_baby(w); app.save()
				app.popup({ title = w.name:match("^(%S+)"), portrait = w.pt, name = w.name, mood = ok and "love" or "bad", text = t, buttons = ok and { { "Good night" } } or {
					{ "Spend the night anyway", function() app.night_flow(w) end, enabled = R.night_ready(w) }, { "OK", nil, style = "secondary" } } })
			end, style = "secondary" })
		end
		local can_m = R.can_mistress(w)
		if can_m then
			table.insert(buttons, { "Make her your mistress (" .. U.money(R.upkeep(w)) .. "/qtr)", function()
				local ok, m = R.make_mistress(w); app.save(); app.msg(m, ok and "love" or "bad")
			end, style = "secondary" })
		end
		if r.status == "mistress" then
			table.insert(buttons, { "End the arrangement", function() local m = R.end_mistress(w); app.save(); app.msg(m, "bad") end, style = "secondary" })
		end
		if can_visit then
			local fare = R.visit_fare(w)
			table.insert(buttons, { "Fly her to Delhi for a quarter" .. (fare > 0 and (" (" .. U.money(fare) .. ")") or ""), function()
				if st.player.savings < fare then app.msg("Her ticket costs " .. U.money(fare) .. ".", "bad") return end
				local ok, m = R.invite_visit(w)
				if ok then st.player.savings = st.player.savings - fare end
				app.save(); app.msg(m, ok and "love" or "bad", ok and "She's coming" or "Not this quarter")
			end, style = "secondary", enabled = st.player.savings >= fare })
		end
		if can_inv then
			table.insert(buttons, { "Ask her to move to Delhi", function()
				local ok, m = R.invite_delhi(w); app.save(); app.msg(m, ok and "love" or "bad", ok and "She's moving" or "Not now")
			end, style = "secondary" })
		end
		if r.status == "dating" then
			table.insert(buttons, { "Ask her to be exclusive", function() local ok, m = R.ask_exclusive(w); app.save(); app.msg(m, ok and "love" or nil) end, style = "secondary" })
			table.insert(buttons, { "Keep it casual", function() local ok, m = R.keep_casual(w); app.save(); app.msg(m, ok and "love" or "bad") end, style = "secondary" })
		elseif r.status == "partner" then
			local ring = R.ring_cost(w)
			table.insert(buttons, { "Propose (ring " .. U.money(ring) .. ")", function()
				if st.player.savings < ring then app.msg("The ring costs " .. U.money(ring) .. ".", "bad") return end
				st.player.savings = st.player.savings - ring
				local ok, m = R.propose(w); app.save(); app.msg(m, ok and "love" or "bad")
			end, style = "secondary", enabled = st.player.savings >= ring })
		elseif r.status == "engaged" then
			local cost = R.wedding_cost(w)
			table.insert(buttons, { "Hold the wedding (" .. U.money(cost) .. ")", function()
				if st.player.savings < cost then app.msg("The wedding costs " .. U.money(cost) .. ".", "bad") return end
				st.player.savings = st.player.savings - cost
				local m = R.wed(w); app.save(); app.msg(m, "love")
			end, style = "gold", enabled = st.player.savings >= cost })
		end
		table.insert(buttons, { r.status == "wife" and "Divorce" or "End it", function()
			app.popup({ title = "Are you sure?", text = "This can't be undone.", buttons = { { "End it", function() local m = R.break_up(w); app.save(); app.msg(m, "bad") end, style = "danger" }, { "No" } } })
		end, style = "danger" })
	end
	table.insert(buttons, 1, { "What she's looking for", function() app.read_popup(w, function() app.woman_popup(w) end) end, style = "secondary" })
	table.insert(buttons, { "Close" })
	app.popup({ title = w.name, portrait = w.pt, name = w.name, text = table.concat(lines, "\n"), buttons = buttons })
end
-- 0.5.6: the read on her, in the game's own numbers
function app.read_popup(w, back)
	local buttons = {}
	if w.rom.status == "unmet" then
		table.insert(buttons, { w.fav and "Stop watching her" or "Keep an eye on her", function() R.watch(w, not w.fav); app.save(); app.read_popup(w, back) end, style = w.fav and "secondary" or "gold" })
	end
	table.insert(buttons, { "Back", back })
	app.popup({ title = "What " .. w.name:match("^(%S+)") .. " is looking for", portrait = w.pt, name = w.name, text = table.concat(R.read(w), "\n\n") ..
		(w.fav and "\n\nYou're watching her: she comes first on the app whenever she's on it, and your quarterly report tells you when she's back." or ""), buttons = buttons })
end
local woman_popup = app.woman_popup

-- a night together: no time slot, protection is your call
function app.night_flow(w)
	local first = w.name:match("^(%S+)") or w.name
	app.popup({ title = "Tonight", portrait = w.pt, name = w.name, mood = "love",
		text = first .. " is staying over.",
		buttons = {
			{ "Use a condom", function()
				local t = R.night(w, true); app.save()
				app.popup({ title = first, portrait = w.pt, name = w.name, mood = "love", text = t, buttons = { { "Good night" } } })
			end },
			{ "Go without", function()
				local t = R.night(w, false); app.save()
				app.popup({ title = first, portrait = w.pt, name = w.name, mood = "love", text = t, buttons = { { "Good night" } } })
			end, style = "secondary" },
			{ "Not tonight", nil, style = "secondary" },
		} })
end

-- she's pregnant: the conversation
function app.preg_popup(w)
	local first = w.name:match("^(%S+)") or w.name
	local r = w.rom
	local who
	if r.status == "wife" then who = "Your wife has news."
	elseif R.marital(w) == "married" then who = "She's married, and the baby is yours. She's frightened."
	elseif r.status == "partner" or r.status == "engaged" then who = "It wasn't planned."
	else who = "You haven't been seeing each other long. Neither of you planned this." end
	app.popup({ title = first .. " is pregnant", portrait = w.pt, name = w.name, mood = "love",
		text = who .. " She wants to talk about what happens next. It's her decision, but she wants to know where you stand.",
		buttons = {
			{ "\"I'd love us to keep it.\"", function() local t, m = R.preg_talk(w, "keep"); app.save(); app.msg(t, m, first) end },
			{ "\"It's your call. I'm with you either way.\"", function() local t, m = R.preg_talk(w, "open"); app.save(); app.msg(t, m, first) end, style = "secondary" },
			{ "\"I'm not ready. Would you consider not going ahead?\"", function() local t, m = R.preg_talk(w, "end"); app.save(); app.msg(t, m, first) end, style = "secondary" },
		} })
end

-- Love: a paged grid of faces (no scrolling list), filtered by where things stand
local lfilter, lpage = "close", 1
local LOVE_FILTERS = {
	{ "close", "Close", { partner = true, engaged = true, wife = true, fwb = true, dating = true, mistress = true } },
	{ "met", "Just met", { met = true } },
	{ "past", "Past", { ex = true, rejected = true } },
}
local PER_PAGE = 12
local function love(y)
	local st = sim.state()
	local left = R.swipes_left()
	ui.button("Open the dating app (" .. left .. " swipes left)", 24, y, 672, 76, function() app.go("swipe") end, { style = "primary", icon = "heart", enabled = left > 0 })
	y = y + 88
	local gossip = math.floor(st.gossip or 0)
	ui.text("Appeal " .. math.floor(R.appeal()) .. "  ·  Gossip " .. gossip .. (gossip >= 40 and " (people are talking)" or ""), 32, y, 656,
		{ font = FT.small, color = gossip >= 40 and C.bad or C.dim, fit = true })
	y = y + 40
	-- filters, with counts
	local all = R.known()
	local groups = {}
	for _, f in ipairs(LOVE_FILTERS) do
		local g = {}
		for _, w in ipairs(all) do if f[3][w.rom.status] then table.insert(g, w) end end
		groups[f[1]] = g
	end
	if #groups[lfilter] == 0 then
		for _, f in ipairs(LOVE_FILTERS) do if #groups[f[1]] > 0 then lfilter = f[1]; lpage = 1 break end end
	end
	local fw = 672 / #LOVE_FILTERS
	for i, f in ipairs(LOVE_FILTERS) do
		local on = lfilter == f[1]
		ui.button(f[2] .. " " .. #groups[f[1]], 24 + (i - 1) * fw + 3, y, fw - 6, 52, function() lfilter = f[1]; lpage = 1; app.refresh() end,
			{ style = on and "gold" or "card", font = FT.small, tint = not on and C.card or nil })
	end
	y = y + 66
	local list = groups[lfilter]
	if #list == 0 then
		ui.text("No one yet. Swipe on the dating app, or meet women at the bar, gym, campus, events, the golf club and through work.", 32, y + 20, 656,
			{ font = FT.body, color = C.dim })
		return
	end
	local pages = math.max(1, math.ceil(#list / PER_PAGE))
	lpage = U.clamp(lpage, 1, pages)
	local cw, ch, gap = 162, 200, 8
	for k = 1, PER_PAGE do
		local w = list[(lpage - 1) * PER_PAGE + k]
		if not w then break end
		local r = w.rom
		local col, row = (k - 1) % 4, math.floor((k - 1) / 4)
		local x, cy = 24 + col * (cw + gap), y + row * (ch + 10)
		local off = r.status == "ex" or r.status == "rejected"
		local bg = off and C.card or C.card2
		ui.button("", x, cy, cw, ch, function() woman_popup(w) end, { style = "card", tint = bg })
		ui.portrait(w.pt, x + (cw - 100) / 2, cy + 12, 100, { name = w.name, circle = true, bg = bg, tint = off and vmath.vector4(0.6, 0.6, 0.65, 1) or nil })
		local first = w.name:match("^(%S+)") or w.name
		ui.text(first .. (w.age and (", " .. w.age) or ""), x + 6, cy + 118, cw - 12, { font = FT.tiny, align = "center", fit = true, color = off and C.faint or C.text })
		local tag = (w.preg and w.preg.stage == "keeping") and "Expecting" or STATUS[r.status]
		local ms = R.marital_label(w)
		ui.text(tag .. (ms and (" · " .. ms) or ""), x + 6, cy + 146, cw - 12, { font = FT.tiny, align = "center", fit = true, color = C.dim })
		ui.bar(x + 20, cy + 178, cw - 40, 8, r.aff, 100, off and C.faint or C.love)
	end
	-- pages
	local py = y + 3 * (ch + 10) + 4
	if pages > 1 then
		ui.button("← Prev", 24, py, 170, 56, function() lpage = lpage - 1; app.refresh() end, { style = "secondary", font = FT.small, enabled = lpage > 1 })
		ui.text("Page " .. lpage .. " of " .. pages, 200, py + 14, 320, { font = FT.small, align = "center", color = C.dim })
		ui.button("Next →", 526, py, 170, 56, function() lpage = lpage + 1; app.refresh() end, { style = "secondary", font = FT.small, enabled = lpage < pages })
	end
end

local function stuff(y)
	local st = sim.state()
	local items = L.items()
	local up = 0
	for _, it in ipairs(items) do up = up + it.upkeep end
	ui.text("Home: " .. L.home_name() .. " · upkeep " .. U.money(up) .. " a quarter · glamour " .. math.floor(L.glamour()), 32, y, 656, { font = FT.small, color = C.dim, shadow = false })
	y = y + 44
	if #items == 0 then ui.text("Nothing yet. Go shopping at the Luxury Mile.", 32, y, 656, { font = FT.body, color = C.dim, shadow = false }); return y + 60 end
	for _, it in ipairs(items) do
		ui.card(24, y, 672, 90)
		ui.text(it.name, 48, y + 12, 440, { font = FT.bold, shadow = false, fit = true })
		ui.text(D.KIND_NAME[it.kind] .. " · glamour +" .. it.glam .. " · bought for " .. U.money(it.price), 48, y + 50, 460, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
		ui.button("Sell", 540, y + 18, 130, 54, function()
			local got = L.sell(it.id); app.save(); app.msg("Sold for " .. U.money(got) .. ".", "coin")
		end, { style = "secondary", font = FT.small })
		y = y + 100
	end
	return y
end

local function family(y)
	local st = sim.state()
	local fam = st.family or { kids = {} }
	local w = R.wife()
	ui.card(24, y, 672, 120)
	if w then
		ui.portrait(w.pt, 40, y + 16, 88, { name = w.name })
		ui.text("Your wife, " .. w.name, 144, y + 18, 520, { font = FT.bold, shadow = false, fit = true })
		ui.text("Married " .. U.qname(w.rom.since or st.q) .. " · affection " .. math.floor(w.rom.aff), 144, y + 58, 520, { font = FT.small, color = C.dim, shadow = false, fit = true })
	else
		ui.text("Not married.", 48, y + 40, 600, { font = FT.body, color = C.dim, shadow = false })
	end
	y = y + 136
	for _, m in ipairs(R.expecting()) do
		ui.text("A baby is on the way with " .. m.name .. ": due " .. U.qname(m.preg.due) .. ".", 32, y, 656, { font = FT.body, color = C.love, shadow = false })
		y = y + 48
	end
	y = app.section("Children", y)
	if #fam.kids == 0 then ui.text("None yet.", 48, y, 600, { font = FT.small, color = C.dim, shadow = false }); y = y + 40 end
	local FAM = require("game.family")
	local pend = FAM.pending()
	if #pend > 0 then
		ui.button(#pend .. " decision" .. (#pend > 1 and "s" or "") .. " about your children", 24, y, 672, 60, function() app.kid_decision() end, { style = "gold", font = FT.small })
		y = y + 72
	end
	for _, k in ipairs(fam.kids) do
		local age = FAM.age(k)
		ui.card(24, y, 672, 128)
		ui.text(k.name .. " · " .. (k.sex == "f" and "daughter" or "son") .. " · " .. (age == 0 and "baby" or (age .. " years old")), 48, y + 14, 620, { font = FT.bold, shadow = false, fit = true })
		local who = k.secret and ("Yours, raised by " .. (k.mother or "her") .. "'s husband") or k.love and ("With " .. (k.mother or "her") .. ", your mistress")
			or (k.mother and ("With " .. k.mother) or "")
		ui.text(who, 48, y + 50, 620, { font = FT.tiny, color = k.secret and C.love or C.dim, shadow = false, fit = true })
		local line = FAM.stage(k) .. ((k.traits and #k.traits > 0) and (" · " .. FAM.trait_names(k)) or "") .. (age >= 3 and (" · grades " .. math.floor(k.merit or 0)) or "")
		ui.text(line, 48, y + 84, 470, { font = FT.tiny, color = C.dim, shadow = false, fit = true })
		if k.secret and not k.quiet and age >= 3 and age < 22 then
			ui.button("Pay quietly", 530, y + 74, 150, 44, function() local m = FAM.pay_quietly(k); app.save(); app.msg(m, "love", k.name) end, { style = "secondary", font = FT.tiny })
		elseif FAM.fees(k) > 0 then
			ui.text(U.money(FAM.fees(k)) .. "/yr", 530, y + 84, 140, { font = FT.tiny, align = "right", color = C.dim, shadow = false })
		end
		y = y + 140
	end
	ui.text("Spend Family time at Home: it keeps your marriage strong, your stress low, and your children's grades up.", 32, y + 10, 656, { font = FT.tiny, color = C.dim, shadow = false })
	return y + 60
end

app.screens.life = function()
	local st = sim.state()
	ui.background()
	app.header()
	app.segments({ { "me", "Me" }, { "love", "Love" }, { "stuff", "Stuff" }, { "family", "Family" } }, ltab, 168, function(t) ltab = t; app.refresh() end)
	if ltab == "love" then
		love(250)       -- a paged grid: nothing to scroll
	else
		local y0 = ui.scroll_begin("life_" .. ltab, 0, 250, 720, 910)
		local y = y0
		if ltab == "me" then y = me(y) elseif ltab == "stuff" then y = stuff(y) else y = family(y) end
		ui.scroll_end(y - y0 + 20)
	end
	app.tabbar("life")
	app.show_toasts()
end

------------------------------------------------------------------ the dating app
local deck = "new"
app.screens.swipe = function()
	local st = sim.state()
	ui.background()
	ui.text("Matchmaker", 32, 36, 500, { font = FT.title, shadow = false, color = C.love })
	ui.button("Done", 560, 40, 130, 60, function() app.go("life") end, { style = "secondary", font = FT.small })
	local fresh, second = R.app_profiles(), R.second_profiles()
	if deck == "new" and #fresh == 0 and #second > 0 then deck = "second" end
	if deck == "second" and #second == 0 then deck = "new" end
	local list = deck == "new" and fresh or second
	local left = R.swipes_left()
	ui.text(left .. " swipes left this quarter · " .. D.city(st.city).name, 32, 104, 656, { font = FT.small, color = C.dim, shadow = false })
	app.segments({ { "new", "New " .. #fresh }, { "second", "Second look " .. #second } }, deck, 140, function(d) deck = d; app.refresh() end)
	-- who you want to see: your call
	local ag = R.app_ages()
	local function set(lo, hi)
		ag.lo = U.clamp(lo, R.APP_MIN, R.APP_MAX); ag.hi = U.clamp(hi, R.APP_MIN, R.APP_MAX)
		if ag.lo > ag.hi then ag.lo, ag.hi = ag.hi, ag.lo end
		app.save(); app.refresh()
	end
	local fy = 208
	ui.text("Ages", 32, fy + 12, 80, { font = FT.small, color = C.dim })
	ui.button("–", 100, fy, 56, 50, function() set(ag.lo - 1, ag.hi) end, { style = "secondary", font = FT.bold, enabled = ag.lo > R.APP_MIN })
	ui.text(tostring(ag.lo), 156, fy + 10, 60, { font = FT.bold, align = "center" })
	ui.button("+", 216, fy, 56, 50, function() set(ag.lo + 1, ag.hi) end, { style = "secondary", font = FT.bold, enabled = ag.lo < ag.hi })
	ui.text("to", 272, fy + 12, 44, { font = FT.small, color = C.dim, align = "center" })
	ui.button("–", 316, fy, 56, 50, function() set(ag.lo, ag.hi - 1) end, { style = "secondary", font = FT.bold, enabled = ag.hi > ag.lo })
	ui.text(tostring(ag.hi), 372, fy + 10, 60, { font = FT.bold, align = "center" })
	ui.button("+", 432, fy, 56, 50, function() set(ag.lo, ag.hi + 1) end, { style = "secondary", font = FT.bold, enabled = ag.hi < R.APP_MAX })
	ui.button("Any", 496, fy, 70, 50, function() set(R.APP_MIN, R.APP_MAX) end, { style = "card", tint = C.card, font = FT.tiny })
	ui.button(R.APP_STATUS_NAME[R.app_status()], 574, fy, 114, 50, function() R.next_app_status(); app.save(); app.refresh() end,
		{ style = R.app_status() == "all" and "card" or "gold", tint = R.app_status() == "all" and C.card or nil, font = FT.tiny })
	if left <= 0 or #list == 0 then
		ui.text(left <= 0 and "That's enough for one quarter." or "No one here who fits your filters. Widen the ages, change the status filter, try Second look, or another city.", 32, 340, 656, { font = FT.head, align = "center", shadow = false })
		return
	end
	local w = list[1]
	local p = R.persona(w)
	ui.card(40, 272, 640, 772, C.card2)
	ui.portrait(w.pt, 130, 292, 460, { name = w.name, bg = C.card2 })
	if deck == "second" then
		ui.panel("pill", 146, 308, 250, 40, vmath.vector4(0, 0, 0, 0.6))
		ui.text((w.pass_by or "me") == "her" and "No match last time" or "You passed before", 146, 316, 250, { font = FT.tiny, align = "center", color = C.text })
	end
	ui.text(w.name .. ", " .. w.age, 70, 770, 580, { font = FT.title, shadow = false, fit = true })
	local ms = R.marital_label(w)
	ui.text(p.name .. " · " .. D.TIERS[w.tier] .. (ms and (" · " .. ms) or ""), 70, 828, 580, { font = FT.body, color = C.love, shadow = false, fit = true })
	ui.text("\"" .. w.bio .. "\"", 70, 868, 580, { font = FT.small, color = C.text, shadow = false })
	ui.button(R.chance_line(w) .. " · why?", 60, 980, 400, 56, function() app.read_popup(w, nil) end, { style = "card", tint = C.card, font = FT.tiny })
	ui.button(w.fav and "Watching" or "Watch her", 476, 980, 184, 56, function() R.watch(w, not w.fav); app.save(); app.refresh() end,
		{ style = w.fav and "gold" or "card", tint = (not w.fav) and C.card or nil, font = FT.tiny })
	ui.button("Pass", 60, 1060, 280, 100, function() R.swipe(w, false); app.save(); app.refresh() end, { style = "secondary", font = FT.head })
	ui.button("Like", 380, 1060, 280, 100, function()
		local ok = R.swipe(w, true)
		app.save()
		app.refresh()
		if ok then app.popup({ title = "It's a match!", mood = "love", portrait = w.pt, name = w.name, text = w.name .. " liked you back. Ask her out from the Restaurant, the bar or wherever suits her.", buttons = { { "Nice" } } })
		else sim.toast("No match this time." .. (w.fav and (" She'll see your profile again from " .. U.qname(w.passed + 4) .. ".") or ""), "info") end
	end, { style = "gold", font = FT.head, icon = "heart", icon_color = C.bg })
	app.show_toasts()
end

app.ask_out = function(w)
	local ok = R.ask_out(w)
	app.save()
	if ok then app.popup({ title = "She said yes", mood = "love", portrait = w.pt, name = w.name, text = w.name .. " would love to. Take her out (Restaurant, bar, Luxury Mile...).", buttons = { { "Great" } } })
	else app.popup({ title = "Not interested", mood = "bad", text = w.name .. " politely declined. Things are a little awkward now.", buttons = { { "OK" } } }) end
end
