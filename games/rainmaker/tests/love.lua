-- Smoke test for the personal-life layer: meet, date, marry, children, scandals, shopping, travel.
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. package.path
local sim = require("game.sim")
local A = require("game.actions")
local R = require("game.romance")
local L = require("game.life")
local B = require("game.biz")
local U = require("game.util")
math.randomseed(3)
local nights, news, kept, ended = 0, 0, 0, 0
for run = 1, 30 do
	sim.new_game({ school = "elite", ug = "bba", ug_tier = "foreign", mba = "foreign", seed = run })
	local s = sim.state()
	s.player.savings = 5000
	if run % 2 == 0 then sim.found("Lovco" .. run, "svc_ai", 2000, 50) end
	for q = 1, 24 do
		-- a busy social life
		for _ = 1, 5 do
			local ids = { "chat_up", "date_dinner", "invite", "date_club", "workout", "walk", "event", "fly", "date_gala", "child", "family", "shop" }
			local a = A.get(U.pick(ids))
			if a and A.available(a) then
				local t = nil
				if a.target then local ts = A.targets(a); if #ts > 0 then t = ts[1].value end end
				if not a.target or t then
					local slots = sim.slots_left()
					local r = A.run(a, t)
					if r.shop then L.buy(U.pick({ "c2", "h1", "w2", "s1", "a1" })) end
					if r.night then
						assert(sim.slots_left() == slots, "a night must not use a slot")
						local txt = R.night(r.night, math.random() < 0.5)
						assert(type(txt) == "string" and #txt > 20 and not txt:find("{name}"), "night text")
						nights = nights + 1
					end
				end
			end
		end
		for _, w in ipairs(R.known()) do
			local st = w.rom.status
			if st == "dating" then R.ask_exclusive(w) elseif st == "partner" then R.propose(w) elseif st == "engaged" then R.wed(w) end
		end
		local apps = R.app_profiles()
		for i = 1, math.min(3, #apps) do R.swipe(apps[i], true) end
		-- workplace and client romance
		if sim.founder() then
			if #s.co.staff == 0 then for _, c in ipairs(B.candidates("sales", "office", 3)) do if c.sex == "f" then B.hire(c) end end end
			for _, st2 in ipairs(s.co.staff) do if st2.sex == "f" and not st2.rom then R.ask_out(st2); if st2.rom and st2.rom.status == "met" then R.date(st2, "dinner"); R.night(st2) end end end
		end
		for _, c in ipairs(s.contacts) do if c.sex == "f" and not c.rom then R.ask_out(c) break end end
		sim.end_quarter()
		-- the talk, whenever there's news
		while R.pending_news() do
			local w = R.pending_news()
			local wish = U.pick({ "keep", "open", "end" })
			local t = R.preg_talk(w, wish)
			news = news + 1
			if w.preg then kept = kept + 1 else ended = ended + 1 end
			assert(not (w.preg and w.preg.stage == "news"))
		end
	end
	io.write(string.format("run %2d: known %2d, wife %s, kids %d, gossip %3d, items %d, glamour %3d, looks %3d, savings %s\n", run, #R.known(),
		R.wife() and R.wife().name or "-", #s.family.kids, math.floor(s.gossip), #s.player.items, math.floor(L.glamour()), math.floor(s.player.looks), U.money(s.player.savings)))
end
print(string.format("nights %d, pregnancies told %d (%.1f%% of nights), kept %d, ended %d", nights, news, news / math.max(1, nights) * 100, kept, ended))
-- marital status shares by city in the pools that were made
local by = {}
for _, w in ipairs(sim.state().women) do
	local c = by[w.city] or { n = 0, married = 0, apart = 0 }
	by[w.city] = c
	c.n = c.n + 1
	local m = R.marital(w)
	if m == "married" then c.married = c.married + 1 elseif m ~= "single" then c.apart = c.apart + 1 end
end
-- and the odds model, for a few kinds of women
local function odds(city, status, persona, kind, age, wish)
	local w = { city = city, rom = { status = status }, persona = persona, kind = kind or "pool", age = age or 28, marital = "single", wants = "fun" }
	return R.end_odds(w, wish or "open")
end
print(string.format("odds of ending it (her call): Delhi girlfriend, ambitious client %.0f%%; Delhi girlfriend, traditional %.0f%%; NY girlfriend, ambitious client %.0f%%; NY girlfriend, homebody %.0f%%; Delhi wife, homebody %.0f%%",
	odds("delhi", "partner", "ambitious", "client") * 100, odds("delhi", "partner", "traditional") * 100,
	odds("newyork", "partner", "ambitious", "client") * 100, odds("newyork", "partner", "homebody") * 100, odds("delhi", "wife", "homebody") * 100))
for c, v in pairs(by) do print(string.format("  %-13s women %3d, married %4.1f%%, divorced/separated %4.1f%%", c, v.n, v.married / v.n * 100, v.apart / v.n * 100)) end
-- second looks and invitations
do
	local S = sim.state()
	R.ensure_city("mumbai")
	local m
	for _, w in ipairs(S.women) do if w.city == "mumbai" and R.marital(w) == "single" then m = w break end end
	m.rom = { aff = 95, status = "partner", since = S.q - 4, last = S.q, dates = 6, nights = 3 }
	m.persona = "romantic"
	assert(R.can_invite(m), "a close Mumbai girlfriend can be invited")
	local p = R.invite_odds(m)
	local ok, txt = R.invite_delhi(m)
	assert(type(txt) == "string" and m.invited_q == S.q)
	assert(not R.can_invite(m) or m.city == "delhi", "once a year")
	print(string.format("invite odds, Mumbai girlfriend at 95: %.0f%%; she %s", p * 100, ok and "came" or "said no"))
	-- a quarter's visit: a married woman in London you've just met
	local l
	R.ensure_city("london")
	for _, w in ipairs(S.women) do if w.city == "london" and R.marital(w) == "married" then l = w break end end
	l.rom = { aff = 40, status = "met", since = S.q, last = S.q, dates = 1, nights = 0 }
	assert(R.can_visit(l), "a married woman can be invited for a quarter")
	local vo = R.visit_odds(l)
	local came = R.invite_visit(l)
	assert(not R.can_visit(l), "once a quarter")
	for _ = 1, 50 do if came then break end; l.visit_asked = nil; came = R.invite_visit(l) end
	if came then
		assert(l.city == "delhi" and l.visiting == "london")
		R.quarter_end({})
		assert(l.city == "london" and not l.visiting, "she flies home at quarter end")
	end
	print(string.format("visit odds, married London woman you just met (affection 40): %.0f%%; she flew in and home again", vo * 100))
	-- age is your filter now
	S.app_ages = { lo = 33, hi = 45 }
	for _, w in ipairs(R.app_profiles()) do assert(w.age >= 33, "filter") end
	S.app_ages = nil
	-- a passed profile comes back as a second look next quarter
	local d
	for _, w in ipairs(S.women) do if w.city == S.city and w.rom.status == "unmet" and R.age_ok(w) and not w.passed then d = w break end end
	if d then
		S.swipes = { q = S.q, n = 0 }
		R.swipe(d, false)
		assert(not R.second_look(d), "not the same quarter")
		S.q = S.q + 1
		assert(R.second_look(d), "back next quarter")
		S.q = S.q - 1
	end
end
print("love ok")
-- second chances: a woman who said no and an ex come back once you've risen; a nobody rarely gets calls
do
	local S = sim.state()
	local R2 = require("game.romance")
	local function setup()
		local a, b = S.women[30], S.women[31]
		a.rom = { aff = 0, status = "rejected", when = S.q, how = "no", dates = 0, nights = 0 }
		b.rom = { aff = 0, status = "ex", when = S.q, how = "split", dates = 4, nights = 2 }
		a.wants, b.wants = "status", "status"
		a.rom.fell = { q = S.q - 12, pull = 20, tier = 0 }
		b.rom.fell = { q = S.q - 12, pull = 20, tier = 0 }
		return a, b
	end
	local p0 = S.player.savings
	local a, b = setup()
	S.player.savings = 0
	local poor = R2.comeback_odds(b)
	S.player.savings = 900000      -- ₹9,000 Cr: a dollar billionaire
	local rich = R2.comeback_odds(b)
	print(string.format("ex comeback odds a quarter: broke %.3f, billionaire %.3f", poor, rich))
	assert(rich > poor * 3, "money brings exes back")
	local backs = 0
	for _ = 1, 40 do
		a, b = setup()
		local ev = {}
		R2.comebacks(ev)
		if a.rom.status == "met" then backs = backs + 1 end
		if b.rom.status == "dating" then backs = backs + 1 end
	end
	print("comebacks in 40 tries (2 women, billionaire): " .. backs)
	assert(backs > 10, "they do come back")
	a, b = setup(); a.rom.fell.q = S.q; b.rom.fell.q = S.q
	assert(R2.comeback_odds(a) == 0 and R2.comeback_odds(b) == 0, "not straight away")
	S.player.savings = p0
	print("second chances ok")
end
