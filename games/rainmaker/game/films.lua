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
-- share of a film's cost each right fetches (before star power and how it did)
M.RIGHTS = {
	fm_digital = { 0.25, 0.45 }, fm_satellite = { 0.08, 0.15 }, fm_music = { 0.05, 0.12 },
	fm_overseas = { 0.05, 0.18 }, fm_brand = { 0.02, 0.05 },
}
M.SHARE = 0.45   -- the producer's share of the box office after cinemas and distributors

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
function M.ensure_stars()
	local st = S()
	if not st or st.stars_made then return end
	st.stars_made = true
	st.women = st.women or {}
	for i, a in ipairs(SD.actresses) do
		local row = a[4]
		local per = row == 1 and U.pick({ "glam", "ambitious", "free" }) or U.pick({ "glam", "romantic", "free", "party" })
		table.insert(st.women, { id = W.nid("w"), name = a[1], eth = a[2], age = a[3], city = a[5], persona = per,
			wants = U.pick({ "status", "commitment", "fun", "romance" }), tier = 5, pt = string.format("star_f_%02d", i), kind = "pool",
			star = i, pull = a[6], fee = a[7], row = row,
			marital = (a[3] >= 38 and U.chance(0.3)) and "married" or (a[3] >= 34 and U.chance(0.12)) and "divorced" or "single",
			bio = row == 1 and "A household name. Twenty films, a shelf of awards and a waiting list." or "Two hits in, and every director in town is calling.",
			rom = { aff = 0, status = "unmet" } })
	end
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
-- what she asks of you: less if she likes you, much less if she's yours
function M.fee(w)
	local f = w.fee
	local st = w.rom and w.rom.status
	if st == "partner" or st == "engaged" or st == "wife" then f = f * 0.6
	elseif (w.rom and w.rom.aff or 0) >= 50 then f = f * 0.8 end
	return U.round(f, 0)
end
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
function M.budget(id) for _, b in ipairs(M.BUDGETS) do if b.id == id then return b end end end
function M.quote(bid, w, a)
	local b = M.budget(bid)
	return b.cost + (w and M.fee(w) or 0) + (a and a.fee or 0)
end
-- a third up front (the stars sign), the rest as it's shot
function M.can_greenlight(cost)
	local co = S().co
	local need = cost * 0.3
	return co.cash + math.max(0, B().credit_limit() - co.loan) >= need, need
end
local RIGHT_IDS = { "fm_digital", "fm_satellite", "fm_music", "fm_overseas", "fm_brand" }
function M.greenlight(bid, genre, w, a)
	local co = S().co
	local b = M.budget(bid)
	local f = { id = W.nid("film"), title = M.title(genre), genre = genre, budget = bid, cost = M.quote(bid, w, a), paid = 0,
		q_left = b.q, q_total = b.q, lead_f = w.id, lead_m = a.id, pull_f = w.pull, pull_m = a.pull, status = "shooting",
		rights = {}, started = S().q }
	table.insert(M.slate(co), f)
	IND().pay_capex(f, f.cost * 0.3)
	-- making a film comes with its rights to sell
	local have = {}
	for _, oid in ipairs(co.offerings) do have[oid] = true end
	for _, oid in ipairs(RIGHT_IDS) do if not have[oid] then B().add_offering(oid) end end
	-- she's on your set now
	local r = w.rom
	if r.status == "unmet" then
		w.rom = { aff = U.irnd(24, 34), status = "met", since = S().q, last = S().q, dates = 0, nights = 0, via = "film" }
	else
		r.aff = math.min(100, r.aff + 6); r.last = S().q
	end
	W.news(co.name .. " greenlights " .. f.title .. ", starring " .. w.name .. " and " .. a.name .. ".", "good")
	sim().milestone("first_film")
	return f
end
function M.release(f) f.status = "releasing" end

------------------------------------------------------------------ rights
-- a film of yours whose right hasn't been sold, and isn't being sold in an open deal
function M.open_right(oid, co)
	co = co or S().co
	local busy = {}
	for _, d in ipairs(co.deals or {}) do
		for _, pt in ipairs(d.parts or {}) do if pt.film then busy[pt.film .. pt.oid] = true end end
	end
	local best
	for _, f in ipairs(M.slate(co)) do
		if not f.rights[oid] and not busy[f.id .. oid] and (not best or f.cost > best.cost) then best = f end
	end
	return best
end
function M.film(id, co)
	for _, f in ipairs(M.slate(co)) do if f.id == id then return f end end
end
function M.part_value(cl, o)
	local f = M.open_right(o.id)
	local pt = { oid = o.id, kind = "project", units = 1 }
	if not f then
		-- nothing left to sell: a token offer that won't fit any film (shouldn't happen: the offering is blocked)
		pt.uprice, pt.total, pt.months = 10, 10, 1
		pt.acv = 120
		return pt
	end
	local sh = M.RIGHTS[o.id] or { 0.05, 0.1 }
	local v = f.cost * U.rnd(sh[1], sh[2]) * (M.star_power(f) / 80) ^ 1.5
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
-- a rights deal signed: the right is gone
function M.signed(pt)
	local f = M.film(pt.film)
	if f then f.rights[pt.oid] = true; f.rights_value = (f.rights_value or 0) + (pt.total or 0) end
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
local VERDICT = { { 3, "Blockbuster", "good" }, { 1.8, "Hit", "good" }, { 1.1, "Average", "info" }, { 0.6, "Flop", "bad" }, { 0, "Disaster", "bad" } }
function M.verdict(f)
	local r = (f.gross or 0) / math.max(1, f.cost)
	for _, v in ipairs(VERDICT) do if r >= v[1] then return v[2], v[3], r end end
end
local function box_office(f, rep)
	local co = S().co
	local x = IND().sxs("film")
	local mu = ((f.quality or 55) - 55) / 30 + (M.star_power(f) - 80) / 25 + math.log(M.trend(f.genre)) + (f.buzz or 0)
	local mult = math.exp(mu + U.gauss(0, 0.7))
	if f.budget == "small" and U.chance(0.05) then mult = mult * U.rnd(8, 40); f.sleeper = true end
	if x.piracy then mult = mult * 0.65; x.piracy = nil; f.leaked = true end
	if x.festival then mult = mult * 1.3; x.festival = nil; f.festival = true end
	f.gross = U.round(f.cost * 1.1 * mult, 0)
	f.share = U.round(f.gross * M.SHARE, 0)
	f.status = "released"
	f.released = S().q
	-- the producer's share comes in; the film's cost is written off now
	co.cash = co.cash + f.share
	co.mis.rev = co.mis.rev + f.share
	co.mis.rev_prj = (co.mis.rev_prj or 0) + f.share
	co.mis.collect = co.mis.collect + f.share
	co.mis.cogs = co.mis.cogs + f.cost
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
	W.news(f.title .. " opens: " .. U.money(f.gross) .. " at the box office. " .. name .. (f.sleeper and " (a sleeper hit)" or "") .. ".", mood)
	rep.releases = rep.releases or {}
	table.insert(rep.releases, { title = f.title, gross = f.gross, share = f.share, verdict = name, mood = mood, sleeper = f.sleeper, leaked = f.leaked, festival = f.festival })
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
	for _, f in ipairs(M.slate(co)) do
		if f.status == "shooting" then
			local due = (f.cost - f.paid) / math.max(1, f.q_left)
			local got = IND().pay_capex(f, due)
			if got < due * 0.95 then
				rep.alerts = rep.alerts or {}
				table.insert(rep.alerts, f.title .. ": the shoot stopped. You couldn't pay this quarter's " .. U.money(due) .. ".")
			elseif f.delay_q and f.delay_q > S().q then
				-- held up by a controversy
			else
				f.q_left = f.q_left - 1
				f.craft = (f.craft or 0) + B().capability(D.offering("fm_original"))
				local w = M.actress(f.lead_f)
				if w and w.rom and w.rom.status ~= "unmet" then w.rom.aff = math.min(100, w.rom.aff + 3); w.rom.last = S().q end
				if f.q_left <= 0 then
					f.status = "ready"
					local craft = f.craft / math.max(1, f.q_total)
					f.quality = U.clamp(math.floor(30 + craft * 0.5 + B().exec_bonus("cto") * 4 + U.rnd(-14, 14)), 10, 98)
					rep.wrapped = rep.wrapped or {}
					table.insert(rep.wrapped, f.title)
				end
			end
		elseif f.status == "releasing" then
			box_office(f, rep)
		end
	end
end
-- the bank lends against films being made (completion finance)
function M.book(co)
	local n = 0
	for _, f in ipairs(M.slate(co)) do if f.status ~= "released" then n = n + f.paid * 0.5 end end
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
