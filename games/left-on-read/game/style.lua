-- Style and status (0.8.0): what you wear, drive and live in, against what you actually have.
-- Women who care about appearances see your style; families check your net worth.
-- Cars and homes can be bought on EMI: you look richer than you are, until the bank comes for it.
local sim = require("game.sim")

local M = {}
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- pts: how it reads (0-100); keep: share of the price it's worth once bought
M.CATS = {
	{ id = "watch", name = "Watch", w = 0.2, keep = 0.5, items = {
		{ id = "bambino", name = "Casio Bambino", price = 3000, pts = 5 },
		{ id = "titan", name = "Titan Edge", price = 9000, pts = 10 },
		{ id = "fossil", name = "Fossil chronograph", price = 15000, pts = 18 },
		{ id = "seiko", name = "Seiko Presage", price = 45000, pts = 30 },
		{ id = "tissot", name = "Tissot PRX", price = 65000, pts = 38 },
		{ id = "tag", name = "TAG Heuer Carrera", price = 300000, pts = 55 },
		{ id = "omega", name = "Omega Seamaster", price = 600000, pts = 70 },
		{ id = "rolex", name = "Rolex Submariner", price = 1300000, pts = 85 },
		{ id = "ap", name = "Audemars Piguet Royal Oak", price = 4500000, pts = 93 },
		{ id = "patek", name = "Patek Philippe Nautilus", price = 9000000, pts = 100 },
	} },
	{ id = "clothes", name = "Wardrobe", w = 0.25, keep = 0.2, items = {
		{ id = "ms", name = "Marks & Spencer", price = 25000, pts = 8 },
		{ id = "hm", name = "H&M", price = 20000, pts = 10 },
		{ id = "jj", name = "Jack & Jones", price = 30000, pts = 12 },
		{ id = "levis", name = "Levi's", price = 35000, pts = 14 },
		{ id = "uniqlo", name = "Uniqlo", price = 40000, pts = 16 },
		{ id = "zara", name = "Zara", price = 50000, pts = 18 },
		{ id = "tommy", name = "Tommy Hilfiger", price = 90000, pts = 28 },
		{ id = "brooks", name = "Brooks Brothers", price = 150000, pts = 40 },
		{ id = "ralph", name = "Ralph Lauren", price = 200000, pts = 45 },
		{ id = "hugo", name = "Hugo Boss", price = 250000, pts = 50 },
		{ id = "armani", name = "Armani", price = 450000, pts = 62 },
		{ id = "burberry", name = "Burberry", price = 700000, pts = 70 },
		{ id = "gucci", name = "Gucci", price = 1200000, pts = 80 },
		{ id = "tomford", name = "Tom Ford", price = 1800000, pts = 88 },
		{ id = "lv", name = "Louis Vuitton", price = 3000000, pts = 100 },
	} },
	{ id = "car", name = "Car", w = 0.3, keep = 0.7, emi = 18, items = {
		{ id = "baleno", name = "Maruti Baleno", price = 800000, pts = 8 },
		{ id = "city", name = "Honda City", price = 1400000, pts = 15 },
		{ id = "creta", name = "Hyundai Creta", price = 1700000, pts = 20 },
		{ id = "fortuner", name = "Toyota Fortuner", price = 4500000, pts = 35 },
		{ id = "bmw3", name = "BMW 3 Series", price = 6000000, pts = 50 },
		{ id = "eclass", name = "Mercedes E-Class", price = 8000000, pts = 60 },
		{ id = "q7", name = "Audi Q7", price = 9000000, pts = 62 },
		{ id = "porsche", name = "Porsche 911", price = 20000000, pts = 88 },
		{ id = "rangerover", name = "Range Rover", price = 25000000, pts = 80 },
		{ id = "rolls", name = "Rolls-Royce Ghost Series II", price = 80000000, pts = 100 },
	} },
	{ id = "home", name = "Home", w = 0.25, keep = 1.0, emi = 36, items = {
		{ id = "rent", name = "Rented 2BHK, Lajpat Nagar", price = 0, pts = 10, rented = true },
		{ id = "dwarka", name = "3BHK, Dwarka", price = 12000000, pts = 25 },
		{ id = "golfcourse", name = "3BHK, Golf Course Road", price = 40000000, pts = 55 },
		{ id = "vasantvihar", name = "Builder floor, Vasant Vihar", price = 100000000, pts = 75 },
		{ id = "camellias", name = "DLF Camellias", price = 400000000, pts = 100 },
	} },
}
M.CAT, M.ITEM = {}, {}
for _, c in ipairs(M.CATS) do
	M.CAT[c.id] = c
	for _, it in ipairs(c.items) do it.cat = c.id; M.ITEM[it.id] = it end
end
M.INTEREST = 1.25      -- an EMI repays a quarter more than you borrowed
M.DOWN = 0.2           -- the down payment

local function me()
	local p = st().player
	p.style = p.style or { home = "rent", clothes = "hm", watch = "titan" }
	p.loans = p.loans or {}
	return p
end

function M.owned(cat) return M.ITEM[me().style[cat]] end

-- 0-100: how you read to someone who notices these things
function M.score()
	local p = me()
	local s = 0
	for _, c in ipairs(M.CATS) do
		local it = M.ITEM[p.style[c.id]]
		s = s + (it and it.pts or 0) * c.w
	end
	return math.floor(s + 0.5)
end

-- what you own, less what you owe
function M.assets()
	local p = me()
	local v = 0
	for _, c in ipairs(M.CATS) do
		local it = M.ITEM[p.style[c.id]]
		if it and not it.rented then v = v + it.price * c.keep end
	end
	return v
end
function M.debt()
	local d = 0
	for _, l in pairs(me().loans) do d = d + l.left end
	return d
end
function M.net_worth()
	local stake = me().startup and (me().startup.equity * me().startup.val) or 0   -- (1.7) your share of your company, on paper
	return me().money + M.assets() - M.debt() + stake
end
function M.emi_total()
	local e = 0
	for _, l in pairs(me().loans) do e = e + l.emi end
	return e
end

-- the price to switch, after selling what you have (and clearing its loan)
local function trade_in(cat)
	local p = me()
	local old = M.ITEM[p.style[cat]]
	local back = old and not old.rented and math.floor(old.price * M.CAT[cat].keep) or 0
	local owe = p.loans[cat] and p.loans[cat].left or 0
	return back - owe
end
function M.quote(id, emi)
	local it = M.ITEM[id]
	local c = M.CAT[it.cat]
	local now = emi and math.floor(it.price * M.DOWN) or it.price
	return now - trade_in(it.cat), emi and math.floor(it.price * (1 - M.DOWN) * M.INTEREST / c.emi) or 0, c.emi
end
function M.buy(id, emi)
	local p = me()
	local it = M.ITEM[id]
	local cat = it.cat
	if p.style[cat] == id then return false, "You already have it." end
	local pay, per = M.quote(id, emi)
	if p.money < pay then return false, "You can't afford the " .. (emi and "down payment" or "price") .. "." end
	p.money = p.money - pay
	p.loans[cat] = nil
	if emi then p.loans[cat] = { left = per * M.CAT[cat].emi, emi = per, missed = 0, item = id } end
	p.style[cat] = id
	sim.log((emi and "Bought on EMI: " or "Bought: ") .. it.name .. ".")
	local mix = M.check_mix()
	return true, "It's yours" .. (emi and (". EMI " .. sim.money(per) .. " a season.") or ".") .. (mix and ("\n\nPeople have started to read you differently: " .. mix.name .. ".") or "")
end

-- each season: EMIs go out; miss two in a row and the bank takes it back, in public
function M.season(p)
	p = me()
	local out = {}
	for cat, l in pairs(p.loans) do
		p.money = p.money - l.emi
		l.left = l.left - l.emi
		if p.money < 0 then l.missed = l.missed + 1 else l.missed = 0 end
		if l.missed == 1 then table.insert(out, "You couldn't cover the " .. M.ITEM[l.item].name .. " EMI. The bank called. Twice.") end
		if l.missed >= 2 then
			local it = M.ITEM[l.item]
			p.loans[cat] = nil
			p.style[cat] = (cat == "home") and "rent" or nil
			sim.gain("rep", -6); sim.gain("stress", 10)
			sim.log("The bank repossessed your " .. it.name .. ".")
			table.insert(out, "The bank repossessed your " .. it.name .. ". Half the colony watched.")
		elseif l.left <= 0 then
			p.loans[cat] = nil
			table.insert(out, "Paid off: " .. M.ITEM[l.item].name .. ". It's really yours now.")
		end
	end
	return out
end

-- owning your home means no rent
function M.rent_k()
	local it = M.owned("home")
	return (it and not it.rented) and 0.75 or 1
end

------------------------------------------------------------------ hidden looks: combinations that read as a type
-- found by owning the right mix; each one some women love and some can't stand.
-- The player sees the name (on Me and in his biodata), never the recipe: `line` is for the design doc only.
M.MIXES = {
	{ id = "regal", name = "Regal monarch", line = "A Patek and a Rolls. You don't enter rooms; you arrive.",
		need = { watch = { "patek" }, car = { "rolls" } }, taste = { sugar = 6, SEDUCTIVE = 4, DRIVEN = 2, HOMELY = -2 } },
	{ id = "oldmoney", name = "Old money", line = "Nothing new, nothing loud, everything expensive.",
		need = { watch = { "omega", "rolex", "patek" }, clothes = { "brooks", "ralph" }, home = { "vasantvihar", "camellias" } }, taste = { HOMELY = 3, DRIVEN = 3, sugar = 3 }, family = 0.1 },
	{ id = "quiet", name = "Quiet millionaire", line = "A Bambino on the wrist and a Camellias address. Nobody guesses.",
		need = { watch = { "bambino", "titan" }, home = { "vasantvihar", "camellias" } }, taste = { NERDY = 4, HOMELY = 3, SEDUCTIVE = -2 }, family = 0.15 },
	{ id = "hipster", name = "Hipster fashionista", line = "Seiko, Brooks Brothers, opinions about coffee.",
		need = { watch = { "seiko" }, clothes = { "brooks" } }, taste = { WITTY = 4, NERDY = 3, WILD = 2, DRIVEN = -1 } },
	{ id = "carnohouse", name = "All car, no house", line = "A German car outside a rented flat.",
		need = { home = { "rent" }, car = { "bmw3", "eclass", "q7", "porsche", "rangerover", "rolls" } }, taste = { sugar = 4, SEDUCTIVE = 2, WILD = 2, HOMELY = -4 }, family = -0.1 },
	{ id = "corner", name = "Corner-office man", line = "Hugo Boss and a Mercedes. Always on a call.",
		need = { clothes = { "hugo", "armani" }, car = { "eclass", "bmw3" } }, taste = { DRIVEN = 4, BOLD = 2, WILD = -2 } },
	{ id = "peacock", name = "Peacock", line = "Louis Vuitton in a Porsche. Subtle as a baraat.",
		need = { clothes = { "lv", "gucci" }, car = { "porsche", "rangerover" } }, taste = { WILD = 4, SEDUCTIVE = 3, SHY = -3, NERDY = -2 } },
	{ id = "gymbro", name = "Gurgaon gym bro", line = "Zara tee, Fortuner, protein shaker in the cup holder.",
		need = { clothes = { "hm", "zara", "jj" }, car = { "fortuner" } }, taste = { BOLD = 3, WILD = 2, NERDY = -2 } },
	{ id = "villain", name = "Bollywood villain", line = "A Rolex and head-to-toe Gucci. Only the background score is missing.",
		need = { watch = { "rolex", "ap" }, clothes = { "gucci", "tomford" } }, taste = { SEDUCTIVE = 4, WILD = 2, SWEET = -2 } },
	{ id = "minimal", name = "Minimalist", line = "Uniqlo, a Casio and a sensible car. Strangely attractive.",
		need = { clothes = { "uniqlo" }, watch = { "bambino", "titan" }, car = { "baleno", "city" } }, taste = { NERDY = 3, SHY = 2, SEDUCTIVE = -1 } },
}

local function has_one(list, id)
	for _, x in ipairs(list) do if x == id then return true end end
	return false
end
function M.mix()
	local p = me()
	for _, m in ipairs(M.MIXES) do
		local ok = true
		for cat, list in pairs(m.need) do if not has_one(list, p.style[cat] or "none") then ok = false end end
		if ok then return m end
	end
	return nil
end
-- a new look you've just found, if any
function M.check_mix()
	local s, m = st(), M.mix()
	s.mixes = s.mixes or {}
	if m and not s.mixes[m.id] then
		s.mixes[m.id] = true
		sim.toast("New look: " .. m.name, "love")
		return m
	end
	return nil
end

------------------------------------------------------------------ what it does to her
-- how much she notices style at all (some don't care in the slightest)
local CARE = { SEDUCTIVE = 0.18, WILD = 0.12, DRIVEN = 0.1, BOLD = 0.06, WITTY = 0.03, SWEET = 0.02, SHY = 0.0, NERDY = 0.0, HOMELY = 0.01 }
function M.pull(w, h)
	if h.style_care == nil then h.style_care = math.random() < 0.25 and 0 or (0.6 + math.random() * 0.8) end
	local k = 0
	for _, t in ipairs(w.traits) do k = math.max(k, CARE[t] or 0) end
	if w.sugar then k = k + 0.2 end
	local a = (M.score() - 30) * k * h.style_care
	local m = M.mix()
	if m then
		if w.sugar and m.taste.sugar then a = a + m.taste.sugar end
		for _, t in ipairs(w.traits) do a = a + (m.taste[t] or 0) end
	end
	return a
end
-- how a family reads you: what you're worth, and what your look says
function M.family_odds()
	local nw = M.net_worth()
	local m = M.mix()
	return clamp((nw - 1000000) / 20000000, -0.1, 0.25) + (m and m.family or 0)
end

sim.living_k = M.rent_k
return M
