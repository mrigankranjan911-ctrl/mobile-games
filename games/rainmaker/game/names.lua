-- Fictional names: people, client companies, startups, investors. No real people or firms.
local U = require("game.util")
local M = {}

-- region -> { male first names, female first names, surnames }
M.REGIONS = {
	punjabi = { { "Harpreet", "Gurpreet", "Manpreet", "Jaskaran", "Arjun", "Karan", "Rohit", "Navdeep", "Simran", "Varun", "Angad", "Kabir" },
		{ "Simran", "Harleen", "Jasmine", "Navneet", "Mehak", "Gurleen", "Prabhjot", "Ishita" },
		{ "Sandhu", "Gill", "Grewal", "Bajwa", "Sethi", "Malhotra", "Kapoor", "Khanna", "Arora", "Ahluwalia", "Chadha", "Bedi" } },
	delhi = { { "Rahul", "Amit", "Vikram", "Siddharth", "Aditya", "Nikhil", "Gaurav", "Saurabh", "Ankit", "Kunal", "Rohan", "Vivek" },
		{ "Neha", "Priya", "Shreya", "Ananya", "Pooja", "Ritika", "Divya", "Aditi" },
		{ "Sharma", "Gupta", "Verma", "Agarwal", "Jain", "Saxena", "Srivastava", "Mathur", "Bansal", "Goel", "Mittal", "Tandon" } },
	bihari = { { "Abhishek", "Rajesh", "Manish", "Prakash", "Ravi", "Sanjeev", "Alok", "Ashutosh" },
		{ "Swati", "Kumari", "Anjali", "Shweta", "Nidhi" },
		{ "Sinha", "Jha", "Mishra", "Thakur", "Pandey", "Choudhary", "Prasad", "Tiwari" } },
	bengali = { { "Arnab", "Sourav", "Debashish", "Abhijit", "Sayan", "Indranil", "Rajat", "Subhajit" },
		{ "Paromita", "Rituparna", "Sreya", "Moumita", "Tanushree" },
		{ "Banerjee", "Chatterjee", "Mukherjee", "Ghosh", "Bose", "Sen", "Das", "Dutta" } },
	marathi = { { "Aniket", "Sameer", "Rohit", "Tejas", "Omkar", "Ninad", "Prasad", "Shantanu" },
		{ "Gauri", "Sayali", "Prajakta", "Rucha", "Mrunal" },
		{ "Kulkarni", "Deshpande", "Joshi", "Patil", "Gokhale", "Bhosale", "Pawar", "Apte" } },
	gujarati = { { "Hardik", "Parth", "Chirag", "Nirav", "Jignesh", "Dhruv", "Hitesh", "Kunal" },
		{ "Khushbu", "Dhara", "Hetal", "Riddhi", "Krupa" },
		{ "Patel", "Shah", "Mehta", "Desai", "Parikh", "Trivedi", "Modi", "Thakkar" } },
	tamil = { { "Karthik", "Arvind", "Senthil", "Ramesh", "Vignesh", "Balaji", "Prakash", "Harish" },
		{ "Lakshmi", "Divya", "Meenakshi", "Aishwarya", "Kavya" },
		{ "Iyer", "Subramanian", "Raghavan", "Krishnan", "Venkatesh", "Natarajan", "Sundaram", "Ramaswamy" } },
	telugu = { { "Srinivas", "Venkat", "Praveen", "Sai", "Kiran", "Ravi", "Mahesh", "Naveen" },
		{ "Sravani", "Lavanya", "Sirisha", "Haritha", "Keerthi" },
		{ "Reddy", "Rao", "Naidu", "Chowdary", "Varma", "Raju", "Murthy", "Prasad" } },
	kannada = { { "Darshan", "Raghav", "Chethan", "Sudeep", "Pradeep", "Manjunath", "Suhas", "Vinay" },
		{ "Deepika", "Sahana", "Bhavana", "Rashmi", "Spoorthi" },
		{ "Gowda", "Hegde", "Shetty", "Rao", "Bhat", "Kamath", "Nayak", "Shenoy" } },
	malayali = { { "Anoop", "Arun", "Jithin", "Vishnu", "Sreejith", "Rahul", "Nikhil", "Akhil" },
		{ "Anjali", "Meera", "Parvathy", "Aswathy", "Reshma" },
		{ "Nair", "Menon", "Pillai", "Kurup", "Varghese", "Thomas", "Panicker", "Namboodiri" } },
	northeast = { { "Tenzing", "Bikram", "Rohan", "Lalit", "Kevin", "Dorjee" },
		{ "Sanjana", "Lalremsiami", "Bidisha", "Pema" },
		{ "Singha", "Barua", "Gogoi", "Bhutia", "Sangma", "Lalthan" } },
}
local REG_NCR = { { "punjabi", 3 }, { "delhi", 4 }, { "bihari", 2 }, { "bengali", 1 }, { "marathi", 1 }, { "gujarati", 1 },
	{ "tamil", 1 }, { "telugu", 1 }, { "kannada", 1 }, { "malayali", 1 }, { "northeast", 1 } }

-- a person's name; sex "m"/"f"; region optional
function M.person(sex, region)
	region = region or U.wpick(REG_NCR)
	local r = M.REGIONS[region]
	local first = U.pick(sex == "f" and r[2] or r[1])
	return first .. " " .. U.pick(r[3]), region
end

-- client companies (fictional). industry -> name parts
M.INDUSTRIES = {
	{ id = "bank", name = "Banking & Insurance", parts = { "Bharat", "Pragati", "Sanchay", "Kosh", "Vishwas", "Suraksha" }, tails = { "Bank", "Finance", "Insurance", "Capital", "Credit" } },
	{ id = "telecom", name = "Telecom & Media", parts = { "Tarang", "Sanchar", "Dhwani", "Kiran", "Vani" }, tails = { "Telecom", "Networks", "Media", "Broadcast" } },
	{ id = "retail", name = "Retail & Consumer", parts = { "Bazaar", "Anand", "Sukh", "Rasoi", "Haat", "Ghar" }, tails = { "Retail", "Foods", "Consumer", "Stores", "Brands" } },
	{ id = "mfg", name = "Manufacturing & Auto", parts = { "Ispat", "Yantra", "Shakti", "Chakra", "Vahan", "Loha" }, tails = { "Motors", "Industries", "Engineering", "Auto", "Steel" } },
	{ id = "pharma", name = "Pharma & Health", parts = { "Arogya", "Sanjeevani", "Ayush", "Jeevan", "Dhanvantari" }, tails = { "Pharma", "Healthcare", "Life Sciences", "Hospitals" } },
	{ id = "logistics", name = "Logistics & Travel", parts = { "Gati", "Raah", "Safar", "Disha", "Pankh" }, tails = { "Logistics", "Express", "Airways", "Mobility" } },
	{ id = "psu", name = "Public Sector", parts = { "Rashtriya", "National", "Bharat", "Kendriya", "Rajya" }, tails = { "Power Corporation", "Petroleum Ltd", "Rail Corporation", "Gas Ltd", "Mining Ltd" } },
	{ id = "gcc", name = "Global Capability Centres", parts = { "Northwind", "Bluegate", "Silverline", "Crestwood", "Harbor", "Summit" }, tails = { "Global Services", "Technology Centre", "India GCC", "Digital Hub" } },
	{ id = "tech", name = "Internet & Tech", parts = { "Zippy", "Kart", "Paisa", "Swift", "Cloudnine", "Desi" }, tails = { "Labs", "Technologies", "Pay", "Commerce", "Apps" } },
}
function M.industry(id) for _, i in ipairs(M.INDUSTRIES) do if i.id == id then return i end end end
local used = {}
function M.reset() used = {} end
function M.mark_used(n) used[n] = true end
local function unique(fn)
	for _ = 1, 40 do
		local n = fn()
		if not used[n] then used[n] = true; return n end
	end
	local n = fn() .. " " .. math.random(2, 9)
	used[n] = true
	return n
end
function M.client(ind) return unique(function() return U.pick(ind.parts) .. " " .. U.pick(ind.tails) end) end

local SU_A = { "Data", "Cloud", "Byte", "Neuro", "Quant", "Sutra", "Kavach", "Nimbus", "Vector", "Pixel", "Orbit", "Prism", "Tensor", "Mantra", "Zen", "Arka", "Vayu", "Agni", "Nova", "Helix" }
local SU_B = { "ly", "Labs", "Stack", "AI", "Works", "Hub", "Logic", "Mind", "Sense", "Forge", "Flow", "Grid", "Wise", "Shift", "Pulse" }
function M.startup() return unique(function() local a, b = U.pick(SU_A), U.pick(SU_B); return b == "ly" and (a .. "ly") or (a .. b) end) end


-- the West (US, UK, Australia): mixed names
M.WEST = {
	m = { "James", "Michael", "David", "Daniel", "Ryan", "Chris", "Matt", "Tom", "Oliver", "Jack", "Luis", "Carlos", "Marcus", "Andre", "Kevin", "Jason", "Ethan", "Noah", "Liam", "Sam", "Hiro", "Wei", "Arjun", "Omar" },
	f = { "Emily", "Sarah", "Jessica", "Olivia", "Sophie", "Charlotte", "Emma", "Grace", "Isabella", "Mia", "Chloe", "Zoe", "Hannah", "Lucy", "Maria", "Sofia", "Camila", "Aaliyah", "Jasmine", "Mei", "Yuna", "Priya", "Layla", "Amelia", "Ava", "Ella", "Ruby", "Scarlett" },
	s = { "Smith", "Johnson", "Williams", "Brown", "Miller", "Davis", "Garcia", "Martinez", "Lopez", "Wilson", "Anderson", "Taylor", "Thomas", "Moore", "Clarke", "Hughes", "Walker", "Evans", "Kim", "Nguyen", "Chen", "Patel", "Cohen", "O'Brien", "Russo", "Papadopoulos", "Kowalski", "Okafor", "Washington", "Rossi" },
}
function M.west(sex) return U.pick(M.WEST[sex == "f" and "f" or "m"]) .. " " .. U.pick(M.WEST.s) end
function M.for_city(sex, city)
	local D = require("game.data")
	local c = D.city(city or "delhi")
	if c.country ~= "IN" then return M.west(sex) end
	local w = ({
		delhi = { { "punjabi", 3 }, { "delhi", 4 }, { "bihari", 2 }, { "bengali", 1 }, { "northeast", 1 }, { "marathi", 1 }, { "tamil", 1 } },
		mumbai = { { "marathi", 4 }, { "gujarati", 3 }, { "delhi", 1 }, { "punjabi", 1 }, { "bengali", 1 }, { "malayali", 1 }, { "tamil", 1 } },
		bengaluru = { { "kannada", 4 }, { "tamil", 2 }, { "telugu", 2 }, { "malayali", 2 }, { "delhi", 1 }, { "northeast", 1 }, { "bengali", 1 } },
	})[city] or REG_NCR
	return M.person(sex, U.wpick(w))
end
local GL_A = { "Harbor", "Summit", "Pinnacle", "Atlas", "Meridian", "Beacon", "Granite", "Evergreen", "Northstar", "Bluewater", "Ironbridge", "Westfield", "Crown", "Sterling", "Pacific", "Union" }
local GL_B = { "Bancorp", "Health", "Insurance", "Retail Group", "Logistics", "Media", "Energy", "Motors", "Foods", "Telecom", "Capital", "Pharma", "Airlines", "Holdings" }
function M.global_client() return unique(function() return U.pick(GL_A) .. " " .. U.pick(GL_B) end) end

-- a name that matches a face's ethnicity (see game.ethnames and the eth field of portraits)
local EN = require("game.ethnames")
local ALIAS = { british_indian = "indian", indian_am = "indian" }
function M.eth_name(eth, sex)
	eth = ALIAS[eth] or eth
	local g = EN[eth]
	local r = M.REGIONS[eth]
	return unique(function()
		if g then
			local first = (sex == "f" and g.f or g.m) or g.f or g.m
			return U.pick(first) .. " " .. U.pick(g.s)
		elseif r then
			return U.pick(sex == "f" and r[2] or r[1]) .. " " .. U.pick(r[3])
		end
		return M.person(sex)
	end)
end

-- investors: parody names, never the real firms
M.INVESTORS = {
	{ name = "Sequence Capital India", kind = "vc", stage = { 2, 4 }, cheque = { 300, 2500 } },
	{ name = "Axle Partners", kind = "vc", stage = { 2, 3 }, cheque = { 250, 1500 } },
	{ name = "Warpspeed Venture Partners", kind = "vc", stage = { 2, 4 }, cheque = { 300, 2500 } },
	{ name = "Plexus Venture Partners", kind = "vc", stage = { 2, 3 }, cheque = { 200, 1200 } },
	{ name = "Altitude Capital", kind = "vc", stage = { 2, 3 }, cheque = { 200, 1000 } },
	{ name = "Kalari Ventures", kind = "vc", stage = { 1, 3 }, cheque = { 100, 800 } },
	{ name = "Bloom Seed Fund", kind = "seed", stage = { 1, 2 }, cheque = { 50, 400 } },
	{ gl = true, name = "Panther Global", kind = "growth", stage = { 3, 5 }, cheque = { 1500, 12000 } },
	{ gl = true, name = "HardBank Vision Fund", kind = "growth", stage = { 4, 6 }, cheque = { 5000, 40000 } },
	{ gl = true, name = "Greystone Private Equity", kind = "pe", stage = { 5, 6 }, cheque = { 8000, 60000 } },
	{ gl = true, name = "General Pacific", kind = "growth", stage = { 4, 6 }, cheque = { 4000, 25000 } },
	{ gl = true, name = "KRR & Co.", kind = "pe", stage = { 5, 6 }, cheque = { 10000, 80000 } },
	{ name = "Indus Angels Network", kind = "angel", stage = { 0, 1 }, cheque = { 15, 150 } },
	{ name = "Mumbai Angel Collective", kind = "angel", stage = { 0, 1 }, cheque = { 15, 120 } },
	{ name = "Saraf Family Office", kind = "angel", stage = { 0, 2 }, cheque = { 25, 300 } },
	{ name = "Y Accelerate", kind = "seed", stage = { 1, 2 }, cheque = { 80, 400 }, gl = true },
	{ name = "Founders Fun", kind = "vc", stage = { 2, 3 }, cheque = { 400, 3000 }, gl = true },
	{ name = "Benchmarked Capital", kind = "vc", stage = { 3, 4 }, cheque = { 1500, 8000 }, gl = true },
	{ name = "Lightyear Ventures", kind = "vc", stage = { 3, 4 }, cheque = { 1500, 10000 }, gl = true },
	{ name = "Atlas Growth Partners", kind = "growth", stage = { 4, 6 }, cheque = { 6000, 50000 }, gl = true },
	{ name = "Thames Ventures", kind = "vc", stage = { 2, 3 }, cheque = { 300, 2500 }, gl = true },
	{ name = "Southern Cross Capital", kind = "vc", stage = { 3, 4 }, cheque = { 1000, 6000 }, gl = true },
	{ name = "Gulf Sovereign Fund", kind = "pe", stage = { 5, 6 }, cheque = { 20000, 150000 }, gl = true },
}

return M
