-- Greater Highcrown (1.4): the King builds his capital. Every reign that lasts leaves a mark; this is yours.
--  * Improvements: seven of the city's own buildings, three stages each (two builds), two seasons a build.
--  * New buildings: eight, three seasons each, as many at once as the exchequer can pay for.
--  * Monuments: the Grand Temple, the Golden Palace, the Triumphal Arch and the Colosseum, one at a time,
--    eight seasons each, with marble from Stonewatch's quarries.
--  * Every fifth build fills a new residential quarter; the fifteenth (with a monument among them) and the
--    city turns to marble.
-- Built on the reign's exchequer (G.treasury). Old saves: market / caravan yards / guildhall levels come
-- across from the 1.1 city table, and a mint, university or houses of healing already built stand on the map.
local M = {}
local S, SIM, RG, RM

function M.bind(s, sim, rg, rm) S, SIM, RG, RM = s, sim, rg, rm end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

M.IMPROVE = {
	{ id = "palace", loc = "castle", names = { "The royal palace", "The palace, enlarged", "The marble palace" }, cost = { 600, 1400 },
		gives = { "New wings for the court: legitimacy +3, the houses +2.", "A palace of marble: one more decree every season." } },
	{ id = "cathedral", loc = "chapel", names = { "The church of the Dawn", "The great cathedral", "The marble cathedral" }, cost = { 500, 1200 },
		gives = { "A Gothic cathedral: legitimacy +3 for good, plague less deadly.", "A golden dome: legitimacy +3 more, the people +2." } },
	{ id = "market", loc = "market", names = { "The grand market", "The covered bazaar", "The marble forum" }, cost = { 400, 1000 },
		gives = { "Covered arcades: Highcrown's trade grows.", "A forum of marble: trade grows again, prosperity +3." } },
	{ id = "caravans", loc = "forest", names = { "The caravan yards", "The caravanserai", "The great caravanserai" }, cost = { 450, 1100 },
		gives = { "Galleries and stables: more trade, more caravans, more visitors.", "Towers and domes: trade from every road, and more visitors still." } },
	{ id = "inn", loc = "tavern", names = { "The Crown & Anchor", "The Crown & Anchor, enlarged", "The Crown & Anchor, in marble" }, cost = { 300, 800 },
		gives = { "Three storeys and a stable yard: one more visitor at a time.", "A marble inn: another visitor, and the best gossip in the realm." } },
	{ id = "guild", loc = "guild", names = { "The guildhall", "The guildhall and its clock tower", "The guild palace" }, cost = { 350, 900 },
		gives = { "A clock tower: guild dues up, contracts pay 15% more.", "A guild palace: dues up again, contracts pay 30% more." } },
	{ id = "gardens", loc = "gardens", names = { "The royal gardens", "The formal gardens", "The pleasure gardens" }, cost = { 300, 800 },
		gives = { "Hedges and fountains: the people +2, walks go further with a lady.", "Marble pavilions and pools: the people +2 more." } },
}
M.NEW = {
	{ id = "mint", name = "The royal mint", cost = 600, gives = "Good coin, honestly struck: all exchequer income +8%." },
	{ id = "university", name = "The royal university", cost = 650, gives = "Scholars from four kingdoms: prosperity +6, legitimacy +4, and scholars come to visit." },
	{ id = "hospitals", name = "The house of healing", cost = 500, gives = "Plague is far less deadly. The people +5. You heal every season." },
	{ id = "fountains", name = "The great fountain", cost = 350, gives = "Clean water in every street: the people +3, plague strikes half as often." },
	{ id = "embassies", name = "The foreign quarter", cost = 700, gives = "Embassies of the desert, the north and the elves: foreign courts warm to you, two more visitors at a time." },
	{ id = "queens", name = "The Queen's Court", loc = "queens", cost = 800, gives = "A palace for your wives and concubines: they gather there each evening, and grow fonder of you every season." },
	{ id = "theatre", name = "The playhouse", loc = "theatre", cost = 450, gives = "Plays every evening: the people +2. Opens the playhouse." },
	{ id = "baths", name = "The bathhouse", loc = "baths", cost = 500, gives = "Hot pools and colonnades: the people +2. Opens the bathhouse." },
}
M.MONUMENTS = {
	{ id = "temple", name = "The Grand Temple", cost = 2800, gives = "The greatest temple in the world, on the hill above the city: legitimacy +6 for good, the people +4, great renown." },
	{ id = "golden_palace", name = "The Golden Palace", cost = 3200, needs = "palace", gives = "The palace in marble and gold: one more decree every season, the houses +5, great renown." },
	{ id = "arch", name = "The Triumphal Arch", cost = 1500, needs = "victory", gives = "Your victory carved in marble over the south gate: stability +4 for good, renown." },
	{ id = "colosseum", name = "The Colosseum", loc = "arena", cost = 2400, gives = "The arena rebuilt for fifty thousand, and flooded from the river for sea-fights: the people +6, renown, and games every season." },
}
M.IMPROVE_SEASONS, M.NEW_SEASONS, M.MONUMENT_SEASONS = 2, 3, 8
M.MARBLE_AT, M.QUARTER_EVERY, M.QUARTERS = 15, 5, 5

local BY = {}
for _, d in ipairs(M.IMPROVE) do d.kind = "improve"; BY[d.id] = d end
for _, d in ipairs(M.NEW) do d.kind = "new"; BY[d.id] = d end
for _, d in ipairs(M.MONUMENTS) do d.kind = "monument"; BY[d.id] = d end
M.BY = BY

-- the builder's state, on the reign (made, or brought over from an older save)
function M.H()
	local G = RG and RG.G()
	if not G then return nil end
	if not G.hc then
		local c = G.city or {}
		G.hc = { lv = { palace = 1, cathedral = 1, market = clamp(c.market or 1, 1, 3), caravans = clamp(c.harbour or 1, 1, 3), inn = 1,
			guild = clamp(c.guildhall or 1, 1, 3), gardens = 1 }, built = {}, jobs = {}, quarters = 0, era = "stone", games = 0 }
		-- the 1.1 works that are city buildings now
		for _, id in ipairs({ "mint", "university", "hospitals" }) do
			local x = G.np and G.np[id]
			if x and x.done then G.hc.built[id] = true
			elseif x then table.insert(G.hc.jobs, { id = id, left = math.min(M.NEW_SEASONS, x.left or M.NEW_SEASONS) }); G.np[id] = nil end
		end
	end
	return G.hc
end
function M.active() return M.H() ~= nil end

function M.level(id) local H = M.H(); return H and H.lv[id] or 1 end
function M.built(id) local H = M.H(); return H and H.built[id] == true end
function M.job(id) local H = M.H(); if not H then return nil end for _, j in ipairs(H.jobs) do if j.id == id then return j end end end
function M.monument_job() local H = M.H(); if not H then return nil end for _, j in ipairs(H.jobs) do if BY[j.id].kind == "monument" then return j end end end

-- how many builds stand (each improvement stage above the first, each building, each monument)
function M.count()
	local H = M.H()
	if not H then return 0 end
	local n = 0
	for _, d in ipairs(M.IMPROVE) do n = n + ((H.lv[d.id] or 1) - 1) end
	for _, d in ipairs(M.NEW) do if H.built[d.id] then n = n + 1 end end
	for _, d in ipairs(M.MONUMENTS) do if H.built[d.id] then n = n + 1 end end
	return n
end
M.TOTAL = #M.IMPROVE * 2 + #M.NEW + #M.MONUMENTS
function M.monuments()
	local n = 0
	for _, d in ipairs(M.MONUMENTS) do if M.built(d.id) then n = n + 1 end end
	return n
end
function M.era() local H = M.H(); return H and H.era or "stone" end

-- a victory worth an arch: a rebellion put down, a war won, or a run of troubles beaten
function M.victory()
	local G = RG.G()
	if G.arch_for then return G.arch_for end
	if (S.realm.victories or 0) > 0 then return "victory in the field" end
	if (G.solved or 0) >= 4 then return "peace on every road" end
	return nil
end

-- what a site can do next: def, what, cost, seasons, (false, why)
function M.next(id)
	local H, G = M.H(), RG.G()
	local d = BY[id]
	if not (H and d) then return nil end
	local j = M.job(id)
	if j then return d, nil, nil, nil, false, "Building: " .. j.left .. (j.left == 1 and " season" or " seasons") .. " left" .. (j.stalled and " (no marble)" or "") end
	local what, cost, seasons
	if d.kind == "improve" then
		local lv = H.lv[id] or 1
		if lv >= 3 then return d, nil, nil, nil, false, id == "palace" and "Finished (the Golden Palace is a monument: below)" or "Finished" end
		what, cost, seasons = d.names[lv + 1], d.cost[lv], M.IMPROVE_SEASONS
	else
		if H.built[id] then return d, nil, nil, nil, false, "Built" end
		what, cost, seasons = d.name, d.cost, d.kind == "monument" and M.MONUMENT_SEASONS or M.NEW_SEASONS
	end
	if d.kind == "monument" then
		local mj = M.monument_job()
		if mj then return d, what, cost, seasons, false, BY[mj.id].name .. " is being built: one monument at a time" end
		if d.needs == "palace" and (H.lv.palace or 1) < 3 then return d, what, cost, seasons, false, "Needs the marble palace first" end
		if d.needs == "victory" and not M.victory() then return d, what, cost, seasons, false, "Needs a victory: win a battle, or put down four troubles" end
	end
	if G.treasury < cost then return d, what, cost, seasons, false, "Needs " .. cost .. " crowns in the exchequer" end
	return d, what, cost, seasons, true
end

function M.start(id)
	local H, G = M.H(), RG.G()
	if not H then return "", "info" end
	local d, what, cost, seasons, ok, why = M.next(id)
	if not ok then return why or "Not now.", "bad" end
	G.treasury = G.treasury - cost
	table.insert(H.jobs, { id = d.id, left = seasons, to = what })
	local t
	if d.kind == "monument" then
		t = "The masons break ground for " .. d.name .. ". It will take two years, and marble from Stonewatch's quarries."
	else
		t = "Scaffolding goes up: " .. what .. ". (" .. seasons .. " seasons)"
	end
	return t, "good"
end

-- dials the city lifts for good (added to the reign's drift targets)
function M.dial_bonus()
	local b = { legit = 0, pros = 0, stab = 0, people = 0 }
	if not M.H() then return b end
	local lv = M.H().lv
	if lv.palace >= 2 then b.legit = b.legit + 3 end
	if lv.cathedral >= 2 then b.legit = b.legit + 3 end
	if lv.cathedral >= 3 then b.legit = b.legit + 3; b.people = b.people + 2 end
	if lv.market >= 3 then b.pros = b.pros + 3 end
	b.people = b.people + (lv.gardens - 1) * 2
	if M.built("fountains") then b.people = b.people + 3 end
	if M.built("theatre") then b.people = b.people + 2 end
	if M.built("baths") then b.people = b.people + 2 end
	if M.built("temple") then b.legit = b.legit + 6; b.people = b.people + 4 end
	if M.built("arch") then b.stab = b.stab + 4 end
	if M.built("colosseum") then b.people = b.people + 6 end
	b.pros = b.pros + M.H().quarters * 2
	return b
end
function M.decree_bonus()
	if not M.H() then return 0 end
	return ((M.level("palace") >= 3) and 1 or 0) + (M.built("golden_palace") and 1 or 0)
end
-- more visitors in a grander city
function M.visitor_bonus()
	if not M.H() then return 0 end
	return (M.level("inn") - 1) + (M.level("caravans") - 1) + (M.built("embassies") and 2 or 0) + (M.built("university") and 1 or 0) + math.floor(M.H().quarters / 2)
end
function M.contract_mult() return 1 + (M.level("guild") - 1) * 0.15 end
function M.rents() return M.H() and M.H().quarters * 60 or 0 end

-- what finishing a build does, once
local function finish(j, lines)
	local H, G = M.H(), RG.G()
	local d = BY[j.id]
	local name
	if d.kind == "improve" then
		H.lv[j.id] = (H.lv[j.id] or 1) + 1
		name = d.names[H.lv[j.id]]
		-- the trading buildings feed the exchequer through the 1.1 city table
		if j.id == "market" then G.city.market = H.lv.market end
		if j.id == "caravans" then G.city.harbour = H.lv.caravans end
		if j.id == "guild" then G.city.guildhall = H.lv.guild end
		if j.id == "palace" and H.lv.palace == 2 then RG.apply({ legitimacy = 3, houses = { greenvale = 2, stonewatch = 2, goldhaven = 2, silverwood = 2, greymere = 2, southreach = 2 } }, name) end
		G.prosperity = clamp(G.prosperity + 2, 0, 100)
	else
		H.built[j.id] = true
		name = d.name
		-- the 1.1 works' effects live on under their old names
		if j.id == "mint" or j.id == "university" or j.id == "hospitals" then G.np[j.id] = { done = true } end
		if j.id == "university" then RG.apply({ prosperity = 6, legitimacy = 4 }, name) end
		if j.id == "hospitals" then RG.apply({ people = 5 }, name) end
		if j.id == "embassies" and S.realm.foreign then
			for fid, f in pairs(S.realm.foreign) do if type(f) == "table" and f.opinion then f.opinion = clamp(f.opinion + 10, -100, 100) end end
		end
		if d.kind == "monument" then
			if j.id == "arch" then G.arch_for = M.victory() end
			RG.apply({ renown = j.id == "arch" and 40 or 60, legitimacy = 4, people = 4 }, name)
			if j.id == "golden_palace" then RG.apply({ houses = { greenvale = 5, stonewatch = 5, goldhaven = 5, silverwood = 5, greymere = 5, southreach = 5 } }, name) end
		end
	end
	RG.chronicle(d.kind == "monument" and ("Raised " .. name .. ".") or ("Built " .. name .. "."))
	table.insert(lines, { t = name .. " is finished, and dedicated with a feast in the streets. " .. (d.gives and (d.kind == "improve" and d.gives[H.lv[j.id] - 1] or d.gives) or ""), k = "level" })
	-- a new quarter every fifth build; marble at the fifteenth, with a monument among them
	local n = M.count()
	local q = math.min(M.QUARTERS, math.floor(n / M.QUARTER_EVERY))
	while H.quarters < q do
		H.quarters = H.quarters + 1
		G.prosperity = clamp(G.prosperity + 3, 0, 100)
		table.insert(lines, { t = "The city grows: a new quarter fills with houses, shops and families. (Rents +60 a season)", k = "level" })
	end
	if H.era == "stone" and n >= M.MARBLE_AT and M.monuments() >= 1 then
		H.era = "marble"
		RG.chronicle("Found Highcrown in stone; left it in marble.")
		SIM.gain_renown(100)
		table.insert(lines, { t = "Highcrown has become a city of marble. Travellers stop at the gate and stare. (Renown +100)", k = "level" })
	end
end

-- the turn of a season: building goes on (monuments need Stonewatch's marble)
function M.tick(lines)
	local H = M.H()
	if not H then return end
	local quarry = S.realm.houses.stonewatch
	local no_marble = quarry and (quarry.rebel or quarry.seceded)
	for i = #H.jobs, 1, -1 do
		local j = H.jobs[i]
		if BY[j.id].kind == "monument" and no_marble then
			if not j.stalled then table.insert(lines, { t = "No marble comes from Stonewatch: work on " .. BY[j.id].name .. " stops.", k = "bad" }) end
			j.stalled = true
		else
			j.stalled = nil
			j.left = j.left - 1
			if j.left <= 0 then
				table.remove(H.jobs, i)
				finish(j, lines)
			end
		end
	end
	-- the Colosseum's programme for the season ahead
	M.new_programme()
end

------------------------------------------------------------------------------
-- the arena / Colosseum: what is on this season
------------------------------------------------------------------------------
M.PROGRAMME = {
	spring = { id = "beasts", name = "The beast hunts", text = "Bears, boars and wolves from the high passes, and hunters who face them on foot." },
	summer = { id = "gladiators", name = "The gladiators' games", text = "Pairs of fighters, sword against net and trident, before the whole city." },
	sea = { id = "sea", name = "A sea-fight", text = "The sluices open and the river pours in. Two war galleys fight on the flooded floor." },
	autumn = { id = "war", name = "The war games", text = "Five hundred men re-fight a famous battle against the foreigner, with real blades and blunted ones." },
	winter = { id = "champions", name = "The King's tourney", text = "Knights of every duchy ride and fight for the champion's crown." },
}
local function season_key()
	local w = ((S.week - 1) % 52)
	return ({ "spring", "summer", "autumn", "winter" })[math.floor(w / 13) + 1]
end
function M.new_programme()
	local H = M.H()
	if not H then return end
	local k = season_key()
	-- a summer sea-fight, some years, once the Colosseum can be flooded
	if k == "summer" and M.built("colosseum") and math.random() < 0.6 then k = "sea" end
	H.prog = k
	H.games_held = nil
end
function M.programme()
	local H = M.H()
	if not H then return nil end
	if not H.prog then M.new_programme() end
	return M.PROGRAMME[H.prog]
end
function M.flooded() local p = M.programme(); return p and p.id == "sea" end
-- host the games from the exchequer, once a season
function M.can_host()
	local H, G = M.H(), RG.G()
	if not H then return false, "Only a king holds the games" end
	if H.games_held then return false, "Already held this season" end
	local cost = M.built("colosseum") and 300 or 150
	if G.treasury < cost then return false, "Needs " .. cost .. " crowns" end
	return true, nil, cost
end
function M.host()
	local ok, why, cost = M.can_host()
	if not ok then return why, "bad" end
	local H, G = M.H(), RG.G()
	G.treasury = G.treasury - cost
	H.games_held = true
	H.games = (H.games or 0) + 1
	local big = M.built("colosseum")
	local fx = RG.apply({ people = big and 5 or 3, stress = -4 }, "The games")
	SIM.gain_renown(big and 12 or 6)
	-- 1.4.1: games in the Colosseum draw the great houses and the neighbouring courts
	local came = big and RM.send_guests() or {}
	return "The crowd roars your name. " .. M.programme().text ..
		(#came > 0 and ("\n\nIn the royal box with you: " .. table.concat(came, ", ") .. ".") or "") .. "\n\n(" .. table.concat(fx, ", ") .. ")", "good"
end
-- a captive sent to fight in the games
function M.captive_to_arena()
	local G = RG.G()
	local c = G and G.pending_captive
	if not c then return "", "info" end
	G.pending_captive = nil
	local L = RG.TROUBLES[c.id][c.sex]
	local fx = RG.apply({ people = M.built("colosseum") and 5 or 3, tags = { cruel = 0.25 } }, "The games")
	SIM.gain_renown(5)
	RG.chronicle("Sent " .. L.first .. " to fight in the arena.")
	local she = c.sex == "f" and "she" or "he"
	return L.first .. " fights in the " .. (M.built("colosseum") and "Colosseum" or "arena") .. " before the whole city - and " .. she ..
		(math.random() < 0.5 and " wins. The crowd roars for mercy, and you grant it: " .. she .. " leaves Highcrown free, and famous." or " falls.") ..
		"\n\n(" .. table.concat(fx, ", ") .. ")", "info"
end

-- sprite on each site now: tex name (assets/hcb), or nil for an empty platform; scaffolding while building
function M.sprite(site)
	local H = M.H()
	local lv = H and H.lv or { palace = 1, cathedral = 1, market = 1, caravans = 1, inn = 1, guild = 1, gardens = 1 }
	local built = H and H.built or {}
	local j = H and M.job(site)
	if site == "palace" then
		if built.golden_palace then return "golden_palace" end
		return "palace_" .. lv.palace, (j or (H and M.job("golden_palace"))) and "scaffold_small"
	end
	if site == "arena" then
		if built.colosseum then return M.flooded() and "colosseum_flooded" or "colosseum" end
		return "arena_1", (H and M.job("colosseum")) and "scaffold_small"
	end
	if BY[site] and BY[site].kind == "improve" then return site .. "_" .. (lv[site] or 1), j and "scaffold_small" end
	if site:sub(1, 8) == "quarter_" then
		local k = tonumber(site:sub(9))
		return (H and k <= H.quarters) and site or nil
	end
	if built[site] then return site end
	if j then return BY[site].kind == "monument" and "scaffold_big" or "scaffold_small" end
	return nil
end
-- which place a site opens (for the map marker); built places only
function M.site_loc(site)
	local d = BY[site]
	return d and d.loc
end
function M.loc_open(loc)
	if loc == "theatre" or loc == "baths" or loc == "queens" then return M.built(loc) end
	return true
end

return M
