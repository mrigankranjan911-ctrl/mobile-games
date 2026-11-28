-- Character creator v2 data: hairstyles shared by all races; hair colours and skin tones per race.
-- Skin tints are normalised for the near-white skin layer (x0.85), hair tints apply to the light hair layer.
local M = {}
M.STYLES = { { name = "Bald", n = 0 }, { name = "Cropped", n = 1 }, { name = "Tousled", n = 2 }, { name = "Long and straight", n = 3 }, { name = "Long waves", n = 4 }, { name = "Topknot", n = 5 }, { name = "Twin braids", n = 6 }, { name = "Bob", n = 7 }, { name = "Mohawk", n = 8 } }
-- which ears each race wears (nil = the round ears already painted on the head)
M.EARS = { human = nil, dwarf = nil, elf = "elf", fae = "fae", orc = "orc", halfling = "half" }
M.SKIN = {
	human = { { "Natural", nil }, { "Fair", { 1.000, 0.882, 0.776 } }, { "Olive", { 0.894, 0.706, 0.494 } }, { "Tan", { 0.776, 0.541, 0.376 } }, { "Brown", { 0.565, 0.376, 0.235 } }, { "Deep", { 0.376, 0.235, 0.153 } } },
	elf = { { "Natural", nil }, { "Porcelain", { 1.000, 0.965, 0.894 } }, { "Golden", { 0.965, 0.753, 0.541 } }, { "Bronze", { 0.706, 0.494, 0.353 } }, { "Dusk", { 0.494, 0.353, 0.329 } }, { "Moonlit", { 0.965, 0.988, 1.000 } } },
	dwarf = { { "Natural", nil }, { "Fair", { 1.000, 0.847, 0.706 } }, { "Ruddy", { 1.000, 0.706, 0.588 } }, { "Tan", { 0.776, 0.541, 0.376 } }, { "Brown", { 0.565, 0.376, 0.235 } }, { "Stone", { 0.729, 0.706, 0.682 } } },
	orc = { { "Moss", { 0.588, 0.706, 0.424 } }, { "Olive", { 0.647, 0.659, 0.424 } }, { "Grey-green", { 0.588, 0.647, 0.529 } }, { "Deep green", { 0.400, 0.518, 0.329 } }, { "Ash", { 0.612, 0.612, 0.565 } } },
	halfling = { { "Natural", nil }, { "Fair", { 1.000, 0.882, 0.776 } }, { "Rosy", { 1.000, 0.776, 0.659 } }, { "Tan", { 0.776, 0.541, 0.376 } }, { "Brown", { 0.565, 0.376, 0.235 } }, { "Deep", { 0.376, 0.235, 0.153 } } },
	fae = { { "Natural", nil }, { "Pearl", { 1.000, 0.988, 1.000 } }, { "Lavender", { 0.941, 0.800, 0.988 } }, { "Mint", { 0.847, 0.988, 0.871 } }, { "Rose", { 1.000, 0.800, 0.871 } }, { "Sky", { 0.824, 0.918, 1.000 } }, { "Twilight", { 0.588, 0.518, 0.729 } } },
}
M.HAIR = {
	human = { { "Black", { 0.110, 0.083, 0.069 } }, { "Dark brown", { 0.306, 0.181, 0.097 } }, { "Chestnut", { 0.528, 0.278, 0.139 } }, { "Auburn", { 0.694, 0.236, 0.111 } }, { "Copper", { 0.889, 0.417, 0.167 } }, { "Golden", { 1.000, 0.764, 0.361 } }, { "Ash blonde", { 0.944, 0.861, 0.667 } }, { "Grey", { 0.720, 0.720, 0.720 } } },
	elf = { { "Platinum", { 1.000, 0.980, 0.920 } }, { "Silver", { 0.850, 0.880, 0.950 } }, { "Golden", { 1.000, 0.764, 0.361 } }, { "Honey", { 0.950, 0.680, 0.350 } }, { "Copper red", { 0.889, 0.417, 0.167 } }, { "Raven", { 0.090, 0.080, 0.100 } }, { "Moonlit blue", { 0.620, 0.720, 0.950 } } },
	dwarf = { { "Fiery red", { 0.850, 0.300, 0.120 } }, { "Ginger", { 0.950, 0.500, 0.200 } }, { "Copper", { 0.889, 0.417, 0.167 } }, { "Brown", { 0.400, 0.240, 0.130 } }, { "Black", { 0.110, 0.083, 0.069 } }, { "Iron grey", { 0.550, 0.550, 0.550 } }, { "White", { 1.000, 1.000, 1.000 } } },
	orc = { { "Black", { 0.110, 0.083, 0.069 } }, { "Dark brown", { 0.306, 0.181, 0.097 } }, { "Iron grey", { 0.550, 0.550, 0.550 } }, { "Bone white", { 0.950, 0.920, 0.850 } }, { "Blood red", { 0.550, 0.120, 0.100 } } },
	halfling = { { "Chestnut", { 0.528, 0.278, 0.139 } }, { "Brown", { 0.400, 0.240, 0.130 } }, { "Honey", { 0.950, 0.680, 0.350 } }, { "Strawberry", { 1.000, 0.680, 0.500 } }, { "Auburn", { 0.694, 0.236, 0.111 } }, { "Black", { 0.110, 0.083, 0.069 } } },
	fae = { { "Lilac", { 0.800, 0.650, 1.000 } }, { "Violet", { 0.580, 0.330, 0.780 } }, { "Moss", { 0.380, 0.600, 0.320 } }, { "Sky", { 0.550, 0.750, 1.000 } }, { "Rose", { 1.000, 0.600, 0.750 } }, { "Silver", { 0.850, 0.880, 0.950 } }, { "White", { 1.000, 1.000, 1.000 } } },
}
M.SKIN_NORM, M.HAIR_NORM = 0.85, 0.8
return M
