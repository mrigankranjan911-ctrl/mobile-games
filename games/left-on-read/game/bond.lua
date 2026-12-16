-- How she sees you (1.0 slice 5, design section 17): 16 titles, each with nicknames.
-- The rules that pick a title live in love.lua (M.title_for); this is the words.
local M = {}

M.TITLES = {
	soulmate = { name = "Her soulmate", line = "She's stopped pretending there's anyone else.", nick = { "meri jaan", "love" }, f_nick = { "my love" } },
	house = { name = "Her pretend husband", line = "She plays house with you, and some days she forgets it's pretend.", nick = { "hubby", "jaanu" }, f_nick = { "hubby", "husband" } },
	daddy = { name = "Her sugar daddy", line = "You spoil her. She lets you, and makes sure you know she's worth it.", nick = { "daddy", "baby" } },
	sbaby = { name = "Her sugar baby", line = "She's older, she's got more, and she loves spoiling you.", nick = { "baby", "cutie" } },
	toy = { name = "Her boy toy", line = "She's older, and she's having the time of her life.", nick = { "trouble", "baby boy" } },
	guide = { name = "Her awakening", line = "Nobody ever showed her this side of herself. You did.", nick = { "mister", "teacher" } },
	rebel = { name = "Her rebellion", line = "Everything she was told not to do, she's doing with you.", nick = { "bad boy", "my bad idea" } },
	crime = { name = "Her partner in crime", line = "The two of you against every rule in the city.", nick = { "partner", "accomplice" } },
	escape = { name = "Her escape", line = "You're the door out of a life she didn't choose.", nick = { "my secret", "stranger" } },
	worship = { name = "Her worshipper", line = "She likes being adored, and you're very good at it.", nick = { "my fan", "admirer" } },
	safe = { name = "Her safe place", line = "With you she can finally put everything down.", nick = { "home", "my person" } },
	friend = { name = "Her best friend, with benefits", line = "She tells you everything. Then she stays the night.", nick = { "idiot", "dost" }, f_nick = { "idiot", "mate" } },
	equal = { name = "Her equal", line = "She's met her match, and she likes it.", nick = { "boss", "rival" } },
	trophy = { name = "Her trophy", line = "She likes being seen with you. A lot.", nick = { "handsome", "hero" } },
	secret = { name = "Her secret", line = "Nobody knows about you. That's how she likes it.", nick = { "my secret", "shh" } },
	holder = { name = "Her placeholder", line = "Someone to pass the time with, until someone better comes along.", nick = nil },
}

-- the ultimatum: she wants more than you're giving her
M.FUSE_WARN = { "%s has gone quiet about the future. Something's building.", "%s keeps bringing up her cousin's engagement. Pointedly." }
M.TOY_ASK = { "Are you ever going to commit to me, or am I just a toy to you?", "I need to know. Is this going anywhere, or am I just a toy to you?" }
M.TOY_MARRY = { "Are you ever going to marry me, or am I just a toy to you?" }

-- gifts she buys you
M.GIFT_LINE = { "\"Don't argue. Just wear it.\"", "\"I saw it and thought of you. Shut up and say thank you.\"", "\"You deserve nice things. Mostly because I'm seen with you.\"" }
M.TREAT_LINE = { "She's taking you out next time. Her treat, no arguments.", "She's booked the next date. And she's paying." }

return M
