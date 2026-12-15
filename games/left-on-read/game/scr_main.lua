-- Title, the creator (you, your background, your dating profile), help, settings, the ending.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local love = require("game.love")
local D = require("game.data")
local P = require("game.prompts")
local W = require("game.women")
local C, F = ui.COL, ui.FONT

------------------------------------------------------------------ title
app.screens.title = function()
	ui.background()
	ui.img(ui.ui_tex("glow"), 40, 100, 640, 640, vmath.vector4(1, 0.25, 0.5, 0.45))
	local logo = ui.panel("btn_grad", 285, 280, 150, 150, C.white)
	ui.icon("chat", 360, 352, 92, C.white)
	ui.squash(logo)
	local t = ui.text("Left on Read", 0, 470, 720, { font = F.title, align = "center" })
	gui.set_scale(t, vmath.vector3(1.4, 1.4, 1))
	ui.text("Swipe. Text. Date. Survive Delhi.", 0, 566, 720, { font = F.body, align = "center", color = C.dim })
	local y = 690
	if app.has_save() then
		ui.button("Continue", 160, y, 400, 90, function() app.load(); app.go("life") end, { style = "primary", font = F.head })
		y = y + 110
	end
	ui.button("New life", 160, y, 400, 84, function()
		if app.has_save() then
			app.popup({ title = "Start over?", text = "Your current life will be replaced.", buttons = {
				{ "Start a new life", function() app.go("create") end, style = "danger" }, { "Keep playing" } } })
		else app.go("create") end
	end, { style = app.has_save() and "secondary" or "primary", font = F.head })
	y = y + 104
	ui.button("How to play", 160, y, 400, 76, function() app.go("help", { back = "title" }) end, { style = "card", icon = "help" })
	y = y + 92
	ui.button("Settings", 160, y, 400, 76, function() app.go("settings", { back = "title" }) end, { style = "card", icon = "gear" })
	ui.text("v" .. D.VERSION .. " · adults only", 0, 1220, 720, { font = F.tiny, align = "center", color = C.faint })
end

------------------------------------------------------------------ help
app.screens.help = function(args)
	ui.background()
	ui.text("How to play", 32, 40, 560, { font = F.title })
	ui.button("Back", 560, 40, 130, 64, function() app.go(args.back or "life") end, { style = "secondary", font = F.small })
	local y0 = ui.scroll_begin("help", 0, 130, 720, 1120)
	local y = y0 + 10
	for _, h in ipairs(app.HELP) do
		local th = ui.text_height(h[2], 610, F.small)
		ui.card(24, y, 672, th + 90)
		ui.text(h[1], 50, y + 20, 620, { font = F.bold, color = C.love })
		ui.text(h[2], 50, y + 62, 620, { font = F.small })
		y = y + th + 108
	end
	ui.scroll_end(y - y0 + 40)
end

------------------------------------------------------------------ settings
app.screens.settings = function(args)
	ui.background()
	ui.text("Settings", 32, 40, 560, { font = F.title })
	ui.button("Back", 560, 40, 130, 64, function() app.go(args.back or "me") end, { style = "secondary", font = F.small })
	local y = 160
	local function toggle(label, on, flip)
		ui.card(24, y, 672, 96)
		ui.text(label, 54, y + 30, 440, { font = F.bold })
		ui.button(on and "On" or "Off", 520, y + 16, 150, 64, function() flip(); app.refresh() end, { style = on and "good" or "secondary" })
		y = y + 112
	end
	toggle("Music", ui.settings.music, function()
		ui.settings.music = not ui.settings.music; app.save_settings()
		msg.post("main:/audio#music", ui.settings.music and "play_sound" or "stop_sound")
	end)
	toggle("Sound effects", ui.settings.sfx, function() ui.settings.sfx = not ui.settings.sfx; app.save_settings() end)
	toggle("Vibration", ui.settings.vibrate, function()
		ui.settings.vibrate = not ui.settings.vibrate; app.save_settings()
		if ui.settings.vibrate then ui.vibrate(60) end
	end)
	local st = sim.state()
	if st and st.player then
		ui.card(24, y, 672, 150)
		ui.text("Chaos", 54, y + 20, 300, { font = F.bold })
		ui.text("How often life gets in the way: ghosting, busy months.", 54, y + 56, 610, { font = F.tiny, color = C.dim })
		for i, name in ipairs(D.CHAOS) do
			ui.button(name, 54 + (i - 1) * 205, y + 88, 195, 50, function() st.chaos = i; app.save(); app.refresh() end,
				{ style = st.chaos == i and "gold" or "secondary", font = F.small })
		end
		y = y + 166
		toggle("Janta version (public cut)", st.janta, function() st.janta = not st.janta; love.build_deck(); app.save() end)
		ui.text("Hides private photos, married women and nights together.", 48, y - 8, 620, { font = F.tiny, color = C.faint })
		ui.button("Save and go to the title screen", 60, 1060, 600, 80, function() app.save(); app.go("title") end, { style = "secondary" })
	end
end

------------------------------------------------------------------ the creator
local cr
local function reset()
	cr = { traits = {}, step = 1, first = "", age = 25, height = 70, year = 2021, vibe = 5, school = 2, field = 1, degree = 2, mba = 1,
		fn = 4, ind = 1, ambition = 1, hobbies = {}, photos = {}, prompts = {}, looking = 2 }
end

local function chips(label, y, list, get, set, cols, h)
	ui.text(label:upper(), 32, y, 600, { font = F.tiny, color = C.faint })
	y = y + 30
	cols = cols or #list
	h = h or 62
	local w = (656 - (cols - 1) * 8) / cols
	for i, name in ipairs(list) do
		local r, c = math.floor((i - 1) / cols), (i - 1) % cols
		ui.button(name, 32 + c * (w + 8), y + r * (h + 8), w, h, function() set(i); app.refresh() end,
			{ style = get(i) and "gold" or "card", font = F.tiny })
	end
	return y + math.ceil(#list / cols) * (h + 8) + 14
end
local function stepper(label, y, val, lo, hi, set, show)
	ui.text(label:upper(), 32, y, 300, { font = F.tiny, color = C.faint })
	ui.card(32, y + 30, 656, 76)
	ui.button("-", 44, y + 40, 90, 56, function() set(math.max(lo, val - 1)); app.refresh() end, { style = "secondary", font = F.head, enabled = val > lo })
	ui.text(show and show(val) or tostring(val), 140, y + 52, 440, { font = F.head, align = "center" })
	ui.button("+", 586, y + 40, 90, 56, function() set(math.min(hi, val + 1)); app.refresh() end, { style = "secondary", font = F.head, enabled = val < hi })
	return y + 122
end

local function names(t) local o = {}; for i, x in ipairs(t) do o[i] = x.name or x end return o end
local function is(v) return function(i) return v == i end end
local TIERS = { "Regular college", "Good college", "Top college", "Foreign degree" }
local STEPS = { "You", "Growing up", "Work and ambition", "Your hobbies", "Your traits", "Your photos", "Your dating profile" }
local function start_rung()
	return math.max(1, math.min(7, 1 + math.floor((cr.age - 21) / 3) + (D.DEGREES[cr.degree].rung or 0) + (D.MBAS[cr.mba].rung or 0)))
end
local function ok_step()
	if cr.step == 4 then return #cr.hobbies >= 1 end
	if cr.step == 6 then return #cr.photos == 3 end
	if cr.step == 5 then return #cr.traits == 4 end
	if cr.step == 7 then return #cr.prompts == 3 end
	return true
end

app.screens.create = function()
	if not cr then reset() end
	ui.background()
	ui.text(STEPS[cr.step], 32, 36, 520, { font = F.title, fit = true })
	ui.text("Step " .. cr.step .. " of " .. #STEPS, 32, 98, 400, { font = F.small, color = C.dim })
	ui.button("Back", 560, 40, 130, 60, function()
		if cr.step > 1 then cr.step = cr.step - 1; app.refresh() else app.go("title") end
	end, { style = "secondary", font = F.small })
	local y = 146
	if cr.step == 1 then
		ui.text("YOUR FIRST NAME", 32, y, 300, { font = F.tiny, color = C.faint })
		app.text_field("first", 32, y + 30, 656, 72, function() return cr.first end, function(v) cr.first = v end, 16)
		if cr.first == "" and app.editing ~= "first" then ui.text("Tap to type (default: Arjun)", 52, y + 54, 600, { font = F.small, color = C.faint }) end
		y = y + 120
		y = stepper("Your age", y, cr.age, 21, 40, function(v)
			cr.age = v
			if cr.age < (D.MBAS[cr.mba].min_age or 0) then cr.mba = 1 end
		end)
		y = stepper("Your height", y, cr.height, 64, 76, function(v) cr.height = v end, D.height)
		y = stepper("The year it starts", y, cr.year, 2015, 2025, function(v) cr.year = v end)
		y = chips("Your build and vibe", y, names(D.VIBES), is(cr.vibe), function(i) cr.vibe = i end, 3)
		ui.text("Average height for men here is about 5'8\". Most women want a man taller than them; some care a lot more than others.", 32, y, 656, { font = F.tiny, color = C.dim })
	elseif cr.step == 2 then
		y = chips("School", y, names(D.SCHOOLS), is(cr.school), function(i) cr.school = i end, 3)
		y = chips("Undergraduate degree", y, names(D.FIELDS), is(cr.field), function(i)
			cr.field = i
			local fn = D.FIELDS[i].fn
			for k, f in ipairs(D.FUNCTIONS) do if f == fn then cr.fn = k end end
		end, 3)
		y = chips("College", y, TIERS, is(cr.degree), function(i) cr.degree = i end, 2)
		y = chips("After college", y, names(D.MBAS), is(cr.mba), function(i)
			if cr.age < (D.MBAS[i].min_age or 0) then app.msg("You'd need to be at least " .. D.MBAS[i].min_age .. " to have done that.") else cr.mba = i end
		end, 3)
	elseif cr.step == 3 then
		y = chips("What you do", y, D.FUNCTIONS, is(cr.fn), function(i) cr.fn = i end, 4)
		y = chips("Industry", y, names(D.INDUSTRIES), is(cr.ind), function(i) cr.ind = i end, 3)
		y = chips("What you want from life", y, names(D.AMBITIONS), is(cr.ambition), function(i) cr.ambition = i end, 2)
		local amb = D.AMBITIONS[cr.ambition]
		ui.text(amb.line .. " " .. amb.tip, 32, y, 656, { font = F.small, color = C.dim })
		y = y + ui.text_height(amb.line .. " " .. amb.tip, 656, F.small) + 16
		local rung = start_rung()
		if cr.age >= 27 then
			local top = math.min(9, rung + 2)
			cr.rung = math.max(1, math.min(cr.rung or rung, top))
			local list = {}
			for r = 1, top do table.insert(list, { name = D.TITLES[D.FUNCTIONS[cr.fn]][r] }) end
			y = chips("Your designation", y, names(list), is(cr.rung), function(i) cr.rung = i end, 3, 52)
			rung = cr.rung
		else
			cr.rung = nil
		end
		local pay = D.PAY[rung] * 100000 * D.INDUSTRIES[cr.ind].pay * (D.MBAS[cr.mba].pay or 1)
		ui.card(24, y, 672, 116)
		ui.text("You start in Gurgaon as", 48, y + 16, 620, { font = F.small, color = C.dim })
		ui.text(D.TITLES[D.FUNCTIONS[cr.fn]][rung] .. " · " .. sim.money(pay) .. " a year", 48, y + 50, 620, { font = F.bold, color = C.gold, fit = true })
	elseif cr.step == 4 then
		ui.text("Pick up to three. They shape who you are, show on your profile, and some women will love them.", 32, y, 656, { font = F.small, color = C.dim })
		y = y + 70
		local list = names(D.HOBBIES)
		y = chips("Hobbies (" .. #cr.hobbies .. "/3)", y, list, function(i)
			for _, h in ipairs(cr.hobbies) do if h == D.HOBBIES[i].id then return true end end
			return false
		end, function(i)
			local id = D.HOBBIES[i].id
			for k, h in ipairs(cr.hobbies) do if h == id then table.remove(cr.hobbies, k) return end end
			if #cr.hobbies < 3 then table.insert(cr.hobbies, id) end
		end, 2, 64)
	elseif cr.step == 5 then
		ui.text("Pick four. Each one changes how the game plays for you.", 32, y, 656, { font = F.small, color = C.dim })
		y = y + 44
		y = chips("Traits (" .. #cr.traits .. "/4)", y, names(D.TRAITS), function(i)
			for _, t in ipairs(cr.traits) do if t == D.TRAITS[i].id then return true end end
			return false
		end, function(i)
			local id = D.TRAITS[i].id
			for k, t in ipairs(cr.traits) do if t == id then table.remove(cr.traits, k) return end end
			if #cr.traits < 4 then table.insert(cr.traits, id) end
		end, 2, 56)
		for _, t in ipairs(cr.traits) do
			ui.text(D.TRAIT[t].name .. ": " .. D.TRAIT[t].d, 32, y, 656, { font = F.tiny, color = C.dim, fit = true })
			y = y + 30
		end
	elseif cr.step == 6 then
		-- your own photo
		ui.card(24, y, 672, 150)
		app.me_ring(44, y + 21, 108)
		ui.text("Your photo", 176, y + 22, 300, { font = F.bold })
		ui.text("Shown at the top of every screen.", 176, y + 58, 490, { font = F.small, color = C.dim, fit = true })
		ui.button(require("game.photo").has("me") and "Change" or "Upload a photo", 176, y + 92, 240, 46, function() app.upload("me") end, { style = "primary", font = F.small })
		y = y + 166
		ui.text("THREE PHOTOS FOR YOUR DATING PROFILE (" .. #cr.photos .. "/3)", 32, y, 656, { font = F.tiny, color = C.faint })
		y = y + 30
		for i, ph in ipairs(D.PHOTOS) do
			local r, c = math.floor((i - 1) / 4), (i - 1) % 4
			local x, yy = 32 + c * 166, y + r * 166
			local sel = false
			for _, id in ipairs(cr.photos) do if id == ph.id then sel = true end end
			app.my_photo(ph.id, x, yy, 158, 158, sel)
			if sel then ui.panel("outline", x, yy, 158, 158, C.love) end
			ui.hit(x, yy, 158, 158, function()
				for k, id in ipairs(cr.photos) do if id == ph.id then table.remove(cr.photos, k); app.refresh() return end end
				if #cr.photos < 3 then table.insert(cr.photos, ph.id) end
				app.refresh()
			end, "photo " .. ph.id)
		end
		y = y + 346
		if #cr.photos > 0 then
			ui.text("Upload your own picture for each (optional): a real gym shot for \"Gym mirror\", and so on.", 32, y, 656, { font = F.tiny, color = C.dim })
			y = y + 50
			for _, pid in ipairs(cr.photos) do
				local has = require("game.photo").has(pid)
				ui.text(D.PHOTO[pid].name, 48, y + 14, 330, { font = F.bold, fit = true })
				ui.button(has and "Change" or "Upload", 400, y, 160, 56, function() app.upload(pid) end, { style = has and "secondary" or "primary", font = F.small, name = "upload " .. pid })
				if has then ui.button("Remove", 570, y, 118, 56, function() require("game.photo").remove(pid); app.refresh() end, { style = "secondary", font = F.tiny, name = "remove " .. pid }) end
				y = y + 66
			end
		end
	else
		ui.text("YOUR PROMPTS (" .. #cr.prompts .. "/3)", 32, y, 600, { font = F.tiny, color = C.faint })
		y = y + 30
		for i = 1, 3 do
			local pr = cr.prompts[i]
			ui.button("", 32, y, 656, 96, function() app.go("pick_prompt", { slot = i }) end, { style = "card", name = "prompt " .. i })
			if pr then
				ui.text(P.list[pr.q].q, 52, y + 12, 616, { font = F.tiny, color = C.love, fit = true })
				ui.text(P.his(P.list[pr.q].a[pr.a][1]), 52, y + 44, 616, { font = F.small, fit = true })
			else
				ui.text("+ Add a prompt", 52, y + 32, 616, { font = F.bold, color = C.dim })
			end
			y = y + 106
		end
		y = chips("Looking for", y + 10, { "Casual", "Long-term", "Marriage", "Friends first", "FWB", "Not sure" }, is(cr.looking), function(i) cr.looking = i end, 3, 56)
		ui.text("Your profile also shows your height, education, job and hobbies.", 32, y + 6, 656, { font = F.tiny, color = C.dim })
	end
	-- next / start
	ui.button(cr.step < #STEPS and "Next" or "Start my life", 60, 1150, 600, 90, function()
		if cr.step < #STEPS then cr.step = cr.step + 1; app.refresh() return end
		local first = cr.first ~= "" and cr.first or "Arjun"
		sim.new_game({ first = first, age = cr.age, year = cr.year, height = cr.height, school = cr.school, field = cr.field,
			fn = D.FUNCTIONS[cr.fn], ind = cr.ind, degree = cr.degree, mba = cr.mba, ambition = D.AMBITIONS[cr.ambition].id,
			hobbies = cr.hobbies, traits = cr.traits, rung = cr.rung, vibe = cr.vibe, photos = cr.photos, prompts = cr.prompts, looking = cr.looking })
		sim.state().pending_matches = sim.state().pending_matches or {}
		cr = nil
		app.save()
		app.go("life")
		app.popup({ title = "Meet " .. first, text = sim.bio(), mood = "good", buttons = { { "Let's go", function()
			app.popup({ title = "Welcome to Delhi", text = "Your seasons have eight slots each. Spend them on work, yourself and the people you meet. Swiping and texting are free; time is not.",
				buttons = { { "Got it" } } })
		end } } })
	end, { style = "primary", font = F.head, enabled = ok_step() })
end

-- choose a prompt, then your answer
app.screens.pick_prompt = function(args)
	ui.background()
	local q = args.q
	ui.text(q and "Pick your answer" or "Pick a prompt", 32, 40, 520, { font = F.title })
	ui.button("Back", 560, 40, 130, 64, function()
		if q then app.go("pick_prompt", { slot = args.slot }) else app.go("create") end
	end, { style = "secondary", font = F.small })
	local y0 = ui.scroll_begin(q and "pick_a" or "pick_q", 0, 130, 720, 1130)
	local y = y0 + 6
	if not q then
		for i, pr in ipairs(P.list) do
			ui.button(pr.q, 32, y, 656, 76, function() app.go("pick_prompt", { slot = args.slot, q = i }) end, { style = "card", font = F.bold, align = "left" })
			y = y + 84
		end
	else
		ui.text(P.list[q].q, 32, y, 656, { font = F.head, color = C.love })
		y = y + 60
		for i, a in ipairs(P.list[q].a) do
			local th = ui.text_height(P.his(a[1]), 600, F.body)
			ui.button("", 32, y, 656, th + 36, function()
				cr.prompts[args.slot] = { q = q, a = i }
				-- no gaps
				local packed = {}
				for k = 1, 3 do if cr.prompts[k] then table.insert(packed, cr.prompts[k]) end end
				cr.prompts = packed
				app.go("create")
			end, { style = "card", name = "answer " .. i })
			ui.text(P.his(a[1]), 56, y + 18, 600, { font = F.body })
			y = y + th + 46
		end
	end
	ui.scroll_end(y - y0 + 20)
end

------------------------------------------------------------------ the ending
app.screens.ending = function()
	local st = sim.state()
	local p = st.player
	ui.background()
	ui.text("Your story", 0, 80, 720, { font = F.title, align = "center" })
	local excl, dating, loved, nights, wife = nil, 0, 0, 0, nil
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		if h.stage == "exclusive" then excl = w end
		if h.stage == "exclusive" and h.rel == "married" then wife = w end
		if h.stage == "dating" then dating = dating + 1 end
		if h.dates > 0 then loved = loved + 1 end
		if h.intimate then nights = nights + 1 end
	end
	local verdict
	if wife and dating == 0 then verdict = "Married to " .. wife.first .. ". Sunday lunches, two families, one life."
	elseif wife then verdict = "Married to " .. wife.first .. ", with secrets she may never know."
	elseif excl and dating == 0 then verdict = "You ended it with " .. excl.first .. " beside you. Steady, chosen, yours."
	elseif excl then verdict = "You ended it with " .. excl.first .. ", and a few secrets she may never know about."
	elseif dating >= 2 then verdict = "The city's most eligible bachelor. Plenty of company, nobody to come home to."
	elseif p.stress >= 75 then verdict = "Burnt out and alone. The job took everything."
	else verdict = "A quiet ending. The app is still on your phone." end
	if love.kids_born() > 0 and not wife then verdict = verdict .. " And " .. (love.kids_born() == 1 and "a child" or "children") .. " who call you Papa." end
	ui.card(24, 180, 672, 520)
	ui.text(verdict, 56, 210, 608, { font = F.head })
	local y = 380
	y = app.kv("Age", tostring(p.age), y, nil, 56, 608)
	y = app.kv("Career", sim.title(), y, nil, 56, 608)
	y = app.kv("Money", sim.money(p.money), y, C.money, 56, 608)
	y = app.kv("Women you dated", tostring(loved), y, C.love, 56, 608)
	y = app.kv("Reputation", tostring(math.floor(p.stats.rep)), y, nil, 56, 608)
	if love.kids_born() > 0 then y = app.kv("Children", tostring(love.kids_born()), y, C.love, 56, 608) end
	ui.button("Keep playing", 60, 960, 600, 84, function()
		if st.over then st.over = false; st.endless = true end
		app.go("life")
	end, { style = "primary" })
	ui.button("Title screen", 60, 1060, 600, 84, function() app.save(); app.go("title") end, { style = "secondary" })
end
