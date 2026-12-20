-- The whole simulation. One closed loop:
--   town jobs -> debts -> her gates -> she rises and owes you -> you ask her -> bigger debts -> the next woman's gates -> the Calls -> the wager.
local W = require("game.women")
local P = require("game.people")
local D = require("game.data")
local M = {}
local S
local TURNS = 80
M.HOLD = 18         -- how many debts you can keep track of
M.FOLD_MAX = 3      -- town debts can be tied together up to Large; Great and Grave ones only come from women who've risen
M.TURNS = TURNS

function M.state() return S end
function M.set_state(s) S = s end
local rnd = math.random
local function pick(t) return t[rnd(#t)] end
local function clamp(v, a, b) return math.max(a or 0, math.min(b or 100, v)) end
local function idx(list, id) for _, v in ipairs(list) do if v.id == id then return v end end end
M.idx = idx

------------------------------------------------------------------ setup
function M.new(devil, legacy, opts)
	opts = opts or {}
	S = { v = 1, turn = 1, notice = 5, cards = {}, w = {}, picked = {}, used = {}, jobs = {}, queue = {}, news = {}, log = {},
		devil = devil, commissions = {}, vane = { prog = 0, done = 0 }, deck = {}, drunk = false, cid = 0, home_love = 55, pairs_done = {}, seen = {},
		chaos = opts.chaos or "normal", janta = opts.janta or false, legacy = legacy and legacy.n or 0, moves = 3, resent = false, children = {}, stats = { jobs = 0, asks = 0, gates = 0, calls = 0 } }
	local ps = { "fame", "money", "law", "faith", "state" }
	for i = #ps, 2, -1 do local j = rnd(i); ps[i], ps[j] = ps[j], ps[i] end
	for i = 1, 3 do S.commissions[i] = { power = ps[i] } end
	if legacy and legacy.card then M.add_card(legacy.card.name, legacy.card.power, legacy.card.tier, "heir", legacy.card.owe) end
	if legacy and legacy.daughter then M.add_card("Your daughter", pick(ps), 3, "heir", "She's done somebody a favour. She says this one's on her.", nil, true) end
	return S
end
function M.suggest()
	local out, has = {}, {}
	local function add(w) if not has[w.id] and #out < 5 then has[w.id] = true; out[#out + 1] = w.id end end
	local function from(pw) local c = {}; for _, w in ipairs(W.list) do if w.power == pw and not has[w.id] then c[#c + 1] = w end end; if #c > 0 then add(pick(c)) end end
	for _, c in ipairs(S.commissions) do from(c.power) end
	while #out < 5 do add(pick(W.list)) end
	return out
end
function M.begin(ids)
	S.picked = ids
	for _, id in ipairs(ids) do
		local w = W.by_id[id]
		S.w[id] = { rung = 0, p = 20 + rnd(0, 25), o = 0, d = 5, b = w.belief, r = 0, h = 0, scars = 0, nights = 0, talk = 0, visits = 0, idle = 0, since = 0, ask_cd = 0, log = {} }
	end
	-- the ones nobody picked live on in the news; three of them are Mrs Vane's
	S.others = {}
	for _, w in ipairs(W.list) do if not S.w[w.id] then S.others[#S.others + 1] = w.id end end
	M.deal_jobs()
	M.headline("You've backed five women. None of them knows about the others.")
end

------------------------------------------------------------------ reading the state
function M.year() return math.ceil(S.turn / 4) end
function M.season() return (S.turn - 1) % 4 + 1 end
function M.date() return D.SEASONS[M.season()] .. ", year " .. M.year() end
function M.age(id) return W.by_id[id].age + M.year() - 1 end
-- the three phases, by what has happened and not only by the calendar (never named to the player)
function M.phase()
	local best = 0
	for _, id in ipairs(S.picked) do best = math.max(best, S.w[id].rung) end
	if S.turn >= 53 or (best >= 5) then return 3 end
	if S.turn >= 21 or best >= 3 then return 2 end
	return 1
end
function M.rung_name(id) local w = S.w[id]; return W.by_id[id].rungs[w.rung + 1] end
function M.has_vice(v) return S.devil.vices[v] == true or (v == "cards" and S.devil.temper == "gambler") end
function M.role(id)
	local w = S.w[id]
	if w.gone then return "Mrs Vane's" end
	if w.r >= 70 then return "Your enemy" end
	if w.child then return w.d >= 45 and "Father of her child" or "Father, absent" end
	if w.h >= 40 and w.d >= 55 then return "Her lover" end
	if w.h >= 30 then return "A habit she can't break" end
	if w.d >= 60 then return "The one she trusts" end
	if w.idle >= 10 then return "A voice on the phone" end
	if w.o >= 60 then return "Her creditor" end
	if w.d >= 25 then return "Her patron" end
	return "A stranger with manners"
end
function M.headline(t) table.insert(S.news, 1, { turn = S.turn, t = t }); while #S.news > 40 do table.remove(S.news) end end
local function wlog(id, t) table.insert(S.w[id].log, 1, { y = M.year(), t = t }); while #S.w[id].log > 30 do table.remove(S.w[id].log) end end
local function sn(t, id) return (t:gsub("{n}", W.by_id[id].short)) end

function M.notice(v)
	if v > 0 and S.devil.temper == "monk" then v = v * 0.5 end
	S.notice = clamp(S.notice + v)
end

------------------------------------------------------------------ debts
function M.add_card(name, power, tier, tie, owe, from, keep)
	if power == "any" then power = pick(D.POWERS) end
	tier = math.max(1, math.min(5, tier))
	if power == "faith" and S.devil.home == "chapel" and tie ~= "fold" and tie ~= "heir" then tier = math.min(5, tier + 1) end
	S.cid = S.cid + 1
	local c = { id = S.cid, name = name, power = power, tier = tier, tie = tie == "fold" and "grateful" or tie, owe = owe or "", born = S.turn, from = from, keep = keep or nil }
	table.insert(S.cards, c)
	return c
end
function M.card(id) for i, c in ipairs(S.cards) do if c.id == id then return c, i end end end
function M.drop(id) local _, i = M.card(id); if i then return table.remove(S.cards, i) end end
local function by_size(a, b) if a.tier ~= b.tier then return a.tier < b.tier end return a.id < b.id end
-- the smallest debt that will do
function M.find(power, tier)
	local best
	for _, c in ipairs(S.cards) do
		if (power == "any" or c.power == power) and c.tier >= tier and (not best or by_size(c, best)) then best = c end
	end
	return best
end
function M.can_fold(a, b) return a and b and a.id ~= b.id and a.power == b.power and a.tier == b.tier and a.tier < M.FOLD_MAX end
function M.can_trade(a, b) return a and b and a.id ~= b.id and a.tier == b.tier and a.power ~= b.power end
function M.fold(ia, ib)
	local a, b = M.card(ia), M.card(ib)
	if not M.can_fold(a, b) then return end
	M.drop(ia); M.drop(ib)
	return M.add_card(a.name .. " & co", a.power, a.tier + 1, "fold", "Two debts, tied together. They don't know about each other. They do now.")
end
-- two different debts of one size become one debt of any power, same size
function M.trade(ia, ib, power)
	local a, b = M.card(ia), M.card(ib)
	if not M.can_trade(a, b) then return end
	M.drop(ia); M.drop(ib)
	return M.add_card("A friend of " .. a.name:gsub(" & co", ""), power, a.tier, "fold", "Somebody who knows somebody. It took an afternoon of introductions.")
end

------------------------------------------------------------------ the town: people to help
function M.contact_level(id) local u = S.used[id]; return u and u.n or 0 end
function M.deal_jobs(fresh)
	local n = 4 + (S.devil.home == "club" and 2 or 0)
	local pool = {}
	for _, p in ipairs(P.list) do
		local u = S.used[p.id]
		if (not u or S.turn - u.last >= 12) and not (S.janta and p.k == "bride") then pool[#pool + 1] = p end
	end
	if fresh then
		local keep = {}
		for _, p in ipairs(pool) do local was = false; for _, j in ipairs(S.jobs) do if j.id == p.id then was = true end end; if not was then keep[#keep + 1] = p end end
		if #keep >= n then pool = keep end
	end
	S.jobs = {}
	for _ = 1, math.min(n, #pool) do
		local i = rnd(#pool)
		local p = table.remove(pool, i)
		local ph, lv = M.phase(), M.contact_level(p.id)
		local tier = 1 + math.min(2, lv)
		if ph == 2 and rnd() < 0.3 then tier = tier + 1 elseif ph == 3 and rnd() < 0.5 then tier = tier + 1 end
		S.jobs[#S.jobs + 1] = { id = p.id, tier = math.min(2 + (ph == 3 and 1 or 0), tier) }
	end
end
function M.ways(p)
	if p.k == "man" then return { "favour", "secret", "dirty" } end
	if S.janta or S.devil.temper == "monk" then return { "favour", "secret" } end
	return { "seduce", "favour", "secret" }
end
function M.job_odds(p, way)
	local o = 52
	local lv = S.devil
	if p.soft == way then o = o + 26 end
	if way == "dirty" then o = o + 24 end
	local cl = idx(D.CLOTHES, lv.clothes)
	if cl and cl.p == p.power then o = o + 10 end
	if lv.home == "members" and (p.power == "money" or p.power == "state") then o = o + 15 end
	if S.drunk then o = o + (lv.temper == "lord" and 20 or 14) end
	if way == "seduce" then
		if lv.temper == "lord" then o = o + 15 end
		if M.has_vice("flesh") then o = o + (lv.temper == "lord" and 18 or 14) end
	end
	if S.notice >= 60 then o = o - 10 end
	return clamp(o, 5, 95)
end
-- do a job in town. returns ok, text, card
function M.do_job(id, way)
	if S.moves < 1 then return nil end
	local p = P.by_id[id]
	local j; for i, v in ipairs(S.jobs) do if v.id == id then j = v; table.remove(S.jobs, i) break end end
	if not j then return nil end
	S.moves = S.moves - 1; S.stats.jobs = S.stats.jobs + 1
	local ok = rnd(100) <= M.job_odds(p, way)
	local first = p.name:gsub("^Sir ", ""):gsub("^Judge ", ""):gsub("^Justice ", ""):gsub("^Dr ", ""):gsub("^Brother ", ""):gsub("^Big ", ""):match("^%S+")
	local txt = pick(P.RES[way][ok and "ok" or "no"]):gsub("{n}", first)
	M.notice(way == "dirty" and 6 or way == "secret" and 3 or way == "seduce" and 2 or 0)
	if not ok then
		if S.devil.temper ~= "gambler" then M.notice(3) end
		S.used[id] = { last = S.turn - 6, n = M.contact_level(id), night = S.used[id] and S.used[id].night }
		return false, txt
	end
	local tie = (way == "seduce" and "wants") or (way == "favour" and "grateful") or "afraid"
	local c = M.add_card(p.name, p.power, j.tier, tie, p.owe, id)
	S.used[id] = { last = S.turn, n = M.contact_level(id) + 1, night = way == "seduce" or (S.used[id] and S.used[id].night) or nil }
	return true, txt, c
end

------------------------------------------------------------------ her: evenings
function M.can_seduce(id)
	local w = S.w[id]
	if S.janta or S.devil.temper == "monk" then return false end
	return w.d >= 35 and w.r < 50
end
function M.seduce_odds(id)
	local w, d = S.w[id], W.by_id[id]
	local o = 10 + w.d * 0.6 + w.h * 0.5 - w.r * 0.6
	if d.likes.seduce then o = o + 20 elseif d.hates == "seduce" then o = o - 30 end
	if M.has_vice("flesh") then o = o + 12 end
	return clamp(math.floor(o), 2, 95)
end
function M.apply(id, fx)
	local w = S.w[id]
	if not w then return end
	if fx.d then w.d = clamp(w.d + fx.d) end
	if fx.b then w.b = clamp(w.b + fx.b) end
	if fx.r then w.r = clamp(w.r + fx.r) end
	if fx.o then w.o = clamp(w.o + fx.o) end
	if fx.h then w.h = clamp(w.h + fx.h) end
	if fx.s then w.scars = w.scars + fx.s end
	if fx.p and w.rung < 5 then w.p = clamp(w.p + fx.p) end
	if fx.knows then w.knows = true end
end
-- fx that touch the Devil rather than one woman
function M.apply_all(fx)
	if fx.n then M.notice(fx.n) end
	if fx.card then M.add_card(fx.who or "Someone who remembers", fx.card, fx.tier or 2, "grateful", "They said: 'If you ever need anything.' They meant it.") end
	if fx.cards and fx.cards < 0 then fx = { lose = -fx.cards } end
	if fx.lose then
		for _ = 1, fx.lose do
			local best
			for _, c in ipairs(S.cards) do if not c.keep and (not best or by_size(c, best)) then best = c end end
			if best then M.drop(best.id) end
		end
	end
	for _, id in ipairs(S.picked) do
		if not S.w[id].gone and (fx.all_d or fx.all_r or fx.all_p) then M.apply(id, { d = fx.all_d, r = fx.all_r, p = fx.all_p }) end
	end
	if fx.reveal then
		local id = M.living()[1]
		local low = 101
		for _, i in ipairs(M.living()) do if S.w[i].b < low then low = S.w[i].b; id = i end end
		if id then M.headline(W.by_id[id].short .. ": 'She thinks none of it was really her,' says the honest girl."); M.apply(id, { b = 12 }) end
	end
end
function M.living() local o = {}; for _, id in ipairs(S.picked) do if not S.w[id].gone then o[#o + 1] = id end end; return o end

local NEED_D = { 0, 14, 28, 44 }
local PHOTO = { "u1", "u3", "u2", "u4", "u5" }
M.PHOTO = PHOTO
function M.evening(id, how)
	local w, d = S.w[id], W.by_id[id]
	if S.moves < 1 or w.gone then return nil end
	S.moves = S.moves - 1
	w.visits = w.visits + 1; w.idle = 0
	local k = (S.devil.home == "sea" and 1.33 or 1) * (S.devil.temper == "romantic" and 1.25 or 1)
	local gain = d.likes[how] and 12 or (d.hates == how and -3 or 7)
	local out = { how = how, like = d.likes[how] ~= nil, hate = d.hates == how }
	if how == "seduce" then
		if rnd(100) > M.seduce_odds(id) then
			M.apply(id, { d = -5 })
			out.text = sn("'No,' says {n}, quite kindly. 'Not that. Not you.' She stays for the coffee.", id)
			out.refused = true
			return out
		end
		w.nights = w.nights + 1
		M.apply(id, { h = M.has_vice("flesh") and 20 or 14, d = 5 * k, r = -5 })
		M.notice(1)
		if PHOTO[w.nights] and require("game.pic_index")[id][PHOTO[w.nights]] then out.photo = PHOTO[w.nights] end
		if not w.child and not w.due and w.nights >= 2 and rnd() < 0.07 then w.due = S.turn + 3 end
	else
		M.apply(id, { d = gain > 0 and gain * k or gain, r = -8 })
		if how == "listen" or how == "honest" then M.apply(id, { b = 5 }) end
		if how == "advise" then M.apply(id, { p = 12 }) end
		if how == "gift" then M.apply(id, { o = 6 }) end
		if how == "drink" then M.apply(id, { h = 3 }); M.notice(1) end
		if how == "dinner" then M.apply(id, { r = -4, h = 2 }) end
		if how == "honest" and w.knows then M.apply(id, { d = 4 }) end
	end
	-- her own four scenes come first, as she comes to trust you
	if how ~= "seduce" and not out.hate and w.talk < 4 and w.d >= NEED_D[w.talk + 1] then
		w.talk = w.talk + 1
		out.text = d.talk[w.talk]; out.story = w.talk
		wlog(id, w.talk == 3 and "She told you her secret." or "She told you something true.")
	elseif out.hate then out.text = sn("It isn't what {n} wanted. She looks at the clock twice, and you notice both times.", id)
	else out.text = sn(pick(D.EVE[how]), id) end
	return out
end
-- a small favour: any size-1 (or bigger) debt pushes her on
function M.small_help(id, cid)
	local c = M.card(cid)
	if not c then return end
	M.drop(cid)
	M.apply(id, { p = 16 + 6 * c.tier, o = 8 + 4 * c.tier, d = 2, b = -2 })
	wlog(id, "You had " .. c.name .. " smooth something over.")
	return c
end

------------------------------------------------------------------ asking her: where the loop closes
function M.ask_info(id)
	local w = S.w[id]
	if w.gone then return false, "She's Mrs Vane's now." end
	if w.rung < 1 then return false, "She's got nothing to give you yet." end
	if w.ask_cd > 0 then return false, "You asked her not long ago. Give it " .. w.ask_cd .. (w.ask_cd == 1 and " more season." or " more seasons.") end
	if w.r >= 65 then return false, "She won't take your call." end
	local cost = 12 + 6 * w.rung
	local love = 8 * (S.devil.temper == "romantic" and 2 or 1)
	if w.d >= 60 and w.d - love >= 30 then return true, "She'll do it because it's you.", "love", love end
	if w.o >= cost then return true, "She'll do it because she owes you.", "debt", cost end
	return false, "She doesn't owe you enough, and doesn't love you enough."
end
function M.ask_tier(id) return math.min(5, S.w[id].rung + 1) end
local ASK = {
	fame = { "A word in an interview", "A name on a list", "A face beside a face", "A silence, at the right moment", "The whole world looking one way" },
	money = { "A loan, unrecorded", "A shareholding", "A bank that says yes", "A market that dips", "More money than there is" },
	law = { "A parking ticket, torn up", "A file, mislaid", "A charge, dropped", "A verdict", "What the law says" },
	faith = { "A prayer, by name", "A sermon", "A pilgrimage", "A fast", "A sign" },
	state = { "An introduction", "A permit", "A vote", "A ministry", "A signature" },
}
function M.ask(id)
	local ok, why, how, cost = M.ask_info(id)
	if not ok or S.moves < 1 then return nil, why end
	local w, d = S.w[id], W.by_id[id]
	S.moves = S.moves - 1; S.stats.asks = S.stats.asks + 1
	if how == "love" then w.d = clamp(w.d - cost); M.apply(id, { r = 3 })
	else w.o = clamp(w.o - cost); M.apply(id, { r = (S.devil.temper == "collector" and 10 or 7) + w.rung }) end
	w.ask_cd = 4; w.idle = 0
	local c = M.add_card(d.name, d.power, M.ask_tier(id), "owned", ASK[d.power][w.rung], id)
	wlog(id, "She did something for you: " .. ASK[d.power][w.rung]:lower() .. ".")
	return c, how
end

------------------------------------------------------------------ gates
function M.gate(id) local w = S.w[id]; return w.rung < 5 and W.by_id[id].gates[w.rung + 1] or nil end
function M.at_gate(id) local w = S.w[id]; return not w.gone and w.rung < 5 and w.p >= 100 and not M.turn_due(id) end
function M.alone_odds(id) local w = S.w[id]; return clamp(math.floor(8 + w.b * 0.66 - (w.rung + 1) * 8), 4, 85) end
-- clean: the right power, at least the gate's size. crooked: any debt one size smaller (muscle counts as one bigger)
function M.gate_cards(id, crooked)
	local n = S.w[id].rung + 1
	local g = M.gate(id)
	local out = {}
	for _, c in ipairs(S.cards) do
		if crooked then if c.tier + (c.power == "muscle" and 1 or 0) >= math.max(1, n - 1) then out[#out + 1] = c end
		elseif c.power == g.need and c.tier >= n then out[#out + 1] = c end
	end
	table.sort(out, by_size)
	return out
end
local function rise(id)
	local w, d = S.w[id], W.by_id[id]
	w.rung = w.rung + 1; w.best = math.max(w.best or 0, w.rung); w.p = 0; w.since = 0; w.wait = 0
	S.stats.gates = S.stats.gates + 1
	M.headline(d.name .. ": " .. d.rungs[w.rung + 1] .. ".")
	wlog(id, "She became: " .. d.rungs[w.rung + 1] .. ".")
end
function M.open_gate(id, way, cid)
	local w = S.w[id]
	local g, n = M.gate(id), w.rung + 1
	if not g then return end
	local out = { way = way, gate = g, n = n }
	if way == "alone" then
		if rnd(100) <= M.alone_odds(id) then
			out.ok = true; out.how = "You do nothing. It's harder than it sounds."
			M.apply(id, { b = 24, r = -6, d = 3 }); rise(id)
		else
			out.how = "You do nothing. She'll wonder, later, if you could have."
			M.apply(id, { b = -9, r = 4 }); w.p = 45; w.wait = 0
		end
	else
		local c = M.card(cid)
		if not c then return end
		M.drop(cid); out.card = c
		local col = S.devil.temper == "collector" and 10 or 0
		if way == "clean" then
			if rnd(100) <= 92 then
				out.ok = true; out.how = g.c
				M.apply(id, { o = 28 + 5 * n + col, b = -7, d = 4 }); rise(id)
			else out.how = g.c .. " It ought to have been enough."; M.apply(id, { o = 10, b = -3 }); w.p = 70; w.wait = 0 end
		else
			out.ok = true; out.how = g.x
			M.apply(id, { o = 36 + 5 * n + col, b = -12, s = 1, r = 3 }); M.notice(3 + 2 * n); rise(id)
		end
	end
	out.text = out.ok and g.w or g.f
	return out
end
function M.turn_due(id) local w = S.w[id]; return w.rung == 4 and not w.turned and w.since >= 2 end
function M.take_turn(id, i)
	local w, o = S.w[id], W.by_id[id].turn.o[i]
	w.turned = i
	M.apply(id, o[3]); M.apply_all({ n = o[3].n, cards = o[3].cards, card = o[3].card, tier = 3 })
	wlog(id, "The turn: " .. o[1]:lower():gsub("'", "") .. ".")
	return o[2]
end

------------------------------------------------------------------ the Call
function M.call_info(id)
	local w, d = S.w[id], W.by_id[id]
	if w.gone or w.rung < 5 then return false, "Only a woman at the very top can do it." end
	if w.called then return false, "You've made the Call. There's only ever one." end
	if w.r >= 80 then return false, "She's blocked the number." end
	local fits
	for i, c in ipairs(S.commissions) do if c.power == d.power and not c.by then fits = i end end
	if w.d >= 72 then return true, "She'd do it for you. It'll cost you most of what she feels.", "love", fits end
	if w.o >= 45 then return true, "She owes you. She'll do it, and she won't forgive it.", "debt", fits end
	return false, "She must owe you 45, or love you 72. Help her, or be with her."
end
function M.make_call(id)
	local ok, why, how, fits = M.call_info(id)
	if not ok then return nil, why end
	local w, d = S.w[id], W.by_id[id]
	w.called = how; S.stats.calls = S.stats.calls + 1
	if how == "love" then M.apply(id, { d = -40, r = 8 }) else w.o = 0; M.apply(id, { r = 28, d = -10 }) end
	M.notice(8)
	if fits then
		S.commissions[fits].by = id; S.commissions[fits].turn = S.turn
		M.headline("The wager: " .. D.COMMISSION[d.power][1]:lower() .. ". Delivered.")
	else
		M.add_card(d.name, d.power, 5, "owned", "Whatever you like.", id)
		M.add_card(d.name, d.power, 5, "owned", "Whatever you like.", id)
	end
	wlog(id, "You made the Call.")
	if M.delivered() >= 3 then S.over = "won" end
	return d.call, how, fits
end
function M.delivered() local n = 0; for _, c in ipairs(S.commissions) do if c.by then n = n + 1 end end; return n end

------------------------------------------------------------------ Mrs Vane
function M.vane_rate()
	local r = ({ calm = 3.7, normal = 4.2, wild = 4.7 })[S.chaos] or 4.2
	return r + math.min(0.9, S.legacy * 0.18)
end
function M.trip_vane(cid)
	local c = M.card(cid)
	if not c or c.tier < 2 or S.tripped then return end
	M.drop(cid); S.tripped = true
	local v = 2 + 2 * c.tier + (c.power == "muscle" and 3 or 0)
	local floor = S.vane.done * 100
	S.vane.prog = math.max(floor, S.vane.prog - v)
	M.notice(4)
	return v
end

------------------------------------------------------------------ vices and the rest
function M.vice_drink()
	if S.moves < 1 or S.drunk then return end
	S.moves = S.moves - 1; S.drunk = true; M.notice(3)
	return true
end
function M.vice_smoke()
	if S.moves < 1 then return end
	S.moves = S.moves - 1
	local v = S.devil.temper == "lord" and 20 or 15
	S.notice = clamp(S.notice - v); return v
end
function M.lie_low()
	if S.moves < 1 then return end
	S.moves = S.moves - 1; S.notice = clamp(S.notice - 10); return 10
end
function M.stake_odds() return S.devil.temper == "gambler" and 62 or 52 end
function M.vice_cards(cid)
	local c = M.card(cid)
	if not c or S.moves < 1 or c.tier >= 5 then return end
	S.moves = S.moves - 1; M.notice(1)
	if rnd(100) <= M.stake_odds() then c.tier = c.tier + 1; return true, c end
	M.drop(cid); return false, c
end
function M.vice_table(a, b)
	if S.moves < 1 or a == b then return end
	S.moves = S.moves - 1
	local v = S.devil.temper == "lord" and 18 or 14
	M.apply(a, { p = v, d = 3, r = -4 }); M.apply(b, { p = v, d = 3, r = -4 })
	S.w[a].idle, S.w[b].idle = 0, 0
	return v
end
function M.evening_home()
	if S.moves < 1 or not S.devil.companion then return end
	S.moves = S.moves - 1
	S.home_love = clamp(S.home_love + 15); S.rested = true; S.notice = clamp(S.notice - 4)
	return true
end
function M.send_for_others()
	if S.devil.home ~= "hotel" or S.resent then return end
	S.resent = true; M.deal_jobs(true); return true
end

------------------------------------------------------------------ events
local function deck_for(ph)
	if #S.deck == 0 then
		for _, e in ipairs(D.EVENTS) do S.deck[#S.deck + 1] = e.id end
		for i = #S.deck, 2, -1 do local j = rnd(i); S.deck[i], S.deck[j] = S.deck[j], S.deck[i] end
	end
	for i, id in ipairs(S.deck) do
		local e = idx(D.EVENTS, id)
		for _, q in ipairs(e.ph) do
			if q == ph and not (e.bad and (S.bad_run or 0) >= 2) then
				table.remove(S.deck, i)
				S.bad_run = e.bad and (S.bad_run or 0) + 1 or 0
				return id
			end
		end
	end
	S.deck = {}
end
function M.event_choose(ev, i)
	local e = idx(D.EVENTS, ev)
	local o = e[i]
	if o[4] then
		local c = M.find(o[4], o[5] or 1)
		if not c then return nil end
		M.drop(c.id)
	end
	local fx = {}
	for k, v in pairs(o[3]) do fx[k] = v end
	if fx.card then fx.who = e.t end
	M.apply_all(fx)
	return o[2]
end
function M.pair_choose(i, k)
	local e = D.PAIRS[i]
	local o = e[k]
	if o[3].a then M.apply(e.a, o[3].a) end
	if o[3].b then M.apply(e.b, o[3].b) end
	M.apply_all({ n = o[3].n, lose = o[3].lose })
	return o[2]
end

------------------------------------------------------------------ the end of a season
local function fall_down()
	local old = idx(D.HOMES, S.devil.home)
	local opts = {}
	for _, h in ipairs(D.HOMES) do if h.id ~= old.id then opts[#opts + 1] = h.id end end
	S.devil.home = pick(opts)
	table.sort(S.cards, by_size)
	local keep = {}
	for i, c in ipairs(S.cards) do if i % 2 == 0 or c.keep then keep[#keep + 1] = c end end
	local lost = #S.cards - #keep
	S.cards = keep; S.notice = 35
	for _, id in ipairs(M.living()) do M.apply(id, { r = 6 }) end
	M.headline("You had to leave in a hurry.")
	S.queue[#S.queue + 1] = { k = "fall", from = old.id, to = S.devil.home, lost = lost }
end

function M.end_season()
	local rep = { date = M.date(), lines = {} }
	local function say(t, c) rep.lines[#rep.lines + 1] = { t, c } end
	local ph0 = M.phase()
	-- her own clock
	for _, id in ipairs(S.picked) do
		local w, d = S.w[id], W.by_id[id]
		if not w.gone then
			w.idle = w.idle + 1; w.since = w.since + 1
			if w.ask_cd > 0 then w.ask_cd = w.ask_cd - 1 end
			if w.rung < 5 then
				if not M.turn_due(id) then w.p = clamp(w.p + d.drive * 0.66 + w.b / 24 - w.r / 25 + rnd(-2, 2)) end
				if M.at_gate(id) then
					w.wait = (w.wait or 0) + 1
					if w.wait == 1 then say(d.short .. " has reached a gate: " .. M.gate(id).t:lower() .. ".", "gold")
					elseif w.wait >= 5 then
						local o = M.open_gate(id, "alone")
						say(o.ok and (d.short .. " got tired of waiting, and did it without you.") or (d.short .. " got tired of waiting, tried it alone and failed."), o.ok and "good" or "bad")
						S.queue[#S.queue + 1] = { k = "gate_result", id = id, out = o }
					else M.apply(id, { r = 3 }) end
				end
			else
				-- the top is a long way up: a hollow or a scarred woman can come down
				local risk = (w.b < 20 and 0.12 or 0) + (w.scars >= 4 and 0.05 or 0)
				if w.b < 30 or w.scars >= 4 then if not w.warned then w.warned = true; say(d.short .. " isn't sleeping. She's beginning to think that none of it was really her.", "warn") end end
				if w.warned and rnd() < risk then
					w.rung = 3; w.p = 30; w.fell = true; w.warned = nil; w.b = clamp(w.b + 25)
					M.headline(d.name .. " has come down from the top. It took one afternoon.")
					say(d.short .. " has fallen. It's all still there, but she isn't at the top of it.", "bad")
				end
			end
			if w.idle >= 6 then M.apply(id, { r = 2, d = -2 }) elseif w.r > 0 then w.r = math.max(0, w.r - 1) end
			if w.due and S.turn >= w.due then
				w.due = nil; w.child = S.turn; S.children[#S.children + 1] = id
				S.queue[#S.queue + 1] = { k = "child", id = id, age = 1 }
			elseif w.child then
				local a = math.floor((S.turn - w.child) / 4)
				if (S.turn - w.child) % 4 == 0 and (a == 5 or a == 12 or a == 18) then S.queue[#S.queue + 1] = { k = "child", id = id, age = a } end
			end
			if w.rung >= 3 and w.visits >= 5 and not w.knows_done and not w.knows then w.knows_done = true; S.queue[#S.queue + 1] = { k = "knows", id = id } end
		end
	end
	-- debts age
	for i = #S.cards, 1, -1 do
		local c = S.cards[i]
		if S.devil.temper ~= "collector" and not c.keep then
			local age = S.turn - c.born
			if c.tie == "afraid" and age >= 8 then table.remove(S.cards, i); say(c.name .. " has stopped being afraid of you. The debt's gone.", "bad")
			elseif age >= 10 and c.tier <= 2 and rnd() < 0.05 then table.remove(S.cards, i); say(c.name .. pick({ " has died, owing.", " has been sacked. They're no use now.", " has found religion, and forgiven themselves." }), "bad") end
		end
	end
	-- you can only keep so many people in your head
	local over = 0
	while #S.cards > M.HOLD do
		local best
		for _, c in ipairs(S.cards) do if not c.keep and (not best or by_size(c, best)) then best = c end end
		if not best then break end
		M.drop(best.id); over = over + 1
	end
	if over > 0 then say("You're owed by more people than you can keep track of. " .. (over == 1 and "One small debt has" or over .. " small debts have") .. " slipped your mind.", "bad") end
	-- Mrs Vane
	local V = S.vane
	V.prog = V.prog + M.vane_rate() * (0.7 + 0.6 * rnd())
	local done = math.min(3, math.floor(V.prog / 100))
	if done > V.done then V.done = done; M.headline("Mrs Vane has delivered a commission. That's " .. done .. "."); say("Mrs Vane has delivered a commission. That's " .. done .. " of three.", "bad") end
	if V.poach then
		local w = S.w[V.poach.id]
		if S.turn >= V.poach.at then
			local d = W.by_id[V.poach.id]
			if w.r >= 34 and not w.gone and not w.called then
				w.gone = true; V.prog = V.prog + 12
				S.queue[#S.queue + 1] = { k = "poached", id = V.poach.id }
				M.headline(d.name .. " has new friends.")
			elseif not w.gone then say(d.short .. " had lunch with Mrs Vane, and told you about it. She's staying.", "good") end
			V.poach = nil
		end
	elseif S.turn > 10 and rnd() < (S.chaos == "wild" and 0.2 or S.chaos == "calm" and 0.08 or 0.13) then
		local worst
		for _, id in ipairs(M.living()) do if not S.w[id].called and (not worst or S.w[id].r > S.w[worst].r) then worst = id end end
		if worst and S.w[worst].r >= 38 then
			V.poach = { id = worst, at = S.turn + 2 }
			say("Mrs Vane's been seen having lunch with " .. W.by_id[worst].short .. ". Go and see her, before she decides.", "warn")
		elseif rnd() < 0.5 then M.notice(6); say("Mrs Vane's been telling people about you. Notice is up.", "warn")
		else M.headline(pick(D.VANE_LINES)) end
	end
	-- the one at home
	if S.devil.companion then
		S.home_love = clamp(S.home_love - 4)
		if S.home_love <= 0 then
			S.queue[#S.queue + 1] = { k = "left", who = S.devil.companion }; S.devil.companion = nil
		elseif S.home_love >= 70 and S.turn >= 16 and not S.home_asked then S.home_asked = true; S.queue[#S.queue + 1] = { k = "home_knows" } end
	end
	-- notice
	local h = S.devil.home
	local drift = -1.5 + (h == "club" and 1 or 0) + (h == "bakery" and -3 or 0) + (S.devil.temper == "lord" and 1 or 0)
	S.notice = clamp(S.notice + drift)
	if S.notice >= 100 then fall_down()
	elseif S.notice >= 70 then say("People are beginning to describe you quite accurately. Lie low.", "warn") end
	-- next season
	S.turn = S.turn + 1
	S.drunk = false; S.resent = false; S.tripped = nil
	S.moves = 3 + (S.rested and 1 or 0) + (S.devil.temper == "monk" and M.season() == 4 and 1 or 0)
	S.rested = false
	if V.done >= 3 and not S.over then S.over = "lost" end
	if S.turn > TURNS and not S.over and not S.endless then S.over = "time" end
	if S.over then S.turn = math.min(S.turn, S.endless and S.turn or TURNS); return rep end
	if M.phase() > ph0 then S.queue[#S.queue + 1] = { k = "phase", n = M.phase() } end
	-- turns, collisions and the deck (an event is always rumoured the season before)
	for _, id in ipairs(M.living()) do if M.turn_due(id) then S.queue[#S.queue + 1] = { k = "turn", id = id } end end
	if S.next_event then S.queue[#S.queue + 1] = { k = "event", id = S.next_event }; S.next_event = nil
	else
		local chance = ({ calm = 3.7, normal = 4.2, wild = 4.7 })[S.chaos] or 4.2
		local pr
		for i, e in ipairs(D.PAIRS) do
			local a, b = S.w[e.a], S.w[e.b]
			if not S.pairs_done[e.a .. e.b] and a and b and not a.gone and not b.gone and a.rung >= 2 and b.rung >= 2 then pr = i break end
		end
		if pr and rnd() < 0.5 then S.pairs_done[D.PAIRS[pr].a .. D.PAIRS[pr].b] = true; S.queue[#S.queue + 1] = { k = "pair", i = pr }
		elseif rnd() < chance then
			local e = deck_for(M.phase())
			if e then S.next_event = e; say("Rumour: " .. idx(D.EVENTS, e).rumour, "dim"); M.headline("Rumour: " .. idx(D.EVENTS, e).rumour) end
		elseif rnd() < 0.5 and #S.others > 0 then M.headline((pick(D.NEWS):gsub("{w}", W.by_id[pick(S.others)].name))) end
	end
	M.deal_jobs()
	if #rep.lines == 0 then say("A quiet season. They're nicer than people say.", "dim") end
	return rep
end

------------------------------------------------------------------ how it ends
function M.fate(id)
	local w, d = S.w[id], W.by_id[id]
	if w.gone then return "gone", "She's Mrs Vane's. She sends you a card every year, and it's always slightly wrong." end
	if w.rung >= 5 then
		if w.b >= 70 and w.d >= 40 then return "free", d.ends.free end
		if w.b < 25 or w.scars >= 5 then return "broke", d.ends.broke end
		return "icon", d.ends.icon
	end
	if w.fell or (w.rung <= 1 and w.b < 45) then return "broke", d.ends.broke end
	return "still", "She got as far as: " .. d.rungs[w.rung + 1]:lower() .. ". She's still climbing. She's stopped looking down."
end
function M.legacy_next()
	local best
	for _, c in ipairs(S.cards) do if not best or c.tier > best.tier then best = c end end
	return { n = S.legacy + 1, card = best and { name = best.name, power = best.power, tier = math.min(3, best.tier), owe = best.owe } or nil, daughter = #S.children > 0 or nil }
end
function M.keep_playing() S.endless = true; S.over = nil; S.vane.done = math.min(S.vane.done, 2); if S.vane.prog > 290 then S.vane.prog = 200 end end
return M
