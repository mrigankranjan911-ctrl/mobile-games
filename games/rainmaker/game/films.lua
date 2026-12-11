-- Films & streaming (0.8.0): the slate. You greenlight a film (budget, genre, a lead actress and a
-- lead actor from the art pack v5 stars), shoot it over two to four quarters from cash and the
-- credit line, then release it: the box office depends on how well it was made, the stars' pull,
-- the genre's mood and luck (sleeper hits and flops both happen). Its rights (streaming, TV,
-- music, overseas, brand placements) sell to buyers as deals before or after release; released
-- films join your library and catalogue, which you license out for years.
-- The actresses are also the top tier of the dating pool (game/romance.lua, tier 5 "Superstar").
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local SX = require("game.sectors")
local SD = require("game.stars_data")
local M = {}
local SIM_MOD, BIZ_MOD, IND_MOD, ROM_MOD = "game.sim", "game.biz", "game.industry", "game.romance"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local function B() return require(BIZ_MOD) end
local function IND() return require(IND_MOD) end
local function R() return require(ROM_MOD) end

M.BUDGETS = {
	{ id = "small", name = "Small film", cost = 1000, q = 2, note = "Cheap; now and then a sleeper hit" },
	{ id = "mid", name = "Mid-size film", cost = 4000, q = 2, note = "The bread and butter" },
	{ id = "big", name = "Big film", cost = 12000, q = 3, note = "Sets, songs and a wide release" },
	{ id = "tentpole", name = "Tentpole", cost = 35000, q = 4, note = "A franchise bet" },
}
M.GENRES = {
	{ id = "action", name = "Action" }, { id = "romance", name = "Romance" }, { id = "comedy", name = "Comedy" },
	{ id = "thriller", name = "Thriller" }, { id = "drama", name = "Drama" }, { id = "family", name = "Family & mythology" },
}
-- 0.8.1 (owner's point, 11 Dec): Bollywood, the South, Hollywood and London make their money
-- differently. Per market: what a film of each size costs to make (lakh; Rs 84 = $1, Rs 106 = GBP 1),
-- marketing and release (P&A) as a share of the making, the producer's cut of the box office,
-- what each right fetches as a share of the film's cost, how big the box office runs against
-- cost (k: a typical film's gross is about k x its cost) and how wild it is, the stars' fees,
-- and tax credits. Desk research, Dec 2026:
--   Hindi: producers keep about 40-50% of the nett; digital, satellite and music rights often
--     recover 60-90% of the cost before release; P&A about a tenth.
--   South: the same shape, with TV and Hindi dubs stronger and budgets a little lower.
--   Hollywood: P&A about half the production budget or more; studios keep about 45% of the
--     global box office; a film needs about 2.5x its budget to break even; streaming pays less of
--     the cost; A-list fees are three times Indian rates.
--   British: independent films (up to GBP 15m) get the 53% expenditure credit, about 32% of the
--     budget after tax and the 80% cap; bigger ones 34%, about 20%. They are financed by selling
--     territories before they're made; distributors keep more.
M.MARKETS = {
	{ id = "hindi", name = "Hindi film", city = "mumbai", where = "Mumbai",
		budgets = { 1000, 4000, 12000, 35000 }, pa = 0.12, share = 0.40, k = 1.1, sigma = 0.7,
		rights = { fm_digital = { 0.30, 0.50 }, fm_satellite = { 0.08, 0.20 }, fm_music = { 0.06, 0.18 }, fm_overseas = { 0.05, 0.20 }, fm_brand = { 0.02, 0.05 } },
		fee = { india = 1, global = 1.2 }, fit = { india = 1, global = 0.65 },
		blurb = "Big stars, songs, and rights pre-sold to streaming, TV and music labels that often cover most of the cost before release. Producers keep about 40% of the box office; marketing is about a tenth." },
	{ id = "south", name = "South Indian film", city = "bengaluru", where = "Bengaluru",
		budgets = { 800, 3000, 10000, 30000 }, pa = 0.10, share = 0.45, k = 1.1, sigma = 0.75,
		rights = { fm_digital = { 0.25, 0.45 }, fm_satellite = { 0.10, 0.22 }, fm_music = { 0.04, 0.12 }, fm_overseas = { 0.05, 0.15 }, fm_brand = { 0.01, 0.04 } },
		fee = { india = 0.9, global = 1.2 }, fit = { india = 1, global = 0.6 },
		blurb = "Fierce fan bases and a strong theatrical market; TV and Hindi-dubbed rights pay well. A bit cheaper than Hindi film, and a pan-India hit can be enormous." },
	{ id = "hollywood", name = "Hollywood", city = "losangeles", where = "Los Angeles",
		budgets = { 12600, 42000, 100000, 210000 }, pa = 0.6, share = 0.45, k = 2.3, sigma = 0.8,
		rights = { fm_digital = { 0.12, 0.25 }, fm_satellite = { 0.03, 0.08 }, fm_music = { 0.005, 0.02 }, fm_overseas = { 0.02, 0.06 }, fm_brand = { 0.03, 0.08 } },
		fee = { india = 1.5, global = 3 }, fit = { india = 0.65, global = 1 },
		blurb = "Global box office on a huge scale, but marketing costs half the budget or more and rights cover far less: a film needs about two and a half times its budget to break even. Big hits are very big." },
	{ id = "british", name = "British film", city = "london", where = "London",
		budgets = { 3200, 12700, 31800, 84800 }, pa = 0.3, share = 0.35, k = 1.25, sigma = 0.75,
		rights = { fm_digital = { 0.10, 0.25 }, fm_satellite = { 0.05, 0.12 }, fm_music = { 0.005, 0.02 }, fm_overseas = { 0.20, 0.40 }, fm_brand = { 0.01, 0.03 } },
		fee = { india = 1, global = 1 }, fit = { india = 0.75, global = 1 },
		credit = { small = 15900, low = 0.318, high = 0.204 },
		blurb = "Financed by selling territories abroad before shooting, plus the UK's tax credit (about a third of the budget for films under GBP 15m, a fifth above). Distributors keep more of a modest box office." },
}
function M.market(id)
	for _, m in ipairs(M.MARKETS) do if m.id == id then return m end end
	return M.MARKETS[1]
end
-- Hollywood and British films need an office there
function M.can_make(mid)
	local m = M.market(mid)
	if m.id == "hindi" or m.id == "south" then return true end
	return S().co.branches[m.city] == true
end
local function region(x) return (x.city == "mumbai" or x.city == "bengaluru" or x.city == "delhi") and "india" or "global" end
M.region = region
-- the producer's cut and the rights table (older films, before markets, were all Hindi)
function M.SHARE_OF(f) return M.market(f.market).share end

local TITLE = {
	action = { { "Operation", "Code", "Iron", "Last", "Red", "Midnight", "Thunder", "Silent" }, { "Garuda", "Storm", "Border", "Agni", "Hunt", "Siege", "Vendetta", "Frontier" } },
	romance = { { "Monsoon", "Second", "Paper", "Saffron", "Late", "Distant", "Little", "Silver" }, { "Letters", "Summer", "Promise", "Rain", "Hearts", "Kismet", "Shores", "Moon" } },
	comedy = { { "Total", "Double", "Mr and Mrs", "Big Fat", "Lucky", "Full", "Crazy", "Uncle" }, { "Shaadi", "Chaos", "Jugaad", "Trouble", "Family", "Masti", "Mix-up", "Dhamaal" } },
	thriller = { { "The", "Seventh", "Dead", "Black", "Hidden", "Final", "Cold", "Glass" }, { "Witness", "Alibi", "Hour", "Signal", "File", "Room", "Verdict", "Tide" } },
	drama = { { "A", "The", "Two", "Quiet", "Distant", "Broken", "Golden", "Small" }, { "Inheritance", "Season", "River", "Sons", "House", "Years", "Return", "Town" } },
	family = { { "Bal", "Return of", "Legend of", "Raja", "Kingdom of", "Song of", "Little", "Brave" }, { "Hanuman", "the Tiger", "Lakshya", "Mahal", "Ganga", "the Elephant", "Prince", "Sarthi" } },
}

------------------------------------------------------------------ the stars
-- actresses are pool women (they can be dated); actors live in S.actors
local BIO = {
	"A household name. Twenty films, a shelf of awards and a waiting list.",
	"Two hits in, and every director in town is calling.",
	"One small film behind her and a screen test everyone's talking about. One hit would change everything.",
}
local YOUNG_STAR = "A star at nineteen after one enormous hit; every film since has opened big."
function M.ensure_stars()
	local st = S()
	if not st then return end
	st.women = st.women or {}
	-- 0.9.1: stars added in later art packs join older games too
	local have = 0
	if st.stars_made then for _, w in ipairs(st.women) do if w.star and w.star > have then have = w.star end end end
	if st.stars_made and have >= #SD.actresses then return end
	for i, a in ipairs(SD.actresses) do
		if i > have then
		local row = a[4]
		local per = row == 1 and U.pick({ "glam", "ambitious", "free" }) or row == 3 and U.pick({ "romantic", "free", "homebody", "ambitious", "intellectual" }) or U.pick({ "glam", "romantic", "free", "party" })
		table.insert(st.women, { id = W.nid("w"), name = a[1], eth = a[2], age = a[3], city = a[5], persona = per,
			wants = U.pick({ "status", "commitment", "fun", "security" }), tier = 5, pt = string.format("star_f_%02d", i), kind = "pool",
			star = i, pull = a[6], fee = a[7], row = row,
			marital = (a[3] >= 38 and U.chance(0.3)) and "married" or (a[3] >= 34 and U.chance(0.12)) and "divorced" or "single",
			bio = (row == 1 and a[3] < 26) and YOUNG_STAR or BIO[row],
			rom = { aff = 0, status = "unmet" } })
		end
	end
	if st.stars_made then return end
	st.stars_made = true
	st.actors = {}
	for i, a in ipairs(SD.actors) do
		table.insert(st.actors, { id = "actor" .. i, name = a[1], eth = a[2], age = a[3], row = a[4], city = a[5], pull = a[6], fee = a[7],
			pt = string.format("star_m_%02d", i) })
	end
end
function M.actresses()
	M.ensure_stars()
	local out = {}
	for _, w in ipairs(S().women or {}) do if w.star then table.insert(out, w) end end
	table.sort(out, function(a, b) return a.pull > b.pull end)
	return out
end
function M.actor(id) for _, a in ipairs(S().actors or {}) do if a.id == id then return a end end end
function M.actors()
	M.ensure_stars()
	local out = {}
	for _, a in ipairs(S().actors or {}) do table.insert(out, a) end
	table.sort(out, function(x, y) return x.pull > y.pull end)
	return out
end
function M.actress(id) return R().find(id) end
-- what she asks of you: less if she likes you, much less if she's yours; Hollywood pays more
function M.fee(w, mid)
	local f = w.fee * M.market(mid).fee[region(w)]
	local st = w.rom and w.rom.status
	if st == "partner" or st == "engaged" or st == "wife" then f = f * 0.6
	elseif (w.rom and w.rom.aff or 0) >= 50 then f = f * 0.8 end
	return U.round(f, 0)
end
function M.actor_fee(a, mid) return U.round(a.fee * M.market(mid).fee[region(a)], 0) end
-- how much a star draws in this market (an Indian star means less in Hollywood, and the other way round)
function M.draw(x, mid) return math.floor(x.pull * M.market(mid).fit[region(x)] + 0.5) end
-- her drawing power, his, and together
function M.star_power(f) return (f.pull_f or 75) * 0.5 + (f.pull_m or 75) * 0.5 end

------------------------------------------------------------------ the slate
function M.slate(co) co = co or S().co; co.films = co.films or {}; return co.films end
function M.trend(g)
	local st = S()
	st.film_trend = st.film_trend or {}
	st.film_trend[g] = st.film_trend[g] or 1
	return st.film_trend[g]
end
function M.title(genre)
	local t = TITLE[genre] or TITLE.drama
	for _ = 1, 20 do
		local name = U.pick(t[1]) .. " " .. U.pick(t[2])
		local used = false
		for _, co in ipairs(S().cos or {}) do for _, f in ipairs(co.films or {}) do if f.title == name then used = true end end end
		if not used then return name end
	end
	return U.pick(t[1]) .. " " .. U.pick(t[2]) .. " 2"
end
------------------------------------------------------------------ careers (0.9.1)
-- Owner's call (11 Dec): newcomers, rising stars and stars, and a system for their power to rise
-- and fall with each film. A hit means most to a newcomer and least to a star; a flop costs a star
-- most. Pull: drawing power; fees follow it (x e^(change/11): +7 nearly doubles a fee). Newcomers
-- become rising stars at 70, rising stars become stars at 84; a star below 78 slips back.
M.CAREER = { "Star", "Rising star", "Newcomer" }
local MOVE = {
	{ Blockbuster = 3, Hit = 1, Average = 0, Flop = -3, Disaster = -6 },
	{ Blockbuster = 7, Hit = 4, Average = 1, Flop = -3, Disaster = -5 },
	{ Blockbuster = 12, Hit = 7, Average = 2, Flop = -2, Disaster = -4 },
}
function M.career(x) return M.CAREER[x.row or 2] end
function M.career_move(x, verdict)
	local row = x.row or 2
	local d = MOVE[row][verdict] or 0
	local old = x.pull
	x.pull = U.clamp(x.pull + d, 30, 98)
	x.fee = math.max(30, U.round(x.fee * math.exp((x.pull - old) / 11), 0))
	x.films = (x.films or 0) + 1
	x.last = verdict
	if verdict == "Hit" or verdict == "Blockbuster" then x.hits = (x.hits or 0) + 1 end
	if verdict == "Flop" or verdict == "Disaster" then x.flops = (x.flops or 0) + 1 end
	local was = row
	if row == 3 and x.pull >= 70 then row = 2 end
	if row == 2 and x.pull >= 84 then row = 1 end
	if row == 1 and x.pull < 78 then row = 2 end
	x.row = row
	if row ~= was then
		x.moved = row < was and "up" or "down"
		W.news(x.name .. (row < was and (" is now a " .. M.CAREER[row]:lower() .. ".") or " has slipped from the A-list."), row < was and "good" or "bad")
	end
	return d
end

-- the ones that exist, of a few that might not
function M.present(...)
	local out = {}
	for i = 1, select("#", ...) do local x = select(i, ...); if x then table.insert(out, x) end end
	return out
end
function M.budget(id) for _, b in ipairs(M.BUDGETS) do if b.id == id then return b end end end
-- 0.8.2: who makes a film. Crew members shoot it (their talent is the craft; short of crew, it
-- suffers), a writer-director shapes it, a producer keeps the shoot on budget, and rights sellers
-- bring buyers and better prices.
M.CREW = { small = 2, mid = 3, big = 5, tentpole = 8 }
function M.crew_need(co)
	local n = 0
	for _, f in ipairs(M.slate(co)) do if f.status == "shooting" then n = n + (M.CREW[f.budget] or 3) end end
	return n
end
local function role_of(co, role)
	local out = {}
	for _, s in ipairs(co.staff or {}) do if s.role == role and not s.exec then table.insert(out, s) end end
	table.sort(out, function(a, b) return a.talent > b.talent end)
	return out
end
M.role_of = role_of
-- the crew's average talent (film people count in full, others less) and how fully staffed:
-- what a quarter of shooting adds to the film
function M.craft_parts(co)
	co = co or S().co
	local t, n = 0, 0
	for _, s in ipairs(co.staff or {}) do
		if s.role == "eng" and s.assign == "delivery" then
			n = n + 1
			t = t + s.talent - ((s.spec == "films" or s.spec == "series" or s.spec == "vfx") and 0 or 10)
		end
	end
	local crew = n > 0 and t / n or 30
	local need = B().delivery_need()
	local staffed = need > 0 and math.min(1, B().delivery_capacity() / need) or 1
	return crew, staffed, role_of(co, "pm")[1]
end
function M.craft(co)
	local crew, staffed = M.craft_parts(co)
	return U.clamp(crew * (0.4 + 0.6 * staffed) + S().player.skills.product * 0.05, 0, 100)
end
-- the development head polishes every script (-3 to +6)
function M.dev_bonus(co)
	local d = role_of(co or S().co, "pm")[1]
	return d and U.clamp((d.talent - 50) / 7, -3, 6) or 0
end

------------------------------------------------------------------ writers and directors (0.9.0)
-- Owner's point (11 Dec): the writer and the director both matter, separately. As in the
-- industry they're hired per film, not kept on payroll. 36 of each: 24 Indian (Mumbai, Bengaluru),
-- 12 global (Los Angeles, London); ratings spread 4 at 90+, 7 in the 80s, 8 in the 70s, 11 from
-- 50 to 69 and 6 below 50. Fees (desk research, Dec 2026): the very top Indian directors take
-- Rs 25-80 Cr and more with profit shares, a good one Rs 5-15 Cr, a newcomer Rs 25-75 L; the
-- top writers Rs 3-5 Cr, most Rs 20 L-1 Cr. Hollywood pays the market's rate on top.
local BANDS = { { 90, 97, 4 }, { 80, 89, 7 }, { 70, 79, 8 }, { 50, 69, 11 }, { 30, 49, 6 } }
local HOMES = {}
for i = 1, 16 do HOMES[i] = "mumbai" end
for i = 17, 24 do HOMES[i] = "bengaluru" end
for i = 25, 31 do HOMES[i] = "losangeles" end
for i = 32, 36 do HOMES[i] = "london" end
function M.ensure_creatives()
	local st = S()
	if not st or st.creatives then return end
	st.creatives = {}
	for _, kind in ipairs({ "director", "writer" }) do
		local ratings = {}
		for _, b in ipairs(BANDS) do for _ = 1, b[3] do table.insert(ratings, U.irnd(b[1], b[2])) end end
		for i = #ratings, 2, -1 do local j = math.random(i); ratings[i], ratings[j] = ratings[j], ratings[i] end
		for i = 1, 36 do
			local city = HOMES[i]
			local sex = U.chance(kind == "director" and 0.25 or 0.4) and "f" or "m"
			local cats = city == "losangeles" and { "v4_us", "sales_us" } or city == "london" and { "v4_uk", "sales_uk" } or { "creative", "v4_pm", "eng_senior" }
			local pt, name = W.face(cats, sex, city)
			table.insert(st.creatives, { id = (kind == "director" and "dir" or "wri") .. i, kind = kind, name = name, sex = sex, pt = pt, city = city,
				rating = ratings[i], genre = U.pick(M.GENRES).id, films = 0 })
		end
	end
end
function M.creatives(kind)
	M.ensure_creatives()
	local out = {}
	for _, c in ipairs(S().creatives) do if c.kind == kind then table.insert(out, c) end end
	table.sort(out, function(a, b) return a.rating > b.rating end)
	return out
end
function M.creative(id)
	for _, c in ipairs(S().creatives or {}) do if c.id == id then return c end end
end
function M.creative_fee(c, mid)
	if not c then return 0 end
	local base = 30 * math.exp((c.rating - 40) / 11)
	base = c.kind == "director" and math.max(25, base) or math.max(5, base * 0.12)
	return U.round(base * M.market(mid).fee[region(c)], 0)
end
-- on one of your shoots
function M.busy(c)
	for _, co in ipairs(S().cos or { S().co }) do
		for _, f in ipairs(co.films or {}) do
			if f.status == "shooting" and (f.director == c.id or f.writer == c.id) then return f end
		end
	end
end

-- producers: one keeps about two shoots on budget-- producers: one keeps about two shoots on budget
function M.producer_cover(co)
	co = co or S().co
	local p = role_of(co, "csm")
	local shoots = 0
	for _, f in ipairs(M.slate(co)) do if f.status == "shooting" then shoots = shoots + 1 end end
	if shoots == 0 then return 1, p end
	return math.min(1, #p * 2 / shoots), p
end
-- rights sellers: more buyers call, and they pay a little more (up to three sellers count)
function M.sellers(co) return math.min(3, #role_of(co or S().co, "sales")) end
-- the cost to make a film of this size in this market
function M.make_cost(bid, mid)
	for i, b in ipairs(M.BUDGETS) do if b.id == bid then return M.market(mid).budgets[i] end end
end
function M.quote(bid, w, a, mid, dr, wr)
	return M.make_cost(bid, mid) + (w and M.fee(w, mid) or 0) + (a and M.actor_fee(a, mid) or 0) + M.creative_fee(dr, mid) + M.creative_fee(wr, mid)
end
-- a third up front (the stars sign), the rest as it's shot
function M.can_greenlight(cost)
	local co = S().co
	local need = cost * 0.3
	return co.cash + math.max(0, B().credit_limit() - co.loan) >= need, need
end
-- what you have to pay a shoot with: cash and the bank's room
function M.means() local co = S().co; return co.cash + math.max(0, B().credit_limit() - co.loan) end
local RIGHT_IDS = { "fm_digital", "fm_satellite", "fm_music", "fm_overseas", "fm_brand" }
function M.greenlight(bid, genre, w, a, mid, dr, wr)
	local co = S().co
	mid = mid or "hindi"
	local b = M.budget(bid)
	local f = { id = W.nid("film"), title = M.title(genre), genre = genre, budget = bid, market = mid, make = M.make_cost(bid, mid),
		cost = M.quote(bid, w, a, mid, dr, wr), paid = 0,
		q_left = b.q, q_total = b.q, lead_f = w.id, lead_m = a.id, pull_f = M.draw(w, mid), pull_m = M.draw(a, mid), status = "shooting",
		director = dr and dr.id, writer = wr and wr.id, rights = {}, started = S().q }
	table.insert(M.slate(co), f)
	IND().pay_capex(f, f.cost * 0.3)
	-- making a film comes with its rights to sell
	local have = {}
	for _, oid in ipairs(co.offerings) do have[oid] = true end
	for _, oid in ipairs(RIGHT_IDS) do if not have[oid] then B().add_offering(oid) end end
	-- she's on your set now
	local r = w.rom
	-- a newcomer's first film: you're launching her, and she knows it
	local debut = w.row == 3 and not w.debut
	if debut then w.debut = f.id; f.debut = true end
	if r.status == "unmet" then
		w.rom = { aff = U.irnd(24, 34) + (debut and 14 or 0), status = "met", since = S().q, last = S().q, dates = 0, nights = 0, via = "film" }
	else
		r.aff = math.min(100, r.aff + (debut and 14 or 6)); r.last = S().q
	end
	W.news(co.name .. " greenlights " .. f.title .. ", " .. (debut and ("launching " .. w.name .. " opposite ") or ("starring " .. w.name .. " and ")) .. a.name ..
		(dr and (", directed by " .. dr.name) or "") .. ".", "good")
	f.calls = M.buyers_call(f)
	sim().milestone("first_film")
	return f
end
function M.release(f) f.status = "releasing" end
-- how good it came out: the director, the writer (with your development head's polish), the
-- crew's craft over the shoot, the CTO and luck
function M.quality_parts(f, co)
	local dr, wr = M.creative(f.director), M.creative(f.writer)
	local d = dr and (dr.rating + (dr.genre == f.genre and 4 or 0)) or 55
	local w = (wr and wr.rating or 55) + M.dev_bonus(co)
	local crew = (f.craft or 0) / math.max(1, f.q_total - (f.q_left or 0))
	return d, w, crew
end
function M.quality(f, co)
	local d, w, crew = M.quality_parts(f, co)
	return U.clamp(math.floor(0.32 * d + 0.26 * w + 0.22 * crew + B().exec_bonus("cto") * 3 + 12 + U.rnd(-10, 10)), 10, 98)
end
-- 0.8.2: a co-producer pays what's left of the shoot for a share of the box office
function M.copro_terms(f)
	local left = math.max(0, f.cost - f.paid)
	return left, U.clamp(left / f.cost * 1.5, 0.1, 0.8)
end
function M.coproduce(f)
	local left, cut = M.copro_terms(f)
	f.paid = f.cost
	f.copro = cut
	f.copro_paid = left
	f.stalled = nil
	return left, cut
end

------------------------------------------------------------------ rights
-- 0.9.0 (owner's point, 11 Dec): rights are sold territory by territory, through the same sales
-- engine as everything else. India: streaming, satellite TV, music and brand placements; abroad:
-- worldwide streaming and theatrical distribution in North America, the UK and Europe, the Gulf
-- and Asia-Pacific (a Hollywood film's home is North America, a British film's the UK: those it
-- distributes itself). Each market splits a right's value across its territories.
M.TERRS = { india = "India", global = "worldwide", na = "North America", uk = "UK & Europe", gulf = "the Gulf", apac = "Asia-Pacific" }
local RIGHT_TERRS = { fm_digital = { "india", "global" }, fm_satellite = { "india" }, fm_music = { "india" }, fm_overseas = { "na", "uk", "gulf", "apac" }, fm_brand = { "india" } }
local SPLIT = {
	hindi = { fm_digital = { india = 0.75, global = 0.25 }, fm_overseas = { na = 0.35, uk = 0.25, gulf = 0.25, apac = 0.15 } },
	south = { fm_digital = { india = 0.8, global = 0.2 }, fm_overseas = { na = 0.35, uk = 0.15, gulf = 0.3, apac = 0.2 } },
	hollywood = { fm_digital = { india = 0.1, global = 0.9 }, fm_overseas = { na = 0, uk = 0.45, gulf = 0.15, apac = 0.4 } },
	british = { fm_digital = { india = 0.15, global = 0.85 }, fm_overseas = { na = 0.55, uk = 0, gulf = 0.1, apac = 0.35 } },
}
function M.split(f, oid, terr)
	local t = (SPLIT[f.market or "hindi"] or SPLIT.hindi)[oid]
	if not t then return terr == "india" and 1 or 0 end
	return t[terr] or 0
end
-- the buyers, where they are and what they cover
M.BUYERS = {
	["Cinevault"] = { "global", "losangeles" }, ["Kaleido+"] = { "global", "london" }, ["Lumen Play"] = { "global", "newyork" },
	["Hotplay"] = { "india", "mumbai" }, ["Stream Bharat"] = { "india", "mumbai" },
	["Diaspora Films UK"] = { "uk", "london" }, ["Northern Lights Distribution"] = { "uk", "london" },
	["Bayfront Distribution"] = { "na", "losangeles" }, ["Big Apple Desi Cinemas"] = { "na", "newyork" },
	["Crescent Gulf Pictures"] = { "gulf", "mumbai" }, ["Southern Star Pictures"] = { "apac", "melbourne" }, ["Lotus Asia Pictures"] = { "apac", "melbourne" },
}
-- the film buyers added in 0.9.0 join older worlds too; everyone gets a territory
function M.ensure_buyers()
	local st = S()
	if not st or not (st.sx_clients and st.sx_clients.film) then return end
	local by = {}
	for _, c in ipairs(st.clients) do by[c.name] = c end
	local sx = SX.get("film")
	for _, kind in ipairs(sx.clients) do
		for _, name in ipairs(kind.names) do
			local c = by[name]
			local b = M.BUYERS[name]
			if not c then
				c = { id = W.nid("c"), name = name, ind = "retail", size = kind.tier, pay = U.irnd(0, 2), status = "none", city = b and b[2] or U.pick(kind.cities),
					sx_made = true, net = kind.net, buys = { film = kind.id } }
				table.insert(st.clients, c)
			end
			if b and not c.terr then c.terr = b[1]; if c.sx_made then c.city = b[2] end end
		end
	end
end
function M.terr(cl, oid)
	local kind = cl.buys and cl.buys.film
	if kind == "ott" then return cl.terr or (D.city(cl.city).country == "IN" and "india" or "global") end
	if kind == "distrib" then
		if cl.terr then return cl.terr end
		local c = cl.city
		return (c == "newyork" or c == "losangeles" or c == "sanfrancisco") and "na" or c == "melbourne" and "apac" or c == "london" and "uk" or "gulf"
	end
	return "india"
end
local function key(oid, terr) return oid .. "@" .. terr end
-- sold already (films from before 0.9.0 sold a right everywhere at once)
function M.sold(f, oid, terr) return f.rights[oid] == true or f.rights[key(oid, terr)] == true end
local function busy_rights(co)
	local busy = {}
	for _, d in ipairs(co.deals or {}) do
		for _, pt in ipairs(d.parts or {}) do if pt.film then busy[pt.film .. key(pt.oid, pt.terr or "india")] = true end end
	end
	return busy
end
-- every right a film has to sell, as { oid, terr, weight }
function M.rights_of(f)
	local out = {}
	for _, oid in ipairs(RIGHT_IDS) do
		for _, t in ipairs(RIGHT_TERRS[oid]) do
			local w = M.split(f, oid, t)
			if w > 0 then table.insert(out, { oid, t, w }) end
		end
	end
	return out
end
function M.rights_count(f)
	local n, sold = 0, 0
	for _, r in ipairs(M.rights_of(f)) do n = n + 1; if M.sold(f, r[1], r[2]) then sold = sold + 1 end end
	return sold, n
end
local PREFER
-- a film of yours whose right in this territory hasn't been sold, and isn't in an open deal
function M.open_right(oid, co, terr)
	co = co or S().co
	local busy = busy_rights(co)
	local best
	for _, f in ipairs(M.slate(co)) do
		for _, t in ipairs(RIGHT_TERRS[oid] or {}) do
			if (not terr or t == terr) and M.split(f, oid, t) > 0 and not M.sold(f, oid, t) and not busy[f.id .. key(oid, t)] then
				if f == PREFER then return f, t end
				if not best or f.cost > best[1].cost then best = { f, t } end
			end
		end
	end
	if best then return best[1], best[2] end
end
-- does any film still have this right unsold anywhere (deals in progress count as unsold)
function M.has_unsold(oid, co)
	for _, f in ipairs(M.slate(co)) do
		for _, t in ipairs(RIGHT_TERRS[oid] or {}) do if M.split(f, oid, t) > 0 and not M.sold(f, oid, t) then return true end end
	end
	return false
end
function M.film(id, co)
	for _, f in ipairs(M.slate(co)) do if f.id == id then return f end end
end
function M.part_value(cl, o)
	local terr = M.terr(cl, o.id)
	local f = M.open_right(o.id, nil, terr)
	local pt = { oid = o.id, kind = "project", units = 1, terr = terr }
	if not f then
		-- nothing of yours this buyer can take (B.new_deal drops it)
		pt.uprice, pt.total, pt.months = 10, 10, 1
		pt.acv = 120
		return pt
	end
	local sh = M.market(f.market).rights[o.id] or { 0.05, 0.1 }
	local v = f.cost * U.rnd(sh[1], sh[2]) * M.split(f, o.id, terr) * (M.star_power(f) / 80) ^ 1.5 * (1 + 0.05 * M.sellers())
	if f.status == "released" then v = v * U.clamp(((f.gross or f.cost) / f.cost) ^ 0.5, 0.5, 2.5) end
	local x = IND().sxs("film")
	if o.id == "fm_digital" and (x.stream_q or -1) > S().q then v = v * 0.65 end
	pt.film = f.id
	pt.uprice = U.round(v, 1)
	pt.total = pt.uprice
	pt.months = U.irnd(1, 3)
	pt.acv = pt.total * 12 / pt.months
	return pt
end
-- a buyer for this right in this territory (a platform, a network, a label, a distributor, brands)
local BUYER = { fm_digital = "ott", fm_satellite = "tv", fm_music = "labels", fm_overseas = "distrib", fm_brand = "brands" }
local function buyer_for(oid, terr)
	local co = S().co
	local busy = {}
	for _, d in ipairs(co.deals or {}) do busy[d.client] = true end
	local pool = {}
	for _, cl in ipairs(S().clients) do
		if cl.buys and cl.buys.film == BUYER[oid] and not busy[cl.id] and M.terr(cl, oid) == terr then table.insert(pool, cl) end
	end
	return #pool > 0 and U.pick(pool) or nil
end
-- the warmer you are with someone there, the further along it starts
local function warm_start(d)
	local c = d.contact and W.contact(d.contact)
	if c and c.rel >= 70 then d.stage = math.max(d.stage, 4); d.heat = math.max(d.heat, 80) end
end
M.warm_start = warm_start
local function lead(f, oid, terr, stage)
	local cl = buyer_for(oid, terr)
	if not cl then return nil end
	PREFER = f
	local d = B().new_deal(cl, oid, "inbound", nil, stage)
	PREFER = nil
	if d.void then return nil end
	return d
end
-- buyers call when a film is greenlit (and again after a hit for what's still unsold), each
-- likelier the bigger the stars and the more rights sellers you have
function M.buyers_call(f, boost)
	local co = S().co
	local have = {}
	for _, oid in ipairs(co.offerings) do have[oid] = true end
	local busy = busy_rights(co)
	local n = 0
	for _, r in ipairs(M.rights_of(f)) do
		local oid, t = r[1], r[2]
		if have[oid] and not M.sold(f, oid, t) and not busy[f.id .. key(oid, t)]
			and U.chance(U.clamp(0.3 + (M.star_power(f) - 70) / 60 + (boost or 0) + 0.06 * M.sellers() + r[3] * 0.2, 0.15, 0.9)) then
			if lead(f, oid, t, 3) then n = n + 1 end
		end
	end
	return n
end
-- buzz: every quarter buyers come to a studio with a name, a famous owner and a valuable company
function M.buzz_rate()
	local st = S()
	local co = st.co
	local glam = require("game.life").glamour()
	return 0.3 + st.player.reputation / 60 + glam / 90 + co.brand / 60 + math.max(0, math.log10(math.max(1, (co.valuation or 0) / 1000)))
end
function M.buzz(rep)
	local co = S().co
	local open = {}
	for _, f in ipairs(M.slate(co)) do
		for _, r in ipairs(M.rights_of(f)) do
			if not M.sold(f, r[1], r[2]) then table.insert(open, { { f, r[1], r[2] }, f.cost * r[3] + 50 }) end
		end
	end
	if #open == 0 then return 0 end
	local n = 0
	for _ = 1, math.min(#open, U.poisson(M.buzz_rate())) do
		local x = U.wpick(open)
		if x and lead(x[1], x[2], x[3], 2) then n = n + 1 end
	end
	if n > 0 then rep.film_leads = (rep.film_leads or 0) + n end
	return n
end
-- a rights deal signed: the right is gone
function M.signed(pt)
	local f = M.film(pt.film)
	if f then f.rights[key(pt.oid, pt.terr or "india")] = true; f.rights_value = (f.rights_value or 0) + (pt.total or 0) end
end

------------------------------------------------------------------ the library and catalogue
local function grow(aid, n)
	local co = S().co
	for _, x in ipairs(IND().assets(co)) do
		if x.aid == aid then x.units = x.units + n; return end
	end
	local a = SX.asset(aid)
	table.insert(IND().assets(co), { id = W.nid("as"), aid = aid, name = a.name, units = n, cost = 0, paid = 0, q_left = 0, q_total = 0, built = true, started = S().q })
end

------------------------------------------------------------------ the quarter
-- judged as the trade does: box office against what the film cost
-- (against what a film of that cost usually grosses in its market: Hollywood needs far more)
local VERDICT = { { 2.7, "Blockbuster", "good" }, { 1.6, "Hit", "good" }, { 1.0, "Average", "info" }, { 0.55, "Flop", "bad" }, { 0, "Disaster", "bad" } }
function M.verdict(f)
	local r = (f.gross or 0) / math.max(1, f.cost * M.market(f.market).k)
	for _, v in ipairs(VERDICT) do if r >= v[1] then return v[2], v[3], r end end
end
local function box_office(f, rep)
	local co = S().co
	local x = IND().sxs("film")
	local mu = ((f.quality or 55) - 55) / 30 + (M.star_power(f) - 80) / 25 + math.log(M.trend(f.genre)) + (f.buzz or 0)
	local mk = M.market(f.market)
	local mult = math.exp(mu + U.gauss(0, mk.sigma))
	if f.budget == "small" and U.chance(0.05) then mult = mult * U.rnd(8, 40); f.sleeper = true end
	if x.piracy then mult = mult * 0.65; x.piracy = nil; f.leaked = true end
	if x.festival then mult = mult * 1.3; x.festival = nil; f.festival = true end
	f.gross = U.round(f.cost * mk.k * mult, 0)
	f.share = U.round(f.gross * mk.share * (1 - (f.copro or 0)), 0)
	f.status = "released"
	f.released = S().q
	-- marketing and release: paid now, from cash and then the bank
	f.pa = U.round(f.cost * mk.pa, 0)
	if co.cash < f.pa then B().borrow(f.pa - math.max(0, co.cash)) end
	co.cash = co.cash - f.pa
	co.mis.paid_out = co.mis.paid_out + f.pa
	-- the producer's share comes in; the film's cost and its marketing are written off now
	co.cash = co.cash + f.share
	co.mis.rev = co.mis.rev + f.share
	co.mis.rev_prj = (co.mis.rev_prj or 0) + f.share
	co.mis.collect = co.mis.collect + f.share
	co.mis.cogs = co.mis.cogs + f.cost - (f.copro_paid or 0) + f.pa
	grow("library", 1)
	grow("catalogue", 1)
	local name, mood = M.verdict(f)
	f.verdict = name
	local fame = ({ Blockbuster = 6, Hit = 3, Average = 1, Flop = -1, Disaster = -3 })[name] or 0
	co.brand = U.clamp(co.brand + fame, 0, 100)
	S().player.reputation = U.clamp(S().player.reputation + math.max(-2, math.floor(fame * 0.7)), 0, 100)
	local st = S().film_trend
	st[f.genre] = U.clamp(M.trend(f.genre) + (fame >= 3 and 0.06 or fame < 0 and -0.04 or 0), 0.6, 1.5)
	-- the premiere: she's grateful for a hit
	local w = M.actress(f.lead_f)
	if w and w.rom and w.rom.status ~= "unmet" and fame >= 3 then w.rom.aff = math.min(100, w.rom.aff + 6) end
	if name == "Blockbuster" then sim().milestone("blockbuster") end
	-- careers move with the box office: pull and fees for the stars, ratings for the director and writer
	local dp = ({ Blockbuster = 4, Hit = 2, Average = 0, Flop = -2, Disaster = -3 })[name] or 0
	for _, x in ipairs(M.present(M.actress(f.lead_f), M.actor(f.lead_m))) do
		if x.pull then M.career_move(x, name) end
	end
	for _, c in ipairs(M.present(M.creative(f.director), M.creative(f.writer))) do
		c.films = (c.films or 0) + 1
		c.rating = U.clamp(c.rating + U.clamp(dp, -2, 3), 25, 98)
	end
	if fame >= 3 then M.buyers_call(f, 0.3) end
	W.news(f.title .. " opens: " .. U.money(f.gross) .. " at the box office. " .. name .. (f.sleeper and " (a sleeper hit)" or "") .. ".", mood)
	rep.releases = rep.releases or {}
	table.insert(rep.releases, { title = f.title, gross = f.gross, share = f.share, pa = f.pa, verdict = name, mood = mood, sleeper = f.sleeper, leaked = f.leaked, festival = f.festival, market = mk.name })
end
function M.quarter(rep)
	local co = S().co
	if (co.sector or "it") ~= "film" then return end
	-- genres drift
	for _, g in ipairs(M.GENRES) do
		local st = S().film_trend or {}
		S().film_trend = st
		st[g.id] = U.clamp(M.trend(g.id) + U.gauss(0, 0.04), 0.6, 1.5)
	end
	M.buzz(rep)
	for _, f in ipairs(M.slate(co)) do
		if f.status == "shooting" then
			-- without a producer on set, shoots run over budget
			local cover = M.producer_cover(co)
			if not f.stalled and U.chance(0.22 - 0.16 * cover) then
				local extra = U.round(f.cost * U.rnd(0.05, 0.1), 0)
				f.cost = f.cost + extra
				f.over = (f.over or 0) + extra
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, f.title .. " ran " .. U.money(extra) .. " over budget" .. (cover < 1 and " (hire a producer to keep shoots on budget)." or "."))
			end
			local due = (f.cost - f.paid) / math.max(1, f.q_left)
			local got = IND().pay_capex(f, due)
			if got < due * 0.95 then
				f.stalled = U.round(due - got, 0)
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, f.title .. ": the shoot stopped. You were " .. U.money(f.stalled) .. " short this quarter. Find the money, sell its rights or bring in a co-producer (Company, then Offer).")
			elseif f.delay_q and f.delay_q > S().q then
				-- held up by a controversy
				f.stalled = nil
			else
				f.stalled = nil
				f.q_left = f.q_left - 1
				f.craft = (f.craft or 0) + M.craft(co)
				local w = M.actress(f.lead_f)
				if w and w.rom and w.rom.status ~= "unmet" then w.rom.aff = math.min(100, w.rom.aff + 3); w.rom.last = S().q end
				if f.q_left <= 0 then
					f.status = "ready"
					f.ready_q = S().q
					-- a British film claims the UK's tax credit once it's made
					local cr = M.market(f.market).credit
					if cr then
						f.credit = U.round(f.cost * (f.cost <= cr.small and cr.low or cr.high), 0)
						co.cash = co.cash + f.credit
						co.mis.rev = co.mis.rev + f.credit
						co.mis.rev_prj = (co.mis.rev_prj or 0) + f.credit
						co.mis.collect = co.mis.collect + f.credit
						rep.credits = rep.credits or {}
						table.insert(rep.credits, { title = f.title, amount = f.credit })
					end
					f.quality = M.quality(f, co)
					rep.wrapped = rep.wrapped or {}
					table.insert(rep.wrapped, f.title)
				end
			end
		elseif f.status == "ready" then
			-- the distributor won't wait for ever: two quarters in the can and it goes out
			f.ready_q = f.ready_q or S().q
			if S().q - f.ready_q >= 2 then
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, "Your distributor released " .. f.title .. ": it had sat in the can for two quarters.")
				box_office(f, rep)
			end
		elseif f.status == "releasing" then
			box_office(f, rep)
		end
	end
end
-- the bank lends against films being made (completion finance)
function M.book(co)
	local n = 0
	for _, f in ipairs(M.slate(co)) do if f.status ~= "released" then n = n + (f.paid - (f.copro_paid or 0)) * 0.5 end end
	return n
end

------------------------------------------------------------------ events
M.EVENTS = {
	function()
		local x = IND().sxs("film")
		x.stream_q = S().q + 4
		return "Streaming price correction: platforms pay about a third less for films' streaming rights this year.", "bad"
	end,
	function()
		local list = {}
		for _, f in ipairs(M.slate()) do if f.status == "shooting" or f.status == "ready" then table.insert(list, f) end end
		if #list == 0 then return nil end
		local f = U.pick(list)
		f.delay_q = S().q + 1
		f.cost = U.round(f.cost * 1.08, 0)
		if f.status == "ready" then f.status = "shooting"; f.q_left = 1 end
		return "Controversy: a protest over " .. f.title .. " holds it up a quarter and adds 8% to its cost.", "bad"
	end,
	function()
		local any = false
		for _, f in ipairs(M.slate()) do if f.status ~= "released" then any = true end end
		if not any then return nil end
		IND().sxs("film").piracy = true
		return "A piracy leak: your next release will open about a third smaller.", "bad"
	end,
	function()
		local any = false
		for _, f in ipairs(M.slate()) do if f.status == "ready" then any = true end end
		if not any then return nil end
		IND().sxs("film").festival = true
		return "A festival weekend is coming: release now and it opens about 30% bigger.", "good"
	end,
	function()
		local best
		for _, f in ipairs(M.slate()) do if f.status == "released" and S().q - (f.released or 0) <= 4 and (not best or (f.quality or 0) > (best.quality or 0)) then best = f end end
		if not best or (best.quality or 0) < 60 then return nil end
		S().co.brand = math.min(100, S().co.brand + 5)
		S().player.reputation = math.min(100, S().player.reputation + 3)
		return best.title .. " sweeps the awards. Your studio's name, and yours, go up.", "good"
	end,
}

return M
