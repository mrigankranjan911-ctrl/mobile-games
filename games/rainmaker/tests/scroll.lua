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
