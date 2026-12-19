-- The Life tab (how you spend your slots) and the Me tab (stats, career, your profile, the log).
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local love = require("game.love")
local D = require("game.data")
local P = require("game.prompts")
local W = require("game.women")
local STYLE = require("game.style")
local C, F = ui.COL, ui.FONT

local function act(id)
	local ok, why = sim.do_action(id)
	if not ok then app.msg(why, "bad") return end
	ui.sfx("good")
	app.after()
	app.refresh()
end

app.screens.life = function()
	local st = sim.state()
	local p = st.player
	ui.background()
	app.header()
	app.help_button("time")
	local y = 172
	ui.text("How will you spend this slot?", 32, y + 10, 600, { font = F.head })
	y = y + 66
	-- this season's work so far
	local r = sim.rating(p.perf)
	ui.card(24, y, 672, 86)
	ui.text("Work this season", 48, y + 14, 360, { font = F.small, color = C.dim })
	ui.text(sim.RATING_NAME[r] .. " (" .. string.format("%g", math.floor(p.perf * 10 + 0.5) / 10) .. " points)", 48, y + 46, 400, { font = F.bold, color = r >= 4 and C.good or (r <= 2 and C.warn or C.text), fit = true })
	ui.text("5+ is a strong season", 440, y + 46, 230, { font = F.tiny, color = C.faint, align = "right" })
	y = y + 102
	-- the eight things you can do
	for i, a in ipairs(D.ACTIONS) do
		local c, rr = (i - 1) % 2, math.floor((i - 1) / 2)
		local x, yy = 24 + c * 340, y + rr * 124
		local can = sim.can_act(1) and (not a.money or p.money + a.money >= 0)
		ui.button("", x, yy, 332, 114, function() act(a.id) end, { style = "card", enabled = can, name = a.name })
		ui.icon(a.icon, x + 46, yy + 42, 44, can and C.love or C.faint)
		ui.text(a.name, x + 84, yy + 14, 236, { font = F.bold, fit = true, color = can and C.text or C.faint })
		-- what it does, in short: stats on one line, stress and money on the next
		local l1, l2 = {}, {}
		local e = sim.action_effects(a.id)
		if a.perf then table.insert(l1, "Work +" .. a.perf) end
		for _, k in ipairs({ "health", "looks", "intel", "charisma", "fame", "rep" }) do
			local v = e.g[k]
			if v and v ~= 0 then table.insert(l1, (k == "intel" and "Intelligence" or (k == "rep" and "Rep" or D.STAT_NAME[k])) .. " " .. (v > 0 and "+" or "") .. v) end
		end
		if e.stress and e.stress ~= 0 then table.insert(l2, "Stress " .. (e.stress > 0 and "+" or "") .. e.stress) end
		if a.money then table.insert(l2, sim.money(-a.money)) end
		ui.text(table.concat(l1, " · "), x + 84, yy + 50, 236, { font = F.tiny, color = C.dim, fit = true })
		ui.text(table.concat(l2, " · "), x + 84, yy + 76, 236, { font = F.tiny, color = e.stress and e.stress < 0 and C.good or C.dim, fit = true })
	end
	y = y + math.ceil(#D.ACTIONS / 2) * 124 + 6
	-- who's waiting on you
	local waiting = {}
	for _, w in ipairs(love.active()) do
		local h = love.h(w.id)
		if h.turn == "me" and not h.ghost then table.insert(waiting, w) end
	end
	if #waiting > 0 then
		ui.button("", 24, y, 672, 96, function() app.go("chats") end, { style = "card", name = "waiting" })
		for i = 1, math.min(4, #waiting) do app.face(waiting[i].id, 44 + (i - 1) * 50, y + 18, 60, { bg = C.card2 }) end
		local names = {}
		for i = 1, math.min(3, #waiting) do names[i] = waiting[i].first end
		ui.text(table.concat(names, ", ") .. (#waiting > 3 and " and more" or "") .. (#waiting == 1 and " is" or " are") .. " waiting for your reply", 44 + math.min(4, #waiting) * 50 + 24, y + 22, 400, { font = F.small, color = C.love })
	elseif st.swipes > 0 and love.top() then
		ui.button("Open the app · " .. st.swipes .. " swipes left", 24, y, 672, 86, function() app.go("swipe") end, { style = "primary", icon = "flame" })
	end
	app.tabbar("life")
	app.show_toasts()
end

------------------------------------------------------------------ me
app.screens.me = function()
	local st = sim.state()
	local p = st.player
	ui.background()
	app.header()
	local y0 = ui.scroll_begin("me", 0, 160, 720, 1010)
	local y = y0 + 10
	y = app.section("You", y)
	ui.card(24, y, 672, 330)
	local yy = y + 20
	for _, k in ipairs(D.STATS) do
		ui.text(D.STAT_NAME[k], 48, yy, 200, { font = F.small, color = C.dim })
		ui.bar(250, yy + 6, 360, 14, p.stats[k], 100, k == "fame" and C.violet or C.love)
		ui.text(tostring(math.floor(p.stats[k])), 620, yy, 60, { font = F.num, align = "right" })
		yy = yy + 44
	end
	ui.text("Stress", 48, yy, 200, { font = F.small, color = C.dim })
	ui.bar(250, yy + 6, 360, 14, p.stress, 100, p.stress >= 70 and C.bad or C.warn)
	ui.text(tostring(math.floor(p.stress)), 620, yy, 60, { font = F.num, align = "right" })
	y = y + 346
	y = app.section("Career", y)
	local SU = require("game.startup")
	local love = require("game.love")
	local kids = tostring(love.kids_born())
	if love.kids_illicit() > 0 then kids = kids .. " (+" .. love.kids_illicit() .. " illicit)" end
	if love.kids_coming() > 0 then kids = kids .. ", " .. love.kids_coming() .. " on the way" end
	if SU.active() then
		-- (1.7) your own company
		local c = SU.co()
		ui.card(24, y, 672, 380)
		local cy = y + 18
		cy = app.kv("Company", c.name, cy, C.gold)
		cy = app.kv("What it does", SU.BY[c.sector].name, cy)
		cy = app.kv("Valued at", sim.money(c.val), cy, C.money)
		cy = app.kv("Your stake", math.floor(c.equity * 100 + 0.5) .. "%: " .. sim.money(SU.stake()), cy, C.money)
		cy = app.kv("Revenue", sim.money(c.rev) .. " a season", cy)
		cy = app.kv("Your salary", sim.money(sim.pay()) .. " a year", cy)
		cy = app.kv("Children", kids, cy)
		ui.text("4 work points a season keeps it level; more grows it. Founders carry +5 stress a season.", 48, cy + 2, 620, { font = F.tiny, color = C.faint })
		ui.button("Sell your stake (" .. sim.money(SU.offer()) .. ")", 48, cy + 44, 624, 60, function()
			app.popup({ title = "Sell your stake in " .. c.name .. "?", text = "A buyer will pay " .. sim.money(SU.offer()) .. " for your " .. math.floor(c.equity * 100 + 0.5) .. "%. Then what?", buttons = {
				{ "Sell and go back to a job", function() local ok, t = SU.sell("job"); app.save(); app.popup({ title = "Sold", text = t, mood = "coin", buttons = { { "OK" } } }) end },
				{ "Sell and start another", function()
					SU.sell("job")
					app.save()
					app.go("me"); app.found_popup()
				end },
				{ "Not yet", nil, style = "secondary" } } })
		end, { style = "secondary", font = F.small })
		y = y + 396
	else
		ui.card(24, y, 672, 306)
		local cy = y + 18
		cy = app.kv("Job", sim.title(), cy)
		cy = app.kv("Industry", D.INDUSTRIES[p.ind].name, cy)
		cy = app.kv("Pay", sim.money(sim.pay()) .. " a year", cy, C.money)
		cy = app.kv("Rent and living", sim.money(sim.living_cost()) .. " a season", cy)
		cy = app.kv("Children", kids, cy)
		ui.text("Promotions are decided at the end of each year.", 48, cy + 2, 620, { font = F.tiny, color = C.faint })
		local ok = SU.can_found()
		ui.button("Start your own company (" .. sim.money(SU.COST) .. ")", 48, cy + 42, 624, 60, function() app.found_popup() end, { style = "secondary", font = F.small, enabled = ok })
		y = y + 322
	end
	if p.past_cos and #p.past_cos > 0 then
		local last = p.past_cos[#p.past_cos]
		ui.text("Before: " .. last.name .. (last.sold > 0 and (", sold for " .. sim.money(last.sold)) or ", shut down") .. ".", 32, y - 8, 656, { font = F.tiny, color = C.faint })
		y = y + 28
	end
	-- your window (1.3): how you see yourself, how they see you
	do
		local selfv, seen = love.his_view()
		y = app.section("Your window", y)
		local same = selfv and seen and false
		ui.card(24, y, 672, 172)
		local wy = y + 18
		wy = app.kv("You see yourself as", selfv or "Not sure yet", wy, C.gold)
		wy = app.kv("Women see you as", seen or "They're still deciding", wy, C.love)
		ui.text("Both change slowly: how you play over a few seasons, and what the women you're seeing make of you.", 48, wy + 4, 620, { font = F.tiny, color = C.faint })
		y = y + 188
	end
	-- (1.7) you and women: your type, your play, your taste, how you're seen and how you are
	do
		local DS = love.DS
		local rows = {}
		local function add(k, v, col) if v then table.insert(rows, { k, v, col or C.text }) end end
		add("Your type", DS.your_type(), C.love)
		add("Your play", DS.your_play(), C.gold)
		for _, r in ipairs(DS.intimacy() or {}) do add(r[1], r[2], r[1] == "The truth" and C.dim or C.violet) end
		local sv = DS.seen_vs_real()
		if sv then add("How they see you", sv.seen, C.love); add("How you actually are", sv.real, C.text) end
		add("Your dating style", DS.style_line())
		add("How you attach", DS.attachment())
		local rec = DS.record()
		if rec then
			add("Your record", rec.n .. (rec.n == 1 and " relationship" or " relationships") .. ". Longest: " .. (rec.longest_w and rec.longest_w.first or "") .. ", " .. rec.longest .. " seasons. Average " .. string.format("%.1f", rec.avg) .. " seasons."
				.. ((rec.you + rec.her + rec.cheat) > 0 and (" You ended " .. rec.you .. "; they ended " .. rec.her .. (rec.cheat > 0 and ("; " .. rec.cheat .. " caught you cheating") or "") .. ".") or ""))
		end
		add("Your profile, honestly", DS.profile_honesty())
		add("Spent on love", DS.money_on_love(), C.money)
		for _, e in ipairs(DS.exes() or {}) do add(e[1] .. " says", e[2], C.dim) end
		for _, r in ipairs(love.POWER.office_rows()) do add("At the office: " .. r[1], r[2], C.gold) end
		y = app.section("You and women", y)
		if #rows == 0 then
			ui.card(24, y, 672, 90)
			ui.text("Date a few women and this fills in: your type, your play, what you really like, and how you're seen.", 48, y + 20, 620, { font = F.small, color = C.faint })
			y = y + 106
		else
			local hgt = 24
			for _, r in ipairs(rows) do r.th = ui.text_height(r[2], 624, F.small); hgt = hgt + 30 + r.th + 12 end
			ui.card(24, y, 672, hgt)
			local ry = y + 18
			for _, r in ipairs(rows) do
				ui.text(r[1], 48, ry, 624, { font = F.tiny, color = C.dim })
				ui.text(r[2], 48, ry + 30, 624, { font = F.small, color = r[3] })
				ry = ry + 30 + r.th + 12
			end
			y = y + hgt + 16
		end
	end
	-- style and status (0.8.0)
	y = app.section("Style", y)
	ui.card(24, y, 672, 470)
	local sy = y + 20
	ui.text("Style", 48, sy, 200, { font = F.small, color = C.dim })
	ui.bar(250, sy + 6, 360, 14, STYLE.score(), 100, C.love)
	ui.text(tostring(STYLE.score()), 620, sy, 60, { font = F.num, align = "right" })
	sy = sy + 44
	local mix = STYLE.mix()
	ui.text(mix and ("Your look: " .. mix.name) or "No particular look yet.", 48, sy, 620, { font = F.bold, color = mix and C.love or C.faint, fit = true })
	sy = sy + 44
	for _, c in ipairs(STYLE.CATS) do
		local it = STYLE.owned(c.id)
		sy = app.kv(c.name, it and it.name or "None", sy)
	end
	sy = app.kv("Net worth", sim.money(STYLE.net_worth()), sy, C.money)
	sy = app.kv("EMIs", STYLE.emi_total() > 0 and (sim.money(STYLE.emi_total()) .. " a season") or "None", sy, STYLE.emi_total() > 0 and C.warn or nil)
	ui.button("Shop", 48, sy + 6, 624, 60, function() app.go("shop", { cat = "watch" }) end, { style = "primary", font = F.small })
	y = y + 486
	-- your story
	y = app.section("Your story", y)
	local bio = sim.bio()
	local bh = ui.text_height(bio, 620, F.small)
	ui.card(24, y, 672, bh + 40)
	ui.text(bio, 48, y + 20, 620, { font = F.small })
	y = y + bh + 56
	-- your photos
	local photo = require("game.photo")
	y = app.section("Your photos", y)
	ui.card(24, y, 672, 150)
	app.me_ring(44, y + 21, 108)
	ui.text("Your photo", 176, y + 22, 300, { font = F.bold })
	ui.text("Shown at the top of every screen.", 176, y + 58, 490, { font = F.small, color = C.dim, fit = true })
	ui.button(photo.has("me") and "Change" or "Upload a photo", 176, y + 92, 240, 46, function() app.upload("me") end, { style = "primary", font = F.small })
	if photo.has("me") then ui.button("Remove", 430, y + 92, 140, 46, function() photo.remove("me"); app.refresh() end, { style = "secondary", font = F.small, name = "remove me" }) end
	y = y + 166
	local ph = p.photos or {}
	for i = 1, 3 do
		if ph[i] then
			local x = 24 + (i - 1) * 228
			app.my_photo(ph[i], x, y, 216, 216, true)
			ui.button(photo.has(ph[i]) and "Change" or "Upload", x, y + 224, 216, 52, function() app.upload(ph[i]) end, { style = "secondary", font = F.small, name = "upload " .. ph[i] })
		end
	end
	y = y + 292
	-- what your profile shows
	y = app.section("Your dating profile", y)
	ui.card(24, y, 672, 160)
	local ky = y + 16
	ky = app.kv("Height", D.height(p.height or 69), ky, nil, 48, 624)
	ky = app.kv("Education", sim.education(), ky, nil, 48, 624)
	ky = app.kv("Work", sim.title(), ky, nil, 48, 624)
	ky = app.kv("Hobbies", table.concat(sim.hobby_names(), ", "), ky, nil, 48, 624)
	y = y + 176
	for _, pr in ipairs(p.prompts or {}) do
		ui.card(24, y, 672, 96)
		ui.text(P.list[pr.q].q, 48, y + 14, 624, { font = F.tiny, color = C.love, fit = true })
		ui.text(P.his(P.list[pr.q].a[pr.a][1]), 48, y + 46, 624, { font = F.small, fit = true })
		y = y + 106
	end
	ui.text("Looking for: " .. ({ "Casual", "Long-term", "Marriage", "Friends first", "FWB", "Not sure" })[p.looking], 32, y, 600, { font = F.small, color = C.dim })
	y = y + 40
	ui.button("Edit app filter (ages " .. p.fmin .. "-" .. p.fmax .. ")", 24, y, 672, 72, function() app.go("filter") end, { style = "secondary", font = F.small })
	y = y + 90
	-- the log
	y = app.section("What's happened", y)
	for i = 1, math.min(12, #st.log) do
		local e = st.log[i]
		local th = ui.text_height(e.t, 600, F.small)
		ui.text(D.SEASONS[e.s].name .. " " .. e.y, 48, y, 600, { font = F.tiny, color = C.faint })
		ui.text(e.t, 48, y + 26, 620, { font = F.small })
		y = y + th + 40
	end
	y = y + 10
	ui.button("How to play", 24, y, 330, 72, function() app.go("help", { back = "me" }) end, { style = "card", icon = "help", font = F.small })
	ui.button("Settings", 366, y, 330, 72, function() app.go("settings", { back = "me" }) end, { style = "card", icon = "gear", font = F.small })
	y = y + 88
	ui.button("End my story here", 24, y, 672, 72, function()
		app.popup({ title = "End your story?", text = "See how your life turned out. You can keep playing afterwards.", buttons = {
			{ "See my ending", function() app.go("ending") end }, { "Not yet" } } })
	end, { style = "secondary", font = F.small })
	y = y + 90
	ui.scroll_end(y - y0)
	app.tabbar("me")
	app.show_toasts()
end

-- the app's age filter, and whether married women show
app.screens.filter = function()
	local st = sim.state()
	local p = st.player
	ui.background()
	ui.text("App filter", 32, 40, 520, { font = F.title })
	ui.button("Done", 560, 40, 130, 64, function() love.build_deck(); app.save(); app.go("swipe") end, { style = "primary", font = F.small })
	local y = 170
	local function stepper(label, val, lo, hi, set)
		ui.text(label:upper(), 32, y, 300, { font = F.tiny, color = C.faint })
		ui.card(32, y + 30, 656, 76)
		ui.button("-", 44, y + 40, 90, 56, function() set(math.max(lo, val - 1)); app.refresh() end, { style = "secondary", font = F.head })
		ui.text(tostring(val), 140, y + 52, 440, { font = F.head, align = "center" })
		ui.button("+", 586, y + 40, 90, 56, function() set(math.min(hi, val + 1)); app.refresh() end, { style = "secondary", font = F.head })
		y = y + 130
	end
	stepper("Youngest", p.fmin, 18, p.fmax, function(v) p.fmin = v end)
	stepper("Oldest", p.fmax, p.fmin, 60, function(v) p.fmax = v end)
	love.filter_ok(W.list[1])        -- makes sure the filter tables exist
	local function boxes(label, keys, names, t, cols)
		ui.text(label:upper(), 32, y, 600, { font = F.tiny, color = C.faint })
		y = y + 30
		local bw = math.floor((656 - (cols - 1) * 8) / cols)
		for i, k in ipairs(keys) do
			local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
			local on = t[k] ~= false
			ui.button(names[i], 32 + c * (bw + 8), y + r * 64, bw, 56, function() t[k] = not on; app.refresh() end, { style = on and "good" or "secondary", font = F.small })
		end
		y = y + math.ceil(#keys / cols) * 64 + 16
	end
	if st.janta then
		boxes("Her status", { "single", "divorced", "separated" }, { "Single", "Divorced", "Separated" }, p.fstatus, 3)
	else
		boxes("Her status", { "single", "married", "divorced", "separated" }, { "Single", "Married", "Divorced", "Separated" }, p.fstatus, 4)
	end
	boxes("Looking for", { "casual", "long", "marriage", "friends", "fwb", "unsure", "discreet" },
		{ "Casual", "Long-term", "Marriage", "Friends first", "Friends w/ benefits", "Not sure yet", "Discreet" }, p.flook, 2)
	ui.text("Changes apply to the cards you haven't seen yet this season.", 32, y + 10, 656, { font = F.small, color = C.dim })
end

-- the shop (0.8.0): watches, clothes, cars, homes. Cars and homes can go on EMI
app.screens.shop = function(args)
	local st = sim.state()
	local p = st.player
	local cat = args.cat or "watch"
	ui.background()
	ui.button("Back", 24, 24, 130, 60, function() app.go("me") end, { style = "secondary", font = F.small })
	ui.text("Shop", 170, 30, 300, { font = F.head })
	ui.text(sim.money(p.money) .. " · style " .. STYLE.score(), 170, 72, 520, { font = F.small, color = C.dim })
	local tx = 24
	for _, c in ipairs(STYLE.CATS) do
		ui.button(c.name, tx, 120, 162, 56, function() ui.vscrolls["shop"] = { off = 0 }; app.go("shop", { cat = c.id }) end, { style = c.id == cat and "primary" or "secondary", font = F.small })
		tx = tx + 170
	end
	local c = STYLE.CAT[cat]
	local y0 = ui.vscroll_begin("shop", 0, 196, 720, 1084)
	local y = y0
	for _, it in ipairs(c.items) do
		local mine = p.style[cat] == it.id
		ui.card(24, y, 672, 150, mine and C.card3 or nil)
		ui.text(it.name, 48, y + 18, 440, { font = F.bold, fit = true })
		ui.text(it.rented and "Rent, in your living costs" or sim.money(it.price), 48, y + 60, 440, { font = F.small, color = C.money })
		ui.bar(48, y + 108, 300, 10, it.pts, 100, C.love)
		if mine then
			ui.text("Yours", 520, y + 52, 150, { font = F.bold, align = "right", color = C.love })
		elseif not it.rented then
			local pay = STYLE.quote(it.id, false)
			ui.button("Buy " .. sim.money(math.max(0, pay)), 400, y + 18, 270, 52, function()
				local ok, t = STYLE.buy(it.id, false); app.save()
				app.popup({ title = it.name, text = t, mood = ok and "love" or "bad", buttons = { { "OK" } } })
			end, { style = "primary", font = F.small })
			if c.emi then
				local down, per = STYLE.quote(it.id, true)
				ui.button("EMI " .. sim.money(per) .. "/season", 400, y + 80, 270, 52, function()
					local ok, t = STYLE.buy(it.id, true); app.save()
					app.popup({ title = it.name, text = t .. (ok and "" or ("\n\nDown payment: " .. sim.money(math.max(0, down)) .. ".")), mood = ok and "love" or "bad", buttons = { { "OK" } } })
				end, { style = "secondary", font = F.small })
			end
		else
			ui.button("Move back", 400, y + 18, 270, 52, function()
				local ok, t = STYLE.buy(it.id, false); app.save()
				app.popup({ title = it.name, text = t, buttons = { { "OK" } } })
			end, { style = "secondary", font = F.small })
		end
		y = y + 166
	end
	ui.text("Selling: what you have now is traded in. Watches keep half their value, clothes a fifth, cars 70%, homes all of it. Miss two EMIs in a row and the bank takes it back, in front of everyone.", 32, y + 8, 656, { font = F.tiny, color = C.faint })
	y = y + 120
	ui.vscroll_end(y - y0)
end
