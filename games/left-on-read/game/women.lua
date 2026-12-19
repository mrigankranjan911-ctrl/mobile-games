-- The 110 women (design doc section 13). Hidden: traits (who she really is), wants (what she really wants).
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
	-- 0.6.0: 25 more, who join the app over time once their photos are in
	-- Group A (18-21)
	{ "Aarohi", "Bisht", 19, "Garhwali, Dehradun", "Contemporary dance student", "BA Dance (pursuing)", { "WILD", "SWEET" }, nil, "unsure", "unsure", "single", "A", place = "the dance studio", travel = "Rishikesh", food = "Maggi at 2am" },
	{ "Fatima", "Qureshi", 20, "Old Delhi", "Pharmacy student", "B.Pharm (pursuing), Jamia", { "NERDY", "HOMELY" }, nil, "long", "long", "single", "A", place = "a Jamia Nagar cafe", travel = "Lucknow", food = "Karim's kebabs" },
	{ "Ruhi", "Kalra", 21, "Punjabi, Delhi", "Psychology student", "BA Psychology (pursuing)", { "WITTY", "SHY" }, { "BOLD" }, "casual", "friends", "single", "A", place = "a Satya Niketan cafe", travel = "Kasauli", food = "momos with too much chutney" },
	{ "Siami", "Pachuau", 20, "Mizo", "Music student, plays bass", "BA Music (pursuing)", { "BOLD", "WILD" }, nil, "casual", "casual", "single", "A", place = "a Hauz Khas gig", travel = "Aizawl", food = "bai and rice" },
	{ "Jahnvi", "Saxena", 21, "UP, Delhi-raised", "Maths student, competitive chess player", "B.Sc Maths (pursuing)", { "DRIVEN", "NERDY" }, { "SWEET" }, "long", "unsure", "single", "A", place = "the chess club", travel = "Varanasi", food = "tea and biscuits, strategically" },
	-- 22-30
	{ "Tara", "Menon", 24, "Malayali, Delhi", "Stand-up comic", "BA English", { "WITTY", "WILD" }, nil, "casual", "casual", "single", "B", place = "an open mic in Hauz Khas", travel = "Gokarna", food = "beef fry, unapologetically" },
	{ "Ayesha", "Rizvi", 26, "Hyderabadi", "Corporate lawyer", "BA LLB, NLSIU", { "DRIVEN", "SEDUCTIVE" }, { "SWEET" }, "long", "casual", "single", "C", place = "a Connaught Place bar", travel = "Istanbul", food = "haleem" },
	{ "Preeti", "Rathore", 23, "Rajput, Jodhpur", "Air Force flight lieutenant", "B.Sc, Air Force Academy", { "BOLD", "HOMELY" }, nil, "marriage", "marriage", "single", "B", place = "the officers' mess", travel = "Leh", food = "dal baati" },
	{ "Nisha", "Kulkarni", 27, "Marathi", "Data scientist", "M.Tech, IIT Bombay", { "NERDY", "SHY" }, { "WITTY" }, "unsure", "unsure", "single", "C", place = "a Gurgaon co-working space", travel = "Pune", food = "vada pav from home" },
	{ "Bianca", "Fernandes", 25, "Goan", "Bartender and mixologist", "Hotel management diploma", { "SEDUCTIVE", "WILD" }, nil, "fwb", "fwb", "single", "B", place = "behind her bar", travel = "Goa", food = "xacuti" },
	{ "Mansi", "Agarwal", 28, "Marwari, Delhi", "Runs her family's textile business", "B.Com, MBA (family business)", { "DRIVEN", "HOMELY" }, { "WILD" }, "casual", "marriage", "single", "C", place = "Chandni Chowk", travel = "Udaipur", food = "dal baati, with too much ghee" },
	{ "Sapna", "Dahiya", 22, "Haryanvi", "Police sub-inspector", "BA, police academy", { "BOLD", "SWEET" }, nil, "long", "long", "single", "B", place = "the police station", travel = "Shimla", food = "chole bhature" },
	{ "Elena", "Petrova", 29, "Russian", "Ballet teacher", "Vaganova Academy", { "SEDUCTIVE", "SHY" }, nil, "long", "long", "single", "C", place = "her ballet studio", travel = "Rishikesh", food = "the borscht she can't find here" },
	{ "Shruti", "Iyengar", 30, "Tamil", "Edtech founder", "B.Tech, MBA", { "DRIVEN", "WITTY" }, nil, "casual", "casual", "divorced", "C", place = "her startup office in Okhla", travel = "Bali", food = "curd rice after every crisis" },
	{ "Mahira", "Shaikh", 22, "Mumbai-born, Delhi", "Fashion stylist", "Diploma in styling", { "WILD", "SEDUCTIVE" }, { "NERDY" }, "casual", "sugar", "single", "B", sugar = true, place = "a Mehrauli boutique", travel = "Dubai", food = "acai bowls" },
	-- 30+
	{ "Rekha", "Bhatnagar", 34, "UP, Delhi", "Gynaecologist", "MBBS, MS", { "SWEET", "DRIVEN" }, nil, "marriage", "marriage", "divorced", "D", place = "her clinic", travel = "Coorg", food = "rajma, every Sunday" },
	{ "Femke", "de Vries", 33, "Dutch", "Conservation architect", "MSc Architecture, Delft", { "WITTY", "BOLD" }, nil, "casual", "casual", "single", "D", place = "a restoration site at Sunder Nursery", travel = "Hampi", food = "stroopwafels, rationed" },
	{ "Anita", "Rawal", 37, "Punjabi, Delhi", "Restaurateur, former cabin crew", "Hotel management", { "SEDUCTIVE", "WILD" }, nil, "discreet", "discreet", "married", "E", place = "her restaurant in GK", travel = "Phuket", food = "butter chicken, unrepentant" },
	{ "Deepa", "Krishnan", 32, "Tamil", "IAS officer", "MA Economics, civil services", { "DRIVEN", "NERDY" }, nil, "long", "marriage", "single", "D", place = "Shastri Bhawan", travel = "Madurai", food = "her mother's sambar" },
	{ "Zainab", "Mirza", 35, "Kashmiri", "Papier-mache artist, runs a gallery", "BFA", { "SHY", "SWEET" }, { "SEDUCTIVE" }, "long", "long", "separated", "D", place = "her gallery in Shahpur Jat", travel = "Gulmarg", food = "kahwa and harissa" },
	{ "Kavita", "Joshi", 40, "Gujarati, Delhi", "Radio jockey", "BA Mass Communication", { "WITTY", "WILD" }, nil, "casual", "casual", "divorced", "E", place = "the radio studio", travel = "Kutch", food = "thepla at midnight" },
	{ "Harleen", "Sandhu", 36, "Sikh, Canada-returned", "Real estate developer", "B.Com, Toronto", { "BOLD", "SEDUCTIVE" }, nil, "fwb", "fwb", "divorced", "E", place = "her farmhouse", travel = "Vancouver", food = "Amritsari kulcha" },
	{ "Meenakshi", "Rao", 31, "Telugu", "Kuchipudi dancer and teacher", "MA Dance", { "SWEET", "HOMELY" }, { "WILD" }, "casual", "marriage", "single", "D", place = "her dance school", travel = "Hampi", food = "pesarattu" },
	{ "Laila", "Haddad", 33, "Lebanese", "UN programme officer", "MA International Relations", { "NERDY", "BOLD" }, nil, "unsure", "unsure", "single", "D", place = "Lodhi Estate", travel = "Beirut", food = "fattoush, judging Delhi's" },
	{ "Bhavna", "Mehra", 42, "Punjabi, Delhi", "School trustee", "BA, Lady Shri Ram College", { "SHY", "SEDUCTIVE" }, { "HOMELY" }, "long", "discreet", "married", "E", place = "Golf Links", travel = "London", food = "her own aloo paranthas" },
	-- 0.7.0: women you meet off the app. via: rishta (your family), work, friends. app = also on the dating app
	{ "Garima", "Srivastava", 26, "Lucknow", "Bank PO", "MBA Finance", { "HOMELY", "SWEET" }, nil, "marriage", "marriage", "single", "C", via = "rishta", place = "her bank branch", travel = "Nainital", food = "Tunday kebabs" },
	{ "Ishani", "Bose", 24, "Bengali, Kolkata", "Fashion buyer", "NIFT", { "WILD", "WITTY" }, { "HOMELY" }, "marriage", "casual", "single", "B", via = "rishta", app = true, place = "a Hauz Khas rooftop", travel = "Goa", food = "phuchka" },
	{ "Kritika", "Malhotra", 27, "Punjabi, Delhi", "Dentist", "BDS", { "DRIVEN", "SEDUCTIVE" }, nil, "marriage", "marriage", "single", "C", via = "rishta", app = true, place = "her clinic", travel = "Dubai", food = "sushi, to annoy her father" },
	{ "Swati", "Mishra", 25, "Bihari", "Software engineer", "B.Tech", { "NERDY", "SHY" }, nil, "marriage", "unsure", "single", "C", via = "rishta", place = "a Noida tech park", travel = "Patna", food = "litti chokha" },
	{ "Harsimran", "Gill", 28, "Sikh, Chandigarh", "Chartered accountant", "CA", { "BOLD", "HOMELY" }, nil, "marriage", "marriage", "divorced", "C", via = "rishta", place = "her office in Gurgaon", travel = "Kasauli", food = "makki di roti" },
	{ "Pragya", "Tiwari", 23, "UP", "Civil services aspirant", "BA Political Science", { "DRIVEN", "NERDY" }, nil, "marriage", "friends", "single", "B", via = "rishta", place = "a Mukherjee Nagar library", travel = "Prayagraj", food = "kachori sabzi" },
	{ "Roshni", "D'Mello", 29, "Mangalorean", "ICU nurse, back from Dubai", "B.Sc Nursing", { "SWEET", "WILD" }, { "HOMELY" }, "marriage", "long", "single", "C", via = "rishta", app = true, place = "the hospital", travel = "Goa", food = "sannas and pork" },
	{ "Nidhi", "Arora", 24, "Punjabi, Delhi", "Instagram baker", "B.Com", { "SEDUCTIVE", "SWEET" }, nil, "marriage", "casual", "single", "B", via = "rishta", app = true, place = "her home kitchen", travel = "Bali", food = "her own red velvet" },
	{ "Kanchan", "Yadav", 30, "Haryanvi, Gurgaon", "Runs her family's real-estate business", "MBA", { "DRIVEN", "BOLD" }, nil, "marriage", "marriage", "single", "C", via = "rishta", place = "a construction site", travel = "Dubai", food = "churma" },
	{ "Vaishnavi", "Pillai", 26, "Tamil", "Classical singer and music teacher", "MA Music", { "SHY", "HOMELY" }, nil, "marriage", "marriage", "single", "C", via = "rishta", place = "a concert hall", travel = "Chennai", food = "her mother's rasam" },
	{ "Ankita", "Jain", 27, "Jain, Delhi", "Jewellery designer", "GIA diploma", { "WITTY", "SEDUCTIVE" }, { "HOMELY" }, "marriage", "fwb", "single", "C", via = "rishta", app = true, place = "the family showroom", travel = "Dubai", food = "Jain pizza, no onion" },
	{ "Sonal", "Bhardwaj", 31, "Delhi", "Professor of English", "PhD English", { "NERDY", "WITTY" }, nil, "marriage", "long", "divorced", "D", via = "rishta", place = "her lecture hall", travel = "Shimla", food = "chai and gossip" },
	{ "Mitali", "Desai", 22, "Gujarati", "Final-year law student", "BA LLB (pursuing)", { "WILD", "BOLD" }, { "SWEET" }, "marriage", "casual", "single", "B", via = "rishta", place = "the law college library", travel = "Goa", food = "khandvi" },
	{ "Kirti", "Negi", 28, "Pahadi, Dehradun", "Army doctor, captain", "MBBS", { "BOLD", "SWEET" }, nil, "marriage", "marriage", "single", "C", via = "rishta", place = "a military hospital", travel = "Dehradun", food = "aloo ke gutke" },
	{ "Tanvi", "Kapoor", 32, "Punjabi, Delhi", "Investment banker", "MBA, IIM", { "DRIVEN", "SEDUCTIVE" }, nil, "marriage", "long", "single", "D", via = "rishta", place = "her office in Cyber City", travel = "London", food = "omakase" },
	{ "Aparna", "Sen", 45, "Bengali", "Chief Operating Officer", "MBA, IIM", { "DRIVEN", "SEDUCTIVE" }, nil, "discreet", "discreet", "married", "E", via = "work", power = true, place = "the boardroom", travel = "Lisbon", food = "fish curry, done properly" },
	{ "Rohini", "Kapoor", 42, "Punjabi", "Chief Financial Officer", "CA, CFA", { "BOLD", "WITTY" }, nil, "discreet", "discreet", "married", "E", via = "work", place = "her corner office", travel = "New York", food = "single malt" },
	{ "Lakshmi", "Iyer", 39, "Tamil", "VP Strategy", "MBA, ISB", { "SHY", "SEDUCTIVE" }, nil, "discreet", "discreet", "married", "E", via = "work", place = "the strategy floor", travel = "Kyoto", food = "filter coffee, black" },
	{ "Monica", "Bhalla", 45, "Punjabi", "CEO, India", "MBA, Wharton", { "DRIVEN", "BOLD" }, nil, "discreet", "discreet", "married", "E", via = "work", power = true, place = "the top floor", travel = "the Riviera", food = "nothing she has to cook" },
	{ "Divya", "Rana", 36, "Himachali", "Chief Human Resources Officer", "MA Psychology", { "SWEET", "WITTY" }, nil, "long", "long", "divorced", "E", via = "work", power = true, place = "the HR floor", travel = "Manali", food = "siddu" },
	{ "Kriti", "Sood", 24, "Punjabi", "Management trainee", "MBA (fresh)", { "WILD", "WITTY" }, nil, "casual", "casual", "single", "B", via = "work", place = "the trainee bay", travel = "Goa", food = "chips at her desk" },
	{ "Prachi", "Goel", 27, "Delhi", "Product manager", "B.Tech, MBA", { "DRIVEN", "NERDY" }, nil, "long", "unsure", "single", "C", via = "work", place = "the product floor", travel = "Bhutan", food = "cold brew" },
	{ "Sneha", "Patil", 25, "Marathi", "UX designer", "B.Des", { "SHY", "SWEET" }, nil, "long", "long", "single", "C", via = "work", place = "the design studio", travel = "Pune", food = "misal pav" },
	{ "Aanchal", "Mehra", 29, "Punjabi", "Key account manager", "MBA", { "SEDUCTIVE", "BOLD" }, nil, "fwb", "fwb", "single", "C", via = "work", place = "client dinners", travel = "Bangkok", food = "whatever the client's paying for" },
	{ "Juhi", "Batra", 31, "Delhi", "Legal counsel", "LLM", { "WITTY", "DRIVEN" }, nil, "casual", "long", "single", "D", via = "work", place = "the legal floor", travel = "Vienna", food = "dal chawal, unapologetically" },
	{ "Noor", "Ahmed", 23, "Kashmiri", "Analyst", "B.Com, CFA L2", { "NERDY", "WILD" }, nil, "unsure", "casual", "single", "B", via = "work", place = "the analysts' bay", travel = "Gulmarg", food = "kahwa" },
	{ "Smita", "Deshpande", 34, "Marathi", "Finance controller", "CA", { "HOMELY", "SEDUCTIVE" }, nil, "discreet", "discreet", "married", "D", via = "work", place = "the finance floor", travel = "Lonavala", food = "puran poli" },
	{ "Tanisha", "Gupta", 22, "Delhi", "Marketing executive", "BBA", { "SWEET", "WILD" }, nil, "casual", "long", "single", "B", via = "work", place = "the marketing floor", travel = "Rishikesh", food = "momos" },
	{ "Ayushi", "Rawat", 19, "Garhwali", "College student", "BA (pursuing)", { "WITTY", "SWEET" }, nil, "unsure", "unsure", "single", "A", via = "friends", place = "a friend's party", travel = "Mussoorie", food = "maggi" },
	{ "Mehr", "Sethi", 21, "Punjabi, Delhi", "Design student", "B.Des (pursuing)", { "BOLD", "WILD" }, nil, "casual", "casual", "single", "A", via = "friends", place = "a gig", travel = "Kasol", food = "rajma, but ironically" },
	{ "Gauri", "Bhatia", 26, "Delhi", "Architect", "B.Arch", { "SEDUCTIVE", "WITTY" }, nil, "casual", "long", "single", "C", via = "friends", place = "a friend's party", travel = "Lisbon", food = "natural wine" },
	{ "Shivani", "Thakur", 28, "Himachali", "Yoga instructor", "BA, yoga teacher training", { "SWEET", "WILD" }, nil, "long", "fwb", "single", "C", via = "friends", place = "a park at sunrise", travel = "Rishikesh", food = "smoothie bowls" },
	{ "Rachel", "Lyngdoh", 25, "Khasi", "Chef at a cafe", "Culinary diploma", { "BOLD", "SHY" }, nil, "casual", "long", "single", "C", via = "friends", place = "her cafe kitchen", travel = "Shillong", food = "jadoh" },
	{ "Riddhi", "Shah", 30, "Gujarati", "Divorce lawyer", "LLB", { "DRIVEN", "WITTY" }, nil, "casual", "casual", "divorced", "C", via = "friends", place = "a friend's dinner party", travel = "Kutch", food = "dhokla and opinions" },
	{ "Navya", "Reddy", 23, "Telugu", "Air traffic controller", "B.Tech", { "NERDY", "BOLD" }, nil, "long", "long", "single", "B", via = "friends", place = "a friend's game night", travel = "Hyderabad", food = "biryani, obviously" },
	-- 1.5: daughters. On the app under their first names; who their mother is comes out slowly
	{ "Anika", "Dixit", 20, "Kanpur, studied in Pune", "Economics student", "BA Economics (pursuing)", { "WITTY", "WILD" }, { "SWEET" }, "casual", "unsure", "single", "A", mother = "w42", joins = "start", place = "the college canteen", travel = "Goa", food = "momos at 2 a.m." },
	{ "Myra", "Bhalla", 19, "Punjabi, Delhi", "Law student", "BA LLB (pursuing)", { "BOLD", "SEDUCTIVE" }, nil, "casual", "casual", "single", "A", mother = "w94", joins = "start", place = "a rooftop party", travel = "London", food = "sushi, only sushi" },
	{ "Kiara", "Pandey", 19, "UP, grew up in Noida", "Nursing student", "B.Sc Nursing (pursuing)", { "SWEET", "SHY" }, nil, "long", "long", "single", "A", mother = "w44", joins = "y3", place = "the hostel gate", travel = "Nainital", food = "her mother's aloo paratha" },
	{ "Zara", "Kapur", 19, "Punjabi, Delhi", "Fashion student", "B.Des (pursuing)", { "WILD", "BOLD" }, nil, "casual", "casual", "single", "A", mother = "w41", joins = "y3", place = "a gallery opening", travel = "Paris", food = "whatever's trending" },
	{ "Sia", "Rawal", 19, "Punjabi, Delhi", "Hotel management student", "BHM (pursuing)", { "SWEET", "WILD" }, nil, "unsure", "long", "single", "A", mother = "w68", joins = "y3", place = "her parents' restaurant", travel = "Bali", food = "her dad's butter chicken" },
	{ "Alisha", "Sen", 19, "Bengali, raised in boarding school", "Psychology student", "BA Psychology (pursuing)", { "NERDY", "SHY" }, { "BOLD" }, "unsure", "long", "single", "A", mother = "w91", joins = "y3", place = "a bookshop", travel = "Darjeeling", food = "mishti doi" },
	-- 1.5: here for a year or two, then home
	{ "Olivia", "Hart", 27, "British", "British Council programme manager", "MA, King's College London", { "WITTY", "BOLD" }, nil, "casual", "casual", "single", "C", temp = true, place = "a Lodhi Garden walk", travel = "the Cotswolds", food = "a proper roast" },
	{ "Hannah", "Becker", 26, "German", "Automotive engineer on secondment", "M.Eng, TU Munich", { "NERDY", "DRIVEN" }, nil, "fwb", "casual", "single", "C", temp = true, place = "the Gurgaon brewery", travel = "Bavaria", food = "pretzels and mustard" },
	{ "Chloe", "Martin", 28, "American", "Fulbright researcher", "PhD candidate, Columbia", { "NERDY", "WITTY" }, nil, "unsure", "long", "single", "C", temp = true, place = "a Hauz Khas bookshop", travel = "Maine", food = "pancakes" },
	{ "Freya", "Lindqvist", 29, "Swedish", "UN Women programme officer", "MSc, Lund", { "BOLD", "SWEET" }, nil, "long", "casual", "single", "C", temp = true, place = "a lake in the Aravallis", travel = "the Stockholm archipelago", food = "cinnamon buns" },
	{ "Giulia", "Bianchi", 25, "Italian", "Textile sourcing for a Milan house", "Fashion, Politecnico di Milano", { "SEDUCTIVE", "WILD" }, nil, "casual", "casual", "single", "B", temp = true, place = "a textile market in Chandni Chowk", travel = "Sicily", food = "cacio e pepe" },
	{ "Valentina", "Ruiz", 27, "Colombian", "Salsa teacher", "Dance, Universidad de Antioquia", { "WILD", "SEDUCTIVE" }, nil, "casual", "fwb", "single", "C", temp = true, place = "a salsa night", travel = "Cartagena", food = "arepas" },
	{ "Camila", "Torres", 26, "Mexican", "MBA exchange student", "MBA, ITAM", { "DRIVEN", "WITTY" }, nil, "unsure", "casual", "single", "C", temp = true, place = "a campus party", travel = "Oaxaca", food = "tacos al pastor" },
	{ "Isadora", "Costa", 29, "Brazilian", "Chef at an embassy residence", "Culinary school, Sao Paulo", { "SWEET", "BOLD" }, nil, "long", "long", "single", "C", temp = true, place = "a supper club", travel = "Bahia", food = "feijoada" },
	{ "Lucia", "Fernandez", 28, "Argentinian", "Spanish teacher", "Letters, Universidad de Buenos Aires", { "WITTY", "SEDUCTIVE" }, nil, "casual", "casual", "single", "C", temp = true, place = "a wine bar", travel = "Patagonia", food = "empanadas" },
	{ "Mariana", "Vega", 25, "Peruvian", "English teacher, travelling", "BA, PUCP Lima", { "WILD", "SWEET" }, nil, "casual", "unsure", "single", "B", temp = true, place = "a hostel rooftop", travel = "Cusco", food = "ceviche" },
	-- (1.10) power women at your company: met through the simmer track, not the usual office route
	{ "Catherine", "Hale", 45, "British", "Global CEO (visits India twice a year)", "MBA, INSEAD", { "DRIVEN", "SEDUCTIVE" }, nil, "discreet", "fwb", "divorced", "E", via = "work", power = true, place = "the boardroom, when she's in town", travel = "the Amalfi coast", food = "oysters and Chablis" },
	{ "Ritu", "Sabharwal", 39, "Punjabi", "Head of Sales", "MBA, MDI", { "BOLD", "SEDUCTIVE" }, nil, "discreet", "discreet", "married", "E", via = "work", power = true, place = "the sales floor, loudly", travel = "Dubai", food = "butter chicken at 1am" },
	{ "Tara", "Mehrotra", 37, "Delhi", "Head of Corporate Communications", "MA, Columbia Journalism", { "WITTY", "DRIVEN" }, nil, "casual", "long", "divorced", "E", via = "work", power = true, place = "the press room", travel = "Paris", food = "a perfect flat white" },
}

-- heights in inches: most 5'3"-5'7", a few petite, the leggy ones 5'8"+, two rare 5'11"
local H = { 62, 68, 66, 61, 67, 62, 63, 64, 66, 64,   62, 65, 69, 63, 68, 63, 63, 71, 61, 65,
	66, 65, 64, 66, 70, 64, 68, 61, 65, 67,   64, 68, 66, 65, 69, 62, 67, 64, 64, 65,   67, 63, 66, 62, 65, 68, 71, 64, 63, 70,
	64, 62, 65, 67, 63,   63, 66, 67, 62, 68, 64, 65, 66, 64, 69,   64, 70, 66, 63, 62, 65, 68, 64, 67, 63,
	64, 65, 66, 62, 68, 64, 65, 63, 67, 64, 65, 66, 64, 66, 69,   65, 66, 63, 67, 65, 64, 63, 62, 66, 64, 63, 62, 64,   61, 64, 66, 65, 62, 64, 63,
	64, 66, 62, 67, 63, 65,   67, 69, 66, 70, 65, 64, 63, 66, 65, 62,   68, 65, 66 }

M.list = {}
for i, w in ipairs(W) do
	local id = string.format("w%02d", i)
	M.list[i] = {
		id = id, n = i, first = w[1], last = w[2], age = w[3], from = w[4], work = w[5], edu = w[6],
		traits = w[7], shows = w[8], says = w[9], wants = w[10], status = w[11], group = w[12],
		sugar = w.sugar or false, via = w.via, app = w.app, place = w.place, travel = w.travel, food = w.food, height = H[i],
		mother = w.mother, joins = w.joins, temp = w.temp, power = w.power,
	}
end
M.by_id = {}
for _, w in ipairs(M.list) do M.by_id[w.id] = w end

function M.name(w) return w.first end
function M.full(w) return w.first .. " " .. w.last end
-- women whose photos are in the game (tools/import_sheets.py keeps game/photo_index.lua up to date)
local okp, PH = pcall(require, "game.photo_index")
function M.has_photos(w) return (not okp) or PH[w.id] == true end
function M.has(w, t) return w.traits[1] == t or w.traits[2] == t end

return M
