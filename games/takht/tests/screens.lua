-- Taps through whole lives headlessly and dumps screens for render.py and layout_check.py. lua5.1 tests/screens.lua . <out dir>
local dir, out = arg[1] or ".", arg[2] or "/tmp/shots"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir; gui.EASING_OUTCUBIC = 0
local ui, app, sim = require("game.ui"), require("game.app"), require("game.sim")
require("game.scr_start"); require("game.scr_life"); require("game.scr_harem"); require("game.scr_war")
local W, D, K, auto = require("game.women"), require("game.data"), require("game.matters"), require("game.auto")
math.randomseed(11); ui.init(); local n = 0
local function ok(w) assert(not app.last_error, tostring(w) .. ": " .. tostring(app.last_error)) end
local function shot(name) n = n + 1; ok(name); G.dump(string.format("%s/%03d_%s.json", out, n, name), ui.root) end
local function find(label) for i = #ui._buttons(), 1, -1 do local b = ui._buttons()[i]; if (b.label:sub(1, #label) == label or b.name == label) and b.enabled then return b end end end
local function tap(label) local b = find(label); if not b then local all = {}; for _, q in ipairs(ui._buttons()) do all[#all + 1] = q.label .. (q.enabled and "" or " (off)") end; error("no button: " .. label .. " (have: " .. table.concat(all, " | ") .. ")") end; b.cb(); ok(label) end
local pn = {}
local function popups(every, pick) local g = 0; while app.has_popup() and g < 60 do g = g + 1; local p = app.current_popup(); local key = p.title or "?"; if every and not pn[key] then pn[key] = true; shot("pop_" .. key:gsub("[^%w]", ""):sub(1, 24)) end; local l = {}; for _, x in ipairs(p.buttons) do if x.enabled ~= false then l[#l + 1] = x end end; local b = l[pick and math.random(#l) or 1]; app.close_popup(b[2]); ok(p.title) end end
local function fight() local g = 0; while app.nav.name == "battle" and g < 9 do g = g + 1; if sim.state().bt.over then shot("battle_over"); tap("Go on") else if g < 3 then shot("battle") end; tap(({ "guns", "line", "charge" })[math.random(3)]) end end end

-- a photo of your own, wide and tall, is framed and never stretched
do local photo = require("game.photo"); local ot = photo.tex; sim.new(auto.person(), nil, {}); sim.state().face = app.random_face()
	for _, pic in ipairs({ "nadira_c", "sundari_p" }) do photo.tex = function() return ui.photo_tex(pic) end
		app.opts.frame = { z = 1, u = .5, v = .3 }; app.go("frame"); shot("frame_" .. pic); tap("zoom in"); tap("zoom in"); tap("zoom in"); local sw = ui.swipers[1]; sw.move(-60, 40); sw.release(-60, 40); assert(app.opts.frame.u > .5 and app.opts.frame.v > .3, "drag moves it"); shot("framed_" .. pic); tap("Centre it"); assert(app.opts.frame.u == .5); app.opts.frame = { z = 2.2, u = .5, v = .16 }; app.go("frame"); shot("face_" .. pic); tap("That's me"); shot("me_photo_" .. pic) end
	photo.tex = ot; app.opts.frame = { z = 1, u = .5, v = .3 }; app.go("frame"); assert(app.nav.name == "me"); app.opts.frame = { z = 1, u = .5, v = .3 } end
app.go("title"); shot("title"); app.go("settings", { back = "title" }); shot("settings"); tap("Credits"); shot("credits"); popups(); app.go("help", { back = "title" }); shot("help")
app.go("title"); tap("New life"); shot("make1"); tap("Dice"); tap("skin2"); tap("robe4"); shot("make1b"); tap("Next"); shot("make2"); tap("pick kayastha"); tap("Next"); shot("make3"); tap("pick lrn"); tap("pick soft"); tap("Begin"); shot("intro"); popups(); shot("home1"); app.go("home")
tap("train lrn"); shot("trained"); popups(); tap("job 1"); shot("job"); popups(true); tap("End the season"); popups(true); popups(true)
local st = sim.state()
for _, v in ipairs({ "women", "me" }) do app.go(v); shot("p1_" .. v) end; app.go("me", { t = "arms" }); shot("p1_arms")
local w1 = sim.known()[1]; st.moves = 0; app.go("woman", { id = w1 }); shot("woman_new"); local l0 = st.w[w1].love; tap("woo talk"); shot("woo"); popups(); assert(st.moves == 0 and st.w[w1].love >= l0, "an evening is free"); shot("woo_done"); assert(not find("woo verse"), "one evening a season")
-- every matter in every phase fits its pop-up
local function matters(l) for _, m in ipairs(l) do app.go("home"); app.matter(m, nil); shot("m_" .. m.id); popups() end end
matters(K.work1); st.fame = 60; st.flags.offered = 1; app.go("home"); shot("home1_offer"); st.queue = { { k = "offer" } }; app.next(); shot("offer"); app.close_popup(app.current_popup().buttons[1][2]); shot("bengal"); popups(); shot("home2")
matters(K.work2); for _, v in ipairs({ "realm", "court", "women", "me" }) do app.go(v); shot("p2_" .. v) end; app.go("court", { t = "x" }); shot("p2_x"); st.moves = 4; tap("envoy ahom"); popups()
st.khaz = 200; st.moves = 4; st.f.raj = 70; app.go("realm"); tap("inv ports"); tap("recruit"); popups(); app.go("house", { id = "raj" }); shot("house"); tap("sit"); shot("sat"); popups(); app.go("house", { id = "raj" }); tap("ask house"); shot("promise"); popups(); st.moves = 4; for _, f in ipairs({ "pur", "ira", "tur" }) do st.f[f] = 80; sim.promise(f, ({ pur = "land", ira = "rank", tur = "gold" })[f]) end; app.go("court", { t = "salt" }); shot("p2_salt")
-- the war, every road
st.men = 40; st.queue = { { k = "illness" } }; app.go("home"); app.next(); shot("illness"); popups(); shot("side"); tap("side dara"); shot("side_dara"); app.close_popup(nil); tap("Claim it yourself"); shot("claim"); app.close_popup(app.current_popup().buttons[1][2]); shot("shuja"); app.close_popup(app.current_popup().buttons[3][2]); ok("fight"); tap("elephant"  and "An elephant"); shot("elephant"); tap("A horse"); fight(); popups(true); if app.nav.name ~= "war" then app.go("war") end; shot("war")
tap("Pay for"); shot("war_month"); popups(); tap("Scout"); popups(); st.men = 160; local g = 0
while st.phase == "war" and g < 60 do g = g + 1; if app.nav.name == "war" then if find("Give battle") then shot("war_foe"); tap("Give battle"); fight(); popups(true) elseif find("Take the throne") then tap("Take the throne"); shot("crown"); tap("rite hindu"); tap("Sit down"); shot("crowned"); popups(true) elseif find("March on") then tap("March on"); popups() else tap("Wait") end else app.go("war") end; if st.over then error("lost: " .. st.over) end; st.men = math.max(st.men, 120) end
assert(st.phase == 3, "never crowned"); popups(); app.go("home"); shot("throne"); tap("danger"); shot("danger"); popups(); tap("jharokha"); shot("window"); popups()
matters(K.work3); matters(K.events); for _, a in ipairs(K.arcs) do matters(a.beats[1].id and {} or (function() local l = {}; for i, b in ipairs(a.beats) do local m = { id = a.id .. i, t = b.t, s = b.s, man = a.man, w = a.w }; for j = 1, #b do m[j] = b[j] end; l[i] = m end; return l end)()) end
st.khaz = 900; st.purse = 9000; st.iqb = 70; st.moves = 4; for _, t in ipairs({ "land", "works", "reform", "laws" }) do app.go("realm", { t = t }); shot("realm_" .. t) end
app.go("realm", { t = "works" }); tap("build palace"); shot("lay"); popups(); shot("building"); app.go("realm", { t = "reform" }); tap("ref survey"); popups(true); app.go("realm", { t = "laws" }); tap("law jizya"); shot("jizya"); app.close_popup(nil); tap("law slave"); popups(true); app.go("realm", { t = "land" }); tap("Take some back"); popups(); tap("prov bengal"); shot("prov"); popups()
st.moves = 4; st.ledger[1].due = 0; for _, t in ipairs({ "f", "x", "salt" }) do app.go("court", { t = t }); shot("court_" .. t) end; tap("settle 1"); shot("settle"); popups(true); for i = 1, 4 do st.ledger[i] = { f = D.F[i].id, k = ({ "land", "rank", "gold", "marriage" })[i], due = 1, made = 1 } end; app.go("court", { t = "salt" }); shot("salt4"); st.moves = 4; tap("settle 4"); popups(true)
app.go("house", { id = "ula" }); shot("house3"); for _, t in ipairs({ "you", "arms", "kids" }) do app.go("me", { t = t }); shot("me_" .. t) end; app.go("me", { t = "arms" }); tap("buy sword"); popups(true)
-- every woman: meeting, page, wish, joining, night, leaving
for i, d in ipairs(W.list) do
	st.queue = { { k = "meet", id = d.id } }; sim.meet(d.id, true); app.go("home"); app.next(); if i % 5 == 0 then shot("meet_" .. d.id) end; popups(); local w = st.w[d.id]; if w.gone then w.gone = nil end; w.love = 80; w.st = nil; w.wish = nil; w.eves = 9; w.eve = nil; w.nt = nil; w.asked_t = nil; w.mt = nil; st.moves = 0; st.men = 60; st.khaz = 500; st.purse = 5000; st.iqb = 70; app.go("woman", { id = d.id }); shot("w_" .. d.id); tap("grant"); if i % 5 == 1 then shot("granted_" .. d.id) end; popups(); st.moves = 4; app.go("woman", { id = d.id }); w.love = 95; tap(sim.can_wed(d.id) and "Ask her to marry" or "Ask her to share"); if i % 9 == 0 then shot("asked_" .. d.id) end; popups(); assert(w.st, d.id); if i % 7 == 0 then app.go("woman", { id = d.id }); shot("in_" .. d.id); tap("She's asked"); shot("night_" .. d.id); popups() end
end
app.go("women", { t = "h" }); shot("harem"); app.go("women", { t = "k" }); shot("known"); app.go("women", { t = "m" }); shot("mahals"); st.moves = 4; app.go("woman", { id = "chandravati" }); tap("Make her first"); shot("first"); popups(true); app.go("woman", { id = "chandravati" }); shot("patrani"); tap("Her mahal"); shot("mahal"); popups(true); app.go("viewer", { id = "shirin", pic = app.pic("shirin") }); shot("viewer")
for i, id in ipairs({ "padmini", "jahanara", "shirin" }) do local c, k = sim.birth(id); c.born = st.mon - ({ 240, 170, 80 })[i]; st.queue = { { k = "birth", id = id, i = k } }; app.next(); shot("birth"); popups() end
app.go("me", { t = "kids" }); shot("kids"); st.moves = 4; tap("kid 1"); shot("kid"); popups(true)
for _, q in ipairs({ { k = "child", i = 2, age = 6 }, { k = "child", i = 1, age = 9 }, { k = "child", i = 2, age = 13 }, { k = "grown", i = 1 }, { k = "leave", id = "shirin" }, { k = "shuja_takes" }, { k = "work_stage", id = "palace", n = 10 }, { k = "work_done", id = "palace" }, { k = "adopt" }, { k = "tired" }, { k = "revolt", id = "bengal" }, { k = "invade", id = "maratha" }, { k = "coup" } }) do st.queue = { q }; app.go("home"); app.next(); shot("q_" .. q.k); if q.k == "coup" then popups(); fight(); popups(true) else local b = app.current_popup().buttons; app.close_popup((b[2] or b[1])[2]); popups(true); fight(); popups(true) end; if st.phase ~= 3 or st.over then break end end
for _, k in ipairs({ "ruin", "bier", "toppled", "nawab", "wazir", "nobody", "peace", "war", "divided", "prisoner" }) do st.over = k; st.overwho, st.overwho2 = "Aditya", "Prithvi"; app.go("ending", { p = 1 }); shot("end_" .. k) end; app.go("ending", { p = 2 }); shot("end2"); tap("And then"); shot("title_after")
app.go("dev"); shot("dev"); tap("Ten years"); popups(); st = sim.state(); for _, v in ipairs({ "home", "realm", "court", "women", "me" }) do app.go(v); shot("late_" .. v) end
-- kingmaker and holding Bengal, and whole lives through the interface with random choices
for s = 1, tonumber(arg[3] or 12) do
	math.randomseed(s * 17); sim.new(auto.person(), s % 2 == 0 and { n = 1, name = "Vikram" } or nil, { janta = s % 3 == 0 }); st = sim.state(); st.face = app.random_face(); app.go("home"); local g = 0
	while not st.over and g < 400 do g = g + 1; popups(true, true); if st.over then break end
		if app.nav.name == "side" then local r = s % 4; if r == 0 then tap("side " .. ({ "dara", "shuja", "aurangzeb" })[math.random(3)]); popups() elseif r == 1 then tap("Hold Bengal"); popups(false, true) else tap("Claim it yourself"); app.close_popup(app.current_popup().buttons[1][2]); popups(true, true) end; if app.nav.name == "home" then app.go(st.bt and "battle" or st.side and "war" or "side") end
		elseif app.nav.name == "battle" then fight() elseif app.nav.name == "ending" then break
		elseif app.nav.name == "crown" then tap("Sit down")
		elseif st.phase == "war" then if st.side == "self" then st.men = math.max(st.men, s % 5 == 2 and 30 or 220) end; app.go(st.side and "war" or "side"); if app.nav.name == "war" then if find("Give battle") then tap("Give battle") elseif find("It's won") then tap("It's won") elseif find("Take the throne") then tap("Take the throne") elseif find("March on") then tap("March on") else tap("Wait") end end
		else for _ = 1, 3 do if not app.has_popup() and st.moves > 0 then app.go("home"); if find("job 1") and math.random() < .6 then tap("job 1") end; popups(true, true) end end; local k = sim.known()[1]; if k and sim.evening_free(k) and app.nav.name == "home" and not app.has_popup() then app.go("woman", { id = k }); tap("woo " .. D.WOO[({ 1, 3, 4, 5 })[math.random(4)]].id); popups(true) end
			if app.nav.name ~= "battle" and not app.has_popup() and not st.over and st.phase ~= "war" then st.moves = 0; app.go("home"); tap("End the "); popups(true, true) end end end
	print("life " .. s .. ": " .. tostring(st.over) .. " in " .. sim.year() .. ", side " .. tostring(st.side)); assert(st.over, "life never ended: " .. tostring(app.nav.name) .. " " .. tostring(st.phase) .. " " .. sim.date())
end
print("screens ok: " .. n .. ", textures " .. ui.texture_count())
