-- Films on screen (0.8.0): the slate on a film company's Offer tab, greenlighting (budget, genre,
-- a lead actress and a lead actor from the stars), releasing, and what the stars are to you.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local B = require("game.biz")
local U = require("game.util")
local F = require("game.films")
local C, FT = ui.COL, ui.FONT

local function genre_name(id) for _, g in ipairs(F.GENRES) do if g.id == id then return g.name end end return id end
local function mood_word(t) return t >= 1.12 and "in fashion" or t <= 0.88 and "out of fashion" or "steady" end
-- what she is to you, if anything
local function rel(w)
	local st = w.rom and w.rom.status or "unmet"
	if st == "unmet" then return "you haven't met" end
	if st == "wife" then return "your wife" end
	if st == "partner" or st == "engaged" then return "your partner" end
	if st == "dating" or st == "fwb" or st == "mistress" then return "seeing you" end
	if st == "ex" then return "your ex" end
	return "you've met (affection " .. math.floor(w.rom.aff or 0) .. ")"
end

local function confirm(bid, genre, w, a)
	local b = F.budget(bid)
	local cost = F.quote(bid, w, a)
	local ok, need = F.can_greenlight(cost)
	local power = math.floor(w.pull * 0.5 + a.pull * 0.5)
	app.popup({ title = "Greenlight it?", mood = "coin",
		text = b.name .. ", " .. genre_name(genre):lower() .. " (" .. mood_word(F.trend(genre)) .. "), starring " .. w.name .. " and " .. a.name .. ".\n\n" ..
			"Cost " .. U.money(cost) .. ": " .. U.money(b.cost) .. " to make, " .. U.money(F.fee(w)) .. " for her and " .. U.money(a.fee) .. " for him. " ..
			"A third (" .. U.money(need) .. ") now, the rest over " .. b.q .. " quarters of shooting, from cash and then the bank.\n\n" ..
			"Star power " .. power .. ". Your crew's craft decides how good it is; the stars, the genre's mood and luck decide the box office. " ..
			"Its streaming, TV, music, overseas and brand rights go on sale now." ..
			(ok and "" or "\n\nYou can't raise the first third right now."),
		buttons = { { "Greenlight", function()
			local f = F.greenlight(bid, genre, w, a)
			app.save()
			app.msg(f.title .. " goes on the floor. Buyers for its rights will call; you can also find them yourself.", "good", "Lights, camera")
		end, enabled = ok, style = "gold" }, { "Not now" } } })
end
local function pick_actor(bid, genre, w)
	local list = {}
	for _, a in ipairs(F.actors()) do
		table.insert(list, { label = a.name .. " · " .. a.age, who = a.name, pt = a.pt,
			sub = (a.row == 1 and "Superstar" or "Rising star") .. " · pull " .. a.pull .. " · fee " .. U.money(a.fee),
			fn = function() confirm(bid, genre, w, a) end })
	end
	app.popup({ title = "Her co-star", list = list, buttons = { { "Cancel" } } })
end
local function pick_actress(bid, genre)
	local list = {}
	for _, w in ipairs(F.actresses()) do
		table.insert(list, { label = w.name .. " · " .. w.age, who = w.name, pt = w.pt,
			sub = (w.row == 1 and "Superstar" or "Rising star") .. " · pull " .. w.pull .. " · fee " .. U.money(F.fee(w)) .. " · " .. rel(w),
			fn = function() pick_actor(bid, genre, w) end })
	end
	app.popup({ title = "Your leading lady", text = "She asks less if she likes you, and much less if she's yours. You'll spend time with her on set.", list = list, buttons = { { "Cancel" } } })
end
local function pick_genre(bid)
	local list = {}
	for _, g in ipairs(F.GENRES) do
		local t = F.trend(g.id)
		table.insert(list, { label = g.name, portrait = false, sub = "Audiences: " .. mood_word(t), fn = function() pick_actress(bid, g.id) end })
	end
	app.popup({ title = "What kind of film?", list = list, buttons = { { "Cancel" } } })
end
app.cast_actress, app.cast_actor = pick_actress, pick_actor
function app.greenlight_popup()
	local list = {}
	for _, b in ipairs(F.BUDGETS) do
		local ok = F.can_greenlight(b.cost + 400)
		table.insert(list, { label = b.name .. " · " .. U.money(b.cost), portrait = false, enabled = ok,
			sub = b.q .. " quarters to shoot · " .. b.note, fn = function() pick_genre(b.id) end })
	end
	app.popup({ title = "Greenlight a film", text = "Pick the size, the genre and your two leads. Stars' fees come on top.", list = list, buttons = { { "Cancel" } } })
end

-- the slate, at the top of a film company's Offer tab
function app.slate_panel(y)
	local st = sim.state()
	local co = st.co
	y = app.section("Your slate", y)
	local films = F.slate(co)
	if #films == 0 then
		ui.text("No films yet. Greenlight one: you pick the size, the genre and the two leads, and sell its rights while you shoot.", 32, y, 656, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + 66
	end
	for i = #films, math.max(1, #films - 5), -1 do
		local f = films[i]
		local w, a = F.actress(f.lead_f), F.actor(f.lead_m)
		ui.card(24, y, 672, 140)
		if w then ui.portrait(w.pt, 34, y + 30, 70, { name = w.name, circle = true }) end
		if a then ui.portrait(a.pt, 92, y + 30, 70, { name = a.name, circle = true }) end
		ui.text(f.title, 178, y + 16, 500, { font = FT.bold, shadow = false, fit = true })
		ui.text(genre_name(f.genre) .. " · " .. (w and w.name or "?") .. " and " .. (a and a.name or "?") .. " · cost " .. U.money(f.cost), 178, y + 54, 500,
			{ font = FT.tiny, color = C.dim, shadow = false, fit = true })
		local sold = 0
		for _ in pairs(f.rights) do sold = sold + 1 end
		local line, col
		if f.status == "shooting" then line = "Shooting: " .. f.q_left .. " quarter" .. (f.q_left == 1 and "" or "s") .. " left · " .. sold .. " of 5 rights sold"; col = C.info
		elseif f.status == "ready" then line = "In the can · quality " .. (f.quality or 0) .. " · " .. sold .. " of 5 rights sold"; col = C.good
		elseif f.status == "releasing" then line = "Releasing this quarter"; col = C.gold
		else line = (f.verdict or "") .. " · gross " .. U.money(f.gross or 0) .. " · your share " .. U.money(f.share or 0); col = (f.verdict == "Flop" or f.verdict == "Disaster") and C.bad or C.good end
		ui.text(line, 178, y + 92, f.status == "ready" and 330 or 500, { font = FT.tiny, color = col, shadow = false, fit = true })
		if f.status == "ready" then
			ui.button("Release", 520, y + 80, 160, 50, function()
				F.release(f); app.save()
				sim.toast(f.title .. " releases at the end of the quarter.", "good")
			end, { style = "gold", font = FT.tiny })
		end
		y = y + 154
	end
	ui.button("Greenlight a film", 24, y, 672, 68, function() app.greenlight_popup() end, { style = "gold" })
	return y + 86
end

return {}
