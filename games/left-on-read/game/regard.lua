-- How she really sees you (1.6, owner).
--  * Provider: how good a provider she thinks you'd be (pay, savings, what you own, where your career's going),
--    read through her own eyes: some women read money well, some are dazzled by the car.
--  * Consistency: how fast you answer what she asks of you. Within a week or two is consistent; a whole
--    season is flaky. It moves with what you've done lately, so you can become flaky, or win it back.
--  * What she shows against what she thinks: the face she puts on it, and what she has privately settled
--    for, plus her verdict on you. They often match. When they don't, it drives wedges, until you talk.
--  * The dynamic between you has rules of its own, not just lines.
local sim = require("game.sim")
local W = require("game.women")
local J = require("game.johari")
local M = {}
local love -- bound by love.lua

local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function rnd(a, b) return math.random(a, b) end
local function pick(t) return t[math.random(#t)] end
local function hv(w, salt) local x = 23; local t = w.id .. (salt or ""); for i = 1, #t do x = (x * 31 + t:byte(i)) % 100003 end; return x end
local SERIOUS = { long = true, marriage = true }
local COMMITTED = { exclusive = true, livein = true, engaged = true, married = true }
local function together(h) return h.stage == "dating" or h.stage == "exclusive" end

function M.bind(l) love = l end

------------------------------------------------------------------ the dynamics, with rules (1.6)
M.DYN = {
	mommy = { name = "Mummy and her baby", rule = "She spoils you and pays. She wants you to be good: answering her on time counts double." },
	princess = { name = "Daddy and his baby girl", rule = "She expects to be provided for. Gifts and getaways land harder; a season without either stings." },
	wifey = { name = "Wifey and hubby", rule = "She plays house and wants a life with you. Being dependable matters." },
	boss = { name = "Boss lady and her assistant", rule = "She runs the calendar. Late answers cost double; keep up and she opens doors at work." },
	trouble = { name = "Partners in crime", rule = "Risky nights and close calls feed her. Two seasons without a thrill and she gets bored." },
	jaan = { name = "Jaan", rule = "The romance. Dates and long talks count for more than nights, and she's patient about the future." },
	baby = { name = "My little baby and her protector", rule = "She leans on you. When she needs to talk, being there fast counts hugely; leaving her waiting is remembered." },
	queen = { name = "My queen and her devotee", rule = "She wants to be adored: gifts, the hotel, the right words. Stop adoring her and she finds another admirer." },
	yaar = { name = "Yaar, best friends", rule = "No drama, no jealousy. She'll never give you away, and she'll cover for you." },
}
function M.dyn(w, h) local r = love.role(w, h); return r, r and M.DYN[r] end

------------------------------------------------------------------ provider
-- what she'd want from a man, by where she comes from (lakh a year, lakh of net worth)
local BAR_PAY = { 5, 9, 15, 28, 50 }
local BAR_NW = { 5, 12, 30, 80, 250 }
local function comp(x, bar)
	if x <= 0 then return 5 end
	return clamp(50 + 30 * math.log(x / bar) / math.log(2), 0, 100)
end
function M.provider_true(w)
	local p = st().player
	local lv = love.background(w)
	local pay = sim.pay() / 100000
	local STYLE = require("game.style")
	local paper = p.startup and (p.startup.equity * p.startup.val) or 0
	local nw = (STYLE.net_worth() - paper * 0.5) / 100000        -- paper money counts for half
	local expect_rung = clamp(math.floor((p.age - 21) / 2.5) + 1, 1, 10)
	local traj = clamp(50 + (p.rung - expect_rung) * 15, 0, 100)
	local v = comp(pay, BAR_PAY[lv]) * 0.5 + comp(nw, BAR_NW[lv]) * 0.35 + traj * 0.15
	if p.money < 0 then v = v - 15 end
	return clamp(v, 0, 100)
end
-- how well she reads it: some see the bank statement, some see the car
function M.accuracy(w)
	local a = 0.5 + (hv(w, "acc") % 21 - 10) / 100
	if W.has(w, "DRIVEN") then a = a + 0.2 end
	if W.has(w, "NERDY") then a = a + 0.12 end
	if W.has(w, "HOMELY") then a = a + 0.08 end
	if w.wants == "marriage" then a = a + 0.1 end
	if love.age(w) >= 30 then a = a + 0.08 end
	if W.has(w, "WILD") then a = a - 0.15 end
	if W.has(w, "SEDUCTIVE") then a = a - 0.08 end
	if w.sugar then a = a - 0.25 end
	return clamp(a, 0.15, 0.95)
end
function M.accuracy_word(w)
	local a = M.accuracy(w)
	return a >= 0.75 and "she reads money well" or (a >= 0.5 and "she reads it fairly" or "she's dazzled by style")
end
-- how much money matters to her when she thinks about the future
function M.money_weight(w)
	local v = 0.3
	if w.wants == "marriage" then v = v + 0.3 elseif w.wants == "long" then v = v + 0.15 end
	if W.has(w, "HOMELY") then v = v + 0.15 end
	if W.has(w, "DRIVEN") then v = v + 0.1 end
	if w.sugar then v = v + 0.3 end
	if W.has(w, "WILD") then v = v - 0.15 end
	if W.has(w, "SWEET") then v = v - 0.05 end
	return clamp(v, 0, 1)
end
function M.provider_season(w, h)
	local STYLE = require("game.style")
	local a = M.accuracy(w)
	local seen = a * M.provider_true(w) + (1 - a) * STYLE.score()
	h.prov = h.prov and (h.prov * 0.6 + seen * 0.4) or seen
end

------------------------------------------------------------------ consistency
-- what she's waiting on, and how long you took. A week or two is fine; a season is flaky.
local function weight(w, h, kind)
	local r = love.role(w, h)
	local k = (r == "mommy" or r == "boss") and 2 or 1
	if kind == "msg" then k = k * 0.5 end
	return 0.2 * k
end
local function score_for(d) return d <= 2 and 100 or (d <= 4 and 75 or (d <= 6 and 50 or (d <= 8 and 30 or 0))) end
local function sample(w, h, kind, d)
	local wt = weight(w, h, kind)
	local before = h.cons or 60
	h.cons = clamp(before * (1 - wt) + score_for(d) * wt, 0, 100)
	h.cons_n = (h.cons_n or 0) + 1
	h.cons_s = (h.cons_s or 0) + 1
	-- the boss and mummy notice, either way
	local r = love.role(w, h)
	if (r == "boss" or r == "mommy") and d > 6 then h.affection = clamp(h.affection - 2, 0, 100) end
	-- she needed you and you were there
	if r == "baby" and kind == "inv" then
		if d <= 2 then h.affection = clamp(h.affection + 5, 0, 100) elseif d > 6 then h.affection = clamp(h.affection - 6, 0, 100) end
	end
end
-- you've answered something: a message, or what she asked for
function M.answered(h, kind)
	local s = st()
	local w = h and W.by_id[h.id or ""]
	h.rq = h.rq or {}
	local t0 = h.rq[kind]
	if t0 then
		if not h.rq[kind .. "_late"] and w then sample(w, h, kind, (s.tick or 0) - t0) end
		h.rq[kind], h.rq[kind .. "_late"] = nil, nil
	end
end
-- each slot: start the clock on anything new; a request left a whole season counts as ignored
function M.tick(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		-- (1.7) when it started and ended, for your record
		if together(h) then
			if not h.since or h["until"] then h.since, h["until"] = (h["until"] and h.since) or sim.sidx(), nil end
		elseif h.since and not h["until"] then h["until"] = sim.sidx() end
		if together(h) then
			h.id = h.id or w.id
			h.rq = h.rq or {}
			local active = { inv = h.inv ~= nil, ask = h.ask ~= nil, msg = h.turn == "me" and h.waiting_since ~= nil }
			for k, on in pairs(active) do
				if on and not h.rq[k] then h.rq[k] = (k == "msg" and h.waiting_since) or (s.tick or 0) end
				if on and h.rq[k] and not h.rq[k .. "_late"] and (s.tick or 0) - h.rq[k] > 8 then
					sample(w, h, k, 99); h.rq[k .. "_late"] = true
				end
				if not on and h.rq[k] then M.answered(h, k) end
			end
		end
	end
end
function M.cons_word(h)
	local c = h.cons or 60
	return c >= 80 and "rock solid" or (c >= 60 and "dependable" or (c >= 40 and "patchy" or "flaky"))
end
function M.dots(v) return clamp(math.floor((v or 0) / 20 + 0.5), 0, 5) end

------------------------------------------------------------------ what she shows, what she thinks, what she makes of you
M.OUTER = {
	forever = "She talks about a future with you",
	yours = "She says she's yours",
	happy = "She says she's happy as you are",
	light = "She says she's keeping it light",
	unsure = "She hasn't said",
}
M.INNER = {
	one = { name = "She thinks you're the one", rank = 5 },
	falling = { name = "She's fallen harder than she lets on", rank = 5 },
	waiting = { name = "She's waiting for you to step up", rank = 3 },
	backup = { name = "She's keeping you while her family looks", rank = 2 },
	fwb = { name = "She's settled for being a glorified FWB", rank = 2 },
	phase = { name = "She thinks this is a phase", rank = 1 },
	escape = { name = "You're her escape, never more", rank = 2 },
	fun = { name = "She's here for the fun, and that's all", rank = 1 },
}
M.VERDICT = {
	husband = "Husband material",
	casanova = "A casanova: you're seeing others",
	boy = "Her boy, to look after",
	provider = "A man who'll provide",
	goodtime = "A good time, not a future",
	project = "A project: she thinks she can change you",
	safe = "Her safe place",
	flake = "Flaky: you're never there when it counts",
	equal = "Her equal",
}
local RANK_OUT = { forever = 5, yours = 4, happy = 3, light = 1, unsure = 2 }
function M.outer(w, h)
	local r = love.rel(h)
	if h.aligned and sim.sidx() <= h.aligned then return h.aligned_out or "happy" end
	local says = w.says or w.wants
	if h.affection >= 75 and (SERIOUS[says] or COMMITTED[r] or love.role(w, h) == "wifey" or love.role(w, h) == "mommy") then return "forever" end
	if COMMITTED[r] then return "yours" end
	if h.affection >= 55 then return "happy" end
	if says == "casual" or says == "fwb" or says == "discreet" then return "light" end
	return "unsure"
end
function M.inner(w, h)
	local r = love.rel(h)
	local cons, prov = h.cons or 60, h.prov or 50
	local need = 20 + 40 * M.money_weight(w)
	if w.status == "married" then return h.title == "hubby" and "one" or "escape" end
	if SERIOUS[w.wants] then
		if COMMITTED[r] then
			if cons >= 50 and prov >= need then return "one" end
			if prov < need and w.wants == "marriage" and love.age(w) >= 25 then return "backup" end
			return "waiting"
		end
		if r == "fwb" or r == "casual" or (h.pull or 0) >= 50 then return "fwb" end
		return (h.fuse or 0) >= 50 and "backup" or "waiting"
	end
	if h.affection >= 85 and (h.pull or 0) >= 60 then return "falling" end
	if love.age(w) <= 25 or w.wants == "unsure" then return "phase" end
	return "fun"
end
function M.verdict(w, h)
	local s = st()
	local others = 0
	for _, w2 in ipairs(W.list) do
		local h2 = s.her[w2.id]
		if w2 ~= w and together(h2) then others = others + 1 end
	end
	local r = love.role(w, h)
	local cons, prov = h.cons or 60, h.prov or 50
	-- she's heard, or worked it out
	local knows = h.cheat_at ~= nil or (others >= 2 and (h.dates or 0) >= 4 and s.player.stats.rep < 45)
	if knows then return "casanova" end
	if cons < 35 and (h.cons_n or 0) >= 4 then return "flake" end
	if r == "mommy" or h.title == "indulge" then return "boy" end
	if h.fwb_mode == "high" then return "project" end
	if r == "princess" or w.sugar then return "provider" end
	if COMMITTED[love.rel(h)] and cons >= 55 and prov >= 45 then return "husband" end
	if r == "boss" or h.title == "equal" then return "equal" end
	if h.title == "harbour" or r == "baby" then return "safe" end
	if (h.nights or 0) > ((h.dates or 0) + (h.talks or 0)) * 1.5 then return "goodtime" end
	return COMMITTED[love.rel(h)] and "husband" or "goodtime"
end
-- does the face she shows match what she's settled for?
function M.mismatch(w, h)
	local o, i = M.outer(w, h), M.inner(w, h)
	local d = RANK_OUT[o] - M.INNER[i].rank
	if d >= 2 then return "hiding_less", o, i end       -- she shows more than she believes
	if d <= -3 then return "hiding_more", o, i end      -- she shows less than she feels
	return nil, o, i
end

------------------------------------------------------------------ getting to know what she really thinks
-- talking does it: messages, long talks, dates. Intuitive men read twice as fast.
function M.learn(h, n)
	if sim.trait("intuitive") then n = n * 2 end
	h.rd = clamp((h.rd or 0) + n, 0, 100)
end
function M.knows(h, level) return (h.rd or 0) >= ({ hint = 25, inner = 50, verdict = 75 })[level] end

------------------------------------------------------------------ the season
local WEDGE = {
	"%s snapped at you over nothing. Something's sitting between you.",
	"%s went quiet in the middle of dinner and wouldn't say why.",
	"%s picked a fight about where this is going, then said forget it.",
	"%s said \"it's fine\" three times this season. It isn't.",
}
local BORED = { "%s yawned through your last night. She needs a thrill.", "%s is restless. Safe is starting to bore her." }
local ADMIRER = { "%s mentioned a man who sends her flowers every week. She wanted you to hear it.", "Someone else is adoring %s these days. She made sure you noticed." }
local NEGLECT = { "%s hasn't had a gift or a getaway from you all season. She's noticed.", "\"Daddy's been busy,\" %s said. It wasn't a joke." }
local DOOR = { "%s put a word in for you with someone who matters. Work's going to notice.", "%s introduced you to her old boss at dinner. That will help." }
function M.season(s)
	local out = {}
	local p = s.player
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if together(h) and not h.away then
			h.id = h.id or w.id
			M.provider_season(w, h)
			local r = love.role(w, h)
			-- how dependable you've been shows in how she feels
			local cons = h.cons or 60
			if (h.cons_n or 0) >= 2 then h.affection = clamp(h.affection + math.floor((cons - 50) / 25), 0, 100) end
			-- the dynamic's own rules
			if r == "boss" then
				if cons >= 65 and (h.cons_n or 0) >= 3 and chance(0.4) then
					p.perf = (p.perf or 0) + 1
					p.boss_boost = true
					table.insert(out, string.format(pick(DOOR), w.first))
				elseif cons < 40 and (h.cons_n or 0) >= 3 then
					h.affection = clamp(h.affection - 4, 0, 100)
				end
			elseif r == "trouble" then
				if (h.thrill_s or 0) > 0 then h.thrill_last = sim.sidx() end
				if sim.sidx() - (h.thrill_last or h.title_since or sim.sidx()) >= 2 then
					h.pull = math.max(0, (h.pull or 0) - 6)
					if chance(0.5) then table.insert(out, string.format(pick(BORED), w.first)) end
				end
			elseif r == "princess" then
				if (h.spoil_s or 0) == 0 and (h.dates or 0) >= 2 then
					h.affection = clamp(h.affection - 4, 0, 100)
					if chance(0.5) then table.insert(out, string.format(pick(NEGLECT), w.first)) end
				end
			elseif r == "queen" then
				if (h.spoil_s or 0) == 0 and (h.dates_season or 0) == 0 then
					h.affection = clamp(h.affection - 5, 0, 100)
					if chance(0.15) then
						h.pull = math.max(0, (h.pull or 0) - 10)
						table.insert(out, string.format(pick(ADMIRER), w.first))
					end
				end
			elseif r == "mommy" then
				if not h.treat and chance(0.25) then h.treat = true; table.insert(out, w.first .. " is taking you out next time. Mummy's treat.") end
			end
			-- what she's settled for, against what she shows
			local mm, o, i = M.mismatch(w, h)
			if i ~= h.inner_was then
				if h.inner_was and M.knows(h, "inner") then table.insert(out, w.first .. ": something has shifted in how she thinks about you. It's in her notes.") end
				h.inner_was = i
			end
			if mm == "hiding_less" and not (h.aligned and sim.sidx() <= h.aligned) then
				h.wedges = (h.wedges or 0) + 1
				if chance(0.35) then
					h.affection = clamp(h.affection - 3, 0, 100)
					sim.gain("stress", 2)
					table.insert(out, string.format(pick(WEDGE), w.first))
				end
				-- she keeps you while her family looks: sometimes the family finds someone
				if i == "backup" and chance(0.08) and not h.ask then
					h.why = "Her family found someone. She said yes to him."
					love.exit(h, sim.sidx() + rnd(4, 8))
					table.insert(out, w.first .. " is engaged. To someone her family found. You were the backup, and now you're not.")
					sim.log(w.first .. ": " .. h.why)
				end
			elseif mm == "hiding_more" and chance(0.2) and not h.ask then
				h.affection = clamp(h.affection + 3, 0, 100)
				h.pull = clamp((h.pull or 0) + 3, 0, 100)
			end
			h.spoil_s, h.thrill_s, h.cons_s = 0, 0, 0
		end
	end
	return out
end

------------------------------------------------------------------ talking about it (an evening)
function M.can_talk(id)
	local w, h = W.by_id[id], love.h(id)
	if not together(h) or not M.knows(h, "inner") then return false end
	if h.aligned and sim.sidx() <= h.aligned then return false end
	return M.mismatch(w, h) ~= nil
end
local TALK = {
	waiting = "\"I've been waiting for you to say it. Where this is going. I'll wait a little longer, now that I know you see it too.\"",
	backup = "\"My parents are looking. I didn't tell you because I didn't know what you'd say. Now I know what you'd say.\"",
	fwb = "\"I told myself I was fine with this. I'm not, entirely. But I'd rather have this than lie to you.\"",
	escape = "\"You're the only place I can breathe. Don't make it more than that. Don't make it less.\"",
	phase = "\"I like you. I don't know if I like you forever. Is that allowed?\"",
	fun = "\"This is fun. That's all I want it to be. Can it be that?\"",
	one = "\"I think about the rest of my life, and you're in it. Just so you know.\"",
	falling = "\"I said I wanted it light. I lied. I'm in deep, and it scares me.\"",
}
function M.talk_it_out(id)
	local w, h = W.by_id[id], love.h(id)
	sim.spend_evening(1)
	local mm, o, i = M.mismatch(w, h)
	h.aligned = sim.sidx() + 3
	h.aligned_out = (mm == "hiding_less") and (({ one = "forever", falling = "forever", waiting = "happy", backup = "happy", fwb = "happy" })[i] or "light") or "forever"
	h.wedges = 0
	M.learn(h, 10)
	if mm == "hiding_more" then
		h.affection = clamp(h.affection + 6, 0, 100); h.pull = clamp((h.pull or 0) + 4, 0, 100)
	else
		h.affection = clamp(h.affection + 3, 0, 100)
		h.fuse = math.max(0, (h.fuse or 0) - 15)
	end
	return true, TALK[i] or TALK.fun
end

------------------------------------------------------------------ before she commits: can she build on you?
function M.commit_check(w, h, what)
	if not (what == "exclusive" or what == "livein" or what == "propose") then return true end
	if w.status == "married" then return true end
	local mw = M.money_weight(w)
	-- going steady asks little; moving in more; marriage the most
	local need = (what == "exclusive" and (mw >= 0.75 and 10 + 30 * mw or 0)) or (what == "livein" and 8 + 28 * mw) or (8 + 36 * mw)
	if h.affection >= 90 then need = need * 0.65 end          -- deeply in love, she'll overlook a lot
	if (h.prov or 50) < need and mw >= 0.3 then
		return false, pick({ "\"I care about you. But I have to think about what life with you would look like. Not yet.\"", "\"My father asked me what you earn. I didn't know what to say. Give it time.\"" })
	end
	if (h.cons or 60) < 35 and (h.cons_n or 0) >= 3 then
		return false, "\"You disappear for weeks when I need you. I can't build anything on that. Not yet.\""
	end
	return true
end
-- the fuse: flaky burns it faster, a dependable provider slower, and jaan is patient
function M.fuse_mult(w, h)
	local m = 1
	if (h.cons or 60) < 40 and (h.cons_n or 0) >= 3 then m = m * 1.3 end
	if (h.cons or 60) >= 75 and (h.prov or 50) >= 55 then m = m * 0.8 end
	if love.role(w, h) == "jaan" then m = m * 0.7 end
	return m
end

------------------------------------------------------------------ the dynamic shows up in nights, gifts and dates
local RISKY = { risky = true, marital = true, parents = true }
function M.night(w, h, loc)
	local r = love.role(w, h)
	if RISKY[loc] then h.thrill_s = (h.thrill_s or 0) + 1 end
	if r == "trouble" and RISKY[loc] then h.pull = clamp((h.pull or 0) + 3, 0, 100); h.affection = clamp(h.affection + 2, 0, 100) end
	if r == "queen" and loc == "hotel" then h.affection = clamp(h.affection + 3, 0, 100); h.spoil_s = (h.spoil_s or 0) + 1 end
	if r == "princess" and loc == "hotel" then h.spoil_s = (h.spoil_s or 0) + 1 end
	if r == "jaan" then h.affection = clamp(h.affection - 1, 0, 100) end
	M.learn(h, 1)
end
function M.gift(w, h, d)
	h.spoil_s = (h.spoil_s or 0) + 1
	local r = love.role(w, h)
	if r == "princess" then return math.floor(d * 1.5 + 0.5) end
	if r == "queen" then return d + 2 end
	return d
end
function M.date(w, h, venue)
	local r = love.role(w, h)
	if venue == "getaway" then h.spoil_s = (h.spoil_s or 0) + 1 end
	if r == "jaan" then h.affection = clamp(h.affection + 2, 0, 100) end
	M.learn(h, 5)
end
function M.talk(w, h)
	if love.role(w, h) == "jaan" then h.affection = clamp(h.affection + 2, 0, 100) end
	M.learn(h, 12)
end

return M
