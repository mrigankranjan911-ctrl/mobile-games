-- Dating: the app, matches, chats, dates, relationships, her notes and photos.
local sim = require("game.sim")
local D = require("game.data")
local W = require("game.women")
local P = require("game.prompts")
local L = require("game.lines")
local RG = require("game.regard")
local DS = require("game.dossier")
local WEB = require("game.web")
local LIFE = require("game.lifeev")
local SC = require("game.scenes")
local POWER = require("game.power")
require("game.startup")            -- (1.7) registers the company season with sim
local M = {}

local clamp, rnd, chance, pick = sim.clamp, sim.rnd, sim.chance, sim.pick
local function st() return sim.state() end
function M.h(id) return st().her[id] end
function M.w(id) return W.by_id[id] end

M.STAGE_NAME = { pool = "On the app", matched = "Matched", dating = "Dating", exclusive = "Exclusive", gone = "Gone" }
-- what the relationship is, once you're seeing each other
function M.rel(h) return h.rel or (h.stage == "exclusive" and "exclusive" or "dating") end
function M.stage_name(h)
	if h.stage == "dating" or h.stage == "exclusive" then return L.REL_NAME[M.rel(h)] end
	return M.STAGE_NAME[h.stage]
end
local NEED = { dating = 1, casual = 1, fwb = 1, exclusive = 2, livein = 1, engaged = 2, married = 1 }
local COMMITTED = { exclusive = true, livein = true, engaged = true, married = true }
M.COMMITTED = COMMITTED

------------------------------------------------------------------ her age, groups
local ARC_IDS = require("game.arcs")
local STYLE = require("game.style")
function M.age(w)
	local s = st()
	if ARC_IDS[w.id] then return w.age + (s.year - s.start_year) end
	local h = s.her and s.her[w.id]
	if h and h.met_year then return w.age + (s.year - h.met_year) end
	return w.age
end
function M.adult_photos_ok(w) return not st().janta end
function M.visible(w)
	if not W.has_photos(w) then return false end
	local h = st().her and st().her[w.id]
	if w.via and not w.app and not (h and h.on_app) then return false end      -- met off the app (rishta, work, friends): not in the deck
	if h and h.late and not h.on_app and not (h.arrive and h.arrive <= sim.sidx()) then return false end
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

local function public_photos() return { "p1", "p2", "p3" } end

M.READY = READY
M.make_profile = make_profile
function M.init_women(s)
	s.her = {}
	s.arc0 = sim.sidx()
	if M.restore_all then M.restore_all() end
	local used = {}
	for _, w in ipairs(W.list) do M.init_her(s, w, used) end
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
	local a = score - h.bar + h.chem + (sim.trait("photogenic") and 4 or 0)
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
	-- how you dress, drive and live (0.8.0): some women notice, some don't care at all
	a = a + STYLE.pull(w, h)
	-- height: most women want a man taller than them; some care much more than others
	a = a + M.height_pull(w)
	-- what you say you want against what she shows
	a = a + look_fit(MY_LOOK[p.looking] or "unsure", w.says)
	-- age
	local age = p.age
	if age < h.lo then
		local pen = 12 + (h.lo - age) * 4
		-- a sugar type forgives youth if the money or the fame is big enough (0.4.2)
		if w.sugar then
			local make_up = math.max(clamp((p.money - 2000000) / 5000000, 0, 1), clamp((STYLE.score() - 40) / 45, 0, 1)) * 20 + clamp((p.stats.fame - 40) / 40, 0, 1) * 8
			pen = math.max(0, pen - make_up)
		end
		a = a - pen
	end
	if age > h.hi then a = a - 12 - (age - h.hi) * 4 end
	if w.sugar and p.money > 1500000 then
		if age >= M.age(w) + 8 then a = a + 10
		elseif p.money > 5000000 or STYLE.score() >= 70 then a = a + 5 end      -- young, but loaded (or looks it)
	end
	-- too much for her: she wants something lasting and thinks you'll never settle
	local over = score - h.bar
	if over > 25 and SERIOUS[w.wants] and not (W.has(w, "BOLD") or W.has(w, "SEDUCTIVE")) then
		a = a - (over - 25) * 1.1
	end
	-- stress shows
	if p.stress >= 70 then a = a - 4 end
	-- (1.8) what her people have told her about you
	a = a + WEB.attraction(h)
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
			and age >= p.fmin and age <= p.fmax and M.filter_ok(w) then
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
	if s.app_paused then return end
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
		h.met_year = h.met_year or s.year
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

local function say(h, from, text)
	table.insert(h.msgs, { f = from, t = text })
	while #h.msgs > 40 do table.remove(h.msgs, 1) end
	if from == "her" then h.last_her_tick = st().tick end
end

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
	h.topics = h.topics or {}
	local tier = h.exch < 3 and 1 or (h.exch < 7 and 2 or 3)
	for t = tier, 1, -1 do
		local cands = {}
		for _, tp in ipairs(L.TOPIC_TIERS[t]) do if not h.topics[tp] then table.insert(cands, tp) end end
		if #cands > 0 then
			local tp = pick(cands)
			h.topics[tp] = true
			return tp
		end
	end
	h.topics = {}
	local tp = pick(L.TOPIC_TIERS[tier])
	h.topics[tp] = true
	return tp
end

-- a new subject, said the way people actually change the subject
local function bridged(topic, text)
	local b = L.BRIDGE[topic]
	if b and chance(0.7) then return pick(b) .. " " .. text end
	return text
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

------------------------------------------------------------------ the Johari window (1.0)
local J = require("game.johari")
M.J = J
local MO = require("game.moments")
M.MO = MO
-- what you know of her window
function M.jo(id) local h = M.h(id); return J.of(W.by_id[id]), J.known(h) end
local function trusts(h) return h.affection >= 60 or h.stage == "exclusive" or (h.stage == "dating" and (h.talks or 0) >= 3 and h.affection >= 45) end
M.trusts = trusts
-- returns a function that reshapes the reply's effect, and a line for her reaction
function M.johari_reply(w, h, tone)
	local j, k = J.of(w), J.known(h)
	if not k.open and h.exch >= 2 then k.open = true; note(h, "She comes across as " .. J.TONE_WORD[j.open] .. ". She knows it, too.") end
	-- her blind spot: it lands, as long as you don't lean on it
	if tone == j.blind then
		local fresh = not k.last_trig or h.exch - k.last_trig >= 3
		if not fresh then return nil end
		k.last_trig = h.exch
		if k.blind ~= true then
			k.blind = (k.blind or 0) + 1
			if k.blind >= 2 then
				k.blind = true
				note(h, "Her trigger: she lights up when you're " .. J.TONE_WORD[j.blind] .. ", though she'd never say that's her.")
			elseif k.blind == 1 then
				note(h, "Something you said got under her guard. She didn't expect to like it.")
			end
		end
		if h.stage ~= "pool" and h.stage ~= "matched" then h.affection = clamp(h.affection + 2, 0, 100); h.pull = clamp((h.pull or 0) + 1, 0, 100) end
		return function(d) return math.max(d, 4) + 9 end, "blind"
	end
	-- the side she guards
	if tone == j.hidden then
		if trusts(h) then
			if not k.hidden then
				k.hidden = true
				note(h, "She let you in. Under it all she's " .. J.TONE_WORD[j.hidden] .. ", and almost nobody gets to see it.")
			end
			if h.stage ~= "pool" and h.stage ~= "matched" then h.affection = clamp(h.affection + 3, 0, 100); h.pull = clamp((h.pull or 0) + 2, 0, 100) end
			return function(d) return math.max(d, 4) + 11 end, "hidden"
		end
		k.backfire = (k.backfire or 0) + 1
		if k.backfire == 1 then note(h, "You got too close to something there. She shut it down fast.") end
		return function(d) return math.min(d, 0) - 4 end, "guard"
	end
	return nil
end
-- what your notes say about a tone, shown on the chat options: "trigger" (green), "soft spot" (green), "too soon" (red)
function M.tone_tag(id, tone)
	local w, h = W.by_id[id], M.h(id)
	local j, k = J.of(w), J.known(h)
	if tone == j.blind and k.blind == true then
		local fresh = not k.last_trig or h.exch - k.last_trig >= 3
		return fresh and "her trigger" or "used it lately", fresh and "good" or "dim"
	end
	if tone == j.hidden and (k.hidden or (k.backfire or 0) > 0) then
		if trusts(h) then return "her soft spot", "good" end
		return "too soon", "warn"
	end
	return nil
end
------------------------------------------------------------------ her stories (1.0 slice 2)
local ST = require("game.stories")
M.ST = ST
-- the next story she'd tell; chat = only what she'd say in a message
function M.next_story(w, h, chat)
	local j, k = J.of(w), J.known(h)
	h.told = h.told or { open = 0, blind = 0, hidden = 0 }
	local order = {}
	if trusts(h) and not chat and h.told.hidden < h.told.blind then table.insert(order, "hidden") end
	if h.told.blind <= h.told.open then table.insert(order, "blind"); table.insert(order, "open")
	else table.insert(order, "open"); table.insert(order, "blind") end
	if trusts(h) and (chat or h.told.hidden >= h.told.blind) then table.insert(order, "hidden") end
	for _, q in ipairs(order) do
		if h.told[q] < ST.MAX[q] then
			local idx = ST.order(w, q, j[q], M.age(w))
			local i = idx[h.told[q] + 1]
			if i then return q, j[q], i end
		end
	end
	return nil
end
function M.tell_story(w, h, chat)
	local q, tone, i = M.next_story(w, h, chat)
	if not q then return nil end
	local k = J.known(h)
	h.told[q] = h.told[q] + 1
	h.tales = h.tales or {}
	local text = ST.fill(w, ST[q][tone][i][1])
	table.insert(h.tales, { q = q, tone = tone, t = text })
	if q == "hidden" and not k.hidden then
		k.hidden = true
		note(h, "She let you in. Under it all she's " .. J.TONE_WORD[tone] .. ", and almost nobody gets to see it.")
	end
	return text, q
end
-- piecing it together: after two stories about the people who got through to her, you can name what gets to her
function M.can_guess(id)
	local h = M.h(id)
	local k = J.known(h)
	local heard = (h.told and h.told.blind) or 0
	return k.blind ~= true and heard >= 2 and heard > (k.guessed_at or 0)
end
function M.guess(id, tone)
	local w, h = W.by_id[id], M.h(id)
	local j, k = J.of(w), J.known(h)
	if tone == j.blind then
		k.blind = true
		note(h, "Her trigger: she lights up when you're " .. J.TONE_WORD[j.blind] .. ", though she'd never say that's her.")
		return true, "That's it. Every story she's told you about someone who got through to her, they were " .. J.TONE_WORD[j.blind] .. " with her. She has no idea."
	end
	k.guessed_at = h.told.blind
	return false, "It doesn't fit. Listen for another story before you try again."
end

-- after a night: the part neither of you knew
function M.johari_night(w, h, bonus)
	local j, k = J.of(w), J.known(h)
	if k.drive then return nil end
	k.drive_n = (k.drive_n or 0) + 1 + (bonus or 0)
	if k.drive_n >= 2 or W.has(w, "WILD") or W.has(w, "BOLD") then
		k.drive = true
		local line = "Something neither of you knew: she wants " .. J.DRIVE_NAME[j.drive] .. "."
		note(h, line)
		return line
	end
	return nil
end

-- you send a reply in a tone
function M.reply(id, tone)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if h.turn ~= "me" then return end
	h.id = h.id or id
	if h.stage == "dating" or h.stage == "exclusive" then RG.answered(h, "msg"); RG.learn(h, 2) end
	local text = h.opt_cache and h.opt_cache[tone] or fill(pick(L.REPLY[(h.hook and h.hook.topic) or "open"][tone]), w)
	say(h, "me", text)
	h.last_topic = h.hook and h.hook.topic or "open"
	local p = s.player
	local d = M.taste(w, tone) * 2 + (p.stats.charisma - 50) / 10 + rnd(-3, 3) + (sim.trait("smooth") and 2 or 0)
	if h.last_tone == tone then d = d - 3 end             -- the same note twice is boring
	if p.stress >= 70 then d = d - 2 end
	local jd, jline = M.johari_reply(w, h, tone)
	if jd then d = jd(d) end
	h.last_tone = tone
	h.interest = clamp(h.interest + d, 0, 100)
	h.exch = h.exch + 1
	-- your notes learn from big reactions
	if math.abs(d) >= (sim.trait("intuitive") and 3 or 5) then
		local sign = d > 0 and 1 or -1
		local t = strongest(w, tone, sign)
		if t then
			h.ev[t] = (h.ev[t] or 0) + (sim.trait("intuitive") and 2 or 1)
			note(h, L.CLUE[t][sign > 0 and "pos" or "neg"])
		end
	end
	h.mood = d >= 4 and "pos" or (d <= -3 and "neg" or "neu")
	h.jo_react = jline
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
		if h.interest + rnd(-10, 10) >= (sim.trait("charmer") and 44 or 52) then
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
	local rt = L.REACT_TOPIC[h.last_topic or ""]
	local jr = h.jo_react and L.JO_REACT[h.jo_react]
	h.jo_react = nil
	say(h, "her", pick(jr or (rt and rt[h.mood or "neu"]) or L.REACT[h.mood or "neu"][voice]))
	-- what she wants slips out sometimes
	if not h.want_known and h.exch >= 2 and h.interest > 45 and chance(0.35) then
		h.want_known = true
		note(h, L.WANT_SLIP[w.wants])
	end
	-- she asks you out
	if not h.yes and h.exch >= 4 and h.interest >= (sim.trait("charmer") and 58 or 65) and (W.has(w, "BOLD") or W.has(w, "SEDUCTIVE") or W.has(w, "DRIVEN") or W.has(w, "WILD")) and chance(0.5) then
		say(h, "her", pick(L.SHE_ASKS))
		h.yes = true
		h.turn = "me"
		h.hook = { topic = "weekend", text = "" }
		M.notify(w, "She wants to meet!")
		sim.toast(w.first .. " asked you out!", "love")
		return
	end
	if h.exch >= 4 and h.interest >= 45 and chance(0.18) then
		local tale = M.tell_story(w, h, true)
		if tale then say(h, "her", tale) end
	elseif M.role(w, h) and chance(0.35) then
		local cl = M.voice(w, h, "call")
		if cl then say(h, "her", (cl:gsub('^"', ""):gsub('"$', ""))) end
	end
	local t = next_topic(h)
	local text = M.with_nick(h, fill(hook_for(w, t), w))
	say(h, "her", bridged(t, text))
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
	RG.tick(s)
	SC.tick(s)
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
	h.why = why
	M.exit(h, sim.sidx() + rnd(3, 6))
	M.notify(w, why)
	sim.log(w.first .. ": " .. why)
end

------------------------------------------------------------------ dates
-- the app filter (0.5.2): her status and what she says she's looking for
function M.filter_ok(w)
	local p = st().player
	p.fstatus = p.fstatus or { single = true, married = p.married_ok or false, divorced = true, separated = true }
	p.flook = p.flook or {}
	if p.fstatus[w.status] == false then return false end
	if p.flook[w.says] == false then return false end
	return true
end
-- how far she is, like any dating app shows; drifts a little each season
function M.km(id)
	local h = M.h(id)
	if not h.km then h.km = math.random(1, 24) end
	return h.km
end

function M.can_date(id)
	local h = M.h(id)
	if not h then return false end
	if h.stage == "matched" then return h.yes == true end
	return (h.stage == "dating" or h.stage == "exclusive") and not h.away
end

function M.venue_taste(w, vid)
	local v = 0
	for _, t in ipairs(w.traits) do v = v + (L.VENUE_TASTE[t][vid] or 0) end
	return v
end

-- start a date: pay, use an evening (two for a getaway), pick three moments
function M.start_date(id, vid)
	local s, w, h = st(), W.by_id[id], M.h(id)
	local tr = M.on_trip(h)
	if tr then return nil, "She's away: " .. tr.where .. "." end
	h.last_date_tick = s.tick or 0
	M.his_note("dates")
	local v
	for _, x in ipairs(L.VENUES) do if x.id == vid then v = x end end
	local p = s.player
	local cost = v.cost
	if h.treat then cost = 0; h.treat = nil end
	if p.money < cost then return nil, "You can't afford that." end
	p.money = p.money - cost
	DS.spend("dates", cost)
	local bonus = 0
	if h.want_venue == vid then bonus = 3 end         -- the place she asked for
	h.want_venue = nil
	-- four general moments (ones she's least seen first), one from the venue, then the goodbye
	h.seen_m = h.seen_m or {}
	local idx = {}
	for i = 1, #MO.GENERAL do idx[i] = i end
	sim.shuffle(idx)
	table.sort(idx, function(a, b) return (h.seen_m[MO.GENERAL[a][1]] or 0) < (h.seen_m[MO.GENERAL[b][1]] or 0) end)
	local beats = {}
	for i = 1, 4 do table.insert(beats, MO.GENERAL[idx[i]]) end
	local vm = MO.VENUE[vid]
	if vm then
		local a, b = vm[1], vm[2]
		table.insert(beats, (h.seen_m[a[1]] or 0) <= (h.seen_m[b[1]] or 0) and a or b)
	end
	table.insert(beats, MO.DOOR)
	for _, b in ipairs(beats) do h.seen_m[b[1]] = (h.seen_m[b[1]] or 0) + 1 end
	local vl = M.voice(w, h, "date", { at = vid })
	return { id = id, venue = v, beats = beats, step = 1, trig = 0, last = vl and { d = 0, text = vl } or nil, score = M.venue_taste(w, vid) * 1.2 + bonus + (sim.trait("romantic") and 2 or 0) + ((sim.trait("adventurer") and (vid == "drive" or vid == "picnic" or vid == "getaway")) and 2 or 0), picks = {} }
end

-- you pick option i of the current moment. Returns how it landed and her reaction.
function M.date_pick(date, i)
	local w, h = W.by_id[date.id], M.h(date.id)
	local beat = date.beats[date.step]
	local tone = beat[3][i][2]
	local j, k = J.of(w), J.known(h)
	local d = M.taste(w, tone) * 0.9 + rnd(-2, 2)
	local kind
	if tone == j.blind then
		date.trig = date.trig + 1
		if date.trig <= 2 then
			d = math.max(d, 1) + 4; kind = "blind"
			h.pull = clamp((h.pull or 0) + 1, 0, 100)
			if k.blind ~= true then
				k.blind = (k.blind or 0) + 1
				if k.blind >= 2 then
					k.blind = true
					note(h, "Her trigger: she lights up when you're " .. J.TONE_WORD[j.blind] .. ", though she'd never say that's her.")
				elseif k.blind == 1 then
					note(h, "Something you did got under her guard. She didn't expect to like it.")
				end
			end
		end
	elseif tone == j.hidden then
		if trusts(h) then
			d = math.max(d, 1) + 5; kind = "hidden"
			h.pull = clamp((h.pull or 0) + 2, 0, 100)
			if not k.hidden then k.hidden = true; note(h, "She let you in. Under it all she's " .. J.TONE_WORD[j.hidden] .. ", and almost nobody gets to see it.") end
		else
			d = math.min(d, 0) - 4; kind = "guard"
			k.backfire = (k.backfire or 0) + 1
		end
	end
	-- six moments now, so each counts for about half what one of three used to
	date.score = date.score + d * 0.42
	table.insert(date.picks, { tone = tone, d = d })
	-- memory: what she loved or hated, on this exact moment
	h.mem = h.mem or {}
	local key = beat[1] .. "#" .. i
	if d >= 4 then h.mem[key] = "loved" elseif d <= -3 then h.mem[key] = "hated" end
	date.step = date.step + 1
	local react = pick(MO.REACT[kind or (d >= 3 and "pos" or (d <= -2 and "neg" or "neu"))])
	date.last = { d = d, text = react }
	return d, react
end
-- the tag on a date option: what you know she thinks of it. Returns text, colour key
function M.option_tag(date, i)
	local w, h = W.by_id[date.id], M.h(date.id)
	local beat = date.beats[date.step]
	local tone = beat[3][i][2]
	local j, k = J.of(w), J.known(h)
	if tone == j.blind and k.blind == true then
		if date.trig >= 2 then return "trigger, used twice tonight", "dim" end
		return "her trigger: she loves this", "good"
	end
	if tone == j.hidden and (k.hidden or (k.backfire or 0) > 0) then
		if trusts(h) then return "her soft spot: she loves this", "good" end
		return "too soon: she hates this", "bad"
	end
	local m = h.mem and h.mem[beat[1] .. "#" .. i]
	if m == "loved" then return "she loved this last time", "good" end
	if m == "hated" then return "she hated this last time", "bad" end
	-- what your read of her types says
	for _, t in ipairs(w.traits) do
		if (h.ev[t] or 0) >= 2 then
			local v = L.TASTE[t][tone]
			if v >= 3 then return "her kind of thing", "good" end
			if v <= -3 then return "not her thing", "bad" end
		end
	end
	return nil
end

-- the date is over: work out how it went
function M.finish_date(date)
	local s, w, h = st(), W.by_id[date.id], M.h(date.id)
	local p = s.player
	local sc = date.score + LIFE.date_mod(h) + (p.stats.looks - 50) / 8 + (p.stats.charisma - 50) / 8 + (h.interest - 50) / 20 + rnd(-5, 5)
	if p.stress >= 70 then sc = sc - 4 end
	local res = sc >= 16 and "great" or (sc >= 8 and "good" or (sc >= 1 and "meh" or "bad"))
	local aff = ({ great = 18, good = 10, meh = 2, bad = -12 })[res]
	if aff > 0 and p.ambition == "one" then aff = aff * 1.2 end
	h.affection = clamp(h.affection + aff, 0, 100)
	h.interest = clamp(h.interest + aff * 0.6, 0, 100)
	sim.gain("stress", ({ great = -8, good = -5, meh = 0, bad = 4 })[res])
	h.dates = h.dates + 1
	h.dates_season = (h.dates_season or 0) + 1
	h.real_s = (h.real_s or 0) + 1
	-- her venue: your notes learn what she thought of it
	local vt = M.venue_taste(w, date.venue.id)
	h.venues = h.venues or {}
	h.venues[date.venue.id] = vt >= 3 and "loved" or (vt <= -2 and "hated" or "fine")
	RG.date(w, h, date.venue.id)
	local out = { res = res, text = pick(L.DATE_RESULT[res]) }
	if res == "great" or res == "good" then
		h.good = h.good + 1
		h.bad_run = 0
	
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

		end
	end

	-- two bad dates in a row and she's done
	if h.bad_run >= 2 then
		h.bad_run = 0
		if M.breakup(w, h, "After two bad dates, she called it off.", sim.sidx() + rnd(4, 8)) then out.ended = h.why
		else out.ended = "She's thinking of ending it. Talk to her: it's on her notes." end
	else
		-- she texts after
		h.turn = "her"
		h.due = s.tick + 1
		h.mood = (res == "great" or res == "good") and "pos" or "neu"
		h.next = { kind = "react" }
	end
	sim.spend_evening(date.venue.slots)
	return out
end

------------------------------------------------------------------ exclusive
function M.can_ask_exclusive(id)
	local h = M.h(id)
	return h.stage == "dating" and h.affection >= 65 and h.dates >= 3
end
function M.ask_exclusive(id)
	local w, h = W.by_id[id], M.h(id)
	if h.ask == "exclusive" then h.ask = nil end
	local ok
	if w.wants == "discreet" then ok = false
	elseif w.wants == "casual" or w.wants == "fwb" or w.wants == "sugar" then ok = h.affection >= 92 and chance(0.3)
	elseif w.wants == "friends" or w.wants == "unsure" then ok = h.affection + rnd(-15, 10) >= 72
	else ok = h.affection + rnd(-10, 10) >= 66 end
	if ok then
		h.stage = "exclusive"
		h.rel = "exclusive"
		h.named = true
		sim.log("You and " .. w.first .. " are exclusive.")
		sim.gain("stress", -5)
		return true, "Yes. Just us."
	end
	h.affection = clamp(h.affection - 5, 0, 100)
	if w.wants == "discreet" then return false, "I'm married. You knew that. Let's not make it complicated." end
	if LIGHT[w.wants] then return false, "I like what we have. Let's not put a label on it." end
	return false, "I'm not ready for that yet."
end

------------------------------------------------------------------ part 3: together
-- she's waiting on an answer from you
function M.waiting(id)
	local h = M.h(id)
	return h and (h.ask == "preg" or h.ask == "arc" or h.ask == "stay" or h.ask == "toy" or h.ask == "leave" or ((h.ask or h.inv) and M.together(id)))
end
function M.together(id)
	local h = M.h(id)
	return h and (h.stage == "dating" or h.stage == "exclusive") and not h.away and not M.on_trip(h)
end
------------------------------------------------------------------ her voice (1.2): the dynamic between you
local VO = require("game.voice")
M.VO = VO
M.RG = RG
RG.bind(M)
M.DS = DS
DS.bind(M)
M.WEB, M.LIFE = WEB, LIFE
WEB.bind(M); LIFE.bind(M)
M.SC = SC; SC.bind(M)
M.POWER = POWER; POWER.bind(M)
function M.role(w, h)
	if h.her_nick and VO.BY_NAME[h.her_nick] then return VO.BY_NAME[h.her_nick] end
	if h.adopt_role then return h.adopt_role end
	-- (1.6) a low-key friend with benefits is your yaar; a woman whose drive is to be adored, your queen
	if h.fwb_mode == "low" then return "yaar" end
	if h.title == "confidant" and M.rel(h) == "fwb" then return "yaar" end
	return (h.title and VO.BY_TITLE[h.title]) or nil
end
-- a line for the situation: "night" {raw, at}, "date" {at = venue}, "call". Places and venues override when they fit.
function M.voice(w, h, sit, o)
	o = o or {}
	local r = M.role(w, h)
	local R = r and VO.ROLES[r]
	if not R then return nil end
	local list
	if sit == "night" then
		if o.at and R.at and R.at[o.at] and chance(0.6) then list = R.at[o.at]
		else list = o.raw and R.night_raw or R.night_safe end
	elseif sit == "date" then
		if o.at and R.date_at and R.date_at[o.at] and chance(0.6) then list = R.date_at[o.at] else list = R.date end
	else list = R.call end
	-- not the same line twice in a row
	h.vlast = h.vlast or {}
	local fresh = {}
	for _, l in ipairs(list) do if not h.vlast[l] then table.insert(fresh, l) end end
	if #fresh == 0 then h.vlast = {}; fresh = list end
	local line = pick(fresh)
	h.vlast[line] = true
	return line
end

------------------------------------------------------------------ her experience, and how far she follows your lead (1.3)
local LV = require("game.lives")
local function hv(w, salt) local x = 17; local t = w.id .. (salt or ""); for i = 1, #t do x = (x * 31 + t:byte(i)) % 100003 end; return x end
function M.background(w) local b = LV.BG[w.id] or { 3, "Middle class" }; return b[1], b[2] end
function M.body_count(w)
	local n
	if w.status == "married" then n = 1                                  -- her husband
	elseif LV.BODY[w.id] then n = LV.BODY[w.id]; if w.age <= 25 then n = math.min(n, 2) end
	else
		local a, r = w.age, hv(w, "bc") % 100
		local loose = (W.has(w, "WILD") and 1 or 0) + (W.has(w, "SEDUCTIVE") and 1 or 0)
		local reserved = W.has(w, "SHY") or W.has(w, "HOMELY")
		if a <= 25 then n = r < 50 and 0 or (r < 85 and 1 or 2)
		elseif a <= 35 then n = r < 25 and 0 or (r < 55 and 1 or (r < 80 and 2 or (r < 93 and 3 or 4)))
		else n = r < 15 and 1 or (r < 45 and 2 or (r < 75 and 3 or 4)) end
		if loose > 0 and not reserved then n = n + loose end
		if reserved then n = math.max(0, n - 1) end
		if w.status == "divorced" or w.status == "separated" then n = math.max(1, n) end
		if a <= 25 then n = math.min(n, 2) end
	end
	return math.max(0, math.min(5, n))
end
-- how sure she is of what she likes. Not the same thing as experience.
function M.strength(w)
	if LV.STRENGTH[w.id] then return LV.STRENGTH[w.id] end
	local v = 5 + hv(w, "st") % 55
	if W.has(w, "SEDUCTIVE") then v = v + 10 end
	if W.has(w, "BOLD") then v = v + 8 end
	if W.has(w, "WILD") then v = v + 5 end
	if W.has(w, "SHY") then v = v - 8 end
	if W.has(w, "SWEET") then v = v - 4 end
	return math.max(5, math.min(95, v))
end
-- how far she'll follow your lead in bed and in love: little experience helps, a strong sense of herself
-- resists, and every woman has a quirk of her own
function M.mould(w)
	local bc = M.body_count(w)
	local v = (100 - M.strength(w)) * 0.65 + math.max(0, 5 - bc) * 1.2 + (hv(w, "mo") % 41) - 8
	if M.strength(w) >= 85 then v = math.min(v, 22) end      -- the very sure stay sure
	return math.max(5, math.min(95, math.floor(v + 0.5)))
end
function M.mould_word(w)
	local m = M.mould(w)
	return m >= 70 and "Follows your lead" or (m >= 45 and "Open to being led" or (m >= 25 and "Has her own ideas" or "Knows exactly what she likes"))
end
-- each night: your habits rub off on her, if she's the kind they rub off on
local function mould_night(w, h, protect, loc, extra)
	h.mo = h.mo or { place = {}, raw = 0, n = 0 }
	h.mo.n = h.mo.n + 1
	h.mo.place[loc] = (h.mo.place[loc] or 0) + 1
	if not protect then h.mo.raw = h.mo.raw + 1 end
	local m = M.mould(w) / 100
	local pull = (h.pull or 0) / 100
	local odds = m ^ 2 * (0.35 + 0.45 * pull)
	-- the place you keep bringing her to
	local best, bn = nil, 0
	for p, c in pairs(h.mo.place) do if c > bn then best, bn = p, c end end
	h.adopt_place = h.adopt_place or {}
	if best and bn >= 3 and not M.wants_place(w, best, h) and chance(odds) then
		h.adopt_place[best] = true
		local nm = (M.NI.BY[best] and M.NI.BY[best].name or best):lower()
		table.insert(extra, "Somewhere along the way, she started to crave it: " .. nm .. ". That was you.")
		note(h, "She's taken to " .. nm .. " with you.")
	elseif best and bn >= 3 and not M.wants_place(w, best, h) and M.strength(w) >= 70 and chance(0.25) then
		h.affection = clamp(h.affection - 2, 0, 100)
		table.insert(extra, "She knows what she likes. This isn't it, and she's starting to say so.")
	end
	-- going without
	if not h.adopt_raw and h.mo.raw >= 3 and not M.NI.WANTS[J.of(w).drive].raw and chance(odds) then
		h.adopt_raw = true
		table.insert(extra, "She used to insist on protection. Not with you, not anymore.")
		note(h, "She's stopped wanting protection with you.")
	end
	-- the dynamic you like: a little of it creeps in
	local fav = st().player.his and st().player.his.fav_role
	local cur = M.role(w, h)
	if fav and cur ~= fav and not h.adopt_role and not h.her_nick and (h.nights or 0) >= 4 and chance(odds * 0.6) then
		h.adopt_role = fav
		local say = { mommy = "she started calling herself mummy", princess = "she started calling you daddy", wifey = "she started playing your wife", trouble = "she started egging you on", baby = "she started wanting to be your baby", boss = "she started taking charge", jaan = "she started calling you jaan" }
		table.insert(extra, "Without either of you deciding it, " .. (say[fav] or "she started playing along") .. ".")
		note(h, "She's taken to your way of doing things: " .. (say[fav] or fav) .. ".")
	end
end
M.mould_night = mould_night

------------------------------------------------------------------ your own window (1.3): how you see yourself, how they see you
local SELF = {
	{ "The breeder husband", function(a) return a.raw_share * (a.role.wifey or 0) / math.max(1, a.nights) * 2 + (a.place.house or 0) / math.max(1, a.nights) * a.raw_share end },
	{ "Mummy's breeder", function(a) return a.raw_share * (a.role.mommy or 0) / math.max(1, a.nights) * 2.2 end },
	{ "Mummy's boy", function(a) return (1 - a.raw_share) * (a.role.mommy or 0) / math.max(1, a.nights) * 1.6 end },
	{ "The sugar daddy", function(a) return (a.role.princess or 0) / math.max(1, a.nights) * 1.5 + math.min(1, a.gifts / 500000) end },
	{ "The home-wrecker", function(a) return (a.place.marital or 0) / math.max(1, a.nights) * 2 end },
	{ "The thrill-seeker", function(a) return ((a.place.risky or 0) + (a.place.parents or 0)) / math.max(1, a.nights) * 1.8 end },
	{ "The family man", function(a) return (a.place.house or 0) / math.max(1, a.nights) * 1.2 + (a.women <= 1 and 0.4 or 0) end },
	{ "The romantic", function(a) local c = a.dates + a.talks; return c / math.max(1, c + a.nights) * 1.1 end },
	{ "The casanova", function(a) return math.min(1.6, a.women / 4) end },
	{ "The careful lover", function(a) return (1 - a.raw_share) * 0.7 end },
	{ "The power couple type", function(a) return (a.role.boss or 0) / math.max(1, a.nights) * 1.5 end },
	{ "The protector", function(a) return (a.role.baby or 0) / math.max(1, a.nights) * 1.5 end },
}
local SEEN = {
	hubby = "the husband they never had", rehearse = "husband material", audition = "husband material", indulge = "a boy to spoil",
	toy = "a boy to spoil", detour = "a beautiful mistake", mistake = "a beautiful mistake", person = "the one", harbour = "a safe place",
	first = "a first love", daddy = "a provider", equal = "an equal", weakness = "a weakness they can't quit", confidant = "someone to tell everything",
	spring = "a second chance", plusone = "arm candy", holder = "a placeholder",
}
local function his_agg() local p = st().player; p.his = p.his or {}; local a = p.his.agg; if not a then a = { nights = 0, raw = 0, place = {}, role = {}, dates = 0, talks = 0, gifts = 0, w = {} }; p.his.agg = a end; return a end
function M.his_night(w, h, protect, loc)
	local a = his_agg()
	a.nights = a.nights + 1
	if not protect then a.raw = a.raw + 1 end
	a.place[loc] = (a.place[loc] or 0) + 1
	local r = M.role(w, h)
	if r then a.role[r] = (a.role[r] or 0) + 1 end
	a.w[w.id] = true
end
function M.his_note(k, n) local a = his_agg(); a[k] = (a[k] or 0) + (n or 1) end
-- a view only changes once the new one has led for two seasons running
local function settle(v, cand)
	if cand == v.cur then v.cand, v.n = nil, 0 return end
	if cand == v.cand then v.n = (v.n or 0) + 1 else v.cand, v.n = cand, 1 end
	if v.n >= 2 or not v.cur then v.cur, v.cand, v.n = cand, nil, 0 return true end
end
function M.his_window(s)
	local out = {}
	local p = s.player
	p.his = p.his or {}
	local a = his_agg()
	local women = 0; for _ in pairs(a.w) do women = women + 1 end
	local view = { nights = a.nights, raw_share = a.nights > 0 and a.raw / a.nights or 0, place = a.place, role = a.role, dates = a.dates, talks = a.talks, gifts = a.gifts, women = women }
	-- your favourite dynamic, which rubs off on the women who follow your lead
	local fr, fn = nil, 0
	for r, n in pairs(a.role) do if n > fn then fr, fn = r, n end end
	p.his.fav_role = fn >= 3 and fr or nil
	if a.nights >= 3 then
		local best, bv = nil, -1
		for _, sv in ipairs(SELF) do local v = sv[2](view); if v > bv then best, bv = sv[1], v end end
		p.his.self = p.his.self or {}
		if settle(p.his.self, best) then table.insert(out, "You've started to think of yourself differently: " .. best:lower() .. ".") end
	end
	-- how they see you: the most common way the women you're seeing see you
	local cnt = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and h.title and SEEN[h.title] then cnt[SEEN[h.title]] = (cnt[SEEN[h.title]] or 0) + 1 end
	end
	local bo, bn = nil, 0
	for k, n in pairs(cnt) do if n > bn then bo, bn = k, n end end
	if bo then
		p.his.seen = p.his.seen or {}
		if settle(p.his.seen, bo) then table.insert(out, "Word gets around. Women have started to see you as " .. bo .. ".") end
	end
	-- the past fades: older seasons count for less
	for _, k in ipairs({ "nights", "raw", "dates", "talks", "gifts" }) do a[k] = a[k] * 0.8 end
	for _, t in ipairs({ a.place, a.role }) do for k, v in pairs(t) do t[k] = v * 0.8 end end
	a.w = {}
	return out
end
function M.his_view() local p = st().player; p.his = p.his or {}; return p.his.self and p.his.self.cur, p.his.seen and p.his.seen.cur end

------------------------------------------------------------------ watching her (1.4): keep track of a woman, hear 3 seasons before she leaves
function M.watching(id) local s = st(); return s.watch and s.watch[id] or false end
function M.toggle_watch(id) local s = st(); s.watch = s.watch or {}; s.watch[id] = not s.watch[id] or nil; return s.watch[id] end
-- when she's next leaving the game, in seasons from now (nil if nothing's coming)
function M.leaving_in(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	local now = sim.sidx()
	local best
	if h.leave_at then best = h.leave_at - now end
	local arc = M.ARCS[id]
	if arc and arc.off then
		local now0 = now - (s.arc0 or 0) - (s.pause_n or 0)
		for i, b in ipairs(arc.beats) do
			if b.leave and not (h.arc_done and h.arc_done[tostring(i)]) then
				local due = b.at + (b.at >= arc.first and arc.off or 0) - now0
				if due >= 0 and (not best or due < best) then best = due end
			end
		end
	end
	return best
end
function M.watch_season(s)
	local out = {}
	for id in pairs(s.watch or {}) do
		local w, h = W.by_id[id], s.her[id]
		if w and h and h.stage ~= "gone" then
			local n = M.leaving_in(id)
			h.watch_warned = h.watch_warned or {}
			if n and n >= 1 and n <= 3 then
				local key = tostring(sim.sidx() + n)
				if not h.watch_warned[key] then
					h.watch_warned[key] = true
					table.insert(out, "Heads up: " .. w.first .. ", who you've been watching, leaves the game in " .. n .. (n == 1 and " season" or " seasons") .. ". If you want a chance, it's now.")
				end
			end
		end
	end
	return out
end

------------------------------------------------------------------ the two kinds of friends with benefits (1.5, owner)
-- low: she's chosen this, knows you're not the one, discreet, never makes a fuss
-- high: she thinks she can tame you. Good for 3-4 seasons, then she drifts away or settles into low
-- and either kind may find someone: keep seeing you on the quiet, or a clean break and back later, married
function M.fwb_season(s)
	local out = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and M.rel(h) == "fwb" then
			h.fwb_mode = h.fwb_mode or ((SERIOUS[w.wants] and not M.light(w)) and "high" or "low")
			if h.fwb_mode == "high" and not h.tame_until then h.tame_until = sim.sidx() + rnd(3, 4) end
			if h.fwb_mode == "high" and sim.sidx() >= h.tame_until then
				-- she can't tame you: she settles into what this is, or drifts
				if chance(0.3 + (h.pull or 0) / 200) then
					h.fwb_mode, h.tame_until, h.fuse = "low", nil, 0
					note(h, "She's stopped hoping you'll change. She's made her peace with what this is.")
					table.insert(out, w.first .. " has stopped asking for more. It's simpler now, and somehow quieter.")
				else
					h.why = "She realised you'd never be more than this. She drifted away."
					M.exit(h, sim.sidx() + rnd(4, 8))
					if h.stage == "gone" and chance(0.5) then h.walk_back = "curious" end
					table.insert(out, w.first .. " has drifted away. No fight. She just stopped replying as fast, then at all.")
					sim.log(w.first .. ": " .. h.why)
				end
			elseif not h.other_man and not w.temp and M.age(w) >= 24 and w.status ~= "married" and (SERIOUS[w.wants] or M.age(w) >= 27) and chance(0.06) then
				-- someone else comes along: a rishta, a man from the app
				if h.fwb_mode == "low" and (h.pull or 0) >= 45 and chance(0.55) then
					h.other_man = sim.sidx() + 3
					note(h, "She's engaged to someone her family found. She's still seeing you.")
					table.insert(out, w.first .. " got engaged. To someone else. \"Nothing changes between us,\" she says. \"Just be careful.\"")
				else
					h.why = "She's getting married. She made a clean break."
					h.stage, h.back = "gone", sim.sidx() + rnd(3, 4)
					h.walk_back = chance(0.6) and "married" or nil
					table.insert(out, w.first .. " is getting married. \"I can't do this and that. I'm sorry.\" A clean break.")
					sim.log(w.first .. ": " .. h.why)
				end
			end
			if h.other_man and sim.sidx() >= h.other_man and w.status ~= "married" then
				M.change_profile(w, h, { status = "married", wants = "discreet", says = "discreet" })
				h.other_man = nil
				table.insert(out, w.first .. " got married this season. She messaged you from the reception.")
			end
		end
	end
	return out
end

------------------------------------------------------------------ mothers and daughters (1.5)
function M.daughter_of(id) for _, w in ipairs(W.list) do if w.mother == id then return w end end end
function M.mother_of(id) local w = W.by_id[id]; return w and w.mother and W.by_id[w.mother] end
local function involved(h) return h and (h.stage == "dating" or h.stage == "exclusive" or (h.nights or 0) > 0) end
-- what you know about her family: nothing, a hint, or the name
function M.family_line(id)
	local w, h = W.by_id[id], M.h(id)
	local mom, dau = M.mother_of(id), M.daughter_of(id)
	if mom then
		if h.fam_known then return "Her mother", mom.first end
		if (h.talks or 0) >= 2 then return "Her mother", ("a " .. mom.work:lower() .. ", " .. mom.from) end
	elseif dau and (M.h(dau.id).late == nil or M.visible(dau) or M.h(dau.id).stage ~= "pool") then
		if h.fam_known then return "Her daughter", dau.first end
		if (h.talks or 0) >= 3 then return "Her daughter", (dau.age .. ", studying in Delhi") end
	end
	return nil
end
local function reveal_family(a, b, why)
	local ha, hb = M.h(a.id), M.h(b.id)
	ha.fam_known, hb.fam_known = true, true
	note(ha, why); note(hb, why)
end
function M.family_season(s)
	local out = {}
	for _, d in ipairs(W.list) do
		if d.mother then
			local m = W.by_id[d.mother]
			local hd, hm = s.her[d.id], s.her[m.id]
			-- enough long talks and you work it out yourself
			if not hd.fam_known and ((hd.talks or 0) >= 4 or (hm.talks or 0) >= 5) and (hm.stage ~= "pool" or (hm.exch or 0) > 0) and (hd.stage ~= "pool" or (hd.exch or 0) > 0) then
				reveal_family(d, m, d.first .. " is " .. m.first .. "'s daughter.")
				table.insert(out, "It clicks: " .. d.first .. " is " .. m.first .. "'s daughter.")
			end
			-- seeing both, sooner or later one of them finds out
			if involved(hd) and involved(hm) and not hd.fam_caught and chance(0.25) then
				hd.fam_caught, hm.fam_caught = true, true
				reveal_family(d, m, "She knows about you and her " .. "family.")
				hm.affection = clamp(hm.affection - 25, 0, 100)
				hd.affection = clamp(hd.affection - 15, 0, 100)
				sim.gain("stress", 12); sim.gain("rep", -4)
				table.insert(out, m.first .. " saw " .. d.first .. "'s phone. Your photo. They both know now: the mother and the daughter. Nobody is speaking to anybody.")
			end
		end
	end
	return out
end

------------------------------------------------------------------ pausing the app (1.5)
function M.paused() return st().app_paused == true end
function M.set_paused(on) st().app_paused = on or nil end
-- each season the app is paused, the app's world waits: arrivals, visitors leaving, matches drifting
function M.pause_season(s)
	if not s.app_paused then return end
	local now = sim.sidx()
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.arrive and h.arrive > now then h.arrive = h.arrive + 1 end
		if h.leave_at and h.stage == "pool" then h.leave_at = h.leave_at + 1 end
		if h.trip_plan then h.trip_plan.s = h.trip_plan.s + 1 end
	end
	s.pause_n = (s.pause_n or 0) + 1
end
-- visitors leave on schedule, whatever you are to them
function M.temp_season(s)
	local out = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if w.temp and h.leave_at and sim.sidx() >= h.leave_at and h.stage ~= "gone" then
			local contact = h.stage ~= "pool" or (h.exch or 0) > 0
			h.stage, h.why, h.back = "gone", h.leave_why, 999
			h.leave_at = nil
			if contact then table.insert(out, w.first .. " has gone home. " .. (involved(h) and "She cried at the airport. So did you, a little." or "She sent a goodbye message from the gate.")) end
		end
	end
	return out
end

------------------------------------------------------------------ her life (1.2): holidays, work away, her husband's week
local LV = require("game.lives")
M.LV = LV
function M.on_trip(h)
	-- (1.10) the global CEO is only in India two seasons a year
	local pw = h and h.id and W.by_id[h.id]
	if pw and pw.power then local a = POWER.away(pw); if a then return a end end
	if not (h and h.trip and h.trip.till >= sim.sidx()) then return nil end
	-- a holiday is half the season; a work stint is all of it
	if h.trip.half then
		local half = (st().slot or 1) <= 4 and 1 or 2
		if half ~= h.trip.half then return nil end
	end
	return h.trip
end
function M.past(id) local p = LV.PAST[id]; return p and p[1] end
-- how she travels: holidays a year, and season-long work stints
local function hol_rate(w)
	local a = M.age(w)
	local r
	if w.status == "married" then r = 0.15
	elseif ST.foreign(w) then r = 0.6
	elseif a <= 21 or (w.work or ""):lower():find("student") then r = 0.45
	elseif a <= 29 then r = 0.7
	elseif a <= 44 then r = 0.55
	else r = 0.5 end
	if W.has(w, "WILD") or W.has(w, "BOLD") then r = r + 0.15 end
	if W.has(w, "SHY") or W.has(w, "HOMELY") then r = r - 0.2 end
	-- some women just don't go anywhere
	local hv = 0; for i = 1, #w.id do hv = hv + w.id:byte(i) * i end
	if hv % 7 == 0 then r = r * 0.3 end
	return math.max(0.05, r)
end
M.hol_rate = hol_rate
local function hol_place(w)
	local a = M.age(w)
	local list
	if w.status == "married" then list = LV.PLACES.family
	elseif ST.foreign(w) and chance(0.6) then list = LV.PLACES.home
	elseif a <= 21 then list = LV.PLACES.student
	elseif a <= 29 then list = LV.PLACES.twenties
	elseif a >= 45 then list = LV.PLACES.older
	else list = (W.has(w, "DRIVEN") or W.has(w, "SEDUCTIVE")) and LV.PLACES.premium or LV.PLACES.older end
	return pick(list)
end
-- season of the year for a season index (1 winter .. 6 wedding season)
local function season_of(i) return ((i - 1) % 6) + 1 end
function M.plan_trips(s)
	local out = {}
	local now = sim.sidx()
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		local contact = h.stage ~= "pool" and h.stage ~= "gone" or (h.exch or 0) > 0
		-- back home
		if h.trip and h.trip.till <= now then
			if contact and h.stage ~= "gone" then table.insert(out, w.first .. " is back from " .. h.trip.where .. ".") end
			h.trip = nil
		end
		-- she leaves next season
		if h.trip_plan and h.trip_plan.s == now + 1 then
			h.trip = { kind = h.trip_plan.kind, where = h.trip_plan.where, till = now + 1, half = h.trip_plan.kind == "holiday" and math.random(2) or nil }
			h.trip_plan = nil
			if contact and h.stage ~= "gone" then M.notify(w, h.trip.kind == "work" and "Off for work. I'll be terrible at replying. Miss me." or "Landed! Wish you were here. Okay, maybe not. Okay, yes.") end
		end
		-- plans for the season after: announced a season ahead
		local engaged_to_you = M.rel(h) == "engaged" or M.rel(h) == "married"
		if not h.trip and not h.trip_plan and not h.away and h.stage ~= "gone" and not engaged_to_you and W.has_photos(w) then
			local nxt = season_of(now + 2)
			local kind, where
			local wa = LV.WORK_AWAY[w.id]
			if nxt == 1 or nxt == 3 then
				if chance(hol_rate(w) / 2 * 0.9) then kind, where = "holiday", hol_place(w) end
			elseif nxt == 6 and ST.foreign(w) then
				if chance(0.5) then kind, where = "holiday", "home for Christmas" end
			elseif nxt == 5 then
				if chance(hol_rate(w) * 0.1) then kind, where = "holiday", hol_place(w) end
			end
			if not kind and wa and nxt ~= 1 and nxt ~= 3 and chance(wa[1] / 4) then kind, where = "work", wa[2] end
			if kind then
				h.trip_plan = { kind = kind, where = where, s = now + 2 }
				if contact then table.insert(out, w.first .. (kind == "work" and " will be away next season, " or " is off next season: ") .. where .. ".") end
			end
		end
		-- her husband's season: home for the first half, the second, both, or neither
		if w.status == "married" then
			local p = LV.HUB[w.id] or 0.5
			h.hub = { chance(p), chance(p) }
		end
	end
	return out
end
-- is her husband home right now?
function M.husband_home(w, h)
	if w.status ~= "married" or not h.hub then return false end
	local half = (st().slot or 1) <= 4 and 1 or 2
	return h.hub[half] == true
end
local function voice(w) return w.traits[1] end
local function with_her(h) h.dates_season = (h.dates_season or 0) + 1 end
local function light(w) return LIGHT[w.wants] or w.wants == "unsure" end
M.light = light

-- protection (0.4.0): who insists on it, and the odds without it
-- (1.4.1) unmarried Indian women: having a child outside marriage is a crisis, so they're careful
local function desi_unmarried(w) return w.status ~= "married" and not ST.foreign(w) end
M.desi_unmarried = desi_unmarried
-- the old rule (0.4.0): would she have insisted anyway, by her type?
local function insists_by_type(w, h)
	if W.has(w, "WILD") or W.has(w, "SEDUCTIVE") then return false end
	if W.has(w, "SHY") or W.has(w, "HOMELY") or W.has(w, "NERDY") or W.has(w, "DRIVEN") or SERIOUS[w.wants] then
		return not (h.affection >= 90 and chance(0.3))
	end
	return chance(0.4)
end
-- returns: does she insist, and does she mind that you asked (only when her type would have insisted anyway)
local function insists(w, h)
	local r = M.rel(h)
	if r == "livein" or r == "engaged" or r == "married" then return false, false end
	local typed = insists_by_type(w, h)
	if desi_unmarried(w) then
		-- even the wild ones, unless she's deep in with you; her caution isn't offence
		return typed or not (h.affection >= 85 and (h.pull or 0) >= 50 and chance(0.6)), typed
	end
	return typed, typed
end
-- (1.10.3) already expecting your child, or had one in the last two seasons: she can't conceive again yet
function M.carrying(id)
	local h = M.h(id)
	if h.preg then return true end
	local now = sim.sidx()
	for _, k in ipairs(st().player.kids or {}) do
		if k.mom == id and k.born > now - 2 then return true end
	end
	return false
end
function M.preg_odds(w, protect)
	local k = sim.trait("lucky") and 0.5 or 1
	if protect then return 0.003 * k end
	local a = M.age(w)
	return k * (a <= 30 and 0.04 or (a <= 35 and 0.03 or (a <= 40 and 0.02 or 0.008)))
end

local function tail(extra) return #extra > 0 and ("\n\n" .. table.concat(extra, "\n\n")) or "" end

-- a night together: each one this season means a little less than the last
------------------------------------------------------------------ nights (1.0 slice 4)
local NI = require("game.nights")
M.NI = NI
local function BO_CLOSE() return require("game.bond").CLOSE end
local function wants_place(w, loc, h)
	h = h or M.h(w.id)
	if h and h.adopt_place and h.adopt_place[loc] then return true end
	local d = NI.WANTS[J.of(w).drive]
	for _, x in ipairs(d.places) do
		if x == loc or (x == "hers" and loc == "marital") then return true end
	end
	return false
end
M.wants_place = wants_place
-- the places open to you tonight, each with what you know of how she'd feel
function M.places(id)
	local w, h = W.by_id[id], M.h(id)
	local j, k = J.of(w), J.known(h)
	local out, avail = {}, {}
	for _, p in ipairs(NI.PLACES) do
		local ok = true
		if p.married and w.status ~= "married" then ok = false end
		if p.id == "parents" and (w.status == "married" or M.age(w) > 32 or ST.foreign(w)) then ok = false end
		if p.id == "hers" and w.status == "married" then ok = false end
		if ok then
			local o = { id = p.id, name = p.name, line = p.line, cost = p.cost }
			if p.id == "marital" and M.husband_home(w, h) then o.blocked = "he's home this week"; o.name = "Her bed" else avail[p.id] = true end
			table.insert(out, o)
		end
	end
	-- before you know her drive, she sometimes drops a hint
	local hint
	if not k.drive and chance(0.5) then
		for _, x in ipairs(NI.WANTS[j.drive].places) do
			if x == "hers" and avail.marital then x = "marital" end
			if avail[x] then hint = x; break end
		end
	end
	for _, o in ipairs(out) do
		if o.blocked then o.tag = nil
		elseif h.req_next and h.req_next.loc == o.id then o.tag = "she asked for this"
		elseif k.drive and wants_place(w, o.id) then o.tag = "what she wants"
		elseif o.id == hint then o.tag = "she hinted at this" end
	end
	return out
end
function M.raw_tag(id)
	local w, h = W.by_id[id], M.h(id)
	if h.title == "hubby" then return "She wants your child. She doesn't want anything between you." end
	local j, k = J.of(w), J.known(h)
	if (k.drive and NI.WANTS[j.drive].raw) or h.adopt_raw then return "She wants it without, tonight." end
	return nil
end
-- what the place does: her drive, and what can go wrong
local function place_effects(w, h, protect, loc, extra)
	local s = st()
	local j, k = J.of(w), J.known(h)
	local p = NI.BY[loc] or NI.BY.mine
	local matched = wants_place(w, p.id)
	h.night_at = h.night_at or {}
	h.night_at[p.id] = (h.night_at[p.id] or 0) + 1
	h.pull = h.pull or 0
	if matched then
		h.affection = clamp(h.affection + 4, 0, 100)
		sim.gain("stress", -6)
		h.pull = clamp(h.pull + 6, 0, 100)
		table.insert(extra, 1, pick(NI.MATCH[j.drive]))
		if NI.WANTS[j.drive].raw then
			if not protect then h.affection = clamp(h.affection + 3, 0, 100); h.pull = clamp(h.pull + 3, 0, 100); table.insert(extra, pick(NI.RAW_MATCH))
			else table.insert(extra, pick(NI.RAW_WISH)) end
		end
	else
		table.insert(extra, 1, pick(NI.PLAIN[p.id]))
	end
	-- the danger
	local r = p.risk and NI.RISK[p.risk]
	if r then
		local roll = math.random()
		if roll < r.caught then
			-- someone's coming: you get a choice (shown after the night)
			st().close_call = { id = w.id, risk = p.risk }
			table.insert(extra, "Then a sound you really didn't want to hear.")
		elseif roll < r.caught + r.near then
			table.insert(extra, NI.NEAR[p.risk])
			sim.gain("stress", 3)
			if j.drive == "transgress" or j.drive == "seen" then h.affection = clamp(h.affection + 3, 0, 100); table.insert(extra, "She loved it.") end
		end
	end
	return matched
end

-- what happens when you're caught. faced = you stood your ground with her
local function caught_effects(w, h, risk, faced, found)
	local out = {}
	table.insert(out, NI.CAUGHT[risk])
	if risk == "husband" then
		sim.gain("rep", found and -6 or -4); sim.gain("stress", 8)
		if found then table.insert(out, "He found you in his wardrobe. That story will travel.") end
		if h.affection >= (faced and 65 or 75) then
			M.change_profile(w, h, { status = "separated" })
			h.affection = clamp(h.affection + (faced and 10 or 5), 0, 100)
			note(h, "Her husband caught you. She left him.")
			table.insert(out, faced and "You didn't run. She saw that. She packed a bag that night. \"It's you now.\"" or "There was shouting. Then she packed a bag. \"It's over with him. It's you now.\"")
			sim.log(w.first .. " left her husband for you.")
		else
			h.why = "Her husband caught you together. She chose her marriage."
			M.exit(h, sim.sidx() + 12)
			sim.log(w.first .. ": " .. h.why)
			table.insert(out, h.why)
		end
	elseif risk == "parents" then
		sim.gain("rep", faced and -1 or -2); sim.gain("stress", 5)
		if faced then
			h.affection = clamp(h.affection + 4, 0, 100)
			table.insert(out, "Her father made you tea. It was the most frightening tea of your life.")
		end
		if SERIOUS[w.wants] then note(h, "Her family knows about you now. They expect a proposal."); table.insert(out, "Her family knows now. They expect a proposal.")
		else table.insert(out, "At her age, she's been grounded. She thinks it's hilarious.") end
	else
		sim.gain("rep", -3); sim.gain("stress", 4)
		if faced and (J.of(w).drive == "seen" or J.of(w).drive == "transgress") then h.affection = clamp(h.affection + 5, 0, 100); table.insert(out, "She's never been prouder to be seen with anyone.") end
	end
	return out
end
function M.close_call() return st().close_call end
function M.close_choose(opt_id)
	local s = st()
	local cc = s.close_call
	s.close_call = nil
	if not cc then return nil end
	local w, h = W.by_id[cc.id], M.h(cc.id)
	local spec = BO_CLOSE()[cc.risk]
	local opt
	for _, o in ipairs(spec.opts) do if o.id == opt_id then opt = o end end
	if not opt or opt.id == "face" then return table.concat(caught_effects(w, h, cc.risk, true), "\n\n"), "bad" end
	local odds = opt.odds
	if opt.charm then odds = odds + (s.player.stats.charisma - 50) / 200 end
	if opt.id == "run" then odds = odds + (s.player.stats.health - 50) / 250 end
	if chance(odds) then
		sim.gain("stress", 6)
		if opt.id == "run" then sim.gain("health", -3) end
		local line = opt.ok
		local d = J.of(w).drive
		if d == "transgress" or d == "seen" then h.affection = clamp(h.affection + 3, 0, 100); h.pull = clamp((h.pull or 0) + 3, 0, 100); line = line .. "\n\nShe texted you an hour later: \"That was the most alive I've felt in years.\"" end
		return line, "love"
	end
	return table.concat(caught_effects(w, h, cc.risk, false, opt.id == "hide"), "\n\n"), "bad"
end

local function night(w, h, protect, loc)
	local s = st()
	h.nights = (h.nights or 0) + 1
	h.nights_s = (h.nights_s or 0) + 1
	sim.spend_evening(1); with_her(h)
	local k = 1 / (1 + 0.5 * (h.nights_s - 1))
	local pre_extra = {}
	local matched = place_effects(w, h, protect, loc or "mine", pre_extra)
	M.mould_night(w, h, protect, loc or "mine", pre_extra)
	M.his_night(w, h, protect, loc or "mine")
	RG.night(w, h, loc or "mine")
	DS.night(w, h, protect, loc or "mine", wants_place(w, loc or "mine", h), insists(w, h), NI.WANTS[J.of(w).drive].raw)
	h.jo_night = M.johari_night(w, h, matched and 1 or 0)
	sim.gain("stress", -math.floor(12 * k + 0.5))
	h.affection = clamp(h.affection + math.floor((light(w) and 6 or 3) * k + 0.5), 0, 100)
	if not protect and (W.has(w, "WILD") or W.has(w, "SEDUCTIVE")) then h.affection = clamp(h.affection + 1, 0, 100) end
	local extra = pre_extra
	-- a woman who wants something real, getting nights and never dates
	if SERIOUS[w.wants] and not COMMITTED[M.rel(h)] and h.nights_s >= 3 and (h.real_s or 0) == 0 and (h.pull or 0) < 50 then
		h.affection = clamp(h.affection - 8, 0, 100)
		table.insert(extra, pick(L.USED))
		note(h, "She's starting to feel like a booty call.")
	end
	-- the morning after: an unmarried woman often takes the pill (Indian women far more often than foreigners);
	-- married women don't bother, and one who wants your child won't
	local pill = 0
	if not protect and w.status ~= "married" and h.title ~= "hubby" and M.rel(h) ~= "engaged" then
		pill = desi_unmarried(w) and 0.8 or 0.3
		if desi_unmarried(w) and SERIOUS[w.wants] and COMMITTED[M.rel(h)] and h.affection >= 85 then pill = 0.4 end
	end
	if not protect and pill > 0 and chance(pill) then
		if chance(0.35) then table.insert(extra, "The next morning she took a pill. \"Just to be safe.\" She didn't make a thing of it.") end
	elseif not h.preg and not M.carrying(w.id) and not s.janta and chance(M.preg_odds(w, protect)) then
		h.preg = { tell = sim.sidx() + 1 }
	end
	if h.jo_night then table.insert(extra, h.jo_night); h.jo_night = nil end
	return extra
end

-- invite her over. Asking costs nothing; a yes takes an evening. invited: she asked you
function M.hookup(id, protect, invited, loc)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if s.janta then return false, "Not in this version." end
	if protect == nil then protect = true end
	loc = loc or "mine"
	local tr = M.on_trip(h)
	if tr then return false, "She's away: " .. tr.where .. "." end
	if loc == "marital" and M.husband_home(w, h) then return false, "\"He's home this week. Not there. Somewhere else?\"" end
	local place = NI.BY[loc]
	if place and place.cost and s.player.money < place.cost then return false, "You can't afford the suite." end
	-- the place she wants makes a yes likelier
	if wants_place(w, loc) and not invited and h.intimate then h.affection = clamp(h.affection + 2, 0, 100) end
	local yes, first
	if not h.intimate then
		yes = invited or (h.dates >= h.ready_after and h.affection >= 45)
		first = yes
		if not yes then
			local early = h.dates < 2 and (W.has(w, "SHY") or W.has(w, "HOMELY") or W.has(w, "SWEET"))
			h.affection = clamp(h.affection - (early and 8 or 3), 0, 100)
			return false, pick(L.HOOK_NO[voice(w)])
		end
	else
		local p = h.affection / 100 + 0.25 + (light(w) and 0.2 or 0) + ((M.rel(h) == "fwb" or M.rel(h) == "casual") and 0.15 or 0)
		if h.busy then p = p - 0.25 end
		if (h.nights_s or 0) >= 3 then p = p - 0.08 * ((h.nights_s or 0) - 2) end      -- even she needs a night off
		yes = invited or chance(clamp(p, 0.1, 0.95))
		if not yes then return false, pick(L.HOOK_NO[voice(w)]) end
	end
	local pre = ""
	if place and place.cost then s.player.money = s.player.money - place.cost end
	local wants_raw = (wants_place(w, loc) and (NI.WANTS[J.of(w).drive].raw or h.adopt_raw) and h.affection >= 55) or h.title == "hubby" or (h.adopt_raw and h.affection >= 55)
	local ins, minds = false, false
	if not protect and not wants_raw then ins, minds = insists(w, h) end
	if ins then
		protect = true
		-- (1.4.2) an unmarried Indian woman's extra caution isn't offence at being asked: affection as before
		if minds then h.affection = clamp(h.affection - 2, 0, 100) end
		pre = pick(L.INSIST) .. "\n\n"
	end
	if first then h.intimate = true end
	local extra = night(w, h, protect, loc)
	if invited then h.affection = clamp(h.affection + 3, 0, 100) end
	local open = invited and pick(L.COME_YES) or pick(L.HOOK_YES[voice(w)])
	-- her voice, in the dynamic you two have
	local vl = M.voice(w, h, "night", { raw = not protect, at = loc })
	if vl then open = open .. "\n\n" .. vl end
	-- (1.9) the night as a scene: how she arrives, how you meet her, the fade; the after comes next
	local scene = SC.night(w, h, protect, loc, first, { voice = vl ~= nil, extra = #extra, used = #pre + #open + #tail(extra) })
	return true, pre .. open .. "\n\n" .. scene .. tail(extra)
end

function M.gift(id, gid)
	local s, w, h = st(), W.by_id[id], M.h(id)
	local g
	for _, x in ipairs(L.GIFTS) do if x.id == gid then g = x end end
	if s.player.money < g.cost then return false, "You can't afford that." end
	s.player.money = s.player.money - g.cost
	DS.spend("gifts", g.cost)
	h.gift_spent = (h.gift_spent or 0) + g.cost
	M.his_note("gifts", g.cost)
	local d = g.base
	for _, t in ipairs(w.traits) do d = d + (g.taste[t] or 0) end
	if w.sugar and g.sugar then d = d + g.sugar end
	h.gifts = h.gifts or {}
	local key = s.year * 10 + s.season
	if h.gifts[gid] == key then d = math.floor(d / 2) end         -- the same gift twice in a season
	h.gifts[gid] = key
	-- the third gift this season lands softer than the first
	if h.gift_key ~= key then h.gift_key, h.gift_n = key, 0 end
	h.gift_n = h.gift_n + 1
	if h.gift_n > 1 then d = math.floor(d / (1 + 0.5 * (h.gift_n - 1))) end
	-- a sugar type gets used to it: small gifts stop counting
	if w.sugar then
		if g.cost * 12 < (h.spoilt or 0) then d = d - 5 end
		h.spoilt = (h.spoilt or 0) + g.cost
	end
	if h.hinted then d = d + 3; h.hinted = nil end
	if sim.trait("generous") then d = d + 3 end
	d = RG.gift(w, h, d)
	h.affection = clamp(h.affection + d, 0, 100)
	if h.ask == "gift" then h.ask = nil end
	local tailline = (h.gift_n >= 3 and not w.sugar) and ("\n\n" .. pick(L.GIFT_TOO_MANY)) or ""
	if d >= 10 then return true, pick(L.GIFT_LOVED) .. tailline elseif d >= 4 then return true, pick(L.GIFT_FINE) .. tailline end
	if w.sugar then return true, pick(L.GIFT_SPOILT) end
	return true, pick(L.GIFT_MEH) .. tailline
end

-- a long talk: you learn something real about her
function M.deep_talk(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	sim.spend_evening(1); with_her(h)
	h.talk_s = (h.talk_s or 0) + 1
	RG.talk(w, h)
	-- some women only want so many heart-to-hearts in a season
	if h.talk_s >= 4 and (W.has(w, "WILD") or W.has(w, "BOLD")) then
		h.affection = clamp(h.affection - 2, 0, 100)
		return false, pick(L.TALK_TOO_MUCH)
	end
	h.affection = clamp(h.affection + (h.talk_s <= 2 and 5 or 2), 0, 100)
	sim.gain("stress", -4)
	h.talks = (h.talks or 0) + 1
	M.his_note("talks")
	if h.want_known and h.talks % 3 ~= 0 then
		local tale = M.tell_story(w, h)
		if tale then return true, "She tells you a story.\n\n\"" .. tale .. "\"" end
	end
	if not h.want_known then
		h.want_known = true
		note(h, L.WANT_SLIP[w.wants])
		return true, L.WANT_SLIP[w.wants]
	end
	for _, t in ipairs(w.traits) do
		if (h.ev[t] or 0) < 2 then
			h.ev[t] = 2
			note(h, L.CLUE[t].pos)
			return true, "You see her more clearly now: " .. L.CLUE[t].pos:lower()
		end
	end
	local al = M.arc_talk(w, h)
	if al then return true, al end
	local tale = M.tell_story(w, h)
	if tale then return true, "She tells you a story.\n\n\"" .. tale .. "\"" end
	h.story = h.story or {}
	local t = w.traits[(#h.story % 2) + 1]
	local line = L.DEEP[t][(#h.story >= 2 and 2 or 1)]
	if not h.story[line] then h.story[line] = true; table.insert(h.story, line); note(h, line); return true, line end
	return true, pick(L.TALK_AGAIN)
end

function M.meet_friends(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	sim.spend_evening(1); with_her(h)
	h.met_friends = true
	if h.friends_s then
		h.affection = clamp(h.affection + 1, 0, 100)
		return true, "Another night out with her friends. Fun, but nothing new."
	end
	h.friends_s = true
	local p = s.player
	if (p.stats.charisma + p.stats.looks) / 2 + rnd(-20, 20) >= 52 then
		h.affection = clamp(h.affection + 7, 0, 100)
		sim.gain("rep", 2); sim.gain("fame", 1)
		return true, pick(L.FRIENDS_GOOD)
	end
	h.affection = clamp(h.affection - 3, 0, 100)
	return false, pick(L.FRIENDS_BAD)
end

------------------------------------------------------------------ she reaches out (0.4.0)
-- once she's comfortable, she starts things: come over, a hint for a gift, a long talk, a date
local INV_W = {
	come = { SEDUCTIVE = 0.10, WILD = 0.10, BOLD = 0.07, WITTY = 0.03, _ = 0.02 },
	gift = { SEDUCTIVE = 0.03, DRIVEN = 0.02, _ = 0.0 },
	talk = { SHY = 0.06, SWEET = 0.06, NERDY = 0.05, HOMELY = 0.05, _ = 0.015 },
	date = { WITTY = 0.05, WILD = 0.05, BOLD = 0.05, DRIVEN = 0.03, _ = 0.02 },
}
local function inv_weight(w, h, k)
	local t = INV_W[k]
	local p = 0
	for _, tr in ipairs(w.traits) do p = math.max(p, t[tr] or t._) end
	if k == "come" then
		if not h.intimate or st().janta then return 0 end
		local r = M.rel(h)
		if r == "fwb" or r == "casual" then p = p + 0.06 end
	elseif k == "gift" and w.sugar then
		p = p + 0.08 + math.min(0.08, (h.spoilt or 0) / 2000000)     -- the more you spoil her, the more she hints
	end
	return p * clamp(h.affection / 75, 0.5, 1.4)
end

function M.invite_line(w, inv)
	local set = L.INVITE[inv.k][voice(w)] or L.INVITE[inv.k]._
	local line = pick(set)
	if inv.v then
		for _, v in ipairs(L.VENUES) do if v.id == inv.v then line = line:gsub("%%s", L.VENUE_ASK[v.id]) end end
	end
	return line
end

function M.invites(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and not h.inv and not h.ask and not h.busy
			and h.affection >= 55 and h.dates >= 2 and (h.inv_n or 0) < 3 then
			for _, k in ipairs(sim.shuffle({ "come", "gift", "talk", "date" })) do
				-- she doesn't ask for a date more than once every two weeks (1.3)
				local too_soon = k == "date" and (s.tick or 0) - (h.last_date_tick or -99) < 2
				if not too_soon and chance(inv_weight(w, h, k)) then
					if k == "date" then h.last_date_tick = s.tick or 0 end
					local inv = { k = k, from = sim.sidx() }
					if k == "date" then
						local best, bv = nil, -99
						for _, v in ipairs(L.VENUES) do
							local t = M.venue_taste(w, v.id) + math.random()
							if t > bv then best, bv = v.id, t end
						end
						inv.v = best
					end
					inv.t = M.invite_line(w, inv)
					h.inv = inv
					h.inv_n = (h.inv_n or 0) + 1
					M.notify(w, inv.t)
					break
				end
			end
		end
	end
end

-- your answer. For a gift or a date, the screen takes you on to pick one
function M.answer_invite(id, yes, protect, loc)
	local w, h = W.by_id[id], M.h(id)
	local inv = h.inv
	h.id = h.id or id
	if inv then RG.answered(h, "inv") end
	h.inv = nil
	if not inv then return false, "" end
	-- (1.8) her life asked something of you
	if inv.k == "plusone" then return LIFE.plusone(id, yes) end
	if inv.life and LIFE.BY[inv.life] and LIFE.BY[inv.life].support then
		h.affection = clamp(h.affection + (yes and 4 or -4), 0, 100)
	end
	if not yes then
		local by = 3
		if inv.k == "talk" and (W.has(w, "SHY") or W.has(w, "SWEET")) then by = 5 end
		if inv.k == "come" and W.has(w, "SEDUCTIVE") then by = 4 end
		h.affection = clamp(h.affection - by, 0, 100)
		return false, pick(L.INVITE_NO[inv.k])
	end
	if inv.k == "come" then return M.hookup(id, protect, true, loc)
	elseif inv.k == "talk" then
		local ok, t = M.deep_talk(id)
		if ok then h.affection = clamp(h.affection + 3, 0, 100) end
		return ok, t
	elseif inv.k == "gift" then h.hinted = true; return true
	elseif inv.k == "date" then
		h.affection = clamp(h.affection + 2, 0, 100)
		h.want_venue = inv.v
		return true
	end
end

------------------------------------------------------------------ pregnancy (0.4.0)
local function add_kid(w, born, home, illicit)
	local p = st().player
	p.kids = p.kids or {}
	table.insert(p.kids, { mom = w.id, born = born, home = home, illicit = illicit })
end

-- what she decides, and what your answer did. ans: "in", "support", "no", "silent", or nil if she's gone
function M.preg_decide(id, ans)
	local w, h = W.by_id[id], M.h(id)
	h.preg = nil
	if h.ask == "preg" then h.ask = nil end
	sim.gain("stress", 10)
	if w.status == "married" then
		-- the child is raised as her husband's; whether she keeps seeing you depends on how deep you are
		add_kid(w, sim.sidx() + 4, false, true)
		if h.affection >= 70 and ((h.good or 0) + (h.nights or 0)) >= 6 then
			h.affection = clamp(h.affection + (ans == "in" and 6 or 2), 0, 100)
			sim.log(w.first .. " is pregnant with your child. It will be raised as her husband's. She's staying with you.")
			return true, L.PREG.married_stay
		end
		h.why = "She's pregnant, and she's staying with her husband. She ended things."
		M.exit(h, sim.sidx() + 18)
		sim.log(w.first .. ": " .. h.why)
		return false, L.PREG.married
	end
	local keep = (SERIOUS[w.wants] or W.has(w, "HOMELY")) and 0.9 or (light(w) and 0.35 or 0.55)
	if ans == "in" then keep = keep + 0.15 end
	-- an unmarried Indian woman keeps it only if you'll marry her; otherwise, almost always, she quietly doesn't
	if desi_unmarried(w) then
		keep = ans == "in" and 0.75 or (ans == "support" and 0.08 or 0.04)
	end
	local born = sim.sidx() + 4
	if chance(keep) then
		if ans == "in" then
			h.affection = clamp(h.affection + 12, 0, 100)
			add_kid(w, born, true)
			sim.log(w.first .. " is pregnant. You're in it together.")
			if M.rel(h) ~= "married" then
				h.stage = "exclusive"; h.rel = "engaged"; h.named = true
				return true, L.PREG.keep_in .. " The wedding is this Wedding season."
			end
			return true, L.PREG.keep_in
		elseif ans == "support" then
			h.affection = clamp(h.affection + (SERIOUS[w.wants] and -8 or 3), 0, 100)
			add_kid(w, born, COMMITTED[M.rel(h)] or false)
			sim.log(w.first .. " is having your baby.")
			return true, SERIOUS[w.wants] and L.PREG.keep_support_hurt or L.PREG.keep_support
		end
		-- no, silence, or she'd already gone: she does it without you, and you pay
		add_kid(w, born, false)
		local line = ans == nil and L.PREG.keep_gone or (ans == "silent" and L.PREG.keep_silent or L.PREG.keep_no)
		if h.stage ~= "gone" then
			h.why = "She's having your baby, without you."
			M.exit(h, sim.sidx() + 18)
		end
		sim.gain("rep", -6)
		if W.has(w, "BOLD") or W.has(w, "WILD") then
			sim.gain("rep", -6); sim.gain("fame", 1)
			line = line .. " She didn't keep quiet about it, either."
		end
		sim.log(w.first .. " is having your baby. You'll pay support.")
		return false, line
	end
	-- her decision not to continue
	if ans == "in" then h.affection = clamp(h.affection + 3, 0, 100); return true, L.PREG.not_in
	elseif ans == "support" then h.affection = clamp(h.affection + 6, 0, 100); return true, L.PREG.not_support
	elseif ans == nil then return true, L.PREG.not_gone end
	h.affection = clamp(h.affection - 8, 0, 100)
	return false, L.PREG.not_no
end

M.CHILD_HOME, M.CHILD_SUPPORT = 50000, 30000
function M.kids_born()
	local n = 0
	for _, k in ipairs(st().player.kids or {}) do if k.born <= sim.sidx() and not k.illicit then n = n + 1 end end
	return n
end
-- your children with one woman: born, raised as her husband's, on the way (1.3)
function M.kids_with(id)
	local born, illicit, coming = 0, 0, 0
	for _, k in ipairs(st().player.kids or {}) do
		if k.mom == id then
			if k.born > sim.sidx() then coming = coming + 1
			elseif k.illicit then illicit = illicit + 1
			else born = born + 1 end
		end
	end
	return born, illicit, coming
end
-- (1.9.1) her own children, not yours: from her backstory where it says, her daughter if she's in the cast,
-- otherwise some older married women have one or two
local OWN_KIDS = { w44 = 2, w71 = 1, w80 = 1, w92 = 1, w94 = 2, w95 = 1, w42 = 1, w41 = 1, w68 = 1, w91 = 1 }
function M.her_kids(w)
	local n = OWN_KIDS[w.id]
	if not n then
		n = 0
		local x = 0; for i = 1, #w.id do x = x * 31 + w.id:byte(i) end
		if w.status == "married" and M.age(w) >= 33 then n = (x % 10 < 6) and (x % 3 == 0 and 2 or 1) or 0
		elseif (w.status == "divorced" or w.status == "separated") and M.age(w) >= 35 then n = (x % 10 < 4) and 1 or 0 end
	end
	if w.kid then n = math.max(n, 1) end   -- a story change gave her a child
	return n
end
function M.kids_line(w)
	local own = M.her_kids(w)
	local kb, ki, kc = M.kids_with(w.id)
	local parts = {}
	if own > 0 then table.insert(parts, own .. " of her own") end
	if kb + ki > 0 then table.insert(parts, (kb + ki) .. " with you" .. (ki > 0 and (" (" .. ki .. " raised as his)") or "")) end
	if kc > 0 then table.insert(parts, kc .. " on the way") end
	if #parts == 0 then return "None", false end
	return table.concat(parts, " · "), kb + ki + kc > 0
end
-- children raised as someone else's
function M.kids_illicit()
	local n = 0
	for _, k in ipairs(st().player.kids or {}) do if k.born <= sim.sidx() and k.illicit then n = n + 1 end end
	return n
end
function M.kids_coming()
	local n = 0
	for _, k in ipairs(st().player.kids or {}) do if k.born > sim.sidx() then n = n + 1 end end
	return n
end

function M.meet_family(id)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if h.affection < 70 or h.stage ~= "exclusive" then
		h.affection = clamp(h.affection - 2, 0, 100)
		return false, L.FAMILY_EARLY
	end
	sim.spend_evening(1); with_her(h)
	h.met_family = true
	local p = s.player
	local sc = p.rung * 6 + p.stats.rep * 0.5 + rnd(-20, 20)
	local k = (W.has(w, "HOMELY") or w.wants == "marriage") and 2 or 1
	if sc >= 45 then
		h.affection = clamp(h.affection + 8 * k, 0, 100)
		sim.gain("rep", 3)
		return true, pick(L.FAMILY_GOOD)
	end
	h.affection = clamp(h.affection - 4, 0, 100)
	sim.gain("stress", 5)
	return false, pick(L.FAMILY_BAD)
end

-- what you can offer her, and whether each is open yet (with the reason when it isn't)
function M.define_options(id)
	local w, h = W.by_id[id], M.h(id)
	local r = M.rel(h)
	local o = {}
	if r ~= "casual" and not COMMITTED[r] then table.insert(o, { "casual", "Keep it casual", "No labels, no pressure." }) end
	if not st().janta and r ~= "fwb" and not COMMITTED[r] then
		table.insert(o, { "fwb", "Friends with benefits", h.intimate and "Just the fun part." or "Only once you've slept together.", h.intimate })
	end
	if not COMMITTED[r] then table.insert(o, { "exclusive", "Be exclusive", "Just the two of you.", h.affection >= 60 and h.dates >= 3 }) end
	if r == "exclusive" then table.insert(o, { "livein", "Move in together", "Needs a deep bond (5+ dates).", h.affection >= 75 and h.dates >= 5 }) end
	if r == "exclusive" or r == "livein" then table.insert(o, { "propose", "Propose (ring " .. sim.money(200000) .. ")", "Only if she's all in.", h.affection >= 80 }) end
	table.insert(o, { "end", "End it", "Walk away." })
	return o
end

------------------------------------------------------------------ leaving (0.8.4, owner's rules)
-- for the first two years nobody leaves the game: a woman who ends things goes back to the app
function M.early() return sim.sidx() - (st().arc0 or 0) < 12 end
local function exit(h, back)
	if M.early() then
		h.stage = "pool"
		h.back = math.min(back, sim.sidx() + 2)
		h.msgs, h.turn, h.hook, h.yes, h.rel, h.away = {}, nil, nil, false, nil, nil
		h.interest = 0
	else
		h.stage = "gone"
		h.back = back
	end
end
M.exit = exit
-- she's about to end it. If you're together and she still cares, she tells you first,
-- and you can try to talk her round; lukewarm, she just goes
local function breakup(w, h, why, back, aff_before)
	local cared = (aff_before or h.affection) >= 40
	if (h.stage == "dating" or h.stage == "exclusive") and cared and h.ask ~= "preg" and h.ask ~= "arc" and h.ask ~= "stay" then
		h.ask, h.ask_from = "stay", sim.sidx()
		h.stay = { why = why, back = back, aff = aff_before or h.affection }
		M.notify(w, pick(L.STAY_ASK))
		return false
	end
	h.why = why
	exit(h, back)
	sim.log(w.first .. ": " .. why)
	return true
end
M.breakup = breakup
-- how likely she is to stay: love, what you are to each other, and how much you've shared
local REL_HOLD = { married = 0.35, engaged = 0.35, livein = 0.3, exclusive = 0.25, dating = 0.12, fwb = 0.05, casual = 0.05 }
local function hold(h, aff, rel)
	local momentum = math.min(0.25, ((h.good or 0) + (h.nights or 0)) / 40)
	return clamp(aff / 100 * 0.55 + (REL_HOLD[rel] or 0.1) + momentum + (h.pull or 0) / 500 - 0.15, 0.05, 0.95)
end
local function odds_word(p) return p >= 0.65 and "good" or (p >= 0.4 and "fair" or "slim") end
function M.stay_odds(id) local h = M.h(id); local sv = h.stay or {}; return odds_word(hold(h, sv.aff or h.affection, M.rel(h))) end
function M.convince(id, try)
	local w, h = W.by_id[id], M.h(id)
	local sv = h.stay or { why = "She ended it.", back = sim.sidx() + 6, aff = h.affection }
	h.ask, h.stay = nil, nil
	if try then
		sim.spend_evening(1)
		if chance(hold(h, sv.aff, M.rel(h))) then
			h.affection = math.max(h.affection, 50)
			sim.log(w.first .. " stayed.")
			return true, pick(L.STAY_YES)
		end
	end
	h.why = sv.why
	exit(h, sv.back)
	sim.log(w.first .. ": " .. sv.why)
	return false, try and pick(L.STAY_NO) or "You let her go."
end

-- she left because you cheated: you can try to win her back, a few times
local function cheated(h) return h.stage == "gone" and h.why and (h.why:find("cheat") or h.why:find("the others")) ~= nil end
function M.can_win_back(id)
	local h = M.h(id)
	return h and cheated(h) and not h.blocked and sim.sidx() >= (h.winback_next or ((h.cheat_at or 0) + 1))
end
function M.win_back_odds(id)
	local h = M.h(id)
	local p = hold(h, h.cheat_aff or 60, h.cheat_rel or "dating") * 0.7 + (st().player.stats.rep - 50) / 300 - (h.winback_tries or 0) * 0.1
	return clamp(p, 0.05, 0.8)
end
function M.win_back(id)
	local w, h = W.by_id[id], M.h(id)
	local p = st().player
	if p.money < 25000 then return false, "A grand gesture costs money. You don't have ₹25,000." end
	p.money = p.money - 25000
	sim.spend_evening(1)
	if chance(M.win_back_odds(id)) then
		h.stage, h.rel, h.why, h.back, h.blocked = "dating", nil, nil, 0, nil
		h.affection = 45
		h.winback_tries = nil
		M.notify(w, "One chance. Don't make me regret it.")
		sim.log(w.first .. " took you back.")
		return true, pick(L.WINBACK_YES)
	end
	h.winback_tries = (h.winback_tries or 0) + 1
	h.winback_next = sim.sidx() + 2
	if h.winback_tries >= 3 then
		h.blocked = true
		return false, "She's blocked you everywhere. That's a no, for good."
	end
	return false, pick(L.WINBACK_NO)
end
function M.cheat_mark(h) h.cheat_aff, h.cheat_at, h.cheat_rel = h.affection, sim.sidx(), M.rel(h) end

local function hurt(w, h, by, why)
	local before = h.affection
	h.affection = clamp(h.affection - by, 0, 100)
	if h.affection < 25 then breakup(w, h, why, sim.sidx() + rnd(6, 10), before) end
end

function M.define(id, what)
	local ok, t = M.define_inner(id, what)
	local h = M.h(id)
	if ok and what ~= "end" and (h.stage == "dating" or h.stage == "exclusive") then h.named = true end
	return ok, t
end
function M.define_inner(id, what)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if h.ask and h.ask ~= "preg" then h.ask = nil end
	if what == "casual" then
		if SERIOUS[w.wants] and h.affection >= 50 and (h.pull or 0) < 50 then hurt(w, h, 12, "She wanted more than casual. She left."); return false, L.DEFINE.casual_hurt end
		if SERIOUS[w.wants] then h.rel = "casual"; h.stage = "dating"; return true, "\"I wanted more than this. I know I did.\" She looks at you for a long moment. \"Fine. For now.\"" end
		h.rel = "casual"; h.stage = "dating"
		return true, L.DEFINE.casual_yes
	elseif what == "fwb" then
		if light(w) or (w.sugar and s.player.money > 2000000) then h.rel = "fwb"; h.stage = "dating"; h.fwb_mode = "low"; return true, L.DEFINE.fwb_yes end
		if (h.pull or 0) >= 50 then
			h.rel = "fwb"; h.stage = "dating"
			-- (1.5) she believes she can tame you
			h.fwb_mode, h.tame_until = "high", sim.sidx() + rnd(3, 4)
			return true, "\"This isn't what I wanted.\" She sighs. \"But I can't stay away from you either. Fine.\" Something in her face says: for now."
		end
		hurt(w, h, 15, "You offered her less than she wanted. She left.")
		return false, L.DEFINE.fwb_hurt
	elseif what == "exclusive" then
		local okc, why = RG.commit_check(w, h, "exclusive")
		if not okc and h.affection < 90 then h.affection = clamp(h.affection - 2, 0, 100); return false, why end
		local ok, line = M.ask_exclusive(id)
		return ok, "\"" .. line .. "\""
	elseif what == "livein" then
		if w.wants == "discreet" then return false, L.DEFINE.married_no end
		local okc, why = RG.commit_check(w, h, "livein")
		if not okc then h.affection = clamp(h.affection - 2, 0, 100); return false, why end
		local ok = (SERIOUS[w.wants] and h.affection + rnd(-8, 8) >= 75) or (w.wants == "unsure" and h.affection >= 88)
		if ok then
			h.rel = "livein"
			sim.log("You moved in with " .. w.first .. ".")
			sim.gain("stress", -6)
			return true, L.DEFINE.livein_yes
		end
		h.affection = clamp(h.affection - 6, 0, 100)
		return false, L.DEFINE.livein_no
	elseif what == "propose" then
		if s.player.money < 200000 then return false, "You can't afford a ring yet (" .. sim.money(200000) .. ")." end
		if w.wants == "discreet" then return false, L.DEFINE.married_no end
		local okc, why = RG.commit_check(w, h, "propose")
		if not okc then h.affection = clamp(h.affection - 3, 0, 100); return false, why end
		s.player.money = s.player.money - 200000
		local ok = (w.wants == "marriage" or w.wants == "long" or w.wants == "seen") and h.affection + rnd(-10, 8) >= 82
		if ok then
			h.rel = "engaged"
			sim.log("Engaged to " .. w.first .. ". The wedding is this Wedding season.")
			sim.toast("Engaged to " .. w.first .. "!", "love")
			return true, L.DEFINE.propose_yes .. " The wedding will be in Wedding season."
		end
		s.player.money = s.player.money + 150000          -- the jeweller takes the ring back, at a loss
		hurt(w, h, 20, "You proposed. She said no, and then she left.")
		return false, L.DEFINE.propose_no
	elseif what == "end" then
		local line = h.affection >= 70 and (W.has(w, "BOLD") and L.BREAKUP.angry or L.BREAKUP.hurt) or L.BREAKUP.fine
		h.why = "You ended it."
		exit(h, sim.sidx() + rnd(6, 12))
		sim.log("You ended things with " .. w.first .. ".")
		if h.affection >= 70 then sim.gain("rep", -2) end
		return true, line
	end
end

-- her questions: "where is this going?" and the like
function M.answer_ask(id, yes)
	local w, h = W.by_id[id], M.h(id)
	local a = h.ask
	h.ask = nil
	if a == "gift" then
		if not yes then h.affection = clamp(h.affection - 6, 0, 100) end
		return yes, yes and "Pick something from Give a gift." or "\"Okay. Noted.\""
	end
	if yes then
		if a == "exclusive" then
			h.stage = "exclusive"; h.rel = "exclusive"; h.named = true
			sim.log("You and " .. w.first .. " are exclusive.")
			return true, "\"Good. Just us, then.\""
		elseif a == "livein" then
			h.rel = "livein"; sim.log("You moved in with " .. w.first .. ".")
			return true, L.DEFINE.livein_yes
		elseif a == "propose" then
			return M.define(id, "propose")
		end
	end
	hurt(w, h, a == "propose" and 18 or 12, "She asked where it was going. Your answer was no. She left.")
	return false, "\"Okay. At least I know.\""
end

-- the wedding, at the end of Wedding season
function M.weddings(s)
	local out = {}
	if s.season ~= 6 then return out end
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage == "exclusive" and h.rel == "engaged" then
			local cost = 1000000
			s.player.money = s.player.money - cost
			h.rel = "married"
			sim.gain("rep", 5); sim.gain("stress", -10)
			sim.log("Married " .. w.first .. ".")
			table.insert(out, "You married " .. w.first .. ". The wedding cost " .. sim.money(cost) .. ", and it was worth it.")
			sim.toast("Married " .. w.first .. "!", "love")
		end
	end
	return out
end

-- her side, at the start of a season: she asks for things
function M.her_asks(s)
	local chaos = ({ 0.6, 1, 1.5 })[s.chaos or 2]
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.ask and h.ask_from and h.ask_from < sim.sidx() - 1 then
			-- you never answered
			local was = h.ask
			h.ask = nil
			if was == "leave" then
				h.ask = "leave"
				M.answer_leave(w.id, "wait")
			elseif was == "toy" then
				h.ask = "toy"
				local _, line = M.answer_toy(w.id, "no")
				M.notify(w, line)
			elseif was == "stay" then
				h.ask = "stay"
				local _, line = M.convince(w.id, false)
				M.notify(w, h.why or line)
			elseif was == "arc" then
				h.ask = "arc"
				local _, line = M.arc_answer(w.id, 99)
				M.notify(w, line)
			elseif was == "preg" then
				local _, line = M.preg_decide(w.id, "silent")
				M.notify(w, line)
			elseif was ~= "gift" then hurt(w, h, 12, "She asked where it was going and you never answered. She left.") end
		end
		if not h.ask and (h.stage == "dating" or h.stage == "exclusive") then
			local r = M.rel(h)
			local want
			if (r == "dating" or r == "casual") and SERIOUS[w.wants] and h.dates >= 4 and h.affection >= 60 and chance(0.35 * chaos) then want = "exclusive"
			elseif r == "exclusive" and SERIOUS[w.wants] and h.dates >= 8 and h.affection >= 85 and chance(0.25 * chaos) then want = "livein"
			elseif r == "livein" and (w.wants == "marriage" or W.has(w, "HOMELY")) and h.affection >= 88 and chance(0.25 * chaos) then want = "propose"
			end
			if want then
				h.ask, h.ask_from = want, sim.sidx()
				M.notify(w, L.HER_ASK[want])
			end
		end
	end
end

------------------------------------------------------------------ the season turns
function M.season_end(s)
	local out = {}
	local n = 0
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and not h.away then
			n = n + 1
			local need = NEED[M.rel(h)] or 1
			local miss = need - (h.dates_season or 0)
			if miss > 0 then
				h.affection = clamp(h.affection - 12 * miss, 0, 100)
				if h.affection < 20 then
					if breakup(w, h, "You were never around. She ended it.", sim.sidx() + rnd(4, 8), h.affection + 12 * miss) then
						table.insert(out, w.first .. " ended it. You were never around.")
						M.notify(w, h.why)
					else
						table.insert(out, w.first .. " is thinking of ending it. She's waiting to hear from you.")
					end
				else
					table.insert(out, w.first .. " missed you this season.")
					M.notify(w, "You've been busy, huh?")
				end
			end
			h.dates_season = 0
		end
		if h.inv then
			h.affection = clamp(h.affection - 5, 0, 100)
			table.insert(out, w.first .. " messaged you and never heard back.")
			h.inv = nil
		end
		h.nights_s, h.talk_s, h.friends_s, h.real_s, h.inv_n = 0, 0, nil, 0, 0
	end
	-- children
	local p, cost = s.player, 0
	for _, k in ipairs(p.kids or {}) do
		if k.born <= sim.sidx() and not k.illicit then
			local hm = s.her[k.mom]
			local r = M.rel(hm)
			local home = hm.stage == "exclusive" and (r == "married" or r == "livein" or r == "engaged")
			cost = cost + (home and M.CHILD_HOME or M.CHILD_SUPPORT)
		end
	end
	if cost > 0 then
		p.money = p.money - cost
		table.insert(out, "Your " .. (M.kids_born() == 1 and "child" or "children") .. ": " .. sim.money(cost) .. " this season.")
	end
	if n > 2 then
		sim.gain("stress", (n - 2) * 3)
		table.insert(out, "Juggling " .. n .. " women is tiring.")
	end
	for _, line in ipairs(M.caught(s)) do table.insert(out, line) end
	for _, line in ipairs(M.weddings(s)) do table.insert(out, line) end
	for _, l in ipairs(STYLE.season(s.player)) do table.insert(out, l) end
	for _, l in ipairs(M.bond_season(s)) do table.insert(out, l) end
	for _, l in ipairs(RG.season(s)) do table.insert(out, l) end
	for _, l in ipairs(WEB.season(s)) do table.insert(out, l) end       -- (1.8) her people
	for _, l in ipairs(LIFE.season(s)) do table.insert(out, l) end      -- (1.8) her life
	SC.season(s)                                                          -- (1.9) time apart rekindles
	POWER.season(s)                                                       -- (1.10) the women at the top
	for _, l in ipairs(M.plan_trips(s)) do table.insert(out, l) end
	for _, l in ipairs(M.his_window(s)) do table.insert(out, l) end
	for _, l in ipairs(M.watch_season(s)) do table.insert(out, l) end
	for _, l in ipairs(M.family_season(s)) do table.insert(out, l) end
	for _, l in ipairs(M.temp_season(s)) do table.insert(out, l) end
	for _, l in ipairs(M.fwb_season(s)) do table.insert(out, l) end
	M.pause_season(s)
	if M.on_meet_season then for _, l in ipairs(M.on_meet_season(s) or {}) do table.insert(out, l) end end
	return out
end

-- seeing others while she thinks you're hers: each season there's a chance she finds out
function M.caught(s)
	local out = {}
	local seeing = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		-- (1.5) a low-key friend with benefits keeps it to herself: she doesn't count, and she won't tell
		if (h.stage == "dating" or h.stage == "exclusive") and h.fwb_mode ~= "low" and M.role(w, h) ~= "yaar" then table.insert(seeing, w) end
		if (h.stage == "dating" or h.stage == "exclusive") and M.role(w, h) == "yaar" then s._yaar = true end
	end
	if #seeing < 2 then return out end
	local chaos = ({ 0.6, 1, 1.5 })[s.chaos or 2] * (sim.trait("casanova") and 0.5 or 1) * (s._yaar and 0.7 or 1)
	s._yaar = nil
	for _, w in ipairs(seeing) do
		local h = s.her[w.id]
		local close = (M.rel(h) == "livein" or M.rel(h) == "married") and 2 or 1
		if h.stage == "exclusive" and chance(math.min(0.75, 0.12 * close * (#seeing - 1) * chaos)) then
			-- what she does depends on who she is, how deep she's in, and luck
			local r = math.random()
			if h.affection >= 85 and r < 0.35 then
				h.affection = h.affection - 20
				table.insert(out, w.first .. " found out about the others. She's hurt, but she's staying.")
				M.notify(w, "I know about the others. I'm not going anywhere. Yet.")
			elseif (W.has(w, "BOLD") or W.has(w, "WILD")) and r < 0.6 then
				M.cheat_mark(h); h.stage = "gone"; h.why = "She caught you cheating and called you out online."
				h.back = sim.sidx() + 12
				sim.gain("rep", -12); sim.gain("fame", 2)
				table.insert(out, w.first .. " caught you cheating and posted about it. Your reputation took a hit.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			elseif r < 0.75 then
				M.cheat_mark(h); h.stage = "gone"; h.why = "She caught you cheating and told the others."
				h.back = sim.sidx() + 12
				for _, o in ipairs(seeing) do
					if o ~= w then local ho = s.her[o.id]; ho.affection = clamp(ho.affection - 30, 0, 100) end
				end
				table.insert(out, w.first .. " caught you cheating and messaged the other women you're seeing.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			else
				M.cheat_mark(h); h.stage = "gone"; h.why = "She found out about the others and left without a word."
				h.back = sim.sidx() + 12
				table.insert(out, w.first .. " found out about the others and quietly left.")
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			end
			if h.stage == "gone" and M.rel(h) == "married" then
				local lose = math.floor(math.max(0, s.player.money) * 0.3)
				s.player.money = s.player.money - lose
				table.insert(out, "The divorce cost you " .. sim.money(lose) .. ".")
				sim.log("Divorced " .. w.first .. ".")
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
				if not s.app_paused then M.unmatch(w, "She started seeing someone else and unmatched you.") end
			elseif h.stage == "dating" and not M.ARCS[w.id] and not M.early() and not h.leave_at and chance(0.02 * chaos) then
				-- decided now, happens in three seasons (1.4): so it can be seen coming
				h.leave_at, h.leave_why = sim.sidx() + 3, "She got a job in Bangalore and moved."
			end
			if h.leave_at and sim.sidx() >= h.leave_at and h.stage ~= "gone" then
				h.stage = "gone"
				h.why = h.leave_why or "She moved away."
				h.back = sim.sidx() + 12
				h.leave_at, h.leave_why = nil, nil
				M.notify(w, h.why)
				sim.log(w.first .. ": " .. h.why)
			end
		elseif h.stage == "gone" and (h.back or 0) <= sim.sidx() and h.walk_back then
			-- (1.5) she walks back in: married now, or just curious
			local wb = h.walk_back
			h.walk_back = nil
			if wb == "married" then M.change_profile(w, h, { status = "married", wants = "discreet", says = "discreet" }) end
			h.stage, h.matched, h.turn = "matched", true, "me"
			h.affection = math.max(h.affection or 0, 60)
			h.msgs = h.msgs or {}
			local line = wb == "married" and "I'm married now. I know. I still think about you. Can we be careful?" or "Hey stranger. I wasn't going to message. I'm messaging."
			table.insert(h.msgs, { f = "her", t = line })
			h.hook = { topic = "open", text = line }
			note(h, wb == "married" and "She came back, married, wanting it discreet." or "She drifted away, then came back.")
			M.notify(w, line)
		elseif h.stage == "gone" and (h.back or 0) <= sim.sidx() then
			-- she's back on the app, a little changed
			h.stage = "pool"
			h.interest, h.affection, h.exch, h.dates, h.good = 0, 0, 0, 0, 0
			h.msgs, h.turn, h.hook, h.yes, h.ghost = {}, nil, nil, false, false
		elseif h.stage == "pool" and not M.ARCS[w.id] and chance(0.04 * chaos) then
			h.back = sim.sidx() + rnd(2, 4)    -- took a break from the app
		end
	end
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.preg and not h.preg.told and h.preg.tell <= sim.sidx() then
			h.preg.told = true
			if (h.stage == "dating" or h.stage == "exclusive") and h.ask ~= "preg" then
				h.ask, h.ask_from = "preg", sim.sidx()
				h.inv = nil
				M.notify(w, L.HER_ASK.preg)
			else
				local _, line = M.preg_decide(w.id, nil)
				M.notify(w, line)
				sim.toast(w.first .. " has news. Check her notes.", "love")
			end
		end
	end
	for _, k in ipairs(s.player.kids or {}) do
		if k.born == sim.sidx() then
			local w = W.by_id[k.mom]
			sim.toast("A baby! " .. w.first .. " gave birth.", "love")
			sim.log("Your baby was born. " .. w.first .. " is the mother.")
			M.notify(w, "Say hello to your baby.")
		end
	end
	for _, w in ipairs(W.list) do local h = s.her[w.id]; if h.km then h.km = clamp(h.km + math.random(-2, 2), 1, 30) end end
	M.run_arcs(s)
	M.her_asks(s)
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
M.PUBLIC = { "p1", "p2", "p3" }
M.LOCKED = { "u1", "u2", "u3", "u4", "u5" }
-- what earns each private photo (0.5.0): good dates, nights together, naming what you are
M.UNLOCK = { u1 = { "good", 1, "First good date" }, u2 = { "nights", 1, "First night" }, u3 = { "named", 1, "Make it official" },
	u4 = { "good", 5, "5 good dates" }, u5 = { "nights", 5, "5 nights" } }
function M.photo_id(id, slot) return id .. "_" .. slot end
local function earned(h, slot)
	local u = M.UNLOCK[slot]
	if not u then return true end
	local n = u[1] == "good" and (h.good or 0) or (u[1] == "nights" and (h.nights or 0) or (h.named and 1 or 0))
	return n >= u[2]
end
M.earned = earned
function M.can_see(id, slot)
	if not M.UNLOCK[slot] then return true end
	local w, h = W.by_id[id], M.h(id)
	if not earned(h, slot) then return false end
	if st().janta then return false end -- (1.5.1) every private photo can be bold now, the 19-21s included
	return true
end
-- private photos she's sent since you last looked (for the "she sent you a photo" moment)
function M.fresh_unlocks()
	local out = {}
	for _, w in ipairs(W.list) do
		local h = st().her[w.id]
		h.seen_u = h.seen_u or {}
		for _, slot in ipairs(M.LOCKED) do
			if not h.seen_u[slot] and M.can_see(w.id, slot) then
				h.seen_u[slot] = true
				table.insert(out, { id = w.id, slot = slot })
			end
		end
	end
	return out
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

------------------------------------------------------------------ lives of their own (0.6.0)
local ARCS = require("game.arcs")
M.ARCS = ARCS
local OVF = { "work", "edu", "status", "says", "wants", "kid" }

-- her profile as her life has changed it (kept in the save, laid over the written data)
local function apply_ov(w, h)
	if not w._orig then
		w._orig = {}
		for _, k in ipairs(OVF) do w._orig[k] = w[k] or false end
	end
	for _, k in ipairs(OVF) do
		local v = h.ov and h.ov[k]
		if v ~= nil then w[k] = v else w[k] = w._orig[k] or nil end
	end
end
function M.restore_all()
	for _, w in ipairs(W.list) do
		if w._orig then for _, k in ipairs(OVF) do w[k] = w._orig[k] or nil end end
	end
end
local function change(w, h, c)
	if not c then return end
	h.ov = h.ov or {}
	for k, v in pairs(c) do h.ov[k] = v end
	apply_ov(w, h)
end
M.change_profile = change

local function flag(w, h, name)
	h.flags = h.flags or {}
	if name == "cheated" then return h.why and h.why:find("cheat") ~= nil end
	return h.flags[name] == true
end

-- set up one woman (new games, and women added after a save was made)
function M.init_her(s, w, used)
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
		ready_after = pick(M.READY), intimate = false, msgs = {}, notes = {}, ev = {}, unlocked = {},
		bar = bar, lo = lo, hi = hi, chem = rnd(-6, 6), back = 0, flags = {},
		profile = { prompts = M.make_profile(w, used or {}), photos = { "p1", "p2", "p3" } },
	}
	if w.n > 50 then s.her[w.id].late = true end        -- joined the cast later; arrives once her photos exist
end

-- after loading a save: new women, overrides, ages
function M.on_load(s)
	if not s.her then return end
	M.restore_all()
	s.arc0 = s.arc0 or sim.sidx()
	for _, w in ipairs(W.list) do
		if not s.her[w.id] then M.init_her(s, w) end
		local h = s.her[w.id]
		-- 0.8.4: before year 3, only cheating takes a woman out of the game
		if h.stage == "gone" and M.early() and not cheated(h) and not h.ask and not h.walk_back then M.exit(h, h.back or sim.sidx() + 2) end
		if h.met_year == nil and h.stage ~= "pool" then h.met_year = s.start_year end
		if h.ov then apply_ov(w, h) end
	end
end

-- she's long-distance: still yours, but not here
function M.away(id) local h = M.h(id); return h and h.away end

local function told(w, h, text)
	if not text then return end
	if h.met_year then
		M.notify(w, text)
		sim.log(text)
	end
end

local function leave_app(w, h, why, change_c)
	if change_c then change(w, h, change_c) end
	h.stage = "gone"
	h.why = why
	h.back = 99999                -- her story brings her back, not the clock
	h.flags.left = true
	h.away = nil
end

-- what a beat does, with your answer if you gave one
local function run(w, h, b, opt)
	local o = opt and opt[2] or {}
	local s = st()
	local was_with = M.together(w.id) or h.away
	if o.aff then h.affection = clamp(h.affection + o.aff, 0, 100) end
	if o.money then s.player.money = s.player.money + o.money end
	if o.flag then h.flags[o.flag] = true end
	if o.rel and (h.stage == "dating" or h.stage == "exclusive") then
		h.stage = "exclusive"; h.rel = o.rel; h.named = true
		if o.rel == "engaged" then sim.log("Engaged to " .. w.first .. ".") end
	end
	-- the news itself (some news only comes true sometimes)
	local news = b.news
	if b.odds and not chance(b.odds) then news = b.fail
	elseif b.effect then
		local e = b.effect
		if e.fame then sim.gain("fame", e.fame) end
		if e.rep then sim.gain("rep", e.rep) end
		if e.money then s.player.money = s.player.money + e.money end
		if e.perf then s.player.perf = s.player.perf + e.perf end
	end
	if b.leave then
		if o.stay then
			-- she stays; nothing else changes
		elseif was_with and (o.ld or not b.ask) then
			h.away = true
			h.flags.ld = true
			h.why = b.leave.why
		elseif was_with then
			leave_app(w, h, b.leave.why, b.change)
		else
			leave_app(w, h, b.leave.why, b.change)
		end
	elseif b.change then
		change(w, h, b.change)
	end
	if o.done and not b.leave and h.stage ~= "gone" then
		h.stage = "gone"; h.why = "It's over between you."; h.back = sim.sidx() + rnd(6, 10)
	end
	if not b.ask then told(w, h, news) end
	return o.line
end

-- her clock ticks: called at the start of each season
function M.run_arcs(s)
	local now0 = sim.sidx() - (s.arc0 or 0) - (s.pause_n or 0)
	for id, arc in pairs(ARCS) do
		if not arc.off then
			local first = 99
			for _, b in ipairs(arc.beats) do if b.leave and b.at < first then first = b.at end end
			arc.off, arc.first = math.max(0, 12 - first), first
		end
		local now = now0
		local w, h = W.by_id[id], s.her[id]
		if w and h and W.has_photos(w) then
			h.flags = h.flags or {}
			h.arc_done = h.arc_done or {}
			-- long distance can break
			if h.away and not (h.stage == "dating" or h.stage == "exclusive") then h.away = nil end
			if h.away and chance(h.affection >= 75 and 0.03 or 0.08) then
				told(w, h, "Long distance got too long. " .. w.first .. " ended it.")
				leave_app(w, h, "Long distance got too long. She ended it.")
			end
			for i, b in ipairs(arc.beats) do
				local key = tostring(i)
				if not h.arc_done[key] and b.at + (b.at >= arc.first and arc.off or 0) <= now then
					h.arc_done[key] = true
					local ok = true
					if b.need and not flag(w, h, b.need) then ok = false end
					if b.never and flag(w, h, b.never) then ok = false end
					local together = M.together(id) or h.away
					if b.with == true and not together then ok = false end
					if b.with == false and together then ok = false end
					if b.back and not (h.flags.left or h.away) then ok = false end
					if ok and b.ldtest then
						if h.away and h.affection < b.ldtest then
							told(w, h, b.news .. " She ended it with you.")
							leave_app(w, h, "She met someone in Patiala.")
						end
						ok = false
					end
					if ok then
						if b.back then
							if h.away then
								h.away = nil
								change(w, h, b.ld_change or b.change)
								M.notify(w, b.ld_news or ("I'm home. " .. b.back))
								sim.log(w.first .. " is home.")
							else
								change(w, h, b.change)
								h.stage = "pool"
								h.interest, h.affection, h.exch, h.dates, h.good = 0, 0, 0, 0, 0
								h.msgs, h.turn, h.hook, h.yes, h.ghost = {}, nil, nil, false, false
								h.badge, h.badge_until = b.back, sim.sidx() + 4
								h.rel, h.named, h.intimate, h.nights, h.inv, h.ask = nil, nil, false, 0, nil, nil
								h.met_year = s.year          -- a new start; she ages with you again from here
								told(w, h, b.news)
								if h.flags.left and h.notes then table.insert(h.notes, 1, "Back on the app: " .. b.back) end
							end
							h.flags.left = nil
						elseif b.ask and (M.together(id) or h.away) and h.ask ~= "preg" then
							h.ask, h.ask_from, h.arc_q = "arc", sim.sidx(), i
							M.notify(w, b.ask.q)
						else
							run(w, h, b, nil)
						end
					end
				end
			end
		end
	end
	-- the women who joined later arrive once their photos are in, a few at a time
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.late and W.has_photos(w) and not h.arrive then
			-- (1.5) a daughter on the app from the start, or one who joins in year 3; a visitor any time, here a year or two
			if w.joins == "start" then h.arrive = sim.sidx()
			elseif w.joins == "y3" then h.arrive = math.max(sim.sidx(), (s.arc0 or 0) + 12 + rnd(0, 2))
			else h.arrive = sim.sidx() + rnd(0, 12) end
			if w.temp then h.leave_at, h.leave_why = h.arrive + rnd(6, 12), "Her time in India was up. She flew home." end
		end
		if h.arrive and h.arrive == sim.sidx() then h.badge, h.badge_until = "New on the app", sim.sidx() + 4 end
	end
end

-- the question her story asked you
function M.arc_q(id)
	local h = M.h(id)
	local arc = ARCS[id]
	if h.ask ~= "arc" or not arc then return nil end
	return arc.beats[h.arc_q]
end
function M.arc_answer(id, i)
	local w, h = W.by_id[id], M.h(id)
	local b = M.arc_q(id)
	h.ask, h.arc_q = nil, nil
	if not b then return false, "" end
	local opt = b.ask.opts[i] or b.ask.opts[#b.ask.opts]
	local line = run(w, h, b, opt)
	return (opt[2].aff or 0) >= 0, (line or "") .. (b.news and ("\n\n" .. b.news) or "")
end

-- her badge on the app ("New", "Back on the app ...")
function M.badge(id)
	local h = M.h(id)
	if h and h.badge and (h.badge_until or 0) >= sim.sidx() then return h.badge end
	return nil
end

-- what a long talk can surface about a story woman: what she wants, then her fear, then her secret
function M.arc_talk(w, h)
	local arc = ARCS[w.id]
	if not arc then return nil end
	h.flags = h.flags or {}
	for _, k in ipairs({ "want", "fear", "secret" }) do
		if not h.flags["t_" .. k] then
			h.flags["t_" .. k] = true
			local line = k == "want" and ("What she's working towards: " .. arc.want) or arc[k]
			note(h, line)
			if k == "secret" then
				for tid, tie in pairs(arc.ties) do
					local tw = W.by_id[tid]
					if tw then note(h, tw.first .. ": " .. tie) end
				end
			end
			return line
		end
	end
	return nil
end

------------------------------------------------------------------ how she sees you (1.0 slice 5)
local BO = require("game.bond")
M.BO = BO
local short_of
-- which title fits. Her life first (married? wants marriage? older? divorced?), then the pattern of what
-- you've been to her: care (dates and long talks) against heat (nights), who spoils whom, where.
-- Once she's decided what you are, it holds while it still fits.
local function ctx(w, h)
	local p = st().player
	local k = J.known(h)
	local na = h.night_at or {}
	return {
		p = p, j = J.of(w), k = k, aff = h.affection, pull = h.pull or 0, rel = M.rel(h), na = na,
		gap = M.age(w) - p.age, age = M.age(w),
		care = (h.dates or 0) + (h.talks or 0), heat = h.nights or 0, talks = h.talks or 0,
		married = w.status == "married", after = w.status == "divorced" or w.status == "separated",
		serious = w.wants == "marriage" or w.wants == "long",
		rich = W.has(w, "DRIVEN") or M.age(w) >= 35,
		spoiled = (h.gift_spent or 0),
		all = k.open and k.blind == true and k.hidden and k.drive,
	}
end
local TITLE_RULES = {
	-- married
	{ "hubby", function(w, h, c) return c.married and c.aff >= 75 and (h.dates or 0) >= 5 and c.talks >= 3 and (c.na.marital or 0) >= 1 end },
	{ "indulge", function(w, h, c) return c.married and c.aff >= 60 and (c.gap >= 5 or (c.rich and c.gap >= 2)) and c.spoiled < 30000 end },
	{ "confidant", function(w, h, c) return c.married and c.talks >= 4 and c.talks >= c.heat end },
	{ "detour", function(w, h, c) return c.married and c.heat >= 3 end },
	-- everyone else
	{ "daddy", function(w, h, c) return w.sugar and c.gap <= -5 and c.spoiled >= 100000 end },
	{ "rehearse", function(w, h, c) return not c.married and (c.j.drive == "house" and (c.na.house or 0) >= 2 or (c.na.house or 0) >= 4) end },
	{ "indulge", function(w, h, c) return not c.married and c.rich and c.gap >= 6 and c.aff >= 60 and c.spoiled < 30000 end },
	{ "toy", function(w, h, c) return not c.married and c.gap >= 5 and c.pull >= 40 and not COMMITTED[c.rel] end },
	{ "spring", function(w, h, c) return c.after and c.aff >= 70 end },
	{ "weakness", function(w, h, c) return c.serious and short_of(w, h) and not COMMITTED[c.rel] and c.pull >= 55 end },
	{ "audition", function(w, h, c) return w.wants == "marriage" and short_of(w, h) and (h.dates or 0) >= 3 and c.aff >= 60 end },
	{ "first", function(w, h, c) return c.age <= 23 and c.aff >= 75 end },
	{ "harbour", function(w, h, c) return c.j.drive == "cared" and c.aff >= 70 end },
	{ "equal", function(w, h, c) return W.has(w, "DRIVEN") and (c.p.rung or 0) >= 6 and c.aff >= 70 end },
	{ "plusone", function(w, h, c) return (c.j.drive == "seen" or W.has(w, "SEDUCTIVE")) and STYLE.score() >= 55 end },
	{ "person", function(w, h, c) return not c.married and c.aff >= 90 and c.pull >= 70 and c.all and COMMITTED[c.rel] end },
	{ "mistake", function(w, h, c) return (c.rel == "casual" or c.rel == "fwb" or c.rel == nil) and c.heat > c.care and c.heat >= 3 end },
	{ "holder", function(w, h, c) return c.aff < 45 end },
}
local RULE = {}
for _, r in ipairs(TITLE_RULES) do RULE[r[1]] = RULE[r[1]] or {}; table.insert(RULE[r[1]], r[2]) end
local function fits(id, w, h, c)
	for _, f in ipairs(RULE[id] or {}) do if f(w, h, c) then return true end end
	return false
end
function M.title_for(w, h)
	if not (h.stage == "dating" or h.stage == "exclusive") then return nil end
	local c = ctx(w, h)
	-- she doesn't change her mind about you every season; only when it stops fitting, or you've become her person
	if h.title and BO.TITLES[h.title] and fits(h.title, w, h, c) then return h.title end
	for _, r in ipairs(TITLE_RULES) do if r[2](w, h, c) then return r[1] end end
	return nil
end
function M.title(id) local h = M.h(id); return h.title and BO.TITLES[h.title] end
function M.nick(id) return M.h(id).nick end
function M.pull_word(h)
	local p = h.pull or 0
	return p >= 80 and "She can't stay away" or (p >= 55 and "Strong" or (p >= 25 and "Growing" or (p > 0 and "Faint" or nil)))
end
-- wants more than you're giving her?
short_of = function(w, h)
	local rel = M.rel(h)
	if w.wants == "marriage" then return rel ~= "engaged" and rel ~= "married" end
	if w.wants == "long" then return not COMMITTED[rel] end
	return false
end
M.short_of = short_of
function M.answer_toy(id, how)
	local s, w, h = st(), W.by_id[id], M.h(id)
	if how == "commit" then
		if w.wants == "marriage" then
			if s.player.money < 200000 then return false, "You need a ring (" .. sim.money(200000) .. ")." end
			s.player.money = s.player.money - 200000
			h.ask, h.rel, h.stage, h.fuse, h.delays = nil, "engaged", "exclusive", 0, 0
			h.affection = clamp(h.affection + 15, 0, 100)
			sim.log("Engaged to " .. w.first .. ". The wedding is this Wedding season.")
			sim.toast("Engaged to " .. w.first .. "!", "love")
			return true, "She cries before you've finished the question. Yes. The wedding will be in Wedding season."
		end
		h.ask, h.rel, h.stage, h.fuse, h.delays = nil, "exclusive", "exclusive", 0, 0
		h.affection = clamp(h.affection + 10, 0, 100)
		return true, "\"Okay. Okay.\" She's smiling and trying not to. \"Then you're mine. Officially.\""
	elseif how == "soon" then
		h.ask = nil
		h.delays = (h.delays or 0) + 1
		h.fuse = 55
		h.affection = clamp(h.affection - 5, 0, 100)
		return true, "\"Soon.\" She nods slowly. \"I'm going to hold you to that.\""
	end
	h.ask, h.fuse = nil, 0
	h.why = "She asked if she was just a toy to you. She didn't like the answer."
	M.exit(h, sim.sidx() + 10)
	sim.log(w.first .. ": " .. h.why)
	return false, "\"Then I'm done waiting.\" She doesn't cry. That's the worst part."
end
-- the husband he never was: "should I leave him?"
function M.answer_leave(id, how)
	local w, h = W.by_id[id], M.h(id)
	h.ask = nil
	if how == "yes" then
		M.change_profile(w, h, { status = "separated", wants = "marriage" })
		h.rel, h.stage = "exclusive", "exclusive"
		h.affection = clamp(h.affection + 10, 0, 100)
		h.fuse = 0
		note(h, "She left her husband for you.")
		sim.log(w.first .. " left her husband for you.")
		return true, "She leaves that night with one suitcase. \"No more pretending. I want a life with you. Kids, everything.\""
	elseif how == "wait" then
		h.leave_next = sim.sidx() + 6
		h.affection = clamp(h.affection - 3, 0, 100)
		return true, "\"Okay. Not yet.\" She holds your hand a little too tightly."
	end
	h.leave_next = sim.sidx() + 12
	h.affection = clamp(h.affection - 8, 0, 100)
	h.title = nil
	return false, "\"Then I'll stay where I am.\" Something in her closes, very quietly."
end
function M.can_delay(id) local h = M.h(id); return (h.delays or 0) < (((h.pull or 0) >= 80) and 2 or 1) end
-- the next item up from what you wear, that she'd buy
local function gift_for(budget)
	local p = st().player
	for _, cid in ipairs({ math.random() < 0.5 and "watch" or "clothes" }) do
		for _, c in ipairs(STYLE.CATS) do
			if c.id == cid then
				local cur = STYLE.owned(cid)
				local best
				for _, it in ipairs(c.items) do
					if it.pts > (cur and cur.pts or 0) and it.price <= budget and (not best or it.pts > best.pts) then best = it end
				end
				if best then return cid, best end
			end
		end
	end
end
function M.bond_season(s)
	local out = {}
	local p = s.player
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and not h.away then
			-- pull fades a little in a season without a night together
			if (h.nights_s or 0) == 0 and (h.pull or 0) > 0 then h.pull = math.max(0, h.pull - 3) end
			-- how she sees you
			local t = M.title_for(w, h)
			if t ~= h.title then
				h.title, h.title_since = t, sim.sidx()
				if t == "detour" then h.detour_end = sim.sidx() + rnd(6, 10) end
				local tt = t and BO.TITLES[t]
				if tt then
					local list = (ST.foreign(w) and tt.f_nick) or tt.nick
					local nick = list and list[math.random(#list)] or nil
					local line = w.first .. " sees you differently now: " .. tt.name:lower() .. "."
					if h.nick_off and sim.sidx() < h.nick_off then nick = nil end
					if nick and nick ~= h.nick then h.nick = nick; h.nick_new = true; line = line .. " She's started calling you \"" .. nick .. "\"." end
					if not nick then h.nick = nil end
					note(h, tt.line)
					table.insert(out, line)
				else
					h.nick = nil
				end
			end
			-- the fuse: she wants more than you're giving
			local eff = h.title and BO.TITLES[h.title] and BO.TITLES[h.title].effect
			if short_of(w, h) and not h.ask and w.status ~= "married" and M.rel(h) ~= "fwb" and M.role(w, h) ~= "yaar" then
				local rate = math.max(3, 12 - (h.pull or 0) / 8) * RG.fuse_mult(w, h)
				if eff == "fuse_fast" then rate = rate * 1.5 elseif eff == "fuse_slow" then rate = rate * 0.5 end
				h.fuse = (h.fuse or 0) + rate
				if h.fuse >= 70 and not h.fuse_warned then
					h.fuse_warned = true
					table.insert(out, string.format(pick(BO.FUSE_WARN), w.first))
				end
				if h.fuse >= 100 then
					h.ask, h.ask_from = "toy", sim.sidx()
					h.fuse_warned = nil
					M.notify(w, pick(w.wants == "marriage" and BO.TOY_MARRY or BO.TOY_ASK))
					table.insert(out, w.first .. " needs an answer from you. It's on her notes.")
				end
			elseif not short_of(w, h) then
				h.fuse = math.max(0, (h.fuse or 0) - 20)
			end
			-- the husband he never was: in time, she asks if she should leave him
			if eff == "child" and not h.ask and sim.sidx() - (h.title_since or 0) >= 6 and sim.sidx() >= (h.leave_next or 0) then
				h.ask, h.ask_from = "leave", sim.sidx()
				M.notify(w, pick(BO.LEAVE_ASK))
				table.insert(out, w.first .. " has a question for you. It's on her notes.")
			end
			-- her detour: it ends when she said it would, and she lets you see it coming
			if eff == "expiry" and h.detour_end then
				if sim.sidx() == h.detour_end - 1 then table.insert(out, string.format(pick(BO.DETOUR_WARN), w.first)) end
				if sim.sidx() >= h.detour_end and not h.ask then
					local line = pick(BO.DETOUR_END)
					h.why = "Her detour was over. She went back to her life."
					M.exit(h, sim.sidx() + 8)
					h.title, h.nick, h.detour_end = nil, nil, nil
					sim.log(w.first .. ": " .. h.why)
					table.insert(out, w.first .. ": " .. line)
					eff = "ended"
				end
			end
			-- she spoils you
			local giver = eff == "pamper"
			if eff ~= "ended" and (giver and chance(0.4)) or (eff == "pamper_light" and chance(0.2)) or (h.affection >= 75 and chance(0.1)) then
				local budget = h.title == "indulge" and 800000 or (giver and 120000 or 50000)
				local cid, it = gift_for(budget)
				if it then
					p.style[cid] = it.id
					table.insert(out, w.first .. " bought you " .. it.name .. ". " .. pick(BO.GIFT_LINE))
					local ml = STYLE.check_mix(); if ml then table.insert(out, "People have started to read you differently: " .. ml.name .. ".") end
				end
			end
			if eff ~= "ended" and (h.title == "indulge" or h.title == "rehearse" or h.title == "toy") and not h.treat and chance(0.3) then
				h.treat = true
				table.insert(out, w.first .. ": " .. pick(BO.TREAT_LINE))
			end
		end
	end
	return out
end
-- what you call her: she falls into it, laughs it off, or rejects it
function M.can_name(id) local h = M.h(id); return (h.stage == "dating" or h.stage == "exclusive") and sim.sidx() >= (h.name_next or 0) end
function M.name_her(id, nid)
	local w, h = W.by_id[id], M.h(id)
	local j = J.of(w)
	local n
	for _, x in ipairs(BO.HER_NAMES) do if x.id == nid then n = x end end
	h.name_next = sim.sidx() + 1
	local score = h.affection / 2 + (h.pull or 0) / 3
	local fit = (h.title and n.fits[h.title]) or (n.drives and n.drives[j.drive])
	if fit then score = score + 30 end
	if n.trait and W.has(w, n.trait) then score = score + 10 end
	if n.easy then score = score + 10 end
	if n.serious and not fit and not (SERIOUS[w.wants] or COMMITTED[M.rel(h)]) then score = score - 25 end
	if n.older and M.age(w) - st().player.age < n.older then score = score - 40 end
	if n.younger and st().player.age - M.age(w) < n.younger then score = score - 40 end   -- (1.6) daddy needs the years
	if n.light and SERIOUS[w.wants] and COMMITTED[M.rel(h)] then score = score - 25 end   -- "yaar" to the woman who wants to marry you
	if score >= 75 then
		h.her_nick = n.name
		h.affection = clamp(h.affection + 3, 0, 100); h.pull = clamp((h.pull or 0) + 4, 0, 100)
		note(h, "You call her \"" .. n.name .. "\". She's fallen into it.")
		return true, n.yes
	elseif score >= 50 then
		return true, "She laughs it off. \"" .. n.name:sub(1, 1):upper() .. n.name:sub(2) .. "? We'll see.\""
	end
	h.affection = clamp(h.affection - 3, 0, 100)
	return false, n.no
end
-- she's started calling you something
function M.nick_answer(id, how)
	local h = M.h(id)
	h.nick_new = nil
	if how == "lean" then
		h.affection = clamp(h.affection + 3, 0, 100); h.pull = clamp((h.pull or 0) + 3, 0, 100)
		if h.title == "hubby" then h.title_since = (h.title_since or sim.sidx()) - 2 end
		return true, BO.NICK_LEAN
	elseif how == "stop" then
		h.nick = nil; h.nick_off = sim.sidx() + 6
		h.affection = clamp(h.affection - 4, 0, 100)
		return false, BO.NICK_STOP
	end
	return true, BO.NICK_LAUGH
end

-- her messages sometimes carry what she calls you
function M.with_nick(h, text)
	if not h.nick or not chance(0.3) then return text end
	local body, punct = text:match("^(.-)([%?%.!]*)$")
	if not body or #body < 4 or body:find("[%?%.!]") then return text end
	return body .. ", " .. h.nick .. (punct ~= "" and punct or ".")
end

sim.on_tick = function(s) M.tick(s); M.invites(s) end
sim.on_load = function(s) M.on_load(s) end
sim.on_season = function(s) return M.season_end(s) end
sim.on_new_season = function(s) M.season_start(s) end

------------------------------------------------------------------ (1.8) her people show up in talks, with her friends and her family
do
	local talk, friends, family = M.deep_talk, M.meet_friends, M.meet_family
	local function with(f, extra)
		return function(id)
			local ok, t = f(id)
			if ok then local x = extra(id); if x then t = (t or "") .. "\n\n" .. x end end
			return ok, t
		end
	end
	M.deep_talk = with(talk, function(id) return WEB.on_talk(id) end)
	M.meet_friends = with(friends, function(id) return WEB.on_meet(id, "friends") end)
	M.meet_family = with(family, function(id) return WEB.on_meet(id, "family") end)
end

return M
