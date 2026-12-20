-- Taps through a whole wager headlessly and dumps screens for render.py and layout_check.py.
-- Usage: lua5.1 tests/screens.lua . <out dir>
local dir, out = arg[1] or ".", arg[2] or "/tmp/shots"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
gui.EASING_OUTCUBIC = 0
local ui, app, sim = require("game.ui"), require("game.app"), require("game.sim")
require("game.scr_start"); require("game.scr_play")
local W, P, D, auto = require("game.women"), require("game.people"), require("game.data"), require("game.auto")
math.randomseed(11); ui.init()
local n = 0
local function shot(name) n = n + 1; assert(not app.last_error, name .. ": " .. tostring(app.last_error)); G.dump(string.format("%s/%03d_%s.json", out, n, name), ui.root) end
local function tap(label)
	for i = #ui._buttons(), 1, -1 do local b = ui._buttons()[i]; if b.label == label and b.enabled then b.cb(); assert(not app.last_error, label .. ": " .. tostring(app.last_error)); return true end end
	local all = {}; for _, b in ipairs(ui._buttons()) do all[#all + 1] = b.label .. (b.enabled and "" or " (off)") end
	error("no button: " .. label .. " (have: " .. table.concat(all, " | ") .. ")")
end
local function popups(name) local g = 0; while app.has_popup() and g < 40 do g = g + 1; if name and g <= 6 then shot(name .. g) end; local p = app.current_popup(); local b; for _, x in ipairs(p.buttons) do if x.enabled ~= false then b = x break end end; app.close_popup(b[2]); assert(not app.last_error, tostring(app.last_error)) end end

app.go("title"); shot("title"); app.go("settings", { back = "title" }); shot("settings"); app.go("help", { back = "title" }); shot("help"); app.go("title")
tap("New wager"); shot("make1"); tap("No pretence"); tap("Black tie"); tap("Gold"); shot("make1b")
tap("Next"); shot("make2"); tap("pick lord"); tap("Next"); shot("make3"); tap("Next"); shot("make4"); tap("pick club"); tap("Next"); shot("make5"); tap("pick mira"); tap("Meet Mrs Vane"); shot("wager_intro")
tap("Choose your five"); shot("choose"); for i = 1, #W.list do app.go("choose", { i = i }); if i % 3 == 0 then shot("choose" .. i) end; assert(not app.last_error) end
tap("Choose for me"); shot("choose_full"); tap("Begin"); popups("welcome"); shot("town"); popups("tip")
local st = sim.state()
-- every person in town, every way
for _, p in ipairs(P.list) do
	st.jobs = { { id = p.id, tier = 2 } }; st.moves = 3; st.drunk = _ % 2 == 0
	app.go("person", { id = p.id }); shot("person_" .. p.id)
	tap("way " .. sim.ways(p)[_ % #sim.ways(p) + 1]); if _ % 4 == 0 then shot("job") end; popups()
end
app.go("debts"); shot("debts"); st.moves = 3
for _, v in ipairs({ "home", "women", "wager", "me" }) do app.go(v); shot(v); popups() end
local id = st.picked[1]
app.go("woman", { id = id }); popups("womantip"); shot("woman")
tap("See her"); shot("evening"); popups("evening_r"); tap("Smooth something over"); shot("smooth"); popups()
tap("Ask her for something"); popups("ask_no")
-- every gate of every woman: text fits, all three ways
for k, w in ipairs(W.list) do
	if not st.w[w.id] then st.w[w.id] = { rung = 0, p = 0, o = 20, d = 40, b = 50, r = 0, h = 0, scars = 0, nights = 0, talk = 0, visits = 0, idle = 0, since = 0, ask_cd = 0, log = {} } end
	local s = st.w[w.id]
	for g = 1, 5 do
		s.rung = g - 1; s.p = 100; s.turned = 1
		sim.add_card("Justice Bhargava", w.gates[g].need, g, "grateful", "x"); sim.add_card("Big Raymond", "muscle", 3, "afraid", "x")
		app.go("gate", { id = w.id }); if (g + k) % 3 == 0 then shot("gate_" .. w.id .. g) end
		tap("gate " .. ({ "clean", "crooked", "alone" })[(g + k) % 3 + 1]); if (g + k) % 4 == 0 then shot("gater_" .. w.id .. g) end; popups()
	end
	s.talk = 4; s.rung = 4; s.turned = nil; s.since = 3; s.d = 80; s.nights = 3; st.queue = { { k = "turn", id = w.id } }; app.next(); shot("turn_" .. w.id); popups(k % 4 == 0 and "turnr_" .. w.id or nil)
	app.go("story", { id = w.id }); if k % 3 == 0 then shot("story_" .. w.id) end
	s.rung = 5; s.r = 0; s.o = 60; app.go("woman", { id = w.id }); popups(); shot("top_" .. w.id); app.go("photos", { id = w.id }); if k < 3 or w.solo then shot("photos_" .. w.id) end
end
app.go("viewer", { id = "nell", pic = "nell_u1", back = "photos" }); shot("viewer")
st.over = nil; for _, c in ipairs(st.commissions) do c.by = nil end; st.w[id].called = nil; st.w[id].r = 0; st.w[id].d = 80
app.go("woman", { id = id }); popups(); tap("Make it"); popups("call")
for i, e in ipairs(D.EVENTS) do st.queue = { { k = "event", id = e.id } }; app.next(); shot("event_" .. e.id); popups() end
for i, e in ipairs(D.PAIRS) do st.queue = { { k = "pair", i = i } }; app.next(); shot("pair" .. i); popups() end
for _, q in ipairs({ { k = "knows", id = id }, { k = "child", id = id, age = 12 }, { k = "poached", id = id }, { k = "fall", from = "club", to = "sea", lost = 3 }, { k = "home_knows" }, { k = "left", who = "marit" }, { k = "phase", n = 2 }, { k = "phase", n = 3 } }) do st.queue = { q }; app.next(); popups("q_" .. q.k) end
st.moves = 3; app.go("table", { sel = {} }); shot("table")
-- a crowded late game, and the ending
sim.new(auto.devil({ companion = "kavita", vices = { drink = true, table = true }, home = "club" }), nil, {}); sim.begin(sim.suggest()); auto.run("casual", 50); st = sim.state(); st.seen = { town = true, woman = true }; st.queue = {}
st.w[st.picked[2]].gone = true; st.vane.poach = { id = st.picked[3], at = 99 }
for i = 1, 9 do sim.add_card("Vaishali Deshpande", D.POWERS[i % 6 + 1], i % 5 + 1, "afraid", P.list[i].owe) end
for _, v in ipairs({ "home", "town", "women", "debts", "wager", "me" }) do app.go(v); shot("late_" .. v) end
app.screens.pick = { st.cards[#st.cards].id, st.cards[#st.cards - 6] and st.cards[#st.cards - 6].id }; app.go("debts"); shot("late_debts2"); app.screens.pick = { st.cards[#st.cards].id }; app.go("debts"); shot("late_debts1"); app.screens.pick = {}
app.go("debts", { stake = true }); shot("late_stake"); app.go("woman", { id = st.picked[2] }); shot("gone")
app.go("home"); st.moves = 0; app.refresh(); tap("End the season"); popups("season")
st.over = "won"; app.go("ending"); shot("end0"); tap("What became of them"); for i = 1, 5 do shot("end" .. i); tap(i < 5 and "Next" or "And you?") end; shot("end6"); tap("Same again?"); shot("again")
-- everyone backed pays in the same power: the Wager screen must still fit
for _, set in ipairs({ { "adaeze", "yulan", "seoyeon", "nell", "casey" }, { "adaeze", "yulan", "seoyeon", "katja", "paloma" } }) do sim.new(auto.devil(), nil, {}); sim.state().commissions[1].power = "money"; sim.begin(set); for _, i in ipairs(set) do sim.state().w[i].rung = 4 end; app.go("wager"); shot("same_power") end
-- play three whole wagers through the interface's own queue
for s = 1, 3 do
	math.randomseed(s); sim.new(auto.devil({ companion = "mira", temper = D.TEMPER[s].id }), nil, {}); sim.begin(sim.suggest()); st = sim.state(); st.seen = { town = true, woman = true }
	local g = 0
	while not st.ended and g < 90 do g = g + 1; st.moves = 0; app.go("home"); tap("End the season"); popups(); for _, i in ipairs(sim.living()) do if sim.at_gate(i) then app.go("gate", { id = i }); tap("gate alone"); popups() end end end
	assert(st.ended, "wager never ended")
end
print("screens ok: " .. n .. ", textures " .. ui.texture_count())
