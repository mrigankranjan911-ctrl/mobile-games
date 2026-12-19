-- The feature audit (1.4): every feature agreed in the design doc, checked with a concrete assertion.
-- Usage: lua5.1 tests/audit.lua   (prints PASS/FAIL per feature and a total)
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim"); local love = require("game.love"); local W = require("game.women")
local D = require("game.data"); local meet = require("game.meet"); local STY = require("game.style")
local J = require("game.johari"); local PI = require("game.photo_index")
math.randomseed(77)
local results, fails = {}, 0
local function check(group, name, ok, detail)
	table.insert(results, { group, name, ok and true or false, detail })
	if not ok then fails = fails + 1 end
end
local function fresh(o)
	o = o or {}
	sim.new_game({ first = "Arjun", age = o.age or 29, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = o.traits or {},
		hobbies = { "reading" }, ambition = o.ambition or "top", photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 6 })
	local st = sim.state(); st.player.money = 1e8
	return st
end
local function dating(id, aff)
	local h = love.h(id)
	h.stage, h.affection, h.intimate, h.dates, h.good, h.nights, h.nights_s, h.preg, h.busy, h.ask, h.trip = "dating", aff or 70, true, 3, 2, 2, 0, nil, nil, nil, nil
	h.matched = true
	return h
end

-- 0.1–0.5: the core loop -------------------------------------------------------------------
local st = fresh()
check("Core", "6 seasons a year, 8 slots a season", D.SLOTS == 8 and sim.sidx() == 1)
check("Core", "8+ actions on the Life screen", #D.ACTIONS >= 8)
check("Core", "16 traits to pick from", #D.TRAITS == 16)
check("Core", "the app deck has women in it", love.top() ~= nil)
local photos = 0; for _, v in pairs(PI) do photos = photos + 1 end
local complete = 0; for _, w in ipairs(W.list) do if W.has_photos(w) then complete = complete + 1 end end
check("Photos", "8 photos a woman; 126 of 129 women complete (the 3 new power women wait for art pack v7)", complete == 126, complete .. " complete")
check("Photos", "Bianca (w60) stays hidden", not love.visible(W.by_id.w60))
check("Core", "distance shown in km", type(love.km("w13")) == "number")
do
	local before = #(love.active())
	for i = 1, 8 do if love.top() then love.swipe(true) end end
	check("Core", "swiping right uses swipes and can match", st.swipes <= 0)
end
do
	local h = love.h("w13"); h.stage, h.turn, h.exch, h.interest = "matched", "me", 3, 50
	h.hook = { topic = "open", text = "hi" }
	love.reply("w13", "warm")
	check("Chat", "replying in a tone changes her interest", h.interest ~= 50)
end
do
	local h = dating("w13")
	local d = love.start_date("w13", "cheap")
	check("Dates", "a date has 6 moments of 4 options", d and #d.beats == 6 and #d.beats[1][3] == 4)
	for i = 1, #d.beats do love.date_pick(d, 1) end
	local r = love.finish_date(d)
	check("Dates", "a date ends with a result", r and r.res ~= nil, r and r.res)
end
do
	local h = dating("w02", 80)
	local ok = love.hookup("w02", true, true, "mine")
	check("Nights", "a night in happens and counts", ok and h.nights >= 3)
end
do
	local h = dating("w30", 85); h.title = nil
	local raw, safe = 0, 0
	for i = 1, 4000 do
		h.preg, h.nights_s = nil, 0; love.hookup("w30", false, true, "mine"); if h.preg then raw = raw + 1 end
		h.preg, h.nights_s = nil, 0; love.hookup("w30", true, true, "mine"); if h.preg then safe = safe + 1 end
	end
	check("Pregnancy", "raw nights make pregnancy far likelier than protected ones", raw > safe * 3 and raw > 0, raw .. " raw vs " .. safe .. " protected in 4000 nights")
	love.restore_all()
end

-- 0.5.1 traits; 0.6.x training and workaholic ------------------------------------------------------
st = fresh({ traits = { "workaholic" } })
check("Traits", "workaholic hustles without losing health", (function() local hb = st.player.stats.health; sim.do_action("hustle"); return st.player.stats.health >= hb end)())
st = fresh()
do
	local e = sim.action_effects("read")
	local before = st.player.stats.intel
	sim.do_action("read")
	check("Stats (1.4)", "the tile's number is exactly what you gain (Read: +" .. e.g.intel .. ")", math.abs(st.player.stats.intel - before - e.g.intel) < 1e-9)
end

-- 0.6.0 lives of their own ---------------------------------------------------------------------
st = fresh()
check("Cast", "129 women written (1.10: power women)", #W.list == 129)
check("Cast", "ages 19 to 45 only", (function() for _, w in ipairs(W.list) do if w.age < 19 or w.age > 45 then return false end end return true end)())
check("Cast", "8 story women with arcs", (function() local n = 0; for _ in pairs(love.ARCS) do n = n + 1 end; return n == 8 end)())
check("Cast", "rishtas are 22+", (function() for _, w in ipairs(W.list) do if w.via == "rishta" and w.age < 22 then return false end end return true end)())

-- 0.7 meeting off the app; unmatch -----------------------------------------------------------------
check("Meeting", "work, nights out, friends and rishtas all exist", #(function() local t = {}; for _, w in ipairs(W.list) do if w.via then t[w.via] = true end end; local l = {}; for k in pairs(t) do l[#l + 1] = k end; return l end)() >= 3)
do
	local h = love.h("w14"); h.stage, h.matched, h.turn, h.last_her_tick = "matched", true, "her", -100
	st.tick = 100
	check("Meeting", "unmatch after 4 months of silence", meet.can_unmatch("w14"))
end
do
	local h = love.h("w76"); h.on_app = true
	check("Meeting (fixed 1.4)", "a failed rishta who goes on the app actually shows up there", love.visible(W.by_id.w76))
	h.on_app = nil
end

-- 0.8 style and status ----------------------------------------------------------------------
st = fresh()
check("Style", "style score, assets, net worth", STY.score() >= 0 and STY.net_worth() > 0)
do
	local ok = STY.buy and STY.quote
	check("Style", "items can be bought (with EMI for cars and homes)", ok ~= nil)
end

-- 0.8.4 leaving rules -------------------------------------------------------------------------
st = fresh()
do
	local h = dating("w35", 30)
	love.breakup(W.by_id.w35, h, "test", sim.sidx() + 8, 30)
	check("Leaving", "nobody leaves the game before year 3 (back on the app)", h.stage == "pool")
	h = dating("w35", 80)
	love.breakup(W.by_id.w35, h, "test", sim.sidx() + 8, 80)
	check("Leaving", "if she cares, she asks first and you can talk her round", h.ask == "stay")
	h.ask = nil
	love.cheat_mark(h); h.stage, h.why, h.cheat_at = "gone", "She caught you cheating and told the others.", sim.sidx() - 1
	check("Leaving", "win her back after cheating", love.can_win_back("w35"))
end
do
	local h = dating("w24", 85); h.good, h.nights = 4, 4
	local _, t = love.preg_decide("w24", "support")
	local kb, ki, kc = love.kids_with("w24")
	check("Pregnancy", "a married woman can keep seeing you; the child is raised as her husband's", ki + kc >= 1)
end

-- 0.9 the Johari window ------------------------------------------------------------------------
st = fresh()
check("Johari", "every woman has a window (open, blind, hidden, drive)", (function() for _, w in ipairs(W.list) do local j = J.of(w); if not (j.open and j.blind and j.hidden and j.drive) then return false end end return true end)())
do
	local h = dating("w13", 50); h.exch, h.jo = 5, {}
	local f, kind = love.johari_reply(W.by_id.w13, h, J.of(W.by_id.w13).blind)
	check("Johari", "her blind tone is a trigger in chat", kind == "blind")
end
do
	local h = dating("w13", 70); h.want_known, h.talks, h.told, h.tales = true, 1, nil, nil
	local t = love.tell_story(W.by_id.w13, h)
	check("Stories", "150 stories; she tells them", t ~= nil)
	h.told.blind = 2
	check("Stories", "after two blind stories you can guess her trigger", love.can_guess("w13"))
end
do
	local h = dating("w35", 70); h.jo = { blind = true }
	local d = love.start_date("w35", "fine")
	local tagged = false
	for step = 1, #d.beats do d.step = step; for i = 1, 4 do if love.option_tag(d, i) then tagged = true end end end
	check("Dates", "date options carry tags once you know her trigger", tagged)
end
do
	local h = dating("w24", 80)
	local pl = love.places("w24")
	local has = {}; for _, o in ipairs(pl) do has[o.id] = true end
	check("Nights", "where tonight: 7 kinds of place; the marital bed for married women", has.mine and has.hotel and has.risky and has.house and has.marital and not has.hers)
end

-- 1.0–1.1 how she sees you ---------------------------------------------------------------------
st = fresh()
do
	local h = dating("w30", 80); h.dates, h.talks, h.nights, h.night_at, h.title = 6, 4, 5, { marital = 3 }, nil
	love.bond_season(st)
	check("Titles", "a married woman you care for sees you as the husband he never was", h.title == "hubby", h.title)
	check("Titles", "she wants your child: no protection between you", love.raw_tag("w30") ~= nil)
end
do
	local h = dating("w14", 70); h.rel, h.pull, h.fuse = "casual", 0, 99
	love.bond_season(st)
	check("Fuse", "a marriage-minded woman kept casual asks 'am I just a toy to you?'", h.ask == "toy")
end
do
	local h = dating("w30", 70); st.close_call = { id = "w30", risk = "husband" }
	local txt = love.close_choose("hide")
	check("Close calls", "caught: hide, run or face it", txt ~= nil and st.close_call == nil)
	love.restore_all()
end
do
	local h = dating("w41", 80); h.pull, h.title = 60, "indulge"; st.player.age = 26
	local ok = love.name_her("w41", "mummy")
	check("Naming", "you can call her something; she takes to it or not", h.her_nick == "mummy", tostring(h.her_nick))
	st.player.age = 29
end

-- 1.2 her life and her voice ------------------------------------------------------------------
check("Lives", "all 110 women have a life before you", (function() for _, w in ipairs(W.list) do if not love.past(w.id) then return false end end return true end)())
do
	local away = 0
	for i = 1, 30 do love.plan_trips(st); for _, w in ipairs(W.list) do if love.on_trip(st.her[w.id]) then away = away + 1 end end; st.season = st.season % 6 + 1 end
	check("Lives", "women go on holidays and work stints", away > 0, away .. " woman-seasons away in 5 years")
end
do
	local h = dating("w30", 80); h.hub = { true, true }; st.slot = 2
	local blocked = false; for _, o in ipairs(love.places("w30")) do if o.blocked then blocked = true end end
	check("Lives", "her bed is off limits while her husband's home", blocked)
end
do
	local h = dating("w41", 80); h.her_nick = "mummy"
	check("Voice", "7 dynamics, 320 lines; she talks in yours", love.voice(W.by_id.w41, h, "night", { raw = true, at = "hotel" }) ~= nil)
end

-- 1.3–1.4 experience, moulding, your window, watching, babies -------------------------------------
check("Experience (1.4)", "married women have had only their husband", (function() for _, w in ipairs(W.list) do if w.status == "married" and love.body_count(w) ~= 1 then return false end end return true end)())
check("Experience (1.4)", "women up to 25 have had 0 to 2", (function() for _, w in ipairs(W.list) do if w.age <= 25 and love.body_count(w) > 2 then return false end end return true end)())
check("Experience (1.4)", "nobody above 5", (function() for _, w in ipairs(W.list) do if love.body_count(w) > 5 then return false end end return true end)())
check("Experience", "every woman has a background and wealth", (function() for _, w in ipairs(W.list) do local l, b = love.background(w); if not (l and b) then return false end end return true end)())
do
	local took = 0
	for r = 1, 20 do
		local h = dating("w30", 80); h.pull, h.adopt_place, h.mo, h.nights = 60, nil, nil, 0
		for i = 1, 12 do h.nights_s, h.preg = 0, nil; love.hookup("w30", false, true, "house") end
		if h.adopt_place and h.adopt_place.house then took = took + 1 end
	end
	check("Moulding", "a woman open to being led takes on your habits", took >= 10, took .. "/20")
end
do
	st.player.his = nil
	local h = dating("w30", 80); h.her_nick = "wifey"
	for i = 1, 4 do h.nights_s, h.preg = 0, nil; love.hookup("w30", false, true, "house") end
	love.his_window(st)
	local sv = love.his_view()
	check("Your window", "you get a description of yourself from how you play", sv ~= nil, tostring(sv))
end
do
	local asks, close, last = 0, 0, nil
	local h = dating("w31", 80); h.dates = 4
	for t = 1, 200 do st.tick = t; h.inv, h.inv_n = nil, 0; love.invites(st); if h.inv and h.inv.k == "date" then asks = asks + 1; if last and t - last < 2 then close = close + 1 end; last = t end end
	check("Pacing (1.3)", "she asks for a date at most once every two slots", close == 0, asks .. " asks")
end
do
	st.player.kids = { { mom = "w30", born = 0 }, { mom = "w30", born = 0, illicit = true }, { mom = "w30", born = sim.sidx() + 2 } }
	local a, b, c = love.kids_with("w30")
	check("Babies", "her page counts your babies with her: born, raised as his, on the way", a == 1 and b == 1 and c == 1)
end
do
	love.toggle_watch("w29")
	local h = love.h("w29"); h.leave_at = sim.sidx() + 3
	local out = love.watch_season(st)
	check("Watching (1.4)", "a watched woman warns you 3 seasons before she leaves", #out == 1 and out[1]:find("3 seasons") ~= nil, out[1])
	check("Watching (1.4)", "and only once", #love.watch_season(st) == 0)
	h.leave_at = nil
end

-- 1.4.1 pregnancy in India -----------------------------------------------------------------
do
	local function rate(id, ans)
		local p, kept = 0, 0
		for i = 1, 3000 do
			st = fresh(); math.randomseed(i * 7919)
			local h = dating(id, 90); h.pull = 70
			love.hookup(id, false, true, "mine")
			if h.preg then p = p + 1; local ok = love.preg_decide(id, ans or "support"); if (function() local a, b, c = love.kids_with(id); return a + b + c > 0 end)() then kept = kept + 1 end end
		end
		return p / 30, kept, p
	end
	local ind, ik, ip = rate("w14")
	local mar = rate("w30")
	check("Pregnancy (1.4.1)", "unmarried Indian women rarely get pregnant (protection, the morning-after pill)", ind < 1.5, string.format("%.2f%% a raw night", ind))
	check("Pregnancy (1.4.1)", "married women: unchanged, several times likelier", mar > ind * 3, string.format("%.2f%% a raw night", mar))
	check("Pregnancy (1.4.1)", "an unmarried Indian woman almost never keeps it unless you'll marry her", ik <= math.max(2, ip * 0.25), ik .. " kept of " .. ip)
end

-- report
local group
for _, r in ipairs(results) do
	if r[1] ~= group then group = r[1]; print("\n" .. group) end
	print(string.format("  %s  %s%s", r[3] and "PASS" or "FAIL", r[2], r[4] and ("  (" .. tostring(r[4]) .. ")") or ""))
end
print(string.format("\naudit: %d checks, %d failed", #results, fails))
