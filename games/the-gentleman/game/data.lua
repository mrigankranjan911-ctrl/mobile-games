-- The Devil's wardrobe, homes, temperaments and vices; the wager; the event deck; headlines.
local M = {}
M.SEASONS = { "Spring", "Summer", "Autumn", "Winter" }
M.POWERS = { "fame", "money", "law", "faith", "state", "muscle" }
M.PNAME = { fame = "Fame", money = "Money", law = "Law", faith = "Faith", state = "State", muscle = "Muscle" }
M.PICON = { fame = "star", money = "bank", law = "landmark", faith = "flame", state = "conference", muscle = "bolt" }
M.TIER = { "Small", "Fair", "Large", "Great", "Grave" }

M.TEMPER = {
	{ id = "lord", name = "Lord of Good Times", t = "Vices work better and people tell you more. You're noticed for it.", r = "Seduction +15%. Vices are stronger. Notice +1 a season." },
	{ id = "monk", name = "The Monk", t = "You want influence for its own sake. You've outlived wanting anything else.", r = "Notice rises half as fast. +1 move in every fourth season. You can't seduce." },
	{ id = "gambler", name = "The Gambler", t = "Every debt's a chip. You'd stake the moon if it were yours, and it might be.", r = "Cards are always one of your vices, at better odds. Failed jobs cost no Notice." },
	{ id = "romantic", name = "The Romantic", t = "You keep falling for them. It's undignified, at your age.", r = "Evenings win more devotion. Asking anything of a woman who loves you costs double." },
	{ id = "collector", name = "The Collector", t = "You like to own things. You keep them beautifully.", r = "Debts never fade. Favours put women deeper in your debt, and they resent it sooner." },
}
M.VICES = {
	{ id = "drink", name = "Drink", icon = "bar", t = "Buy the room a drink. For this season you'll know what everyone in town responds to, and jobs go better." },
	{ id = "cards", name = "Cards", icon = "product", t = "Stake a debt. Win, and it comes back bigger. Lose, and it's gone." },
	{ id = "table", name = "The table", icon = "restaurant", t = "Dinner for three. Put two of your women together: they push each other on." },
	{ id = "smoke", name = "Smoke", icon = "flame", t = "One quiet conversation on a step somewhere. Notice falls." },
	{ id = "flesh", name = "Flesh", icon = "heart", t = "You're very hard to say no to. Seduction goes better, and nights mean more." },
}
M.HOMES = {
	{ id = "club", name = "The nightclub", city = "Below street level", t = "The music's too loud for secrets, so people shout them.", r = "Two more people in town every season. Notice +1 a season." },
	{ id = "sea", name = "The house by the sea", city = "At the end of the road", t = "Nobody comes by accident. The tide takes care of the rest.", r = "Evenings with your women count for a third more." },
	{ id = "hotel", name = "The penthouse", city = "A different city each year", t = "Room service has stopped asking about the ash.", r = "New faces: you can send for different people once a season, free." },
	{ id = "chapel", name = "The old chapel", city = "Deconsecrated, technically", t = "You bought it as a joke. You've rather grown into it.", r = "Faith debts are one size larger." },
	{ id = "members", name = "The members' club", city = "Since 1762", t = "There's a portrait of you in the smoking room. It's dated 1811. No one has ever asked.", r = "Money and State jobs go better (+15%)." },
	{ id = "bakery", name = "Above the bakery", city = "Second floor, mind the step", t = "Mrs Amato leaves you a loaf on Fridays. You've never been so well hidden, or so well fed.", r = "Notice falls by 3 every season." },
}
M.CLOTHES = {
	{ id = "tie", name = "Black tie", r = "Fame jobs +10%", p = "fame" },
	{ id = "suit", name = "Three-piece suit", r = "Money jobs +10%", p = "money" },
	{ id = "tweed", name = "Old tweed", r = "Law jobs +10%", p = "law" },
	{ id = "cassock", name = "A cassock", r = "Faith jobs +10%", p = "faith" },
	{ id = "linen", name = "White linen", r = "State jobs +10%", p = "state" },
	{ id = "leather", name = "Leather jacket", r = "Muscle jobs +10%", p = "muscle" },
}
M.HATS = { { id = "none", name = "Bareheaded" }, { id = "fedora", name = "Fedora" }, { id = "top", name = "Top hat" }, { id = "horns", name = "No pretence" } }
M.EYES = { { id = "ember", name = "Ember", c = { 1, 0.35, 0.12 } }, { id = "gold", name = "Gold", c = { 1, 0.8, 0.3 } }, { id = "ice", name = "Ice", c = { 0.55, 0.85, 1 } }, { id = "green", name = "Absinthe", c = { 0.5, 1, 0.45 } }, { id = "violet", name = "Violet", c = { 0.75, 0.5, 1 } } }
M.TELLS = {
	{ id = "mirror", name = "No reflection", t = "You avoid restaurants with mirrors." },
	{ id = "dogs", name = "Dogs know", t = "They don't bark. They just leave." },
	{ id = "warm", name = "Warm hands", t = "Always. Even in January. Especially in January." },
	{ id = "eat", name = "Never seen to eat", t = "You're wonderful company at dinner. Your plate's always full." },
}
M.COMPANIONS = {
	{ id = "mira", art = "w37", name = "Mira Sethi", age = 35, who = "Gallery owner", t = "She sells paintings of storms to calm men. She thinks you're in imports." },
	{ id = "marit", art = "w67", name = "Marit de Graaf", age = 33, who = "Restores old buildings", t = "She can tell when a wall's hiding something. She hasn't mentioned it." },
	{ id = "kavita", art = "w71", name = "Kavita Joshi", age = 40, who = "Late-night radio host", t = "She's on air until two. Half the city tells her its secrets. You've been a caller." },
}
M.NAMES = { "Mr Merriman", "Mr Faust", "Mr Nicholas", "Mr Lightborne", "Mr Harrow", "Mr Vesper", "Mr Ashe", "Mr Lovelace" }
M.CHAOS = { { "calm", "Calm" }, { "normal", "Normal" }, { "wild", "Wild" } }

-- the wager: three commissions, one for each of three different powers. Done by a woman at the top making her Call.
M.COMMISSION = {
	fame = { "A voice the whole world knows", "Someone everyone alive can name, and who's yours." },
	money = { "A fortune that answers to you", "Enough to buy a country, or to break one." },
	law = { "The law, in your pocket", "Someone who decides what is and isn't so." },
	faith = { "A faith that kneels to you", "Millions of people, all with their eyes shut." },
	state = { "A head of state who owes you", "One signature, whenever you like." },
}
M.VANE = { art = "w127", name = "Mrs Vane", open = "Mrs Vane has been doing this for as long as you have, and she's better at lunch. 'Three this time,' she says. 'Twenty years. The usual stakes.' She doesn't say what the usual stakes are. She's never needed to." }
M.VANE_LINES = {
	"Mrs Vane sends you a pineapple. You've no idea what it means. That's what it means.",
	"Mrs Vane's been seen dining with a cardinal. He paid.",
	"Mrs Vane has bought the building opposite yours. She waves.",
	"A card from Mrs Vane: 'Thinking of you. Constantly.'",
	"Mrs Vane tells people that you taught her everything. You didn't.",
}

-- the event deck. ph: phases it belongs to. rumour: what you hear the season before.
-- each option: label, result, fx, cost (a power: needs a debt of that kind; "any" = any debt)
M.EVENTS = {
	{ id = "journo", ph = { 1, 2 }, bad = true, rumour = "A young reporter's asking who keeps paying other people's bills.", t = "The reporter", s = "She's twenty-six, she's got a notebook, and she's standing on your step. 'It's just that everyone describes the same man.'",
		{ "Give her a better story", "It's about a minister and a swan. She's delighted. She'll be back.", { n = -6 }, "fame" }, { "Buy her lunch", "She writes down what you order. You don't order anything. She writes that down, too.", { n = 8 } }, { "Let her write it", "It's on page nineteen. Nobody reads page nineteen. Almost nobody.", { n = 14 } } },
	{ id = "priest", ph = { 1, 2, 3 }, bad = true, rumour = "An old priest has been seen looking up at your windows.", t = "The old priest", s = "He's eighty. He's brought holy water in a lemonade bottle, and he's slightly out of breath. 'I know what you are,' he says. 'Could I sit down?'",
		{ "Let him sit down", "You talk until it's light. He's wrong about nearly everything, and very good company. He forgets the bottle.", { n = -8 } }, { "Have the bishop retire him", "He's given a cottage by the sea. He can see your house from it, with a telescope.", { n = -14 }, "faith" }, { "Laugh at him", "He throws the lemonade. It is lemonade. He's as surprised as you are. People saw.", { n = 12 } } },
	{ id = "windfall", ph = { 1, 2 }, rumour = "Somebody you helped a very long time ago is dying rich.", t = "An old account", s = "In 1974 you lent a boy your umbrella. He's just died, in Zurich, and he's left you something. It isn't the umbrella.",
		{ "Take the money", "Forty years' interest on one umbrella.", { card = "money", tier = 2 } }, { "Take the letters", "He knew everybody. He kept everything.", { card = "state", tier = 2 } } },
	{ id = "storm", ph = { 1, 2, 3 }, bad = true, rumour = "The weather's wrong. Old sailors have stopped shaving.", t = "The storm", s = "It comes in sideways, takes the power out and puts a tree through somebody's plans. It isn't one of yours. People assume it is.",
		{ "Go out and help", "You hold up a roof for nine hours. Nobody notices that it's impossible. They're grateful.", { card = "faith", tier = 1, n = 4 } }, { "Stay in", "You read. It's a good book. Two people who owed you don't make it.", { lose = 1 } } },
	{ id = "rich", ph = { 2, 3 }, rumour = "Markets are very cheerful. That's never a good sign.", t = "The crash", bad = true, s = "It falls all day. Men in good shirts stand at windows. Every debt in the world is being called in at once.",
		{ "Buy their debts", "You've never had such a good week. It's the sort of thing that people remember.", { card = "money", tier = 3, n = 12 } }, { "Let some of them off", "You tear up two. It feels peculiar. It feels like stretching.", { lose = 1, all_d = 4, n = -10 } } },
	{ id = "dinner", ph = { 1, 2 }, rumour = "There's to be a dinner. You've been left off the list.", t = "The wrong dinner", s = "You go anyway. You're seated between a general's widow and a man who makes keys.",
		{ "Talk to the widow", "She's kept his uniform, his medals and his address book.", { card = "state", tier = 1 } }, { "Talk to the man who makes keys", "He's never met a lock that he couldn't talk to. He gives you his card. It opens your door.", { card = "muscle", tier = 2 } } },
	{ id = "swan", ph = { 1, 2 }, rumour = "Charlie's had an idea.", t = "Charlie's had an idea", s = "He's stolen you a present. It's a painting. It's quite a well-known painting. It's in your kitchen.",
		{ "Put it back before morning", "You hang it yourself. You straighten the one beside it. The guard says goodnight.", { card = "law", tier = 1, n = 3 } }, { "Keep it", "It looks wonderful over the sink.", { n = 14, card = "fame", tier = 2 } } },
	{ id = "detective", ph = { 2, 3 }, bad = true, rumour = "Three cold cases in three cities have been asked for by the same desk.", t = "The same desk", s = "Interpol has a room with nothing in it but a photograph from 1951, and a photograph from last month. It's a very good likeness.",
		{ "Have the room reassigned", "It's a stationery cupboard by Monday.", { n = -15 }, "law" }, { "Have the photograph lost", "Both of them. Big Raymond's cousin does the cleaning.", { n = -8 }, "muscle" }, { "Grow a beard", "It doesn't suit you, and it doesn't help.", { n = 16 } } },
	{ id = "audit", ph = { 2, 3 }, bad = true, rumour = "Below, they're counting. They count every century or so.", t = "The audit", s = "A grey man in a grey suit is sitting in your chair. He isn't from the tax office. 'You seem to have been letting people off,' he says.",
		{ "Give him something", "He writes you a receipt. The ink's still warm.", { }, "any" }, { "Cook the books", "You taught the man who invented it. The grey man nearly smiles.", { n = 8 } } },
	{ id = "son", ph = { 2, 3 }, rumour = "A young man's been asking the same question in every bar.", t = "He's got your hands", s = "He's twenty-four. He's got your hands, and his mother's temper, and he's come a long way to hit you.",
		{ "Let him", "It's quite a good punch. Then he cries. Then you go for breakfast.", { card = "muscle", tier = 2, n = -4 } }, { "Tell him it wasn't you", "He's had that before. He believes it, every time, for about a street.", { n = 6 } } },
	{ id = "saint", ph = { 2, 3 }, rumour = "There's a girl in a village who's telling people the truth.", t = "The honest girl", s = "She's eleven. She can tell when anyone's lying, and she says so. She's closed two banks and a marriage. She looks up at you. 'You're not lying,' she says. 'That's odd.'",
		{ "Ask her about one of your women", "She tells you exactly what one of them feels. You rather wish that you hadn't asked.", { reveal = true } }, { "Leave her alone", "It's the kindest thing you do all decade.", { n = -10 } } },
	{ id = "flu", ph = { 1, 2, 3 }, bad = true, rumour = "They've closed the schools in two cities.", t = "The fever", s = "The streets are empty. You're the only one who can walk about in it, and there's a great deal of walking to do.",
		{ "Sit with the sick", "Forty nights. They think they've dreamed you.", { card = "faith", tier = 2, n = -4, all_p = -6 } }, { "Corner the medicine", "It's the oldest trade there is.", { card = "money", tier = 3, n = 14, all_p = -6 } } },
	{ id = "bet", ph = { 1, 2, 3 }, rumour = "There's a game tonight, in a room behind a room.", t = "The game", s = "There are five men, one lamp and a deck that's never lost. They'd like to play you. They've no idea.",
		{ "Win", "You win for four hours. You'd forgotten how dull it is.", { card = "any", tier = 2, n = 6 } }, { "Lose beautifully", "They'll talk about it for years. One of them would do anything for you.", { card = "muscle", tier = 2 } } },
	{ id = "book", ph = { 3 }, bad = true, rumour = "There's a book coming out. It has no author and a very good title.", t = "The book", s = "It's called 'The Gentleman'. It's fiction, it says. It's got your wallpaper right.",
		{ "Have it pulped", "All but eleven copies. They're worth a fortune now.", { n = -12 }, "fame" }, { "Have it win a prize", "Now everybody's sure that it's fiction.", { n = -18 }, "fame", 3 }, { "Sign copies", "You can't resist. The queue goes round the corner.", { n = 18, all_d = 3 } } },
	{ id = "coup", ph = { 3 }, bad = true, rumour = "Tanks have been seen on manoeuvres, in the car park.", t = "The long night", s = "Every channel's playing the same string quartet. Somebody's going to be in charge by breakfast, and three men have already rung you.",
		{ "Choose one", "He's grateful, and he's ghastly. Both last.", { card = "state", tier = 4, n = 16 } }, { "Choose none of them", "The quartet finishes. The news comes on. It's the weather. Nobody ever knows how close it was.", { n = -6, all_d = 3 }, "state" }, { "Go to bed", "By breakfast there's a new flag. Two people who owed you were standing under the old one.", { lose = 2 } } },
	{ id = "child", ph = { 3 }, rumour = "Someone's left a chair out for you, in a garden.", t = "The garden", s = "It's the house of somebody that you helped in your first year. She's a grandmother now. She's got no idea who you are. She just thought that you looked tired.",
		{ "Sit down", "There's cake. You eat it. You actually eat it.", { n = -15, all_r = -6 } }, { "Remind her", "She goes quite white, and then she goes inside and gets her coat.", { card = "any", tier = 3, all_r = 4 } } },
	{ id = "fire", ph = { 2, 3 }, bad = true, rumour = "There's a smell of petrol on your stairs.", t = "The fire", s = "Somebody who was afraid of you has stopped being afraid. Your home's alight from the ground up. It doesn't hurt you. It's just that it's all your things.",
		{ "Save the ledger", "You walk out through the front door with it under your arm. The firemen stop and stare.", { n = 15 } }, { "Save the photographs", "You've kept one of each of them. Some names burn.", { lose = 2, all_d = 6 } } },
	{ id = "walkin", ph = { 1 }, rumour = "Word's getting about that there's a gentleman who helps.", t = "A knock at the door", s = "It's raining. He's holding his hat. He's been told that you help people. He's heard what it costs, and he's still here.",
		{ "Help him", "It's a small thing, for you. He'll never forget it. That's the arrangement.", { card = "any", tier = 1 } }, { "Send him home", "You tell him to ring his brother. He hadn't thought of that. It works. It costs him nothing, and you get nothing, and you think about it all week.", { n = -8 } } },
}

-- when two of your women are both rising. a, b: ids
M.PAIRS = {
	{ a = "marisol", b = "astrid", t = "The boy who woke", s = "Marisol's found an old parish record: a boy who woke, and a second boy, two streets away, who didn't. She's flying to Uppsala.", { "Let them meet", "They talk for nine hours. Marisol comes back without a case, and with a cardigan.", { a = { d = 6, b = 10 }, b = { d = 4, b = 10 } } }, { "Lose the record", "The page comes out cleanly. Marisol's noticed the gap. She's good at gaps.", { a = { r = 10 }, n = 5 } } },
	{ a = "nell", b = "astrid", t = "The white house", s = "Nell's cancelled the tour. She's scrubbing floors in a white farmhouse, and she says that she's never slept so well.", { "Leave her there a while", "She writes eleven songs, on the backs of hymn sheets.", { a = { b = 15, p = -10 }, b = { p = 15 } } }, { "Bring her home", "She comes. She hums something that she won't explain.", { a = { p = 15, r = 8 }, b = { r = 6 } } } },
	{ a = "imogen", b = "casey", t = "The profile", s = "Imogen's running nine thousand words on Casey. She's been to Youngstown. She's talked to somebody about a memo.", { "Ask Imogen to wait", "She'll wait. She writes down that you asked.", { a = { o = -10, r = 6 }, b = { p = 10 } } }, { "Let it run", "It's fair. It's the fairest thing that either of them's ever been through.", { a = { p = 15 }, b = { b = 10, p = -5 } } } },
	{ a = "imogen", b = "nell", t = "Page one", s = "Imogen's got the photographs: Nell, a kitchen floor, four in the morning. 'It's nothing personal,' she says. 'It's a Tuesday.'", { "Buy the photographs", "Imogen charges you full price. She respects you too much not to.", { b = { d = 8 }, a = { p = 10 }, lose = 1 } }, { "Let her print them", "Nell sings about it. It goes to number one. She doesn't speak to you all summer.", { a = { p = 15 }, b = { p = 15, r = 15 } } } },
	{ a = "yulan", b = "seoyeon", t = "The shipyard", s = "There's one shipyard, and there are two women, and both of them have read the accounts. They've asked you, separately, whose side you're on.", { "Yulan's", "Seo-yeon sends Yulan a very good kimchi. It's a declaration of war.", { a = { p = 20, d = 5 }, b = { r = 15 } } }, { "Seo-yeon's", "Yulan reads your bins for a month.", { b = { p = 20, d = 5 }, a = { r = 15 } } }, { "Make them share", "They're the only two people in Asia who find each other funny.", { a = { b = 10, p = 8 }, b = { b = 10, p = 8 } } } },
	{ a = "katja", b = "zanele", t = "Platinum", s = "Katja's new engine doesn't need platinum. Zanele has two hundred thousand families who do.", { "Ask Katja to wait a year", "She waits. It costs her a fortune. She doesn't tell Zanele. You do.", { a = { p = -10, r = 6 }, b = { p = 12, d = 6 } } }, { "Put them in a room", "They come out with a battery, and a school.", { a = { b = 10 }, b = { b = 10 } } } },
	{ a = "rima", b = "vera", t = "The other side of the table", s = "Rima's peace needs one man to stay alive until Sunday. Vera has had him on a list since the spring.", { "Ask Vera", "She crosses him off. 'Until Sunday,' she says.", { a = { p = 20 }, b = { o = -10, r = 4 } } }, { "Warn Rima", "She moves him at night, in a piano case. He complains about the tuning.", { a = { d = 8, b = 8 }, b = { r = 8 } } } },
	{ a = "colette", b = "paloma", t = "The plum", s = "Paloma's stone needs a certificate. Colette's the only one whose word would do. She's looked at it for an hour. 'It's perfect,' she says. 'That's what's worrying me.'", { "'Sign it'", "It's real, as it happens. Colette's furious that she had to ask.", { b = { p = 20 }, a = { b = 8 } } }, { "'Trust your eyes'", "She finds a tiny flaw, in the shape of a saint. Paloma cries.", { a = { b = 12, d = 5 }, b = { b = 12, d = 5 } } } },
	{ a = "mahi", b = "kayal", t = "The film about the canal", s = "Mahi wants to play Kayal. Kayal doesn't want to be played. Mahi's already walked the nineteen kilometres. In heels.", { "Introduce them", "Kayal gives her a file to hold. She holds it for three days.", { a = { b = 10, p = 10 }, b = { p = 12 } } }, { "Keep them apart", "Mahi makes it anyway. She calls her Payal.", { a = { p = 10 }, b = { r = 8 } } } },
	{ a = "luana", b = "adaeze", t = "The yellow shirt", s = "Adaeze wants to sponsor the whole women's game, in forty countries. Luana wants to know what's in it for her. 'Umbrellas,' says Adaeze.", { "Shake on it", "Every pitch from Recife to Lagos has a yellow umbrella on the touchline.", { a = { p = 14 }, b = { p = 14 } } }, { "Read the small print first", "There wasn't any. Adaeze's hurt. Luana's impressed.", { a = { b = 8 }, b = { r = 5 } } } },
	{ a = "ines", b = "imogen", t = "Two kinds of fiction", s = "Ines has described Imogen's paper, in an interview, as 'the longest novel in English'. Imogen's serialising it.", { "Let them fight", "It sells four million copies. They have lunch. It's dreadful. They have it again every month.", { a = { p = 12 }, b = { p = 12 } } }, { "Make peace", "They're both disappointed in you.", { a = { r = 4 }, b = { r = 4 }, n = -6 } } },
	{ a = "rosalia", b = "marisol", t = "The cousin in San Pedro", s = "Marisol has a body at the docks, and a menu in its pocket. It's got nine tables on it.", { "Tell Rosalia", "The cousin hands himself in, with a tray of cannoli.", { b = { p = 14 }, a = { o = 8 } } }, { "Tell Marisol", "She goes to Palermo to make an arrest. She has the fish.", { a = { r = 10 }, b = { p = 14, d = 5 } } } },
	{ a = "tara", b = "katja", t = "The seal", s = "Tara's suit has a valve in it that only Katja's people can make. They've found one fault in nine hundred thousand. Katja's rung you, not them.", { "'Tell her'", "Tara flies anyway. She signs the valve.", { a = { b = 10, d = 5 }, b = { b = 12 } } }, { "'Fix it quietly'", "It's fixed. Nobody ever knows. Katja does.", { b = { b = -8, o = 8 }, n = 3 } } },
	{ a = "casey", b = "kayal", t = "The long table", s = "They've been put at opposite ends of a very long table, with flags. They've both read all four hundred pages. They're the only two in the room who have.", { "Move the place cards", "They're done by the soup. The flags have to be taken away again.", { a = { p = 14 }, b = { p = 14 } } }, { "Leave them to it", "They shout down the table, in footnotes.", { a = { b = 6 }, b = { b = 6 } } } },
}

-- things other women do in the news (the ones nobody's backing)
M.NEWS = { "{w} has been seen in the right rooms lately.", "{w} nearly had it this season. Nearly.", "Somebody's helping {w}. It isn't you.", "{w}: 'I did it myself.' She may well have.", "{w} has lost everything, and started again by Thursday." }

-- small scenes for evenings, by approach, once her own four are told. {n} = short name
M.EVE = {
	listen = { "{n} talks for two hours without once asking what you think. At the end she says, 'Thank you. You've been very helpful.'", "{n} tells you a dream. You're in it. You're holding a door.", "It's mostly silence. {n}'s stopped being afraid of it." },
	dinner = { "{n} orders too much and finishes it. You watch. It's your favourite part.", "The waiter brings two spoons. {n} uses both.", "A power cut. {n}'s better by candlelight, and knows it." },
	advise = { "You give {n} one sentence. She writes it down, crosses out half and is right to.", "{n} argues with you for an hour, and then does what you said. She tells you that it was her idea. Good.", "'What would you do?' asks {n}. You tell her. She's a bit frightened by how quick it was." },
	gift = { "It's small, and exact, and {n} hadn't told anyone that she wanted it.", "{n} turns it over, looking for the price. 'There isn't one,' you say. You both know.", "She says that she can't possibly. She's wearing it before dessert." },
	drink = { "{n} can drink. By one o'clock she's singing. By two she's crying. By three she's had an idea.", "The bar closes. The bar stays open. {n} hasn't noticed that there's nobody else here.", "{n} dares you to finish the bottle. It's the bottle that gives up." },
	honest = { "You tell {n} something true about yourself. It's a small thing. She goes very still, as if a deer had walked in.", "'Do you ever stop?' asks {n}. You think about it, really think. 'No,' you say. She takes your hand.", "You tell her that she's frightened. She says that she isn't. Then she says, 'Yes. All right.'" },
	seduce = { "{n} says that this is a terrible idea. She's already got her coat.", "The lights of the city go out one by one. {n} counts them, against your shoulder.", "She leaves one earring at yours. {n}'s never left anything anywhere by accident." },
}
M.EVE_NAME = { listen = "Listen to her", dinner = "Take her to dinner", advise = "Advise her", gift = "Bring her a gift", drink = "Drink with her", honest = "Be honest with her", seduce = "Stay the night" }
M.EVE_ICON = { listen = "chat", dinner = "restaurant", advise = "book", gift = "ringgem", drink = "bar", honest = "eye", seduce = "heart" }

M.KNOWS = { s = "{n} puts down her glass. 'You haven't changed,' she says. 'Not in all this time. Not a line. I've got photographs.' She isn't frightened yet. She's doing the sum.",
	o = { { "Tell her what you are", "{n} is quiet for a long while. Then she laughs. 'I thought it'd be something worse,' she says. She means it. That's what worries you.", { d = 12, r = -10, b = 6, knows = true } },
		{ "'Good genes'", "She smiles. She doesn't believe you. She files it.", { r = 8, d = -4 } },
		{ "Ask what she'd want, if you were", "{n} thinks about it. She names something very small. You do it that evening. She never mentions the photographs again.", { o = 15, d = 6, h = 5, knows = true } } } }

M.CHILD = {
	[1] = "{n} rings at four in the morning. It's a girl. She's got very warm hands.",
	[5] = "Your daughter's five. She's asked {n} why the dog won't come in when you visit.",
	[12] = "Your daughter's twelve. She's won a bet with her whole class. {n} would like a word.",
	[18] = "Your daughter's eighteen. She's done somebody a favour. She comes to ask you what happens next.",
}

M.HELP = {
	{ "What you're here for", "You're the Devil, and you've made a wager with Mrs Vane. Within twenty years you must deliver three commissions: three women at the very top, each of whom does one enormous thing because you asked. She's trying to do the same, with other women." },
	{ "The circle", "You own nothing. Everything you give is paid for with a debt that somebody owes you.\n\n1. Help people in town, and they owe you.\n2. Spend those debts on your women's climbs.\n3. As they rise, they owe you, and what they can do for you is far bigger than anything you'll find in town.\n4. Ask them for it, and use it to lift the next woman.\n\nThe first one up pulls up the rest." },
	{ "Debts", "Every debt has a power (Fame, Money, Law, Faith, State or Muscle) and a size, from 1 (Small) to 5 (Grave). Fold two of the same power and size together to make one a size bigger, up to Large. Great and Grave debts can't be made in town. They only come from women who've risen. Two different debts of the same size can be traded for one of any power. People who are afraid of you find a way out within two years. Others may die, or get sacked. You can keep track of eighteen at once; after that the smallest slip your mind. A debt is worth most when it's used." },
	{ "Her climb", "Each woman has five gates. She gets there at her own pace, faster with your help. At a gate you can open it cleanly (a debt of the right power and size), open it crookedly (any debt one size smaller will do, but it leaves a scar and people notice), or let her try alone." },
	{ "Her self-belief", "Win gates for her and her self-belief sinks. Let her win one alone and it soars. A woman with none collapses soon after she reaches the top. Scars do the same." },
	{ "Debt, devotion, resentment", "Debt is what she owes: you need it to ask for things. Devotion is what she feels: a devoted woman gives freely, but each thing you ask for spends some of it. Resentment comes from being asked, being neglected and being scarred. If it's too high she'll refuse you, and Mrs Vane will come calling." },
	{ "The Call", "When she reaches the top, you can make the Call. It's once only. If her power matches a commission, it's delivered. She'll do it if she owes you enough, or loves you enough. Afterwards, things are different between you." },
	{ "Notice", "Crooked work, vices and failure get you noticed. At 100 you lose your home and half your debts, and start again somewhere else. Lie low to bring it down." },
	{ "Nights and photographs", "Some women will want you, some never will, and it's never a way of paying a debt. She sends photographs only if she feels like it. Every story can be finished without them. The public version (Settings) leaves them out." },
	{ "After", "When a wager ends you can play again. The next one's harder, but you keep one debt, and a daughter who owes you nothing, and helps you anyway." },
}
return M
