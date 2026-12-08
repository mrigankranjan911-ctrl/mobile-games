-- Lifestyle: what you own, how you look, how glamorous you are, your family's costs,
-- and the press once you're worth writing about.
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local M = {}
-- the game state module, required lazily (a plain require would be a cycle to the build tool)
local SIM_MOD = "game.sim"

local S
function M.bind(st) S = st end
local function sim() return require(SIM_MOD) end

function M.owned(id)
	for _, e in ipairs(S.player.items or {}) do if e.id == id then return true end end
	return false
end
function M.items()
	local out = {}
	for _, e in ipairs(S.player.items or {}) do table.insert(out, D.item(e.id)) end
	return out
end
function M.home_tier()
	local t = 0
	for _, it in ipairs(M.items()) do if it.kind == "home" then t = math.max(t, it.tier) end end
	return t
end
function M.home_name()
	local best
	for _, it in ipairs(M.items()) do if it.kind == "home" and (not best or it.tier > best.tier) then best = it end end
	return best and best.name or "Rented flat"
end
function M.has_jet() return M.owned("j1") end

-- glamour: what you own, who you are, what you're worth (0-100)
function M.glamour()
	local p = S.player
	local g = 0
	for _, it in ipairs(M.items()) do g = g + it.glam end
	g = math.min(55, g)
	local nw = math.max(1, sim().net_worth())
	g = g + p.reputation * 0.3 + math.max(0, math.log10(nw) - 1) * 6 + p.looks * 0.08
	if S.phase == "job" and S.corp then g = g + S.corp.title * 1.5 end
	return U.clamp(g, 0, 100)
end

function M.buy(id)
	local it = D.item(id)
	local p = S.player
	if p.savings < it.price then return false, "You need " .. U.money(it.price) .. " in savings." end
	if M.owned(id) and it.kind ~= "style" then return false, "You already own one." end
	p.savings = p.savings - it.price
	p.items = p.items or {}
	if it.kind ~= "style" then table.insert(p.items, { id = id, q = S.q }) end
	if it.looks then p.looks = math.min(100, p.looks + it.looks) end
	if it.fitness then p.fitness = math.min(100, p.fitness + it.fitness) end
	if it.kind == "home" then sim().milestone("first_home") end
	if id == "c4" or id == "c6" then sim().milestone("supercar") end
	if id == "j1" then sim().milestone("jet") end
	return true, "It's yours: " .. it.name .. "."
end
function M.sell(id)
	local p = S.player
	for i, e in ipairs(p.items or {}) do
		if e.id == id then
			local it = D.item(id)
			local back = it.price * (it.kind == "home" and 1.1 or it.kind == "art" and 1.0 or 0.6)
			p.savings = p.savings + back
			table.remove(p.items, i)
			return back
		end
	end
	return 0
end

function M.quarter_end(rep)
	local p = S.player
	local upkeep, comfort = 0, 0
	for _, it in ipairs(M.items()) do upkeep = upkeep + it.upkeep; comfort = comfort + it.comfort end
	local fam = S.family or { kids = {} }
	-- everyday costs of the children you raise (school and university fees are in family.lua)
	local n = 0
	for _, k in ipairs(fam.kids) do if not k.secret and (S.q - k.born) < 88 then n = n + 1 end end
	local kids = n * (1 + M.home_tier() * 0.5)
	local wife = fam.wife and 1.5 or 0
	local cost = upkeep + kids + wife
	p.savings = p.savings - cost
	sim().stress(-math.min(12, comfort * 0.6) - (fam.wife and 3 or 0))
	rep.life = { upkeep = upkeep, family = kids + wife }
	-- looks: the gym keeps them, age slowly takes them
	if p.age >= 40 then p.looks = math.max(0, p.looks - 0.6) end
	if p.fitness > 60 then p.looks = math.min(100, p.looks + 0.3) end
	-- the press: you chase them when you're nobody; they chase you when you're somebody
	local famous = p.reputation >= 30 or (S.co and not S.co.folded and (W.my_rank() or 99) <= 8) or sim().net_worth() >= 5000
	if famous and U.chance(0.35) then S.press_call = true end
	if p.reputation >= 55 and sim().net_worth() >= 10000 and not p.milestones.cover and U.chance(0.3) then
		sim().milestone("cover")
		p.reputation = p.reputation + 5
		W.news(p.name .. " makes the cover of Business Weekly.", "good")
	end
end

return M
