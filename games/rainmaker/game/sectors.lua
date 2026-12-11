-- Rainmaker sectors beyond IT (owner's call, 10 Dec 2026): defence & aerospace, clean energy & storage,
-- data centres & AI compute, pharma contract manufacturing, and a film & streaming house.
-- Data only for now: the late game (second company, switching between companies) will read it.
--
-- Money is in lakh (100 = Rs 1 Cr), as everywhere in the game. Prices were set from public 2026
-- figures (see the sectors design doc in the project): solar about Rs 2.8-3.5 Cr per MW to build,
-- two-hour battery storage about Rs 2.3-2.4 lakh per MW per month, data centres Rs 60-70 Cr per MW
-- to build and about Rs 7,400 per kW per month to lease, attack drones about Rs 1.9 Cr each,
-- big-film streaming rights Rs 130-150 Cr.
--
-- Three kinds of offering:
--   services  : people x a monthly rate x months           (price = lakh per person-month, qty = people)
--   recurring : units x a yearly price per unit x years    (software seats, MW of power, kW of racks,
--                                                            batches a year, GPUs, O&M per MW...)
--   project   : units x a one-off price per unit, delivered over months with milestone billing
--                                                           (drones, MW built, checks, films' rights...)
-- qty is by client tier (sme, mid, large, ent); false means that tier doesn't buy it.
-- Optional: asset = what you must own to deliver it; gate = what must happen before you can win
-- (trials, approval, qualification, a film in your slate); tender = sold by lowest-price tender;
-- prem = price multiplier against the sector's norm.

local M = {}

local function Q(a, b, c, d) return { sme = a or false, mid = b or false, large = c or false, ent = d or false } end
local function svc(id, cat, name, rate, qty, months, x)
	local o = { id = id, cat = cat, kind = "services", name = name, price = rate, qty = qty, months = months }
	for k, v in pairs(x or {}) do o[k] = v end
	return o
end
local function rec(id, cat, name, unit, price, qty, years, x)
	local o = { id = id, cat = cat, kind = "recurring", name = name, unit = unit, price = price, qty = qty, years = years }
	for k, v in pairs(x or {}) do o[k] = v end
	return o
end
local function prj(id, cat, name, unit, price, qty, months, x)
	local o = { id = id, cat = cat, kind = "project", name = name, unit = unit, price = price, qty = qty, months = months }
	for k, v in pairs(x or {}) do o[k] = v end
	return o
end

M.LIST = {}

------------------------------------------------------------------ 1. defence & aerospace
M.LIST[#M.LIST + 1] = {
	id = "defence", name = "Defence & aerospace", short = "Defence",
	why = "Record defence production and exports; the forces buy drones fast after every flare-up; airlines need maintenance at home.",
	practices = {
		{ id = "uav", name = "Drones & loitering munitions" },
		{ id = "elec", name = "Radars, radios & electronic warfare" },
		{ id = "aero", name = "Aerostructures & components" },
		{ id = "mro", name = "Aircraft maintenance (MRO)" },
		{ id = "space", name = "Space & satellites" },
		{ id = "sim", name = "Training & simulation" },
	},
	offerings = {
		-- drones
		prj("def_minuav", "uav", "Mini surveillance drones", "drone systems", { 45, 90 }, Q({ 4, 12 }, { 12, 40 }, { 40, 120 }, { 100, 300 }), { 6, 12 }, { gate = "trials", asset = "drone_plant" }),
		prj("def_fpv", "uav", "FPV strike drones", "drones", { 0.5, 1.2 }, Q(nil, { 100, 400 }, { 400, 2000 }, { 1500, 6000 }), { 3, 9 }, { asset = "drone_plant" }),
		prj("def_loiter", "uav", "Loitering munitions", "munitions", { 120, 220 }, Q(nil, nil, { 20, 120 }, { 100, 600 }), { 12, 24 }, { gate = "trials", asset = "drone_plant", tender = true }),
		prj("def_male", "uav", "Medium-altitude surveillance drones", "aircraft", { 2500, 6000 }, Q(nil, nil, { 1, 3 }, { 2, 10 }), { 18, 36 }, { gate = "trials", tender = true }),
		rec("def_mission", "uav", "Mission planning & swarm software", "operator seats", { 1, 3 }, Q({ 5, 20 }, { 20, 80 }, { 80, 300 }, { 250, 1200 }), { 3, 5 }),
		svc("def_uavops", "uav", "Drone operations & pilots", { 1.2, 2.2 }, Q({ 2, 6 }, { 6, 20 }, { 20, 60 }, { 40, 120 }), { 12, 36 }),
		-- electronics
		prj("def_radar", "elec", "Surveillance radars", "radars", { 1500, 6000 }, Q(nil, { 1, 2 }, { 2, 6 }, { 5, 20 }), { 18, 30 }, { gate = "trials", tender = true }),
		prj("def_cuas", "elec", "Counter-drone systems", "systems", { 400, 1500 }, Q(nil, { 1, 4 }, { 4, 15 }, { 12, 60 }), { 9, 18 }, { gate = "trials" }),
		prj("def_sdr", "elec", "Secure software-defined radios", "radios", { 6, 20 }, Q({ 20, 80 }, { 80, 400 }, { 400, 2000 }, { 2000, 10000 }), { 9, 24 }, { tender = true }),
		prj("def_ew", "elec", "Electronic warfare suites", "suites", { 2500, 12000 }, Q(nil, nil, { 1, 3 }, { 2, 8 }), { 24, 36 }, { gate = "trials" }),
		rec("def_c4i", "elec", "Command & control software", "nodes", { 3, 8 }, Q(nil, { 10, 40 }, { 40, 200 }, { 150, 800 }), { 3, 7 }),
		svc("def_cyber", "elec", "Military cyber defence", { 2.5, 4 }, Q(nil, { 3, 8 }, { 8, 25 }, { 20, 60 }), { 12, 36 }, { prem = 1.2 }),
		-- aerostructures
		svc("def_aerodes", "aero", "Aerostructure design & engineering", { 2.2, 4 }, Q(nil, { 5, 15 }, { 15, 50 }, { 40, 150 }), { 12, 36 }),
		rec("def_assy", "aero", "Aerostructure assemblies (supply)", "shipsets a year", { 60, 300 }, Q(nil, nil, { 10, 40 }, { 30, 150 }), { 5, 10 }, { asset = "aero_plant", gate = "approval" }),
		rec("def_parts", "aero", "Precision parts & forgings (supply)", "part sets a year", { 2, 12 }, Q(nil, { 200, 800 }, { 800, 4000 }, { 3000, 15000 }), { 3, 7 }, { asset = "aero_plant" }),
		-- maintenance
		svc("def_line", "mro", "Line maintenance engineers", { 1.5, 2.6 }, Q(nil, { 6, 20 }, { 20, 80 }, { 60, 200 }), { 12, 36 }, { gate = "approval" }),
		prj("def_ccheck", "mro", "Heavy checks (C-checks)", "checks", { 400, 900 }, Q(nil, { 2, 6 }, { 6, 20 }, { 15, 60 }), { 6, 18 }, { asset = "hangar", gate = "approval" }),
		prj("def_engine", "mro", "Engine overhauls", "shop visits", { 1500, 4000 }, Q(nil, nil, { 2, 6 }, { 6, 24 }), { 12, 24 }, { asset = "engine_shop", gate = "approval" }),
		svc("def_comp", "mro", "Component & avionics repair", { 1.8, 3 }, Q({ 2, 5 }, { 5, 15 }, { 15, 40 }, { 30, 100 }), { 12, 36 }),
		prj("def_redeliv", "mro", "Lease redelivery checks", "aircraft", { 300, 700 }, Q(nil, { 1, 4 }, { 3, 10 }, { 8, 20 }), { 3, 6 }, { asset = "hangar" }),
		-- space
		rec("def_eo", "space", "Satellite imagery & analytics", "area licences", { 8, 25 }, Q({ 2, 6 }, { 5, 20 }, { 20, 80 }, { 60, 300 }), { 1, 3 }),
		prj("def_smallsat", "space", "Small satellites (built to order)", "satellites", { 3000, 15000 }, Q(nil, nil, { 1, 2 }, { 1, 6 }), { 24, 36 }, { asset = "cleanroom" }),
		svc("def_ground", "space", "Ground stations & mission operations", { 1.8, 3 }, Q(nil, { 3, 8 }, { 8, 20 }, { 15, 50 }), { 12, 60 }),
		-- training
		prj("def_sim", "sim", "Flight & weapons simulators", "simulators", { 2000, 12000 }, Q(nil, nil, { 1, 2 }, { 2, 8 }), { 18, 30 }),
		svc("def_train", "sim", "Simulator training & instructors", { 1.5, 2.8 }, Q(nil, { 4, 10 }, { 10, 30 }, { 25, 80 }), { 12, 60 }),
		rec("def_academy", "sim", "Drone pilot academy", "trainees a year", { 1.5, 3 }, Q({ 10, 40 }, { 40, 150 }, { 150, 500 }, { 400, 2000 }), { 2, 5 }),
	},
	links = {
		{ "def_minuav", "def_mission" }, { "def_fpv", "def_mission" }, { "def_loiter", "def_mission" }, { "def_male", "def_mission" },
		{ "def_minuav", "def_uavops" }, { "def_male", "def_uavops" }, { "def_uavops", "def_academy" }, { "def_minuav", "def_academy" },
		{ "def_mission", "def_c4i" }, { "def_radar", "def_c4i" }, { "def_radar", "def_cuas" }, { "def_cuas", "def_c4i" },
		{ "def_sdr", "def_c4i" }, { "def_ew", "def_sdr" }, { "def_ew", "def_radar" }, { "def_c4i", "def_cyber" }, { "def_sdr", "def_cyber" },
		{ "def_eo", "def_c4i" }, { "def_eo", "def_male" }, { "def_smallsat", "def_ground" }, { "def_smallsat", "def_eo" }, { "def_ground", "def_eo" },
		{ "def_aerodes", "def_assy" }, { "def_assy", "def_parts" }, { "def_aerodes", "def_parts" },
		{ "def_ccheck", "def_line" }, { "def_ccheck", "def_comp" }, { "def_engine", "def_comp" }, { "def_ccheck", "def_redeliv" },
		{ "def_line", "def_comp" }, { "def_assy", "def_ccheck" }, { "def_sim", "def_train" }, { "def_sim", "def_academy" }, { "def_cuas", "def_fpv" },
	},
	clients = {
		{ id = "forces", name = "Armed forces", tier = "ent", net = 3, tender = 0.8, cities = { "delhi" },
			names = { "Army procurement directorate", "Navy procurement directorate", "Air Force procurement directorate", "Coast Guard headquarters", "Border guarding forces", "Strategic forces command" } },
		{ id = "police", name = "State police & paramilitary", tier = "mid", net = 3, tender = 0.6, cities = { "delhi", "mumbai", "bengaluru" },
			names = { "Maharashtra police", "Karnataka police", "Delhi police", "Punjab border police", "J&K police", "Assam rifles brigade", "Coastal security force" } },
		{ id = "primes", name = "Defence primes", tier = "large", net = 2, tender = 0.4, cities = { "bengaluru", "delhi", "mumbai" },
			names = { "Hindavi Aeronautics", "Bharat Radar & Electronics", "Garuda Defence Systems", "Vajra Shipbuilders", "Trishul Land Systems", "Agneya Munitions" } },
		{ id = "oems", name = "Foreign aerospace makers", tier = "ent", net = 2, tender = 0.3, cities = { "london", "losangeles", "newyork", "sanfrancisco", "melbourne" },
			names = { "Valois Aviation", "Northwind Aerospace", "Aerostar Dynamics", "Pacific Rotorcraft", "Liberty Avionics", "Bayline Autonomy", "Southern Cross Defence" } },
		{ id = "airlines", name = "Airlines", tier = "large", net = 3, tender = 0.5, cities = { "delhi", "mumbai", "bengaluru", "london", "losangeles", "melbourne" },
			names = { "Saffron Air", "Monsoon Airways", "BlueKite", "Peacock Airlines", "Coastal Connect", "Albion Airways", "Transpacific Air", "Wattle Air" } },
		{ id = "lessors", name = "Aircraft lessors", tier = "mid", net = 2, tender = 0.2, cities = { "london", "newyork" },
			names = { "Meridian Aircraft Leasing", "Skybridge Lessors", "Harbourline Aviation Capital" } },
		{ id = "space", name = "Space agency & space startups", tier = "large", net = 2, tender = 0.5, cities = { "bengaluru" },
			names = { "National space agency", "Antariksh Launch", "Nakshatra Orbital", "Pushpak Space" } },
		{ id = "export", name = "Friendly foreign governments (exports)", tier = "ent", net = 3, tender = 0.7, cities = { "delhi" },
			names = { "A Gulf state's air force", "A Southeast Asian navy", "An African army", "A Latin American air force" } },
	},
	partners = {
		{ name = "Valois Aviation", kind = "Foreign maker (joint venture)", brings = "export orders and technology; wants an Indian production partner for offsets" },
		{ name = "Northwind Aerospace", kind = "Foreign maker (joint venture)", brings = "aerostructure supply contracts" },
		{ name = "Aerostar Dynamics", kind = "Foreign maker (joint venture)", brings = "engine and maintenance work" },
		{ name = "Hindavi Aeronautics", kind = "Defence prime", brings = "subcontracts on big programmes (you as tier-2)" },
		{ name = "Bharat Radar & Electronics", kind = "Defence prime", brings = "radar and radio subcontracts" },
		{ name = "Garuda Defence Systems", kind = "Private prime", brings = "drone and munitions consortiums for big tenders" },
	},
	roles = { eng = "Engineers & technicians", sales = "Business development", csm = "Programme managers", pm = "Product leads" },
	assets = {
		{ id = "drone_plant", name = "Drone assembly plant", capex = { 4000, 8000 }, build_q = { 2, 4 }, makes = "about 2,000 drones a year per plant" },
		{ id = "aero_plant", name = "Aerostructures & machining plant", capex = { 15000, 30000 }, build_q = { 4, 6 } },
		{ id = "hangar", name = "Maintenance hangar", capex = { 10000, 25000 }, build_q = { 4, 6 }, makes = "2-6 bays" },
		{ id = "engine_shop", name = "Engine overhaul shop", capex = { 80000, 150000 }, build_q = { 6, 10 } },
		{ id = "cleanroom", name = "Satellite clean room", capex = { 6000, 15000 }, build_q = { 3, 5 } },
	},
	mechanics = {
		"Trials: drones, radars and electronic-warfare kit go through field trials (1-2 quarters) before the tender's last stage; product quality decides the pass.",
		"Lowest bid wins: government tenders go to the cheapest qualified bid, so price matters more and margins are thinner.",
		"Emergency buying: after a border flare-up the forces buy fast for a year: smaller orders, closed in a quarter, at a premium.",
		"Approvals: maintenance needs an aviation regulator approval per aircraft type; exports need a government clearance (a quarter's wait).",
		"Offsets: foreign makers who sell to India must spend part of it here; partnering with one brings supply work.",
		"Government pays slowly but surely; airlines pay slowly and sometimes go bust.",
	},
	events = {
		"Border flare-up: drone and counter-drone demand doubles for four quarters (emergency buying).",
		"Defence budget: each February, capital spending rises or falls 5-20%.",
		"Trial failure: a product fails trials; fix it (engineers, a quarter) or lose the tender.",
		"Export breakthrough: a friendly government asks for a quote.",
		"Airline collapse: an airline client stops paying; maintenance receivables at risk.",
		"Procurement probe: a deal is investigated; it freezes for 2-4 quarters.",
		"Drone rules eased: civil drone demand (police, survey) rises.",
	},
}

------------------------------------------------------------------ 2. clean energy & storage
M.LIST[#M.LIST + 1] = {
	id = "energy", name = "Clean energy & storage", short = "Energy",
	why = "Solar keeps setting records, battery storage tenders arrive every month, and long power contracts make steady cash.",
	practices = {
		{ id = "solar", name = "Utility solar" },
		{ id = "storage", name = "Battery storage" },
		{ id = "cni", name = "Factories & rooftops" },
		{ id = "grid", name = "Grid, transmission & EV charging" },
		{ id = "h2", name = "Green hydrogen" },
		{ id = "ops", name = "Operations & energy software" },
	},
	offerings = {
		-- solar
		prj("en_epc", "solar", "Solar plant construction (EPC)", "MW", { 280, 350 }, Q(nil, { 5, 30 }, { 30, 200 }, { 150, 1000 }), { 9, 18 }, { tender = true }),
		rec("en_ppa", "solar", "Solar power sale (25-year contract)", "MW", { 32, 45 }, Q(nil, { 10, 50 }, { 50, 300 }, { 200, 1500 }), { 20, 25 }, { asset = "solar_farm", tender = true }),
		rec("en_rtc", "solar", "Round-the-clock green power (solar + storage)", "MW contracted", { 420, 520 }, Q(nil, nil, { 20, 100 }, { 100, 1000 }), { 20, 25 }, { asset = "solar_farm", tender = true, prem = 1.1 }),
		-- storage
		prj("en_bess_epc", "storage", "Battery storage construction", "MW", { 180, 260 }, Q(nil, { 10, 50 }, { 50, 300 }, { 250, 2000 }), { 9, 15 }, { tender = true }),
		rec("en_bess", "storage", "Battery storage capacity (15-year)", "MW", { 22, 52 }, Q(nil, { 20, 100 }, { 100, 500 }, { 300, 2000 }), { 12, 15 }, { asset = "bess", tender = true }),
		rec("en_ems", "storage", "Battery management & trading software", "MW", { 0.6, 1.5 }, Q(nil, { 10, 50 }, { 50, 300 }, { 250, 2000 }), { 3, 5 }),
		-- factories & rooftops
		prj("en_rooftop", "cni", "Rooftop & factory solar", "MW", { 240, 320 }, Q({ 0.2, 1 }, { 1, 5 }, { 5, 25 }, { 20, 80 }), { 3, 6 }),
		rec("en_open", "cni", "Green power for factories (open access)", "MW", { 45, 60 }, Q(nil, { 2, 10 }, { 10, 60 }, { 50, 300 }), { 10, 15 }, { asset = "solar_farm" }),
		svc("en_audit", "cni", "Energy audits & efficiency", { 1.2, 2.2 }, Q({ 1, 3 }, { 3, 8 }, { 8, 20 }, { 15, 40 }), { 3, 12 }),
		svc("en_carbon", "cni", "Carbon accounting & green certificates", { 1.5, 2.8 }, Q({ 1, 2 }, { 2, 5 }, { 5, 12 }, { 10, 30 }), { 6, 24 }),
		-- grid & EV
		prj("en_sub", "grid", "Substations & transmission packages", "packages", { 5000, 30000 }, Q(nil, nil, { 1, 2 }, { 1, 5 }), { 18, 36 }, { tender = true }),
		prj("en_ev", "grid", "EV fast-charging networks", "chargers", { 15, 40 }, Q(nil, { 10, 50 }, { 50, 300 }, { 300, 2000 }), { 6, 12 }),
		prj("en_microgrid", "grid", "Microgrids for remote & military sites", "sites", { 150, 600 }, Q(nil, { 1, 4 }, { 4, 15 }, { 10, 60 }), { 6, 12 }),
		-- hydrogen
		prj("en_electro", "h2", "Electrolyser plants", "MW", { 300, 500 }, Q(nil, nil, { 10, 50 }, { 50, 500 }), { 18, 30 }),
		rec("en_h2", "h2", "Green hydrogen supply", "tonnes a year", { 3, 4.5 }, Q(nil, nil, { 1000, 5000 }, { 5000, 50000 }), { 10, 15 }, { asset = "electrolyser" }),
		-- operations & software
		rec("en_om", "ops", "Solar & storage O&M", "MW", { 4, 7 }, Q(nil, { 10, 50 }, { 50, 300 }, { 250, 2000 }), { 3, 10 }),
		rec("en_scada", "ops", "Grid & plant monitoring software", "MW", { 0.3, 0.8 }, Q(nil, { 10, 50 }, { 50, 300 }, { 250, 3000 }), { 3, 5 }),
		rec("en_forecast", "ops", "Generation forecasting & scheduling", "MW", { 0.4, 1 }, Q(nil, { 10, 50 }, { 50, 300 }, { 250, 3000 }), { 2, 5 }),
	},
	links = {
		{ "en_epc", "en_ppa" }, { "en_epc", "en_om" }, { "en_ppa", "en_om" }, { "en_bess_epc", "en_bess" }, { "en_bess", "en_ems" },
		{ "en_bess_epc", "en_ems" }, { "en_ppa", "en_bess" }, { "en_rtc", "en_bess" }, { "en_rtc", "en_ppa" }, { "en_rtc", "en_ems" },
		{ "en_rooftop", "en_open" }, { "en_rooftop", "en_audit" }, { "en_open", "en_audit" }, { "en_open", "en_om" }, { "en_carbon", "en_open" },
		{ "en_carbon", "en_audit" }, { "en_sub", "en_scada" }, { "en_epc", "en_sub" }, { "en_ev", "en_rooftop" }, { "en_ev", "en_scada" },
		{ "en_microgrid", "en_bess_epc" }, { "en_microgrid", "en_rooftop" }, { "en_electro", "en_h2" }, { "en_h2", "en_ppa" },
		{ "en_om", "en_forecast" }, { "en_forecast", "en_ems" }, { "en_scada", "en_om" },
	},
	clients = {
		{ id = "central", name = "Central power agencies", tier = "ent", net = 2, tender = 0.95, cities = { "delhi" },
			names = { "National Solar Energy Corporation", "National Thermal & Green Power", "Hydro Power Corporation", "Grid Power Trading Company" } },
		{ id = "discoms", name = "State power distribution companies", tier = "large", net = 5, tender = 0.9, cities = { "delhi", "mumbai", "bengaluru" },
			names = { "Maharashtra state discom", "Karnataka state discom", "Uttar Pradesh discom", "Gujarat state discom", "Tamil Nadu discom", "Capital City Power" } },
		{ id = "industry", name = "Industrial groups", tier = "large", net = 2, tender = 0.2, cities = { "mumbai", "delhi", "bengaluru" },
			names = { "Deccan Cements", "Konark Steel", "Surat Silk Mills", "Vindhya Paper", "Malabar Chemicals", "Narmada Fertilisers", "Kaveri Textiles" } },
		{ id = "sme", name = "Factories & campuses", tier = "mid", net = 2, tender = 0, cities = { "delhi", "mumbai", "bengaluru" },
			names = { "Ludhiana Bicycles", "Tiruppur Knitwear", "Pune Auto Components", "Manesar Plastics", "Hosur Electronics" } },
		{ id = "oil", name = "Oil & gas companies", tier = "ent", net = 2, tender = 0.6, cities = { "mumbai", "delhi" },
			names = { "Bharat Fuels Corporation", "Western Refineries", "Eastern Petroleum" } },
		{ id = "utilities", name = "Foreign utilities", tier = "ent", net = 1, tender = 0.6, cities = { "melbourne", "london", "losangeles", "newyork" },
			names = { "Southern Grid Co", "Thames Power", "Golden State Power", "Empire Utility" } },
		{ id = "transport", name = "Cities & transport", tier = "mid", net = 4, tender = 0.8, cities = { "delhi", "mumbai", "bengaluru" },
			names = { "Metro rail corporation", "State bus transport", "Smart city mission office" } },
	},
	partners = {
		{ name = "Suryodaya Modules", kind = "Panel maker", brings = "panels at lower prices and on time when supply is tight" },
		{ name = "Helios Cells", kind = "Cell maker", brings = "domestic-content panels that some tenders require" },
		{ name = "Voltara Batteries", kind = "Battery maker", brings = "battery packs and warranties" },
		{ name = "Green Infra Fund", kind = "Infrastructure fund", brings = "equity for your power plants (they own part of each)" },
		{ name = "National Infrastructure Bank", kind = "Lender", brings = "long, cheap project loans" },
	},
	roles = { eng = "Engineers & site crews", sales = "Business development", csm = "Asset managers", pm = "Project managers" },
	assets = {
		{ id = "solar_farm", name = "Solar farm", capex = { 300, 350 }, per = "MW", build_q = { 3, 6 }, makes = "about 16.6 lakh kWh a year per MW" },
		{ id = "bess", name = "Battery storage park", capex = { 180, 260 }, per = "MW", build_q = { 3, 5 } },
		{ id = "electrolyser", name = "Green hydrogen plant", capex = { 300, 500 }, per = "MW", build_q = { 6, 10 } },
	},
	mechanics = {
		"Tariff auctions: power and storage contracts go to the lowest price per unit; bid too low and the plant never pays back.",
		"Build to own: you build your own plants (capex, mostly borrowed), then sell their output for 15-25 years. Steady cash, high valuations.",
		"Delays: land, grid connection and approvals push commissioning back; late plants pay penalties.",
		"State power companies pay late (four to six months is normal, worse in a crisis); receivables matter here.",
		"Output moves with the weather: a weak monsoon year is a sunny year; cyclones damage plants.",
		"Panel and battery prices swing with the world market; domestic-content rules can force dearer supply.",
	},
	events = {
		"Panel price crash: building gets 15% cheaper for a year (good for you, bad for anyone who bid early).",
		"Domestic-content rule: tenders must use Indian cells; partner with a cell maker or lose bids.",
		"Power company payment crisis: a state stops paying for 2-3 quarters.",
		"Heatwave: exchange power prices spike; unsold output earns a bonus.",
		"Cyclone: a coastal plant is damaged; insurance covers part.",
		"Grid curtailment: the grid can't take all your power for a quarter.",
		"Hydrogen subsidy: electrolyser demand jumps.",
	},
}

------------------------------------------------------------------ 3. data centres & AI compute
M.LIST[#M.LIST + 1] = {
	id = "dc", name = "Data centres & AI compute", short = "Data centres",
	why = "Capacity has more than tripled in six years and AI needs far more; India builds for much less than the US or Europe.",
	practices = {
		{ id = "colo", name = "Colocation" },
		{ id = "hyper", name = "Hyperscale build-to-suit" },
		{ id = "gpu", name = "AI compute (GPU cloud)" },
		{ id = "edge", name = "Edge sites" },
		{ id = "net", name = "Interconnection" },
		{ id = "ops", name = "Managed services" },
	},
	offerings = {
		rec("dc_retail", "colo", "Retail colocation (racks)", "kW", { 1.0, 1.5 }, Q({ 20, 80 }, { 80, 400 }, { 400, 1500 }, { 1000, 5000 }), { 3, 5 }, { asset = "campus" }),
		rec("dc_wholesale", "colo", "Wholesale colocation (data halls)", "MW", { 700, 1000 }, Q(nil, nil, { 2, 8 }, { 8, 60 }), { 10, 15 }, { asset = "campus" }),
		rec("dc_dr", "colo", "Disaster-recovery suites", "racks", { 6, 10 }, Q({ 2, 6 }, { 6, 20 }, { 20, 80 }, { 60, 300 }), { 3, 5 }, { asset = "campus" }),
		prj("dc_bts", "hyper", "Build-to-suit campus for a hyperscaler", "MW", { 6000, 7500 }, Q(nil, nil, nil, { 20, 150 }), { 18, 36 }),
		prj("dc_fitout", "hyper", "Cage & suite fit-out", "kW", { 0.5, 1 }, Q({ 20, 80 }, { 80, 400 }, { 400, 1500 }, { 1000, 5000 }), { 2, 4 }),
		rec("dc_gpu", "gpu", "GPU cloud (AI training & inference)", "GPUs", { 12, 22 }, Q({ 8, 32 }, { 32, 256 }, { 256, 1024 }, { 1024, 8192 }), { 1, 3 }, { asset = "gpu_cluster" }),
		rec("dc_aiplat", "gpu", "Sovereign AI platform (model hosting)", "teams", { 15, 60 }, Q({ 1, 3 }, { 3, 10 }, { 10, 40 }, { 30, 150 }), { 1, 3 }, { asset = "gpu_cluster" }),
		rec("dc_edge", "edge", "Edge micro data centres", "sites", { 30, 80 }, Q(nil, { 2, 10 }, { 10, 60 }, { 50, 300 }), { 5, 10 }, { asset = "edge_sites" }),
		rec("dc_tower", "edge", "Tower-edge racks for telecoms & retail chains", "racks", { 4, 8 }, Q({ 5, 20 }, { 20, 80 }, { 80, 400 }, { 300, 2000 }), { 3, 7 }, { asset = "edge_sites" }),
		rec("dc_cross", "net", "Cross-connects & cloud on-ramps", "connections", { 0.6, 1.5 }, Q({ 2, 10 }, { 10, 40 }, { 40, 200 }, { 150, 800 }), { 1, 5 }),
		rec("dc_ix", "net", "Internet exchange & peering", "ports", { 2, 6 }, Q(nil, { 1, 4 }, { 4, 20 }, { 15, 80 }), { 1, 3 }),
		svc("dc_managed", "ops", "Managed hosting & remote hands", { 1.2, 2 }, Q({ 1, 3 }, { 3, 10 }, { 10, 30 }, { 25, 80 }), { 12, 36 }),
		svc("dc_migrate", "ops", "Data centre migration", { 1.8, 3 }, Q({ 2, 5 }, { 5, 15 }, { 15, 40 }, { 30, 100 }), { 6, 18 }),
		svc("dc_soc", "ops", "Physical & cyber security operations", { 1.5, 2.6 }, Q({ 1, 3 }, { 3, 8 }, { 8, 20 }, { 15, 50 }), { 12, 36 }),
		rec("dc_green", "ops", "Green power for tenants", "MW", { 45, 60 }, Q(nil, { 1, 3 }, { 3, 15 }, { 10, 80 }), { 10, 15 }, { cogs = 0.8 }),
	},
	links = {
		{ "dc_retail", "dc_cross" }, { "dc_retail", "dc_fitout" }, { "dc_retail", "dc_managed" }, { "dc_retail", "dc_dr" },
		{ "dc_wholesale", "dc_green" }, { "dc_wholesale", "dc_cross" }, { "dc_bts", "dc_wholesale" }, { "dc_bts", "dc_green" },
		{ "dc_gpu", "dc_aiplat" }, { "dc_gpu", "dc_managed" }, { "dc_gpu", "dc_green" }, { "dc_edge", "dc_cross" }, { "dc_edge", "dc_ix" },
		{ "dc_cross", "dc_ix" }, { "dc_migrate", "dc_retail" }, { "dc_migrate", "dc_dr" }, { "dc_managed", "dc_soc" }, { "dc_dr", "dc_cross" },
		{ "dc_fitout", "dc_wholesale" }, { "dc_aiplat", "dc_edge" }, { "dc_soc", "dc_retail" }, { "dc_tower", "dc_edge" }, { "dc_tower", "dc_cross" },
	},
	clients = {
		{ id = "hyperscalers", name = "Cloud giants", tier = "ent", net = 1, tender = 0.6, cities = { "mumbai", "delhi", "bengaluru", "sanfrancisco", "newyork", "london" },
			names = { "Nimbus Cloud", "Cirrus Web Services", "Stratos Compute", "Cobalt Cloud" } },
		{ id = "banks", name = "Banks & insurers", tier = "large", net = 1, tender = 0.5, cities = { "mumbai", "delhi", "london", "newyork" },
			names = { "Bharat Commerce Bank", "Kaveri Bank", "Indus Mutual Insurance", "Gateway Finance", "Thames Mutual" } },
		{ id = "ailabs", name = "AI labs & startups", tier = "mid", net = 1, tender = 0.1, cities = { "bengaluru", "sanfrancisco", "london", "delhi" },
			names = { "Sutra AI", "Prajna Labs", "Gradient Foundry", "Albion AI", "Vidya Models", "Kestrel Intelligence" } },
		{ id = "telcos", name = "Telecoms & streaming", tier = "large", net = 2, tender = 0.4, cities = { "mumbai", "delhi", "losangeles" },
			names = { "Ekta Telecom", "Pankh Mobile", "Cinevault", "Lumen Play" } },
		{ id = "gov", name = "Government cloud", tier = "ent", net = 3, tender = 0.9, cities = { "delhi" },
			names = { "Government cloud mission", "National data authority", "State e-governance agency" } },
		{ id = "enterprise", name = "Enterprises", tier = "mid", net = 2, tender = 0.2, cities = { "delhi", "mumbai", "bengaluru", "london", "newyork", "melbourne" },
			names = { "Konark Steel", "Ganga Lifesciences", "Saffron Air", "Deccan Retail", "Kesari Consumer" } },
	},
	partners = {
		{ name = "Tensora Silicon", kind = "GPU maker", brings = "GPU allocation when chips are scarce (no partner, no GPUs in a boom)" },
		{ name = "Arctica Cooling", kind = "Cooling & power equipment", brings = "liquid cooling for AI racks; faster builds" },
		{ name = "Keystone Infra Fund", kind = "Infrastructure fund", brings = "capital for campuses (they own part)" },
		{ name = "Nimbus Cloud", kind = "Cloud giant", brings = "anchor tenancy: they pre-commit to a hall before you build it" },
	},
	roles = { eng = "Facility & network engineers", sales = "Business development", csm = "Client success managers", pm = "Build managers" },
	assets = {
		{ id = "campus", name = "Data centre campus", capex = { 6000, 7000 }, per = "MW", build_q = { 4, 8 }, makes = "IT load in MW, built in phases" },
		{ id = "gpu_cluster", name = "GPU cluster", capex = { 25, 40 }, per = "GPU", build_q = { 1, 2 } },
		{ id = "edge_sites", name = "Edge sites", capex = { 200, 500 }, per = "site", build_q = { 1, 2 } },
	},
	mechanics = {
		"Power first: a new campus waits 3-6 quarters for its grid connection; your own green power (energy company) shortens it.",
		"Phases: you build halls in phases; empty halls cost money, so occupancy is the number to watch.",
		"Anchor tenants: a cloud giant can pre-commit to a hall before you build it (long contract, thin price).",
		"GPUs age fast: each new chip generation cuts older GPU rental prices by about 40%.",
		"Outages break service promises: credits to clients and a hit to reputation.",
		"Data-localisation rules push banks and government to Indian data centres.",
	},
	events = {
		"New chip generation: older GPUs rent for 40% less; upgrade or sweat them.",
		"AI boom: GPU demand doubles for four quarters; chips are scarce.",
		"AI winter: GPU demand halves; contracts don't renew.",
		"Outage: a power or cooling failure; service credits and an angry client.",
		"Water shortage: a city restricts water for cooling; build costs rise there.",
		"State incentives: a state offers cheap power and land for new campuses.",
		"A cloud giant expands in India: a huge build-to-suit tender.",
	},
}

------------------------------------------------------------------ 4. pharma contract manufacturing
M.LIST[#M.LIST + 1] = {
	id = "pharma", name = "Pharma contract manufacturing (CDMO)", short = "Pharma",
	why = "Global drugmakers are moving work out of China; Indian contract manufacturers are winning bigger, longer contracts.",
	practices = {
		{ id = "research", name = "Contract research & development" },
		{ id = "api", name = "APIs & intermediates" },
		{ id = "doses", name = "Finished doses" },
		{ id = "bio", name = "Biologics & ADCs" },
		{ id = "peptides", name = "Peptides & GLP-1" },
		{ id = "quality", name = "Quality, analytics & regulatory" },
	},
	offerings = {
		svc("ph_fte", "research", "Contract research chemists (dedicated teams)", { 3, 6 }, Q({ 3, 10 }, { 10, 30 }, { 30, 100 }, { 80, 300 }), { 12, 36 }),
		prj("ph_procdev", "research", "Process development & scale-up", "molecules", { 200, 800 }, Q({ 1, 2 }, { 1, 3 }, { 2, 6 }, { 4, 12 }), { 6, 15 }, { asset = "rnd_centre" }),
		prj("ph_clinical", "research", "Clinical-trial supplies", "batches", { 40, 150 }, Q({ 1, 4 }, { 3, 8 }, { 6, 20 }, { 15, 50 }), { 6, 12 }),
		rec("ph_api", "api", "Commercial API supply", "batches a year", { 60, 300 }, Q(nil, { 4, 12 }, { 10, 40 }, { 30, 150 }), { 3, 7 }, { asset = "api_plant", gate = "qualification" }),
		rec("ph_inter", "api", "Advanced intermediates supply", "batches a year", { 30, 120 }, Q({ 2, 6 }, { 6, 20 }, { 20, 60 }, { 50, 200 }), { 2, 5 }, { asset = "api_plant" }),
		rec("ph_tabs", "doses", "Tablets & capsules manufacturing", "batches a year", { 20, 80 }, Q({ 4, 12 }, { 12, 40 }, { 40, 150 }, { 120, 500 }), { 3, 7 }, { asset = "dose_plant", gate = "qualification" }),
		rec("ph_inject", "doses", "Sterile injectables (fill-finish)", "batches a year", { 60, 200 }, Q(nil, { 4, 12 }, { 12, 40 }, { 30, 120 }), { 3, 7 }, { asset = "sterile_line", gate = "qualification" }),
		prj("ph_biodev", "bio", "Cell-line & biologics development", "programmes", { 800, 2500 }, Q(nil, { 1, 1 }, { 1, 2 }, { 1, 4 }), { 12, 24 }, { asset = "rnd_centre" }),
		rec("ph_bio", "bio", "Biologics manufacturing", "batches a year", { 400, 1500 }, Q(nil, nil, { 2, 8 }, { 6, 30 }), { 5, 10 }, { asset = "bioreactors", gate = "qualification" }),
		rec("ph_adc", "bio", "Antibody-drug conjugates (ADCs)", "batches a year", { 500, 1800 }, Q(nil, nil, { 2, 6 }, { 4, 20 }), { 3, 7 }, { asset = "bioreactors", gate = "qualification", prem = 1.2 }),
		prj("ph_pepdev", "peptides", "Peptide process development", "molecules", { 300, 900 }, Q({ 1, 1 }, { 1, 2 }, { 1, 3 }, { 2, 6 }), { 9, 18 }, { asset = "rnd_centre" }),
		rec("ph_glp1", "peptides", "GLP-1 & peptide manufacturing", "batches a year", { 200, 800 }, Q(nil, { 2, 6 }, { 6, 20 }, { 15, 60 }), { 3, 7 }, { asset = "peptide_plant", gate = "qualification", prem = 1.15 }),
		svc("ph_analytical", "quality", "Analytical testing & stability studies", { 1.5, 3 }, Q({ 2, 5 }, { 5, 15 }, { 15, 40 }, { 30, 100 }), { 6, 24 }),
		svc("ph_reg", "quality", "Regulatory filings & dossiers", { 2, 4 }, Q({ 1, 3 }, { 3, 8 }, { 8, 20 }, { 15, 50 }), { 6, 18 }),
		svc("ph_pv", "quality", "Pharmacovigilance (drug safety)", { 1, 2 }, Q({ 3, 8 }, { 8, 25 }, { 25, 80 }, { 60, 250 }), { 12, 36 }),
		rec("ph_lims", "quality", "Lab & quality software (LIMS)", "users", { 0.5, 1.5 }, Q({ 10, 30 }, { 30, 100 }, { 100, 400 }, { 300, 1500 }), { 3, 5 }),
	},
	links = {
		{ "ph_fte", "ph_procdev" }, { "ph_procdev", "ph_clinical" }, { "ph_procdev", "ph_api" }, { "ph_clinical", "ph_api" }, { "ph_inter", "ph_api" },
		{ "ph_api", "ph_tabs" }, { "ph_api", "ph_inject" }, { "ph_api", "ph_analytical" }, { "ph_tabs", "ph_reg" }, { "ph_inject", "ph_reg" },
		{ "ph_analytical", "ph_reg" }, { "ph_reg", "ph_pv" }, { "ph_biodev", "ph_bio" }, { "ph_bio", "ph_adc" }, { "ph_bio", "ph_inject" },
		{ "ph_adc", "ph_inject" }, { "ph_glp1", "ph_pepdev" }, { "ph_glp1", "ph_inject" }, { "ph_pepdev", "ph_clinical" }, { "ph_fte", "ph_pepdev" },
		{ "ph_fte", "ph_biodev" }, { "ph_analytical", "ph_lims" }, { "ph_procdev", "ph_analytical" },
	},
	clients = {
		{ id = "bigpharma", name = "Global drugmakers", tier = "ent", net = 2, tender = 0.5, cities = { "newyork", "london", "sanfrancisco" },
			names = { "Hollanbach Pharma", "Pfeifer & Lowe", "Albion Therapeutics", "Meridian Biosciences", "Atlantic Medicines" } },
		{ id = "biotech", name = "Biotech startups", tier = "mid", net = 1, tender = 0.1, cities = { "sanfrancisco", "newyork", "london", "melbourne", "bengaluru" },
			names = { "Helix Bay Bio", "Cortado Therapeutics", "Lumen Genomics", "Waratah Bio", "Kaveri Biologics", "Fenwick Bio" } },
		{ id = "generics", name = "Indian generics makers", tier = "large", net = 2, tender = 0.3, cities = { "mumbai", "delhi", "bengaluru" },
			names = { "Deccan Generics", "Ganga Lifesciences", "Malabar Remedies", "Narmada Pharma", "Sahyadri Labs" } },
		{ id = "midpharma", name = "Mid-size drugmakers", tier = "large", net = 2, tender = 0.3, cities = { "london", "melbourne", "losangeles" },
			names = { "Pembroke Pharma", "Southern Cross Medicines", "Pacific Rx" } },
	},
	partners = {
		{ name = "Bayline Bio Ventures", kind = "Biotech investor", brings = "its portfolio startups as clients" },
		{ name = "Quintara Research", kind = "Global research firm", brings = "manufacturing for molecules it develops" },
		{ name = "Rx Sourcing Partners", kind = "Sourcing consultants", brings = "invitations to drugmakers' supplier tenders" },
	},
	roles = { eng = "Scientists & operators", sales = "Business development", csm = "Project managers", pm = "Technical leads" },
	assets = {
		{ id = "rnd_centre", name = "Research centre", capex = { 3000, 8000 }, build_q = { 2, 4 }, makes = "lab seats for chemists" },
		{ id = "api_plant", name = "API plant", capex = { 15000, 50000 }, build_q = { 4, 8 } },
		{ id = "dose_plant", name = "Tablets & capsules plant", capex = { 8000, 20000 }, build_q = { 3, 6 } },
		{ id = "sterile_line", name = "Sterile fill-finish line", capex = { 20000, 40000 }, build_q = { 6, 8 } },
		{ id = "bioreactors", name = "Biologics suite", capex = { 50000, 150000 }, build_q = { 8, 12 } },
		{ id = "peptide_plant", name = "Peptide plant", capex = { 30000, 80000 }, build_q = { 6, 10 } },
	},
	mechanics = {
		"Qualification: before commercial supply pays, a client transfers the process and you run validation batches (2-4 quarters).",
		"Inspections: regulators inspect plants. Clean: more work. Observations: fix them. A warning letter freezes that plant's US supply for quarters.",
		"Your client's drug decides your fate: a failed trial ends the contract; an approval multiplies volumes three to five times.",
		"Batches can fail: a failed batch is written off and the client's trust drops.",
		"Sticky: once qualified, clients rarely switch; quality reputation works like brand.",
	},
	events = {
		"China-plus-one law: drugmakers move work out of China; demand up for two years.",
		"Inspection: a plant is inspected this quarter.",
		"Warning letter: a plant's US supply is frozen until fixed (2-4 quarters).",
		"Approval: a client's drug is approved; its volumes jump.",
		"Trial failure: a client's drug fails; that contract ends.",
		"Destocking: clients cut orders for a year after over-buying.",
		"Patent expiry: a blockbuster goes generic; generics makers need capacity fast.",
	},
}

------------------------------------------------------------------ 5. films & streaming
M.LIST[#M.LIST + 1] = {
	id = "film", name = "Films & streaming", short = "Films",
	why = "Streaming and TV rights pay much of a film's cost before release; sleeper hits still happen; and the stars are already in your world.",
	practices = {
		{ id = "films", name = "Theatrical films" },
		{ id = "series", name = "Streaming originals" },
		{ id = "music", name = "Music & catalogue" },
		{ id = "vfx", name = "VFX & post-production" },
		{ id = "brands", name = "Brand content & ads" },
		{ id = "live", name = "Live events & licensing" },
	},
	offerings = {
		-- rights to your own films (each needs a film in your slate)
		prj("fm_digital", "films", "Streaming rights (per film)", "films", { 500, 15000 }, Q({ 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 }), { 1, 3 }, { gate = "film", cogs = 0.03 }),
		prj("fm_satellite", "films", "Satellite TV rights", "films", { 300, 5000 }, Q({ 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 }), { 1, 3 }, { gate = "film", cogs = 0.03 }),
		prj("fm_overseas", "films", "Overseas distribution (minimum guarantee)", "films", { 300, 8000 }, Q({ 1, 1 }, { 1, 2 }, { 1, 2 }, { 1, 3 }), { 1, 3 }, { gate = "film", cogs = 0.03 }),
		prj("fm_brand", "films", "Brand integrations", "placements", { 50, 1000 }, Q({ 1, 2 }, { 1, 3 }, { 2, 5 }, { 3, 8 }), { 1, 3 }, { gate = "film", cogs = 0.03 }),
		-- series
		prj("fm_original", "series", "Streaming series (commissioned)", "episodes", { 150, 1000 }, Q(nil, { 6, 8 }, { 8, 10 }, { 8, 24 }), { 9, 18 }),
		prj("fm_unscripted", "series", "Reality & unscripted shows", "episodes", { 40, 200 }, Q(nil, { 8, 12 }, { 12, 24 }, { 20, 52 }), { 6, 12 }),
		-- music
		prj("fm_music", "music", "Film music rights", "films", { 200, 6500 }, Q({ 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 }), { 1, 3 }, { gate = "film", cogs = 0.03 }),
		rec("fm_catalogue", "music", "Music catalogue licensing", "albums", { 5, 40 }, Q({ 2, 10 }, { 10, 40 }, { 40, 150 }, { 100, 500 }), { 2, 5 }, { asset = "catalogue" }),
		rec("fm_library", "music", "Film library licensing", "titles", { 20, 300 }, Q({ 1, 3 }, { 3, 10 }, { 10, 30 }, { 25, 100 }), { 3, 7 }, { asset = "library" }),
		-- VFX & post
		svc("fm_vfx", "vfx", "VFX artists for global studios", { 1.2, 2.5 }, Q({ 5, 15 }, { 15, 50 }, { 50, 200 }, { 150, 600 }), { 6, 18 }, { asset = "vfx_studio" }),
		svc("fm_post", "vfx", "Post-production & colour", { 1, 2 }, Q({ 2, 6 }, { 6, 15 }, { 15, 40 }, { 30, 100 }), { 3, 12 }),
		svc("fm_dub", "vfx", "Dubbing & subtitles (eight languages)", { 0.8, 1.5 }, Q({ 3, 8 }, { 8, 25 }, { 25, 80 }, { 60, 200 }), { 3, 12 }),
		-- brands
		prj("fm_ads", "brands", "Ad films", "films", { 30, 500 }, Q({ 1, 3 }, { 2, 6 }, { 4, 12 }, { 8, 30 }), { 1, 3 }),
		svc("fm_creators", "brands", "Creator & social campaigns", { 1, 2.2 }, Q({ 1, 3 }, { 3, 8 }, { 8, 20 }, { 15, 40 }), { 3, 12 }),
		-- live & licensing
		prj("fm_concert", "live", "Concerts & tours", "shows", { 100, 1500 }, Q(nil, { 1, 4 }, { 4, 12 }, { 10, 40 }), { 3, 9 }),
		rec("fm_ip", "live", "Licensing (games, merchandise)", "licences", { 10, 200 }, Q({ 1, 2 }, { 1, 4 }, { 2, 8 }, { 4, 15 }), { 2, 5 }, { asset = "library" }),
	},
	links = {
		{ "fm_digital", "fm_satellite" }, { "fm_digital", "fm_music" }, { "fm_satellite", "fm_music" }, { "fm_digital", "fm_overseas" },
		{ "fm_digital", "fm_brand" }, { "fm_music", "fm_concert" }, { "fm_music", "fm_catalogue" }, { "fm_original", "fm_dub" },
		{ "fm_original", "fm_post" }, { "fm_original", "fm_vfx" }, { "fm_vfx", "fm_post" }, { "fm_post", "fm_dub" }, { "fm_digital", "fm_dub" },
		{ "fm_library", "fm_digital" }, { "fm_library", "fm_satellite" }, { "fm_ads", "fm_brand" }, { "fm_brand", "fm_original" },
		{ "fm_ip", "fm_concert" }, { "fm_ip", "fm_library" }, { "fm_unscripted", "fm_brand" }, { "fm_unscripted", "fm_dub" }, { "fm_ads", "fm_creators" },
	},
	clients = {
		{ id = "ott", name = "Streaming platforms", tier = "ent", net = 1, tender = 0, cities = { "mumbai", "losangeles", "london" },
			names = { "Cinevault", "Kaleido+", "Lumen Play", "Hotplay", "Stream Bharat" } },
		{ id = "tv", name = "TV networks", tier = "large", net = 2, tender = 0, cities = { "mumbai", "delhi" },
			names = { "Nakshatra TV", "Saarang Network", "Rangmanch Gold" } },
		{ id = "labels", name = "Music labels", tier = "large", net = 1, tender = 0, cities = { "mumbai" },
			names = { "Taal Records", "Swaralipi Music", "Sur Sangam" } },
		{ id = "distrib", name = "Overseas distributors", tier = "mid", net = 2, tender = 0, cities = { "london", "newyork", "melbourne", "losangeles" },
			names = { "Diaspora Films UK", "Bayfront Distribution", "Southern Star Pictures", "Big Apple Desi Cinemas", "Crescent Gulf Pictures", "Northern Lights Distribution", "Lotus Asia Pictures" } },
		{ id = "brands", name = "Consumer brands", tier = "large", net = 2, tender = 0.2, cities = { "mumbai", "delhi", "bengaluru" },
			names = { "Kesari Consumer", "Nimbu Beverages", "Zaika Snacks", "Rangoli Paints", "Chandni Jewellers", "Saffron Air" } },
		{ id = "studios", name = "Global studios (VFX work)", tier = "ent", net = 2, tender = 0.3, cities = { "losangeles", "london", "sanfrancisco" },
			names = { "Halcyon Pictures", "Northlight Studios", "Silverlake Animation", "Bayside Games" } },
	},
	partners = {
		{ name = "Spotlight Talent", kind = "Talent agency", brings = "stars for your films, and co-productions with their stars' own banners" },
		{ name = "Marquee Artists", kind = "Talent agency", brings = "directors and writers" },
		{ name = "Single Screen Alliance", kind = "Cinema distributor", brings = "wider releases in smaller towns" },
		{ name = "Silver Reel Finance", kind = "Film financier", brings = "money for bigger films, for a share of the profits" },
	},
	roles = { eng = "Crew, artists & editors", sales = "Rights sellers", csm = "Producers", pm = "Development" },
	assets = {
		{ id = "studio_floors", name = "Studio floors", capex = { 5000, 15000 }, build_q = { 3, 5 } },
		{ id = "vfx_studio", name = "VFX studio", capex = { 1500, 5000 }, build_q = { 1, 3 }, makes = "seats for artists" },
		{ id = "library", name = "Film library", per = "titles", capex = { 0, 0 }, build_q = { 0, 0 }, makes = "every film you make joins it; its value grows" },
		{ id = "catalogue", name = "Music catalogue", per = "albums", capex = { 0, 0 }, build_q = { 0, 0 }, makes = "every soundtrack joins it" },
	},
	mechanics = {
		"Your slate: greenlight a film (budget from Rs 2 Cr to Rs 400 Cr, genre, director, cast), shoot it over 2-4 quarters, then release it.",
		"Cast from your world: the celebrities in the dating pool can be cast as leads; how close you are changes her fee and the gossip.",
		"Pre-sell rights: streaming, TV, music and overseas buyers can pay for a film before release, cutting your risk.",
		"Release: box office depends on cast, quality, genre trend, competing releases and buzz; sleeper hits and flops both happen.",
		"Streaming prices swing: after a run of flops, platforms pay 30-40% less and push box-office risk back on you.",
		"Premieres lift your glamour and reputation; a hit makes you famous.",
	},
	events = {
		"Sleeper hit: a small film plays for months and earns hundreds of crores.",
		"Controversy: a film is boycotted or delayed; you carry the loss.",
		"Streaming price correction: rights fetch 30-40% less for a year.",
		"A star wants a profit share instead of a fee.",
		"Piracy leak: a film leaks before release; opening weekend halves.",
		"Awards: a film wins big; the library and your reputation rise.",
		"Festival weekend: a release lands on a holiday and opens big.",
	},
}

-- offerings that link across sectors: with companies in both, they sell to each other and a bundle
-- across them counts as a platform (group synergies). IT offerings are the ones in game/data.lua.
M.CROSS = {
	{ "en_open", "dc_green", "Your power company supplies your data centres" },
	{ "en_ppa", "dc_wholesale", "Green power makes your halls attractive to cloud giants" },
	{ "en_bess", "dc_wholesale", "Storage keeps data halls running through grid trouble" },
	{ "dc_gpu", "fm_vfx", "Your GPUs render your studio's VFX" },
	{ "dc_gpu", "ph_fte", "AI drug discovery for your research teams" },
	{ "dc_gpu", "svc_genai", "GPU capacity for your IT company's AI work" },
	{ "dc_migrate", "svc_cloud", "Your IT company moves clients into your data centres" },
	{ "dc_soc", "svc_sec", "Shared security operations" },
	{ "def_c4i", "svc_sec", "Hardened software for the forces" },
	{ "def_cyber", "svc_sec", "Military cyber defence from your security practice" },
	{ "def_eo", "dc_gpu", "Satellite imagery processed on your GPUs" },
	{ "en_microgrid", "def_radar", "Power for radar posts on the border" },
	{ "en_microgrid", "def_uavops", "Power for drone bases in remote places" },
	{ "ph_lims", "prd_data", "Lab data on your analytics platform" },
	{ "ph_reg", "svc_dgov", "Data governance for regulatory filings" },
	{ "fm_ads", "def_academy", "Recruitment films for the drone academy" },
	{ "fm_original", "dc_aiplat", "AI dubbing and editing on your own platform" },
}

-- 0.7.0: what each kind of client buys (by practice). A client kind not listed buys everything in the sector.
M.BUYS = {
	defence = { forces = { "uav", "elec", "space", "sim" }, police = { "uav", "elec" }, primes = { "elec", "aero", "uav", "sim" },
		oems = { "aero", "elec", "mro" }, airlines = { "mro", "sim" }, lessors = { "mro" }, space = { "space" }, export = { "uav", "elec", "sim" } },
	energy = { central = { "solar", "storage", "grid", "h2" }, discoms = { "solar", "storage", "grid", "ops" }, industry = { "cni", "solar", "storage", "h2", "ops" },
		sme = { "cni" }, oil = { "h2", "solar", "grid", "cni" }, utilities = { "solar", "storage", "ops", "grid" }, transport = { "grid", "cni" } },
	dc = { hyperscalers = { "hyper", "colo", "net", "ops" }, banks = { "colo", "ops", "net" }, ailabs = { "gpu", "colo", "net" },
		telcos = { "edge", "colo", "net", "ops" }, gov = { "colo", "gpu", "ops" }, enterprise = { "colo", "ops", "net", "gpu" } },
	pharma = { biotech = { "research", "bio", "peptides", "quality" }, generics = { "api", "doses", "quality" },
		midpharma = { "api", "doses", "quality", "research" } },
	film = { ott = { "films", "series" }, tv = { "films", "series" }, labels = { "music" }, distrib = { "films" }, brands = { "brands", "films" }, studios = { "vfx" } },
}
-- how much of a plant one unit of an order uses (in the plant's own units; 1 if not listed)
M.USE = { en_rtc = 3, en_h2 = 1 / 150, dc_retail = 0.001, dc_dr = 0.008, dc_aiplat = 8, dc_tower = 0.1, fm_ip = 0.5 }
-- the sizes you can build plants that come by the unit
M.SIZES = { solar_farm = { 50, 100, 250, 500 }, bess = { 50, 100, 250, 500 }, electrolyser = { 10, 50, 100 }, campus = { 2, 5, 10, 25 },
	gpu_cluster = { 64, 256, 1024, 4096 }, edge_sites = { 5, 20, 50 } }
-- where each practice's market starts: { demand, maturity } (young markets run hot)
M.START = {
	defence_uav = { 1.4, 0.15 }, defence_elec = { 1.15, 0.35 }, defence_aero = { 1.1, 0.45 }, defence_mro = { 1.1, 0.4 }, defence_space = { 1.25, 0.2 }, defence_sim = { 1.0, 0.5 },
	energy_solar = { 1.15, 0.45 }, energy_storage = { 1.4, 0.15 }, energy_cni = { 1.1, 0.4 }, energy_grid = { 1.15, 0.5 }, energy_h2 = { 1.1, 0.1 }, energy_ops = { 1.05, 0.45 },
	dc_colo = { 1.2, 0.4 }, dc_hyper = { 1.3, 0.3 }, dc_gpu = { 1.45, 0.1 }, dc_edge = { 1.1, 0.25 }, dc_net = { 1.05, 0.5 }, dc_ops = { 1.0, 0.55 },
	pharma_research = { 1.1, 0.5 }, pharma_api = { 1.2, 0.55 }, pharma_doses = { 1.05, 0.65 }, pharma_bio = { 1.25, 0.3 }, pharma_peptides = { 1.45, 0.12 }, pharma_quality = { 1.0, 0.55 },
}
-- practice ids repeat across sectors ("ops"), so each offering's category is sector_practice;
-- o.practice keeps the short id
for _, s in ipairs(M.LIST) do
	for _, p in ipairs(s.practices) do p.cat = s.id .. "_" .. p.id end
	for _, o in ipairs(s.offerings) do o.practice = o.cat; o.cat = s.id .. "_" .. o.cat; o.sector = s.id; o.use = M.USE[o.id] end
	for _, a in ipairs(s.assets) do a.sector = s.id end
	for _, k in ipairs(s.clients) do k.buys = M.BUYS[s.id] and M.BUYS[s.id][k.id] end
end

-- lookups
local BY_ID, SECTOR_OF = {}, {}
for _, s in ipairs(M.LIST) do
	for _, o in ipairs(s.offerings) do BY_ID[o.id] = o; SECTOR_OF[o.id] = s.id end
end
function M.get(id) for _, s in ipairs(M.LIST) do if s.id == id then return s end end end
function M.offering(id) return BY_ID[id] end
function M.sector_of(oid) return SECTOR_OF[oid] end
function M.asset(aid)
	for _, s in ipairs(M.LIST) do for _, a in ipairs(s.assets) do if a.id == aid then return a end end end
end
function M.client_kind(sector, kid)
	local s = M.get(sector)
	for _, k in ipairs(s and s.clients or {}) do if k.id == kid then return k end end
end
-- every link inside each sector, and the cross-sector ones
function M.all_links()
	local out = {}
	for _, s in ipairs(M.LIST) do for _, l in ipairs(s.links) do table.insert(out, l) end end
	return out
end
function M.practice(sector, pid)
	local s = M.get(sector)
	for _, p in ipairs(s and s.practices or {}) do if p.id == pid then return p end end
end
-- value range of a single part, in lakh, for a client tier (services and recurring: a year of it)
function M.part_range(o, tier)
	local q = o.qty[tier]
	if not q then return nil end
	if o.kind == "services" then return q[1] * o.price[1] * 12, q[2] * o.price[2] * 12 end
	return q[1] * o.price[1], q[2] * o.price[2]
end

return M
