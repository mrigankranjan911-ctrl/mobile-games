-- Fixed tables: seasons, actions, careers, education, profile photos.
local M = {}

M.VERSION = "1.10.2"
M.JANTA = false        -- the public cut: no lingerie photos, no married women, no hookups

M.SLOTS = 8
M.EVENINGS = 4      -- dates and nights together have their own evenings, apart from the day slots
M.SEASONS = {
	{ name = "Winter", months = "Jan-Feb" }, { name = "Spring", months = "Mar-Apr" }, { name = "Summer", months = "May-Jun" },
	{ name = "Monsoon", months = "Jul-Aug" }, { name = "Festive", months = "Sep-Oct" }, { name = "Wedding season", months = "Nov-Dec" },
}
M.SWIPES = 8

-- who you are (0.5.1): pick four. Each changes one rule of the game
M.TRAITS = {
	{ id = "workaholic", name = "Workaholic", d = "Hustling doesn't cost health; promotion reviews every 4 seasons, not 6 (up to VP). Stuck 6 seasons, it eats at you." },
	{ id = "gogetter", name = "Go-getter", d = "Every work slot counts for more." },
	{ id = "gymrat", name = "Gym rat", d = "The gym gives half as much again, stress relief too." },
	{ id = "bookworm", name = "Bookworm", d = "Reading gives half as much again, stress relief too." },
	{ id = "charismatic", name = "Charismatic", d = "More fame from nights out and the media; chasing media is stress-free." },
	{ id = "zen", name = "Zen", d = "Stress builds a fifth slower." },
	{ id = "frugal", name = "Frugal", d = "Living costs a fifth less." },
	{ id = "photogenic", name = "Photogenic", d = "More women swipe right." },
	{ id = "smooth", name = "Smooth talker", d = "Every message lands a little better." },
	{ id = "charmer", name = "Charmer", d = "Easier to get her to say yes to a date." },
	{ id = "intuitive", name = "Intuitive", d = "You read women twice as fast." },
	{ id = "romantic", name = "Romantic", d = "Dates go better." },
	{ id = "adventurer", name = "Adventurer", d = "Long drives, picnics and getaways go even better." },
	{ id = "generous", name = "Generous", d = "Gifts mean more to her." },
	{ id = "casanova", name = "Casanova", d = "Half the chance of getting caught cheating." },
	{ id = "lucky", name = "Lucky", d = "Half the chance of an unplanned pregnancy." },
}
M.TRAIT = {}
for _, t in ipairs(M.TRAITS) do M.TRAIT[t.id] = t end
M.END_AGE = 50

M.STATS = { "health", "looks", "intel", "charisma", "rep", "fame" }
M.STAT_NAME = { health = "Health", looks = "Looks", intel = "Intelligence", charisma = "Charisma", rep = "Reputation", fame = "Fame", stress = "Stress" }

-- one slot each. g = stat gains (before diminishing returns), perf = work points, money in rupees
M.ACTIONS = {
	{ id = "work", name = "Work", icon = "briefcase", perf = 1, stress = 3, line = "Put in a solid shift." },
	{ id = "hustle", name = "Hustle late", icon = "bolt", perf = 2, stress = 8, g = { health = -1 }, line = "Stay late. Get noticed." },
	{ id = "gym", name = "Gym", icon = "gym", stress = -6, g = { health = 5, looks = 2 }, money = -300, line = "Lift, run, sweat it out." },
	{ id = "read", name = "Read", icon = "book", stress = -4, g = { intel = 4 }, line = "A book, a cafe, an afternoon." },
	{ id = "netflix", name = "Netflix", icon = "couch", stress = -10, line = "Do nothing. Guilt-free." },
	{ id = "friends", name = "Night out", icon = "bar", stress = -7, g = { charisma = 3, fame = 1 }, money = -3000, line = "Friends, drinks, stories." },
	{ id = "groom", name = "Look sharp", icon = "luxury", stress = -2, g = { looks = 3 }, money = -6000, line = "Haircut, new clothes, skincare." },
	{ id = "hobby", name = "Hobbies", icon = "star", stress = -8, g = { charisma = 2 }, line = "Time for the things you love." },
	{ id = "network", name = "Chase media", icon = "news", stress = 6, g = { fame = 3, charisma = 2, rep = 1 }, line = "Events, panels, posts. Get seen." },
}
M.ACTION = {}
for _, a in ipairs(M.ACTIONS) do M.ACTION[a.id] = a end

M.FUNCTIONS = { "Marketing", "Sales", "HR", "Engineering" }
M.INDUSTRIES = {
	{ name = "IT services", pay = 1.0 }, { name = "Banking & finance", pay = 1.25 }, { name = "FMCG", pay = 1.0 },
	{ name = "Consulting", pay = 1.3 }, { name = "Media", pay = 0.85 }, { name = "Pharma", pay = 1.05 },
}
-- yearly pay in lakh at each rung (before the industry multiplier)
M.PAY = { 4, 6, 9, 13, 19, 27, 38, 55, 80, 150 }
M.TITLES = {
	Marketing = { "Marketing Trainee", "Marketing Executive", "Senior Marketing Executive", "Assistant Marketing Manager", "Marketing Manager",
		"Senior Marketing Manager", "AVP Marketing", "VP Marketing", "Head of Marketing", "Chief Marketing Officer" },
	Sales = { "Sales Trainee", "Sales Executive", "Senior Sales Executive", "Assistant Sales Manager", "Sales Manager",
		"Senior Sales Manager", "AVP Sales", "VP Sales", "Head of Sales", "Chief Sales Officer" },
	HR = { "HR Trainee", "HR Executive", "Senior HR Executive", "Assistant HR Manager", "HR Manager",
		"Senior HR Manager", "AVP HR", "VP HR", "Head of HR", "Chief People Officer" },
	Engineering = { "Graduate Engineer Trainee", "Software Engineer", "Senior Software Engineer", "Tech Lead", "Engineering Manager",
		"Senior Engineering Manager", "Director of Engineering", "VP Engineering", "Head of Engineering", "Chief Technology Officer" },
}
M.SHORT = { "Trainee", "Executive", "Senior Executive", "Asst Manager", "Manager", "Senior Manager", "AVP", "VP", "Head", "CXO" }

M.DEGREES = {
	{ name = "Regular college", intel = 0, edu = 30 },
	{ name = "Good college", intel = 5, edu = 50 },
	{ name = "Top college (IIT, SRCC, St. Stephen's tier)", intel = 10, edu = 75, rung = 1 },
	{ name = "Foreign degree", intel = 8, edu = 70, money = 0, fame = 5 },
}
-- postgrad (kept as MBAS so older saves keep their index)
M.MBAS = {
	{ name = "None", short = "", edu = 0 },
	{ name = "MBA", short = "MBA", bio = "an MBA", edu = 10, rung = 1, min_age = 24 },
	{ name = "Top MBA (IIM tier)", short = "MBA, IIM", bio = "an MBA from an IIM", edu = 25, rung = 2, min_age = 25, pay = 1.2 },
	{ name = "Master's in India", short = "Master's", bio = "a master's", edu = 12, rung = 1, min_age = 23, intel = 3 },
	{ name = "Master's abroad", short = "Master's abroad", bio = "a master's abroad", edu = 20, rung = 1, min_age = 24, pay = 1.1, fame = 3, charisma = 2 },
	{ name = "PhD", short = "PhD", bio = "a PhD", edu = 30, min_age = 27, intel = 8 },
}

M.SCHOOLS = {
	{ name = "Government school", s = { intel = 2 }, edu = 0, line = "a government school where you learnt to fight for every mark" },
	{ name = "Private school", s = {}, edu = 2, line = "a private school in South Delhi" },
	{ name = "Convent school", s = { charisma = 3 }, edu = 4, line = "a convent school, where the nuns made you speak properly" },
	{ name = "Boarding school", s = { charisma = 2, health = 2 }, edu = 5, line = "a boarding school in the hills, cold showers and lifelong friends" },
	{ name = "International school", s = { fame = 2, looks = 1 }, edu = 6, line = "an international school, IB diploma and summer camps abroad" },
}
M.FIELDS = {
	{ name = "Engineering", short = "B.Tech", s = { intel = 3 }, fn = "Engineering" },
	{ name = "Commerce", short = "B.Com", s = { intel = 1 }, fn = "Sales" },
	{ name = "Humanities", short = "BA", s = { charisma = 2 }, fn = "HR" },
	{ name = "Science", short = "B.Sc", s = { intel = 2 } },
	{ name = "Management", short = "BBA", s = { charisma = 1 }, fn = "Marketing" },
	{ name = "Design", short = "B.Des", s = { looks = 1, charisma = 1 }, fn = "Marketing" },
}

M.AMBITIONS = {
	{ id = "top", name = "Reach the top", line = "You want the corner office and the title that comes with it.", tip = "Promotions come a little easier." },
	{ id = "rich", name = "Get rich", line = "You want money. Enough to never think about it again.", tip = "Bigger raises." },
	{ id = "famous", name = "Get famous", line = "You want people to know your name.", tip = "Fame grows faster." },
	{ id = "one", name = "Find the one", line = "You want someone to come home to.", tip = "Good dates mean more to her." },
	{ id = "live", name = "Live it up", line = "You're here for a good time, not a long time.", tip = "Fun takes off more stress; two extra swipes a season." },
	{ id = "settle", name = "Settle down", line = "A home, a wife, Sunday lunches. That's the dream.", tip = "Family-minded women warm to you faster." },
}
M.AMBITION = {}
for _, a in ipairs(M.AMBITIONS) do M.AMBITION[a.id] = a end

-- hobbies: up to three. taste = which of her traits warm to it; s = what years of it did to you
M.HOBBIES = {
	{ id = "cricket", name = "Cricket", taste = { HOMELY = 2, BOLD = 1 }, s = { health = 2 } },
	{ id = "fitness", name = "Gym & fitness", taste = { SEDUCTIVE = 2, DRIVEN = 1 }, s = { health = 4, looks = 2 } },
	{ id = "reading", name = "Reading", taste = { NERDY = 3, SHY = 1 }, s = { intel = 4 } },
	{ id = "music", name = "Music & guitar", taste = { SWEET = 2, WILD = 1 }, s = { charisma = 2 } },
	{ id = "travel", name = "Travel", taste = { WILD = 3, BOLD = 1 }, s = { charisma = 1, fame = 1 } },
	{ id = "cooking", name = "Cooking", taste = { HOMELY = 3, SWEET = 1 }, s = {} },
	{ id = "gaming", name = "Gaming", taste = { WITTY = 2, NERDY = 1, DRIVEN = -1 }, s = {} },
	{ id = "chess", name = "Chess", taste = { NERDY = 2, DRIVEN = 1 }, s = { intel = 3 } },
	{ id = "dancing", name = "Dancing", taste = { SEDUCTIVE = 2, WILD = 2 }, s = { charisma = 3, looks = 1 } },
	{ id = "comedy", name = "Stand-up comedy", taste = { WITTY = 3 }, s = { charisma = 3 } },
	{ id = "trekking", name = "Trekking", taste = { WILD = 2, BOLD = 1 }, s = { health = 3 } },
	{ id = "photo", name = "Photography", taste = { WILD = 1, SWEET = 1, NERDY = 1 }, s = { fame = 2 } },
	{ id = "investing", name = "Startups & investing", taste = { DRIVEN = 3, SEDUCTIVE = 1 }, s = { intel = 1 } },
	{ id = "poetry", name = "Poetry", taste = { SWEET = 2, SHY = 1, NERDY = 1 }, s = { charisma = 1 } },
}
M.HOBBY = {}
for _, h in ipairs(M.HOBBIES) do M.HOBBY[h.id] = h end

-- heights in inches
function M.height(inches)
	return math.floor(inches / 12) .. "'" .. (inches % 12) .. "\""
end
M.VIBES = {
	{ name = "Gym rat", s = { health = 70, looks = 60 } },
	{ name = "Bookworm", s = { intel = 72 } },
	{ name = "Party animal", s = { charisma = 66, fame = 25 } },
	{ name = "Charmer", s = { looks = 62, charisma = 62 } },
	{ name = "All-rounder", s = { health = 56, looks = 56, intel = 56, charisma = 56 } },
}

-- your three dating-profile photos, picked from these (taste: which of her traits warm to it)
M.PHOTOS = {
	{ id = "cool", name = "Cool shades", taste = { BOLD = 2, SEDUCTIVE = 2, WILD = 1 } },
	{ id = "nerdy", name = "Glasses and books", taste = { NERDY = 3, SHY = 1 } },
	{ id = "gym", name = "Gym mirror", taste = { SEDUCTIVE = 2, BOLD = 1, SHY = -1, NERDY = -1 } },
	{ id = "travel", name = "On a mountain", taste = { WILD = 3, BOLD = 1 } },
	{ id = "suited", name = "Sharp suit", taste = { DRIVEN = 3, SEDUCTIVE = 1 }, sugar = true },
	{ id = "dog", name = "With a dog", taste = { SWEET = 3, HOMELY = 1, SHY = 1 } },
	{ id = "guitar", name = "Playing guitar", taste = { WILD = 1, SWEET = 2, WITTY = 1 } },
	{ id = "cooking", name = "Cooking", taste = { HOMELY = 3, SWEET = 1 } },
}
M.PHOTO = {}
for _, p in ipairs(M.PHOTOS) do M.PHOTO[p.id] = p end

M.CHAOS = { "Calm", "Normal", "Wild" }

return M
