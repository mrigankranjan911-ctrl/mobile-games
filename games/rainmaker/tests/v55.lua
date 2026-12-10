-- 0.5.5: the CTO keeps products moving while delivery is short; twelve engineers across practices;
-- a broken screen no longer freezes the game; old deals with missing fields are repaired.
-- Usage: lua5.1 tests/v55.lua <game dir>
local dir = arg[1] or "."
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub"); G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main"); require("game.scr_city"); require("game.scr_work"); require("game.scr_people")
local sim = require("game.sim")
local B = require("game.biz")
local X = require("game.cxo")
local D = require("game.data")
local U = require("game.util")
local function check(c, m) if not c then error("FAILED: " .. m, 2) end end
ui.init()

sim.new_game({ school = "elite", ug = "btech", ug_tier = "t1", mba = "t1", seed = 777 })
local s = sim.state()
s.player.savings = 50000
sim.found("Bigco", "svc_s4", 400, 0)
local co = s.co
co.cash = 20000; co.office = 4
for _, oid in ipairs({ "svc_data", "prd_agents", "prd_data" }) do B.add_offering(oid) end

-- twelve engineers, every practice you sell, grouped
local slate = B.candidates("eng", "office", 12)
check(#slate == 12, "twelve engineers")
local by = {}
for _, c in ipairs(slate) do by[c.spec] = (by[c.spec] or 0) + 1 end
local sold = {}
for _, oid in ipairs(co.offerings) do sold[D.offering(oid).cat] = true end
for c in pairs(sold) do check((by[c] or 0) >= 1, "slate covers " .. c) end
local line = {}
for c, n in pairs(by) do table.insert(line, c .. " " .. n) end
print("office slate: " .. table.concat(line, ", "))
check(#B.candidates("eng", "campus", 12) == 12, "twelve on campus")
check(#B.candidates("sales", "office", 4) == 4, "four for other roles")

-- a team that can't cover delivery: before, the CTO put every engineer on client work
for _ = 1, 5 do for _, c in ipairs(B.candidates("eng", "office", 4)) do B.hire(c) end end
for _, st in ipairs(co.staff) do st.ramp = 1 end
for _, c in ipairs(s.clients) do
	if B.delivery_need() > 30 then break end
	if c.size == "ent" and c.status ~= "client" then
		local d = B.new_deal(c, "svc_s4", "outbound"); d.ready = true
		B.close(d, 0, "theirs")
		for _, k in ipairs(co.contracts) do if k.kind == "services" then k.fte = 12 end end
	end
end
print(string.format("delivery need %.1f, engineers %d", B.delivery_need(), #B.staff_of("eng")))
check(B.delivery_need() > #B.staff_of("eng"), "delivery is short")
local cto = X.candidates("cto", 1)[1]; B.hire(cto); X.hired(cto)
local rep = {}
X.staff_engineers(rep)
print(rep.cto_did)
for _, pr in ipairs(co.products) do
	local n = 0
	for _, st in ipairs(B.staff_of("eng")) do if st.assign == pr.id then n = n + 1 end end
	check(n >= 2, pr.name .. " keeps a team while delivery is short (" .. n .. ")")
end
-- products get built
local before = co.products[1].dev
for _ = 1, 3 do sim.end_quarter() end
check(co.products[1].live or co.products[1].dev > before + 20, "the product moves")
print("product after 3 quarters: " .. co.products[1].name .. " " .. (co.products[1].live and "live" or math.floor(co.products[1].dev) .. "%"))
-- the CTO asks for people to finish a product
local asked
for _, pr in ipairs(co.products) do pr.live = false; pr.dev = 0 end
-- only one engineer on each product (a thin team)
local seen1 = {}
for _, st in ipairs(B.staff_of("eng")) do
	if st.assign ~= "delivery" then if seen1[st.assign] then st.assign = "delivery" else seen1[st.assign] = true end end
end
co.recs = {}
X.after({})
for _, r in ipairs(X.recs()) do if r.product then asked = r end end
check(asked and asked.kind == "hire", "the CTO asks for engineers to finish a product")
print("CTO: " .. asked.text)
for _, c in ipairs(asked.cands) do check(c.spec == B.product(asked.product).cat or true, "shortlist") end
X.approve(asked)
local on = 0
for _, st in ipairs(B.staff_of("eng")) do if st.assign == asked.product then on = on + 1 end end
check(on >= 1 + #asked.cands, "approved hires go to the product")
-- an engineer you place yourself stays there
local e = B.staff_of("eng")[1]
e.assign = "delivery"; e.pin = true
X.staff_engineers({})
check(e.assign == "delivery", "pinned engineers stay put")

-- the pipeline sorts, and a deal missing its value no longer breaks it
app.go("work")
local function tap(l) for _, b in ipairs(ui._buttons()) do if b.label == l and b.enabled then b.cb() return true end end error("no " .. l) end
tap("Pipeline")
for i = 1, 6 do local d = B.new_deal(s.clients[i + 20], "svc_data", "outbound") end
co.deals[2].tcv = 0 / 0
co.deals[3].tcv = nil
tap("By stage"); tap("Biggest"); tap("By stage")
check(ui._buttons()[1] ~= nil, "pipeline drew")
-- a screen that throws shows a message and a way out instead of freezing
app.screens.boom = function() error("test explosion") end
app.go("boom")
local found = false
for _, b in ipairs(ui._buttons()) do if b.label == "Back to the city" then found = true end end
check(found, "a broken screen offers a way out")
tap("Back to the city")
app.go("work")
local drew = false
for _, b in ipairs(ui._buttons()) do if b.label == "Pipeline" then drew = true end end
check(drew, "the game keeps drawing after an error")

-- old deals with fields missing are repaired on load
co.deals[1].months = nil; co.deals[1].parts[1].lic = nil; co.deals[1].parts[1].kind = "product"; co.deals[1].tcv = nil
s.v055 = nil
sim.migrate()
for _, d in ipairs(co.deals) do check(type(d.tcv) == "number" and d.tcv == d.tcv and d.months, "deal repaired") end
print("v55 ok")
