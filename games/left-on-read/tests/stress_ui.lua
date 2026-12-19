-- The crowded cases: every date moment with a tag on every option, her page with everything at once,
-- the busiest popups, a long season report. Dumps go to the out dir for layout_check.py and render.py.
-- Usage: lua5.1 tests/stress_ui.lua <game dir> <out dir>
local dir, outdir = arg[1] or ".", arg[2] or "/tmp/stress"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui"); local app = require("game.app")
require("game.scr_main"); require("game.scr_life"); require("game.scr_love")
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women"); local J = require("game.johari")
ui.init()
sim.new_game({ first = "Arjun", age = 28, year = 2021, height = 71, school = 2, field = 1, fn = "Marketing", ind = 1, degree = 2, mba = 1,
	ambition = "top", hobbies = { "reading" }, vibe = 5, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 1 }, { q = 2, a = 1 }, { q = 3, a = 1 } }, looking = 2 })
local st = sim.state(); st.pending_matches = {}; st.seen_help = { app = true, chats = true }; st.player.money = 1e9
local n = 0
local function shot(name) n = n + 1; G.dump(string.format("%s/s%03d_%s.json", outdir, n, name), ui.root) end
local function closeall() while app.has_popup() do app.close_popup() end end

-- 1. every date moment, every option tagged with the longest tag
local real_tag = love.option_tag
love.option_tag = function() return "trigger, used twice tonight", "dim" end
local MO = love.MO
local all = {}
for _, m in ipairs(MO.GENERAL) do all[#all + 1] = m end
for _, v in pairs(MO.VENUE) do for _, m in ipairs(v) do all[#all + 1] = m end end
all[#all + 1] = MO.DOOR
local h = love.h("w31"); h.stage = "dating"
for _, m in ipairs(all) do
	local d = love.start_date("w31", "fine")
	d.beats[1] = m
	d.last = { d = 5, text = "She goes quiet, then laughs at herself. \"Okay. That worked.\"" }
	app.go("date", { date = d }); shot("date_" .. m[1])
end
love.option_tag = real_tag

-- 2. her page with everything: married, a kid, title, pull, nickname, window full, long notes, stories, an ask
local w = W.by_id.w24
local eh = love.h("w24")
eh.stage, eh.rel, eh.affection, eh.pull, eh.title, eh.nick = "dating", "fwb", 72, 85, "rebel", "my bad idea"
eh.jo = { open = true, blind = true, hidden = true, drive = true }
eh.dates, eh.good, eh.nights, eh.matched = 9, 7, 8, true
eh.notes = { "Her trigger: she lights up when you're sweet, though she'd never say that's her.", "She let you in. Under it all she's curious, and almost nobody gets to see it.", "Something neither of you knew: she wants to break the rules.", "Everything she was told not to do, she's doing with you." }
eh.told, eh.tales = nil, nil
eh.talks = 6
for i = 1, 8 do love.tell_story(w, eh) end
eh.ask, eh.ask_from = "toy", sim.sidx()
for off = 0, 2400, 400 do ui.vscrolls["her_w24"] = { off = off }; app.go("her", { id = "w24" }); shot("her_full_" .. off) end
eh.ask = "stay"; eh.ask_from = sim.sidx(); eh.stay = { aff = 70, why = "test", back = sim.sidx() + 4 }
ui.vscrolls["her_w24"] = { off = 400 }; app.go("her", { id = "w24" }); shot("her_stay")
eh.ask = nil
-- profile with every row
w.kid = "a 4-year-old daughter"
for off = 0, 1600, 400 do ui.vscrolls["profile_w24"] = { off = off }; ui.vscrolls["prof_w24"] = { off = off }; app.go("profile", { id = "w24", from = "people" }); shot("profile_" .. off) end

-- 3. chat: tagged options and a long story message
eh.turn, eh.ghost = "me", nil
eh.jo = { open = true, blind = true, backfire = 1 }
eh.msgs = {}
table.insert(eh.msgs, { f = "her", t = "The truth is I look after everyone because for a long time nobody looked after me. I don't talk about that. I'm talking about it now." })
table.insert(eh.msgs, { f = "me", t = "I'm glad you told me." })
eh.hook = { topic = "late", text = "Up late again. What's keeping you awake, my bad idea?" }
table.insert(eh.msgs, { f = "her", t = eh.hook.text })
eh.opt_cache = nil
app.go("chat", { id = "w24" }); shot("chat_tags")

-- 4. popups: where tonight (married, drive known), the guess, a season report
eh.jo = { open = true, drive = true }
app.go("her", { id = "w24" })
app.night_then("w24", function() end); shot("pop_where_married"); closeall()
local young = love.h("w02"); young.stage = "dating"; young.jo = {}
app.go("her", { id = "w02" })
app.night_then("w02", function() end); shot("pop_where_young"); closeall()
eh.jo = { open = true }; eh.told = { open = 1, blind = 3, hidden = 0 }
app.go("her", { id = "w24" })
for _, b in ipairs(ui._buttons()) do if b.label == "What gets to her?" then b.cb() end end
shot("pop_guess"); closeall()
local lines = {}
for i = 1, 6 do lines[#lines + 1] = "Pallavi sees you differently now: her rebellion. She's started calling you \"my bad idea\"." end
lines[#lines + 1] = "Gayatri bought you Omega Seamaster. \"You deserve nice things. Mostly because I'm seen with you.\""
lines[#lines + 1] = "Ritika keeps bringing up her cousin's engagement. Pointedly."
app.popup({ title = "Wedding season, 2022", text = table.concat(lines, "\n"), mood = "level", buttons = { { "Next season" } } }); shot("pop_report"); closeall()

-- 5. Me pages
table.insert(st.player.kids or {}, { mom = "w24", born = 0, illicit = true })
st.player.kids = st.player.kids or {}
for p = 1, 4 do ui.scrolls["me"] = { page = p }; app.go("me"); shot("me_" .. p) end
-- 6. 1.1: leave him?, her nickname for you, what you call her, close calls
local nh = love.h("w30"); nh.stage, nh.affection, nh.pull, nh.title, nh.nick, nh.nick_new, nh.her_nick, nh.ask = "dating", 85, 70, "hubby", "hubby", true, "wifey", "leave"
nh.ask_from = sim.sidx()
for off = 0, 800, 400 do ui.vscrolls["her_w30"] = { off = off }; app.go("her", { id = "w30" }); shot("her_leave_" .. off) end
nh.ask = nil
app.go("her", { id = "w30" })
for _, b in ipairs(ui._buttons()) do if b.label == "Call her something" then b.cb() end end
shot("pop_name"); closeall()
for _, r in ipairs({ "husband", "parents", "caught" }) do
	st.close_call = { id = "w30", risk = r }
	app.after(); shot("pop_close_" .. r); closeall()
end
st.close_call = nil
-- 7. 1.2: her life, trips, her husband's week, her voice on a date
local th = love.h("w30"); th.stage, th.talks, th.her_nick, th.title, th.nick = "dating", 2, "mummy", "indulge", "baby"
th.hub = { true, true }; st.slot = 2
th.trip, th.trip_plan = nil, { kind = "holiday", where = "Dubai with the family", s = sim.sidx() + 2 }
for off = 0, 1600, 400 do ui.vscrolls["her_w30"] = { off = off }; app.go("her", { id = "w30" }); shot("her_life_" .. off) end
th.trip_plan, th.trip = nil, { kind = "work", where = "on a long-haul roster out of Dubai", till = sim.sidx() }
ui.vscrolls["her_w30"] = { off = 400 }; app.go("her", { id = "w30" }); shot("her_away")
th.trip = nil
app.night_then("w30", function() end); shot("pop_where_blocked"); closeall()
local vd = love.start_date("w30", "fine")
vd.last = { d = 0, text = "\"Eleven courses, baby. Mummy wants to watch you try every one.\"" }
app.go("date", { date = vd }); shot("date_voice")
-- 8. 1.3: background bar, body count, in bed; your window on Me
local mh = love.h("w30"); mh.nights, mh.talks, mh.affection = 4, 4, 80
for off = 0, 400, 400 do ui.vscrolls["her_w30"] = { off = off }; app.go("her", { id = "w30" }); shot("her_mould_" .. off) end
ui.vscrolls["profile_w30"] = { off = 300 }; ui.vscrolls["prof_w30"] = { off = 300 }; app.go("profile", { id = "w30", from = "people" }); shot("profile_bg")
st.player.his = { self = { cur = "Mummy's breeder" }, seen = { cur = "the husband they never had" } }
for p = 1, 4 do ui.scrolls["me"] = { page = p }; app.go("me"); shot("me_window_" .. p) end
-- 9. 1.3: babies with you, every row at once
local bh = love.h("w30")
bh.stage, bh.nights, bh.talks, bh.affection, bh.pull, bh.title, bh.nick, bh.her_nick = "dating", 6, 5, 90, 85, "hubby", "hubby", "wifey"
bh.hub = { true, false }
st.player.kids = { { mom = "w30", born = 0, illicit = true }, { mom = "w30", born = 0 }, { mom = "w30", born = sim.sidx() + 3 } }
for off = 0, 2000, 400 do ui.vscrolls["her_w30"] = { off = off }; app.go("her", { id = "w30" }); shot("her_babies_" .. off) end
-- 9b. 1.4: watching her
st.watch = { w29 = true, w13 = true, w58 = true }
love.h("w29").leave_at = sim.sidx() + 2
ui.vscrolls["profile_w29"] = { off = 0 }; ui.vscrolls["prof_w29"] = { off = 0 }; app.go("profile", { id = "w29", from = "swipe" }); shot("watch_profile")
app.go("profile", { id = "w58", from = "swipe" }); shot("watch_profile_plain")
ui.scrolls["people"] = { page = 1 }; app.go("people"); shot("watch_notes")
love.h("w29").leave_at = nil
-- 9c. 1.5: the paused app, the family row, a high-intensity FWB
love.set_paused(true); app.go("swipe"); shot("swipe_paused"); love.set_paused(false); app.go("swipe"); shot("swipe_resumed")
local dh, mh2 = love.h("w111"), love.h("w42")
dh.stage, dh.talks, dh.exch, mh2.stage, mh2.talks, mh2.exch = "dating", 2, 4, "dating", 3, 4
for off = 0, 800, 400 do ui.vscrolls["her_w111"] = { off = off }; app.go("her", { id = "w111" }); shot("family_hint_" .. off) end
dh.fam_known, mh2.fam_known = true, true
for off = 0, 800, 400 do ui.vscrolls["her_w42"] = { off = off }; app.go("her", { id = "w42" }); shot("family_named_" .. off) end
local fh = love.h("w20"); fh.stage, fh.rel, fh.fwb_mode, fh.tame_until = "dating", "fwb", "high", sim.sidx() + 3
ui.vscrolls["her_w20"] = { off = 0 }; app.go("her", { id = "w20" }); shot("fwb_high")
-- 9d. 1.6: how she sees you, at every level of knowing, and the naming popup with all 11 names
do
	local qh = love.h("w33")
	qh.stage, qh.rel, qh.affection, qh.pull, qh.dates, qh.good, qh.her_nick = "dating", "fwb", 84, 60, 5, 5, "my queen"
	qh.prov, qh.cons, qh.cons_n, qh.id = 34, 41, 5, "w33"
	for _, rd in ipairs({ 0, 30, 60, 90 }) do
		qh.rd = rd
		for off = 600, 1400, 400 do ui.vscrolls["her_w33"] = { off = off }; app.go("her", { id = "w33" }); shot("regard_" .. rd .. "_" .. off) end
	end
	qh.name_next = 0
	ui.vscrolls["her_w33"] = { off = 1800 }; app.go("her", { id = "w33" })
end
-- 9e. 1.7: the Me page with a startup, the record and the analysis filled in; the founding popup
do
	local SU = require("game.startup")
	local DS = love.DS
	st.player.money = 5000000
	app.go("me"); app.found_popup(); shot("pop_found"); closeall()
	SU.found("ai")
	SU.co().val, SU.co().rev, SU.co().round, SU.co().equity = 870000000, 4200000, 1, 0.8
	for _, id in ipairs({ "w41", "w44", "w48", "w30", "w12", "w33" }) do
		local hh = love.h(id); hh.nights, hh.dates, hh.talks, hh.since, hh.id = 4, 3, 2, sim.sidx() - 6, id
		if hh.stage ~= "dating" and hh.stage ~= "exclusive" then hh.stage, hh["until"], hh.why = "pool", sim.sidx() - 1, "You ended it." end
	end
	local w41 = W.by_id["w41"]
	for i = 1, 5 do DS.night(w41, love.h("w41"), false, "marital", true, false, true) end
	for i = 1, 3 do DS.night(w41, love.h("w41"), true, "hotel", false, false, false) end
	DS.life().role.mommy = 6; DS.life().role.trouble = 3; DS.life().gifts = 450000; DS.life().dates = 120000
	for pg = 1, 6 do ui.scrolls["me"] = { page = pg }; app.go("me"); shot("me_17_" .. pg) end
	SU.close(0)
end
-- 9f. 1.8: her people, her mood, the plus-one card, a setup popup
do
	local WEB, LIFE = love.WEB, love.LIFE
	WEB.build(st)
	local ph = love.h("w22"); ph.stage, ph.affection, ph.dates, ph.id = "dating", 80, 4, "w22"
	for b, t in pairs(WEB.ties("w22")) do t.known = true; WEB.tie(b, "w22").known = true end
	ph.lmood = { id = "worried", till = sim.sidx() + 1 }
	ph.inv = { k = "plusone", t = LIFE.BY.wedding.text, life = "wedding" }
	for off = 0, 900, 300 do ui.vscrolls["her_w22"] = { off = off }; app.go("her", { id = "w22" }); shot("web_" .. off) end
	ph.inv = nil
	local b1 = next(WEB.ties("w22"))
	st.meets = { { id = b1, how = "tie", by = "w22", kind = WEB.tie("w22", b1).kind } }
	app.go("life"); app.after(); shot("pop_setup"); closeall(); st.meets = {}
end
-- 9g. 1.9: a night as a scene, the after, the spark on her page
do
	local nh = love.h("w27"); nh.stage, nh.affection, nh.dates, nh.good, nh.intimate, nh.nights, nh.ready_after, nh.id = "dating", 80, 4, 4, true, 3, 0, "w27"
	nh.her_nick = "trouble"
	local ok, t = love.hookup("w27", false, true, "risky")
	st.close_call = nil
	app.popup({ title = "Tonight", text = t, photo = { "w27", "p1" }, mood = "love", buttons = { { "OK" } } }); shot("night_scene"); closeall()
	st.after_night = { id = "w27" }
	app.after(); shot("pop_after"); closeall()
	nh.spark = 20
	for off = 600, 900, 300 do ui.vscrolls["her_w27"] = { off = off }; app.go("her", { id = "w27" }); shot("spark_" .. off) end
end
-- 9h. 1.10: the power women's three beats, and the office on Me
do
	local POWER = love.POWER
	for _, beat in ipairs({ "notice", "simmer", "move" }) do
		st.meets = { { id = "w94", how = "power", beat = beat } }
		app.go("life"); app.after(); shot("pop_power_" .. beat); closeall()
	end
	st.meets = {}
	love.h("w91").simmer = 40; love.h("w95").simmer = 12
	for pg = 2, 4 do ui.scrolls["me"] = { page = pg }; app.go("me"); shot("me_110_" .. pg) end
end
-- 10. every woman: her page (top and lower) and her profile
for _, w in ipairs(W.list) do
	local wh = love.h(w.id)
	wh.stage, wh.nights, wh.talks, wh.affection, wh.pull = "dating", 3, 3, 70, 40
	ui.vscrolls["her_" .. w.id] = { off = 0 }; app.go("her", { id = w.id }); shot("all_her_" .. w.id)
	ui.vscrolls["her_" .. w.id] = { off = 1000 }; app.go("her", { id = w.id }); shot("all_herlow_" .. w.id)
	ui.vscrolls["profile_" .. w.id] = { off = 400 }; ui.vscrolls["prof_" .. w.id] = { off = 400 }; app.go("profile", { id = w.id, from = "people" }); shot("all_prof_" .. w.id)
end
print("stress dumps: " .. n)
