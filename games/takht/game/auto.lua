-- A player who isn't there: used by the balance tests and the hidden jump.
local D = require("game.data"); local K = require("game.matters"); local W = require("game.women"); local sim = require("game.sim"); local CT = require("game.court")
local M = { heart = 1 }
local rnd = math.random
function M.person() return { name = "Vikram", birth = D.BIRTH[rnd(#D.BIRTH)].id, gift = D.GIFT[rnd(#D.GIFT)].id, flaw = D.FLAW[rnd(#D.FLAW)].id, face = {} } end
local function pick(m, sk)
	local S = sim.state(); local b, bv
	for i = 1, #m do local o = m[i]; if sim.can(o.cost) and sim.meets(o.need) then
		local v = rnd() * (1 - sk) * 60 + (o.tr and sim.chance(o.tr, o.d, sim.omix(o)) or 62)
		local fx = o.gx or {}; v = v + sk * ((fx.danger or 0) * -2 + (fx.ppl or 0) + (fx.iqb or 0) * 3 + (fx.merc or 0) * 4 * M.heart - (fx.crue or 0) * 8 * M.heart - (fx.trea or 0) * 3 * M.heart + (fx.fame or 0))
		if not bv or v > bv then b, bv = i, v end end end
	return b or 1
end
local function women(sk)    -- costs no moves: an evening each with the few you like best
	local S = sim.state(); local L = {}; for id, w in pairs(S.w) do if not w.gone then L[#L + 1] = id end end
	table.sort(L, function(a, b) local x, y = S.w[a].love, S.w[b].love; if x ~= y then return x > y end; return a < b end)
	if S.phase == 3 and S.purse > 120 and rnd() < .3 then sim.search(D.MAHAL[rnd(4)].id) end
	for i = 1, math.min(#L, 3 + math.floor(sk * 3)) do local id = L[i]; local w, d = S.w[id], W.by[id]
		if not w.st then local k = sim.can_wed(id) and "rani" or "conc"; if w.love >= sim.ask_need(id, k) and S.purse >= sim.ask_cost(id, k) + 30 and #sim.harem() < 12 then sim.ask(id, k) end end
		if w.st and w.love >= 62 and rnd() < .4 then sim.night(id) end
		if not w.wish and w.love >= 40 and sim.WISH[d.wish][2](w) and rnd() < .4 then sim.grant(id) end
		if sim.evening_free(id) then local how, hv = "talk", -9; for _, o in ipairs(D.WOO) do local v = D.LIKES[d.trait][o.id] * sk + rnd() * 2 - (w.last == o.id and 1 or 0); if (not o.purse or S.purse >= o.purse + 40) and v > hv then how, hv = o.id, v end end; sim.woo(id, how) end
	end
end
-- answer everything waiting; returns false when the life has ended
function M.queue(sk)
	local S = sim.state(); local g = 0
	while #S.queue > 0 and g < 60 do g = g + 1; local q = table.remove(S.queue, 1)
		if q.k == "event" then local e = sim.idx(K.events, q.id); sim.choose(e, pick(e, sk))
		elseif q.k == "story" then local m = sim.arc_beat(); if m then sim.arc_choose(pick(m, sk)) end
		elseif q.k == "famine" then local m = sim.famine(); sim.choose(m, sim.can(m[1].cost) and sk > .3 and 1 or sim.can(m[2].cost) and 2 or 3)
		elseif q.k == "chakra" then S.chakra = true; sim.choose(K.chakra, S.khaz > 80 and 2 or S.khaz > 50 and 1 or 3)
		elseif q.k == "passed" then
		elseif q.k == "fest" then local e = sim.idx(K.fests, q.id); sim.choose(e, pick(e, sk))
		elseif q.k == "jubilee" then sim.choose(K.jubilee, pick(K.jubilee, sk))
		elseif q.k == "spoils" then sim.spoils(q.x)
		elseif q.k == "abgift" then sim.ab_present(q.id)
		elseif q.k == "peshkash" then sim.peshkash(q.f)
		elseif q.k == "jeweller" then for _, i in ipairs(sim.jeweller_offer()) do if S.purse > i.p + 200 then sim.buy_item(i.id); sim.dress_best("court"); sim.dress_best("field") break end end
		elseif q.k == "campev" then if S.camp then local e = sim.camp_event(); if e then sim.choose(e, pick(e, sk)) end end
		elseif q.k == "camparrive" or q.k == "campcouncil" or q.k == "campsettle" then M.camp(q, sk)
		elseif q.k == "camphome" then
		elseif q.k == "kandbride" then if #sim.harem() < 12 then sim.ab_take("persia", q.id) end
		elseif q.k == "irani" then if #sim.harem() < 12 and rnd() < .6 then sim.meet(q.id, true); S.w[q.id].love = S.w[q.id].love + 12 end
		elseif q.k == "arc" then local b = sim.idx(K.arcs, q.a).beats[q.n]; sim.choose(b, pick(b, sk))
		elseif q.k == "child" then S.askkid = q.i; for _, m in ipairs(K.childs) do if m.age == q.age then sim.choose(m, pick(m, sk)) end end; S.askkid = nil
		elseif q.k == "bride" then if #sim.harem() < 10 and rnd() < .7 then sim.meet(q.id, true); S.w[q.id].promised = true; S.w[q.id].love = S.w[q.id].love + 14 end
		elseif q.k == "special" then local m = K.special[q.e]; sim.choose(m, pick(m, sk))
		elseif q.k == "lost" then
		elseif q.k == "tell" or q.k == "womb" or q.k == "duty" then sim.about(q); local m = q.k == "tell" and sim.tell_matter(q) or q.k == "womb" and sim.idx(K.womb, q.e) or K.duty[S.phase == 3 and 3 or S.phase == 1 and 1 or 2]; sim.choose(m, pick(m, sk))
		elseif q.k == "grown" then if not S.heir then S.heir = q.i end; if rnd() < sk then S.kids[q.i].post = "bengal" end
		elseif q.k == "leave" then if S.purse > 60 then S.purse = S.purse - 60 end; sim.leave(q.id)
		elseif q.k == "go_bengal" then sim.to_bengal(true) S.queue = {} elseif q.k == "offer" then if rnd() < .8 then sim.to_bengal() S.queue = {} end
		elseif q.k == "revolt" then
			if S.men > 8 then sim.battle({ name = "rebels", str = 13 + rnd(8), kind = "revolt", arg = q.id }); M.fight(sk); sim.after_battle() else S.khaz = S.khaz - 25; local p = sim.idx(S.prov, q.id); p.rebel = nil; p.order = 45 end
		elseif q.k == "invade" then if sim.strength() > sim.xstr(q.id) * .5 then sim.battle({ name = "x", str = sim.xstr(q.id) * .62, kind = "invade", arg = q.id }); M.fight(sk); sim.after_battle() else sim.buy_border(q.id) end
		elseif q.k == "adopt" then sim.adopt()
		elseif q.k == "coup" then local a, st = sim.coup(); sim.battle({ name = "coup", str = st, kind = "coup", arg = a }); M.fight(sk); local r = sim.after_battle(); S.coups = (S.coups or 0) + 1; if r == "bier" or r == "toppled" then sim.over(r) return false end
		elseif q.k == "dying" then sim.over(sim.succession()) return false
		elseif q.k == "illness" or q.k == "second" then return M.war(sk) end
	end
	return not S.over
end
function M.fight(sk)
	local S = sim.state(); local b = S.bt
	while not b.over do local t = b.tell[b.round]; local c = sim.TAC[rnd(3)].id; if rnd() < .3 + sk * .7 then for _, x in ipairs(sim.TAC) do if x.beats == t then c = x.id end end end; sim.fight(c) end
end
function M.war(sk)
	local S = sim.state(); S.queue = {}; sim.start_war(); sim.choose_side("self"); local g = 0
	for _, f in ipairs(D.F) do if not S.backed[f.id] and S.f[f.id] >= 50 and f.men >= 8 then local k = ({ raj = "rank", ira = "rank", tur = "gold", pur = "land", ula = "faith", pan = "faith", mer = "gold" })[f.id]; sim.promise(f.id, k) end end
	if not S.fallen then
		if not sim.roll("cha", 78 - S.p.shuja / 2) then sim.battle({ name = "Shuja", str = S.pstr.shuja * .55, kind = "shuja" }); M.fight(sk); local r = sim.after_battle(); if r == "ruin" then sim.over("ruin") return false end else S.fate = S.fate or {}; S.fate.shuja = "fled"; S.pstr.shuja = 0 end end
	while g < 60 do g = g + 1; S.mx = math.max(S.mx or 0, sim.strength())
		local foe = S.war.holder; if foe == "you" then foe = sim.foes()[1] end
		local fs = foe and S.pstr[foe] or 0; local ready = sim.strength() > fs * (.8 + sk * .35) or S.war.m > 16
		if S.pos < 5 and (S.pos < 4 or ready) then sim.war_act("march")
		elseif S.pos >= 5 and S.war.holder ~= "you" then
			if ready then sim.battle({ name = foe, str = S.pstr[foe], kind = "prince", arg = foe }); M.fight(sk); local r = sim.after_battle(); if r == "ruin" or r == "bier" then if not S.fallen and r == "ruin" then S.ruined = true; sim.back_to_bengal(); return true end; sim.over(r) return false end
			elseif S.khaz >= 8 then sim.war_act("recruit") elseif not S.scout then sim.war_act("scout") else sim.war_act("drill") end
		elseif S.war.holder == "you" and S.pos < 6 then sim.war_act("march")
		elseif S.pos == 6 then
			local f = sim.foes()[1]
			if not f or S.pstr[f] < 20 then sim.crown("both", "Vikramaditya"); return true end
			if sim.strength() > S.pstr[f] * .85 or S.war.m > 18 then sim.battle({ name = f, str = S.pstr[f], kind = "prince", arg = f }); M.fight(sk); local r = sim.after_battle(); if r == "ruin" or r == "bier" then if not S.fallen and r == "ruin" then S.ruined = true; sim.back_to_bengal(); return true end; sim.over(r) return false end
			elseif S.khaz >= 8 then sim.war_act("recruit") else sim.war_act("scout") end
		elseif S.khaz >= 8 then sim.war_act("recruit") elseif not S.scout then sim.war_act("scout") else sim.war_act("drill") end
		sim.war_month()
	end
	sim.over("ruin") return false
end
function M.season(sk)
	local S = sim.state(); local g = 0; local tk = { "cha", "mar", "lrn", "sub", "loo" }
	if S.phase == 3 then
		S.salary = S.purse < 100 and 3 or 1; if rnd() < sk then S.rate = S.khaz > 90 and 25 or 33 end
		if #sim.building() < 2 and S.khaz > 60 + #sim.building() * 50 then for _, w in ipairs(D.WORKS) do if not S.works.done[w.id] and not sim.building_id(w.id) then if #sim.building() == 0 or sim.budget().net - sim.budget().skim > w.cost * 1.5 + 8 then sim.start_work(w.id) end break end end end
		for _, g2 in ipairs(D.GEAR) do local l = S.gear[g2.id]; if l < 4 and S.purse > g2.lv[l + 1][2] + 150 then sim.buy(g2.id) break end end
		do local best; for _, i in ipairs(sim.shop()) do if S.purse > i.p + 150 and (not best or i.p > best.p) then best = i end end; if best then sim.buy_item(best.id); sim.dress_best("court"); sim.dress_best("field") end end
		for _, c in ipairs(sim.AB.COURTS) do if sim.ab_ready(c.id) then
			if not sim.ab_bride_why(c.id) and #sim.harem() < 12 and rnd() < .5 then local t = sim.ab_ask(c.id); if #t > 0 then sim.ab_take(c.id, t[rnd(#t)]) end
			elseif not sim.ab_trade_why(c.id) and S.khaz > 40 then sim.ab_trade(c.id)
			elseif S.purse > 250 + sim.AB_GIFT then sim.ab_gift(c.id) elseif rnd() < .5 then sim.ab_scholars(c.id) end end end
		if not S.camp and S.pt > 6 and S.moves > 0 and S.khaz > 100 and sim.danger() < 30 and rnd() < .05 + sk * .25 then for x in pairs(sim.CAMP_X) do if not S.xdone[x] and not sim.camp_why(x) and sim.strength() > sim.xstr(x) * 1.1 then local r = sim.camp_regents(); table.sort(r, function(p, q) return p.q > q.q end); local h = sim.harem(); table.sort(h, function(p, q) return S.w[p].love > S.w[q].love end); sim.camp_start(x, r[1], { h[1] }); S.camps = (S.camps or 0) + 1; break end end end
		for i, t in ipairs(D.THRONE) do if i > S.throne and i ~= 4 and S.purse > t[2] + 200 then sim.buy_throne(i) break end end
	end
	if S.phase == 3 then
		if not sim.morning_done() then local KH = require("game.khas"); local o
			if rnd() < .12 * (1 - sk) then o = ({ "wine", "opium", "harem" })[rnd(3)] elseif sim.craving() and rnd() > sk then o = (S.opium or 0) >= 40 and "opium" or "wine" else local lo, lk = 999; for _, k in ipairs({ "mar", "loo", "lrn", "cha", "sub" }) do if S.tr[k] < lo then lo, lk = S.tr[k], k end end; for _, m in ipairs(KH.MORNING) do if m.k == lk then o = m.id end end end
			sim.morning(o) end
		while #S.jobs > 0 and rnd() < .6 + sk * .4 do local j = sim.job(S.jobs[1]); sim.do_job(j.id, pick(j, sk)) end
		if S.khas and rnd() < .6 + sk * .4 then local m = sim.khas_m(); sim.do_khas(pick(m, sk)) end
		if #S.kids > 0 and S.moves > 1 and rnd() < .2 + sk * .5 then local KH = require("game.khas"); for s = 1, 2 do if not sim.tutor(s) and S.moves > 1 then local t = KH.TUTORS[s == 1 and 1 or (sk > .5 and 5 or rnd(#KH.TUTORS))]; if not sim.tutor(3 - s) or sim.tutor(3 - s).id ~= t.id then sim.set_tutor(s, t.id) end end end end
	end
	if S.phase == 3 and S.court then
		for _, o in ipairs(CT.OFFICES) do if S.moves > 2 then local c = sim.holder(o.id); local bad = c and S.known[c.id] and c.hon < .55
			if (not c or bad) and rnd() < .3 + sk * .6 then local best; for _, m in ipairs(CT.MEN) do if m.off == o.id and m ~= c and not (S.known[m.id] and m.hon < .55) and (not best or m.rep > best.rep) then best = m end end; if best then sim.court_appoint(o.id, best.id) end end end end
		if S.moves > 2 and rnd() < sk * .35 then local o = CT.OFFICES[rnd(#CT.OFFICES)]; local c = sim.holder(o.id); if c and not S.known[c.id] then sim.audit(o.id) end end
		if S.moves > 2 and rnd() < .3 and sim.can_kashmir() and S.khaz > 120 and sim.budget().net > 20 and S.purse > 40 then sim.kashmir_go() end
	end
	women(sk); for i, c in ipairs(S.kids) do if c.tt ~= S.turn and rnd() < .3 + sk * .6 then if sim.kid_age(c) < 4 then c.tt = S.turn; c.love = sim.clamp(c.love + 12) else sim.teach(i, sim.TEACH[rnd(4)].id) end end end
	for id, w in pairs(S.w) do if w.dm and w.told and w.st and not w.hakima and sim.birth_risk(id) > 3 and S.purse > sim.midwife_cost() + 60 and rnd() < sk then sim.midwife(id) end end
	while S.moves > 0 and g < 12 do g = g + 1; local r = rnd()
		if S.phase < 3 then
			if S.phase == 2 and S.khaz > 18 and r < .25 * (.6 + sk) then sim.recruit()
			elseif S.phase == 2 and S.khaz > 14 and S.inv.ports < 3 and r < .4 and S.khaz >= sim.inv_cost("ports") then sim.invest("ports")
			elseif S.phase == 2 and r < .55 then local f = D.F[rnd(4)]; sim.sit(f.id)
			elseif r < .75 and #S.jobs > 0 then local j = sim.job(S.jobs[1]); sim.do_job(j.id, pick(j, sk))
			else local a = sim.AC.LIST[rnd(#sim.AC.LIST)].id; local m = sim.act_scene(a); sim.choose(m, pick(m, sk)) end
		else
			if S.crown < 24 and S.resumed ~= S.pt and rnd() < .4 then sim.resume() end
			if S.men < 40 and S.khaz > 70 and rnd() < .4 then sim.levy() end
			local od; for i, d in ipairs(S.ledger) do if S.pt >= d.due - 1 then od = i end end
			local low; for _, f in ipairs(D.F) do if not low or S.f[f.id] < S.f[low] then low = f.id end end
			if od and rnd() < .5 + sk * .5 then local o = sim.debt_options(S.ledger[od]); sim.settle(od, o.ok and "pay" or (S.ledger[od].late and "break" or "delay"))
			elseif S.jhar >= 1 and rnd() < .35 + sk * .5 and S.jhd ~= S.pt then sim.jharokha()
			elseif r < .5 and #S.jobs > 0 then local j = sim.job(S.jobs[1]); sim.do_job(j.id, pick(j, sk))
			elseif r < .66 and S.khaz > 60 then local best; for _, x in ipairs(D.REFORM) do if S.ref[x.id] < 5 and S.khaz >= sim.reform_cost(x.id) + 20 and (not best or S.ref[x.id] < S.ref[best]) then best = x.id end end; if best then sim.reform(best) else sim.sit(low) end
			elseif r < .72 and S.decturn ~= S.pt then local c = { "toll", "slave", "merit" }; local x; for _, v in ipairs(c) do if not S.dec[v] then x = v end end; if x then sim.decree(x) else sim.sit(low) end
			elseif r < .74 and (function() for i, c in ipairs(S.kids) do if sim.kid_age(c) >= 18 and c.boy and sim.legit(c) and not c.suba and sim.able(c) and #sim.free_subas() > 0 then sim.appoint(i, sim.free_subas()[1]); return true end end end)() then
			elseif r < .78 and (S.arrears or 0) > 30 and S.rain == "failed" and S.remitted ~= S.pt then sim.remit()
			elseif r < .79 and S.hunted ~= S.pt then local h = ({ "hawk", "cheetah", "tiger", "ring" })[rnd(4)]; if S.khaz < 60 or sim.budget().net - sim.budget().skim < 10 or (h == "ring" and S.men < 10) then h = "hawk" end; sim.hunt_go(h)
			elseif r < .82 and S.bazd ~= S.pt then sim.bazaar_go(rnd() < .5)
			elseif r < .86 then sim.sit(low)
			elseif S.khaz > 80 and S.f[low] < 45 then sim.gift(low); sim.sit(low) else sim.sit(low) end
		end
	end
	S.moves = 0; return sim.end_season()
end
-- a campaign's decisions: guns if the Khazana can bear them, a storm once the wall's down, terms or a bribe now and then
function M.camp(q, sk)
	local S = sim.state(); local c = S.camp; if not c then return end
	if q.k == "campsettle" then sim.camp_plunder(sk > .5 and 2 or rnd(3)); local R = sim.camp_rules(); sim.camp_rule(R[1]); S.campwon = (S.campwon or 0) + 1; sim.camp_run() return end
	if q.k == "camparrive" then if sim.camp_arrive() then return end end
	if q.why == "winter" then sim.camp_winter(c.prog > 60 and sk > .5); if not S.camp or S.camp.st ~= "siege" then sim.camp_run() return end end
	if c.prog >= 95 or (c.sm >= 9 and sk > .3) then sim.battle(sim.camp_storm(sim.meets("fgt>=3") and sk > .5)); M.fight(sk); sim.after_battle() return end
	if q.k == "campcouncil" and c.offered ~= c.sm and c.x ~= "persia" and rnd() < .25 then if sim.camp_terms() then return end end
	if q.k == "campcouncil" and c.bribed ~= c.sm and rnd() < .15 and S.khaz > 40 then if sim.camp_bribe() then return end end
	sim.camp_method(S.khaz > 80 and "guns" or "mines"); sim.camp_run()
end
-- play until the life is over, or until a place is reached
function M.run(sk, stop)
	local S = sim.state(); local g = 0
	while g < 260 do g = g + 1
		if stop and stop(S) then return end
		M.season(sk); if not M.queue(sk) then return end
	end
end
return M
