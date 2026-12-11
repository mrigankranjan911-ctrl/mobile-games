-- App shell: navigation, pop-ups, toasts, text entry, the header and bottom bar, saving, help.
local ui = require("game.ui")
local sim = require("game.sim")
local U = require("game.util")
local D = require("game.data")
local C, F = ui.COL, ui.FONT

local M = { screens = {}, nav = { name = "title", args = {} }, updater = nil }
local popups = {}
local current

M.SAVE = sys.get_save_file("rainmaker", "save1")
M.SETTINGS = sys.get_save_file("rainmaker", "settings")

function M.save()
	local st = sim.state()
	if st and st.player then sys.save(M.SAVE, st) end
end
function M.has_save()
	local t = sys.load(M.SAVE)
	return t and t.version and t.player ~= nil
end
function M.load()
	local t = sys.load(M.SAVE)
	sim.set_state(t)
	sim.migrate()
	return t
end
function M.save_settings() sys.save(M.SETTINGS, ui.settings) end

local renders = 0
local rendering, pending = false, false
local function render()
	renders = renders + 1
	if rendering then pending = true return end
	rendering = true
	local guard = 0
	repeat
		pending = false
		guard = guard + 1
		-- 0.5.5: a bug in one screen used to leave this flag set, and the game never drew again (it
		-- looked frozen). Now a failing screen shows what broke and a way out; a failing pop-up closes.
		local ok, err = pcall(function()
			ui.clear()
			M.updater = nil
			M.screens[M.nav.name](M.nav.args)
		end)
		if not ok then
			print("SCREEN ERROR (" .. tostring(M.nav.name) .. "): " .. tostring(err))
			current, popups = nil, {}
			pcall(M.draw_error, err)
		elseif current and not pending then
			local ok2, err2 = pcall(M.draw_popup, current)
			if not ok2 then
				print("POPUP ERROR: " .. tostring(err2))
				current = table.remove(popups, 1)
				pending = true
				M.last_error = tostring(err2)
				pcall(sim.toast, "Something went wrong in that window, so it closed. (" .. tostring(err2):gsub("^.-:%d+: ", ""):sub(1, 80) .. ")", "bad")
			end
		end
	until not pending or guard > 5
	rendering = false
end
-- what a broken screen shows instead of freezing
function M.draw_error(err)
	M.last_error = tostring(err)
	ui.clear()
	ui.box(0, 0, 720, 1280, C.bg or vmath.vector4(0.06, 0.07, 0.1, 1))
	ui.text("Something broke on this screen", 40, 360, 640, { font = F.title, align = "center", fit = true })
	ui.text("Your game is saved. Please send Claude a screenshot of this, then tap below to carry on.\n\n" ..
		tostring(M.nav.name) .. ": " .. tostring(err):sub(1, 300), 40, 440, 640, { font = F.small, color = C.dim, shadow = false })
	ui.button("Back to the city", 160, 860, 400, 90, function() M.go("city") end, { style = "primary" })
end

function M.go(name, args)
	if M.text_handler then M.stop_text() end
	M.nav = { name = name, args = args or {} }
	render()
end
function M.refresh() render() end
ui.on_page = function() render() end

------------------------------------------------------------------ pop-ups
-- popup { title=, text=, mood=, portrait=, name=, buttons = { {label, fn, style=}, ... }, list = { {label, sub, fn} } }
function M.popup(p)
	table.insert(popups, p)
	if not current then
		current = table.remove(popups, 1)
		ui.scroll_reset("popup_text"); ui.scroll_reset("popup_list")
		render()
		M.mood_sound(current.mood)
	end
end
function M.mood_sound(m)
	if m == "good" then ui.sfx("good") elseif m == "coin" then ui.sfx("cash") elseif m == "bad" then ui.sfx("bad"); ui.vibrate(40)
	elseif m == "deal" then ui.sfx("deal"); ui.vibrate(60) elseif m == "level" then ui.sfx("fanfare"); ui.vibrate(80) end
end
function M.msg(text, mood, title, on_close)
	M.popup({ text = text, mood = mood, title = title, buttons = { { "OK", on_close } } })
end
local function close(fn)
	current = table.remove(popups, 1)
	ui.scroll_reset("popup_text"); ui.scroll_reset("popup_list")
	local r = renders
	if fn then fn() end
	if renders == r then render() end
	if current then M.mood_sound(current.mood) end
end
M.close_popup = close
function M.has_popup() return current ~= nil end

-- pop-ups are bottom sheets: they slide up from the foot of the screen, thumb-reachable
function M.draw_popup(p)
	ui.modal_from = #ui.regions + 1
	ui.box(-200, -400, 1120, 2080, C.shade)
	ui.hit(-200, -400, 1120, 2080, function() end)
	local _, ey = ui.view_extra()
	local x, w = 0, 720
	local tw = 600
	local lx0 = 60
	local has_pt = p.portrait ~= nil or p.name ~= nil
	local th = p.text and ui.text_height(p.text, tw, F.body) or 0
	local bh = #(p.buttons or {}) * 88
	local lh = p.list and math.min(#p.list * 104, 620) or 0
	local fixed = 92 + bh + (p.title and 62 or 0) + (has_pt and 152 or 0) + (lh > 0 and lh + 16 or 0)
	local max_h = ui.H - 90
	local text_h = th
	if fixed + th > max_h then text_h = math.max(120, max_h - fixed) end
	local h = math.max(260, text_h + fixed)
	local y = ui.H - h
	local g = ui.group_begin()
	ui.panel("sheet", x, y, w, h + ey + 80, C.card2)
	ui.panel("pill", 332, y + 14, 56, 6, vmath.vector4(1, 1, 1, 0.18))
	local ty = y + 40
	if has_pt then
		ui.portrait(p.portrait, ui.W / 2 - 64, ty, 128, { name = p.name, tex = p.portrait_tex, circle = true, bg = C.card2 })
		ty = ty + 152
	end
	if p.title then
		local col = (p.mood == "bad" and C.bad) or (p.mood == "good" or p.mood == "deal") and C.good or (p.mood == "coin" and C.gold) or (p.mood == "level" and C.violet) or C.text
		ui.text(p.title, lx0, ty, tw, { font = F.head, align = "center", color = col })
		ty = ty + 62
	end
	if p.text then
		if text_h < th then
			local sy = ui.scroll_begin("popup_text", lx0 - 16, ty - 6, tw + 32, text_h + 12, { bg = C.card2 })
			ui.text(p.text, lx0, sy + 6, tw, { color = C.dim })
			ui.scroll_end(th + 12)
		else
			ui.text(p.text, lx0, ty, tw, { color = C.dim })
		end
		ty = ty + text_h + 16
	end
	if p.list then
		local sy = ui.scroll_begin("popup_list", 24, ty, 672, lh, { bg = C.card2 })
		for i, e in ipairs(p.list) do
			local ry = sy + (i - 1) * 104
			local on = e.enabled ~= false
			if e.header then
				ui.text(e.label, 40, ry + 40, 640, { font = F.small, color = C.violet, fit = true })
				if e.sub then ui.text(e.sub, 40, ry + 70, 640, { font = F.tiny, color = C.faint, fit = true }) end
			else
			local rt = on and C.card3 or C.card
			if e.info then ui.card(36, ry, 648, 94, C.card3)          -- a line to read, not a button
			else ui.button("", 36, ry, 648, 94, function() close(e.fn) end, { style = "card", enabled = on, tint = rt }) end
			if e.portrait ~= false and e.who then ui.portrait(e.pt, 50, ry + 12, 70, { name = e.who, circle = true, bg = on and rt or C.btn_off }) end
			local lx = 50 + ((e.portrait ~= false and e.who) and 86 or 6)
			ui.text(e.label, lx, ry + 14, 684 - lx - 20, { font = F.bold, fit = true, color = on and C.text or C.faint })
			if e.sub then ui.text(e.sub, lx, ry + 52, 684 - lx - 20, { font = F.small, color = on and C.dim or C.bad, fit = true }) end
			end
		end
		ui.scroll_end(#p.list * 104)
		ty = ty + lh + 16
	end
	local by = y + h - bh - 26
	for i, b in ipairs(p.buttons or {}) do
		ui.button(b[1], 40, by + (i - 1) * 88, 640, 76, function() close(b[2]) end,
			{ enabled = b.enabled ~= false, style = b.style or (i == 1 and "primary" or "secondary") })
	end
	ui.group_end()
	if not p._shown then
		p._shown = true
		gui.set_position(g, vmath.vector3(0, -(h + 40), 0))
		gui.animate(g, "position", vmath.vector3(0, 0, 0), gui.EASING_OUTCUBIC, 0.32)
		if p.mood == "deal" then ui.burst(360, y + 60, C.good, 30); ui.shake(8)
		elseif p.mood == "level" then ui.burst(360, y + 60, C.violet, 34)
		elseif p.mood == "coin" then ui.burst(360, y + 60, C.gold, 20) end
	end
end

------------------------------------------------------------------ toasts
function M.show_toasts()
	local st = sim.state()
	if not st or #st.toasts == 0 then return end
	local y = 168
	for i = 1, math.min(3, #st.toasts) do
		local t = st.toasts[i]
		local col = C[t.k] or C.text
		local th = ui.text_height(t.t, 600, F.small)
		local n = ui.panel("card", 40, y, 640, th + 28, C.card3)
		ui.text(t.t, 60, y + 14, 600, { font = F.small, color = col, shadow = false })
		gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.6, 2.8 + i * 0.4)
		y = y + th + 36
		if t.k == "level" then ui.sfx("fanfare") end
	end
	st.toasts = {}
end

------------------------------------------------------------------ text entry
function M.stop_text()
	pcall(gui.hide_keyboard)
	M.text_handler = nil
	M.editing = nil
end
local function clean(s) return (s or ""):gsub("[%c]", "") end
-- a tappable field: get() returns the text, set(v) stores it
function M.text_field(id, x, y, w, h, get, set, maxlen)
	local editing = M.editing == id
	ui.panel("card", x, y, w, h, editing and C.card3 or C.card)
	ui.text((get() or "") .. (editing and "|" or ""), x + 20, y + h / 2 - ui.line_h(F.bold) / 2 + 2, w - 40, { font = F.bold, fit = true, shadow = false })
	ui.hit(x, y, w, h, function()
		M.editing = id
		M.text_handler = function(kind, t)
			local v = get() or ""
			if kind == "text" then
				if t:find("\n") then M.stop_text() M.refresh() return end
				set((v .. clean(t)):sub(1, maxlen or 24))
			elseif kind == "back" then set(v:sub(1, -2))
			elseif kind == "enter" then M.stop_text() end
			M.refresh()
		end
		gui.show_keyboard(gui.KEYBOARD_TYPE_DEFAULT, false)
		M.refresh()
	end, "field " .. id)
end

------------------------------------------------------------------ chrome: header and bottom bar
function M.header(title)
	local st = sim.state()
	local p = st.player
	local photo = require("game.photo")
	ui.box(-200, -300, 1120, 450, C.glass)
	ui.box(-200, 150, 1120, 1, vmath.vector4(1, 1, 1, 0.07))
	-- when: the quarter, and the city you're in
	local qn = U.qname(st.q)
	ui.text(qn, 28, 16, 240, { font = F.head, fit = true })
	local cx = 28 + math.min(240, ui.str_w(F.head, qn)) + 14
	local city = D.city(st.city or "delhi").name
	local cw = math.min(200, ui.str_w(F.tiny, city) + 28)
	ui.panel("pill", cx, 21, cw, 30, vmath.vector4(0.13, 0.83, 0.93, 0.14))
	ui.text(city, cx, 26, cw, { font = F.tiny, color = C.teal, align = "center", fit = true })
	-- 0.6.0: Chairman once a CEO runs it; with more than one company, tap here to switch
	local LT = require("game.late")
	local many = sim.founder() and #LT.list() > 1
	if many then ui.button("", 20, 54, 340, 44, function() M.switch_popup() end, { style = "ghost" }) end
	ui.text("Age " .. p.age .. " · " .. (st.phase == "job" and D.TITLES[st.corp.title].name or (sim.founder() and ((LT.chairman() and "Chairman, " or "Founder, ") .. st.co.name) or "Between jobs")),
		28, 60, 330, { font = F.small, color = many and C.gold or C.dim, fit = true })
	-- the quarter's slots: spent, now, still to come
	local n = D.SLOT_COUNT
	local sw = (372 - (n - 1) * 6) / n
	for i = 1, n do
		local used, cur = i <= st.slot, i == st.slot + 1
		local x = 28 + (i - 1) * (sw + 6)
		if cur then ui.panel("btn_grad", x, 104, sw, 10, C.white)
		else ui.panel("bar", x, 104, sw, 10, used and vmath.vector4(1, 1, 1, 0.08) or vmath.vector4(1, 1, 1, 0.32)) end
	end
	local left = n - st.slot
	ui.text(st.slot < n and (D.SLOTS[st.slot + 1] .. " · " .. left .. " left") or "Quarter over", 28, 120, 372, { font = F.tiny, color = C.faint, fit = true })
	-- money
	local cash = sim.founder() and st.co.cash or p.savings
	ui.text(U.money(cash), 330, 18, 250, { font = F.head, color = cash < 0 and C.bad or C.money, align = "right", fit = true })
	ui.text(sim.founder() and "company cash" or "your savings", 330, 58, 250, { font = F.tiny, color = C.faint, align = "right" })
	-- level: a slim violet bar
	local need = sim.xp_for(p.level)
	local prev = p.level > 1 and sim.xp_for(p.level - 1) or 0
	ui.text("LV " .. p.level .. (p.points > 0 and ("  ·  +" .. p.points .. " to spend") or ""), 420, 92, 160, { font = F.tiny, color = p.points > 0 and C.gold or C.violet, align = "right", fit = true })
	ui.bar(440, 122, 140, 6, p.xp - prev, need - prev, C.violet)
	-- you: your photo (or initials) in a ring, top right
	ui.img(ui.ui_tex("ring"), 598, 22, 104, 104, C.violet)
	ui.portrait(nil, 606, 30, 88, { name = p.name, tex = photo.tex(), circle = true, bg = C.head_bg })
	ui.button("", 590, 10, 120, 130, function() M.go("life") end, { style = "ghost", name = "level" })
end

M.TABS = {
	{ id = "city", label = "City", icon = "home" },
	{ id = "work", label = "Work", icon = "briefcase" },
	{ id = "rolodex", label = "Rolodex", icon = "contacts" },
	{ id = "news", label = "News", icon = "news" },
	{ id = "life", label = "Life", icon = "heart" },
}
-- a floating glass dock; the current tab sits in a lit pill
function M.tabbar(active)
	local st = sim.state()
	ui.panel("pill", 16, 1178, 688, 88, C.glass)
	ui.panel("outline", 16, 1178, 688, 88, vmath.vector4(1, 1, 1, 0.07))
	local w = 672 / #M.TABS
	for i, t in ipairs(M.TABS) do
		local x = 24 + (i - 1) * w
		local on = active == t.id
		local label = t.label
		if t.id == "work" and sim.founder() then label = "Company" end
		if on then ui.panel("pill", x + 6, 1186, w - 12, 72, vmath.vector4(0.55, 0.42, 1.0, 0.22)) end
		ui.hit(x, 1174, w, 106, function() M.go(t.id) end, "tab " .. t.id)
		ui.icon(t.icon, x + w / 2, 1210, 34, on and C.white or C.faint)
		ui.text(label, x, 1232, w, { font = F.tiny, align = "center", color = on and C.white or C.faint })
		-- alerts: something needs you
		local alert = false
		if t.id == "work" and sim.founder() then
			for _, d in ipairs(st.co.deals) do if d.ready then alert = true end end
			for _, f in ipairs(st.co.raises or {}) do if f.stage == 4 and not f.signed then alert = true end end
		end
		if t.id == "life" and st.player.points > 0 then alert = true end
		if alert then ui.img(ui.ui_tex("circle"), x + w / 2 + 14, 1190, 14, 14, C.bad) end
	end
end

------------------------------------------------------------------ your photo
-- pick a picture from the phone; it shows round in the header, on the Me page and in your news
function M.pick_photo()
	local photo = require("game.photo")
	if not photo.available() then
		M.msg("Choosing a photo works in the Android app. On this build there's no photo picker.", nil, "Your photo")
		return
	end
	photo.pick(function(ok)
		if ok then ui.sfx("good"); M.refresh()
		else M.msg("No photo was chosen. Try again, and pick a picture from your gallery or files.", nil, "Your photo") end
	end)
end
-- a card: your photo, with choose / remove
function M.photo_card(y)
	local photo = require("game.photo")
	local st = sim.state()
	local name = st and st.player and st.player.name or "You"
	ui.card(24, y, 672, 150)
	ui.portrait(nil, 46, y + 21, 108, { name = name, tex = photo.tex(), circle = true, bg = C.card })
	ui.text("Your photo", 178, y + 22, 300, { font = F.bold })
	ui.text(photo.has() and "Shown top right, round." or "Shown top right. Pick one from your gallery.", 178, y + 58, 490, { font = F.small, color = C.dim, fit = true })
	ui.button(photo.has() and "Change" or "Choose a photo", 178, y + 92, 240, 46, M.pick_photo, { style = "primary", font = F.small })
	if photo.has() then
		ui.button("Remove", 430, y + 92, 140, 46, function() photo.remove(); M.refresh() end, { style = "secondary", font = F.small })
	end
	return y + 166
end

------------------------------------------------------------------ small widgets
function M.section(title, y, x, w)
	ui.text(title:upper(), x or 32, y, w or 656, { font = F.tiny, color = C.faint, shadow = false })
	return y + 34
end
-- a key/value line
function M.kv(k, v, y, col, x, w)
	x = x or 48; w = w or 624
	ui.text(k, x, y, w * 0.6, { font = F.small, color = C.dim, shadow = false })
	ui.text(v, x + w * 0.4, y, w * 0.6, { font = F.num, color = col or C.text, align = "right", shadow = false, fit = true })
	return y + 36
end
-- segmented tabs inside a screen
function M.segments(list, active, y, on)
	local w = (720 - 48) / #list
	for i, s in ipairs(list) do
		ui.button(s[2], 24 + (i - 1) * w + 3, y, w - 6, 56, function() on(s[1]) end,
			{ style = active == s[1] and "gold" or "card", font = F.small, tint = active ~= s[1] and C.card or nil })
	end
	return y + 76
end

M.HELP = {
	{ "Your goal", "Rise from a fresher at " .. D.FIRM .. " to the top: climb the corporate ladder to the C-suite, or quit at any point and build your own company. There is no single ending: get rich, get famous, build a unicorn, or all three." },
	{ "Time", "Each turn is a quarter with eight slots, from early morning to late night. Doing something at a place on the map uses one slot. When all eight are used, end the quarter. Four quarters make a financial year (April to March)." },
	{ "The corporate ladder", "Your performance each quarter comes from the work you do at the Office. The annual appraisal (Q4, January to March) sets your rating, bonus and raise. Promotions also need your boss's opinion, time in the role, and for senior roles, visibility (lead initiatives, speak on panels) and deals you helped win." },
	{ "Quitting", "From the Work tab you can quit and start your own company at any time. Your savings become its first cash, and your contacts come with you." },
	{ "Selling", "Leads come three ways: outbound (you prospect in Cyber City; salespeople prospect on their own), inbound (your brand brings them) and your rolodex (pitch people you know). Deals move Lead → Qualified → Discovery → RFP/POC → Proposal. Meetings, dinners and golf with the client push them along; neglected deals go cold." },
	{ "Closing and terms", "When a deal is ready you negotiate: price (discount, list or premium) and payment terms (the client's terms, Net 30, or 20% advance for a 5% discount). Better terms mean less cash stuck with clients, but a lower chance of winning." },
	{ "Cash is king", "Revenue is earned as you deliver, invoiced monthly and paid on the client's terms, usually late. Big companies pay in 60-90 days, public-sector firms later still. Salaries go out every month regardless. If you can't pay salaries for three months, the company folds. Chase payments, discount invoices with the bank, draw on a credit line, or raise money." },
	{ "Delivery", "Services contracts need engineers on delivery. If you're short, you bill less and clients get unhappy. Products need engineers to build them, then to keep up with the market as it moves." },
	{ "Your team", "Engineers deliver services or build products. Product managers each cover about six engineers: on product teams they speed up building (up to about 75% faster with a strong PM on every team) and slow the quality decay that comes with every customer; on delivery they lift quality, which keeps clients happy. Salespeople find and work deals in their own city. Customer Success Managers each look after about ₹10 Cr a year of accounts (biggest first): they keep clients happy, find more work inside them, and win most renewals. People who resign give a quarter's notice: talk to them or counter-offer from the Team tab." },
	{ "Renewals", "Most contracts run a year; big multi-year RFPs run two to five. At the end a contract renews (with a small uplift if a CSM minds the account) or the client walks away. Without a CSM about half walk; with a good one about four in five stay. Platforms renew more often: a client running three of your offerings that work together rarely rips them all out." },
	{ "Deals", "A services deal is people x a monthly rate x months; a software deal is licences x a price per licence x years. Big clients often run multi-year RFPs and ask for several things at once. If you sell the linked pieces, bid them all as one platform: it's worth more (up to +36%), wins more often, and sticks. Anything they ask for that you don't sell counts against you. From a deal's card you can also propose a platform yourself: a bigger deal that takes more work to close." },
	{ "Leadership", "From 15 people you can hire a Chief of Staff, and from 30 a CRO, CTO, Chief Customer Officer and CHRO, through an Executive search at the Office. The CRO routes every deal to the right salesperson and opens big accounts himself; the CTO staffs engineers every quarter: every product keeps a core team so nothing stalls, client work gets what's signed (people who know the practice first), then products being built get enough to launch in about two quarters; if there aren't enough engineers he asks you for more, and engineers you place yourself stay where you put them; the CCO runs the CSMs and protects renewals; the CHRO handles morale, pay and resignations. Hiring, cutting and raises always come to you as a yes or no, with the people named, their talent and cost, and the reasoning. With a CHRO, HR negotiates each new hire's pay toward the market (3-10% off the ask) without souring them. A CRO also moves deals off overloaded salespeople every quarter. Your Chief of Staff briefs you every quarter: where the big deals are brewing, who to see, what's at risk. Leaders are people: each has a style, a weaker one gets things wrong now and then, and rivals try to poach them." },
	{ "Sales capacity", "Each salesperson can work three to six deals properly (more if they're talented); the rest get scraps. Hand a deal to sales and it goes to whoever has the most room. A CSM keeps in touch with the people at the clients they look after, so those relationships stay warm." },
	{ "Gossip", "Your love life gets talked about: affairs, office romances, married women, children outside marriage. Gossip fades on its own, slowly. A PR firm (Life > Me) kills stories before they run: it cuts gossip every quarter, makes tabloid stories and your partner hearing things much less likely, and builds your reputation. Paid from your savings; the fee grows with your fortune." },
	{ "Chairman and CEO", "Once you have 40 people or the company is worth ₹250 Cr, an Executive search can find you a CEO (your own child can be a candidate if they work for you). With a CEO you're the Chairman: he takes your leaders' routine hiring, cutting and pay decisions himself, opens big accounts, and asks you into the two biggest deals each quarter, where your time counts half as much again. Only the big calls come to you (leaders, a family member, five or more exits, anything over 5% of payroll). You can still do everything yourself. Replace him from Funds (a year's pay). Once every company you own has a CEO, you can start another one; tap your title at the top to switch between them." },
	{ "Selling, listing and the board", "From about ₹200 Cr, buyers call: IT firms, private equity and strategic buyers. They offer to buy the whole company, or private equity buys a stake and leaves you in charge. Accept, counter (once), decline, or start a bidding war on a walk-in offer. Or hire bankers to run a sale: bids arrive next quarter (fee 1.5% if you sell). Some buyers want you to stay on for a handover: one Handover meeting a quarter keeps your earnout safe, and you can't start a rival company until it ends. Gains are taxed at 12.5%. To list, you need ₹100 Cr of yearly revenue, a ₹1,000 Cr valuation and a profit over the last year; choose India, the US or the UK. You sell new shares (money for the company) and can sell some of yours. Each quarter you promise growth (cautious, steady or bold); the share price rises when you beat it and falls when you miss. After the lock-in you can sell shares in block deals. The board only bites once you own less than about a quarter: two bad quarters in a row and they can fire your CEO, or vote you out (you keep your shares). Dinner with your board (Restaurant) keeps them on side." },
	{ "Other industries", "When you start a company (your first, or another once each has a CEO), pick an industry: IT, defence & aerospace, clean energy, data centres & AI, or pharma manufacturing (films come next). Each has its own offerings, clients and job titles. Supply contracts pay monthly for units (power, racks, batches) over years; projects are one-off orders billed as they're built, and run late if you're short of people. Many need a plant: build it from Company > Offer. A fifth is paid up front and the rest each quarter, from cash and then the bank, which lends against what you've paid. Plants cost about 1.2% a year to run. Drones, radars and electronic warfare go through field trials before the final stage; aircraft maintenance needs the regulator's approval; new drug contracts start with validation batches. Government buyers run lowest-price tenders, where price beats relationships. Each industry has its own news: border flare-ups, panel price crashes, chip generations, inspections. Own companies in two industries and some offerings help each other win." },
	{ "Films and stars", "A film company has a slate (Company > Offer). Greenlight a film: its market, size, genre and two leads from 80 actresses and 22 actors: stars, rising stars and newcomers. Every film moves their careers: a hit makes a newcomer (and nearly doubles her fee), means less to a star, and a flop costs a star most; newcomers rise at 70 drawing power, rising stars become stars at 84, and a star below 78 slips back. Markets work differently: Hindi and South Indian films pre-sell streaming, TV and music rights that often cover most of the cost, spend about a tenth on marketing and keep 40-45% of the box office; Hollywood (needs a Los Angeles office) spends half the budget or more on marketing, gets less from rights and needs about two and a half times its budget to break even, but hits are huge; British films (a London office) sell territories abroad up front and get the UK tax credit (about a third of the budget under GBP 15m). Stars draw best in their own market; they ask less if they like you and much less if they're yours. A third is paid up front, the rest as it shoots, from cash and then the bank; if the money runs out the shoot stops (find it, or bring in a co-producer). Release it when it's in the can (after two quarters the distributor does): the box office comes from its quality, the stars' pull, the genre's mood and luck. The film then joins your library and catalogue. The actresses are the dating pool's superstars: you meet them on your sets, or they come to you once you're very rich or famous." },
	{ "Directors, writers and rights", "You also hire a director (the biggest single part of how good it is) and a writer for each film: 36 of each, from masters at 90+ (and fees to match) to green ones below 50. Its rights sell territory by territory through the pipeline like any deal (no RFPs): in India streaming, TV, music and brand placements; abroad worldwide streaming and distribution in North America, the UK and Europe, the Gulf and Asia-Pacific (a Hollywood film keeps North America, a British one the UK). Buyers call when you greenlight, after a hit, and every quarter the more famous you are, the bigger your studio's name and the more it's worth; friends at a buyer (golf, dinners) start deals further along and close them more often. Who else makes it: each film needs 2 to 8 crew on set while it shoots, a development head polishes every script, a producer keeps about two shoots on budget, and rights sellers work the deals and bring better prices (Team, then Who does what). Hits lift the stars' pull and fees, and the director's and writer's ratings; flops lower them." },
	{ "Partners", "Systems integrators resell your licences in bulk and pull your engineers into their big programmes. Meet them in the Business district; they sign once your brand is big enough and the relationship is warm. They keep 20-35% of the value and own the client relationship, Selling your software into a client they work with pleases them (it's implementation work for them); selling services direct to a big client they already serve annoys them, more the bigger the services share. Expansion at your own clients is fine. Unseen for two quarters, they cool; below 25 they warn you, and walk a quarter later if you don't meet them. Tap a partner in Company > Partners to see what moved the relationship." },
	{ "Fundraising", "Meet investors at events and the golf club. Pitch them (video call, dinner or golf) through Intro, Pitch and Partner meeting. If they like your traction, they send a term sheet: accept, counter or decline. Money lands at the end of the quarter, after due diligence." },
	{ "The economy", "The economy runs in cycles: recovery, expansion, boom, slowdown, crash. It moves deal flow, deal sizes, how late clients pay, wages, attrition and what investors will pay. Technology waves lift some categories and age others. Check the News tab." },
	{ "Cities", "Fly from the Airport to Bengaluru, Mumbai, San Francisco, Los Angeles, New York, London or Melbourne (one slot). At the end of the quarter you fly home to Delhi, unless one of your companies has an office where you are: then you start the next quarter there. Prospect and pitch wherever you are. Open an office in a city to hire local salespeople who sell to local clients. Clients abroad pay far more: about 3-4x Indian rates for the same engineers in the US, a little less in the UK and Australia, and 3x or more for the same software. They usually pay on time." },
	{ "Love", D.JANTA and "Meet women on the dating app (Life tab, eight swipes a quarter), at the bar, and now and then wherever you go: the gym, campus, events, the golf club, the Luxury Mile. Celebrities notice you once you're rich or famous. You can also ask out women you know through work. Take them on dates at the places that suit them; each woman has her own personality and wants. Relationships fade without time together. Get serious, get engaged, get married; with your wife you can start a family. Everyone is an adult." or "Meet women on the dating app (Life tab, eight swipes a quarter), at the bar, and now and then wherever you go: the gym, campus, events, the golf club, the Luxury Mile. You can also ask out women you know through work: clients, investors, journalists, your own staff. Take them on dates at the places that suit them; each woman has her own personality and wants. Relationships fade without time together. Workplace romances, cheating and break-ups have consequences: gossip, angry partners, HR complaints and tabloid stories. The dating app has a Second look deck for women you passed on, and for women who didn't match you a year ago. Set the ages you want to see on the app; a big age gap makes her less likely to say yes, though glamour, looks, fitness and reputation make up for it, and with enough of them she stops minding your age. Fly a woman from another city to Delhi for a quarter (you pay the ticket; married or not, it's her call), or ask one who's close to you to move here for good. Clients, investors, staff and journalists can be asked out from their card. A night together (after a date, from Home, or from her card) takes no time slot, once a quarter with each woman. With a condom there's a 1% chance of a pregnancy; without, 5%. If she's pregnant, you talk it through, but it's her decision. Some women are married, separated or divorced: a married woman can't marry you unless she leaves her husband, and a separated one has to wait for her divorce. Everyone is an adult." },
	{ D.JANTA and "Celebrities" or "Stars, mistresses and children", D.JANTA and "Celebrities aren't on the ordinary app: they notice you once you're rich or famous, and come over after panels, press interviews, roundtables, at the golf club and on the Luxury Mile." or "Celebrities aren't on the ordinary app: they notice you once you're rich or famous, and come over after panels, press interviews, roundtables, at the golf club and on the Luxury Mile. Ask any woman you're sleeping with whether she wants a baby; it's her call. While you're married or with someone, a woman you're seeing can become your mistress: discreet and low on gossip, for an allowance that grows with your fortune. A married woman may raise your child as her husband's; your Family tab shows the truth." },
	{ "Reading her", "To see what any woman is looking for (her bar against your appeal, the age range she dates, your odds on the app, what she wants and her kind of date), tap the line under her photo on the app, or \"What she's looking for\" on her card. Watch her and she comes first on the app whenever she's on it; your quarterly report tells you when she's back." },
	{ "Children", "Children grow up a year every four quarters. You choose a school at three, perhaps a boarding school at twelve, and a university at eighteen (grades decide where they get in; the brightest win scholarships). At twenty-two they find their own way: a job, a startup you back, or a seat in your company. Family time at Home lifts their grades. Fees come from your savings." },
	{ "Lifestyle", "The Luxury Mile sells homes, cars, watches, art, interiors, memorabilia, style and, eventually, a jet. They raise your glamour (which helps in love and business) and some lower your stress, but most cost upkeep every quarter. Founders can pay themselves a bonus from the Money tab, or sell a slice of their stake after a round." },
	{ "Levels", "Everything you achieve gives XP: your first RFP, contract, ₹1 Cr, funding round and more. Each level gives 3 points to spend on your skills on the Life tab." },
	{ "Stress", "Work raises stress; the gym, the bar, golf and rest bring it down. Above 75, you work at 80%." },
}

return M
