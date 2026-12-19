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
		{ "Big week at work. I closed the thing I've been chasing for months. Now I'm dead.", "DRIVEN" },
		{ "My boss said \"quick call\" and it was 90 minutes. Send help.", "WITTY" },
		{ "Long day at work. Ten hours of meetings and one actual task.", "SWEET" },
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
		{ "Food question, and choose wisely: what's your comfort food? Mine is {food}.", "WITTY" },
		{ "Nothing beats home food. Mine is {food}. What's yours?", "HOMELY" },
		{ "Best thing you've eaten in Delhi. Go. Mine is {food}.", "BOLD" },
		{ "I'm on a diet and all I can think about is {food}. What's your weakness?", "SWEET" },
	},
	travel = {
		{ "If you could leave tomorrow, where would you go? I'd go back to {travel}." },
		{ "I've been looking at flights to {travel} for an hour. I have no money. This is my hobby.", "WILD" },
		{ "Mountains or beaches? I'm a {travel} person, so choose carefully.", "WITTY" },
		{ "I keep thinking about my trip to {travel}. Work hasn't let me go anywhere since.", "DRIVEN" },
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
		{ "Enough about my day. I'd rather hear about you.", "SEDUCTIVE" },
		{ "So you're a {myjob}. Tell me something about you that isn't on LinkedIn.", "DRIVEN" },
		{ "Tell me something funny about you. I need a laugh.", "WITTY" },
		{ "Tell me something about little-you. I bet you were trouble.", "SWEET" },
		{ "Tell me your worst habit. I need to know what I'm dealing with.", "BOLD" },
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
-- conversations deepen: light topics first, personal ones once you've talked a while, late-night ones last
M.TOPIC_TIERS = {
	{ "you", "weekend", "food", "work", "travel" },
	{ "prompt", "family", "ambition", "looking", "travel", "you" },
	{ "late", "rough", "family", "ambition", "you" },
}
-- how she moves to a new subject after reacting to yours
M.BRIDGE = {
	work = { "Ugh, okay. Real life:", "Anyway." },
	weekend = { "Anyway!", "Okay, more important:" },
	food = { "Important question though:", "Okay, but:" },
	travel = { "Okay, random thought.", "Random, but:" },
	family = { "Can I tell you something?", "Okay, slightly personal:" },
	ambition = { "Okay, real talk.", "Can I tell you something?" },
	prompt = { "Wait, back to my profile.", "Also!" },
	looking = { "Okay, let me just ask." },
	you = { "Okay, your turn." },
}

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
		warm = { "Sounds like a big one. I hope you're putting your feet up now.", "You've earned a quiet evening. Proud of you for getting through it." },
		witty = { "Samosa sent via thought. Please confirm receipt.", "I'll write to the brochure people. Strongly worded letter." },
		flirty = { "If you need someone to take your mind off it, I'm available.", "Hard-working and cute. Unfair combination." },
		curious = { "What do you actually do all day as a {job}? I want the real version.", "What's the best and worst part of your job?" },
		direct = { "Sounds like you need a drink. This week?", "Sounds like a lot. Want to vent over coffee tomorrow?" },
	},
	weekend = {
		warm = { "That sounds lovely. I'd happily do nothing with you.", "A slow weekend sounds perfect. You deserve one." },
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
		witty = { "I'd go anywhere with a beach and no WhatsApp groups.", "My travel plans mostly involve a sofa, but {travel} is tempting." },
		flirty = { "Wherever you're going, I'm in. I pack light.", "I'd follow you to {travel}, no questions asked." },
		curious = { "What's the best trip you've ever taken?", "What made {travel} so special?" },
		direct = { "Let's plan a trip. Somewhere close first. A test run.", "Mountains. Definitely mountains. When are we going?" },
	},
	family = {
		warm = { "Family is everything. Mine drives me mad, but I'd do anything for them.", "That's sweet. It sounds like they really care about you." },
		witty = { "My family WhatsApp group has 47 members and zero chill.", "My mom has a shortlist for me. It's laminated." },
		flirty = { "I'm great with families. Just saying.", "Your family sounds like fun. I'd like to meet them someday." },
		curious = { "What are they like, your family?", "Are you close to them?" },
		direct = { "Family matters to me too. I'm close to mine.", "Honestly, I'm close to mine. It matters to me." },
	},
	ambition = {
		warm = { "Whatever you choose, I think you'd be brilliant at it.", "I like how you think about this. You'd make it work." },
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
		BOLD = { "Ha! I like you already.", "Okay, you pass. Barely." },
		SEDUCTIVE = { "Mm. Now you're getting interesting.", "Careful. I might start liking you." },
		WITTY = { "HAHAHA okay that was good.", "Stop, I'm laughing in a meeting." },
		DRIVEN = { "I like that. Clear and honest.", "Nice. Most people waffle." },
		HOMELY = { "That's so lovely. My mom would like you.", "Aww. You're a nice one, aren't you?" },
		WILD = { "Yes! Finally someone fun on this app.", "Oh I like this energy." },
		NERDY = { "Oh, I like the way you think.", "Okay, you've got my attention." },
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
		NERDY = { "Hm. That's not really what I meant.", "Hm. Not convinced." },
	},
}

-- some subjects need their own kind of reaction
M.REACT_TOPIC = {
	rough = { pos = { "Thank you. That actually helps.", "You're sweet. I feel better already." }, neu = { "Yeah. Thanks.", "Mm." }, neg = { "I said no advice. But okay.", "Never mind." } },
	late = { pos = { "Mm. I like this version of you.", "Okay, now I definitely can't sleep." }, neu = { "Haha. Maybe.", "Hm. Goodnight, maybe." }, neg = { "Okay, I'm going to sleep now.", "Wow. Goodnight." } },
	looking = { pos = { "Okay. I like that answer.", "Good. Same, honestly." }, neu = { "Hm. Fair.", "Okay, noted." }, neg = { "Oh. Okay. Good to know.", "Hm. Not sure we want the same thing." } },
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
	{ id = "getaway", name = "Weekend getaway", cost = 45000, slots = 2, icon = "airport", line = "Two nights in the hills." },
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

------------------------------------------------------------------ part 3: once she's into you
M.REL_NAME = { dating = "Dating", casual = "Casual", fwb = "Friends with benefits", exclusive = "Exclusive",
	livein = "Living together", engaged = "Engaged", married = "Married" }

-- inviting her over
M.HOOK_YES = {
	SWEET = { "I was hoping you'd ask.", "Okay. I'll bring dessert." },
	SHY = { "…Okay. Yes.", "I'm nervous. But yes." },
	BOLD = { "Took you long enough.", "Be there in twenty." },
	SEDUCTIVE = { "I thought you'd never ask.", "Leave the door unlocked." },
	WITTY = { "Is this a Netflix-and-chill situation? Because I'm in.", "Only if there's food. Fine, even if there isn't." },
	DRIVEN = { "I have an early call. So let's not waste time.", "Clear your night. I'm coming over." },
	HOMELY = { "Okay. But I'm making you dinner first.", "Yes. Don't tell my mother." },
	WILD = { "Your place or somewhere crazier?", "On my way. Already." },
	NERDY = { "Yes. I'll bring the book I was telling you about. Maybe.", "Okay. Hypothesis: this is a great idea." },
}
M.HOOK_NO = {
	SWEET = { "I'm not there yet. Can we just get dinner?", "Not yet. I want it to mean something." },
	SHY = { "That's… a lot. Not yet, okay?", "I need a little more time." },
	BOLD = { "Not tonight. When I want to, you'll know.", "Slow down, tiger." },
	SEDUCTIVE = { "Patience. I'm worth it.", "Not yet. Make me want to." },
	WITTY = { "Bold move. Rejected, but bold.", "Buy me dinner first. Several, actually." },
	DRIVEN = { "Not this week. I'm swamped.", "Let's not rush this." },
	HOMELY = { "I'm not that kind of girl. Not yet, anyway.", "My family would kill me. Let's wait." },
	WILD = { "Not tonight. Ask me again somewhere unexpected.", "Hmm. Not feeling it tonight." },
	NERDY = { "I'd rather we got to know each other a bit more.", "Not yet. I overthink these things." },
}
M.HOOK_AFTER = { "She stayed till morning.", "Neither of you got much sleep.", "She left a note on your pillow: \"Again soon.\"", "Breakfast was late. Very late." }

-- gifts
M.GIFTS = {
	{ id = "flowers", name = "Flowers", cost = 1500, base = 4, taste = { SWEET = 3, SHY = 2, HOMELY = 2, SEDUCTIVE = -1 } },
	{ id = "books", name = "A book she mentioned", cost = 900, base = 3, taste = { NERDY = 5, SHY = 1 } },
	{ id = "perfume", name = "Perfume", cost = 7000, base = 6, taste = { SEDUCTIVE = 4, DRIVEN = 1 } },
	{ id = "tickets", name = "Concert tickets", cost = 9000, base = 6, taste = { WILD = 4, WITTY = 2, BOLD = 1 } },
	{ id = "jewellery", name = "Jewellery", cost = 45000, base = 11, taste = { SEDUCTIVE = 3, HOMELY = 2, DRIVEN = 1 }, sugar = 8 },
	{ id = "bag", name = "A designer bag", cost = 150000, base = 15, taste = { SEDUCTIVE = 4, DRIVEN = 2, NERDY = -3 }, sugar = 14 },
}
M.GIFT_LOVED = { "She sent you twelve heart emojis. Then a photo wearing it.", "She called you just to say thank you.", "\"You remembered. Nobody remembers.\"" }
M.GIFT_FINE = { "\"Aww, thanks!\"", "She liked it. Probably." }
M.GIFT_MEH = { "\"Oh… that's sweet.\" She put it in a drawer.", "\"You didn't have to.\" She meant it literally." }

-- a long talk: what she opens up about
M.DEEP = {
	SWEET = { "She told you about the grandmother who raised her, and cried a little.", "She admitted she gives too much and gets hurt." },
	SHY = { "She told you about being bullied at school. She's never told anyone that.", "She said she feels invisible in groups." },
	BOLD = { "She told you she's terrified of becoming her mother.", "She admitted she's never let anyone see her lose." },
	SEDUCTIVE = { "She said everyone wants her; nobody tries to know her.", "She told you about the man who broke her, and how she built the armour." },
	WITTY = { "She said the jokes started the year her parents split.", "She admitted she's funny so nobody looks closer." },
	DRIVEN = { "She told you about the promotion she's chasing and what she gave up for it.", "She said she doesn't know who she is without work." },
	HOMELY = { "She told you about the pressure at home to marry by thirty.", "She wants a family like her parents had. She's scared that's old-fashioned." },
	WILD = { "She told you she runs whenever things get real.", "She admitted the trips are partly running away." },
	NERDY = { "She told you about the PhD she dropped and still dreams about.", "She said she feels most alive in a library at 2am." },
}

-- meeting her people
M.FRIENDS_GOOD = { "Her friends loved you. Her best friend texted her \"KEEP HIM\".", "You won over the whole table." }
M.FRIENDS_BAD = { "Her friends were polite. Too polite.", "Her best friend didn't laugh at a single one of your jokes." }
M.FAMILY_GOOD = { "Her mother fed you until you couldn't move. That's a yes.", "Her father asked about your salary, then smiled. You passed." }
M.FAMILY_BAD = { "Her father asked about your salary, then went quiet.", "Her mother kept mentioning a doctor from their community." }
M.FAMILY_EARLY = "She hesitated. \"Meeting my family? That's… a big step.\""

-- defining it
M.DEFINE = {
	casual_yes = "\"Honestly? Casual suits me.\"",
	casual_hurt = "\"So I'm just casual to you. Good to know.\"",
	fwb_yes = "\"No drama, no labels. I like it.\"",
	fwb_hurt = "\"Wow. That's what you think of me?\"",
	livein_yes = "\"Yes! Your place or mine? Mine. Obviously.\"",
	livein_no = "\"Living together? I'm not ready for that.\"",
	propose_yes = "She said yes. Through tears. Loudly.",
	propose_no = "She looked at the ring for a long time. Then she said, \"I can't.\"",
	married_no = "\"I'm married. This was never going there.\"",
}
M.HER_ASK = {
	exclusive = "\"I need to ask. Where is this going? Are we exclusive or not?\"",
	livein = "\"I'm at yours every night anyway. Should we just move in together?\"",
	propose = "\"My parents keep asking what your intentions are. So… what are they?\"",
	gift = "\"My birthday's coming up. Just saying.\"",
	preg = "\"I need to tell you something, and I need you to not freak out. I'm pregnant. It's yours.\"",
}
M.BREAKUP = { hurt = "She went very quiet. Then she blocked you.", fine = "\"Yeah. I felt it too. Take care.\"", angry = "She threw her drink at you. Fair enough." }

------------------------------------------------------------------ 0.4.0: no cap on evenings, and the risks that come with it
M.INSIST = { "\"Not without protection. Non-negotiable.\"", "She handed you a condom without a word. Fair.", "\"Protection, or you're sleeping on the couch.\"" }
M.COME_YES = { "She'd asked for tonight. You didn't make her wait.", "Her message said one word: \"Tonight?\" You said yes before she'd finished typing.", "She wanted you tonight. She got you." }
M.USED = { "\"Do we ever actually go out anymore? Or am I just your late-night thing?\"", "She went quiet afterwards. \"Is this all we are?\"" }
M.GIFT_TOO_MANY = { "\"Another one? You don't have to keep buying me things.\"", "\"Okay, stop. I like you, not your credit card.\"" }
M.GIFT_SPOILT = { "\"Oh. Cute.\" She's had better, and she let you know it.", "She posted the last one. Not this one." }
M.TALK_TOO_MUCH = { "She yawned. \"Can we not talk about feelings tonight? Let's just do something.\"", "\"Babe. We talk every night. Let's go out.\"" }
M.TALK_AGAIN = { "Hours of talking about nothing and everything. Easy.", "You talked till 2am. Nothing new, just good.", "She fell asleep on the phone. You stayed on." }

-- she reaches out: come over, a gift hint, a long talk, a date (%s is the place)
M.INVITE = {
	come = {
		SEDUCTIVE = { "You up? Come over.", "I'm wearing the thing you like. Just saying.", "Door's open. Don't make me wait." },
		WILD = { "Bored. Come over. Now.", "Can't sleep. You know the fix.", "My flatmate's away. Get here." },
		BOLD = { "Come over tonight. That's not a question.", "I want you here. Twenty minutes?" },
		_ = { "Hey. Come over?", "Miss you. Come over tonight?", "Wine's open. Want to share it?" },
	},
	gift = {
		SEDUCTIVE = { "Saw the prettiest earrings at Khan Market today. Just saying.", "My perfume ran out. Tragic, I know." },
		DRIVEN = { "Got the promotion news soon. A girl likes to celebrate.", "My bag finally gave up. RIP." },
		_ = { "My birthday's coming up. Just saying.", "Walked past the cutest little shop today. Thought of you. And them." },
	},
	talk = {
		SHY = { "Rough day. Can you call me tonight? Like, a proper call.", "Can we just talk tonight? I don't want to be alone with my head." },
		SWEET = { "Long day. I just want to hear your voice. Call me?", "Can we talk tonight? Properly. I miss you." },
		NERDY = { "Read something that broke my brain. Need to talk it through. Tonight?", "Call me? I've been thinking about us. In a good way." },
		HOMELY = { "Mummy called again about marriage. Can we talk tonight?", "Come by tonight? I made too much food and I want to talk." },
		_ = { "Call me tonight? I've got a lot on my mind.", "Can we talk? Not text. Talk." },
	},
	date = {
		WITTY = { "I'm taking you out. Correction: you're taking me out. %s?", "Plan for the week: %s. You, me. Non-negotiable." },
		WILD = { "Let's do something. %s. Pick me up?", "I'm bored of Delhi. %s?" },
		BOLD = { "This week: %s. I've decided.", "You're taking me for %s. When?" },
		_ = { "Can we do %s this week?", "I'd love %s with you. When are you free?" },
	},
}
M.VENUE_ASK = { movies = "a late movie", cheap = "street food", fine = "a fancy dinner", drive = "a long drive", picnic = "a picnic", getaway = "a weekend in the hills" }
M.INVITE_NO = {
	come = { "\"Fine. Your loss.\"", "\"Wow. Okay.\"", "\"Noted.\" She left you on read." },
	gift = { "She dropped the subject. She didn't forget it.", "\"Okay, okay. It was a hint, not a demand.\"" },
	talk = { "\"Okay. Never mind.\" She didn't text again that night.", "\"It's fine. I'll figure it out.\"" },
	date = { "\"Some other time, then.\"", "\"You're always busy.\"" },
}

-- pregnancy: what she decides, and how your answer landed
M.PREG = {
	married = "\"I'm keeping it. And I'm staying with my husband. This is where we end.\"",
	married_stay = "\"I'm keeping it. He'll think it's his. And I'm not giving you up.\" Nobody else can ever know.",
	keep_in = "She cried, then laughed, then cried again. You're having a baby.",
	keep_support = "\"I'm keeping it. Thank you for letting it be my call.\" You're going to be a father.",
	keep_support_hurt = "\"I'm keeping it.\" A pause. \"'Whatever I decide'? I wanted to hear 'we'.\" You're going to be a father.",
	keep_no = "\"Then I'll do it without you.\" She's keeping the baby. You'll pay support.",
	keep_silent = "You never answered. She took that as your answer. She's keeping the baby, without you. You'll pay support.",
	keep_gone = "She's pregnant, and it's yours. She's keeping it. You'll pay support.",
	not_in = "She decided not to continue the pregnancy. It was her call. \"Knowing you'd have stayed means a lot.\"",
	not_support = "She decided not to continue the pregnancy. \"Thank you for leaving it to me.\" She held on to you a little longer than usual.",
	not_no = "She'd already decided not to continue the pregnancy. Your \"not ready\" still stung.",
	not_gone = "She was pregnant. She decided not to continue. She just thought you should know.",
}
M.PREG_ANSWERS = {
	{ "in", "I'm in. We do this together." },
	{ "support", "It's your call. I'll support whatever you decide." },
	{ "no", "I'm not ready for this." },
}

-- 0.8.4: she's about to leave; winning her back after you cheated
M.STAY_ASK = { "I think we need to talk. I don't know if this is working.", "Can we talk? I've been thinking maybe we should stop.", "I'm tired. I don't think I can do this anymore." }
M.STAY_YES = { "You talked till 3am. She's staying. \"Don't make me have this conversation again.\"", "She cried, then laughed at herself. \"Okay. One more try. A real one.\"", "\"I didn't actually want to leave. I wanted you to fight for it.\"" }
M.STAY_NO = { "\"I've already decided. I'm sorry.\" She meant both.", "She listened to all of it. Then she said goodbye anyway.", "\"You're saying the right things. Too late.\"" }
M.WINBACK_YES = { "Flowers, a letter, and four hours outside her building. She let you in.", "\"I hate that I missed you.\" She's giving you one more chance." }
M.WINBACK_NO = { "She read your message. She didn't reply.", "\"Please stop.\" Maybe give it time.", "Her friend answered the door. \"She doesn't want to see you.\"" }

-- 1.0: when you hit her blind spot, the side she guards, or get there too soon
M.JO_REACT = {
	blind = { "Okay. Why did that work on me.", "Huh. Nobody talks to me like that.", "I'm smiling at my phone like an idiot. Stop it.", "That's annoyingly exactly what I needed.", "Wait, say that again.", "You're not supposed to know that about me." },
	hidden = { "I don't usually let people see this side.", "Okay. You get to know this one. Don't make it weird.", "I haven't said that out loud to anyone.", "That's the real me, by the way. Most people never get here." },
	guard = { "Let's not go there.", "Haha. Anyway.", "That's a bit much for a Tuesday.", "We're not there yet.", "Okay, changing the subject." },
}

return M
