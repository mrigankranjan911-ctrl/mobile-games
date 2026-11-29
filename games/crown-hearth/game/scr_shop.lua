-- Markets by city (each town sells its own goods) and the Highcrown workshops, where the rich
-- commission their own masterworks.
local ui = require("game.ui")
local sim = require("game.sim")
local app = require("game.app")
local D = require("game.data")
local IT = sim.items
local C, F = ui.COL, ui.FONT
local SC = app.screens
local function S() return sim.state() end
local WHITE = vmath.vector4(1, 1, 1, 1)

-- the icon hook for commissioned pieces
ui.custom_lookup = function(id)
	local it = D.ITEM_BY_ID[id]
	if not (it and it.custom) then return nil end
	local m, g = IT.metal(it.metal), IT.gem(it.gem)
	return { base = it.base, tint = m and m.tint, gem_icon = g and g.icon }
end

local function stats_text(it)
	local b = {}
	for _, k in ipairs({ "atk", "def", "str", "agi", "endu", "int", "cha", "cun" }) do
		if it[k] and it[k] ~= 0 then table.insert(b, (it[k] > 0 and "+" or "") .. it[k] .. " " .. k) end
	end
	return table.concat(b, ", ")
end
app.item_stats_text = stats_text

SC.shop = function(a)
	local st = S()
	a.tab = a.tab or "gear"
	local loc = app.loc_def("market")
	ui.background(loc and app.loc_bg(loc) or "loc_market", 0.55)
	app.header((sim.city_name()) .. " market", function() app.go("location", { loc = "market" }) end)
	ui.icon("i_coin", 40, 160, 34, C.coin); ui.text(tostring(st.coin), 64, 144, 200, { font = F.bold })
	local full = sim.cities.is_full(st.city or "vale")
	local tabs = { { "gear", "Gear" } }
	if full then table.insert(tabs, { "gifts", "Gifts" }); table.insert(tabs, { "potions", "Draughts" }) end
	if st.city == "capital" then table.insert(tabs, { "commission", "Commission" }) end
	local tw = math.floor((672 - (#tabs - 1) * 10) / #tabs)
	for i, t in ipairs(tabs) do
		ui.button(t[2], 24 + (i - 1) * (tw + 10), 190, tw, 70, function()
			if t[1] == "commission" then app.go("commission", {}) return end
			ui.scroll_reset("shop"); app.go("shop", { tab = t[1] })
		end, { selected = a.tab == t[1], font = F.small, name = "stab_" .. t[1] })
	end
	local y = ui.scroll_begin("shop", 0, 276, 720, 956) + 4
	local top = y
	local function item_row(name, desc, price, fn, icon)
		ui.panel("parchment", 24, y, 672, 100)
		local tx = icon and 130 or 50
		if icon then ui.item_icon(icon, 40, y + 10, 80) end
		ui.ink(name, tx, y + 14, 520 - tx, { font = F.bold })
		ui.ink(desc, tx, y + 52, 520 - tx, { font = F.small, color = C.ink2 })
		ui.button(price .. "c", 520, y + 16, 156, 68, fn, { enabled = st.coin >= price, font = F.small })
		y = y + 110
	end
	if a.tab == "gear" then
		local items = sim.shop_items()
		if #items == 0 then ui.text("Nothing here you don't already own at your station. Other towns sell other things.", 40, y, 640); y = y + 80 end
		for i = 1, #items do
			local it = items[i]
			item_row(it.name, D.SLOT_NAMES[it.slot] .. ": " .. stats_text(it), sim.price(it.cost), function()
				sim.buy_item(it.id); ui.sfx("good"); ui.float("-" .. sim.price(it.cost), 600, 300, C.coin); app.save(); app.refresh()
			end, it.id)
		end
		if not full then
			ui.text("Every town has its own goods: Stonewatch steel, Goldhaven jewels, Silverwood elven work, southern silks.", 40, y + 10, 640, { font = F.small, color = C.dim })
			y = y + 90
		end
	elseif a.tab == "gifts" then
		for _, g in ipairs(D.GIFTS) do
			item_row(g.name, "A gift. Everyone has favourites.", sim.price(g.cost), function() sim.buy_gift(g.id); ui.sfx("good"); app.save(); app.refresh() end, "g_" .. g.id)
		end
	else
		item_row("Healing draught", "Drink in combat to restore 45% health. You have " .. st.inventory.potions .. ".", sim.price(15), function()
			sim.buy_potion(); ui.sfx("good"); app.save(); app.refresh() end, "potion")
	end
	ui.scroll_end(y - top + 10)
end

------------------------------------------------------------------------------
-- THE WORKSHOPS OF HIGHCROWN: commission a masterwork
------------------------------------------------------------------------------
local function chips(label, y, list, key, a, icon_of)
	ui.text(label, 30, y, 660, { font = F.bold, color = C.gold })
	local n = #list
	local per = math.min(5, n)
	local w = math.floor((660 - (per - 1) * 8) / per)
	for i, e in ipairs(list) do
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		local x, yy = 30 + col * (w + 8), y + 40 + row * 118
		local sel = a[key] == e.id
		ui.button("", x, yy, w, 110, function() a[key] = e.id; a.salt = (a.salt or 0); a.name = nil; app.refresh() end, { style = sel and "wood" or "parchment", selected = sel, name = key .. "_" .. e.id })
		local ic = icon_of(e)
		if ic then ui.item_icon(ic, x + w / 2 - 30, yy + 8, 60) end
		ui.text(e.name, x, yy + 72, w, { font = F.small, align = "center", color = sel and C.text or C.ink, shadow = sel })
	end
	return y + 40 + math.ceil(n / per) * 118 + 10
end

SC.commission = function(a)
	local st = S()
	a.base = a.base or "longsword"; a.metal = a.metal or "gold"; a.gem = a.gem or "ruby"; a.salt = a.salt or 0
	ui.background("loc_hc_market", 0.6)
	app.header("The workshops", function() app.go("shop", { tab = "gear" }) end)
	local top = 150
	local y = ui.scroll_begin("commission", 0, top, 720, 1130)
	ui.text("Name a piece, and the finest smiths and jewellers in the realm will make it. The more splendid, the more people stare.", 30, y, 660, { font = F.small, color = C.dim })
	y = y + 70
	local bases = {}
	for _, b in ipairs(IT.BASES) do if (b.rank or 1) <= st.rank then table.insert(bases, b) end end
	y = chips("What", y, bases, "base", a, function(e) return e.id end)
	y = chips("Metal", y, IT.METALS, "metal", a, function(e) return e.icon end)
	y = chips("Stone", y, IT.GEMS, "gem", a, function(e) return e.icon end)
	-- preview
	local price = IT.price(a.base, a.metal, a.gem)
	local names = IT.names(a.base, a.metal, a.gem, a.salt)
	a.name = a.name or names[(a.salt % #names) + 1]
	local preview = { atk = 0 }
	local b, m, g = IT.base(a.base), IT.metal(a.metal), IT.gem(a.gem)
	preview = {}
	for _, src in ipairs({ b.stats, m.stats, g.stats }) do for k, v in pairs(src) do preview[k] = (preview[k] or 0) + v end end
	ui.panel("parchment", 20, y, 680, 356)
	local spec_icon = { base = a.base, tint = m.tint, gem_icon = g.icon }
	ui.custom_lookup_preview = spec_icon
	local tb = ui.texture("ui_it_" .. a.base, "/assets/ui/it_" .. a.base .. ".png")
	ui.img(tb, 40, y + 24, 150, 150, vmath.vector4(m.tint[1], m.tint[2], m.tint[3], 1))
	if g.icon then ui.item_icon(g.icon, 128, y + 112, 64) end
	ui.ink(a.name, 210, y + 26, 470, { font = F.head })
	ui.ink(D.SLOT_NAMES[b.slot] .. ": " .. stats_text(preview), 210, y + 76, 470, { font = F.small })
	ui.ink("Splendour " .. IT.splendour(a.metal, a.gem) .. " / 9 - people will stare.", 210, y + 112, 470, { font = F.small, color = vmath.vector4(0.45, 0.3, 0.02, 1) })
	ui.button("Another name", 210, y + 160, 220, 66, function() a.salt = a.salt + 1; a.name = nil; app.refresh() end, { style = "parchment", font = F.small })
	ui.ink("Price: " .. price .. " crowns", 450, y + 178, 230, { font = F.bold, align = "right" })
	ui.ink("Pay from:", 30, y + 236, 300, { font = F.small, color = C.ink2 })
	local purses = { { "coin", "Purse " .. st.coin } }
	if st.prov then table.insert(purses, { "march", "March " .. st.prov.treasury }) end
	if st.realm and st.realm.reign then table.insert(purses, { "crown", "Crown " .. st.realm.reign.treasury }) end
	local by = y + 266
	for i, p in ipairs(purses) do
		local ok = IT.can_afford(price, p[1])
		ui.button(p[2], 30 + (i - 1) * 220, by, 210, 70, function()
			local it = IT.commission(a.base, a.metal, a.gem, a.name, p[1])
			if not it then app.msg("You can't afford it.", "bad") return end
			app.save()
			ui.burst(360, 500, C.gold, 40); ui.sfx("fanfare"); ui.vibrate(80)
			app.msg("Weeks later, it is ready: " .. it.name .. ".\n\n" .. it.lore .. " You wear it at once." ..
				(p[1] == "crown" and "\n\n(The people grumble about where their taxes went.)" or (p[1] == "march" and "\n\n(The peasants of the Eastmarch grumble.)" or "")),
				"level", "A masterwork", function() app.go("shop", { tab = "gear" }) end)
		end, { enabled = ok, font = F.small, name = "pay_" .. p[1] })
	end
	y = y + 376
	-- your collection
	if st.custom and #st.custom.items > 0 then
		ui.text("Your masterworks", 30, y, 660, { font = F.bold, color = C.gold }); y = y + 44
		for _, it in ipairs(st.custom.items) do
			ui.panel("parchment", 20, y, 680, 100)
			ui.item_icon(it.id, 34, y + 10, 80)
			ui.ink(it.name, 130, y + 14, 550, { font = F.bold })
			ui.ink(D.SLOT_NAMES[it.slot] .. ": " .. stats_text(it) .. "  -  splendour " .. it.splendour, 130, y + 54, 550, { font = F.small, color = C.ink2 })
			y = y + 110
		end
	end
	ui.scroll_end(y - top + 20)
end
