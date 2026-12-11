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

local function pct(x) return math.floor(x * 100 + 0.5) .. "%" end
-- what a market's films usually earn back from their rights, before star power
local function rights_mid(m)
	local t = 0
	for _, r in pairs(m.rights) do t = t + (r[1] + r[2]) / 2 end
	return t
end
local function confirm(bid, genre, w, a, mid, dr, wr)
	local b = F.budget(bid)
	local m = F.market(mid)
	local make = F.make_cost(bid, mid)
	local cost = F.quote(bid, w, a, mid, dr, wr)
	local ok, need = F.can_greenlight(cost)
	local power = math.floor(F.draw(w, mid) * 0.5 + F.draw(a, mid) * 0.5)
	local credit = m.credit and U.round(make * (make <= m.credit.small and m.credit.low or m.credit.high), 0)
	app.popup({ title = "Greenlight it?", mood = "coin",
		text = m.name .. ", " .. b.name:lower() .. ", " .. genre_name(genre):lower() .. " (" .. mood_word(F.trend(genre)) .. "), starring " .. w.name .. " and " .. a.name ..
			(dr and (", directed by " .. dr.name .. " (" .. dr.rating .. ")") or "") .. (wr and (", written by " .. wr.name .. " (" .. wr.rating .. ")") or "") .. ".\n\n" ..
			"Cost " .. U.money(cost) .. ": " .. U.money(make) .. " to make, " .. U.money(F.fee(w, mid)) .. " for her, " .. U.money(F.actor_fee(a, mid)) .. " for him, " ..
			U.money(F.creative_fee(dr, mid)) .. " for the director and " .. U.money(F.creative_fee(wr, mid)) .. " for the writer. " ..
			"A third (" .. U.money(need) .. ") now, the rest over " .. b.q .. " quarters of shooting, from cash and then the bank. " ..
			"Marketing and release cost about " .. U.money(make * m.pa) .. " more when it comes out." ..
			(credit and (" The UK tax credit pays back about " .. U.money(credit) .. " once it's made.") or "") .. "\n\n" ..
			"In this market you keep about " .. pct(m.share) .. " of the box office, and its rights usually fetch around " .. pct(rights_mid(m)) .. " of the cost (more with big stars, more after a hit). " ..
			"Star power here " .. power .. ". The director, the writer and the " .. (F.CREW[bid] or 3) .. " crew it needs on set decide how good it is; the stars, the genre's mood and luck decide the box office." ..
			((ok and F.means() < cost * 0.7) and ("\n\nCareful: you have " .. U.money(F.means()) .. " in cash and bank room, and the shoot will need about " .. U.money(cost * 0.7) .. " more after today. Sell its rights as it shoots, or it stops.") or "") ..
			(ok and "" or "\n\nYou can't raise the first third right now."),
		buttons = { { "Greenlight", function()
			local f = F.greenlight(bid, genre, w, a, mid, dr, wr)
			app.save()
			app.msg(f.title .. " goes on the floor. Buyers for its rights will call; you can also find them yourself.", "good", "Lights, camera")
		end, enabled = ok, style = "gold" }, { "Not now" } } })
end
local function pick_actor(bid, genre, w, mid)
	local list = {}
	local actors = F.actors()
	table.sort(actors, function(x, y) return F.draw(x, mid) > F.draw(y, mid) end)
	for _, a in ipairs(actors) do
		table.insert(list, { label = a.name .. " · " .. a.age, who = a.name, pt = a.pt,
			sub = F.career(a) .. " · draw here " .. F.draw(a, mid) .. " · fee " .. U.money(F.actor_fee(a, mid)),
			fn = function() app.pick_creative("director", { bid, genre, w, a, mid }) end })
	end
	app.popup({ title = "Her co-star", list = list, buttons = { { "Cancel" } } })
end
-- what her last film did to her (0.9.1)
local function form(x)
	if not x.last then return "" end
	local arrow = (x.last == "Hit" or x.last == "Blockbuster") and "up" or (x.last == "Flop" or x.last == "Disaster") and "down" or "steady"
	return " · last film a " .. x.last:lower() .. " (" .. arrow .. ")"
end
app.star_form = form
local function pick_actress(bid, genre, mid, row)
	mid = mid or "hindi"
	local list = {}
	local stars = F.actresses()
	table.sort(stars, function(x, y) return F.draw(x, mid) > F.draw(y, mid) end)
	for _, w in ipairs(stars) do
		if not row or w.row == row then
			table.insert(list, { label = w.name .. " · " .. w.age, who = w.name, pt = w.pt,
				sub = F.career(w) .. " · draw here " .. F.draw(w, mid) .. " · fee " .. U.money(F.fee(w, mid)) .. form(w) .. " · " .. rel(w),
				fn = function() pick_actor(bid, genre, w, mid) end })
		end
	end
	local function only(r) return function() pick_actress(bid, genre, mid, r) end end
	app.popup({ title = row and (F.CAREER[row] .. "s") or "Your leading lady",
		text = "Stars draw best in their own market and cost the most. A newcomer is cheap and draws little, but a hit makes her (and she won't forget who launched her). She asks less if she likes you, and much less if she's yours.",
		list = list, buttons = { { row and "Show everyone" or "Show stars, rising or newcomers", row and only(nil) or function()
			app.popup({ title = "Show me", list = {
				{ label = "Stars", portrait = false, sub = "Big draw, big fees", fn = only(1) },
				{ label = "Rising stars", portrait = false, sub = "A hit or two from the top", fn = only(2) },
				{ label = "Newcomers", portrait = false, sub = "Cheap; a hit makes them", fn = only(3) } }, buttons = { { "Cancel" } } })
		end }, { "Cancel" } } })
end
local function pick_genre(bid, mid)
	local list = {}
	for _, g in ipairs(F.GENRES) do
		local t = F.trend(g.id)
		table.insert(list, { label = g.name, portrait = false, sub = "Audiences: " .. mood_word(t), fn = function() pick_actress(bid, g.id, mid) end })
	end
	app.popup({ title = "What kind of film?", list = list, buttons = { { "Cancel" } } })
end
local function pick_size(mid)
	local m = F.market(mid)
	local list = {}
	for i, b in ipairs(F.BUDGETS) do
		local cost = m.budgets[i]
		local ok = F.can_greenlight(cost + 400)
		table.insert(list, { label = b.name .. " · " .. U.money(cost), portrait = false, enabled = ok,
			sub = b.q .. " quarters to shoot · " .. b.note, fn = function() pick_genre(b.id, mid) end })
	end
	app.popup({ title = m.name, text = m.blurb, list = list, buttons = { { "Cancel" } } })
end
function app.greenlight_popup()
	local list = {}
	for _, m in ipairs(F.MARKETS) do
		local ok = F.can_make(m.id)
		table.insert(list, { label = m.name .. " (" .. m.where .. ")", portrait = false, enabled = ok,
			sub = ok and (U.money(m.budgets[1]) .. " to " .. U.money(m.budgets[4]) .. " · marketing " .. pct(m.pa) .. " · you keep " .. pct(m.share) .. " of the box office")
				or ("Open an office in " .. m.where .. " first (Business district)"),
			fn = function() pick_size(m.id) end })
	end
	app.popup({ title = "Greenlight a film", text = "Each film industry makes its money differently: tap one to see how.", list = list, buttons = { { "Cancel" } } })
end
app.cast_actress, app.cast_actor, app.film_size = pick_actress, pick_actor, pick_size
-- 0.9.0: the director, then the writer
function app.pick_creative(kind, ctx, dr)
	local bid, genre, w, a, mid = ctx[1], ctx[2], ctx[3], ctx[4], ctx[5]
	local list = {}
	for _, c in ipairs(F.creatives(kind)) do
		local busy = F.busy(c)
		local band = c.rating >= 90 and "Master" or c.rating >= 80 and "Top" or c.rating >= 70 and "Solid" or c.rating >= 50 and "Journeyman" or "Green"
		table.insert(list, { label = c.name .. " · " .. c.rating, who = c.name, pt = c.pt, enabled = not busy,
			sub = busy and ("Busy on " .. busy.title) or (band .. " · fee " .. U.money(F.creative_fee(c, mid)) .. " · best at " .. genre_name(c.genre):lower() ..
				(c.genre == genre and " (this film)" or "") .. " · " .. (F.region(c) == "india" and "India" or "abroad") .. ((c.films or 0) > 0 and (" · " .. c.films .. " with you") or "")),
			fn = function()
				if kind == "director" then app.pick_creative("writer", ctx, c) else confirm(bid, genre, w, a, mid, dr, c) end
			end })
	end
	app.popup({ title = kind == "director" and "Who directs it?" or "Who writes it?",
		text = kind == "director" and "The director matters most to how good the film is (and a little more in the genre they're best at). Hired for this film only."
			or "The script is the other half. Your development head polishes it a little more.", list = list, buttons = { { "Cancel" } } })
end
-- 0.8.2: a stopped shoot; a co-producer pays the rest for a share of the box office
function app.copro_popup(f)
	local left, cut = F.copro_terms(f)
	app.popup({ title = f.title, mood = "coin",
		text = "The shoot has stopped: you were " .. U.money(f.stalled or 0) .. " short last quarter, and " .. U.money(left) .. " of its cost is still to pay.\n\n" ..
			"A co-producer will pay all of that for " .. pct(cut) .. " of your box office share. You keep the rights. Or find the money (sell rights, raise funds) and it restarts at quarter end.",
		buttons = { { "Bring them in", function()
			F.coproduce(f); app.save()
			app.msg(f.title .. " is back on the floor. The co-producer takes " .. pct(cut) .. " of the box office.", "good", "Saved")
		end, style = "gold" }, { "Not now" } } })
end
-- what a film company needs from you this quarter (shown under Needs you)
function app.film_todo(todo)
	local co = sim.state().co
	if co.sector ~= "film" then return end
	for _, f in ipairs(F.slate(co)) do
		if f.status == "ready" then
			table.insert(todo, 1, { f.title .. " is in the can. Release it this quarter?", function()
				F.release(f); app.save(); sim.toast(f.title .. " releases at the end of the quarter.", "good"); app.refresh()
			end })
		elseif f.status == "shooting" and f.stalled then
			table.insert(todo, 1, { f.title .. ": the shoot has stopped for money.", function() app.copro_popup(f) end })
		end
	end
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
	-- 0.8.2: who's making them
	if #films > 0 then
		local need = F.crew_need(co)
		local have = 0
		for _, s in ipairs(co.staff) do if s.role == "eng" and s.assign == "delivery" then have = have + 1 end end
		local wd = F.role_of(co, "pm")[1]
		local cover, prod = F.producer_cover(co)
		local line = "Crew on set " .. have .. (need > 0 and (" (shoots need " .. need .. ", plus your service work)") or "") ..
			" · development head: " .. (wd and (wd.name .. ", talent " .. wd.talent) or "none") ..
			" · producers " .. #prod .. (cover < 1 and " (too few: shoots may run over)" or "") ..
			" · rights sellers " .. #F.role_of(co, "sales")
		local _, h = ui.text(line, 32, y, 656, { font = FT.tiny, color = (need > have or cover < 1) and C.warn or C.dim, shadow = false })
		y = y + (h or 60) + 14
	end
	for i = #films, math.max(1, #films - 5), -1 do
		local f = films[i]
		local w, a = F.actress(f.lead_f), F.actor(f.lead_m)
		ui.card(24, y, 672, 140)
		if w then ui.portrait(w.pt, 34, y + 30, 70, { name = w.name, circle = true }) end
		if a then ui.portrait(a.pt, 92, y + 30, 70, { name = a.name, circle = true }) end
		ui.text(f.title, 178, y + 16, 500, { font = FT.bold, shadow = false, fit = true })
		local dr0 = F.creative(f.director)
		ui.text(F.market(f.market).name .. ", " .. genre_name(f.genre):lower() .. " · " .. (w and w.name or "?") .. " and " .. (a and a.name or "?") .. (dr0 and (" · dir. " .. dr0.name) or "") .. " · cost " .. U.money(f.cost), 178, y + 54, 500,
			{ font = FT.tiny, color = C.dim, shadow = false, fit = true })
		local sold, nr = F.rights_count(f)
		local dr = F.creative(f.director)
		local line, col
		if f.status == "shooting" and f.stalled then line = "Shoot stopped: " .. U.money(f.stalled) .. " short last quarter"; col = C.bad
		elseif f.status == "shooting" then line = "Shooting: " .. f.q_left .. " quarter" .. (f.q_left == 1 and "" or "s") .. " left · " .. sold .. " of " .. nr .. " rights sold" .. ((f.over or 0) > 0 and (" · " .. U.money(f.over) .. " over") or ""); col = C.info
		elseif f.status == "ready" then
			local ends = math.max(1, 3 - (st.q - (f.ready_q or st.q)))
			line = "In the can · quality " .. (f.quality or 0) .. " · " .. sold .. "/" .. nr .. " rights · " .. (ends == 1 and "out this quarter anyway" or "out in 2 quarters anyway"); col = C.good
		elseif f.status == "releasing" then line = "Releasing this quarter"; col = C.gold
		else line = (f.verdict or "") .. " · gross " .. U.money(f.gross or 0) .. " · your share " .. U.money(f.share or 0); col = (f.verdict == "Flop" or f.verdict == "Disaster") and C.bad or C.good end
		ui.text(line, 178, y + 92, (f.status == "ready" or f.stalled) and 330 or 500, { font = FT.tiny, color = col, shadow = false, fit = true })
		if f.status == "shooting" and f.stalled then
			ui.button("Co-producer", 520, y + 80, 160, 50, function() app.copro_popup(f) end, { style = "gold", font = FT.tiny })
		end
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
