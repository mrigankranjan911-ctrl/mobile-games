-- Who she really is (1.0, design section 17): a Johari window on top of her 9 types.
--   open   : the tone she shows the world, and knows she shows
--   blind  : the tone that reaches her though she'd never say so. Her trigger.
--   hidden : the tone she guards. Too soon, it backfires; once she trusts you, it's the biggest thing you can do
--   drive  : what neither of you knows yet. A night or a risk shows it.
local W = require("game.women")
local M = {}

M.TONES = { "warm", "witty", "flirty", "curious", "direct" }
M.TONE_WORD = { warm = "sweet", witty = "witty", flirty = "flirty", curious = "curious", direct = "direct" }
M.DRIVES = { "transgress", "cared", "charge", "seen", "house", "adored" }
M.DRIVE_NAME = {
	transgress = "to break the rules", cared = "to be taken care of", charge = "to take charge",
	seen = "to be seen", house = "to play house", adored = "to be adored",
}
-- the drives her types lean towards; a quarter of women go against the lean
local LEAN = {
	WILD = { "transgress", "seen" }, BOLD = { "charge", "transgress" }, SEDUCTIVE = { "adored", "seen" },
	DRIVEN = { "charge", "cared" }, HOMELY = { "house", "cared" }, SWEET = { "house", "adored" },
	SHY = { "cared", "seen" }, NERDY = { "transgress", "charge" }, WITTY = { "seen", "adored" },
}
-- story women, set by hand to fit their arcs
local SET = {
	w13 = { open = "direct", blind = "warm", hidden = "curious", drive = "house" },      -- Zoya: armour, wants a home
	w26 = { open = "witty", blind = "direct", hidden = "warm", drive = "charge" },       -- Ira
	w31 = { open = "warm", blind = "flirty", hidden = "direct", drive = "cared" },       -- Radhika: carries everyone
	w01 = { open = "curious", blind = "flirty", hidden = "direct", drive = "transgress" }, -- Ananya
	w17 = { open = "warm", blind = "witty", hidden = "flirty", drive = "adored" },       -- Shreya
	w18 = { open = "flirty", blind = "curious", hidden = "warm", drive = "cared" },      -- Naina: wants to be known, not looked at
	w29 = { open = "witty", blind = "warm", hidden = "direct", drive = "seen" },         -- Sophie
	w24 = { open = "flirty", blind = "warm", hidden = "curious", drive = "transgress" }, -- Pallavi
}

local function hash(s)
	local h = 7
	for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end
	return h
end
local L = require("game.lines")
local function taste(w, tone)
	local v = 0
	for _, t in ipairs(w.traits) do v = v + L.TASTE[t][tone] end
	return v
end

local cache = {}
function M.of(w)
	if cache[w.id] then return cache[w.id] end
	local j = SET[w.id]
	if not j then
		local hv = hash(w.id .. (w.first or ""))
		-- open: the tone her types take best
		local best, bv = "warm", -99
		for _, t in ipairs(M.TONES) do local v = taste(w, t) + ((hv + #t) % 3) * 0.1; if v > bv then best, bv = t, v end end
		-- blind: something she doesn't think of as her; often one her types say she dislikes
		local rest = {}
		for _, t in ipairs(M.TONES) do if t ~= best then table.insert(rest, t) end end
		table.sort(rest, function(a, b) return taste(w, a) < taste(w, b) end)
		local blind = rest[(hv % 3) + 1]
		local hidden
		for k = 0, 4 do
			local t = rest[(math.floor(hv / 7) + k) % #rest + 1]
			if t ~= blind then hidden = t; break end
		end
		-- drive: her lean, or against it
		local drive
		local lean = LEAN[w.traits[(hv % 2) + 1]] or { "adored" }
		if math.floor(hv / 11) % 4 == 0 then drive = M.DRIVES[math.floor(hv / 13) % #M.DRIVES + 1]
		else drive = lean[math.floor(hv / 17) % #lean + 1] end
		j = { open = best, blind = blind, hidden = hidden, drive = drive }
	end
	cache[w.id] = j
	return j
end

-- what you've found out: h.jo = { open = true, blind = n hits or true, hidden = true, drive = true, last_trig = exch }
function M.known(h)
	h.jo = h.jo or {}
	return h.jo
end

return M
