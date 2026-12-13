-- Everything said in chats and on dates. Placeholders: {job} {place} {travel} {food} (hers),
-- {me} (your first name), {myjob} (your title), {q} {a} (one of her profile prompts and her answer).
local M = {}

M.TONES = { "warm", "witty", "flirty", "curious", "direct" }
M.TONE_NAME = { warm = "Warm", witty = "Witty", flirty = "Flirty", curious = "Curious", direct = "Direct" }

-- how each of her true traits takes each tone (-3 .. +3)
M.TASTE = {
	SWEET = { warm = 3, witty = 1, flirty = 0, curious = 2, direct = -1 },
	SHY = { warm = 3, witty = 1, flirty = -3, curious = 2, direct = -3 },
	BOLD = { warm = -1, witty = 2, flirty = 2, curious = 0, direct = 3 },
	SEDUCTIVE = { warm = -1, witty = 1, flirty = 3, curious = 0, direct = 2 },
	WITTY = { warm = 0, witty = 3, flirty = 1, curious = 1, direct = 0 },
	DRIVEN = { warm = 0, witty = 0, flirty = -1, curious = 2, direct = 3 },
	HOMELY = { warm = 3, witty = 1, flirty = -2, curious = 2, direct = -1 },
	WILD = { warm = -1, witty = 2, flirty = 2, curious = 0, direct = 2 },
	NERDY = { warm = 1, witty = 2, flirty = -1, curious = 3, direct = 0 },
}

-- her messages, by topic. { text, voice } where voice (a trait) means she only says it if she has that trait
M.HOOK = {
	open = {
		{ "Hi! Your profile made me smile. That's rare on here." },
		{ "Okay, I'll go first. Hi.", "BOLD" },
		{ "Hey… I don't usually message first. Hi.", "SHY" },
		{ "So. Are you as interesting as your photos suggest?", "SEDUCTIVE" },
		{ "Hello! Rate my profile out of 10. Be honest.", "WITTY" },
		{ "Hi. I have exactly 4 minutes before my next meeting. Impress me.", "DRIVEN" },
		{ "Hiii. Where are you from originally?", "HOMELY" },
		{ "Hey stranger. What's the most spontaneous thing you've done this year?", "WILD" },
		{ "Hi! Quick question: what are you reading right now?", "NERDY" },
	},
	work = {
		{ "Long day. Being a {job} is not what the brochure promised." },
		{ "Work was insane today. I think I deserve an award, or at least a samosa." },
		{ "Just closed something big at work. I'm unbearable right now, sorry.", "DRIVEN" },
		{ "My boss said \"quick call\" and it was 90 minutes. Send help.", "WITTY" },
		{ "I like my work, honestly. Most days. Do you like yours?", "SWEET" },
		{ "Work is fine. I'd rather hear about you.", "SEDUCTIVE" },
	},
	weekend = {
		{ "What's your ideal weekend? Mine involves {place}." },
		{ "Weekend plans? I have none and I'm thrilled about it.", "SHY" },
		{ "I might drive somewhere random this weekend. Thoughts?", "WILD" },
		{ "Family lunch on Sunday. Mandatory. Attendance is taken.", "HOMELY" },
		{ "Weekends are for catching up on work. Don't judge me.", "DRIVEN" },
		{ "I'm free Saturday night. Just saying.", "SEDUCTIVE" },
	},
	food = {
		{ "Important question: what's your comfort food? Mine is {food}." },
		{ "I just ate so much I can't feel my legs.", "WITTY" },
		{ "I made dinner for everyone tonight. They didn't even say thank you.", "HOMELY" },
		{ "Best thing you've eaten in Delhi. Go.", "BOLD" },
		{ "I'm on a diet. It's going terribly. Distract me.", "SWEET" },
	},
	travel = {
		{ "If you could leave tomorrow, where would you go? I'd go back to {travel}." },
		{ "I've been looking at flights for an hour. I have no money. This is my hobby.", "WILD" },
		{ "Mountains or beaches? Choose carefully, this matters.", "WITTY" },
		{ "I haven't taken a real holiday in two years. Is that bad?", "DRIVEN" },
		{ "I went to {travel} once and cried at the view. Embarrassing.", "SWEET" },
	},
	family = {
		{ "My mom just asked if I'm \"talking to anyone\". I said no. Was I lying?" },
		{ "Are you close to your family? Mine is very… involved.", "HOMELY" },
		{ "My family thinks I should be married by now. I think they should mind their business.", "BOLD" },
		{ "I miss home sometimes. Delhi is a lot.", "SHY" },
		{ "My dad sends me forwards every morning. I've started replying with memes.", "WITTY" },
	},
	ambition = {
		{ "Where do you see yourself in five years? Sorry, that sounds like an interview." },
		{ "I want to run my own thing one day. Is that crazy?", "DRIVEN" },
		{ "I don't really have a five-year plan. I have a five-minute plan.", "WILD" },
		{ "I'm thinking of going back to study. Something I actually care about.", "NERDY" },
		{ "Honestly I just want a quiet, happy life. Is that allowed?", "HOMELY" },
	},
	prompt = {
		{ "You didn't say anything about my \"{q}\" answer. Rude." },
		{ "So, \"{a}\" Do you agree or not?", "BOLD" },
		{ "I wrote \"{a}\" at 2am. I stand by it.", "WITTY" },
	},
	looking = {
		{ "Can I ask what you're looking for on here?" },
		{ "Let's be honest. What do you actually want from this app?", "BOLD" },
		{ "I'm not sure what I'm looking for, honestly. Are you?", "SHY" },
		{ "Are you a \"see where it goes\" person or a \"knows what he wants\" person?", "DRIVEN" },
	},
	you = {
		{ "Tell me something about you that isn't on your profile." },
		{ "So you're a {myjob}. Do you actually like it?", "DRIVEN" },
		{ "What's the last thing that made you really laugh?", "WITTY" },
		{ "What were you like as a kid? I bet you were trouble.", "SWEET" },
		{ "What's your worst habit? I need to know what I'm dealing with.", "BOLD" },
	},
	late = {
		{ "Can't sleep. What are you doing?" },
		{ "It's 1am and I'm thinking about whether you're a good kisser. Hypothetically.", "SEDUCTIVE" },
		{ "Up late reading. Are you a night person?", "NERDY" },
		{ "Just got home. That party was a lot. Are you awake?", "WILD" },
		{ "Are you awake? I had a weird dream and you were in it.", "BOLD" },
	},
	rough = {
		{ "Today was rough. Not looking for advice, just… hi." },
		{ "Had a fight with my mom. I hate when that happens.", "HOMELY" },
		{ "Didn't get the thing I worked really hard for. Whatever. I'm fine.", "DRIVEN" },
		{ "Bad day. Distract me with something stupid please.", "WITTY" },
	},
}
M.TOPICS = { "work", "weekend", "food", "travel", "family", "ambition", "prompt", "looking", "you", "late", "rough" }

-- your replies, by topic and tone (one is picked at random)
M.REPLY = {
	open = {
		warm = { "Hi! Your profile made me smile too. How's your week going?", "Hey, really glad we matched. How's your day been?" },
		witty = { "I was promised the app would find me someone who laughs at my jokes. Let's test it.", "Hi. I've rehearsed this opener in the mirror. How am I doing?" },
		flirty = { "Hi. Your photos should come with a warning.", "So I matched with you and now I can't focus on work. Thanks a lot." },
		curious = { "Hi! Your answer about \"{q}\" needs a full explanation.", "Hey! I have questions about your profile. Many questions." },
		direct = { "Hi, I'm {me}. I liked your profile and wanted to say hello. Drinks sometime?", "Hey. I'll be straight: I'd like to get to know you." },
	},
	work = {
		warm = { "That sounds exhausting. I hope you're putting your feet up now.", "You've earned a quiet evening. Proud of you for getting through it." },
		witty = { "Samosa sent via thought. Please confirm receipt.", "I'll write to the brochure people. Strongly worded letter." },
		flirty = { "If you need someone to take your mind off it, I'm available.", "Hard-working and cute. Unfair combination." },
		curious = { "What do you actually do all day as a {job}? I want the real version.", "What's the best and worst part of your job?" },
		direct = { "Sounds like you need a drink. This week?", "Sounds like a lot. Want to vent over coffee tomorrow?" },
	},
	weekend = {
		warm = { "That sounds lovely. I'd happily do nothing with you.", "{place} sounds perfect. You should do exactly what makes you happy." },
		witty = { "My ideal weekend is 60% sleep, 30% food, 10% regret.", "Bold of you to assume I have plans. I have a sofa." },
		flirty = { "If your weekend has room for one more, I volunteer.", "Free Saturday night? I might have a plan for that." },
		curious = { "What would make it a perfect weekend for you?", "Are you a planner or do you just see what happens?" },
		direct = { "Let's do something this weekend. Saturday?", "I'm free Sunday. Coffee?" },
	},
	food = {
		warm = { "Mine is my mother's dal. Nothing comes close.", "Comfort food is sacred. I respect {food} deeply." },
		witty = { "Comfort food? Anything I didn't have to cook.", "My diet consists of good intentions and butter chicken." },
		flirty = { "I'd rather hear about it over dinner. My treat.", "You, me, and {food}. That's a date idea." },
		curious = { "Where do you get the best {food} in Delhi?", "Do you cook? What's your signature dish?" },
		direct = { "Let me take you for the best chole bhature in Delhi.", "Food tour this week? You pick, I pay." },
	},
	travel = {
		warm = { "{travel} sounds magical. You should go back soon.", "I love that you have a place that feels like that." },
		witty = { "I'd go anywhere with a beach and no WhatsApp groups.", "Looking at flights you can't afford is a sport. Respect." },
		flirty = { "Take me with you. I pack light.", "I'd follow you to {travel}, no questions asked." },
		curious = { "What's the best trip you've ever taken?", "What made {travel} so special?" },
		direct = { "Let's plan a trip. Somewhere close first. A test run.", "Mountains. Definitely mountains. When are we going?" },
	},
	family = {
		warm = { "Family is everything. Mine drives me mad, but I'd do anything for them.", "That's sweet. It sounds like they really care about you." },
		witty = { "Tell her you're talking to a very charming man. Technically true.", "My mom has a shortlist for me. It's laminated." },
		flirty = { "Tell her you might be talking to someone. Very soon.", "I'm great with mothers. Just saying." },
		curious = { "What are they like, your family?", "Are you close to them?" },
		direct = { "I'd like to be the reason you say yes next time.", "Honestly, I'm close to mine. It matters to me." },
	},
	ambition = {
		warm = { "Whatever you choose, I think you'd be brilliant at it.", "Not crazy at all. You'd make it work." },
		witty = { "In five years I plan to be slightly taller and much richer.", "Five-minute plans are underrated. Mine is lunch." },
		flirty = { "My five-year plan just got more interesting.", "I like a woman with plans. Do I feature in any?" },
		curious = { "What would you do if money didn't matter?", "What's stopping you? Seriously, tell me." },
		direct = { "I want to make it big in my field. I'm working on it every day.", "Do it. Life's too short to wonder." },
	},
	prompt = {
		warm = { "I loved it, honestly. It told me a lot about you.", "It was my favourite thing on your profile." },
		witty = { "I was still recovering from it. Give me a minute.", "I've read it four times. I'm building a case." },
		flirty = { "I was saving my comments for when we meet.", "I agree completely. Prove it to me sometime." },
		curious = { "Okay, tell me the story behind \"{a}\"", "Was that answer true or are you playing games?" },
		direct = { "I agree with you. Mostly.", "Honestly? I'd like to hear you defend it in person." },
	},
	looking = {
		warm = { "Something real, eventually. Someone I can be myself with.", "Honestly? Someone kind. The rest we can figure out." },
		witty = { "A woman who'll share her fries. Is that too much to ask?", "World peace. And maybe a dinner date." },
		flirty = { "I wasn't sure until about five minutes ago.", "Someone exactly like you, apparently." },
		curious = { "Depends. What are you looking for?", "Can I answer after you do?" },
		direct = { "Something serious, if it's right. I'm not here to waste time.", "Honestly, I'm keeping it light for now. I'd rather say that up front." },
	},
	you = {
		warm = { "I volunteer on weekends sometimes. Don't tell anyone, it ruins my image.", "I'm a softie about my dog. Embarrassingly so." },
		witty = { "I once got lost in my own building. For forty minutes.", "I can name every Kishore Kumar song. Useless but impressive." },
		flirty = { "I'm better in person. You'll have to find out.", "I'll tell you everything. Over dinner." },
		curious = { "Ask me anything. Then I get to ask you the same.", "What do you want to know? I'm an open book with a few torn pages." },
		direct = { "I'm a {myjob}. I work hard, I want more, and I'm honest. That's me.", "Work, gym, family, repeat. Looking to add something better to the list." },
	},
	late = {
		warm = { "I'm here. Want to talk about anything?", "Can't sleep either. Tell me about your day." },
		witty = { "I'm awake and thinking about cheese. Normal stuff.", "Hypothetically? Very good. Allegedly." },
		flirty = { "I was thinking about you, actually.", "If you can't sleep, I know a cure." },
		curious = { "What's keeping you up?", "What's on your mind?" },
		direct = { "You should be asleep. But I'm glad you texted.", "Call me?" },
	},
	rough = {
		warm = { "I'm sorry. I'm here. No advice, just company.", "That sounds hard. You don't have to be fine." },
		witty = { "Here's something stupid: a pigeon stole my sandwich today. Pigeon: 1, me: 0.", "Emergency meme incoming. Brace yourself." },
		flirty = { "Can I take you out and make it better?", "You deserve a much better evening. Let me fix that." },
		curious = { "Do you want to talk about it?", "What happened?" },
		direct = { "Let me buy you dinner tomorrow. No discussion.", "You'll get the next one. I know it." },
	},
}

-- her reaction, by mood, in the voice of her strongest trait
M.REACT = {
	pos = {
		SWEET = { "Aww, that's really sweet of you :)", "Okay, you're making me smile at my phone." },
		SHY = { "Haha… thank you. That's nice.", "That made me blush a bit, not going to lie." },
		BOLD = { "Ha! Good answer. I like you.", "Okay, you pass. Barely." },
		SEDUCTIVE = { "Mm. Now you're getting interesting.", "Careful. I might start liking you." },
		WITTY = { "HAHAHA okay that was good.", "Stop, I'm laughing in a meeting." },
		DRIVEN = { "I like that. Clear and honest.", "Good answer. Most people waffle." },
		HOMELY = { "That's so lovely. My mom would like you.", "Aww. You're a nice one, aren't you?" },
		WILD = { "Yes! Finally someone fun on this app.", "Oh I like this energy." },
		NERDY = { "Oh, that's actually a really interesting answer.", "Okay, you've got my attention." },
	},
	neu = {
		SWEET = { "Haha okay :)", "That's nice." },
		SHY = { "Oh. Okay.", "Haha. Hmm." },
		BOLD = { "Hm. Okay.", "Sure." },
		SEDUCTIVE = { "Hm.", "If you say so." },
		WITTY = { "Lol okay.", "Noted." },
		DRIVEN = { "Okay.", "Fair." },
		HOMELY = { "Haha okay.", "Hmm, okay." },
		WILD = { "Cool cool.", "Haha sure." },
		NERDY = { "Interesting.", "Hm, okay." },
	},
	neg = {
		SWEET = { "Oh… okay. That's a bit much maybe.", "Hmm. Not sure how to take that." },
		SHY = { "Um… okay.", "…" },
		BOLD = { "That's a bit boring, no?", "Try harder." },
		SEDUCTIVE = { "Is that the best you've got?", "Yawn." },
		WITTY = { "Oof. Tough crowd, huh?", "That joke needs a doctor." },
		DRIVEN = { "Not really my thing.", "Let's not." },
		HOMELY = { "Hmm. That's a bit forward.", "Okay… let's slow down." },
		WILD = { "Bit serious for a Tuesday.", "Meh." },
		NERDY = { "That doesn't really answer the question.", "Hm. Not convinced." },
	},
}

-- what your notes learn when a tone lands (or falls flat) hard: keyed by her trait
M.CLUE = {
	SWEET = { pos = "She melts at kindness.", neg = "She flinched when you were blunt." },
	SHY = { pos = "Gentle and patient works. She opens up slowly.", neg = "Being forward makes her retreat." },
	BOLD = { pos = "She likes it straight and confident.", neg = "Soft talk bores her." },
	SEDUCTIVE = { pos = "Flirting lights her up.", neg = "Sweetness doesn't do much for her." },
	WITTY = { pos = "She loves banter. Make her laugh.", neg = "She wants more fun than that." },
	DRIVEN = { pos = "She respects ambition and directness.", neg = "Playing around wastes her time." },
	HOMELY = { pos = "Family and warmth matter to her.", neg = "Too fast, too forward for her." },
	WILD = { pos = "She's up for adventure.", neg = "Anything too serious bores her." },
	NERDY = { pos = "Real questions win her over.", neg = "She wants substance, not lines." },
}
M.TRAIT_WORD = { SWEET = "Sweet", SHY = "Shy", BOLD = "Bold", SEDUCTIVE = "Seductive", WITTY = "Witty",
	DRIVEN = "Driven", HOMELY = "Homely", WILD = "Wild", NERDY = "Nerdy" }

-- what she lets slip about what she wants (notes)
M.WANT_SLIP = {
	casual = "She let slip she isn't after anything serious right now.",
	long = "She mentioned wanting something that lasts.",
	marriage = "Marriage is on her mind. Her family is asking.",
	friends = "She likes to be friends first. No rush.",
	fwb = "She said, half joking, that relationships are too much work.",
	unsure = "She honestly doesn't know what she wants.",
	discreet = "She's married. She wants discretion, not drama.",
	sugar = "She keeps mentioning nice restaurants and older men who \"have their life sorted\".",
	leaving = "She might be leaving India next year.",
	seen = "She mostly wants someone to notice her.",
}

M.ASK_OUT = { "So… want to get a drink sometime?", "Can I take you out this week?", "I'd like to see you. Date?" }
M.SHE_ASKS = {
	"Okay, are you going to ask me out or should I do it?",
	"Let's skip the texting. When are you free?",
	"I think we should meet. This week?",
}
M.YES = { "Yes. I'd like that.", "Finally! Yes.", "Okay, okay. Yes :)", "Only if you pick somewhere good." }
M.NO = { "Maybe let's chat a bit more first?", "Not yet. Let's see.", "Hmm, I'm not sure yet." }
M.GHOST_BACK = { "Hey stranger", "Sorry, I disappeared. Life happened. Hi?", "Do you still remember me?" }
M.COLD = "She stopped replying."

-- dates
M.VENUES = {
	{ id = "movies", name = "Movies", cost = 1500, slots = 1, icon = "film", line = "A late show and shared popcorn." },
	{ id = "cheap", name = "Cheap eats", cost = 1000, slots = 1, icon = "restaurant", line = "Street food and a long walk." },
	{ id = "fine", name = "Fine dining", cost = 9000, slots = 1, icon = "star", line = "White tablecloths and a wine list." },
	{ id = "drive", name = "Long drive", cost = 2000, slots = 1, icon = "car", line = "Music, chai on the highway, no plan." },
	{ id = "picnic", name = "Picnic", cost = 1500, slots = 1, icon = "tree", line = "Sunder Nursery, a blanket, good snacks." },
	{ id = "getaway", name = "Weekend getaway", cost = 45000, slots = 3, icon = "airport", line = "Two nights in the hills." },
}
M.VENUE_TASTE = {
	SWEET = { picnic = 3, movies = 2, cheap = 1, fine = 0, drive = 1, getaway = 0 },
	SHY = { movies = 3, cheap = 2, picnic = 1, fine = -2, drive = 0, getaway = -3 },
	BOLD = { getaway = 3, drive = 2, fine = 1, cheap = 1, movies = -1, picnic = 0 },
	SEDUCTIVE = { fine = 3, getaway = 3, drive = 1, movies = 0, cheap = -2, picnic = -1 },
	WITTY = { cheap = 3, movies = 1, drive = 1, picnic = 1, fine = 0, getaway = 1 },
	DRIVEN = { fine = 3, cheap = 0, movies = -2, drive = 0, picnic = -1, getaway = 1 },
	HOMELY = { cheap = 3, picnic = 2, movies = 1, fine = 0, drive = 0, getaway = -3 },
	WILD = { drive = 3, getaway = 3, cheap = 1, movies = -2, fine = 0, picnic = 0 },
	NERDY = { movies = 2, picnic = 2, cheap = 1, fine = 0, drive = 0, getaway = 0 },
}

-- date beats: a moment, and three things you can do (each with a tone)
M.BEATS = {
	{ "She's quiet while you wait for the food.", { { "Ask about her day, properly.", "curious" }, { "Tell a ridiculous story about your boss.", "witty" }, { "Tell her she looks amazing tonight.", "flirty" } } },
	{ "She mentions her ex, then stops herself.", { { "Let it go and change the subject gently.", "warm" }, { "Ask what happened.", "curious" }, { "\"His loss.\"", "direct" } } },
	{ "She steals food off your plate.", { { "Steal it back. War.", "witty" }, { "Push the plate towards her.", "warm" }, { "\"That'll cost you.\"", "flirty" } } },
	{ "She asks what you really want from life.", { { "Talk honestly about your ambitions.", "direct" }, { "Turn it into a joke.", "witty" }, { "Ask what she wants first.", "curious" } } },
	{ "Her phone buzzes. It's her mother. Again.", { { "\"Take it, I don't mind.\"", "warm" }, { "\"Tell her I said hi.\"", "witty" }, { "Raise an eyebrow until she puts it away.", "direct" } } },
	{ "There's a band playing nearby.", { { "Pull her up to dance.", "flirty" }, { "Make up dramatic lyrics to the song.", "witty" }, { "Ask what music she grew up on.", "curious" } } },
	{ "She's cold.", { { "Give her your jacket.", "warm" }, { "Move closer.", "flirty" }, { "\"Let's go somewhere warmer.\"", "direct" } } },
	{ "The bill arrives.", { { "Pay without a word.", "direct" }, { "Offer to split. Modern times.", "curious" }, { "\"You get the next one. That means there's a next one.\"", "flirty" } } },
	{ "She tells you about something she's proud of.", { { "Tell her it's genuinely impressive.", "warm" }, { "Ask how she pulled it off.", "curious" }, { "\"Okay, now I'm intimidated.\"", "witty" } } },
	{ "An awkward silence.", { { "Hold her gaze and smile.", "flirty" }, { "\"So… seen any good memes lately?\"", "witty" }, { "Ask the question you've wanted to ask all night.", "direct" } } },
	{ "She asks about your family.", { { "Talk about them with real affection.", "warm" }, { "Do impressions of your relatives.", "witty" }, { "Keep it short and ask about hers.", "curious" } } },
	{ "The evening's ending. You're at her door.", { { "Kiss her goodnight.", "flirty" }, { "Hug her and say you had a great time.", "warm" }, { "Ask to see her again. Soon.", "direct" } } },
}

M.DATE_RESULT = {
	great = { "That was easily the best date she's had in ages. She's already texting you.", "She didn't want the night to end." },
	good = { "A good night. She's smiling on the way home.", "Easy, fun, warm. She'd see you again." },
	meh = { "It was fine. Just fine.", "Some sparks, some awkward silences." },
	bad = { "It didn't click. She left early.", "Not your night. She seemed distracted." },
}
M.NIGHT = { "The night didn't end at her door.", "She didn't go home that night.", "Later, neither of you could remember who kissed whom first." }

return M
