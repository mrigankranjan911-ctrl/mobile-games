-- The profile prompt bank (claude/dating-game-prompt-bank.md): 25 prompts x 6 answers, each tagged
-- with the traits it signals. Tags: SWEET SHY BOLD SEDUCTIVE WITTY DRIVEN HOMELY WILD NERDY
local M = {}

M.LOOKING = { "Something casual", "Long-term", "Marriage", "Friends first", "Friends with benefits", "Not sure yet", "Something discreet" }
M.LOOK_KEY = { casual = 1, long = 2, marriage = 3, friends = 4, fwb = 5, unsure = 6, discreet = 7 }

M.list = {
	{ q = "My love language is…", a = {
		{ "Dal chawal, made by you, eaten on the floor.", "SWEET", "HOMELY" },
		{ "Sending you reels at 2am and expecting a full review by breakfast.", "WITTY" },
		{ "Holding eye contact a little too long.", "SEDUCTIVE" },
		{ "Remembering your chai order without asking.", "SWEET", "SHY" },
		{ "Telling you exactly what I want. Saves us both time.", "BOLD" },
		{ "Spreadsheets. I will build you a budget and it will be beautiful.", "DRIVEN", "WITTY" } } },
	{ q = "A perfect Sunday looks like…", a = {
		{ "Lodhi Garden, a thick book, phone on silent.", "SHY", "NERDY" },
		{ "Brunch that turns into dinner that turns into \"wait, where are we?\"", "WILD" },
		{ "Mom's rajma, a nap, and a long call with my nani.", "HOMELY", "SWEET" },
		{ "Sleeping in. Not alone, ideally.", "SEDUCTIVE", "BOLD" },
		{ "6am run, inbox zero, week planned. Then brunch.", "DRIVEN" },
		{ "Losing at Ludo King to my cousins and pretending I let them win.", "WITTY", "HOMELY" } } },
	{ q = "The way to win me over is…", a = {
		{ "Feed me. Then feed me again.", "WITTY" },
		{ "Be kind to waiters. I'm watching.", "SWEET" },
		{ "Text first. I never will, even if I'm dying to.", "SHY" },
		{ "Don't try too hard. Confidence is quieter than you think.", "SEDUCTIVE" },
		{ "Have a plan for your life and a better one for Saturday.", "DRIVEN" },
		{ "Out-dance me at a sangeet. Nobody has yet.", "WILD", "BOLD" } } },
	{ q = "I'm weirdly attracted to…", a = {
		{ "Men who roll up their sleeves before they cook.", "SEDUCTIVE" },
		{ "Handwriting. Write me a note and I'm done for.", "SWEET", "SHY" },
		{ "Someone who can explain inflation without sounding like LinkedIn.", "NERDY", "WITTY" },
		{ "Scars with good stories behind them.", "WILD", "BOLD" },
		{ "A man who calls his mother every day.", "HOMELY" },
		{ "Ambition. Show me your five-year plan.", "DRIVEN" } } },
	{ q = "Green flags I look for…", a = {
		{ "You can apologise without a \"but\".", "SWEET" },
		{ "Your bookshelf has more than Atomic Habits on it.", "NERDY", "WITTY" },
		{ "You're comfortable in silence.", "SHY" },
		{ "You can handle a woman who says what she means.", "BOLD" },
		{ "You eat with your hands and aren't embarrassed about it.", "HOMELY" },
		{ "You'd say yes to a 3am drive to the mountains.", "WILD" } } },
	{ q = "My most irrational fear…", a = {
		{ "Lizards. I will leave the house. Permanently.", "WITTY" },
		{ "Being boring at 40.", "WILD", "DRIVEN" },
		{ "Phone calls from unknown numbers. Also known numbers.", "SHY" },
		{ "Running out of chai at a party at my place.", "HOMELY" },
		{ "Settling.", "BOLD", "DRIVEN" },
		{ "That you'll find out how good I am at this and get scared.", "SEDUCTIVE" } } },
	{ q = "Two truths and a lie…", a = {
		{ "I've been to 14 countries, I speak four languages, I can cook Maggi.", "WILD" },
		{ "I topped my boards, I cried at a Shah Rukh film last week, I'm very chill.", "NERDY", "SWEET" },
		{ "I've skinny-dipped in Goa, I've never had a second date, I'm a good girl.", "SEDUCTIVE", "BOLD" },
		{ "I run a team of 40, I've never missed a deadline, I sleep 8 hours.", "DRIVEN", "WITTY" },
		{ "I make the best aloo parathas in Delhi, I've never been to a club, I love clubbing.", "HOMELY" },
		{ "I've never sent a first text, I've never been kissed in public, I'm shy.", "SHY" } } },
	{ q = "I'll fall for you if…", a = {
		{ "You remember the small things.", "SWEET" },
		{ "You can keep up.", "BOLD", "WILD" },
		{ "You make the first move. And the second.", "SHY" },
		{ "You read the book I recommend. All of it.", "NERDY" },
		{ "You don't flinch at my calendar.", "DRIVEN" },
		{ "My dadi approves. Non-negotiable.", "HOMELY" } } },
	{ q = "Typical Friday night…", a = {
		{ "Closing my laptop at 11 and calling it a half day.", "DRIVEN" },
		{ "Somewhere in Hauz Khas, phone at 3%.", "WILD" },
		{ "Face mask, Netflix, Maggi. Perfection.", "SHY", "SWEET" },
		{ "Cooking for friends who never help with the dishes.", "HOMELY", "SWEET" },
		{ "Depends who's asking.", "SEDUCTIVE" },
		{ "Arguing about cricket with strangers online.", "BOLD", "WITTY" } } },
	{ q = "My simple pleasures…", a = {
		{ "The first sip of cutting chai.", "SWEET" },
		{ "Rain on a tin roof and a pakora that burns my tongue.", "HOMELY" },
		{ "A new notebook. Unopened.", "NERDY", "SHY" },
		{ "Wearing your shirt the next morning.", "SEDUCTIVE" },
		{ "Beating the GPS arrival time by ten minutes.", "WITTY" },
		{ "Saying yes before I can think about it.", "WILD", "BOLD" } } },
	{ q = "I'm looking for someone who…", a = {
		{ "Wants the whole thing: wedding, kids, Sunday lunches with both families.", "HOMELY" },
		{ "Doesn't need looking after.", "BOLD", "DRIVEN" },
		{ "Will sit with me through a bad day without trying to fix it.", "SWEET", "SHY" },
		{ "Can match my energy. Fair warning, it's a lot.", "WILD" },
		{ "Knows what he's doing.", "SEDUCTIVE" },
		{ "Can debate me and lose gracefully.", "NERDY", "WITTY" } } },
	{ q = "Don't hate me if I…", a = {
		{ "Reply three days later. It's not you, it's my inbox.", "DRIVEN" },
		{ "Order for both of us. I know the menu better.", "BOLD" },
		{ "Steal your fries. All of them.", "WITTY" },
		{ "Go quiet in person. I promise I warm up.", "SHY" },
		{ "Plan a Spiti trip on a Tuesday night.", "WILD" },
		{ "Look at you like that.", "SEDUCTIVE" } } },
	{ q = "My mother would describe me as…", a = {
		{ "\"Settle down, beta.\" She's been saying it since I was 22.", "WILD", "WITTY" },
		{ "Her best friend. We talk four times a day.", "HOMELY", "SWEET" },
		{ "\"Too stubborn for her own good.\" Correct.", "BOLD" },
		{ "\"Works too hard.\" Also correct.", "DRIVEN" },
		{ "Quiet, until you find a topic I love.", "SHY", "NERDY" },
		{ "An angel. Mothers don't know everything.", "SEDUCTIVE", "WITTY" } } },
	{ q = "First date idea…", a = {
		{ "Chole bhature at a place with no seating.", "HOMELY", "WITTY" },
		{ "A bookstore. We pick a book for each other.", "NERDY", "SWEET" },
		{ "Somewhere quiet where we can actually talk.", "SHY" },
		{ "Drinks. Then we'll see.", "SEDUCTIVE" },
		{ "Go-karting. I will win.", "BOLD" },
		{ "Coffee, 45 minutes, between meetings. Make it count.", "DRIVEN" } } },
	{ q = "The key to a good relationship…", a = {
		{ "A shared calendar. I'm serious.", "DRIVEN" },
		{ "Never going to bed angry. Or hungry.", "SWEET", "HOMELY" },
		{ "Keeping a little mystery.", "SEDUCTIVE" },
		{ "Honesty, even when it stings.", "BOLD" },
		{ "Space. Lots of it.", "WILD" },
		{ "Laughing at the same bad jokes.", "WITTY" } } },
	{ q = "I geek out on…", a = {
		{ "Old Hindi film songs. Test me.", "NERDY", "HOMELY" },
		{ "Astrophysics podcasts on my commute.", "NERDY" },
		{ "Perfume. I can tell what you're wearing from across the room.", "SEDUCTIVE" },
		{ "Pitch decks. I've made 200.", "DRIVEN" },
		{ "Planning trips I can't afford.", "WILD" },
		{ "Baking. My banana bread has fans.", "SWEET", "HOMELY" } } },
	{ q = "Biggest risk I've taken…", a = {
		{ "Quitting a bank job to start a bakery.", "BOLD", "DRIVEN" },
		{ "Moving cities alone at 22.", "WILD", "BOLD" },
		{ "Talking to a stranger on a train. It went well.", "SHY" },
		{ "Telling my parents I won't marry the boy they picked.", "BOLD" },
		{ "Texting my crush first. Once. Never again.", "SHY", "WITTY" },
		{ "Swiping right on you. Let's see.", "SEDUCTIVE", "WITTY" } } },
	{ q = "My toxic trait is…", a = {
		{ "I think any problem can be fixed with a to-do list.", "DRIVEN" },
		{ "I go quiet instead of saying what's wrong.", "SHY" },
		{ "I fall too fast.", "SWEET" },
		{ "I get bored easily. Keep me interested.", "SEDUCTIVE", "WILD" },
		{ "I'll win the argument even when I'm wrong.", "BOLD" },
		{ "I correct grammar in text messages.", "NERDY" } } },
	{ q = "Unpopular opinion…", a = {
		{ "Arranged marriages work more often than people admit.", "HOMELY" },
		{ "Goa is overrated. Gokarna is the move.", "WILD" },
		{ "Pineapple belongs on pizza and I'll fight you on it.", "BOLD", "WITTY" },
		{ "The book is always better. Always.", "NERDY" },
		{ "Hustle culture is fine if you love what you do.", "DRIVEN" },
		{ "Flirting is a sport and most men are on the bench.", "SEDUCTIVE", "BOLD" } } },
	{ q = "I'm convinced that…", a = {
		{ "My plants can hear me.", "SWEET" },
		{ "I was a Mughal princess in a past life.", "WITTY" },
		{ "The right person makes you braver.", "SHY", "SWEET" },
		{ "Everything is negotiable.", "BOLD", "DRIVEN" },
		{ "Chemistry can't be faked.", "SEDUCTIVE" },
		{ "My PG is haunted, and the ghost is nicer than my landlord.", "WITTY", "WILD" } } },
	{ q = "Change my mind…", a = {
		{ "Men can't multitask.", "BOLD", "WITTY" },
		{ "Marriage before 30 is a mistake.", "DRIVEN", "WILD" },
		{ "The first move is the man's job.", "SHY", "HOMELY" },
		{ "Delhi winters beat Mumbai monsoons.", "WITTY" },
		{ "Love at first sight is real.", "SWEET" },
		{ "You can't handle me.", "SEDUCTIVE", "BOLD" } } },
	{ q = "Together we could…", a = {
		{ "Finally finish a jigsaw puzzle.", "SHY", "SWEET" },
		{ "Build something. A company, a home, a mess.", "DRIVEN" },
		{ "Road-trip to Ladakh without killing each other.", "WILD" },
		{ "Get into trouble. The good kind.", "SEDUCTIVE" },
		{ "Make my parents very, very happy.", "HOMELY" },
		{ "Win a pub quiz. I'll take history, you take sport.", "NERDY", "WITTY" } } },
	{ q = "The last thing that made me blush…", a = {
		{ "A stranger complimenting my handwriting.", "SHY", "SWEET" },
		{ "Honestly? Not much does. Try.", "SEDUCTIVE", "BOLD" },
		{ "My mom reading my school diary aloud at a family dinner.", "HOMELY", "WITTY" },
		{ "My boss calling my deck the best of the year.", "DRIVEN" },
		{ "Getting a crossword clue wrong in front of my dad.", "NERDY" },
		{ "Dancing on a table in Kasol. Allegedly.", "WILD" } } },
	{ q = "After two drinks I…", a = {
		{ "Sing Kishore Kumar. Loudly.", "WITTY", "HOMELY" },
		{ "Text people I shouldn't.", "WILD" },
		{ "Become very, very honest.", "BOLD" },
		{ "Get affectionate. Consider yourself warned.", "SEDUCTIVE", "SWEET" },
		{ "Don't drink. Ask me about my third cup of chai.", "HOMELY", "SHY" },
		{ "Start explaining the stock market.", "DRIVEN", "NERDY" } } },
	{ q = "In five years I'll be…", a = {
		{ "Running my own firm.", "DRIVEN" },
		{ "Married, two dogs, a terrace garden.", "HOMELY", "SWEET" },
		{ "Somewhere I haven't heard of yet.", "WILD" },
		{ "Halfway through a PhD I haven't picked yet.", "NERDY" },
		{ "Exactly where I want to be. I always am.", "BOLD", "SEDUCTIVE" },
		{ "Still replying to my unread messages.", "SHY", "WITTY" } } },
}

-- does an answer carry any of these tags?
function M.has(ans, tags)
	for i = 2, #ans do
		for _, t in ipairs(tags) do if ans[i] == t then return true end end
	end
	return false
end

-- the same answer on a man's profile (0.5.1)
local HIS = {
	["Men who roll up their sleeves before they cook."] = "Women who steal food off my plate.",
	["A man who calls his mother every day."] = "A woman who calls her mother every day.",
	["You can handle a woman who says what she means."] = "I say what I mean. Hope you can handle it.",
	["I've skinny-dipped in Goa, I've never had a second date, I'm a good girl."] = "I've skinny-dipped in Goa, I've never had a second date, I'm a good boy.",
	["Knows what he's doing."] = "Knows what she's doing.",
	["\"Too stubborn for her own good.\" Correct."] = "\"Too stubborn for his own good.\" Correct.",
	["Flirting is a sport and most men are on the bench."] = "Flirting is a sport and most guys are on the bench.",
	["Men can't multitask."] = "I can't multitask. I've made peace with it.",
	["The first move is the man's job."] = "The first move is my job.",
}
function M.his(text) return HIS[text] or text end

return M
