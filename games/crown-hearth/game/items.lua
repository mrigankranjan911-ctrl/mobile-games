-- Shops by city, and commissions: your own masterwork (a blade, a crown, a ring...) made to
-- order from a base, a metal and a gem, named for you. The richer the piece, the more people
-- stare - and staring is worth something: respect, renown, and at court, a little legitimacy.
local D = require("game.data")

local M = {}
local S, SIM

function M.bind(state, simmod) S, SIM = state, simmod; M.register() end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

-- what this city's market sells
function M.stock(city)
	local out = {}
	local full = city == "vale" or city == "east" or city == "capital"
	for _, it in ipairs(D.ITEMS) do
		if not it.unique and it.cost > 0 and (it.rank or 1) <= S.rank and not SIM.owns(it.id) then
			local ok
			if it.shops then ok = (" " .. it.shops .. " "):find(" " .. city .. " ", 1, true) ~= nil
			else ok = full end
			if ok then table.insert(out, it) end
		end
	end
	table.sort(out, function(a, b) if a.slot ~= b.slot then return a.slot < b.slot end return a.cost < b.cost end)
	return out
end

------------------------------------------------------------------------------
-- commissions
------------------------------------------------------------------------------
M.BASES = {
	{ id = "longsword", slot = "main", name = "Blade", stats = { atk = 6 } },
	{ id = "rune_hammer", slot = "main", name = "Warhammer", stats = { atk = 8, agi = -1 } },
	{ id = "sceptre", slot = "main", name = "Sceptre", stats = { atk = 2, cha = 3 } },
	{ id = "ring_gold", slot = "ring", name = "Ring", stats = { cha = 1 } },
	{ id = "am_sun", slot = "amulet", name = "Amulet", stats = { def = 1, cha = 1 } },
	{ id = "crown_royal", slot = "head", name = "Crown", stats = { cha = 3 }, rank = 5 },
	{ id = "diadem", slot = "head", name = "Circlet", stats = { cha = 2, int = 1 } },
	{ id = "helm_winged", slot = "head", name = "Helm", stats = { def = 3 } },
	{ id = "mantle", slot = "body", name = "Mantle", stats = { cha = 3, endu = 1 } },
	{ id = "plate", slot = "body", name = "Armour", stats = { def = 6, agi = -1 } },
}
M.METALS = {
	{ id = "silver", name = "Silver", icon = "mat_silver", cost = 300, tint = { 0.93, 0.96, 1 }, stats = { int = 1, cha = 1 }, shine = 2, word = "Moonsilver" },
	{ id = "gold", name = "Gold", icon = "mat_gold", cost = 500, tint = { 1, 0.85, 0.42 }, stats = { cha = 2 }, shine = 3, word = "Sungold" },
	{ id = "star", name = "Starmetal", icon = "mat_star", cost = 1100, tint = { 0.62, 0.66, 1 }, stats = { atk = 2, def = 2, cun = 1 }, shine = 4, word = "Starfall" },
	{ id = "mithril", name = "Mithril", icon = "mat_mithril", cost = 1600, tint = { 0.86, 1, 0.97 }, stats = { def = 3, agi = 1, endu = 1, cha = 1 }, shine = 5, word = "Mithril" },
}
M.GEMS = {
	{ id = "none", name = "No gem", cost = 0, stats = {}, shine = 0 },
	{ id = "amber", name = "Amber", icon = "gem_amber", cost = 120, stats = { agi = 2 }, shine = 1, word = "Ember" },
	{ id = "onyx", name = "Onyx", icon = "gem_onyx", cost = 150, stats = { cun = 2 }, shine = 1, word = "Nightglass" },
	{ id = "pearl", name = "Pearl", icon = "gem_pearl", cost = 200, stats = { cha = 2 }, shine = 2, word = "Seafoam" },
	{ id = "amethyst", name = "Amethyst", icon = "gem_amethyst", cost = 220, stats = { int = 1, cun = 1 }, shine = 2, word = "Twilight" },
	{ id = "emerald", name = "Emerald", icon = "gem_emerald", cost = 350, stats = { endu = 2, def = 1 }, shine = 3, word = "Greenfire" },
	{ id = "sapphire", name = "Sapphire", icon = "gem_sapphire", cost = 380, stats = { int = 2, cha = 1 }, shine = 3, word = "Skyheart" },
	{ id = "ruby", name = "Ruby", icon = "gem_ruby", cost = 420, stats = { str = 2, atk = 1 }, shine = 3, word = "Bloodstar" },
	{ id = "diamond", name = "Diamond", icon = "gem_diamond", cost = 700, stats = { cha = 3, def = 1 }, shine = 4, word = "Dawnstar" },
}
local function by_id(t, id) for _, x in ipairs(t) do if x.id == id then return x end end end
M.base = function(id) return by_id(M.BASES, id) end
M.metal = function(id) return by_id(M.METALS, id) end
M.gem = function(id) return by_id(M.GEMS, id) end

function M.price(base, metal, gem)
	local b = M.base(base)
	local mult = (b.slot == "head" or b.slot == "body") and 1.3 or 1
	return math.floor((M.metal(metal).cost + M.gem(gem).cost) * mult + 200)
end
function M.splendour(metal, gem) return M.metal(metal).shine + M.gem(gem).shine end

local TITLES = { "the Bold", "the Magnificent", "the Just", "the Fair", "the Great", "the Unbowed" }
function M.names(base, metal, gem, salt)
	local b, m, g = M.base(base), M.metal(metal), M.gem(gem)
	local who = S.player.name
	local out = {
		(g.word or m.word) .. " " .. b.name,
		"The " .. b.name .. " of " .. who,
		m.word .. " " .. b.name .. (g.word and (" of " .. g.word) or ""),
		b.name .. " of " .. who .. " " .. TITLES[((salt or 0) % #TITLES) + 1],
	}
	return out
end

function M.can_afford(price, purse)
	if purse == "coin" then return S.coin >= price end
	if purse == "crown" then return S.realm and S.realm.reign and S.realm.reign.treasury >= price end
	if purse == "march" then return S.prov and S.prov.treasury >= price end
	return false
end

function M.commission(base, metal, gem, name, purse)
	local price = M.price(base, metal, gem)
	if not M.can_afford(price, purse) then return nil, "You can't afford it." end
	if purse == "coin" then S.coin = S.coin - price
	elseif purse == "crown" then
		S.realm.reign.treasury = S.realm.reign.treasury - price
		S.realm.reign.people = clamp(S.realm.reign.people - 3, 0, 100)   -- the commons notice where their taxes go
	else
		S.prov.treasury = S.prov.treasury - price
		S.prov.m_peasant = clamp((S.prov.m_peasant or 50) - 4, 0, 100)
	end
	S.custom = S.custom or { n = 0, items = {} }
	S.custom.n = S.custom.n + 1
	local b, m, g = M.base(base), M.metal(metal), M.gem(gem)
	local it = { id = "cx" .. S.custom.n, slot = b.slot, name = name, cost = price, unique = true, custom = true,
		base = base, metal = metal, gem = gem, splendour = M.splendour(metal, gem) }
	for _, src in ipairs({ b.stats, m.stats, g.stats }) do
		for k, v in pairs(src) do it[k] = (it[k] or 0) + v end
	end
	it.lore = "Made to your order in the workshops of Highcrown: " .. m.name:lower() .. (gem ~= "none" and (", set with " .. g.name:lower()) or "") .. "."
	table.insert(S.custom.items, it)
	D.ITEM_BY_ID[it.id] = it
	table.insert(S.inventory.items, it.id)
	S.player.equip[it.slot] = it.id
	SIM.gain_renown(it.splendour * 2)
	SIM.log("You commissioned " .. name .. ".", "level")
	return it
end

-- custom pieces are kept in the save; put them back in the item table on load
function M.register()
	if not (S and S.custom) then return end
	for _, it in ipairs(S.custom.items) do D.ITEM_BY_ID[it.id] = it end
end

-- how dazzling you look right now (the sum over what you wear)
function M.dazzle()
	local total = 0
	for _, id in pairs(S.player.equip) do
		local it = D.ITEM_BY_ID[id]
		if it and it.splendour then total = total + it.splendour end
		if it and not it.splendour and it.cost >= 900 then total = total + 3 end
	end
	return total
end

-- arriving somewhere in finery: people stare (once per visit)
local STARE = {
	"%s can't take %s eyes off your %s.",
	"A hush, then whispers: everyone has seen your %s.",
	"%s asks, very quietly, what your %s cost.",
}
function M.on_arrive(people)
	local dz = M.dazzle()
	if dz < 4 or #people == 0 then return end
	local best
	for _, id in pairs(S.player.equip) do
		local it = D.ITEM_BY_ID[id]
		if it and (it.splendour or 0) > ((best and best.splendour) or 0) then best = it end
	end
	if not best then return end
	for _, n in ipairs(people) do SIM.add_respect(n, math.min(3, math.floor(dz / 4))) end
	local n = people[1]
	local line = STARE[math.random(#STARE)]
	local pro = n.sex == "m" and "his" or "her"
	local t
	if line:find("^A hush") then t = line:format(best.name) elseif line:find("asks") then t = line:format(n.first, best.name) else t = line:format(n.first, pro, best.name) end
	table.insert(S.toasts, { t = t, k = "gold" })
end

-- each season the realm talks about your treasures
function M.season_lines()
	local lines = {}
	local dz = M.dazzle()
	if dz >= 6 then
		SIM.gain_renown(math.floor(dz / 3))
		if S.realm and S.realm.reign then
			S.realm.reign.legitimacy = clamp(S.realm.reign.legitimacy + 1, 0, 100)
		end
		table.insert(lines, { t = "Ballads are sung about your treasures. (+" .. math.floor(dz / 3) .. " renown)", k = "good" })
	end
	return lines
end

return M
