-- Act 2C: royal intrigue. Whispers at court, secret children, a princess's hand,
-- the road to the throne, and the endings. Pure Lua (no Defold calls).
local M = {}
local S, sim, PV, WAR

function M.bind(state, simmod)
	S = state; sim = simmod
	if simmod then PV = simmod.province; WAR = simmod.war end
end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function chance(p) return math.random() < p end

function M.I()
	if not S.intrigue then
		S.intrigue = { suspicion = 0, peak = 0, stage = 0, hush = 0, queue = {}, endings = {}, secret = {} }
	end
	return S.intrigue
end
local I = M.I

-- people --------------------------------------------------------------------
function M.by_role(role)
	for _, n in ipairs(S.npcs) do if n.role == role and n.alive then return n end end
end
function M.princesses()
	local out = {}
	for _, n in ipairs(S.npcs) do if n.role == "princess" and n.alive and not n.gone then table.insert(out, n) end end
	return out
end
local function is_partner(n) return n.status == "lover" or n.status == "spouse" end
-- an Aurenthal royal you are sleeping with but are not married to
function M.king_gone()
	if S.realm and S.realm.reign then return true end
	local k = M.by_role("king")
	return not k or not k.alive
end
function M.is_secret(n) return n and n.group == "royal" and n.status == "lover" and n.alive and not M.king_gone() end
function M.secret_lovers()
	local out = {}
	for _, n in ipairs(S.npcs) do if M.is_secret(n) then table.insert(out, n) end end
	return out
end
function M.year() return math.floor((S.week - 1) / 52) + 1 end

-- what keeps the court from talking ------------------------------------------
function M.cover()
	local parts = {}
	local function add(label, v) if v > 0 then table.insert(parts, { label, math.floor(v + 0.5) }) end end
	add("your cunning", sim.eff("cun") * 0.7)
	add("your charm", sim.eff("cha") * 0.3)
	if sim.has_perk("discreet") then add("discretion", 4) end
	local king = M.by_role("king")
	if king and king.met then
		if king.affection >= 60 then add("the King's friendship", 5) elseif king.affection >= 30 then add("the King's goodwill", 2) end
	end
	if (S.favour or 0) >= 70 then add("royal favour", 3) end
	for _, n in ipairs(S.npcs) do
		if n.p == "p61" and n.met and n.alive and n.affection >= 50 then add(n.first .. " covers for you", 4) end
	end
	if (I().hush or 0) > 0 then add("paid servants", I().hush) end
	local total = 0
	for _, p in ipairs(parts) do total = total + p[2] end
	return total, parts
end

-- what makes it talk
function M.risk()
	local r = 0
	for _, n in ipairs(M.secret_lovers()) do
		-- a married royal's lover is a scandal; a princess's suitor is only gossip, until she is with child
		if n.role == "queen" or n.role == "king" then r = r + 12
		else r = r + 5 end
		if n.pregnant and n.pregnant.with == "P" then r = r + (n.role == "princess" and 8 or 4) end
	end
	return r
end

local function push(kind, data)
	local q = I().queue
	for _, e in ipairs(q) do if e.kind == kind then return end end
	data = data or {}
	data.kind = kind
	table.insert(q, data)
end
M.push = push

function M.add_suspicion(v)
	local t = I()
	t.suspicion = clamp(t.suspicion + v, 0, 100)
	t.peak = math.max(t.peak, t.suspicion)
	if t.suspicion >= 100 and not t.discovered then push("discovery", { why = "court" })
	elseif t.suspicion >= 70 and t.stage < 2 then t.stage = 2; push("inquiry")
	elseif t.suspicion >= 40 and t.stage < 1 then
		t.stage = 1
		sim.log("Whispers at court. Someone has noticed how often you are near the royal family.", "bad")
	end
	if t.suspicion < 45 and t.stage >= 2 then t.stage = 1 end
end

-- once a season (Act 2) or a week (Act 1, at a quarter of the pace)
function M.season()
	local t = I()
	if t.ending_final then return {} end
	local lines = {}
	local scale = S.act >= 2 and 1 or 0.25
	local risk = M.risk()
	if risk > 0 then
		local cover = M.cover()
		local net = (risk - cover) * scale
		if net > 0 then
			M.add_suspicion(math.ceil(net))
			if S.act >= 2 then table.insert(lines, { t = "Whispers at court: " .. t.suspicion .. "/100.", k = t.suspicion >= 40 and "bad" or "info" }) end
		else
			M.add_suspicion(-2)
		end
	elseif t.suspicion > 0 then
		M.add_suspicion(-math.max(1, math.floor(6 * scale)))
	end
	t.hush = 0
	if S.act < 2 then return lines end
	-- an unwed princess carrying your child must be married before it shows
	for _, n in ipairs(M.princesses()) do
		if n.pregnant and n.pregnant.with == "P" and n.status ~= "spouse" and not t.warned_child and not M.king_gone() then
			t.warned_child = true
			table.insert(lines, { t = n.first .. " is carrying your child. Ask the King for her hand before it shows.", k = "love" })
		end
	end
	-- the road to the throne: a year after the royal wedding the old King's heart gives out
	local king = M.by_role("king")
	if t.wed and not t.crowned and king and S.week + 13 >= (t.wed_week or 0) + 39 then
		push("succession")
	end
	-- the hidden dynasty: your secret son is proclaimed Crown Prince
	if t.heir_child and not t.discovered and not t.endings.dynasty and S.week + 13 >= (t.heir_week or 0) + 52 and t.suspicion < 60 then
		push("ending", { id = "dynasty" })
	end
	-- Warden of the East: the Red Hand broken, the province rebuilt
	if WAR and S.war and S.war.gorran_dead and PV.progress() >= 0.9 and not t.endings.warden then
		push("ending", { id = "warden" })
	end
	-- the royal family's visit to Greywatch
	if t.visit_week == S.week + 13 then push("royal_visit") end
	return lines
end

-- conception and birth --------------------------------------------------------
function M.on_conceive(n)
	if n.group ~= "royal" or n.status == "spouse" or M.king_gone() then return "" end
	M.add_suspicion(6)
	if n.role == "queen" then
		return "\n\nShe will tell the King the child is his. You must never say otherwise."
	elseif n.role == "princess" then
		return "\n\nShe is unwed. Ask the King for her hand before the child is born, or the whole court will know."
	end
	return ""
end

-- returns a title and text for the birth scene
function M.on_birth(c, mother)
	local t = I()
	if mother.group ~= "royal" or mother.status == "spouse" or M.king_gone() then return nil end
	if mother.role == "queen" then
		c.house = "Aurenthal"; c.royal = true; c.secret = true
		c.prof = c.sex == "m" and "Prince of Aurenthal" or "Princess of Aurenthal"
		table.insert(t.secret, c.id)
		M.add_suspicion(8)
		if c.sex == "m" and not t.heir_child then
			t.heir_child = c.id; t.heir_week = S.week
			sim.add_favour(10)
			return "A son for the Crown", "The bells of Thornmere ring all night: the Queen has given King Aldemar a son, " .. c.first ..
				". The old King weeps for joy. He has his heir at last.\n\nOnly you and " .. mother.first .. " know whose son he is."
		end
		return "A royal birth", "The Queen is delivered of a daughter, " .. c.first .. ". The court celebrates.\n\n" ..
			mother.first .. " finds your eyes across the hall, for only a moment."
	elseif mother.role == "princess" then
		push("discovery", { why = "princess", who = mother.id })
		return "A child out of wedlock", mother.first .. " has borne your child, " .. c.first .. ", without a husband. There is no hiding it now."
	end
	return nil
end

-- the princesses ------------------------------------------------------------
M.WEDDING_COST = 1200
function M.hand_needs(n)
	local needs = {}
	if S.act < 2 or not PV or not PV.active() then table.insert(needs, "be a governor of the realm") return needs end
	if (S.favour or 0) < 65 then table.insert(needs, "Royal favour 65 (now " .. (S.favour or 0) .. ")") end
	if PV.progress() < 0.5 then table.insert(needs, "the Eastmarch half rebuilt (now " .. math.floor(PV.progress() * 100) .. "%)") end
	if n.affection < 60 then table.insert(needs, "her love (affection 60, now " .. math.floor(n.affection) .. ")") end
	if #sim.spouses() > 0 then table.insert(needs, "no other spouse: a princess shares no one") end
	if I().suspicion >= 50 then table.insert(needs, "quiet at court (whispers under 50, now " .. I().suspicion .. ")") end
	if I().wed then table.insert(needs, "you are already wed to a princess") end
	if S.prov.treasury < M.WEDDING_COST then table.insert(needs, M.WEDDING_COST .. " crowns for a royal wedding (treasury " .. S.prov.treasury .. ")") end
	return needs
end

function M.ask_hand(n)
	local needs = M.hand_needs(n)
	if #needs > 0 then
		return "King Aldemar hears you out, then shakes his head. \"My daughter's hand goes to a man who has proven himself. Show me:\"\n\n- " ..
			table.concat(needs, "\n- "), "bad"
	end
	local t = I()
	S.prov.treasury = S.prov.treasury - M.WEDDING_COST
	n.status = "spouse"; n.married = true; n.partner = nil
	t.wed = n.id; t.wed_week = S.week; t.betrothed = nil
	S.rank = 6
	sim.add_favour(10)
	sim.gain_renown(20)
	local king = M.by_role("king")
	if king then sim.add_affection(king, 20) end
	sim.log("You married Princess " .. n.first .. " of Aurenthal.", "love")
	return "The King has no son. He looks at you a long while, then takes your hand and lays " .. n.first .. "'s in it.\n\n" ..
		"\"Then you will be my son.\"\n\nThe wedding fills the great temple of Thornmere and costs the Eastmarch " .. M.WEDDING_COST ..
		" crowns. You are named Prince of Aurenthal, heir to the throne.", "love", "ev_wedding"
end

-- the court's own decrees (Act 2 council, Crown tab) ---------------------------
function M.gift_cost() return 150 + 50 * M.year() end
M.HUSH_COST = 250
M.VISIT_COST = 500
M.CHEST_COST = 800

function M.court_gifts()
	local c = M.gift_cost()
	if S.prov.treasury < c then return false, "The treasury can't spare " .. c .. " crowns." end
	S.prov.treasury = S.prov.treasury - c; S.prov.decrees = S.prov.decrees - 1
	sim.add_favour(6)
	for _, n in ipairs(S.npcs) do
		if n.group == "royal" and n.met then sim.add_affection(n, n.role == "king" and 8 or 4) end
	end
	M.add_suspicion(-6)
	return true, "Silks, Aelthiri silver and a white falcon for the King. Thornmere talks of your generosity, not your visits. (Favour +6, the royal family warms to you, whispers fade)"
end

function M.pay_servants()
	if S.prov.treasury < M.HUSH_COST then return false, "The treasury can't spare " .. M.HUSH_COST .. " crowns." end
	S.prov.treasury = S.prov.treasury - M.HUSH_COST; S.prov.decrees = S.prov.decrees - 1
	I().hush = (I().hush or 0) + 12
	M.add_suspicion(-10)
	return true, "A purse for the night porter, the Queen's maids and the King's valet. Doors stay unlocked and eyes stay shut, for a season."
end

function M.can_invite()
	if S.prov.treasury < M.VISIT_COST then return false, "The treasury can't spare " .. M.VISIT_COST .. " crowns." end
	if PV.stage("keep") < 2 then return false, "Greywatch Keep is too shabby to receive royalty. Restore it first." end
	if (I().invited_year or 0) >= M.year() then return false, "The royal family has already accepted one invitation this year." end
	return true
end
function M.invite()
	local ok, why = M.can_invite()
	if not ok then return false, why end
	S.prov.treasury = S.prov.treasury - M.VISIT_COST; S.prov.decrees = S.prov.decrees - 1
	I().invited_year = M.year(); I().visit_week = S.week + 13
	sim.add_favour(5)
	return true, "The Queen accepts for herself and both princesses. They will stay at Greywatch all next season. (Favour +5)"
end
function M.visiting() return S.act >= 2 and I().visit_week == S.week end

function M.war_chest()
	if S.prov.treasury < M.CHEST_COST then return false, "The treasury can't spare " .. M.CHEST_COST .. " crowns." end
	S.prov.treasury = S.prov.treasury - M.CHEST_COST; S.prov.decrees = S.prov.decrees - 1
	sim.add_favour(12)
	local king = M.by_role("king")
	if king then sim.add_affection(king, 6) end
	return true, "A wagon of Eastmarch silver rolls west for the Crown's war chest. (Favour +12)"
end

-- events --------------------------------------------------------------------
function M.next_event()
	local q = I().queue
	if #q == 0 then return nil end
	return table.remove(q, 1)
end

-- the spymaster's questions (whispers at 70)
function M.inquiry(choice)
	local t = I()
	if choice == "deny" then
		if chance(0.3 + sim.eff("cha") * 0.05) then
			M.add_suspicion(-25)
			return "You laugh it off so easily that the spymaster apologises for asking. (Whispers -25)", "good"
		end
		M.add_suspicion(10)
		return "You protest too much. The spymaster makes a note. (Whispers +10)", "bad"
	elseif choice == "pay" then
		if not S.prov or S.prov.treasury < 400 then return "The treasury can't spare 400 crowns.", "bad", true end
		S.prov.treasury = S.prov.treasury - 400
		M.add_suspicion(-35)
		return "The spymaster weighs the purse, and finds he remembers nothing. (Whispers -35, 400 crowns)", "good"
	else
		for _, n in ipairs(M.secret_lovers()) do
			n.status = "ex"; sim.add_affection(n, -30)
		end
		M.add_suspicion(-45)
		return "You end it. Some doors are better left closed, however much it hurts. (Whispers -45)", "bad"
	end
end

-- seizing the crown: your host, the Queen's gate and Aelthir's swords against the royal army
function M.seize_odds()
	local queen = M.by_role("queen")
	local power = (WAR and S.war and S.prov) and WAR.strength("field") or 0
	local bonus = 1
	if queen and is_partner(queen) and queen.affection >= 60 then bonus = bonus + 0.4 end
	if S.war and (S.war.aelthir or 0) >= 70 then bonus = bonus + 0.3 end
	power = power * bonus
	local royal = 200 + 40 * M.year()
	return clamp(power / (power + royal), 0.05, 0.9), math.floor(power), royal
end
function M.can_flee()
	if S.war and (S.war.aelthir or 0) >= 50 then return true end
	for _, n in ipairs(S.npcs) do if n.group == "aelthir" and is_partner(n) then return true end end
	return false
end

-- returns text, mood, and what happens next: "ending" id, "dead", "deposed" or nil (still at large)
function M.discovery(choice)
	local t = I()
	t.discovered = true
	local king = M.by_role("king")
	if choice == "mercy" then
		for _, n in ipairs(M.secret_lovers()) do
			n.status = "ex"; n.affection = 0
			if n.role == "princess" then n.gone = true; n.sched = nil end
		end
		if king then king.affection = -60; king.grudge = true end
		S.favour = 0
		t.suspicion = 20; t.stage = 0
		local had = PV.active()
		if had then PV.depose() end
		return "You kneel and do not lift your eyes. King Aldemar is silent so long the candles gutter.\n\n\"Get out of my sight.\"\n\n" ..
			(had and "The Eastmarch is taken from you. You ride back to Thornmere with nothing but your name, and less of that." or "You are barred from the court. Your name will not be spoken there again."), "bad", "deposed"
	elseif choice == "flee" then
		return nil, nil, "exile"
	elseif choice == "seize" then
		local p = M.seize_odds()
		if chance(p) then return nil, nil, "usurper" end
		return "The royal host is waiting at the river. Your line breaks at the third charge.\n\nYou fall under the King's banner.", "bad", "dead"
	elseif choice == "blame" then
		t.blamed = true
		if chance(0.15 + sim.eff("cun") * 0.04) then
			t.discovered = false; t.suspicion = 35; t.stage = 1
			sim.add_favour(-5)
			return "Letters appear, in a careful hand, linking the rumours to a Valcourt cousin with debts and a grudge. The King believes them because he wants to.\n\nYou are safe. For now. (Whispers 35)", "good"
		end
		return "The forged letters fall apart under the spymaster's eye. The King's face hardens.", "bad", "again"
	end
end

-- the endings -----------------------------------------------------------------
M.ENDINGS = {
	king = { title = "Long Live the King", scene = "ev_coronation", final = false },
	usurper = { title = "The Usurper", scene = "st_ch6", final = false },
	dynasty = { title = "The Hidden Dynasty", scene = "ev_audience", final = false },
	aelthir = { title = "Lord of Two Realms", scene = "ev_caravan", final = false },
	warden = { title = "Warden of the East", scene = "ev_victory", final = false },
	exile = { title = "Exile in Aelthir", scene = "ev_caravan", final = true },
}

function M.reach(id)
	local t = I()
	t.endings[id] = true
	t.last_ending = id
	local king = M.by_role("king")
	local queen = M.by_role("queen")
	if id == "king" or id == "usurper" then
		t.crowned = true
		S.rank = 6
		if king then king.alive = false end
		if queen and id == "usurper" and is_partner(queen) then
			queen.status = "spouse"; queen.married = true; queen.partner = nil
		end
		t.suspicion = 0; t.stage = 0
	elseif id == "exile" then
		t.ending_final = true
	end
	sim.log("Ending reached: " .. M.ENDINGS[id].title .. ".", "level")
end

-- the closing words for an ending, built from this playthrough
function M.epilogue(id)
	local t = I()
	local king, queen = M.by_role("king"), M.by_role("queen")
	local wife = t.wed and S.npcs[t.wed]
	local heir = t.heir_child and S.npcs[t.heir_child]
	local lines = {}
	if id == "king" then
		table.insert(lines, "King Aldemar dies in his sleep before the year is out. They crown you in the great temple of Thornmere, with " ..
			(wife and wife.first or "your queen") .. " at your side, and the Eastmarch banner hangs beside the stag.")
	elseif id == "usurper" then
		table.insert(lines, "Your host crosses the river at dawn. " .. ((queen and queen.status == "spouse") and (queen.first .. " opens the postern gate herself. ") or "") ..
			"By nightfall the stag banner burns on the walls of Thornmere and the crown is yours. Some will never forgive how you took it.")
	elseif id == "dynasty" then
		table.insert(lines, "On his first name-day, " .. (heir and heir.first or "the little prince") .. " is proclaimed Crown Prince of Aurenthal. " ..
			"You stand in the crowd and bow with everyone else. One day your blood will sit on the throne, and no one but you and " .. (queen and queen.first or "the Queen") .. " will ever know.")
	elseif id == "aelthir" then
		table.insert(lines, "Queen Sylvaine takes you as her consort under the silver trees. For the first time in a thousand years a human sits beside the throne of Aelthir, and the river between the two realms becomes a road.")
	elseif id == "warden" then
		table.insert(lines, "Gorran is dead, the Red Hand broken, and the Eastmarch is the richest province in the realm. The King names you Warden of the East for life.")
	elseif id == "exile" then
		table.insert(lines, "You ride for the river by night with what you can carry. The elves let you over the bridge and close it behind you. You will never see Thornmere again.")
	end
	if PV and S.prov then
		table.insert(lines, "The Eastmarch: " .. math.floor(PV.progress() * 100) .. "% rebuilt, " .. S.prov.peasants + S.prov.town .. " souls, " .. S.prov.treasury .. " crowns in the treasury.")
	end
	if S.war and S.war.gorran_dead then table.insert(lines, "Gorran the Red is dead. The Red Hand will not trouble your children.") end
	local kids = #S.player_children
	if kids > 0 then
		table.insert(lines, "You have " .. kids .. (kids == 1 and " child" or " children") .. (#t.secret > 0 and (", " .. #t.secret .. " of them raised as royal by a man who is not their father.") or "."))
	end
	return table.concat(lines, "\n\n")
end

return M
