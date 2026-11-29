-- Act 2B: the Red Hand raiders, your army, scouting, the Aelthir alliance and battles.
-- Pure Lua (no Defold calls) so the balance can be tested headlessly.
-- Troop and raider numbers are in companies of 10 men.
local M = {}
local S, PV

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function rnd(a, b) return a + math.random() * (b - a) end

-- standing troops cost upkeep every season; levies are called up only for a fight
M.TROOPS = {
	{ id = "levy", name = "Levies", power = 1.0, cost = 6, upkeep = 0, need = 0,
	  desc = "Raised only when a raid is coming. Hurts peasant morale." },
	{ id = "archer", name = "Archers", power = 2.2, cost = 22, upkeep = 2, need = 0,
	  desc = "Standing bowmen. Extra damage against charges and volleys." },
	{ id = "men", name = "Men-at-arms", power = 3.0, cost = 30, upkeep = 3, need = 2,
	  desc = "Trained, armoured foot. Needs barracks at Restoring." },
	{ id = "knight", name = "Knights", power = 6.5, cost = 75, upkeep = 7, need = 3,
	  desc = "Mounted and armoured. Needs barracks Complete." },
}
M.TROOP_BY_ID = {}
for _, t in ipairs(M.TROOPS) do M.TROOP_BY_ID[t.id] = t end

-- the horde's moves and the card that counters each
M.MOVES = {
	charge = { name = "Charge", tell = "The raiders form a howling wedge and start to run at you.", counter = "spears" },
	shieldwall = { name = "Shield wall", tell = "They lock shields and inch forward behind a wall of wood.", counter = "flank" },
	flank = { name = "Flanking riders", tell = "Riders peel away to circle round your side.", counter = "knights" },
	volley = { name = "Volley", tell = "Their bowmen nock arrows and draw.", counter = "shields" },
}
M.MOVE_IDS = { "charge", "shieldwall", "flank", "volley" }
M.CARDS = {
	{ id = "spears", name = "Spear wall", desc = "Brace spears. Breaks a charge." },
	{ id = "flank", name = "Flank them", desc = "Go round the side. Beats a shield wall." },
	{ id = "knights", name = "Countercharge", desc = "Ride them down. Beats flanking riders." },
	{ id = "shields", name = "Shields up", desc = "Weather the arrows, then advance. Beats a volley." },
}
M.RAIDER_POWER = 2.6   -- strength per company of 10 raiders
M.TARGETS = {
	village = "the outlying villages",
	caravans = "the trade caravans on the road",
	hub = "the trade hub",
	treasury = "the treasury in Greywatch itself",
}

function M.bind(state, pv) S = state; PV = pv end

function M.init()
	S.war = {
		threat = 15, troops = { levy = 0, archer = 6, men = 4, knight = 0 },
		aelthir = 20, treaty = false, camps = 0, raids_won = 0, raids_lost = 0,
		raid = nil, scouted = false, war = 0, gorran_dead = false, paid = 0,
	}
end

local function f(id) return PV.active() and (PV.stage(id) - 1) / 2 or 0 end

function M.units()
	local n = 0
	for _, t in ipairs(M.TROOPS) do n = n + (S.war.troops[t.id] or 0) end
	return n
end
function M.standing()
	local n = 0
	for _, t in ipairs(M.TROOPS) do if t.id ~= "levy" then n = n + (S.war.troops[t.id] or 0) end end
	return n
end

function M.upkeep()
	local u = 0
	for _, t in ipairs(M.TROOPS) do u = u + t.upkeep * (S.war.troops[t.id] or 0) end
	return math.floor(u * (1 - f("walls") * 0.5))
end

-- elven rangers lend a hand once the friendship is warm
function M.elf_rangers()
	local a = S.war.aelthir
	if a < 50 then return 0 end
	return math.floor(3 + (a - 50) / 10) + (S.war.treaty and 3 or 0)
end

function M.strength(plan)
	local p = 0
	for _, t in ipairs(M.TROOPS) do p = p + t.power * (S.war.troops[t.id] or 0) end
	p = p + M.elf_rangers() * 2.2
	if plan == "walls" then p = p * (1 + f("walls") * 1.2) end
	p = p * (1 + f("barracks") * 0.25)
	return math.floor(p)
end

function M.can_recruit(id, n)
	local t = M.TROOP_BY_ID[id]
	local barracks = PV.stage("barracks")
	if t.need > 0 and barracks < t.need then return false, "Needs barracks " .. PV.STAGES[t.need]:lower() .. "." end
	if id == "levy" and not S.war.raid then return false, "Levies are only called up when a raid is coming." end
	if S.prov.treasury < t.cost * n then return false, "Not enough crowns." end
	return true
end

function M.recruit(id, n)
	local ok, why = M.can_recruit(id, n)
	if not ok then return false, why end
	local t = M.TROOP_BY_ID[id]
	S.prov.treasury = S.prov.treasury - t.cost * n
	S.war.troops[id] = S.war.troops[id] + n
	if id == "levy" then S.prov.m_peasant = clamp(S.prov.m_peasant - math.ceil(n / 4), 0, 100) end
	M.sync()
	return true, (n * 10) .. " " .. t.name:lower() .. " join your banner."
end

function M.dismiss(id, n)
	n = math.min(n, S.war.troops[id] or 0)
	S.war.troops[id] = S.war.troops[id] - n
	M.sync()
	return true, (n * 10) .. " " .. M.TROOP_BY_ID[id].name:lower() .. " go home."
end

-- province code reads one number for "army"
function M.sync() S.prov.army = M.units() end

------------------------------------------------------------------------------
-- scouting: how sure are we of the next horde's size?
------------------------------------------------------------------------------
function M.scout_accuracy()
	local a = 0.2
	for _, n in ipairs(S.npcs) do if n.role == "guard_captain" and n.alive and n.met then a = a + 0.15 end end
	a = a + f("inn") * 0.15
	if M.elf_rangers() > 0 then a = a + 0.15 end
	if S.war.scouted then a = a + 0.35 end
	return math.min(0.95, a)
end

-- the estimate the player sees: a range that narrows with accuracy
function M.estimate()
	local r = S.war.raid
	if not r then return nil end
	if r.hidden and not S.war.scouted then return nil end
	local acc = M.scout_accuracy()
	local spread = (1 - acc) * 0.7
	local lo = math.max(1, math.floor(r.size * (1 - spread * r.bias_lo)))
	local hi = math.ceil(r.size * (1 + spread * r.bias_hi))
	local target = acc >= 0.35 and M.TARGETS[r.target] or "somewhere in the Eastmarch"
	return { lo = lo * 10, hi = hi * 10, target = target, acc = acc }
end

function M.scout()
	if S.prov.decrees <= 0 then return false, "No decrees left this season." end
	if S.prov.treasury < 25 then return false, "Scouts cost 25 crowns." end
	S.prov.decrees = S.prov.decrees - 1
	S.prov.treasury = S.prov.treasury - 25
	S.war.scouted = true
	if not S.war.raid then return true, "Your scouts comb the hills. No horde is gathering - for now." end
	local e = M.estimate()
	return true, "Your scouts return. About " .. e.lo .. " to " .. e.hi .. " raiders are gathering to strike " .. e.target .. "."
end

------------------------------------------------------------------------------
-- the season turns: threat grows, raids gather
------------------------------------------------------------------------------
local function new_raid()
	-- wealth draws bigger hordes
	local size = math.floor(10 + S.war.threat * 0.5 + PV.wealth() * 0.25 + math.sqrt(math.max(0, S.prov.treasury)) / 5 + rnd(-3, 5))
	local keys = { "village", "caravans", "hub", "treasury" }
	local acc = M.scout_accuracy()
	S.war.raid = {
		size = size, target = keys[math.random(#keys)], plan = "walls",
		bias_lo = rnd(0.4, 1), bias_hi = rnd(0.4, 1),
		hidden = acc < 0.3 and chance(0.3),
	}
end

-- called at the end of each season, before the province's own update.
-- Returns summary lines, and "battle" if a raid has arrived and must be fought now.
function M.end_season()
	local W = S.war
	local out = {}
	local function line(t, k) table.insert(out, { t = t, k = k or "info" }) end
	local arrived
	if W.raid and W.raid.due then arrived = true end
	W.threat = clamp(W.threat + 7 + math.floor(PV.wealth() / 15) - (W.gorran_dead and 9 or 0), 0, 100)
	-- elven friendship grows with the romance and with trade
	local warm = 0
	for _, n in ipairs(S.npcs) do
		if n.group == "aelthir" and n.met and n.affection > 20 then warm = warm + math.floor(n.affection / 25) end
	end
	W.aelthir = clamp(W.aelthir + warm + (PV.stage("bridge") >= 2 and 1 or 0), 0, 100)
	-- levies go home after a season
	if W.troops.levy > 0 and not W.raid then W.troops.levy = 0 end
	M.sync()
	if arrived then return out, "battle" end
	-- the Red Hand's war, once the threat peaks
	if not W.gorran_dead and W.war == 0 and W.threat >= 80 then
		W.war = 1
		W.raid = { size = math.floor(30 + PV.wealth() * 0.2), target = "treasury", plan = "field", war = 1, bias_lo = 0.5, bias_hi = 0.5, due = true }
		line("Gorran the Red has united the hill clans. The whole Red Hand is marching on the Eastmarch!", "bad")
		return out
	end
	if W.raid then
		W.raid.due = true
		local e = M.estimate()
		if e then line("Scouts: about " .. e.lo .. "-" .. e.hi .. " raiders will strike " .. e.target .. " next season.", "bad") end
	elseif W.war == 0 and chance(0.3 + W.threat / 140) then
		new_raid()
		W.raid.due = true
		local e = M.estimate()
		if e then line("Scouts: about " .. e.lo .. "-" .. e.hi .. " Red Hand raiders are gathering to strike " .. e.target .. " next season.", "bad")
		else line("Rumours from the hills, but your scouts see nothing clear.", "info") end
	end
	W.scouted = false
	return out
end

------------------------------------------------------------------------------
-- battles: 3 rounds of tactic cards, then (for big fights) a champion duel
------------------------------------------------------------------------------
function M.battle_new(plan)
	local r = S.war.raid
	if not r then return nil end
	local war = r.war
	local enemy = r.size * M.RAIDER_POWER * (war == 3 and 1.3 or 1)
	local b = {
		plan = plan, war = war, ours = M.strength(plan), theirs = math.floor(enemy),
		round = 1, log = {}, duel = (war ~= nil), duel_done = false,
		ally_queen = false, ally_princess = nil,
	}
	b.ours0, b.theirs0 = b.ours, b.theirs
	-- the great counterattack: Aelthir marches with you
	if war == 3 then
		for _, n in ipairs(S.npcs) do
			if n.role == "elf_queen" and n.met and S.war.aelthir >= 70 and n.affection >= 30 then
				b.ally_queen = n
				b.ours = b.ours + 60
			end
		end
		local best
		for _, n in ipairs(S.npcs) do
			if n.role == "elf_princess" and n.met and n.affection >= 50 and (not best or n.affection > best.affection) then best = n end
		end
		if best then b.ally_princess = best; b.ours = b.ours + 20 end
		b.ours0 = b.ours
	end
	b.move = M.MOVE_IDS[math.random(#M.MOVE_IDS)]
	S.battle = b
	return b
end

function M.battle_card(card)
	local b = S.battle
	local mv = M.MOVES[b.move]
	local good = mv.counter == card
	local mine = b.ours * rnd(0.16, 0.24) * (good and 1.6 or 0.8)
	local theirs = b.theirs * rnd(0.16, 0.24) * (good and 0.5 or 1.25)
	-- archers punish charges and volleys whatever the card
	if (b.move == "charge" or b.move == "volley") then mine = mine + S.war.troops.archer * 0.6 end
	b.theirs = math.max(0, math.floor(b.theirs - mine))
	b.ours = math.max(0, math.floor(b.ours - theirs))
	local text = good and ("Your " .. M.CARDS[({ spears = 1, flank = 2, knights = 3, shields = 4 })[card]].name:lower() .. " meets their " .. mv.name:lower() .. " perfectly!")
		or ("Their " .. mv.name:lower() .. " catches you unprepared.")
	table.insert(b.log, { good = good, text = text, dealt = math.floor(mine), taken = math.floor(theirs) })
	b.round = b.round + 1
	if b.round <= 3 then b.move = M.MOVE_IDS[math.random(#M.MOVE_IDS)] end
	return good, text
end

-- the champion duel swings the battle
function M.duel_result(won)
	local b = S.battle
	b.duel_done = true
	if won then b.theirs = math.floor(b.theirs * 0.6) else b.ours = math.floor(b.ours * 0.75) end
	b.duel_won = won
end

-- a lost duel at death's door can, rarely, be fatal
M.DEATH_CHANCE = 0.05   -- per lost champion duel; duels happen only in the war and the biggest raids

local function lose_troops(frac)
	for _, t in ipairs(M.TROOPS) do
		local n = S.war.troops[t.id]
		local loss = math.floor(n * frac * (t.id == "knight" and 0.6 or (t.id == "levy" and 1.3 or 1)) + 0.5)
		S.war.troops[t.id] = math.max(0, n - loss)
	end
end

-- settle the battle; returns { won, lines }
function M.battle_end()
	local b = S.battle
	local W, P = S.war, S.prov
	local r = W.raid
	local won = (b.ours / math.max(1, b.ours0)) >= (b.theirs / math.max(1, b.theirs0)) and b.ours > 0
	local lines = {}
	local function line(t) table.insert(lines, t) end
	lose_troops(1 - b.ours / math.max(1, b.ours0))
	W.troops.levy = 0
	if won then
		local loot = r.size * 4
		P.treasury = P.treasury + loot
		W.raids_won = W.raids_won + 1
		W.threat = clamp(W.threat - 10, 0, 100)
		P.m_peasant = clamp(P.m_peasant + 5, 0, 100)
		P.safety = clamp(P.safety + 8, 0, 100)
		S.favour = clamp((S.favour or 0) + 3, 0, 100)
		S.renown = S.renown + 6
		line("Victory! The Red Hand breaks and flees. You take " .. loot .. " crowns of plunder back.")
		if b.plan == "walls" and r.target == "village" then
			P.m_peasant = clamp(P.m_peasant - 6, 0, 100)
			P.food = math.max(0, P.food - 5)
			line("But you held the walls - the outlying villages were looted before they fled.")
		end
	else
		W.raids_lost = W.raids_lost + 1
		W.threat = clamp(W.threat + 6, 0, 100)
		local loss = math.min(math.max(0, P.treasury), r.size * 10)
		if r.target == "treasury" then loss = math.min(math.max(0, P.treasury), r.size * 18) end
		P.treasury = P.treasury - loss
		P.m_peasant = clamp(P.m_peasant - 8, 0, 100)
		P.m_town = clamp(P.m_town - (r.target == "caravans" and 12 or 5), 0, 100)
		P.safety = clamp(P.safety - (r.target == "caravans" and 25 or 15), 0, 100)
		if r.target == "village" then
			local gone = math.floor(P.peasants * 0.05)
			P.peasants = P.peasants - gone
			P.food = math.max(0, P.food - 10)
			line("Villages burn. " .. gone .. " peasants are killed or flee, and the granary is raided.")
		end
		line("Defeat. The raiders loot " .. M.TARGETS[r.target] .. " and carry off " .. loss .. " crowns.")
		if r.target == "hub" and PV.stage("hub") > 1 and chance(0.5) then
			P.sites.hub.stage = P.sites.hub.stage - 1
			line("They burn part of the trade hub. It will need rebuilding.")
		end
	end
	-- the Red Hand's war goes on
	if r.war then
		if won then
			if r.war < 3 then
				W.war = r.war + 1
				W.raid = { size = math.floor(r.size * 1.1), target = "treasury", plan = "field", war = W.war, bias_lo = 0.5, bias_hi = 0.5, due = true }
				line(r.war == 1 and "Gorran falls back to the hills. Next season you can carry the fight to his camps." or
					"One last stronghold: Gorran's hill fort. Next season, the great counterattack.")
			else
				W.war = 0; W.gorran_dead = true; W.threat = 10; W.raid = nil
				S.favour = clamp((S.favour or 0) + 20, 0, 100); S.renown = S.renown + 60
				line("Gorran the Red is dead and his fort is ash. The Red Hand is broken. Bards will sing of this.")
			end
		else
			W.raid = { size = math.floor(r.size * 0.9), target = "treasury", plan = "field", war = r.war, bias_lo = 0.5, bias_hi = 0.5, due = true }
			line("The war is not over. Gorran will come again next season.")
		end
	else
		W.raid = nil
	end
	M.sync()
	S.battle = nil
	return { won = won, lines = lines }
end

function M.pay_off()
	local r = S.war.raid
	if not r then return false, "The raiders are gone." end
	local cost = r.size * 6
	if S.prov.treasury < cost then return false, "They want " .. cost .. " crowns. The treasury can't pay." end
	S.prov.treasury = S.prov.treasury - cost
	S.war.paid = S.war.paid + 1
	S.war.threat = clamp(S.war.threat + 8, 0, 100)
	S.war.raid = nil
	return true, "You pay " .. cost .. " crowns. The raiders ride off laughing - and they'll remember the way."
end

-- take the fight to them
function M.counter_raid_ready()
	if S.war.raid then return false, "A raid is already coming - deal with it first." end
	if M.standing() < 6 then return false, "You need at least 60 standing troops." end
	if S.prov.decrees <= 0 then return false, "No decrees left this season." end
	return true
end
function M.counter_raid()
	local ok, why = M.counter_raid_ready()
	if not ok then return false, why end
	S.prov.decrees = S.prov.decrees - 1
	S.war.raid = { size = math.floor(6 + S.war.threat * 0.3), target = "village", plan = "field", camp = true, bias_lo = 0.5, bias_hi = 0.5, due = true }
	return true
end

------------------------------------------------------------------------------
-- Aelthir
------------------------------------------------------------------------------
function M.envoy()
	if S.prov.decrees <= 0 then return false, "No decrees left this season." end
	if S.prov.treasury < 40 then return false, "Gifts for the elven court cost 40 crowns." end
	S.prov.decrees = S.prov.decrees - 1
	S.prov.treasury = S.prov.treasury - 40
	local g = 7 + math.floor(f("inn") * 4)
	S.war.aelthir = clamp(S.war.aelthir + g, 0, 100)
	return true, "Your envoy returns from Aelthir with courteous words and a silver leaf brooch. (friendship +" .. g .. ")"
end
function M.treaty()
	if S.war.treaty then return false, "The treaty is already signed." end
	if S.war.aelthir < 50 then return false, "Aelthir needs friendship 50 before Queen Sylvaine will sign." end
	if S.prov.decrees <= 0 then return false, "No decrees left this season." end
	if PV.stage("bridge") < 2 then return false, "There must be a usable bridge to trade across." end
	S.prov.decrees = S.prov.decrees - 1
	S.war.treaty = true
	S.war.aelthir = clamp(S.war.aelthir + 10, 0, 100)
	return true, "Queen Sylvaine sets her seal beside yours. Elven trade will flow freely across the Silverrun, and her rangers will watch your border."
end

return M
