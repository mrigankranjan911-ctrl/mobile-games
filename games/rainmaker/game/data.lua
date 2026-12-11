-- Static tables: education, titles, places, roles, offerings, milestones.
local M = {}

-- THE JANTA SWITCH. false = the owner's version (everything in). true = the public, U/A-level cut:
-- no nights, no pregnancies outside marriage, no affairs with married women, no flings, mistresses
-- or hidden children. Every mature feature checks this (romance.mature()); the janta build sets it.
M.JANTA = os and os.getenv and os.getenv("RAINMAKER_JANTA") == "1" or false

M.SKILLS = { "product", "sales", "marketing", "finance", "people" }
M.SKILL_NAME = { product = "Product & Tech", sales = "Sales", marketing = "Marketing", finance = "Finance", people = "Leadership" }

-- the beginning: each choice adds to starting stats; nothing ever blocks a path
M.SCHOOL = {
	{ id = "govt", name = "Government school", desc = "Scrappy and grounded.", fx = { people = 4, charisma = 2 } },
	{ id = "private", name = "Private school", desc = "English-medium, a decent network.", fx = { network = 4, charisma = 3 } },
	{ id = "elite", name = "Elite boarding school", desc = "Doon-style polish and old-boy contacts.", fx = { network = 9, charisma = 6 } },
}
M.UG = {
	{ id = "btech", name = "BTech", desc = "Engineering: strong on product.", fx = { product = 16, finance = 3 } },
	{ id = "bcom", name = "BCom", desc = "Commerce: numbers come easy.", fx = { finance = 14, sales = 4 } },
	{ id = "bba", name = "BBA", desc = "Business basics: sales and marketing.", fx = { sales = 8, marketing = 8 } },
	{ id = "bsc", name = "BSc", desc = "Science: analytical, some tech.", fx = { product = 9, finance = 6 } },
	{ id = "ba", name = "BA", desc = "Humanities: you can talk and write.", fx = { marketing = 8, people = 5, charisma = 5 } },
}
M.UG_TIER = {
	{ id = "t3", name = "Indian Tier 3", desc = "You had to fight for everything.", fx = { people = 3 }, salary = 1.0 },
	{ id = "t2", name = "Indian Tier 2", desc = "A solid name on the CV.", fx = { network = 4, product = 2, finance = 2 }, salary = 1.15 },
	{ id = "t1", name = "Indian Tier 1", desc = "IIT/SRCC-class. Recruiters notice.", fx = { network = 9, product = 5, finance = 5, charisma = 2 }, salary = 1.5 },
	{ id = "foreign", name = "Foreign university", desc = "Global exposure and polish.", fx = { network = 7, charisma = 7, marketing = 4 }, salary = 1.35 },
}
M.MBA = {
	{ id = "none", name = "No MBA", desc = "Straight into work at 22.", fx = {}, age = 0, title = 1 },
	{ id = "t2", name = "MBA, Indian Tier 2", desc = "Two years, a jump to Associate.", fx = { sales = 8, finance = 8, network = 5 }, age = 3, title = 2 },
	{ id = "t1", name = "MBA, Indian Tier 1", desc = "IIM-class. You start as a Manager.", fx = { sales = 13, finance = 13, people = 7, network = 12, charisma = 3 }, age = 3, title = 3, salary = 1.25 },
	{ id = "foreign", name = "MBA, top foreign school", desc = "Wharton-class. Manager, with a global rolodex.", fx = { sales = 12, finance = 11, marketing = 10, network = 14, charisma = 8 }, age = 4, title = 3, salary = 1.4 },
}

-- corporate ladder at Saptarishi Infotech (salary: lakh a year)
M.TITLES = {
	{ name = "Analyst", salary = 6, min_q = 4 },
	{ name = "Associate", salary = 12, min_q = 4 },
	{ name = "Manager", salary = 24, min_q = 6 },
	{ name = "Senior Manager", salary = 36, min_q = 6 },
	{ name = "Director", salary = 55, min_q = 8 },
	{ name = "Vice President", salary = 85, min_q = 8 },
	{ name = "Senior Vice President", salary = 140, min_q = 8 },
	{ name = "Chief Growth Officer", salary = 250, min_q = 12 },
	{ name = "Chief Executive Officer", salary = 600, min_q = 99 },
}
M.FIRM = "Saptarishi Infotech"

-- eight slots a quarter
M.SLOTS = { "Early morning", "Morning", "Midday", "Afternoon", "Late afternoon", "Evening", "Night", "Late night" }
M.SLOT_COUNT = #M.SLOTS
M.PERF_TARGET = 6      -- performance points a quarter that "meet expectations" at the job

-- the city map: same 3x4 layout in every city (matches art pack v1)
M.PLACES = {
	{ id = "landmark", name = "Landmark", icon = "landmark", col = 1, row = 1 },
	{ id = "district", name = "Business district", icon = "district", col = 2, row = 1 },
	{ id = "conference", name = "Convention Centre", icon = "conference", col = 3, row = 1 },
	{ id = "campus", name = "Campus", icon = "campus", col = 1, row = 2 },
	{ id = "office", name = "Office", icon = "office", col = 2, row = 2 },
	{ id = "golf", name = "Golf Club", icon = "golf", col = 3, row = 2 },
	{ id = "gym", name = "Gym", icon = "gym", col = 1, row = 3 },
	{ id = "bar", name = "Lounge Bar", icon = "bar", col = 2, row = 3 },
	{ id = "restaurant", name = "Restaurant", icon = "restaurant", col = 3, row = 3 },
	{ id = "airport", name = "Airport", icon = "airport", col = 1, row = 4 },
	{ id = "home", name = "Home", icon = "home", col = 2, row = 4 },
	{ id = "luxury", name = "Luxury Mile", icon = "luxury", col = 3, row = 4 },
}
function M.place(id) for _, p in ipairs(M.PLACES) do if p.id == id then return p end end end

-- staff roles; bands: { junior, mid, senior, leader } salary ranges in lakh a year
M.ROLES = {
	eng = { name = "Engineer", plural = "Engineers", bands = { { 6, 10 }, { 12, 20 }, { 22, 38 }, { 42, 75 } } },
	pm = { name = "Product Manager", plural = "Product", bands = { { 10, 15 }, { 18, 30 }, { 32, 50 }, { 55, 95 } } },
	sales = { name = "Salesperson", plural = "Sales", bands = { { 8, 13 }, { 16, 28 }, { 32, 55 }, { 65, 140 } } },
	mkt = { name = "Marketer", plural = "Marketing", bands = { { 6, 10 }, { 12, 20 }, { 24, 40 }, { 48, 85 } } },
	fin = { name = "Finance", plural = "Finance", bands = { { 6, 10 }, { 12, 20 }, { 24, 45 }, { 60, 120 } } },
	csm = { name = "Customer Success Manager", plural = "Customer Success", bands = { { 8, 12 }, { 14, 24 }, { 26, 45 }, { 50, 100 } } },
}
-- the leadership team (0.5.0): one seat each, hired through an executive search
M.ROLES.cro = { name = "Chief Revenue Officer", plural = "Revenue", exec = true, short = "CRO" }
M.ROLES.cto = { name = "Chief Technology Officer", plural = "Technology", exec = true, short = "CTO" }
M.ROLES.cco = { name = "Chief Customer Officer", plural = "Customers", exec = true, short = "CCO" }
M.ROLES.chro = { name = "Chief HR Officer", plural = "People", exec = true, short = "CHRO" }
M.ROLES.cos = { name = "Chief of Staff", plural = "Your office", exec = true, short = "Chief of Staff" }
M.ROLES.ceo = { name = "Chief Executive Officer", plural = "Leadership", exec = true, short = "CEO" }
M.ROLE_ORDER = { "eng", "pm", "sales", "csm", "mkt", "fin" }
M.EXEC_ORDER = { "cos", "cro", "cto", "cco", "chro", "ceo" }
M.EXEC_JOB = {
	cos = "Runs your office: briefs you every quarter on your leaders, where the big deals are brewing and who you should see.",
	cro = "Owns revenue: routes every deal to the right salesperson, wins big accounts personally, and tells you when to hire or cut sales headcount.",
	cto = "Owns engineering: puts engineers where the work is, keeps products ahead of the market and delivery sharp, and asks for the people he needs.",
	cco = "Owns customers: runs the CSMs, protects renewals, and tells you when to add or remove CSMs.",
	chro = "Owns people: morale, pay, retention and payroll. Talks resigning people round and flags who is underpaid.",
	ceo = "Runs the company so you can be its Chairman: takes your leaders' routine papers himself, opens big accounts, and brings you only the big calls and the deals worth your time.",
}
M.EXEC_STAFF = { cos = 15, cro = 30, cto = 30, cco = 30, chro = 30, ceo = 40 }   -- team size before each seat makes sense
-- what kind of leader: how they help, and how they go wrong
M.EXEC_TRAITS = {
	{ id = "operator", name = "Operator", text = "Runs a tight ship. Steady, reliable results.", fx = 1.1, poach = 1 },
	{ id = "rainmaker", name = "Rainmaker", text = "Brings in business and contacts of their own.", fx = 1.0, poach = 1.3, deals = 1.6 },
	{ id = "visionary", name = "Visionary", text = "Big ideas. Sometimes too big: recommendations can overreach.", fx = 1.05, poach = 1.1, err = 1.6 },
	{ id = "politician", name = "Politician", text = "Brilliant at managing up. The team is less sure.", fx = 0.95, poach = 1, morale = -3, err = 1.3 },
	{ id = "loyal", name = "Loyal", text = "Won't be poached. Not flashy.", fx = 0.95, poach = 0.25 },
	{ id = "mercenary", name = "Mercenary", text = "Very good, and knows it. Rivals call every quarter.", fx = 1.15, poach = 2.6 },
	{ id = "cautious", name = "Cautious", text = "Never makes a reckless call; never a bold one either.", fx = 0.95, poach = 0.8, err = 0.5 },
}
function M.trait(id) for _, t in ipairs(M.EXEC_TRAITS) do if t.id == id then return t end end return M.EXEC_TRAITS[1] end
M.CSM_BOOK = 1000          -- each CSM looks after about ₹10 Cr a year of accounts (lakh)
M.PM_COVER = 6             -- each product manager covers about six engineers
M.LEVEL_NAME = { "Junior", "Mid-level", "Senior", "Leader" }

-- What your company can sell (0.5.0: six practices, 24 services lines and 12 products).
-- kind: services (people billed monthly) or product (licences, billed yearly or quarterly).
-- prem: services rate premium for specialist work; lic: price per licence a year in India (lakh).
-- The first twelve ids are the original catalogue and keep their ids for old saves.
M.OFFERINGS = {
	{ id = "svc_data", kind = "services", cat = "data", name = "Data engineering services" },
	{ id = "svc_cloud", kind = "services", cat = "cloud", name = "Cloud migration" },
	{ id = "svc_sec", kind = "services", cat = "security", name = "Security operations (SOC)" },
	{ id = "svc_erp", kind = "services", cat = "erp", name = "ERP implementation" },
	{ id = "svc_ai", kind = "services", cat = "ai", name = "AI implementation" },
	{ id = "svc_digital", kind = "services", cat = "digital", name = "Apps & digital builds" },
	{ id = "prd_data", kind = "product", cat = "data", name = "Analytics platform", lic = 0.09 },
	{ id = "prd_cloud", kind = "product", cat = "cloud", name = "Cloud cost optimiser", lic = 0.07 },
	{ id = "prd_sec", kind = "product", cat = "security", name = "Threat monitoring", lic = 0.1 },
	{ id = "prd_erp", kind = "product", cat = "erp", name = "Finance-ops add-on", lic = 0.12 },
	{ id = "prd_ai", kind = "product", cat = "ai", name = "AI copilot for operations", lic = 0.14 },
	{ id = "prd_digital", kind = "product", cat = "digital", name = "Commerce app platform", lic = 0.08 },
	-- data & analytics
	{ id = "svc_bi", kind = "services", cat = "data", name = "BI & reporting" },
	{ id = "svc_dgov", kind = "services", cat = "data", name = "Data governance & quality", prem = 1.1 },
	{ id = "svc_lake", kind = "services", cat = "data", name = "Data platform modernisation", prem = 1.15 },
	{ id = "prd_catalog", kind = "product", cat = "data", name = "Data catalogue", lic = 0.06 },
	-- cloud & devops
	{ id = "svc_cops", kind = "services", cat = "cloud", name = "Cloud managed operations" },
	{ id = "svc_devops", kind = "services", cat = "cloud", name = "DevOps & platform engineering", prem = 1.1 },
	{ id = "svc_dr", kind = "services", cat = "cloud", name = "Backup & disaster recovery" },
	{ id = "prd_k8s", kind = "product", cat = "cloud", name = "Container platform", lic = 0.08 },
	-- cybersecurity
	{ id = "svc_iam", kind = "services", cat = "security", name = "Identity & access management", prem = 1.1 },
	{ id = "svc_vapt", kind = "services", cat = "security", name = "Penetration testing", prem = 1.15 },
	{ id = "svc_grc", kind = "services", cat = "security", name = "Governance, risk & compliance", prem = 1.2 },
	{ id = "prd_idg", kind = "product", cat = "security", name = "Identity governance", lic = 0.11 },
	-- ERP & enterprise apps
	{ id = "svc_s4", kind = "services", cat = "erp", name = "S/4HANA migration", prem = 1.25 },
	{ id = "svc_ams", kind = "services", cat = "erp", name = "ERP managed services (AMS)" },
	{ id = "svc_crm", kind = "services", cat = "erp", name = "CRM implementation", prem = 1.1 },
	{ id = "prd_access", kind = "product", cat = "erp", name = "Access-risk analyser", lic = 0.15 },
	-- AI & automation
	{ id = "svc_genai", kind = "services", cat = "ai", name = "GenAI agents & copilots", prem = 1.25 },
	{ id = "svc_mlops", kind = "services", cat = "ai", name = "MLOps", prem = 1.15 },
	{ id = "svc_rpa", kind = "services", cat = "ai", name = "Process automation" },
	{ id = "prd_agents", kind = "product", cat = "ai", name = "Agent platform", lic = 0.16 },
	-- digital
	{ id = "svc_mobile", kind = "services", cat = "digital", name = "Mobile apps" },
	{ id = "svc_cx", kind = "services", cat = "digital", name = "Customer experience & design", prem = 1.05 },
	{ id = "svc_commerce", kind = "services", cat = "digital", name = "Commerce builds" },
	{ id = "prd_engage", kind = "product", cat = "digital", name = "Customer engagement hub", lic = 0.07 },
}
local SX = require("game.sectors")
-- 0.7.0: the other sectors' offerings too (game/sectors.lua)
function M.offering(id)
	for _, o in ipairs(M.OFFERINGS) do if o.id == id then return o end end
	return SX.offering(id)
end
-- what a company in a sector can sell
function M.offerings_of(sector)
	if not sector or sector == "it" then return M.OFFERINGS end
	local s = SX.get(sector)
	return s and s.offerings or {}
end
-- Offerings that stitch together into a platform (forward and backward integrations). A deal that
-- bundles linked offerings is worth more and holds on to the client longer.
M.LINKS = {
	-- data
	{ "svc_data", "prd_data" }, { "svc_data", "svc_lake" }, { "svc_lake", "prd_catalog" }, { "svc_dgov", "prd_catalog" },
	{ "svc_bi", "prd_data" }, { "svc_dgov", "svc_lake" },
	-- cloud
	{ "svc_cloud", "svc_cops" }, { "svc_cloud", "svc_dr" }, { "svc_devops", "prd_k8s" }, { "svc_cops", "prd_cloud" }, { "svc_cloud", "prd_k8s" },
	-- security
	{ "svc_sec", "prd_sec" }, { "svc_iam", "prd_idg" }, { "svc_grc", "prd_idg" }, { "svc_vapt", "svc_sec" }, { "svc_grc", "svc_sec" },
	-- ERP
	{ "svc_s4", "svc_ams" }, { "svc_s4", "prd_access" }, { "svc_grc", "prd_access" }, { "svc_erp", "prd_erp" }, { "svc_s4", "prd_erp" },
	{ "svc_erp", "svc_ams" }, { "svc_crm", "prd_engage" },
	-- AI
	{ "svc_genai", "prd_agents" }, { "svc_mlops", "prd_ai" }, { "svc_ai", "prd_ai" }, { "svc_rpa", "prd_agents" }, { "svc_genai", "svc_mlops" },
	-- digital
	{ "svc_mobile", "svc_cx" }, { "svc_commerce", "prd_digital" }, { "svc_cx", "prd_engage" }, { "svc_digital", "svc_mobile" },
	-- across practices
	{ "svc_lake", "svc_genai" }, { "prd_data", "prd_ai" }, { "svc_cloud", "svc_lake" }, { "svc_cloud", "svc_sec" }, { "svc_s4", "svc_cloud" },
	{ "prd_agents", "svc_cops" }, { "prd_engage", "prd_ai" }, { "svc_iam", "svc_cloud" },
}
local LINKED = {}
local ALL_LINKS = {}
for _, l in ipairs(M.LINKS) do table.insert(ALL_LINKS, l) end
for _, l in ipairs(SX.all_links()) do table.insert(ALL_LINKS, l) end
for _, l in ipairs(ALL_LINKS) do
	LINKED[l[1]] = LINKED[l[1]] or {}; LINKED[l[2]] = LINKED[l[2]] or {}
	LINKED[l[1]][l[2]] = true; LINKED[l[2]][l[1]] = true
end
function M.linked(a, b) return LINKED[a] ~= nil and LINKED[a][b] == true end
function M.links_of(a) local out = {} for b in pairs(LINKED[a] or {}) do table.insert(out, b) end table.sort(out) return out end
-- licences a client of each size buys (a product deal = licences x price per licence x years)
M.LICENCES = { sme = { 15, 60 }, mid = { 60, 250 }, large = { 250, 1200 }, ent = { 900, 5000 } }
-- big clients run multi-year RFPs: the chance a new deal is one, and its length in months
M.RFP = { large = { 0.4, 24, 36 }, ent = { 0.7, 36, 60 } }

-- client size tiers: rate per engineer-month (lakh), months, FTE, deal difficulty, payment terms, subscription a year
M.SIZES = {
	{ id = "sme", name = "SME", rate = { 1.5, 2.1 }, months = { 6, 12 }, fte = { 1, 3 }, diff = 0.75, net = 1, sub = { 6, 15 } },
	{ id = "mid", name = "Mid-market", rate = { 1.8, 2.5 }, months = { 9, 18 }, fte = { 2, 6 }, diff = 1.0, net = 2, sub = { 15, 40 } },
	{ id = "large", name = "Large", rate = { 2.2, 2.9 }, months = { 12, 24 }, fte = { 5, 15 }, diff = 1.35, net = 2, sub = { 35, 90 } },
	{ id = "ent", name = "Enterprise", rate = { 2.5, 3.3 }, months = { 18, 36 }, fte = { 12, 40 }, diff = 1.75, net = 3, sub = { 80, 250 } },
}
function M.size(id) for _, s in ipairs(M.SIZES) do if s.id == id then return s end end end

M.STAGES = { "Lead", "Qualified", "Discovery", "RFP / POC", "Proposal", "Won" }

-- office: seats and monthly rent (lakh)
M.OFFICES = {
	{ name = "Co-working desks", seats = 8, rent_seat = 0.09, rent = 0 },
	{ name = "Small office, Udyog Vihar", seats = 30, rent = 2.8 },
	{ name = "Floor in Cyber City", seats = 120, rent = 11 },
	{ name = "Campus in Golf Course Road", seats = 600, rent = 45 },
}

-- funding rounds
M.ROUNDS = { [0] = "Friends & family", "Angel", "Seed", "Series A", "Series B", "Series C", "Growth / PE" }

-- milestones: id -> { text, xp }
M.MILESTONES = {
	comeback = { "One who walked away came back", 60 },
	first_review = { "First appraisal", 40 },
	promo_1 = { "First promotion", 80 },
	title_manager = { "Became a Manager", 60 },
	title_director = { "Became a Director", 120 },
	title_vp = { "Became a Vice President", 180 },
	title_cxo = { "Reached the C-suite", 300 },
	title_ceo = { "CEO of " .. M.FIRM, 600 },
	founded = { "Founded your company", 150 },
	first_hire = { "First hire", 40 },
	staff_10 = { "10 employees", 80 },
	staff_50 = { "50 employees", 160 },
	staff_100 = { "100 employees", 240 },
	staff_500 = { "500 employees", 400 },
	first_lead = { "First lead", 20 },
	first_rfp = { "First RFP or POC", 40 },
	first_contract = { "First contract", 120 },
	contract_10 = { "10th contract", 160 },
	contract_50 = { "50th contract", 300 },
	contract_100 = { "100th contract", 450 },
	big_deal = { "First ₹10 Cr deal", 200 },
	rev_1cr = { "₹1 Cr in revenue", 100 },
	rev_10cr = { "₹10 Cr in revenue", 200 },
	rev_100cr = { "₹100 Cr in revenue", 350 },
	rev_1000cr = { "₹1,000 Cr in revenue", 600 },
	profit_q = { "First profitable quarter", 120 },
	first_round = { "First funding round", 150 },
	series_a = { "Raised a Series A", 200 },
	series_b = { "Raised a Series B", 260 },
	series_c = { "Raised a Series C", 320 },
	val_100cr = { "Valued at ₹100 Cr", 150 },
	val_1000cr = { "Valued at ₹1,000 Cr", 300 },
	unicorn = { "Unicorn: valued at $1 billion", 800 },
	networth_1cr = { "Personal net worth ₹1 Cr", 80 },
	networth_100cr = { "Personal net worth ₹100 Cr", 300 },
	contacts_25 = { "25 contacts in your rolodex", 50 },
	contacts_100 = { "100 contacts in your rolodex", 150 },
	first_panel = { "Spoke on your first panel", 40 },
	press = { "First press interview", 40 },
}
M.USD = 85    -- rupees per dollar

-- cities: same 3x4 map layout everywhere. svc / prd: what clients there pay for the same services
-- or software, against Delhi; wage: what local hires cost against Delhi; fly: one-way fare (lakh).
-- Pricing (0.5.0, from desk research, Dec 2026): Indian IT bills US clients ~$25-45/hr offshore at
-- small firms and $50-99/hr at the majors, with onshore work $100-300/hr, against roughly
-- Rs 1.5-3.3 lakh per engineer-month at home: 3-5x. Indian B2B software buyers pay 50-70% less than
-- US or EU buyers for the same product (2-3.5x); the UK and Europe sit a little under the US,
-- Australia a little under that. Big enterprises abroad also take a share of onshore staff (+10%).
M.CITIES = {
	{ id = "delhi", name = "Delhi NCR", country = "IN", landmark = "India Gate", district = "Cyber City", rate = 1, svc = 1, prd = 1, wage = 1, fly = 0, clients = 55, flag = "India" },
	{ id = "bengaluru", name = "Bengaluru", country = "IN", landmark = "Vidhana Soudha", district = "Whitefield", rate = 1.05, svc = 1.05, prd = 1.05, wage = 1.05, fly = 0.12, clients = 40, flag = "India" },
	{ id = "mumbai", name = "Mumbai", country = "IN", landmark = "CSMT", district = "BKC", rate = 1.1, svc = 1.1, prd = 1.1, wage = 1.1, fly = 0.1, clients = 40, flag = "India" },
	{ id = "sanfrancisco", name = "San Francisco", country = "US", landmark = "Golden Gate", district = "SoMa", rate = 3.8, svc = 3.8, prd = 3.5, wage = 2.6, fly = 1.1, clients = 30, flag = "USA" },
	{ id = "losangeles", name = "Los Angeles", country = "US", landmark = "Griffith Observatory", district = "Century City", rate = 3.5, svc = 3.5, prd = 3.3, wage = 2.4, fly = 1.1, clients = 24, flag = "USA" },
	{ id = "newyork", name = "New York", country = "US", landmark = "Empire State", district = "Midtown", rate = 4.0, svc = 4.0, prd = 3.6, wage = 2.7, fly = 1.0, clients = 34, flag = "USA" },
	{ id = "london", name = "London", country = "UK", landmark = "Big Ben", district = "Canary Wharf", rate = 3.3, svc = 3.3, prd = 3.1, wage = 2.3, fly = 0.8, clients = 30, flag = "UK" },
	{ id = "melbourne", name = "Melbourne", country = "AU", landmark = "Flinders Street", district = "CBD", rate = 2.9, svc = 2.9, prd = 2.7, wage = 2.0, fly = 0.9, clients = 20, flag = "Australia" },
}
function M.city(id) for _, c in ipairs(M.CITIES) do if c.id == id then return c end end end
-- opening an office: setup (lakh) and the monthly rent of a small sales office
M.BRANCH = { IN = { setup = 8, rent = 1.5 }, US = { setup = 45, rent = 9 }, UK = { setup = 40, rent = 8 }, AU = { setup = 30, rent = 6 } }

-- the women you meet: personalities and what they want
M.PERSONAS = {
	{ id = "romantic", name = "Romantic", likes = "dinner", text = "Believes in grand gestures and long talks." },
	{ id = "ambitious", name = "Ambitious", likes = "gala", text = "Driven, sharp, impressed by drive in others." },
	{ id = "free", name = "Free spirit", likes = "adventure", text = "Spontaneous; hates being boxed in." },
	{ id = "homebody", name = "Homebody", likes = "home", text = "Warm, loyal, happiest on a quiet night in." },
	{ id = "party", name = "Party lover", likes = "club", text = "Loves the night, the music and the crowd." },
	{ id = "intellectual", name = "Intellectual", likes = "culture", text = "Reads everything; bored by small talk." },
	{ id = "traditional", name = "Traditional", likes = "family", text = "Family first; wants something serious." },
	{ id = "glam", name = "Glamorous", likes = "luxury", text = "Lives for style, status and the spotlight." },
}
M.WANTS = { commitment = "Commitment", fun = "Fun, nothing serious", status = "Status", security = "Security", intellect = "A meeting of minds", family = "A family" }
M.TIERS = { "Girl next door", "Stylish professional", "Glamorous", "Celebrity", "Superstar" }
M.DATES = {
	{ id = "coffee", name = "Coffee", place = "restaurant", cost = 0.02, base = 4, likes = {} },
	{ id = "dinner", name = "Candlelit dinner", place = "restaurant", cost = 0.15, base = 7, likes = { romantic = 4, traditional = 2, intellectual = 1 } },
	{ id = "club", name = "Drinks and dancing", place = "bar", cost = 0.12, base = 6, likes = { party = 5, free = 2, glam = 2 } },
	{ id = "culture", name = "Gallery and a play", place = "conference", cost = 0.1, base = 6, likes = { intellectual = 5, romantic = 2 } },
	{ id = "adventure", name = "Weekend getaway", place = "airport", cost = 0.8, base = 9, likes = { free = 5, romantic = 3, ambitious = 1 } },
	{ id = "gala", name = "Charity gala", place = "luxury", cost = 1.5, base = 8, likes = { ambitious = 5, glam = 5 } },
	{ id = "luxury", name = "Five-star evening", place = "luxury", cost = 0.6, base = 8, likes = { glam = 5, ambitious = 2, romantic = 2 } },
}

-- the Luxury Mile. kind: home | car | watch | art | design | jet | collect | style
-- price (lakh), glamour, comfort (less stress each quarter), upkeep (lakh a quarter)
M.ITEMS = {
	{ id = "h1", kind = "home", name = "2BHK flat, Gurgaon", price = 120, glam = 2, comfort = 2, upkeep = 0.6, tier = 1 },
	{ id = "h2", kind = "home", name = "Penthouse, Golf Course Road", price = 900, glam = 8, comfort = 4, upkeep = 3, tier = 2 },
	{ id = "h3", kind = "home", name = "Villa, DLF Phase 5", price = 2500, glam = 12, comfort = 5, upkeep = 6, tier = 3 },
	{ id = "h4", kind = "home", name = "Farmhouse, Chhattarpur", price = 6000, glam = 16, comfort = 6, upkeep = 12, tier = 4 },
	{ id = "h5", kind = "home", name = "Townhouse, Mayfair", price = 18000, glam = 20, comfort = 4, upkeep = 30, tier = 4 },
	{ id = "h6", kind = "home", name = "Beach house, Malibu", price = 30000, glam = 25, comfort = 6, upkeep = 45, tier = 5 },
	{ id = "c1", kind = "car", name = "Compact SUV", price = 14, glam = 1, comfort = 1, upkeep = 0.2 },
	{ id = "c2", kind = "car", name = "German luxury sedan", price = 75, glam = 4, comfort = 2, upkeep = 0.8 },
	{ id = "c3", kind = "car", name = "Full-size luxury SUV", price = 250, glam = 7, comfort = 2, upkeep = 1.5 },
	{ id = "c4", kind = "car", name = "Italian sports car", price = 450, glam = 10, comfort = 1, upkeep = 3 },
	{ id = "c5", kind = "car", name = "British limousine", price = 900, glam = 12, comfort = 3, upkeep = 5 },
	{ id = "c6", kind = "car", name = "Hypercar", price = 2500, glam = 16, comfort = 1, upkeep = 10 },
	{ id = "w1", kind = "watch", name = "Swiss steel diver", price = 8, glam = 1, comfort = 0, upkeep = 0 },
	{ id = "w2", kind = "watch", name = "Gold dress watch", price = 35, glam = 3, comfort = 0, upkeep = 0 },
	{ id = "w3", kind = "watch", name = "Grand complication", price = 300, glam = 6, comfort = 0, upkeep = 0 },
	{ id = "a1", kind = "art", name = "Young Indian painter's canvas", price = 12, glam = 1, comfort = 1, upkeep = 0 },
	{ id = "a2", kind = "art", name = "Modernist masterpiece", price = 800, glam = 9, comfort = 1, upkeep = 1 },
	{ id = "d1", kind = "design", name = "Designer furniture", price = 25, glam = 2, comfort = 2, upkeep = 0 },
	{ id = "d2", kind = "design", name = "Home cinema and wine cellar", price = 90, glam = 3, comfort = 4, upkeep = 0.5 },
	{ id = "j1", kind = "jet", name = "Light business jet", price = 6000, glam = 18, comfort = 3, upkeep = 60, perk = "Flights cost nothing and you can fly twice in a slot" },
	{ id = "y1", kind = "jet", name = "Superyacht", price = 15000, glam = 22, comfort = 6, upkeep = 120 },
	{ id = "m1", kind = "collect", name = "Signed World Cup cricket bat", price = 20, glam = 2, comfort = 1, upkeep = 0 },
	{ id = "m2", kind = "collect", name = "Vintage 1970s film poster set", price = 9, glam = 1, comfort = 1, upkeep = 0 },
	{ id = "m3", kind = "collect", name = "Race-worn F1 helmet", price = 70, glam = 4, comfort = 1, upkeep = 0 },
	{ id = "m4", kind = "collect", name = "Classic 1960s roadster", price = 350, glam = 8, comfort = 2, upkeep = 2 },
	{ id = "s1", kind = "style", name = "Bespoke wardrobe", price = 6, glam = 1, comfort = 0, upkeep = 0, looks = 4 },
	{ id = "s2", kind = "style", name = "Personal stylist (a year)", price = 15, glam = 2, comfort = 0, upkeep = 0, looks = 6 },
	{ id = "s3", kind = "style", name = "Personal trainer (a year)", price = 8, glam = 0, comfort = 2, upkeep = 0, looks = 4, fitness = 10 },
}
function M.item(id) for _, e in ipairs(M.ITEMS) do if e.id == id then return e end end end
M.KIND_NAME = { home = "Homes", car = "Cars", watch = "Watches", art = "Art", design = "Interiors", jet = "Jets & yachts", collect = "Memorabilia", style = "Style" }

M.MILESTONES.first_date = { "First date", 30 }
M.MILESTONES.first_night = { "First night together", 30 }
M.MILESTONES.she_moved = { "She moved cities for you", 60 }
M.MILESTONES.first_partner = { "In a relationship", 60 }
M.MILESTONES.married = { "Married", 150 }
M.MILESTONES.first_child = { "A child is born", 150 }
M.MILESTONES.first_abroad = { "First trip abroad for work", 60 }
M.MILESTONES.office_abroad = { "Opened an office abroad", 200 }
M.MILESTONES.client_abroad = { "First client abroad", 150 }
M.MILESTONES.all_cities = { "Clients in all eight cities", 500 }
M.MILESTONES.first_home = { "Bought your first home", 80 }
M.MILESTONES.supercar = { "Bought a supercar", 100 }
M.MILESTONES.jet = { "A private jet", 300 }
M.MILESTONES.cover = { "On a magazine cover", 150 }
M.MILESTONES.networth_1000cr = { "Personal net worth ₹1,000 Cr", 500 }
M.MILESTONES.first_exec = { "Hired your first CXO", 150 }
M.MILESTONES.full_bench = { "A full leadership team", 300 }
M.MILESTONES.si_partner = { "First systems-integrator partner", 150 }
M.MILESTONES.platform = { "Won a stitched platform deal", 200 }
M.MILESTONES.mega_deal = { "First ₹100 Cr deal", 400 }
M.MILESTONES.kid_school = { "First day at school", 40 }
M.MILESTONES.kid_uni = { "A child goes to university", 120 }
M.MILESTONES.kid_scholar = { "A child won a scholarship", 150 }
M.MILESTONES.kid_career = { "A child starts a career", 150 }
M.MILESTONES.kid_joins = { "A child joins your company", 200 }
-- the late game (0.6.0)
M.MILESTONES.chairman = { "Hired a CEO: you're the Chairman now", 300 }
M.MILESTONES.second_co = { "Running a second company", 300 }
M.MILESTONES.stake_sale = { "Sold a stake to private equity", 250 }
M.MILESTONES.exit = { "Sold a company", 500 }
M.MILESTONES.exit_1000cr = { "Took home ₹1,000 Cr from a sale", 800 }
M.MILESTONES.ipo = { "Rang the bell: your company is listed", 800 }
M.MILESTONES.kid_ceo = { "Your child runs your company", 400 }
-- 0.7.0: the other industries
M.MILESTONES.new_industry = { "A company outside IT", 200 }
M.MILESTONES.first_plant = { "Broke ground on a plant", 150 }
M.MILESTONES.trials_passed = { "Passed field trials", 150 }
M.MILESTONES.gigawatt = { "A gigawatt of your own power", 400 }
-- 0.8.0: films and stars
M.MILESTONES.first_film = { "Greenlit your first film", 200 }
M.MILESTONES.blockbuster = { "A blockbuster", 500 }
M.MILESTONES.superstar = { "Dating a superstar", 400 }

-- children (0.5.0). fee: lakh a year; grow: how much the school adds to a child's merit each year
M.SCHOOLS = {
	{ id = "local", name = "The neighbourhood school", fee = 0.6, grow = 2 },
	{ id = "private", name = "A good private school", fee = 3.5, grow = 4 },
	{ id = "elite", name = "An elite international school", fee = 16, grow = 6 },
}
M.BOARDING = { id = "boarding", name = "Boarding school in Switzerland", fee = 90, grow = 7 }
M.UNIS = {
	{ id = "india", name = "A good Indian university", fee = 4, merit = 0 },
	{ id = "top", name = "A top Indian institute (IIT/IIM-class)", fee = 6, merit = 68 },
	{ id = "abroad", name = "An Ivy-class university abroad", fee = 75, merit = 58, scholar = 82 },
}
M.KID_TRAITS = {
	{ id = "bright", name = "Bright", text = "Top of the class without trying." },
	{ id = "sporty", name = "Sporty", text = "Never without a ball." },
	{ id = "artistic", name = "Artistic", text = "Draws on every wall in the house." },
	{ id = "rebel", name = "Rebellious", text = "Questions everything, including you." },
	{ id = "charmer", name = "Charmer", text = "Talks their way out of anything." },
	{ id = "builder", name = "Builder", text = "Takes things apart to see how they work." },
	{ id = "dealer", name = "Dealmaker", text = "Ran a business from the school bus." },
}

return M
