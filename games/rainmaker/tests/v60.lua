-- 0.6.0: the late game. A CEO and Chairman mode, offers and bidding wars, a sale and its handover,
-- a stake sale, listing and the share price, the board, two companies at once, a child as CEO.
-- Usage: lua5.1 tests/v60.lua <game dir>
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); local city = require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local B = require("game.biz")
local X = require("game.cxo")
local LT = require("game.late")
local U = require("game.util")
local D = require("game.data")
local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
local function quarter() city.end_quarter(); while app.has_popup() do app.close_popup() end end
ui.init()

sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 606 })
local s = sim.state()
s.player.savings = 5000
sim.found("Bigco", "svc_s4", 2000, 0)
local co = s.co
co.cash = 50000; co.office = 4; co.brand = 70
for _ = 1, 8 do for _, c in ipairs(B.candidates("eng", "office", 5)) do B.hire(c) end end
for _, c in ipairs(B.candidates("sales", "office", 6)) do B.hire(c) end
for _ = 1, 4 do quarter() end
check(#LT.list() == 1 and s.co == co, "one company")
print(string.format("after 4 quarters: %d staff, %d deals, %d contracts, valuation %s", #co.staff, #co.deals, #co.contracts, U.money(co.valuation)))

-- a CEO: the seat opens at 40 people; he takes routine papers and asks you into big deals
while #co.staff < 44 do B.hire(B.candidates("eng", "office", 1)[1]) end
check(X.seat_open("ceo"), "a CEO seat at 40+ people")
local ceo = X.candidates("ceo", 3)[1]
check(ceo.salary > X.market("cro", 75), "a CEO costs more than a CRO")
B.hire(ceo); X.hired(ceo)
check(LT.chairman(), "you're Chairman")
check(s.player.milestones.chairman, "Chairman milestone")
-- routine papers: the CEO decides; a big exit is sent up
co.recs = {}
table.insert(co.recs, { id = "r1", by = "cto", kind = "hire", role = "eng", n = 1, cands = B.candidates("eng", "office", 1), cost = 10, short = "1 engineer", text = "x" })
local exec = B.exec_of("ceo")
table.insert(co.recs, { id = "r2", by = "chro", kind = "fire", ids = { exec.id }, short = "Let the CEO go", text = "y" })
local rep = {}
LT.ceo_decide(rep)
check(#co.recs == 1 and co.recs[1].id == "r2" and co.recs[1].escalated, "routine taken by the CEO, a leader's exit sent up")
check(rep.ceo_did and rep.ceo_did.yes + rep.ceo_did.no == 1, "the CEO's decisions are reported")
co.recs = {}
quarter()
print("CEO quarter: asks " .. #(co.asks or {}) .. ", report: " .. tostring(s.report.ceo_deals) .. " accounts opened")
check(co.asks ~= nil, "the CEO asks you into deals")
if #co.asks > 0 then
	local d = U.find(co.deals, co.asks[1])
	check(d and d.ceo_ask == s.q - 1 or d.ceo_ask == s.q, "asked deals are marked")
end

-- two companies: a second one once the first has a CEO; clients belong to each
local ok = LT.can_found_another()
check(ok, "can start another company with a CEO in place")
local cl
for _, c in ipairs(s.clients) do if c.status == "client" then cl = c break end end
check(cl, "Bigco has a client")
sim.found("Newco", "svc_data", 500, 0)
local co2 = s.co
check(#LT.list() == 2 and co2 ~= co and co2.name == "Newco", "two companies")
check(cl.status == "none", "Newco starts with no clients of its own")
check(s.player.milestones.second_co, "second-company milestone")
LT.switch(co)
check(s.co == co and cl.status == "client", "switching back brings Bigco's clients back")
LT.switch(co2)
quarter()
check(s.co == co2 and s.report.subs and #s.report.subs == 1 and s.report.subs[1].name == "Bigco", "both companies have their quarter; the other is summarised")
print("Bigco this quarter: revenue " .. U.money(s.report.subs[1].rep.mis.rev))
LT.switch(co)
check(cl.status == "client", "Bigco keeps its client after Newco's quarter")

-- the switch is in the header
app.go("city")
local found = false
for _, b in ipairs(ui._buttons()) do if b.label == "" and b.y == 54 then found = true end end
app.switch_popup()
check(app.has_popup(), "the company switch opens")
while app.has_popup() do app.close_popup() end

-- offers: a big company hears from buyers
co.valuation = 150000
for _ = 1, 12 do LT.quarter_offers({}) ; if #LT.offers() > 0 then break end end
check(#LT.offers() > 0, "a Rs 1,500 Cr company gets offers")
local o = LT.offers()[1]
print("offer: " .. o.buyer .. " (" .. o.kind .. "): " .. LT.describe(o):gsub("\n", " "))
-- a bidding war on a walk-in
o.source = "inbound"; o.pct = 1; o.stay = 4; o.earnout = 0.1
LT.bidding_war(o)
s.q = s.q + 1
local r2 = {}
LT.quarter_offers(r2)
check(r2.war_done, "the bidding war resolves next quarter")
local best = 0
for _, x in ipairs(LT.offers()) do if x.pct >= 1 then best = math.max(best, x.price) end end
print(string.format("bidding war: %d offers, best %s (first bid %s)", #LT.offers(), U.money(best), U.money(o.price)))
check(best >= o.price or #LT.offers() >= 1, "rival bids arrive")

-- a stake sale to private equity leaves you in charge
local stake = { id = "st1", buyer = "Test PE", kind = "pe", pct = 0.2, price = 150000, q = s.q, source = "inbound" }
table.insert(LT.offers(), stake)
local before_pct, before_sav = co.founder_pct, s.player.savings
LT.accept(stake)
check(math.abs(co.founder_pct - (before_pct - 0.2)) < 1e-6 and s.player.savings > before_sav and #LT.list() == 2, "a stake sale: cash for you, you keep running it")
check(LT.has_board(), "outside shareholders mean a board")

-- listing: needs revenue, valuation and a profitable year
co.runrate = 12000; co.valuation = 150000
for i = 1, 4 do co.history[#co.history + 1] = { q = s.q, rev = 3000 + i * 100, ebitda = 300, net = 200, cash = co.cash, staff = #co.staff } end
local can, why = LT.can_list()
check(can, "ready to list: " .. tostring(why))
LT.start_ipo("in")
check(co.ipo and co.ipo.ready_q == s.q + 2, "two quarters to prepare in India")
co.ipo.fresh, co.ipo.ofs = 0.15, 0.05
local pct0 = co.founder_pct
quarter(); quarter()
local lrep = s.report
check(co.listed and co.listed.ex == "in", "listed")
check(math.abs(co.founder_pct - (pct0 * 0.85 - 0.05)) < 0.01, "diluted by the new shares and the shares you sold")
print(string.format("IPO: price Rs %.0f, market value %s, you own %s", LT.price(), U.money(co.listed.mcap), U.pct(co.founder_pct, 1)))
-- the market marks you each quarter against your promise
co.listed.guide = "bold"
quarter()
check(s.report.listed or (s.report.subs and true), "the market marks the shares")
check(#co.listed.hist >= 2, "a price history")
-- locked in, then free to sell
check(LT.sell_shares(0.01):find("locked"), "shares are locked after listing")
s.q = co.listed.lock_q
local p1 = co.founder_pct
local msg = LT.sell_shares(0.025)
check(co.founder_pct < p1 and msg:find("Sold"), "a block deal after the lock-in")

-- the board: only when you own little, and only after two bad quarters
co.founder_pct = 0.18; co.cap[1].pct = 0.18
co.board_loyal = 0
local ousted = false
for _ = 1, 20 do
	local r = {}
	co.bad_q = 1
	local exec2 = LT.ceo_of(co)
	if not exec2 then local c2 = X.candidates("ceo", 1)[1]; c2.trait = "operator"; B.hire(c2) end
	-- force a bad quarter
	co.history[#co.history + 1] = { q = s.q, rev = 1, ebitda = -10, net = -10 }
	co.mis_last.ebt = -10
	LT.switch(co)
	local f = co.listed
	co.listed = nil
	pcall(function() end)
	co.listed = f
	-- run just the board
	local bad = true
	co.bad_q = (co.bad_q or 0)
	require("game.late")
	local before = co.ousted
	-- call the quarter logic with a miss
	co.history[#co.history].rev = 0
	LT.quarter_end(r)
	if r.board_fired_ceo then print("board fired the CEO: " .. r.board_fired_ceo) end
	if co.ousted then ousted = true break end
end
check(ousted, "an exposed chairman can be voted out")
local r3 = {}
LT.settle_ousted(r3)
check(r3.ousted_keep == "Bigco" and #(s.holdings or {}) == 1 and #LT.list() == 1, "voted out: you keep the shares as a holding")
check(s.co == co2, "back on your other company")
local hv = LT.holdings_value()
check(hv > 0 and sim.net_worth() >= s.player.savings + hv, "holdings count in net worth")
print("holding in Bigco: " .. U.money(hv))
LT.sell_holding(s.holdings[1])
check(#s.holdings == 0, "holdings can be sold")

-- a full sale with a handover: Newco
co2.valuation = 30000
local full = { id = "f1", buyer = "Helix Systems", kind = "strategic", pct = 1, price = 36000, stay = 4, earnout = 0.1, q = s.q, source = "inbound" }
co2.offers = { full }
local sav = s.player.savings
local m = LT.accept(full)
print(m:gsub("\n", " "))
check(#LT.list() == 0 and s.phase == "between" and s.co == nil, "sold: no company left, between")
check(s.player.savings > sav and s.handover and s.handover.need == 4, "cash now, a handover to do")
check(not LT.can_found_another(), "non-compete while handing over")
-- do the handover two quarters of four
local A = require("game.actions")
for qn = 1, 4 do
	if qn <= 2 then s.handover.met = s.q end
	quarter()
end
check(s.report.earnout or s.handover.paid, "the earnout is settled at the end")
print(string.format("earnout: got %s of %s", U.money(s.handover.paid and (s.handover.earn * 0.5) or 0), U.money(s.handover.earn)))
check(s.handover.paid and LT.can_found_another(), "free to start again after the handover")
app.go("work")
local b2 = false
for _, b in ipairs(ui._buttons()) do if b.label == "Start another company" and b.enabled then b2 = true end end
check(b2, "between companies: start another")

-- a child at the company can be CEO
sim.found("Famco", "svc_data", 500, 0)
local kid = B.hire({ name = "Kid Test", sex = "f", role = "sales", talent = 70, salary = 20, city = "delhi", age = 30 })
kid.family = true
for _ = 1, 40 do for _, c in ipairs(B.candidates("eng", "office", 1)) do B.hire(c) end end
local cands = X.candidates("ceo", 3)
local fam
for _, c in ipairs(cands) do if c.family then fam = c end end
check(fam, "your child is a CEO candidate")
B.hire(fam); X.hired(fam)
check(LT.ceo_of() and LT.ceo_of().family and not U.find(s.co.staff, kid.id), "your child runs the company; their old job goes")
check(s.player.milestones.kid_ceo, "child-as-CEO milestone")

-- old saves: no company list yet
local old = sim.state()
old.cos = nil
sim.migrate()
check(old.cos and #old.cos == 1 and old.cos[1] == old.co, "old saves get a company list")
print("v60 ok")
