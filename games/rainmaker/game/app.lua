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
		ui.clear()
		M.updater = nil
		M.screens[M.nav.name](M.nav.args)
		if current and not pending then M.draw_popup(current) end
	until not pending or guard > 5
	rendering = false
end

function M.go(name, args)
	if M.text_handler then M.stop_text() end
	M.nav = { name = name, args = args or {} }
	render()
end
function M.refresh() render() end

------------------------------------------------------------------ pop-ups
-- popup { title=, text=, mood=, portrait=, name=, buttons = { {label, fn, style=}, ... }, list = { {label, sub, fn} } }
function M.popup(p)
	table.insert(popups, p)
	if not current then
		current = table.remove(popups, 1)
		ui.scroll_reset("popup_text")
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
	ui.scroll_reset("popup_text")
	local r = renders
	if fn then fn() end
	if renders == r then render() end
	if current then M.mood_sound(current.mood) end
end
M.close_popup = close
function M.has_popup() return current ~= nil end

function M.draw_popup(p)
	ui.modal_from = #ui.regions + 1
	ui.box(-200, -400, 1120, 2080, C.shade)
	ui.hit(-200, -400, 1120, 2080, function() end)
	local w, x = 660, 30
	local tw = w - 72
	local has_pt = p.portrait ~= nil or p.name ~= nil
	local th = p.text and ui.text_height(p.text, tw, F.body) or 0
	local bh = #(p.buttons or {}) * 90
	local lh = p.list and math.min(#p.list * 104, 620) or 0
	local fixed = 96 + bh + (p.title and 64 or 0) + (has_pt and 150 or 0) + (lh > 0 and lh + 16 or 0)
	local max_h = ui.H - 80
	local text_h = th
	if fixed + th > max_h then text_h = math.max(120, max_h - fixed) end
	local h = math.max(240, text_h + fixed)
	local y = math.max(40, (ui.H - h) / 2)
	local panel = ui.panel("card", x, y, w, h, C.card)
	local ty = y + 32
	if has_pt then
		ui.portrait(p.portrait, ui.W / 2 - 64, ty, 128, { name = p.name })
		ty = ty + 150
	end
	if p.title then
		local col = (p.mood == "bad" and C.bad) or (p.mood == "good" or p.mood == "deal") and C.good or (p.mood == "coin" and C.gold) or (p.mood == "level" and C.violet) or C.text
		ui.text(p.title, x + 36, ty, tw, { font = F.head, align = "center", color = col, shadow = false })
		ty = ty + 64
	end
	if p.text then
		if text_h < th then
			local sy = ui.scroll_begin("popup_text", x + 20, ty - 6, w - 40, text_h + 12)
			ui.text(p.text, x + 36, sy + 6, tw, { color = C.text, shadow = false })
			ui.scroll_end(th + 12)
		else
			ui.text(p.text, x + 36, ty, tw, { color = C.text, shadow = false })
		end
		ty = ty + text_h + 16
	end
	if p.list then
		local sy = ui.scroll_begin("popup_list", x + 16, ty, w - 32, lh)
		for i, e in ipairs(p.list) do
			local ry = sy + (i - 1) * 104
			ui.button("", x + 20, ry, w - 40, 94, function() close(e.fn) end, { style = "card", tint = e.enabled ~= false and C.card3 or vmath.vector4(0.09, 0.12, 0.19, 1) })
			if e.portrait ~= false and e.who then ui.portrait(e.pt, x + 32, ry + 12, 70, { name = e.who }) end
			local lx = x + 32 + ((e.portrait ~= false and e.who) and 86 or 6)
			ui.text(e.label, lx, ry + 12, w - (lx - x) - 50, { font = F.bold, fit = true, shadow = false })
			if e.sub then ui.text(e.sub, lx, ry + 50, w - (lx - x) - 50, { font = F.small, color = e.enabled == false and C.bad or C.dim, fit = true, shadow = false }) end
		end
		ui.scroll_end(#p.list * 104)
		ty = ty + lh + 16
	end
	local by = y + h - bh - 22
	for i, b in ipairs(p.buttons or {}) do
		ui.button(b[1], x + 50, by + (i - 1) * 90, w - 100, 76, function() close(b[2]) end,
			{ enabled = b.enabled ~= false, style = b.style or (i == 1 and "primary" or "secondary") })
	end
	ui.pop(panel)
	if p.mood == "deal" then ui.burst(360, y + 60, C.good, 30); ui.shake(8)
	elseif p.mood == "level" then ui.burst(360, y + 60, C.violet, 34)
	elseif p.mood == "coin" then ui.burst(360, y + 60, C.gold, 20) end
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
		local n = ui.panel("card", 40, y, 640, th + 28, vmath.vector4(0.06, 0.09, 0.16, 0.96))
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
	ui.box(-200, -300, 1120, 450, vmath.vector4(0.04, 0.07, 0.12, 0.96))
	ui.box(0, 148, 720, 2, C.line)
	-- date and time of quarter
	ui.text(U.qname(st.q), 28, 22, 170, { font = F.head, color = C.gold, shadow = false, fit = true })
	ui.text(D.city(st.city or "delhi").name, 200, 30, 230, { font = F.small, color = C.teal, shadow = false, fit = true })
	ui.text("Age " .. p.age .. " · " .. (st.phase == "job" and D.TITLES[st.corp.title].name or (sim.founder() and ("Founder, " .. st.co.name) or "Between jobs")), 28, 62, 420, { font = F.small, color = C.dim, fit = true, shadow = false })
	-- the five slots
	for i = 1, 5 do
		local used = i <= st.slot
		local cur = i == st.slot + 1
		local x = 28 + (i - 1) * 62
		ui.panel("bar", x, 102, 54, 22, used and C.faint or cur and C.gold or C.card3)
	end
	ui.text(st.slot < 5 and D.SLOTS[st.slot + 1] or "Quarter over", 346, 101, 160, { font = F.tiny, color = C.dim, shadow = false, fit = true })
	-- money
	local cash = sim.founder() and st.co.cash or p.savings
	ui.text(U.money(cash), 440, 20, 250, { font = F.head, color = cash < 0 and C.bad or C.text, align = "right", shadow = false, fit = true })
	ui.text(sim.founder() and "company cash" or "your savings", 440, 60, 250, { font = F.tiny, color = C.dim, align = "right", shadow = false })
	-- level
	local need = sim.xp_for(p.level)
	local prev = p.level > 1 and sim.xp_for(p.level - 1) or 0
	ui.bar(520, 96, 170, 34, p.xp - prev, need - prev, C.violet, "Lv " .. p.level .. (p.points > 0 and ("  +" .. p.points) or ""))
	ui.button("", 506, 86, 196, 54, function() M.go("life") end, { style = "ghost", name = "level" })
end

M.TABS = {
	{ id = "city", label = "City", icon = "home" },
	{ id = "work", label = "Work", icon = "briefcase" },
	{ id = "rolodex", label = "Rolodex", icon = "contacts" },
	{ id = "news", label = "News", icon = "news" },
	{ id = "life", label = "Life", icon = "heart" },
}
function M.tabbar(active)
	local st = sim.state()
	ui.box(-200, 1172, 1120, 400, vmath.vector4(0.04, 0.07, 0.12, 0.98))
	ui.box(0, 1172, 720, 2, C.line)
	local w = 720 / #M.TABS
	for i, t in ipairs(M.TABS) do
		local x = (i - 1) * w
		local on = active == t.id
		local label = t.label
		if t.id == "work" and sim.founder() then label = "Company" end
		ui.hit(x, 1174, w, 106, function() M.go(t.id) end, "tab " .. t.id)
		ui.icon(t.icon, x + w / 2, 1210, 40, on and C.gold or C.faint)
		ui.text(label, x, 1236, w, { font = F.tiny, align = "center", color = on and C.gold or C.dim, shadow = false })
		-- alerts: something needs you
		local alert = false
		if t.id == "work" and sim.founder() then
			for _, d in ipairs(st.co.deals) do if d.ready then alert = true end end
			for _, f in ipairs(st.co.raises or {}) do if f.stage == 4 and not f.signed then alert = true end end
		end
		if t.id == "life" and st.player.points > 0 then alert = true end
		if alert then ui.img(ui.ui_tex("circle"), x + w / 2 + 16, 1184, 18, 18, C.bad) end
	end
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
		ui.button(s[2], 24 + (i - 1) * w + 3, y, w - 6, 60, function() on(s[1]) end,
			{ style = active == s[1] and "gold" or "card", font = F.small })
	end
	return y + 76
end

M.HELP = {
	{ "Your goal", "Rise from a fresher at " .. D.FIRM .. " to the top: climb the corporate ladder to the C-suite, or quit at any point and build your own company. There is no single ending: get rich, get famous, build a unicorn, or all three." },
	{ "Time", "Each turn is a quarter with five slots: Morning, Midday, Afternoon, Evening and Night. Doing something at a place on the map uses one slot. When the five are used, end the quarter. Four quarters make a financial year (April to March)." },
	{ "The corporate ladder", "Your performance each quarter comes from the work you do at the Office. The annual appraisal (Q4, January to March) sets your rating, bonus and raise. Promotions also need your boss's opinion, time in the role, and for senior roles, visibility (lead initiatives, speak on panels) and deals you helped win." },
	{ "Quitting", "From the Work tab you can quit and start your own company at any time. Your savings become its first cash, and your contacts come with you." },
	{ "Selling", "Leads come three ways: outbound (you prospect in Cyber City; salespeople prospect on their own), inbound (your brand brings them) and your rolodex (pitch people you know). Deals move Lead → Qualified → Discovery → RFP/POC → Proposal. Meetings, dinners and golf with the client push them along; neglected deals go cold." },
	{ "Closing and terms", "When a deal is ready you negotiate: price (discount, list or premium) and payment terms (the client's terms, Net 30, or 20% advance for a 5% discount). Better terms mean less cash stuck with clients, but a lower chance of winning." },
	{ "Cash is king", "Revenue is earned as you deliver, invoiced monthly and paid on the client's terms, usually late. Big companies pay in 60-90 days, public-sector firms later still. Salaries go out every month regardless. If you can't pay salaries for three months, the company folds. Chase payments, discount invoices with the bank, draw on a credit line, or raise money." },
	{ "Delivery", "Services contracts need engineers on delivery. If you're short, you bill less and clients get unhappy. Products need engineers to build them, then to keep up with the market as it moves." },
	{ "Fundraising", "Meet investors at events and the golf club. Pitch them (video call, dinner or golf) through Intro, Pitch and Partner meeting. If they like your traction, they send a term sheet: accept, counter or decline. Money lands at the end of the quarter, after due diligence." },
	{ "The economy", "The economy runs in cycles: recovery, expansion, boom, slowdown, crash. It moves deal flow, deal sizes, how late clients pay, wages, attrition and what investors will pay. Technology waves lift some categories and age others. Check the News tab." },
	{ "Cities", "Fly from the Airport to Bengaluru, Mumbai, San Francisco, Los Angeles, New York, London or Melbourne (one slot; you come home at the end of the quarter). Prospect and pitch wherever you are. Open an office in a city to hire local salespeople who sell to local clients. Clients abroad pay far more for the same engineers, and usually pay on time." },
	{ "Love", "Meet women on the dating app (Life tab, eight swipes a quarter), at the bar, and now and then wherever you go: the gym, campus, events, the golf club, the Luxury Mile. You can also ask out women you know through work: clients, investors, journalists, your own staff. Take them on dates at the places that suit them; each woman has her own personality and wants. Relationships fade without time together. Workplace romances, cheating and break-ups have consequences: gossip, angry partners, HR complaints and tabloid stories. Everyone is an adult." },
	{ "Lifestyle", "The Luxury Mile sells homes, cars, watches, art, interiors, memorabilia, style and, eventually, a jet. They raise your glamour (which helps in love and business) and some lower your stress, but most cost upkeep every quarter. Founders can pay themselves a bonus from the Money tab, or sell a slice of their stake after a round." },
	{ "Levels", "Everything you achieve gives XP: your first RFP, contract, ₹1 Cr, funding round and more. Each level gives 3 points to spend on your skills on the Life tab." },
	{ "Stress", "Work raises stress; the gym, the bar, golf and rest bring it down. Above 75, you work at 80%." },
}

return M
