-- Power women at your company (1.10, owner): the India CEO, the global CEO who flies in twice a year, the COO,
-- the CHRO, the head of sales, the head of corporate communications. They notice a young man who performs.
-- Each season, the one most aware of you crosses your path: a word after your presentation, a seat at the offsite
-- dinner, a late call about the numbers. Your answer moves the simmer. When it boils she makes a move, and from
-- then on she's in your life like any other woman. Only while you work there: run your own company and they cool.
local sim = require("game.sim")
local W = require("game.women")
local M = {}
local love
function M.bind(l) love = l end
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end

M.VISITS = { w127 = { [2] = true, [5] = true } }     -- the global CEO is in India in Spring and Festive season
function M.list()
	local out = {}
	for _, w in ipairs(W.list) do if w.power then table.insert(out, w) end end
	return out
end
function M.in_india(w)
	local v = M.VISITS[w.id]
	return not v or v[st().season] == true
end
-- she's in London: no dates, no nights
function M.away(w)
	if M.VISITS[w.id] and not M.in_india(w) then return { where = "in London till her next India visit", till = sim.sidx() } end
end

------------------------------------------------------------------ how she sees you from across the office
-- a young man who performs: last season's rating, where you are for your age, younger than her, presence, standing
function M.gain(w)
	local p = st().player
	local r = p.ratings[#p.ratings] or 3
	local g = 1 + (r - 3) * 3                                 -- (1.10.3) outstanding +7, exceeds +4, meets +1, below −2
	local expect = clamp(math.floor((p.age - 21) / 2.5) + 1, 1, 10)
	if p.rung >= expect + 1 then g = g + 1.5 end                -- ahead for his age
	if love.age(w) - p.age >= 5 then g = g + 1 end              -- and younger than her
	g = g + ((p.stats.looks + p.stats.charisma) / 2 - 50) / 20
	g = g + p.stats.fame / 40
	if p.stats.rep < 35 then g = g - 2 end
	if r <= 2 then g = math.min(g, -1) end                      -- a man who's slipping isn't interesting
	return g
end
function M.word(v)
	if v >= 60 then return "She's waiting for you to make a move" end
	if v >= 30 then return "Something's simmering" end
	if v >= 10 then return "She's noticed you" end
	return "She barely knows your name"
end

------------------------------------------------------------------ the scenes, by how far it's gone
local NOTICE = {
	"%s stopped by your desk after the town hall. \"Sharp work on that deck. Who taught you to think like that?\"",
	"%s asked for you by name to present to the board. Afterwards she held the door, and your eye.",
	"In the lift, %s asked what you were reading. She actually listened to the answer.",
	"%s remembered your coffee order at the leadership offsite. Nobody else did.",
}
local SIMMER = {
	"The offsite dinner. %s's place card was next to yours, and she didn't swap it. Her knee rested against yours for most of dessert.",
	"A call about the quarter's numbers ran to midnight. %s stopped talking about numbers around eleven.",
	"Drinks after the board meeting. %s sent her driver home and asked you which bar was still open.",
	"%s messaged at 11pm: \"Still at the office? Me too. Come up. Bring two coffees.\"",
}
local MOVE = {
	"After the board dinner, alone in the lift, %s said quietly: \"My car's downstairs. Come with me.\"",
	"%s closed her office door at nine and didn't open the files. \"I've wanted to do this for a year.\"",
	"At the conference in Mumbai, %s knocked on your door at midnight. \"Don't make me stand in the corridor.\"",
}

-- each season: the woman most aware of you crosses your path
function M.season(s)
	local p = s.player
	if p.startup then
		for _, w in ipairs(M.list()) do local h = s.her[w.id]; if h.simmer then h.simmer = math.max(0, h.simmer - 5) end end
		return {}
	end
	local best, bv
	for _, w in ipairs(M.list()) do
		local h = s.her[w.id]
		if h.stage == "pool" and not h.met_via and W.has_photos(w) and M.in_india(w) and (h.cool_until or 0) <= sim.sidx() then
			local g = M.gain(w) * (M.VISITS[w.id] and 2 or 1)          -- she's only here two seasons a year; each counts double
			h.simmer = clamp((h.simmer or 0) + g, 0, 100)
			if h.simmer >= 10 and (not bv or h.simmer > bv) then best, bv = w, h.simmer end
		end
	end
	if best and sim.sidx() >= 2 then
		local h = s.her[best.id]
		local beat = h.simmer >= 60 and "move" or (h.simmer >= 30 and "simmer" or "notice")
		s.meets = s.meets or {}
		table.insert(s.meets, { id = best.id, how = "power", beat = beat })
	end
	return {}
end

-- the popup: her moment, and your answer
function M.popup(m, connect)
	local w, h = W.by_id[m.id], love.h(m.id)
	local first = w.first
	local role = w.work
	local opts
	if m.beat == "notice" then
		opts = {
			{ "Thank her, keep it professional", function() h.simmer = clamp(h.simmer + 4, 0, 100); st().player.perf = (st().player.perf or 0) + 0.5; return "She nodded, pleased. Respect is a start. (+0.5 work point)" end },
			{ "Hold her gaze a beat too long", function()
				if h.simmer >= 15 then h.simmer = clamp(h.simmer + 8, 0, 100); return "She held it back. Then she smiled, very slightly, and walked on." end
				h.simmer = math.max(0, h.simmer - 4); sim.gain("rep", -1); return "She looked away first, and not kindly. Too soon." end },
			{ "Ask her for career advice", function() h.simmer = clamp(h.simmer + 6, 0, 100); st().player.perf = (st().player.perf or 0) + 1; return "She gave you twenty minutes and three names to call. Her door is open now. (+1 work point)" end },
		}
		return { title = first .. ", " .. role, text = string.format(pick(NOTICE), first), photo = { m.id, "p1" }, buttons = opts }
	elseif m.beat == "simmer" then
		opts = {
			{ "Flirt back", function() h.simmer = clamp(h.simmer + 10, 0, 100); return "She laughed, low. \"Careful.\" She didn't mean it." end },
			{ "Keep it light", function() h.simmer = clamp(h.simmer + 5, 0, 100); return "You kept it easy. She liked that you didn't push." end },
			{ "Step back", function() h.simmer = math.max(0, h.simmer - 10); h.cool_until = sim.sidx() + 2; return "You said goodnight early. She noted it. The temperature dropped." end },
		}
		return { title = first, text = string.format(pick(SIMMER), first), photo = { m.id, "p1" }, mood = "love", buttons = opts }
	end
	opts = {
		{ "Go with her", function()
			connect(w, "work")
			h.stage, h.matched, h.id = "dating", true, w.id
			h.affection = math.max(h.affection or 0, 65)
			h.interest = math.max(h.interest or 0, 70)
			h.dates = math.max(h.dates or 0, 1)
			h.ready_after = 0
			h.simmer = 100
			sim.log("You and " .. first .. ", " .. role .. ". Nobody at the office can know.")
			return "Nobody at the office can know. Nobody at the office will. She's in your chats now, and in your life."
		end },
		{ "Not yet", function() h.simmer = 60; h.cool_until = sim.sidx() + 1; return "\"Not yet,\" you said. She straightened her jacket. \"I don't ask twice. Usually.\"" end },
		{ "Keep it professional", function() h.simmer = 25; h.cool_until = sim.sidx() + 4; sim.gain("rep", 1); return "You said it wouldn't be right. She agreed, coolly, and was perfectly professional with you for a year." end },
	}
	return { title = first, text = string.format(pick(MOVE), first), photo = { m.id, "p1" }, mood = "love", buttons = opts }
end

-- for the Me page: who's watching you at work
function M.office_rows()
	local s = st()
	local out = {}
	for _, w in ipairs(M.list()) do
		local h = s.her[w.id]
		if W.has_photos(w) and (h.simmer or 0) >= 10 and h.stage == "pool" and not h.met_via then
			table.insert(out, { w.first .. " " .. w.last .. ", " .. w.work, M.word(h.simmer) .. (M.VISITS[w.id] and not M.in_india(w) and " (in London)" or "") })
		end
	end
	return out
end

return M
