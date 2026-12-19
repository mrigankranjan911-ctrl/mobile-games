-- The story bank (1.0 slice 2, design section 17). 10 stories for each tone in each of her three known quadrants.
--   open   : she is this, and proud of it
--   blind  : the people who got through to her, and how. She tells them as if they're about something else.
--            The tone they used on her is her trigger.
--   hidden : who she is underneath. Only once she trusts you.
-- { text, a = minimum age, ind = Indian-only }
-- {elder} {friend} {sib} are filled per woman.
local M = {}

M.open = {
	warm = {
		{ "I keep a drawer of birthday cards. Not mine. Everyone else's. I write them in March for the whole year so nobody gets forgotten. My friends call me the HR department of the group. I'll take it." },
		{ "When our building's guard had his surgery, I got the whole society to send his family dinner for two weeks. People made it into a big thing. It wasn't. It's just what you do." },
		{ "I cry at ads. The insurance ones, with the old couples. I don't hide it. If something's sweet, I'm going to feel it, in public, with mascara running." },
		{ "{sib} calls me before every big decision. Not for advice. Just to hear someone say it'll be fine. I've been that person for everyone since I was twelve." },
		{ "I adopted a street dog on my way to an exam. Missed the first twenty minutes. Still passed. The dog's name is Topper." },
		{ "At my first job I knew everyone's chai order by the end of week one. My manager said that was my real skill. I think he meant it as a joke. I took it as a compliment.", a = 22 },
		{ "{elder} taught me that you feed people before you ask them anything. I still do it. If you ever come over, you're eating first. No arguments." },
		{ "I'm the friend who sits with you at the hospital at 3 a.m. Every group has one. In mine, it's me, with a flask and a phone charger." },
		{ "I still have the first letter I wrote my mother from summer camp. It's mostly about missing her dal. I'm not embarrassed. I was right about the dal." },
		{ "When {friend} broke up with her boyfriend, I moved into her flat for a week with a suitcase full of snacks. She says I saved her. I just didn't want her alone." },
	},
	witty = {
		{ "I got sent out of class in ninth grade for doing an impression of the principal. He was standing right behind me. He laughed first. That's when I knew funny was a weapon." },
		{ "Our family WhatsApp group has a rule now: no forwards before 9 a.m. I made the rule. I enforce it with memes." },
		{ "I gave the speech at {friend}'s wedding. Four minutes, eleven laughs, one aunty who will never forgive me. Best night of my life." },
		{ "I can't take a compliment without making a joke about it. Try it. Go on. See? I'm already thinking of one." },
		{ "At my last job I renamed every meeting in the shared calendar after a movie. 'Quarterly review' became 'Mission Impossible.' Nobody noticed for a month.", a = 22 },
		{ "I wrote the yearbook captions for my whole class. Half of them still quote theirs. Mine said 'most likely to be quoted.' I wrote that one too." },
		{ "I make up stories about strangers on the metro. The man with the suitcase is a spy. The couple arguing are rival chefs. It turns the commute into a show." },
		{ "When I'm nervous I get funnier. Exam halls, interviews, first dates. Consider yourself warned." },
		{ "My dad and I have had the same running joke for fifteen years. It's about a pigeon. I won't explain it. It's perfect." },
		{ "I lost a debate final once and the judge said I was 'too clever by half.' I had it printed on a T-shirt. I wore it to the next final. Won." },
	},
	flirty = {
		{ "I flirt with everyone. The barista, the auto driver, my friend's grandmother. It's not a strategy. It's just how I say hello." },
		{ "In college I had a rule: if someone stared at me in the library, I'd send them a note. Most of them ran. One of them is still a friend." },
		{ "I wear red lipstick to job interviews. If they can't handle that, they can't handle me.", a = 21 },
		{ "I've never once waited for a guy to message first. Life's too short and men are too slow." },
		{ "My friends send me to the bar to get the drinks. Somehow they come back cheaper. I won't tell you how." },
		{ "I like it when someone makes me blush. It almost never happens. Take that as a challenge if you want." },
		{ "I wrote my number on a man's boarding pass once, on a flight to Goa. He called before we landed." },
		{ "{friend} says I flirt the way other people breathe. She's not wrong. It's a skill. I practised." },
		{ "I dress up even when I'm staying in. My sofa deserves a show." },
		{ "The best part of any party is the first look across the room. Everything after that is paperwork." },
	},
	curious = {
		{ "I have a list of three hundred questions I want answered before I die. I add one a week. 'Why do pigeons bob their heads?' got solved last month. It's for balance. Wild, right?" },
		{ "I read Wikipedia the way other people scroll Instagram. Last night I fell into the history of salt. Three hours. No regrets." },
		{ "When I travel I skip the monuments. I go to the market and ask people what they're cooking tonight. That's where the real city is." },
		{ "I took our radio apart when I was eight to find where the voices lived. Couldn't put it back. My dad still brings it up at weddings." },
		{ "I do one new course every year. Pottery, Urdu, coding, wine. I'm not good at any of them. I'm very good at starting." },
		{ "I ask a lot of questions on dates. People think it's an interview. It isn't. I'm just properly nosy." },
		{ "A stranger once told me the apples in one tiny Himachal village taste different. I took two buses to check. They do." },
		{ "I keep a notebook of overheard sentences. My favourite is 'Bhaiya, the goat is not for sale.' I think about that goat a lot.", ind = true },
		{ "Ask me about octopuses. Three hearts, blue blood, and they taste with their arms. I could go on. I will, if you let me." },
		{ "{elder} told me curiosity killed the cat. I told her satisfaction brought it back. I was six. She still tells everyone." },
	},
	direct = {
		{ "In my first week at work I told my boss his plan wouldn't work. He was annoyed for a month. Then he promoted me.", a = 22 },
		{ "If I don't like something, you'll know. If I like something, you'll know faster. I don't do hints." },
		{ "I broke up with someone over the phone once because I didn't want to waste his evening. He said it was the kindest breakup he'd ever had." },
		{ "I sent a lehenga back to the designer because the stitching was crooked. Everyone said don't make a fuss. I made the fuss. I got a new lehenga.", ind = true },
		{ "At family dinners I'm the one who says what everyone's thinking. The aunties fear me. The cousins love me." },
		{ "I don't play games on dating apps. If I matched with you, I'm interested. If I'm not, I unmatch. Simple." },
		{ "When I was fifteen I wrote to the municipal office about the broken streetlight on our road. Every week, for four months. It got fixed." },
		{ "{friend} asked me if her boyfriend was good for her. I said no. We didn't speak for two weeks. Then she dumped him and bought me dinner." },
		{ "I negotiate everything. Rent, salary, mangoes. Tell me the price of anything and I'll tell you what it should be." },
		{ "I'd rather hear a hard truth today than a nice lie for a year. I've always been like that." },
	},
}

M.blind = {
	warm = {
		{ "Worst exam of my life, a teacher found me crying in the corridor. She didn't say anything wise. She just handed me her tiffin and sat there till I'd finished it. I failed that exam anyway. Funny what you remember." },
		{ "When I had dengue, the only thing I remember is {elder} pressing a cold cloth on my forehead and humming. Not the fever. Just that. Weird. I'm not even a sentimental person." },
		{ "My first flatmate used to leave a note on the fridge when she left early. 'Eat something.' That's all. I kept every single note. I don't know why I'm telling you that." },
		{ "A guy in college noticed I was cold once and put his jacket on me without saying anything. I don't remember his surname. I remember the jacket." },
		{ "On a terrible day at my first job, my manager said 'take your time, you're doing fine.' I went to the washroom and cried. Not because it was bad. I still don't know why.", a = 22 },
		{ "When I moved, the aunty next door sent paranthas over every Sunday for a month. I told everyone it was annoying. I miss it.", ind = true },
		{ "People say I'm tough. I'm not into soft stuff. But {friend} remembered my dog's birthday once and I had to pretend something was in my eye." },
		{ "My dad never said much. When I was sick he'd peel oranges and leave them by my bed. That's probably the most loved I've ever felt. Anyway. How was your day?" },
		{ "A stranger on a night train told me 'you look tired, sleep, I'll wake you at your stop.' He did. I think about that more than I should." },
		{ "I hate it when people fuss over me. Except once a nurse held my hand during a blood test and I nearly proposed to her." },
	},
	witty = {
		{ "At my grandfather's funeral lunch, my cousin did his impression. Everyone was shocked, then everyone laughed. It's the only part of that week I can stand to remember." },
		{ "I failed my driving test and the examiner said 'congratulations, the cone survived.' I was furious. I've told that story a hundred times since." },
		{ "My longest relationship started because he made fun of my handwriting. I was offended for an hour. We lasted two years." },
		{ "After my surgery, {friend} visited wearing a fake moustache and kept it on the whole time. I tore a stitch laughing. I'm still angry. A bit." },
		{ "I'm a serious person, really. But my favourite teacher taught chemistry like a soap opera. I got 94. I hate chemistry." },
		{ "In the middle of the worst fight I've had with my mother, {sib} walked in wearing her dupatta as a cape. We both cracked up. We never finished that fight." },
		{ "I handed in my resignation and my boss replied with a single meme. I stayed another year.", a = 22 },
		{ "My flight got cancelled at 2 a.m. and a stranger narrated the whole airport like cricket commentary. I don't remember which city it was. I remember him." },
		{ "Most people aren't funny, honestly. But my dad reads the newspaper in a newsreader voice and I lose it every single time." },
		{ "The first date I actually enjoyed, he knocked water all over himself and said 'I'm usually this smooth.' No idea why that's the one that stuck." },
	},
	flirty = {
		{ "At my cousin's wedding a man kept asking me to dance and I kept saying no. The fourth time I said yes just to shut him up. Danced till three. Very annoying man." },
		{ "Someone told me once that I look dangerous when I'm concentrating. I said that's a weird thing to say to a person. Thought about it for a week. Still weird." },
		{ "In college somebody left a single rose on my scooty every Friday for a month. Never found out who. I acted irritated. I kept every rose." },
		{ "A colleague winked at me in the middle of a board presentation. I lost my place on the slide. I was so angry. I mean, I was angry.", a = 23 },
		{ "My friends say I'm not the flirty type, and I'm not. But when the waiter called me trouble last week I tipped him double. For the service." },
		{ "A stranger at a party said my laugh was the best thing in the room. Ridiculous thing to say. I laughed a lot more after that. Not because of him." },
		{ "I hate cheesy lines. A man once said 'I'd like to be the reason you check your phone.' I blocked him. Unblocked him. Blocked him again." },
		{ "My ex used to call me 'madam' in this exaggerated voice whenever I got bossy. It drove me crazy. I've been bossy with every man since. None of them did it." },
		{ "At a party a man told me to stop being so serious and dance. I said I don't dance. Then I did. Okay. Fine. A lot." },
		{ "I don't keep compliments. The only one I ever kept was a man in a lift who looked at me and said 'you're going to have a great day.' I did. Coincidence." },
	},
	curious = {
		{ "A professor stopped me after class once and asked what I actually thought. Not the textbook. Me. Nobody had ever asked me that. I changed my whole subject because of her." },
		{ "On a long train journey an old man asked me about my life for six hours. He kept saying 'and then?' I told him things I haven't told my best friend. Strange, right?" },
		{ "My dad never asked about my day. My uncle always did. Small question. I spent every summer holiday at my uncle's." },
		{ "A taxi driver in Mumbai once asked why I looked so far away. I talked all the way to my stop. I don't even do that with friends, by the way." },
		{ "{friend} is the only person who remembers what I said three weeks ago and asks how it went. I didn't realise how rare that was until I said it just now." },
		{ "On our first date my ex asked me twenty questions about my hobbies. I thought it was an interview. We were together three years." },
		{ "I had a boss who asked why I'd chosen this field and then actually waited for the answer. I worked harder for her than for anyone, before or since.", a = 22 },
		{ "{elder} asked me about my dreams every morning. The sleeping kind. She remembered them better than I did. I still wake up wanting to tell someone." },
		{ "I'm usually the one asking the questions. Once, at a wedding, a stranger turned it around on me and just kept going. I left feeling seen. Never got his name." },
		{ "People think I like talking about myself. I don't. I just remember every single person who asked a second question." },
	},
	direct = {
		{ "My coach once told me I was the most talented and the laziest girl on the team. In front of everyone. I hated her. Trained every morning for a year to prove her wrong. She was right, by the way." },
		{ "A boy in college just said it: 'I like you. Do you want to go out or not?' I said I'd think about it. Said yes in the same minute. Very unromantic." },
		{ "{elder} never sugar-coated anything. 'That dress is wrong. Change it.' She was the only adult I trusted completely." },
		{ "The best feedback I've ever had was two words from a senior: 'You're hiding.' I was furious for a week. Then I stopped hiding.", a = 22 },
		{ "I can't stand men who hint. The last decent date I had, he just said 'I'd like to see you again. Saturday?' I said yes before he finished. Doesn't mean anything." },
		{ "When I was dithering about dropping my course, {friend} said 'you're bored, quit.' Nobody else would say it. I quit the next week. Best decision I've made." },
		{ "My dad doesn't do speeches. When I asked if I should move cities, he said 'Go. Call on Sundays.' I've never felt more supported. I didn't realise that until now." },
		{ "A doctor once told me exactly what was wrong. No softening, no 'don't worry.' Weirdly, it was the calmest I'd felt in months." },
		{ "One teacher wrote 'Lazy. You can do better.' on my essay. Everyone else wrote 'good effort.' I kept his. I threw the rest away." },
		{ "People think I need gentle handling. I always notice who doesn't bother. Not that it means anything." },
	},
}

M.hidden = {
	warm = {
		{ "Don't tell anyone. I send money to my old school's watchman every month. His daughter's in college now. Nobody knows, and I'd like to keep it that way." },
		{ "I act like I don't care about anyone. I have a list on my phone of everyone's favourite things. Just in case. Please never bring this up." },
		{ "I spend Sunday mornings at an old-age home. I tell everyone I'm at the gym. I don't want it to become a thing." },
		{ "When my ex's mother got sick, I still went to see her, after the breakup. Never told him. I just wanted her to have someone." },
		{ "I knit. Badly. I make scarves for my whole family and pretend I bought them. My dad wears his every winter. He has no idea." },
		{ "Everyone thinks I'm not the soft one. I've written a letter to each of my friends, to open if anything ever happens to me. That's a lot. I know." },
		{ "I cried when my plant died. Properly cried. Told my flatmate it was allergies. It was a money plant. Its name was Raju." },
		{ "I want someone to come home to. That's all. All the attitude is so nobody can tell how much I want that." },
		{ "I save every voice note my mother sends me. Hundreds of them. I would never tell her that." },
		{ "The truth is I look after everyone because for a long time nobody looked after me. I don't talk about that. I'm talking about it now." },
	},
	witty = {
		{ "I've been writing stand-up for three years. Never performed it. It's in a notebook under my bed. Forty minutes. You're the first person I've told." },
		{ "I run an anonymous meme page. Sixty thousand followers. My friends forward me my own posts and I say 'haha nice.'" },
		{ "Everyone thinks I'm the serious one. At home I do voices for my cat. He has a whole backstory. He's a disgraced cricketer." },
		{ "I write ridiculous poems about my colleagues. One of them rhymes 'quarterly target' with 'my soul has departed.' Nobody will ever see them.", a = 22 },
		{ "People think I'm quiet. I just save the jokes for people I trust. You're getting the first one. Actually, no. Next time." },
		{ "I wrote a parody of {sib}'s wedding vows. Fifteen pages, bound. Nobody's seen it. Nobody ever will." },
		{ "I narrate my life in my head like a nature documentary. 'Here we see the female, avoiding her inbox.' It's the only reason I'm sane." },
		{ "I have a whole bit about my family. My mother would disown me. It's my best five minutes." },
		{ "I pretend I don't get jokes so people have to explain them. It's the funniest thing in the world to me." },
		{ "I'm funny. Really funny. I learned early that a funny girl gets called 'too much,' so I keep it for people who've earned it." },
	},
	flirty = {
		{ "Everyone's always called me the good girl. I keep a whole other wardrobe at a friend's place, for nights my family doesn't hear about." },
		{ "I write the boldest messages and delete them before I send. Every time. You have no idea what I almost sent you last week." },
		{ "I took a dance class across the city so nobody I knew would see me. Salsa. Two years. I'm very good." },
		{ "People think I'm reserved. I just don't think most people have earned the other side." },
		{ "There's a version of me that's very, very playful. She comes out with the right person. She hasn't been out in a while." },
		{ "In college I was the one who planned all the dares. Nobody remembers that now. I've been very proper since." },
		{ "I read romance novels on my Kindle so nobody sees the covers. Hundreds of them. Don't you dare laugh." },
		{ "Alone in my car I sing like I'm in a music video. Hair, hands, everything. If you ever see that, you're stuck with me." },
		{ "I've daydreamed whole lives with a man I've never said a word to. That's the most daring thing about me, and nobody knows." },
		{ "I like being chased. I'd never say that out loud. I'm saying it to you because apparently I've decided to trust you." },
	},
	curious = {
		{ "I'm applying for a master's abroad. Secretly. Nobody at home knows. If I don't get in, nobody ever has to." },
		{ "I've been teaching myself astronomy at 2 a.m. for a year. I know every star you can see over this city. Which is about four. Still the best part of my day." },
		{ "I wanted to be a scientist. I let it go because it wasn't practical. I still read research papers at night the way other people read gossip." },
		{ "There's a list of places I need to see before I settle anywhere. Iceland, Patagonia, a monastery in Ladakh. I've never said it out loud." },
		{ "I'm learning Japanese on an app. Four-hundred-day streak. I tell people I'm doing my emails." },
		{ "I have a notebook with ninety-three business ideas. One of them is good. I just need the nerve." },
		{ "I want to know what I'd be like if nobody was watching. I've never had that. I'd like to find out." },
		{ "Sometimes I take the car out alone with no plan, just to see where the roads go. My family thinks I'm at the gym." },
		{ "I wanted to study philosophy. My family asked what I'd do with it. I still don't have an answer. I still want to study it." },
		{ "Ask me what I'd do with a year off and I'll talk for an hour. I never say it, because then I'd have to do it." },
	},
	direct = {
		{ "I'm the nice one, right? Last year I wrote my boss exactly what I thought of him. Deleted it. Then sent it. I still have the job. He doesn't.", a = 22 },
		{ "Everyone thinks I'm easy-going. I've ended friendships with one message when someone crossed a line. No second chances. I don't advertise it." },
		{ "I let people think I go with the flow. I don't. I decide, and then I let them think it was their idea." },
		{ "I know exactly what I want from my life, with dates. I just don't say it, because people find it intimidating on a woman." },
		{ "My mother thinks I'll go the arranged way. I've already told the aunty who keeps sending profiles to stop. Very clearly. My mother doesn't know.", ind = true },
		{ "I smile a lot. It's armour. Underneath I'm keeping score, and I'm very accurate." },
		{ "I once walked out of a dinner because the man was rude to the waiter. Didn't say a word. Just left. He still texts asking what he did." },
		{ "I'm sweet until I'm not. There's a line. Very few people find it. The ones who do don't come back." },
		{ "I want a man who can handle me saying exactly what I think. I've never met one, so I keep it to myself." },
		{ "I'm not soft. I just pick my battles. When I pick one, I win." },
	},
}

-- who she means, by her background
local FOREIGN = { English = true, French = true, Italian = true, German = true, American = true, British = true, Swedish = true, Colombian = true, Mexican = true, Brazilian = true, Argentinian = true, Peruvian = true }
local ELDER = { "my nani", "my dadi", "my bua", "my mausi", "my nana" }
local FRIENDS = { "Ruchi", "Tara", "Neelam", "Mansi", "Pia", "Sana", "Kriti", "Ayesha", "Gauri", "Rhea" }
local F_FRIENDS = { "Lucy", "Clara", "Sofia", "Anna", "Hannah" }
local SIB = { "my brother", "my sister", "my cousin", "my little brother", "my older sister" }

local function hash(s)
	local h = 11
	for i = 1, #s do h = (h * 37 + s:byte(i)) % 999983 end
	return h
end
function M.foreign(w) return FOREIGN[w.from or ""] == true end
function M.fill(w, text)
	local hv = hash(w.id)
	local f = M.foreign(w)
	local elder = f and "my grandmother" or ELDER[hv % #ELDER + 1]
	local friend = f and F_FRIENDS[hv % #F_FRIENDS + 1] or FRIENDS[hv % #FRIENDS + 1]
	local sib = SIB[math.floor(hv / 7) % #SIB + 1]
	text = text:gsub("{elder}", elder):gsub("{friend}", friend):gsub("{sib}", sib)
	-- a sentence that opens with {elder} or {sib} needs a capital
	text = text:gsub("^my ", "My "):gsub("([%.%?!] )my ", "%1My ")
	return text
end
-- her own order through a set: same woman, same order; different women, different orders
function M.order(w, quad, tone, age)
	local list = M[quad][tone]
	local hv = hash(w.id .. quad .. tone)
	local idx = {}
	for i, st in ipairs(list) do
		if (not st.a or age >= st.a) and not (st.ind and M.foreign(w)) then table.insert(idx, i) end
	end
	for i = #idx, 2, -1 do
		hv = (hv * 1103 + 12345) % 999983
		local j = hv % i + 1
		idx[i], idx[j] = idx[j], idx[i]
	end
	return idx
end
-- how many of each she'll ever tell
M.MAX = { open = 3, blind = 4, hidden = 3 }

return M
