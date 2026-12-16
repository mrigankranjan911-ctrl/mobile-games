-- Screens that show her photos, for a woman whose photos are in: swipe card, profile, her page, viewer, chat list.
-- Usage: lua5.1 tests/photos.lua <game dir> <out dir> [woman id]
local dir, outdir, wid = arg[1] or ".", arg[2] or "/tmp/shots", arg[3] or "w18"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub")
G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); require("game.scr_life"); require("game.scr_love")
local sim = require("game.sim")
local love = require("game.love")
ui.init()
sim.new_game({ first = "Arjun", age = 28, year = 2021, height = 71, school = 2, field = 1, fn = "Marketing", ind = 1, degree = 2, mba = 1,
	ambition = "top", hobbies = { "reading" }, vibe = 5, photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 1 }, { q = 2, a = 1 }, { q = 3, a = 1 } }, looking = 2 })
local st = sim.state()
st.pending_matches = {}
st.seen_help = { app = true, chats = true }
local n = 0
local function shot(name) n = n + 1; G.dump(string.format("%s/p%02d_%s.json", outdir, n, name), ui.root) end
table.insert(st.deck, 1, wid)
app.go("swipe"); shot("card")
app.go("profile", { id = wid, from = "swipe" }); shot("profile")
local h = love.h(wid)
h.stage = "dating"; h.good, h.nights, h.named = 5, 5, true; h.dates = 3; h.affection = 70
h.msgs = { { f = "her", t = "Hi!" } }; h.turn = "me"; h.hook = { topic = "work", text = "Hi!" }
app.go("her", { id = wid }); shot("her")
-- part 3: her ask, together, gifts, defining it
h.ask, h.ask_from = "exclusive", sim.sidx()
h.intimate = true
app.go("her", { id = wid }); shot("her_ask")
ui.vscrolls["her_" .. wid].off = 700
app.go("her", { id = wid }); shot("her_together")
app.go("gift", { id = wid }); shot("gift")
app.go("define", { id = wid }); shot("define")
local ok, t = love.hookup(wid); print("hookup", ok, t)
ok, t = love.deep_talk(wid); print("talk", ok, t)
ok, t = love.gift(wid, "flowers"); print("gift", ok, t)
ok, t = love.answer_ask(wid, true); print("ask", ok, t, love.stage_name(h))
ok, t = love.define(wid, "livein"); print("livein", ok, t, love.stage_name(h))
-- 0.4.0: she reaches out; her news; the protection choice
ui.vscrolls["her_" .. wid].off = 0
h.ask = nil
h.inv = { k = "come", from = sim.sidx() }; h.inv.t = love.invite_line(love.w(wid), h.inv)
app.go("her", { id = wid }); shot("her_invite")
app.go("chat", { id = wid }); shot("chat_invite")
h.inv = nil; h.ask = "preg"
app.go("her", { id = wid }); shot("her_preg")
h.ask = nil
app.go("her", { id = wid }); app.protect_then(wid, function() end); shot("protect")
app.close_popup()
h.inv = { k = "date", from = sim.sidx(), v = "drive" }; h.inv.t = love.invite_line(love.w(wid), h.inv)
print("date invite", h.inv.t)
love.answer_invite(wid, true)
app.go("date_pick", { id = wid, back = "her" }); shot("date_pick")
ok, t = love.preg_decide(wid, "in"); print("preg in", ok, t, love.stage_name(h))
app.go("viewer", { id = wid, slot = "u1", back = "her", args = { id = wid } }); shot("viewer")
app.go("chats"); shot("chats")
app.go("people"); shot("people")
-- 0.5.0: earned photos, partly locked, and the moment she sends one
h.good, h.nights, h.named, h.seen_u = 1, 0, false, { u1 = true }
ui.vscrolls["her_" .. wid].off = 0
app.go("her", { id = wid }); shot("her_locked")
h.nights = 1
app.after(); shot("sent_photo")
-- 0.6.0: her life asks you something; long distance
local zs = sim.state().her.w13
zs.stage, zs.ask, zs.arc_q, zs.ask_from = "dating", "arc", 2, sim.sidx()
while app.popup_open and app.popup_open() do app.close_popup() end; app.close_popup(); app.close_popup(); ui.vscrolls["her_w13"] = { off = 520 }
app.go("her", { id = "w13" }); shot("her_arc")
zs.ask, zs.away, zs.why = nil, true, "Zoya's gone to the Netherlands on a scholarship."
ui.vscrolls["her_w13"] = { off = 520 }; app.go("her", { id = "w13" }); shot("her_away")
-- 0.7.0: meeting off the app, and the rishta clock
local meet = require("game.meet")
while app.popup_open and app.popup_open() do app.close_popup() end
app.close_popup(); app.close_popup(); app.close_popup()
sim.state().meets = { { id = "w26", how = "rishta", kind = "biodata" } }
local zh = sim.state().her.w26; zh.stage, zh.ask, zh.away = "pool", nil, nil
app.go("life"); app.after(); shot("meet_rishta")
app.close_popup()
local kh = sim.state().her.w13
kh.away, kh.ask, kh.stage, kh.rishta = nil, nil, "matched", { phase = "engage", by = sim.sidx() + 2 }
ui.vscrolls["her_w13"] = { off = 520 }
app.go("her", { id = "w13" }); shot("her_rishta")
-- 0.8.0: style card and shop
local STYLE = require("game.style")
sim.state().player.money = 9000000
STYLE.buy("bmw3", true); STYLE.buy("seiko")
app.close_popup(); app.close_popup()
ui.scrolls = ui.scrolls or {}
app.go("me"); ui.scroll_to = nil
ui.scrolls["me"] = { off = 700, max = 3000, vel = 0, bar_a = 0 }; app.go("me")
shot("me_style")
app.go("shop", { cat = "car" }); shot("shop_car")
-- 0.8.4: she wants to end it; win her back after cheating; facts box; long notes; illicit kids
while app.popup_open and app.popup_open() do app.close_popup() end
app.close_popup(); app.close_popup()
local ph = sim.state().her.w31
ph.stage, ph.affection, ph.rel, ph.good, ph.nights, ph.ask, ph.away = "dating", 60, "exclusive", 4, 4, "stay", nil
ph.ask_from, ph.stay = sim.sidx(), { why = "You were never around. She ended it.", back = sim.sidx() + 6, aff = 60 }
ph.notes = { "She's a cardiologist and works brutal hours; she likes it when you don't take it personally that she's late.", "Hates being called 'doc'.", "Wants to run her own unit one day, and she means it." }
ui.vscrolls["her_w31"] = { off = 0 }; app.go("her", { id = "w31" }); shot("her_stay_top")
ui.vscrolls["her_w31"] = { off = 520 }; app.go("her", { id = "w31" }); shot("her_stay")
ph.ask, ph.stay = nil, nil
love.cheat_mark(ph); ph.cheat_at = sim.sidx() - 2
ph.stage, ph.why, ph.back = "gone", "She caught you cheating and told the others.", sim.sidx() + 12
ui.vscrolls["her_w31"] = { off = 520 }; app.go("her", { id = "w31" }); shot("her_winback")
table.insert(sim.state().player.kids, { mom = "w30", born = sim.sidx(), illicit = true })
table.insert(sim.state().player.kids, { mom = "w41", born = sim.sidx(), illicit = true })
app.go("me"); ui.scrolls["me"] = { off = 700, max = 3000, vel = 0, bar_a = 0 }; app.go("me"); shot("me_kids")
-- 1.0: her window, and tagged tones in chat
local eh = sim.state().her.w35
eh.stage, eh.affection, eh.exch, eh.turn, eh.ghost, eh.why = "dating", 50, 6, "me", nil, nil
local W = require("game.women")
eh.jo = { open = true, backfire = 1, last_trig = 0 }
eh.told, eh.tales = nil, nil
eh.talks = 5; eh.affection = 70
for i = 1, 4 do love.tell_story(W.by_id.w35, eh) end
eh.hook = { topic = "open", text = "So what do you actually do all day?" }
table.insert(eh.msgs, { f = "her", t = eh.hook.text })
eh.opt_cache = nil
ui.vscrolls["her_w35"] = { off = 470 }; app.go("her", { id = "w35" }); shot("her_window")
ui.vscrolls["her_w35"] = { off = 900 }; app.go("her", { id = "w35" }); shot("her_tales")
ui.vscrolls["her_w35"] = { off = 470 }; app.go("her", { id = "w35" })
for _, b in ipairs(ui._buttons()) do if b.label == "What gets to her?" then b.cb() end end
shot("guess")
while app.has_popup() do app.close_popup() end
app.go("chat", { id = "w35" }); shot("chat_tags")
-- 1.0 slice 3: a date in progress, with tags
sim.state().player.money = 1e8
eh.stage, eh.yes = "dating", nil
eh.jo = { open = true, blind = true }
local dd = love.start_date("w35", "fine")
for _, m in ipairs(love.MO.GENERAL) do if m[1] == "life" then dd.beats[2] = m end end
love.date_pick(dd, 1)
app.go("date", { date = dd }); shot("date_tags")
-- 1.0 slice 4: where tonight?
while app.has_popup() do app.close_popup() end
eh.jo = { open = true, drive = true }
app.night_then("w35", function() end); shot("night_where")
while app.has_popup() do app.close_popup() end
-- 1.0 slice 5: pull, title, nickname, and the ultimatum
eh.stage, eh.rel, eh.affection, eh.pull, eh.title, eh.nick, eh.ask, eh.ask_from = "dating", "casual", 72, 60, "friend", "idiot", "toy", sim.sidx()
ui.vscrolls["her_w35"] = { off = 0 }; app.go("her", { id = "w35" }); shot("her_bond_top")
ui.vscrolls["her_w35"] = { off = 330 }; app.go("her", { id = "w35" }); shot("her_bond")
print("photos ok")
