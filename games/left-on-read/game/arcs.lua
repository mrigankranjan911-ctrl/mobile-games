-- Story women (0.6.0, design doc B3): eight women whose lives move on their own clock.
-- They leave the app and come back changed, they want things that have nothing to do with you,
-- and some of what happens to them lands on your life.
--
-- Beat fields (all optional):
--   at       seasons after the game starts (6 a year)
--   news     what happened, told to you only if you know her
--   change   her profile changes: work, edu, status, says, wants, kid
--   ask      a question for you if you're together: q, then opts { label, effects }
--            effects: aff, money, ld (go long-distance through the leave), stay (she doesn't leave),
--            done (it's over between you), rel ("exclusive", "engaged"), flag (remember this), line (her answer)
--   leave    she leaves the app: why, away (seasons). Unless you're long-distance, it ends things.
--   back     she's back on the app (or back with you), with this line on her profile
--   effect   on you: fame, rep, money, perf
--   need     only if this flag is set on her (ld, left, cheated, or one an answer set); never: only if it isn't
--   ldtest   if she's away long-distance and her affection is below this, it ends
--   odds     chance the news comes true; fail is the news if it doesn't
--   ld_change, ld_news  used instead when she comes home to you from long distance
--   with     only if you're together (true) or not (false)
local M = {}

M.w13 = {   -- Zoya Khan
	want = "To restore the haveli in Old Delhi where her grandfather was born, and run it as a school for craftsmen.",
	fear = "\"My mother gave up architecture for marriage at 23. I'm 22. Do the maths.\"",
	secret = "\"Delft offered me a scholarship two years ago. I told everyone I didn't get in. I turned it down because Abbu was ill.\"",
	ties = { w26 = "school friends; Ira's writing about the haveli", w37 = "Mallika's gallery is raising money for the restoration" },
	beats = {
		{ at = 4, news = "The heritage board turned down Zoya's haveli plan. She's furious, and redrawing it." },
		{ at = 8, news = "Delft offered Zoya the scholarship again. Two years in the Netherlands.",
			ask = { q = "\"Delft asked again. Two years. Tell me what you actually think, not what's nice.\"", opts = {
				{ "Go. I'll wait.", { aff = 10, ld = true, line = "She didn't say anything. She just held on for a long time." } },
				{ "Go. Let's not promise anything.", { aff = 4, done = true, line = "\"Honest. Good. I'll miss you anyway.\"" } },
				{ "Stay. Please.", { aff = -6, stay = true, flag = "stayed", line = "\"Okay.\" She turned it down. She didn't look at you." } },
			} },
			leave = { why = "Zoya's gone to the Netherlands on a scholarship.", away = 10 } },
		{ at = 12, need = "stayed", with = true, news = "Zoya brought up Delft. Again.",
			ask = { q = "\"I keep thinking about the version of me who went.\"", opts = {
				{ "Then go now. I mean it.", { aff = 8, ld = true, line = "\"You'd really let me?\" She booked the ticket that night." } },
				{ "You chose this. We chose this.", { aff = -14, stay = true, line = "She went very quiet. Something closed." } },
			} },
			leave = { why = "Zoya went to Delft after all.", away = 8 } },
		{ at = 18, back = "Back from the Netherlands. Leading the haveli restoration.",
			change = { work = "Conservation architect", says = "long", wants = "long" },
			news = "Zoya's back in Delhi. The heritage board said yes this time." },
		{ at = 19, with = true, news = "Zoya asked you something you didn't expect.",
			ask = { q = "\"I've spent two years deciding what I want. It's you. Marry me?\"", opts = {
				{ "Yes.", { aff = 15, rel = "engaged", line = "She laughed like she'd won something." } },
				{ "Not yet.", { aff = -10, line = "\"Fine. I'll ask again. I'm very persistent.\"" } },
			} } },
	},
}

M.w26 = {   -- Ira Sinha
	want = "To break the land-grab story in Bihar she's been chasing for three years.",
	fear = "\"My mother said I'm too much for anyone to love. I'm scared she was right.\"",
	secret = "\"When my parents split, I chose my father. I was nine. I haven't spoken to my mother in six years.\"",
	ties = { w13 = "school friends; she's writing about Zoya's haveli", w50 = "Sarah, her bureau chief, is her mentor" },
	beats = {
		{ at = 5, news = "Ira's land-grab story ran on the front page. People are making threats.",
			ask = { q = "\"They're calling my editor. I'm going to Patna to finish it. Don't tell me to be careful.\"", opts = {
				{ "I'm coming with you for the weekend.", { aff = 9, money = -25000, line = "She pretended to be annoyed. She wasn't." } },
				{ "Drop it. It's not worth your life.", { aff = -12, line = "\"You don't get to decide that.\"" } },
				{ "Go. Call me every night.", { aff = 4, line = "She called every night. Mostly to argue about the story." } },
			} } },
		{ at = 9, news = "Ira's mother is in hospital in Patna. Ira went home, the first time in six years.",
			leave = { why = "Ira went to Patna: her mother is ill.", away = 2 } },
		{ at = 11, back = "Back in Delhi. Talks to her mother every Sunday now.", change = { says = "long", wants = "long" },
			news = "Ira's back. She and her mother are talking again." },
		{ at = 14, news = "Ira wrote a profile of you.", with = true, effect = { fame = 5, rep = 3 } },
		{ at = 14, news = "Ira wrote a column about men who cheat. Everyone knows who it's about.", need = "cheated", effect = { rep = -8 } },
	},
}

M.w31 = {   -- Radhika Menon
	want = "To run her own cardiac unit before she's 40.",
	fear = "\"That I left a family too late, the way I leave every party too early.\"",
	secret = "\"I was engaged at 26. I called it off a week before the wedding. My family still thinks he left me.\"",
	ties = { w17 = "Shreya's a nurse on her ward and her closest friend", w48 = "Jyoti was her mentor at the hospital" },
	beats = {
		{ at = 6, news = "Radhika finished her fellowship. The posting came through: Patiala, for three years.",
			ask = { q = "\"Patiala. Three years. I can't say no to this, and I don't want to say goodbye to you.\"", opts = {
				{ "I'll come up every month.", { aff = 10, ld = true, line = "\"Every month. I'm holding you to it.\"" } },
				{ "Let's end it kindly.", { aff = 2, done = true, line = "She cried, and thanked you, and meant both." } },
				{ "Turn it down.", { aff = -12, done = true, line = "\"I spent fifteen years getting here.\" She went anyway." } },
			} },
			leave = { why = "Radhika was posted to Patiala.", away = 18 } },
		{ at = 11, need = "ld", news = "Radhika met someone at the hospital in Patiala.", effect = {}, ldtest = 85 },
		{ at = 24, back = "Back in Delhi, heading a cardiac unit. With a 3-year-old son in tow.",
			ld_change = { work = "Head of cardiology" }, ld_news = "Radhika's home from Patiala for good. Three years of trains, and you made it.",
			change = { work = "Head of cardiology", status = "divorced", kid = "a 3-year-old son", says = "long", wants = "marriage" },
			news = "Radhika's back in Delhi. She runs a cardiac unit now, and she has a little boy." },
	},
}

M.w01 = {   -- Ananya Kapoor
	want = "A master's at LSE, and a job at the Reserve Bank some day.",
	fear = "\"I've never once said no to my father. I don't know if I can.\"",
	secret = "\"I run an anonymous economics account. Forty thousand followers. Nobody knows it's me.\"",
	ties = { w16 = "Diya tutors her and talked her into applying abroad", w07 = "Kim is her best friend from college" },
	beats = {
		{ at = 3, change = { work = "Research intern at a think tank", edu = "BA Economics, Delhi University" },
			news = "Ananya graduated. She's interning at a think tank." },
		{ at = 6, news = "Ananya got into LSE. Her father said no. She's going anyway.",
			ask = { q = "\"I told Papa I'm going. First time I've ever said no to him. Say something.\"", opts = {
				{ "I'm so proud of you. Go.", { aff = 10, ld = true, line = "\"Come visit. London's cold and I'll be insufferable.\"" } },
				{ "Don't go.", { aff = -10, done = true, line = "\"I just said no to my father. I can say it to you.\"" } },
			} },
			leave = { why = "Ananya's doing her master's in London.", away = 6 } },
		{ at = 12, back = "Back from London. Economist at a bank.",
			change = { work = "Economist", edu = "MSc Economics, LSE", says = "long", wants = "long" },
			news = "Ananya's back from London, an economist now." },
		{ at = 15, with = true, news = "Ananya introduced you to a fund manager who reads her threads.", effect = { perf = 2, rep = 2 } },
	},
}

M.w17 = {   -- Shreya Nair
	want = "To bring her brother to Delhi and put him through engineering.",
	fear = "\"That my parents will choose my husband before I do.\"",
	secret = "\"I send seventy per cent of my salary home. I live on six thousand a month.\"",
	ties = { w31 = "Radhika's the cardiology fellow on her ward", w28 = "Anjali's her flatmate" },
	beats = {
		{ at = 4, news = "Shreya's parents found her a match in Kochi.",
			ask = { q = "\"My parents found someone. They want an answer by Onam. What are we?\"", opts = {
				{ "Tell them about us.", { aff = 12, stay = true, rel = "exclusive", flag = "chosen", line = "She called her mother from your balcony. It took an hour." } },
				{ "I'm not ready for that.", { aff = -6, done = true, line = "\"Then I'll say yes to him.\"" } },
				{ "Whatever you think is right.", { aff = -8, line = "She heard what you didn't say." } },
			} },
			leave = { why = "Shreya married the man her parents chose, in Kochi.", away = 12 },
			change = { status = "married", says = "discreet", wants = "friends" } },
		{ at = 8, need = "chosen", with = true, news = "Shreya's brother got into engineering. The fees are due.",
			ask = { q = "\"I hate asking. Could you lend me two lakh for his fees? I'll pay you back.\"", opts = {
				{ "Of course.", { aff = 12, money = -200000, flag = "lent", line = "She paid you back in four instalments, every one on time." } },
				{ "I can't right now.", { aff = -8, line = "\"Okay. I'll figure it out.\" She did, somehow." } },
			} } },
		{ at = 12, need = "lent", news = "Shreya paid back the last of the two lakh.", effect = { money = 200000 } },
		{ at = 16, back = "Back on the app. Separated. \"He wanted a nurse at home, not a wife.\"",
			change = { status = "separated", says = "friends", wants = "long" },
			news = "Shreya's back in Delhi. Separated." },
	},
}

M.w18 = {   -- Naina Oberoi
	want = "Her own fashion label, funded by anyone but her father.",
	fear = "\"Being ordinary. Being the girl who used to be someone.\"",
	secret = "\"Papa's business went under two years ago. The car, the flat, the parties: I'm keeping up appearances on credit.\"",
	ties = { w24 = "Pallavi designed her flat (Naina still owes her)", w15 = "Prerna parties with her, and chases the same men" },
	beats = {
		{ at = 5, news = "Naina launched her fashion label.",
			ask = { q = "\"I need ten lakh to make the first collection. You're the only one I'd ask.\"", opts = {
				{ "I'm in.", { aff = 14, money = -1000000, flag = "invested", line = "\"You won't regret this.\" She kissed you like she meant it." } },
				{ "Not with money.", { aff = -10, line = "\"Right. Of course.\" She left early." } },
			} } },
		{ at = 9, need = "invested", news = "Naina's label got picked up by a big store. She paid you back double.", effect = { money = 2000000 }, odds = 0.5,
			fail = "Naina's label folded. The ten lakh is gone, and so is her nerve." },
		{ at = 8, never = "invested", news = "Naina is marrying a 48-year-old industrialist.",
			ask = { q = "\"He's offered me everything. What have you offered me?\"", opts = {
				{ "Marry me instead.", { aff = 12, rel = "engaged", stay = true, money = -200000, line = "She looked at the ring for a long time. Then she said yes." } },
				{ "Then marry him.", { aff = -10, line = "\"I will.\"" } },
			} },
			leave = { why = "Naina married an industrialist twice her age.", away = 6 },
			change = { status = "married", says = "discreet", wants = "discreet" } },
		{ at = 14, never = "invested", back = "Back on the app. Married, and bored of it.", news = "Naina's back on the app. Still married." },
		{ at = 20, need = "left", change = { status = "separated", says = "long", wants = "sugar" },
			news = "Naina separated from her husband. The settlement made the gossip pages." },
	},
}

M.w29 = {   -- Sophie Laurent
	want = "To write a book about Delhi's street food.",
	fear = "\"Going back to Lyon and becoming who I was there.\"",
	secret = "\"My fiancé left me at the town hall. That's why I came to India. I've never told anyone here.\"",
	ties = { w40 = "Isabella's her best friend; they cook every Sunday", w35 = "Emma's in her expat circle" },
	beats = {
		{ at = 6, news = "Sophie's visa ran out. She's going back to France.",
			ask = { q = "\"Come to Lyon for a week before I disappear? I'll show you where I was unhappy.\"", opts = {
				{ "Book the tickets.", { aff = 12, money = -150000, ld = true, line = "A week in Lyon. She showed you everything, including the town hall." } },
				{ "Stay. Find a way.", { aff = 2, line = "\"I tried. Visas don't care about love.\"" } },
				{ "Let's say goodbye properly.", { aff = 4, done = true, line = "One last plate of chaat at Chandni Chowk. She didn't let you pay." } },
			} },
			leave = { why = "Sophie's visa ran out; she went back to France.", away = 10 } },
		{ at = 16, back = "Back in Delhi. Her street-food book is out.",
			change = { work = "Food writer, author of 'Chaat'", says = "long", wants = "long" },
			news = "Sophie's back in Delhi, with her book." },
	},
}

M.w24 = {   -- Pallavi Kohli
	want = "To leave her marriage without losing the business her husband's family bankrolled.",
	fear = "\"My mother-in-law. I'm not joking.\"",
	secret = "\"I've been saving for three years in an account he doesn't know about.\"",
	ties = { w18 = "Naina's a client who still owes her", w41 = "Vandana is her husband's aunt" },
	beats = {
		{ at = 7, news = "Pallavi left her husband.", change = { status = "separated", says = "long", wants = "long" },
			ask = { q = "\"I've left him. So: are you in this, or was I just exciting?\"", opts = {
				{ "I'm in.", { aff = 12, rel = "exclusive", line = "\"Good. Because I'm not doing this halfway.\"" } },
				{ "This was always casual.", { aff = -16, line = "\"Thank you for being honest. Get out.\"" } },
				{ "Give me time.", { aff = -4, line = "\"I've given three years to waiting. Don't take too long.\"" } },
			} } },
		{ at = 7, with = true, news = "Pallavi's husband found out about you. He's telling everyone.", effect = { rep = -4 } },
		{ at = 10, change = { status = "divorced" }, news = "Pallavi's divorce came through. She kept the business." },
		{ at = 12, with = false, news = "Pallavi's seeing someone new.", leave = { why = "Pallavi's seeing someone.", away = 8 } },
		{ at = 20, need = "left", back = "Back on the app. Divorced, and done apologising.", news = "Pallavi's back on the app." },
	},
}

return M
