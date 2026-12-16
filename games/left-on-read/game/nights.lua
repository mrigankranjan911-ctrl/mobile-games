-- Nights (1.0 slice 4, design section 17). Where you spend the night, and what her drive wants.
-- Fade-to-black throughout: the choice and her reaction are shown, never the act.
local M = {}

M.PLACES = {
	{ id = "mine", name = "Your place", line = "Your flat, your music, your sheets." },
	{ id = "hers", name = "Her place", line = "Her flat, her rules." },
	{ id = "marital", name = "Her bed, while her husband's away", line = "His side of the bed. His photo on the wall.", married = true, risk = "husband" },
	{ id = "parents", name = "Her parents' house, while they're out", line = "Her childhood room, the door locked, one ear on the gate.", risk = "parents" },
	{ id = "hotel", name = "A hotel suite", line = "Room service, a view, a do-not-disturb sign.", cost = 12000 },
	{ id = "risky", name = "Somewhere you could be caught", line = "The terrace, the car, the office after hours.", risk = "caught" },
	{ id = "house", name = "Play house", line = "Dinner together, her in your shirt, a night like you're already married." },
}
M.BY = {}
for _, p in ipairs(M.PLACES) do M.BY[p.id] = p end

-- what each drive wants: the places, and whether she wants it raw
M.WANTS = {
	transgress = { places = { "marital", "parents", "risky" }, raw = true },
	seen = { places = { "risky", "hotel" } },
	house = { places = { "house", "mine" }, raw = true },
	cared = { places = { "mine", "house" } },
	adored = { places = { "hotel", "mine" } },
	charge = { places = { "hers", "risky" } },
}

-- when it's exactly what she wanted
M.MATCH = {
	transgress = { "The danger of it is the point. She's never been like this with anyone.", "She keeps laughing into your shoulder, breathless, like she's getting away with something. She is." },
	seen = { "She doesn't care who might see. Maybe she wants them to.", "Every sound outside makes her hold you tighter, and grin." },
	house = { "She calls you 'jaan' without thinking, then doesn't take it back.", "In the morning she makes you chai in your kitchen like she's always done it." },
	cared = { "For once she lets someone else take care of everything.", "She falls asleep on your chest before you've even turned off the light." },
	adored = { "She wants to be worshipped tonight. You oblige.", "She keeps catching you looking at her, and she loves it." },
	charge = { "She decides everything tonight. You let her.", "She tells you exactly what she wants. It's a long list." },
}
M.RAW_MATCH = { "Nothing between you tonight. That's what she wanted.", "She pulls you closer when you reach for the drawer. \"Don't.\"" }
M.RAW_WISH = { "She sighs when you reach for the drawer. She wanted it without.", "\"You and your rules,\" she says. She didn't want the condom." }

-- the place itself, when it isn't what moves her
M.PLAIN = {
	mine = { "She stays the night.", "She steals your side of the bed." },
	hers = { "Her place smells of her perfume. You stay till morning.", "She kicks you out at 7 a.m. with a smile and a coffee." },
	marital = { "She's quiet afterwards, looking at the ceiling.", "She changes the sheets before you've even left." },
	parents = { "You leave over the back wall at 2 a.m.", "Her old posters watch you the whole time." },
	hotel = { "The view's better than the room service. Barely.", "She orders everything on the menu at 3 a.m." },
	risky = { "Thrilling for you. Mostly nerve-wracking for her.", "She keeps asking if that was a footstep." },
	house = { "It's sweet. Maybe a little too sweet for her.", "She laughs at the domestic act, but she plays along." },
}

-- what can go wrong
M.RISK = {
	husband = { near = 0.10, caught = 0.04 },
	parents = { near = 0.10, caught = 0.05 },
	caught = { near = 0.12, caught = 0.03 },
}
M.NEAR = {
	husband = "A key in the front door. It was the maid. Your heart is still going.",
	parents = "The gate creaked at midnight. It was the wind. This time.",
	caught = "A security guard's torch swept past. You both froze, then ran.",
}
M.CAUGHT = {
	husband = "Her husband came home early.",
	parents = "Her parents came home early. Her father saw you on the stairs.",
	caught = "Someone from your office saw you both. It'll be all over the floor by Monday.",
}

return M
