-- The Life tab (how you spend your slots) and the Me tab (stats, career, your profile, the log).
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local love = require("game.love")
local D = require("game.data")
local P = require("game.prompts")
local W = require("game.women")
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
		if a.perf then table.insert(l1, "Work +" .. a.perf) end
		for _, k in ipairs({ "health", "looks", "intel", "charisma", "fame", "rep" }) do
			local v = a.g and a.g[k]
			if v then table.insert(l1, (k == "intel" and "Intelligence" or (k == "rep" and "Rep" or D.STAT_NAME[k])) .. " " .. (v > 0 and "+" or "") .. v) end
		end
		if a.stress then table.insert(l2, "Stress " .. (a.stress > 0 and "+" or "") .. a.stress) end
		if a.money then table.insert(l2, sim.money(-a.money)) end
		ui.text(table.concat(l1, " · "), x + 84, yy + 50, 236, { font = F.tiny, color = C.dim, fit = true })
		ui.text(table.concat(l2, " · "), x + 84, yy + 76, 236, { font = F.tiny, color = a.stress and a.stress < 0 and C.good or C.dim, fit = true })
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
	ui.card(24, y, 672, 236)
	local cy = y + 18
	cy = app.kv("Job", sim.title(), cy)
	cy = app.kv("Industry", D.INDUSTRIES[p.ind].name, cy)
	cy = app.kv("Pay", sim.money(sim.pay()) .. " a year", cy, C.money)
	cy = app.kv("Rent and living", sim.money(sim.living_cost()) .. " a season", cy)
	local love = require("game.love")
	cy = app.kv("Children", tostring(love.kids_born()) .. (#(p.kids or {}) > love.kids_born() and " (one on the way)" or ""), cy)
	ui.text("Promotions are decided at the end of each year.", 48, cy + 2, 620, { font = F.tiny, color = C.faint })
	y = y + 252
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
