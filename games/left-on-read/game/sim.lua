-- The game state and the clock: seasons, slots, stats, stress, career and money.
-- Dating lives in game/love.lua (it hooks into the clock through M.on_tick / M.on_season).
local D = require("game.data")
local M = {}

local st
function M.state() return st end
function M.set_state(t) st = t end

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
M.clamp = clamp
function M.rnd(a, b) return math.random(a, b) end
function M.chance(p) return math.random() < p end
function M.pick(t) return t[math.random(#t)] end
function M.shuffle(t)
	for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end
	return t
end

function M.toast(text, kind)
	if not st then return end
	table.insert(st.toasts, { t = text, k = kind or "text" })
end
function M.log(text)
	table.insert(st.log, 1, { t = text, y = st.year, s = st.season })
	while #st.log > 60 do table.remove(st.log) end
end

------------------------------------------------------------------ money
function M.money(v)
	local neg = v < 0
	v = math.abs(math.floor(v + 0.5))
	local s
	if v >= 10000000 then s = string.format("%.2f Cr", v / 10000000)
	elseif v >= 100000 then s = string.format("%.1f L", v / 100000)
	else
		local t = tostring(v)
		if #t > 3 then t = t:sub(1, #t - 3) .. "," .. t:sub(-3) end
		s = t
	end
	return (neg and "-" or "") .. "₹" .. s
end

------------------------------------------------------------------ career
function M.title(p) p = p or st.player; if p.startup then return "Founder and CEO, " .. p.startup.name end; return D.TITLES[p.fn][p.rung] end
function M.pay(p)
	if (p or st.player).startup then return (p or st.player).startup.salary end
	p = p or st.player
	local ind = D.INDUSTRIES[p.ind]
	local mba = D.MBAS[p.mba]
	return D.PAY[p.rung] * 100000 * ind.pay * (mba.pay or 1) * (p.pay_k or 1)
end
function M.age() return st.player.age end
function M.sidx() return (st.year - st.start_year) * 6 + st.season end
function M.trait(id)
	local p = st and st.player
	if not p or not p.traits then return false end
	for _, t in ipairs(p.traits) do if t == id then return true end end
	return false
end
function M.when() return D.SEASONS[st.season].name .. " " .. st.year end

------------------------------------------------------------------ who you are
local TIER_WORDS = { "a regular college", "a good college", "one of India's top colleges", "a university abroad" }
function M.education(p)
	p = p or st.player
	local f = D.FIELDS[p.field or 1]
	local pg = D.MBAS[p.mba]
	local tier = ({ "", "good college", "top college", "abroad" })[p.degree]
	local s = f.short .. (tier ~= "" and (", " .. tier) or "")
	if pg.short ~= "" then s = s .. " · " .. pg.short end
	return s
end
function M.hobby_names(p)
	p = p or st.player
	local out = {}
	for _, h in ipairs(p.hobbies or {}) do table.insert(out, D.HOBBY[h].name) end
	return out
end
local function join(t)
	if #t == 0 then return "" elseif #t == 1 then return t[1] end
	return table.concat(t, ", ", 1, #t - 1) .. " and " .. t[#t]
end
-- a short life story, from the creator's choices
function M.bio(p)
	p = p or st.player
	local f = D.FIELDS[p.field or 1]
	local pg = D.MBAS[p.mba]
	local out = {}
	table.insert(out, p.first .. ", " .. p.age .. ", " .. D.height(p.height or 69) .. ".")
	table.insert(out, "You grew up in Delhi and went to " .. D.SCHOOLS[p.school or 2].line .. ".")
	local college = "Then " .. f.name:lower() .. " at " .. TIER_WORDS[p.degree]
	if p.mba > 1 then college = college .. ", followed by " .. pg.bio end
	table.insert(out, college .. ".")
	table.insert(out, "Now you're " .. (M.title(p):match("^[AEIOU]") and "an " or "a ") .. M.title(p) .. " in " .. D.INDUSTRIES[p.ind].name .. ", working out of Gurgaon.")
	local hb = M.hobby_names(p)
	if #hb > 0 then table.insert(out, "When you get time: " .. join(hb):lower() .. ".") end
	table.insert(out, D.AMBITION[p.ambition or "top"].line)
	-- your look, as people read it (the why stays hidden)
	local ok, S = pcall(require, "game.style")
	local mix = ok and p.style and S.mix()
	if mix then table.insert(out, "People read you as: " .. mix.name .. ".") end
	return table.concat(out, " ")
end

------------------------------------------------------------------ new game
-- opts: first, age, year, height, school, field, degree, mba, fn, ind, ambition, hobbies, vibe, photos, prompts, looking
function M.new_game(o)
	local seed = os.time() + math.random(1, 99999)
	math.randomseed(seed)
	o.school, o.field, o.height = o.school or 2, o.field or 1, o.height or 69
	o.ambition, o.hobbies = o.ambition or "top", o.hobbies or {}
	local deg, mba, vibe = D.DEGREES[o.degree], D.MBAS[o.mba], D.VIBES[o.vibe]
	local s = { health = 50, looks = 50, intel = 50 + (deg.intel or 0) + (mba.intel or 0), charisma = 50 + (mba.charisma or 0), rep = 50, fame = 8 + (deg.fame or 0) + (mba.fame or 0) }
	for k, v in pairs(vibe.s) do s[k] = math.max(s[k], v) end
	-- school, subject and hobbies leave their mark
	local add = {}
	for k, v in pairs(D.SCHOOLS[o.school].s) do add[k] = (add[k] or 0) + v end
	for k, v in pairs(D.FIELDS[o.field].s) do add[k] = (add[k] or 0) + v end
	for _, hid in ipairs(o.hobbies) do for k, v in pairs(D.HOBBY[hid].s) do add[k] = (add[k] or 0) + v end end
	for k, v in pairs(add) do s[k] = clamp(s[k] + v, 0, 100) end
	local rung = o.rung or (1 + math.floor((o.age - 21) / 3) + (deg.rung or 0) + (mba.rung or 0))
	rung = clamp(rung, 1, 9)
	st = {
		version = 1, seed = seed,
		start_year = o.year, year = o.year, season = 1, slot = 1, tick = 0, slots_this = D.SLOTS, ev_used = 0,
		player = {
			first = o.first, age = o.age, fn = o.fn, ind = o.ind, rung = rung, perf = 0, ratings = {}, tenure = 0, warnings = 0,
			degree = o.degree, mba = o.mba, vibe = o.vibe, stats = s, stress = 25,
			height = o.height, school = o.school, field = o.field, ambition = o.ambition, hobbies = o.hobbies, traits = o.traits or {},
			money = 100000 + (o.age - 21) * 150000, photos = o.photos, prompts = o.prompts, looking = o.looking,
			edu = deg.edu + mba.edu + D.SCHOOLS[o.school].edu, fmin = math.max(18, o.age - 8), fmax = o.age + 6, married_ok = false,
		},
		toasts = {}, log = {}, feed = {},
		chaos = 2, janta = D.JANTA, seen_help = {}, over = false,
	}
	M.log("You moved into a new flat in Delhi and downloaded a dating app.")
	if M.on_new then M.on_new(st) end
	return st
end

function M.migrate()
	if not st then return end
	st.toasts = st.toasts or {}
	st.feed = st.feed or {}
	st.seen_help = st.seen_help or {}
	if not st.ev_used then st.ev_used = math.max(0, D.EVENINGS - (st.evenings or D.EVENINGS)) end
	local p = st.player
	if p then
		p.height = p.height or 69
		p.school = p.school or 2
		p.field = p.field or 1
		p.ambition = p.ambition or "top"
		p.hobbies = p.hobbies or {}
		p.kids = p.kids or {}
	end
	-- 0.5.0: eight photos, three public and five earned
	if not st.v05 and st.her then
		st.v05 = true
		for _, h in pairs(st.her) do
			if h.profile then h.profile.photos = { "p1", "p2", "p3" } end
			if h.intimate and not h.nights then h.nights = 1 end
			if (h.stage == "dating" or h.stage == "exclusive") and (h.rel or h.stage == "exclusive") then h.named = true end
			h.seen_u = nil
		end
		st.quiet_unlocks = true      -- photos already earned arrive without a popup each
	end	if M.on_load then M.on_load(st) end
end

------------------------------------------------------------------ stats
-- gains shrink as a stat gets high; losses don't
function M.gain(stat, v)
	local p = st.player
	if stat == "stress" then
		if v > 0 and M.trait("zen") then v = v * 0.8 end
		p.stress = clamp(p.stress + v, 0, 100) return
	end
	local cur = p.stats[stat]
	if v > 0 and stat == "fame" and p.ambition == "famous" then v = v * 1.5 end
	if v > 0 then v = v * math.max(0.2, 1 - cur / 125) end
	p.stats[stat] = clamp(cur + v, 0, 100)
end
function M.stress_state()
	local s = st.player.stress
	if s >= 85 then return "Burning out", "bad" elseif s >= 70 then return "Stressed", "warn"
	elseif s >= 40 then return "Busy", "text" else return "Calm", "good" end
end

------------------------------------------------------------------ the clock
function M.slots_left() return st.slots_this - st.slot + 1 end

-- spend n slots; runs the tick hooks once per slot and the season end if the season runs out
function M.spend(n)
	n = n or 1
	for _ = 1, n do
		st.slot = st.slot + 1
		st.tick = st.tick + 1
		if M.on_tick then M.on_tick(st) end
		if st.slot > st.slots_this then M.end_season() end
		if st.over then return end
	end
end

function M.can_act(n) return not st.over and M.slots_left() >= (n or 1) end
-- evenings: for dates and her, apart from the day's slots. No cap and, for now, no cost of
-- their own (0.4.1, owner's call): the risks are in what you do with them.
function M.evenings_used() return st.ev_used or 0 end
function M.can_evening() return not st.over end
function M.spend_evening(n) st.ev_used = M.evenings_used() + (n or 1) end
function M.evening_note()
	local n = M.evenings_used()
	return n .. (n == 1 and " evening out" or " evenings out")
end

-- exactly what an action will do right now: whole numbers, after traits, ambition and how high the stat already is.
-- The tile shows these, and these are what's applied (1.4).
function M.action_effects(id)
	local a = D.ACTION[id]
	local p = st.player
	local out = { g = {}, stress = nil }
	local function eff(k, v)
		if v > 0 and k == "fame" and p.ambition == "famous" then v = v * 1.5 end
		if v > 0 then v = v * math.max(0.2, 1 - p.stats[k] / 125) end
		local r = math.floor(math.abs(v) + 0.5) * (v < 0 and -1 or 1)
		if v > 0 and r < 1 then r = 1 end
		return r
	end
	for k, v in pairs(a.g or {}) do
		if (id == "gym" and M.trait("gymrat")) or (id == "read" and M.trait("bookworm")) then v = v * 1.5 end
		if k == "fame" and (id == "friends" or id == "network") and M.trait("charismatic") then v = v * 1.5 end
		if not (id == "hustle" and k == "health" and M.trait("workaholic")) then out.g[k] = (out.g[k] or 0) + eff(k, v) end
	end
	if id == "hobby" then
		for _, hid in ipairs(p.hobbies or {}) do
			for k, v in pairs(D.HOBBY[hid].s) do out.g[k] = (out.g[k] or 0) + eff(k, math.max(1, v / 2)) end
		end
	end
	if a.stress then
		local sv = a.stress
		if (id == "gym" and M.trait("gymrat")) or (id == "read" and M.trait("bookworm")) then sv = sv * 1.5 end
		if id == "network" and M.trait("charismatic") then sv = 0 end
		if sv < 0 and p.ambition == "live" and (id == "friends" or id == "netflix" or id == "hobby") then sv = sv * 1.3 end
		if sv > 0 and M.trait("zen") then sv = sv * 0.8 end
		out.stress = math.floor(math.abs(sv) + 0.5) * (sv < 0 and -1 or 1)
	end
	return out
end
function M.do_action(id)
	local a = D.ACTION[id]
	local p = st.player
	if not M.can_act(1) then return false, "No time left this season." end
	if a.money and p.money + a.money < 0 then return false, "You can't afford that." end
	if a.perf then
		local k = (p.stress >= 70 and 0.5 or 1) * (M.trait("gogetter") and 1.25 or 1)
		p.perf = p.perf + a.perf * k
	end
	-- exactly what the tile said
	local e = M.action_effects(id)
	if e.stress then p.stress = clamp(p.stress + e.stress, 0, 100) end
	for k, v in pairs(e.g) do p.stats[k] = clamp(p.stats[k] + v, 0, 100) end
	if a.money then p.money = p.money + a.money end
	if M.on_action then M.on_action(id) end
	M.spend(1)
	return true
end

-- the performance rating a season's work earns (1-5)
function M.rating(perf)
	if perf >= 6 then return 5 elseif perf >= 5 then return 4 elseif perf >= 3 then return 3 elseif perf >= 2 then return 2 end
	return 1
end
M.RATING_NAME = { "Poor", "Below par", "Meets expectations", "Exceeds", "Outstanding" }

function M.living_cost()
	local p = st.player
	return math.floor(2 * (15000 + p.rung * 7000) * (M.trait("frugal") and 0.8 or 1) * (M.living_k and M.living_k() or 1))
end

function M.end_season()
	local p = st.player
	local report = {}
	-- work (1.7: or your own company)
	if p.startup then
		if M.on_startup then M.on_startup(report) end     -- game/startup.lua sets this
	else
		local r = M.rating(p.perf)
		table.insert(p.ratings, r)
		while #p.ratings > 6 do table.remove(p.ratings, 1) end
		table.insert(report, "Work: " .. M.RATING_NAME[r] .. ".")
		if p.perf >= 6 then M.gain("stress", 5) end            -- chasing the promotion costs you
	end
	p.perf = 0
	p.tenure = p.tenure + 1
	-- money
	local pay = M.pay() / 6 * 0.78           -- after tax
	local cost = M.living_cost()
	p.money = p.money + pay - cost
	table.insert(report, "Take-home pay " .. M.money(pay) .. ", rent and living " .. M.money(cost) .. ".")
	-- stress hurts
	if p.stress >= 70 then
		M.gain("health", -2)
		table.insert(report, "Stress is wearing you down.")
	end
	-- the body ages
	M.gain("health", -1)
	if p.age >= 35 then M.gain("looks", -1) end
	M.gain("fame", -1)
	-- dating: time she wanted, her life, the app
	if M.on_season then for _, line in ipairs(M.on_season(st) or {}) do table.insert(report, line) end end
	-- appraisal at the end of the year; a workaholic below VP is reviewed every 4 seasons (0.6.4)
	local fast = M.trait("workaholic") and p.rung < 8
	if not p.startup and (st.season == 6 or (fast and p.tenure >= 4 and p.tenure % 4 == 0)) then
		for _, line in ipairs(M.appraisal(st.season ~= 6)) do table.insert(report, line) end
	end
	-- a workaholic stuck in the same job too long feels it
	if fast and p.tenure >= 6 and not p.startup then
		M.gain("stress", 4 + (p.tenure - 6) * 2)
		table.insert(report, p.tenure .. " seasons in the same job. It's eating at you.")
	end
	-- burnout
	local slots = D.SLOTS
	if p.stress >= 90 then
		slots = 5
		table.insert(report, "You burned out. Next season you'll only manage 5 slots.")
		M.gain("stress", -25)
	end
	-- next season
	st.season = st.season + 1
	if st.season > 6 then
		st.season = 1
		st.year = st.year + 1
		p.age = p.age + 1
		p.fmin, p.fmax = p.fmin + 1, p.fmax + 1      -- your app filter ages with you
		table.insert(report, "Happy birthday. You're " .. p.age .. ".")
	end
	st.slot = 1
	st.slots_this = slots
	st.ev_used = 0
	-- debt hurts
	if p.money < 0 then
		M.gain("stress", 8); M.gain("rep", -2)
		table.insert(report, "You're in debt (" .. M.money(p.money) .. "). It's weighing on you.")
	end
	if M.on_new_season then M.on_new_season(st) end
	st.season_report = { title = D.SEASONS[st.season].name .. " " .. st.year, lines = report }
	if p.age >= D.END_AGE and not st.endless then st.over = true end
end

function M.appraisal(off_year)
	local p = st.player
	local out = {}
	local sum, n = 0, 0
	for _, r in ipairs(p.ratings) do sum = sum + r; n = n + 1 end
	local avg = n > 0 and sum / n or 3
	local boost = p.boss_boost; p.boss_boost = nil       -- (1.6) a boss lady who put a word in for you
	if off_year and avg < 3.6 then return { "Review: not strong enough for a promotion yet." } end
	if avg >= 3.6 and p.tenure >= ((M.trait("workaholic") and p.rung < 8) and 4 or 5) and p.rung < 10 then
		local s = p.stats
		local pchance = (boost and 0.1 or 0) + 0.3 + (avg - 3.6) * 0.45 + (p.ambition == "top" and 0.08 or 0) + (s.intel + s.charisma + s.looks - 150) / 400 + (s.rep - 50) / 300
		if math.random() < clamp(pchance, 0.1, 0.9) then
			p.rung = p.rung + 1
			p.tenure = 0
			table.insert(out, "PROMOTED! You're now " .. M.title() .. ".")
			M.toast("Promoted: " .. M.title(), "level")
			M.log("Promoted to " .. M.title() .. ".")
			M.gain("rep", 4)
			M.gain("fame", 2)
			return out
		end
		if off_year then return { "Review: strong work, but no promotion this time." } end
		table.insert(out, "Strong year, but no promotion. Next year.")
		p.pay_k = (p.pay_k or 1) * (p.ambition == "rich" and 1.12 or 1.08)
	elseif avg < 2.4 then
		p.warnings = p.warnings + 1
		table.insert(out, "Your boss is unhappy. Formal warning " .. p.warnings .. ".")
		M.gain("stress", 8)
	else
		local k = p.ambition == "rich" and 1.08 or 1.05
		p.pay_k = (p.pay_k or 1) * k
		table.insert(out, "Appraisal: a " .. math.floor((k - 1) * 100 + 0.5) .. "% raise.")
	end
	return out
end

return M
