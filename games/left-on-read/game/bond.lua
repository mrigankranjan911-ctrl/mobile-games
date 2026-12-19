-- How she sees you (1.1, design section 17). Not a count of what you did: the story she's telling herself
-- about you, given her life. Each title changes what she does next (effect). The rules are in love.lua.
local M = {}

M.TITLES = {
	-- a married woman on the app
	hubby = { name = "The husband he never was", effect = "child",
		line = "The dates, the long talks, the attention he never gave her. She's started wishing it was your child she carries.",
		nick = { "hubby", "jaan" }, f_nick = { "hubby", "love" } },
	indulge = { name = "Her indulgence", effect = "pamper",
		line = "She has the house, the money, the life. You're the one thing she chose for herself, and she spoils you for it.",
		nick = { "baby", "cutie" } },
	detour = { name = "Her detour", effect = "expiry",
		line = "She knows exactly what this is: one reckless stretch before she goes back to her life. She hasn't said when.",
		nick = { "trouble", "stranger" } },
	confidant = { name = "Her confidant", effect = "talks",
		line = "She tells you what she's never told him. The nights are almost beside the point.",
		nick = { "my person" } },
	-- a woman who wants to marry, or wants something real
	audition = { name = "The one she's auditioning", effect = "fuse_fast",
		line = "Quietly, she's checking whether you'd make a good husband. Every date is an interview you don't know you're in.",
		nick = { "mister" } },
	rehearse = { name = "Her pretend husband", effect = "pamper",
		line = "She plays house with you, and some mornings she forgets it's pretend.",
		nick = { "hubby", "jaanu" }, f_nick = { "hubby", "husband" } },
	weakness = { name = "Her weakness", effect = "fuse_slow",
		line = "You're everything her plan said to avoid. She keeps coming back anyway.",
		nick = { "my weakness", "bad habit" } },
	-- younger, lighter, older
	first = { name = "Her first real thing", effect = nil,
		line = "She's never felt like this about anyone. She has nothing to compare you to, and that scares her.",
		nick = { "baby", "babu" }, f_nick = { "baby" } },
	mistake = { name = "Her favourite mistake", effect = nil,
		line = "She knows you're not forever. She'd do it all again anyway.",
		nick = { "trouble" } },
	daddy = { name = "Her sugar daddy", effect = "asks",
		line = "You keep her in the life she wants, and she makes sure you never regret it.",
		nick = { "daddy" } },
	toy = { name = "Her boy toy", effect = "pamper_light",
		line = "She's older, she's done with men who need fixing, and she's having the time of her life.",
		nick = { "baby boy", "kiddo" } },
	spring = { name = "Her second spring", effect = nil,
		line = "After her marriage ended she thought this part of her life was over. You proved her wrong.",
		nick = { "jaan" }, f_nick = { "love" } },
	-- the deep end
	person = { name = "Her person", effect = nil,
		line = "She's stopped looking. You're it.",
		nick = { "meri jaan", "love" }, f_nick = { "my love" } },
	harbour = { name = "Her safe harbour", effect = "pamper",
		line = "With you she can finally put everything down.",
		nick = { "home" } },
	equal = { name = "Her equal", effect = nil,
		line = "She's finally met someone who doesn't shrink next to her.",
		nick = { "partner", "boss" } },
	plusone = { name = "Her plus-one", effect = nil,
		line = "She likes walking into a room with you. She likes them looking.",
		nick = { "handsome" } },
	holder = { name = "Her placeholder", effect = nil,
		line = "Someone to pass the time with, until someone better comes along.",
		nick = nil },
}

-- the ultimatum: she wants more than you're giving her
M.FUSE_WARN = { "%s has gone quiet about the future. Something's building.", "%s keeps bringing up her cousin's engagement. Pointedly." }
M.TOY_ASK = { "Are you ever going to commit to me, or am I just a toy to you?", "I need to know. Is this going anywhere, or am I just a toy to you?" }
M.TOY_MARRY = { "Are you ever going to marry me, or am I just a toy to you?" }
-- the husband he never was: should she leave him?
M.LEAVE_ASK = { "I lie next to him and think about you. Tell me honestly. Should I leave him?", "If I left him, would you be there? Don't answer fast." }
-- her detour, ending
M.DETOUR_WARN = { "%s has been distant. She said something about getting back to normal.", "%s cancelled twice this season. She's pulling back." }
M.DETOUR_END = { "\"This was never going to be forever. You knew that.\" She kissed you once, and went back to her life.", "\"Thank you for this. I needed it.\" Then she was gone, back to her life." }

-- what you call her. fits = titles or drives it suits; needs = a condition it can't do without
M.HER_NAMES = {
	{ id = "wifey", name = "wifey", fits = { hubby = 1, rehearse = 1, person = 1, audition = 1, weakness = 1 }, serious = true,
		yes = "\"Wifey.\" She repeats it, trying it on. Then she smiles like she's been waiting for someone to say it.",
		no = "\"Wifey? Slow down. We're not there.\"" },
	{ id = "mummy", name = "mummy", fits = { indulge = 1, toy = 1 }, older = 5,
		yes = "She laughs, low. \"Mummy, is it?\" She's been spoiling you ever since.",
		no = "\"Absolutely not. Never call me that again.\"" },
	{ id = "baby", name = "my little baby", fits = { first = 1, harbour = 1 }, drives = { cared = 1, adored = 1 },
		yes = "She curls into you. \"Say it again.\"",
		no = "\"I'm not your baby. I'm a grown woman.\"" },
	{ id = "jaan", name = "jaan", fits = { hubby = 1, person = 1, rehearse = 1, spring = 1, confidant = 1 },
		yes = "\"Jaan.\" She goes quiet, then says it back.",
		no = "She pretends she didn't hear it." },
	{ id = "babe", name = "babe", fits = { mistake = 1, toy = 1, detour = 1, plusone = 1, first = 1 }, easy = true,
		yes = "\"Babe.\" She grins. \"Okay. I like that.\"",
		no = "\"Babe? Who are you, an American sitcom?\"" },
	{ id = "trouble", name = "trouble", fits = { mistake = 1, detour = 1 }, drives = { transgress = 1, seen = 1 },
		yes = "\"Trouble.\" She bites her lip. \"You have no idea.\"",
		no = "\"I'm not trouble. I'm just tired.\"" },
	{ id = "boss", name = "boss lady", fits = { equal = 1 }, drives = { charge = 1 }, trait = "DRIVEN",
		yes = "\"Boss lady.\" She actually blushes. Nobody's ever said it like it was a good thing.",
		no = "\"Don't. I get enough of that at work.\"" },
	{ id = "babygirl", name = "baby girl", fits = { daddy = 1 }, younger = 5,
		yes = "\"Baby girl.\" She bites her lip and looks up at you. \"Say it like that again, daddy.\"",
		no = "\"Ew. No. You're not that much older than me.\"" },
	{ id = "queen", name = "my queen", fits = { plusone = 1 }, drives = { adored = 1, seen = 1 },
		yes = "\"My queen.\" She lifts her chin. \"Finally. Someone who knows how to address me.\"",
		no = "\"Bit much, no? I'm a person, not a monarchy.\"" },
	{ id = "yaar", name = "yaar", fits = { confidant = 1, mistake = 1 }, easy = true, light = true,
		yes = "\"Yaar.\" She grins and punches your arm. \"Best friends who do this. I love it.\"",
		no = "\"Yaar? I'm not one of your college friends.\"" },
	{ id = "princess", name = "princess", fits = { daddy = 1, plusone = 1 }, drives = { adored = 1 }, younger = 5,
		yes = "\"Princess.\" She tilts her chin up. \"Finally, someone gets it.\"",
		no = "\"Do I look like I need rescuing?\"" },
}
-- when she starts calling you something, what you do with it
M.NICK_LEAN = "You lean into it. Now it's yours, both of you, and she says it like a secret."
M.NICK_LAUGH = "You laugh it off. She keeps using it anyway."
M.NICK_STOP = "\"Oh. Okay.\" She doesn't use it again. She doesn't use much of anything for a while."

-- gifts she buys you
M.GIFT_LINE = { "\"Don't argue. Just wear it.\"", "\"I saw it and thought of you. Shut up and say thank you.\"", "\"You deserve nice things. Mostly because I'm seen with you.\"" }
M.TREAT_LINE = { "She's taking you out next time. Her treat, no arguments.", "She's booked the next date. And she's paying." }

-- close calls: someone's coming. What do you do?
M.CLOSE = {
	husband = { title = "Her husband's home", text = "A key in the front door. It isn't the maid. She's gone white.",
		opts = {
			{ id = "hide", label = "Hide in the wardrobe", odds = 0.65, ok = "You stood among his shirts for forty minutes, not breathing. He never opened the door." },
			{ id = "run", label = "Out over the balcony", odds = 0.55, ok = "One floor down, a drainpipe, a torn shirt. You made it. Your knee didn't love it." },
			{ id = "face", label = "Stay. Face him with her." },
		} },
	parents = { title = "Her parents are back", text = "The gate. Car doors. Her mother's voice. They're early.",
		opts = {
			{ id = "hide", label = "Hide under her bed", odds = 0.65, ok = "Her mother came in to talk about a cousin's wedding for twenty minutes. You were under the bed for all of them." },
			{ id = "run", label = "Over the back wall", odds = 0.6, ok = "Over the wall and into the neighbour's bougainvillea. Scratched, but free." },
			{ id = "face", label = "Walk out and say namaste to her father" },
		} },
	caught = { title = "Someone's coming", text = "Footsteps, and a voice you know. Someone from your office.",
		opts = {
			{ id = "hide", label = "Duck down and stay still", odds = 0.6, ok = "They walked right past. She's shaking with laughter, and so are you." },
			{ id = "talk", label = "Act casual. You're just colleagues talking.", odds = 0.45, charm = true, ok = "\"Oh, hi! Just discussing the quarterly numbers.\" Somehow, it worked." },
			{ id = "face", label = "Own it. Hold her hand." },
		} },
}

return M
