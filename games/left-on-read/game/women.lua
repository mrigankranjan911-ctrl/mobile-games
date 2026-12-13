-- The 50 women (design doc section 13). Hidden: traits (who she really is), wants (what she really wants).
-- Shown on her profile: shows (the traits she pretends to, if she lies), says (her "looking for").
-- place / travel / food come from her art-pack card and feed her chat lines.
-- looking keys: casual long marriage friends fwb unsure discreet
local M = {}

local W = {
	-- Group A (under 21)
	{ "Ananya", "Kapoor", 20, "Punjabi, Delhi", "Economics student", "BA Economics (pursuing), Delhi University", { "NERDY", "SHY" }, nil, "unsure", "unsure", "single", "A", place = "the college library", travel = "Rishikesh", food = "Kamla Nagar momos" },
	{ "Riya", "Malhotra", 19, "Punjabi, Delhi", "Fashion design student", "B.Des Fashion (pursuing)", { "WILD", "BOLD" }, nil, "casual", "casual", "single", "A", place = "Hauz Khas Village", travel = "Kasol", food = "late-night shawarma" },
	{ "Tanya", "Sehgal", 21, "Punjabi, Delhi", "Law student", "BA LLB (pursuing)", { "DRIVEN", "SEDUCTIVE" }, { "SWEET" }, "long", "casual", "single", "A", place = "a Khan Market cafe", travel = "Udaipur", food = "sushi she pretends to like" },
	{ "Ishita", "Bansal", 20, "Baniya, Delhi", "Commerce student", "B.Com (pursuing), Delhi University", { "HOMELY", "SWEET" }, nil, "long", "long", "single", "A", place = "her family's sweet shop", travel = "Jaipur", food = "her mother's kadhi" },
	{ "Simran", "Kaur", 21, "Sikh, Delhi", "Physiotherapy student", "BPT (pursuing)", { "BOLD", "WITTY" }, nil, "long", "casual", "single", "A", place = "the running track", travel = "Manali", food = "Rajouri Garden chole kulche" },
	{ "Mehak", "Arora", 19, "Punjabi, Delhi", "Mass comm student", "BA Journalism (pursuing)", { "WILD", "SEDUCTIVE" }, { "SWEET", "SHY" }, "friends", "casual", "single", "A", place = "a cafe with good lighting", travel = "Goa", food = "anything that photographs well" },
	{ "Kim", "Haokip", 20, "Manipuri", "English literature student", "BA English (pursuing), Delhi University", { "WITTY", "NERDY" }, nil, "unsure", "unsure", "single", "A", place = "a Humayunpur cafe", travel = "Shillong", food = "smoked pork and bamboo shoot" },
	{ "Aditi", "Iyer", 21, "Tamil, Delhi-raised", "Engineering student", "B.Tech Computer Science (pursuing)", { "NERDY", "DRIVEN" }, { "BOLD" }, "casual", "casual", "single", "A", place = "the hackathon hall", travel = "Pondicherry", food = "filter coffee and podi idli" },
	{ "Pooja", "Yadav", 20, "Haryanvi", "Sports science student, kabaddi player", "B.Sc Sports Science (pursuing)", { "BOLD", "HOMELY" }, nil, "unsure", "unsure", "single", "A", place = "the training ground", travel = "the Aravalli trails", food = "makkhan on everything" },
	{ "Saanvi", "Chopra", 21, "Punjabi, Delhi", "Hotel management student", "BHM (pursuing)", { "SWEET", "WILD" }, { "BOLD" }, "fwb", "long", "single", "A", place = "the training kitchen", travel = "Mussoorie", food = "the croissants she bakes" },
	-- Group B (21-25)
	{ "Kavya", "Mehta", 23, "Gujarati, Delhi", "MBA student", "MBA (pursuing), top Delhi B-school", { "DRIVEN", "WITTY" }, nil, "long", "long", "single", "B", place = "the B-school library", travel = "the Rann of Kutch", food = "dhokla, defended to the death" },
	{ "Nikita", "Sharma", 24, "Delhi", "Content marketer", "BA Mass Communication", { "SWEET", "SHY" }, { "SEDUCTIVE" }, "casual", "long", "single", "B", place = "Sunder Nursery", travel = "Lansdowne", food = "Champa Gali waffles" },
	{ "Zoya", "Khan", 22, "Old Delhi", "Junior architect", "B.Arch", { "BOLD", "NERDY" }, { "SWEET" }, "long", "unsure", "single", "B", place = "the Mehrauli ruins", travel = "Hampi", food = "nihari at 7am" },
	{ "Ritika", "Gupta", 25, "Baniya, Delhi", "Chartered accountant", "CA, B.Com (Hons)", { "DRIVEN", "SHY" }, nil, "marriage", "marriage", "single", "B", place = "her office cubicle", travel = "Kerala", food = "rajma chawal, every Tuesday" },
	{ "Prerna", "Rawat", 23, "Garhwali", "Cabin crew", "BA, aviation diploma", { "WILD", "SEDUCTIVE" }, nil, "casual", "casual", "single", "B", sugar = true, place = "an Aerocity hotel bar", travel = "Dubai", food = "whatever's in business class" },
	{ "Diya", "Bhattacharya", 24, "Bengali, Delhi", "PhD student", "MA, PhD (pursuing), JNU", { "NERDY", "WITTY" }, nil, "friends", "friends", "single", "B", place = "the university tea stall", travel = "Darjeeling", food = "CR Park fish fry" },
	{ "Shreya", "Nair", 22, "Malayali", "Nurse", "B.Sc Nursing", { "SWEET", "HOMELY" }, nil, "marriage", "marriage", "single", "B", place = "the hospital canteen", travel = "Munnar", food = "appam and stew" },
	{ "Naina", "Oberoi", 25, "Punjabi, Delhi", "Startup ops lead, part-time model", "BBA", { "SEDUCTIVE", "DRIVEN" }, { "SWEET" }, "long", "sugar", "single", "B", sugar = true, place = "Golf Course Road", travel = "Bali", food = "omakase" },
	{ "Tenzin", "Dolma", 23, "Tibetan", "Runs a cafe", "BA History", { "SHY", "WITTY" }, nil, "unsure", "unsure", "single", "B", place = "her cafe", travel = "McLeodganj", food = "her own butter tea" },
	{ "Megha", "Joshi", 24, "Kumaoni", "HR executive", "MBA (HR)", { "BOLD", "WITTY" }, { "SHY" }, "fwb", "fwb", "single", "B", place = "the climbing wall", travel = "Nainital", food = "bhatt ki churkani" },
	-- Group C (25-30)
	{ "Aishwarya", "Reddy", 27, "Telugu", "Product manager", "B.Tech, IIT", { "DRIVEN", "BOLD" }, nil, "casual", "casual", "single", "C", place = "a Cyber Hub rooftop", travel = "Ladakh", food = "Andhra meals, extra spicy" },
	{ "Sanya", "Khanna", 28, "Punjabi, Delhi", "Marketing manager", "MBA", { "SEDUCTIVE", "WITTY" }, nil, "casual", "long", "single", "C", place = "Khan Market", travel = "Goa", food = "tacos" },
	{ "Nandini", "Rao", 26, "Kannadiga", "Junior revenue officer", "MA Economics, civil services", { "NERDY", "DRIVEN" }, nil, "marriage", "marriage", "single", "C", place = "Lodhi Garden", travel = "Coorg", food = "bisi bele bath" },
	{ "Pallavi", "Kohli", 29, "Punjabi, Delhi", "Interior designer", "B.Des Interiors", { "SEDUCTIVE", "WILD" }, nil, "discreet", "discreet", "married", "C", place = "a Mehrauli terrace", travel = "a Greek island", food = "burrata" },
	{ "Rhea", "D'Souza", 27, "Goan", "Airline first officer", "Commercial pilot licence", { "BOLD", "WILD" }, nil, "unsure", "unsure", "single", "C", place = "Aerocity", travel = "Goa", food = "her aunt's vindaloo" },
	{ "Ira", "Sinha", 26, "Bihari", "Journalist", "MA Journalism", { "BOLD", "NERDY" }, nil, "friends", "friends", "single", "C", place = "the newsroom", travel = "Varanasi", food = "litti chokha" },
	{ "Komal", "Chauhan", 28, "Rajput, Rajasthan", "Fitness trainer", "B.P.Ed, certified trainer", { "SEDUCTIVE", "BOLD" }, { "HOMELY" }, "marriage", "fwb", "single", "C", place = "the gym floor", travel = "Jaisalmer", food = "egg whites, sadly" },
	{ "Anjali", "Verma", 25, "Delhi", "Schoolteacher", "B.Ed", { "SWEET", "SHY" }, nil, "marriage", "marriage", "single", "C", place = "her terrace garden", travel = "Shimla", food = "gol gappe" },
	{ "Sophie", "Laurent", 29, "French", "French teacher", "Master's in Linguistics, Lyon", { "WITTY", "WILD" }, nil, "long", "leaving", "single", "C", place = "a street-food stall", travel = "Jaipur", food = "chaat, her new religion" },
	{ "Natasha", "Grover", 30, "Punjabi, Delhi", "Luxury car sales head", "MBA (Marketing)", { "DRIVEN", "SEDUCTIVE" }, nil, "discreet", "discreet", "married", "C", place = "a five-star lobby bar", travel = "Dubai", food = "steak, medium rare" },
	-- Group D (30-35)
	{ "Radhika", "Menon", 32, "Malayali", "Cardiology fellow", "MBBS, MD", { "NERDY", "SWEET" }, nil, "marriage", "marriage", "single", "D", place = "the hospital corridor", travel = "Varkala", food = "karimeen pollichathu" },
	{ "Shalini", "Agarwal", 34, "Marwari, Delhi", "VP sales, fintech", "MBA, IIM", { "DRIVEN", "BOLD" }, nil, "long", "long", "single", "D", place = "an airport lounge", travel = "Singapore", food = "black coffee" },
	{ "Devika", "Thakur", 31, "Himachali", "Startup HR head", "MBA (HR)", { "WITTY", "SWEET" }, { "BOLD" }, "long", "long", "single", "D", place = "her balcony garden", travel = "Spiti", food = "siddu with ghee" },
	{ "Kiran", "Sodhi", 33, "Punjabi, Delhi", "Supreme Court lawyer", "LLB, LLM", { "BOLD", "SEDUCTIVE" }, nil, "casual", "casual", "divorced", "D", place = "a whisky bar", travel = "Istanbul", food = "single malt counts as food" },
	{ "Emma", "Clarke", 31, "English", "Diplomat", "MA International Relations, LSE", { "NERDY", "WITTY" }, nil, "casual", "marriage", "single", "D", place = "the Lodhi Art District", travel = "Ladakh", food = "butter chicken, unashamedly" },
	{ "Priyanka", "Das", 30, "Assamese", "Engineering manager", "B.Tech, M.Tech", { "SHY", "DRIVEN" }, nil, "long", "long", "single", "D", place = "her desk setup", travel = "Kaziranga", food = "masor tenga" },
	{ "Mallika", "Sethi", 35, "Delhi", "Art gallery owner", "MA Art History, London", { "SEDUCTIVE", "WILD" }, { "NERDY" }, "fwb", "fwb", "single", "D", place = "her gallery", travel = "Venice", food = "oysters" },
	{ "Farah", "Siddiqui", 32, "Lucknowi", "History professor", "PhD History", { "NERDY", "SHY" }, nil, "marriage", "marriage", "single", "D", place = "an Old Delhi heritage walk", travel = "Lucknow", food = "galouti kebab" },
	{ "Neha", "Tandon", 33, "Punjabi, Delhi", "Wedding planner", "BBA, events diploma", { "SWEET", "WILD" }, { "BOLD" }, "fwb", "long", "single", "D", place = "the flower market at dawn", travel = "Udaipur", food = "wedding buffets, professionally" },
	{ "Isabella", "Rossi", 30, "Italian", "Chef-owner of a trattoria", "Culinary school, Bologna", { "WITTY", "SEDUCTIVE" }, nil, "casual", "casual", "single", "D", place = "her restaurant kitchen", travel = "the Amalfi coast", food = "her own cacio e pepe" },
	-- Group E (35+)
	{ "Vandana", "Kapur", 38, "Punjabi, Delhi", "Socialite", "BA, Lady Shri Ram College", { "SEDUCTIVE", "BOLD" }, nil, "discreet", "discreet", "married", "E", place = "a farmhouse party", travel = "the Mediterranean", food = "champagne" },
	{ "Meera", "Dixit", 41, "Kanpur", "School principal", "MA, B.Ed", { "SWEET", "NERDY" }, nil, "friends", "long", "divorced", "E", place = "Dilli Haat", travel = "Rishikesh", food = "ginger chai" },
	{ "Gayatri", "Bhalla", 36, "Delhi", "CFO, private equity", "CA, MBA", { "DRIVEN", "WITTY" }, nil, "casual", "casual", "single", "E", place = "a wine bar", travel = "the Swiss Alps", food = "a good Barolo" },
	{ "Rashmi", "Pandey", 39, "UP, lives in Noida", "Homemaker", "BA", { "SHY", "SWEET" }, { "BOLD" }, "discreet", "seen", "married", "E", place = "her kitchen", travel = "Mussoorie", food = "the kheer she makes for everyone else" },
	{ "Leela", "Mukherjee", 44, "Bengali", "Documentary film-maker", "MA, FTII", { "NERDY", "WILD" }, nil, "friends", "friends", "separated", "E", place = "an edit suite", travel = "Ladakh", food = "mishti doi" },
	{ "Kanika", "Ahuja", 37, "Punjabi, Delhi", "Gym chain founder", "BBA", { "BOLD", "SEDUCTIVE" }, { "SWEET" }, "casual", "casual", "single", "E", place = "her flagship gym", travel = "Bali", food = "protein pancakes" },
	{ "Charlotte", "Weber", 40, "German", "NGO country director", "MA Development Studies", { "WITTY", "BOLD" }, nil, "unsure", "unsure", "divorced", "E", place = "a Lodhi Colony cafe", travel = "Hampi", food = "dal makhani, converted" },
	{ "Jyoti", "Bakshi", 42, "Punjabi, Delhi", "Eye surgeon", "MBBS, MS Ophthalmology", { "DRIVEN", "SHY" }, nil, "discreet", "discreet", "married", "E", place = "her garden", travel = "Kashmir", food = "kahwa" },
	{ "Payal", "Jaitly", 36, "Delhi", "Boutique owner", "Fashion diploma", { "SWEET", "HOMELY" }, nil, "marriage", "marriage", "single", "E", place = "her boutique", travel = "Kasauli", food = "aloo parathas, made at 2am" },
	{ "Sarah", "Mitchell", 45, "American", "News bureau chief", "MA Journalism, Columbia", { "BOLD", "NERDY" }, nil, "casual", "casual", "single", "E", place = "a Hauz Khas bar", travel = "Kathmandu", food = "Old Delhi parathas" },
}

-- heights in inches: most 5'3"-5'7", a few petite, the leggy ones 5'8"+, two rare 5'11"
local H = { 62, 68, 66, 61, 67, 62, 63, 64, 66, 64,   62, 65, 69, 63, 68, 63, 63, 71, 61, 65,
	66, 65, 64, 66, 70, 64, 68, 61, 65, 67,   64, 68, 66, 65, 69, 62, 67, 64, 64, 65,   67, 63, 66, 62, 65, 68, 71, 64, 63, 70 }

M.list = {}
for i, w in ipairs(W) do
	local id = string.format("w%02d", i)
	M.list[i] = {
		id = id, n = i, first = w[1], last = w[2], age = w[3], from = w[4], work = w[5], edu = w[6],
		traits = w[7], shows = w[8], says = w[9], wants = w[10], status = w[11], group = w[12],
		sugar = w.sugar or false, place = w.place, travel = w.travel, food = w.food, height = H[i],
	}
end
M.by_id = {}
for _, w in ipairs(M.list) do M.by_id[w.id] = w end

function M.name(w) return w.first end
function M.full(w) return w.first .. " " .. w.last end
function M.has(w, t) return w.traits[1] == t or w.traits[2] == t end

return M
