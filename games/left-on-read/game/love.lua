-- Dating: the app, matches, chats, dates, relationships, her notes and photos.
local sim = require("game.sim")
local D = require("game.data")
local W = require("game.women")
local P = require("game.prompts")
local L = require("game.lines")
local M = {}

local clamp, rnd, chance, pick = sim.clamp, sim.rnd, sim.chance, sim.pick
local function st() return sim.state() end
function M.h(id) return st().her[id] end
function M.w(id) return W.by_id[id] end

M.STAGE_NAME = { pool = "On the app", matched = "Matched", dating = "Dating", exclusive = "Exclusive", gone = "Gone" }

------------------------------------------------------------------ her age, groups
function M.age(w) return w.age + (st().year - st().start_year) end
function M.adult_photos_ok(w) return not st().janta and w.group ~= "A" end
function M.visible(w)
	if st().janta and w.status == "married" then return false end
	return true
end

------------------------------------------------------------------ setting up the 50 at the start
local READY = { 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 6, 6, 7, 8 }   -- dates until she's ready; independent of her type

local function make_profile(w, used)
	local truth, shown = w.traits, w.shows or w.traits
	local want = { shown, shown, truth }
	if not w.shows then want = { truth, truth, truth } end
	local qs = {}
	for i = 1, #P.list do qs[i] = i end
	sim.shuffle(qs)
	local out, k = {}, 1
	for _, qi in ipairs(qs) do
		if k > 3 then break end
		local tags = want[k]
		local cands = {}
		for ai, a in ipairs(P.list[qi].a) do
			if P.has(a, tags) and not used[qi .. ":" .. ai] then table.insert(cands, ai) end
		end
		if #cands > 0 then
			local ai = pick(cands)
			used[qi .. ":" .. ai] = true
			table.insert(out, { q = qi, a = ai })
			k = k + 1
		end
	end
	-- the honest answer is the third; mix the order so it isn't always last
	sim.shuffle(out)
	return out
end

local BOLDISH = { BOLD = true, SEDUCTIVE = true, WILD = true }
local function public_photos(w)
	local shown = w.shows or w.traits
	local bold = 0
	for _, t in ipairs(shown) do if BOLDISH[t] then bold = bold + 1 end end
	if bold >= 2 then return { "b1", "b3", "n1" }
	elseif bold == 1 then return { "n1", "b1", "n2" } end
	return { "n1", "n2", "n3" }
end

function M.init_women(s)
	s.her = {}
	local used = {}
	for _, w in ipairs(W.list) do
		local bar = 57 + rnd(-8, 8)
		if W.has(w, "SEDUCTIVE") then bar = bar + 5 end
		if W.has(w, "DRIVEN") then bar = bar + 4 end
		if w.sugar then bar = bar + 6 end
		if w.status == "married" then bar = bar - 4 end
		local lo, hi = w.age - 5, w.age + 8
		if w.group == "A" then lo = 18 end
		if w.group == "E" and chance(0.5) then lo = w.age - 14 end        -- some like younger men
		if w.sugar then lo, hi = w.age + 4, w.age + 30 end
		s.her[w.id] = {
			stage = "pool", interest = 0, affection = 0, exch = 0, dates = 0, good = 0, dates_season = 0,
			ready_after = pick(READY), intimate = false, msgs = {}, notes = {}, ev = {}, unlocked = {},
			bar = bar, lo = lo, hi = hi, chem = rnd(-6, 6), back = 0,
			profile = { prompts = make_profile(w, used), photos = public_photos(w) },
		}
	end
	s.swipes = D.SWIPES + (s.player.ambition == "live" and 2 or 0)
	s.deck = {}
	M.build_deck(s)
end

------------------------------------------------------------------ how much she's drawn to you (hidden)
local BASE_W = { looks = 0.22, charisma = 0.18, intel = 0.10, career = 0.14, health = 0.10, rep = 0.08, fame = 0.05, edu = 0.06, money = 0.07 }
local TRAIT_W = {
	SEDUCTIVE = { looks = 0.10, charisma = 0.05 }, NERDY = { intel = 0.12, edu = 0.06 }, DRIVEN = { career = 0.12, money = 0.04 },
	HOMELY = { rep = 0.10 }, WILD = { fame = 0.08, charisma = 0.04 }, BOLD = { charisma = 0.08 }, WITTY = { charisma = 0.08 },
	SWEET = { rep = 0.06 }, SHY = { rep = 0.04 },
}
function M.parts()
	local p = st().player
	local s = p.stats
	local money = clamp((math.log10(math.max(1, p.money) / 100000) + 0.3) * 40, 0, 100)
	return { looks = s.looks, charisma = s.charisma, intel = s.intel, career = p.rung * 10, health = s.health, rep = s.rep,
		fame = s.fame, edu = clamp(p.edu, 0, 100), money = money }
end
-- your overall pull, as she weighs it (0-100)
function M.score(w)
	local wts = {}
	for k, v in pairs(BASE_W) do wts[k] = v end
	for _, t in ipairs(w.traits) do for k, v in pairs(TRAIT_W[t] or {}) do wts[k] = wts[k] + v end end
	if w.sugar then wts.money = wts.money + 0.25; wts.career = wts.career + 0.1 end
	local parts = M.parts()
	local sum, tw = 0, 0
	for k, v in pairs(wts) do sum = sum + parts[k] * v; tw = tw + v end
	return sum / tw
end

local SERIOUS = { long = true, marriage = true, seen = true, leaving = true }
local LIGHT = { casual = true, fwb = true, sugar = true, discreet = true }
local function look_fit(mine, hers)
	if mine == hers then return 6 end
	if (SERIOUS[mine] and LIGHT[hers]) or (LIGHT[mine] and SERIOUS[hers]) then return -8 end
	if (SERIOUS[mine] and SERIOUS[hers]) or (LIGHT[mine] and LIGHT[hers]) then return 3 end
	return 0
end
local MY_LOOK = { "casual", "long", "marriage", "friends", "fwb", "unsure" }

local TALL = { BOLD = 1.0, SEDUCTIVE = 1.2, WILD = 0.6, DRIVEN = 0.8, HOMELY = 0.8, SWEET = 0.5, SHY = 0.5, WITTY = 0.4, NERDY = 0.3 }
function M.height_pull(w)
	local diff = (st().player.height or 69) - w.height
	local k = (TALL[w.traits[1]] + TALL[w.traits[2]]) / 2
	if w.sugar then k = k * 0.4 end
	return k * clamp(diff - 2, -8, 6) * 1.2
end

function M.attraction(w)
	local h = M.h(w.id)
	local p = st().player
	local score = M.score(w)
	local a = score - h.bar + h.chem
	-- your photos
	for _, ph in ipairs(p.photos or {}) do
		local d = D.PHOTO[ph]
		if d then
			for _, t in ipairs(w.traits) do a = a + (d.taste[t] or 0) end
			if d.sugar and w.sugar then a = a + 4 end
		end
	end
	-- your prompts
	local hits = 0
	for _, pr in ipairs(p.prompts or {}) do
		local ans = P.list[pr.q].a[pr.a]
		if P.has(ans, w.traits) then hits = hits + 1 end
	end
	a = a + math.min(9, hits * 3)
	-- your interests
	for _, hid in ipairs(p.hobbies or {}) do
		local hb = D.HOBBY[hid]
		for _, t in ipairs(w.traits) do a = a + (hb.taste[t] or 0) * 0.8 end
	end
	if p.ambition == "settle" then
		if W.has(w, "HOMELY") then a = a + 4 end
		if W.has(w, "SWEET") then a = a + 2 end
	end
	-- height: most women want a man taller than them; some care much more than others
	a = a + M.height_pull(w)
	-- what you say you want against what she shows
	a = a + look_fit(MY_LOOK[p.looking] or "unsure", w.says)
	-- age
	local age = p.age
	if age < h.lo then a = a - 12 - (h.lo - age) * 4 end
	if age > h.hi then a = a - 12 - (age - h.hi) * 4 end
	if w.sugar and age >= M.age(w) + 8 and p.money > 1500000 then a = a + 10 end
	-- too much for her: she wants something lasting and thinks you'll never settle
	local over = score - h.bar
	if over > 25 and SERIOUS[w.wants] and not (W.has(w, "BOLD") or W.has(w, "SEDUCTIVE")) then
		a = a - (over - 25) * 1.1
	end
	-- stress shows
	if p.stress >= 70 then a = a - 4 end
	return a
end

------------------------------------------------------------------ the app
function M.build_deck(s)
	s = s or st()
	local p = s.player
	local sid = sim.sidx and (s.year - s.start_year) * 6 + s.season or 0
	local cands = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		local age = w.age + (s.year - s.start_year)
		if h.stage == "pool" and (h.back or 0) <= sid and M.visible(w)
			and age >= p.fmin and age <= p.fmax and (p.married_ok or w.status ~= "married") then
			table.insert(cands, w.id)
		end
	end
	sim.shuffle(cands)
	s.deck = {}
	for i = 1, math.min(#cands, 12) do s.deck[i] = cands[i] end
end
function M.top() return st().deck[1] end

-- swipe right (true) or left (false) on the top card
function M.swipe(right)
	local s = st()
	local id = table.remove(s.deck, 1)
	if not id then return end
	s.swipes = s.swipes - 1
	local h = s.her[id]
	local sid = sim.sidx()
	h.back = sid + rnd(2, 3)            -- she's back in the pool in 2-3 seasons
	if not right then return end
	local w = W.by_id[id]
	local a = M.attraction(w)
	local pr = 1 / (1 + math.exp(-a / 7))
	if chance(pr) then
		h.stage = "matched"
		h.interest = clamp(45 + a * 0.6, 22, 75)
		h.matched_tick = s.tick
		h.msgs = {}
		-- does she say hi first?
		if (W.has(w, "BOLD") or W.has(w, "SEDUCTIVE") or W.has(w, "WILD")) and chance(0.6) then
			h.turn = "her"
			h.due = s.tick + rnd(0, 2)
			h.next = { kind = "hook", topic = "open" }
		else
			h.turn = "me"
			h.hook = nil
		end
		h.matched_shown = false
		table.insert(s.pending_matches, id)
	end
end

-- matches land after the swipe session (a little later, as on real apps)
function M.take_matches()
	local s = st()
	local out = s.pending_matches
	s.pending_matches = {}
	return out
end

------------------------------------------------------------------ chat
local function fill(text, w)
	local p = st().player
	local h = M.h(w.id)
	local pr = h.profile.prompts[1]
	local q = pr and P.list[pr.q].q or ""
	local a = pr and P.list[pr.q].a[pr.a][1] or ""
	q = q:gsub("…", "")
	text = text:gsub("{job}", w.work:lower()):gsub("{place}", w.place):gsub("{travel}", w.travel):gsub("{food}", w.food)
		:gsub("{me}", p.first):gsub("{myjob}", sim.title():lower()):gsub("{q}", q):gsub("{a}", a)
	return text
end
M.fill = fill

local function say(h, from, text) table.insert(h.msgs, { f = from, t = text }) while #h.msgs > 40 do table.remove(h.msgs, 1) end end

local function hook_for(w, topic)
	local opts = {}
	for _, hk in ipairs(L.HOOK[topic]) do
		if not hk[2] or W.has(w, hk[2]) then table.insert(opts, hk[1]) end
	end
	-- her own voice first, if she has a line for it
	local own = {}
	for _, hk in ipairs(L.HOOK[topic]) do if hk[2] and W.has(w, hk[2]) then table.insert(own, hk[1]) end end
	if #own > 0 and chance(0.7) then return pick(own) end
	return pick(opts)
end

local function next_topic(h)
	local used = h.topics or {}
	local cands = {}
	for _, t in ipairs(L.TOPICS) do if not used[t] then table.insert(cands, t) end end
	if #cands == 0 then h.topics = {}; cands = L.TOPICS end
	local t = pick(cands)
	h.topics = h.topics or {}
	h.topics[t] = true
	return t
end

-- the five replies you can send to what she just said
function M.options(id)
	local w, h = W.by_id[id], M.h(id)
	local topic = h.hook and h.hook.topic or "open"
	local out = {}
	h.opt_cache = h.opt_cache or {}
	local key = (h.hook and h.hook.text or "open") .. "#" .. #h.msgs
	if h.opt_key ~= key then
		h.opt_key = key
		h.opt_cache = {}
		for _, tone in ipairs(L.TONES) do h.opt_cache[tone] = fill(pick(L.REPLY[topic][tone]), w) end
	end
	for _, tone in ipairs(L.TONES) do table.insert(out, { tone = tone, text = h.opt_cache[tone] }) end
	return out
end

function M.taste(w, tone)
	local v = 0
	for _, t in ipairs(w.traits) do v = v + L.TASTE[t][tone] end
	return v
end

local function strongest(w, tone, sign)
	local best, bv
	for _, t in ipairs(w.traits) do
		local v = L.TASTE[t][tone] * sign
		if not bv or v > bv then best, bv = t, v end
	end
	return best, bv
end

local function note(h, text)
	for _, n in ipairs(h.notes) do if n == text then return end end
	table.insert(h.notes, text)
end

-- can you ask her out now?
function M.can_ask(id)
	local h = M.h(id)
	return h.stage == "matched" and h.turn == "me" and h.exch >= 3 and not h.yes
end

-- you send a reply in a tone
function M.reply(id, tone)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if h.turn ~= "me" then return end
	local text = h.opt_cache and h.opt_cache[tone] or fill(pick(L.REPLY[(h.hook and h.hook.topic) or "open"][tone]), w)
	say(h, "me", text)
	local p = s.player
	local d = M.taste(w, tone) * 2 + (p.stats.charisma - 50) / 10 + rnd(-3, 3)
	if h.last_tone == tone then d = d - 3 end             -- the same note twice is boring
	if p.stress >= 70 then d = d - 2 end
	h.last_tone = tone
	h.interest = clamp(h.interest + d, 0, 100)
	h.exch = h.exch + 1
	-- your notes learn from big reactions
	if math.abs(d) >= 5 then
		local sign = d > 0 and 1 or -1
		local t = strongest(w, tone, sign)
		if t then
			h.ev[t] = (h.ev[t] or 0) + 1
			note(h, L.CLUE[t][sign > 0 and "pos" or "neg"])
		end
	end
	h.mood = d >= 4 and "pos" or (d <= -3 and "neg" or "neu")
	h.turn = "her"
	h.hook = nil
	h.due = s.tick + M.delay(w, h)
	h.next = { kind = "react" }
end

function M.ask_out(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	say(h, "me", pick(L.ASK_OUT))
	h.turn = "her"
	h.due = s.tick + M.delay(w, h)
	h.next = { kind = "answer" }
end

function M.delay(w, h)
	local i = h.interest
	local d = i > 65 and rnd(0, 1) or (i > 45 and rnd(1, 2) or rnd(2, 4))
	if W.has(w, "SEDUCTIVE") or (W.has(w, "BOLD") and chance(0.5)) then d = d + 1 end
	if h.busy then d = d + 2 end
	return d
end

-- her side of the conversation, once a reply is due
local function deliver(w, h)
	local s = st()
	local nx = h.next or {}
	h.next = nil
	-- ghosting: too little interest, or she met someone else
	if nx.kind ~= "hook" and (h.interest < 25 or chance(0.04 * (1 - h.interest / 100) * (s.chaos or 2) / 2)) then
		h.ghost = true
		h.turn = "none"
		if chance(0.3) then h.comeback = s.tick + rnd(6, 16) end
		return
	end
	if nx.kind == "hook" then
		local text = fill(hook_for(w, nx.topic), w)
		say(h, "her", text)
		h.hook = { topic = nx.topic, text = text }
		h.turn = "me"
		h.waiting_since = s.tick
		M.notify(w, text)
		return
	end
	if nx.kind == "answer" then
		if h.interest + rnd(-10, 10) >= 52 then
			say(h, "her", pick(L.YES))
			h.yes = true
			h.turn = "me"
			h.hook = { topic = "weekend", text = "" }
			M.notify(w, "She said yes! Plan a date.")
			sim.toast(w.first .. " said yes to a date!", "love")
		else
			say(h, "her", pick(L.NO))
			h.interest = clamp(h.interest - 4, 0, 100)
			local t = next_topic(h)
			local text = fill(hook_for(w, t), w)
			say(h, "her", text)
			h.hook = { topic = t, text = text }
			h.turn = "me"
			h.waiting_since = s.tick
			M.notify(w, "Not yet, she says.")
		end
		return
	end
	-- a reaction to what you said, then something new
	local voice = w.traits[1]
	say(h, "her", pick(L.REACT[h.mood or "neu"][voice]))
	-- what she wants slips out sometimes
	if not h.want_known and h.exch >= 2 and h.interest > 45 and chance(0.35) then
		h.want_known = true
		note(h, L.WANT_SLIP[w.wants])
	end
	-- she asks you out
	if not h.yes and h.exch >= 4 and h.interest >= 65 and (W.has(w, "BOLD") or W.has(w, "SEDUCTIVE") or W.has(w, "DRIVEN") or W.has(w, "WILD")) and chance(0.5) then
		say(h, "her", pick(L.SHE_ASKS))
		h.yes = true
		h.turn = "me"
		h.hook = { topic = "weekend", text = "" }
		M.notify(w, "She wants to meet!")
		sim.toast(w.first .. " asked you out!", "love")
		return
	end
	local t = next_topic(h)
	local text = fill(hook_for(w, t), w)
	say(h, "her", text)
	h.hook = { topic = t, text = text }
	h.turn = "me"
	h.waiting_since = s.tick
	M.notify(w, text)
end

-- if her reply is already due (she's keen), it lands right away
function M.pump(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if h.turn == "her" and h.due and s.tick >= h.due then deliver(w, h) end
end

function M.notify(w, text)
	local s = st()
	table.insert(s.feed, 1, { id = w.id, t = text, tick = s.tick })
	while #s.feed > 30 do table.remove(s.feed) end
	s.unread = (s.unread or 0) + 1
	M.h(w.id).unread = true
end

-- every slot: replies land, chats go cold, ghosts come back
function M.tick(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage == "matched" or h.stage == "dating" or h.stage == "exclusive" then
			if h.turn == "her" and h.due and s.tick >= h.due then deliver(w, h) end
			if h.stage == "matched" and h.turn == "me" and h.waiting_since and s.tick - h.waiting_since >= 10 and not h.cold_warned then
				h.cold_warned = true
				h.interest = clamp(h.interest - 15, 0, 100)
				if h.interest < 30 then
					M.unmatch(w, "She unmatched you. You took too long to reply.")
				end
			end
			if h.ghost and h.comeback and s.tick >= h.comeback then
				h.ghost, h.comeback = false, nil
				h.interest = 40
				say(h, "her", pick(L.GHOST_BACK))
				h.turn = "me"
				h.hook = { topic = "you", text = "" }
				h.waiting_since = s.tick
				h.cold_warned = false
				M.notify(w, "She's back.")
			end
		end
	end
end

function M.unmatch(w, why)
	local h = M.h(w.id)
	h.stage = "gone"
	h.why = why
	h.back = sim.sidx() + rnd(3, 6)
	M.notify(w, why)
	sim.log(w.first .. ": " .. why)
end

------------------------------------------------------------------ dates
function M.can_date(id)
	local h = M.h(id)
	if not h then return false end
	if h.stage == "matched" then return h.yes == true end
	return h.stage == "dating" or h.stage == "exclusive"
end

function M.venue_taste(w, vid)
	local v = 0
	for _, t in ipairs(w.traits) do v = v + (L.VENUE_TASTE[t][vid] or 0) end
	return v
end

-- start a date: pay, spend the slots, pick three moments
function M.start_date(id, vid)
	local s, w, h = st(), W.by_id[id], M.h(id)
	local v
	for _, x in ipairs(L.VENUES) do if x.id == vid then v = x end end
	local p = s.player
	if p.money < v.cost then return nil, "You can't afford that." end
	if not sim.can_act(v.slots) then return nil, "Not enough time left this season." end
	p.money = p.money - v.cost
	local beats = {}
	local idx = {}
	for i = 1, #L.BEATS - 1 do idx[i] = i end
	sim.shuffle(idx)
	beats = { idx[1], idx[2], #L.BEATS }      -- two moments, then the doorstep
	return { id = id, venue = v, beats = beats, step = 1, score = M.venue_taste(w, vid) * 1.2, picks = {} }
end

function M.date_pick(date, tone)
	local w = W.by_id[date.id]
	local d = M.taste(w, tone) * 0.9 + rnd(-2, 2)
	date.score = date.score + d
	table.insert(date.picks, { tone = tone, d = d })
	date.step = date.step + 1
	return d
end

-- the date is over: work out how it went
function M.finish_date(date)
	local s, w, h = st(), W.by_id[date.id], M.h(date.id)
	local p = s.player
	local sc = date.score + (p.stats.looks - 50) / 8 + (p.stats.charisma - 50) / 8 + (h.interest - 50) / 15 + rnd(-5, 5)
	if p.stress >= 70 then sc = sc - 4 end
	local res = sc >= 14 and "great" or (sc >= 7 and "good" or (sc >= 1 and "meh" or "bad"))
	local aff = ({ great = 18, good = 10, meh = 2, bad = -12 })[res]
	if aff > 0 and p.ambition == "one" then aff = aff * 1.2 end
	h.affection = clamp(h.affection + aff, 0, 100)
	h.interest = clamp(h.interest + aff * 0.6, 0, 100)
	sim.gain("stress", ({ great = -8, good = -5, meh = 0, bad = 4 })[res])
	h.dates = h.dates + 1
	h.dates_season = (h.dates_season or 0) + 1
	-- her venue: your notes learn what she thought of it
	local vt = M.venue_taste(w, date.venue.id)
	h.venues = h.venues or {}
	h.venues[date.venue.id] = vt >= 3 and "loved" or (vt <= -2 and "hated" or "fine")
	local out = { res = res, text = pick(L.DATE_RESULT[res]) }
	if res == "great" or res == "good" then
		h.good = h.good + 1
		h.bad_run = 0
		if not h.unlocked.l1 then h.unlocked.l1 = true; out.unlock = "l1" end
	else
		h.bad_run = (h.bad_run or 0) + 1
	end
	if h.stage == "matched" then
		h.stage = "dating"
		sim.log("Started dating " .. w.first .. ".")
	end
	h.yes = false
	-- intimacy: her own clock, not her type
	if not h.intimate and h.dates >= h.ready_after and (res == "great" or res == "good") and h.affection >= 45 then
		if s.janta then
			out.night = "A long goodnight kiss at her door."
		else
			h.intimate = true
			out.night = pick(L.NIGHT)
			sim.gain("stress", -15)
			if not h.unlocked.l2 then h.unlocked.l2 = true; out.unlock2 = "l2" end
		end
	end
	if h.good >= 4 and not h.unlocked.l3 then h.unlocked.l3 = true; out.unlock3 = "l3" end
	-- two bad dates in a row and she's done
	if h.bad_run >= 2 then
		h.stage = "gone"
		h.why = "After two bad dates, she called it off."
		h.back = sim.sidx() + rnd(4, 8)
		out.ended = h.why
		sim.log(w.first .. ": " .. h.why)
	else
		-- she texts after
		h.turn = "her"
		h.due = s.tick + 1
		h.mood = (res == "great" or res == "good") and "pos" or "neu"
		h.next = { kind = "react" }
	end
	sim.spend(date.venue.slots)
	return out
end

------------------------------------------------------------------ exclusive
function M.can_ask_exclusive(id)
	local h = M.h(id)
	return h.stage == "dating" and h.affection >= 65 and h.dates >= 3
end
function M.ask_exclusive(id)
	local w, h = W.by_id[id], M.h(id)
	local ok
	if w.wants == "discreet" then ok = false
	elseif w.wants == "casual" or w.wants == "fwb" or w.wants == "sugar" then ok = h.affection >= 92 and chance(0.3)
	elseif w.wants == "friends" or w.wants == "unsure" then ok = h.affection + rnd(-15, 10) >= 72
	else ok = h.affection + rnd(-10, 10) >= 66 end
	if ok then
		h.stage = "exclusive"
		h.unlocked.l4 = true
		sim.log("You and " .. w.first .. " are exclusive.")
		sim.gain("stress", -5)
		return true, "Yes. Just us."
	end
	h.affection = clamp(h.affection - 5, 0, 100)
	if w.wants == "discreet" then return false, "I'm married. You knew that. Let's not make it complicated." end
	if LIGHT[w.wants] then return false, "I like what we have. Let's not put a label on it." end
	return false, "I'm not ready for that yet."
end

------------------------------------------------------------------ the season turns
function M.season_end(s)
	local out = {}
	local n = 0
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage == "dating" or h.stage == "exclusive" then
			n = n + 1
			local need = h.stage == "exclusive" and 2 or 1
			local miss = need - (h.dates_season or 0)
			if miss > 0 then
				h.affection = clamp(h.affection - 12 * miss, 0, 100)
				if h.affection < 20 then
					h.stage = "gone"
					h.why = "You were never around. She ended it."
					h.back = sim.sidx() + rnd(4, 8)
					table.insert(out, w.first .. " ended it. You were never around.")
					sim.log(w.first .. ": " .. h.why)
					M.notify(w, h.why)
				else
					table.insert(out, w.first .. " missed you this season.")
					M.notify(w, "You've been busy, huh?")
				end
			end
			h.dates_season = 0
		end
	end
	if n > 2 then
		sim.gain("stress", (n - 2) * 3)
		table.insert(out, "Juggling " .. n .. " women is tiring.")
	end
	for _, line in ipairs(M.caught(s)) do table.insert(out, line) end
	return out
end

-- seeing others while she thinks you're hers: each season there's a chance she finds out
function M.caught(s)
	local out = {}
	local seeing = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage == "dating" or h.stage == "exclusive" then table.insert(seeing, w) end
	end
	if #seeing < 2 then return out end
	local chaos = ({ 0.6, 1, 1.5 })[s.chaos or 2]
	for _, w in ipairs(seeing) do
		local h = s.her[w.id]
		if h.stage == "exclusive" and h.stage ~= "gone" and chance(math.min(0.6, 0.12 * (#seeing - 1) * chaos)) then
			-- what she does depends on who she is, how deep she's in, and luck
			local r = math.random()
			if h.affection >= 85 and r < 0.35 then
				h.affection = h.affection - 20
				table.insert(out, w.first .. " found out about the others. She's hurt, but she's staying.")
				M.notify(w, "I know about the others. I'm not going anywhere. Yet.")
			elseif (W.has(w, "BOLD") or W.has(w, "WILD")) and r < 0.6 then
				h.stage = "gone"; h.why = "She caught you cheating and called you out online."
				h.back = sim.sidx() + 12
				sim.gain("rep", -12); sim.gain("fame", 2)
				table.insert(out, w.first .. " caught you cheating and posted about it. Your reputation took a hit.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			elseif r < 0.75 then
				h.stage = "gone"; h.why = "She caught you cheating and told the others."
				h.back = sim.sidx() + 12
				for _, o in ipairs(seeing) do
					if o ~= w then local ho = s.her[o.id]; ho.affection = clamp(ho.affection - 30, 0, 100) end
				end
				table.insert(out, w.first .. " caught you cheating and messaged the other women you're seeing.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			else
				h.stage = "gone"; h.why = "She found out about the others and left without a word."
				h.back = sim.sidx() + 12
				table.insert(out, w.first .. " found out about the others and quietly left.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			end
			sim.gain("stress", 10)
			break
		end
	end
	return out
end

-- a new season: the app refills, her life moves on
function M.season_start(s)
	s.swipes = D.SWIPES + (s.player.ambition == "live" and 2 or 0)
	local chaos = ({ 0.6, 1, 1.5 })[s.chaos or 2]
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		h.busy = false
		if h.stage == "matched" or h.stage == "dating" then
			if chance(0.15 * chaos) then
				h.busy = true
				if h.stage == "dating" then M.notify(w, "Crazy month at work, sorry if I'm slow.") end
			end
			if h.stage == "matched" and h.interest < 40 and chance(0.08 * chaos) then
				M.unmatch(w, "She started seeing someone else and unmatched you.")
			elseif h.stage == "dating" and chance(0.02 * chaos) then
				h.stage = "gone"
				h.why = "She got a job in Bangalore and moved."
				h.back = sim.sidx() + 12
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			end
		elseif h.stage == "gone" and (h.back or 0) <= sim.sidx() then
			-- she's back on the app, a little changed
			h.stage = "pool"
			h.interest, h.affection, h.exch, h.dates, h.good = 0, 0, 0, 0, 0
			h.msgs, h.turn, h.hook, h.yes, h.ghost = {}, nil, nil, false, false
		elseif h.stage == "pool" and chance(0.04 * chaos) then
			h.back = sim.sidx() + rnd(2, 4)    -- took a break from the app
		end
	end
	M.build_deck(s)
end

------------------------------------------------------------------ what you know about her
-- traits you're sure of (2+ clues) or that seem likely (1 clue)
function M.read(id)
	local h = M.h(id)
	local out = {}
	for t, n in pairs(h.ev or {}) do table.insert(out, { t = t, n = n }) end
	table.sort(out, function(a, b) return a.n > b.n end)
	return out
end

-- her photos: slot code -> file id, and whether you can see it
M.PUBLIC = { "n1", "n2", "n3", "b1", "b2", "b3" }
M.LOCKED = { "l1", "l2", "l3", "l4" }
function M.photo_id(id, slot) return id .. "_" .. slot end
function M.can_see(id, slot)
	if slot:sub(1, 1) ~= "l" then return true end
	local w, h = W.by_id[id], M.h(id)
	if not h.unlocked[slot] then return false end
	if st().janta and w.group ~= "A" then return false end
	return true
end

function M.active()
	local out = {}
	for _, w in ipairs(W.list) do
		local h = st().her[w.id]
		if h.stage == "matched" or h.stage == "dating" or h.stage == "exclusive" then table.insert(out, w) end
	end
	-- whoever's waiting on you first, then the newest message
	table.sort(out, function(a, b)
		local ha, hb = M.h(a.id), M.h(b.id)
		local wa, wb = (ha.turn == "me" and 1 or 0), (hb.turn == "me" and 1 or 0)
		if wa ~= wb then return wa > wb end
		return (ha.matched_tick or 0) > (hb.matched_tick or 0)
	end)
	return out
end

-- hook into the clock
sim.on_new = function(s) s.pending_matches = {}; M.init_women(s) end
sim.on_tick = function(s) M.tick(s) end
sim.on_season = function(s) return M.season_end(s) end
sim.on_new_season = function(s) M.season_start(s) end

return M
