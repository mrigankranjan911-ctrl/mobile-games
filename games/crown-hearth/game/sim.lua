-- Crown & Hearth V2 simulation core. Pure Lua: no Defold calls (testable headlessly).
local D = require("game.data")
local PV = require("game.province")
local WAR = require("game.war")
local IN = require("game.intrigue")
local CT = require("game.cities")
local RM = require("game.realm")
local RG = require("game.reign")
local IT = require("game.items")
local VI = require("game.visitors")
local HB = require("game.hcbuild")
PV.war = WAR

local M = {}
local S
M.cities = CT
M.realm, M.reign, M.items = RM, RG, IT

local function rnd(a, b) return math.random(a, b) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end
local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function shuffle(t) for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end return t end
M.clamp, M.chance, M.pick, M.rnd, M.shuffle = clamp, chance, pick, rnd, shuffle

function M.state() return S end
function M.set_state(st) S = st; PV.bind(st); WAR.bind(st, PV); IN.bind(st, M); RM.bind(st, M, IN, PV, WAR); RG.bind(st, M, RM, IN); IT.bind(st, M); VI.bind(st, M, PV, RG) end
M.province = PV
M.war = WAR
M.intrigue = IN

-- painted scenes waiting to be shown between screens (births, the new year...)
function M.queue_scene(scene, title, text, mood)
	S.scenes = S.scenes or {}
	table.insert(S.scenes, { scene = scene, title = title, text = text, mood = mood or "good" })
end
function M.next_scene()
	if not S.scenes or #S.scenes == 0 then return nil end
	return table.remove(S.scenes, 1)
end
function M.npc(id) return S and S.npcs[id] end

------------------------------------------------------------------------------
-- log / toasts
------------------------------------------------------------------------------
function M.log(text, kind)
	table.insert(S.history, 1, { w = S.week, t = text, k = kind or "info" })
	while #S.history > 120 do table.remove(S.history) end
	table.insert(S.toasts, { t = text, k = kind or "info" })
end
local log = M.log

------------------------------------------------------------------------------
-- player numbers
------------------------------------------------------------------------------
function M.has_perk(id) return S.player.perks[id] == true end

local function gear_bonus(stat)
	local b = 0
	for _, slot in ipairs(D.SLOT_ORDER) do
		local id = S.player.equip[slot]
		local it = id and D.ITEM_BY_ID[id]
		if it and it[stat] then b = b + it[stat] end
	end
	return b
end
M.gear_bonus = gear_bonus

function M.stat(s) return math.max(1, S.player.stats[s] + gear_bonus(s)) end
-- Performance = (talent + technique) x condition
function M.eff(s) return M.stat(s) * (0.6 + 0.4 * S.player.condition / 100) end

function M.maxhp() local p = S.player return 20 + M.stat("endu") * 5 + p.level * 3 end
function M.xp_need(level) return 60 + 45 * level end

function M.gain_xp(n)
	if M.has_perk("scholar") then n = math.floor(n * 1.5) end
	local p = S.player
	p.xp = p.xp + n
	local ups = 0
	while p.xp >= M.xp_need(p.level) do
		p.xp = p.xp - M.xp_need(p.level)
		p.level = p.level + 1
		p.points = p.points + 2
		local left = 0
		for _, pk in ipairs(D.PERKS) do if not p.perks[pk.id] then left = left + 1 end end
		if left - (p.pending_perk or 0) > 0 then p.pending_perk = (p.pending_perk or 0) + 1 end
		p.hp = M.maxhp()
		ups = ups + 1
		log("You reached level " .. p.level .. "!", "level")
	end
	return ups
end

function M.gain_renown(n)
	if n > 0 and M.has_perk("renowned") then n = math.ceil(n * 1.3) end
	S.renown = math.max(0, S.renown + n)
end

function M.add_respect(npc, n)
	if n > 0 and M.has_perk("patron") then n = math.ceil(n * 1.5) end
	npc.respect = clamp(npc.respect + n, 0, 100)
end

function M.perk_choices()
	local pool = {}
	for _, pk in ipairs(D.PERKS) do if not S.player.perks[pk.id] then table.insert(pool, pk) end end
	shuffle(pool)
	return { pool[1], pool[2], pool[3] }
end

function M.take_perk(id)
	local p = S.player
	p.perks[id] = true
	p.pending_perk = math.max(0, (p.pending_perk or 1) - 1)
	if id == "early_riser" then S.slots_max = 6 end
end

function M.spend_point(stat)
	local p = S.player
	if p.points <= 0 or p.stats[stat] >= 15 then return false end
	p.points = p.points - 1
	p.stats[stat] = p.stats[stat] + 1
	if stat == "endu" then p.hp = math.min(M.maxhp(), p.hp + 5) end
	return true
end

------------------------------------------------------------------------------
-- people
------------------------------------------------------------------------------
function M.full_name(n) return n.first .. " " .. n.house end
function M.is_adult(n) return n and not n.child end
function M.compatible(n) return M.is_adult(n) and not n.kin and n.likes[S.player.sex] == true end

local function sched_key(prof)
	local best
	for k, _ in pairs(D.SCHEDULES) do
		if prof:find(k, 1, true) and (not best or #k > #best) then best = k end
	end
	return best or "Farmhand"
end

local function new_npc(c)
	local likes = {}
	local o = math.random()
	if c.sex == "f" then
		-- most women in the Vale are drawn to men
		likes.m = true
		if o >= 0.82 then likes.f = true end
	else
		likes.f = true
		if o >= 0.85 then likes.m = true end
	end
	if c.role == "housekeeper" then likes = { m = true, f = c.likes_f or false } end
	local gifts = shuffle({ "flowers", "sweets", "wine", "book", "jewel", "blade", "herbs", "silk" })
	local n = {
		id = #S.npcs + 1, p = c.p, first = c.first, house = c.house, race = c.race, sex = c.sex,
		rank = c.rank, prof = c.prof, role = c.role, age = c.age,
		temperament = c.temper or pick(D.TEMPERAMENT_LIST), value = c.value or pick(D.VALUES), desire = pick(D.DESIRE_LIST),
		secret = pick(D.SECRETS), monogamous = chance(0.72), jealousy = rnd(20, 90), likes = likes,
		gift_love = gifts[1], gift_like = gifts[2], gift_hate = gifts[3],
		sched = D.SCHEDULES[c.sched and ("~" .. c.sched) or sched_key(c.prof)],
		alive = true, met = false, status = "stranger",
		affection = 0, attraction = 0, trust = 10, respect = 10,
		dates = 0, seen_week = 0, known = {}, secret_known = false, rival = false,
		partner = nil, married = false, children = {}, pregnant = nil, happy = rnd(30, 90),
	}
	if c.role == "ruler" then n.heir = true; n.monogamous = true end
	if c.rank == 4 and chance(0.4) then n.heir = true end
	if c.role == "housekeeper" then n.monogamous = false; n.keeper = true end
	n.royal, n.group, n.east, n.fae = c.royal, c.group, c.east, c.fae
	n.city = CT.home_of(c, S.act)
	n.duchy, n.foreign, n.court, n.royal_blood = c.duchy, c.foreign, c.court, c.royal_blood
	if c.role == "duke" then n.heir = true end
	if c.role == "foreign_princess" then n.likes = { m = true } end
	if c.role == "queen" then n.monogamous = false; n.likes = { m = true } end
	if c.role == "princess" or c.role == "elf_princess" then n.likes = { m = true } end
	-- the women of the great houses are raised for marriage: all of them like men
	if c.duchy and c.sex == "f" then n.likes.m = true end
	table.insert(S.npcs, n)
	return n
end

M.new_npc = new_npc
M.visitors = VI
M.hcbuild = HB
local function compatible_pair(a, b) return a.likes[b.sex] and b.likes[a.sex] end
local function link_couple(a, b, married)
	a.partner = b.id; b.partner = a.id; a.married = married; b.married = married
end

-- painted child portraits (art pack v4): by age, sex and elven blood
function M.child_portrait(c)
	local age = c.age or 0
	if age < 3 then return "c_baby" end
	local elfish = c.race == "elf" or c.race == "fae"
	if elfish and age < 13 then return "c_elf" end
	if age < 13 then return c.sex == "m" and "c_boy" or "c_girl" end
	return c.sex == "m" and "c_boy_teen" or "c_girl_teen"
end

local CHILD_NAMES = { m = { "Edmund", "Tom", "Finn", "Hugo", "Alaric", "Ned", "Kit", "Oren" }, f = { "Ada", "Lily", "Mira", "Elsie", "Bree", "Nora", "Ivy", "Lena" } }
-- no two of your children share a first name while there are names to spare
function M.fresh_child_name(sex)
	local used = {}
	for _, id in ipairs(S.player_children or {}) do local c = S.npcs[id]; if c then used[c.first] = true end end
	local free = {}
	for _, nm in ipairs(CHILD_NAMES[sex]) do if not used[nm] then table.insert(free, nm) end end
	return pick(#free > 0 and free or CHILD_NAMES[sex])
end

local function new_child(parent_a, parent_b, house)
	local sex = chance(0.5) and "m" or "f"
	local c = {
		id = #S.npcs + 1, first = M.fresh_child_name(sex), house = house, race = parent_a.race or S.player.race, sex = sex,
		child = true, age = 0, rank = 1, prof = "child", alive = true, met = false, status = "family",
		likes = {}, children = {}, known = {}, parents = { parent_a.id or "P", parent_b.id or "P" },
		affection = 50, attraction = 0, trust = 50, respect = 0,
	}
	table.insert(S.npcs, c)
	return c
end

------------------------------------------------------------------------------
-- new game
------------------------------------------------------------------------------
function M.new_game(opts)
	S = {
		version = 2, act = 1, week = 1, slot = 1, slots_max = 5,
		coin = 30, renown = 0, rank = 1,
		npcs = {}, history = {}, toasts = {},
		inventory = { gifts = { "flowers" }, items = { "club", "tunic" }, potions = 1 },
		quests = {}, quests_done = 0, story = { ch = 0, step = 0, flags = {} },
		player_children = {}, events = {}, tutorial = {}, here = nil, visit = nil,
		year_done = false,
	}
	local race = D.RACE_BY_ID[opts.race]
	local cls = D.CLASS_BY_ID[opts.class]
	local stats = {}
	for _, s in ipairs(D.STATS) do stats[s] = clamp(3 + (race.bonus[s] or 0) + (cls.bonus[s] or 0), 1, 15) end
	S.player = {
		name = opts.name, sex = opts.sex, race = opts.race, class = opts.class, look = opts.look,
		stats = stats, level = 1, xp = 0, points = 0, perks = {}, pending_perk = 0,
		condition = 100, hp = 1, pregnant = nil,
		equip = { main = "club", body = "tunic" },
	}
	-- the background questionnaire ("Your story")
	if opts.bg then
		local fx = opts.bg.fx
		for st_id, v in pairs(fx.stats) do stats[st_id] = clamp(stats[st_id] + v, 1, 15) end
		S.coin = math.max(5, S.coin + fx.coin)
		S.renown = math.max(0, S.renown + fx.renown)
		S.favour = clamp((S.favour or 0) + (fx.favour or 0), 0, 100)
		S.player.tags = fx.tags or {}
		S.inventory.potions = S.inventory.potions + fx.potions
		for _, g in ipairs(fx.gifts) do table.insert(S.inventory.gifts, g) end
		for _, it in ipairs(fx.items) do
			table.insert(S.inventory.items, it)
			local slot = D.ITEM_BY_ID[it].slot
			if not S.player.equip[slot] then S.player.equip[slot] = it end
		end
		S.player.bg = { bio = opts.bg.bio, traits = opts.bg.traits, answers = opts.bg.answers }
	end
	S.player.hp = M.maxhp()
	for _, c in ipairs(D.CAST) do if not c.pending and not c.retired then new_npc(c) end end
	local pool = {}
	for _, n in ipairs(S.npcs) do if n.rank <= 4 and n.role ~= "ruler" and n.role ~= "housekeeper" then table.insert(pool, n) end end
	shuffle(pool)
	local couples = 0
	for i = 1, #pool do
		local a = pool[i]
		if couples >= 9 then break end
		if not a.partner then
			for j = i + 1, #pool do
				local b = pool[j]
				if not b.partner and compatible_pair(a, b) and math.abs(a.rank - b.rank) <= 1 then
					link_couple(a, b, chance(0.7)); couples = couples + 1
					if a.married and a.sex ~= b.sex and chance(0.5) then
						local c = new_child(a, b, a.house); c.age = rnd(2, 14)
						table.insert(a.children, c.id); table.insert(b.children, c.id)
					end
					break
				end
			end
		end
	end
	S.favour = (opts.bg and opts.bg.fx.favour and math.max(0, opts.bg.fx.favour)) or 0
	S.city = "vale"
	PV.bind(S); WAR.bind(S, PV); IN.bind(S, M); RM.bind(S, M, IN, PV, WAR); RG.bind(S, M, RM, IN); IT.bind(S, M); VI.bind(S, M, PV, RG)
	local king, queen
	for _, n in ipairs(S.npcs) do
		if n.role == "king" then king = n elseif n.role == "queen" then queen = n end
	end
	if king and queen then link_couple(king, queen, true) end
	local suspects, swords = {}, {}
	for _, n in ipairs(S.npcs) do
		if n.role == "suspect" then table.insert(suspects, n.id) end
		if n.prof == "Sellsword" then table.insert(swords, n.id) end
	end
	S.story.traitor = pick(suspects)
	S.rival = pick(swords)
	S.npcs[S.rival].rival = true
	local known = 0
	for _, n in ipairs(shuffle({ unpack(S.npcs) })) do
		if n.rank == 1 and not n.child and known < 3 and not n.keeper then M.meet(n); known = known + 1 end
	end
	M.migrate()
	M.roll_quests()
	S.toasts = {}
	return S
end

------------------------------------------------------------------------------
-- relationships
------------------------------------------------------------------------------
local function desire_score(n)
	local d = D.DESIRES[n.desire]
	if d == "coin" then return clamp(S.coin / 25, 0, 12) end
	if d == "renown" then return clamp(S.renown / 8, 0, 12) end
	return M.eff(d)
end
function M.base_attraction(n)
	if not M.compatible(n) then return 0 end
	-- looks and charm, plus the shine of a rising name
	local fame = math.min(15, S.renown / 8 + S.player.level)
	-- a weakness for a pretty face shows, and it is returned
	local charm = (S.player.tags and S.player.tags.charmer) and 6 or 0
	return clamp(math.floor(desire_score(n) * 2.5 + M.eff("cha") * 2 + fame + charm), 0, 66)
end
function M.barrier(n)
	-- as governor, only royalty still looks down on you
	if S.act >= 2 and not n.royal then return (n.heir and n.status ~= "spouse") and 5 or 0 end
	local b = math.max(0, n.rank - S.rank) * 12
	if n.heir and n.status ~= "spouse" then b = b + 10 end
	return b
end
function M.scandal(n)
	if n.partner and n.married then return n.happy > 60 and 25 or 10 end
	if n.partner then return 8 end
	return 0
end
function M.potential(n)
	if not M.compatible(n) then return 0 end
	local v = n.attraction + n.affection * 0.5 + n.trust * 0.3 + n.respect * 0.3 - M.barrier(n) - M.scandal(n)
	return math.floor(clamp(v, 0, 100))
end

function M.add_favour(v) S.favour = clamp((S.favour or 0) + v, 0, 100) end

-- the eldest grown child (18+) who can take up the house if the player dies
function M.heir()
	local best
	for _, id in ipairs(S.player_children) do
		local c = S.npcs[id]
		if c and c.alive and not c.private and (c.age or 0) >= 18 and (not best or c.age > best.age) then best = c end
	end
	return best
end

-- what each child is doing: a path picked once at birth, told by age
local CHILD_PATHS = {
	arms = { "Plays at swords in the yard", "A page in the barracks, learning the sword", "Squire to a knight", "A knight of the realm" },
	letters = { "Always under a desk with a book", "Learning letters at the chapel school", "Apprentice scribe", "A scholar and clerk" },
	faith = { "Sings at chapel louder than anyone", "A chapel acolyte", "A novice of the temple", "A priest of the Dawn" },
	trade = { "Counts coins for fun", "Running errands in the market", "Apprenticed to a merchant", "A merchant with their own stall" },
	craft = { "Builds things out of everything", "Underfoot at the smithy", "Apprenticed to a craftsman", "A master of their craft" },
	wilds = { "Never home before dark", "Tracking deer with the foresters", "Apprentice ranger", "A ranger of the border" },
	court = { "Raised in the royal nursery", "Tutored with the royal children", "Learning statecraft at court", "A royal at court" },
}
local PATH_KEYS = { "arms", "letters", "faith", "trade", "craft", "wilds" }
function M.child_story(c)
	if not c.path then c.path = c.royal and "court" or PATH_KEYS[(c.id * 7 + (c.age or 0)) % #PATH_KEYS + 1] end
	local age = c.age or 0
	if age < 3 then return "A baby in the nursery" end
	local t = CHILD_PATHS[c.path] or CHILD_PATHS.arms
	if age < 8 then return t[1] elseif age < 13 then return t[2] elseif age < 18 then return t[3] end
	return "Grown: " .. t[4]
end
function M.child_tag(c, heir)
	if c.secret then return "Your secret: raised as the King's child", vmath and vmath.vector4(0.6, 0.15, 0.3, 1) end
	if heir and heir.id == c.id then return "Your heir", vmath and vmath.vector4(0.55, 0.38, 0.05, 1) end
	if c.adopted then return "Adopted", vmath and vmath.vector4(0.3, 0.35, 0.45, 1) end
	local mom = M.child_mother(c)
	if mom and mom.status ~= "spouse" then return "Born out of wedlock", vmath and vmath.vector4(0.4, 0.32, 0.25, 1) end
end
-- the other parent (the mother, unless you are)
function M.child_mother(c)
	if not c.parents then return nil end
	for _, id in ipairs(c.parents) do if id ~= "P" and S.npcs[id] then return S.npcs[id] end end
end
function M.children_sorted()
	local out = {}
	for _, id in ipairs(S.player_children) do local c = S.npcs[id]; if c and c.alive then table.insert(out, c) end end
	table.sort(out, function(a, b) if (a.age or 0) ~= (b.age or 0) then return (a.age or 0) > (b.age or 0) end return a.id < b.id end)
	return out
end
function M.children_summary()
	local t = { total = 0, sons = 0, daughters = 0, grown = 0 }
	for _, c in ipairs(M.children_sorted()) do
		t.total = t.total + 1
		if c.sex == "m" then t.sons = t.sons + 1 else t.daughters = t.daughters + 1 end
		if (c.age or 0) >= 18 then t.grown = t.grown + 1 end
	end
	return t
end

-- the player has died: play on as the heir. Returns the heir, or nil if the line ends.
function M.succeed()
	local h = M.heir()
	if not h then return nil end
	local p = S.player
	local old = p.name
	p.name, p.sex, p.race = h.first, h.sex, h.race or p.race
	p.look = nil
	p.hp = M.maxhp(); p.condition = 100; p.pregnant = nil
	h.alive = false; h.became_player = true
	-- the old ruler's partners and children are the heir's family now: no romance with any of them
	for _, n in ipairs(S.npcs) do
		if n.status == "spouse" or n.status == "lover" or n.status == "ex" then
			n.status = "friend"; n.married = false; n.kin = true
		end
		if n.pregnant and n.pregnant.with == "P" then n.pregnant = nil end
	end
	for _, id in ipairs(S.player_children) do
		local c = S.npcs[id]
		if c then c.kin = true end
	end
	S.player_children = {}
	log(old .. " is dead. " .. h.first .. " takes up the house, the province and the sword.", "level")
	return h
end

function M.begin_governorship()
	PV.start()
	WAR.init(); WAR.sync()
	S.where = nil
	S.city = "east"
	local moved = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and not n.royal and (n.role == "housekeeper" or n.status == "spouse" or n.status == "family"
			or (n.status == "lover" and not n.partner) or (n.rank <= 2 and not n.partner and n.affection >= 35)) then
			n.east = true; n.city = "east"
			if n.status ~= "family" then table.insert(moved, n.first) end
		end
	end
	for _, n in ipairs(S.npcs) do
		if n.east and not n.met and n.role then M.meet(n) end
	end
	log("You are named Governor of the Eastmarch.", "level")
	return moved
end

-- the heir of a traitor keeps their life, not the province
function M.after_treason()
	if PV.active() then PV.depose() end
	S.favour = 0
	local t = IN.I()
	t.suspicion = 0; t.stage = 0; t.discovered = false; t.queue = {}
	for _, n in ipairs(S.npcs) do if n.role == "king" then n.affection = -40 end end
end

-- the King grants a province once you have proven yourself
function M.petition_needs()
	local needs = {}
	if S.rank < 4 then table.insert(needs, "be a Landholder") end
	if S.renown < 150 then table.insert(needs, "Renown 150 (now " .. S.renown .. ")") end
	if (S.favour or 0) < 60 then table.insert(needs, "Royal favour 60 (now " .. (S.favour or 0) .. ")") end
	if (S.story.done_ch or 0) < 6 then table.insert(needs, "finish the Ashfall Conspiracy") end
	return needs
end

-- bring older saves up to date, and make sure the cottage has its keeper
function M.migrate()
	S.act = S.act or 1
	S.favour = S.favour or 0
	PV.bind(S); WAR.bind(S, PV); IN.bind(S, M); IN.I(); RM.bind(S, M, IN, PV, WAR); RG.bind(S, M, RM, IN); IT.bind(S, M); VI.bind(S, M, PV, RG)
	if S.act >= 2 and not S.war then WAR.init(); WAR.sync() end
	if S.act >= 2 then PV.migrate() end
	-- anyone added to the cast since this save was made moves into the Vale
	local have = {}
	for _, n in ipairs(S.npcs) do if n.p then have[n.p] = true end end
	for _, c in ipairs(D.CAST) do
		if not c.pending and not c.retired and not have[c.p] then new_npc(c) end
	end
	-- people who now live in the Eastmarch move there, unless they already share your bed in the Vale
	local by_p = {}
	for _, c in ipairs(D.CAST) do by_p[c.p] = c end
	for _, n in ipairs(S.npcs) do
		local c = n.p and by_p[n.p]
		if c and c.east and not n.east and n.status ~= "lover" and n.status ~= "spouse" then n.east = true end
		-- written out of the game (owner's cut, 0.9.2): gone from every map, unless she's yours or mother to your child
		if c and c.retired and n.sched and n.status ~= "lover" and n.status ~= "spouse" and #(n.children or {}) == 0 then
			n.sched = nil; n.gone = true
		end
	end
	-- 1.0: every person has a home city and stays there; the player is in one city at a time
	if not S.city then
		S.city = ((S.act or 1) >= 2 and S.where ~= "vale") and "east" or "vale"
	end
	S.where = nil
	for _, n in ipairs(S.npcs) do
		local c = n.p and by_p[n.p]
		local yours = n.status == "lover" or n.status == "spouse" or (n.children and #n.children > 0 and n.met)
		if not n.city then
			if c and yours then n.city = n.east and "east" or "vale"      -- your lovers stay where they are
			elseif c then n.city = CT.home_of(c, S.act)
			else n.city = n.east and "east" or "vale" end
		end
		if c then n.duchy, n.foreign, n.court, n.royal_blood = c.duchy, c.foreign, c.court, c.royal_blood end
		-- the court sits in Thornmere until the capital is open (Act 3), then returns to Highcrown
		if n.court and not n.moved_by_player then n.city = (S.act or 1) >= 3 and "capital" or "vale" end
		if n.child and n.parents then
			-- children live with their mother
			local mom
			for _, pid in ipairs(n.parents) do if pid ~= "P" and S.npcs[pid] and S.npcs[pid].sex == "f" then mom = S.npcs[pid] end end
			if mom then n.city = mom.city end
		end
	end
	local keeper, king, queen
	for _, n in ipairs(S.npcs) do
		if n.role == "housekeeper" then keeper = n elseif n.role == "king" then king = n elseif n.role == "queen" then queen = n end
	end
	if keeper then keeper.age = math.min(keeper.age or 75, 75) end
	-- 1.1: your age, the women of the great houses, and the reign's new books
	S.player.age0 = S.player.age0 or 20
	-- the old rule for where you lived, so the household follows you to Highcrown at the next season's end
	if not S.seat_was then
		S.seat_was = (S.realm and (S.realm.reign or S.realm.chancellor)) and "capital" or (((S.act or 1) >= 2 and S.prov) and "east" or "vale")
	end
	-- 1.1.1: set personalities from the cast list (Faelora the gentle one, Ilsevel the bubbly heir)
	for _, n in ipairs(S.npcs) do
		local c = n.p and by_p[n.p]
		if c and c.temper then n.temperament = c.temper end
		if c and c.value then n.value = c.value end
	end
	-- 1.1.1: everyone is drawn to the other sex (some to both)
	for _, n in ipairs(S.npcs) do
		if n.likes and n.sex == "f" then n.likes.m = true elseif n.likes and n.sex == "m" then n.likes.f = true end
	end
	for _, n in ipairs(S.npcs) do if n.duchy and n.sex == "f" and n.likes then n.likes.m = true end end
	if S.realm and S.realm.reign then RG.fill(S.realm.reign) end
	-- 1.1.3: crowned through the princess while already Duke, but the reign never began
	if S.intrigue and S.intrigue.crowned and S.prov and S.realm and not S.realm.reign then M.begin_reign_from_crown() end
	if king and queen and not king.partner then link_couple(king, queen, true) end
	if keeper and not keeper.met then
		M.meet(keeper); keeper.affection = 15; keeper.trust = 35; keeper.status = "acquaintance"
	end	-- 1.3.1: the rotating cast
	VI.migrate()
end

function M.meet(n)
	if n.met then return end
	n.met = true
	n.status = "acquaintance"
	n.affection = rnd(0, 8)
	n.attraction = M.base_attraction(n)
	n.respect = clamp(10 + S.renown / 3, 0, 60)
end

function M.add_affection(n, a)
	if S.act >= 2 and a > 0 then a = a * 2 end
	n.affection = clamp(n.affection + a, -100, 100)
	if n.status == "acquaintance" and n.affection >= 30 then n.status = "friend" end
	if n.status == "friend" and n.affection < 15 then n.status = "acquaintance" end
end

function M.partners()
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and (n.status == "lover" or n.status == "spouse") then table.insert(out, n) end
	end
	return out
end
function M.spouses()
	local out = {}
	for _, n in ipairs(S.npcs) do if n.alive and n.status == "spouse" then table.insert(out, n) end end
	return out
end

function M.known_people(filter)
	local out = {}
	for _, n in ipairs(S.npcs) do
		if n.alive and n.met and M.is_adult(n) then
			if filter == "partners" then
				if n.status == "lover" or n.status == "spouse" then table.insert(out, n) end
			elseif filter == "close" then
				if n.affection >= 30 then table.insert(out, n) end
			else table.insert(out, n) end
		end
	end
	table.sort(out, function(a, b) return a.affection > b.affection end)
	return out
end

------------------------------------------------------------------------------
-- time & places
------------------------------------------------------------------------------
function M.slot_name() return S.slot > 5 and "Late night" or D.SLOTS[S.slot] end
function M.is_night() return S.slot >= 4 end
-- 1.2.1: romance keeps no hours - dates and stolen hours at any time of day
function M.date_time() return true end
function M.bed_time() return true end
function M.daypart() return ({ "morning", "morning", "afternoon", "evening", "night" })[math.min(S.slot, 5)] or "night" end

function M.date_text()
	local w = S.week
	local year = math.floor((w - 1) / 52) + 1
	local wy = (w - 1) % 52
	if S.act >= 2 then return D.SEASONS[math.floor(wy / 13) + 1] .. "  -  Year " .. year end
	return D.SEASONS[math.floor(wy / 13) + 1] .. ", week " .. (wy % 13 + 1) .. "  -  Year " .. year
end

function M.can_enter(loc)
	if loc == "castle" and S.rank < 2 and not M.story_needs("castle") then
		return false, "The guards turn commoners away. Become an Adventurer first."
	end
	return true
end

function M.household_present(n, sl)
	if n.role == "steward" then return sl <= 2 end
	if n.role == "housekeeper" then return true end
	if n.status == "spouse" or n.concubine then return sl == 1 or sl >= 4 end
	if n.status == "lover" and not n.partner then return sl >= 4 end   -- unattached lovers visit at night
	return false
end

-- the player's seat: where seasons begin
function M.seat()
	-- from the charter on, a steward keeps the Eastmarch and you live in your Highcrown townhouse
	if S.realm then return "capital" end
	if (S.act or 1) >= 2 and S.prov then return "east" end
	return "vale"
end
-- when your seat moves, the household comes with you (wives, concubines and anyone you asked to move)
function M.move_household(from, to)
	local moved = 0
	for _, n in ipairs(S.npcs) do
		if n.alive and n.city == from and n.role ~= "steward" and (n.status == "spouse" or n.concubine or n.moved_by_player) then
			n.city = to; moved = moved + 1
		end
	end
	return moved
end
function M.city() return S.city or "vale" end
function M.city_name(c) return CT.name(c or S.city or "vale") end
-- travel to another city: one time slot on the road
function M.travel(city)
	S.city = city
	S.here, S.visit = nil, nil
	S.slot = S.slot + 1
	S.player.condition = clamp(S.player.condition - 6, 0, 100)
	return S.slot > S.slots_max
end
-- does the player have a home in this city (a house to rest in and receive people)?
function M.has_home(city)
	city = city or S.city
	if city == "vale" then return true end
	if city == "east" then return S.prov ~= nil end
	if city == "capital" then return S.realm ~= nil end
	return false
end

-- a partner you send for waits at your home for the rest of this week (a season in Act 2)
function M.is_called(n) return n.called_week == S.week end
function M.call_home(n)
	n.called_week = S.week
	local pro = n.sex == "m" and "He" or "She"
	local extra = ""
	if n.group == "royal" and n.status == "lover" then
		IN.add_suspicion(6)
		extra = "\n\nA royal carriage at your door will be noticed. (Whispers at court +6)"
	end
	return "You send word. " .. pro .. " will be waiting at your home for the rest of the " .. (S.act >= 2 and "season" or "week") .. "." .. extra, "love"
end

-- 1.4: the royal household's day in Highcrown. By day each goes where her tastes take her; at evening the
-- wives and concubines gather at the Queen's Court (the palace, until it is built) and lovers come to your townhouse.
local HAUNT_VALUE = { wealth = "market", honour = "castle", faith = "chapel", freedom = "gardens", family = "gardens", power = "castle", learning = "chapel", courage = "arena" }
local HAUNT_TEMPER = { warm = "market", proud = "castle", shy = "gardens", fiery = "arena", calculating = "market", cheerful = "theatre", stern = "chapel", curious = "baths" }
function M.hc_routine(n, sl)
	if sl >= 4 then
		if n.status == "spouse" or n.concubine then return HB.built("queens") and "queens" or "castle" end
		return "home"
	end
	local a = HAUNT_VALUE[n.value or ""] or "market"
	local b = HAUNT_TEMPER[n.temper or ""] or "gardens"
	local where = (sl == 1) and a or (sl == 3 and b or ((n.id % 2 == 0) and "market" or b))
	return CT.remap("capital", where, sl, n.id)
end

function M.people_at(loc)
	local out = {}
	local sl = math.min(S.slot, 5)
	local city = S.city or "vale"
	local home_here = M.has_home(city)
	for _, n in ipairs(S.npcs) do
		if n.alive and M.is_adult(n) and n.sched then
			local visiting = city == "east" and n.group == "royal" and n.role ~= "king" and IN.visiting()
			local touring = n.visit_city and n.visit_until and S.week <= n.visit_until
			local called = home_here and M.is_called(n) and (n.status == "lover" or n.status == "spouse")
			local where
			if n.keeper then
				-- Maelis keeps house wherever you are
				where = home_here and "home" or "tavern"
			elseif called then where = "home"
			elseif visiting then where = (n.role == "queen" or sl >= 4) and "home" or ({ "chapel", "market", "forest" })[sl]
			elseif touring then
				if n.visit_city == city then where = CT.remap(city, n.sched[sl] == "home" and "castle" or n.sched[sl], sl, n.id) end
			elseif city == "capital" and n.city == "capital" and S.realm and (n.status == "spouse" or n.concubine or (n.status == "lover" and not n.partner)) then
				where = M.hc_routine(n, sl)
			elseif (n.city or "vale") == city then
				if home_here and M.household_present(n, sl) and (n.status == "spouse" or n.status == "lover" or n.concubine or n.role == "steward") then
					where = "home"
				elseif n.role == "steward" and M.household_present(n, sl) then where = "home"
				else
					where = n.sched[sl]
					if n.id % 7 == S.week % 7 and sl == 2 then where = "market" end
					if where == "home" then where = nil end      -- at their own house, off the map
					where = CT.remap(city, where, sl, n.id)
				end
			end
			if where == loc then table.insert(out, n) end
		end
	end
	-- people the story needs are always findable, then those you know, then the highest born
	local KEY = { ruler = true, suspect = true, captain = true, guildmaster = true, priestess = true, innkeeper = true, duke = true }
	table.sort(out, function(a, b)
		local ca, cb = M.is_called(a), M.is_called(b)
		if ca ~= cb then return ca end
		local ka, kb = KEY[a.role or ""] or false, KEY[b.role or ""] or false
		if ka ~= kb then return ka end
		if (a.status == "lover" or a.status == "spouse") ~= (b.status == "lover" or b.status == "spouse") then return a.status == "lover" or a.status == "spouse" end
		if a.met ~= b.met then return a.met end
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.id < b.id
	end)
	-- the gallery scrolls, so a busy court or a full house can show everyone (within reason)
	while #out > 18 do table.remove(out) end
	return out
end

function M.arrive(loc)
	S.here = loc
	S.visit = { loc = loc, activity_done = false, talked = {}, acted = {} }
	local people = M.people_at(loc)
	for _, n in ipairs(people) do M.meet(n) end
	IT.on_arrive(people)
	M.story_on_visit(loc)
end

-- spend a time slot without visiting anywhere (travel)
function M.spend_slot()
	S.slot = S.slot + 1
	S.player.condition = clamp(S.player.condition - 4, 0, 100)
end

-- step back out without spending the slot (nothing was done here)
function M.go_back()
	S.here = nil
	S.visit = nil
end

function M.leave()
	S.here = nil
	S.visit = nil
	S.slot = S.slot + 1
	S.player.condition = clamp(S.player.condition - 4, 0, 100)
	return S.slot > S.slots_max
end

------------------------------------------------------------------------------
-- location activities
------------------------------------------------------------------------------
function M.rest()
	local p = S.player
	local mult = M.has_perk("second_wind") and 2 or 1
	p.condition = clamp(p.condition + 30 * mult, 0, 100)
	p.hp = math.min(M.maxhp(), p.hp + math.floor(M.maxhp() * 0.35 * mult))
	local extra = ""
	for _, n in ipairs(M.partners()) do
		if n.status == "spouse" then M.add_affection(n, 3); n.seen_week = S.week; extra = "\n" .. n.first .. " keeps you company." end
	end
	return "You rest by the hearth." .. extra
end

function M.pray()
	local p = S.player
	local mult = M.has_perk("second_wind") and 2 or 1
	p.condition = clamp(p.condition + 20 * mult, 0, 100)
	p.hp = math.min(M.maxhp(), p.hp + math.floor(M.maxhp() * 0.2 * mult))
	for _, n in ipairs(S.npcs) do if n.met and n.value == "faith" then M.add_respect(n, 2) end end
	M.gain_xp(5)
	return "Candlelight and quiet. You feel steadier.\nThe faithful of the Vale notice your devotion."
end

function M.trade_result(sum)
	local pay = math.floor(sum * 0.4 * (1 + M.stat("cha") * 0.03) * (M.has_perk("haggler") and 1.25 or 1))
	S.coin = S.coin + pay
	M.gain_xp(math.floor(3 + pay / 5))
	return pay
end

function M.labour_result(q)
	local pay = math.floor((4 + M.stat("str") * 0.8 + S.rank * 2) * (0.4 + q))
	S.coin = S.coin + pay
	S.player.condition = clamp(S.player.condition - 8, 0, 100)
	M.gain_xp(math.floor(3 + q * 6))
	return pay
end

function M.hunt_result(hits)
	local per = 1 + math.floor(M.stat("agi") * 0.35) + (M.has_perk("hunter") and 2 or 0)
	local pay = hits * per
	S.coin = S.coin + pay
	M.gain_xp(2 + hits)
	local herb = false
	if chance(0.35) then herb = true; table.insert(S.inventory.gifts, "herbs") end
	return pay, herb
end

function M.dice_result(won, bet)
	if won == true then S.coin = S.coin + bet; M.gain_xp(4)
	elseif won == false then S.coin = math.max(0, S.coin - bet) end
end

------------------------------------------------------------------------------
-- shop & gear
------------------------------------------------------------------------------
function M.price(cost) return math.floor(cost * (M.has_perk("haggler") and 0.9 or 1)) end

function M.owns(id)
	for _, x in ipairs(S.inventory.items) do if x == id then return true end end
	return false
end

function M.shop_items() return IT.stock(S.city or "vale") end

function M.buy_item(id)
	local it = D.ITEM_BY_ID[id]
	local c = M.price(it.cost)
	if S.coin < c then return false end
	S.coin = S.coin - c
	table.insert(S.inventory.items, id)
	local cur = S.player.equip[it.slot]
	if not cur or D.ITEM_BY_ID[cur].cost < it.cost then S.player.equip[it.slot] = id end
	return true
end

function M.buy_gift(id)
	local c = M.price(D.GIFT_BY_ID[id].cost)
	if S.coin < c then return false end
	S.coin = S.coin - c
	table.insert(S.inventory.gifts, id)
	return true
end

function M.buy_potion()
	local c = M.price(15)
	if S.coin < c then return false end
	S.coin = S.coin - c
	S.inventory.potions = S.inventory.potions + 1
	return true
end

function M.equip(id)
	S.player.equip[D.ITEM_BY_ID[id].slot] = id
	S.player.hp = math.min(S.player.hp, M.maxhp())
end
function M.unequip(slot) S.player.equip[slot] = nil; S.player.hp = math.min(S.player.hp, M.maxhp()) end

function M.give_item(id)
	if M.owns(id) then return end
	table.insert(S.inventory.items, id)
	local it = D.ITEM_BY_ID[id]
	local cur = S.player.equip[it.slot]
	if not cur or (D.ITEM_BY_ID[cur].atk or 0) + (D.ITEM_BY_ID[cur].def or 0) < (it.atk or 0) + (it.def or 0) then S.player.equip[it.slot] = id end
end

------------------------------------------------------------------------------
-- quests (guild) & combat
------------------------------------------------------------------------------
-- the guild board: three contracts a week. 1.3: foes have fixed levels, so the board picks the foes to
-- suit you - Routine from below your level, Dangerous at it, Deadly above it - and never pumps a wolf up.
M.GRADES = {
	{ id = "routine", name = "Routine", stars = 1, pay = 1 },
	{ id = "dangerous", name = "Dangerous", stars = 2, pay = 1.25 },
	{ id = "deadly", name = "Deadly", stars = 3, pay = 1.6 },
}
local GRADE_IX = { routine = 1, dangerous = 2, deadly = 3 }
-- how a foe of this level reads against a fighter of that one
function M.grade_for(foe_level, level)
	local d = foe_level - level
	if d <= -1 or foe_level <= 1 then return "routine" elseif d <= 1 then return "dangerous" end
	return "deadly"
end
-- the level band each grade looks in
local function band(gid, L)
	if gid == "routine" then return math.max(1, L - math.max(3, math.floor(L / 3))), L - 1 end
	if gid == "dangerous" then return L, L + 1 end
	return L + 2, L + 2 + math.max(1, math.floor(L / 6))
end
function M.contract_offers(level)
	level = level or S.player.level
	local out, used = {}, {}
	for gi, g in ipairs(M.GRADES) do
		if gi < 3 or level >= 3 then
			local lo, hi = band(g.id, level)
			local pool, best, bestd = {}, {}, 999
			for _, q in ipairs(D.QUESTS) do
				local fl = D.ENEMIES[q.foe].level
				if not used[q.id] then
					if fl >= lo and fl <= hi then table.insert(pool, q) end
					-- nothing in the band: the nearest foes to it
					local dd = fl < lo and lo - fl or (fl > hi and fl - hi or 0)
					if dd < bestd then bestd = dd; best = { q } elseif dd == bestd then table.insert(best, q) end
				end
			end
			if #pool == 0 then pool = best end
			local q = pool[math.random(#pool)]
			if q then
				used[q.id] = true
				local foe = D.ENEMIES[q.foe]
				local P = foe.level
				-- the grade is honest: it says how this foe reads against you, whatever band it came from
				local gid = M.grade_for(P, level)
				local gg = M.GRADES[GRADE_IX[gid]]
				table.insert(out, {
					id = q.id, name = q.name, foe = q.foe, tier = foe.tier, loot = gid == "deadly" and q.loot or nil, grade = gid, stars = gg.stars, power = P, foe_name = foe.name,
					coin = math.floor((10 + P * 7 + rnd(0, 6)) * gg.pay * (S.realm and S.realm.reign and HB.contract_mult() or 1)), renown = math.floor((1 + P * 0.8) * gg.pay), xp = math.floor((15 + P * 9) * gg.pay),
				})
			end
		end
	end
	table.sort(out, function(x, y) return x.power < y.power end)
	return out
end
function M.roll_quests()
	S.quests = M.contract_offers(S.player.level)
end

local INTENTS = { "attack", "attack", "heavy", "guard" }
-- foe strength by power (tuned with tests/combat_curve.lua)
local T = { hp0 = 26, hp1 = 16, hp2 = 0.45, atk0 = 6, atk1 = 2.7, armour = 15 }
M.TUNE = T
M.INTENT_TEXT = { attack = "readies an attack", heavy = "winds up a HEAVY blow", guard = "raises a guard" }

-- a foe's strength is its power: roughly the level of fighter it would be an even match for
function M.enemy_stats(foe, power)
	local P = math.max(1, power or (D.ENEMIES[foe].tier * 2 - 1))
	return { hp = math.floor(T.hp0 + P * T.hp1 + P * P * T.hp2), atk = math.floor(T.atk0 + P * T.atk1), def = math.floor(P * 0.5), power = P }
end
function M.combat_power(foe, ctx)
	if ctx.power then return ctx.power end
	-- 1.3: a foe is as strong as it is. Contracts and favours meet the beast's own level; only the
	-- matched fights (the pit, the lists, a rival who trains as you do) set their own power.
	if ctx.quest then return ctx.quest.power or D.ENEMIES[foe].level end
	local tier = ctx.tier or D.ENEMIES[foe].tier
	local base = tier * 2 - 1
	if ctx.kind == "spar" or ctx.kind == "duel" or ctx.kind == "story" then return base end
	if ctx.kind == "rival" then return math.max(base, S.player.level - 2) end
	return math.max(base, D.ENEMIES[foe].level or 1)
end

function M.start_combat(foe, ctx)
	ctx = ctx or {}
	local P = M.combat_power(foe, ctx)
	local es = M.enemy_stats(foe, P)
	ctx.vet = math.max(0, P - (S.player.level or 1))
	ctx.power = P
	local name = ctx.name or (ctx.quest and ctx.quest.foe_name) or D.ENEMIES[foe].name
	S.combat = {
		foe = foe, name = name, vet = ctx.vet, power = P,
		ehp = es.hp, emax = es.hp, atk = es.atk, def = es.def,
		intent = pick(INTENTS), turn = 1, ctx = ctx,
	}
end

local function attack_power()
	local cls = D.CLASS_BY_ID[S.player.class]
	local w = S.player.equip.main and D.ITEM_BY_ID[S.player.equip.main]
	return M.eff(cls.attack) * 1.6 + (w and w.atk or 0) * 1.4 + S.player.level * 0.6
end
local function defence() return gear_bonus("def") + M.stat("endu") * 0.35 end

function M.combat_move(move, crit)
	local c = S.combat
	if not c then return { dealt = 0, taken = 0, over = true, won = false, text = "", ctx = { kind = "none" } } end
	local p = S.player
	local ev = { dealt = 0, taken = 0, crit = false }
	local intent = c.intent
	local inc = (intent == "heavy" and 2) or (intent == "guard" and 0) or 1
	local text
	if move == "strike" then
		local dmg = attack_power() * 1.4 + rnd(0, 4) + (M.has_perk("brawler") and 3 or 0) - c.def
		if crit then dmg = dmg * 1.7; ev.crit = true end
		if intent == "guard" then dmg = dmg * 0.35 end
		dmg = math.max(1, math.floor(dmg))
		ev.dealt = dmg
		text = (crit and "CRITICAL! " or "") .. "You strike for " .. dmg .. "."
	elseif move == "guard" then
		inc = inc * 0.2
		local counter = intent == "heavy" and math.floor(attack_power() * 2) or math.floor(M.eff("endu") * 0.6)
		ev.dealt = counter
		text = intent == "heavy" and ("You catch the heavy blow and riposte for " .. counter .. "!") or "You hold your guard."
	elseif move == "trick" then
		if chance(0.3 + M.eff("cun") * 0.055) then
			local dmg = math.floor(M.eff("cun") * 3.2 + rnd(0, 4))
			if intent == "guard" then dmg = math.floor(dmg * 1.6) end
			ev.dealt = dmg; inc = inc * 0.5
			text = "A feint, a kick of dust - it works! " .. dmg .. " damage."
		else
			inc = inc * 1.3
			text = "Your trick fails and leaves you open."
		end
	elseif move == "potion" then
		if S.inventory.potions <= 0 then return { dealt = 0, taken = 0, text = "No draughts left." } end
		S.inventory.potions = S.inventory.potions - 1
		local h = math.floor(M.maxhp() * 0.45)
		p.hp = math.min(M.maxhp(), p.hp + h)
		text = "You gulp a healing draught (+" .. h .. ")."
	elseif move == "flee" then
		local ctx = c.ctx
		S.combat = nil
		if ctx.kind ~= "spar" then M.gain_renown(-1) end
		if ctx.kind == "trouble" then
			return { dealt = 0, taken = 0, over = true, won = false, fled = true, ctx = ctx, text = "You withdraw to fight another day.\n\n" .. M.reign.trouble_fought(ctx, false) }
		end
		return { dealt = 0, taken = 0, over = true, won = false, fled = true, text = "You withdraw to fight another day.", ctx = ctx }
	end
	c.ehp = c.ehp - ev.dealt
	if c.ehp <= 0 then
		ev.over = true; ev.won = true; ev.ctx = c.ctx; ev.text = text
		S.combat = nil
		return ev
	end
	-- armour turns blows aside but never makes you untouchable
	local d = defence()
	local taken = (c.atk + rnd(0, 2 + math.floor((c.power or 1) / 2))) * (1 - d / (d + T.armour)) * inc
	if M.has_perk("thick_skin") then taken = taken * 0.8 end
	taken = math.max(0, math.floor(taken))
	p.hp = p.hp - taken
	ev.taken = taken
	if taken > 0 then text = text .. "\nThe " .. c.name .. " hits you for " .. taken .. "."
	elseif intent == "guard" then text = text .. "\nThe " .. c.name .. " was guarding." end
	if p.hp <= 0 then
		p.hp = 1; p.condition = math.max(0, p.condition - 40)
		local ctx = c.ctx
		S.combat = nil
		if ctx.kind == "spar" or ctx.kind == "pit" or ctx.kind == "tourney" then
			return { dealt = ev.dealt, taken = taken, over = true, won = false, text = text .. "\n\n" .. (ctx.kind == "spar" and "You yield. A good lesson all the same." or "You go down in the sand. The crowd boos, then forgets you."), ctx = ctx }
		end
		if ctx.kind == "trouble" then
			return { dealt = ev.dealt, taken = taken, over = true, won = false, ctx = ctx, text = text .. "\n\n" .. M.reign.trouble_fought(ctx, false) }
		end
		local lost = math.floor(S.coin * 0.2)
		S.coin = S.coin - lost
		M.gain_renown(-2)
		return { dealt = ev.dealt, taken = taken, over = true, won = false, ctx = ctx,
			text = text .. "\n\nYou are beaten and left in the dirt. You lose " .. lost .. " coin." }
	end
	c.turn = c.turn + 1
	c.intent = pick(INTENTS)
	ev.text = text
	return ev
end

function M.combat_reward(ctx)
	local lines = {}
	if ctx.kind == "quest" then
		local q = ctx.quest
		S.coin = S.coin + q.coin
		M.gain_renown(q.renown)
		S.quests_done = S.quests_done + 1
		table.insert(lines, "+" .. q.coin .. " coin   +" .. q.renown .. " renown   +" .. q.xp .. " XP")
		if q.loot and not M.owns(q.loot) then
			M.give_item(q.loot); table.insert(lines, "Found: " .. D.ITEM_BY_ID[q.loot].name .. "!")
		end
		for _, n in ipairs(S.npcs) do
			if n.met and n.alive then M.add_respect(n, (n.temperament == "fiery" or n.value == "courage") and 4 or 1) end
		end
		M.gain_xp(q.xp)
		log("Completed '" .. q.name .. "'.", "good")
	elseif ctx.kind == "spar" then
		M.gain_xp(10)
		table.insert(lines, "+10 XP")
	elseif ctx.kind == "pit" then
		local purse = 25 + (ctx.tier or 2) * 12
		S.coin = S.coin + purse
		M.gain_renown(2); M.gain_xp(20)
		table.insert(lines, "The crowd roars your name.  +" .. purse .. " coin   +2 renown   +20 XP")
	elseif ctx.kind == "tourney" then
		local purse = 60 + (ctx.tier or 2) * 20
		S.coin = S.coin + purse
		M.gain_renown(5); M.gain_xp(25)
		if ctx.house and S.realm then M.realm.opinion(ctx.house, 6, "You won their tourney") end
		table.insert(lines, "You take the champion's purse.  +" .. purse .. " coin   +5 renown")
	elseif ctx.kind == "trouble" then
		table.insert(lines, M.reign.trouble_fought(ctx, true))
	elseif ctx.kind == "rival" then
		local r = S.npcs[S.rival]
		M.gain_renown(5); M.gain_xp(30)
		r.humbled = S.week + 6
		M.add_respect(r, 15)
		table.insert(lines, r.first .. " yields.  +6 renown  +40 XP")
		log("You bested your rival " .. r.first .. " in a duel.", "good")
	elseif ctx.kind == "request" then
		local n = S.npcs[ctx.npc]
		local pay = math.floor((8 + n.rank * 4) * (1 + 0.06 * (ctx.vet or 0)))
		S.coin = S.coin + pay
		M.complete_request(n)
		table.insert(lines, n.first .. " will be glad to hear it.  +" .. pay .. " coin")
	elseif ctx.kind == "story" then
		table.insert(lines, M.story_fight_won())
	end
	return table.concat(lines, "\n")
end

------------------------------------------------------------------------------
-- personal requests
------------------------------------------------------------------------------
local FOES_FOR_REQ = { "wolf", "bandit", "boar" }
function M.maybe_request(n)
	if n.request or n.affection < 25 or (n.done_requests or 0) >= 2 then return nil end
	if #M.open_requests() >= 3 or not chance(0.3) then return nil end
	local k = pick({ "gift", "deliver", "slay", "loan" })
	local r = { kind = k, week = S.week }
	if k == "gift" then
		r.gift = pick(D.GIFTS).id
		r.text = "Could you find me " .. D.GIFT_BY_ID[r.gift].name:lower() .. "? I haven't a moment to spare. The market sells it."
	elseif k == "deliver" then
		local others = {}
		for _, o in ipairs(S.npcs) do if o ~= n and M.is_adult(o) and o.alive and o.rank <= 3 then table.insert(others, o) end end
		local o = pick(others)
		r.to = o.id
		r.text = "Would you take this letter to " .. M.full_name(o) .. " (" .. o.prof:lower() .. ")? Discreetly."
	elseif k == "slay" then
		r.foe = pick(FOES_FOR_REQ)
		r.text = "A " .. D.ENEMIES[r.foe].name:lower() .. " has been troubling folk in Hollow Wood. Would you deal with it?"
	else
		r.amount = 10 + n.rank * 8
		r.text = "I'm ashamed to ask... could you lend me " .. r.amount .. " coin? I'll repay you."
	end
	n.request = r
	return r
end

function M.accept_request(n)
	local r = n.request
	if not r then return "They've already moved on.", false end
	if r.kind == "loan" then
		if S.coin < r.amount then return "You don't have " .. r.amount .. " coin.", false end
		S.coin = S.coin - r.amount
		M.add_affection(n, 10); n.trust = clamp(n.trust + 10, 0, 100)
		M.gain_xp(10)
		table.insert(S.events, { kind = "repay", npc = n.id, week = S.week + 4, amount = r.amount })
		n.request = nil
		n.done_requests = (n.done_requests or 0) + 1
		return n.first .. " takes the coin gratefully. \"Four weeks. You have my word.\"", true
	end
	r.accepted = true
	log("Request from " .. n.first .. ": " .. r.text, "quest")
	return "You promise to help.", true
end

function M.decline_request(n)
	n.request = nil
	M.add_affection(n, -3)
end

function M.complete_request(n)
	if not n.request then return end
	M.add_affection(n, 15)
	n.trust = clamp(n.trust + 12, 0, 100)
	M.add_respect(n, 6)
	M.gain_xp(15 + n.rank * 4)
	M.gain_renown(1)
	n.request = nil
	n.done_requests = (n.done_requests or 0) + 1
	log("You helped " .. n.first .. ".", "good")
end

function M.request_progress(n)
	local out = {}
	for _, o in ipairs(S.npcs) do
		if o.request and o.request.accepted and o.request.kind == "deliver" and o.request.to == n.id then
			M.add_affection(n, 4)
			table.insert(out, "You hand " .. n.first .. " the letter from " .. o.first .. ".")
			M.complete_request(o)
		end
	end
	local r = n.request
	if r and r.accepted and r.kind == "gift" then
		for i, g in ipairs(S.inventory.gifts) do
			if g == r.gift then
				table.remove(S.inventory.gifts, i)
				table.insert(out, "You give " .. n.first .. " the " .. D.GIFT_BY_ID[g].name:lower() .. " they asked for.")
				M.complete_request(n)
				break
			end
		end
	end
	return out
end

function M.open_requests()
	local out = {}
	for _, n in ipairs(S.npcs) do if n.request and n.request.accepted then table.insert(out, n) end end
	return out
end

------------------------------------------------------------------------------
-- romance
------------------------------------------------------------------------------
-- a widow is free: her dead husband no longer binds her
function M.free_widow(n)
	if n.partner then
		local o = S.npcs[n.partner]
		if o and not o.alive then n.partner = nil; n.married = false; n.widowed = true end
	end
end
-- a marriage of state: royals, the great houses, foreign crowns. Politics outweighs a jealous heart.
function M.political(n) return n.royal or n.duchy or n.foreign or n.group == "aelthir" or n.group == "royal" or (n.rank or 1) >= 5 end

function M.romance_options(n)
	M.free_widow(n)
	local o = {}
	local function add(id, label, ok, why) table.insert(o, { id = id, label = label, enabled = ok, why = why }) end
	local partner = n.status == "lover" or n.status == "spouse"
	local dt, bed = M.date_time(), M.bed_time()
	if M.compatible(n) and not partner then
		add("flirt", "Flirt", n.affection >= 12, "Get to know them first")
		add("date", "Ask on a date", dt and n.affection >= 30 and n.attraction >= 25,
			dt and "Needs affection 30+, attraction 25+" or "Dates are for the afternoon, evening or night")
	end
	if n.status == "lover" then
		if n.role == "princess" and not (S.realm and S.realm.reign) then add("royal_hand", "Ask the King for her hand", true)
		elseif S.realm and (n.duchy or n.foreign or n.role == "elf_princess") then
			local needs = RM.match_needs(n)
			add("match", "Ask her house for her hand", #needs == 0 and RM.actions_left() > 0, #needs > 0 and needs[1] or "No realm actions left this season")
		else
			local full = #M.spouses() >= RM.MAX_WIVES
			add("propose", "Propose marriage", n.affection >= 65 and n.trust >= 55 and not full, full and "You have four wives already" or "Needs affection 65+, trust 55+")
		end
		if (S.act or 1) >= 2 and not n.concubine then
			local ok, why = RM.can_concubine(n)
			if why ~= nil or ok then add("concubine", "Take her into your household as concubine", ok, why) end
		end
	end
	-- a visitor you're fond of: ask her to make this town her home
	if VI.can_ask_stay(n) then
		add("stay", "Ask " .. (n.sex == "f" and "her" or "him") .. " to stay on in " .. CT.name(n.city), true)
	end
	if partner then
		if n.status == "spouse" or n.status == "lover" then
			add("date", "Take them out", dt, "Dates are for the afternoon, evening or night")
		end
		add("night", S.slot >= 4 and "Spend the night" or ("Steal away together this " .. M.daypart()), bed, "")
		-- a commoner doesn't risk his head over a princess's belly; a governor might
		local royal_risk = n.role == "princess" and n.status ~= "spouse" and S.act < 2
		if n.sex ~= S.player.sex and not royal_risk then
			local mother = n.sex == "f" and n or S.player
			local why
			if not bed then why = "Evening or night"
			elseif n.pregnant or S.player.pregnant then why = "Already expecting"
			elseif M.recovering(mother) then why = "Recovering from the last birth: " .. M.weeks_text(mother.recover_until - S.week)
			elseif not M.fertile(mother) then why = (mother == n and n.first or "You") .. " can no longer have children"
			elseif n.tried_week == S.week then why = "Once a " .. (S.act >= 2 and "season" or "week") end
			add("child", "Try for a child", why == nil, why)
		elseif n.status == "spouse" then
			add("adopt", "Adopt a foundling (30c)", S.coin >= 30, "Not enough coin")
		end
		-- ask a lover to come and live in another of your towns (she may say no)
		if (S.act or 1) >= 2 and not n.keeper then
			local can = false
			for _, c in ipairs({ "vale", "east", "capital" }) do if c ~= n.city and M.has_home(c) then can = true end end
			if can then add("move", "Ask " .. (n.sex == "m" and "him" or "her") .. " to come and live with you", n.asked_move ~= S.week, "Asked already this season") end
		end
		add("end", "End the relationship", true)
	end
	return o
end

function M.romance(n, kind)
	n.seen_week = S.week
	if kind == "stay" then return VI.ask_stay(n) end
	local hb = (M.has_perk("heartbreaker") and 0.2 or 0) + (S.act >= 2 and 0.25 or 0)
	if kind == "flirt" then
		local p = M.potential(n)
		if chance(0.25 + p / 120 + hb) then
			n.attraction = clamp(n.attraction + rnd(6, 11), 0, 100)
			M.add_affection(n, 3)
			if n.status == "acquaintance" or n.status == "friend" then n.status = "flirting" end
			return n.first .. " laughs and holds your gaze a moment too long.", "love"
		end
		M.add_affection(n, -4)
		local why = M.barrier(n) > 0 and "\n(Your station is far beneath theirs.)" or (M.scandal(n) > 0 and "\n(They are spoken for.)" or "")
		return n.first .. " gives you a polite, cool smile." .. why, "bad"
	elseif kind == "date" and (n.status == "lover" or n.status == "spouse") then
		M.add_affection(n, 6); n.attraction = clamp(n.attraction + 3, 0, 100); M.gain_xp(6)
		return M.pick({ "You ride out to the river and lose the afternoon there.", "Supper by the fire, just the two of you.",
			"A long walk, and longer talk. " .. n.first .. " doesn't let go of your hand." }), "love"
	elseif kind == "date" then
		local p = M.potential(n)
		if chance(0.25 + p / 100 + hb) then
			n.dates = n.dates + 1
			n.attraction = clamp(n.attraction + 6, 0, 100)
			M.add_affection(n, 8)
			M.gain_xp(10)
			if n.dates >= 2 and p >= 45 then
				n.status = "lover"
				n.promised = n.monogamous and #M.partners() == 1
				local affair = n.partner and ("\n\nThis is an affair. Their " .. (n.married and "spouse" or "partner") .. " must not find out.") or ""
				log("You and " .. M.full_name(n) .. " became lovers.", "love")
				if n.group == "royal" then
					affair = "\n\nThis is the most dangerous secret in the realm. Keep the court from whispering: cunning, charm, friends at court and the King's own goodwill all help."
				end
				local opening = S.slot >= 4 and "A walk by the river turns into a long evening, and the evening into a night spent together."
					or ("A " .. M.daypart() .. " walk by the river ends behind a closed door, the shutters drawn against the light.")
				return opening .. "\n\n[ the scene fades ]\n\n" .. n.first .. " is now your lover." .. affair, "love", "ev_romance"
			end
			return "The " .. M.daypart() .. " goes beautifully. " .. n.first .. " wants to see you again.", "love"
		end
		M.add_affection(n, -3)
		return "The " .. M.daypart() .. " is awkward. " .. n.first .. " leaves early.", "bad"
	elseif kind == "propose" then
		local others = M.spouses()
		if n.partner and n.married then return n.first .. " is still married. They won't leave their spouse - not yet.", "bad" end
		if #others >= RM.MAX_WIVES then return "You already have four wives.", "bad" end
		-- 1.3.1: a commoner's marriage is one man and one woman; a lord's house has room for four wives.
		-- From Act 2 a woman marries into the house knowing that, and the wives who wanted you alone sulk.
		local lord = (S.act or 1) >= 2 or (M.political(n) and S.realm ~= nil)
		if not lord then
			local blocked = n.monogamous and #others > 0
			for _, s in ipairs(others) do if s.monogamous then blocked = true end end
			if blocked then M.add_affection(n, -8); return n.first .. " will not share a marriage." .. (#others > 0 and "\n\n(A lord may keep up to four wives. A commoner may not.)" or ""), "bad" end
		else
			for _, s in ipairs(others) do if s.monogamous then M.add_affection(s, -8) end end
		end
		if chance(M.potential(n) / 100 + 0.1) then
			n.status = "spouse"
			if (S.act or 1) >= 2 and M.has_home(M.seat()) then n.city = M.seat(); n.moved_by_player = true end
			if n.partner then
				local old = S.npcs[n.partner]
				if old then old.partner = nil; old.married = false; M.add_affection(old, -40); old.grudge = true end
				n.partner = nil
			end
			n.married = true
			if S.realm and S.realm.reign then n.wed_reign = true end
			M.gain_renown(4)
			if n.rank > S.rank then
				local nr = math.min(4, n.rank)
				if nr > S.rank then S.rank = nr; log("Marriage raises you to " .. D.RANKS[S.rank] .. ".", "level") end
			end
			log("You married " .. M.full_name(n) .. ".", "love")
			if n.role == "elf_queen" then
				if S.war then S.war.aelthir = math.min(100, (S.war.aelthir or 0) + 30) end
				IN.push("ending", { id = "aelthir" })
				return "Sylvaine says yes.\n\nYou are wed under the silver trees of Aelthir, by moonlight, in a rite no human has spoken in a thousand years.", "love", "ev_wedding"
			end
			local where = ({ east = "in the temple at Greywatch", capital = "in the cathedral of Highcrown" })[S.city or "vale"] or
				(CT.LIGHT[S.city or ""] and ("at " .. CT.LIGHT[S.city].seat) or "at the Chapel of the Dawn")
			return n.first .. " says yes!\n\nThe wedding is held " .. where .. " within the week. Half the land comes, and the other half gossips about it.", "love", "ev_wedding"
		end
		M.add_affection(n, -5)
		return n.first .. " turns you down, gently." .. (M.barrier(n) > 0 and " Their family expects a better match." or " They aren't ready."), "bad"
	elseif kind == "royal_hand" then
		return IN.ask_hand(n)
	elseif kind == "match" then
		return RM.match(n)
	elseif kind == "concubine" then
		return RM.take_concubine(n)
	elseif kind == "night" then
		if n.group == "royal" and n.status == "lover" and (n.role == "queen" or n.role == "king") then IN.add_suspicion(1) end
		M.add_affection(n, 5)
		n.attraction = clamp(n.attraction + 2, 0, 100)
		S.player.condition = clamp(S.player.condition + 15, 0, 100)
		return (S.slot >= 4 and "You spend the night together." or ("You steal an hour together this " .. M.daypart() .. ", the shutters drawn.")) .. "\n\n[ the scene fades ]", "love"
	elseif kind == "child" then
		M.add_affection(n, 4)
		n.tried_week = S.week
		local base = M.has_perk("hearth") and 0.40 or 0.20
		if chance(base + M.eff("endu") * 0.01) then
			local due = S.week + 36
			if n.sex == "f" then n.pregnant = { with = "P", due = due } else S.player.pregnant = { with = n.id, due = due } end
			log((n.sex == "f" and (n.first .. " is") or "You are") .. " expecting a child.", "love")
			local affair = (n.group == "royal") and IN.on_conceive(n) or ((n.married and n.status ~= "spouse") and "\n\nThere will be questions about the father." or "")
			return "[ the scene fades ]\n\nWeeks later the news comes: " .. (n.sex == "f" and (n.first .. " is") or "you are") ..
				" with child. Due in " .. (S.act >= 2 and "three seasons." or "about nine months.") .. affair, "love"
		end
		return "[ the scene fades ]\n\nNo child this time.", "info"
	elseif kind == "adopt" then
		S.coin = S.coin - 30
		local c = new_child(n, { id = "P" }, n.house); c.age = rnd(1, 6); c.adopted = true
		table.insert(S.player_children, c.id); table.insert(n.children, c.id)
		log("You and " .. n.first .. " adopted " .. c.first .. ".", "love")
		return "You and " .. n.first .. " take in " .. c.first .. ", a foundling from the chapel.", "love"
	elseif kind == "end" then
		local was = n.status
		n.status = "ex"
		M.add_affection(n, -35)
		n.trust = clamp(n.trust - 20, 0, 100)
		if was == "spouse" then n.married = false; M.gain_renown(-3) end
		log("You ended things with " .. M.full_name(n) .. ".", "bad")
		return "It is over between you and " .. n.first .. ".", "bad"
	end
	return "", "info"
end

function M.give_gift(n, gi)
	local g = S.inventory.gifts[gi]
	if not g then return "You rummage in your bag but find nothing.", "info" end
	table.remove(S.inventory.gifts, gi)
	n.seen_week = S.week
	local name = D.GIFT_BY_ID[g].name:lower()
	n.known_gift = n.known_gift or {}
	if n.royal and g ~= n.gift_hate then M.add_favour(g == n.gift_love and 3 or 1) end
	if g == n.gift_love then
		M.add_affection(n, 18); n.known_gift[g] = "love"
		return n.first .. " gasps. \"How did you know? I adore " .. name .. "!\"", "love"
	elseif g == n.gift_like then
		M.add_affection(n, 9); n.known_gift[g] = "like"
		return n.first .. " smiles. \"That's thoughtful of you.\"", "good"
	elseif g == n.gift_hate then
		M.add_affection(n, -8); n.known_gift[g] = "hate"
		return n.first .. " forces a smile. It is clearly not to their taste.", "bad"
	end
	M.add_affection(n, 4); n.known_gift[g] = "ok"
	return n.first .. " accepts the " .. name .. " politely.", "info"
end

------------------------------------------------------------------------------
-- ranks
------------------------------------------------------------------------------
function M.patron()
	local best
	for _, n in ipairs(S.npcs) do
		if n.met and n.rank >= 4 and (not best or n.respect > best.respect) then best = n end
	end
	return best
end

function M.rank_goals()
	local p = S.player
	if S.rank == 1 then
		return { { "Reach level 3 (now " .. p.level .. ")", p.level >= 3 }, { "Complete 2 guild quests (" .. S.quests_done .. "/2)", S.quests_done >= 2 } }
	elseif S.rank == 2 then
		local pt = M.patron()
		local ptxt = pt and ("A patron: " .. M.full_name(pt) .. "'s respect " .. pt.respect .. "/50") or "Win a patron (meet the gentry at the castle)"
		return { { "Renown 40 (now " .. S.renown .. ")", S.renown >= 40 }, { "Reach level 6 (now " .. p.level .. ")", p.level >= 6 }, { ptxt, pt ~= nil and pt.respect >= 50 } }
	elseif S.rank == 3 then
		return { { "Renown 90 (now " .. S.renown .. ")", S.renown >= 90 }, { "300 coin to buy a holding (" .. S.coin .. ")", S.coin >= 300 },
			{ "...or earn a land grant from the Baroness", S.story.flags.granted == true }, { "...or marry into the gentry", false } }
	end
	return { { "Nobility lies beyond this year's tale.", false } }
end

function M.rank_check()
	if S.rank >= 4 then return false end
	local goals = M.rank_goals()
	local ok
	if S.rank == 3 then
		ok = (goals[1][2] and goals[2][2]) or goals[3][2]
		if ok and not goals[3][2] then S.coin = S.coin - 300 end
	else
		ok = true
		for _, g in ipairs(goals) do if not g[2] then ok = false end end
	end
	if ok then
		S.rank = S.rank + 1
		M.gain_renown(3)
		log("You are now " .. (S.rank == 2 and "an " or "a ") .. D.RANKS[S.rank] .. "!", "level")
		M.roll_quests()
		return true
	end
	return false
end

------------------------------------------------------------------------------
-- end of week
------------------------------------------------------------------------------
function M.weeks_text(w)
	if S.act >= 2 then local s = math.max(1, math.ceil(w / 13)); return s .. (s == 1 and " more season" or " more seasons") end
	return w .. (w == 1 and " more week" or " more weeks")
end

-- a mother can't conceive again for a year after a birth
M.RECOVERY_WEEKS = 52
function M.recovering(n) return n.recover_until and S.week < n.recover_until end
-- fertility fades with age (long-lived races keep it far longer)
local FERTILE_UNTIL = { human = 44, halfling = 46, orc = 44, dwarf = 120, elf = 600, fae = 400 }
function M.fertile(n)
	if n.sex ~= "f" then return true end
	return (n.age or 30) <= (FERTILE_UNTIL[n.race] or 44)
end

local function births()
	local p = S.player
	local function deliver(other)
		if other.sex == "f" then other.recover_until = S.week + M.RECOVERY_WEEKS else p.recover_until = S.week + M.RECOVERY_WEEKS end
		local c = new_child(other, { id = "P" }, other.house)
		c.parents = { "P", other.id }
		table.insert(other.children, c.id); table.insert(S.player_children, c.id)
		log("A child is born: " .. c.first .. ", to you and " .. other.first .. ".", "love")
		if S.realm and other.status ~= "spouse" and not other.royal then
			table.insert(S.realm.events, { kind = "acknowledge", child = c.id, mother = other.id })
		end
		c.city = other.city
		local title, text = IN.on_birth(c, other)
		M.queue_scene("ev_birth", title or "A child is born", text or (other.first .. " is delivered of a healthy " .. (c.sex == "m" and "son" or "daughter") ..
			". You name " .. (c.sex == "m" and "him " or "her ") .. c.first .. "."), "love")
		if title then return end
		if other.married and other.status ~= "spouse" and other.partner then
			local sp = S.npcs[other.partner]
			if sp and chance(0.5) then
				sp.grudge = true; M.add_affection(sp, -50); M.gain_renown(-6)
				log(sp.first .. " suspects the child is yours. Scandal! (-6 renown)", "bad")
			end
		end
	end
	if p.pregnant and S.week >= p.pregnant.due then deliver(S.npcs[p.pregnant.with]); p.pregnant = nil end
	for _, n in ipairs(S.npcs) do
		if n.pregnant and S.week >= n.pregnant.due then
			if n.pregnant.with == "P" then deliver(n)
			else
				local o = S.npcs[n.pregnant.with]
				if o then
					local c = new_child(n, o, n.house)
					n.recover_until = S.week + M.RECOVERY_WEEKS
					table.insert(n.children, c.id); table.insert(o.children, c.id)
					if n.met then log(n.first .. " and " .. o.first .. " welcome a baby, " .. c.first .. ".", "info") end
				end
			end
			n.pregnant = nil
		end
	end
end

local function jealousy()
	local partners = M.partners()
	if #partners < 2 then return end
	local lovers, spouses = 0, 0
	for _, n in ipairs(partners) do if n.status == "lover" then lovers = lovers + 1 else spouses = spouses + 1 end end
	local hide = M.eff("cun") * 0.02 + (M.has_perk("discreet") and 0.12 or 0)
	for _, n in ipairs(partners) do
		local others
		if n.status == "spouse" and (S.act or 1) >= 2 then
			-- a lord's wives accept each other and the concubines; a mistress on the side is another matter
			others = 0
			for _, o in ipairs(partners) do if o.status == "lover" and not o.concubine then others = others + 1 end end
		elseif n.status == "spouse" then others = lovers + spouses - 1  -- a monogamous spouse minds anyone else
		elseif n.concubine then others = 0                               -- she knows the household she joined
		elseif n.promised then others = lovers + spouses - 1             -- she was told she was the only one
		else others = 0 end                                              -- lovers know they aren't exclusive
		if n.monogamous and others > 0 and chance(0.07 * others - hide) then
			M.add_affection(n, -15); n.trust = clamp(n.trust - 15, 0, 100)
			if n.affection < 5 then
				if n.status == "spouse" then n.married = false end
				n.status = "ex"; n.grudge = true
				log(n.first .. " has had enough of sharing you, and leaves.", "bad")
			else
				log(n.first .. " found out about the others. It will take time to mend.", "bad")
			end
		end
	end
end

local function affairs()
	for _, n in ipairs(M.partners()) do
		if n.partner and n.status == "lover" and n.group ~= "royal" then
			local sp = S.npcs[n.partner]
			if sp and chance(0.08 + n.jealousy / 1000 - M.eff("cun") * 0.01 - (M.has_perk("discreet") and 0.06 or 0)) then
				sp.met = true; sp.grudge = true; M.add_affection(sp, -60); M.gain_renown(-4)
				if chance(0.5) then
					n.partner = nil; n.married = false; sp.partner = nil; sp.married = false
					log(sp.first .. " caught you with " .. n.first .. ". Their marriage is over. (-4 renown)", "bad")
				else
					log(sp.first .. " caught you with " .. n.first .. ". You've made an enemy. (-4 renown)", "bad")
				end
			end
		end
	end
end

local function npc_life()
	if not M.has_perk("devoted") then
		for _, n in ipairs(M.partners()) do
			if n.seen_week < S.week - 1 then M.add_affection(n, -3) end
			if n.status == "lover" and n.affection < 10 then
				n.status = "ex"; log(n.first .. " grew tired of waiting for you and ended things.", "bad")
			end
		end
	end
	local function new_couple()
		local singles = {}
		for _, n in ipairs(S.npcs) do
			if n.alive and M.is_adult(n) and not n.partner and n.status ~= "spouse" and n.role ~= "ruler" and n.role ~= "housekeeper" and not n.royal
				and not (n.status == "lover" and n.affection >= 30) then table.insert(singles, n) end
		end
		shuffle(singles)
		for i = 1, #singles do
			for j = i + 1, #singles do
				local a, b = singles[i], singles[j]
				if compatible_pair(a, b) and math.abs(a.rank - b.rank) <= 1 then
					link_couple(a, b, false)
					local l = (a.status == "lover" and a) or (b.status == "lover" and b)
					if l then log(l.first .. " has started seeing " .. (l == a and b or a).first .. " as well.", "bad")
					elseif a.met or b.met then log("Gossip: " .. a.first .. " and " .. b.first .. " are courting.", "info") end
					return
				end
			end
		end
	end
	if chance(0.25) then new_couple() end
	for _, n in ipairs(S.npcs) do
		if n.alive and n.partner and n.id < n.partner then
			local o = S.npcs[n.partner]
			if o and not n.married and chance(0.04) then
				link_couple(n, o, true)
				if n.met or o.met then log(n.first .. " and " .. o.first .. " are married.", "info") end
			end
			local carrier = n.sex == "f" and n or o
			if o and n.married and n.sex ~= o.sex and not n.pregnant and not o.pregnant and not M.recovering(carrier) and M.fertile(carrier) and chance(0.02) then
				carrier.pregnant = { with = (carrier == n) and o.id or n.id, due = S.week + 36 }
			end
		end
	end
end

local function rival_turn()
	local r = S.npcs[S.rival]
	if not r or not r.rival or (r.humbled and r.humbled > S.week) then return end
	if r.affection >= 50 then
		r.rival = false
		log(r.first .. " offers you a hand. \"Truce, then.\" Your rivalry is over.", "good")
		return
	end
	local roll = math.random()
	if roll < 0.25 and #S.quests > 1 then
		local q = table.remove(S.quests, rnd(1, #S.quests))
		log("Your rival " .. r.first .. " took the '" .. q.name .. "' contract before you.", "bad")
	elseif roll < 0.4 then
		M.gain_renown(-2)
		log(r.first .. " is spreading stories about you at the tavern. (-2 renown)", "bad")
	elseif roll < 0.5 then
		local targets = {}
		for _, n in ipairs(S.npcs) do if n.status == "flirting" or n.status == "lover" then table.insert(targets, n) end end
		if #targets > 0 then
			local t = pick(targets)
			t.attraction = clamp(t.attraction - 6, 0, 100)
			log(r.first .. " has been charming " .. t.first .. " behind your back.", "bad")
		end
	end
end

local function weekly_events()
	for i = #S.events, 1, -1 do
		local e = S.events[i]
		if e.kind == "repay" and S.week >= e.week then
			local n = S.npcs[e.npc]
			table.remove(S.events, i)
			if n.secret:find("owes", 1, true) and chance(0.5) then
				M.add_affection(n, -5)
				log(n.first .. " can't repay your loan. They avoid your eyes.", "bad")
			else
				local amt = math.floor(e.amount * 1.3)
				S.coin = S.coin + amt
				n.trust = clamp(n.trust + 10, 0, 100)
				log(n.first .. " repays your loan with interest (+" .. amt .. " coin).", "coin")
			end
		end
	end
end

local GOSSIP = {
	function(n) return n.first .. " the " .. n.prof:lower() .. " is said to value " .. n.value .. " above all." end,
	function(n) return "They say " .. n.first .. " can't resist someone with " .. n.desire .. "." end,
	function(n) return n.first .. " had a shouting match in the market. A " .. n.temperament .. " sort." end,
	function(n) return "Word is " .. n.first .. " " .. (n.partner and "is unhappy at home." or "is lonely these days.") end,
}

-- crowned by the princess's road (or the sword) rather than the realm's: the reign still begins
function M.begin_reign_from_crown()
	if not S.realm then RM.init() end
	if S.realm.reign then return end
	S.realm.king_dead = S.realm.king_dead or "crowned"
	RG.start(IN.I().last_ending == "usurper" and "usurper" or "king")
end

-- your age: twenty when the story starts, a year older every fifty-two weeks
function M.player_age() return (S.player.age0 or 20) + math.floor(((S.week or 1) - 1) / 52) end

function M.end_week()
	local p = S.player
	local summary = {}
	local upkeep = 5 + S.rank * 3 + #S.player_children * 3
	if S.coin >= upkeep then
		S.coin = S.coin - upkeep
		table.insert(summary, { t = "Upkeep: -" .. upkeep .. " coin", k = "coin" })
	else
		S.coin = 0; p.condition = clamp(p.condition - 20, 0, 100)
		table.insert(summary, { t = "You couldn't cover your upkeep and went hungry.", k = "bad" })
	end
	local mark = S.history[1]
	births(); jealousy(); affairs(); npc_life(); rival_turn(); weekly_events()
	for _, l in ipairs(IN.season()) do table.insert(summary, l) end
	local outcome
	if PV.active() and S.realm then
		-- Act 3: the steward keeps the Eastmarch; the raids are his to answer
		for _, l in ipairs(PV.steward_season()) do table.insert(summary, l) end
	elseif PV.active() then
		local lines, fight = WAR.end_season()
		for _, l in ipairs(lines) do table.insert(summary, l) end
		if fight then S.pending_battle = true end
		lines, outcome = PV.end_season()
		for _, l in ipairs(lines) do table.insert(summary, l) end
		if outcome then
			PV.depose()
			table.insert(summary, { t = outcome == "revolt" and "The Eastmarch rises in revolt. You flee back to Thornmere, a governor no more."
				or "A royal messenger arrives: the King has recalled you. The Eastmarch is no longer yours.", k = "bad" })
		end
	end
	-- Act 3: the realm turns; and when you rule, the Crown's own business
	if (S.act or 1) >= 2 then for _, l in ipairs(IT.season_lines()) do table.insert(summary, l) end end
	if S.realm then
		for _, l in ipairs(RM.season()) do table.insert(summary, l) end
		RG.fetes_tick(summary)
		RM.aelthir_tick(summary)
		if S.realm.reign then for _, l in ipairs(RG.season()) do table.insert(summary, l) end end
	end
	-- the turn of a season: visitors go home and others arrive (Act 1 turns a season every 13 weeks)
	if (S.act or 1) >= 2 or S.week % 13 == 0 then VI.tick() end
	-- your seat moved (the charter, the crown): bring the household
	local seat = M.seat()
	if S.seat_was and S.seat_was ~= seat then
		local moved = M.move_household(S.seat_was, seat)
		if moved > 0 then table.insert(summary, { t = "Your household moves with you to " .. CT.name(seat) .. ".", k = "love" }) end
	end
	S.seat_was = seat
	-- the charter: at 100% the Eastmarch is yours by right (Act 3 begins on the next screen)
	if RM.charter_due() then S.charter_ready = true end
	-- crowned in Act 2 (the princess or the sword): the realm opens with you on the throne
	if IN.I().crowned and S.prov and not (S.realm and S.realm.reign) then
		M.begin_reign_from_crown()
		table.insert(summary, { t = "The realm is yours to rule. (The Throne opens.)", k = "level" })
	end
	local fresh = {}
	for _, h in ipairs(S.history) do
		if h == mark then break end
		table.insert(fresh, 1, h)
	end
	for _, h in ipairs(fresh) do table.insert(summary, { t = h.t, k = h.k }) end
	if chance(0.75) then
		local known = M.known_people()
		if #known > 0 then table.insert(summary, { t = "Gossip: " .. pick(GOSSIP)(pick(known)), k = "info" }) end
	end
	p.condition = clamp(p.condition + 25, 0, 100)
	p.hp = math.min(M.maxhp(), p.hp + math.floor(M.maxhp() * 0.3))
	-- reputation and skill slowly raise how the Vale sees you
	local standing = math.floor(10 + S.renown / 3 + p.level * 2)
	for _, n in ipairs(S.npcs) do
		if n.met and M.is_adult(n) and n.alive then
			local ba = M.base_attraction(n)
			if n.attraction < ba then n.attraction = math.min(ba, n.attraction + 2) end
			if n.respect < math.min(75, standing) then n.respect = n.respect + 1 end
			if n.affection >= 20 and n.trust < 60 then n.trust = n.trust + 1 end
		end
	end
	local step = (S.act >= 2) and 13 or 1
	local years = math.floor((S.week - 1 + step) / 52) - math.floor((S.week - 1) / 52)
	if years > 0 then
		for _, n in ipairs(S.npcs) do if n.child then n.age = n.age + years end end
		if S.act >= 2 then
			M.queue_scene("ev_new_year", "Year " .. (math.floor((S.week - 1 + step) / 52) + 1) .. " begins",
				"You are " .. ((S.player.age0 or 20) + math.floor((S.week - 1 + step) / 52)) .. " now. Fireworks over Greywatch. " .. (PV.active() and ("The Eastmarch is " .. math.floor(PV.progress() * 100) .. "% rebuilt and " ..
				S.prov.treasury .. " crowns sit in the treasury. ") or "") .. "Another year turns.", "level")
		end
	end
	S.week = S.week + step
	S.slot = 1
	M.roll_quests()
	local ranked = M.rank_check()
	if ranked then table.insert(summary, { t = "You are now " .. D.RANKS[S.rank] .. "!", k = "level" }) end
	S.toasts = {}
	if S.week > 52 and not S.year_done then S.year_done = true end
	return summary, ranked, outcome
end

function M.festival()
	local wy = (S.week - 1) % 52 + 1
	if wy == 13 then return "spring" elseif wy == 26 then return "midsummer" elseif wy == 39 then return "harvest" elseif wy == 52 then return "midwinter" end
end

function M.scores()
	local p = S.player
	local tot = 0
	for _, s in ipairs(D.STATS) do tot = tot + p.stats[s] end
	local bonds = 0
	for _, n in ipairs(S.npcs) do if n.met and n.affection > 40 then bonds = bonds + 1 end end
	return {
		{ "Station", D.RANKS[S.rank] }, { "Level", p.level }, { "Renown", S.renown }, { "Wealth", S.coin .. " coin" },
		{ "Story chapters", S.story.ch .. " / 6" }, { "Close bonds", bonds }, { "Spouses", #M.spouses() }, { "Children", #S.player_children },
	}
end

-- story hooks are replaced by game.story when it loads
function M.story_needs() return false end
function M.story_on_visit() end
function M.story_fight_won() return "" end

return M
