-- Crown & Hearth simulation core. Pure Lua (no Defold calls) so it can be tested headlessly.
local D = require("game.data")

local M = {}
local S -- current state

local function rnd(a, b) return math.random(a, b) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end
local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function shuffle(t)
	for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end
	return t
end

M.clamp = clamp

------------------------------------------------------------------------------
-- Logging
------------------------------------------------------------------------------
local function log(text, kind)
	table.insert(S.week_log, { text = text, kind = kind or "info" })
	table.insert(S.history, 1, "W" .. S.week .. ": " .. text)
	while #S.history > 80 do table.remove(S.history) end
end
M.log = log

------------------------------------------------------------------------------
-- People helpers
------------------------------------------------------------------------------
function M.npc(id) return S.npcs[id] end
function M.state() return S end
function M.set_state(st) S = st end

function M.full_name(p)
	if p == "P" or p == S.player then return S.player.name end
	return p.first .. " " .. p.house
end

function M.is_adult(p) return p and not p.child end

local function attracted_to(npc, sex) return npc.likes[sex] == true end

function M.compatible(npc)
	return M.is_adult(npc) and attracted_to(npc, S.player.sex)
end

function M.rank_name(r) return D.RANKS[r].name end

function M.age_text(p)
	if p.child then return "child (" .. p.age .. ")" end
	return tostring(p.age)
end

-- partner list for player (lovers + spouses)
function M.player_partners()
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and (n.status == "lover" or n.status == "spouse") then table.insert(out, n) end
	end
	return out
end

local function spouses()
	local out = {}
	for _, n in ipairs(S.npcs) do if n.alive and n.status == "spouse" then table.insert(out, n) end end
	return out
end
M.spouses = spouses

-- effective stat with condition (Performance = talent x technique x practice x condition)
function M.eff(stat)
	local p = S.player
	local v = p.stats[stat]
	return v * (0.6 + 0.4 * p.condition / 100)
end

------------------------------------------------------------------------------
-- World generation
------------------------------------------------------------------------------
local function make_looks(race)
	return {
		skin = rnd(1, #D.SKIN[race]),
		hair = rnd(1, #D.HAIR),
		style = rnd(1, 4),
		eyes = rnd(1, 4),
	}
end

local used_names = {}
local function new_person(race, sex, rank, house)
	local first
	for _ = 1, 20 do
		first = pick(D.NAMES[race][sex])
		if not used_names[first .. (house or "")] then break end
	end
	house = house or pick(D.HOUSES)
	used_names[first .. house] = true
	local r = D.RACE_BY_ID[race]
	local likes = {}
	local o = math.random()
	local other = sex == "m" and "f" or "m"
	if o < 0.7 then likes[other] = true
	elseif o < 0.85 then likes[sex] = true
	else likes.m = true; likes.f = true end
	local p = {
		id = #S.npcs + 1,
		first = first, house = house, sex = sex, race = race,
		age = rnd(r.age[1], math.floor((r.age[1] + r.age[2]) / 2)),
		rank = rank,
		profession = pick(D.PROFESSIONS[rank]),
		temperament = pick(D.TEMPERAMENT_LIST),
		value = pick(D.VALUES),
		desire = pick(D.DESIRE_LIST),
		secret = pick(D.SECRETS),
		monogamous = chance(0.75),
		jealousy = rnd(20, 90),
		likes = likes,
		looks = make_looks(race),
		alive = true,
		-- relationship with player
		met = false, status = "stranger",
		affection = 0, attraction = 0, trust = 10, respect = 10,
		dates = 0, seen_week = 0, secret_known = false, rival = false,
		-- npc-npc ties
		partner = nil, married = false, children = {}, parents = nil,
		pregnant = nil, heir = false, happy = rnd(30, 90),
	}
	table.insert(S.npcs, p)
	return p
end

local function compatible_pair(a, b)
	return a.likes[b.sex] and b.likes[a.sex]
end

local function link_couple(a, b, married)
	a.partner = b.id; b.partner = a.id
	a.married = married; b.married = married
	if married then b.house = a.house end
end

local function make_child(a, b, week_born)
	local carrier = a.sex == "f" and a or b
	local race = chance(0.5) and a.race or b.race
	local sex = chance(0.5) and "m" or "f"
	local c = new_person(race, sex, math.min(a.rank, 4), (a.married and a.house) or carrier.house)
	c.child = true
	c.age = week_born and 0 or rnd(1, 15)
	c.profession = "child"
	c.parents = { a.id, b.id }
	c.met = false
	c.likes = {}
	table.insert(a.children, c.id); table.insert(b.children, c.id)
	return c
end

function M.new_game(opts)
	used_names = {}
	S = {
		version = 1,
		week = 1,
		actions_max = 3, actions = 3,
		coin = 25, renown = 0, rank = 1,
		npcs = {},
		week_log = {}, history = {},
		quests = {},
		pending_events = {},
		player_children = {},
		combat = nil,
		year_done = false,
		settings = (S and S.settings) or { music = true, sfx = true },
	}
	-- player
	local race = D.RACE_BY_ID[opts.race]
	local cls = D.CLASS_BY_ID[opts.class]
	local stats, talent = {}, {}
	for _, s in ipairs(D.STATS) do
		stats[s] = 3 + (race.bonus[s] or 0) + (cls.bonus[s] or 0) + rnd(0, 1)
		stats[s] = clamp(stats[s], 1, 10)
		talent[s] = clamp(stats[s] + rnd(3, 5), 1, 12)
	end
	S.player = {
		name = opts.name, sex = opts.sex, race = opts.race, class = opts.class,
		stats = stats, talent = talent, xp = { str = 0, agi = 0, endu = 0, int = 0, cha = 0, cun = 0 },
		condition = 100,
		look = opts.look or make_looks(opts.race),
		pregnant = nil,
	}
	S.player.maxhp = 20 + stats.endu * 4
	S.player.hp = S.player.maxhp

	-- 50 adults: rank distribution
	local ranks = {}
	local function add(r, n) for _ = 1, n do table.insert(ranks, r) end end
	add(5, 1); add(4, 4); add(3, 7); add(2, 18); add(1, 20)
	local races = { "human", "human", "human", "human", "elf", "dwarf", "orc", "halfling", "fae" }

	-- the Baron/Baroness: unwed ruler with a dynastic duty
	local ruler = new_person(pick(races), chance(0.5) and "m" or "f", 5, "Thornmere")
	ruler.heir = true
	ruler.age = rnd(24, 40)
	table.remove(ranks, 1)

	local adults = { ruler }
	for _, r in ipairs(ranks) do
		local p = new_person(pick(races), chance(0.5) and "m" or "f", r)
		if r == 4 then p.heir = chance(0.5) end
		table.insert(adults, p)
	end
	-- pair up ~14 couples among compatible adults (not the ruler)
	local pool = {}
	for i = 2, #adults do table.insert(pool, adults[i]) end
	shuffle(pool)
	local couples = 0
	for i = 1, #pool do
		local a = pool[i]
		if couples >= 14 then break end
		if not a.partner then
			for j = i + 1, #pool do
				local b = pool[j]
				if not b.partner and compatible_pair(a, b) and math.abs(a.rank - b.rank) <= 1 then
					link_couple(a, b, chance(0.72))
					b.age = clamp(a.age + rnd(-6, 6), D.RACE_BY_ID[b.race].age[1], D.RACE_BY_ID[b.race].age[2])
					couples = couples + 1
					if a.married and a.sex ~= b.sex and chance(0.5) then
						for _ = 1, rnd(1, 2) do make_child(a, b) end
					end
					break
				end
			end
		end
	end
	-- a few siblings: share a house name
	for _ = 1, 4 do
		local a, b = pick(pool), pick(pool)
		if a ~= b and not a.married and not b.married then b.house = a.house; a.sibling = b.id; b.sibling = a.id end
	end
	-- starting acquaintances: 4 commoners near you
	local starters = 0
	for _, p in ipairs(shuffle({ unpack(pool) })) do
		if p.rank <= 2 and starters < 4 then
			M.meet(p, true); starters = starters + 1
		end
	end
	M.roll_quests()
	S.week_log = {}
	log("You arrive in the Vale of Thornmere with " .. S.coin .. " coin and a name nobody knows yet.")
	return S
end

------------------------------------------------------------------------------
-- Attraction & courtship potential
------------------------------------------------------------------------------
local function desire_score(npc)
	local d = D.DESIRES[npc.desire]
	if d == "coin" then return clamp(S.coin / 15, 0, 10) end
	if d == "renown" then return clamp(S.renown / 10, 0, 10) end
	return M.eff(d)
end

function M.base_attraction(npc)
	if not M.compatible(npc) then return 0 end
	return clamp(math.floor(desire_score(npc) * 3 + M.eff("cha") * 2), 0, 50)
end

function M.barrier(npc)
	local b = math.max(0, npc.rank - S.rank) * 12
	if npc.heir and npc.status ~= "spouse" then b = b + 12 end -- dynastic pressure
	return b
end

function M.scandal(npc)
	if npc.partner and npc.married then
		return npc.happy > 60 and 25 or 10
	end
	if npc.partner then return 8 end
	return 0
end

-- Courtship potential = chemistry + trust + respect + access - barriers - dynastic - scandal
function M.potential(npc)
	if not M.compatible(npc) then return 0 end
	local chem = npc.attraction + npc.affection * 0.5
	local v = chem + npc.trust * 0.3 + npc.respect * 0.3 - M.barrier(npc) - M.scandal(npc)
	return math.floor(clamp(v, 0, 100))
end

------------------------------------------------------------------------------
-- Meeting
------------------------------------------------------------------------------
function M.can_access(npc)
	if npc.rank == 5 then return S.rank >= 3 end
	if npc.rank == 4 then return S.rank >= 2 end
	return true
end

function M.meet(npc, silent)
	if npc.met then return end
	npc.met = true
	npc.status = "acquaintance"
	npc.affection = rnd(0, 10)
	npc.attraction = M.base_attraction(npc)
	npc.respect = clamp(10 + S.renown / 3, 0, 60)
	if not silent then log("You meet " .. M.full_name(npc) .. ", " .. npc.profession .. ".", "meet") end
end

function M.known_people(filter)
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and n.met and M.is_adult(n) then
			if filter == "partners" then
				if n.status == "lover" or n.status == "spouse" then table.insert(out, n) end
			elseif filter == "close" then
				if n.affection >= 40 or n.status == "friend" then table.insert(out, n) end
			else
				table.insert(out, n)
			end
		end
	end
	table.sort(out, function(a, b) return a.affection > b.affection end)
	return out
end

------------------------------------------------------------------------------
-- Actions (each costs one of the week's actions)
------------------------------------------------------------------------------
local function spend(cond_cost)
	S.actions = S.actions - 1
	S.player.condition = clamp(S.player.condition - (cond_cost or 0), 0, 100)
end

function M.can_act() return S.actions > 0 and not S.combat end

function M.act_work()
	local cls = D.CLASS_BY_ID[S.player.class]
	local pay = math.floor(6 + S.rank * 4 + M.eff(cls.attack) * 1.5 + rnd(0, 4))
	S.coin = S.coin + pay
	spend(12)
	return cls.work .. "\n\n+" .. pay .. " coin.", "coin"
end

function M.act_train(stat)
	local p = S.player
	spend(15)
	local cur = p.stats[stat]
	if cur >= p.talent[stat] then
		return "You train hard, but you have reached the limit of your natural talent in " ..
			D.STAT_NAMES[stat] .. ". Only rare teachers or relics could take you further.", "bad"
	end
	local gain = 1 + (p.condition >= 60 and 1 or 0) + (chance(0.3) and 1 or 0)
	p.xp[stat] = p.xp[stat] + gain
	local need = cur + 1
	if p.xp[stat] >= need then
		p.xp[stat] = p.xp[stat] - need
		p.stats[stat] = cur + 1
		if stat == "endu" then p.maxhp = 20 + p.stats.endu * 4; p.hp = math.min(p.hp + 4, p.maxhp) end
		return D.STAT_NAMES[stat] .. " rises to " .. p.stats[stat] .. "!", "good"
	end
	return "Practice pays off slowly. " .. D.STAT_NAMES[stat] .. " progress " .. p.xp[stat] .. "/" .. need ..
		(p.condition < 60 and "\n(You are worn out; rest makes training faster.)" or ""), "info"
end

function M.act_rest()
	local p = S.player
	spend(-45)
	p.hp = math.min(p.maxhp, p.hp + math.floor(p.maxhp * 0.5))
	local partners = M.player_partners()
	local extra = ""
	if #partners > 0 then
		local n = pick(partners)
		n.affection = clamp(n.affection + 3, -100, 100)
		n.seen_week = S.week
		extra = "\n\nYou spend a slow day with " .. n.first .. "."
	end
	return "You rest and recover." .. extra, "good"
end

function M.act_tavern()
	spend(6)
	local candidates = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and not n.met and M.is_adult(n) and M.can_access(n) and n.rank <= S.rank + 2 then
			table.insert(candidates, n)
		end
	end
	shuffle(candidates)
	local lines = {}
	for i = 1, math.min(2, #candidates) do
		M.meet(candidates[i], true)
		table.insert(lines, M.full_name(candidates[i]) .. " (" .. candidates[i].profession .. ")")
	end
	local cost = 2
	S.coin = math.max(0, S.coin - cost)
	if #lines == 0 then
		return "The usual faces. You buy a round (-" .. cost .. " coin) and hear the latest gossip.", "info"
	end
	return "A night at the Gilded Goose (-" .. cost .. " coin).\n\nYou meet:\n" .. table.concat(lines, "\n"), "good"
end

------------------------------------------------------------------------------
-- Quests & combat
------------------------------------------------------------------------------
function M.roll_quests()
	S.quests = {}
	local pool = {}
	for _, q in ipairs(D.QUESTS) do if q.tier <= S.rank + 1 then table.insert(pool, q) end end
	shuffle(pool)
	for i = 1, math.min(3, #pool) do
		local q = pool[i]
		table.insert(S.quests, {
			name = q.name, enemy = q.enemy, tier = q.tier, stat = q.stat,
			coin = q.tier * 14 + rnd(0, 10), renown = q.tier * 4 + rnd(0, 2),
		})
	end
end

local INTENTS = { "attack", "attack", "heavy", "guard" }
M.INTENT_TEXT = { attack = "Attack", heavy = "Heavy blow!", guard = "Guarding" }

function M.start_quest(i)
	local q = S.quests[i]
	if not q then return end
	table.remove(S.quests, i)
	spend(20)
	local hp = 12 + q.tier * 12
	S.combat = {
		quest = q, enemy = q.enemy,
		ehp = hp, emax = hp, atk = 2 + q.tier * 3,
		intent = pick(INTENTS), turn = 1, log = {},
	}
	-- your relevant stat gives an opening advantage
	if M.eff(q.stat) >= 6 then
		S.combat.ehp = S.combat.ehp - 4
		table.insert(S.combat.log, "Your " .. D.STAT_NAMES[q.stat] .. " gives you the opening (-4).")
	end
end

local function attack_power()
	local cls = D.CLASS_BY_ID[S.player.class]
	return M.eff(cls.attack)
end

-- returns event table for the UI: {dealt=, taken=, text=, over=, won=}
function M.combat_move(move)
	local c = S.combat
	local p = S.player
	local ev = { dealt = 0, taken = 0 }
	local intent = c.intent
	local mult_in = 1
	if intent == "heavy" then mult_in = 2 elseif intent == "guard" then mult_in = 0 end
	local text
	if move == "strike" then
		local dmg = math.floor(attack_power() * 2 + rnd(0, 3))
		if intent == "guard" then dmg = math.floor(dmg * 0.35) end
		ev.dealt = dmg
		text = "You strike for " .. dmg .. "."
	elseif move == "guard" then
		mult_in = mult_in * 0.2
		local counter = intent == "heavy" and math.floor(attack_power() * 2.5) or math.floor(M.eff("endu") * 0.5)
		ev.dealt = counter
		text = intent == "heavy" and ("You turn the heavy blow aside and counter for " .. counter .. "!")
			or ("You hold your guard" .. (counter > 0 and (", jabbing for " .. counter) or "") .. ".")
	elseif move == "trick" then
		local ok = chance(0.3 + M.eff("cun") * 0.06)
		if ok then
			local dmg = math.floor(M.eff("cun") * 3 + rnd(0, 3))
			if intent == "guard" then dmg = math.floor(dmg * 1.5) end
			ev.dealt = dmg
			mult_in = mult_in * 0.5
			text = "A feint, a kick of dust - it works! " .. dmg .. " damage."
		else
			mult_in = mult_in * 1.3
			text = "Your trick fails and leaves you open."
		end
	elseif move == "flee" then
		S.combat = nil
		S.renown = math.max(0, S.renown - 1)
		ev.over = true; ev.won = false; ev.fled = true
		ev.text = "You withdraw. Nobody sings songs about that. (-1 renown)"
		return ev
	end
	c.ehp = c.ehp - ev.dealt
	if c.ehp <= 0 then
		local q = c.quest
		S.coin = S.coin + q.coin
		S.renown = S.renown + q.renown
		for _, n in ipairs(S.npcs) do
			if n.met and n.alive then
				local r = (n.temperament == "fiery" or n.value == "courage") and 4 or 1
				n.respect = clamp(n.respect + r, 0, 100)
			end
		end
		S.combat = nil
		ev.over = true; ev.won = true
		ev.text = text .. "\n\nThe " .. c.enemy .. " falls.\n+" .. q.coin .. " coin, +" .. q.renown .. " renown."
		log("Completed '" .. q.name .. "'.", "good")
		return ev
	end
	local taken = math.floor((c.atk + rnd(0, 2) - p.stats.endu * 0.3) * mult_in)
	taken = math.max(0, taken)
	p.hp = p.hp - taken
	ev.taken = taken
	if intent == "guard" then text = text .. "\nThe " .. c.enemy .. " was guarding."
	elseif taken > 0 then text = text .. "\nThe " .. c.enemy .. " hits you for " .. taken .. "." end
	if p.hp <= 0 then
		p.hp = 1
		p.condition = 0
		local lost = math.floor(S.coin * 0.25)
		S.coin = S.coin - lost
		S.renown = math.max(0, S.renown - 2)
		S.combat = nil
		ev.over = true; ev.won = false
		ev.text = text .. "\n\nYou are beaten and left in a ditch. You lose " .. lost .. " coin and some pride."
		log("Defeated during '" .. c.quest.name .. "'.", "bad")
		return ev
	end
	c.turn = c.turn + 1
	c.intent = pick(INTENTS)
	ev.text = text
	return ev
end

------------------------------------------------------------------------------
-- Social interactions
------------------------------------------------------------------------------
local TEMP_TALK = { warm = 1.3, cheerful = 1.3, curious = 1.1, shy = 0.7, proud = 0.8, stern = 0.8, fiery = 1, calculating = 0.9 }

function M.gift_cost(npc) return 4 + npc.rank * 4 end

-- returns list of {id=, label=, enabled=, why=}
function M.options(npc)
	local o = {}
	local function add(id, label, ok, why) table.insert(o, { id = id, label = label, enabled = ok, why = why }) end
	local partner = npc.status == "lover" or npc.status == "spouse"
	add("talk", "Talk", true)
	add("gift", "Give a gift (" .. M.gift_cost(npc) .. "c)", S.coin >= M.gift_cost(npc), "Not enough coin")
	if npc.trust >= 55 and not npc.secret_known then add("confide", "Ask what troubles them", true) end
	if M.compatible(npc) and not partner then
		add("flirt", "Flirt", npc.affection >= 12, "They don't know you well enough yet")
		add("date", "Ask on a date", npc.affection >= 30 and npc.attraction >= 25,
			"Needs affection 30+ and attraction 25+")
	end
	if npc.status == "lover" then
		add("propose", "Propose marriage", npc.affection >= 65 and npc.trust >= 55, "Needs affection 65+ and trust 55+")
	end
	if partner then
		add("night", "Spend the night together", true)
		if npc.sex ~= S.player.sex then
			local busy = npc.pregnant or S.player.pregnant
			add("child", "Try for a child", not busy, "Someone is already expecting")
		elseif npc.status == "spouse" then
			add("adopt", "Adopt a foundling (30c)", S.coin >= 30, "Not enough coin")
		end
		add("end", "End the relationship", true)
	end
	return o
end

local function meet_week(npc)
	npc.seen_week = S.week
end

-- returns text, mood ("good"/"bad"/"info"/"love")
function M.interact(npc, kind)
	spend(5)
	meet_week(npc)
	local mult = TEMP_TALK[npc.temperament] or 1
	if kind == "talk" then
		local a = math.floor((4 + M.eff("cha") * 0.8) * mult + rnd(0, 3))
		npc.affection = clamp(npc.affection + a, -100, 100)
		npc.trust = clamp(npc.trust + rnd(2, 5), 0, 100)
		if npc.status == "acquaintance" and npc.affection >= 30 then npc.status = "friend" end
		local topic = "They talk about " .. npc.value .. " and their work as a " .. npc.profession .. "."
		return topic .. "\n\nAffection +" .. a, "good"
	elseif kind == "gift" then
		local cost = M.gift_cost(npc)
		S.coin = S.coin - cost
		local a = (npc.temperament == "calculating" or npc.value == "wealth") and 14 or 9
		npc.affection = clamp(npc.affection + a, -100, 100)
		if npc.status == "acquaintance" and npc.affection >= 30 then npc.status = "friend" end
		return npc.first .. " accepts your gift" .. (a > 10 and " with real delight." or ".") .. "\n\nAffection +" .. a, "good"
	elseif kind == "confide" then
		npc.secret_known = true
		npc.trust = clamp(npc.trust + 8, 0, 100)
		return "Quietly, " .. npc.first .. " admits that they " .. npc.secret .. ".", "info"
	elseif kind == "flirt" then
		local p = M.potential(npc)
		if chance(0.25 + p / 120) then
			npc.attraction = clamp(npc.attraction + rnd(6, 10), 0, 100)
			npc.affection = clamp(npc.affection + 3, -100, 100)
			if npc.status == "acquaintance" or npc.status == "friend" then npc.status = "flirting" end
			return npc.first .. " laughs and holds your gaze a moment too long.\n\nAttraction rises.", "love"
		else
			npc.affection = clamp(npc.affection - 4, -100, 100)
			local why = M.barrier(npc) > 0 and "\n(Your station is far beneath theirs.)" or
				(M.scandal(npc) > 0 and "\n(They are spoken for.)" or "")
			return npc.first .. " gives you a polite, cool smile." .. why, "bad"
		end
	elseif kind == "date" then
		local p = M.potential(npc)
		if chance(0.2 + p / 100) then
			npc.dates = npc.dates + 1
			npc.attraction = clamp(npc.attraction + 6, 0, 100)
			npc.affection = clamp(npc.affection + 8, -100, 100)
			if npc.dates >= 2 and p >= 45 then
				npc.status = "lover"
				local affair = npc.partner and " This is an affair. Their " .. (npc.married and "spouse" or "partner") .. " must not find out." or ""
				log("You and " .. M.full_name(npc) .. " became lovers.", "love")
				return "A walk by the river turns into a long evening, and the evening into a night you spend together.\n\n[ the scene fades ]\n\n" ..
					npc.first .. " is now your lover." .. affair, "love"
			end
			return "The date goes well. " .. npc.first .. " wants to see you again.", "love"
		else
			npc.affection = clamp(npc.affection - 3, -100, 100)
			return "The evening is awkward. " .. npc.first .. " leaves early.", "bad"
		end
	elseif kind == "propose" then
		local others = spouses()
		if npc.partner and npc.married then
			return npc.first .. " is already married. They would have to leave their spouse first - not this year.", "bad"
		end
		if #others > 0 and (npc.monogamous or (function() for _, s in ipairs(others) do if s.monogamous then return true end end end)()) then
			npc.affection = clamp(npc.affection - 8, -100, 100)
			return npc.first .. " will not share a marriage" .. ((#others > 0) and (" with " .. others[1].first) or "") .. ".", "bad"
		end
		local p = M.potential(npc)
		if chance(p / 100 + 0.1) then
			npc.status = "spouse"
			if npc.partner then
				local old = S.npcs[npc.partner]
				if old then old.partner = nil; old.affection = clamp(old.affection - 40, -100, 100); old.rival = old.met end
				npc.partner = nil
			end
			npc.married = true
			S.renown = S.renown + 3
			if npc.rank > S.rank then
				local new_rank = math.min(4, npc.rank)
				if new_rank > S.rank then
					S.rank = new_rank
					log("Marriage raises you to " .. M.rank_name(S.rank) .. ".", "good")
				end
			end
			log("You married " .. M.full_name(npc) .. ".", "love")
			return npc.first .. " says yes.\n\nThe wedding is held at the Vale chapel within the week. Half the Vale turns up, and the other half gossips about it.", "love"
		else
			npc.affection = clamp(npc.affection - 5, -100, 100)
			local why = M.barrier(npc) > 0 and " Their family expects a better match." or " They aren't ready."
			return npc.first .. " turns you down, gently." .. why, "bad"
		end
	elseif kind == "night" then
		npc.affection = clamp(npc.affection + 5, -100, 100)
		npc.attraction = clamp(npc.attraction + 2, 0, 100)
		S.player.condition = clamp(S.player.condition + 10, 0, 100)
		return "You spend the night together.\n\n[ the scene fades ]", "love"
	elseif kind == "child" then
		npc.affection = clamp(npc.affection + 4, -100, 100)
		local conc = chance(0.35 + M.eff("endu") * 0.02)
		if conc then
			local carrier = npc.sex == "f" and npc or "P"
			if carrier == "P" then S.player.pregnant = { with = npc.id, due = S.week + 12 }
			else npc.pregnant = { with = "P", due = S.week + 12 } end
			log((carrier == "P" and "You are" or (npc.first .. " is")) .. " expecting a child.", "love")
			local affair = (npc.married and npc.status ~= "spouse") and
				"\n\nThere will be questions about who the father is." or ""
			return "[ the scene fades ]\n\nWeeks later the news comes: " ..
				(carrier == "P" and "you are" or (npc.first .. " is")) .. " with child. Due in 12 weeks." .. affair, "love"
		end
		return "[ the scene fades ]\n\nNo child this time.", "info"
	elseif kind == "adopt" then
		S.coin = S.coin - 30
		local c = new_person(npc.race, chance(0.5) and "m" or "f", math.max(S.rank, 1), npc.house)
		c.child = true; c.profession = "child"; c.likes = {}
		c.parents = { "P", npc.id }
		c.age = rnd(1, 6)
		table.insert(npc.children, c.id)
		table.insert(S.player_children, c.id)
		log("You and " .. npc.first .. " adopted " .. c.first .. ".", "love")
		return "You and " .. npc.first .. " take in " .. c.first .. ", a foundling from the chapel.", "love"
	elseif kind == "end" then
		local was = npc.status
		npc.status = "ex"
		npc.affection = clamp(npc.affection - 35, -100, 100)
		npc.trust = clamp(npc.trust - 20, 0, 100)
		if was == "spouse" then S.renown = math.max(0, S.renown - 3) end
		log("You ended things with " .. M.full_name(npc) .. ".", "bad")
		return "It is over between you and " .. npc.first .. ".", "bad"
	end
	return "", "info"
end

------------------------------------------------------------------------------
-- Choice events
------------------------------------------------------------------------------
local EVENTS = {
	{ id = "shady", text = "A hooded stranger offers 35 coin to carry a sealed crate across the Kingsbridge, no questions asked.",
	  a = "Take the job", b = "Refuse" },
	{ id = "beggar", text = "An old woman begs for bread money outside the chapel.",
	  a = "Give 5 coin", b = "Walk past" },
	{ id = "duel", text = "A drunk sellsword insults you in front of the whole market and demands you fight.",
	  a = "Accept the duel", b = "Laugh it off" },
}

function M.resolve_event(ev, choice)
	local id = ev.id
	if id == "shady" then
		if choice == "a" then
			if chance(0.4 + M.eff("cun") * 0.06) then
				S.coin = S.coin + 35
				return "The crate is delivered. You never learn what was in it. +35 coin."
			end
			S.renown = math.max(0, S.renown - 6)
			return "The watch stops you on the bridge. You talk your way out, but word spreads. -6 renown."
		end
		return "You walk away. Probably wise."
	elseif id == "beggar" then
		if choice == "a" and S.coin >= 5 then
			S.coin = S.coin - 5
			for _, n in ipairs(S.npcs) do
				if n.met and (n.temperament == "warm" or n.value == "faith") then n.affection = clamp(n.affection + 4, -100, 100) end
			end
			return "Word of your kindness reaches the warm-hearted of the Vale."
		end
		return "She mutters a curse after you."
	elseif id == "duel" then
		if choice == "a" then
			if chance(0.3 + M.eff("str") * 0.04 + M.eff("agi") * 0.04) then
				S.renown = S.renown + 5
				return "Three blows and he's in the horse trough. +5 renown."
			end
			S.player.hp = math.max(1, S.player.hp - 8)
			S.renown = math.max(0, S.renown - 2)
			return "He was less drunk than he looked. You lose. -2 renown."
		end
		return "The crowd is disappointed, but you keep your teeth."
	end
	return ""
end

------------------------------------------------------------------------------
-- End of week: the world moves on
------------------------------------------------------------------------------
local function births()
	local p = S.player
	local function deliver(mother_is_player, a_id, b_id)
		local a = a_id == "P" and nil or S.npcs[a_id]
		local b = b_id == "P" and nil or S.npcs[b_id]
		local base = a or b
		local race = chance(0.5) and p.race or base.race
		local sex = chance(0.5) and "m" or "f"
		local c = new_person(race, sex, math.max(S.rank, 1), base.house)
		c.child = true; c.age = 0; c.profession = "child"; c.likes = {}
		c.parents = { "P", base.id }
		table.insert(base.children, c.id)
		table.insert(S.player_children, c.id)
		log("A child is born: " .. c.first .. ", to you and " .. base.first .. ".", "love")
		if base.married and base.status ~= "spouse" and base.partner then
			local sp = S.npcs[base.partner]
			if sp and chance(0.5) then
				sp.rival = true; sp.met = true
				sp.affection = clamp(sp.affection - 50, -100, 100)
				S.renown = math.max(0, S.renown - 6)
				log(sp.first .. " suspects the child is yours. Scandal! (-6 renown)", "bad")
			end
		end
	end
	if p.pregnant and S.week >= p.pregnant.due then
		deliver(true, "P", p.pregnant.with)
		p.pregnant = nil
	end
	for _, n in ipairs(S.npcs) do
		if n.pregnant and S.week >= n.pregnant.due then
			if n.pregnant.with == "P" then
				deliver(false, n.id, "P")
			else
				local other = S.npcs[n.pregnant.with]
				if other then
					local c = make_child(n, other, true)
					if n.met or other.met then log(n.first .. " and " .. other.first .. " welcome a baby, " .. c.first .. ".", "info") end
				end
			end
			n.pregnant = nil
		end
	end
end

local function jealousy()
	local partners = M.player_partners()
	if #partners < 2 then return end
	local hide = M.eff("cun") * 0.025
	for _, n in ipairs(partners) do
		if n.monogamous and chance(0.18 * (#partners - 1) - hide) then
			n.affection = clamp(n.affection - 30, -100, 100)
			n.trust = clamp(n.trust - 35, 0, 100)
			if n.affection < 25 then
				if n.status == "spouse" then n.married = false end
				n.status = "ex"; n.rival = true
				log(n.first .. " found out about your other lovers and left you.", "bad")
			else
				log(n.first .. " found out about your other lovers. They are furious.", "bad")
			end
		end
	end
end

local function affairs()
	for _, n in ipairs(M.player_partners()) do
		if n.partner and n.status == "lover" then
			local sp = S.npcs[n.partner]
			if sp and chance(0.08 + n.jealousy / 1000 - M.eff("cun") * 0.01) then
				sp.met = true; sp.status = sp.status == "stranger" and "acquaintance" or sp.status
				sp.rival = true
				sp.affection = clamp(sp.affection - 60, -100, 100)
				S.renown = math.max(0, S.renown - 4)
				if chance(0.5) then
					n.partner = nil; n.married = false; sp.partner = nil; sp.married = false
					log(sp.first .. " caught you with " .. n.first .. ". Their marriage is over, and you have an enemy. (-4 renown)", "bad")
				else
					log(sp.first .. " caught you with " .. n.first .. ". You have an enemy. (-4 renown)", "bad")
				end
			end
		end
	end
end

local function npc_life()
	-- neglect
	for _, n in ipairs(M.player_partners()) do
		if n.seen_week < S.week - 1 then n.affection = clamp(n.affection - 3, -100, 100) end
		if n.status == "lover" and n.affection < 10 then
			n.status = "ex"
			log(n.first .. " has grown tired of waiting for you and ended things.", "bad")
		end
	end
	-- new couples
	local function new_couple()
		local singles = {}
		for _, n in ipairs(S.npcs) do
			if n.alive and M.is_adult(n) and not n.partner and n.status ~= "spouse"
				and not (n.status == "lover" and n.affection >= 30) then
				table.insert(singles, n)
			end
		end
		shuffle(singles)
		for i = 1, #singles do
			local a = singles[i]
			for j = i + 1, #singles do
				local b = singles[j]
				if compatible_pair(a, b) and math.abs(a.rank - b.rank) <= 1 then
					link_couple(a, b, false)
					if a.status == "lover" or b.status == "lover" then
						local l = a.status == "lover" and a or b
						log(l.first .. " has started seeing " .. (l == a and b or a).first .. " too.", "bad")
					elseif a.met or b.met then
						log("Gossip: " .. a.first .. " " .. a.house .. " and " .. b.first .. " " .. b.house .. " are courting.", "info")
					end
					return
				end
			end
		end
	end
	if chance(0.3) then new_couple() end
	-- couples marry, conceive
	for _, n in ipairs(S.npcs) do
		if n.alive and n.partner and n.id < n.partner then
			local o = S.npcs[n.partner]
			if o and not n.married and chance(0.04) then
				link_couple(n, o, true)
				if n.met or o.met then log(n.first .. " and " .. o.first .. " are married.", "info") end
			end
			if o and n.married and n.sex ~= o.sex and not n.pregnant and not o.pregnant and chance(0.02) then
				local carrier = n.sex == "f" and n or o
				carrier.pregnant = { with = (carrier == n) and o.id or n.id, due = S.week + 12 }
			end
		end
	end
	-- jealous rivals among your admirers
	for _, n in ipairs(M.player_partners()) do
		if n.jealousy > 70 and #M.player_partners() > 1 and chance(0.1) then
			for _, m in ipairs(M.player_partners()) do
				if m ~= n and not m.rival_of then m.rival_of = n.id; log(n.first .. " and " .. m.first .. " can't stand each other.", "info") break end
			end
		end
	end
end

local GOSSIP = {
	function(n) return n.first .. " " .. n.house .. " was seen at the chapel again. Some say they value " .. n.value .. " above all." end,
	function(n) return "They say " .. n.first .. " can't resist someone with " .. n.desire .. "." end,
	function(n) return n.first .. " the " .. n.profession .. " had a shouting match in the market. A " .. n.temperament .. " sort." end,
	function(n) return "Word is " .. n.first .. " " .. (n.partner and "is unhappy at home." or "is lonely these days.") end,
}
local function gossip()
	local known = {}
	for _, n in ipairs(S.npcs) do if n.met and M.is_adult(n) and n.alive then table.insert(known, n) end end
	if #known == 0 or not chance(0.7) then return end
	local n = pick(known)
	local i = rnd(1, #GOSSIP)
	if i == 4 and n.partner then n.happy = math.max(0, n.happy - 5) end
	table.insert(S.week_log, { text = "Gossip: " .. GOSSIP[i](n), kind = "info" })
end

local function rank_check()
	local nr = S.rank
	if S.rank == 1 and S.renown >= D.RANKS[2].renown then nr = 2 end
	if S.rank == 2 and S.renown >= D.RANKS[3].renown then
		for _, n in ipairs(S.npcs) do
			if n.met and n.rank >= 4 and n.respect >= 35 then
				nr = 3
				log(M.full_name(n) .. " takes you into service. You are a Retainer now.", "good")
				break
			end
		end
	end
	if S.rank == 3 and S.renown >= D.RANKS[4].renown and S.coin >= 250 then
		S.coin = S.coin - 250
		nr = 4
		log("You buy a holding on the edge of the Vale (-250 coin). You are a Landholder.", "good")
	end
	if nr ~= S.rank then
		S.rank = nr
		if nr == 2 then log("The Adventurers' Guild admits you.", "good") end
		return true
	end
end

function M.end_week()
	S.week_log = {}
	local p = S.player
	-- upkeep
	local kids = #S.player_children
	local upkeep = 4 + kids * 2 + (S.rank >= 3 and 4 or 0)
	if S.coin >= upkeep then
		S.coin = S.coin - upkeep
		table.insert(S.week_log, { text = "Upkeep: -" .. upkeep .. " coin.", kind = "coin" })
	else
		S.coin = 0
		p.condition = clamp(p.condition - 20, 0, 100)
		S.renown = math.max(0, S.renown - 1)
		log("You couldn't cover your upkeep. You go hungry.", "bad")
	end
	births()
	jealousy()
	affairs()
	npc_life()
	gossip()
	-- recovery
	p.condition = clamp(p.condition + 15, 0, 100)
	p.hp = math.min(p.maxhp, p.hp + math.floor(p.maxhp * 0.25))
	-- attraction drifts toward base (looks/renown/wealth change)
	for _, n in ipairs(S.npcs) do
		if n.met and M.is_adult(n) then
			local b = M.base_attraction(n)
			if n.attraction < b then n.attraction = n.attraction + 1 end
		end
	end
	local ranked = rank_check()
	S.week = S.week + 1
	S.actions = S.actions_max
	M.roll_quests()
	-- choice event
	if chance(0.25) then table.insert(S.pending_events, pick(EVENTS)) end
	if S.week > 52 and not S.year_done then S.year_done = true end
	return ranked
end

function M.date_text()
	local w = S.week
	local year = math.floor((w - 1) / 52) + 1
	local wy = (w - 1) % 52
	local season = D.SEASONS[math.floor(wy / 13) + 1]
	return "Week " .. (wy % 13 + 1) .. " of " .. season .. ", Year " .. year
end

------------------------------------------------------------------------------
-- Year-end scores
------------------------------------------------------------------------------
function M.scores()
	local p = S.player
	local stat_total = 0
	for _, s in ipairs(D.STATS) do stat_total = stat_total + p.stats[s] end
	local rel = 0
	for _, n in ipairs(S.npcs) do if n.met and n.affection > 40 then rel = rel + 1 end end
	return {
		{ "Station", M.rank_name(S.rank) },
		{ "Renown", S.renown },
		{ "Wealth", S.coin .. " coin" },
		{ "Mastery (stat total)", stat_total },
		{ "Close bonds", rel },
		{ "Spouses", #spouses() },
		{ "Children", #S.player_children },
	}
end

return M
