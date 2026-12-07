-- Drags every scrolling screen with a simulated finger and checks the list follows it.
-- Usage: lua5.1 tests/scroll.lua <game dir>
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub")
G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local R = require("game.romance")
ui.init()
G.strict_pick = true
app.go("create")
for _, b in ipairs(ui._buttons()) do if b.label == "Start my career" then b.cb() break end end
while app.has_popup() do app.close_popup() end
local st = sim.state()
R.ensure_city("delhi")
for i = 1, 14 do st.women[i].rom = { aff = 30 + i, status = i % 3 == 0 and "dating" or "met", since = 0, last = st.q, dates = 1, nights = 0 } end
local t = 0
socket.gettime = function() return t end
-- a 1080x2400 phone: the GUI is scaled 1.5 (fit); Defold's action.y is stretched by 2400/1280 = 1.875
window.get_size = function() return 1080, 2400 end
G.pick_kx, G.pick_ky = 1, 1.25
local function act(x, top_y, pressed, released)
	return { x = x, y = (1280 - top_y) / 1.25, pressed = pressed, released = released }
end
local function drag(id, x, from, to)
	local r0 = ui.scrolls[id]
	local off0 = r0 and r0.off or 0
	ui.on_input(act(x, from, true, false))
	for k = 1, 12 do t = t + 0.016; ui.on_input(act(x, from + (to - from) * k / 12)) end
	t = t + 0.3      -- hold still, so no fling
	ui.on_input(act(x, to, false, true))
	for _ = 1, 60 do t = t + 0.016; ui.update(0.016) end
	local st = ui.scrolls[id]
	return st and (st.off - off0) or 0, st and st.max or -1
end
local function check(name, id, x, from, to)
	local moved, max = drag(id, x, from, to)
	print(string.format("%-14s max %5.0f  finger %4.0f  list moved %5.0f", name, max, from - to, moved))
	assert(max > 0, name .. ": nothing to scroll")
	assert(math.abs(moved - math.min(max, from - to)) < 2, name .. ": the list didn't follow the finger")
end
-- Love is a paged grid now: 14 women in "Just met"/"Close" filters, pages work, a tap opens her card
for i = 15, 40 do st.women[i].rom = { aff = 10 + i, status = "met", since = 0, last = st.q, dates = 0, nights = 0 } end
app.go("life"); for _, b in ipairs(ui._buttons()) do if b.label == "Love" then b.cb() break end end
local function btn(prefix) for _, b in ipairs(ui._buttons()) do if b.label:sub(1, #prefix) == prefix and b.enabled then return b end end end
btn("Just met").cb()
assert(btn("Next"), "a second page")
btn("Next").cb(); btn("Next").cb()
assert(not btn("Next"), "three pages of 12 for 36 women")
for _, b in ipairs(ui._buttons()) do if b.label == "" and b.enabled then b.cb() break end end
assert(app.has_popup(), "tapping a face opens her card")
while app.has_popup() do app.close_popup() end
-- long lists are paged: Next moves to the next page, which starts at a row boundary
app.go("help")
local st0 = ui.scrolls.help
assert(st0 and st0.pages and #st0.pages > 1, "help is paged")
local p1 = st0.pages[2]
local function btn2(label) for _, b in ipairs(ui._buttons()) do if b.label == label and b.enabled then return b end end end
btn2("Next →").cb()
assert(ui.scrolls.help.page == 2 and ui.scrolls.help.off == p1, "page 2")
assert(btn2("← Prev"), "can go back")
print("help pages: " .. #ui.scrolls.help.pages)
print("scroll ok")
-- regression (0.4.1): paged lists must stay on their page through re-renders, show only whole rows
-- of that page, and the hidden rows can't be tapped
local function shown(n) local q = n while q do if q.off or not q.alive then return false end q = q.parent end return true end
local function visible_rows(prefix)
	local out = {}
	for _, n in pairs(G.nodes) do
		if n.alive and n.text and n.text:sub(1, #prefix) == prefix and shown(n) then
			table.insert(out, tonumber(n.text:match("(%d+)$")))
		end
	end
	table.sort(out); return out
end
local list = {}
for i = 1, 24 do table.insert(list, { label = "Row " .. i, fn = function() end }) end
app.go("life")
app.popup({ title = "Pick one", list = list, buttons = { { "Cancel" } } })
local pr = ui.scrolls.popup_list
assert(pr and pr.pages and #pr.pages > 1, "a long popup list is paged")
-- where page 2's first row actually is on screen: at the top of the list, not where it sits on page 1
local function row_top(label)
	for _, n in pairs(G.nodes) do if n.alive and n.text == label and shown(n) then local _, y = G.world(n) return 1280 - y end end
end
local p1 = visible_rows("Row ")
local top1 = row_top("Row 1")
btn2("Next →").cb()
app.refresh(); app.refresh()
for _ = 1, 120 do t = t + 0.016; ui.update(0.016) end     -- two seconds of frames, as on the phone
assert(ui.scrolls.popup_list.page == 2, "page 2 survives re-renders")
local p2 = visible_rows("Row ")
local top2 = row_top("Row " .. p2[1])
print(string.format("page 1: Row 1 drawn at y %.0f; page 2: Row %d drawn at y %.0f", top1, p2[1], top2))
assert(math.abs(top2 - top1) < 2, "page 2's first row must sit where page 1's first row was")
assert(#p2 > 0 and p2[1] == p1[#p1] + 1, "page 2 starts right after page 1's last row")
-- no row on page 2 hangs below the page bar, and nothing from page 1 is tappable
local r = ui.scrolls.popup_list
for _, b in ipairs(ui._buttons()) do if b.label:match("^Row") then
	local n = tonumber(b.label:match("%d+")); assert(n >= p2[1] and n <= p2[#p2], "row " .. n .. " is tappable off its page")
end end
local taps = 0
local content
for _, n in pairs(G.nodes) do if n.alive and n.text == "Row 6" then content = n.parent end end
for _, b in ipairs(ui._buttons()) do if b.node.parent == content then taps = taps + 1 end end
assert(taps == #p2, "only this page's rows take taps, got " .. taps)
print(string.format("popup pages: %d  page1 rows %d-%d  page2 rows %d-%d", #pr.pages, p1[1], p1[#p1], p2[1], p2[#p2]))
while app.has_popup() do app.close_popup() end
-- the Milestones list (Life > Me) pages the same way
app.go("life"); for _, b in ipairs(ui._buttons()) do if b.label == "Me" then b.cb() break end end
local lid; for id, s in pairs(ui.scrolls) do if id:match("^life_") and s.pages and #s.pages > 1 then lid = id end end
if lid then
	local pg = ui.scrolls[lid].pages
	btn2("Next →").cb(); app.refresh(); app.refresh()
	assert(ui.scrolls[lid].page == 2, "milestones page 2 survives re-renders")
	print("milestones pages: " .. #pg)
end
print("paging regression ok")
-- every paged list: after Next and two seconds of frames, everything shown lies inside the list box
local function inside_check(id)
	local r
	for _, rr in ipairs(ui.regions) do if rr.id == id then r = rr end end
	assert(r, "no region " .. id)
	local bad, n = 0, 0
	for _, it in ipairs(r.all) do
		if shown(it[1]) then
			n = n + 1
			local _, y = G.world(it[1]); local top = 1280 - y
			if top < r.y - 60 or top > r.y + r.h + 4 then bad = bad + 1 end
		end
	end
	print(string.format("  %-12s page %d of %d: %d parts shown, %d outside the list", id, ui.scrolls[id].page, #ui.scrolls[id].pages, n, bad))
	assert(n > 0 and bad == 0, id .. ": rows drawn outside the list")
end
local function page_through(id)
	while true do
		inside_check(id)
		local nb = btn2("Next →"); if not nb then break end
		nb.cb(); for _ = 1, 120 do t = t + 0.016; ui.update(0.016) end
	end
end
app.go("help"); page_through("help")
app.go("life"); for _, b in ipairs(ui._buttons()) do if b.label == "Me" then b.cb() break end end
for id, s in pairs(ui.scrolls) do if id:match("^life_") and s.pages then page_through(id) end end
app.go("city"); app.popup({ title = "Pick one", list = list, buttons = { { "Cancel" } } }); page_through("popup_list")
while app.has_popup() do app.close_popup() end
print("every page inside its list ok")
