-- The late game on screen (0.6.0): the owner's panel on the Funds tab (offers, sale, listing, board,
-- CEO, other companies, holdings), the company switch, and life after a sale.
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local B = require("game.biz")
local D = require("game.data")
local U = require("game.util")
local LT = require("game.late")
local C, FT = ui.COL, ui.FONT

-- pick which company you're looking at
function app.switch_popup()
	local st = sim.state()
	local list = {}
	for _, co in ipairs(LT.list()) do
		local ceo = LT.ceo_of(co)
		table.insert(list, { label = co.name .. (co == st.co and "  (on screen)" or ""), portrait = false, info = co == st.co,
			sub = "Worth " .. U.money(co.valuation or 0) .. " · you own " .. U.pct(co.founder_pct or 0, 1) .. (ceo and (" · CEO " .. ceo.name) or " · you run it") ..
				(#(co.recs or {}) > 0 and (" · " .. #co.recs .. " decision" .. (#co.recs > 1 and "s" or "")) or ""),
			fn = co ~= st.co and function() LT.switch(co); app.save(); sim.toast("Now looking at " .. co.name .. ".", "info"); app.refresh() end or nil })
	end
	local buttons = {}
	local ok, why = LT.can_found_another()
	table.insert(buttons, { "Start another company", function() app.go("found") end, style = "secondary", enabled = ok })
	table.insert(buttons, { "Close" })
	app.popup({ title = "Your companies", text = ok and "Your 8 slots a quarter are shared between them. What you do at the office and in meetings is for the company on screen." or
		("Your 8 slots a quarter are shared between them. " .. why), list = list, buttons = buttons })
end

-- one offer, as a yes or no
function app.offer_popup(o)
	local co = sim.state().co
	local buttons = {
		{ "Accept", function()
			local m = LT.accept(o); app.save(); app.msg(m, "good", "Deal")
			if not sim.founder() then app.go("work") end
		end, style = "gold" },
	}
	if not o.countered then table.insert(buttons, { "Counter: ask 10% more", function() local m = LT.counter(o); app.save(); app.msg(m) end, style = "secondary" }) end
	if o.pct >= 1 and not co.war and o.source == "inbound" then
		table.insert(buttons, { "Start a bidding war", function() local m = LT.bidding_war(o); app.save(); app.msg(m, "info") end, style = "secondary" })
	end
	table.insert(buttons, { "Decline", function() local m = LT.decline(o); app.save(); app.msg(m) end, style = "danger" })
	table.insert(buttons, { "Not now" })
	app.popup({ title = o.buyer, text = LT.KIND[o.kind] .. ". " .. LT.describe(o) ..
		"\n\n" .. co.name .. " is worth about " .. U.money(co.valuation or 0) .. " on the numbers; you own " .. U.pct(co.founder_pct or 0, 1) .. ". Offers lapse after two quarters.", buttons = buttons })
end

-- choosing where to list
function app.ipo_popup()
	local co = sim.state().co
	local ok, why = LT.can_list()
	if not ok then app.msg(why, nil, "Not ready to list") return end
	local list = {}
	for _, x in ipairs(LT.EXCHANGES) do
		local m = LT.ex_mult(co, x)
		table.insert(list, { label = x.name, portrait = false,
			sub = "Prices you at about " .. U.money((co.valuation or 0) * m) .. " · " .. x.prep .. " quarters to prepare · fees " .. U.pct(x.fee, 1) .. " · your shares locked " .. x.lock .. " quarters" ..
				(x.id == "us" and " · pays up for software, swings more" or x.id == "in" and " · rich prices, big first days" or " · steadier, cheaper"),
			fn = function() local m2 = LT.start_ipo(x.id); app.save(); app.msg(m2, "good", "Getting ready to list") end })
	end
	app.popup({ title = "Take " .. co.name .. " public", text = "Pick an exchange. You'll sell new shares to raise money for the company, and can sell some of your own. After that the market marks you every quarter against the growth you promise.",
		list = list, buttons = { { "Not yet" } } })
end

local function chips(y, title, opts, cur, on)
	ui.text(title, 48, y, 624, { font = FT.tiny, color = C.dim, shadow = false })
	y = y + ui.text_height(title, 624, FT.tiny) + 10
	local w = math.floor((624 - (#opts - 1) * 10) / #opts)
	for i, op in ipairs(opts) do
		ui.button(op[2], 48 + (i - 1) * (w + 10), y, w, 54, function() on(op[1]) end,
			{ style = cur == op[1] and "gold" or "card", tint = cur ~= op[1] and C.card or nil, font = FT.tiny })
	end
	return y + 66
end

-- the owner's panel, at the top of the Funds tab. Returns the new y.
function app.owner_panel(y)
	local st = sim.state()
	local co = st.co
	y = app.section("Owner's desk", y)
	-- your companies and a CEO
	local ceo = LT.ceo_of()
	ui.card(24, y, 672, 130)
	local yy = y + 16
	yy = app.kv("Your role", ceo and "Chairman (CEO: " .. ceo.name .. ")" or "Founder & CEO", yy, ceo and C.gold or C.text)
	yy = app.kv("You own", U.pct(co.founder_pct or 0, 1) .. " · worth " .. U.money((co.valuation or 0) * (co.founder_pct or 0)), yy, C.money)
	if LT.has_board() then yy = app.kv("The board", LT.CONTROL[LT.control()]:match("^(%a+)") .. " · loyalty " .. math.floor(co.board_loyal or 30), yy, LT.control() == "exposed" and C.bad or C.text) end
	y = y + 146
	local nco = #LT.list()
	local bw = ceo and 324 or 672
	ui.button(nco > 1 and ("Your companies (" .. nco .. ")") or "Your companies", 24, y, bw, 60, app.switch_popup, { style = "card", tint = C.card, font = FT.small })
	if ceo then
		ui.button("Replace the CEO", 372, y, 324, 60, function()
			app.popup({ title = "Let " .. ceo.name .. " go?", text = "Severance is a year's pay (" .. U.money(ceo.salary) .. "). You'd run " .. co.name .. " yourself again, and every decision comes back to you.",
				buttons = { { "Let them go", function() local m = LT.fire_ceo(); app.save(); app.msg(m) end, style = "danger" }, { "Keep them" } } })
		end, { style = "card", tint = C.card, font = FT.small })
	end
	y = y + 76
	-- listed: the share price and what you promise
	if co.listed then
		local L = co.listed
		local x = LT.exchange(L.ex)
		ui.card(24, y, 672, 170, C.card3)
		yy = y + 16
		yy = app.kv("Listed in " .. x.short, "₹" .. string.format("%.0f", LT.price()) .. " a share (listed at ₹" .. L.issue .. ")", yy, C.gold)
		yy = app.kv("Market value", U.money(L.mcap), yy, C.money)
		yy = app.kv("Record", L.beats .. (L.beats == 1 and " beat, " or " beats, ") .. L.misses .. (L.misses == 1 and " miss" or " misses"), yy)
		yy = app.kv("Your shares", st.q < L.lock_q and ("locked until " .. U.qname(L.lock_q)) or "free to sell", yy, st.q < L.lock_q and C.warn or C.good)
		y = y + 186
		local opts = {}
		for _, id in ipairs(LT.GUIDE_ORDER) do table.insert(opts, { id, LT.GUIDE[id][2] .. " " .. U.pct(LT.GUIDE[id][1], 0) }) end
		y = chips(y, "Growth you promise for next quarter (beat it and the price rises; miss it and it falls)", opts, L.guide, function(g) L.guide = g; app.save(); app.refresh() end)
		if st.q >= L.lock_q and co.founder_pct > 0.02 then
			local sells = { { 0.01, "Sell 1%" }, { 0.025, "Sell 2.5%" }, { 0.05, "Sell 5%" } }
			y = chips(y, "Sell shares in a block deal (5% discount; the price dips about 2% for each 1% sold)", sells, nil, function(f)
				local val = L.mcap * f * 0.95 * (1 - LT.TAX)
				app.popup({ title = "Sell " .. U.pct(f, 1) .. "?", text = "About " .. U.money(val) .. " after tax. You'd own " .. U.pct(co.founder_pct - f, 1) .. "." ..
					(co.founder_pct - f < 0.26 and "\nBelow about 26%, the board can turn on you after two bad quarters." or ""),
					buttons = { { "Sell", function() local m = LT.sell_shares(f); app.save(); app.msg(m, "good") end, style = "gold" }, { "Keep them" } } })
			end)
		end
	elseif co.ipo then
		local x = LT.exchange(co.ipo.ex)
		ui.card(24, y, 672, 90, C.card3)
		ui.text("Listing in " .. x.short .. " at the end of " .. U.qname(co.ipo.ready_q - 1) .. ".", 48, y + 16, 620, { font = FT.bold, color = C.gold, shadow = false, fit = true })
		ui.text("Bankers are preparing the offer. Set how much to sell below.", 48, y + 54, 620, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + 106
		y = chips(y, "New shares the company sells (money for the company; everyone is diluted)", { { 0.1, "10%" }, { 0.15, "15%" }, { 0.2, "20%" }, { 0.25, "25%" } }, co.ipo.fresh,
			function(v) co.ipo.fresh = v; app.save(); app.refresh() end)
		y = chips(y, "Of the company, from your own shares (money for you)", { { 0, "None" }, { 0.05, "5%" }, { 0.1, "10%" } }, co.ipo.ofs,
			function(v) co.ipo.ofs = v; app.save(); app.refresh() end)
	else
		local ok = LT.can_list()
		ui.button("Take " .. co.name .. " public", 24, y, 672, 64, app.ipo_popup, { style = ok and "gold" or "card", tint = (not ok) and C.card or nil, font = FT.small })
		y = y + 80
	end
	-- offers
	local offers = LT.offers()
	if #offers > 0 then
		y = app.section("Offers for " .. co.name, y)
		for _, o in ipairs(offers) do
			local now = LT.proceeds(o)
			ui.button("", 24, y, 672, 96, function() app.offer_popup(o) end, { style = "card", tint = C.card3 })
			ui.text(o.buyer .. " · " .. LT.KIND[o.kind], 48, y + 14, 620, { font = FT.bold, shadow = false, fit = true })
			ui.text((o.pct >= 1 and "Whole company " or (U.pct(o.pct, 0) .. " stake, valuing it at ")) .. U.money(o.price) .. " · you'd take home " .. U.money(now) .. (o.source == "war" and " · bidding war" or ""),
				48, y + 54, 620, { font = FT.tiny, color = C.gold, shadow = false, fit = true })
			y = y + 108
		end
	end
	if co.war then
		ui.text("Bidding war under way: rival bids arrive next quarter.", 32, y, 656, { font = FT.small, color = C.gold, shadow = false }); y = y + 44
	elseif co.sale then
		ui.text("Bankers are running a sale: bids arrive next quarter.", 32, y, 656, { font = FT.small, color = C.gold, shadow = false }); y = y + 44
	elseif (co.valuation or 0) >= 10000 then
		ui.button("Put " .. co.name .. " up for sale", 24, y, 672, 60, function()
			app.popup({ title = "Sell " .. co.name .. "?", text = "Bankers approach IT firms, private equity and strategic buyers. Two to four bids arrive next quarter, usually a little above walk-in offers. Their fee is 1.5% of the price if you sell; nothing if you don't.",
				buttons = { { "Hire the bankers", function() local m = LT.start_sale(); app.save(); app.msg(m, "info") end, style = "gold" }, { "Not now" } } })
		end, { style = "card", tint = C.card, font = FT.small })
		y = y + 76
	end
	return y + 10
end

-- life between companies: the handover, what you've sold, shares you still hold
function app.between_panel(y)
	local st = sim.state()
	local h = st.handover
	if h and st.q < h.until_q then
		ui.card(24, y, 672, 130, C.card3)
		ui.text("Handing over " .. h.co .. " to " .. h.buyer, 48, y + 16, 620, { font = FT.bold, shadow = false, fit = true })
		ui.text((h.until_q - st.q) .. " quarter" .. (h.until_q - st.q > 1 and "s" or "") .. " to go · " .. h.done .. " of " .. h.need .. " done · earnout up to " .. U.money(h.earn) ..
			"\nOne Handover meeting a quarter (Business district) keeps it safe.", 48, y + 54, 620, { font = FT.tiny, color = C.dim, shadow = false })
		y = y + 146
	end
	if st.holdings and #st.holdings > 0 then
		y = app.section("Shares you still hold", y)
		for _, hh in ipairs(st.holdings) do
			ui.button("", 24, y, 672, 80, function()
				app.popup({ title = hh.name, text = "You own " .. U.pct(hh.pct, 1) .. ", worth about " .. U.money(hh.val) .. ".", buttons = {
					{ "Sell it all", function() local m = LT.sell_holding(hh); app.save(); app.msg(m, "good") end, style = "gold" }, { "Hold" } } })
			end, { style = "card", tint = C.card })
			ui.text(hh.name, 48, y + 12, 400, { font = FT.bold, shadow = false, fit = true })
			ui.text(U.pct(hh.pct, 1) .. " · " .. U.money(hh.val), 48, y + 46, 600, { font = FT.tiny, color = C.dim, shadow = false })
			y = y + 92
		end
	end
	if st.exits and #st.exits > 0 then
		y = app.section("Companies you've sold", y)
		for _, e in ipairs(st.exits) do
			ui.text(e.name .. " to " .. e.buyer .. " (" .. U.qname(e.q) .. "): " .. U.money(e.take) .. " to you", 48, y, 624, { font = FT.small, color = C.dim, shadow = false, fit = true })
			y = y + 40
		end
	end
	return y
end
