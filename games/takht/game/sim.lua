-- Takht: the simulation. No drawing here. One state table, saved whole.
local D = require("game.data"); local K = require("game.matters"); local W = require("game.women"); local PIC = require("game.pic_index"); local CT = require("game.court"); local KH = require("game.khas")
local IT = require("game.items"); local AB = require("game.abroad"); local CP = require("game.camp"); local TT = require("game.traits")
-- the court's events and the hunt, bazaar and Kashmir decks join the event list; the three decks only come when you go out
if not K._court then K._court = true; for _, e in ipairs(CT.events) do K.events[#K.events + 1] = e end
	for deck, list in pairs({ hunt = CT.hunt, bazaar = CT.bazaar, kashmir = CT.kashmir }) do for _, e in ipairs(list) do e.ph = { 3 }; e.deck = deck; K.events[#K.events + 1] = e end end end
-- Martial checks that are really personal feats become Fighting checks (game/sides.lua, read one by one)
if not K._sides then K._sides = true; local SD = require("game.sides"); local seen = {}
	local function walk(t, d) if type(t) ~= "table" or d > 9 or seen[t] then return end; seen[t] = true
		if t.l and t.tr and SD[t.l] and SD[t.l].tr then t.tr = SD[t.l].tr end; for _, v in pairs(t) do if type(v) == "table" then walk(v, d + 1) end end end
	for _, m in ipairs({ K, CT, KH, CP, require("game.arcs_a"), require("game.arcs_b") }) do walk(m, 0) end
	for _, x in ipairs(require("game.extras")) do for _, deck in ipairs({ K.events, K.work1, K.work2 }) do for _, e in ipairs(deck) do if e.id == x[1] then e[#e + 1] = x[2] end end end end end
local M = {}
local S
local floor, max, min, rnd = math.floor, math.max, math.min, math.random
local function clamp(v, a, b) return max(a or 0, min(b or 100, v)) end
M.clamp = clamp
local function idx(l, id) for i, v in ipairs(l) do if v.id == id then return v, i end end end
M.idx = idx
function M.state() return S end
function M.set_state(s) S = s; if S and S.tr then M.upgrade(); M.upgrade2() end end
local CH = { calm = .6, normal = 1, wild = 1.5 }
local function chaos() return CH[S.chaos] or 1 end

------------------------------------------------------------------ time
local MON = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local SEA = { [2] = "Spring", [5] = "Summer rains", [8] = "Autumn", [11] = "Winter" }
local function cal() return S.cal or 1647 end    -- lives begun before 1.6 keep the old calendar (1647, at eighteen)
function M.year() return cal() + floor(S.mon / 12) end
function M.year_of(m) return cal() + floor(m / 12) end
function M.age() return (cal() == 1650 and 16 or 18) + floor((S.mon - 2) / 12) end
function M.arrah_end_age() return cal() == 1647 and 23 or cal() == 1650 and 19 or 20 end
function M.adult() return S.phase ~= 1 or M.age() >= 18 end    -- no romance before eighteen
function M.date()
	local m = S.mon % 12
	if S.phase == 3 then return (m < 6 and "Spring harvest" or "Autumn harvest") .. " " .. M.year() end
	if S.phase == "war" then return MON[m + 1] .. " " .. M.year() end
	return (SEA[m] or (m < 3 and "Spring" or m < 6 and "Summer rains" or m < 9 and "Autumn" or "Winter")) .. " " .. M.year()
end
function M.moves_max() return (S.phase == 3 and (S.camp and 2 or 3) or 4) - ((S.hurt or 0) > 0 and 1 or 0) end
function M.rank()
	if S.phase == 1 then return S.fame >= 30 and "Right hand of the Babu" or "Hand to the Babu of Arrah" end
	if S.phase == 2 then return S.fallen and "Rebel lord of Bengal" or S.fame >= 72 and "Diwan of Bengal" or S.fame >= 55 and "Karori of the delta" or "Clerk at Rajmahal" end
	if S.phase == "war" then return S.side == "self" and "Claimant" or "General" end
	return (S.chakra == true and "Samrat Chakravartin " or "") .. (S.regnal or "Padshah")
end

------------------------------------------------------------------ starting
function M.new(p, legacy, opts)
	opts = opts or {}
	S = { v = 1, cal = 1652, chaos = opts.chaos or "normal", janta = opts.janta == true, cbd = opts.childbirth ~= false, name = p.name, face = p.face or {}, birth = p.birth, gift = p.gift, flaw = p.flaw,
		phase = 1, pt = 0, turn = 0, mon = 2, moves = 4, tr = { cha = 22, loo = 24, mar = 22, sub = 20, lrn = 22 }, fame = 0, purse = 20, trust = 30, ppl = 50,
		f = {}, backed = {}, p = {}, pstr = {}, x = {}, xdone = {}, men = 0, drill = 0, khaz = 0, iqb = 0, dh = 0, les = {}, dtemp = 0, w = {}, ledger = {}, kids = {}, queue = {}, news = {}, seen = {},
		works = { done = {} }, ref = {}, dec = {}, gear = {}, throne = 1, rate = 33, crown = 48, salary = 1, courtcost = 40, used = {}, evcd = {}, arc = {}, flags = {}, jobs = {}, inv = { ports = 0, bund = 0, guns = 0 }, stats = { battles = 0, won = 0, works = 0, nights = 0, paid = 0, broken = 0, buried = 0 } }
	for _, f in ipairs(D.F) do S.f[f.id] = 35 end
	for _, q in ipairs(D.PRINCES) do S.p[q.id] = 30; S.pstr[q.id] = q.str end
	for _, x in ipairs(D.X) do S.x[x.id] = 40 end
	for _, r in ipairs(D.REFORM) do S.ref[r.id] = 0 end
	for _, g in ipairs(D.GEAR) do S.gear[g.id] = 1 end
	S.tr[p.gift] = S.tr[p.gift] + 12
	local b = idx(D.BIRTH, p.birth) or D.BIRTH[1]
	for k, v in pairs(b.fx) do if S.tr[k] then S.tr[k] = S.tr[k] + v else S.f[k] = S.f[k] + v end end
	if legacy and legacy.n then for k in pairs(S.tr) do S.tr[k] = S.tr[k] + 3 end; S.legacy = legacy.n end
	M.deal(); M.upgrade(); M.upgrade2()
	return S
end
function M.say(t) table.insert(S.news, 1, { t = t, turn = S.turn }); while #S.news > 14 do table.remove(S.news) end end

------------------------------------------------------------------ skills and chances
-- a skill is a hidden number; the player sees its level, in words. Fighting is a trait (a rung), not a number.
function M.trait(k)
	if k == "fgt" then return min(100, TT.FIGHT[M.rung("fgt")] + M.gear_b("fgt")) end
	local v = S.tr[k] or 0
	for _, g in ipairs(D.GEAR) do if g.k == k then v = v + g.v[S.gear[g.id] or 1] end end
	return min(100, floor(v + M.gear_b(k)))
end
function M.lvl(k, v) v = v or M.trait(k); for i = 5, 1, -1 do if v >= TT.AT[i] then return i end end; return 1 end
function M.lvname(k, v) if k == "fgt" then return M.tname("fgt") end; return TT.LV[k][M.lvl(k, v)] end
-- practice: the gain at level 1, slower at each level after the second, slower again on the throne
function M.grow(k, base) if not S.tr[k] then return 0 end; local g = base * TT.SLOW[M.lvl(k, S.tr[k])] * (S.phase == 3 and .7 or 1); S.tr[k] = min(100, S.tr[k] + g); return g end
-- what a gain looks like to the player: no numbers
function M.grew_text(k, was) local a, b = M.lvl(k, was), M.lvl(k, S.tr[k]); if b > a then return D.TN[k] .. ": now " .. TT.LV[k][b] elseif b < a then return D.TN[k] .. ": now " .. TT.LV[k][b] elseif S.tr[k] > was then return D.TN[k] .. " grows" elseif S.tr[k] < was then return D.TN[k] .. " slips" end end
function M.safe() return M.gear_safe() end
local function bonus(tr) if tr == "cha" then return M.rung("ora") * 3 elseif tr == "sub" then return max(0, -M.rung("hon")) * 3 end; return 0 end
-- mix: a fight inside a command check counts your fighting for 40%
function M.chance(tr, d, mix) local v = M.trait(tr); if mix and mix ~= tr then v = v * .6 + M.trait(mix) * .4 end
	return floor(clamp(52 + (v + bonus(tr) - d) * 1.7 + (S.phase == 3 and min(8, S.iqb / 12) or S.fame / 12), 6, 95)) end
function M.roll(tr, d, mix, quiet) local ok = rnd(100) <= M.chance(tr, d, mix); if S.tr[tr] and not quiet then M.grow(tr, ok and .5 or .25) end; return ok end
function M.odds(p) for _, o in ipairs(TT.ODDS) do if p >= o[1] then return o[2] end end; return "long odds" end
-- the tag on a button: "(Command: likely)"
function M.otag(tr, d, mix) return "  (" .. D.TN[tr] .. (mix and mix ~= tr and " and fighting" or "") .. ": " .. M.odds(M.chance(tr, d, mix)) .. ")" end

------------------------------------------------------------------ traits: earned by doing, lost by failing
function M.tt(k) S.tt = S.tt or {}; local t = S.tt[k]; if not t then t = { r = TT.LADDER[k].s, w = 0, l = 0, n = 0 }; S.tt[k] = t end; return t end
function M.rung(k) return M.tt(k).r end
function M.tname(k) local L, t = TT.LADDER[k], M.tt(k); if k == "fgt" and t.n == 0 then return "Untested" end; return L.names[t.r - L.lo + 1] end
-- up: toward the ladder's top. Each act since the last change makes the next change likelier; it's never certain.
function M.tick(k, up, wt)
	local L, t = TT.LADDER[k], M.tt(k); wt = wt or 1; t.n = t.n + 1
	if up then t.w = t.w + wt; t.l = max(0, t.l - wt * .5)
		if t.r < L.hi then local p = L.up[1] + L.up[2] * t.w; if t.r + 1 == L.hi and L.hi - L.s >= 2 then p = p * .35 end
			if rnd(100) <= p then t.r = t.r + 1; t.w, t.l = 0, 0; local n = M.tname(k); M.say("They're saying you're " .. (n ~= "" and n:lower() or "nothing special, any more") .. "."); return n end end
	else t.l = t.l + wt; t.w = max(0, t.w - wt * .5)
		if t.r > L.lo and L.dn[1] + L.dn[2] > 0 then local p = L.dn[1] + L.dn[2] * t.l
			if rnd(100) <= p then t.r = t.r - 1; t.w, t.l = 0, 0; local n = M.tname(k); M.say(n ~= "" and "They're saying you're " .. n:lower() .. " now." or "They've stopped saying what they used to say about you."); return n, true end end end
end
-- a check's other lessons: its own list, the list for its label, or the usual one for its skill
local SIDES = require("game.sides")
local DEFX = { cha = { "sub" }, lrn = { "cha" }, sub = { "cha" }, mar = { "cha" }, loo = { "cha" }, fgt = { "loo" } }
function M.xs(o) return o.x or SIDES[o.l] or (o.tr and DEFX[o.tr]) or {} end
local function has(t, v) for _, x in ipairs(t) do if x == v then return true end end end
M.has = has
function M.omix(o) if o.tr and o.tr ~= "fgt" and has(M.xs(o), "fight") then return "fgt" end end
-- "fgt>=3", "lrn>=3", "hon<=-1": a trait or a skill's level
function M.meets(need) if not need then return true end
	for part in need:gmatch("[^,]+") do local k, op, n = part:match("^(%a+)([<>]=)(%-?%d+)$"); n = tonumber(n)
		local v = TT.LADDER[k] and M.rung(k) or M.lvl(k); if (op == ">=" and v < n) or (op == "<=" and v > n) then return false end end
	return true end
-- what your name does each turn, without your asking
function M.traits_turn()
	local mc, ju, ho, pi, rd, pa, fg = M.rung("mc"), M.rung("just"), M.rung("hon"), M.rung("pie"), M.rung("ride"), M.rung("pat"), M.rung("fgt")
	local function f(k, v) if S.f[k] then S.f[k] = clamp(S.f[k] + v) end end
	if S.phase == 3 then S.ppl = clamp(S.ppl + mc * .4 + ju * .3); for _, p in ipairs(S.prov or {}) do if not p.lost then p.order = clamp(p.order + ju * .4, 5, 100) end end
		S.iqb = S.iqb + pa * .25 + ju * .15
	else S.fame = clamp(S.fame + pa * .2 + ju * .1); S.ppl = clamp(S.ppl + mc * .3) end
	f("ula", pi * .4 + (pi < 0 and pi * .1 or 0)); f("pan", pi * .4); if pi < 0 then f("ira", -pi * .25); f("tur", -pi * .2) end
	f("tur", rd * .3); f("raj", fg >= 3 and (fg - 2) * .3 or fg == 1 and -.3 or 0)
	for _, x in ipairs(D.F) do f(x.id, ho * .12) end
end
function M.traits_list() local t = {}; for _, k in ipairs(TT.ORDER) do local n = M.tname(k); if n ~= "" then t[#t + 1] = { k = k, n = n } end end; return t end

------------------------------------------------------------------ effects
local LES = { merc = true, crue = true, trea = true, just = true }
M.LES = LES
local LABEL = { fame = "Fame", purse = "mohurs", trust = "The Babu's trust", ppl = "The people", men = "thousand men", khaz = "lakh", iqb = "Iqbal", danger = "Danger" }
-- the nearer to the top, the harder it is to please them more
local function soft(cur, v) if v > 0 then return v * min(1, (112 - cur) / 62) end; return v end
local RIVAL = { raj = "tur", tur = "ira", ira = "tur", ula = "pan", pan = "ula", pur = "mer", mer = "pur" }
M.RIVAL = RIVAL
local function please(id, g) g = soft(S.f[id], g); S.f[id] = clamp(S.f[id] + g); if S.phase ~= 1 then S.f[RIVAL[id]] = clamp(S.f[RIVAL[id]] - g * (S.phase == 3 and .55 or .3)) end; return g end
function M.apply(fx)
	if not fx then return "" end
	local out = {}
	local function note(l, v) if v ~= 0 then out[#out + 1] = (v > 0 and "+" or "") .. (v % 1 == 0 and v or string.format("%.1f", v)) .. " " .. l end end
	local keys = {}; for k in pairs(fx) do keys[#keys + 1] = k end; table.sort(keys)
	for _, k in ipairs(keys) do
		local v = fx[k]
		if S.tr[k] then local was = S.tr[k]; if v > 0 then M.grow(k, v * .8) else S.tr[k] = max(0, S.tr[k] + v) end; local t = M.grew_text(k, was); if t then out[#out + 1] = t end
		elseif S.f[k] then S.f[k] = clamp(S.f[k] + soft(S.f[k], v)); note(idx(D.F, k).short, v)
		elseif S.x[k] then if k == "persia" then M.ab_add(k, v) else S.x[k] = clamp(S.x[k] + v) end; note(idx(D.X, k).name, v)
		elseif k:sub(1, 2) == "p_" then local q = k:sub(3); S.p[q] = clamp(S.p[q] + v); note(idx(D.PRINCES, q).name, v)
		elseif k:sub(1, 2) == "w_" then local w = M.meet(k:sub(3), true); w.love = clamp(w.love + v); note(W.by[k:sub(3)].short, v)
		elseif k:sub(1, 3) == "pr_" then local w = M.meet(k:sub(4), true); w.promised = true
		elseif k:sub(1, 5) == "gone_" then M.leave(k:sub(6))
		elseif LES[k] then S.les[k] = (S.les[k] or 0) + v; if v > 0 then local tk = ({ merc = { "mc", true }, crue = { "mc", false }, just = { "just", true }, trea = { "hon", false } })[k]; if k == "trea" then M.tick("just", false, .5) end; local n, fell = M.tick(tk[1], tk[2], min(2, v)); if n then out[#out + 1] = (fell and "You're now " or "They call you ") .. (n ~= "" and n:lower() or "nothing in particular") .. "." end end; for _, c in ipairs(S.kids) do local a = M.kid_age(c); if a >= 4 and a < 22 then c.les[k] = (c.les[k] or 0) + v end end
		elseif k == "fame" then S.fame = clamp(S.fame + (S.phase == 1 and v or soft(S.fame, v))); note("Fame", v)
		elseif k == "ppl" or k == "trust" then S[k] = clamp(S[k] + soft(S[k], v)); if k == "ppl" or S.phase == 1 then note(LABEL[k], v) end
		elseif k == "purse" or k == "men" then S[k] = max(0, S[k] + v); note(LABEL[k], v)
		elseif k == "khaz" or k == "iqb" then S[k] = k == "iqb" and max(0, S[k] + v) or S[k] + v; note(LABEL[k], v)
		elseif k == "pros" or k == "order" then for _, p in ipairs(S.prov) do if not p.lost then p[k] = clamp(p[k] + v, 5, 100) end end; note(k == "pros" and "prosperity everywhere" or "order everywhere", v)
		elseif k == "build" then local n = 0; for _, w in ipairs(M.building()) do w.n = w.n + v; n = n + 1 end; if n > 0 then note(n == 2 and "harvests' work on both great works" or "harvests' work on the great work", v) end
		elseif k == "arc" then if S.story then S.story.sc = S.story.sc + v end
		elseif k == "camp" then local c = S.camp; if c and v ~= 0 then if c.st == "siege" then c.prog = min(100, c.prog + 12 * v); out[#out + 1] = "The siege works go faster" else c.sc = c.sc + v; out[#out + 1] = c.st == "march" and "The army's readier for the siege" or "The army's in better heart" end end
		elseif k == "chold" then if S.camp then S.camp.hold = max(0, S.camp.hold + v); out[#out + 1] = v < 0 and "They'll run short sooner" or "They'll hold out longer" end
		elseif k == "cmeet" then local id = M.camp_meet(); if id then out[#out + 1] = "You meet " .. W.by[id].short end
		elseif k == "aend" then S.aend = true
		elseif k == "hwin" then local id = S.story and S.story.her; if id then local w = M.meet(id, true); w.love = clamp(w.love + v); note(W.by[id].short, v) end
		elseif k == "slove" or k == "ssk" then local c = S.kids[(S.story and S.story.kid) or S.skid or 0]; if c then if k == "slove" then c.love = clamp(c.love + v); note(c.name .. "'s love", v) else c.sk = min(100, c.sk + v); note(c.name .. "'s skill", v) end end
		elseif k == "reveal" then local c = M.holder(v); if c then S.known[c.id] = true; out[#out + 1] = "You know " .. c.name .. " now" end
		elseif k == "fire" then local c = M.court_dismiss(v, true); if c then out[#out + 1] = c.name .. " leaves the court" end
		elseif k == "hurt" then S.hurt = max(S.hurt or 0, v); out[#out + 1] = "You're hurt: a move fewer next harvest"
		elseif k == "hp" then S.hp = clamp((S.hp or 78) + v); note("health", v)
		elseif k == "hap" then for _, id in ipairs(M.harem()) do S.w[id].hap = clamp(S.w[id].hap + v) end; note("the harem's happiness", v)
		elseif k == "fav" then local id = S.favid; if id and S.w[id] then S.w[id].love = clamp(S.w[id].love + v); note(W.by[id].short, v) end
		elseif k == "meetc" then local t = M.pool("H"); local c = {}; for _, id in ipairs(t) do if W.by[id].rank == "C" then c[#c + 1] = id end end; if #c == 0 then c = t end; if #c > 0 then M.meet(c[rnd(#c)]) end
		elseif k == "truth" then S.truthpt = S.pt; out[#out + 1] = "this harvest you see the true Danger and the houses' true mood"
		elseif k == "danger" then S.dtemp = S.dtemp + v; note("Danger", v)
		elseif k == "crown" then S.crown = clamp(S.crown + v, 10, 90); note("% crown land", v)
		elseif k == "dh" then S.dh = clamp(S.dh + v, -100, 100); note(v > 0 and "toward Dharma" or "toward Sulh", math.abs(v))
		elseif k == "love" then for _, w in pairs(S.w) do if w.st then w.hap = clamp(w.hap + v * 2) end end; note("The harem", v)
		elseif k == "sonlove" then if S.askkid and S.kids[S.askkid] then local c = S.kids[S.askkid]; c.love = clamp(c.love + v * 2) else for _, c in ipairs(S.kids) do c.love = clamp(c.love + v) end end
		elseif k == "her" then local w = S.askw and S.w[S.askw]; if w then w.love = clamp(w.love + v); note(W.by[S.askw].short .. "'s heart", v) end
		elseif k == "herhap" then local w = S.askw and S.w[S.askw]; if w then w.hap = clamp(w.hap + v) end
		elseif k == "riv" then local w = S.askr and S.w[S.askr]; if w then w.hap = clamp(w.hap + v); w.love = clamp(w.love + v / 3) end
		elseif k == "babe" or k == "away" then local c = S.askbabe and S.kids[S.askbabe]; if c then if k == "away" then c.away = true; c.love = clamp(c.love - 15) else c.love = clamp(c.love + v) end end
		elseif k == "meet" then local t = M.pool(); if #t > 0 then local id = t[rnd(#t)]; M.meet(id); out[#out + 1] = "You meet " .. W.by[id].short end
		elseif k == "mar_c" then if S.askkid and S.kids[S.askkid] then S.kids[S.askkid].sk = S.kids[S.askkid].sk + 5 end
		else S.flags[k] = (S.flags[k] or 0) + v end
	end
	return table.concat(out, "   ")
end
function M.can(cost) if not cost then return true end; for k, v in pairs(cost) do if (S[k] or 0) < v then return false end end; return true end
function M.pay(cost) for k, v in pairs(cost or {}) do S[k] = S[k] - v end end
function M.cost_text(c) local t = {}; for k, v in pairs(c or {}) do t[#t + 1] = v .. " " .. (k == "purse" and "mohurs" or k == "khaz" and "lakh" or LABEL[k] or k) end; return table.concat(t, ", ") end
-- take option i of a matter; returns text, effects line, whether it went well
function M.choose(m, i)
	local o = m[i]; M.pay(o.cost)
	local ok = true; local mix = M.omix(o)
	if o.tr then ok = M.roll(o.tr, o.d, mix) end
	local fx = {}; for k, v in pairs((ok and o.gx or o.bx) or {}) do fx[k] = v end
	local notes = M.learn(o, ok, m.act and 1.5 or 1)
	local lie = false; for j = 1, #m do local p = m[j]; if j ~= i and p.l and (has(M.xs(p), "dec") or (p.gx and p.gx.trea)) then lie = true end end
	if lie and not (has(M.xs(o), "dec") or (o.gx and o.gx.trea)) then local n, fell = M.tick("hon", true, .5); if n then notes[#notes + 1] = (fell and "You're now " or "They call you ") .. (n ~= "" and n:lower() or "nothing in particular") .. "." end end
	local t = M.apply(fx); if #notes > 0 then t = (t ~= "" and t .. "\n" or "") .. table.concat(notes, "\n") end
	return ok and o.g or o.b, t, ok
end
-- what a choice teaches: its own skill, perhaps others, and a roll on the traits it touches
function M.learn(o, ok, k)
	local L = {}; local function g(sk, base) if S.tr[sk] then local was = S.tr[sk]; M.grow(sk, base); local t = M.grew_text(sk, was); if t then L[#L + 1] = t end end end
	local base = (ok and 2.2 or .6) * (k or 1)
	if o.tr then g(o.tr, base) end
	local xs = M.xs(o)
	for _, s in ipairs(xs) do if S.tr[s] and s ~= o.tr and ok and rnd() < .65 then g(s, base * .45) end end
	local function tk(name, up, wt) local n, fell = M.tick(name, up, wt); if n then L[#L + 1] = (fell and "You're now " or "They call you ") .. (n ~= "" and n:lower() or "nothing in particular") .. "." end end
	if has(xs, "fight") then local n0 = #L; tk("fgt", ok); if #L == n0 then L[#L + 1] = ok and "A fight won" or "A fight lost" end end
	if has(xs, "ride") then tk("ride", ok) end
	if o.tr == "cha" then tk("ora", ok, has(xs, "ora") and 1 or ok and .25 or .6) elseif has(xs, "ora") then tk("ora", ok) end
	if has(xs, "pat") then tk("pat", true) end
	if has(xs, "pie") then tk("pie", true) elseif has(xs, "wor") then tk("pie", false) end
	if has(xs, "dec") and ok then tk("hon", false) elseif has(xs, "hon") then tk("hon", true) end
	return L
end

------------------------------------------------------------------ decks
local function draw(deck, key, n, ban)
	S.used[key] = S.used[key] or {}
	local u, pool = S.used[key], {}
	for _, m in ipairs(deck) do if not u[m.id] and not (ban and ban[m.id]) then pool[#pool + 1] = m.id end end
	if #pool < n then for k in pairs(u) do u[k] = nil end; pool = {}; for _, m in ipairs(deck) do if not (ban and ban[m.id]) then pool[#pool + 1] = m.id end end end
	local out = {}
	for _ = 1, min(n, #pool) do local i = rnd(#pool); out[#out + 1] = table.remove(pool, i) end
	return out
end
M.DECK = { [1] = "work1", [2] = "work2", [3] = "work3" }
function M.deal() if S.camp then S.jobs = {}; S.khas = nil; return end; if M.DECK[S.phase] then S.jobs = draw(K[M.DECK[S.phase]], M.DECK[S.phase], S.phase == 3 and 2 or 3) end; if S.phase == 3 then M.deal_khas() end end
-- what a petition or story needs before it can come
local function need_ok(n)
	if not n then return true end
	if n:find(",", 1, true) then for p in n:gmatch("[^,]+") do if not need_ok(p) then return false end end; return true end
	local w, d = n:match("^(%a+)(%d+)$"); if w == "son" then return M.eldest(tonumber(d)) ~= nil elseif w == "dau" then return M.daughter(tonumber(d)) ~= nil elseif w == "harem" then return #M.harem() >= tonumber(d) end
	local k, a = n:match("^(%a+):?(.*)$")
	if k == "nine" then return M.nine() and not S.flags.nine elseif k == "c" then for _, id in pairs(S.court or {}) do if id == a then return true end end; return false elseif k == "dis" then local c = M.holder(a); return c ~= nil and c.hon < .6 elseif k == "o" then return M.holder(a) ~= nil elseif k == "no" then return S.court ~= nil and not M.holder(a) end
	return true
end
M.need_ok = need_ok
function M.eldest(n) local b; for i, c in ipairs(S.kids) do if c.boy and not c.dead and M.kid_age(c) >= n and (not b or c.born < S.kids[b].born) then b = i end end; return b end
function M.eldest16() return M.eldest(16) end
function M.daughter14() return M.daughter(14) end
function M.daughter(n) local b; for i, c in ipairs(S.kids) do if not c.boy and not c.dead and M.kid_age(c) >= n and not c.wed and (not b or c.born < S.kids[b].born) then b = i end end; return b end
-- the Diwan-i Khas: one petition a harvest, from the great
function M.deal_khas() S.used.khas = S.used.khas or {}; local p = {}; for _, m in ipairs(KH.khas) do if not S.used.khas[m.id] and need_ok(m.need) then p[#p + 1] = m.id end end
	if #p == 0 then S.used.khas = {}; for _, m in ipairs(KH.khas) do if need_ok(m.need) then p[#p + 1] = m.id end end end; S.khas = #p > 0 and p[rnd(#p)] or nil end
function M.khas_m() return S.khas and M.fill(idx(KH.khas, S.khas)) end
function M.do_khas(i) local m = M.khas_m(); S.used.khas = S.used.khas or {}; S.used.khas[S.khas] = true; S.khas = nil; return M.choose(m, i) end
-- names in the text: {h} the woman in a story, {s} your eldest son, {d} a daughter of fourteen or more
function M.fill(m) local map = {}; local her = S.story and S.story.her; if her then map["{h}"] = W.by[her].short end; local ki = S.story and S.story.kid or M.eldest(12); S.skid = ki; if ki then map["{s}"] = S.kids[ki].name end; local di = M.daughter14(); if di then map["{d}"] = S.kids[di].name end
	local function f(x) if type(x) ~= "string" then return x end; return (x:gsub("{%a}", function(k) return map[k] or k end)) end
	local c = {}; for k, v in pairs(m) do c[k] = f(v) end; for i, o in ipairs(m) do local q = {}; for k, v in pairs(o) do q[k] = f(v) end; c[i] = q end; return c end
-- the morning: one each harvest. Gains shrink as a skill rises; the pleasures build a habit
function M.morning_done() return S.morn == S.pt end
function M.craving() return ((S.wine or 0) >= 40 and S.vwine ~= S.pt) or ((S.opium or 0) >= 40 and S.vopium ~= S.pt) end
function M.morning_gain(k) local s = S.tr[k]; return s >= 85 and .5 or max(1, floor((100 - s) / 22 + .5)) end
function M.morning(id) local o = idx(KH.MORNING, id); S.morn = S.pt; local fx = {}; for k, v in pairs(o.fx or {}) do fx[k] = v end
	local notes = {}; if o.k then local was = S.tr[o.k]; M.grow(o.k, M.craving() and 1 or 2); local t = M.grew_text(o.k, was); if t then notes[#notes + 1] = t end end
	local function tk(k, up, wt) local n, fell = M.tick(k, up, wt); if n then notes[#notes + 1] = (fell and "You're now " or "They call you ") .. (n ~= "" and n:lower() or "nothing in particular") .. "." end end
	if o.spar then tk("fgt", rnd(100) <= M.trait("fgt") + 10, .5) end; if o.rides then tk("ride", true, .5) end
	if o.id == "puja" then tk("pie", true, .7) elseif o.vice or o.idle then tk("pie", false, .4) end
	if o.vice then S[o.vice] = min(100, (S[o.vice] or 0) + (o.vice == "opium" and 14 or 9)); S["v" .. o.vice] = S.pt end
	if o.idle then S.idle = (S.idle or 0) + 2 end
	fx.hp = (fx.hp or 0) + (o.hp or 0); local best; for _, w in ipairs(M.harem()) do if not best or S.w[w].love > S.w[best].love then best = w end end; S.favid = best
	local t = M.apply(fx); if #notes > 0 then t = (t ~= "" and t .. "\n" or "") .. table.concat(notes, "\n") end
	return o.t, t end
-- what the physician tells you, which isn't always what's true
function M.health_report() local h = M.holder("hakim"); local r = S.hp or 78; if h then r = clamp(r + (rnd() * 2 - 1) * (100 - h.sk) * .25 + (1 - h.hon) * 22) end; local w = r >= 80 and "excellent" or r >= 65 and "good" or r >= 50 and "fair" or r >= 35 and "poor" or "grave"; return h, w end
-- the tutors: two seats, shared by all the children
function M.tutor(slot) local id = S.tutors and S.tutors[slot]; return id and idx(KH.TUTORS, id) end
function M.set_tutor(slot, id) S.tutors = S.tutors or {}; S.moves = S.moves - 1; S.tutors[slot] = id end
function M.kid_traits(c) local t = {}; local d, p = c.disc or 0, c.pride or 0; if d >= 15 then t[#t + 1] = "disciplined" elseif d <= -15 then t[#t + 1] = "indolent" end; if p >= 15 then t[#t + 1] = "proud" elseif p <= -15 then t[#t + 1] = "humble" end; return t end
-- the stories: one at a time, a beat each harvest
M.ARCS = {}; for _, list in ipairs({ require("game.arcs_a"), require("game.arcs_b") }) do for _, a in ipairs(list) do M.ARCS[#M.ARCS + 1] = a end end
function M.pick_her(f) local best, cand = {}, {}; for _, d in ipairs(W.list) do if M.available(d.id) and d.region == (f.region or "H") and f.rank:find(d.rank, 1, true) and (not f.faith or d.faith == f.faith) then cand[#cand + 1] = d.id; for _, w in ipairs(f.like or {}) do if (d.from or ""):find(w, 1, true) then best[#best + 1] = d.id break end end end end; local t = #best > 0 and best or cand; return #t > 0 and t[rnd(#t)] or nil end
function M.arc_start() local pool = {}; S.arcsdone = S.arcsdone or {}; for _, a in ipairs(M.ARCS) do if not S.arcsdone[a.id] and need_ok(a.need) then pool[#pool + 1] = a end end; if #pool == 0 then return end
	local a = pool[rnd(#pool)]; local her; if a.her then her = M.pick_her(a.her); if not her then return end end
	S.story = { id = a.id, b = 1, sc = 0, her = her, kid = M.eldest16() }; table.insert(S.queue, 1, { k = "story" }) end
function M.arc_def() return S.story and idx(M.ARCS, S.story.id) end
function M.arc_beat() local a = M.arc_def(); if not a then return end; local m = S.story.b <= 4 and a.b[S.story.b] or (S.story.sc >= (a.goal or 3) and a.b.win or a.b.lose); local c = M.fill(m); c.man = c.man or a.man; c.src = a.src; if S.story.b == 1 then c.t = (a.src == "khas" and "Diwan-i Khas: " or "Diwan-i Aam: ") .. c.t end; c.arct = M.fill({ t = a.t }).t; return c end
function M.arc_choose(i) local m = M.arc_beat(); S.aend = nil; local g, fx, ok = M.choose(m, i); if S.story then local fin = S.story.b >= 5 or S.aend; S.story.b = S.story.b + 1; if fin then S.arcsdone = S.arcsdone or {}; S.arcsdone[S.story.id] = true; S.story = nil end end; S.aend = nil; return g, fx, ok end
function M.job(id) return idx(K[M.DECK[S.phase]], id) end
function M.do_job(id, i)
	if S.phase ~= 3 then S.moves = S.moves - 1 end; local u = M.DECK[S.phase]; S.used[u] = S.used[u] or {}; S.used[u][id] = true
	for k, j in ipairs(S.jobs) do if j == id then table.remove(S.jobs, k) break end end
	return M.choose(idx(K[u], id), i)
end
-- the five things to do with a move before the throne: each a short scene; how you play it decides what you learn
local AC = require("game.acts"); M.AC = AC
for _, l in pairs(AC.SCENES) do for _, s in ipairs(l) do s.act = true end end
function M.act_scene(id) local l = AC.SCENES[id]; S.used["act_" .. id] = S.used["act_" .. id] or {}; local u = S.used["act_" .. id]; local pool = {}
	for i, s in ipairs(l) do if not u[i] and (not s.ph or s.ph == S.phase) then pool[#pool + 1] = i end end
	if #pool == 0 then S.used["act_" .. id] = {}; return M.act_scene(id) end
	local i = pool[rnd(#pool)]; S.used["act_" .. id][i] = true; S.moves = S.moves - 1; return l[i], i end
function M.train(k)
	S.moves = S.moves - 1; local g = max(1, floor((104 - S.tr[k]) / 20 + .5)); if S.phase == 3 then g = max(1, g - 1) end
	S.tr[k] = min(100, S.tr[k] + g); return g
end

------------------------------------------------------------------ Bengal
function M.bengal_income()
	local r = S.rate == 25 and 6 or S.rate == 33 and 9 or 13
	return r * (.7 + S.ppl / 160) + S.inv.ports * 2.5 + S.inv.bund * 1.2 + S.fame / 25, S.men * .45
end
M.INV = { { id = "ports", name = "Ports", icon = "ship", t = "Docks and customs at Hooghly and Satgaon.", fx = "+2.5 lakh a season" }, { id = "bund", name = "Embankments", icon = "tree", t = "The river stays where it's told.", fx = "+1 lakh, and the people's goodwill" }, { id = "guns", name = "Foundry", icon = "gun", t = "Cannon cast at Dhaka, and men who can aim them.", fx = "+7% fighting strength" } }
function M.inv_cost(id) return 10 + S.inv[id] * 8 end
function M.invest(id) S.khaz = S.khaz - M.inv_cost(id); S.moves = S.moves - 1; S.inv[id] = S.inv[id] + 1; if id == "bund" then S.ppl = clamp(S.ppl + 8) end end
function M.recruit() S.khaz = S.khaz - 8; S.moves = S.moves - 1; local n = 1.15 + S.ppl / 120 + S.f.pur / 150; S.men = S.men + n; return n end

------------------------------------------------------------------ the great powers
function M.sit(id)
	S.moves = S.moves - 1; local tr = ({ raj = "mar", ira = "lrn", tur = "mar", pur = "cha", ula = "lrn", pan = "lrn", mer = "cha" })[id]
	local ok = M.roll(tr, S.phase == 3 and 48 or 40); local g = please(id, ok and 10 or 3); return ok, g
end
function M.gift_cost() return S.phase == 3 and 22 or 5 end
function M.gift(id) S.khaz = S.khaz - M.gift_cost(); please(id, 9) end
function M.envoy(id)
	S.moves = S.moves - 1; local ok = M.roll("cha", S.phase == 3 and 52 or 46); local g = ok and 12 or 3; if id == "persia" then M.ab_add(id, g) else S.x[id] = clamp(S.x[id] + g) end; return ok, g
end
-- a promise for their backing
function M.promise(id, kind)
	S.moves = S.moves - (S.phase == "war" and 0 or 1); S.backed[id] = true; S.f[id] = clamp(S.f[id] + 22)
	if id == "mer" then S.khaz = S.khaz + 40 elseif id == "ula" or id == "pan" then S.ppl = clamp(S.ppl + 10); S.men = S.men + 3 end    -- the bankers open their books; the pulpits and the pilgrim towns bring the people
	table.insert(S.ledger, { f = id, k = kind, made = S.mon }); M.say(idx(D.F, id).name .. " will ride with you. You've promised " .. (kind == "marriage" and "a wedding" or kind == "gold" and "gold" or kind == "land" and "land" or kind == "rank" and "high rank" or "to guard their faith") .. ".")
end
function M.forces() local a = M.backing() + (S.phase == 3 and 0 or (S.ally and S.pstr[S.ally] * .8 or 0)); local q = M.quality(); return S.men * (S.phase == 3 and .2 + .8 * M.kept() or 1) * q, a * q end
function M.backing() local t = 0; for _, f in ipairs(D.F) do if S.backed[f.id] then t = t + f.men * (.12 + S.f[f.id] / 170) * (S.fpow and S.fpow[f.id] or 1) end end; return t end
function M.quality() return 1 + S.drill * .06 + S.inv.guns * .07 + S.ref.arms * .08 + M.trait("mar") / 400 end
function M.kept() if S.phase ~= 3 then return 1 end; return M.budget().kept end
function M.strength() return (S.men * (S.phase == 3 and .2 + .8 * M.kept() or 1) + M.backing() + (S.phase == 3 and 0 or (S.ally and S.pstr[S.ally] * .8 or 0))) * M.quality() * (S.phase == 3 and S.court and (.86 + M.osk("bakhshi") / 400) or 1) end

------------------------------------------------------------------ namak: settling what you owe
function M.debt_options(d)
	local f = idx(D.F, d.f)
	local pay = { land = { t = "Give them the land", r = "5% of the crown land goes", ok = S.crown >= 18 }, rank = { t = "Give them the rank", r = "The court costs 6 lakh more, every harvest", ok = true }, gold = { t = "Pay them", r = "40 lakh", ok = S.khaz >= 40 },
		marriage = { t = "Marry into their house", r = "A wedding, and 120 mohurs", ok = S.purse >= 120 }, faith = { t = "Keep your word on it", r = "A grant, and a law: 15 lakh", ok = S.khaz >= 15 } }
	return pay[d.k], f
end
function M.settle(i, how)
	local d = S.ledger[i]; local f = idx(D.F, d.f); S.moves = S.moves - 1
	if how == "pay" then
		table.remove(S.ledger, i); S.stats.paid = S.stats.paid + 1; S.f[d.f] = clamp(S.f[d.f] + 20); M.tick("hon", true, 1.5); S.les.just = (S.les.just or 0) + 1; local extra
		if d.k == "land" then S.crown = S.crown - 5 elseif d.k == "rank" then S.courtx = (S.courtx or 0) + 6 elseif d.k == "gold" then S.khaz = S.khaz - 40
		elseif d.k == "faith" then S.khaz = S.khaz - 15; S.dec[d.f == "ula" and "mosque" or "temple"] = true
		elseif d.k == "marriage" then S.purse = S.purse - 120; extra = M.match_for(d.f) end
		return true, "The debt's paid, in public, with drums. " .. f.lead .. " touches his forehead, and then his heart. The word goes round: true to his salt.", extra
	elseif how == "delay" then
		d.late = (d.late or 0) + 1; d.due = S.pt + 4; local v = S.flaw == "proud" and 18 or 9; S.f[d.f] = clamp(S.f[d.f] - v); return true, "'Of course,' says " .. f.lead .. ". 'An emperor has so much to think about.' He's smiling. He counts something on his fingers on the way out."
	elseif how == "break" then
		table.remove(S.ledger, i); S.stats.broken = S.stats.broken + 1; S.f[d.f] = clamp(S.f[d.f] - 38 + min(0, M.rung("hon")) * 4); M.apply({ iqb = -4, trea = 1 }); for _, g in ipairs(D.F) do if g.id ~= d.f then S.f[g.id] = clamp(S.f[g.id] - 3) end end
		return true, "You tell him that it was a war, and that men say things. " .. f.lead .. " takes a pinch of salt from his own pocket and drops it on your floor. Everybody in the room has seen it."
	else
		if M.roll("sub", 58) then
			table.remove(S.ledger, i); S.stats.buried = S.stats.buried + 1; S.fpow = S.fpow or {}; S.fpow[d.f] = (S.fpow[d.f] or 1) * .55; S.f[d.f] = 36; M.apply({ iqb = S.flaw == "soft" and -10 or -5, crue = 2, trea = 1 }); S.dtemp = S.dtemp + 4
			for _, e in ipairs(S.ledger) do e.due = (e.due or S.pt) + 2 end
			return true, "There's an accident on a staircase. " .. f.name .. " choose a new leader, a quiet one. Everyone else you owe stops asking, for a while. Your sons go to the funeral with you. They're very well behaved."
		else S.f[d.f] = clamp(S.f[d.f] - 45); S.dtemp = S.dtemp + 16; M.apply({ crue = 1, trea = 1 }); return false, "Your man's caught on the staircase. He says your name before he dies. " .. f.lead .. " sends you back the knife, cleaned." end
	end
end
function M.overdue() local n = 0; for _, d in ipairs(S.ledger) do if S.phase == 3 and d.due and S.pt >= d.due then n = n + 1 end end; return n end
local MATCH = { raj = { "chandravati", "padmini", "hansa", "rupmati" }, pur = { "kesar", "indumati", "gayatri_o" }, ira = { "mahin", "farzaneh", "delbar" }, tur = { "gulchehra", "taj", "noor_l" }, pan = { "gayatri_o", "vasanti", "rukmini" }, mer = { "hemlata", "sumati", "rukmini" }, ula = { "hafiza", "farzaneh", "salima_d" } }
function M.match_for(f)
	for _, id in ipairs(MATCH[f]) do local w = S.w[id]
		if not (w and (w.st or w.gone)) then w = M.meet(id, true); w.love = max(w.love, 28); w.st = M.can_wed(id) and "rani" or "conc"; w.hap = 55; w.since = S.mon; w.mahal = W.by[id].region; return id end end
end

------------------------------------------------------------------ women
-- how you strike her, 0-100: what she admires most, what she admires next, your looks, and your name
function M.renown() return S.phase == 3 and min(100, max(S.fame * .7, 40 + S.iqb * .5)) or S.fame end
-- what she admires: a soldier means both the general and the swordsman; a patron, a devout man or a man of the world counts with the women who care for it
local function mine(k) if k == "fame" then return M.renown() elseif k == "mar" then return M.trait("mar") * .5 + M.trait("fgt") * .5 end; return M.trait(k) end
M.mine = mine
function M.impress(id) local tr = W.by[id].trait; local a = D.ADMIRE[tr]; local x = 0
	if tr == "bold" or tr == "proud" then x = x + (M.rung("fgt") - 2) * 6 end; if tr == "clever" then x = x + M.rung("pat") * 5 end
	if tr == "pious" or tr == "shy" then x = x + M.rung("pie") * 4 end; if tr == "merry" or tr == "warm" then x = x - min(0, M.rung("pie")) * 3 + M.rung("mc") * 2 end
	return floor(clamp(mine(a[1]) * .4 + mine(a[2]) * .22 + M.trait("loo") * .18 + M.renown() * .2 + x)) end
function M.admires(id) local a = D.ADMIRE[W.by[id].trait]; local n = function(k) return k == "fame" and "Fame" or D.TN[k] end; return n(a[1]), n(a[2]) end
function M.evening_free(id) return M.adult() and S.w[id].eve ~= S.turn and M.with_you(id) end
function M.night_free(id) return M.adult() and S.w[id].nt ~= S.turn and M.with_you(id) end
function M.meet(id, quiet)
	if not S.w[id] then S.w[id] = { love = rnd(3, 9) + floor(M.impress(id) * .22), imp = M.impress(id), eves = 0, hap = 60, nights = 0, met = S.mon, known = {}, mahal = W.by[id].region }; if not quiet then table.insert(S.queue, { k = "meet", id = id }) end end
	return S.w[id]
end
function M.fertile(id) local a = M.w_age(id); if a >= 45 then return 0 end; if W.by[id].rank == "R" or a <= 32 then return 1 end; return (45 - a) / 13 end
function M.w_age(id) local d, w = W.by[id], S.w[id]; if d.rank == "R" then return d.age + M.year() - 1658 end; return d.age + (w and floor((S.mon - w.met) / 12) or 0) end
local function dead(p) return S.fate and S.fate[p] end
function M.available(id)
	local d = W.by[id]; if S.w[id] then return false end
	if not PIC[id] then return false end    -- nobody arrives before her portrait does
	if not M.adult() or (d.yr and M.year() < d.yr) or M.w_age(id) < 21 then return false end
	local ph = S.phase == "war" and 2 or S.phase
	if d.phase > ph then return false end
	if id == "nadira" or id == "ranadil" or id == "udaipuri" then return ph == 3 and S.pt >= 2 and dead("dara") end
	if id == "piari" then return ph == 3 and S.pt >= 2 and dead("shuja") end
	if id == "nawabbai" then return ph == 3 and dead("aurangzeb") == "killed" end
	if d.rank == "P" and ph == 3 then return S.iqb >= 22 end
	if ph == 2 and d.phase == 1 then return false end
	return true
end
function M.pool(region) local t = {}; for _, d in ipairs(W.list) do if d.rank ~= "R" and not (d.rank == "P" and d.region ~= "H") and (not region or d.region == region) and M.available(d.id) then t[#t + 1] = d.id end end; return t end
function M.search(region) local p = M.pool(region); if #p == 0 then return nil end; S.searched = S.turn; S.purse = S.purse - 30; local id = p[rnd(#p)]; M.meet(id); return id end
function M.can_wed(id) local d = W.by[id]; return (d.faith == "H" or d.faith == "B" or d.faith == "J") and d.rank ~= "C" end
function M.harem() local t = {}; for _, d in ipairs(W.list) do local w = S.w[d.id]; if w and w.st and not w.gone then t[#t + 1] = d.id end end; return t end
function M.known() local t = {}; for _, d in ipairs(W.list) do local w = S.w[d.id]; if w and not w.gone and not w.st then t[#t + 1] = d.id end end; return t end
function M.woo(id, how)
	local d, w = W.by[id], S.w[id]; local o = idx(D.WOO, how); w.eve = S.turn; w.eves = (w.eves or 0) + 1; if o.purse then S.purse = S.purse - o.purse end
	local like = D.LIKES[d.trait][how]; w.known[how] = like
	local same = w.last == how; w.last = how
	local g = ({ [-1] = 0, [0] = 3, [1] = 6, [2] = 9 })[like] + M.trait(o.trait) / 30; g = g * (.55 + M.impress(id) / 75); if same then g = g * .6 end; g = floor(g + .5)
	w.love = clamp(w.love + g); w.hap = clamp(w.hap + 12 + like * 4); w.seen = S.turn
	local ask = w.st and w.nights == 0 and w.love >= 62
	return D.HEARD[how][like] .. (same and "\n\nIt's what you did last time. She's noticed." or ""), g, ask
end
M.EVES = 4    -- evenings together before a wish for your time is granted
M.WISH = { purse = { "150 mohurs", function() return S.purse >= 150 end, function() S.purse = S.purse - 150 end }, state = { "20 lakh", function() return S.khaz >= 20 end, function() S.khaz = S.khaz - 20 end }, iqbal = { "3 Iqbal of your standing", function() return S.phase == 3 and S.iqb >= 20 end, function() S.iqb = S.iqb - 3 end },
	army = { "1,000 of your men", function() return S.men >= (S.phase == 3 and 12 or 4) end, function() S.men = S.men - 1 end }, time = { "your time", function(w) return (w.eves or 0) >= M.EVES end, function() end } }
function M.grant(id) local d, w = W.by[id], S.w[id]; M.WISH[d.wish][3](); w.wish = true; w.love = clamp(w.love + 25); w.hap = clamp(w.hap + 30); if S.phase == 3 then S.iqb = S.iqb + 1 end; S.fame = clamp(S.fame + 2); M.say(d.short .. " has what she wanted."); return d.granted end
function M.ask_need(id, kind) local d = W.by[id]; local n = kind == "rani" and 48 or 55; if d.trait == "proud" then n = n + 7 elseif d.trait == "warm" or d.trait == "bold" then n = n - 4 end; if d.rank == "R" then n = n + 14 end; if S.w[id] and S.w[id].promised then n = n - 14 end; if kind == "conc" and M.can_wed(id) then n = n + 12 end; return floor(max(30, n - max(-6, (M.impress(id) - 40) * .25))) end
function M.ask_cost(id, kind) local r = ({ R = 160, P = 120, N = 60, C = 24 })[W.by[id].rank]; if S.phase ~= 3 then r = floor(r / 4) end; local a = M.w_age(id); if a > 30 then r = r * max(.4, 1 - (a - 30) * .06) end; r = floor(r); return kind == "rani" and r or floor(r * .5) end
function M.ask(id, kind)
	local d, w = W.by[id], S.w[id]
	if w.love < M.ask_need(id, kind) then w.love = clamp(w.love - 4); w.asked_t = S.turn; return false end
	S.purse = S.purse - M.ask_cost(id, kind); w.st = kind; w.since = S.mon; w.hap = clamp(w.hap + 25)
	if kind == "rani" and S.phase == 3 then S.iqb = S.iqb + (d.rank == "P" and 5 or 1); if d.x then S.x[d.x] = clamp(S.x[d.x] + 30) end; if d.region == "H" and d.rank ~= "N" then S.f.raj = clamp(S.f.raj + 10) end end
	if d.rank == "R" and S.phase == 3 then S.iqb = S.iqb + 12; S.f.ula = clamp(S.f.ula - 14); S.f.tur = clamp(S.f.tur + 8); S.f.ira = clamp(S.f.ira + 8); S.f.pan = clamp(S.f.pan - 6) end
	if id == "zhu_mei" and kind == "rani" and S.phase == 3 then S.china = true; S.f.mer = clamp(S.f.mer + 10); M.say("The Zheng fleets will put in at Hooghly and Surat now, under the Ming flag. Silk, porcelain and silver. Trade +18%.") end
	M.say(S.name .. (kind == "rani" and " marries " or " brings home ") .. d.name .. "."); return true
end
function M.night(id)
	local w = S.w[id]; w.nt = S.turn; w.nights = w.nights + 1; S.stats.nights = S.stats.nights + 1; w.hap = clamp(w.hap + 18); w.love = clamp(w.love + 5); w.seen = S.turn
	local n = 0; for _, c in ipairs(S.kids) do if c.mom == id then n = n + 1 end end
	if not w.dm and n < 5 and rnd(100) <= ((S.phase == 3 and 13 or 9) - n * 2) * M.fertile(id) then w.dm = S.mon + 9; w.told = nil; w.wev = nil end    -- dm: the month the child is due
	return D.NIGHT[(w.nights - 1) % #D.NIGHT + 1]
end
function M.leave(id) local w = S.w[id]; if w then w.gone = S.mon; w.st = nil; w.paid = true end end
function M.suggest_mahal(id, m) local w = S.w[id]; w.mt = S.turn; local ok = M.roll("cha", 44 + (W.by[id].region == m and -30 or 10) + (W.by[id].trait == "proud" and 10 or 0)); if ok then w.mahal = m end; return ok end
local RV = { C = 1, N = 2, P = 3, R = 4 }
-- her people at court: which great house counts her as its daughter. Women from abroad have nobody here but you.
-- (The Mughal harem was arranged by rank, not by nation; what mattered politically was whose kinswoman was favoured.)
local HOUSE = {}
function M.house(id) if HOUSE[id] ~= nil then return HOUSE[id] or nil end; local d = W.by[id]; local f = d.from or ""; local h
	local function m(p) return f:find(p) end
	if d.region == "H" then
		if d.faith == "M" then h = d.rank == "R" and "tur" or (m("Kashmir") or m("Srinagar") or m("Pampore") or m("Dal Lake")) and "ira" or m("Sufi") and "ula" or (m("Afghan") or m("Bijapur")) and false or "ira"
		elseif d.faith == "X" then h = false
		elseif m("Rajput") or m("Bundela") or m("Rupnagar") or m("Chandela") or m("Kumaon") or m("Gond") then h = "raj"
		elseif m("Pandit") or m("Astronomer") then h = "pan" elseif d.faith == "J" or m("merchant") or m("banker") then h = "mer"
		elseif m("Maratha") or m("Madurai") or m("Mysore") or m("Thanjavur") or m("Malabar") or m("Tuticorin") or m("Golconda") then h = false else h = "pur" end
	elseif d.region == "P" then h = (m("Samarkand") or m("Balkh") or m("Yarkand") or m("Kashg") or m("Turkmen") or m("Karakum") or m("Bukhara") or m("Turani")) and "tur" or (d.faith ~= "M" or m("Mocha") or m("Aleppo")) and false or "ira"
	elseif d.region == "K" then h = not (m("Istanbul") or m("Topkap") or m("Ottoman") or m("Bosnian") or m("Crimea") or m("Phanar") or m("Venetian") or m("Üsküdar")) and "ira" or false
	else h = false end
	HOUSE[id] = h; return h or nil end
function M.mahals()
	local p, tot, lead, cnt = {}, 0, {}, {}
	for _, f in ipairs(D.F) do p[f.id] = 0; cnt[f.id] = 0 end; p.none, cnt.none = 0, 0
	for _, id in ipairs(M.harem()) do local w, d = S.w[id], W.by[id]; local v = RV[d.rank] + (w.st == "rani" and 1 or 0) + (w.wish and 1 or 0) + (S.first == id and 4 or 0); for _, c in ipairs(S.kids) do if c.mom == id then v = v + 1.5 end end
		local h = M.house(id) or "none"; p[h] = p[h] + v; tot = tot + v; cnt[h] = cnt[h] + 1; if not lead[h] or v > lead[h].v then lead[h] = { id = id, v = v } end end
	local top, used = nil, 0; for _, f in ipairs(D.F) do if p[f.id] > 0 then used = used + 1 end; if tot > 0 and (not top or p[f.id] > p[top]) then top = f.id end end
	return p, tot, lead, top, used, cnt
end

------------------------------------------------------------------ children
local BOYS, GIRLS, MBOYS, MGIRLS = { "Aditya", "Prithvi", "Kumara", "Harsha", "Ashoka", "Samudra", "Indra", "Bharat", "Lakshman", "Karan", "Vijay", "Mahipal", "Dhruva", "Rohan", "Ajit", "Amar", "Anand", "Anirudh", "Arjun", "Balram", "Chandrabhan", "Daksh", "Devraj", "Dilip", "Gajendra", "Govind", "Hari", "Hemant", "Indrajit", "Jagat", "Jaidev", "Jaswant", "Kesav", "Kirti", "Madhav", "Mahendra", "Manohar", "Narendra", "Nakul", "Pratap", "Raghav", "Rajendra", "Ram", "Ranveer", "Sahadev", "Sangram", "Shardul", "Shivraj", "Somnath", "Sudarshan", "Suraj", "Tejpal", "Udayan", "Vasudev", "Vikram", "Vir", "Yashvant", "Yuvraj", "Chaitanya" }, { "Mandakini", "Anuradha", "Sanyukta", "Lalita", "Damayanti", "Roshni", "Urmila", "Chitra", "Yashodhara", "Nalini", "Savitri", "Malati", "Amba", "Aparajita", "Bhagyashri", "Chandrika", "Devika", "Gauri", "Indira", "Jayanti", "Kalyani", "Kamini", "Kaveri", "Kumudini", "Leela", "Madhavi", "Mrinalini", "Nandini", "Padmavati", "Parvati", "Pushpa", "Rajkumari", "Rambha", "Rati", "Rukmini", "Shakuntala", "Sharmila", "Shashikala", "Sita", "Subhadra", "Sulochana", "Tara", "Uma", "Vaidehi", "Vasundhara", "Vrinda", "Yamini", "Ambika", "Hemlata", "Kanaka", "Mohini", "Sunanda" }, { "Azam", "Akbar", "Bulaqi", "Dawar", "Firuz", "Hamid", "Jalal", "Kamran", "Khusrau", "Mirza", "Murad", "Nasir", "Parviz", "Rustam", "Salim", "Shahryar", "Sikandar", "Sulaiman", "Tahmasp", "Timur", "Zafar", "Bahram", "Danyal", "Farrukh", "Humayun" }, { "Mehrunnisa", "Gulbadan", "Gulrukh", "Jahanzeb", "Nur", "Arjumand", "Badr", "Dilras", "Farzana", "Gulnar", "Hamida", "Laila", "Mihr", "Nargis", "Parizad", "Raushan", "Shirin", "Sultana", "Zinat", "Zubaida", "Zebunnisa", "Ruqaiya", "Aftab", "Shahzadi", "Afroz" }
function M.has_future() for _, c in ipairs(S.kids) do if M.kid_age(c) >= 8 and c.boy and M.legit(c) then return true end end; return false end
function M.adopt() local c = { name = "Kabir", boy = true, mom = "adopted", born = S.mon - 14 * 12, love = 70, sk = 30, les = { merc = 1, just = 1 }, asked = {} }; S.kids[#S.kids + 1] = c; S.heir = #S.kids end
function M.levy() S.moves = S.moves - 1; S.khaz = S.khaz - 30; local n = 4 + S.ppl / 40 + S.f.pur / 40; S.men = S.men + n; return n end
function M.kid_age(c) return floor((S.mon - c.born) / 12) end
function M.birth(id)
	local boy = rnd(100) <= 54; local mus = W.by[id] and W.by[id].faith == "M" and rnd() < .6; local t = boy and (mus and MBOYS or BOYS) or (mus and MGIRLS or GIRLS); local name
	local function taken(n) for _, c in ipairs(S.kids) do if c.name == n then return true end end end
	local free = {}; for _, n in ipairs(t) do if not taken(n) then free[#free + 1] = n end end
	name = #free > 0 and free[rnd(#free)] or t[rnd(#t)] .. " the younger"
	local c = { name = name, boy = boy, mom = id, born = min(S.mon, S.w[id].dm or S.mon), love = 60, sk = 5, les = {}, asked = {}, legit = S.w[id].st == "rani" }; S.kids[#S.kids + 1] = c; local w = S.w[id]; w.hap = clamp(w.hap + 20); w.dm = nil; w.told = nil; w.wev = nil; return c, #S.kids
end
-- she's with child: she tells you at the end of that season, something happens on the way, and then there's the birth
local function kids_of(id) local n = 0; for _, c in ipairs(S.kids) do if c.mom == id then n = n + 1 end end; return n end
function M.rival(id) local t = {}; for _, o in ipairs(M.harem()) do if o ~= id then local tr = W.by[o].trait; for _ = 1, (tr == "ambitious" or tr == "proud") and 3 or 1 do t[#t + 1] = o end end end; return #t > 0 and t[rnd(#t)] or nil end
local function womb(id)
	S.wused = S.wused or {}; local r, pool = M.rival(id), {}
	for pass = 1, 2 do for _, m in ipairs(K.womb) do if not S.wused[m.id] and (not m.rival or r) then pool[#pool + 1] = m.id end end; if #pool > 0 then break end; S.wused = {} end
	local e = pool[rnd(#pool)]; S.wused[e] = true; return { k = "womb", id = id, e = e, r = r }
end
function M.birth_risk(id) local w = S.w[id]; if S.cbd == false or not w or not w.dm then return 0 end; local r = ({ calm = .6, normal = 1.1, wild = 2 })[S.chaos] or 1.1; r = r + kids_of(id) * .8 + max(0, M.w_age(id) - 32) * .5; if w.hakima then r = r * .5 end; r = r * M.hak_k(); if S.camp and M.with_you(id) then r = r * 1.8 end; return floor(min(18, r) * 10 + .5) / 10 end
function M.midwife_cost() return S.phase == 3 and 60 or S.phase == 1 and 6 or 20 end
function M.midwife(id) S.purse = S.purse - M.midwife_cost(); S.w[id].hakima = true end
function M.die(id) local w = S.w[id]; w.gone = S.mon; w.dead = S.mon; w.st = nil; w.dm = nil; if S.first == id then S.first = nil end; S.stats.lost = (S.stats.lost or 0) + 1; for _, o in ipairs(M.harem()) do S.w[o].hap = clamp(S.w[o].hap - 6) end end
local function born(id, home, q)
	local risk = M.birth_risk(id); local c, i = M.birth(id); if not home then c.love = 35 end; S.w[id].hakima = nil
	if home and rnd() * 100 < risk then M.die(id); q[#q + 1] = { k = "lost", id = id, i = i } else q[#q + 1] = { k = "birth", id = id, i = i, gone = not home or nil } end
	return c
end
M.born = born
function M.due_in(w) local n = math.ceil((w.dm - S.mon) / (S.phase == 3 and 6 or 3)); local t = S.phase == 3 and "harvest" or "season"; return n <= 1 and "this " .. t or n == 2 and "next " .. t or "in " .. n .. " " .. t .. "s" end
function M.ageing()
	if not S.flags.royals_back then S.flags.royals_back = 1; for _, d in ipairs(W.list) do local w = S.w[d.id]; if d.rank == "R" and w and w.gone and not w.dead and not w.st and not w.paid then w.gone = nil end end end
	local k = S.phase == 3 and .5 or .25
	for _, d in ipairs(W.list) do local id, w = d.id, S.w[d.id]
		if w and not w.gone then local a = M.w_age(id)
			if a >= 50 and rnd() * 100 < (1 + (a - 50) * .6) * k then M.die(id); w.dead_old = true; table.insert(S.queue, { k = "passed", id = id, age = a })
			elseif a >= 40 and not w.st and d.rank ~= "R" then w.gone = S.mon; M.say(d.short .. " has gone home to her family. Nobody thought to ask her to stay.") end end end
end
function M.family()
	local q = {}
	for _, d in ipairs(W.list) do local id, w = d.id, S.w[d.id]
		if w and w.due then w.due = nil; w.dm = S.mon; w.told = true; w.wev = true end    -- a life saved before 1.3
		if w and w.dm then
			local born, home = S.mon >= w.dm, w.st and not w.gone
			if not w.told then w.told = true; if home then w.hap = clamp(w.hap + 10); q[#q + 1] = { k = "tell", id = id, n = kids_of(id) } end
			elseif home and not w.wev then w.wev = true; if not born or rnd() < .5 then q[#q + 1] = womb(id) else q[#q + 1] = { k = "duty", id = id, i = #S.kids + 1 } end
			elseif home and born and S.phase ~= 3 and rnd() < .6 then q[#q + 1] = { k = "duty", id = id, i = #S.kids + 1 } end
			if born then M.born(id, home, q) end
		end end
	for i = #q, 1, -1 do table.insert(S.queue, 1, q[i]) end
end
-- who a family matter is about, for its effects
function M.about(q) S.askw, S.askr, S.askbabe = q.id, q.r, q.i end
function M.tell_matter(q) local d = W.by[q.id]; local t = K.tell[d.trait]; local s = q.n > 0 and K.again[(q.n - 1) % #K.again + 1] or t.s; local w = S.w[q.id]; return { t = d.short .. " has news", s = s .. "\n\nShe's with child" .. (w and w.dm and ". It's due " .. M.due_in(w) or "") .. ".", w = q.id, K.tell_reply[t.loud and "loud1" or "quiet1"], K.tell_reply[t.loud and "loud2" or "quiet2"], K.tell_reply.ask } end
-- growing up, in every part of your life
local function raise(k)
	for i, c in ipairs(S.kids) do local a = M.kid_age(c); for _, m in ipairs(K.childs) do if a >= m.age and a < m.age + 2 and (S.phase == 3 or not m.throne) and not c.asked[m.age] and #S.queue < 4 then c.asked[m.age] = true; table.insert(S.queue, { k = "child", i = i, age = m.age }) break end end; if S.phase == 3 and a >= 18 and not c.grown then c.grown = true; table.insert(S.queue, { k = "grown", i = i }) end; if a < 22 then c.sk = min(100, c.sk + (S.works.done.university and 1.4 or .7) * k); c.love = clamp(c.love - .8 * k) end end
end
function M.character(c)
	local b, v = "quiet", 0; for _, k in ipairs({ "merc", "just", "crue", "trea" }) do if (c.les[k] or 0) > v then b, v = k, c.les[k] end end
	return b
end
M.CHAR = { quiet = "Hasn't shown you yet.", merc = "Kind. Has seen you forgive people, and thinks it's what strong men do.", just = "Fair. Keeps accounts of everything, you included.", crue = "Hard. Has seen how quickly a problem goes away.", trea = "Careful. Agrees with you, warmly, about everything." }
M.TEACH = { { id = "war", name = "The sword", k = "mar", t = "You spar until somebody's nose bleeds. It's yours." }, { id = "book", name = "The old books", k = "lrn", t = "You get stuck on the same line that stuck you. You work it out together." }, { id = "court", name = "How a court works", k = "sub", t = "You sit behind the screen and count who looks at whom." }, { id = "fly", name = "Fly a kite", k = "cha", t = "You do nothing useful at all for a whole afternoon." } }
function M.teach(i, how)
	local c, t = S.kids[i], idx(M.TEACH, how); c.tt = S.turn; local u = S.works.done.university and 1.5 or 1
	if how == "fly" then c.love = clamp(c.love + 20); c.sk = min(100, c.sk + 1) else c.sk = min(100, c.sk + (6 + M.trait(t.k) / 12) * u); c.love = clamp(c.love + 8) end; return t.t
end
function M.legit(c) if c.legit == nil then local w = S.w[c.mom]; c.legit = c.mom == "adopted" or (w and w.st == "rani") or false end; return c.legit end
function M.heirs() local t = {}; for i, c in ipairs(S.kids) do if M.kid_age(c) >= 14 and c.boy and M.legit(c) then t[#t + 1] = i end end; return t end
-- twenty governorships, for a wife's sons who are able; each sits in one of your provinces
M.SUBAS = { { "Agra", "agra" }, { "Awadh", "agra" }, { "Allahabad", "agra" }, { "Delhi", "delhi" }, { "Lahore", "delhi" }, { "Multan", "delhi" }, { "Bihar", "bihar" }, { "Bengal", "bengal" }, { "Orissa", "bengal" }, { "Ajmer", "rajputana" },
	{ "Gujarat", "gujarat" }, { "Malwa", "gujarat" }, { "Thatta", "gujarat" }, { "Khandesh", "deccan" }, { "Berar", "deccan" }, { "Aurangabad", "deccan" }, { "Kabul", "kabul" }, { "Kashmir", "kabul" }, { "Bijapur", "golconda" }, { "Hyderabad", "golconda" } }
function M.able(c) return c.sk >= 30 end
function M.free_subas() local used, t = {}, {}; for _, k in ipairs(S.kids) do if k.suba then used[k.suba] = true end end; for i, s in ipairs(M.SUBAS) do local p = idx(S.prov, s[2]); if p and not p.lost and not used[i] then t[#t + 1] = i end end; return t end
function M.appoint(i, s) local c = S.kids[i]; S.moves = S.moves - 1; c.suba = s; c.post = M.SUBAS[s][2]; c.sk = min(100, c.sk + 6); c.love = clamp(c.love + 10) end
function M.command(i) local c = S.kids[i]; S.moves = S.moves - 1; c.cmd = true; S.men = S.men + 2; c.love = clamp(c.love + 8) end
function M.claim(c) local p = M.mahals(); local w = S.w[c.mom]; local v = c.sk * .6 + min(M.kid_age(c), 30) + (w and w.st and M.house(c.mom) and p[M.house(c.mom)] or 0) * 1.5 + (c.post and 12 or 0) + (c.boy and 0 or -8); if S.heir and S.kids[S.heir] == c then v = v + 14 + min(20, S.iqb / 6) end; return v end

------------------------------------------------------------------ the throne: money
M.RAIN = { good = { "good", 1.12, "The rains have been generous." }, fair = { "fair", 1, "The rains have been fair." }, thin = { "thin", .82, "The rains have been thin." }, failed = { "failed", .58, "The rains have failed." } }
local function next_rain()
	local c = chaos(); local r = rnd(100); local last = S.rain
	if last == "failed" then return r < 60 and "fair" or "good" end
	if r <= 9 * c then return "failed" elseif r <= 9 * c + 20 * c then return "thin" elseif r <= 72 then return "fair" else return "good" end
end
function M.forecast() if S.works.done.observatory or S.ftrue then return S.nrain, true end; return S.ftell or S.nrain, false end
local function roll_forecast() S.nrain = next_rain(); S.ftell = rnd(100) <= M.astro_acc() and S.nrain or ({ good = "fair", fair = "thin", thin = "fair", failed = "thin" })[S.nrain] end
------------------------------------------------------------------ the court: nine offices, the men who hold them, and what you're told
function M.holder(off) local id = S.court and S.court[off]; return id and CT.by[id] end
function M.osk(off) local c = M.holder(off); return c and c.sk or 25 end
function M.ohon(off) local c = M.holder(off); return c and c.hon or 1 end
function M.court_pay() local p = 0; for _, id in pairs(S.court or {}) do p = p + CT.by[id].pay end; for s = 1, 2 do local t = M.tutor(s); if t then p = p + t.pay end end; return p end
function M.saman_k() return S.court and (1.25 - M.osk("saman") / 200) or 1 end
function M.hak_k() return S.court and (1.5 - M.osk("hakim") / 100) or 1 end
function M.astro_acc() if not S.court then return 72 end; return S.court.najumi and (36 + M.osk("najumi") * .6) or 45 end
function M.nine() if not S.court then return false end; local n, s = 0, 0; for _, o in ipairs(CT.OFFICES) do local c = M.holder(o.id); if c then n = n + 1; s = s + c.sk end end; return n == 9 and s / 9 >= 70 end
function M.new_noise() local A = (100 - M.osk("khufia")) * .3; local bias = M.holder("khufia") and -(1 - M.ohon("khufia")) * 14 or 0; S.noise = { d = (rnd() * 2 - 1) * A + bias, f = {} }; for _, f in ipairs(D.F) do S.noise.f[f.id] = (rnd() * 2 - 1) * A * .8 - bias * .5 end end
function M.court_init() if S.court or S.phase ~= 3 then return end; S.court = {}; for k, v in pairs(CT.START) do S.court[k] = v end; S.known = S.known or {}; S.hp = S.hp or 78; S.hurt = 0; M.new_noise() end
function M.sees_true() return S.phase ~= 3 or not S.court or not S.noise or S.truthpt == S.pt end
function M.seen_danger() local d, t = M.danger(); if M.sees_true() then return d, t, true end; return floor(clamp(d + S.noise.d)), t, false end
function M.seen_coup() local d = M.seen_danger(); return floor(clamp((d - 38) * .75 * chaos(), 0, 60)) end
function M.seen_f(id) if M.sees_true() then return S.f[id] end; return floor(clamp(S.f[id] + (S.noise.f[id] or 0))) end
function M.court_appoint(off, id) M.court_init(); S.moves = S.moves - 1; local old = M.holder(off); if old and old.fac then S.f[old.fac] = clamp(S.f[old.fac] - 5) end; S.court[off] = id; local c = CT.by[id]; if c.fac then S.f[c.fac] = clamp(S.f[c.fac] + 3) end; return old end
function M.court_dismiss(off, free) local old = M.holder(off); if not old then return end; if not free then S.moves = S.moves - 1 end; if old.fac then S.f[old.fac] = clamp(S.f[old.fac] - 5) end; S.known[old.id] = true; S.court[off] = nil; return old end
function M.audit_chance(off) local k = M.holder("khufia"); if off == "khufia" or not k then return floor(min(90, S.tr.sub * .7 + 10)) end; return floor(min(95, k.sk * (.45 + k.hon * .55))) end
function M.audit(off) S.moves = S.moves - 1; local c = M.holder(off); local ok = rnd(100) <= M.audit_chance(off); local got = 0; if ok then S.known[c.id] = true; if off == "wazir" and c.hon < .6 then got = 10; S.khaz = S.khaz + got end end; return ok, c, got end
-- going out: the hunt, the bazaar, the summer in Kashmir
function M.hunt_go(id) local h = idx(CT.HUNTS, id); S.moves = S.moves - 1; S.khaz = S.khaz - h.cost; S.hunted = S.pt
	local sk = M.osk("shikar"); local ok = rnd(100) <= min(95, 26 + M.trait("fgt") * .15 + S.tr.mar * .12 + M.rung("ride") * 8 + sk * .35); local fx = ok and { fame = h.fame, iqb = 1 } or {}
	M.tick("ride", ok, .5); if h.id == "tiger" then M.tick("fgt", ok, .6) end
	if h.id == "ring" then fx.tur = 3; fx.raj = 2; fx.mar = 2; fx.danger = 2 end
	local hurt = rnd(100) <= h.risk * (1.6 - sk / 100) * 2.5 * M.fmult(); if hurt then fx.hurt = 1; fx.hp = -8 end
	local t = {}; for _, e in ipairs(CT.hunt) do if (e.typ == id or e.typ == "any") and e.id ~= S.lasthunt and need_ok(e.need) then t[#t + 1] = e.id end end; local e = t[rnd(#t)]; S.lasthunt = e; table.insert(S.queue, 1, { k = "event", id = e })
	return ok, hurt, M.apply(fx) end
function M.bazaar_go(dis) S.moves = S.moves - 1; S.bazd = S.pt; local best; for _, id in ipairs(M.harem()) do if not best or S.w[id].love > S.w[best].love then best = id end end; S.favid = best
	local t = {}; for _, e in ipairs(CT.bazaar) do if (dis or not e.disguise) and (e.need ~= "fav" or best) then t[#t + 1] = e.id end end
	local a = table.remove(t, rnd(#t)); local b = table.remove(t, rnd(#t)); table.insert(S.queue, 1, { k = "event", id = b }); table.insert(S.queue, 1, { k = "event", id = a })
	local caught = dis and rnd(100) <= 6; local fx = dis and (caught and { danger = 2, ppl = -2 } or {}) or { ppl = 3, iqb = 1 }; if dis then S.truthpt = S.pt end; return M.apply(fx), caught end
function M.fill_w(m) local id = S.favid; if not id then return m end; local c = {}; for k, v in pairs(m) do c[k] = v end; local n = W.by[id].short; c.t = m.t:gsub("{w}", n); c.s = m.s:gsub("{w}", n); c.w = id; return c end
function M.can_kashmir() if S.phase ~= 3 then return false, "" end; if S.camp then return false, "On campaign" end; local p = idx(S.prov, "kabul"); if not p or p.lost then return false, "Not yours" end; if (S.mon % 12) >= 6 then return false, "In spring" end; if S.kashyr == M.year() then return false, "Been this year" end; if S.moves < 2 then return false, "Two moves" end; return true end
function M.kashmir_go() S.moves = S.moves - 2; S.khaz = S.khaz - 18; S.purse = S.purse - 20; S.kashyr = M.year(); S.kash = S.pt
	for _, id in ipairs(M.harem()) do S.w[id].hap = clamp(S.w[id].hap + 6) end
	S.dtemp = S.dtemp + 5; for _, p in ipairs(S.prov) do if p.id == "agra" or p.id == "delhi" then p.order = clamp(p.order - 4, 5, 100) end end
	local t = {}; for _, e in ipairs(CT.kashmir) do if e.id ~= "k_pass" then t[#t + 1] = e.id end end; local a = table.remove(t, rnd(#t)); local b = table.remove(t, rnd(#t))
	table.insert(S.queue, 1, { k = "event", id = b }); table.insert(S.queue, 1, { k = "event", id = a }); table.insert(S.queue, 1, { k = "event", id = "k_pass" })
	local k = {}; for _, d in ipairs(W.list) do local f = d.from or ""; if (f:find("Kashmir") or f:find("Srinagar") or f:find("Pampore") or f:find("Dal Lake")) and M.available(d.id) then k[#k + 1] = d.id end end; if #k > 0 and rnd() < .7 then M.meet(k[rnd(#k)]) end
	return M.apply({ iqb = 2, hp = 6 }) end
function M.budget(rain)
	local r = M.RAIN[rain or S.rain or "fair"][2]; local f = S.ref.fields
	if r < 1 then local soft = (S.works.done.observatory and .5 or 1) * (1 - f * .08); r = 1 - (1 - r) * soft end
	local land, due = 0, 0; local coll = (.62 + S.ref.survey * .06) * (S.dec.toll and .97 or 1) * (S.dec.temple and .97 or 1) * (S.dec.mosque and .97 or 1)
	local ord = 0
	for _, p in ipairs(S.prov) do if not p.lost then local a = p.jama * (.5 + p.pros / 180) * (S.rate / 33) * coll * (1 + f * .07); due = due + a * .8; land = land + a * r * (.45 + p.order / 180) end; ord = ord + (p.lost and 0 or p.order) end
	ord = ord / #S.prov
	-- what's assessed and not collected (failed rains, disorder) is still owed: it accrues as arrears, and some comes in each harvest
	local cs = S.crown / 100; local crown = land * cs * .78 * (S.court and (.86 + M.osk("wazir") / 400) or 1); local short = max(0, due - land) * cs
	local arrin = (S.arrears or 0) * (.2 + S.ref.survey * .04) * (r >= 1 and 1.25 or r < .7 and .3 or .7)
	local trade = 58 * (1 + S.ref.loom * .09 + S.ref.sea * .09) * (.4 + ord / 160) * (.75 + S.f.mer / 200) * (S.dec.toll and 1.08 or 1) * (S.dec.slave and .96 or 1) * (S.x.firangi < 20 and .85 or 1)
	if S.china and S.w.zhu_mei and S.w.zhu_mei.st and not S.w.zhu_mei.gone then trade = trade * 1.18 end; local b_abroad = M.ab_trade_sum()
	-- the army, as the Mughals paid it: four men in five are the mansabdars' contingents, kept from their jagirs. The Khazana pays the ahadis, the guns and the guard, and whatever the jagirs can't cover
	local jg = land - crown; local cont = S.men * .8 * 1.45; local cap = jg * .7; local kept = min(1, cap / max(1, cont))
	local b = { land = crown, jagir = jg, arrin = arrin, short = short, trade = trade + (b_abroad or 0), abroad = b_abroad or 0, jizya = S.dec.jizya and 25 or 0, army = S.men * .2 * 1.8 * (1 + (M.holder("bakhshi") and (1 - M.ohon("bakhshi")) * .3 or 0)), naqd = 0, kept = kept, cont = cont, cap = cap, court = S.courtcost + (S.courtx or 0) + M.mahal_cost() * M.saman_k() + M.court_pay(), mahal = M.mahal_cost() * M.saman_k(), officers = M.court_pay(), salary = S.salary * 4, works = 0 }
	for _, w in ipairs(M.building()) do b.works = b.works + floor(idx(D.WORKS, w.id).cost * 1.5) end; b.camp = S.camp and M.camp_cost() or 0; local gar = 0; for _, p in ipairs(S.prov) do if not idx(D.P, p.id) and not p.lost then gar = gar + (p.hyb and 2.5 or 5) end end; b.army = b.army + gar    -- garrisons in the conquered lands; a faujdar beside a king costs half
	b.trib = 0; for _, v in pairs(S.trib or {}) do b.trib = b.trib + v end; b.trade = b.trade + b.trib
	b.skim = M.holder("wazir") and crown * (1 - M.ohon("wazir")) * .1 or 0
	b.inn = b.land + b.arrin + b.trade + b.jizya; b.out = b.army + b.court + b.salary + b.works + b.camp; b.net = b.inn - b.out
	return b
end
function M.household()
	local c = 0; for _, id in ipairs(M.harem()) do c = c + (S.w[id].st == "rani" and 15 or 9) end; c = c + #S.kids * 4; if S.flaw == "spend" then c = c * 1.25 end
	return (S.phase == 3 and 130 or S.phase == 1 and 4 or 14 + floor(S.fame / 5)) + (S.phase == 3 and S.salary * 130 or 0), floor(S.phase == 3 and 0 or c / 5)
end
-- a famine on the throne: remit the revenue, put the hungry to work, or do nothing
local function N(l, g, gx, cost) return { l = l, g = g, gx = gx, cost = cost } end
function M.famine()
	local land = M.budget().land; local rem, wk = max(15, floor(land * .5)), max(6, floor(land * .18)); local bl = #M.building() > 0
	return { t = "Famine", place = "famine", s = "The rains have failed from Agra to Patna. Families are on the roads with their doors on their backs, to sell for firewood. The collectors want to know what to do, and so does everyone else.",
		N("Forgive the land tax in the stricken districts", "It's read out from elephants in every market. The collectors go home empty-handed and are cheered for it, which has never happened to them before. Villages that were packing up unpack.", { ppl = 16, iqb = 8, pros = 4, merc = 2 }, { khaz = rem }),
		N(bl and "Feed them to build: wages in grain on the great works" or "Feed them to build: wells, tanks and canals", bl and "Forty thousand people come to the scaffolding, and every one of them is paid in grain at dusk. The work goes up as if the stones were in a hurry. Nobody who carried a basket ever forgets whose name is over the gate." or "They dig the old tanks out and cut new channels, and are paid in grain at dusk. When the rain does come, it has somewhere to go.", bl and { iqb = 10, ppl = 8, build = 3, merc = 1 } or { iqb = 9, ppl = 8, pros = 7, merc = 1 }, { khaz = wk }),
		N("Collect as usual", "The revenue comes in, all of it. So do the stories: the villages emptied, the children sold, the collector who did it anyway. The mosques and the temples both preach about you.", { ppl = -16, iqb = -4, order = -8, ula = -6, pan = -6, danger = 5, crue = 1 }) }
end
function M.mahal_cost() local c = 0; for _, id in ipairs(M.harem()) do c = c + (S.w[id].st == "rani" and .9 or .5) end; return c + #S.kids * .2
end
function M.reform_cost(id) local r = idx(D.REFORM, id); return floor(r.cost * 1.7 * (1 + S.ref[id] * .75) * (S.works.done.library and .8 or 1)) end
function M.reform(id) local r = idx(D.REFORM, id); S.khaz = S.khaz - M.reform_cost(id); S.moves = S.moves - 1; S.ref[id] = S.ref[id] + 1; if r.hate then S.f[r.hate] = clamp(S.f[r.hate] - 7) end; S.iqb = S.iqb + 1; return r.lv[S.ref[id]] end
function M.decree(id) local d = idx(D.DECREE, id); S.moves = S.moves - 1; S.decturn = S.pt; if S.dec[id] then S.dec[id] = nil; local fx = {}; for k, v in pairs(d.fx) do fx[k] = -floor(v * .8) end; M.apply(fx); return "It's withdrawn. People remember that it can be.", false end; S.dec[id] = true; M.apply(d.fx); return d.on, true end
M.RESUME = 6
function M.resume() S.moves = S.moves - 1; S.crown = clamp(S.crown + M.RESUME, 10, 90); S.resumed = S.pt; for _, k in ipairs({ "raj", "tur", "ira", "pur" }) do S.f[k] = clamp(S.f[k] - 6) end end
function M.remit() S.moves = S.moves - 1; local a = S.arrears or 0; local g = floor(min(10, 2 + a / 10)); S.ppl = clamp(S.ppl + g); S.f.pur = clamp(S.f.pur + 3); S.dtemp = S.dtemp - 1; S.arrears = 0; S.remitted = S.pt; return g, a end
function M.building() local t = {}; if S.works.cur then t[#t + 1] = S.works.cur end; if S.works.cur2 then t[#t + 1] = S.works.cur2 end; return t end
function M.building_id(id) for _, w in ipairs(M.building()) do if w.id == id then return w end end end
function M.start_work(id) if S.works.cur then S.works.cur2 = { id = id, n = 0 } else S.works.cur = { id = id, n = 0 } end; M.say("The first stone's laid: " .. idx(D.WORKS, id).name .. ".") end
function M.buy(id) local g = idx(D.GEAR, id); local l = S.gear[id] + 1; S.purse = S.purse - g.lv[l][2]; S.gear[id] = l; return g.lv[l][1] end
M.THQ = { 0, 3, 6, 4, 15 }
function M.buy_throne(i) S.purse = S.purse - D.THRONE[i][2]; S.iqb = S.iqb + max(0, M.THQ[i] - M.THQ[S.throne]); S.throne = i end

------------------------------------------------------------------ danger: always shown before it bites
function M.danger()
	if S.phase ~= 3 then return 0 end
	local t = { { "An upstart on the throne", max(14, 56 - S.iqb * .24) } }
	local a = 0; for _, f in ipairs(D.F) do a = a + max(0, 46 - S.f[f.id]) * (f.men / 12 + .35 + (f.sway or 0)) * .5 end; t[#t + 1] = { "Angry factions", a }
	t[#t + 1] = { "Debts overdue", M.overdue() * 6 }; t[#t + 1] = { "An unhappy people", max(0, 45 - S.ppl) * .5 }
	local hp, tot, _, top, used = M.mahals(); if tot >= 10 and top then local sh = hp[top] / tot; if sh > .5 then t[#t + 1] = { "One house rules the zenana", (sh - .5) * 40 } elseif used >= 3 and sh < .4 then t[#t + 1] = { "A zenana of many houses", -4 } end end
	if math.abs(S.dh) > 55 then t[#t + 1] = { S.dh > 0 and "Too far toward Dharma" or "Too far toward Sulh", (math.abs(S.dh) - 55) * .5 } end
	if S.khaz < 0 then t[#t + 1] = { "Soldiers unpaid", 14 } end
	local kp = M.budget().kept; if kp < .85 then t[#t + 1] = { "Mansabdars short of their pay", (.85 - kp) * 40 } end
	local im = 0; for _, c in ipairs(S.kids) do if c.boy and M.kid_age(c) >= 18 and c.love < 50 then im = im + 1 end end; if im > 0 then t[#t + 1] = { "Impatient sons", im * 6 } end
	if M.age() >= 52 then t[#t + 1] = { "You're getting old", min(12, (M.age() - 50) * .8) } end
	local gv = 0; for _, c in ipairs(S.kids) do if c.suba and c.love < 35 then gv = gv + 1 end end; if gv > 0 then t[#t + 1] = { "Governor sons who don't love you", gv * 5 } end
	if S.chakra == true then t[#t + 1] = { "Samrat Chakravartin", -8 } end
	if M.rung("mc") < 0 then t[#t + 1] = { "The court fears your cruelty", -M.rung("mc") * 2.5 } elseif M.rung("mc") > 0 then t[#t + 1] = { "Loved for your mercy", -M.rung("mc") } end
	if M.rung("hon") < 0 then t[#t + 1] = { "Nobody trusts your word", -M.rung("hon") * 2 } end
	if S.camp then t[#t + 1] = { "The emperor's on campaign", max(1, (3 + S.camp.away * 2) * (1.3 - M.camp_q())) } end
	if (S.unheard or 0) >= 1 then t[#t + 1] = { "Petitions unheard", S.unheard * 1.5 } end
	local vd = max(S.opium or 0, (S.wine or 0) * .8); if vd >= 45 then t[#t + 1] = { "The emperor's seldom seen", (vd - 40) * .35 } end
	if (S.idle or 0) >= 1 then t[#t + 1] = { "An idle emperor", S.idle } end
	t[#t + 1] = { "Your own army", -min(22, S.men * (.2 + .8 * kp) * .28) }; t[#t + 1] = { "Plots and rumours", S.dtemp }; if S.works.done.mosque then t[#t + 1] = { "The Friday Mosque", -4 } end
	local s = 0; for _, v in ipairs(t) do s = s + v[2] end; return floor(clamp(s)), t
end
function M.coup_chance() local d = M.danger(); return floor(clamp((d - 38) * .75 * chaos(), 0, 60)) end

------------------------------------------------------------------ moving between the parts of a life
function M.to_bengal(forced)
	S.phase = 2; S.pt = 0; S.moves = 4; S.khaz = 18; S.men = S.men + 4; S.p.shuja = forced and 35 or 48; S.trust = 50; S.rate = 33; S.ppl = 50; S.fame = max(S.fame, 40); M.deal()
end
function M.start_war() S.phase = "war"; S.pt = 0; S.pos = 1; S.war = { m = 0, losses = 0, log = {} }; S.mon = max(S.mon, (1657 - cal()) * 12 + 8) end
M.ROAD = { "Rajmahal", "Patna", "Benares", "Allahabad", "Agra", "Delhi" }
function M.choose_side(s)
	S.side = s; S.war.holder = S.fallen and S.holder or "dara"; S.ally = (s ~= "self" and s ~= "hold") and s or nil
end
-- who's still standing, strongest first (not you, not your ally)
function M.foes() local t = {}; for _, q in ipairs(D.PRINCES) do if S.pstr[q.id] > 12 and q.id ~= S.ally and not dead(q.id) then t[#t + 1] = q.id end end; table.sort(t, function(a, b) return S.pstr[a] > S.pstr[b] end); return t end
local CLASH = { { 4, "dara", "shuja", "Bahadurpur" }, { 6, "aurangzeb", "dara", "Dharmat" }, { 8, "aurangzeb", "dara", "Samugarh" }, { 9, "aurangzeb", "murad", "Mathura" }, { 12, "aurangzeb", "shuja", "Khajwa" }, { 14, "aurangzeb", "dara", "Deorai" } }
function M.war_month()
	local w = S.war; w.m = w.m + 1; S.mon = S.mon + 1; S.turn = S.turn + 1; local out = {}
	local up = (S.men * .2); S.khaz = S.khaz - up + (S.ppl / 100) * 3
	if S.khaz < 0 then S.khaz = 0; S.men = S.men * .88; out[#out + 1] = "There's no pay. One man in eight goes home in the night." end
	for _, d in ipairs(W.list) do local w = S.w[d.id]; if w and w.dm and w.told and S.mon >= w.dm then local home = w.st and not w.gone; local q = {}; local c = M.born(d.id, home, q); c.away = true; c.love = home and 45 or 35; table.insert(S.queue, q[1]) end end
	for _, c in ipairs(CLASH) do
		local a, b = c[2], c[3]
		if c[1] == w.m and not S.fallen and not dead(a) and not dead(b) and S.pstr[a] > 12 and S.pstr[b] > 12 and a ~= S.ally and b ~= S.ally then
			local pa = S.pstr[a] / (S.pstr[a] + S.pstr[b]) + .06; local win, lose = a, b; if rnd() > pa then win, lose = b, a end
			S.pstr[win] = S.pstr[win] * .88 + S.pstr[lose] * .16; S.pstr[lose] = S.pstr[lose] * .42
			out[#out + 1] = idx(D.PRINCES, win).name .. " has beaten " .. idx(D.PRINCES, lose).name .. " at " .. c[4] .. "." .. (S.pstr[lose] <= 12 and " It's finished him." or "")
			if S.pstr[lose] <= 12 then S.fate = S.fate or {}; S.fate[lose] = "fled"; local l2 = lose; S.pstr[l2] = 0 end
			if S.war.holder == lose then S.war.holder = win; out[#out + 1] = idx(D.PRINCES, win).name .. " holds Agra." end
		end
	end
	for _, q in ipairs(D.PRINCES) do if S.pstr[q.id] > 12 and not dead(q.id) then S.pstr[q.id] = S.pstr[q.id] + (S.war.holder == q.id and 1.8 or .7) end end
	if #out == 0 then local L = { "The roads are full of people going the other way.", "Nobody's taking anybody's coin.", "Three armies are drinking out of one river.", "In every town the sermon's read in a different name.", "The old Emperor's better, they say. Then they say he's dead. Then they say he's better." }; out[1] = L[rnd(#L)] end
	for _, l in ipairs(out) do M.say(l) end
	return out
end
function M.war_act(a)
	if a == "march" then S.pos = S.pos + 1; return "You're at " .. M.ROAD[S.pos] .. "."
	elseif a == "recruit" then S.khaz = S.khaz - 8; local n = 1.2 + S.ppl / 70 + S.f.pur / 110; S.men = S.men + n; return string.format("%d thousand men come in, with their own rice.", floor(n + .5))
	elseif a == "drill" then S.drill = S.drill + 1; return "Again, and again, until they do it in their sleep. Your army's 6% better."
	elseif a == "scout" then S.scout = true; return "Your riders have counted the fires. You'll know what they mean to do, every time, in the next battle."
	elseif a == "alms" then S.khaz = S.khaz - 4; S.ppl = clamp(S.ppl + 9); return "Your army pays for what it eats. It's never been done. They line the road to look at it." end
end

------------------------------------------------------------------ battles: guns break a line, a line breaks a charge, a charge takes the guns
M.TAC = { { id = "guns", name = "Guns", icon = "gun", beats = "line", t = "Breaks a standing line" }, { id = "line", name = "Matchlock line", icon = "shield", beats = "charge", t = "Breaks a charge" }, { id = "charge", name = "Charge", icon = "horse", beats = "guns", t = "Takes the guns" } }
M.TELL = { guns = "Oxen are being unyoked behind their banners.", line = "They're digging, and driving in stakes.", charge = "There's a lot of dust on their left, and it's getting thicker." }
function M.battle(b)
	S.bt = { name = b.name, str = b.str, full = b.str, kind = b.kind, arg = b.arg, place = b.place, man = b.man, you = M.strength(), yfull = M.strength(), round = 1, lead = "horse", plan = {}, tell = {}, log = {}, sure = S.scout }
	S.scout = nil; if S.phase == 3 and (b.kind == "revolt" or b.kind == "invade") then S.bt.cost = M.march_cost(); S.khaz = S.khaz - S.bt.cost end
	for i = 1, 3 do local p = M.TAC[rnd(3)].id; S.bt.plan[i] = p; S.bt.tell[i] = (S.bt.sure or rnd(100) <= 68) and p or M.TAC[rnd(3)].id end
	return S.bt
end
-- which feast this harvest: Eid when the moon brings it into these six months, otherwise one of the season's, not the same as last time
function M.eid_in(m) local y = cal() + m / 12; local doy = (155 - 10.9 * (y - 1658)) % 365; local half = (m % 12) < 6 and 0 or 1; return (doy < 182) == (half == 0) end
function M.festival()
	if S.pt < 1 then return nil end; local spring = ((S.mon - 6) % 12) < 6; S.fused = S.fused or {}
	if M.eid_in(S.mon - 6) and S.fused.eid ~= S.pt - 1 and rnd() < .4 then S.fused.eid = S.pt; return "eid" end
	local pool = {}; for _, f in ipairs(K.fests) do local ok = (f.sea == "any" or f.sea == (spring and "spring" or "autumn")) and f.id ~= "eid" and not (S.fused[f.id] and S.pt - S.fused[f.id] < ((f.id == "holi" or f.id == "diwali") and 2 or 4))
		if f.id == "kumbh" then ok = ok and (M.year() - 1654) % 12 == 0 end; if f.id == "weighing" then ok = ok and spring and (S.fused.weighing or -9) < S.pt - 1 end; if ok then pool[#pool + 1] = f.id; if f.id == "holi" or f.id == "diwali" then for _ = 1, 5 do pool[#pool + 1] = f.id end end end end
	if #pool == 0 or rnd() < .25 then return nil end; local id = pool[rnd(#pool)]; S.fused[id] = S.pt; return id
end
-- conquering a land brings its famous women to court
M.SPOILS = { deccan = { "taramati", "premamati", "salima_d" }, ahom = { "ramani", "sukapha", "jaymoti" }, arakan = { "sawpai", "sandathu", "thazin" }, persia = { "shirin", "setareh", "nasrin" }, maratha = { "jamuna", "ahilya" }, firangi = { "juliana", "cornelia", "lucia" } }
function M.spoils(x) local t = {}; for _, id in ipairs(M.SPOILS[x] or {}) do if M.available(id) then local w = M.meet(id, true); w.love = clamp(w.love + 10); t[#t + 1] = id end end; return t end
function M.march_cost() return floor(S.men * .3 + .5) end    -- in the field the jagirs don't stretch: pay, forage and the baggage train
-- a good fighter is hurt less often: in the hunt, in battle, at the head of a storm
function M.fmult() return ({ 1.3, 1, .8, .6 })[M.rung("fgt")] end
function M.arrow() return floor(max(1, ((S.bt.lead == "elephant" and 11 or 3) - M.safe() * (S.bt.lead == "elephant" and 1.5 or .4)) * M.fmult() + .5)) end
function M.fight(tac)
	local b = S.bt; local p = b.plan[b.round]; local k, how = 1, "draw"
	if idx(M.TAC, tac).beats == p then k, how = 1.75, "win" elseif idx(M.TAC, p).beats == tac then k, how = .55, "lose" end
	local ele = b.lead == "elephant" and 1.14 or 1
	local y, f = b.you, b.str
	b.str = max(0, f - y * .23 * k * ele * (.9 + rnd() * .2)); b.you = max(0, y - f * .23 / k * (.9 + rnd() * .2))
	local arrow = rnd(100) <= M.arrow()
	local N = { guns = "guns", line = "line", charge = "charge" }
	local T = { win = { guns = "Your guns open at two hundred paces. Their line's there, and then it isn't.", line = "They come on beautifully. Your line waits, and waits, and then it doesn't.", charge = "You're in among the guns before they can drop the muzzles." }, lose = { guns = "They ride straight through your guns. Somebody's spiking them while you watch.", line = "Their guns find your line and walk along it, like a man counting.", charge = "You hit the stakes. The horses are screaming. It's the worst sound there is." }, draw = { guns = "Guns against guns. The sun goes out.", line = "Two lines, at eighty paces, loading as fast as they can, for an hour.", charge = "Two charges meet. Nobody afterwards can say what happened." } }
	b.log[b.round] = { how = how, t = T[how][tac], foe = p, me = tac }
	if arrow then b.arrow = true; b.over = "lost"
	elseif b.str <= b.full * .42 and b.str < b.you then b.over = "won" elseif b.you <= b.yfull * .42 and b.you < b.str then b.over = "lost"
	elseif b.round == 3 then b.over = (b.you / b.yfull + b.you / (b.you + b.str)) >= (b.str / b.full + b.str / (b.you + b.str)) and "won" or "lost" end
	b.round = b.round + 1
	if b.over then
		S.stats.battles = S.stats.battles + 1; local keep = b.you / b.yfull; S.men = S.men * (b.over == "won" and max(.7, keep + .12) or max(.35, keep * .75)); if b.over == "won" then S.stats.won = S.stats.won + 1; S.fame = clamp(S.fame + 6); S.tr.mar = min(100, S.tr.mar + 1) end
	end
	return b.log[b.round - 1]
end
-- what the battle decides; returns a code the shell knows how to show
function M.after_battle()
	local b = S.bt; S.bt = nil; local won = b.over == "won"; if won and S.phase == 3 and b.kind ~= "campx" then M.booty(b) end
	if b.kind == "shuja" then if won then S.fate = S.fate or {}; S.fate.shuja = "fled"; S.pstr.shuja = 0; S.men = S.men + 5; return "shuja_won" else S.war.losses = S.war.losses + 1; return S.war.losses >= 2 and "ruin" or "war_lost" end
	elseif b.kind == "prince" then
		if won then S.fate = S.fate or {}; S.fate[b.arg] = "caught"; S.pstr[b.arg] = 0; S.men = S.men + 4; if S.war.holder == b.arg then S.war.holder = "you" end; return "prince_won"
		else S.war.losses = S.war.losses + 1; S.pstr[b.arg] = max(16, S.pstr[b.arg] * .8); if S.war.losses >= 2 then return b.arrow and "bier" or "ruin" end; S.pos = max(1, S.pos - 1); return "war_lost" end
	elseif b.kind == "hold" then return won and "nawab" or "ruin"
	elseif b.kind == "coup" then if won then S.dtemp = -12; S.iqb = S.iqb + 6; for _, f in ipairs(b.arg) do S.fpow = S.fpow or {}; S.fpow[f] = (S.fpow[f] or 1) * .6; S.f[f] = 40; for i = #S.ledger, 1, -1 do if S.ledger[i].f == f then table.remove(S.ledger, i) end end end; return "coup_won" else return (S.fallen or b.arrow) and "bier" or "toppled" end
	elseif b.kind == "revolt" then local p = idx(S.prov, b.arg); if won then p.order = 58; p.rebel = nil; S.iqb = S.iqb + 2; return "revolt_won" else p.lost = true; p.rebel = nil; S.iqb = max(0, S.iqb - 5); S.dtemp = S.dtemp + 8; return "revolt_lost" end
	elseif b.kind == "campx" then local c = S.camp; if not c then return "x_won" end
		if won then c.won = "storm"; c.st = "settle"; if c.lead then M.tick("fgt", true, 1.5); S.iqb = S.iqb + 2 end; table.insert(S.queue, 1, { k = "campsettle" }); return "storm_won" end
		S.men = max(1, floor(S.men * .88)); c.prog = max(0, c.prog - 25); c.breach = c.prog >= 100; c.storms = (c.storms or 0) + 1; S.iqb = max(0, S.iqb - 2)
		if c.lead then M.tick("fgt", false); if rnd() < .15 * M.fmult() then S.hp = clamp((S.hp or 78) - 10); S.hurt = 1 end end; M.camp_run(); return "storm_lost"
	elseif b.kind == "x" then if won then for _, i in ipairs(IT.list) do if i.src == "conquest:" .. b.arg then M.give_item(i.id) end end; S.xdone[b.arg] = true; S.x[b.arg] = 50; S.iqb = S.iqb + 9; table.insert(S.queue, { k = "spoils", x = b.arg }); local n = D.NEWP[b.arg]; S.prov[#S.prov + 1] = { id = n.id, jama = n.jama, pros = 45, order = 48 }; return "x_won" else S.iqb = max(0, S.iqb - 5); S.dtemp = S.dtemp + 6; return "x_lost" end
	elseif b.kind == "invade" then if won then S.x[b.arg] = 48; S.iqb = S.iqb + 4; return "revolt_won" else M.lose_border(b.arg); return "x_lost" end
	elseif b.kind == "retake" then local p = idx(S.prov, b.arg); if won then p.lost = nil; p.order = 50; S.iqb = S.iqb + 4; return "revolt_won" else return "x_lost" end end
end
local BORDER = { ahom = "bengal", arakan = "bengal", persia = "kabul", deccan = "deccan", maratha = "gujarat", firangi = "gujarat" }
M.BORDER = BORDER
function M.lose_border(x) if x == "persia" and S.kand then for i = #S.prov, 1, -1 do if S.prov[i].id == "kandahar" then table.remove(S.prov, i) end end; S.kand = nil; S.x.persia = 45; S.iqb = max(0, S.iqb - 6); S.dtemp = S.dtemp + 5; M.say("The Shah has Kandahar again.") return end
	local p = idx(S.prov, BORDER[x]); if p and not p.lost then p.lost = true end; S.x[x] = 45; S.iqb = max(0, S.iqb - 6); S.dtemp = S.dtemp + 7 end
function M.buy_border(x) S.khaz = S.khaz - 45; S.x[x] = 46; S.iqb = max(0, S.iqb - 3) end
function M.back_to_bengal() S.holder = S.war and S.war.holder ~= "you" and S.war.holder or M.foes()[1] or "aurangzeb"; S.fallen = true; S.phase = 2; S.pt = 0; S.moves = 4; S.men = max(4, S.men); S.khaz = max(12, min(S.khaz, 40)); S.drill = floor(S.drill / 2); S.second = S.mon + 24; S.pstr[S.holder] = 58; if S.fate then S.fate[S.holder] = nil end; for _, q in ipairs(D.PRINCES) do if q.id ~= S.holder then S.pstr[q.id] = 0 end end; S.side = nil; S.ally = nil; M.deal() end

------------------------------------------------------------------ the crown
function M.crown(rite, regnal)
	S.phase = 3; S.pt = 0; S.moves = 4; S.mon = S.mon + (6 - S.mon % 6); S.regnal = regnal; S.side = "self"; S.ally = nil
	S.khaz = S.khaz + 140; S.iqb = 22 + floor(S.fame / 10); S.purse = S.purse + 300; S.men = S.men + 14; S.ppl = clamp(S.ppl, 40, 70); S.throne = 4; S.rate = 33; S.crown = 48; S.rain = "fair"; roll_forecast()
	S.prov = {}; for _, p in ipairs(D.P) do S.prov[#S.prov + 1] = { id = p.id, jama = p.jama, pros = 46 + rnd(0, 8), order = 48 + rnd(0, 8) + ((p.id == "bengal" or p.id == "bihar") and 14 or 0) } end
	local fx = ({ mughal = { ira = 8, tur = 8, ula = 8, pan = -8, dh = -18 }, hindu = { raj = 10, pan = 14, pur = 8, ula = -10, tur = -5, dh = 18 }, both = { raj = 3, pan = 3, ira = 3, ula = 3, iqb = 4 } })[rite]; M.apply(fx); S.rite = rite
	for i, d in ipairs(S.ledger) do d.due = 2 + i % 5 end
	for _, f in ipairs(D.F) do if not S.backed[f.id] then S.f[f.id] = clamp(S.f[f.id] - 2) end end
	S.jobs = {}; M.deal(); for _, id in ipairs({ "jahanara" }) do if not S.w[id] then M.meet(id) end end
	S.jhar = 0; M.court_init(); M.say("Coins are struck in your name."); for _, i in ipairs(IT.list) do if i.src == "crown" then M.give_item(i.id) end end
end
function M.pname(id) local p = idx(D.P, id); if p then return p.name, p end; for _, n in pairs(D.NEWP) do if n.id == id then return n.name, n end end end
function M.jharokha() S.moves = S.moves - 1; S.jhar = 0; S.ppl = clamp(S.ppl + 4); S.dtemp = S.dtemp - 2; S.jhd = S.pt end

------------------------------------------------------------------ the end of a season
local function due_arcs(ph)
	for _, a in ipairs(K.arcs) do
		local n = (S.arc[a.id] or 0) + 1; local b = a.beats[n]
		while b and type(b.ph) == "number" and type(ph) == "number" and b.ph < ph do n = n + 1; b = a.beats[n]; S.arc[a.id] = n - 1 end
		if b and b.ph == ph and S.pt >= b.at then
			local ok = true
			if a.need == "aur_alive" then ok = not (S.fate and S.fate.aurangzeb == "killed") and not S.flags.aur_dead elseif a.need then local id = a.need:match("^has_(.+)"); ok = S.w[id] and S.w[id].st ~= nil end
			if a.id == "rosh" or a.id == "jah" then ok = not (S.w[a.w] and S.w[a.w].gone) end
			if ok then S.arc[a.id] = n; table.insert(S.queue, { k = "arc", a = a.id, n = n }); return end
		end
	end
end
-- Holi in spring and Diwali in autumn, every year, before the throne (Bengal's autumn alternates Kali Puja and Durga Puja)
local function pre_fest()
	local m, y = S.mon % 12, M.year(); local sea = (m >= 1 and m <= 3) and "spring" or (m >= 8 and m <= 10) and "autumn" or nil; if not sea then return end
	S.fyr = S.fyr or {}; if S.fyr[sea] == y or rnd() > .85 then return end
	local c = {}; for _, e in ipairs(K.events) do if e.fest == sea and e.ph[1] == S.phase then c[#c + 1] = e.id end end
	if #c == 0 then return end; S.fyr[sea] = y; table.insert(S.queue, { k = "event", id = c[(y % #c) + 1] })
end
local function event(p)
	if rnd() > p then return end
	local pool, good, n = {}, nil, S.phase
	for _, e in ipairs(K.events) do local on = false; for _, q in ipairs(e.ph) do if q == n then on = true end end
		if on and not e.fest and not e.deck and not (S.evcd[e.id] and S.turn - S.evcd[e.id] < 24) and not (e.id == "jahanfather" and (S.pt > 12)) and not (e.id == "drought3" and S.rain ~= "thin") then
			local ok = need_ok(e.need)
			if ok then pool[#pool + 1] = e.id end end end
	if #pool > 0 then local id = pool[rnd(#pool)]; S.evcd[id] = S.turn; if id == "c_nine" then S.flags.nine = 1 end; table.insert(S.queue, { k = "event", id = id }) end
end
local function chance_meet(p) if rnd() < p then local t = M.pool(); if #t > 0 then M.meet(t[rnd(#t)]) end end end
function M.end_season()
	local L = {}; local function say(t) L[#L + 1] = t end
	S.turn = S.turn + 1; S.pt = S.pt + 1; local inc, cost = M.household()
	S.purse = S.purse + inc - cost
	if S.phase == 1 then
		M.traits_turn(); S.mon = S.mon + 3; say("You're paid " .. inc .. " mohurs, and you've " .. floor(S.purse) .. "."); if S.trust < 15 then say("The Babu's stopped asking for you by name.") elseif S.trust > 70 then S.fame = clamp(S.fame + 1); say("'Ask the boy,' says the Babu, about everything.") end
		due_arcs(1); pre_fest(); if #S.queue == 0 then event(.55) end; chance_meet(S.pt == 1 and 1 or .28)
		if S.pt >= (cal() == 1647 and 20 or cal() == 1650 and 13 or 10) then table.insert(S.queue, { k = "go_bengal", forced = true }) elseif S.fame >= 45 and not S.flags.offered then S.flags.offered = 1; table.insert(S.queue, { k = "offer" }) end
	elseif S.phase == 2 then
		M.traits_turn(); S.mon = S.mon + 3; local i, c = M.bengal_income(); S.khaz = S.khaz + i - c; S.ppl = clamp(S.ppl + (S.rate == 25 and 2 or S.rate == 33 and 0 or -4) + (50 - S.ppl) * .04)
		say(string.format("Bengal pays in %d lakh. Your men cost %d. The war chest holds %d.", floor(i), floor(c), floor(S.khaz)))
		if S.khaz < 0 then S.khaz = 0; S.men = S.men * .85; say("There's no pay for the army. Some of it's gone home.") end
		if not S.fallen then
			if S.men > 9 then S.p.shuja = clamp(S.p.shuja - 2.5); if S.p.shuja < 40 then say("'What does a Diwan want with so many soldiers?' the Prince asks, pleasantly.") end end
			if S.p.shuja < 14 then S.p.shuja = 42; S.men = S.men * .55; table.insert(S.queue, { k = "shuja_takes" }) end
		end
		for _, x in ipairs({ "ahom", "arakan" }) do if S.x[x] < 22 and rnd() < .3 * chaos() then S.ppl = clamp(S.ppl - 6); S.khaz = max(0, S.khaz - 5); say(idx(D.X, x).name .. " has raided the border.") end end
		due_arcs(2); pre_fest(); if #S.queue == 0 then event(.5) end; chance_meet(S.pt == 1 and 1 or .34)
		if S.fallen then if S.mon >= S.second then table.insert(S.queue, { k = "second" }) end elseif S.mon >= (1657 - cal()) * 12 + 8 then table.insert(S.queue, { k = "illness" }) elseif S.mon >= (1657 - cal()) * 12 + 2 and not S.flags.warned then S.flags.warned = 1; say("A merchant from Agra says that the Emperor's tired. He says it very quietly. Be ready by autumn.") end
	elseif S.phase == 3 then M.harvest(L) end
	for _, id in ipairs(M.harem()) do local w = S.w[id]; w.hap = clamp(w.hap - (S.phase == 3 and 4 or 2) + (S.works.done.garden and 3 or 0) + (S.first == id and 2 or 0) + (S.purse < 0 and -8 or 0)); w.love = clamp(w.love - (w.love > 70 and .5 or .2))
		if w.hap < 16 and not w.asked and not w.dm then w.asked = true; table.insert(S.queue, { k = "leave", id = id }) elseif w.hap > 40 then w.asked = nil end end
	if S.phase ~= 3 then raise(.5) end; M.family(); M.ageing(); M.image_turn()
	-- word gets round: as you grow, the women who admire it think better of you
	local best, up; for id, w in pairs(S.w) do if not w.gone then local i = M.impress(id); local was = w.imp or i; w.imp = i; if i > was then local g = (i - was) * .5; w.love = clamp(w.love + g); w.grew = (w.grew or 0) + g; if w.grew >= 2 and (not up or w.grew > up) then best, up = id, w.grew end end end end
	if best then local a = M.admires(best); say(W.by[best].short .. "'s been hearing about you. She's always admired " .. (a == "Fame" and "a name that people know" or a:lower()) .. ". Her heart +" .. floor(up) .. "."); S.w[best].grew = 0 end
	S.moves = M.moves_max(); if S.flaw == "wine" and rnd() < .14 then S.moves = S.moves - 1; say("You lose a morning, and you're not sure which one. One move fewer.") end
	if S.phase ~= "war" then M.deal() end
	return L
end
function M.harvest(L)
	local function say(t) L[#L + 1] = t end
	M.court_init(); S.mon = S.mon + 6; S.rain = S.nrain; roll_forecast(); if S.rain == "failed" then table.insert(S.queue, 1, { k = "famine" }) end; local b = M.budget(); S.khaz = S.khaz + b.net - b.skim; S.arrears = max(0, ((S.arrears or 0) - b.arrin + b.short) * .92)
	say(M.RAIN[S.rain][3] .. string.format(" The Khazana takes in %d lakh and spends %d.", floor(b.inn), floor(b.out)))
	if S.khaz < 0 then say("The Khazana's empty. Soldiers are selling their saddles."); S.men = S.men * .93 end
	if S.purse < 0 then say("Your own purse is empty. The harem's cooks have been very inventive with lentils.") end
	-- land
	local bad = S.rain == "failed" and 8 or S.rain == "thin" and 2.5 or S.rain == "good" and -1.5 or 0
	for _, p in ipairs(S.prov) do if not p.lost then p.pros = clamp(p.pros + 1 + S.ref.fields * .35 - (S.rate - 33) * .22 - bad * (S.works.done.observatory and .5 or 1) + (p.order < 35 and -2 or 0), 5, 100)
		local tgt = 30 + S.ppl * .42 + min(18, S.men * .22) + (S.iqb > 60 and 6 or 0) + ((p.id == "deccan" or p.id == "kabul" or p.id == "golconda") and -10 or p.id == "konkan" and -14 or (p.id == "assam" or p.id == "arakan" or p.id == "kandahar") and -6 or 0) + (p.hyb and 6 or 0) + (p.conq and M.rung("mc") * 3 or 0); p.order = clamp(p.order + (tgt - p.order) * .18 + rnd(-4, 4) * chaos())
		if p.order < 27 and not p.rebel then p.rebel = true; table.insert(S.queue, { k = "revolt", id = p.id }) end end end
	for _, c in ipairs(S.kids) do if c.suba then local p = idx(S.prov, c.post); if p and not p.lost then p.order = clamp(p.order + (c.sk - 35) / 30 + (c.disc or 0) / 80) end; c.sk = min(100, c.sk + .6) end end
	-- people and powers
	local t = 47 - (S.rate - 33) * 1.5 + S.ref.fields * 2 + (S.dec.merit and 4 or 0) + (S.dec.toll and 4 or 0) + (S.dec.jizya and -26 or 0) + (S.works.done.temple and 4 or 0) - bad * 1.4; S.ppl = clamp(S.ppl + (t - S.ppl) * .2)
	if not S.camp then S.jhar = S.jhar + 1 end; if S.jhar >= 3 then S.ppl = clamp(S.ppl - 3); S.dtemp = S.dtemp + 3; say("You haven't stood at the window for a long time. In the bazaar they say that you're dead, and that the one on the throne's a cousin.") end
	for _, f in ipairs(D.F) do local m = S.f[f.id]; local base = 41 + (S.works.done.palace and 6 or 0); local dh = S.dh
		if f.id == "raj" or f.id == "pan" then base = base + dh * .22 elseif f.id == "ula" or f.id == "tur" then base = base - dh * .22 end
		if f.id == "pan" and S.works.done.temple then base = base + 10 elseif f.id == "ula" and S.works.done.mosque then base = base + 12 elseif f.id == "mer" then base = base + S.ref.loom * 2 + S.ref.sea * 2 elseif f.id == "pur" then base = base - (S.rate - 33) end
		S.f[f.id] = clamp(m + (base - m) * .1) end
	local n = 0; for _, d in ipairs(S.ledger) do if S.pt >= d.due then S.f[d.f] = clamp(S.f[d.f] - 5); n = n + 1 end end; if n > 0 then say(n == 1 and "Somebody you owe is still waiting." or n .. " people you owe are still waiting.") end
	-- the house whose daughters you favour grows strong at court; a house whose daughter's neglected feels it
	local hp, tot, _, top = M.mahals(); if tot >= 6 and top and hp[top] / tot >= .3 then S.f[top] = clamp(S.f[top] + 1.5); if RIVAL[top] then S.f[RIVAL[top]] = clamp(S.f[RIVAL[top]] - .5) end end
	if tot >= 6 then local _, _, _, _, _, cnt = M.mahals(); for _, f in ipairs(D.F) do if cnt[f.id] > 0 and hp[f.id] / tot < .1 then S.f[f.id] = clamp(S.f[f.id] - .5) end end end
	if b.kept < .85 then S.f.tur = clamp(S.f.tur - 2); S.f.raj = clamp(S.f.raj - 1); say(string.format("The jagirs pay only %d%% of what the mansabdars are owed. Their horsemen are drifting home.", floor(b.kept * 100))) end
	S.courtcost = min(70, S.courtcost + 1.0 * M.saman_k()); if S.works.done.university and S.tr.lrn < 85 then S.tr.lrn = min(85, S.tr.lrn + 1) end; S.crown = clamp(S.crown - .5, 10, 90)
	-- the court at work: each man pulls his own way, the poet adds to your name, the physician to your health
	for _, id in pairs(S.court) do for k, v in pairs(CT.by[id].fx or {}) do if S.f[k] then S.f[k] = clamp(S.f[k] + v) elseif k == "dh" then S.dh = clamp(S.dh + v, -100, 100) elseif k == "hap" then for _, w in ipairs(M.harem()) do S.w[w].hap = clamp(S.w[w].hap + v) end end end end
	if S.court.kavi then S.iqb = S.iqb + M.osk("kavi") / 70 end; if M.nine() then S.iqb = S.iqb + 1; S.dtemp = S.dtemp - 1 end
	local hpt = 82 - max(0, M.age() - 40) * 1.1 + (M.osk("hakim") - 50) / 5; S.hp = clamp((S.hp or 78) + (hpt - (S.hp or 78)) * .15); if (S.hurt or 0) > 0 then S.hurt = S.hurt - 1 end
	-- petitions nobody heard: the people and the houses notice. In a haze, the first lady hears the Khas for you
	local un = #(S.jobs or {}); local hz = (S.opium or 0) >= 60 or (S.wine or 0) >= 70
	if S.khas and hz and S.first and S.w[S.first] then local m = M.khas_m(); M.choose(m, 1); S.used.khas = S.used.khas or {}; S.used.khas[S.khas] = true; S.khas = nil; S.w[S.first].love = clamp(S.w[S.first].love + 2); say(W.by[S.first].short .. " heard the Diwan-i Khas in your place, and decided it as she thought best.") end
	if un > 0 then S.ppl = clamp(S.ppl - 3 * un); S.iqb = S.iqb - un; S.unheard = (S.unheard or 0) + un * 2 end
	if S.khas then local m = idx(KH.khas, S.khas); if m and m.fac then S.f[m.fac] = clamp(S.f[m.fac] - 5) end; S.unheard = (S.unheard or 0) + 3; S.used.khas = S.used.khas or {}; S.used.khas[S.khas] = true; S.khas = nil; un = un + 1 end
	if un > 0 then say(un == 1 and "A petitioner went home unheard, and said so." or un .. " petitioners went home unheard, and said so.") end
	S.unheard = (S.unheard or 0) * .6; S.idle = (S.idle or 0) * .7
	-- the pleasures: a habit fades if you leave it alone; a strong one makes you ill and short with everyone
	for _, v in ipairs({ "wine", "opium" }) do local d = S[v] or 0
		if d > 0 and S["v" .. v] ~= S.pt then if d >= 40 then S.hp = clamp((S.hp or 78) - 2); S.iqb = S.iqb - 1; say(v == "wine" and "You went without wine this harvest, and were short with everyone." or "You went without opium this harvest. Your hands shook in the Diwan-i Khas.") end; S[v] = max(0, d - (v == "opium" and 3 or 5)) end
		if d >= 60 then S.hp = clamp((S.hp or 78) - 2) end end
	-- the tutors, and the children's own natures
	local T = {}; for s = 1, 2 do local t = M.tutor(s); if t then T[#T + 1] = t end end
	local tsk, tst, tpr = 0, 0, 0; for _, t in ipairs(T) do tsk = tsk + t.sk / 2; tst = tst + t.str; tpr = tpr + t.pri end
	for _, c in ipairs(S.kids) do local a = M.kid_age(c)
		if a >= 5 and a <= 17 then if #T > 0 then local u = S.works.done.university and 1.5 or 1; c.sk = min(100, c.sk + tsk / 40 * u * (1 + (c.disc or 0) / 100)); c.disc = clamp((c.disc or 0) + tst * 1.5, -40, 40); c.pride = clamp((c.pride or 0) + tpr * 1.5, -40, 40); for _, t in ipairs(T) do c.les[t.les] = (c.les[t.les] or 0) + .07; if t.love then c.love = clamp(c.love + t.love) end end else c.disc = clamp((c.disc or 0) - .5, -40, 40) end end
		if a >= 16 and (c.pride or 0) >= 15 and not c.suba then c.love = clamp(c.love - .4) elseif (c.pride or 0) <= -15 then c.love = clamp(c.love + .4) end end
	-- a story that's running comes back each harvest; otherwise one may start
	if S.story then table.insert(S.queue, 1, { k = "story" }) elseif S.pt > 1 and rnd() < .15 then M.arc_start() end
	M.ab_turn(L); M.trib_turn(L); M.camp_turn(L); M.goods_turn(); M.traits_turn()
	S.dtemp = S.dtemp * .6; S.iqb = max(0, S.iqb - .4 - S.iqb * .019 + floor(S.ref.learn / 2) + M.gear_iqb())
	for _, x in ipairs(D.X) do if not S.xdone[x.id] and x.id ~= "persia" then local tgt = x.id == "maratha" and 27 or 38; S.x[x.id] = clamp(S.x[x.id] + (tgt - S.x[x.id]) * .07 + rnd(-4, 3))
		if S.x[x.id] < 24 and #S.queue < 3 and (S.lastinv or -9) < S.pt - 3 and rnd() < .28 * chaos() then S.lastinv = S.pt; table.insert(S.queue, { k = "invade", id = x.id }) end end end
	-- the great work
	for slot, w in pairs({ cur = S.works.cur, cur2 = S.works.cur2 }) do
	local was = floor(w.n / 5); w.n = w.n + (S.ref.loom >= 3 and 1.25 or 1); local d = idx(D.WORKS, w.id); if S.khaz < -40 then w.n = w.n - 1; say("The masons have put down their tools. " .. d.name .. " stands with its ribs showing."); S.iqb = max(0, S.iqb - 1) elseif w.n >= d.n then S.works.done[w.id] = S.mon; S.works[slot] = nil; S.iqb = S.iqb + d.iqb; S.stats.works = S.stats.works + 1; table.insert(S.queue, { k = "work_done", id = w.id }) elseif floor(w.n / 5) > was then table.insert(S.queue, { k = "work_stage", id = w.id, n = floor(w.n) }) end end
	-- people
	due_arcs(3); local q = #S.queue; if q == 0 or q < 2 and rnd() < .4 then event(.6) end
	if S.pt == 1 then M.meet("roshanara") elseif S.pt == 3 then M.meet("gauharara") end
	if not S.chakra and S.xdone.ahom and S.xdone.arakan and S.xdone.deccan and S.xdone.maratha then S.chakra = "due"; table.insert(S.queue, 1, { k = "chakra" }) end
	local j = ({ [10] = 5, [20] = 10, [40] = 20, [50] = 25, [60] = 30 })[S.pt]; if j then table.insert(S.queue, { k = "jubilee", n = j }) elseif #S.queue < 4 then local f = M.festival(); if f then table.insert(S.queue, { k = "fest", id = f }) end end
	-- the great houses send brides; two famous women come of their own accord, once their portraits are in
	if S.pt >= 2 and (S.lastoffer or -9) <= S.pt - 5 and #S.queue < 3 and rnd() < .4 then local t = {}; for _, d in ipairs(W.list) do if d.rank == "P" and d.region == "H" and M.can_wed(d.id) and M.available(d.id) and d.id ~= "charumati" then t[#t + 1] = d.id end end; if #t > 0 then S.lastoffer = S.pt; table.insert(S.queue, { k = "bride", id = t[rnd(#t)] }) end end
	if S.pt >= 4 and not S.flags.junk and PIC.zhu_mei and not S.w.zhu_mei and #S.queue < 3 and rnd() < .35 then S.flags.junk = 1; table.insert(S.queue, { k = "special", e = "junk", w = "zhu_mei" }) end
	if S.pt >= 3 and not S.flags.rup and PIC.charumati and not S.w.charumati and #S.queue < 3 and rnd() < .3 then S.flags.rup = 1; table.insert(S.queue, { k = "special", e = "rupnagar", w = "charumati" }) end
	for _, id in ipairs({ "nadira", "ranadil", "udaipuri", "piari", "nawabbai" }) do if S.pt >= 3 and M.available(id) and rnd() < .3 and #S.queue < 4 then M.meet(id) break end end
	chance_meet(.35)
	raise(1); M.ageing()
	-- a move against you
	if S.cwarn and S.cwarn == S.pt - 1 then S.cwarn = nil; if rnd(100) <= M.coup_chance() * 1.5 + 10 then table.insert(S.queue, { k = "coup" }) else say("Whatever was being planned at night has been put away again.") end
	elseif S.pt > 2 and rnd(100) <= M.coup_chance() then local c = M.holder("khufia"); if c and rnd() < c.sk / 100 * (.4 + c.hon * .6) then S.cwarn = S.pt; local a = M.coup(); local nm = {}; for _, id in ipairs(a) do nm[#nm + 1] = idx(D.F, id).short end; say(c.name .. " comes to you at night: the " .. table.concat(nm, " and the ") .. " are meeting in secret. If nothing changes, they'll move against you next harvest.") else table.insert(S.queue, { k = "coup" }) end
	elseif M.danger() >= 45 and not S.flags.dwarn then S.flags.dwarn = 1; say("Zorawar Khan's started tasting your food himself. The Danger's high. Look at why, and soon.") end
	if M.danger() < 35 then S.flags.dwarn = nil end
	local age = M.age(); if age >= 52 and not S.flags.adoptq and not M.has_future() then S.flags.adoptq = 1; table.insert(S.queue, { k = "adopt" }) end
	if age >= 58 and not S.flags.tired then S.flags.tired = 1; table.insert(S.queue, { k = "tired" }) end
	M.new_noise()
	if age >= 90 or (age >= 60 and rnd() * 100 < (2 + (age - 60) * 1.5) / 2 * M.hak_k() * (1.3 - (S.hp or 78) / 250)) then table.insert(S.queue, { k = "dying" }) end
end
function M.coup()
	local a, st = {}, 12; for _, f in ipairs(D.F) do if S.f[f.id] < 38 then a[#a + 1] = f.id; st = st + (f.men + (f.sway or 0) * 5) * 1.5 * (S.fpow and S.fpow[f.id] or 1) end end
	if #a == 0 then local lo; for _, f in ipairs(D.F) do if not lo or S.f[f.id] < S.f[lo.id] then lo = f end end; a[1] = lo.id; st = st + lo.men * 1.4 end
	st = st + M.danger() * .28; return a, st
end
function M.xstr(id) return idx(D.X, id).str * (1 + (S.mon - 144) / 900) end

------------------------------------------------------------------ how it ends
function M.succession()
	local h = M.heirs(); local iq = S.iqb
	if #h == 0 then return "nobody" end
	table.sort(h, function(a, b) return M.claim(S.kids[a]) > M.claim(S.kids[b]) end)
	local top = S.kids[h[1]]; local heir = S.heir and S.kids[S.heir]; local ch = M.character(top)
	local bad, good, sons = 0, 0, 0; for _, i in ipairs(h) do local c = S.kids[i]; sons = sons + 1; bad = bad + (c.les.trea or 0) * 1.5 + (c.les.crue or 0) * 1.4; good = good + ((c.les.merc or 0) + (c.les.just or 0)) * .8 + c.love / 30 end
	bad = bad / sons + (sons - 1) * .7; good = good / sons
	local third; for _, i in ipairs(h) do local c = S.kids[i]; local k = M.character(c); if (k == "trea" or k == "crue") and c.love < 45 then third = third or c end end
	if third and bad > good then return "prisoner", third end
	if sons >= 2 and bad >= good * .68 then if sons >= 3 and iq < 70 then return "divided", top end; return "war", top, S.kids[h[2]] end
	if heir and heir == top then return "peace", heir end
	if heir and heir ~= top and sons >= 2 then return (good > bad + 2.5) and "peace" or "war", (good > bad + 2.5) and heir or top, heir end
	return sons >= 2 and good < bad + 2 and "war" or "peace", top, S.kids[h[2] or 1]
end
function M.over(k, a, b) S.over = k; S.overwho = a and a.name; S.overwho2 = b and b.name; S.overch = a and M.character(a) end
function M.legacy() return { n = (S.legacy or 0) + 1, name = S.name, how = S.over } end
------------------------------------------------------------------ the wardrobe: two outfits, court and field, of seven slots, and the signet ring
M.IT, M.AB, M.CP = IT, AB, CP
M.SLOTS = { { "dress", "Dress", "loom" }, { "head", "Headgear", "crown" }, { "armour", "Armour", "shield" }, { "main", "First weapon", "sword" }, { "side", "Second weapon", "spear" }, { "j1", "Jewel", "gem" }, { "j2", "Jewel", "gem" } }
local function slot_of(s) return (s == "j1" or s == "j2") and "jewel" or s end
M.slot_of = slot_of
M.GEAR_CAP, M.SAFE_CAP = 15, 6
function M.in_field() return S.phase == "war" or S.bt ~= nil or S.camp ~= nil end
function M.outfit(which) S.wear = S.wear or { court = {}, field = {} }; return S.wear[which or (M.in_field() and "field" or "court")] end
function M.worn(which) local o, t = M.outfit(which), {}; for _, sl in ipairs(M.SLOTS) do local i = o[sl[1]] and IT.by[o[sl[1]]]; if i then t[#t + 1] = i end end; return t end
-- a blade or armour's "mar" makes you a better fighter; a general's jewels and turban make you a better commander
local ARMS = { main = true, side = true, armour = true }
function M.ib(i, k) if k == "fgt" then return ARMS[i.s] and (i.b.mar or 0) or 0 elseif k == "mar" then return ARMS[i.s] and 0 or (i.b.mar or 0) end; return i.b[k] or 0 end
function M.gear_b(k, which) local v = 0; for _, i in ipairs(M.worn(which)) do v = v + M.ib(i, k) end; if k == "cha" then v = v + 1 end; return min(M.GEAR_CAP, v) end    -- the signet ring is always worn: +1 Charisma
function M.gear_safe(which) local v = 0; for _, i in ipairs(M.worn(which)) do v = v + i.safe end; return min(M.SAFE_CAP, v) end
function M.grand(which) local g = 0; for _, i in ipairs(M.worn(which or "court")) do g = g + i.g end; return g end
M.IMAGE = { { -99, "Austere", "Plain as a darvesh. The people, the ulama and the pandits love it; the Iranis think you've joined an order." }, { -2, "Plain", "Neither one thing nor the other. Nobody talks about your clothes." }, { 4, "Splendid", "The court dresses up to match you, and the Iranis are pleased." }, { 9, "Dazzling", "You blaze. The great houses are proud of you; the bazaar wonders who's paying." } }
function M.image(which) local g = M.grand(which); local r = M.IMAGE[1]; for _, im in ipairs(M.IMAGE) do if g >= im[1] then r = im end end; return r[2], r[3], g end
function M.own(id) return S.own and S.own[id] or false end
function M.give_item(id) S.own = S.own or {}; if not IT.by[id] or S.own[id] then return false end; S.own[id] = true; return true end
function M.wear_item(which, slot, id) local o = M.outfit(which); if id then local i = IT.by[id]; if not i or i.s ~= slot_of(slot) or not M.own(id) then return false end; for _, s in ipairs({ "j1", "j2" }) do if s ~= slot and o[s] == id then o[s] = nil end end end; o[slot] = id; return true end
function M.items_for(slot) local t = {}; for _, i in ipairs(IT.list) do if i.s == slot_of(slot) and M.own(i.id) then t[#t + 1] = i end end; return t end
function M.owned_n() local n = 0; for _ in pairs(S.own or {}) do n = n + 1 end; return n end
-- the toshakhana's dealers: six pieces a turn, from what you haven't got
function M.shop() local t = {}; for _, i in ipairs(IT.list) do if i.src == "shop" and not M.own(i.id) then t[#t + 1] = i end end
	local seed, out, pick = (S.turn * 7919 + 13) % 2147483647, {}, {}; for _ = 1, min(4, #t) do seed = (seed * 48271) % 2147483647; local j = seed % #t + 1; while pick[j] do j = j % #t + 1 end; pick[j] = true; out[#out + 1] = t[j] end
	table.sort(out, function(a, b) return a.p < b.p end); return out end
function M.buy_item(id) local i = IT.by[id]; S.purse = S.purse - i.p; M.give_item(id); return i end
function M.boost_text(i) local t = {}; for _, k in ipairs({ "fgt", "mar", "loo", "cha", "sub", "lrn" }) do local v = M.ib(i, k); if v and v ~= 0 then t[#t + 1] = (v > 0 and "+" or "") .. v .. " " .. D.TN[k] end end; if i.safe > 0 then t[#t + 1] = "arrows less likely" .. string.rep("+", i.safe - 1) end; if i.iqb then t[#t + 1] = "Iqbal a year" end; return #t > 0 and table.concat(t, ", ") or "No boosts" end
function M.grand_word(g) return g >= 3 and "Dazzling" or g >= 2 and "Rich" or g >= 1 and "Fine" or g <= -2 and "Austere" or g <= -1 and "Plain" or "Ordinary" end
function M.gear_iqb() local v = 0; for _, i in ipairs(M.worn("court")) do v = v + (i.iqb or 0) end; return v end
-- choose the best of what you own: for court, looks and charm and a little show; for the field, the sword arm and the arrows
function M.dress_best(which) local o = M.outfit(which); local f = which == "field"
	local function score(i) local b = i.b; if f then return M.ib(i, "fgt") * 2 + M.ib(i, "mar") * 2 + i.safe * 3 + (b.loo or 0) * .2 + (b.sub or 0) * .3 end; return (b.loo or 0) + (b.cha or 0) * 1.1 + (b.sub or 0) * .5 + (b.lrn or 0) * .6 + (b.mar or 0) * .4 + i.g * .2 + (i.iqb or 0) * 6 end
	for _, sl in ipairs(M.SLOTS) do local best, bs = nil, -99; for _, i in ipairs(M.items_for(sl[1])) do if not (sl[1] == "j2" and o.j1 == i.id) then local s = score(i); if s > bs then best, bs = i, s end end end; o[sl[1]] = best and best.id or o[sl[1]] end end
-- the public image, each turn
function M.image_turn() local name = M.image("court"); local P3 = S.phase == 3
	if name == "Dazzling" then if P3 then S.iqb = S.iqb + .6 else S.fame = clamp(S.fame + .4) end; for _, f in ipairs({ "ira", "tur", "raj" }) do S.f[f] = clamp(S.f[f] + .35) end; S.ppl = clamp(S.ppl - .4 - (S.rain == "failed" and 1.5 or 0))
	elseif name == "Splendid" then if P3 then S.iqb = S.iqb + .3 else S.fame = clamp(S.fame + .2) end; S.f.ira = clamp(S.f.ira + .2)
	elseif name == "Austere" then S.ppl = clamp(S.ppl + .5); S.f.ula = clamp(S.f.ula + .3); S.f.pan = clamp(S.f.pan + .3); S.f.ira = clamp(S.f.ira - .2); if P3 then S.iqb = max(0, S.iqb - .2) end end end
-- older lives: what was bought in the armoury becomes what's in the wardrobe
-- 1.13: traits, and campaigns a month at a time. An old campaign picks up at the siege.
function M.upgrade2()
	for k in pairs(TT.LADDER) do M.tt(k) end
	local c = S.camp; if c and not c.st then c.st = "siege"; c.mo, c.sm, c.prog, c.how, c.sick, c.spent, c.order = 0, 0, min(60, (c.sc or 0) * 12), "mines", 0, 0, 0; c.hold = max(1, CP.LANDS[c.x].hold * (c.left or 1) / max(1, c.n or 1)); c.left = 0 end
end
function M.upgrade()
	if S.own then return end
	S.own = {}; S.wear = { court = {}, field = {} }; for _, id in ipairs({ "coat", "turban", "quilted", "village_blade", "borrowed_gun" }) do S.own[id] = true end
	local G = S.gear or {}; local map = { sword = { "village_blade", "damascus", "jahangir_sword", "zulfiqar" }, spear = { false, "nezah", "gold_spear", "kings_spear" }, gun = { "borrowed_gun", "banduq", "sangram", "pistols" }, armour = { "quilted", "mail", "mirror_gold", "lahore_steel" }, robe = { "coat", "muslin", "spinels", "great_mughal" } }
	for k, l in pairs(map) do for lv = 1, (G[k] or 1) do if l[lv] then S.own[l[lv]] = true end end end
	if S.phase == 3 then for _, i in ipairs(IT.list) do if i.src == "crown" then S.own[i.id] = true end end end
	for _, w in ipairs({ "court", "field" }) do local o = S.wear[w]; o.dress, o.head = "coat", "turban"; o.armour = map.armour[G.armour or 1]; o.main = map.sword[G.sword or 1]; o.side = map.gun[G.gun or 1] end
	if (G.robe or 1) >= 2 then M.dress_best("court") end
end

------------------------------------------------------------------ the courts abroad: one free action with each, once a year
function M.court_ruler(c) local y, r = M.year(), c.rulers[1][2]; for _, q in ipairs(c.rulers) do if y >= q[1] then r = q[2] end end; return r end
function M.ab_rel(id) if id == "persia" then return S.x.persia end; S.ab = S.ab or {}; if not S.ab[id] then S.ab[id] = AB.by[id].start end; return S.ab[id] end
function M.ab_add(id, v) local cap = M.ab_cap(id); if id == "persia" then S.x.persia = clamp(S.x.persia + v, 0, max(cap, v < 0 and 100 or 0)) else S.ab[id] = clamp(M.ab_rel(id) + v, 0, cap) end end
function M.ab_ready(id) S.aby = S.aby or {}; return S.phase == 3 and S.aby[id] ~= M.year() end
local function ab_done(id) S.aby = S.aby or {}; S.aby[id] = M.year(); S.abx = S.abx or {}; S.abx[id] = S.pt end
-- where each court's mood settles when you leave it alone: interests, not gifts. Persia's colder while you hold Kandahar
M.AB_BASE = { persia = 42, uzbek = 34, ottoman = 45, ava = 42, siam = 48, aceh = 48, kandy = 50, china = 40 }
function M.ab_base(id) if id == "persia" and S.kand then return 32 end; return M.AB_BASE[id] or 45 end
function M.ab_cap(id) if id == "persia" and S.kand then return 50 end; return 100 end
M.AB_GIFT = 100
function M.ab_gift(id) S.purse = S.purse - M.AB_GIFT; local ok = M.roll("cha", 46, nil, true); local g = (ok and 8 or 4) + max(0, M.rung("hon")); M.ab_add(id, g); ab_done(id); return ok, g end
function M.ab_treaty(id) local t = (S.abt or {})[id]; if type(t) == "number" then t = t > 0 and { y = M.year() } or nil; S.abt[id] = t end; return t end
function M.ab_trade_lv(id) return M.ab_treaty(id) and 1 or 0 end
function M.ab_trade_why(id) if M.ab_treaty(id) then return "Signed already" end; if M.ab_rel(id) < 50 then return "They'll talk at 50" end end
function M.ab_trade(id) S.khaz = S.khaz - 8; local ok = M.roll("cha", 50 - M.rung("hon") * 4, nil, true); S.abt = S.abt or {}; if ok then S.abt[id] = { y = M.year() }; M.ab_add(id, 3); S.f.mer = clamp(S.f.mer + 2) end; ab_done(id); return ok end
-- a treaty's worth grows with the trade: twice as much after ten years, more while they're friendly and less when they're not
function M.ab_trade_base(id) local c = AB.by[id]; return id == "china" and M.year() >= 1684 and 1.5 or c.tv end
function M.ab_trade_val(id) local t = M.ab_treaty(id); if not t then return 0 end; return M.ab_trade_base(id) * min(2, 1 + (M.year() - t.y) / 10) * (id == "persia" and clamp(M.ab_rel(id) / 50, .8, 1.2) or clamp(M.ab_rel(id) / 70, .5, 1.2)) end    -- Persia's trade went on whatever the Shahs said
function M.ab_trade_sum() local v = 0; for _, c in ipairs(AB.COURTS) do v = v + M.ab_trade_val(c.id) end; return v end
function M.ab_tradek() return 1 end
function M.ab_scholars(id) local c = AB.by[id]; local ok = M.roll("lrn", 46, nil, true); local fx = {}; for k, v in pairs(c.scholars) do if ok or k ~= "iqb" then fx[k] = ok and v or math.ceil(v / 2) end end; if fx.iqb then fx.iqb = math.max(1, fx.iqb - 1) end; local t = M.apply(fx); M.ab_add(id, ok and 3 or 1); ab_done(id); return ok, t end
function M.ab_bride_why(id) if M.ab_rel(id) < 60 then return "They'll listen at 60" end; if id == "china" and M.year() >= 1684 then return "Not from Beijing" end; if (S.abask or {})[id] and S.pt - S.abask[id] < 4 then return "Asked lately" end; if #M.ab_offers(id, true) == 0 then return "Nobody to send" end end
function M.ab_offers(id, count) local c = AB.by[id]; local hi, lo = {}, {}
	for _, w in ipairs(c.pool) do if W.by[w] and M.available(w) then if W.by[w].rank == "C" then lo[#lo + 1] = w else hi[#hi + 1] = w end end end
	if count then local t = {}; for _, w in ipairs(hi) do t[#t + 1] = w end; for _, w in ipairs(lo) do t[#t + 1] = w end; return t end
	local t = {}; if #hi > 0 then t[1] = table.remove(hi, rnd(#hi)) end; local rest = {}; for _, w in ipairs(lo) do rest[#rest + 1] = w end; if #rest == 0 then rest = hi end; if #rest > 0 then t[#t + 1] = rest[rnd(#rest)] end; return t end
function M.ab_ask(id) S.abask = S.abask or {}; S.abask[id] = S.pt; ab_done(id); return M.ab_offers(id) end
function M.ab_take(id, wid) local w = M.meet(wid, true); w.love = clamp(w.love + 14); if M.can_wed(wid) then w.promised = true end; M.ab_add(id, 3); M.say(W.by[wid].short .. " comes from " .. AB.by[id].seat .. ".") end
function M.ab_refuse(id) M.ab_add(id, -2) end
function M.ab_present(id) local t = {}; for _, i in ipairs(IT.list) do if i.src == "gift:" .. id and not M.own(i.id) then t[#t + 1] = i end end
	if #t > 0 and rnd() < .7 then local i = t[rnd(#t)]; M.give_item(i.id); M.ab_add(id, -6); return i end; local m = rnd(60, 150); S.purse = S.purse + m; M.ab_add(id, -6); return nil, m end
-- every harvest: relations drift, the warmest courts send presents, and in 1684 the Qing take the sea
function M.ab_turn(L) if S.phase ~= 3 then return end
	S.abx = S.abx or {}
	for _, c in ipairs(AB.COURTS) do local r = M.ab_rel(c.id); local b = M.ab_base(c.id)
		if not (S.abx[c.id] and S.pt - S.abx[c.id] <= 2) then local v = clamp(r + (b - r) * .03, 0, M.ab_cap(c.id)); if c.id == "persia" then S.x.persia = v else S.ab[c.id] = v end end
		if c.id == "persia" and M.ab_rel(c.id) > M.ab_cap(c.id) then S.x.persia = M.ab_cap(c.id) end
		if c.id ~= "persia" and M.ab_treaty(c.id) and M.ab_rel(c.id) < 30 then S.abt[c.id] = nil; L[#L + 1] = "The treaty with " .. c.name .. " has lapsed. Their merchants have stopped coming." end
		if M.ab_rel(c.id) >= 80 and rnd() < .08 and #S.queue < 4 then table.insert(S.queue, { k = "abgift", id = c.id }) end end
	if S.kand and M.ab_rel("persia") < 30 and not S.camp and #S.queue < 3 and (S.lastinv or -9) < S.pt - 3 and rnd() < .12 * chaos() then S.lastinv = S.pt; table.insert(S.queue, { k = "invade", id = "persia" }) end
	-- the Irani nobles at court: Persian kinswomen came to the Mughal harem this way, as Mumtaz Mahal did
	if S.f.ira >= 55 and (S.lastira or -9) <= S.pt - 6 and #S.queue < 3 and rnd() < .3 then local t = {}; for _, w in ipairs(AB.by.persia.pool) do local d = W.by[w]; if d and d.rank ~= "R" and d.rank ~= "P" and M.available(w) then t[#t + 1] = w end end
		if #t > 0 then S.lastira = S.pt; table.insert(S.queue, { k = "irani", id = t[rnd(#t)] }) end end
	if M.year() >= 1684 and not S.flags.qing then S.flags.qing = 1; S.abt = S.abt or {}; local had = M.ab_treaty("china") ~= nil; S.abt.china = nil; S.ab = S.ab or {}; S.ab.china = had and 22 or 36
		L[#L + 1] = "The Qing have taken Taiwan. The Zheng fleets are gone, and the China trade's Beijing's now." .. (had and " Beijing remembers whom you traded with." or "") end
end

------------------------------------------------------------------ the long campaigns, for the four lands of the Samrat Chakravartin
M.CAMP_X = { deccan = true, ahom = true, arakan = true, maratha = true, persia = true }
function M.camp_regents() local t = {}
	for i, c in ipairs(S.kids) do if c.boy and M.legit(c) and M.kid_age(c) >= 18 then t[#t + 1] = { k = "son", i = i, n = c.name, q = min(1, c.sk / 80) * (c.love >= 50 and 1 or .6) } end end
	local wz = M.holder("wazir"); if wz then t[#t + 1] = { k = "wazir", n = wz.name, q = wz.sk / 100 * (.5 + wz.hon * .5) } end
	if S.first and S.w[S.first] and not S.w[S.first].gone then t[#t + 1] = { k = "lady", id = S.first, n = W.by[S.first].short, q = .45 + S.w[S.first].love / 200 } end
	if #t == 0 then t[1] = { k = "council", n = "A council of ministers", q = .3 } end
	return t end
function M.camp_why(x) if S.phase ~= 3 then return "" end; if S.camp then return "Already at war" end; if x == "persia" and S.kand then return "It's yours" end; if (S.camplost or {})[x] and S.pt - S.camplost[x] < 2 then return "Not so soon" end; if S.moves < 1 then return "A move" end end
-- a campaign goes a month at a time: the march there, the siege, the settlement, the march home. st is the stage; left, the months of marching left
function M.camp_start(x, reg, with) local l = CP.LANDS[x]; S.moves = S.moves - 1
	S.camp = { x = x, st = "march", left = l.march, mo = 0, sm = 0, reg = reg, with = with or {}, sc = 0, away = 0, prog = 0, hold = 0, how = "mines", sick = 0, spent = 0, order = 0 }
	S.jobs = {}; S.khas = nil; if x == "persia" then M.ab_add("persia", -25) end; M.say("The army marches for " .. l.t .. ".") end
function M.camp_cost() return floor(S.men * .6 + .5) end    -- a whole army in the field for a harvest: forage, baggage and pay
function M.camp_q() return S.camp and S.camp.reg and S.camp.reg.q or .3 end
function M.with_you(id) if not S.camp then return true end; for _, w in ipairs(S.camp.with) do if w == id then return true end end; return false end
-- turn back: the march home is as long as the march out was, or as far as you'd got
function M.camp_back() local c = S.camp; local l = CP.LANDS[c.x]; c.left = c.st == "march" and max(1, l.march - c.left) or l.march; c.st = "home"; c.failed = true; S.iqb = max(0, S.iqb - 3); M.say("The army turns for home.") end
function M.camp_meet() local c = S.camp; if not c then return nil end; local t = {}; for _, id in ipairs(CP.LANDS[c.x].w) do if W.by[id] and M.available(id) then t[#t + 1] = id end end; if #t == 0 then return nil end; local id = t[rnd(#t)]; M.meet(id); return id end
function M.camp_event() local c = S.camp; S.campused = S.campused or {}; local pool = {}
	for i, e in ipairs(CP.events) do if (not e.land or e.land == c.x) and (not e.st or e.st == c.st) and not S.campused[i] then pool[#pool + 1] = i; if e.land then pool[#pool + 1] = i end end end
	if #pool == 0 then local any = false; for i, e in ipairs(CP.events) do if (not e.land or e.land == c.x) and (not e.st or e.st == c.st) then S.campused[i] = nil; any = true end end; if not any then return nil end; return M.camp_event() end
	local i = pool[rnd(#pool)]; S.campused[i] = true; return CP.events[i] end
local function cq(k, t) t = t or {}; t.k = k; table.insert(S.queue, t) end
-- how fast the siege works go, a month: sappers or guns, both quicker with a better general and slower behind thicker walls
M.CAMP_COST = { guns = 2.5, mines = .8, starve = .3 }
M.CAMP_HOW = { mines = "Sappers and mines", guns = "The siege guns", starve = "Close the roads and starve them" }
function M.camp_rate(how) local c = S.camp; local l = CP.LANDS[c.x]; local cm = .7 + M.lvl("mar") * .12; how = how or c.how
	if how == "guns" then return 12 * l.guns / l.walls * cm * (1 + (S.inv and S.inv.guns or 0) * .08) elseif how == "mines" then return 7 / l.walls * cm end; return 0 end
-- months pass; a decision stops the clock until it's made (carry is what's left of the harvest)
function M.camp_run(n) local c = S.camp; if not c then return end; n = n or c.carry or 0; local l = CP.LANDS[c.x]
	while n > 0 and S.camp == c do n = n - 1; c.mo = c.mo + 1
		if c.st == "march" then c.left = c.left - 1
			if rnd() < .04 * l.sick then local d = max(1, floor(S.men * .03)); S.men = max(1, S.men - d); M.say("Fever on the march: " .. d .. " thousand men left behind.") end
			if c.left > 0 and c.left % 2 == 1 then cq("campev") end
			if c.left <= 0 then c.carry = n; cq("camparrive"); return end
		elseif c.st == "siege" then c.sm = c.sm + 1; local cost = M.CAMP_COST[c.how] or 0; S.khaz = S.khaz - cost; c.spent = c.spent + cost
			c.hold = c.hold - (c.how == "starve" and 1.7 or 1); c.prog = min(100, c.prog + M.camp_rate() * (.8 + rnd() * .4))
			if rnd() < .07 * l.sick * (c.how == "starve" and 1.4 or 1) then local d = max(1, floor(S.men * .04)); S.men = max(1, S.men - d); c.sick = c.sick + d; M.say("Fever in the lines before " .. l.place .. ": " .. d .. " thousand men.") end
			if rnd() < .06 then c.hold = c.hold + 2; M.say("Grain got into " .. l.place .. " by night.") end
			if c.sm % 2 == 0 then cq("campev") end
			if c.hold <= 0 then c.carry = n; c.won = "starved"; c.st = "settle"; cq("campsettle"); return end
			if c.prog >= 100 and not c.breach then c.breach = true; c.carry = n; cq("campcouncil", { why = "breach" }); return end
			if c.breach and l.surr > 0 and rnd() < .2 then c.carry = n; c.won = "surrender"; c.st = "settle"; cq("campsettle"); return end
			if l.winter and c.sm >= l.winter and not c.wintered then c.wintered = true; c.carry = n; cq("campcouncil", { why = "winter" }); return end
			if c.sm % 3 == 0 then c.carry = n; cq("campcouncil"); return end
		elseif c.st == "home" then c.left = c.left - 1; if c.left == 2 then cq("campev") end
			if c.left <= 0 then c.carry = 0; M.camp_end(); return end
		elseif c.st == "settle" then c.carry = n + 1; c.mo = c.mo - 1; return end end
	c.carry = 0 end
function M.camp_turn(L) local c = S.camp; if not c then return end
	c.away = c.away + 1; local q = c.reg and c.reg.q or .3
	if q >= .6 then S.ppl = clamp(S.ppl + 1) elseif q < .4 then S.ppl = clamp(S.ppl - 1); for _, p in ipairs(S.prov) do if not p.lost then p.order = clamp(p.order - 1.5, 5, 100) end end end
	if c.reg and c.reg.k == "son" and S.kids[c.reg.i] then local k = S.kids[c.reg.i]; k.sk = min(100, k.sk + 1); k.love = clamp(k.love + 1) elseif c.reg and c.reg.k == "lady" and S.w[c.reg.id] then S.w[c.reg.id].love = clamp(S.w[c.reg.id].love + 2) end
	for _, id in ipairs(M.harem()) do local w = S.w[id]; if M.with_you(id) then w.love = clamp(w.love + 2); w.hap = clamp(w.hap + 4) else w.hap = clamp(w.hap - 1) end end
	L[#L + 1] = (c.reg and c.reg.n or "The council") .. " heard the petitions in Agra" .. (q >= .6 and ", and heard them well." or q < .4 and ", badly. The provinces have noticed." or ".")
	if c.st ~= "home" and rnd() < .2 then local id = M.camp_meet(); if id then L[#L + 1] = "In camp you meet " .. W.by[id].short .. "." end end
	M.camp_run(6) end
-- at the walls: some open their gates at the sight of a great enough army, and a cruel name helps
function M.camp_sight() local c = S.camp; local l = CP.LANDS[c.x]; local r = M.strength() / max(1, M.xstr(c.x) * l.walls)
	return floor(clamp(((r - 1.1) * 40 + c.sc * 4 - M.rung("mc") * 6 + min(10, S.iqb / 10)) * l.surr, 0, 70)) end
function M.camp_arrive() local c = S.camp; local l = CP.LANDS[c.x]; c.st = "siege"; c.hold = max(1, l.hold * (.8 + rnd() * .4) - c.sc * .5); c.prog = min(40, c.sc * 8)
	local p = M.camp_sight(); if rnd(100) <= p then c.won = "sight"; c.st = "settle"; cq("campsettle"); return true, p end; return false, p end
-- what the spies say is left behind the walls: right to within a month or two
function M.camp_food() local c = S.camp; local k = M.holder("khufia"); local e = k and (100 - k.sk) / 40 or 3; return max(0, floor(c.hold + (rnd() * 2 - 1) * e + .5)) end
function M.camp_method(how) S.camp.how = how end
function M.camp_bribe() local c = S.camp; local l = CP.LANDS[c.x]; S.khaz = S.khaz - 8; c.bribed = c.sm; local ok = M.roll("sub", 46 + l.walls * 8); M.tick("hon", false, .6)
	if ok then c.won = "gate"; c.st = "settle"; cq("campsettle") else c.hold = c.hold + 2 end; return ok end
function M.camp_terms_d() local c = S.camp; local l = CP.LANDS[c.x]; return floor(60 - l.surr * 22 - (c.breach and 14 or 0) - c.sm * 1.5) end
function M.camp_terms() local c = S.camp; c.offered = c.sm; local ok = M.roll("cha", M.camp_terms_d()); if ok then c.won = "terms"; c.st = "settle"; cq("campsettle") end; return ok end
function M.camp_storm(lead) local c = S.camp; local l = CP.LANDS[c.x]; local x = idx(D.X, c.x); local k = l.walls * (1.25 - .7 * c.prog / 100) * (lead and .88 or 1); c.lead = lead
	return { name = c.x == "persia" and "The Shah's garrison" or x.name, str = M.xstr(c.x) * k, kind = "campx", arg = c.x, place = l.place, man = x.man }, k end
function M.camp_winter(stay) local c = S.camp; if stay then S.men = max(1, floor(S.men * .78)); c.hold = c.hold - 2; c.sick = c.sick + 1; S.iqb = S.iqb + 1 else M.camp_back() end end
-- the settlement: how much to take, and who rules after
function M.camp_plunder(lv) local c = S.camp; local l = CP.LANDS[c.x]; local mult = ({ 1.8, 1, .4 })[lv]; c.plunder = lv
	local lk = floor(l.booty * mult + .5); local m = floor(rnd(300, 700) * mult); S.khaz = S.khaz + lk; S.purse = S.purse + m
	local got = {}; for _, i in ipairs(IT.list) do if i.src == "conquest:" .. c.x and not M.own(i.id) then M.give_item(i.id); got[#got + 1] = i.n end end
	if lv == 1 then local t = {}; for _, i in ipairs(IT.list) do if not M.own(i.id) and (i.src == "booty" or ((i.s == "main" or i.s == "side" or i.s == "armour") and i.src == "merchant")) then t[#t + 1] = i end end; if #t > 0 then local i = t[rnd(#t)]; M.give_item(i.id); got[#got + 1] = i.n end end
	local fx = ({ { iqb = -2, ula = -3, pan = -3, crue = 1 }, {}, { iqb = 3, ppl = 2, merc = 1 } })[lv]; c.order = ({ -15, -5, 8 })[lv]
	local t = M.apply(fx); S.lastbooty = { m = m, lk = lk }
	return string.format("%d mohurs for you, %d lakh for the Khazana", m, lk) .. (#got > 0 and ", and " .. table.concat(got, ", ") or "") .. "." .. (t ~= "" and "\n" .. t or "") end
function M.camp_rules() local c = S.camp; if c.x == "persia" then return { "annex" } end; if c.won == "terms" then return { "hybrid", "tributary" } end; return { "annex", "hybrid", "tributary" } end
function M.camp_rule(kind) local c = S.camp; local l = CP.LANDS[c.x]; local n = D.NEWP[c.x]; c.rule = kind
	if kind == "annex" or kind == "hybrid" then S.prov[#S.prov + 1] = { id = n.id, jama = floor(n.jama * (kind == "hybrid" and .65 or 1)), pros = kind == "hybrid" and 50 or 45, order = (kind == "hybrid" and 58 or 50) + c.order, hyb = kind == "hybrid" or nil, conq = true }
	else S.trib = S.trib or {}; S.trib[c.x] = floor(n.jama * .3 + .5) end
	if c.x == "persia" then S.kand = true; S.x.persia = min(S.x.persia, 50) else S.xdone[c.x] = true; S.x[c.x] = kind == "tributary" and 55 or 50 end
	S.iqb = S.iqb + 8; table.insert(S.queue, { k = "spoils", x = c.x })
	c.st = "home"; c.left = l.march; M.say(n.name .. (kind == "annex" and " is a province of the empire, under your governor." or kind == "hybrid" and " keeps its king, and your faujdar holds the citadel." or " keeps its king, who pays you tribute.")) end
function M.camp_end() local c = S.camp; S.camp = nil
	if c.failed then S.camplost = S.camplost or {}; S.camplost[c.x] = S.pt; S.dtemp = S.dtemp + 4; table.insert(S.queue, { k = "camphome", x = c.x, fail = true })
	else S.iqb = S.iqb + 4; table.insert(S.queue, { k = "camphome", x = c.x }) end end
-- Kandahar, handed back to the Shah for peace: he sends a kinswoman with the treaty
function M.kand_return() for i = #S.prov, 1, -1 do if S.prov[i].id == "kandahar" then table.remove(S.prov, i) end end; S.kand = nil; M.ab_add("persia", 25); S.iqb = max(0, S.iqb - 3)
	local o = M.ab_offers("persia"); if o[1] then table.insert(S.queue, { k = "kandbride", id = o[1] }) end; M.say("Kandahar's the Shah's again. The road to Isfahan is open.") end
-- a tributary king pays, until he stops
function M.trib_turn(L) for x, v in pairs(S.trib or {}) do if rnd() < .03 * (S.iqb < 40 and 2 or 1) then S.trib[x] = nil; S.xdone[x] = nil; S.x[x] = 30; L[#L + 1] = idx(D.X, x).name .. " has stopped paying its tribute. It'll take another campaign." end end end

------------------------------------------------------------------ booty, peshkash and the jewellers: how most of the wardrobe really came
function M.booty(b) local t = {}; for _, i in ipairs(IT.list) do if not M.own(i.id) and (i.src == "booty" or ((i.s == "main" or i.s == "side" or i.s == "armour") and (i.src == "merchant" or i.src:sub(1, 6) == "house:"))) then t[#t + 1] = i end end
	local big = b.kind == "x" or b.kind == "campx"; local m = big and rnd(300, 800) or rnd(40, 160); S.purse = S.purse + m; local lk = big and (CP.LANDS[b.arg] and CP.LANDS[b.arg].booty or 12) or 0; S.khaz = S.khaz + lk
	local got; if #t > 0 and rnd() < (big and .9 or .45) then got = t[rnd(#t)]; M.give_item(got.id) end
	S.lastbooty = { m = m, lk = lk, item = got and got.id }; M.say("Booty: " .. m .. " mohurs" .. (lk > 0 and (", " .. lk .. " lakh for the Khazana") or "") .. (got and (", and " .. got.n) or "") .. "."); return S.lastbooty end
function M.peshkash_items(f) local t = {}; for _, i in ipairs(IT.list) do if i.src == "house:" .. f and not M.own(i.id) then t[#t + 1] = i end end; return t end
function M.peshkash(f) local t = M.peshkash_items(f); if #t > 0 then local i = t[rnd(#t)]; M.give_item(i.id); return i end; local m = rnd(40, 120); S.purse = S.purse + m; return nil, m end
function M.jeweller_offer() local t = {}; for _, i in ipairs(IT.list) do if i.src == "merchant" and not M.own(i.id) then t[#t + 1] = i end end; local o = {}; for _ = 1, min(2, #t) do o[#o + 1] = table.remove(t, rnd(#t)) end; table.sort(o, function(a, c) return a.p < c.p end); return o end
function M.goods_turn() if S.phase ~= 3 or S.pt < 2 then return end
	for _, f in ipairs(D.F) do if S.f[f.id] >= 62 and #M.peshkash_items(f.id) > 0 and rnd() < .07 and #S.queue < 4 then table.insert(S.queue, { k = "peshkash", f = f.id }) break end end
	if rnd() < .07 and #S.queue < 4 and #M.jeweller_offer() > 0 then table.insert(S.queue, { k = "jeweller" }) end end
return M
