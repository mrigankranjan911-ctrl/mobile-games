-- Who you are, in words. Skills keep a hidden number (0-100); the player sees only its level.
-- Traits are earned by doing: each success or failure is a roll to move a rung, and the odds grow with each one since the last change.
local M = {}

-- a skill's level starts at these values; gains slow after level 2
M.AT = { 0, 25, 45, 65, 90 }
M.SLOW = { 1, 1, .55, .18, .1 }
M.LV = {
	lrn = { "Barely lettered", "Lettered", "Well read", "A scholar", "Light of the age" },
	mar = { "Untried", "Can lead a troop", "A captain", "A general", "A conqueror" },
	cha = { "Awkward", "Pleasant", "Engaging", "Commanding", "Spellbinding" },
	sub = { "An open book", "Guarded", "Shrewd", "Cunning", "Chanakya's pupil" },
	loo = { "Plain", "Comely", "Handsome", "Striking", "The talk of the bazaar" },
}

-- the odds, in words
M.ODDS = { { 85, "sure" }, { 68, "likely" }, { 50, "fair" }, { 35, "uncertain" }, { 20, "unlikely" }, { 0, "long odds" } }

-- ladders: r is the rung (lo..hi, start s). up/dn: base chance and the step per win or loss since the last change.
-- names[r - lo + 1]; an empty name is not shown.
M.LADDER = {
	fgt = { e = "wounds, duels, bold women, the Rajputs", lo = 1, hi = 4, s = 2, n = "Fighting", names = { "A poor fighter", "A middling fighter", "A good fighter", "An excellent fighter" }, up = { 5, 3 }, dn = { 4, 6 },
		t = "Swords, wrestling and the fist. A good general may be a poor fighter, and the other way round." },
	ride = { e = "hunts, the Turanis", lo = 0, hi = 2, s = 0, n = "Horsemanship", names = { "", "A fine horseman", "Master of the hunt" }, up = { 3, 2 }, dn = { 3, 4 },
		t = "From hunts, hard rides and the polo field. The Turanis respect it; hunts go better." },
	ora = { e = "petitions, envoys, debates", lo = 0, hi = 2, s = 0, n = "Speech", names = { "", "A good speaker", "An orator" }, up = { 2, 1.5 }, dn = { 2, 3 },
		t = "From winning arguments in public. Petitions, envoys and debates go better." },
	pat = { e = "fame, Iqbal, clever women", lo = 0, hi = 2, s = 0, n = "Patronage", names = { "", "A patron of the arts", "A great patron" }, up = { 3, 2 }, dn = { 0, 0 },
		t = "From keeping poets, painters and musicians. Fame and Iqbal grow with it, and clever women notice." },
	mc = { e = "the people, sieges, plots", lo = -2, hi = 2, s = 0, n = "Mercy", names = { "Feared for cruelty", "Hard", "", "Merciful", "Known for mercy" }, up = { 3, 2 }, dn = { 6, 5 },
		t = "From what you do to people in your power. Mercy wins the people and slows surrenders; cruelty frightens enemies into opening their gates, and the court into plotting." },
	just = { e = "order in the provinces", lo = 0, hi = 2, s = 0, n = "Justice", names = { "", "Just", "Famed for justice" }, up = { 3, 2 }, dn = { 5, 5 },
		t = "From judging fairly, especially against the strong. The provinces keep better order." },
	hon = { e = "tricks, promises, envoys", lo = -2, hi = 2, s = 0, n = "Honesty", names = { "Faithless", "Two-faced", "", "Honest", "A man of his word" }, up = { 4, 3 }, dn = { 4, 3 },
		t = "From keeping your word, or not. The two-faced find tricks easier and promises harder; the great houses and the envoys trust an honest man." },
	pie = { e = "the ulama and the pandits", lo = -2, hi = 2, s = 0, n = "Faith", names = { "Godless", "Worldly", "", "Devout", "Saintly" }, up = { 4, 3 }, dn = { 4, 3 },
		t = "From prayer and pilgrimage, or wine and dancers. The ulama and the pandits watch it; the Iranis and Turanis prefer a man of the world." },
}
M.ORDER = { "fgt", "ride", "ora", "mc", "just", "hon", "pie", "pat" }
-- fight score used for checks, by rung
M.FIGHT = { 22, 40, 62, 82 }
return M
