-- 0.5.0 systems: a big company with a full leadership team, SI partners, platforms and multi-year
-- RFPs, regional prices, funding by size, and the family layer. Runs headless.
-- Usage: lua5.1 tests/v5.lua <game dir> [quarters]     (RAINMAKER_JANTA=1 for the public cut)
local dir, quarters = arg[1] or ".", tonumber(arg[2] or 16)
package.path = dir .. "/?.lua;" .. package.path
local sim = require("game.sim")
local A = require("game.actions")
local B = require("game.biz")
local F = require("game.fund")
local W = require("game.world")
local D = require("game.data")
local U = require("game.util")
local R = require("game.romance")
local X = require("game.cxo")
local P = require("game.partners")
local FAM = require("game.family")
local JANTA = D.JANTA

local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 4242 })
local s = sim.state()
s.player.savings = 50000
sim.found("Bigco", "svc_s4", 400, 0)
local co = s.co
for _, oid in ipairs({ "svc_ams", "prd_access", "svc_grc", "svc_cloud", "svc_data", "prd_data", "svc_lake", "svc_genai", "prd_agents" }) do B.add_offering(oid) end
for _, pr in ipairs(co.products) do pr.dev = 100; pr.live = true; pr.quality = 72 end
co.cash = 20000; co.brand = 60; co.office = 4
s.player.reputation = 55
-- a team of 60
for _, role in ipairs({ "eng", "eng", "eng", "eng", "eng", "eng", "eng", "eng", "eng", "eng" }) do
	for _, c in ipairs(B.candidates(role, "office", 4)) do B.hire(c) end
end
for _, c in ipairs(B.candidates("sales", "office", 8)) do B.hire(c) end
for _, c in ipairs(B.candidates("csm", "office", 4)) do B.hire(c) end
for _, c in ipairs(B.candidates("pm", "office", 4)) do B.hire(c) end
for _, st in ipairs(co.staff) do st.ramp = 1 end
print("team " .. #co.staff)

-- engineers know a practice
local specs = 0
for _, st in ipairs(co.staff) do if st.role == "eng" and st.spec then specs = specs + 1 end end
check(specs >= 30, "engineers get a practice")

-- regional pricing: the same deal is worth 3-4x in New York
local function cl_in(city, size)
	for _, c in ipairs(s.clients) do if c.city == city and c.size == size and c.status ~= "client" then return c end end
end
local del, ny = cl_in("delhi", "large"), cl_in("newyork", "large")
local vd, vn = 0, 0
for _ = 1, 60 do vd = vd + B.part_value(del, "svc_s4").acv; vn = vn + B.part_value(ny, "svc_s4").acv end
print(string.format("same S/4 deal, a year: Delhi %s, New York %s (%.1fx)", U.money(vd / 60), U.money(vn / 60), vn / vd))
check(vn / vd > 3 and vn / vd < 5, "US pays 3-5x for services")
local ld, ln = 0, 0
for _ = 1, 60 do ld = ld + B.part_value(del, "prd_access").acv; ln = ln + B.part_value(ny, "prd_access").acv end
check(ln / ld > 2.8 and ln / ld < 4.5, "US pays ~3.5x for software")

-- deals: shape, RFPs, platforms
local ent = cl_in("mumbai", "ent")
local rfps, multi, big = 0, 0, 0
for _ = 1, 40 do
	local d = B.new_deal(ent, "svc_s4", "outbound")
	if d.rfp then rfps = rfps + 1; check(d.months >= 36 and d.months <= 60, "enterprise RFPs run 3-5 years") end
	if #d.parts > 1 then multi = multi + 1 end
	if d.tcv >= 1000 then big = big + 1 end
	U.remove_id(co.deals, d.id)
end
print("40 enterprise deals: " .. rfps .. " multi-year RFPs, " .. multi .. " platforms, " .. big .. " worth ₹10 Cr+")
check(rfps >= 18 and multi >= 8 and big >= 5, "big clients bring big, multi-year, multi-part deals")
local d = B.new_deal(cl_in("delhi", "mid"), "svc_s4", "outbound")
local before = d.tcv
check(B.can_platform(d), "a platform can be proposed")
local added = B.make_platform(d)
print("platform: +" .. table.concat(added, ", ") .. " · " .. U.money(before) .. " -> " .. U.money(d.tcv) .. " (premium " .. math.floor(d.prem * 100) .. "%)")
check(d.tcv > before * 1.5 and d.prem > 0, "a platform is worth more")
d.ready = true
local ok, k = B.close(d, 0, "theirs")
if ok then
	local parts = B.bundle_parts(k)
	check(#parts == #d.parts, "one contract per part")
	print("won the platform: " .. #parts .. " contracts, " .. U.money(k.deal_tcv))
end

-- leaders
local seat = X.seat_open("cro")
check(seat, "a CRO seat opens at 30+ people")
for _, r in ipairs(D.EXEC_ORDER) do
	local c = X.candidates(r, 3)
	table.sort(c, function(a, b) return a.talent > b.talent end)
	local st = B.hire(c[1]); st.ramp = 1
	X.hired(st)
	check(B.exec_of(r) == st, "hired " .. r)
	print(string.format("%-24s %-24s %-10s talent %d, %s/yr", D.ROLES[r].name, st.name, D.trait(st.trait).name, st.talent, U.money(st.salary)))
end
check(s.player.milestones.full_bench, "full bench milestone")
check(B.exec_bonus("cro") > 0.4, "a CRO has an effect")

-- run quarters as a big company
local partners_signed, recs_seen, recs_ok, briefs = 0, 0, 0, 0
local wins_rfp, si_deals = 0, 0
for q = 1, quarters do
	-- the founder's slots: SIs, big deals, a roundtable
	for i = 1, 8 do
		local acted = false
		if i <= 2 then
			local sis = P.ensure()
			table.sort(sis, function(a, b) return a.tier > b.tier end)
			for _, si in ipairs(sis) do
				if si.status ~= "partner" then
					local a = A.get("meet_si")
					if A.available(a) then A.run(a, si); acted = true end
					break
				end
			end
		end
		if not acted then
			local best
			for _, dd in ipairs(co.deals) do if dd.owner == "you" and not dd.ready and (not best or dd.tcv > best.tcv) then best = dd end end
			local a = A.get("work_deal")
			if best and A.available(a) then A.run(a, best) else A.run(A.get("rest")) end
		end
	end
	for i = #co.deals, 1, -1 do
		local dd = co.deals[i]
		if dd and dd.ready and dd.owner == "you" then
			local okk, kk = B.close(dd, 0, "theirs")
			if okk and dd.rfp then wins_rfp = wins_rfp + 1 end
		end
	end
	local rep = sim.end_quarter()
	si_deals = si_deals + (rep.si_deals or 0)
	if co.brief and #co.brief > 0 then briefs = briefs + 1 end
	for _, r in ipairs(X.recs()) do
		recs_seen = recs_seen + 1
		if r.kind ~= "note" and r.kind ~= "fire" then X.approve(r); recs_ok = recs_ok + 1 else X.dismiss(r) end
	end
	-- keep the leaders: counter-offer anyone who resigns
	for _, st in ipairs(co.staff) do if st.notice and st.exec then B.retain(st, "counter") end end
end
for _, si in ipairs(P.ensure()) do if si.since then partners_signed = partners_signed + 1 end end
-- 0.5.3: nobody carries 30 deals; covered clients' relationships hold
local loads = {}
for _, st in ipairs(B.staff_of("sales")) do table.insert(loads, B.rep_load(st) .. "/" .. B.rep_slots(st)) end
print("sales loads (deals/capacity): " .. table.concat(loads, " "))
for _, st in ipairs(B.staff_of("sales")) do check(B.rep_load(st) <= B.rep_slots(st) + 3, "the CRO keeps loads near capacity") end
local cover = B.csm_books()
-- clients you've had a year or more (new ones start cold and take a few quarters to warm up)
local since = {}
for _, k in ipairs(co.contracts) do since[k.client] = math.min(since[k.client] or 1e9, k.start or 1e9) end
local covered, warm = 0, 0
for _, c in ipairs(s.contacts) do
	if c.kind == "client" and cover[c.company] and (since[c.company] or 1e9) <= s.month - 12 then covered = covered + 1; if c.rel >= 50 then warm = warm + 1 end end
end
print("contacts at CSM-covered clients of a year or more: " .. covered .. ", warm (50+): " .. warm)
check(covered == 0 or quarters < 8 or warm / covered >= 0.7, "CSMs keep client relationships warm")
local execs = 0
for _, r in ipairs(D.EXEC_ORDER) do if B.exec_of(r) then execs = execs + 1 end end
print(string.format("after %d quarters: staff %d, run-rate %s, valuation %s, contracts %d, leaders %d/5", quarters, #co.staff, U.money(co.runrate), U.money(co.valuation), #co.contracts, execs))
print(string.format("SI partners %d, SI deals %d, multi-year RFPs won by you %d, recommendations %d (approved %d), briefs %d", partners_signed, si_deals, wins_rfp, recs_seen, recs_ok, briefs))
check(partners_signed >= 1, "signed at least one SI")
check(si_deals >= 1, "partners bring deals")
check(briefs >= quarters - 1, "the chief of staff briefs every quarter")
check(recs_seen >= 2, "leaders recommend things")
local multi_year = 0
for _, kk in ipairs(co.contracts) do if kk.months > 12 then multi_year = multi_year + 1 end end
print("multi-year contracts running: " .. multi_year)

-- funding follows size
co.round = 0
print("next round for a company this size: " .. D.ROUNDS[F.next_round()] .. " (run-rate " .. U.money(co.runrate) .. ", valuation " .. U.money(co.valuation) .. ")")
co.runrate = 160000; co.valuation = 1600000
check(F.next_round() == 6, "a ₹1,600 Cr company raises growth or PE money, not seed")

-- salary up to ₹10 Cr is just a number on the Money tab; the quarter takes it
co.founder_salary = 1000
local sv = s.player.savings
sim.end_quarter()
check(s.player.savings > sv, "a ₹10 Cr salary is paid")

------------------------------------------------------------------ the family
R.ensure_city("delhi")
-- married women of 35+
local older, wed = 0, 0
for _, w in ipairs(s.women) do if w.city == "delhi" and w.age >= 35 then older = older + 1; if R.marital(w) == "married" then wed = wed + 1 end end end
print(string.format("Delhi women 35+: %d, married %d (%.0f%%)", older, wed, wed / older * 100))
check(wed / older >= 0.15, "15% of women 35+ are married")
-- celebrities: not on the app while you're nobody; they approach you once you're rich and famous
local celebs = 0
for _, w in ipairs(s.women) do if w.city == "delhi" and w.tier == 4 then celebs = celebs + 1 end end
print("Delhi celebrities: " .. celebs)
check(celebs >= 14, "14+ celebrities per city")
local appr = 0
s.player.reputation = 80
for _ = 1, 200 do
	local w = R.celeb_approach("panel")
	if w then appr = appr + 1; w.rom = { aff = 0, status = "unmet" } end
end
print("celebrities who came over after 200 panels: " .. appr)
check(appr >= 30, "celebrities approach the rich and famous")

if not JANTA then
	-- a wife, a girlfriend who becomes a mistress, a married woman's secret child
	local wives = {}
	for _, w in ipairs(s.women) do if w.city == "delhi" and w.tier <= 2 and R.marital(w) == "single" and #wives < 2 then table.insert(wives, w) end end
	local wife, gf = wives[1], wives[2]
	wife.rom = { aff = 90, status = "wife", since = s.q, last = s.q, dates = 10, nights = 5 }
	s.family.wife = wife.id
	gf.rom = { aff = 80, status = "dating", since = s.q, last = s.q, dates = 5, nights = 2 }
	gf.wants = "status"; gf.persona = "glam"
	local tries, became = 0, false
	while not became and tries < 30 do gf.mistress_asked = nil; tries = tries + 1; became = R.make_mistress(gf) end
	check(gf.rom.status == "mistress", "she becomes a mistress")
	print("mistress after " .. tries .. " asks; allowance " .. U.money(R.upkeep(gf)) .. " a quarter")
	-- try for a baby: the wife mostly says yes
	local yes = 0
	for _ = 1, 40 do
		wife.rom.night_q = nil; wife.preg = nil
		local okb = R.try_baby(wife)
		if okb then yes = yes + 1 end
	end
	print("wife said yes to a baby " .. yes .. "/40")
	check(yes >= 25, "wives mostly want children")
	-- a married woman's child, passed off as her husband's
	local mw
	for _, w in ipairs(s.women) do if w.city == "delhi" and R.marital(w) == "married" and w.rom.status == "unmet" then mw = w break end end
	mw.rom = { aff = 80, status = "partner", since = s.q, last = s.q, dates = 6, nights = 3 }
	mw.preg = { stage = "keeping", q = s.q - 3, due = s.q, planned = true, secret = true }
	wife.preg = { stage = "keeping", q = s.q - 3, due = s.q, planned = true }
	local nk = #s.family.kids
	sim.end_quarter()
	local secret
	for _, kd in ipairs(s.family.kids) do if kd.secret then secret = kd end end
	check(#s.family.kids >= nk + 2 and secret and secret.raised_by == "her husband", "a secret child is tracked")
	print("children: " .. #s.family.kids .. "; secret: " .. secret.name .. " (raised by her husband)")
	-- grow the kids up: school at 3, uni at 18, career at 22
	local kid
	for _, kd in ipairs(s.family.kids) do if not kd.secret then kid = kd end end
	kid.born = s.q - 12
	local pend = FAM.pending()
	check(#pend >= 1 and pend[1].kind == "school", "school decision at three")
	FAM.choose_school(pend[1].kid, "elite")
	kid.born = s.q - 48; FAM.skip_boarding(kid)
	kid.born = s.q - 72; kid.merit = 88
	pend = FAM.pending()
	check(pend[1].kind == "uni", "university decision at eighteen")
	local oku, mu = FAM.choose_uni(kid, "abroad")
	print(mu)
	check(oku and kid.scholar, "bright children win scholarships abroad")
	kid.born = s.q - 88
	local mc = FAM.choose_career(kid, "join")
	print(mc)
	check(s.player.milestones.kid_joins, "a child can join the company")
else
	-- the public cut: no nights, no mistresses, married women decline
	local w
	for _, x in ipairs(s.women) do if x.city == "delhi" and x.rom.status == "unmet" then w = x break end end
	w.rom = { aff = 90, status = "dating", since = s.q, last = s.q, dates = 5, nights = 0 }
	check(not R.can_night(w), "janta: no nights")
	check(not R.can_mistress(w), "janta: no mistresses")
	check(not R.can_try_baby(w), "janta: babies only with your wife")
	local mw
	for _, x in ipairs(s.women) do if x.city == "delhi" and R.marital(x) == "married" and x.rom.status == "unmet" then mw = x break end end
	check(not R.ask_out(mw), "janta: married women decline")
	check(not A.available(A.get("invite")), "janta: no night action")
	print("janta checks ok")
end
print("v5 ok" .. (JANTA and " (janta)" or ""))
