-- Act 3: The Realm. Pure Lua (no Defold calls), testable headlessly.
-- You are Duke of the Eastmarch, one of seven seals under the King. Six great houses, each with a
-- public demand, a private motive and a red line, watch what you do and take a stance: with you,
-- with the Crown, or neutral, always with their reasons. Three roads lead to power (the Queen's
-- regency, open war, marriage and the seals) and the neighbouring crowns will help, at a price.
local M = {}
local S, SIM, IN, PV, WAR

function M.bind(state, simmod, inmod, pvmod, warmod) S, SIM, IN, PV, WAR = state, simmod, inmod, pvmod, warmod end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function chance(p) return math.random() < p end
local function rnd(a, b) return a + math.random() * (b - a) end
local function irnd(a, b) return math.random(a, b) end
local function pick(t) return t[math.random(#t)] end
local function log(t, k) if SIM then SIM.log(t, k) end end

------------------------------------------------------------------------------
-- the six great houses (owner's design + the ChatGPT agenda table)
------------------------------------------------------------------------------
M.ORDER = { "greenvale", "stonewatch", "goldhaven", "silverwood", "greymere", "southreach" }
M.HOUSES = {
	greenvale = { name = "Greenvale", family = "Fairholm", ruler = "p90", arch = "saint", troops = 900, forts = 1, banner = "hb_greenvale",
		demand = "Peace and justice for the common folk.",
		motive = "Wants his daughters married well and far from any war.",
		redline = "An unjust war. He joins only a defensive or rightful one; he will condemn you openly and still feed your people.",
		brings = "Grain and field hospitals",
		fulfil = { label = "Fund the Greenvale almshouses (300 crowns)", cost = 300, text = "Bread and beds for the poor of Greenvale, in your name." },
		pledge = "Grain for your armies and his public blessing, if your cause is just." },
	stonewatch = { name = "Stonewatch", family = "Ironhelm", ruler = "p91", arch = "warmonger", troops = 2400, forts = 3, banner = "hb_stonewatch",
		demand = "\"The Crown has grown weak.\" A strong hand on the realm.",
		motive = "Wants a military command, and to settle an old feud with Greymere.",
		redline = "Backing down from a fight you promised him.",
		brings = "Veteran infantry and mountain forts",
		fulfil = { label = "Name Brannoc your war-captain (and arm his men: 250)", cost = 250, text = "Brannoc rides at the head of your levies. He will not forget it." },
		pledge = "Two thousand veterans, if you will fight, and the Marshal's baton when you win." },
	goldhaven = { name = "Goldhaven", family = "Marlowe", ruler = "p92", arch = "merchant", troops = 1200, forts = 2, banner = "hb_goldhaven",
		demand = "Open sea lanes and low tolls.",
		motive = "Deep in debt to the bankers of Varrow.",
		redline = "Breaking a trade guarantee.",
		brings = "Ships, loans and supply by sea",
		fulfil = { label = "Guarantee Goldhaven's trade: low tolls for two years", cost = 0, toll = true, text = "Your seal on a charter of free passage. The merchants of Goldhaven drink to you." },
		pledge = "Her fleet, a loan of 1500 crowns and grain by sea - if your tolls stay low." },
	silverwood = { name = "Silverwood", family = "Silvane", ruler = "p93", arch = "romantic", troops = 800, forts = 1, banner = "hb_silverwood",
		demand = "Respect for the elven treaty.",
		motive = "Lonely. Easily won by a suitor who truly courts her.",
		redline = "Threatening Aelthir, even if she loves you.",
		brings = "Scouts and the elven border",
		fulfil = { label = "Swear to the elven treaty before Aelthir's envoy", cost = 0, aelthir = true, text = "You renew the old oath at the river. Silverwood sings of it." },
		pledge = "Her scouts and the elven border - and perhaps her heart." },
	greymere = { name = "Greymere", family = "Valemont", ruler = "p94", arch = "royalist", troops = 1600, forts = 3, banner = "hb_greymere",
		demand = "Lawful succession, above all.",
		motive = "His family's honour: royal blood runs in House Valemont.",
		redline = "A crown taken outside the law.",
		brings = "Heavy cavalry and influence at court",
		fulfil = { label = "Swear fealty to the lawful line at court", cost = 0, oath = true, text = "On your knees before the seals, you swear to the lawful line. Greymere approves; the ambitious sneer." },
		pledge = "His knights and his seal - only for a lawful claim." },
	southreach = { name = "Southreach", family = "Sunmere", ruler = "p95", arch = "pragmatist", troops = 1400, forts = 2, banner = "hb_southreach",
		demand = "Keep the desert roads open.",
		motive = "Wants the Amber Reach caravan monopoly.",
		redline = "Being dragged into a war with no guarantee for the roads.",
		brings = "Caravan gold, horses and the desert routes",
		fulfil = { label = "Fund patrols on the desert roads (250 crowns)", cost = 250, text = "Your riders on the caravan roads. Hamar counts the saved cargo and smiles." },
		pledge = "Horses, caravan gold and the southern road - with a written guarantee." },
}
-- how each archetype feels about what you do (tags on your deeds)
local TASTE = {
	saint = { peace = 3, justice = 3, charity = 3, cruel = -4, war = -2, unjust = -5, tax = -2, loyal = 1, plot = -3, faith = 2 },
	warmonger = { war = 3, bold = 3, strength = 2, peace = -2, coward = -5, treaty = -1, loyal = 0, plot = 1 },
	merchant = { trade = 3, roads = 2, gold = 2, toll_low = 3, toll_high = -3, war = -1, blockade = -5, loyal = 0 },
	romantic = { courtship = 3, elves = 3, art = 2, cruel = -2, aelthir_threat = -6, peace = 1 },
	royalist = { loyal = 3, law = 3, plot = -4, usurp = -6, bold = -1, justice = 1, war = -1 },
	pragmatist = { roads = 3, trade = 2, guarantee = 3, war = -1, reckless = -3, gold = 1 },
}

-- the neighbouring crowns
M.FOREIGN_ORDER = { "varrow", "amber", "saltcoast", "aelthir" }
M.FOREIGN = {
	varrow = { name = "Varrow", ruler = "p110", princess = "p111", banner = "hb_varrow", trait = "bankers",
		offers = { { id = "loan", label = "A loan from the Wolf Bank", text = "Varrow lends 2000 crowns. Repay 3000 within eight seasons, or cede the northern toll to Varrow forever." },
			{ id = "merc", label = "Northern mercenaries", text = "1000 Varrowmen fight for you. 500 crowns a season while they serve." } } },
	amber = { name = "The Amber Reach", ruler = "p112", princess = "p113", banner = "hb_amber", trait = "caravans",
		offers = { { id = "horses", label = "Desert horses", text = "800 desert riders join you. In return: the Amber Reach caravans pass your tolls free for four years." },
			{ id = "gold", label = "Caravan gold", text = "1200 crowns now. In return: Southreach's caravan rights pass to the Sultana - Duke Hamar will be furious." } } },
	saltcoast = { name = "The Saltcoast", ruler = "p114", princess = "p115", banner = "hb_saltcoast", trait = "ships",
		offers = { { id = "fleet", label = "The Saltcoast fleet", text = "Calla's ships blockade the Crown's harbours (the royal army loses 15% a season to hunger). In return: a third of Goldhaven's sea trade for five years. Goldhaven will never forgive it." },
			{ id = "grain", label = "Grain by sea", text = "Your armies are fed by sea: no supply losses for three seasons. In return: 600 crowns." } } },
	aelthir = { name = "Aelthir", ruler = nil, banner = "hb_aelthir", trait = "elves",
		offers = { { id = "rangers", label = "Elven rangers", text = "500 elven rangers, the finest archers alive. In return: an oath that no human soldier will ever cross the river - and Silverwood will hold you to it." } } },
}

------------------------------------------------------------------------------
-- state
------------------------------------------------------------------------------
function M.R() return S.realm end
function M.active() return S and S.realm ~= nil end

local function npc_by_p(p)
	for _, n in ipairs(S.npcs) do if n.p == p then return n end end
end
M.npc_by_p = npc_by_p
function M.ruler(id) return npc_by_p(M.HOUSES[id].ruler) end
function M.house(id) return S.realm.houses[id] end

local function add_reason(h, text, v)
	table.insert(h.reasons, 1, { t = text, v = v, s = S.week })
	while #h.reasons > 8 do table.remove(h.reasons) end
end

-- opinion of you (-100..100), with the reason recorded for the bottom sheet
function M.opinion(id, v, why)
	local h = S.realm.houses[id]
	if not h or v == 0 then return end
	h.opinion = clamp(h.opinion + v, -100, 100)
	if why then add_reason(h, why, v) end
end
function M.loyalty(id, v)
	local h = S.realm.houses[id]
	h.loyalty = clamp(h.loyalty + v, 0, 100)
end

-- something you did, as each house sees it
function M.deed(tags, why, only)
	for _, id in ipairs(M.ORDER) do
		if not only or only[id] then
			local t = TASTE[M.HOUSES[id].arch]
			local v = 0
			for tag, w in pairs(tags) do v = v + (t[tag] or 0) * w end
			if v ~= 0 then M.opinion(id, v, why) end
		end
	end
end

-- with you, with the Crown, or neutral - and why
function M.stance(id)
	local h = S.realm.houses[id]
	local R = S.realm
	if R.reign then
		if h.rebel then return "crown", "In open rebellion" end
		return (h.opinion >= 20 and "ally") or (h.opinion <= -30 and "crown") or "neutral"
	end
	if h.war_side then return h.war_side end
	local score = h.opinion - h.loyalty * 0.55 + (h.pledged and 30 or 0) + (h.wed and 25 or 0)
	if h.redline then score = score - 60 end
	if score >= 18 and h.opinion >= 30 then return "ally" end
	if h.loyalty >= 55 and h.opinion < 45 then return "crown" end
	if score <= -25 then return "crown" end
	return "neutral"
end
M.STANCE_NAME = { ally = "With you", crown = "With the Crown", neutral = "Neutral" }

function M.top_reasons(id, n)
	local h = S.realm.houses[id]
	local out = {}
	for _, r in ipairs(h.reasons) do
		if #out >= (n or 3) then break end
		table.insert(out, r)
	end
	return out
end

function M.actions_left()
	if not S.realm then return 0 end
	return S.realm.actions_left or 0
end
local function spend_action()
	S.realm.actions_left = math.max(0, (S.realm.actions_left or 0) - 1)
end

-- the treasury you spend from: the Eastmarch's, or the Crown's once you rule
function M.purse()
	local R = S.realm
	if R and R.reign then return R.reign.treasury end
	return S.prov and S.prov.treasury or S.coin
end
function M.pay(v)
	local R = S.realm
	if R and R.reign then R.reign.treasury = R.reign.treasury - v return end
	if S.prov then S.prov.treasury = S.prov.treasury - v else S.coin = S.coin - v end
end
function M.can_pay(v) return M.purse() >= v end

------------------------------------------------------------------------------
-- Act 3 begins: the charter
------------------------------------------------------------------------------
function M.charter_due()
	return S.act == 2 and S.prov and not S.realm and PV.progress() >= 0.999
end

function M.init()
	S.act = 3
	S.realm = {
		season = 0, actions_left = 3, houses = {}, foreign = {}, spies = {}, debts = {}, aid = {},
		plot = { stage = 0 }, chancellor = false, reign = nil, war = nil, troops_away = 0,
		events = {}, endings = {}, king_health = 100, seals = {}, concubines = 0,
	}
	local R = S.realm
	-- a steward takes the Eastmarch off your hands from the day of the charter
	if S.prov and not S.prov.steward then S.prov.steward = { since = S.week } end
	if S.prov then S.prov.crisis = nil end
	if S.war then S.war.raid = nil; S.war.threat = 0 end
	S.pending_battle = nil
	local LOYAL = { greenvale = 55, stonewatch = 35, goldhaven = 45, silverwood = 45, greymere = 80, southreach = 50 }
	for _, id in ipairs(M.ORDER) do
		local H = M.HOUSES[id]
		R.houses[id] = { id = id, opinion = irnd(-5, 10), loyalty = LOYAL[id], troops = H.troops, forts = H.forts,
			reasons = {}, motive_known = false, redline = false, demand_met = false, pledged = false, wed = nil,
			favour = 0, spy = 0, secret = nil, visit_season = -9 }
	end
	for _, id in ipairs(M.FOREIGN_ORDER) do
		R.foreign[id] = { rel = (id == "aelthir") and clamp(math.floor((S.war and S.war.aelthir or 30) / 2), -20, 60) or irnd(-5, 15) }
	end
	-- the court moves home to Highcrown; you are given a townhouse there
	for _, n in ipairs(S.npcs) do
		if n.court and not n.moved_by_player then n.city = "capital" end
		if n.status == "spouse" and n.court then n.city = "east" end
	end
	-- whoever married into the great houses already counts
	for _, id in ipairs(M.ORDER) do
		for _, n in ipairs(S.npcs) do
			if n.duchy == id and n.status == "spouse" then R.houses[id].wed = n.id end
		end
	end
	log("The King grants the Eastmarch its charter. You are Duke of the Eastmarch.", "level")
	return R
end

-- the troop request at the ceremony: agree, negotiate or refuse
function M.charter_choice(choice)
	if not S.realm then return "", "info" end
	local R = S.realm
	R.charter = choice
	local king = IN.by_role("king")
	if choice == "agree" then
		R.troops_away = 2
		M.deed({ loyal = 2, war = 1 }, "Sent your army north for the King")
		M.opinion("stonewatch", -6, "Called the King's dog")
		if king then king.affection = clamp((king.affection or 0) + 15, -100, 100) end
		SIM.add_favour(15)
		return "\"Then the Eastmarch rides with the Crown.\" The hall applauds. Half your field army marches north for two seasons.\n\nThe royalists approve. Brannoc of Stonewatch is heard to call you the King's dog.", "good"
	elseif choice == "negotiate" then
		R.troops_away = 2
		if S.prov then S.prov.treasury = S.prov.treasury - 150 end
		M.deed({ gold = 1, guarantee = 1, trade = 1 }, "Paid silver instead of blood")
		SIM.add_favour(5)
		return "You offer a third of your men and 150 crowns for the rest. The King accepts, coolly.\n\nThe merchant and the pragmatist nod. The royalists think you mean-spirited.", "info"
	else
		M.deed({ bold = 2, loyal = -2 }, "Refused the King's call")
		M.opinion("greymere", -10, "Refused the King to his face")
		if king then king.affection = clamp((king.affection or 0) - 20, -100, 100) end
		SIM.add_favour(-20)
		return "\"The Eastmarch has bled enough for the Crown.\" A silence falls. The King's smile does not reach his eyes.\n\nBrannoc of Stonewatch laughs out loud. Hamar of Southreach watches you with new interest.", "bad"
	end
end

------------------------------------------------------------------------------
-- realm actions (3 a season)
------------------------------------------------------------------------------
M.ENVOY_COST = 120
function M.envoy(id)
	if not S.realm then return "", "info" end
	if not M.can_pay(M.ENVOY_COST) then return "Your treasury can't bear the cost of an embassy.", "bad" end
	M.pay(M.ENVOY_COST); spend_action()
	local H = M.HOUSES[id]
	local gain = irnd(6, 12)
	-- the right gift for the right house
	local fits = { saint = "a gift to their almshouse", warmonger = "a fine war-horse", merchant = "a ship's charter", romantic = "a book of elven verse",
		royalist = "a copy of the royal genealogy, beautifully bound", pragmatist = "a map of new wells on the desert road" }
	gain = gain + 4
	M.opinion(id, gain, "Your envoy brought " .. fits[H.arch])
	return "Your envoy rides for " .. H.name .. " with " .. fits[H.arch] .. ". (" .. H.name .. " opinion +" .. gain .. ")", "good"
end

function M.fulfil(id)
	if not S.realm then return "", "info" end
	local H, h = M.HOUSES[id], S.realm.houses[id]
	local f = H.fulfil
	if h.demand_met then return "You have already met " .. H.name .. "'s demand.", "info" end
	if f.cost > 0 and not M.can_pay(f.cost) then return "You need " .. f.cost .. " crowns.", "bad" end
	if f.cost > 0 then M.pay(f.cost) end
	spend_action()
	h.demand_met = true
	M.opinion(id, 22, "You met their demand")
	if f.toll and S.prov then S.prov.toll = 1; S.realm.toll_guarantee = S.week + 104 end
	if f.aelthir then S.realm.foreign.aelthir.rel = clamp(S.realm.foreign.aelthir.rel + 15, -100, 100); S.realm.elf_oath = true end
	if f.oath then M.opinion("stonewatch", -8, "Swore fealty like a lapdog"); SIM.add_favour(10); S.realm.oath = true end
	if id == "stonewatch" then S.realm.brannoc_captain = true end
	return f.text .. " (" .. H.name .. " opinion +22)", "good"
end

-- your spymaster: someone clever who trusts you (or Madam Sable, for coin)
function M.spymaster()
	local R = S.realm
	if R.spymaster then
		local n = S.npcs[R.spymaster]
		if n and n.alive then return n end
		R.spymaster = nil
	end
end
function M.spymaster_candidates()
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and n.met and SIM.is_adult(n) and not n.royal and (n.role == "poisoner" or ((n.p == "p64" or n.p == "p78" or n.p == "p61" or n.p == "p52" or n.p == "p116")
			and n.affection >= 25) or (n.affection >= 55 and (n.prof:find("Ranger") or n.prof:find("Bard") or n.prof:find("Lady%-in%-waiting")))) then
			table.insert(out, n)
		end
	end
	return out
end
function M.hire_spymaster(n)
	if not S.realm then return "", "info" end
	local fee = n.role == "poisoner" and 300 or 0
	if fee > 0 and not M.can_pay(fee) then return "Madam Sable wants 300 crowns before she listens to a word.", "bad" end
	if fee > 0 then M.pay(fee) end
	S.realm.spymaster = n.id
	return n.first .. " will run your eyes and ears." .. (fee > 0 and " (300 crowns)" or ""), "good"
end

M.SPY_COST = 80
function M.spy(id)
	if not S.realm then return "", "info" end
	local sm = M.spymaster()
	if not sm then return "You need a spymaster first.", "bad" end
	if not M.can_pay(M.SPY_COST) then return "Spies cost coin: " .. M.SPY_COST .. " crowns.", "bad" end
	M.pay(M.SPY_COST); spend_action()
	local H, h = M.HOUSES[id], S.realm.houses[id]
	h.spy = h.spy + 1
	local skill = SIM.eff("cun") * 0.03 + (sm.role == "poisoner" and 0.15 or 0) + 0.45
	if not chance(skill) and chance(0.5) then
		M.opinion(id, -12, "Caught your spy in their household")
		return sm.first .. "'s agent was caught in the household of " .. H.name .. ". They know who sent him. (" .. H.name .. " opinion -12)", "bad"
	end
	local lines = {}
	if not h.motive_known then
		h.motive_known = true
		table.insert(lines, "Their real motive: " .. H.motive)
	end
	if not h.redline_known then
		h.redline_known = true
		table.insert(lines, "What they will never forgive: " .. H.redline)
	end
	table.insert(lines, "Their troops: about " .. h.troops .. " men; fortresses " .. ({ "weak", "strong", "mighty" })[h.forts] .. ".")
	if not h.secret and h.spy >= 2 then
		h.secret = pick({ "a bastard son hidden in a convent", "letters to the King of Varrow", "embezzled crown taxes", "a lover in the Queen's household", "a murdered rival, years ago" })
		table.insert(lines, "And a secret worth a great deal: " .. h.secret .. ".")
	end
	-- a plot against you?
	local R = S.realm
	if R.counterplot == id then
		R.counterplot = nil
		table.insert(lines, "Worse: they were plotting against you. Your agents have broken it up.")
	end
	return sm.first .. " reports on " .. H.name .. ":\n\n- " .. table.concat(lines, "\n- "), "info"
end

-- use a secret: blackmail is fast and makes an enemy
function M.blackmail(id)
	if not S.realm then return "", "info" end
	local H, h = M.HOUSES[id], S.realm.houses[id]
	if not h.secret then return "You hold nothing over them.", "bad" end
	spend_action()
	h.pledged = true
	h.loyalty = clamp(h.loyalty - 25, 0, 100)
	M.opinion(id, -25, "Blackmailed with " .. h.secret)
	h.secret = nil
	return "A quiet letter mentions " .. H.name .. "'s little secret. Their seal is yours - and so is their hatred.", "bad"
end

-- a secret pledge to your cause
function M.pledge_needs(id)
	local h = S.realm.houses[id]
	local needs = {}
	if h.opinion < 40 then table.insert(needs, "opinion 40 (now " .. h.opinion .. ")") end
	if not h.demand_met and not h.wed then table.insert(needs, "meet their demand, or marry into the house") end
	if h.redline then table.insert(needs, "they will never forgive you") end
	return needs
end
function M.pledge(id)
	if not S.realm then return "", "info" end
	local needs = M.pledge_needs(id)
	if #needs > 0 then return "Not yet. " .. M.HOUSES[id].name .. " wants: " .. table.concat(needs, ", ") .. ".", "bad" end
	spend_action()
	S.realm.houses[id].pledged = true
	M.loyalty(id, -15)
	return M.HOUSES[id].name .. " pledges in secret: " .. M.HOUSES[id].pledge, "good"
end

-- invite a house to Highcrown this season
function M.invite(id)
	if not S.realm then return "", "info" end
	if not M.can_pay(60) then return "A proper welcome costs 60 crowns.", "bad" end
	local h = S.realm.houses[id]
	if h.opinion < -20 then return M.HOUSES[id].name .. " sends polite regrets.", "bad" end
	M.pay(60); spend_action()
	M.send_visit(id)
	M.opinion(id, 4, "You invited them to the capital")
	return "The household of " .. M.HOUSES[id].name .. " will be in Highcrown this season.", "good"
end
-- the family travels to the capital for the season (the duke, his spouse and his kin)
function M.send_visit(id, weeks)
	local until_w = S.week + (weeks or 12)
	for _, n in ipairs(S.npcs) do
		if n.alive and n.duchy == id and SIM.is_adult(n) and n.status ~= "spouse" and not n.concubine and n.city == id then
			n.visit_city = "capital"; n.visit_until = math.max(until_w, (n.visit_city == "capital" and n.visit_until) or 0)
		end
	end
	S.realm.houses[id].visit_season = S.week
end
-- 1.4.1: a foreign court sends its princess (and sometimes its queen) to Highcrown
function M.send_foreign_visit(fid, weeks, with_ruler)
	local until_w = S.week + (weeks or 12)
	local sent = false
	for _, n in ipairs(S.npcs) do
		if n.alive and n.foreign == fid and n.city == fid and n.status ~= "spouse" and not n.concubine and not n.moved_by_player
			and (n.role ~= "foreign_ruler" or with_ruler) then
			n.visit_city = "capital"; n.visit_until = math.max(until_w, n.visit_until or 0)
			sent = true
		end
	end
	return sent
end
-- 1.4.1: the elven royals keep to Aelthir once the realm opens. About one season a year an embassy - a
-- princess or two, now and then the Queen herself - spends the season in Highcrown. A King can ride to
-- Aelthir whenever he likes (it is on the travel list once you reign).
local ELF_SCHED = {
	elf_queen = { "castle", "castle", "market", "castle", "castle" },
	elf_princess = { "market", "castle", "tavern", "castle", "castle" },
}
local EMBASSY_SCHED = {
	elf_queen = { "castle", "castle", "gardens", "castle", "castle" },
	elf_princess = { "gardens", "market", "castle", "theatre", "castle" },
}
local function elf_royals()
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and n.group == "aelthir" and ELF_SCHED[n.role or ""] and n.status ~= "spouse" and not n.concubine and not n.moved_by_player then
			table.insert(out, n)
		end
	end
	return out
end
function M.elves_in_capital()
	for _, n in ipairs(elf_royals()) do
		if n.visit_city == "capital" and n.visit_until and S.week <= n.visit_until then return true end
	end
	return false
end
function M.aelthir_tick(lines)
	if (S.act or 1) < 3 or not S.realm then return end
	local R = S.realm
	local elves = elf_royals()
	for _, n in ipairs(elves) do
		if n.city ~= "aelthir" then n.city = "aelthir" end
		n.sched = ELF_SCHED[n.role]
	end
	if #elves == 0 then return end
	local f = R.foreign.aelthir
	local p = 0.25
	if f.rel >= 40 then p = 0.35 elseif f.rel < 0 then p = 0.12 end
	if f.rel < -30 then p = 0 end
	if R.elf_last and S.week - R.elf_last <= 13 then p = 0 end   -- never two seasons running
	if math.random() >= p then return end
	R.elf_last = S.week
	local queen, princesses = nil, {}
	for _, n in ipairs(elves) do if n.role == "elf_queen" then queen = n else table.insert(princesses, n) end end
	local come = {}
	if queen and math.random() < 0.34 then table.insert(come, queen) end
	for i = #princesses, 2, -1 do local j = math.random(i); princesses[i], princesses[j] = princesses[j], princesses[i] end
	local k = math.min(#princesses, math.random() < 0.5 and 1 or 2)
	for i = 1, k do table.insert(come, princesses[i]) end
	if #come == 0 and queen then table.insert(come, queen) end
	local names = {}
	for _, n in ipairs(come) do
		-- this runs as the season ends: they are in Highcrown for the whole of the next one
		n.visit_city = "capital"; n.visit_until = S.week + 25
		n.sched = EMBASSY_SCHED[n.role]
		table.insert(names, (n.role == "elf_queen" and "Queen " or "Princess ") .. n.first)
	end
	if lines then
		table.insert(lines, { t = "An embassy from Aelthir comes to Highcrown for the season: " .. table.concat(names, " and ") .. ".", k = "love" })
	end
end

-- a royal feast, tourney or wedding in Highcrown: the duchies and the friendly kingdoms come for it.
-- Returns the names of the courts that came (for the event text).
function M.send_guests(weeks)
	if not S.realm then return {} end
	local came = {}
	for _, id in ipairs(M.ORDER) do
		local h = S.realm.houses[id]
		if not h.rebel and not h.seceded and not h.redline and h.opinion > -10 then
			if M.visiting(id) or h.opinion >= 10 or math.random() < 0.6 then
				M.send_visit(id, weeks)
				table.insert(came, M.HOUSES[id].name)
			end
		end
	end
	for _, fid in ipairs({ "varrow", "amber", "saltcoast" }) do
		local f = S.realm.foreign[fid]
		if f and f.rel >= 0 and (f.rel >= 20 or math.random() < 0.5) then
			if M.send_foreign_visit(fid, weeks, f.rel >= 40 or math.random() < 0.3) then table.insert(came, M.FOREIGN[fid].name) end
		end
	end
	return came
end
function M.visiting(id)
	local r = M.ruler(id)
	return r and r.visit_city == "capital" and r.visit_until and S.week <= r.visit_until
end

------------------------------------------------------------------------------
-- marriage: up to four wives, five concubines (1.3.1: four, and concubines from Act 2)
------------------------------------------------------------------------------
M.MAX_WIVES, M.MAX_CONCUBINES = 4, 5
function M.concubines()
	local out = {}
	for _, n in ipairs(S.npcs) do if n.alive and n.concubine then table.insert(out, n) end end
	return out
end
-- the old King is dead (or you sit on his throne): his widow and daughters answer to no one but themselves
function M.old_king_gone()
	if S.realm and S.realm.reign then return true end
	local k = IN.by_role("king")
	return not k or not k.alive
end
-- whose consent a woman of high birth needs to live under your roof, and whether she has it
function M.family_consent(n)
	-- before the realm opens (Act 2) there is no one to ask but the King
	if not S.realm and n.group ~= "royal" then return false, "Her family will not hear of it - not while you are only a governor" end
	if n.duchy then
		local h = S.realm.houses[n.duchy]
		if h.redline then return false, M.HOUSES[n.duchy].name .. " will never consent" end
		if h.opinion < 20 then return false, M.HOUSES[n.duchy].name .. " must consent (opinion 20, now " .. h.opinion .. ")" end
		return true
	end
	if n.foreign or n.group == "aelthir" then
		local fid = n.foreign or "aelthir"
		local f = S.realm.foreign[fid]
		if f.rel < 35 then return false, M.FOREIGN[fid].name .. " must consent (relations 35, now " .. f.rel .. ")" end
		return true
	end
	if n.group == "royal" then
		if not M.old_king_gone() then return false, "Not while the King lives" end
		return true
	end
	return true
end
function M.can_concubine(n)
	if (S.act or 1) < 2 or n.status ~= "lover" or n.concubine then return false, nil end
	-- a reigning duke or a foreign queen keeps her own court
	if n.role == "duke" or n.role == "foreign_ruler" or n.role == "elf_queen" or n.role == "king" then return false, "She rules in her own right" end
	if #M.concubines() >= M.MAX_CONCUBINES then return false, "You keep five already" end
	if n.partner and n.married then
		local o = S.npcs[n.partner]
		if o and o.alive then return false, "She is married" end
	end
	local high = n.duchy or n.foreign or n.group == "aelthir" or n.group == "royal"
	local need = high and 75 or ((n.rank or 1) <= 2 and 60 or 70)
	if n.affection < need then return false, "Needs affection " .. need .. "+" .. (high and " (she is high-born)" or "") end
	if high then
		local ok, why = M.family_consent(n)
		if not ok then return false, why end
	end
	return true
end
function M.take_concubine(n)
	if (S.act or 1) < 2 then return "", "info" end
	local ok, why = M.can_concubine(n)
	if not ok then return why or "No.", "bad" end
	n.concubine = true
	n.city = SIM.seat(); n.moved_by_player = true
	if n.partner then local o = S.npcs[n.partner]; if o then o.partner = nil; o.grudge = true end; n.partner = nil end
	n.married = false
	local noble = (n.rank or 1) > 2
	if noble then n.discontent = 0 end
	-- her family consented; they still expect her to be honoured
	if n.duchy then M.opinion(n.duchy, 4, n.first .. " lives in the royal household") end
	if n.foreign or n.group == "aelthir" then local f = S.realm.foreign[n.foreign or "aelthir"]; f.rel = clamp(f.rel + 5, -100, 100) end
	SIM.log(n.first .. " joins your household as your concubine.", "love")
	return n.first .. " comes to live under your roof." .. (noble and "\n\nShe came because she loves you, and her family gave its blessing. She will still want to be a wife one day." or ""), "love"
end

-- marrying into a great house: the house must agree, and it brings terms
function M.match_needs(n)
	local id = n.duchy
	local needs = {}
	if #SIM.spouses() >= M.MAX_WIVES then table.insert(needs, "you already have four wives") return needs end
	if n.affection < 55 then table.insert(needs, n.first .. "'s affection 55 (now " .. math.floor(n.affection) .. ")") end
	if id then
		local h = S.realm.houses[id]
		if h.opinion < 15 then table.insert(needs, M.HOUSES[id].name .. " opinion 15 (now " .. h.opinion .. ")") end
		if h.redline then table.insert(needs, M.HOUSES[id].name .. " will never forgive you") end
	end
	if n.foreign or n.role == "elf_princess" then
		local fid = n.foreign or "aelthir"
		local f = S.realm.foreign[fid]
		if f.rel < 25 then table.insert(needs, M.FOREIGN[fid].name .. " relations 25 (now " .. f.rel .. ")") end
	end
	return needs
end
function M.match(n)
	if not S.realm then return "", "info" end
	local needs = M.match_needs(n)
	if #needs > 0 then return "The match cannot be made yet: " .. table.concat(needs, "; ") .. ".", "bad" end
	spend_action()
	n.status = "spouse"; n.married = true
	if S.realm.reign then n.wed_reign = true end
	if n.partner then local o = S.npcs[n.partner]; if o then o.partner = nil; o.married = false; o.grudge = true end; n.partner = nil end
	n.city = SIM.seat(); n.moved_by_player = true
	local terms
	if n.duchy then
		local h = S.realm.houses[n.duchy]
		h.wed = n.id
		M.opinion(n.duchy, 30, "Married into the house")
		h.pledged = true
		terms = M.HOUSES[n.duchy].name .. " pledges its seal and " .. math.floor(h.troops / 2) .. " men to your house."
		if n.royal_blood then S.realm.claim = (S.realm.claim or 0) + 1; terms = terms .. " Her royal blood gives your children a claim to the throne." end
		-- the others notice
		M.deed({ courtship = 1 }, "Your marriage to " .. n.first)
	elseif n.foreign or n.role == "elf_princess" then
		local fid = n.foreign or "aelthir"
		local f = S.realm.foreign[fid]
		f.rel = clamp(f.rel + 40, -100, 100); f.wed = n.id
		if fid == "aelthir" and S.war then S.war.aelthir = math.min(100, (S.war.aelthir or 0) + 15) end
		terms = M.FOREIGN[fid].name .. " is now your ally: their aid comes at half the price."
	end
	SIM.gain_renown(10)
	SIM.log("You married " .. SIM.full_name(n) .. ".", "love")
	return "The match is made. You marry " .. n.first .. " in the cathedral of Highcrown before half the realm.\n\n" .. (terms or ""), "love", "ev3_betrothal"
end

-- asking a lover to come and live in another city: she may refuse
function M.move_chance(n, city)
	if n.keeper then return 1 end
	if n.royal or n.role == "duke" or n.role == "foreign_ruler" or n.role == "foreign_princess" or n.role == "elf_queen" or n.role == "elf_princess" or n.duchy then
		if n.status ~= "spouse" and not n.concubine then return 0 end
	end
	if n.status == "spouse" or n.concubine then return 0.92 end
	local p = 0.15 + (n.affection - 40) / 80
	if n.partner then p = p - 0.35 end
	if n.role == "innkeeper" or n.role == "priestess" or n.role == "captain" or n.role == "guildmaster" or n.role == "steward" or n.role == "ruler" or n.role == "guard_captain" then p = p - 0.3 end
	if n.temperament == "warm" or n.temperament == "cheerful" then p = p + 0.08 end
	if n.temperament == "proud" or n.temperament == "stern" then p = p - 0.08 end
	return clamp(p, 0, 0.95)
end
function M.ask_move(n, city)
	if n.asked_move == S.week then return n.first .. " already gave you her answer this season.", "info" end
	n.asked_move = S.week
	local p = M.move_chance(n, city)
	if p <= 0 then return n.first .. " cannot leave: her place is here, and everyone knows it.", "bad" end
	if chance(p) then
		n.city = city; n.moved_by_player = true
		n.visit_city, n.visit_until = nil, nil
		SIM.add_affection(n, 5)
		return n.first .. " packs a single chest and comes with you to " .. SIM.city_name(city) .. ".", "love"
	end
	SIM.add_affection(n, -3)
	return pick({ "\"My whole life is here. Don't ask me again - not yet.\"", "\"I love you. But I won't leave everything for a room in your house.\"", "\"Give me time.\"" }) ..
		"\n\n" .. n.first .. " stays. You can ask again next season.", "bad"
end

------------------------------------------------------------------------------
-- foreign crowns: relations and aid (terms always visible)
------------------------------------------------------------------------------
function M.foreign_envoy(fid)
	if not S.realm then return "", "info" end
	if not M.can_pay(150) then return "An embassy abroad costs 150 crowns.", "bad" end
	M.pay(150); spend_action()
	local f = S.realm.foreign[fid]
	local gain = irnd(8, 14)
	f.rel = clamp(f.rel + gain, -100, 100)
	return "Your embassy to " .. M.FOREIGN[fid].name .. " is well received. (Relations +" .. gain .. ")", "good"
end
function M.aid_ok(fid)
	local f = S.realm.foreign[fid]
	if fid == "aelthir" then return f.rel >= 30 end
	return f.rel >= 15
end
function M.take_aid(fid, oid)
	if not S.realm then return "", "info" end
	local R = S.realm
	local f = R.foreign[fid]
	if not M.aid_ok(fid) then return M.FOREIGN[fid].name .. " is not friendly enough to help.", "bad" end
	spend_action()
	f.aid = f.aid or {}
	f.aid[oid] = true
	local half = f.wed and 0.5 or 1
	if oid == "loan" then
		M.pay(-2000)
		table.insert(R.debts, { to = fid, amount = math.floor(3000 * half + 1000 * (1 - half)), due = S.week + 8 * 13, forfeit = "the northern toll" })
		return "2000 crowns arrive in Varrow's iron chests. The bond is sealed: repay within eight seasons.", "coin"
	elseif oid == "merc" then
		R.mercs = { men = 1000, cost = math.floor(500 * half), from = "varrow" }
		return "A thousand Varrowmen march south under your banner. They cost " .. R.mercs.cost .. " crowns a season.", "good"
	elseif oid == "horses" then
		R.allied_troops = (R.allied_troops or 0) + 800
		R.amber_toll_free = S.week + 4 * 52
		M.opinion("southreach", -6, "Let the Amber Reach caravans pass untaxed")
		return "Eight hundred desert riders join you. The Sultana's caravans will pass your tolls free for four years.", "good"
	elseif oid == "gold" then
		M.pay(-1200)
		M.opinion("southreach", -35, "Sold their caravan rights to the Sultana")
		S.realm.houses.southreach.redline = S.realm.houses.southreach.redline or (S.realm.houses.southreach.opinion < -40)
		return "1200 crowns in desert gold. Duke Hamar hears of the bargain before the camels are unloaded.", "coin"
	elseif oid == "fleet" then
		R.blockade = 4
		M.opinion("goldhaven", -45, "Sold Goldhaven's trade to the Saltcoast")
		S.realm.houses.goldhaven.redline = true
		return "The Saltcoast fleet sails. The Crown's harbours will go hungry - and Goldhaven will never forgive you.", "bad"
	elseif oid == "grain" then
		if not M.can_pay(math.floor(600 * half)) then return "You need " .. math.floor(600 * half) .. " crowns.", "bad" end
		M.pay(math.floor(600 * half))
		R.sea_supply = 3
		return "Saltcoast grain ships will feed your armies for three seasons.", "good"
	elseif oid == "rangers" then
		R.allied_troops = (R.allied_troops or 0) + 500
		R.elf_oath = true
		M.opinion("silverwood", 8, "Kept faith with Aelthir")
		return "Five hundred elven rangers cross the river. You have sworn no human army will ever cross it the other way.", "good"
	end
	return "", "info"
end

------------------------------------------------------------------------------
-- Route A: the Queen's regency (intrigue and murder)
------------------------------------------------------------------------------
-- the boy everyone believes is the King's
function M.queens_son()
	local t = IN.I()
	if t.heir_child then
		local c = S.npcs[t.heir_child]
		if c and c.alive then return c end
	end
	for _, id in ipairs(t.secret or {}) do
		local c = S.npcs[id]
		if c and c.alive and c.sex == "m" then return c end
	end
end
M.MEANS = {
	{ id = "poison", name = "Poison at a feast", needs = "An agent at court, or Madam Sable's skill", risk = 18, odds = 0.5, scene = "ev3_poison" },
	{ id = "hunt", name = "A hunting accident", needs = "A huntress or ranger who loves you", risk = 10, odds = 0.42, scene = "ev3_hunt" },
	{ id = "fever", name = "A slow fever", needs = "A healer or alchemist who loves you; takes two seasons", risk = 6, odds = 0.55, scene = "ev3_poison" },
}
M.MOMENTS = {
	{ id = "festival", name = "A great festival", text = "Crowds, wine, confusion. More chances, more witnesses.", odds = 0.1, risk = 6 },
	{ id = "visit", name = "A royal visit to your city", text = "Your ground, your servants. Suspicion falls on you if it fails.", odds = 0.08, risk = 10 },
	{ id = "quiet", name = "A quiet season at court", text = "Few eyes. Slow, careful, patient.", odds = 0, risk = 0 },
}
function M.agent_candidates(means)
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and n.met and SIM.is_adult(n) and n.role ~= "king" and n.role ~= "queen" then
			local ok = false
			local loves = n.affection >= 60 or n.status == "lover" or n.status == "spouse"
			if means == "poison" then ok = n.role == "poisoner" or (loves and (n.court or n.group == "court" or n.group == "royal")) end
			if means == "hunt" then ok = loves and (n.prof:find("Hunt") or n.prof:find("Ranger") or n.prof:find("captain") or n.prof:find("Captain")) end
			if means == "fever" then ok = loves and (n.prof:find("Healer") or n.prof:find("Alchemist") or n.prof:find("Herbalist") or n.prof:find("Priestess") or n.role == "poisoner") end
			if ok then table.insert(out, n) end
		end
	end
	return out
end
function M.plot_start(means, agent_id, moment)
	if not S.realm then return "", "info" end
	local P = S.realm.plot
	local agent = S.npcs[agent_id]
	if agent.role == "poisoner" and not M.can_pay(400) then return "Madam Sable's price is 400 crowns, in advance.", "bad" end
	if agent.role == "poisoner" then M.pay(400) end
	spend_action()
	P.stage = 1; P.means = means; P.agent = agent_id; P.moment = moment
	P.ready = S.week + (means == "fever" and 26 or 13)
	local m
	for _, x in ipairs(M.MEANS) do if x.id == means then m = x end end
	local mo
	for _, x in ipairs(M.MOMENTS) do if x.id == moment then mo = x end end
	IN.add_suspicion(math.floor((m.risk + mo.risk) / 3))
	return "It is done: " .. agent.first .. " will see to it. " .. m.name .. ", " .. mo.name:lower() .. ".\n\nIt will happen " .. (means == "fever" and "within two seasons" or "next season") ..
		". Every step raises the whispers. (Whispers at court +" .. math.floor((m.risk + mo.risk) / 3) .. ")", "bad"
end
function M.plot_odds()
	local P = S.realm.plot
	if P.stage == 0 then return 0 end
	local m, mo
	for _, x in ipairs(M.MEANS) do if x.id == P.means then m = x end end
	for _, x in ipairs(M.MOMENTS) do if x.id == P.moment then mo = x end end
	local agent = S.npcs[P.agent]
	local skill = (agent and agent.role == "poisoner") and 0.12 or 0
	return clamp(m.odds + mo.odds + skill + SIM.eff("cun") * 0.012, 0.1, 0.85)
end
function M.plot_abort()
	if not S.realm then return "", "info" end
	S.realm.plot = { stage = 0 }
	return "You burn the letters. The plot is over before it began.", "info"
end
-- at the season's turn: does it happen, and does anyone see?
local function plot_tick(lines)
	local R = S.realm
	local P = R.plot
	if P.stage ~= 1 or S.week < (P.ready or 0) then return end
	local odds = M.plot_odds()
	local m
	for _, x in ipairs(M.MEANS) do if x.id == P.means then m = x end end
	if chance(odds) then
		R.plot = { stage = 2, done = P.means }
		M.king_dies(P.means)
		IN.add_suspicion(irnd(4, 12))
	else
		R.plot = { stage = 0 }
		local agent = S.npcs[P.agent]
		if chance(0.5) then
			IN.add_suspicion(35)
			table.insert(R.events, { kind = "arrest", agent = P.agent })
			table.insert(lines, { t = "The plot failed - and " .. (agent and agent.first or "your agent") .. " was taken by the King's guard.", k = "bad" })
		else
			IN.add_suspicion(12)
			table.insert(lines, { t = "The plot failed. The King lives, and the court whispers.", k = "bad" })
		end
	end
end

-- the King is dead: by plot, by age, by war
function M.king_dies(cause)
	local R = S.realm
	local king = IN.by_role("king")
	if king then king.alive = false end
	R.king_dead = cause or "age"
	table.insert(R.events, { kind = "succession", cause = cause or "age" })
end

-- who claims the throne now
function M.claimants()
	local out = {}
	local son = M.queens_son()
	if son then table.insert(out, { id = "regency", name = son.first .. ", the Queen's son (the King's heir, as all believe)", npc = son.id }) end
	for _, n in ipairs(S.npcs) do
		if n.alive and n.role == "princess" then
			local wife = n.status == "spouse"
			table.insert(out, { id = "princess", name = "Princess " .. n.first .. (wife and " - your wife" or ""), npc = n.id, yours = wife })
			break
		end
	end
	return out
end

-- the seven seals (six houses and your own): how each would vote on a question
-- kind: regency | abdication | yours (a crown for you or your wife)
function M.seal_vote(kind)
	local R = S.realm
	local votes = { { id = "east", name = "The Eastmarch", yes = true } }
	local yes = 1
	for _, id in ipairs(M.ORDER) do
		local h = R.houses[id]
		local H = M.HOUSES[id]
		local st = M.stance(id)
		local v
		if kind == "regency" then
			-- the boy is lawful in everyone's eyes: the royalist backs him unless the truth is out
			if H.arch == "royalist" then v = not IN.I().discovered
			else v = st == "ally" or (st == "neutral" and h.opinion >= 15) end
		else
			v = st == "ally" or h.pledged or (h.wed ~= nil)
			if H.arch == "royalist" and kind == "abdication" and not (R.claim and R.claim > 0) then v = false end
			if h.redline then v = false end
		end
		if v then yes = yes + 1 end
		table.insert(votes, { id = id, name = H.name, yes = v })
	end
	return votes, yes
end

------------------------------------------------------------------------------
-- Route B: open war (the realm war)
------------------------------------------------------------------------------
-- regions of the realm (for armies): the six duchies, your march and the Crownlands
M.REGIONS = { "crownlands", "east", "greenvale", "stonewatch", "goldhaven", "silverwood", "greymere", "southreach" }
M.REGION_NAME = { crownlands = "The Crownlands", east = "The Eastmarch", greenvale = "Greenvale", stonewatch = "Stonewatch", goldhaven = "Goldhaven",
	silverwood = "Silverwood", greymere = "Greymere", southreach = "Southreach" }
M.ADJ = {
	crownlands = { "east", "greenvale", "stonewatch", "goldhaven", "silverwood", "greymere", "southreach" },
	east = { "crownlands", "stonewatch", "silverwood" },
	greenvale = { "crownlands", "goldhaven", "southreach" },
	stonewatch = { "crownlands", "east", "greymere" },
	goldhaven = { "crownlands", "greymere", "greenvale" },
	silverwood = { "crownlands", "east", "southreach" },
	greymere = { "crownlands", "stonewatch", "goldhaven" },
	southreach = { "crownlands", "greenvale", "silverwood" },
}
M.FORTS = { crownlands = 3, east = 2 }

-- your standing companies (by their fighting power), plus a levy of the march's peasants
function M.your_strength()
	local men = 0
	if WAR and S.war then men = WAR.strength("field") * 12 end
	men = men + math.floor((S.prov and S.prov.peasants or 0) * 0.22)
	if S.realm.troops_away > 0 then men = math.floor(men * 0.6) end
	return math.floor(men)
end

function M.can_declare()
	local R = S.realm
	if R.war or R.reign or R.king_dead then return false end
	return true
end

-- every house chooses: support you, support the Crown, or stay neutral
function M.declare()
	if not S.realm then return "", "info" end
	local R = S.realm
	spend_action()
	local W = { turn = 0, armies = {}, control = {}, sieges = {}, log = {}, held = 0, sides = {} }
	R.war = W
	for _, r in ipairs(M.REGIONS) do W.control[r] = "crown" end
	W.control.east = "you"
	local lines = {}
	for _, id in ipairs(M.ORDER) do
		local h = R.houses[id]
		local st = M.stance(id)
		local side
		if h.pledged or h.wed then side = "you"
		elseif st == "ally" then side = chance(0.75) and "you" or "neutral"
		elseif st == "crown" then side = "crown"
		else side = chance(0.25) and "crown" or "neutral" end
		-- red lines
		if id == "greenvale" and side == "you" and not (R.just_cause) then side = "neutral" end
		if id == "greymere" and side == "you" and not (R.claim and R.claim > 0) then side = "crown" end
		if id == "southreach" and side == "you" and not (h.demand_met or h.pledged) then side = "neutral" end
		h.war_side = side
		W.sides[id] = side
		W.control[id] = side == "you" and "you" or (side == "crown" and "crown" or "neutral")
		table.insert(lines, M.HOUSES[id].name .. ": " .. ({ you = "rides with you", crown = "stands with the Crown", neutral = "shuts its gates and waits" })[side])
		-- each house keeps a garrison at home and sends the rest to the field army of its side
		if side ~= "neutral" then
			table.insert(W.armies, { side = side, region = id, men = math.floor(h.troops * 0.4), name = M.HOUSES[id].name .. " garrison", house = id })
		end
	end
	local joined, crown_joined = 0, 0
	for _, id in ipairs(M.ORDER) do
		if W.sides[id] == "you" then joined = joined + math.floor(R.houses[id].troops * 0.6) end
		if W.sides[id] == "crown" then crown_joined = crown_joined + math.floor(R.houses[id].troops * 0.5) end
	end
	local yours = M.your_strength() + (R.allied_troops or 0) + (R.mercs and R.mercs.men or 0) + joined
	table.insert(W.armies, 1, { side = "you", region = "east", men = math.max(400, yours), name = "Your army", main = true, led = true })
	table.insert(W.armies, { side = "crown", region = "crownlands", men = 3200 + crown_joined, name = "The royal army (Marshal Gerrold)", royal = true })
	M.deed({ war = 2, bold = 1, usurp = 1, loyal = -2 }, "Declared war on the Crown")
	IN.I().suspicion = 0
	return "You raise your banner against the Crown.\n\n" .. table.concat(lines, "\n"), "bad", "ev3_muster"
end

function M.army(side, main)
	local W = S.realm.war
	for _, a in ipairs(W.armies) do
		if a.side == side and (not main or a.main or a.royal) and a.men > 0 then return a end
	end
end

-- move your main army one region; the Crown moves too
function M.war_orders(dest)
	local W = S.realm.war
	local a = M.army("you", true)
	if not a then return end
	if dest and dest ~= a.region then
		for _, r in ipairs(M.ADJ[a.region]) do if r == dest then a.region = dest end end
	end
end

-- odds of your army against another (shown before any battle)
function M.battle_odds(mine, theirs, tactic, foe_tactic)
	local q = mine.men / math.max(1, mine.men + theirs.men)
	local fort = (theirs.region and S.realm.war.control[theirs.region] == theirs.side) and (M.FORTS[theirs.region] or 1) * 0.04 or 0
	local edge = 0
	if tactic and foe_tactic then
		local beats = { charge = "flank", flank = "hold", hold = "charge", feint = "charge" }
		if beats[tactic] == foe_tactic then edge = 0.14 elseif beats[foe_tactic] == tactic then edge = -0.14 end
		if tactic == "feint" then edge = edge - 0.04 end
	end
	local lead = mine.led and (SIM.eff("str") + SIM.eff("cun")) * 0.006 or 0
	return clamp(q + edge + lead - fort, 0.05, 0.95)
end
M.TACTICS = {
	{ id = "charge", name = "Charge", text = "Break them before they form. Beats a flanking move." },
	{ id = "hold", name = "Hold the line", text = "Shields locked. Beats a charge." },
	{ id = "flank", name = "Flank", text = "Swing round their side. Beats a line that holds." },
	{ id = "feint", name = "Feigned retreat", text = "Draw a charge into a trap. Risky." },
}
-- the Marshal's habits: he likes to hold, and to charge when he outnumbers you
function M.foe_tactic(mine, theirs)
	if theirs.men > mine.men * 1.3 then return chance(0.6) and "charge" or "hold" end
	return chance(0.55) and "hold" or (chance(0.5) and "flank" or "charge")
end

function M.fight(mine, theirs, tactic, duel_won)
	local foe_t = M.foe_tactic(mine, theirs)
	local odds = M.battle_odds(mine, theirs, tactic, foe_t) + (duel_won and 0.1 or 0)
	local won = chance(odds)
	if won then S.realm.victories = (S.realm.victories or 0) + 1 end   -- 1.4: a victory worth an arch
	local loss_w = won and rnd(0.08, 0.18) or rnd(0.25, 0.4)
	local loss_l = won and rnd(0.3, 0.5) or rnd(0.1, 0.2)
	local m0, t0 = mine.men, theirs.men
	mine.men = math.floor(mine.men * (1 - loss_w))
	theirs.men = math.floor(theirs.men * (1 - loss_l))
	if not won then mine.men, theirs.men = math.floor(m0 * (1 - loss_w)), math.floor(t0 * (1 - loss_l)) end
	return won, foe_t, odds, m0 - mine.men, t0 - theirs.men
end

M.SIEGE = {
	{ id = "storm", name = "Storm the breach", card = "siege_1", text = "Today. Heavy losses, sure if you have the men." },
	{ id = "starve", name = "Starve them out", card = "siege_2", text = "Two seasons. Few losses; your supply must hold." },
	{ id = "mine", name = "Undermine the walls", card = "siege_3", text = "One season. Medium losses." },
	{ id = "terms", name = "Offer terms", card = "siege_4", text = "Works if they like you, or are hungry." },
}
function M.siege(region, tactic)
	if not S.realm then return "", "info" end
	local R = S.realm
	local W = R.war
	local a = M.army("you", true)
	local fort = M.FORTS[region] or (R.houses[region] and R.houses[region].forts) or 1
	local garrison = 300 * fort
	for _, b in ipairs(W.armies) do if b.side ~= "you" and b.region == region and not b.royal then garrison = garrison + math.floor(b.men * 0.5) end end
	local text, won
	if tactic == "storm" then
		won = chance(clamp(a.men / (garrison * 2.2), 0.1, 0.9))
		a.men = math.floor(a.men * (won and 0.82 or 0.7))
		text = won and "Your men pour through the breach. The walls are yours." or "The storm breaks on the walls. You fall back, bloodied."
	elseif tactic == "starve" then
		W.sieges[region] = { left = 2, tactic = "starve" }
		a.men = math.floor(a.men * 0.95)
		return "Your lines close round " .. M.REGION_NAME[region] .. ". In two seasons, hunger will open the gates.", "info", false
	elseif tactic == "mine" then
		W.sieges[region] = { left = 1, tactic = "mine" }
		a.men = math.floor(a.men * 0.9)
		return "Sappers dig by torchlight. Next season the wall comes down.", "info", false
	else
		local h = R.houses[region]
		local p = h and clamp(0.2 + h.opinion / 120, 0.05, 0.85) or 0.15
		if W.hunger and W.hunger[region] then p = p + 0.25 end
		won = chance(p)
		text = won and "The gates open. The garrison marches out with its banners, and its honour." or "An arrow answers your herald."
	end
	if won then
		W.control[region] = "you"
		for _, b in ipairs(W.armies) do if b.region == region and b.side ~= "you" and not b.royal then b.men = 0 end end
		if R.houses[region] then R.houses[region].war_side = "you"; M.opinion(region, -10, "Took their seat by force") end
	end
	return text, won and "good" or "bad", won
end

-- one season of war: sieges resolve, the Crown moves, supply bites
local function war_tick(lines)
	local R = S.realm
	local W = R.war
	if not W or W.over then return end
	W.turn = W.turn + 1
	local a = M.army("you", true)
	local royal = M.army("crown", true)
	-- sieges
	for region, sg in pairs(W.sieges) do
		sg.left = sg.left - 1
		if sg.left <= 0 then
			W.sieges[region] = nil
			if a and a.region == region then
				W.control[region] = "you"
				if R.houses[region] then R.houses[region].war_side = "you" end
				for _, b in ipairs(W.armies) do if b.region == region and b.side ~= "you" and not b.royal then b.men = 0 end end
				table.insert(lines, { t = M.REGION_NAME[region] .. " falls to your siege.", k = "good" })
			end
		end
	end
	-- supply: an army outside friendly land eats your grain; mercenaries eat your gold
	if a then
		local friendly = W.control[a.region] == "you"
		if not friendly then
			if (R.sea_supply or 0) > 0 then
				R.sea_supply = R.sea_supply - 1
			else
				local need = math.ceil(a.men / 200)
				if S.prov and S.prov.food >= need then
					S.prov.food = S.prov.food - need
					table.insert(lines, { t = "Your army in the field ate " .. need .. " grain.", k = "info" })
				else
					local lost = math.floor(a.men * 0.15)
					a.men = a.men - lost
					table.insert(lines, { t = "Hungry and far from home, " .. lost .. " of your men desert.", k = "bad" })
				end
			end
		end
		-- levies cost wages and harvest hands
		local wages = math.floor(a.men / 40)
		M.pay(wages)
		if S.prov then S.prov.levy_drain = math.min(0.35, a.men / 12000) end
		table.insert(lines, { t = "Wages for the army: -" .. wages .. " crowns.", k = "coin" })
	end
	if R.mercs then
		if M.can_pay(R.mercs.cost) then M.pay(R.mercs.cost) table.insert(lines, { t = "The Varrowmen are paid: -" .. R.mercs.cost .. " crowns.", k = "coin" })
		else R.mercs = nil; table.insert(lines, { t = "Unpaid, the Varrow mercenaries march home.", k = "bad" }) end
	end
	-- blockade starves the royal army
	if (R.blockade or 0) > 0 and royal then
		R.blockade = R.blockade - 1
		royal.men = math.floor(royal.men * 0.85)
		table.insert(lines, { t = "The Saltcoast blockade bites: the royal army goes hungry.", k = "good" })
	end
	-- the Crown's move: the Marshal hunts your army, or retakes what you hold
	if royal and a then
		if royal.region ~= a.region then
			local step
			for _, r in ipairs(M.ADJ[royal.region]) do if r == a.region then step = r end end
			if step and royal.men >= a.men * 0.8 then royal.region = step
			elseif royal.region ~= "crownlands" and W.control.crownlands == "you" then royal.region = "crownlands" end
		end
		if royal.region == a.region then
			table.insert(R.events, { kind = "battle", region = a.region })
		end
	end
	-- holding the capital
	if a and W.control.crownlands == "you" and a.region == "crownlands" and (not royal or royal.men < 400) then
		W.held = W.held + 1
		table.insert(lines, { t = "You hold Highcrown (" .. W.held .. "/2 seasons).", k = "good" })
		if W.held >= 2 then W.over = "won"; table.insert(R.events, { kind = "ending", id = "conqueror" }) end
	else
		W.held = 0
	end
	-- defeat
	if (not a or a.men < 150) and W.control.east ~= "you" then
		W.over = "lost"; table.insert(R.events, { kind = "ending", id = "lost_war" })
	elseif not a or a.men < 150 then
		W.over = "lost"; table.insert(R.events, { kind = "ending", id = "lost_war" })
	end
end

------------------------------------------------------------------------------
-- endings (Act 3). Most lead into your reign.
------------------------------------------------------------------------------
M.ENDINGS = {
	chancellor = { title = "The Power Behind the Throne", scene = "ev3_chancellor", reign = "chancellor" },
	conqueror = { title = "The Conqueror", scene = "ev3_triumph", reign = "conqueror" },
	lawful = { title = "The Lawful King", scene = "ev_coronation", reign = "lawful" },
	consort = { title = "The Queen's Consort", scene = "ev_coronation", reign = "consort" },
	executed = { title = "Executed for Treason", scene = "ev3_arrest", final = true },
	fled = { title = "Fled to Aelthir", scene = "ev3_exile", final = true },
	lost_war = { title = "The War is Lost", scene = "ev3_exile", final = true },
	revoked = { title = "Revoked and Exiled", scene = "ev3_exile", final = true },
}
function M.epilogue(id)
	local R = S.realm
	local lines = {}
	local q = IN.by_role("queen")
	if id == "chancellor" then
		table.insert(lines, "The seals are counted: " .. (R.last_vote or 4) .. " of seven for the regency. " .. (q and q.first or "The Queen") ..
			" rules for her son, and she rules through you. The chain of the Chancellor is heavy and it is yours.")
	elseif id == "conqueror" then
		table.insert(lines, "Two seasons you hold Highcrown. The last loyal lords bend the knee, some with hatred in their eyes. You are crowned in a cathedral that still smells of smoke.")
	elseif id == "lawful" then
		table.insert(lines, "Five seals of seven, a valid claim, and not a drop of blood: the old King lays down his crown. They crown you before the whole realm, and the law itself is on your side.")
	elseif id == "consort" then
		table.insert(lines, "The crown passes to your wife, and the realm to the two of you. In law you are consort; in the council chamber, everyone knows who decides.")
	elseif id == "executed" then
		table.insert(lines, "The plot is laid bare. There is a trial, of a kind, and a scaffold in the square at Highcrown. Your house survives you - barely.")
	elseif id == "fled" then
		table.insert(lines, "You cross the river by night. The elves close the bridge behind you. Somewhere a herald reads out your name as a traitor.")
	elseif id == "lost_war" then
		table.insert(lines, "Your army is broken. You escape by sea with a handful of loyal men. The Eastmarch is given to another.")
	elseif id == "revoked" then
		table.insert(lines, (q and q.first or "The Queen") .. " revokes your chain in a single sentence. By nightfall you are on the road east, with an escort that is not there to protect you.")
	end
	local n = 0
	for _, id2 in ipairs(M.ORDER) do if M.stance(id2) == "ally" then n = n + 1 end end
	table.insert(lines, n .. " of the six great houses stood with you at the end.")
	return table.concat(lines, "\n\n")
end
function M.reach(id)
	if not S.realm then return end
	local R = S.realm
	R.endings[id] = true
	R.last_ending = id
	local E = M.ENDINGS[id]
	SIM.log("Ending reached: " .. E.title .. ".", "level")
	if E.reign then
		M.start_reign(E.reign)
	elseif id == "executed" or id == "lost_war" then
		R.fallen = id
	elseif id == "fled" or id == "revoked" then
		R.fallen = id
		R.chancellor = false
	end
end

-- hand-off to the reign module (set by game.reign when it loads)
function M.start_reign(how) end

------------------------------------------------------------------------------
-- the season's turn
------------------------------------------------------------------------------
-- returns summary lines; queues events (succession, arrest, battles, endings) for the screens
function M.season()
	local lines = {}
	local R = S.realm
	if not R then return lines end
	R.season = R.season + 1
	R.actions_left = 3
	if R.troops_away > 0 then
		R.troops_away = R.troops_away - 1
		if R.troops_away == 0 then table.insert(lines, { t = "Your soldiers come home from the King's campaign.", k = "good" }) end
	end
	-- houses drift: unmet demands sour slowly, met ones are remembered
	for _, id in ipairs(M.ORDER) do
		local h = R.houses[id]
		if h.opinion > 10 and not h.demand_met and chance(0.3) then M.opinion(id, -2, nil) end
		if h.redline == false and h.opinion <= -70 then h.redline = true; table.insert(lines, { t = M.HOUSES[id].name .. " will never forgive you.", k = "bad" }) end
		-- families travel to the capital now and then (about one season in eight)
		-- once you rule, the great families flock to court (about two seasons in five)
		if not R.war and not M.visiting(id) and not R.houses[id].rebel and chance(R.reign and 0.4 or 0.13) then
			M.send_visit(id)
			if S.city == "capital" or R.reign then table.insert(lines, { t = "The household of " .. M.HOUSES[id].name .. " arrives in Highcrown for the season.", k = "info" }) end
		end
	end
	-- noble concubines are not content forever
	for _, n in ipairs(M.concubines()) do
		if (n.rank or 1) > 2 then
			n.discontent = (n.discontent or 0) + 1
			if n.seen_week and n.seen_week < S.week - 13 then SIM.add_affection(n, -4) end
			if n.discontent >= 8 and chance(0.25) and n.affection < 80 then
				n.concubine = nil; n.status = "ex"; n.grudge = true; n.city = n.duchy or n.city
				table.insert(lines, { t = n.first .. " will not be a concubine any longer. She goes home.", k = "bad" })
			end
		end
	end
	-- debts to foreign crowns
	for i = #R.debts, 1, -1 do
		local d = R.debts[i]
		if S.week >= d.due then
			if M.can_pay(d.amount) then
				M.pay(d.amount)
				table.insert(lines, { t = "You repay " .. M.FOREIGN[d.to].name .. ": -" .. d.amount .. " crowns.", k = "coin" })
			else
				R.foreign[d.to].rel = clamp(R.foreign[d.to].rel - 40, -100, 100)
				R.ceded = R.ceded or {}
				table.insert(R.ceded, d.forfeit)
				if S.prov then S.prov.toll_lost = true end
				table.insert(lines, { t = "You cannot repay Varrow. You forfeit " .. d.forfeit .. ".", k = "bad" })
			end
			table.remove(R.debts, i)
		end
	end
	-- the old King's health (he is not young)
	local king = IN.by_role("king")
	if king and king.alive and not R.king_dead then
		R.king_health = R.king_health - irnd(0, 4)
		if R.king_health < 40 and chance(0.12) then
			M.king_dies("age")
			table.insert(lines, { t = "The bells of Highcrown toll. King Aldemar is dead.", k = "bad" })
		end
	end
	plot_tick(lines)
	if R.war then war_tick(lines) end
	-- peace sends the levies home to the fields
	if S.prov and (not R.war or R.war.over) then S.prov.levy_drain = 0 end
	-- a house may scheme against you if it hates you
	for _, id in ipairs(M.ORDER) do
		local h = R.houses[id]
		if h.opinion < -40 and not R.counterplot and chance(0.15) then
			R.counterplot = id
			if M.spymaster() and chance(0.5) then table.insert(lines, { t = "Your spymaster hears rumours: someone in " .. M.HOUSES[id].name .. " is moving against you.", k = "bad" }) end
		end
	end
	if R.counterplot and chance(0.25) then
		local id = R.counterplot
		R.counterplot = nil
		IN.add_suspicion(15)
		SIM.gain_renown(-6)
		table.insert(lines, { t = M.HOUSES[id].name .. " spreads poison about you at court. (Whispers +15, renown -6)", k = "bad" })
	end
	-- the Chancellor's position: the Queen's favour
	if R.chancellor and not R.reign_king then
		local q = IN.by_role("queen")
		if q and q.alive then
			if q.affection < 20 or IN.I().discovered then
				table.insert(R.events, { kind = "ending", id = "revoked" })
			end
		end
	end
	return lines
end

-- the next thing a screen must show (succession, arrest, battle, ending)
function M.next_event()
	local R = S.realm
	if not R or #R.events == 0 then return nil end
	return table.remove(R.events, 1)
end

return M
