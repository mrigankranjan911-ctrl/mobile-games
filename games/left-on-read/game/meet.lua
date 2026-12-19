-- Meeting women off the app (0.7.0): work, nights out, friends of friends, and your mother's rishtas.
-- Meetings queue up in s.meets; the app shows each one as a popup with a choice.
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local D = require("game.data")

local M = {}
local function st() return sim.state() end
local function chance(p) return math.random() < p end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function pick(t) return t[math.random(#t)] end

local FRIENDS = { "Rohan", "Kabir", "Ankit", "Varun", "Siddharth", "Aditya" }

-- how she reads you at first sight: looks, charisma, and how rich you look
local function pull(w)
	local a = love.attraction(w)
	return 1 / (1 + math.exp(-a / 7))
end

local function fresh(w)
	local h = love.h(w.id)
	if st().janta and w.status == "married" then return false end
	return h and h.stage == "pool" and not h.met_via and W.has_photos(w) and (h.back or 0) <= sim.sidx()
end

local function candidates(via, also_app)
	local out = {}
	for _, w in ipairs(W.list) do
		if fresh(w) then
			if w.via == via and not w.power then table.insert(out, w)      -- (1.10) power women come through the simmer
			elseif also_app and not w.via and love.visible(w) then table.insert(out, w) end
		end
	end
	return out
end

-- she's in your chats now
function M.connect(w, how)
	local s, h = st(), love.h(w.id)
	h.stage = "matched"
	h.met_via = how
	h.met_year = h.met_year or s.year
	h.interest = clamp(50 + love.attraction(w) * 0.5, 30, 80)
	h.matched_tick = s.tick
	h.msgs = {}
	h.turn = "her"
	h.due = s.tick + 1
	h.next = { kind = "hook", topic = "open" }
	h.matched_shown = true
	h.yes = how == "rishta"            -- the families have already agreed you'll meet
	h.last_her_tick = s.tick
	table.insert(h.notes, 1, how == "work" and "You met at work." or (how == "night" and "You met on a night out." or (how == "friends" and "Friends set you up." or "Your families arranged it: a rishta.")))
	sim.log("Met " .. w.first .. (how == "work" and " at work." or (how == "night" and " on a night out." or (how == "friends" and " through friends." or " through a rishta."))))
end

local function queue(id, how, kind)
	local s = st()
	s.meets = s.meets or {}
	for _, m in ipairs(s.meets) do if m.id == id then return end end
	table.insert(s.meets, { id = id, how = how, kind = kind })
end

------------------------------------------------------------------ each season
function M.season(s)
	local p = s.player
	local pending = s.meets and #s.meets > 0
	-- work: a colleague crosses your path
	if not pending and chance(0.22 + (p.stats.charisma - 50) / 300) then
		local c = candidates("work")
		if #c > 0 then
			local w = pick(c)
			queue(w.id, "work", chance(pull(w)) and "her" or "you")
		end
	end
	-- friends of friends: someone sets you up
	if chance(0.15 + (p.stats.rep - 50) / 400) then
		local c = candidates("friends")
		if #c > 0 then queue(pick(c).id, "friends", "setup") end
	end
	-- rishtas: from the second year, your mother starts sending biodatas (more as you get older)
	local into = sim.sidx() - (s.arc0 or 0)
	local spoken_for = false
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h and (h.stage == "exclusive") and (h.rel == "married" or h.rel == "engaged") then spoken_for = true end
	end
	if into >= 6 and not spoken_for and not M.rishta_running(s) then
		local age = p.age
		-- (1.5, owner) the rishta years: peak at 27-33, about one every two seasons, thinning to about one a year at 40
		local odds = age < 24 and 0.08 or (age <= 26 and 0.25 or (age <= 33 and 0.5 or (age <= 36 and 0.35 or (age <= 39 and 0.25 or (age <= 44 and 0.17 or 0.1)))))
		if chance(odds) then
			local c, c2 = {}, {}
			for _, w in ipairs(W.list) do
				local h = love.h(w.id)
				local a = love.age(w)
				-- she's younger than you, your age, or at most a year older; 22 or over
				local fits = a >= 22 and a <= age + 1 and W.has_photos(w) and not h.rishta_done and h.stage ~= "gone"
				if fits and w.via == "rishta" then table.insert(c, w)
				-- families also find women from the wider world: single, Indian, wanting marriage, and not someone you know
				elseif fits and w.status == "single" and not love.ST.foreign(w) and (w.wants == "marriage" or w.wants == "long") and h.stage == "pool" and (h.exch or 0) == 0 and not w.mother then
					table.insert(c2, w)
				end
			end
			local pool = (#c > 0 and (#c2 == 0 or chance(0.65))) and c or c2
			if #pool > 0 then queue(pick(pool).id, "rishta", "biodata") end
		end
	end
	-- office gossip about the colleagues you're seeing
	local out = {}
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		if h.met_via == "work" and love.together(w.id) and chance(0.2) then
			table.insert(out, "Office gossip about you and " .. w.first .. ". It stays in the office.")
		end
	end
	-- the rishta clocks
	for _, w in ipairs(W.list) do
		local h = love.h(w.id)
		local r = h.rishta
		if r then
			local now = sim.sidx()
			if r.phase == "engage" and now >= r.by then
				M.end_rishta(w, "The families wanted an answer and never got one. " .. w.first .. "'s family called it off.")
				table.insert(out, w.first .. "'s family called off the rishta.")
			elseif r.phase == "engage" and now == r.by - 1 then
				love.notify(w, "Papa's asking what's happening. The families want an answer this season.")
			elseif r.phase == "wed" and now >= r.by then
				if h.stage == "exclusive" and h.rel == "engaged" then
					h.rel = "married"
					p.money = p.money - 1000000
					h.rishta = nil
					sim.log("Married " .. w.first .. ". Two families, one very long wedding.")
					love.notify(w, "Mrs. now. Can you believe it?")
					table.insert(out, "You married " .. w.first .. ". The wedding cost ₹10 L.")
				else
					h.rishta = nil
				end
			end
		end
	end
	return out
end

function M.rishta_running(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h and h.rishta then return true end
	end
	return false
end

-- the rishta didn't happen (0.8.2, owner's rule):
-- smitten with you, she keeps seeing you, back at "into you"; otherwise she's gone for good,
-- unless (half the time) she turns up on the dating app later
local function gone_or_app(h)
	if love.early() or chance(0.5) then
		h.on_app = true
		h.stage = "pool"
		h.back = sim.sidx() + 2
	else
		h.stage = "gone"
		h.back = 99999
		h.gone_forever = true
	end
	h.msgs, h.turn, h.hook, h.yes = {}, nil, nil, false
	h.interest, h.affection = 0, 0
end
function M.end_rishta(w, why)
	local h = love.h(w.id)
	h.rishta = nil
	h.rishta_done = true
	if h.affection >= 85 and (h.stage == "matched" or h.stage == "dating" or h.stage == "exclusive") then
		h.stage = "dating"
		h.rel = nil
		h.affection = 70
		why = why .. " But she's not going anywhere. \"Forget the families. I still want to see you.\""
	else
		gone_or_app(h)
	end
	love.notify(w, why)
	sim.log(why)
end

-- your answer on the rishta clock
function M.rishta_answer(id, yes)
	local w, h = W.by_id[id], love.h(id)
	local p = st().player
	if not yes then
		M.end_rishta(w, "You said no to the rishta. " .. w.first .. "'s family took it badly.")
		sim.gain("stress", 3)
		return false, "Mummy didn't speak to you for a week."
	end
	if h.affection < 35 and not (w.wants == "marriage" and h.affection >= 20) then
		M.end_rishta(w, w.first .. " said no. \"I don't know you well enough to marry you.\"")
		return false, "She said no. Gently, but no."
	end
	p.money = p.money - 200000
	h.stage, h.rel, h.named = "exclusive", "engaged", true
	h.rishta = { phase = "wed", by = sim.sidx() + 2 }
	h.affection = clamp(h.affection + 10, 0, 100)
	sim.log("Engaged to " .. w.first .. ". The ring cost ₹2 L.")
	return true, "Engaged. Both mothers cried. The wedding is in two seasons."
end

------------------------------------------------------------------ nights out
function M.on_action(id)
	if id ~= "friends" then return end
	local s = st()
	if s.meets and #s.meets > 0 then return end
	if not chance(0.35) then return end
	local c = candidates("friends", true)
	if #c == 0 then return end
	local w = pick(c)
	queue(w.id, "night", chance(pull(w) * 0.8) and "her" or "you")
end

------------------------------------------------------------------ the popup for each meeting
-- returns title, text, buttons ({ label, fn }) for the app to show
function M.next_meet()
	local s = st()
	if not s.meets or #s.meets == 0 then return nil end
	local m = table.remove(s.meets, 1)
	local w, h = W.by_id[m.id], love.h(m.id)
	if not w or not h then return nil end
	local p = s.player
	local who = w.first .. ", " .. love.age(w)
	if m.how == "work" then
		local married = w.status == "married"
		local text
		if m.kind == "her" then
			text = married and (w.first .. ", our " .. w.work .. ", stayed back after the review. \"You were the only one in there who said anything worth hearing.\" Her ring catches the light.")
				or (w.first .. " (" .. w.work .. ") stopped by your desk. \"You're the one everyone says is good at this. Coffee?\"")
			return { title = who, text = text, photo = { m.id, "p1" }, buttons = {
				{ married and "Stay and talk" or "Coffee, then", function() M.connect(w, "work"); return "She has your number now." end },
				{ "Keep it professional", function() h.met_via = "declined"; return nil end } } }
		end
		text = "You keep running into " .. w.first .. " (" .. w.work .. ") at the coffee machine." .. (married and " She's married. Everyone knows." or "")
		return { title = who, text = text, photo = { m.id, "p1" }, buttons = {
			{ "Say something", function()
				if chance(pull(w) + 0.1) then M.connect(w, "work"); return "She laughed. You have her number." end
				h.back = sim.sidx() + 4
				sim.gain("stress", 2)
				return "Polite smile, back to her desk. Awkward."
			end },
			{ "Leave it", nil } } }
	elseif m.how == "power" then
		return love.POWER.popup(m, M.connect)
	elseif m.how == "tie" then
		return love.WEB.setup_popup(m, M.connect)
	elseif m.how == "friends" then
		local friend = pick(FRIENDS)
		return { title = who, text = friend .. " says you should meet " .. w.first .. ", a " .. w.work:lower() .. ". \"Trust me on this one.\"", photo = { m.id, "p1" }, buttons = {
			{ "Set it up", function()
				if p.stats.rep < 35 and chance(0.7) then
					h.back = sim.sidx() + 6
					return "She'd heard about you. She said no."
				end
				M.connect(w, "friends")
				return friend .. " sent her your number. She's already texted."
			end },
			{ "Not now", nil } } }
	elseif m.how == "night" then
		if m.kind == "her" then
			return { title = who, text = "At a bar in Hauz Khas, " .. w.first .. " walked up to you. \"You look like you're waiting for someone. Hope that's not true.\"", photo = { m.id, "p1" }, buttons = {
				{ "Buy her a drink", function() p.money = p.money - 1500; M.connect(w, "night"); return "Two drinks, one number." end },
				{ "Not tonight", nil } } }
		end
		return { title = who, text = w.first .. " is at the bar with her friends. She's looked over twice.", photo = { m.id, "p1" }, buttons = {
			{ "Go talk to her", function()
				if chance(pull(w) + 0.05) then M.connect(w, "night"); return "She took your number and put a heart next to it." end
				sim.gain("stress", 3)
				h.back = sim.sidx() + 3
				return "She laughed with her friends. Not with you."
			end },
			{ "Leave it", nil } } }
	elseif m.how == "rishta" then
		local txt = "Mummy sent a biodata. \"" .. w.first .. " " .. w.last .. ", " .. love.age(w) .. ", " .. w.work .. ". Very good family, beta. Just meet her once.\""
		if love.together(m.id) then
			h.rishta_done = true
			h.affection = clamp(h.affection + 5, 0, 100)
			return { title = who, text = txt .. "\n\nIt's " .. w.first .. ". You're already seeing her. Mummy is beside herself.", photo = { m.id, "p1" }, buttons = { { "Ha. OK.", nil } } }
		end
		return { title = "A rishta", text = txt, photo = { m.id, "p1" }, buttons = {
			{ "Meet her", function()
				-- her family checks you out: job, money, reputation
				local odds = clamp(0.5 + (p.rung - 4) * 0.07 + require("game.style").family_odds() + (p.stats.rep - 50) / 200, 0.15, 0.9)
				if not chance(odds) then
					h.rishta_done = true
					gone_or_app(h)
					sim.gain("stress", 2)
					return "Her family said no. \"The boy isn't settled yet.\""
				end
				M.connect(w, "rishta")
				h.rishta = { phase = "engage", by = sim.sidx() + 2 }
				return "The families liked each other. You have two seasons to decide."
			end },
			{ "Not interested", function() h.rishta_done = true; gone_or_app(h); sim.gain("stress", 1); return "Mummy sighed for an hour." end } } }
	end
	return nil
end

------------------------------------------------------------------ unmatch someone who's gone quiet
M.QUIET_TICKS = 16      -- four months: two seasons of eight slots
function M.can_unmatch(id)
	local s, h = st(), love.h(id)
	if not h or not (h.stage == "matched" or h.stage == "dating") then return false end
	if not (h.turn == "her" or h.ghost) then return false end
	return s.tick - (h.last_her_tick or h.matched_tick or 0) >= M.QUIET_TICKS
end
function M.unmatch(id)
	local w, h = W.by_id[id], love.h(id)
	h.stage = "pool"
	h.back = sim.sidx() + 1
	h.msgs, h.turn, h.hook, h.yes, h.ghost, h.comeback = {}, nil, nil, false, false, nil
	h.interest, h.affection = 0, 0
	h.met_via = nil
	sim.log("Unmatched " .. w.first .. ".")
end

sim.on_action = function(id) M.on_action(id) end
love.on_meet_season = function(s) return M.season(s) end
return M
