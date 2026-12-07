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

-- Marital status (0.3.1). Shares are our calibration of regional patterns, not survey figures:
-- India marries young and rarely divorces, so among women of 18-40 you meet, more are married and
-- few are divorced; the US, UK and Australia marry later and divorce far more. "Married" here means
-- married to someone else: she can see you, but she can't marry you unless she leaves her husband.
local MARITAL = {
	delhi = { 0.10, 0.03 }, mumbai = { 0.09, 0.04 }, bengaluru = { 0.08, 0.03 },
	newyork = { 0.06, 0.07 }, losangeles = { 0.06, 0.08 }, sanfrancisco = { 0.05, 0.06 },
	london = { 0.06, 0.06 }, melbourne = { 0.07, 0.06 },
}
local INDIA = { delhi = true, mumbai = true, bengaluru = true }
function M.in_india(w) return INDIA[w.city or S.city or "delhi"] == true end
-- set once per woman: nil until asked, then "single", "married", "separated" or "divorced"
function M.marital(w)
	if w.marital then return w.marital end
	if w.kind == "pool" and w.city and S.women then
		M.assign_marital(w.city)
		if w.marital then return w.marital end
	end
	local m = MARITAL[w.city or "delhi"] or MARITAL.delhi
	local age = w.age or 30
	local x = math.random()
	-- older women are likelier to have married, and only women who have been married can be divorced
	local married = m[1] * (age >= 30 and 1.5 or age >= 25 and 1.0 or 0.3)
	local apart = m[2] * (age >= 32 and 1.6 or age >= 26 and 1.0 or 0)
	if x < married then w.marital = "married"
	elseif x < married + apart then w.marital = U.chance(0.4) and "separated" or "divorced"
	else w.marital = "single" end
	return w.marital
end
local MARITAL_LABEL = { married = "Married", separated = "Separated", divorced = "Divorced" }
function M.marital_label(w) return MARITAL_LABEL[M.marital(w)] end

-- the dating pool for a city (made the first time you need it). Portraits w_<city>_<n> come from art pack v1, thread 3.
function M.ensure_city(city)
	S.women = S.women or {}
	S.pool_made = S.pool_made or {}
	-- how many of this city's portraits are already women in the game (older saves stored true = the first 54)
	local made = S.pool_made[city] == true and M.PER_CITY or (S.pool_made[city] or 0)
	local have = #WD[city]
	if made >= have then return end
	S.pool_made[city] = have
	for n = made + 1, have do
		local tier = WD[city][n][3] or (n <= 18 and 1 or n <= 36 and 2 or n <= 48 and 3 or 4)
		local per = U.pick(D.PERSONAS).id
		if tier >= 3 and U.chance(0.5) then per = U.pick({ "glam", "party", "ambitious" }) end
		-- her name and age come from her portrait (ethnicity and apparent age)
		local wd = WD[city][n]
		table.insert(S.women, { id = W.nid("w"), name = N.eth_name(wd[1], "f"), eth = wd[1], age = wd[2], city = city, persona = per,
			wants = U.pick(WANTS_BY[per]), tier = tier, pt = string.format("w_%s_%02d", city, n), kind = "pool",
			bio = U.pick(BIOS[per]), rom = { aff = 0, status = "unmet" } })
	end
	M.assign_marital(city)
end
-- exact shares per city's pool: older women likelier to be married, only 26+ divorced or separated
function M.assign_marital(city)
	local m = MARITAL[city] or MARITAL.delhi
	local list = {}
	for _, w in ipairs(S.women) do if w.city == city and w.kind == "pool" and not w.marital then table.insert(list, w) end end
	local n = #list
	local function draw(count, weight)
		for _ = 1, count do
			local tot = 0
			for _, w in ipairs(list) do if not w.marital then tot = tot + weight(w) end end
			if tot <= 0 then return end
			local x = math.random() * tot
			for _, w in ipairs(list) do
				if not w.marital then
					x = x - weight(w)
					if x <= 0 and weight(w) > 0 then w.marital = "__pick"; break end
				end
			end
			for _, w in ipairs(list) do if w.marital == "__pick" then w.marital = "picked" end end
		end
	end
	draw(math.floor(m[1] * n + 0.5), function(w) return w.age >= 30 and 3 or w.age >= 25 and 2 or 0.3 end)
	for _, w in ipairs(list) do if w.marital == "picked" then w.marital = "married" end end
	draw(math.floor(m[2] * n + 0.5), function(w) return w.age >= 32 and 2 or w.age >= 26 and 1 or 0 end)
	for _, w in ipairs(list) do
		if w.marital == "picked" then w.marital = U.chance(0.4) and "separated" or "divorced"
		elseif not w.marital then w.marital = "single" end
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
-- Her comfort zone: men from 5 years younger to 10 years older. Outside it nothing is blocked (0.3.5),
-- but every year outside makes her less likely to say yes.
function M.age_ok(w)
	local pa, wa = S.player.age, w.age
	if not wa then return true end
	return pa >= wa - 5 and pa <= wa + 10
end
function M.gap_factor(w)
	local pa, wa = S.player.age, w.age
	if not wa then return 1 end
	local out = math.max(0, (wa - 5) - pa, pa - (wa + 10))
	return math.max(0.1, 0.85 ^ out)
end
function M.gap_note(w)
	if M.age_ok(w) then return nil end
	return "She's " .. w.age .. " and you're " .. S.player.age .. ": the age gap makes her less likely to say yes."
end
-- the dating app's age filter (your choice)
M.APP_MIN, M.APP_MAX = 18, 45
function M.app_ages()
	S.app_ages = S.app_ages or { lo = 18, hi = math.min(M.APP_MAX, math.max(30, S.player.age + 6)) }
	return S.app_ages
end
local function in_filter(w)
	local a = M.app_ages()
	return w.age >= a.lo and w.age <= a.hi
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
	local gap = M.appeal() - standard(w) - (1 - M.gap_factor(w)) * 40
	return gap >= 12 and "She's clearly into you" or gap >= 0 and "You have a real shot" or gap >= -12 and "A stretch, but possible" or "Out of your league, for now"
end

-- the app: up to eight profiles a quarter from the city you're in
function M.app_profiles()
	local city = W.city()
	M.ensure_city(city)
	S.swipes = S.swipes or { q = -1, n = 0 }
	if S.swipes.q ~= S.q then S.swipes = { q = S.q, n = 0 } end
	local list = {}
	for _, w in ipairs(S.women) do if w.city == city and w.rom.status == "unmet" and not w.passed and in_filter(w) then table.insert(list, w) end end
	return list
end
-- a second look: women you passed on (any time), and women who didn't match you a year or more ago
function M.second_look(w)
	if not w.passed then return false end
	if (w.pass_by or "me") == "me" then return w.passed < S.q end
	return S.q - w.passed >= 4
end
function M.second_profiles()
	local city = W.city()
	M.ensure_city(city)
	local list = {}
	for _, w in ipairs(S.women) do
		if w.city == city and w.rom.status == "unmet" and M.second_look(w) and in_filter(w) then table.insert(list, w) end
	end
	return list
end
function M.swipes_left() if not S.swipes or S.swipes.q ~= S.q then return 8 end return 8 - S.swipes.n end
function M.swipe(w, like)
	S.swipes.n = S.swipes.n + 1
	if not like then w.passed = S.q; w.pass_by = "me" return false end
	local p = U.clamp(0.3 + (M.appeal() - standard(w)) / 45, 0.04, 0.92) * M.gap_factor(w)
	if U.chance(p) then
		w.rom = { aff = U.irnd(8, 18), status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = "app" }
		w.passed, w.pass_by = nil, nil
		return true
	end
	w.passed = S.q; w.pass_by = "her"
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
		if w.city == city and w.rom.status == "unmet" and (M.age_ok(w) or U.chance(M.gap_factor(w))) and (place ~= "campus" or w.age <= 26) then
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
	M.persona(w)
	w.rom = w.rom or { aff = 0, status = "unmet" }
	local rel = w.rel or 50
	local p = U.clamp(0.25 + (M.appeal() - standard(w)) / 50 + (rel - 40) / 120, 0.05, 0.85) * M.gap_factor(w)
	if w.role then p = p * 0.8 end
	if U.chance(p) then
		w.rom = { aff = 15 + rel / 6, status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = "work" }
		return true
	end
	w.rom.status = "rejected"; w.rom.when = S.q; w.rom.how = "no"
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
	if r.aff <= 0 then r.status = "rejected"; r.when = S.q; r.how = "no"; return "She's not interested in seeing you again.", gain end
	return mood, gain
end

function M.can_night(w) local r = w.rom; return r and (r.status == "dating" or r.status == "partner" or r.status == "fwb" or r.status == "engaged" or r.status == "wife") and r.aff >= 45 end
-- a night together costs no time slot, but it's once a quarter with each woman, and she has to be in town
function M.night_ready(w)
	if not M.can_night(w) then return false, "Not yet: get closer first." end
	if w.rom.night_q == S.q then return false, "You were together already this quarter." end
	if w.kind == "pool" and (w.city or "delhi") ~= (S.city or "delhi") then return false, "She's in " .. D.city(w.city).name .. "." end
	return true
end

-- fade to black: what the night was like (no two the same in a row)
local NIGHTS = {
	"Dinner runs late, the wine runs out, and somewhere between the second song and the third, neither of you is talking any more.",
	"{name} kicks off her heels at the door and says she's only staying for one drink. She stays for breakfast.",
	"The city hums outside the window. Inside it's just the two of you, and then the lights go out.",
	"She laughs at your terrible playlist, steals your shirt and doesn't give it back. The rest of the night is nobody's business.",
	"You meant to ask about her week. You don't get very far.",
	"Rain on the glass, a blanket on the floor, and {name} pulling you down beside her.",
	"She traces the line of your jaw and says, \"You think too much.\" You stop thinking.",
	"Morning comes too soon. {name} is asleep on your shoulder and you don't want to move.",
	"She makes chai at two in the morning and won't say how she takes it. Then she makes you forget about the chai.",
	"Slow and unhurried, the way nights go when nobody has anywhere to be.",
	"Her place this time: fairy lights, too many cushions and a cat that judges you. You stay anyway.",
	"She says she has an early meeting. She misses it.",
	"Something expensive in two glasses, the balcony, and the long, quiet kiss that ends the evening and starts the night.",
	"You wake at four and find her watching you. \"Go back to sleep,\" she whispers. Neither of you does.",
	"Tangled sheets, an alarm you both ignore, and a breakfast neither of you has time for.",
	"Your phone buzzes all night with work. You leave it face down. Some things can wait.",
	"Later, she rests her head on your chest and tells you something she's never told anyone.",
	"It's easy with {name}: no games, no hurry. Just the two of you and a long night.",
	"Her lipstick on your collar, your watch on her wrist. You'll sort out what's whose in the morning.",
	"She dances barefoot in your kitchen to a song only she can hear, then takes your hand and leads you away from it.",
}
local NIGHTS_INDIA = {
	"She puts on an old Kishore Kumar song and pulls you up to dance. You never make it to the end of the song.",
	"Monsoon outside, the power flickers, and {name} lights a single candle. It's enough.",
}
local NIGHTS_WEST = {
	"She puts on Sinatra, mock-serious, and pulls you up to dance. You never make it to the end of the song.",
	"Takeout boxes on the floor, a film neither of you is watching, and {name}'s feet in your lap. Then not.",
}
local NIGHTS_LUX = {
	"The city lies under your windows like a jewellery box. {name} stops looking at it after a while.",
	"Your housekeeper has the night off. {name} approves of the arrangement.",
}
local NIGHTS_MARRIED = {
	"{name} switches her phone off before she comes in. Neither of you mentions her husband.",
	"She has to be home before his flight lands. You make the hours count.",
	"She takes off her ring and puts it in her purse without a word. You both pretend you didn't see.",
}
local NIGHTS_WIFE = {
	"No reservations, no dressing up: just you and your wife, an early night, and the door locked.",
	"Years in, and {name} can still make you forget the office in a single look.",
}
function M.night_text(w)
	local pool = {}
	local function add(t) for _, x in ipairs(t) do table.insert(pool, x) end end
	add(NIGHTS)
	add(M.in_india(w) and NIGHTS_INDIA or NIGHTS_WEST)
	if require("game.life").home_tier() >= 3 then add(NIGHTS_LUX) end
	if M.marital(w) == "married" then add(NIGHTS_MARRIED); add(NIGHTS_MARRIED) end
	if w.rom.status == "wife" then add(NIGHTS_WIFE); add(NIGHTS_WIFE) end
	local t
	for _ = 1, 6 do
		t = U.pick(pool)
		if t ~= S.last_night then break end
	end
	S.last_night = t
	return (t:gsub("{name}", w.name:match("^(%S+)") or w.name))
end

-- protected: with a condom (1% chance of a pregnancy) or without (5%)
M.PREG_RAW, M.PREG_SAFE = 0.05, 0.01
function M.night(w, protected)
	local r = w.rom
	local home = require("game.life").home_tier()
	r.aff = U.clamp(r.aff + 4 + home, 0, 100)
	r.nights = (r.nights or 0) + 1
	r.last = S.q
	r.night_q = S.q
	M.cheating_check(w)
	if w.role and S.co then M.gossip(4) end
	if M.marital(w) == "married" then M.gossip(3) end
	sim().stress(-8)
	sim().milestone("first_night")
	-- she won't know for a few weeks: the news comes at the end of the quarter
	if not w.preg and U.chance(protected and M.PREG_SAFE or M.PREG_RAW) then
		w.preg = { stage = "conceived", q = S.q, planned = false, safe = protected }
	end
	return M.night_text(w)
end

-- Invite her to move to Delhi (your home). Her call: how close you are, what she'd leave behind, who she is.
M.HOME_CITY = "delhi"
local INVITE_ST = { dating = 0.12, fwb = 0.08, partner = 0.35, engaged = 0.6, wife = 0.85 }
local INVITE_PER = { romantic = 0.1, free = 0.08, party = 0.04, glam = 0.02, intellectual = 0, ambitious = -0.1, homebody = -0.15, traditional = -0.05 }
function M.can_invite(w)
	local r = w.rom
	if w.kind ~= "pool" or (M.her_home(w) or M.HOME_CITY) == M.HOME_CITY then return false end
	if not INVITE_ST[r.status] then return false end
	if r.aff < 60 then return false, "Get closer first (affection 60+)." end
	if w.invited_q and S.q - w.invited_q < 4 then return false, "You asked her " .. (S.q - w.invited_q == 0 and "this quarter" or "recently") .. ". Give it a year." end
	return true
end
function M.invite_odds(w)
	local r = w.rom
	local p = INVITE_ST[r.status] or 0
	p = p + (r.aff - 60) / 100
	p = p + (INVITE_PER[w.persona or "romantic"] or 0)
	p = p + (INDIA[M.her_home(w)] and 0.1 or -0.1)                  -- Mumbai to Delhi is a move; New York to Delhi is a new life
	if w.wants == "commitment" or w.wants == "family" then p = p + 0.05 end
	p = p + 0.03 * require("game.life").home_tier()
	if M.marital(w) == "married" then p = p * 0.3 end
	return U.clamp(p, 0.03, 0.9)
end
function M.invite_delhi(w)
	local r = w.rom
	local first = w.name:match("^(%S+)") or w.name
	local home = M.her_home(w)
	local from = D.city(home).name
	w.invited_q = S.q
	r.last = S.q
	if U.chance(M.invite_odds(w)) then
		local was_married = M.marital(w) == "married"
		w.visiting = nil
		w.from_city = home
		w.city = M.HOME_CITY
		w.moved_q = S.q
		r.aff = math.min(100, r.aff + 6)
		if was_married then w.marital = "separated"; M.gossip(12) end
		sim().milestone("she_moved")
		return true, first .. " says yes. She's packing up her life in " .. from .. " and moving to Delhi" ..
			(was_married and ", and leaving her husband to do it." or ". She's in town from now on.")
	end
	r.aff = math.max(0, r.aff - 2)
	local why = (w.persona == "ambitious") and "Her career is in " .. from .. ", and she's not giving it up."
		or (w.persona == "homebody" or w.persona == "traditional") and "Her family and her whole life are in " .. from .. "."
		or (r.status == "dating" or r.status == "fwb") and "It's too soon to move cities for this."
		or not INDIA[home] and "Delhi is a long way from home. Maybe one day."
		or "She thinks about it for a week, and says not now."
	return false, first .. " says no. " .. why
end

-- Invite her to Delhi for a quarter: any status from "met" up, any marital status. She flies in (you pay),
-- stays the quarter and flies home at the end of it. Ask again next quarter.
local VISIT_ST = { met = 0, dating = 0.1, fwb = 0.05, partner = 0.18, engaged = 0.25, wife = 0.3 }
local VISIT_PER = { free = 0.1, party = 0.08, romantic = 0.05, glam = 0.03, intellectual = 0, ambitious = -0.06, traditional = -0.08, homebody = -0.1 }
function M.her_home(w) return w.visiting or w.city end
function M.visit_fare(w)
	if require("game.life").has_jet() then return 0 end
	local a, b = D.city(M.her_home(w)).fly, D.city(M.HOME_CITY).fly
	return math.max(0.08, math.abs(a - b) + math.min(a, b) * 0.3)
end
function M.can_visit(w)
	local r = w.rom
	if w.kind ~= "pool" or VISIT_ST[r.status] == nil then return false end
	if w.visiting then return false, "She's in Delhi this quarter." end
	if (w.city or M.HOME_CITY) == M.HOME_CITY then return false end
	if r.aff < 30 then return false, "Get to know her a little first (affection 30+)." end
	if w.visit_asked == S.q then return false, "You asked this quarter. Try again next quarter." end
	return true
end
function M.visit_odds(w)
	local r = w.rom
	local p = 0.2 + r.aff / 160 + (VISIT_ST[r.status] or 0) + (VISIT_PER[w.persona or "romantic"] or 0)
	p = p + (INDIA[w.city] and 0.05 or -0.05)
	if M.marital(w) == "married" then p = p * 0.6 end     -- she needs a story for her husband
	return U.clamp(p, 0.05, 0.92)
end
function M.invite_visit(w)
	local r = w.rom
	local first = w.name:match("^(%S+)") or w.name
	local from = D.city(w.city).name
	w.visit_asked = S.q
	r.last = S.q
	if U.chance(M.visit_odds(w)) then
		w.visiting = w.city
		w.city = M.HOME_CITY
		r.aff = math.min(100, r.aff + 4)
		if M.marital(w) == "married" then M.gossip(4) end
		local story = M.marital(w) == "married" and " She's told her husband it's a work trip." or ""
		return true, first .. " is flying in from " .. from .. " and staying the quarter." .. story .. " Take her out; she flies home at the end of the quarter."
	end
	local why = w.persona == "ambitious" and "Work won't let her get away this quarter."
		or (w.persona == "homebody" or w.persona == "traditional") and "She can't get away from home right now."
		or M.marital(w) == "married" and "She can't find a reason her husband would believe."
		or "Not this quarter, she says. Ask again."
	return false, first .. " can't come. " .. why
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
	if M.marital(w) == "married" then
		if r.aff < 70 then return false, "She's married. Whatever this is, she isn't ready to call it anything." end
		r.status = "partner"; r.since = S.q
		return true, "She's still married, but she says you're the one she wants. It's an affair now, a serious one."
	end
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
	local ms = M.marital(w)
	if ms == "married" then return false, "She's married to someone else. Unless she leaves him, she can't marry you." end
	if ms == "separated" then return false, "She's separated, not divorced. She can't marry again until her divorce comes through." end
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
	r.how = r.how or (was == "wife" and "divorce" or "split")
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

-- a woman with news you haven't talked through yet
function M.pending_news()
	for _, w in ipairs(M.known()) do if w.preg and w.preg.stage == "news" then return w end end
end
-- who is expecting your child (she's decided to keep it)
function M.expecting()
	local out = {}
	for _, w in ipairs(M.known()) do if w.preg and w.preg.stage == "keeping" then table.insert(out, w) end end
	return out
end
function M.try_child(w)
	if w.preg then return "She's already expecting." end
	if U.chance(0.4) then
		w.preg = { stage = "keeping", q = S.q, due = S.q + 3, planned = true }
		return "She's pregnant! The baby is due in three quarters."
	end
	return "Not this time."
end

-- Unplanned: how likely she is to end the pregnancy. It is her decision; what you say moves it a little.
-- Region matters (in India a child outside marriage is a far bigger deal than in the West), and so does
-- who she is: a high-flying professional or a student has more to lose than a homemaker who wants a family.
local ST_BASE = { wife = 0.06, engaged = 0.18, partner = 0.32, fwb = 0.5, dating = 0.5, met = 0.5 }
local PER_TERM = { ambitious = 0.18, glam = 0.1, free = 0.08, party = 0.06, intellectual = 0.04, romantic = -0.08, homebody = -0.14, traditional = -0.22 }
function M.end_odds(w, wish)
	local r = w.rom
	local wed = r.status == "wife"
	local p = ST_BASE[r.status] or 0.5
	if M.marital(w) == "married" then p = 0.55 end
	if not wed then p = p + (M.in_india(w) and 0.22 or -0.06)
	elseif M.in_india(w) then p = p - 0.03 end
	p = p + (PER_TERM[w.persona or "romantic"] or 0)
	if w.kind == "client" or w.kind == "investor" or w.role then p = p + 0.12 + ((w.sen or 0) >= 3 and 0.06 or 0) end
	if w.student or (w.age or 30) < 24 then p = p + 0.15 end
	if (w.age or 30) >= 35 then p = p - 0.12 end
	if w.wants == "family" then p = p - 0.15 elseif w.wants == "commitment" then p = p - 0.05 end
	if wish == "keep" then p = p - 0.15 elseif wish == "end" then p = p + 0.18 end
	return U.clamp(p, 0.03, 0.95)
end

-- the talk. wish: "keep" (you'd like to keep it), "open" (her call, you'll support her), "end" (you're not ready)
function M.preg_talk(w, wish)
	local r = w.rom
	local first = w.name:match("^(%S+)") or w.name
	sim().stress(6)
	local ends = U.chance(M.end_odds(w, wish))
	if ends then
		w.preg = nil
		local d = wish == "open" and 5 or wish == "end" and 2 or -6
		r.aff = U.clamp(r.aff + d, 0, 100)
		r.last = S.q
		local why = (w.kind == "client" or w.kind == "investor" or w.role) and "Her career is at a point she won't risk."
			or (w.student or (w.age or 30) < 24) and "She's young, and she isn't ready to be a mother."
			or (r.status ~= "wife" and M.in_india(w)) and "Not like this, she says, not outside a marriage. Not here."
			or "She's thought about it hard, and it isn't the right time."
		local how = wish == "keep" and " You'd hoped otherwise, and she knows it. It sits between you for a while."
			or wish == "open" and " You stood by her, and she won't forget that."
			or " You were honest with each other. It was a hard few weeks."
		return first .. " decides not to go ahead with the pregnancy. " .. why .. how, "bad"
	end
	-- she keeps the baby
	r.last = S.q
	if wish == "end" then
		r.aff = U.clamp(r.aff - 15, 0, 100)
	else
		r.aff = U.clamp(r.aff + (wish == "keep" and 10 or 6), 0, 100)
	end
	if M.marital(w) == "married" then
		if U.chance(0.5) then
			w.marital = "separated"
			r.status = "partner"; r.since = S.q
			w.preg.stage = "keeping"; w.preg.due = w.preg.q + 3
			M.gossip(20)
			return first .. " is keeping the baby, and she's leaving her husband. It will be all over town by the weekend.", "love"
		end
		w.preg = nil
		r.status = "ex"; r.how = "never"
		M.gossip(8)
		return first .. " is keeping the baby, and staying with her husband. She asks you never to contact her again. The child will grow up as his.", "bad"
	end
	w.preg.stage = "keeping"; w.preg.due = w.preg.q + 3
	local tail
	if r.status == "wife" then tail = "You're going to be a father."
	elseif wish == "end" then tail = "She's keeping it, with or without you. Things are strained."
	elseif M.in_india(w) then tail = "There'll be talk: a baby outside marriage still raises eyebrows here. Her family wants to know your intentions."
	else tail = "Plenty of couples here don't marry first. You're going to be a father." end
	return first .. " is keeping the baby. It's due " .. U.qname(w.preg.due) .. ". " .. tail, "love"
end

------------------------------------------------------------------ the quarter
-- older saves kept one pregnancy on the family; move it to the mother
function M.migrate()
	local fam = S.family
	if fam and fam.pregnant then
		local w = M.find(fam.pregnant.by)
		if w and not w.preg then w.preg = { stage = "keeping", q = fam.pregnant.due - 3, due = fam.pregnant.due, planned = true } end
		fam.pregnant = nil
	end
end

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
					r.status = "ex"; r.how = "faded"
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
		p.rom.how = "cheated"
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
	-- visitors fly home
	for _, w in ipairs(S.women or {}) do
		if w.visiting then
			w.city = w.visiting
			w.visiting = nil
			if w.rom.status ~= "ex" then table.insert(ev, w.name .. " flew back to " .. D.city(w.city).name .. ".") end
		end
	end
	-- babies, and news of babies
	local fam = S.family
	for _, w in ipairs(M.known()) do
		local pr = w.preg
		if pr and pr.stage == "conceived" and S.q > pr.q then
			pr.stage = "news"
		elseif pr and pr.stage == "keeping" and S.q >= pr.due then
			local sex = U.chance(0.5) and "f" or "m"
			local first
			if w.eth then first = N.eth_name(w.eth, sex):match("^(%S+)") end
			first = first or U.pick(N.REGIONS.delhi[sex == "f" and 2 or 1])
			local wed = w.rom.status == "wife"
			table.insert(fam.kids, { name = first, sex = sex, born = S.q, mother = w.name, mother_id = w.id, wed = wed })
			w.preg = nil
			table.insert(ev, "A " .. (sex == "f" and "daughter" or "son") .. ", " .. first .. ", is born to " .. (wed and "you and " or "") .. w.name .. "!")
			sim().milestone("first_child")
			if not wed then
				M.gossip(M.in_india(w) and 12 or 3)
				if M.in_india(w) then S.player.reputation = math.max(0, S.player.reputation - 4) end
			end
		end
	end
	-- marriages that change: an affair that becomes everything, a divorce that comes through, a husband who finds out
	for _, w in ipairs(M.known()) do
		local r, ms = w.rom, w.marital
		if r.status ~= "ex" and r.status ~= "rejected" then
			if ms == "married" and r.status == "partner" and r.aff >= 85 and U.chance(0.1) then
				w.marital = "separated"
				table.insert(ev, w.name .. " has left her husband. For you.")
				M.gossip(12)
			elseif ms == "separated" and U.chance(0.25) then
				w.marital = "divorced"
				table.insert(ev, w.name .. "'s divorce has come through. She's free to marry again.")
			elseif ms == "married" and r.last == S.q and U.chance(0.08) then
				r.aff = math.max(0, r.aff - 30)
				M.gossip(10)
				if r.aff < 30 or U.chance(0.4) then
					r.status = "ex"; r.how = "husband"
					table.insert(ev, w.name .. "'s husband found out. She's ended it with you.")
				else
					table.insert(ev, w.name .. "'s husband found out. There was a scene; she's still seeing you, but it's a mess.")
				end
			end
		end
	end
	M.comebacks(ev)
	if #ev > 0 then rep.love = ev end
end


------------------------------------------------------------------ second chances
-- Women who said no, and exes, can come back years later, more likely the further you've come
-- since. Exes care a lot about money; a dollar-billionaire gets calls he never expected.
-- Net worth is in lakh: 10,000 = ₹100 Cr, 1,00,000 = ₹1,000 Cr, 8,30,000 = ₹8,300 Cr (US$1 bn).
function M.wealth_tier(nw)
	nw = nw or sim().net_worth()
	return nw >= 830000 and 3 or nw >= 100000 and 2 or nw >= 10000 and 1 or 0
end
local WAIT = { no = 8, faded = 4, split = 4, divorce = 8, cheated = 6, husband = 6, never = 12 }
local WARM = { no = 1, faded = 1.2, split = 1, divorce = 0.6, cheated = 0.5, husband = 0.6, never = 0.3 }
function M.comeback_odds(w)
	local r = w.rom
	local f = r.fell
	if not f or (r.status ~= "ex" and r.status ~= "rejected") then return 0 end
	if S.q - f.q < (WAIT[r.how or "split"] or 4) then return 0 end
	local tier, was = M.wealth_tier(), f.tier or 0
	local rise = math.max(0, M.appeal() - f.pull)
	local ex = r.status == "ex"
	local money = (w.wants == "status" or w.wants == "security") and 1.6 or (w.wants == "fun" and 1 or 0.6)
	local p = (ex and 0.015 or 0.02) + rise / 250
	-- money talks louder to someone who knew you before it
	p = p + math.max(0, tier - was) * (ex and 0.05 or 0.03) * money
	p = p * (WARM[r.how or "split"] or 1) * M.gap_factor(w)
	return math.min(p, 0.4), tier
end
local BACK_NO = {
	"%s turned you down %d years ago. She's seen how far you've come, and she's messaged you: coffee sometime?",
	"%s, who once said no to you, sends a message out of the blue. \"I think I was wrong about you.\"",
}
local BACK_EX = {
	"%s got in touch. She's been thinking about you, and wants to meet.",
	"%s messaged late at night. \"Do you ever think about us?\"",
}
local BACK_RICH = {
	"%s saw you on the rich list. She's \"just checking in\", and very keen to meet.",
	"%s turns up at your office reception, unannounced. She'd like to try again.",
}
function M.comebacks(ev)
	local tier = M.wealth_tier()
	local cand = {}
	for _, w in ipairs(M.known()) do
		local r = w.rom
		if r.status == "ex" or r.status == "rejected" then
			-- the moment she walked away: how you stood then, to measure how far you've come since
			if not r.fell then r.fell = { q = r.when or S.q, pull = M.appeal(), tier = tier } end
			local p = M.comeback_odds(w)
			if p > 0 and U.chance(p) then table.insert(cand, { w = w, p = p }) end
		end
	end
	table.sort(cand, function(a, b) return a.p > b.p end)
	for i = 1, math.min(2, #cand) do     -- at most two a quarter, so each one is an event
		local w = cand[i].w
		local r = w.rom
		local years = math.max(1, math.floor((S.q - r.fell.q) / 4 + 0.5))
		local line
		if r.status == "rejected" then
			line = string.format(BACK_NO[U.irnd(1, #BACK_NO)], w.name, years)
			w.rom = { aff = 20, status = "met", since = S.q, last = S.q, dates = 0, nights = 0, via = "back", back = true }
		else
			local rich = tier >= 2 and tier > (r.fell.tier or 0)
			line = string.format((rich and BACK_RICH or BACK_EX)[U.irnd(1, 2)], w.name)
			w.rom = { aff = rich and 40 or 32, status = "dating", since = S.q, last = S.q, dates = r.dates or 1, nights = r.nights or 0, via = "back", back = true }
		end
		table.insert(ev, line)
		sim().milestone("comeback")
	end
end
return M
