-- A crude player: swipes, chats in the tone her notes suggest, dates, works. Prints a summary per year.
-- Usage: lua5.1 tests/bot.lua [game dir] [runs] [smart 0/1]
local dir = arg[1] or "."
local runs = tonumber(arg[2] or "3")
local smart = (arg[3] or "1") == "1"
package.path = dir .. "/?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local L = require("game.lines")

local res = { great = 0, good = 0, meh = 0, bad = 0 }
local totals = { matches = 0, swipes = 0, dates = 0, great = 0, intimate = 0, excl = 0, gone = 0, ghosts = 0, promos = 0 }
for run = 1, runs do
	math.randomseed(run * 7919)
	local st = sim.new_game({ first = "Arjun", age = 27, year = 2021, fn = "Marketing", ind = 2, degree = 2, mba = 2, vibe = 5,
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	math.randomseed(run * 31)
	local start_rung = st.player.rung
	for season = 1, 18 do
		-- swipe right on most
		while st.swipes > 0 and love.top() do
			local id = love.top()
			love.swipe(math.random() < 0.8)
			totals.swipes = totals.swipes + 1
		end
		for _, id in ipairs(love.take_matches()) do totals.matches = totals.matches + 1 end
		local guard = 0
		while sim.can_act(1) and guard < 40 do
			guard = guard + 1
			-- answer everyone waiting
			for _, w in ipairs(love.active()) do
				local h = love.h(w.id)
				if h.turn == "me" and not h.ghost then
					if love.can_ask(w.id) and h.interest > 55 then love.ask_out(w.id)
					elseif h.yes or h.stage ~= "matched" then
						-- reply anyway to keep it going
						local best, bv = "warm", -99
						for _, t in ipairs(L.TONES) do
							local v = smart and love.taste(w, t) or math.random(-3, 3)
							if v > bv and t ~= h.last_tone then best, bv = t, v end
						end
						love.reply(w.id, best)
					else
						local best, bv = "warm", -99
						for _, t in ipairs(L.TONES) do
							local v = smart and love.taste(w, t) or math.random(-3, 3)
							if v > bv and t ~= h.last_tone then best, bv = t, v end
						end
						love.reply(w.id, best)
					end
				end
			end
			-- a date with whoever's ready
			local dated = false
			for _, w in ipairs(love.active()) do
				local h = love.h(w.id)
				if love.can_date(w.id) and (h.dates_season or 0) < (h.stage == "exclusive" and 2 or 1) and sim.can_act(1) and st.player.money > 20000 then
					local best, bv = "cheap", -99
					for _, v in ipairs(L.VENUES) do
						if v.slots == 1 then
							local t = smart and love.venue_taste(w, v.id) or math.random(-3, 3)
							if t > bv then best, bv = v.id, t end
						end
					end
					local date = love.start_date(w.id, best)
					if date then
						for i = 1, 3 do
							local bt = L.BEATS[date.beats[i]]
							local pk, pv = bt[2][1][2], -99
							for _, o in ipairs(bt[2]) do local v = smart and love.taste(w, o[2]) or math.random(-3, 3); if v > pv then pk, pv = o[2], v end end
							love.date_pick(date, pk)
						end
						local r = love.finish_date(date)
						totals.dates = totals.dates + 1
						res[r.res] = res[r.res] + 1
						if r.night then totals.intimate = totals.intimate + 1 end
						dated = true
						if love.can_ask_exclusive(w.id) and math.random() < 0.3 then
							if love.ask_exclusive(w.id) then totals.excl = totals.excl + 1 end
						end
					end
					break
				end
			end
			if not dated and sim.can_act(1) then
				local p = st.player
				local act = p.stress > 60 and "netflix" or (p.perf < 5 and (p.stress < 50 and "hustle" or "work") or ({ "gym", "read", "work", "friends" })[math.random(4)])
				sim.do_action(act)
			end
		end
	end
	local active, gone, ghosts = 0, 0, 0
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		if h.stage == "gone" then gone = gone + 1 end
		if h.ghost then ghosts = ghosts + 1 end
		if h.stage == "dating" or h.stage == "exclusive" then active = active + 1 end
	end
	totals.gone = totals.gone + gone
	totals.ghosts = totals.ghosts + ghosts
	totals.promos = totals.promos + (st.player.rung - start_rung)
	print(string.format("run %d: age %d, rung %d, money %s, stress %d, active %d, gone %d, ghosting %d", run, st.player.age, st.player.rung,
		sim.money(st.player.money), st.player.stress, active, gone, ghosts))
end
for k, v in pairs(totals) do print(k, v / runs) end
for k, v in pairs(res) do print('date', k, v / runs) end
