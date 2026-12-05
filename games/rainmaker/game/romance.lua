-- Love life: the women you meet (a dating pool per city, plus women at work, among clients,
-- investors, the press and on campus), dates, relationships, marriage, children, and the gossip
-- that follows a man with too many secrets. Everyone is an adult; intimacy fades to black.
local U = require("game.util")
local D = require("game.data")
local N = require("game.names")
local W = require("game.world")
local WD = require("game.women_data")
local M = {}
-- the game state module, required lazily (a plain require would be a cycle to the build tool)
local SIM_MOD = "game.sim"

local S
function M.bind(st) S = st end
local function sim() return require(SIM_MOD) end

M.PER_CITY = 54
local TIER_STD = { 28, 42, 56, 70 }
local BIOS = {
	romantic = { "Looking for someone who still writes letters.", "Sunsets, old songs, long drives." },
	ambitious = { "Building something big. Keep up.", "Weekdays are for work; weekends too, mostly." },
	free = { "Next trip already booked. Coming?", "No plans is the best plan." },
	homebody = { "Chai, a good book and a long talk.", "My mother's recipes are better than any restaurant." },
	party = { "Find me where the music is loud.", "Friday is a lifestyle." },
	intellectual = { "Currently reading three books at once.", "Tell me something I don't know." },
	traditional = { "Family means everything to me.", "Looking for something real." },
	glam = { "Fashion week, then brunch.", "Life's too short for boring shoes." },
}
local WANTS_BY = { romantic = { "commitment", "family" }, ambitious = { "status", "intellect" }, free = { "fun" }, homebody = { "security", "family" },
	party = { "fun", "status" }, intellectual = { "intellect", "commitment" }, traditional = { "family", "commitment" }, glam = { "status", "fun" } }

-- the dating pool for a city (made the first time you need it). Portraits w_<city>_<n> come from art pack v1, thread 3.
function M.ensure_city(city)
	S.women = S.women or {}
	S.pool_made = S.pool_made or {}
	if S.pool_made[city] then return end
	S.pool_made[city] = true
	for n = 1, M.PER_CITY do
		local tier = n <= 18 and 1 or n <= 36 and 2 or n <= 48 and 3 or 4
		local per = U.pick(D.PERSONAS).id
		if tier >= 3 and U.chance(0.5) then per = U.pick({ "glam", "party", "ambitious" }) end
		-- her name and age come from her portrait (ethnicity and apparent age)
		local wd = WD[city][n]
		table.insert(S.women, { id = W.nid("w"), name = N.eth_name(wd[1], "f"), eth = wd[1], age = wd[2], city = city, persona = per,
			wants = U.pick(WANTS_BY[per]), tier = tier, pt = string.format("w_%s_%02d", city, n), kind = "pool",
			bio = U.pick(BIOS[per]), rom = { aff = 0, status = "unmet" } })
	end
end

-- everyone you could be involved with: pool women you've met, and women among your contacts and staff
function M.known()
	local out = {}
	for _, w in ipairs(S.women or {}) do if w.rom.status ~= "unmet" then table.insert(out, w) end end
	for _, c in ipairs(S.contacts) do if c.rom and c.rom.status ~= "unmet" then table.insert(out, c) end end
	if S.co and not S.co.folded then for _, s in ipairs(S.co.staff) do if s.rom and s.rom.status ~= "unmet" then table.insert(out, s) end end end
	table.sort(out, function(a, b) return (a.rom.aff or 0) > (b.rom.aff or 0) end)
	return out
end
function M.find(id)
	for _, w in ipairs(S.women or {}) do if w.id == id then return w end end
	for _, c in ipairs(S.contacts) do if c.id == id then return c end end
	if S.co then for _, s in ipairs(S.co.staff) do if s.id == id then return s end end end
end
-- who she is to you, in a few words
function M.where(w)
	if w.kind == "pool" then return w.student and "MBA student" or (D.TIERS[w.tier]) end
	if w.role then return "Your " .. D.ROLES[w.role].name:lower() end
	if w.kind == "client" then return w.title .. ", " .. W.client(w.company).name end
	if w.kind == "investor" then return w.title .. ", " .. S.investors[w.inv].name end
	return w.title or ""
end
-- the age gap that works for both: she is open to men from 5 years younger to 10 years older
function M.age_ok(w)
	local pa, wa = S.player.age, w.age
	if not wa then return false end
	return pa >= wa - 5 and pa <= wa + 10
end
function M.persona(w)
	if not w.persona then
		w.persona = U.pick(D.PERSONAS).id
		w.wants = U.pick(WANTS_BY[w.persona])
		w.tier = w.tier or (w.kind == "investor" and 3 or 2)
		w.age = w.age or U.irnd(26, 38)
	end
	for _, p in ipairs(D.PERSONAS) do if p.id == w.persona then return p end end
end

------------------------------------------------------------------ attraction
function M.appeal()
	local p = S.player
	return p.looks * 0.32 + p.charisma * 0.3 + require("game.life").glamour() * 0.38
end
local function standard(w)
	M.persona(w)
	local s = TIER_STD[w.tier or 2]
	if w.persona == "glam" or w.persona == "ambitious" then s = s + 6 end
	if w.persona == "homebody" or w.persona == "romantic" then s = s - 4 end
	return s
end
M.standard = standard
function M.chance_line(w)
	local gap = M.appeal() - standard(w)
	return gap >= 12 and "She's clearly into you" or gap >= 0 and "You have a real shot" or gap >= -12 and "A stretch, but possible" or "Out of your league, for now"
end

-- the app: up to eight profiles a quarter from the city you're in
function M.app_profiles()
	local city = W.city()
	M.ensure_city(city)
	S.swipes = S.swipes or { q = -1, n = 0 }
	if S.swipes.q ~= S.q then S.swipes = { q = S.q, n = 0 } end
	local list = {}
	for _, w in ipairs(S.women) do if w.city == city and w.rom.status == "unmet" and not w.passed and M.age_ok(w) then table.insert(list, w) end end
	return list
end
function M.swipes_left() if not S.swipes or S.swipes.q ~= S.q then return 8 end return 8 - S.swipes.n end
function M.swipe(w, like)
	S.swipes.n = S.swipes.n + 1
	if not like then w.passed = S.q return false end
	local p = U.clamp(0.3 + (M.appeal() - standard(w)) / 45, 0.04, 0.92)
	if U.chance(p) then
		w.rom = { aff = U.irnd(8, 18), status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = "app" }
		return true
	end
	w.passed = S.q
	return false
end

-- a chance meeting at a place (low odds: most of the time nothing happens)
local SPARK = { bar = 0.3, gym = 0.14, conference = 0.1, golf = 0.06, campus = 0.16, restaurant = 0.05, district = 0.05, luxury = 0.12, landmark = 0.15, airport = 0.08 }
function M.spark(place, force)
	if not force and not U.chance(SPARK[place] or 0) then return nil end
	local city = W.city()
	M.ensure_city(city)
	local list = {}
	for _, w in ipairs(S.women) do
		if w.city == city and w.rom.status == "unmet" and M.age_ok(w) and (place ~= "campus" or w.age <= 26) then
			-- the glitterati turn up at the glamorous places
			local ok = (place == "luxury" or place == "golf" or place == "conference") and w.tier >= 2 or w.tier <= 3
			if ok then table.insert(list, w) end
		end
	end
	if #list == 0 then return nil end
	local w = U.pick(list)
	if place == "campus" then w.student = true end
	w.rom = { aff = U.irnd(10, 22), status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = place }
	return w
end

-- asking out a woman you know through work
function M.ask_out(w)
	if not M.age_ok(w) then return false end
	M.persona(w)
	w.rom = w.rom or { aff = 0, status = "unmet" }
	local rel = w.rel or 50
	local p = U.clamp(0.25 + (M.appeal() - standard(w)) / 50 + (rel - 40) / 120, 0.05, 0.85)
	if w.role then p = p * 0.8 end
	if U.chance(p) then
		w.rom = { aff = 15 + rel / 6, status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = "work" }
		return true
	end
	w.rom.status = "rejected"; w.rom.when = S.q
	if w.rel then w.rel = math.max(0, w.rel - 8) end
	M.gossip(3)
	return false
end

------------------------------------------------------------------ dates and nights
function M.gossip(d) S.gossip = U.clamp((S.gossip or 0) + d, 0, 100) end

function M.date(w, kind)
	local dt
	for _, x in ipairs(D.DATES) do if x.id == kind then dt = x end end
	M.persona(w)
	local r = w.rom
	local gain = dt.base + (dt.likes[w.persona] or 0) + (M.appeal() - standard(w)) / 7 + U.rnd(-3, 3)
	if S.player.stress > 75 then gain = gain - 3 end
	r.aff = U.clamp(r.aff + gain, 0, 100)
	r.dates = (r.dates or 0) + 1
	r.last = S.q
	sim().milestone("first_date")
	if r.status == "met" and r.aff >= 22 then r.status = "dating" end
	if w.rel then w.rel = math.min(100, w.rel + 5) end
	M.cheating_check(w)
	local mood = gain >= 8 and "She had a wonderful time." or gain >= 3 and "A nice evening." or "It didn't really click."
	if r.aff <= 0 then r.status = "rejected"; r.when = S.q; return "She's not interested in seeing you again.", gain end
	return mood, gain
end

function M.can_night(w) local r = w.rom; return r and (r.status == "dating" or r.status == "partner" or r.status == "fwb" or r.status == "engaged" or r.status == "wife") and r.aff >= 45 end
function M.night(w)
	local r = w.rom
	local home = require("game.life").home_tier()
	r.aff = U.clamp(r.aff + 4 + home, 0, 100)
	r.nights = (r.nights or 0) + 1
	r.last = S.q
	M.cheating_check(w)
	if w.role and S.co then M.gossip(4) end
	return "You spend the night together."
end

-- exclusive / casual / proposal / wedding / break-up
function M.partner_of()
	for _, w in ipairs(M.known()) do if w.rom.status == "partner" or w.rom.status == "engaged" or w.rom.status == "wife" then return w end end
end
function M.wife()
	for _, w in ipairs(M.known()) do if w.rom.status == "wife" then return w end end
end
function M.ask_exclusive(w)
	local r = w.rom
	if w.wants == "fun" then return false, "She likes what you have, but she isn't looking for anything serious." end
	if r.aff < 55 then return false, "Too soon. She wants to know you better first." end
	r.status = "partner"; r.since = S.q
	sim().milestone("first_partner")
	return true, "You're official."
end
function M.keep_casual(w)
	local r = w.rom
	if w.wants == "commitment" or w.wants == "family" then r.aff = r.aff - 10; return false, "She wants more than that. She's hurt." end
	r.status = "fwb"
	return true, "Friends with benefits. No strings."
end
function M.ring_cost(w) return ({ 3, 12, 40, 150 })[w.tier or 2] end
function M.wedding_cost(w) return ({ 15, 60, 250, 1000 })[w.tier or 2] + require("game.life").glamour() * 2 end
function M.propose(w)
	local r = w.rom
	if M.wife() then return false, "You're already married." end
	if r.status ~= "partner" or r.aff < 75 or S.q - (r.since or S.q) < 2 then return false, "She isn't ready. Be together longer, and closer." end
	if U.chance(0.75 + (r.aff - 75) / 100) then
		r.status = "engaged"
		return true, "She said yes!"
	end
	r.aff = r.aff - 5
	return false, "She said she needs more time."
end
function M.wed(w)
	w.rom.status = "wife"; w.rom.since = S.q
	S.family = S.family or { kids = {} }
	S.family.wife = w.id
	sim().milestone("married")
	return "A wedding to remember. " .. w.name .. " is your wife."
end
function M.break_up(w)
	local r = w.rom
	local was = r.status
	r.status = "ex"; r.aff = math.max(0, r.aff - 30)
	local out = "It's over."
	if was == "wife" then
		local p = S.player
		local settle = math.max(0, p.savings * 0.35)
		p.savings = p.savings - settle
		S.family.wife = nil
		out = "The divorce costs you " .. U.money(settle) .. "."
		M.gossip(10)
	end
	-- work romances that end badly come back to bite
	if w.kind == "client" then
		w.rel = 0
		for _, k in ipairs(S.co and S.co.contracts or {}) do if k.client == w.company then k.sat = math.max(0, k.sat - 30) end end
		out = out .. " " .. W.client(w.company).name .. " won't be the same."
	elseif w.kind == "investor" then
		w.rel = 0
	elseif w.role then
		w.morale = math.max(0, (w.morale or 60) - 40)
		M.gossip(8)
	end
	return out
end

-- seeing someone behind your partner's back raises gossip
function M.cheating_check(w)
	local p = M.partner_of()
	if p and p ~= w then M.gossip(6) end
end

function M.try_child(w)
	S.family = S.family or { kids = {} }
	if S.family.pregnant then return "She's already expecting." end
	if U.chance(0.4) then
		S.family.pregnant = { by = w.id, due = S.q + 3 }
		return "She's pregnant! The baby is due in three quarters."
	end
	return "Not this time."
end

------------------------------------------------------------------ the quarter
function M.quarter_end(rep)
	local ev = {}
	S.family = S.family or { kids = {} }
	-- feelings fade without time together
	for _, w in ipairs(M.known()) do
		local r = w.rom
		if r.status ~= "ex" and r.status ~= "rejected" then
			local idle = S.q - (r.last or S.q)
			if idle >= 1 then
				local d = (r.status == "wife" or r.status == "partner" or r.status == "engaged") and 7 or 4
				r.aff = math.max(0, r.aff - d)
				if r.aff <= 5 and r.status ~= "wife" then
					table.insert(ev, w.name .. " has moved on.")
					r.status = "ex"
				elseif r.status == "wife" and r.aff <= 10 and U.chance(0.4) then
					table.insert(ev, w.name .. " has filed for divorce. " .. M.break_up(w))
				end
			end
		end
	end
	-- secrets come out: partners, HR complaints, tabloids
	local g = S.gossip or 0
	local discretion = (S.player.charisma + S.player.skills.people) / 300
	local p = M.partner_of()
	if p and g > 10 and U.chance(g / 160 * (1 - discretion)) then
		p.rom.aff = math.max(0, p.rom.aff - 40)
		table.insert(ev, p.name .. " found out about the other women. She's furious.")
		if p.rom.aff < 25 and U.chance(0.6) then table.insert(ev, M.break_up(p)) end
		S.gossip = g * 0.5
	end
	if S.co and not S.co.folded then
		for i = #S.co.staff, 1, -1 do
			local s = S.co.staff[i]
			if s.rom and (s.rom.status == "ex" or s.rom.status == "fwb" or s.rom.status == "dating") and U.chance(s.rom.status == "ex" and 0.12 or 0.04) then
				local cost = U.round(U.rnd(8, 40) * (1 + #S.co.staff / 50), 1)
				S.co.cash = S.co.cash - cost
				S.co.mis.other = S.co.mis.other + cost
				S.player.reputation = math.max(0, S.player.reputation - 8)
				S.co.brand = math.max(0, S.co.brand - 5)
				for _, o in ipairs(S.co.staff) do o.morale = math.max(0, o.morale - 12) end
				table.remove(S.co.staff, i)
				table.insert(ev, s.name .. " filed a complaint with HR and left. The settlement cost " .. U.money(cost) .. "; the office talks of nothing else.")
				M.gossip(10)
			end
		end
	end
	if g >= 40 and S.player.reputation >= 25 and U.chance(g / 250) then
		S.player.reputation = math.max(0, S.player.reputation - 10)
		if S.co and not S.co.folded then S.co.brand = math.max(0, S.co.brand - 6) end
		table.insert(ev, "Tabloid scandal: your love life is all over the gossip pages.")
		W.news("Gossip pages: " .. S.player.name .. "'s complicated love life.", "bad")
	end
	S.gossip = math.max(0, (S.gossip or 0) - 4)
	-- babies
	local fam = S.family
	if fam.pregnant and S.q >= fam.pregnant.due then
		local sex = U.chance(0.5) and "f" or "m"
		local first = U.pick(N.REGIONS.delhi[sex == "f" and 2 or 1])
		table.insert(fam.kids, { name = first, sex = sex, born = S.q })
		fam.pregnant = nil
		table.insert(ev, "A " .. (sex == "f" and "daughter" or "son") .. ", " .. first .. ", is born!")
		sim().milestone("first_child")
	end
	if #ev > 0 then rep.love = ev end
end

return M
