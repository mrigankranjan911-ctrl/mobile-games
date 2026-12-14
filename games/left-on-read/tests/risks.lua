-- 0.4.0: uncapped evenings and their risks, and women who reach out.
-- Puts the player in five relationships, then plays 12 seasons with a given number of evenings out.
-- Usage: lua5.1 tests/risks.lua [game dir] [evenings per season] [protect 0/1] [runs]
local dir = arg[1] or "."
local nights = tonumber(arg[2] or "4")
local protect = (arg[3] or "1") == "1"
local runs = tonumber(arg[4] or "20")
package.path = dir .. "/?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")

local T = { preg = 0, kids = 0, burnout = 0, poor = 0, money = 0, stress = 0, left = 0, inv = {}, invw = {} }
for run = 1, runs do
	math.randomseed(run * 104729)
	local st = sim.new_game({ first = "Arjun", age = 28, year = 2021, fn = "Marketing", ind = 2, degree = 2, mba = 2, vibe = 5,
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	st.player.money = 3000000
	-- five women who are into him: a mix of types
	local picks = { 15, 22, 17, 13, 27 }      -- Prerna (sugar), Sanya, Shreya, Zoya, Komal
	for _, i in ipairs(picks) do
		local h = st.her[W.list[i].id]
		h.stage, h.affection, h.interest, h.dates, h.intimate = "dating", 72, 70, 3, true
	end
	local burn = 0
	for season = 1, 12 do
		-- answer her invitations as they come; spend the evenings; work the day slots
		local done = 0
		local this = st.season + st.year * 10
		while sim.can_act(1) and st.season + st.year * 10 == this do
			for _, i in ipairs(picks) do
				local w = W.list[i]
				local h = love.h(w.id)
				if h.inv then
					T.inv[h.inv.k] = (T.inv[h.inv.k] or 0) + 1
					local key = w.first .. ":" .. h.inv.k
					T.invw[key] = (T.invw[key] or 0) + 1
					if done < nights then
						local k = h.inv.k
						love.answer_invite(w.id, true, protect)
						if k == "come" or k == "talk" then done = done + 1 end
						if k == "gift" then love.gift(w.id, "perfume") end
					else
						love.answer_invite(w.id, false)
					end
				end
				if h.ask == "preg" then T.preg = T.preg + 1; love.preg_decide(w.id, "support") end
				if h.ask and h.ask ~= "preg" then love.answer_ask(w.id, false) end
			end
			-- my own evenings, spread over the season
			for _, i in ipairs(picks) do
				local w = W.list[i]
				if done < nights * sim.state().slot / 8 and love.together(w.id) then
					love.hookup(w.id, protect)
					done = done + 1
				end
			end
			local p = st.player
			sim.do_action(p.stress > 70 and "netflix" or "work")
			if st.season_report then
				for _, l in ipairs(st.season_report.lines) do
					if l:find("burned out") then burn = burn + 1 end
					if l:find("Work: Poor") or l:find("Work: Below par") then T.poor = T.poor + 1 end
				end
				st.season_report = nil
			end
		end
	end
	T.burnout = T.burnout + burn
	T.kids = T.kids + #(st.player.kids or {})
	T.money = T.money + st.player.money
	T.stress = T.stress + st.player.stress
	for _, i in ipairs(picks) do if not love.together(W.list[i].id) then T.left = T.left + 1 end end
end
print(string.format("%d evenings a season, %s, %d runs of 12 seasons", nights, protect and "protected" or "unprotected", runs))
print(string.format("  pregnancies %.2f, children %.2f, burnouts %.2f, poor work seasons %.2f / 12", T.preg / runs, T.kids / runs, T.burnout / runs, T.poor / runs))
print(string.format("  end stress %.0f, money %s (from 30 L), women left of 5: %.1f", T.stress / runs, sim.money(T.money / runs), T.left / runs))
local ks = {}
for k, v in pairs(T.inv) do table.insert(ks, k .. " " .. string.format("%.1f", v / runs)) end
table.sort(ks)
print("  her invites per run: " .. table.concat(ks, ", "))
local ws = {}
for k, v in pairs(T.invw) do table.insert(ws, { k, v }) end
table.sort(ws, function(a, b) return a[2] > b[2] end)
local top = {}
for i = 1, math.min(8, #ws) do table.insert(top, ws[i][1] .. " " .. string.format("%.1f", ws[i][2] / runs)) end
print("  most: " .. table.concat(top, ", "))
