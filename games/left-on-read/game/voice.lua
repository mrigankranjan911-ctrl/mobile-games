-- Her voice, in the dynamic the two of you have (1.2). Lines she says: before a night (raw or protected,
-- and in particular places), on dates (and at particular venues), and when she calls.
-- Suggestive, adult, fade-to-black: what she says, never what happens. {you} = what she calls you.
local M = {}

M.ROLES = {
	mommy = {
		you = "baby",
		night_raw = {
			"\"Come here, baby. Mummy wants to play a little game with you.\"",
			"\"Does baby want to play with mummy tonight? No rules. Nothing between us.\"",
			"\"Shh. Mummy's in charge tonight. Baby just has to be good.\"",
			"\"You've been such a good boy. Mummy's going to show you how good.\"",
			"\"Leave that drawer alone, baby. Mummy wants all of you.\"",
		},
		night_safe = {
			"\"Mummy brought you something. Hold still, baby, I'll put it on for you.\"",
			"\"Careful is sexy too, baby. Now come and show mummy how careful.\"",
			"\"Good boy. Always prepared. Mummy likes that.\"",
			"\"Baby wants to play? Then baby plays by mummy's rules.\"",
			"\"Come lie down, baby. Mummy will take it from here.\"",
		},
		at = {
			house = { "\"Dinner's done, baby. Now mummy tucks you in. Properly.\"", "\"Baby ate everything on his plate. Mummy thinks he deserves dessert.\"", "\"Look at us. Like we've done this for years. Come to bed, baby.\"", "\"Mummy ran you a bath. Then mummy's going to run you ragged.\"" },
			marital = { "\"His side of the bed, baby. Mummy wants you exactly there.\"", "\"Mummy's never once enjoyed this bed. Baby's going to fix that.\"", "\"Don't look at the photo, baby. Look at mummy.\"", "\"In this house mummy does what she's told. Tonight mummy does what she wants.\"" },
			hotel = { "\"Mummy booked the suite, baby. Mummy pays, mummy plays.\"", "\"Room service later, baby. Mummy's hungry for something else first.\"", "\"Look at that view, baby. Now forget it. Look at mummy.\"", "\"Nobody knows us here. Mummy can be as bad as she likes.\"" },
			risky = { "\"Quiet, baby. If we get caught, mummy's blaming you.\"", "\"Baby's scared? Mummy isn't. Come here.\"", "\"Mummy's never done anything like this. Mummy's doing it with you.\"", "\"Faster, baby. Mummy wants to get away with it.\"" },
		},
		date = {
			"\"Is baby having fun with mummy tonight?\"",
			"\"Order anything you like, baby. Mummy's paying.\"",
			"\"Look at you, all dressed up for mummy. Good boy.\"",
			"\"Baby looks tired. Has work been mean to you? Tell mummy.\"",
			"\"Eat properly, baby. Mummy didn't bring you here to watch you pick.\"",
		},
		date_at = {
			fine = { "\"Baby's never had a tasting menu? Mummy's going to teach you everything.\"", "\"Sit up straight, baby, the sommelier's watching. Mummy's watching too.\"", "\"Mummy chose the wine. Baby just enjoys it.\"", "\"Eleven courses, baby. Mummy wants to watch you try every one.\"" },
			getaway = { "\"Two whole days, baby. Mummy's switched her phone off. Have you?\"", "\"Mummy booked us the room with the bath. You know why.\"", "\"No husband, no office, no Delhi. Just mummy and her baby.\"", "\"Wake mummy up properly tomorrow, baby. She's earned it.\"" },
			drive = { "\"Mummy drives, baby sits pretty. Put on something you like.\"", "\"Hand on mummy's knee, baby. Just like that.\"", "\"Baby wants chai? Mummy will find you the best dhaba on this highway.\"", "\"Mummy loves a long drive. And mummy loves the company.\"" },
		},
		call = {
			"\"Has baby eaten? Don't lie to mummy.\"",
			"\"Mummy saw a watch today that would look so good on you.\"",
			"\"Bad day, baby? Come over. Mummy will make it better.\"",
			"\"Mummy's in a boring meeting thinking very un-boring things about you.\"",
			"\"Is baby being good this week? Mummy wants a report.\"",
		},
	},
	princess = {
		you = "daddy",
		night_raw = {
			"\"Daddy's princess doesn't want anything in the way tonight.\"",
			"\"Come on, daddy. Spoil me properly.\"",
			"\"Daddy gets what he wants. And tonight daddy wants all of me.\"",
			"\"No rules for daddy's girl tonight.\"",
			"\"I've been so good all week, daddy. Now I want to be bad.\"",
		},
		night_safe = {
			"\"Daddy's always so careful with me. I love that.\"",
			"\"Your princess dressed up for you. Unwrap me, daddy.\"",
			"\"Come here, daddy. I want to say thank you properly.\"",
			"\"Daddy bought me that necklace. Daddy gets a thank-you.\"",
			"\"Don't rush, daddy. A princess likes to be taken slowly.\"",
		},
		at = {
			hotel = { "\"The best suite, daddy? You really know how to treat your princess.\"", "\"Champagne first, daddy. Then me.\"", "\"Daddy, I want to remember this room forever.\"", "\"Look at me in this robe. Now look at me without it.\"" },
			house = { "\"Daddy's princess cooked for you. Badly. Now come get your real dessert.\"", "\"Pretend I'm your wife, daddy. A very spoiled one.\"", "\"Daddy's home. Daddy's girl missed him.\"", "\"I'm wearing your shirt, daddy. Only your shirt.\"" },
			risky = { "\"Daddy, someone could see. Don't stop.\"", "\"Your princess wants to be naughty, daddy.\"", "\"Hold me tight, daddy. If anyone comes, you handle it.\"", "\"Daddy's girl has never done this before. Teach me.\"" },
		},
		date = {
			"\"Daddy, they have the lobster. Can I? Please?\"",
			"\"Everyone's looking at us, daddy. I love it.\"",
			"\"Do you like the dress, daddy? You paid for it.\"",
			"\"Daddy, I saw the cutest bag today. I'm just saying.\"",
			"\"Your princess wants dessert. Two desserts.\"",
		},
		date_at = {
			fine = { "\"Order for me, daddy. You know what your princess likes.\"", "\"Daddy, the waiter called me madam. I felt so grown up.\"", "\"This is the best place in Delhi, daddy. Of course you brought me here.\"", "\"Daddy, the wine. The good one.\"" },
			getaway = { "\"A whole weekend with daddy? I packed four outfits. For one night.\"", "\"Daddy, the pool's private. You know what that means.\"", "\"Your princess wants breakfast in bed. And then bed.\"", "\"Never take me home, daddy.\"" },
			cheap = { "\"Street chaat, daddy? You're lucky you're cute.\"", "\"Daddy's slumming it with his princess. How romantic.\"", "\"Fine, daddy. But tomorrow it's somewhere fancy.\"", "\"Feed me, daddy. My hands are pretty, not practical.\"" },
		},
		call = {
			"\"Daddy, I'm bored. Come rescue your princess.\"",
			"\"Daddy, my rent's due. I'm just mentioning it. I miss you, also.\"",
			"\"Your princess is wearing the thing you bought. Want a picture?\"",
			"\"Daddy, take me somewhere this weekend. Somewhere with a pool.\"",
			"\"Good morning, daddy. Your princess dreamt about you.\"",
		},
	},
	wifey = {
		you = "hubby",
		night_raw = {
			"\"No, jaan. Nothing between us. I want your child, not a rule.\"",
			"\"Come to bed, hubby. Like a real husband. Like mine.\"",
			"\"I'm yours. Completely. Show me you're mine.\"",
			"\"Your wife wants you. Now. Like this.\"",
			"\"If we made a baby tonight, hubby, would you be happy? I would.\"",
		},
		night_safe = {
			"\"Okay, okay, careful. For now. One day I won't let you.\"",
			"\"My careful husband. Come here.\"",
			"\"Your wife's waiting, hubby. Don't make her wait long.\"",
			"\"Every night with you feels like the first night of a marriage.\"",
			"\"Lights off, hubby. No, leave one on. I want to see you.\"",
		},
		at = {
			house = { "\"Our house, our bed, our night. Come to bed, hubby.\"", "\"I made your favourite. Now I'm making you mine.\"", "\"Lock the door, jaan. Like married people do.\"", "\"Let's pretend this is our first night in our first home.\"" },
			marital = { "\"His bed. My husband. You.\"", "\"This bed has never had a husband in it. Until now.\"", "\"Here, jaan. I want to wake up here with you and not him.\"", "\"I chose this bed for him. I'm choosing it again, for you.\"" },
			hotel = { "\"Mr and Mrs. That's what I put on the form.\"", "\"Our honeymoon suite, hubby. We'll just skip the wedding.\"", "\"Carry me in, jaan. Over the threshold.\"", "\"Tonight I'm your wife. Tomorrow too, if you want.\"" },
			parents = { "\"My childhood bed, hubby. Very quietly.\"", "\"Mummy would faint. Papa would get the gun. Come here.\"", "\"I used to dream about my husband in this room. You're him.\"", "\"Shh, jaan. Married people have to be quiet sometimes.\"" },
		},
		date = {
			"\"Look at us, hubby. Like a proper married couple.\"",
			"\"My husband always knows where to take me.\"",
			"\"Do you know what I love? Ordering for both of us.\"",
			"\"When we're old, jaan, we'll still come here.\"",
			"\"Hold my hand, hubby. Let everyone see.\"",
		},
		date_at = {
			fine = { "\"Anniversary dinner, hubby? Every month, okay?\"", "\"Pretend we've been married ten years. Bored of me yet?\"", "\"My husband in a suit. I'm the luckiest woman in this room.\"", "\"Order the dessert to share, jaan. Married couples share.\"" },
			picnic = { "\"I packed paranthas. Like a proper wife.\"", "\"Lie down, hubby. Head in my lap.\"", "\"One day we'll bring the kids here.\"", "\"This is what Sundays should be, jaan.\"" },
			getaway = { "\"Our first holiday as husband and wife. Well. Nearly.\"", "\"Wake up, hubby. Your wife made chai.\"", "\"I could live here with you. Just us. Forever.\"", "\"Same room, same bed, same toothpaste. Married.\"" },
		},
		call = {
			"\"Hubby, when are you coming home? I'm cooking.\"",
			"\"Did you eat, jaan? I'll be angry if you didn't.\"",
			"\"I was at the jeweller's today. Just looking. At rings.\"",
			"\"My mother asked who I'm always texting. I said my husband. Then I laughed.\"",
			"\"Come over, hubby. I just want to fall asleep next to you.\"",
		},
	},
	trouble = {
		you = "trouble",
		night_raw = {
			"\"No condom, no rules, no regrets. That's the deal, trouble.\"",
			"\"We're terrible people. Come here.\"",
			"\"I shouldn't. You shouldn't. Take that off.\"",
			"\"Let's do the stupid thing, trouble.\"",
			"\"Tomorrow I'll be sensible. Tonight, nothing between us.\"",
		},
		night_safe = {
			"\"At least one of us is being responsible. It's not me.\"",
			"\"Bad idea, protected. Still a bad idea. My favourite one.\"",
			"\"Quick, before I come to my senses.\"",
			"\"You're the worst thing I do all week. Get over here.\"",
			"\"I came for one drink, trouble. Look at me now.\"",
		},
		at = {
			risky = { "\"Someone could walk in. Good.\"", "\"If my boss sees this, I'm blaming you, trouble.\"", "\"My heart's going so fast. Don't stop.\"", "\"This is the craziest thing I've ever done. Do it again.\"" },
			marital = { "\"In his bed. God, I'm awful. Come here.\"", "\"If he knew. If he only knew.\"", "\"Wrinkle his sheets, trouble.\"", "\"I'll change them after. Probably.\"" },
			parents = { "\"My parents are at a wedding in Jaipur. Their daughter is being very bad.\"", "\"Shh. The neighbours know my mother.\"", "\"I haven't snuck a boy in here since Class 12. Okay, never.\"", "\"Quick, trouble. Before the gate opens.\"" },
			hotel = { "\"A room for two hours, trouble. Make it count.\"", "\"Don't tell me your real name. Don't tell me anything.\"", "\"Nobody knows I'm here. That's the point.\"", "\"Room 304. Don't knock. Just come in.\"" },
		},
		date = {
			"\"This is so not a date. Pass the menu, trouble.\"",
			"\"If anyone asks, we're colleagues.\"",
			"\"I'm not falling for you. I'm just here for the food.\"",
			"\"Let's skip dessert. Let's skip everything.\"",
			"\"You're a bad influence. Order me another.\"",
		},
		date_at = {
			drive = { "\"Faster, trouble. I want to feel something.\"", "\"Let's not go back. Let's just keep driving.\"", "\"Pull over somewhere dark.\"", "\"Turn the music up. Louder. I don't want to think.\"" },
			movies = { "\"Back row. You know why.\"", "\"I haven't watched a minute of this film.\"", "\"Shh. Someone's looking.\"", "\"Best film ever. No idea what it was about.\"" },
			cheap = { "\"Two beers, one plate of momos, zero commitment.\"", "\"Wipe your mouth, trouble. No, come here, I'll do it.\"", "\"This is the most romantic dump in Delhi.\"", "\"Spicy food, bad decisions. Perfect night.\"" },
		},
		call = {
			"\"I'm bored. Come be a bad idea.\"",
			"\"Everyone's out till Friday. Just saying.\"",
			"\"Delete this message after you read it, trouble.\"",
			"\"I keep thinking about Tuesday. Stop making me think about Tuesday.\"",
			"\"Are you free? Don't answer. Just come.\"",
		},
	},
	baby = {
		you = "jaan",
		night_raw = {
			"\"Hold me, jaan. Nothing between us. I want to feel safe.\"",
			"\"Your baby wants you. All of you.\"",
			"\"Be gentle. Then don't be.\"",
			"\"I trust you. Completely. That's why.\"",
			"\"Tell me I'm your baby. Say it while you do.\"",
		},
		night_safe = {
			"\"Look after your baby tonight?\"",
			"\"I love how careful you are with me.\"",
			"\"Wrap me up, jaan. Like I'm precious.\"",
			"\"Stay till I fall asleep. Promise?\"",
			"\"Your baby's cold. Come warm her up.\"",
		},
		at = {
			mine = { "\"Your bed smells like you. I'm never leaving.\"", "\"Tuck me in, jaan. Then don't let me sleep.\"", "\"Your baby's taking the side by the wall. And you.\"", "\"Make me chai in the morning? And now, make me forget everything.\"" },
			house = { "\"Play house with me. You're the husband who spoils his wife.\"", "\"Feed me, jaan. Then take me to bed.\"", "\"I made dinner. Badly. Hold me anyway.\"", "\"In this house I'm your baby and you look after me.\"" },
			hotel = { "\"You booked this for me? Nobody's ever done this for me.\"", "\"Your baby feels like a queen tonight.\"", "\"Carry me to bed. I'm too happy to walk.\"", "\"Let's never check out.\"" },
		},
		date = {
			"\"Is this a date? It feels like a date. I'm so happy.\"",
			"\"Choose for me. I trust you.\"",
			"\"Hold my hand while we walk? I like feeling yours.\"",
			"\"You always know what I need. How?\"",
			"\"Your baby wants ice cream after this. Non-negotiable.\"",
		},
		date_at = {
			picnic = { "\"Put your head in my lap. No, mine in yours.\"", "\"You packed everything I like. You remembered.\"", "\"Let's stay till the stars come out.\"", "\"I feel so looked after with you.\"" },
			movies = { "\"Hold my hand in the scary bits. All the bits.\"", "\"Your baby's crying at the ending. Don't look.\"", "\"Share your popcorn. Share everything.\"", "\"Can I put my head on your shoulder?\"" },
			fine = { "\"I've never been anywhere this nice. With anyone this nice.\"", "\"Which fork, jaan? Help your baby.\"", "\"I feel so grown up and so small at the same time.\"", "\"Thank you for bringing me here. I mean it.\"" },
		},
		call = {
			"\"Can you call me tonight? I sleep better after your voice.\"",
			"\"Your baby had a horrible day. Tell me it'll be okay.\"",
			"\"I miss you. Is that silly? It's been one day.\"",
			"\"Will you come over? I just want to be held.\"",
			"\"Good night, jaan. Dream of your baby.\"",
		},
	},
	boss = {
		you = "partner",
		night_raw = {
			"\"I decide tonight. And I've decided: nothing between us.\"",
			"\"Boss lady doesn't negotiate. Come here.\"",
			"\"Close the laptop. That's an order.\"",
			"\"You've been very competitive all evening. Let's see who wins this.\"",
			"\"I want it like this. Don't argue with me.\"",
		},
		night_safe = {
			"\"Protection is just good risk management.\"",
			"\"Nine to five I'm in charge. After that, we'll see.\"",
			"\"Bring your A-game, partner.\"",
			"\"I've had a terrible board meeting. Make it worth my while.\"",
			"\"I booked you into my calendar. Don't be late.\"",
		},
		at = {
			hers = { "\"My flat, my rules. Rule one: take that off.\"", "\"I'm running this one. Sit.\"", "\"I sent my driver home. You're staying.\"", "\"You'll get breakfast if you earn it.\"" },
			risky = { "\"My office, after hours. I've wanted this for months.\"", "\"Lock the door. I have the only other key.\"", "\"If HR finds out, I am HR.\"", "\"On the desk. Move the files.\"" },
			hotel = { "\"I expensed the suite. Don't ask how.\"", "\"Business trip, partner. Very important business.\"", "\"Do Not Disturb. For the whole weekend.\"", "\"I chaired three meetings today. Now I'm chairing this.\"" },
		},
		date = {
			"\"I picked the place. I always pick the place.\"",
			"\"Tell me your five-year plan. Then I'll tell you mine. Mine's better.\"",
			"\"I like a man who doesn't flinch when I order the wine.\"",
			"\"No phones. Except mine. I'm expecting a call from Singapore.\"",
			"\"You're the only person who argues with me. Keep doing that.\"",
		},
		date_at = {
			fine = { "\"I know the owner. We're getting the good table.\"", "\"Order the tasting menu. We're celebrating. I closed the deal.\"", "\"You look like money tonight. I approve.\"", "\"I'm paying. Don't fight me on this. You'll lose.\"" },
			getaway = { "\"I cleared my calendar for two days. Do you know what that costs?\"", "\"No emails. I mean it. Mostly.\"", "\"First one to check their phone buys dinner.\"", "\"I planned every minute. Some minutes are classified.\"" },
			drive = { "\"I'm driving. You navigate. Badly, probably.\"", "\"Let's go somewhere nobody knows my name.\"", "\"Faster. I like speed. In everything.\"", "\"This is the first time I've switched off in a year.\"" },
		},
		call = {
			"\"I have four minutes between calls. Talk dirty or talk fast.\"",
			"\"Dinner at nine. I've already booked it.\"",
			"\"I'm in Mumbai till Thursday. Be good. Or don't, and tell me.\"",
			"\"I need someone who's not scared of me tonight. You free?\"",
			"\"Partner. Status update. Do you miss me?\"",
		},
	},
	jaan = {
		you = "jaan",
		night_raw = {
			"\"Nothing between us, jaan. Not tonight. Not anymore.\"",
			"\"Come here. Just you and me. Nothing else.\"",
			"\"I've never wanted anyone like this.\"",
			"\"Stay inside this moment with me.\"",
			"\"Don't be careful with me, jaan. Be close.\"",
		},
		night_safe = {
			"\"Come here, jaan. I've been waiting all day.\"",
			"\"Slowly. I want to remember this.\"",
			"\"You and me, and the rest of the world can wait.\"",
			"\"Kiss me first. A long one.\"",
			"\"I feel at home with you. Is that strange?\"",
		},
		at = {
			mine = { "\"Your place feels like mine now.\"", "\"I brought my toothbrush. Is that okay?\"", "\"I love falling asleep here.\"", "\"Your sheets, your smell, you. Perfect.\"" },
			hotel = { "\"Just us, jaan. A whole night.\"", "\"I wish we could stay here forever.\"", "\"Look at the city. Now look at me.\"", "\"I've never felt this free.\"" },
			house = { "\"This is what I want, jaan. This. Every night.\"", "\"Cook with me, then come to bed.\"", "\"Our little home, even if it's pretend.\"", "\"Stay. Don't go home. This is home.\"" },
		},
		date = {
			"\"I don't care where we go, jaan. I just like being with you.\"",
			"\"Tell me something nobody knows about you.\"",
			"\"You look happy. I like you happy.\"",
			"\"I keep smiling and people are staring. Your fault.\"",
			"\"Let's walk after this. I don't want tonight to end.\"",
		},
		date_at = {
			getaway = { "\"I could get used to waking up next to you.\"", "\"No plans today, jaan. Just us.\"", "\"Let's come back here every year.\"", "\"This is the happiest I've been in a long time.\"" },
			drive = { "\"Hold my hand while you drive. Carefully.\"", "\"Play our song. Yes, we have a song now.\"", "\"Let's get lost, jaan.\"", "\"Wake me when we're somewhere beautiful.\"" },
			picnic = { "\"Lie down with me. Look at the sky.\"", "\"I could stay here all day with you.\"", "\"You remembered I like mango. You remember everything.\"", "\"This is my favourite place now.\"" },
		},
		call = {
			"\"I just wanted to hear your voice, jaan.\"",
			"\"Come over? I'll make chai.\"",
			"\"I told my best friend about you. She's jealous.\"",
			"\"Missing you. That's all. That's the message.\"",
			"\"Good morning, jaan. I hope your day is half as good as you.\"",
		},
	},
}

-- the dynamic between you: what you call her first, then how she sees you
M.BY_NAME = { mummy = "mommy", princess = "princess", wifey = "wifey", trouble = "trouble", ["my little baby"] = "baby", ["boss lady"] = "boss", jaan = "jaan", babe = "jaan" }
M.BY_TITLE = {
	indulge = "mommy", toy = "mommy", daddy = "princess", hubby = "wifey", rehearse = "wifey",
	detour = "trouble", mistake = "trouble", first = "baby", harbour = "baby", equal = "boss",
	person = "jaan", spring = "jaan", confidant = "jaan", audition = "jaan", weakness = "trouble", plusone = "jaan",
}

return M
