-- Takht: the court on the throne. Nine offices, the men who want them, and what goes on around them:
-- the court's own events, the hunt, the bazaar and the summer in Kashmir.
-- sk = true skill, hon = true honesty (0-1), rep = what the court says of his skill, pay = lakh a harvest.
-- real = he lived; the rest are invented. Nobody here is shown his true numbers until something reveals him.
local K = require("game.matters"); local O, N = K.lib.O, K.lib.N
local M = {}

M.OFFICES = {
	{ id = "wazir", name = "Wazir", job = "The revenue", icon = "coins", t = "Collects the land revenue. A good one brings in more; a dishonest one keeps some of it, and the accounts won't show it." },
	{ id = "bakhshi", name = "Mir Bakhshi", job = "The army", icon = "sword", t = "Musters and pays the army. A good one makes it fight better; a dishonest one pays men who don't exist." },
	{ id = "sadr", name = "Sadr", job = "Faith and grants", icon = "lotus", t = "Gives out the land grants to holy men and scholars. Whoever holds it pleases his own and annoys the others." },
	{ id = "hakim", name = "Hakim", job = "The physician", icon = "heart", t = "Keeps you and the harem alive. A good one makes childbirth safer and your old age longer." },
	{ id = "najumi", name = "Astrologer", job = "The stars", icon = "star", t = "Reads the coming rains. A good one is usually right; a charlatan is always right afterwards." },
	{ id = "khufia", name = "Spymaster", job = "The newswriters", icon = "eye", t = "Everything you know about danger and the great houses comes through him. A weak one guesses; a dishonest one tells you what you'd like to hear." },
	{ id = "saman", name = "Khan-i Saman", job = "The household", icon = "home", t = "Runs the palace, the kitchens and the harem's accounts. A good one keeps the household cheaper." },
	{ id = "shikar", name = "Mir Shikar", job = "The hunt", icon = "spear", t = "Runs the hunt. A good one finds the game and keeps you alive while you chase it." },
	{ id = "kavi", name = "Court poet", job = "Poetry and music", icon = "lute", t = "Makes your name. A great one adds to your Iqbal every harvest and makes the festivals sing." },
}

M.MEN = {
	-- the revenue
	{ id = "raghunath", off = "wazir", name = "Raja Raghunath", real = true, fac = "pan", sk = 84, hon = .92, rep = 80, pay = 1.5, t = "A Khatri from the Punjab, Shah Jahan's best revenue man. He knows what every village yields to the seer, and the zamindars hate him for it.", fx = { pur = -.6 } },
	{ id = "jafar", off = "wazir", name = "Jafar Khan", real = true, fac = "ira", sk = 62, hon = .78, rep = 70, pay = 2, t = "Grand, slow, very well born, and married into the imperial family. The Iranis adore him. The clerks do the work.", fx = { ira = .8 } },
	{ id = "hakimbeg", off = "wazir", name = "Mirza Hakim Beg", fac = "tur", sk = 74, hon = .3, rep = 72, pay = 1, t = "A Turani accountant who's very quick and asks for very little. Some people find that reassuring." },
	-- the army
	{ id = "shaista", off = "bakhshi", name = "Shaista Khan", real = true, fac = "ira", sk = 70, hon = .82, rep = 74, pay = 2, t = "Mumtaz Mahal's brother. A careful soldier, a generous host and a famous eater of mangoes.", fx = { ira = .5 } },
	{ id = "ramsingh", off = "bakhshi", name = "Kunwar Ram Singh", real = true, fac = "raj", sk = 66, hon = .92, rep = 64, pay = 1.5, t = "Raja Jai Singh's son. The Kachhwaha horsemen ride for him without being asked, which is rare.", fx = { raj = .8 } },
	{ id = "barha", off = "bakhshi", name = "Sayyid Muzaffar Barha", fac = "ula", sk = 80, hon = .45, rep = 78, pay = 1, t = "Of the Barha Sayyids, who claim the right to ride in the vanguard and usually die there. He's brave, and his muster rolls are very long." },
	-- faith and grants
	{ id = "kavindra", off = "sadr", name = "Kavindracharya Saraswati", real = true, fac = "pan", sk = 80, hon = .96, rep = 80, pay = 0.5, t = "The great pandit of Banaras, who talked Shah Jahan out of the pilgrims' tax. He has the finest library in Hindustan and no possessions at all.", fx = { pan = 1.4, ula = -.6, dh = .6 } },
	{ id = "wahhab", off = "sadr", name = "Qazi Abd-ul-Wahhab", real = true, fac = "ula", sk = 72, hon = .8, rep = 76, pay = 0.5, t = "A Gujarati jurist of the strictest kind. The ulama trust him completely. The pandits don't.", fx = { ula = 1.4, pan = -.8, dh = -.6 } },
	{ id = "barakat", off = "sadr", name = "Shaikh Abul Barakat", fac = "ula", sk = 60, hon = .9, rep = 58, pay = 0.5, t = "A Chishti of Ajmer. He gives grants to mosques and temples alike, and is mildly scolded by both.", fx = { ula = .5, pan = .5 } },
	-- the physician
	{ id = "bernier", off = "hakim", name = "François Bernier", real = true, sk = 78, hon = .95, rep = 66, pay = 1, t = "A French doctor from Montpellier, who walked here to see the world. He's curious about everything, including the harem, which he isn't allowed to see." },
	{ id = "manucci", off = "hakim", name = "Niccolao Manucci", real = true, sk = 40, hon = .5, rep = 70, pay = 0.5, t = "A Venetian who came east as a runaway and became a doctor on the way. His pills are mostly sugar. The ladies love him.", fx = { hap = 1.5 } },
	{ id = "taqarrub", off = "hakim", name = "Hakim Daud", real = true, fac = "ira", sk = 74, hon = .86, rep = 78, pay = 1.5, t = "A Persian physician, Shah Jahan's own, who was given the title Taqarrub Khan for his cures. Expensive, solemn and usually right." },
	-- the stars
	{ id = "farid", off = "najumi", name = "Mulla Farid", real = true, sk = 82, hon = .9, rep = 70, pay = 0.5, t = "The astronomer of Shah Jahan's star tables. He'd rather measure the sky than read it, and says so." },
	{ id = "ratnakar", off = "najumi", name = "Pandit Ratnakar Jyotishi", fac = "pan", sk = 64, hon = .86, rep = 66, pay = 0.5, t = "A jyotishi of Ujjain, where the meridian runs. He casts horoscopes for half the Rajput houses.", fx = { pan = .4 } },
	{ id = "daulat", off = "najumi", name = "Shah Daulat", sk = 22, hon = .3, rep = 84, pay = 1, t = "The most famous astrologer in Agra. His predictions are always right, afterwards." },
	-- the newswriters
	{ id = "kishandas", off = "khufia", name = "Kishan Das Kayasth", sk = 76, hon = .92, rep = 68, pay = 1, t = "A Kayastha of Agra, of a family that has kept the empire's records for four reigns. He writes very small and forgets nothing." },
	{ id = "itibar", off = "khufia", name = "Itibar Khan", real = true, sk = 82, hon = .45, rep = 80, pay = 1, t = "A eunuch of the palace, who has kept prisoners and secrets for thirty years. He knows everything. He decides what you know." },
	{ id = "ilyas", off = "khufia", name = "Mirza Ilyas", fac = "tur", sk = 56, hon = .84, rep = 60, pay = 0.5, t = "A Turani newswriter. Honest, earnest and usually a week behind." },
	-- the household
	{ id = "amin", off = "saman", name = "Mir Muhammad Amin", fac = "ira", sk = 70, hon = .8, rep = 70, pay = 1, t = "A Persian steward of the old school, who has run three nobles' households and buried two of the nobles." },
	{ id = "sukhlal", off = "saman", name = "Lala Sukh Lal", fac = "mer", sk = 82, hon = .92, rep = 74, pay = 1, t = "An Agrawal from Agra who counts the candles. The household's never been cheaper, and the harem has never complained so much.", fx = { hap = -1.5, mer = .4 } },
	{ id = "bakhtawar", off = "saman", name = "Nazir Bakhtawar Khan", sk = 52, hon = .4, rep = 64, pay = 0.5, t = "A eunuch of the harem, who knows what every lady wants and makes sure she gets it, at a price.", fx = { hap = 2 } },
	-- the hunt
	{ id = "bahadur", off = "shikar", name = "Raja Bahadur Singh Bundela", fac = "raj", sk = 76, hon = .9, rep = 74, pay = 0.5, t = "A Bundela of Orchha, who has killed eleven tigers on foot and talks about all of them.", fx = { raj = .3 } },
	{ id = "qaravul", off = "shikar", name = "Qaravul Beg", fac = "tur", sk = 68, hon = .84, rep = 70, pay = 0.5, t = "A Turkmen falconer. His hawks are better behaved than his sons, and better fed.", fx = { tur = .3 } },
	{ id = "moti", off = "shikar", name = "Moti Bhil", sk = 90, hon = 1, rep = 50, pay = 0.25, t = "A Bhil tracker from the Vindhyas, the best in Hindustan. The nobles won't ride behind him, and say so.", fx = { raj = -.4, tur = -.4 } },
	-- poetry and music
	{ id = "chandarbhan", off = "kavi", name = "Chandar Bhan Brahman", real = true, fac = "pan", sk = 78, hon = .95, rep = 76, pay = 0.5, t = "A Brahmin of Lahore who writes the finest Persian in the empire. Shah Jahan made him his secretary and Dara made him his friend." },
	{ id = "lalkhan", off = "kavi", name = "Lal Khan Gunasamudra", real = true, sk = 86, hon = .9, rep = 84, pay = 1, t = "Of Tansen's line, the 'ocean of virtues'. When he sings Darbari at night, the guards stop walking." },
	{ id = "jagannath", off = "kavi", name = "Jagannatha Panditaraja", real = true, fac = "pan", sk = 84, hon = .75, rep = 80, pay = 0.75, t = "The 'king of pandits', the greatest Sanskrit poet alive, and he knows it. They say he's in love with a Muslim girl of the harem's musicians." },
}
M.by = {}; for _, c in ipairs(M.MEN) do M.by[c.id] = c end
-- who's there when you take the throne: the old court, and not all of it is what it seems
M.START = { wazir = "hakimbeg", bakhshi = "barha", hakim = "taqarrub", najumi = "daulat", khufia = "itibar", saman = "bakhtawar", shikar = "qaravul" }

-- the court's own events. need: c:<man> holds an office; dis:<office> its holder is dishonest; o:<office> filled; no:<office> empty
M.events = {
	{ id = "c_skim", ph = { 3 }, need = "dis:wazir", man = "clerk", place = "accounts", t = "A clerk who can't sleep", s = "A junior clerk of the revenue asks to see you alone. He has two sets of accounts for Bihar under his arm, and they don't agree.",
		N("Read them yourself, tonight", "It takes until dawn. The Wazir has been keeping a little of every province. You call him in, and he doesn't deny it; he asks how you'd like it returned.", { khaz = 20, reveal = "wazir", fire = "wazir", just = 1 }),
		N("Give the clerk a purse and send him home", "He goes. The Wazir hears of it within the hour, and sends you a very fine horse.", { purse = -5, reveal = "wazir" }),
		N("Have the clerk whipped for slander", "The Wazir thanks you warmly. Nobody in the revenue will ever bring you anything again.", { crue = 1, danger = 1 }) },
	{ id = "c_ghosts", ph = { 3 }, need = "dis:bakhshi", place = "battle", t = "The muster at Delhi", s = "You ride out to see the army mustered. The rolls say forty thousand. The plain looks emptier than that.",
		O("Count them yourself, regiment by regiment", "lrn", 50, "Six thousand men exist only in ink, and are paid in silver. The Bakhshi's face as you read the total aloud is something you'll remember.", { khaz = 12, reveal = "bakhshi", fire = "bakhshi", just = 1 }, "You lose count somewhere in the Rohillas. The Bakhshi helps you, kindly.", {}),
		N("Say nothing, and watch him", "You've seen what you've seen. He knows you've seen it.", { reveal = "bakhshi" }) },
	{ id = "c_wrongstars", ph = { 3 }, need = "dis:najumi", place = "comet", t = "The stars were wrong", s = "Your astrologer promised good rains, and the fields are cracking. He's in the antechamber with a new chart that explains why the old one was right.",
		N("Hear him out", "It's a beautiful explanation. Several of the court believe it.", { reveal = "najumi", lrn = -1 }),
		N("Dismiss him", "He goes, prophesying. Most of his prophecies concern you.", { reveal = "najumi", fire = "najumi", danger = 1 }) },
	{ id = "c_letters", ph = { 3 }, need = "dis:khufia", place = "zenana", t = "Letters that weren't sent", s = "A maid brings you a letter of yours, to a governor, which was never delivered. It was found in the newswriters' office, opened and resealed.",
		N("Confront the spymaster", "He says it was lost, and found, and was being returned. It's the first time you've watched him think.", { reveal = "khufia", fire = "khufia", sub = 1 }),
		N("Use him anyway, but check his reports", "You start reading two reports for everything. It's slow, and it works.", { reveal = "khufia" }) },
	{ id = "c_feud", ph = { 3 }, need = "o:wazir", place = "darbar", t = "The Wazir and the Bakhshi", s = "The Wazir won't release the army's pay until the Bakhshi accounts for last year's horses. The Bakhshi says that the Wazir can count the horses himself, one at a time, on foot.",
		N("Back the Wazir: accounts first", "The army's paid a month late and the books are perfect. The soldiers have opinions about books.", { khaz = 6, tur = -3, raj = -3 }),
		N("Back the Bakhshi: pay the men", "The army's paid on time. The Wazir writes you a long note about precedent.", { khaz = -6, raj = 3, tur = 2 }),
		O("Make them dine together", "cha", 46, "By the third course they're both complaining about the Iranis. The pay goes out on time, with accounts.", { iqb = 2, cha = 1 }, "By the third course they're both complaining about you.", { danger = 2 }) },
	{ id = "c_bernier", ph = { 3 }, need = "c:bernier", man = "portuguese", place = "zenana", t = "The Frenchman and the harem", s = "One of the ladies has a fever that the women's physicians can't break. Bernier asks to treat her. Through a curtain, he says, if he must, but he'd like to see her tongue.",
		N("Through the curtain, with her arm out", "He takes her pulse through a slit in the silk, with three eunuchs watching his hands. She's well in a week. He's very pleased with himself.", { hap = 3, lrn = 1 }),
		N("No: the women's physicians will manage", "They manage, slowly. Bernier writes it all down for his book anyway.", {}) },
	{ id = "c_manucci", ph = { 3 }, need = "c:manucci", man = "portuguese", place = "zenana", t = "Manucci's pills", s = "Half the harem's taking Manucci's pills for the vapours. One of the old ladies has had one analysed by your other physicians. It's sugar, rosewater and a little opium.",
		N("Let him carry on", "The vapours are much better. So are his fees.", { hap = 2, reveal = "hakim" }),
		N("Send him back to Venice", "He goes as far as Delhi and opens a practice there. The harem sends him letters.", { fire = "hakim", reveal = "hakim", hap = -3 }) },
	{ id = "c_satire", ph = { 3 }, need = "o:kavi", place = "mushaira", t = "A poem about a noble", s = "Your poet has written four lines about a great Irani noble's new wife, and the whole of Agra knows them by heart. The noble wants the poet's tongue.",
		N("Protect the poet", "The lines get better known. So does your patronage. The noble sulks for a year.", { iqb = 2, ira = -6 }),
		N("Make the poet apologise in verse", "The apology's even funnier. Everyone pretends it isn't.", { cha = 1, ira = -2, iqb = 1 }),
		N("Banish the poet for a season", "The noble's satisfied. The other poets write very carefully for a while.", { ira = 4, fire = "kavi" }) },
	{ id = "c_jagannath", ph = { 3 }, need = "c:jagannath", place = "mehfil", t = "The poet and Lavangi", s = "Jagannatha Panditaraja wants to marry a girl of the harem's musicians, a Muslim, Lavangi. The pandits say he'll be an outcaste; the ulama say she will. He says that he'll write about it either way.",
		N("Give them your blessing, and a house", "He writes the most beautiful poem of the age about her. Both the pandits and the ulama are offended, equally, which is a kind of peace.", { iqb = 4, pan = -5, ula = -5, merc = 1 }),
		N("Forbid it", "She stays in the harem. He writes about that too, and it's even better, and you come out of it badly.", { pan = 3, ula = 3, iqb = -2 }) },
	{ id = "c_lalkhan", ph = { 3 }, need = "c:lalkhan", place = "mehfil", t = "Darbari at midnight", s = "Lal Khan asks if you'd like to hear Darbari Kanada sung the way Tansen sang it for Akbar. It takes three hours. He'd like to start at midnight.",
		N("Stay up for it", "At the end there's a silence so long that the lamps seem loud. You'll hear it again on your deathbed.", { iqb = 2, cha = 1, hap = 2 }),
		N("Ask for something shorter", "He sings a thumri instead, beautifully, and looks at the floor afterwards.", { hap = 1 }) },
	{ id = "c_noastro", ph = { 3 }, need = "no:najumi", place = "comet", t = "Nobody to read the stars", s = "The Rajput envoys want to know the auspicious day for a wedding, and there's no court astrologer to ask. They're embarrassed for you.",
		N("Send to Ujjain for a jyotishi", "One's on the way. In the meantime the envoys pick their own day, pointedly.", { raj = -2, pan = -2 }) },
	{ id = "c_nohakim", ph = { 3 }, need = "no:hakim", place = "zenana", t = "No physician at court", s = "There's a fever in the harem, and nobody in the palace who's allowed to treat it.",
		N("Find someone, quickly", "A hakim's brought from the city. He's not bad. He's not anyone you'd choose either.", { hap = -3 }) },
	{ id = "c_bribe", ph = { 3 }, need = "o:wazir", man = "banker", place = "bazaar", t = "A gift for the Wazir's office", s = "A banking house has sent a very large present, not to you but to the Wazir, ahead of the new tax farm in Gujarat.",
		N("Let the Wazir keep it", "He keeps it. The tax farm goes where you'd guess.", { mer = 4, khaz = -4 }),
		N("Take it into the Khazana", "The Wazir hands it over with a face of polished stone.", { khaz = 10, mer = -3 }) },
	{ id = "c_nine", ph = { 3 }, need = "nine", place = "darbar", t = "The Nine Jewels", s = "Every office in the court is held, and well held. In the bazaar they've started calling your court the Nine Jewels, as they called Akbar's.",
		N("Hold a durbar for them", "Robes of honour for all nine. The Rajputs and the Iranis agree that it's a fine court. Then they argue about who's the best jewel.", { iqb = 6 }, { khaz = 6 }) },
}

-- the hunt: hawk (cheap and safe), tiger (from an elephant), cheetah (coursing blackbuck), qamargha (the great ring, which trains the army)
M.HUNTS = {
	{ id = "hawk", name = "Hawking by the river", cost = 0, t = "Falcons after duck and heron. Cheap, safe and pleasant.", risk = 0, fame = 1 },
	{ id = "cheetah", name = "Cheetahs after blackbuck", cost = 1, t = "The hunting cheetahs, hooded on their carts, slipped at a herd. Fast and beautiful.", risk = 1, fame = 2 },
	{ id = "tiger", name = "A tiger, from an elephant", cost = 3, t = "Beaters drive a man-eater toward your elephant. Glory if it goes well. Not everyone comes back.", risk = 4, fame = 4 },
	{ id = "ring", name = "The qamargha, the great ring", cost = 8, t = "Fifty thousand beaters close a ring forty miles round. It trains the army like a campaign and costs like one.", risk = 2, fame = 3, men = 10 },
}
M.hunt = {
	{ id = "h_tiger1", typ = "tiger", place = "tiger", t = "The man-eater of Bari", s = "The tiger's been taking people from the villages for a year. The beaters have him in the long grass ahead. He's watching your elephant.",
		O("Wait for him, and shoot", "mar", 50, "He comes at a run. You fire once, and he's down at the elephant's feet. The villagers carry him to Bari on poles, singing.", { fame = 5, iqb = 3, ppl = 4, raj = 2 }, "You miss. He goes up the elephant's trunk, and the mahout's hurt before the guards kill him.", { fame = -2, iqb = -1 }),
		N("Let the Mir Shikar take the shot", "He kills it cleanly. People say that it was your shot, and you let them.", { fame = 2 }) },
	{ id = "h_tiger2", typ = "tiger", place = "tiger", t = "The elephant bolts", s = "Your elephant smells the tiger before anyone sees it, and bolts through the trees with you still in the howdah.",
		O("Hold on, and calm her", "mar", 44, "You talk to her the whole way down the ravine. She stops at the river, trembling. So are you, a little.", { mar = 2, fame = 2 }, "A branch takes you out of the howdah. You wake up looking at the sky, and the hakim.", { hurt = 2, hp = -10 }) },
	{ id = "h_cubs", typ = "tiger", place = "tiger", t = "The tigress and her cubs", s = "It's a tigress. Behind her, in the grass, are three cubs.",
		N("Call off the hunt", "Nobody says anything. The tigress watches you go.", { merc = 1, iqb = 1 }),
		N("Take the cubs for the palace menagerie", "They grow up in Agra and are fed on goat. The tigress follows the camp for two nights, roaring.", { fame = 2, crue = 1 }) },
	{ id = "h_cheetah1", typ = "cheetah", place = "hunt", t = "Chitranjan", s = "Your best hunting cheetah, Chitranjan, has run down a blackbuck that leapt a stream twenty feet across, and leapt it after him.",
		N("Give him a gold collar, as Jahangir would", "He wears it. The other cheetahs look at it.", { fame = 2, iqb = 1 }, { purse = 4 }) },
	{ id = "h_cheetah2", typ = "cheetah", place = "hunt", t = "A field of wheat", s = "The blackbuck have run into a village's ripe wheat, and the cheetahs and forty horsemen have gone in after them.",
		N("Pay the village for the crop, twice over", "The headman can't believe it. Neither can the horsemen.", { ppl = 4, just = 1 }, { khaz = 2 }),
		N("It's the emperor's hunt", "The wheat's flat. So's the village's opinion of you.", { ppl = -4 }) },
	{ id = "h_hawk1", typ = "hawk", place = "hawking", t = "The white heron", s = "Your favourite falcon has taken a heron by the river, a white one with a crest, the kind they say brings rain.",
		N("Release the heron", "It flies off, a little bent. The falconers say it's the right thing, and a waste of a good flight.", { merc = 1, iqb = 1 }),
		N("Have it painted", "Mansur's pupil paints it before it dies. It's the best picture in your album.", { lrn = 1 }) },
	{ id = "h_hawk2", typ = "hawk", place = "hawking", t = "A girl on the far bank", s = "The falcon's come down on the far bank, beside a girl washing cloth. She's holding it on her wrist like a falconer and laughing at your men.",
		N("Cross the river yourself", "She hands the falcon back without curtsying and asks whether it's yours. You say that it is. She says that it doesn't seem to think so.", { meetc = 1 }) },
	{ id = "h_ring1", typ = "ring", place = "qamargha", t = "The ring closes", s = "Three days of drums, and the ring's closed. Inside it there are deer, nilgai, boar, wolves and a leopard, all running in circles, and the whole army's watching you.",
		N("Hunt for the first day yourself, as custom says", "You hunt till sunset. The nobles hunt on the second day, the soldiers on the third. It's a feast for an army.", { fame = 3, mar = 2, tur = 3, raj = 2 }),
		N("Open the ring, as Akbar did at Bhera", "You get down from your horse and sit under a tree, and you tell them to let the animals go. Nobody understands. Some of them never forget it.", { merc = 2, iqb = 3, dh = -2, tur = -3 }) },
	{ id = "h_ring2", typ = "ring", place = "qamargha", t = "A gap in the ring", s = "The beaters on the eastern side have given way, and half the game is pouring out through the gap. Bernier says that in Hindustan an escaped quarry is a bad omen. Everybody else says so too, more quietly.",
		O("Ride for the gap and close it", "mar", 50, "You get there first, with your guard behind you, and the ring holds. The soldiers cheer you all the way back.", { fame = 3, mar = 2, iqb = 2 }, "You get there last. The game's gone, and so is a good deal of your Iqbal.", { iqb = -3 }),
		N("Let it go", "It's an omen. People will remember which harvest it was.", { iqb = -2 }) },
	{ id = "h_wild", typ = "any", place = "hunt", t = "Wild elephants", s = "The trackers have found a herd of wild elephants in the forest, thirty of them, with a great tusker in the lead.",
		N("Drive them into the keddah", "It takes a week. You come home with eighteen elephants for the army and a tusker for yourself.", { men = 2, fame = 2 }, { khaz = 2 }),
		N("Leave them", "They go back into the trees, grey on grey.", {}) },
	{ id = "h_peasant", typ = "any", place = "village", t = "An old man on the hunting road", s = "An old man's standing in the road with a petition and won't move for the outriders. His son was taken for the beaters last year and didn't come home.",
		N("Get down and hear him", "His son's buried under a tree near Mathura. You have a pension paid to the old man. The story gets round.", { ppl = 5, just = 1 }, { purse = 3 }),
		N("Ride round him", "He's still standing there when the dust settles.", { ppl = -2 }) },
	{ id = "h_thirst", typ = "any", place = "hunt", t = "Lost", s = "You've chased a nilgai into the scrub, and the guard's somewhere behind you, and the sun's straight up. You don't know which way the camp is.",
		O("Read the land", "lrn", 42, "You find a stream and follow it down to a village. They give you buttermilk and don't know who you are, and it's the best afternoon you've had in a year.", { lrn = 1, hp = 3 }, "You ride in a circle until the guard finds you, at dusk, half dead of thirst.", { hp = -8 }) },
	{ id = "h_rival", typ = "any", need = "son14", place = "hunt", t = "Your son's spear", s = "Your eldest son's spear takes the boar a moment before yours does. Everyone's watching to see what you'll say.",
		N("Praise him in front of everyone", "He glows. The Turanis note it, and so does he.", { iqb = 1, merc = 1 }),
		N("Say that the boar was already dead", "Everyone laughs. He laughs a moment late.", { trea = 1 }) },
}

-- the bazaar: in state (prices double, people pleased) or in disguise (some danger, and you hear what people really say)
M.bazaar = {
	{ id = "b_book", place = "bazaar", t = "A book stall in the Chowk", s = "Among the cheap Qurans and almanacs there's a manuscript with a broken binding: a Shahnameh, with paintings, that someone's stolen from somewhere very grand.",
		N("Buy it for what he's asking", "Eight rupees. The paintings are by Abd-us-Samad. You'll have to give it back to someone, eventually.", { lrn = 2, iqb = 1 }, { purse = 1 }),
		N("Ask where it came from", "He doesn't know, and very quickly doesn't have it either.", {}) },
	{ id = "b_ruby", place = "bazaar", t = "A ruby from Badakhshan", s = "An Afghan jeweller has a ruby the size of a quail's egg wrapped in a rag. He says it was a prince's. He wants a price that's either a fortune or a joke, depending on whether he's lying.",
		O("Look at it properly, against the light", "lrn", 44, "It's real, and it's flawless, and he knows it's worth twice what he asked. You pay, and set it in your turban, and the court talks of nothing else.", { iqb = 3, loo = 1 }, "It's glass, very good glass. You realise it just after you've paid.", { iqb = -1 }, { purse = 25 }),
		N("Walk on", "He calls the price after you, lower and lower, all the way down the street.", {}) },
	{ id = "b_horse", place = "horsefair", t = "The horse fair", s = "A Turkman's brought a horse from beyond the Oxus: grey, with a dark mane, the kind that Babur wrote poems about. He'll only sell to someone who can ride it.",
		O("Ride it", "mar", 48, "It throws three men and not you. He sells it to you for half its worth, out of respect.", { mar = 1, fame = 2, loo = 1 }, "It throws you into a fruit stall. The fruit seller's very good about it.", { fame = -1 }, { purse = 12 }) },
	{ id = "b_fav", place = "bazaar", need = "fav", t = "{w} has seen something", s = "{w} has been to the bazaar ahead of you, veiled, with her maids. She's seen a necklace of Basra pearls at a jeweller's in the Chowk, and she's sent word, very casually, of exactly which jeweller.",
		N("Buy it, and give it to her tonight", "She pretends to be surprised. Then she stops pretending.", { fav = 8 }, { purse = 18 }),
		N("Buy her something else, cheaper", "She thanks you. She mentions the pearls only twice.", { fav = 1 }, { purse = 4 }),
		N("Pretend you didn't get the message", "You got it. She knows you did.", { fav = -6 }) },
	{ id = "b_girl", place = "bazaar", t = "A girl selling flowers", s = "There's a girl selling jasmine at the corner of the cloth market, and she's arguing with a soldier who's trying not to pay. She's winning.",
		N("Step in", "The soldier sees who you are, and goes white, and pays. She doesn't see who you are, and gives you a garland anyway. You come back the next day.", { meetc = 1 }) },
	{ id = "b_dastan", place = "chowk", disguise = true, t = "The storyteller", s = "In a coffee house, a dastango's telling the story of Amir Hamza, and the giant he's describing is unmistakably you.",
		N("Stay and listen", "It's very funny. Some of it's true. You learn more about your court in an hour than in a year.", { truth = 1, cha = 1 }),
		N("Have him arrested on the way out", "The coffee house goes silent. So does the story, for a while.", { crue = 1, ppl = -3 }) },
	{ id = "b_talk", place = "chowk", disguise = true, t = "What the grain merchants say", s = "Two grain merchants are arguing about the price of wheat, and why it's going up, and whose fault it is.",
		N("Listen", "They're better informed than your newswriters. They know which governor's hoarding, and which noble's in debt to whom.", { truth = 1, lrn = 1 }) },
	{ id = "b_thief", place = "bazaar", disguise = true, t = "Your purse", s = "Somebody's cut your purse in the crowd by the Jami Masjid steps. You catch a glimpse of him: a boy of twelve, running.",
		O("Chase him", "mar", 40, "You catch him in an alley. He's terrified, and starving. You give him the purse back, and a job in the kitchens.", { merc = 1, ppl = 2 }, "He's gone. So's the purse.", {}, { purse = 3 }),
		N("Let him go", "It was only silver.", { merc = 1 }, { purse = 3 }) },
	{ id = "b_quarrel", place = "bazaar", t = "Two cloth merchants", s = "A Hindu and a Muslim cloth merchant are at each other's throats over a bale of muslin that each says is his. A crowd's taking sides, along the lines you'd expect.",
		O("Judge it there in the street", "lrn", 44, "You ask each where it was woven, and only one knows. The crowd laughs, both halves of it. They'll be telling it for years.", { just = 1, ppl = 4, iqb = 1 }, "You split the bale. Both of them are furious, and so are both halves of the crowd.", { ppl = -2 }),
		N("Send them to the qazi", "The crowd disperses, disappointed.", {}) },
	{ id = "b_armenian", place = "bazaar", man = "portuguese", t = "An Armenian from New Julfa", s = "An Armenian merchant has silver from Mexico and wants a licence to buy indigo in Bayana before the Dutch do.",
		N("Grant it", "The Dutch protest. The Armenian sends you a Venetian mirror and a very good price for indigo.", { mer = 3, khaz = 4 }),
		N("Make him outbid the Dutch", "He does. So do they. The Khazana does well out of both.", { khaz = 8, firangi = -3 }) },
	{ id = "b_fortune", place = "bazaar", disguise = true, t = "A fortune teller", s = "A woman with a parrot offers to tell your fortune. The parrot picks a card with a crown on it, and the woman looks at you very hard.",
		N("Pay her, and laugh", "She doesn't laugh. 'Watch your house,' she says, 'and your cook.'", { sub = 1 }, { purse = 1 }) },
	{ id = "b_sweets", place = "bazaar", t = "The sweet-sellers' lane", s = "The sweet-sellers have heard you're coming, and every one of them has made something new and named it after you.",
		N("Taste them all", "There are nineteen. You're ill for a day, and loved for a month.", { ppl = 5, hp = -3 }),
		N("Buy one from each, for the harem", "The harem's delighted, and argues about which was best for a week.", { hap = 3 }, { purse = 3 }) },
}

-- the summer in Kashmir. Every Mughal who could went; Jahangir died on the road back.
M.kashmir = {
	{ id = "k_pass", place = "pirpanjal", t = "The Pir Panjal", s = "The camp's two hundred thousand strong, and the pass is a ledge. The elephants won't go on. The ladies' litters are swaying over a drop of a thousand feet.",
		O("Ride at the front", "mar", 46, "You go first, on foot where you have to. The army follows the emperor's back, and nobody's lost.", { fame = 3, iqb = 2 }, "An elephant goes over, with its litter and two of the harem's maids. It's a long way down, and very quiet.", { iqb = -3, hap = -6 }),
		N("Wait a week for the snow to melt", "It melts. It costs a fortune in fodder, and the bankers write to ask how long the emperor intends to stay on the mountain.", { hp = 2 }, { khaz = 6 }) },
	{ id = "k_dal", place = "kashmir", t = "The Dal Lake", s = "The camp's spread round the lake, and the boats are covered with women selling lotus roots and hot water chestnuts. The whole harem wants to go out on the water at once.",
		N("Take them out yourself", "You spend a whole day on the lake, and nobody brings you a petition. It's the best day of your reign.", { hap = 8, hp = 4 }),
		N("Hold a durbar on a barge", "Nobody's ever held one on a barge before. Two nobles fall in.", { iqb = 2, fame = 2 }) },
	{ id = "k_shalimar", place = "shalimar", t = "The Shalimar Bagh", s = "Jahangir laid it out for Nur Jahan. The fountains are running and the chinars are enormous, and it's the most beautiful place you've ever seen.",
		N("Say what Jahangir said: if there's paradise on earth, it's here", "Everybody says it after you, in four languages.", { iqb = 2, lrn = 1 }),
		N("Build a pavilion of your own above it", "The masons climb the hill. Your name will be up there when nobody remembers Jahangir's.", { iqb = 3 }, { khaz = 12 }) },
	{ id = "k_saffron", place = "kashmir", t = "The saffron fields of Pampore", s = "The crocus fields are purple to the hills. The growers want the saffron monopoly lifted, which your governor's been selling to his friends.",
		N("Lift it", "The growers sell to whoever pays most. Your governor writes a pained letter.", { ppl = 4, pros = 2, khaz = -3 }),
		N("Keep it, and take a share", "The governor's very pleased. So's the Khazana.", { khaz = 6, ppl = -3 }) },
	{ id = "k_pandits", place = "kashmir", t = "The pandits of Srinagar", s = "The Kashmiri pandits ask for an audience. They want the old temples of Martand restored, which Sikandar Butshikan broke two hundred years ago.",
		N("Restore Martand", "It takes years. The pandits of Kashmir name a festival after you.", { pan = 8, ula = -4, dh = 3 }, { khaz = 10 }),
		N("Give them a grant for their schools instead", "It's less than they wanted and more than they expected.", { pan = 3, lrn = 1 }, { khaz = 3 }) },
	{ id = "k_shawl", place = "kashmir", t = "The shawl weavers", s = "A master weaver has made you a shawl of shahtoosh so fine it passes through a ring. It's taken him four years, and he's lost the sight of one eye.",
		N("Give him a village", "He'll never weave again. His sons will, for you.", { iqb = 2, ppl = 2, merc = 1 }, { khaz = 2 }) },
	{ id = "k_agra", place = "agra", t = "News from Agra", s = "A courier's come over the passes. While the court's been in Kashmir, the great houses in Agra have been dining together a great deal.",
		N("Go back early", "You cut the summer short. The great houses stop dining together.", { danger = -4, hap = -4 }),
		N("Write to them warmly, and stay", "The letters are well received. The dinners go on.", { danger = 3 }) },
}

return M
