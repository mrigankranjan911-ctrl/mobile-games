-- The world around you: client companies in eight cities, the people in your rolodex, portraits,
-- rival startups and the news.
local U = require("game.util")
local N = require("game.names")
local D = require("game.data")
local E = require("game.econ")
local PT = require("game.portraits")
local M = {}
local PT_BY = {}
for _, p in ipairs(PT) do PT_BY[p.id] = p end
function M.pt_info(id) return id and PT_BY[id] end
-- a face and a name that belongs to it
function M.face(cats, sex, city)
	local id = M.portrait(cats, sex)
	local info = PT_BY[id]
	local name = info and info.eth and N.eth_name(info.eth, sex) or N.for_city(sex, city or M.city())
	return id, name, info and info.age
end

local S   -- the game state (set by sim)
local IND_MOD = "game.industry"   -- lazy: it requires this module
function M.bind(st) S = st end

local function nid(prefix)
	S.next_id = (S.next_id or 0) + 1
	return prefix .. S.next_id
end
M.nid = nid
function M.city() return S.city or "delhi" end
function M.abroad(city) return D.city(city or M.city()).country ~= "IN" end

------------------------------------------------------------------ portraits
-- a face for a new person: an unused one from the category if possible, else any of that category and sex
function M.portrait(cats, sex)
	S.used_pt = S.used_pt or {}
	if type(cats) == "string" then cats = { cats } end
	local free, any = {}, {}
	for _, cat in ipairs(cats) do
		for _, p in ipairs(PT) do
			if p.cat == cat and p.sex == sex then
				table.insert(any, p.id)
				if not S.used_pt[p.id] then table.insert(free, p.id) end
			end
		end
		if #free > 0 then break end
	end
	local id = #free > 0 and U.pick(free) or (#any > 0 and U.pick(any) or nil)
	if id then S.used_pt[id] = true end
	return id
end

------------------------------------------------------------------ clients
local SIZE_W = { { "sme", 30 }, { "mid", 35 }, { "large", 24 }, { "ent", 11 } }
local IND_W = { { "bank", 14 }, { "telecom", 7 }, { "retail", 11 }, { "mfg", 12 }, { "pharma", 8 }, { "logistics", 8 },
	{ "psu", 9 }, { "gcc", 16 }, { "tech", 15 } }
local IND_GL = { { "bank", 16 }, { "telecom", 8 }, { "retail", 14 }, { "mfg", 10 }, { "pharma", 12 }, { "logistics", 10 }, { "tech", 18 } }
function M.make_clients()
	S.clients = {}
	for _, city in ipairs(D.CITIES) do
		local gl = city.country ~= "IN"
		for _ = 1, city.clients do
			local ind = N.industry(U.wpick(gl and IND_GL or IND_W))
			local size = U.wpick(SIZE_W)
			if ind.id == "psu" or ind.id == "gcc" then size = U.pick({ "large", "large", "ent" }) end
			local pay = gl and U.irnd(0, 1) or (({ psu = 3, gcc = 0, bank = 1, tech = U.irnd(0, 2) })[ind.id] or U.irnd(0, 2))
			table.insert(S.clients, { id = nid("c"), name = gl and N.global_client() or N.client(ind), ind = ind.id, size = size, pay = pay,
				status = "none", city = city.id })
		end
	end
end
-- 0.5.0: five big companies per city (40 in all), each with its own executives (art pack v4)
function M.make_flagships()
	for _, city in ipairs(D.CITIES) do
		local gl = city.country ~= "IN"
		for i = 1, 5 do
			local ind = N.industry(U.wpick(gl and IND_GL or IND_W))
			local size = i <= 2 and "large" or "ent"
			table.insert(S.clients, { id = nid("c"), name = gl and N.global_client() or N.client(ind), ind = ind.id, size = size,
				pay = gl and U.irnd(0, 1) or U.irnd(0, 2), status = "none", city = city.id, flagship = true })
		end
	end
end
function M.client(id) return U.find(S.clients, id) end

local TITLES = {
	sme = { "Founder & CEO", "Head of IT", "Director" },
	mid = { "CIO", "CFO", "Head of Digital", "COO" },
	large = { "CIO", "CTO", "Chief Digital Officer", "VP Engineering", "Head of Procurement" },
	ent = { "Group CIO", "CTO", "Chief Digital Officer", "SVP Technology", "Chief Procurement Officer" },
}
local SEN = { sme = 2, mid = 2, large = 3, ent = 4 }

------------------------------------------------------------------ contacts (the rolodex)
-- kind: client | investor | peer | press
function M.add_contact(c)
	c.id = c.id or nid("p")
	c.rel = c.rel or 20
	c.met = S.q
	c.touched = S.q
	c.city = c.city or M.city()
	if c.sex == "f" then c.age = c.age or U.irnd(c.kind == "client" and 30 or 27, c.kind == "client" and 40 or 38) end
	table.insert(S.contacts, c)
	return c
end
function M.contact(id) return U.find(S.contacts, id) end

function M.meet_client_contact(client, rel)
	local have = {}
	for _, c in ipairs(S.contacts) do if c.company == client.id then have[c.title] = true end end
	local free = {}
	-- 0.7.0: a defence ministry or a power company has its own kinds of people
	local titles = TITLES[client.size]
	if client.sx_made then titles = require(IND_MOD).client_title(client) or titles end
	for _, t in ipairs(titles) do if not have[t] then table.insert(free, t) end end
	if #free == 0 then return nil end
	local sex = U.chance(client.flagship and 0.36 or 0.24) and "f" or "m"
	local gl = M.abroad(client.city)
	local pt, name, age = M.face({ "v4_client_" .. client.city, gl and "client_gl" or "client_in" }, sex, client.city)
	return M.add_contact({ name = name, sex = sex, kind = "client", company = client.id, title = U.pick(free), age = age,
		sen = SEN[client.size], rel = rel or U.irnd(15, 30), city = client.city, pt = pt })
end
function M.contacts_at(client_id)
	local out = {}
	for _, c in ipairs(S.contacts) do if c.company == client_id then table.insert(out, c) end end
	return out
end

-- someone new in the city you're in
function M.meet_random(kinds, rel)
	local kind = U.wpick(kinds)
	local city = M.city()
	local gl = M.abroad(city)
	if kind == "client" then
		local pool = {}
		for _, cl in ipairs(S.clients) do if cl.city == city then table.insert(pool, cl) end end
		for _ = 1, 8 do
			if #pool == 0 then break end
			local c = M.meet_client_contact(U.pick(pool), rel)
			if c then return c end
		end
		return nil
	elseif kind == "investor" then
		local free = {}
		for i, inv in ipairs(S.investors) do if not inv.contact and (inv.gl or false) == gl then table.insert(free, i) end end
		if #free == 0 then for i, inv in ipairs(S.investors) do if not inv.contact then table.insert(free, i) end end end
		if #free == 0 then return nil end
		local i = U.pick(free)
		local sex = U.chance(0.2) and "f" or "m"
		local pt, name, age = M.face(S.investors[i].gl and "inv_gl" or "inv_in", sex, city)
		local c = M.add_contact({ name = name, sex = sex, kind = "investor", inv = i, age = age,
			title = ({ angel = "Angel investor", seed = "Partner", vc = "Partner", growth = "Managing Director", pe = "Managing Director" })[S.investors[i].kind],
			sen = 4, rel = rel or U.irnd(10, 25), pt = pt })
		S.investors[i].contact = c.id
		return c
	elseif kind == "press" then
		local sex = U.chance(0.5) and "f" or "m"
		local outlets = gl and { "Tech reporter, The Valley Ledger", "Editor, Business Weekly", "Anchor, Market Watch TV", "Columnist, The Financial Herald" }
			or { "Tech reporter, The Economic Daily", "Editor, StartupWire", "Anchor, BizTV", "Columnist, Mint & Money" }
		local pt, name, age = M.face(gl and "press_gl" or "press_in", sex, city)
		return M.add_contact({ name = name, sex = sex, kind = "press", title = U.pick(outlets), sen = 3, rel = rel or 15, pt = pt, age = age })
	else
		local sex = U.chance(0.3) and "f" or "m"
		local pt, name, age = M.face({ "founder", "firm_junior" }, sex, city)
		return M.add_contact({ name = name, sex = sex, kind = "peer", title = U.pick({ "Founder, " .. N.startup(), "Partner, a consulting firm", "Director, a rival IT firm", "Head of Sales, a SaaS company", "Ex-colleague, now a CTO" }),
			sen = 3, rel = rel or 20, pt = pt, age = age })
	end
end

function M.decay_contacts()
	for _, c in ipairs(S.contacts) do
		local idle = S.q - (c.touched or c.met)
		if idle >= 1 then c.rel = math.max(0, c.rel - (c.kind == "client" and 3 or 2) - (idle >= 4 and 2 or 0)) end
	end
end
function M.touch(c, d)
	c.rel = U.clamp(c.rel + d, 0, 100)
	c.touched = S.q
end

------------------------------------------------------------------ rivals and rankings
local function rival_val(r)
	local mult = S.econ.multiple * (r.kind == "product" and 1 or 0.32) * (1 + U.clamp(r.growth, -0.5, 2) * 0.6)
	return math.max(r.rev * mult, r.floor or 0)
end
function M.make_rivals(n)
	S.rivals = {}
	for _ = 1, n do
		local cat = U.pick(E.CATEGORIES).id
		local kind = U.chance(0.55) and "product" or "services"
		local stage = U.wpick({ { 1, 4 }, { 2, 5 }, { 3, 4 }, { 4, 2 }, { 5, 1 } })
		local rev = ({ 40, 300, 1500, 6000, 20000 })[stage] * U.rnd(0.5, 1.6)
		local r = { name = N.startup(), cat = cat, kind = kind, stage = stage, rev = rev, growth = U.rnd(0.1, 0.9),
			founder = N.person(U.chance(0.15) and "f" or "m"), alive = true }
		r.val = rival_val(r)
		table.insert(S.rivals, r)
	end
end

function M.step_rivals(heads)
	local reg = E.r(S.econ)
	for _, r in ipairs(S.rivals) do
		if r.alive then
			local d = E.demand(S.econ, r.cat)
			r.growth = U.clamp(r.growth * 0.85 + (reg.it * 3 + (d - 1) * 0.8 + U.gauss(0.15, 0.25)) * 0.15, -0.6, 2.5)
			r.rev = math.max(5, r.rev * (1 + r.growth / 4))
			r.val = rival_val(r)
			if U.chance(0.05 * reg.vc) and r.stage < 6 then
				r.stage = r.stage + 1
				local raise = r.val * U.rnd(0.12, 0.25)
				local fit = {}
				for _, iv in ipairs(S.investors) do if math.min(6, r.stage) >= iv.stage[1] and math.min(6, r.stage) <= iv.stage[2] then table.insert(fit, iv) end end
				local inv = (#fit > 0 and U.pick(fit) or U.pick(S.investors)).name
				r.floor = r.val * 1.1
				table.insert(heads, { t = inv .. " leads a " .. U.money(raise) .. " " .. D.ROUNDS[math.min(6, r.stage)] .. " in " .. r.name .. ".", k = "info" })
			end
			if (S.econ.regime == "crash" and U.chance(0.07)) or (r.growth < -0.3 and U.chance(0.15)) then
				r.alive = false
				table.insert(heads, { t = r.name .. " shuts down after failing to raise. " .. r.founder .. " says 'we'll be back'.", k = "bad" })
			end
		end
	end
	if U.chance(0.35 * reg.vc) then
		local cat = U.pick(E.CATEGORIES).id
		local r = { name = N.startup(), cat = cat, kind = U.chance(0.6) and "product" or "services", stage = 1, rev = U.rnd(10, 60),
			growth = U.rnd(0.4, 1.2), founder = N.person("m"), alive = true }
		r.val = rival_val(r)
		table.insert(S.rivals, r)
	end
end

function M.ranking()
	local list = {}
	for _, r in ipairs(S.rivals) do if r.alive then table.insert(list, { name = r.name, val = r.val, rev = r.rev, you = false, cat = r.cat }) end end
	if S.co and not S.co.folded then
		table.insert(list, { name = S.co.name, val = S.co.valuation or 0, rev = (S.co.runrate or 0), you = true })
	end
	table.sort(list, function(a, b) return a.val > b.val end)
	return list
end
function M.my_rank()
	for i, e in ipairs(M.ranking()) do if e.you then return i end end
end

function M.news(t, k)
	table.insert(S.news, 1, { q = S.q, t = t, k = k or "info" })
	while #S.news > 40 do table.remove(S.news) end
end

return M
