-- People who end up owing you: 25 women and 12 men. s: the situation. fav: what you'd do for them.
-- owe: what they can do for you. soft: what they respond to best (seduce / favour / secret).
-- later: who they've become when they turn up again years on (their debts are worth more then).
local M = {}
M.KIND = { wife = "Bored wife", student = "Student", bride = "Bride-to-be", work = "Working woman", man = "In trouble" }
M.list = {
	-- wives
	{ id = "sunita", art = "w44", k = "wife", name = "Sunita Pandey", age = 39, power = "law", soft = "seduce", who = "A judge's wife",
		s = "Her husband sentences people all day and brings the silence home. She's cooked the same dinner since 2009.", fav = "Find her brother a job", owe = "The judge talks in his sleep, and Sunita listens.", later = "Widow of the Chief Justice. She kept his diaries." },
	{ id = "ritu", art = "w41", k = "wife", name = "Ritu Kapur", age = 38, power = "state", soft = "seduce", who = "A minister's wife",
		s = "She's opened nine hospitals and can't remember one. Nobody's looked at her in public without a ribbon in the way.", fav = "Lose the photographs from Dubai", owe = "One invitation, to the dinner where it's really decided.", later = "She's the minister now. He opens the hospitals." },
	{ id = "nandita", art = "w75", k = "wife", name = "Nandita Mehra", age = 42, power = "fame", soft = "favour", who = "A newspaper owner's wife",
		s = "She reads the paper before it's printed and is never asked what she thinks. She thinks a great deal.", fav = "Ask what she thinks", owe = "One story moves to the front page. Or off it.", later = "She got the paper in the divorce." },
	{ id = "kamini", art = "w24", k = "wife", name = "Kamini Kohli", age = 29, power = "money", soft = "seduce", who = "A builder's wife",
		s = "He's bought her a house with eleven bathrooms. She's counted. He's been home twice.", fav = "Settle her gambling", owe = "The cash he keeps in the fourth bathroom.", later = "She owns the building firm. And the bathrooms." },
	{ id = "naina", art = "w30", k = "wife", name = "Naina Grover", age = 30, power = "muscle", soft = "secret", who = "A customs chief's wife",
		s = "She sells cars that cost more than ports. Her husband runs the port. She's noticed the difference in their salaries.", fav = "Sell three cars in an afternoon", owe = "One container that nobody opens.", later = "She runs the port. Everything's on time, and nothing's on paper." },
	{ id = "vaishali", art = "w102", k = "wife", name = "Vaishali Deshpande", age = 34, power = "faith", soft = "secret", who = "Keeps a temple trust's books",
		s = "Four hundred crore in gold, and her husband the trustee thinks that God won't notice eleven. She's noticed.", fav = "Put the gold back", owe = "The trust does whatever its accountant says is prudent.", later = "Chairs the trust. Eleven million pilgrims, and one signature." },
	{ id = "chiara", art = "w121", k = "wife", name = "Chiara Bianchi", age = 25, power = "money", soft = "seduce", who = "A shipping magnate's fourth wife",
		s = "He's eighty-three and asleep by nine. The yacht has a crew of forty, and she knows all their birthdays.", fav = "Find out what's in the will", owe = "A ship, its cargo or its insurance. Pick one.", later = "The widow Bianchi. The fleet's been repainted red." },
	{ id = "diane", art = "w50", k = "wife", name = "Diane Mitchell", age = 45, power = "state", soft = "favour", who = "An ambassador's wife",
		s = "She's had six postings and six gardens, and she left each one just as it flowered. She used to be a journalist.", fav = "Get her a byline", owe = "Whatever's said at the embassy after the port.", later = "She's the ambassador. She brought her own roses." },
	-- students (all postgraduates)
	{ id = "nisha", art = "w59", k = "student", name = "Nisha Kulkarni", age = 27, power = "money", soft = "favour", who = "Doctoral student, economics",
		s = "She's built a model that says the crash comes in nine years. Her supervisor has asked her to make it twelve.", fav = "Get it read by someone who matters", owe = "She knows what a rate will be the night before it is.", later = "Deputy governor of the central bank. It was nine years." },
	{ id = "mou", art = "w16", k = "student", name = "Mou Bhattacharya", age = 24, power = "law", soft = "favour", who = "PhD student, nights at the records office",
		s = "Eleven kilometres of files, one lamp and a thermos. She's the only person alive who knows where anything is.", fav = "Sit with her and read", owe = "One file goes missing. Or turns up.", later = "Director of the National Archive. She still has the thermos." },
	{ id = "insha", art = "w101", k = "student", name = "Insha Wani", age = 23, power = "money", soft = "seduce", who = "Trainee analyst, sitting her finals",
		s = "She sees every trade the fund makes, four seconds before the market does. She's paid in pizza.", fav = "Pay off the student loan", owe = "Four seconds.", later = "Runs the fund. It's down to two seconds." },
	{ id = "ayesha", art = "w57", k = "student", name = "Ayesha Rizvi", age = 26, power = "law", soft = "seduce", who = "Master of laws, clerking for a judge",
		s = "She writes the judgments. He reads them aloud. Last week he complimented her on her typing.", fav = "Have the typing noticed", owe = "One paragraph, in somebody else's judgment.", later = "Justice Rizvi. She writes her own now, and they're feared." },
	{ id = "sara", art = "w65", k = "student", name = "Sara Shaikh", age = 22, power = "fame", soft = "favour", who = "Final-year, fashion communication",
		s = "She's styled four covers this year, and been thanked on none. She's started sewing her initials into the linings.", fav = "Turn a lining inside out", owe = "Whoever she dresses gets photographed.", later = "Her initials are on the outside now, and on the building." },
	{ id = "palak", art = "w103", k = "student", name = "Palak Gupta", age = 22, power = "state", soft = "favour", who = "Master's student, campaign volunteer",
		s = "She's knocked on nine thousand doors, and remembers every dog. The candidate calls her 'sweetheart'.", fav = "Teach the candidate her name", owe = "Nine thousand people who'll open the door to her.", later = "She's the candidate. She remembers your dog." },
	{ id = "sindhu", art = "w110", k = "student", name = "Sindhu Reddy", age = 23, power = "muscle", soft = "secret", who = "Trainee, air traffic control",
		s = "On her third night alone she looked away for six seconds. Nothing happened. She's thought about it every day since.", fav = "Tell her what you saw that night", owe = "One aeroplane that was never there.", later = "Runs the airspace. She's never looked away again, except for you." },
	{ id = "reena", art = "w56", k = "student", name = "Reena Menon", age = 24, power = "fame", soft = "seduce", who = "Drama school, final year",
		s = "She can do anybody's voice after hearing it for a minute. She's doing yours, and it's making the barman nervous.", fav = "Get her an audition", owe = "One phone call, in any voice you like.", later = "The most famous mimic in the world. Two presidents have rung to complain. Or she has." },
	-- brides
	{ id = "devyani", art = "w27", k = "bride", name = "Devyani Chauhan", age = 28, power = "state", soft = "secret", who = "Marrying a party chief's son on Friday",
		s = "There are four thousand guests, and she's met the groom twice. He talked about his car. She'd like to have met somebody, once, first.", fav = "Give her one ordinary day", owe = "A chair at the table where two families divide up a state.", later = "She runs the party. He's got a lot of cars." },
	{ id = "kritika", art = "w78", k = "bride", name = "Kritika Malhotra", age = 27, power = "money", soft = "seduce", who = "Marrying a bank on Sunday",
		s = "Well, marrying the son of one. She's a dentist. She says that you can tell everything about a family from the molars.", fav = "Find out why the last fiancee left", owe = "The bank's a wedding present. She can share.", later = "Chairwoman of the bank. Excellent teeth, all of them." },
	{ id = "nidhi", art = "w83", k = "bride", name = "Nidhi Arora", age = 24, power = "fame", soft = "seduce", who = "The wedding has nine million followers",
		s = "Each ceremony has a sponsor. She's had to cry at the proposal three times, for the light.", fav = "Arrange one hour with no cameras", owe = "One post. Nine million people will do it by lunch.", later = "Ninety million now. She still hates the light." },
	{ id = "mitali", art = "w88", k = "bride", name = "Mitali Desai", age = 22, power = "law", soft = "secret", who = "Law graduate, engaged to the prosecutor",
		s = "She found something in his desk while she was looking for a stamp. It's still in her handbag. The wedding's on Saturday.", fav = "Help her read it", owe = "The prosecutor sleeps very heavily. She doesn't.", later = "Attorney General. She never did find the stamp." },
	{ id = "tanvi", art = "w90", k = "bride", name = "Tanvi Kapoor", age = 32, power = "money", soft = "favour", who = "Banker, marrying to please her father",
		s = "She's valued the marriage as she would a merger. There are synergies. She's drinking alone, the night before the engagement.", fav = "Give her a reason to call it off", owe = "One deal, waved through before breakfast.", later = "Runs Asia for a bank. She never married. It's been very good for the share price." },
	-- working women
	{ id = "lorna", art = "w60", k = "work", name = "Lorna Fernandes", age = 25, power = "muscle", soft = "favour", who = "Bartender, the Blue Door",
		s = "Everybody tells her everything, and nobody's ever asked her a question. There's a man at table six she'd like to stop seeing there.", fav = "Speak to the man at table six", owe = "She knows who'll do it, what he drinks and what he costs.", later = "Owns eleven bars. The whole city confesses in one or another." },
	{ id = "heike", art = "w47", k = "work", name = "Heike Weber", age = 40, power = "faith", soft = "favour", who = "Runs a relief charity",
		s = "She's got eleven lorries of rice at a border, and a man with a stamp who'd like a lorry of his own.", fav = "Reason with the man with the stamp", owe = "When she says that somebody's good, people believe it.", later = "Won the prize. She's melted it down for lorries." },
	{ id = "bia", art = "w124", k = "work", name = "Bia Costa", age = 29, power = "state", soft = "seduce", who = "Chef at an embassy",
		s = "She's fed four presidents, and knows what each of them leaves on the plate. She's homesick for a mango.", fav = "Find the mango", owe = "The ambassador's most agreeable after her fish.", later = "Cooks for the summit. The last two treaties were signed over dessert." },
	{ id = "meenakshi", art = "w73", k = "work", name = "Meenakshi Rao", age = 31, power = "faith", soft = "secret", who = "Temple dancer and teacher",
		s = "By day she dances for the god. On Saturdays she dances at a club in another district, in blue light, as nobody.", fav = "Keep Saturdays quiet", owe = "Eleven priests taught by her mother, and one taught by her.", later = "They've built her a hall. The priests come on Saturdays." },
	-- men
	{ id = "charlie", art = "p4_18_2", k = "man", name = "Charlie Pocock", age = 46, power = "muscle", soft = "favour", who = "A thief, though not a good one",
		s = "He got stuck in the window. He was going out, not in, with a swan. The hearing's on Monday, and the swan is giving evidence.", fav = "Keep Charlie out of prison", dirty = "Lose the swan", owe = "Charlie does one thing for you. He does it badly.", later = "He's written a book about crime. It's shelved under humour. He still owes you." },
	{ id = "pryce", art = "b11_4", k = "man", name = "Sir Colin Pryce", age = 61, power = "money", soft = "favour", who = "A banker, with the auditors due",
		s = "He lent forty million to a man with a moustache. There's no man. He's beginning to think there was no moustache.", fav = "Hide the loan until the audit's over", dirty = "Make it somebody else's loan", owe = "One bill, any size, no questions.", later = "Lord Pryce. He's lending to countries now. They have moustaches." },
	{ id = "koh", art = "b16_5", k = "man", name = "Daniel Koh", age = 44, power = "money", soft = "secret", who = "Runs a private bank in Singapore",
		s = "One of his clients has died, and nobody's told the family about the account. He hasn't told anybody. He's started using it.", fav = "Help him put it back", dirty = "Become the client", owe = "An account that has always existed.", later = "Runs the sovereign fund. He still flinches at obituaries." },
	{ id = "bhargava", art = "b20_2", k = "man", name = "Justice Bhargava", age = 69, power = "law", soft = "favour", who = "A judge who's starting to forget",
		s = "Yesterday he sentenced a man twice. He knows it's going. He'd like to finish the term with his name intact.", fav = "Remember things for him", dirty = "Remember things for him, your way", owe = "One ruling, while he's still got them.", later = "He's forgotten everything but you. The court still rises when he comes in." },
	{ id = "wendell", art = "b11_2", k = "man", name = "Judge Wendell Price", age = 55, power = "law", soft = "secret", who = "A federal judge, with a daughter in trouble",
		s = "Clean for thirty years. Last night she hit a parked car, and it's the police chief's car.", fav = "Buy the chief a better car", dirty = "It was never her driving", owe = "One warrant, or the lack of one.", later = "Supreme Court. She drives him there." },
	{ id = "julian", art = "p4_18_4", k = "man", name = "Julian Marsh", age = 58, power = "fame", soft = "favour", who = "A newspaper editor, dying",
		s = "He's got four months and one secret, and nobody's come to visit since the first chemo. He keeps the chair straight, in case.", fav = "Sit in the chair", dirty = "Ask him for the secret first", owe = "One story is never printed.", later = "He was misdiagnosed. He's furious. He's editor-in-chief of everything." },
	{ id = "sal", art = "p4_17_1", k = "man", name = "Sal Moretti", age = 60, power = "fame", soft = "secret", who = "A studio head, with a flop",
		s = "It's two hundred million dollars, and it's about a horse. The horse has asked for its name to be taken off.", fav = "Get it one good review", dirty = "Insure it, then lose it", owe = "A part, a premiere or a door in the hills.", later = "The horse film's a cult now. He says he always knew." },
	{ id = "hector", art = "p4_16_2", k = "man", name = "Hector Salas", age = 51, power = "muscle", soft = "favour", who = "Border inspector, unlucky at cards",
		s = "He's lost the car, the house and his brother's house. He's about to put up the boat, and it isn't his.", fav = "Lose to him, on purpose", dirty = "Win the boat", owe = "One thing crosses one border.", later = "Head of the border. He's never played since. He still owes you for the boat." },
	{ id = "bell", art = "b08_2", k = "man", name = "Dr Marcus Bell", age = 52, power = "faith", soft = "favour", who = "A surgeon whose son is using",
		s = "He's saved four thousand strangers. The boy's nineteen, and he's just sold the piano.", fav = "Get the boy clean, quietly", dirty = "Frighten the boy clean", owe = "A recovery that nobody can explain.", later = "They call him the miracle man. The boy plays at the hospital on Sundays." },
	{ id = "elias", art = "p4_16_5", k = "man", name = "Brother Elias", age = 54, power = "faith", soft = "secret", who = "He keeps the bishop's accounts, and the bishop's secrets",
		s = "He hasn't believed for twenty years. It's never come up. Last week a dying woman asked him, and he said yes, and now he can't sleep.", fav = "Tell him it was kind", dirty = "Tell him you'd know", owe = "One sermon, in every parish, on the same Sunday.", later = "He's the bishop. He's begun to believe again, and he blames you." },
	{ id = "tyagi", art = "b09_5", k = "man", name = "Om Prakash Tyagi", age = 57, power = "state", soft = "secret", who = "A fixer for whichever party's in",
		s = "He's promised the same ministry to three men. They've all bought the suit. They're all on their way.", fav = "Find two more ministries", dirty = "Make sure only one of them arrives", owe = "One file goes to the top of one desk.", later = "There are fifty-one ministries now. He had to keep his word." },
	{ id = "raymond", art = "p4_16_3", k = "man", name = "Big Raymond", age = 49, power = "muscle", soft = "favour", who = "He collects for people. His heart's gone out of it",
		s = "He's meant to break a piano teacher's fingers by six. He's been sitting outside since noon, listening to the scales.", fav = "Pay the piano teacher's debt", dirty = "Send someone else in", owe = "He'll stand next to somebody, and say nothing.", later = "Runs the dockers' union. He plays a bit of Chopin." },
}
M.by_id = {}
for _, p in ipairs(M.list) do M.by_id[p.id] = p end

-- how a job lands. {n} = first name
M.RES = {
	seduce = {
		ok = { "It's light when you leave. {n} is asleep on your side of the bed. There's always a your side of the bed.", "{n} laughs more than she's laughed in years, and then she stops laughing. You're gone before the milk.", "She says that she never does this. You say that you know. In the morning {n} writes a number on your wrist." },
		no = { "{n} lets you buy the drink. Then she finishes it, thanks you and goes home alone. You rather admire it.", "'You're very good,' says {n}. 'I wonder who you practised on.' She's taken the last cab." } },
	favour = {
		ok = { "It's done by the weekend. {n} doesn't ask how. People who ask how never really wanted it.", "It took two telephone calls and a short walk. To {n} it's a miracle. It generally is, to them.", "{n} keeps trying to thank you. You say, 'One day I may ask you for something small.'" },
		no = { "It goes wrong, in a small, stupid way. {n} is very nice about it, and owes you nothing.", "Somebody else had got there first. {n} has already been helped." } },
	secret = {
		ok = { "You tell {n} what you know, quite gently. There's a silence. 'What do you want?' Nothing, you say. Not today.", "You don't threaten. You've never threatened. You just know, and now {n} knows that you know.", "{n} goes white, and then goes practical. You can do business with that." },
		no = { "{n} looks you in the eye and says, 'Publish it.' You hadn't expected that. You leave by the side door.", "{n} has already confessed, to everyone, in March. It was apparently a great relief." } },
	dirty = {
		ok = { "It's done. {n} doesn't look at you when you shake hands. They'd rather have the debt than the memory.", "Nobody's hurt. Well, nobody who'll be missed. {n} starts going to church." },
		no = { "It goes badly, and loudly. {n} tells the first policeman everything, including your shoes." } },
}
-- what a debt is called by how it was earned
M.TIE = { grateful = "Grateful", afraid = "Afraid of you", wants = "Wants you back", owned = "From one of yours", heir = "Inherited" }
return M
