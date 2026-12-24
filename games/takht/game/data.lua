-- Takht: the fixed facts. Traits, powers, provinces, works, reforms, decrees, gear, the people at court.
local M = {}
M.TRAITS = { { id = "cha", name = "Charisma", icon = "chat", t = "People believe you, and want to." }, { id = "loo", name = "Looks", icon = "star", t = "People look twice, and remember." },
	{ id = "mar", name = "Martial skill", icon = "sword", t = "Sword, saddle and matchlock." }, { id = "sub", name = "Subterfuge", icon = "eye", t = "What you hear, and what you don't say." }, { id = "lrn", name = "Learning", icon = "book", t = "Persian, accounts, law and the old books." } }
M.TN = { cha = "Charisma", loo = "Looks", mar = "Martial skill", sub = "Subterfuge", lrn = "Learning" }

-- the standing powers of the empire (moods 0-100)
M.F = {
	{ id = "raj", name = "The Rajput houses", short = "Rajputs", man = "jaisingh", lead = "Raja Jai Singh of Amber", col = { .85, .42, .2 }, men = 14, icon = "sword",
		want = "Honour, rank and their own hills.", fear = "A throne that meddles in their temples or their marriages.", custom = "They'll fight a battle that they know is lost. They never forgive a broken oath.", bring = "Lancers" },
	{ id = "ira", name = "The Iranis", short = "Iranis", man = "asad", lead = "Asad Beg", col = { .3, .6, .72 }, men = 8, icon = "scroll",
		want = "The ministries. An empire, they say, is paperwork.", fear = "Turani swords, and a throne that can't read.", custom = "A promise counts when it's written down. They keep copies.", bring = "Guns and gunners" },
	{ id = "tur", name = "The Turanis", short = "Turanis", man = "qilich", lead = "Qilich Bahadur", col = { .66, .5, .38 }, men = 12, icon = "horse",
		want = "War, plunder and land.", fear = "Peace, and the pens that come with it.", custom = "They follow whoever led the last charge, and nobody else.", bring = "Horse archers" },
	{ id = "pur", name = "The Purabiyas", short = "Purabiyas", man = "bhairav", lead = "Raja Bhairav Singh", col = { .64, .7, .4 }, men = 16, icon = "tree",
		want = "Low rents, and their own chiefs over them.", fear = "The tax collector.", custom = "Eat with them and they're yours. Eat apart and they notice.", bring = "Matchlock men" },
	{ id = "ula", name = "The ulama", short = "Ulama", man = "nizam", lead = "Shaikh Nizam", col = { .5, .72, .56 }, men = 6, sway = .8, icon = "moon",
		want = "The law, kept, and a throne that fears God.", fear = "A king who's a law to himself.", custom = "They can't be bought by daylight. They remember who tried.", bring = "The Friday sermon", power = "6k men, and every pulpit in the empire: they bring the people, and their anger counts double" },
	{ id = "pan", name = "The pandits", short = "Pandits", man = "pandit", lead = "Pandit Gaga Bhatta", col = { .95, .66, .25 }, men = 6, sway = .6, icon = "lotus",
		want = "The temples safe, the old learning fed, and a dharmic king.", fear = "A Mughal in a dhoti.", custom = "They'll debate anything for three days. Walk out and you've lost.", bring = "The pilgrim towns", power = "6k men, and the temples and pilgrim towns: they bring the people, and their anger counts double" },
	{ id = "mer", name = "The bankers", short = "Bankers", man = "banker", lead = "Seth Virji Shah", col = { .9, .84, .66 }, men = 3, sway = .7, icon = "coins",
		want = "Safe roads, honest coin and loans repaid to the day.", fear = "War, and kings who forget what they've signed.", custom = "Everything's lent and nothing's given. They never raise their voices.", bring = "Ready money", power = "3k guards and 40 lakh of ready money; when they're angry, credit dries up" },
}
M.PRINCES = {
	{ id = "dara", name = "Dara Shikoh", man = "dara", t = "The eldest, the heir, the scholar. He's right about most things, and tells people so.", str = 76 },
	{ id = "aurangzeb", name = "Aurangzeb", man = "aurangzeb", t = "The third son. He prays, he waits, and he's never wasted a man or a word.", str = 79 },
	{ id = "shuja", name = "Shah Shuja", man = "shuja", t = "The second son, and your master in Bengal. He's brave, charming, and usually late.", str = 50 },
	{ id = "murad", name = "Murad Bakhsh", man = "murad", t = "The youngest. He'd fight the sea if somebody told him it was brave.", str = 50 },
}
M.X = {
	{ id = "ahom", name = "The Ahom kingdom", man = "ahom", t = "Hills, rivers and night attacks. They've never been conquered, and they mention it.", str = 50, gift = "war boats" },
	{ id = "arakan", name = "Arakan", man = "ahom", t = "The pirate coast of Mrauk-U. They take slaves from your delta.", str = 42, gift = "the sea road" },
	{ id = "persia", name = "Safavid Persia", man = "asad", t = "The Shah holds Kandahar, and calls you an innkeeper's son.", str = 85, gift = "horses" },
	{ id = "deccan", name = "Bijapur and Golconda", man = "mirjumla", t = "Two rich, tired sultanates on top of a mountain of diamonds.", str = 60, gift = "diamonds" },
	{ id = "maratha", name = "Shivaji", man = "shivaji", t = "Forts, hills and nerve. He's the cleverest man in India, and he's only just started.", str = 45, gift = "hill forts" },
	{ id = "firangi", name = "The hat-men", man = "portuguese", t = "Portuguese, Dutch and English. They've small forts, big ships and endless complaints.", str = 40, gift = "silver and guns" },
}
-- provinces: jama is what's assessed each harvest, in lakh of rupees; x, y are places on the map (0-1)
M.P = {
	{ id = "agra", name = "Agra and Awadh", jama = 92, x = 0.474, y = 0.3375, g = "grain and sugar" }, { id = "delhi", name = "Delhi and Punjab", jama = 88, x = 0.41, y = 0.25, g = "grain and horses" },
	{ id = "bihar", name = "Bihar", jama = 48, x = 0.665, y = 0.385, g = "saltpetre and opium" }, { id = "bengal", name = "Bengal", jama = 74, x = 0.775, y = 0.45, g = "muslin, silk and rice" },
	{ id = "rajputana", name = "Rajputana", jama = 40, x = 0.33, y = 0.36, g = "marble and lancers" }, { id = "gujarat", name = "Gujarat and Malwa", jama = 82, x = 0.345, y = 0.47, g = "cotton, indigo and ships" },
	{ id = "deccan", name = "The Deccan", jama = 56, x = 0.44, y = 0.57, g = "diamonds and trouble" }, { id = "kabul", name = "Kabul and Kashmir", jama = 26, x = 0.33, y = 0.12, g = "fruit, shawls and passes" },
}
M.NEWP = { ahom = { id = "assam", name = "Assam", jama = 30, x = 0.87, y = 0.35, g = "gold silk and elephants" }, arakan = { id = "arakan", name = "Arakan", jama = 22, x = 0.885, y = 0.54, g = "timber and the sea road" },
	persia = { id = "kandahar", name = "Kandahar", jama = 24, x = 0.15, y = 0.2, g = "horses and the pass" }, deccan = { id = "golconda", name = "Bijapur and Golconda", jama = 96, x = 0.47, y = 0.67, g = "diamonds" },
	maratha = { id = "konkan", name = "The Konkan forts", jama = 28, x = 0.35, y = 0.6, g = "hill forts" }, firangi = { id = "ports", name = "The hat-men's ports", jama = 34, x = 0.37, y = 0.71, g = "customs and guns" } }

-- great works [owner]: 8 to 12 years each, one at a time; a harvest is half a year
M.WORKS = {
	{ id = "palace", name = "The Palace of Nine Courts", icon = "palace", n = 18, cost = 5.5, iqb = 16, t = "White marble, running water and a hall for every season.", fx = "Every great house settles 6 points warmer. After a quarrel, they drift back to a kinder mood." },
	{ id = "library", name = "The House of Books", icon = "book", n = 12, cost = 2.3, iqb = 12, t = "Persian, Sanskrit, Arabic, Greek and Chinese under one roof, and a reading lamp for anybody who asks.", fx = "Reforms cost a fifth less." },
	{ id = "temple", name = "The Great Temple at Kashi", icon = "temple", n = 14, cost = 2.9, iqb = 15, t = "A tower that the boatmen will see from a day down the river.", fx = "The pandits and the people warm to you, every harvest." },
	{ id = "mosque", name = "The Friday Mosque of the Two Rivers", icon = "moon", n = 12, cost = 2.8, iqb = 13, t = "Red stone and black, with room for forty thousand to kneel.", fx = "The ulama's mood rises every harvest, and plots get harder to start." },
	{ id = "observatory", name = "The Instrument of the Heavens", icon = "star", n = 10, cost = 2, iqb = 11, t = "Sundials as high as a house. You'll know the hour to a breath, and the rains a season early.", fx = "Failed rains hurt half as much." },
	{ id = "garden", name = "The Garden of the Moon", icon = "tree", n = 10, cost = 2.7, iqb = 10, t = "A river terrace, planted for scent, to be seen at night.", fx = "The harem's happier, every harvest." },
	{ id = "university", name = "The University of Nalanda", icon = "campus", n = 16, cost = 4.2, iqb = 16, t = "It burned four hundred and sixty years ago. You're having it built again on its own bricks.", fx = "Children learn half as fast again, from you and from their tutors; scholars come to court, and your own Learning grows by 1 a harvest, up to 85." },
	{ id = "tomb", name = "The Tomb", icon = "landmark", n = 24, cost = 11, iqb = 20, t = "For somebody you lost, or for yourself. You don't have to say which.", fx = "Nobody who sees it will call you an upstart again." },
}
-- reform and technology: five levels each; someone always loses by it
M.REFORM = {
	{ id = "fields", name = "Fields and water", icon = "tree", cost = 30, hate = nil, t = "Wells, canals, maize, chillies and a second crop.", fx = "+7% harvest a level, and the rains matter less.", lv = { "Village wells", "The old canals cleared", "New canals in the Doab", "Seed from the New World", "Two harvests everywhere" } },
	{ id = "survey", name = "Honest revenue", icon = "scroll", cost = 26, hate = "tur", t = "Measure the land, write it down and pay the collector enough not to steal.", fx = "+6% collected a level. The Turanis hate it.", lv = { "Measuring ropes", "A register in every village", "Salaried collectors", "Receipts for farmers", "Nobody's above audit" } },
	{ id = "loom", name = "Workshops", icon = "loom", cost = 32, hate = "pan", t = "Imperial karkhanas: muslin, steel, paper and glass.", fx = "+9% trade a level. The old guilds grumble, and the pandits with them.", lv = { "Forty karkhanas", "Water-driven looms", "Crucible steel for export", "Paper and glass", "Guild charters" } },
	{ id = "arms", name = "Arms", icon = "sword", cost = 34, hate = "raj", t = "Cast guns, flintlocks, rockets, and drill.", fx = "+8% fighting strength a level. The Rajputs call it a coward's trade.", lv = { "Light field guns", "Flintlocks", "Rocket companies", "Standard calibres", "A drilled line" } },
	{ id = "sea", name = "The sea", icon = "ship", cost = 36, hate = nil, t = "Dockyards, charts and a fleet that flies your flag and not a hat-man's.", fx = "+9% trade a level, and the coast's safe.", lv = { "Dhaka dockyard", "Surat squadron", "Our own pilots", "A fleet in the Gulf", "Masters of the ocean" } },
	{ id = "learn", name = "Learning", icon = "book", cost = 22, hate = "ula", t = "Translators, schools, and a printing press.", fx = "+1 Iqbal a harvest for every two levels. The ulama don't trust the press.", lv = { "The translation house", "A school in every town", "The printing press", "Girls' schools", "The academy" } },
}
-- standing laws: on or off
M.DECREE = {
	{ id = "toll", name = "End the petty tolls", on = "Forty small taxes die in one morning. So do four hundred small incomes.", fx = { ppl = 8, mer = 8, tur = -5 }, t = "No more charge for crossing a bridge, gathering wood or being sad in public. Trade +8%, revenue -3%." },
	{ id = "slave", name = "End the slave trade", on = "It's read out at every port. At Hooghly a captain laughs, and then sees the guns.", fx = { ppl = 8, iqb = 4, pur = 6, tur = -8 }, t = "Nobody may be bought, sold or given in this empire, in the harem least of all. Trade -4%." },
	{ id = "jizya", name = "Bring back the jizya", on = "The crowd lies down in the road in front of the elephants. They don't get up.", fx = { ppl = -22, pan = -30, raj = -22, pur = -20, ula = 22, iqb = -8 }, t = "The tax on Hindus that Akbar ended in 1564. It'd bring in 25 lakh a harvest. From you, of all men, it would never be forgiven." },
	{ id = "temple", name = "Open temple lands", on = "The bells start at Kashi, and Mathura answers.", fx = { pan = 14, ppl = 6, raj = 5, ula = -8, dh = 10 }, t = "Temples keep their land tax-free and may build again. Revenue -3%." },
	{ id = "mosque", name = "Protect the mosque endowments", on = "The Shaikh reads it through twice, looking for the trick. There isn't one.", fx = { ula = 14, ira = 4, pan = -5, dh = -10 }, t = "Mosques and madrasas keep every grant that they've ever had. Revenue -3%." },
	{ id = "cow", name = "Ban cow slaughter", on = "The butchers of Agra petition you. They bring their children.", fx = { pan = 16, raj = 8, ppl = 4, ula = -14, tur = -6, dh = 14 }, t = "Akbar did it on some days. You'd do it on all of them." },
	{ id = "merit", name = "Rank by merit", on = "A water-carrier's son is made commander of five hundred. You hear the silence from here.", fx = { pur = 14, ppl = 8, raj = -8, tur = -8, ira = -5 }, t = "Any man can rise as high as he's able to. You ought to know." },
	{ id = "widow", name = "No burning of widows", on = "A woman in Ajmer walks away from a pyre, with your seal in her hand.", fx = { ppl = 4, iqb = 5, pan = -14, raj = -10, dh = -4 }, t = "Forbidden everywhere, whatever the family says, and whatever she's been told to say." },
}
-- what your own money buys
M.GEAR = {
	{ id = "sword", name = "Sword", icon = "sword", lv = { { "Village blade", 0 }, { "Damascus talwar", 120, "+4 Martial skill" }, { "Jahangir's own sword", 600, "+8 Martial skill" }, { "Zulfiqar-i Hind", 2400, "+12 Martial skill, +1 Iqbal a year" } }, k = "mar", v = { 0, 4, 8, 12 } },
	{ id = "spear", name = "Spear", icon = "spear", lv = { { "Bamboo lance", 0 }, { "Rajput nezah", 90, "+2 Martial skill" }, { "Gold-inlaid spear", 450, "+4 Martial skill" }, { "The hunting spear of kings", 1800, "+7 Martial skill" } }, k = "mar", v = { 0, 2, 4, 7 } },
	{ id = "gun", name = "Guns", icon = "gun", lv = { { "Borrowed matchlock", 0 }, { "Banduq from Lahore", 140, "Safer in battle" }, { "Akbar's Sangram", 700, "Much safer in battle" }, { "A pair of wheel-lock pistols", 2000, "As safe as you'll ever be" } }, k = "safe", v = { 0, 1, 2, 3 } },
	{ id = "armour", name = "Armour", icon = "shield", lv = { { "Quilted coat", 0 }, { "Mail and plate", 160, "The arrow's likelier to miss" }, { "Mirror armour", 800, "The arrow's much likelier to miss" }, { "Gilded steel of Lahore", 2600, "Hardly an arrow's chance" } }, k = "safe", v = { 0, 1, 2, 3 } },
	{ id = "robe", name = "Robes and jewels", icon = "gem", lv = { { "One good coat", 0 }, { "Dhaka muslin", 110, "+4 Looks" }, { "Pearls and spinels", 650, "+8 Looks" }, { "The Great Mughal diamond", 3200, "+12 Looks, +1 Iqbal a year" } }, k = "loo", v = { 0, 4, 8, 12 } },
	{ id = "books", name = "Your own books", icon = "book", lv = { { "A borrowed Gulistan", 0 }, { "Forty volumes", 100, "+4 Learning" }, { "Painted manuscripts", 600, "+8 Learning" }, { "Dara's own library", 2000, "+12 Learning" } }, k = "lrn", v = { 0, 4, 8, 12 } },
}
M.THRONE = { { "The plain masnad", 0, "A cushion. Babur had no more." }, { "The silver throne", 1500, "+3 Iqbal. It's heavy, plain and yours." }, { "The Lion Throne", 5000, "+6 Iqbal. Gold lions, after the old kings' seats." }, { "The Peacock Throne", 0, "It came with the palace. People look at it, and think of him." }, { "The Throne of the Sun Horse", 14000, "+15 Iqbal. Seven gold horses, a wheel of rubies and one empty place, for whoever comes next." } }

-- making him
M.BIRTH = { { id = "rajput", name = "Rajput", t = "Your grandfather had a fort. It had a leak.", fx = { mar = 8, raj = 8 }, r = "+8 Martial skill. The Rajputs warm to you." }, { id = "bhumihar", name = "Bhumihar", t = "Landed, learned and broke.", fx = { lrn = 4, cha = 4, pur = 8 }, r = "+4 Learning, +4 Charisma. The Purabiyas warm to you." },
	{ id = "kayastha", name = "Kayastha", t = "Your people have kept every king's accounts, and every king's secrets.", fx = { lrn = 8, ira = 8 }, r = "+8 Learning. The Iranis warm to you." }, { id = "brahmin", name = "Brahmin", t = "Your father wanted a priest. He's got you.", fx = { lrn = 6, cha = 2, pan = 10 }, r = "+6 Learning, +2 Charisma. The pandits warm to you." } }
M.GIFT = { { id = "cha", name = "A voice", t = "Men stop talking when you start." }, { id = "loo", name = "A face", t = "It's opened doors since you were twelve." }, { id = "mar", name = "A seat on a horse", t = "You could ride before you could lie." }, { id = "sub", name = "A quiet step", t = "Nobody ever remembers you were in the room." }, { id = "lrn", name = "A memory", t = "You've never had to read a thing twice." } }
M.FLAW = { { id = "proud", name = "Proud", t = "You can't let an insult pass.", r = "Delaying a debt costs you double the goodwill." }, { id = "wine", name = "Fond of wine", t = "It's only an evening. It's only ever an evening.", r = "Now and then you lose a move to the night before." }, { id = "soft", name = "Soft-hearted", t = "You remember their faces.", r = "Burying a man costs you twice as much Iqbal." }, { id = "spend", name = "Open-handed", t = "Nobody leaves you without a present.", r = "Your household costs a quarter more." } }
M.NAMES = { "Vikram", "Hemraj", "Ranjit", "Devendra", "Arjun", "Bhanu Pratap", "Mahendra", "Surya", "Chandra Sen", "Abhimanyu", "Rudra", "Jaswant", "Udai", "Samrat" }
M.REGNAL = { "Vikramaditya", "Samrat", "Maharajadhiraja", "Chakravartin" }

-- namak: what they're owed
M.OWE = { land = { "land", "A jagir of good land" }, rank = { "rank", "High rank at court" }, gold = { "gold", "Gold, and a lot of it" }, marriage = { "marriage", "Your hand, for a daughter of theirs" }, faith = { "faith", "Your protection for their faith" } }

M.MAHAL = { { id = "H", name = "Hindustani", back = "raj", col = { .9, .5, .25 } }, { id = "P", name = "Irani", back = "ira", col = { .35, .66, .75 } }, { id = "S", name = "Purabi", back = "mer", col = { .55, .72, .45 } }, { id = "K", name = "Circassian", back = "tur", col = { .68, .58, .82 } } }
M.FAITH = { H = "Hindu", M = "Muslim", J = "Jain", B = "Buddhist", S = "Sikh", Z = "Zoroastrian", X = "Christian" }
M.RANK = { R = "Imperial blood", P = "Princess", N = "Noble house", C = "Commoner" }
M.TRAITN = { clever = "Clever", ambitious = "Ambitious", shy = "Shy", warm = "Warm", proud = "Proud", bold = "Bold", merry = "Merry", pious = "Devout" }
-- an evening with her: how each kind of woman takes each kind of attention
M.WOO = { { id = "talk", name = "Talk, and listen", icon = "chat", trait = "cha" }, { id = "gift", name = "Bring a gift", icon = "gem", trait = "loo", purse = 20 }, { id = "ride", name = "Take her somewhere", icon = "horse", trait = "mar" }, { id = "verse", name = "Verses and music", icon = "lute", trait = "lrn" }, { id = "quiet", name = "Say nothing much", icon = "moon", trait = "sub" } }
-- what each kind of woman admires in a man: first, then second
M.ADMIRE = { clever = { "lrn", "sub" }, ambitious = { "fame", "cha" }, shy = { "lrn", "cha" }, warm = { "cha", "loo" }, proud = { "mar", "fame" }, bold = { "mar", "loo" }, merry = { "cha", "loo" }, pious = { "lrn", "cha" } }
M.LIKES = { clever = { talk = 2, verse = 2, gift = -1, ride = 0, quiet = 0 }, ambitious = { gift = 2, talk = 1, ride = 0, verse = 0, quiet = -1 }, shy = { quiet = 2, verse = 1, talk = 0, gift = 0, ride = -1 }, warm = { talk = 2, quiet = 1, ride = 1, gift = 0, verse = 0 },
	proud = { ride = 1, verse = 1, talk = 0, gift = -1, quiet = 2 }, bold = { ride = 2, talk = 1, gift = 0, verse = -1, quiet = 0 }, merry = { verse = 2, ride = 1, gift = 1, talk = 0, quiet = -1 }, pious = { quiet = 2, talk = 1, verse = 1, gift = -1, ride = 0 } }
M.HEARD = {
	talk = { [2] = "She forgets to send for the lamps. Somewhere past midnight you're both still arguing, and neither of you wants to win.", [1] = "She laughs, properly, once, and looks surprised at herself.", [0] = "It's pleasant. You both say the things that people say.", [-1] = "She waits for you to finish, very politely." },
	gift = { [2] = "She puts it on at once and doesn't take it off. She's already planning who'll see it.", [1] = "She's pleased, and tells you that you shouldn't have, and means about half of it.", [0] = "She thanks you. A maid puts it away with the others.", [-1] = "'Is that what I cost?' she says. It isn't entirely a joke." },
	ride = { [2] = "She's off before you've mounted. You catch her at the river, or she lets you.", [1] = "You come back late, with mud to the knee, and neither of you explains it to the guards.", [0] = "The view's very fine. You both say so.", [-1] = "She holds on to everything there is to hold, and is brave about it, and won't look down." },
	verse = { [2] = "You start the couplet and she finishes it, and then she takes it somewhere better.", [1] = "She asks for the second verse again, and keeps her eyes shut while you say it.", [0] = "The musicians are excellent. She says so.", [-1] = "She yawns. She's mortified. She does it again." },
	quiet = { [2] = "Nothing's said for an hour. When you get up to go she says, 'Not yet.'", [1] = "She moves a little nearer, to share the lamp. There are two lamps.", [0] = "You sit. The fountain does most of the talking.", [-1] = "'Are you ill?' she asks, after ten minutes of it." } }
M.NIGHT = { "She sends the maids away herself. She puts out the lamps one at a time, and leaves one.", "'Stay,' she says. It isn't a request, or an order. It's only what she'd like.", "It rains. The doors are open on the garden, and neither of you gets up to shut them.", "She takes the turban off you as though she were disarming you, and perhaps she is.", "The guard's changed twice before either of you notices that there's a guard.", "She laughs in the dark at something you didn't know was funny. In the morning she still won't tell you." }
M.HELP = {
	{ "What you're doing", "It's 1652. You're eighteen, and you work for a small landlord in Bihar. Five years from now the Emperor will fall ill and his sons will fight for his throne. Be ready. You can take it from all of them." },
	{ "Seasons and moves", "Each turn is a season, and a season's four moves. Training, work, court visits and plans cost a move each, and you can train on the throne too. Women and children never cost a move. When they're spent, end the season. On the throne each turn is a harvest, half a year: a morning, the petitions of the Diwan-i Aam and the Diwan-i Khas, and three moves for everything else." },
	{ "Your five skills", "Charisma, Looks, Martial skill, Subterfuge and Learning. Nearly everything you try rests on one of them, and the chance is always shown. Fame you can't train. You earn it." },
	{ "Namak", "It means salt. When someone backs you, you've eaten their salt, and you owe them. The promises win the war, and then they fall due. You can pay, delay, break your word, or bury the man. Everybody watches which." },
	{ "Two treasuries", "The Khazana is the state's gold, counted in lakh. Your own purse is in gold mohurs. Crown land pays the Khazana. The rest of the land is held in jagirs by mansabdars, who keep most of your army from it, as they did under Shah Jahan. The Khazana pays only its own troops, so peace is cheap and war isn't. If the jagirs can't keep your men, they drift home. Revenue that isn't collected is carried as arrears, and comes in later. Tap the accounts on the Empire page. The state pays for armies, reforms and great works. You pay for your swords, your throne and your household." },
	{ "Iqbal", "The fortune of kings. Great works, just rulings and victories raise it. It's what keeps an upstart on a throne." },
	{ "Dharma and Sulh", "You're a Hindu on a Mughal throne. Lean to dharma and the temples and Rajputs love you. Lean to Sulh, peace with all, and the whole court holds together. Go too far either way and it splits." },
	{ "The harem", "Wives are Hindu, Buddhist or Jain, from houses of rank, and there's no limit. Women of any faith or family can be concubines, with a household and an income. Nobody's bought, and nobody's made to stay. Win her heart first. She'll ask you to stay when she wants you to. On the throne, the great houses send brides, and Bibi Sahib Jan can find you a princess. An evening with a woman costs no moves, and you can have one with each of them every season. She notices who you're becoming: your skills, looks and fame all count, and each woman admires something different." },
	{ "Your children", "Any night with a woman of your house can bring a child, from your first days in Arrah. She'll tell you herself, at the season's end, and it's due about nine months on. A child born early is a grown heir when you need one. Now and then a birth goes wrong. The danger's always shown on her page, and the best midwife halves it. You can turn this off in Settings. Children are raised in your house, and they learn from what they see you do. One day you'll be the old man at the window." },
	{ "Danger", "The Danger bar on the throne room's page is the chance that somebody moves against you. It rises with unpaid debts, angry factions, a hungry people and a harem with one ruler. On the throne you see it as your spymaster reports it: a good one is close, a bad one guesses, and a dishonest one tells you what you'd like to hear. Go to the bazaar in disguise and you'll know the truth for that harvest." },
	{ "The Nine", "On the throne you appoint nine officers: the Wazir, the Mir Bakhshi, the Sadr, the physician, the astrologer, the spymaster, the steward, the master of the hunt and the court poet. You only know what the court says of each man until something shows you who he really is. Look into one, and you may find out. Fill every office with able men and they're the Nine Jewels." },
	{ "The emperor's day", "Each harvest begins with a morning: train a skill, pray, or indulge yourself with wine, opium or the harem. Then your physician tells you how you are, if he's honest. Two petitions wait in the Diwan-i Aam and one in the Diwan-i Khas; they cost no moves, but anyone you don't hear goes home angry. Some petitions grow into stories that run for five harvests." },
	{ "Pleasures", "Wine and opium are pleasant and cost nothing at first. Take them often and you come to need them: you're ill without them, your health falls, and the court sees less of you. Deep enough in, your first lady starts hearing the Diwan-i Khas for you." },
	{ "Tutors", "Two tutors teach all your children. Able ones make able children. Strict ones make them disciplined and indulgent ones idle; proud ones make them proud and humble ones humble. A strict tutor and an indulgent one cancel out." },
	{ "Going out", "On the throne you can hunt, go to the bazaar, and in spring take the court up to Kashmir for the summer. Each has its own things that can happen, good and bad." },
}
return M
