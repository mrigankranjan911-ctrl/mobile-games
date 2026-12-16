-- Date moments (1.0 slice 3). Each moment: id, what happens, and four things you can do, each in a tone.
-- A date is 4 general moments, 1 from the venue, then the goodbye.
local M = {}

M.GENERAL = {
	{ "food", "She's quiet while you wait for the food.", { { "Ask about her day, properly.", "curious" }, { "Tell a ridiculous story about your boss.", "witty" }, { "Tell her she looks amazing tonight.", "flirty" }, { "Tell her there's no rush tonight. You're happy just sitting.", "warm" } } },
	{ "ex", "She mentions her ex, then stops herself.", { { "Let it go and change the subject gently.", "warm" }, { "Ask what happened.", "curious" }, { "\"His loss.\"", "direct" }, { "\"Should I be taking notes on what not to do?\"", "witty" } } },
	{ "steal", "She steals food off your plate.", { { "Steal it back. War.", "witty" }, { "Push the plate towards her.", "warm" }, { "\"That'll cost you.\"", "flirty" }, { "\"Order your own.\" Smile while you say it.", "direct" } } },
	{ "life", "She asks what you really want from life.", { { "Talk honestly about your ambitions.", "direct" }, { "Turn it into a joke.", "witty" }, { "Ask what she wants first.", "curious" }, { "Say you want people around you who feel like home.", "warm" } } },
	{ "mother", "Her phone buzzes. It's her mother. Again.", { { "\"Take it, I don't mind.\"", "warm" }, { "\"Tell her I said hi.\"", "witty" }, { "Raise an eyebrow until she puts it away.", "direct" }, { "Ask what her mother's like.", "curious" } } },
	{ "band", "There's a band playing nearby.", { { "Pull her up to dance.", "flirty" }, { "Make up dramatic lyrics to the song.", "witty" }, { "Ask what music she grew up on.", "curious" }, { "Walk over and request a song for her.", "direct" } } },
	{ "cold", "She's cold.", { { "Give her your jacket.", "warm" }, { "Move closer.", "flirty" }, { "\"Let's go somewhere warmer.\"", "direct" }, { "\"I'd offer my jacket, but I'm also freezing. Equality.\"", "witty" } } },
	{ "bill", "The bill arrives.", { { "Pay without a word.", "direct" }, { "Offer to split. Ask how she likes to do it.", "curious" }, { "\"You get the next one. That means there's a next one.\"", "flirty" }, { "Pay, and thank her for coming out.", "warm" } } },
	{ "proud", "She tells you about something she's proud of.", { { "Tell her it's genuinely impressive.", "warm" }, { "Ask how she pulled it off.", "curious" }, { "\"Okay, now I'm intimidated.\"", "witty" }, { "\"Smart and gorgeous. That's unfair.\"", "flirty" } } },
	{ "silence", "An awkward silence.", { { "Hold her gaze and smile.", "flirty" }, { "\"So. Seen any good memes lately?\"", "witty" }, { "Ask the question you've wanted to ask all night.", "direct" }, { "Say it's nice to just sit with her.", "warm" } } },
	{ "family", "She asks about your family.", { { "Talk about them with real affection.", "warm" }, { "Do impressions of your relatives.", "witty" }, { "Keep it short and ask about hers.", "curious" }, { "Tell her the hard parts too.", "direct" } } },
	{ "wrong", "The waiter brings her the wrong order.", { { "Send it back for her.", "direct" }, { "Offer to swap with yours.", "warm" }, { "\"Bold choice by the chef.\"", "witty" }, { "Ask what she'd have ordered anywhere in the world.", "curious" } } },
	{ "mirror", "She checks her reflection in a spoon.", { { "\"You don't need to. Trust me.\"", "flirty" }, { "\"Still there. I checked.\"", "witty" }, { "Tell her quietly that she looks lovely.", "warm" }, { "\"Stop. You look great. Eat.\"", "direct" } } },
	{ "worst", "She asks about your worst date ever.", { { "Tell the funniest disaster you've got.", "witty" }, { "Turn it around and ask about hers.", "curious" }, { "Tell the one that went wrong and then oddly right.", "warm" }, { "\"Ask me again after tonight.\"", "flirty" } } },
	{ "nervous", "She's nervous, talking fast.", { { "Tell her you're glad she's here. Let her slow down.", "warm" }, { "Match her speed until you're both laughing.", "witty" }, { "Ask about the thing she keeps circling back to.", "curious" }, { "Lean in. Let her lose her train of thought.", "flirty" } } },
	{ "couple", "A couple at the next table is fighting.", { { "Narrate it like a cricket match, under your breath.", "witty" }, { "Ask her who she thinks is right.", "curious" }, { "\"Promise me we never do that in public.\"", "direct" }, { "\"We'd fight better.\"", "flirty" } } },
	{ "disagree", "She says something you completely disagree with.", { { "Disagree. Out loud.", "direct" }, { "Ask why she thinks that.", "curious" }, { "Make a joke and move on.", "witty" }, { "Let it go. Not tonight.", "warm" } } },
	{ "touch", "She touches your arm while she's laughing.", { { "Catch her hand and hold it a beat.", "flirty" }, { "Smile, and let her hand stay there.", "warm" }, { "\"Careful. I bruise easily.\"", "witty" }, { "\"I like that.\"", "direct" } } },
	{ "dream", "She talks about a place she's always wanted to go.", { { "Ask her everything about it.", "curious" }, { "Tell her she'd love it there.", "warm" }, { "\"Take me with you.\"", "flirty" }, { "\"So when are you going? Pick a date.\"", "direct" } } },
	{ "friend", "Her friend texts 'how's it going?' and she shows you.", { { "Dictate a reply.", "witty" }, { "\"Tell her it's going dangerously well.\"", "flirty" }, { "\"Tell her you're in good hands.\"", "warm" }, { "\"Tell her you'll call tomorrow. Tonight's mine.\"", "direct" } } },
}

M.VENUE = {
	movies = {
		{ "film", "The film is terrible.", { { "Whisper running commentary.", "witty" }, { "Forget the film. Watch her instead.", "flirty" }, { "\"Want to leave?\"", "direct" }, { "Ask her afterwards how she'd have ended it.", "curious" } } },
		{ "scary", "A scary bit. She grabs your arm.", { { "Let her hold on.", "warm" }, { "Pretend you're more scared than her.", "witty" }, { "Put your arm around her.", "flirty" }, { "Ask after if she actually likes horror.", "curious" } } },
	},
	cheap = {
		{ "chaat", "Street chaat. She dares you to try the spiciest one.", { { "Eat it without blinking.", "direct" }, { "Eat it and narrate your own death.", "witty" }, { "\"Only if you feed it to me.\"", "flirty" }, { "Get her a lassi first, then try it.", "warm" } } },
		{ "roses", "A kid comes round selling roses.", { { "Buy one and give it to her without a word.", "warm" }, { "Buy the whole bunch.", "witty" }, { "Ask the kid his name, then buy one.", "curious" }, { "Smile and say no.", "direct" } } },
	},
	fine = {
		{ "wine", "The sommelier asks you to taste the wine.", { { "Taste, nod, done.", "direct" }, { "\"Notes of... grapes.\"", "witty" }, { "Ask him about it, properly.", "curious" }, { "Let her taste it instead.", "flirty" } } },
		{ "courses", "The tasting menu has eleven courses.", { { "Ask what each one is.", "curious" }, { "Score every course like a judge.", "witty" }, { "Make sure she's enjoying it, not just being polite.", "warm" }, { "Feed her a bite of yours.", "flirty" } } },
	},
	drive = {
		{ "music", "She takes over the music.", { { "Let her play everything she loves.", "warm" }, { "Fight her for the aux.", "witty" }, { "Sing the love song at her.", "flirty" }, { "Ask why this song.", "curious" } } },
		{ "dhaba", "A highway dhaba at midnight.", { { "Order for both of you.", "direct" }, { "Ask what she'd eat at 2 a.m. anywhere in the world.", "curious" }, { "Get her chai the way she likes it.", "warm" }, { "Share one plate.", "flirty" } } },
	},
	picnic = {
		{ "ants", "Ants are invading the picnic.", { { "Declare war on the ants.", "witty" }, { "Move everything without a fuss.", "warm" }, { "Pack up. New spot.", "direct" }, { "\"Guess we'll have to sit closer.\"", "flirty" } } },
		{ "clouds", "She lies back and looks at the clouds.", { { "Ask what she sees.", "curious" }, { "Lie down next to her.", "flirty" }, { "Fold your jacket under her head.", "warm" }, { "Name the clouds after her relatives.", "witty" } } },
	},
	getaway = {
		{ "bed", "The room has one bed. It was meant to have two.", { { "\"Oh no.\" Don't sound sorry.", "flirty" }, { "Call reception and complain very loudly. Then don't.", "witty" }, { "Tell her whatever she's comfortable with is fine.", "warm" }, { "Ask for another room. Mean it.", "direct" } } },
		{ "sunrise", "Sunrise. She's already up, out on the balcony.", { { "Bring her coffee.", "warm" }, { "Ask how long she's been up, and why.", "curious" }, { "Wrap one blanket around both of you.", "flirty" }, { "\"Don't move. I'm taking a picture.\"", "direct" } } },
	},
}

M.DOOR = { "door", "The evening's ending. You're at her door.", { { "Kiss her goodnight.", "flirty" }, { "Hug her and say you had a great time.", "warm" }, { "Ask to see her again. Soon.", "direct" }, { "\"Same time next week? I'll bring better jokes.\"", "witty" } } }

M.REACT = {
	pos = { "She laughs, properly.", "She's smiling at you over her glass.", "That landed.", "She leans in a little.", "Her eyes light up." },
	neu = { "She smiles politely.", "Hm. Fine.", "She nods.", "Okay. Moving on." },
	neg = { "She goes a bit cold.", "That didn't land.", "She checks her phone.", "An awkward pause." },
	blind = { "Something in her face changes. She didn't expect that to get to her.", "She goes quiet, then laughs at herself. \"Okay. That worked.\"", "She looks at you like she's seeing you for the first time." },
	hidden = { "She takes your hand. She doesn't let go.", "\"Nobody does that,\" she says, very softly.", "For a second she isn't performing at all." },
	guard = { "She closes up a little. Too close, too soon.", "\"Let's not,\" she says, lightly. But she means it." },
}
return M
