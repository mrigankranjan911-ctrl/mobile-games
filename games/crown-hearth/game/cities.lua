-- Where things are: the three full towns (Thornmere, the Eastmarch, Highcrown) and the lighter
-- cities of the realm and beyond (an inn, a castle and a market each).
-- People live in one city and stay there; dukes' families travel to the capital now and then,
-- and lovers can be asked to move. Maelis keeps house wherever you go.
local D = require("game.data")

local M = {}

-- light cities: the six duchy seats and the three foreign capitals
M.LIGHT = {
	greenvale = { name = "Greenvale", seat = "Fairholm Manor", bg = "city_greenvale", banner = "hb_greenvale", inn = "The Wheatsheaf", kind = "duchy",
		desc = "Orchards, wheat and windmills. The breadbasket of the realm.", goods = "greenvale" },
	stonewatch = { name = "Stonewatch", seat = "Stonewatch Hold", bg = "city_stonewatch", banner = "hb_stonewatch", inn = "The Iron Kettle", kind = "duchy",
		desc = "A fortress cut into the mountains. Steel, soldiers and long winters.", goods = "stonewatch" },
	goldhaven = { name = "Goldhaven", seat = "The Marble Palace", bg = "city_goldhaven", banner = "hb_goldhaven", inn = "The Gilded Gull", kind = "duchy",
		desc = "White marble and gold domes over the busiest harbour in the realm.", goods = "goldhaven" },
	silverwood = { name = "Silverwood", seat = "The Moonhall", bg = "city_silverwood", banner = "hb_silverwood", inn = "The Lantern Tree", kind = "duchy",
		desc = "Carved halls among silver birches, where half the folk have elven blood.", goods = "silverwood" },
	greymere = { name = "Greymere", seat = "Greymere Castle", bg = "city_greymere", banner = "hb_greymere", inn = "The Swan and Reed", kind = "duchy",
		desc = "Slate towers over a rainy lake. Old blood, old law, long memories.", goods = "greymere" },
	southreach = { name = "Southreach", seat = "The Sun Court", bg = "city_southreach", banner = "hb_southreach", inn = "The Caravanserai", kind = "duchy",
		desc = "Sandstone domes at the edge of the desert, where the caravan roads begin.", goods = "southreach" },
	varrow = { name = "Varrow", seat = "The Wolf Hall", bg = "city_varrow", banner = "hb_varrow", inn = "The Copper Stove", kind = "foreign",
		desc = "The northern kingdom: black timber, copper roofs and bankers who never forget a debt.", goods = "varrow" },
	amber = { name = "The Amber Reach", seat = "The Palace of Tiles", bg = "city_amber", banner = "hb_amber", inn = "The Oasis House", kind = "foreign",
		desc = "The desert kingdom of the south: oasis palaces, caravans and fine horses.", goods = "amber" },
	saltcoast = { name = "The Saltcoast", seat = "Lighthouse Keep", bg = "city_saltcoast", banner = "hb_saltcoast", inn = "The Drowned Bell", kind = "foreign",
		desc = "Island fortresses and a navy that rules the western sea.", goods = "saltcoast" },
	-- 1.4.1: the elven kingdom beyond the Eastmarch. A King may ride there; its royals come to Highcrown only now and then
	aelthir = { name = "Aelthir", seat = "The Moonlit Court", bg = "aelthir_court", banner = "hb_aelthir", inn = "The Lantern Glade", kind = "foreign",
		desc = "The elven kingdom under the silver trees. Queen Sylvaine's court, and her daughters.", goods = "silverwood",
		bgs = { castle = "aelthir_court", tavern = "loc_forest", market = "city_silverwood" } },
}
-- the three places in a light city, on its painting (720x1280)
M.LIGHT_LOCS = {
	{ id = "castle", x = 360, y = 420, verb = "Court" },
	{ id = "tavern", x = 190, y = 790, verb = "Dice" },
	{ id = "market", x = 520, y = 930, verb = "Trade" },
}

M.FULL = {
	vale = { name = "Thornmere", map = "map", locs = D.LOCATIONS, by_id = D.LOC_BY_ID, home = "Your cottage" },
	east = { name = "The Eastmarch", map = "east_1", locs = D.LOCATIONS_EAST, by_id = D.EAST_BY_ID, home = "Greywatch Keep" },
	capital = { name = "Highcrown", map = "hc_stone", locs = D.LOCATIONS_CAPITAL, by_id = D.CAPITAL_BY_ID, home = "Your townhouse" },
}

function M.is_full(city) return M.FULL[city] ~= nil end
function M.name(city)
	if M.FULL[city] then return M.FULL[city].name end
	return M.LIGHT[city] and M.LIGHT[city].name or "the road"
end

-- location definitions for a light city (built once per city)
local light_cache = {}
local function light_locs(city)
	if light_cache[city] then return light_cache[city] end
	local L = M.LIGHT[city]
	local out, by = {}, {}
	for i, b in ipairs(M.LIGHT_LOCS) do
		local l = { id = b.id, x = b.x, y = b.y, verb = b.verb, index = i }
		if b.id == "castle" then
			l.name = L.seat; l.bg = (L.bgs and L.bgs.castle) or "throne_room"
			l.desc = L.kind == "foreign" and "The royal court. Envoys are received with ceremony." or "The ducal court. The family receives guests here."
		elseif b.id == "tavern" then
			l.name = L.inn; l.bg = (L.bgs and L.bgs.tavern) or ((city == "goldhaven" or city == "saltcoast" or city == "varrow") and "loc_hc_inn" or "loc_tavern")
			l.desc = "Rooms, ale and the local gossip."
		else
			l.name = L.name .. " market"; l.bg = (L.bgs and L.bgs.market) or L.bg
			l.desc = "Local goods you won't find anywhere else."
		end
		table.insert(out, l); by[l.id] = l
	end
	light_cache[city] = { locs = out, by_id = by }
	return light_cache[city]
end

-- Highcrown's places that stand today (the playhouse, the bathhouse and the Queen's Court must be built)
local function hc_open(locs)
	local HB = require("game.hcbuild")
	local out = {}
	for _, l in ipairs(locs) do
		if l.id == "arena" then l.name = HB.built("colosseum") and "The Colosseum" or "The arena" end
		if HB.loc_open(l.id) then table.insert(out, l) end
	end
	return out
end
function M.locations(city)
	if city == "capital" then return hc_open(M.FULL.capital.locs) end
	if M.FULL[city] then return M.FULL[city].locs end
	if M.LIGHT[city] then return light_locs(city).locs end
	return D.LOCATIONS
end
function M.loc_def(city, id)
	if M.FULL[city] then return M.FULL[city].by_id[id] end
	if M.LIGHT[city] then return light_locs(city).by_id[id] end
	return D.LOC_BY_ID[id]
end
function M.map_bg(city)
	if M.FULL[city] then return M.FULL[city].map end
	return M.LIGHT[city] and M.LIGHT[city].bg or "map"
end

-- a person's day, mapped onto the places this city has
function M.remap(city, where, sl, id)
	if not where then return nil end
	if where == "yards" then where = (city == "capital" or city == "east") and "forest" or "market" end
	if city == "east" then
		if where == "castle" then return (sl % 2 == 1) and "market" or "tavern" end
		return where
	end
	if city == "capital" then
		-- 1.4: places not yet built send their crowd elsewhere
		local HB = require("game.hcbuild")
		if not HB.loc_open(where) then where = ({ theatre = "tavern", baths = "gardens", queens = "castle" })[where] or "market" end
		-- the new places of Highcrown take some of the crowd: ladies walk in the gardens, the bold bathe,
		-- everyone goes to the playhouse of an evening, fighters drift to the arena
		local k = (id or 0) % 6
		if where == "chapel" and k % 2 == 0 then return "gardens" end
		if where == "castle" and sl == 3 and k == 1 then return "gardens" end
		local th, ba = HB.loc_open("theatre"), HB.loc_open("baths")
		if where == "tavern" and k == 1 and ba then return "baths" end
		if where == "tavern" and sl >= 3 and (k == 2 or k == 4) and th then return "theatre" end
		if where == "market" and sl == 3 and k == 5 and th then return "theatre" end
		if where == "guild" and k % 2 == 1 then return "arena" end
		if where == "forest" and k == 3 and sl <= 2 and ba then return "baths" end
		return where
	end
	if city == "vale" then return where end
	-- light cities: castle, tavern, market only
	if where == "chapel" then return "castle" end
	if where == "guild" then return "tavern" end
	if where == "forest" then return "market" end
	if where == "home" or where == "road" then return nil end
	return where
end

-- the realm map (B01) on the 720x1280 screen: marker positions
M.REALM_POS = {
	capital = { 375, 545 }, vale = { 290, 705 }, east = { 562, 380 },
	greenvale = { 150, 880 }, stonewatch = { 362, 360 }, goldhaven = { 152, 600 }, silverwood = { 575, 625 },
	greymere = { 165, 350 }, southreach = { 375, 860 }, redhand = { 600, 835 },
	varrow = { 375, 205 }, amber = { 375, 1085 }, saltcoast = { 74, 520 }, aelthir = { 650, 520 },
}

-- where someone lives, from the cast table (and the Act they're in)
function M.home_of(c, act)
	if c.city then return c.city end
	if c.court then return (act or 1) >= 3 and "capital" or "vale" end
	if c.east then return "east" end
	return "vale"
end

-- cities the player can travel to now
function M.destinations(S)
	local out = {}
	local act = S.act or 1
	if act < 2 then return out end
	table.insert(out, "vale")
	table.insert(out, "east")
	if act >= 3 then
		table.insert(out, "capital")
		for _, id in ipairs({ "greenvale", "stonewatch", "goldhaven", "silverwood", "greymere", "southreach", "varrow", "amber", "saltcoast" }) do
			table.insert(out, id)
		end
		-- a King may ride to the elven court (a governor waits to be invited)
		if S.realm and S.realm.reign then table.insert(out, "aelthir") end
	end
	return out
end

return M
