-- Checks the five new sector catalogues (game/sectors.lua) hold together, and prints the size of a
-- typical deal per sector and client tier so prices can be sanity-checked.
-- Usage: lua5.1 tests/sectors.lua <game dir>
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
require("gui_stub")
local D = require("game.data")
local X = require("game.sectors")
local fails = 0
local function check(c, m) if not c then print("FAILED: " .. m); fails = fails + 1 end end

local seen = {}
for _, o in ipairs(D.OFFERINGS) do seen[o.id] = "it" end
local TIERS = { "sme", "mid", "large", "ent" }
for _, s in ipairs(X.LIST) do
	local pr, assets = {}, {}
	for _, p in ipairs(s.practices) do pr[p.id] = 0 end
	for _, a in ipairs(s.assets) do assets[a.id] = true end
	check(#s.practices == 6, s.id .. ": six practices")
	for _, o in ipairs(s.offerings) do
		check(not seen[o.id], "unique id " .. o.id)
		seen[o.id] = s.id
		check(pr[o.practice], o.id .. ": practice " .. tostring(o.practice))
		pr[o.practice] = (pr[o.practice] or 0) + 1
		check(o.kind == "services" or o.kind == "recurring" or o.kind == "project", o.id .. ": kind")
		check(o.price[1] > 0 and o.price[1] <= o.price[2], o.id .. ": price range")
		check(o.kind == "services" or o.unit, o.id .. ": unit")
		check(o.kind ~= "recurring" or (o.years and o.years[1] <= o.years[2]), o.id .. ": years")
		check(o.kind == "recurring" or (o.months and o.months[1] <= o.months[2]), o.id .. ": months")
		check(not o.asset or assets[o.asset], o.id .. ": asset " .. tostring(o.asset))
		local any = false
		for _, t in ipairs(TIERS) do
			local q = o.qty[t]
			if q then any = true; check(q[1] > 0 and q[1] <= q[2], o.id .. ": qty " .. t) end
		end
		check(any, o.id .. ": someone buys it")
	end
	for p, n in pairs(pr) do check(n >= 2, s.id .. ": practice " .. p .. " has " .. n .. " offerings") end
	local linked, pairs_seen = {}, {}
	for _, l in ipairs(s.links) do
		check(X.sector_of(l[1]) == s.id and X.sector_of(l[2]) == s.id, s.id .. ": link " .. l[1] .. "-" .. l[2])
		local k = l[1] < l[2] and (l[1] .. "|" .. l[2]) or (l[2] .. "|" .. l[1])
		check(not pairs_seen[k], s.id .. ": duplicate link " .. k)
		pairs_seen[k] = true
		linked[l[1]] = true; linked[l[2]] = true
	end
	local alone = {}
	for _, o in ipairs(s.offerings) do if not linked[o.id] then table.insert(alone, o.id) end end
	check(#alone == 0, s.id .. ": unlinked offerings " .. table.concat(alone, ", "))
	for _, c in ipairs(s.clients) do
		check(D.size(c.tier) ~= nil, s.id .. "/" .. c.id .. ": tier")
		for _, city in ipairs(c.cities) do check(D.city(city) ~= nil, s.id .. "/" .. c.id .. ": city " .. city) end
		check(#c.names >= 3, s.id .. "/" .. c.id .. ": names")
	end
	check(#s.partners >= 3 and #s.mechanics >= 5 and #s.events >= 6, s.id .. ": partners, mechanics, events")
	print(string.format("%-9s %2d offerings, %2d links, %d client kinds, %d partners, %d assets",
		s.id, #s.offerings, #s.links, #s.clients, #s.partners, #s.assets))
end
for _, l in ipairs(X.CROSS) do
	check(seen[l[1]] and seen[l[2]] and seen[l[1]] ~= seen[l[2]], "cross link " .. l[1] .. "-" .. l[2])
end
print(#X.CROSS .. " links across sectors")

-- typical deal sizes: the median part for each tier (one year for recurring and services; whole value for projects)
local function crore(l) return l >= 100 and string.format("%.0f Cr", l / 100) or string.format("%.0f L", l) end
print("\nTypical single-part deal value by client tier (low-high of the middle offering; services/recurring are per year)")
for _, s in ipairs(X.LIST) do
	local row = {}
	for _, t in ipairs(TIERS) do
		local lows, highs = {}, {}
		for _, o in ipairs(s.offerings) do
			local lo, hi = X.part_range(o, t)
			if lo then table.insert(lows, lo); table.insert(highs, hi) end
		end
		table.sort(lows); table.sort(highs)
		if #lows > 0 then
			table.insert(row, t .. " " .. crore(lows[math.ceil(#lows / 2)]) .. "-" .. crore(highs[math.ceil(#highs / 2)]))
		end
	end
	print(string.format("  %-9s %s", s.id, table.concat(row, " | ")))
end
-- the biggest single part anywhere, to see the ceiling
local best, bo = 0
for _, s in ipairs(X.LIST) do for _, o in ipairs(s.offerings) do local _, hi = X.part_range(o, "ent"); if hi and hi > best then best, bo = hi, o end end end
print("  ceiling: " .. bo.name .. " at " .. crore(best))
if fails > 0 then error(fails .. " problems") end
print("sectors ok")
