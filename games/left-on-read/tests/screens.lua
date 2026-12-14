-- Build every screen headlessly, tap through a short life, and dump screens for render.py.
-- Usage: lua5.1 tests/screens.lua <game dir> <out dir>
local dir, outdir = arg[1] or ".", arg[2] or "/tmp/shots"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub")
G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main")
require("game.scr_life")
require("game.scr_love")
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")

math.randomseed(5)
ui.init()
local n = 0
local function shot(name)
	n = n + 1
	G.dump(string.format("%s/%02d_%s.json", outdir, n, name), ui.root)
end
local function tap(label)
	for _, b in ipairs(ui._buttons()) do
		if b.label == label and b.enabled then b.cb(); return true end
	end
	local all = {}
	for _, b in ipairs(ui._buttons()) do table.insert(all, b.label) end
	error("no enabled button: " .. label .. " (have: " .. table.concat(all, " | ") .. ")")
end
local function close_popups() while app.has_popup() do app.close_popup() end end
-- every labelled button on the screen and none on top of another
local function no_overlap(name)
	local bs = {}
	for _, b in ipairs(ui._buttons()) do
		if b.label ~= "" and not b.label:find("^tab ") then
			local x, y = G.world(b.node); local w, h = b.node.size.x, b.node.size.y
			table.insert(bs, { b.label, x - w / 2, y - h / 2, x + w / 2, y + h / 2 })
		end
	end
	for i = 1, #bs do
		local a = bs[i]
		assert(a[3] >= -1 and a[5] <= 1281, name .. ": " .. a[1] .. " is off the screen")
		for j = i + 1, #bs do
			local b = bs[j]
			local ox = math.min(a[4], b[4]) - math.max(a[2], b[2])
			local oy = math.min(a[5], b[5]) - math.max(a[3], b[3])
			assert(not (ox > 2 and oy > 2), name .. ": '" .. a[1] .. "' overlaps '" .. b[1] .. "'")
		end
	end
end

app.go("title"); shot("title")
tap("New life"); shot("create1"); no_overlap("create1")
tap("Next"); shot("create2"); no_overlap("create2")
tap("Next"); shot("create3"); no_overlap("create3")
tap("Next"); tap("Cricket"); tap("Reading"); tap("Trekking"); shot("create4"); no_overlap("create4")
tap("Next"); tap("Gym rat"); tap("Intuitive"); tap("Charmer"); tap("Casanova"); shot("create_traits"); no_overlap("create_traits")
tap("Next"); tap("photo cool"); tap("photo dog"); tap("photo travel"); shot("create5"); no_overlap("create5")
tap("Next")
for i = 1, 3 do
	tap("prompt " .. i)
	if i == 1 then shot("pick_prompt") end
	for _, b in ipairs(ui._buttons()) do if b.label == ({ "My love language is…", "A perfect Sunday looks like…", "The way to win me over is…" })[i] then b.cb() break end end
	if i == 1 then shot("pick_answer") end
	tap("answer 2")
end
shot("create6_done"); no_overlap("create6")
tap("Start my life"); shot("bio")
close_popups()
shot("life"); no_overlap("life")
app.go("swipe"); shot("swipe_tip"); close_popups(); shot("swipe")
-- swipe through the deck: right on everyone
local guard = 0
while sim.state().swipes > 0 and love.top() and guard < 20 do
	guard = guard + 1
	tap("Like")
	if app.has_popup() then shot("match"); close_popups() end
end
shot("swipe_empty")
app.go("chats"); shot("chats_tip"); close_popups(); shot("chats")
-- chat with the first match until something happens
local act = love.active()
assert(#act > 0, "no matches at all")
local id = act[1].id
for round = 1, 12 do
	local h = love.h(id)
	if h.turn == "me" and not h.ghost then
		app.go("chat", { id = id })
		if round == 1 then shot("chat_first"); no_overlap("chat") end
		if love.can_date(id) then break end
		if love.can_ask(id) then tap("Ask her out") else tap("tone warm") end
	end
	sim.do_action("work"); close_popups()
	app.after(); close_popups()
end
app.go("chat", { id = id }); shot("chat_later")
app.go("her", { id = id }); shot("her"); no_overlap("her")
app.go("profile", { id = id, from = "her" }); shot("profile")
app.go("viewer", { id = id, slot = "n1", back = "her", args = { id = id } }); shot("viewer")
-- force a date
love.h(id).yes = true
love.h(id).stage = "matched"
app.go("date_pick", { id = id }); shot("date_pick"); no_overlap("date_pick")
tap("venue cheap"); shot("date1")
for k = 1, 3 do
	local b = ui._buttons()
	-- the three choices are the big buttons on the date screen
	for _, bt in ipairs(b) do if bt.label ~= "" then bt.cb() break end end
	if k == 1 then shot("date2") end
end
shot("date_result")
close_popups()
app.go("people"); shot("people")
app.go("me"); shot("me")
app.go("filter"); shot("filter")
app.go("help", { back = "me" }); shot("help")
app.go("settings", { back = "me" }); shot("settings")
-- play a few seasons quickly
for i = 1, 40 do sim.do_action(({ "work", "gym", "read", "netflix" })[i % 4 + 1]); app.after(); close_popups() end
app.go("life"); shot("life_later")
app.go("ending"); shot("ending")
print("screens ok, textures in use: " .. ui.texture_count())
