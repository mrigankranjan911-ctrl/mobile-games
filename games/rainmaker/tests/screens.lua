-- Build every screen headlessly, tap through a short career, and dump screens for render.py.
-- Usage: lua5.1 tests/screens.lua <game dir> <out dir>
local dir, outdir = arg[1] or ".", arg[2] or "/tmp/shots"
package.path = dir .. "/?.lua;" .. dir .. "/tests/?.lua;" .. package.path
local G = require("gui_stub")
G.dir = dir
local ui = require("game.ui")
local app = require("game.app")
require("game.scr_main")
local city = require("game.scr_city")
require("game.scr_work")
require("game.scr_people")
local sim = require("game.sim")
local A = require("game.actions")
local B = require("game.biz")

ui.init()
local n = 0
local function shot(name)
	n = n + 1
	G.dump(string.format("%s/%02d_%s.json", outdir, n, name), ui.root)
end
local function tap(label)
	for _, b in ipairs(ui._buttons()) do
		if b.label == label and b.enabled then b.cb(); return true end
	end
	error("no enabled button: " .. label)
end
local function close_popups() while app.has_popup() do app.close_popup() end end

app.go("title"); shot("title")
app.go("create"); shot("create")
tap("Start my career"); shot("day_one")
close_popups()
app.go("city"); shot("city_job")
-- the founding screen: every button inside the screen and none on top of another (0.5.2: 36 offerings overflowed it)
local function no_overlap(name)
	local bs = {}
	for _, b in ipairs(ui._buttons()) do
		-- (0.7.0: the found screen pages now; the pager's unlabelled backing strip sits under Prev and Next)
		if b.label ~= "" then
			local x, y = G.world(b.node); local w, h = b.node.size.x, b.node.size.y
			table.insert(bs, { b.label, x - w / 2, y - h / 2, x + w / 2, y + h / 2 })
		end
	end
	for i = 1, #bs do
		local a = bs[i]
		assert(a[3] >= 0 and a[5] <= 1280, name .. ": " .. a[1] .. " is off the screen")
		for j = i + 1, #bs do
			local b = bs[j]
			local ox = math.min(a[4], b[4]) - math.max(a[2], b[2])
			local oy = math.min(a[5], b[5]) - math.max(a[3], b[3])
			assert(not (ox > 2 and oy > 2), name .. ": '" .. a[1] .. "' overlaps '" .. b[1] .. "'")
		end
	end
end
app.go("found"); shot("found"); no_overlap("found")
for _, cat in ipairs({ "Cloud", "ERP", "Digital" }) do
	for _, b in ipairs(ui._buttons()) do if b.label:find("^" .. cat) then b.cb() break end end
	no_overlap("found " .. cat)
end
shot("found_digital")
city.open_place(require("game.data").place("office")); shot("office_popup")
close_popups()
-- play a few quarters at the job
for q = 1, 6 do
	for _, id in ipairs({ "deliver", "sell_corp", "manage_up", "event", "deliver" }) do
		local a = A.get(id)
		if A.available(a) then A.run(a) end
	end
	city.end_quarter()
	if q == 4 then shot("report_appraisal") end
end
app.go("work"); shot("career")
app.go("rolodex"); shot("rolodex")
app.go("news"); shot("news")
app.go("life"); shot("life_me")
local R = require("game.romance")
local st0 = sim.state()
R.ensure_city("delhi")
st0.women[3].rom = { aff = 40, status = "dating", since = 0, last = st0.q, dates = 2, nights = 0 }
st0.women[7].rom = { aff = 15, status = "met", since = 0, last = st0.q, dates = 0, nights = 0 }
local SS = { "dating", "partner", "fwb", "dating", "dating" }
for i = 10, 24 do st0.women[i].rom = { aff = 20 + i * 3, status = SS[i % 5 + 1], since = 0, last = st0.q, dates = 2, nights = 0 } end
app.go("life"); tap("Love"); shot("life_love")
for i = 10, 24 do st0.women[i].rom = { aff = 0, status = "unmet" } end
app.go("swipe"); shot("swipe")
local cityscr = require("game.scr_city")
cityscr.spark_popup(st0.women[12]); shot("spark"); close_popups()
st0.player.savings = 500
cityscr.shop("car"); shot("shop_cars"); close_popups()
require("game.life").buy("c2"); require("game.life").buy("h1")
app.go("life"); tap("Stuff"); shot("life_stuff")
sim.fly("london"); app.go("city"); shot("city_london"); sim.state().city = "delhi"
-- found a company
app.go("found"); shot("found")
local st = sim.state()
st.player.savings = 120
sim.found("Kavach Labs", "svc_data", st.player.savings, 0)
for _ = 1, 4 do require("game.world").meet_random({ { "investor", 1 } }, 40) end
app.go("work"); shot("company_overview")
-- hire and sell for a few quarters
for q = 1, 6 do
	local co = st.co
	if B.delivery_need() > B.delivery_capacity() then B.hire(B.candidates("eng", "office", 1)[1]) end
	if #co.contracts > 0 and #B.staff_of("sales") == 0 then B.hire(B.candidates("sales", "office", 1)[1]) end
	for i = #co.deals, 1, -1 do if co.deals[i].ready then B.close(co.deals[i], 0, "theirs") end end
	for _ = 1, 5 do
		local d
		for _, x in ipairs(co.deals) do if not x.ready and (not d or x.stage > d.stage) then d = x end end
		if d then A.run(A.get("work_deal"), d) elseif A.available(A.get("prospect")) then A.run(A.get("prospect")) else A.run(A.get("event")) end
	end
	city.end_quarter()
	if q == 3 then shot("report_company") end
end
app.go("city"); shot("city_founder")
city.open_place(require("game.data").place("district")); shot("district_popup")
close_popups()
print("phase", st.phase, st.co and st.co.cash)
local wk = require("game.scr_work")
-- a CSM, someone resigning, and where deals come from
B.hire(B.candidates("csm", "office", 1)[1])
local quitter = st.co.staff[1]
quitter.notice = st.q; quitter.why = "pay"
for _, t in ipairs({ "Pipeline", "Team", "Offer", "Money", "Funds" }) do
	app.go("work"); tap(t); shot("company_" .. t:lower())
end
app.go("work"); tap("Team"); app.origin_popup(); shot("origin")
close_popups()
-- a negotiation
for _, d in ipairs(st.co.deals) do d.ready = true; app.go("negotiate", { deal = d.id }); shot("negotiate"); break end
-- a night, and news
local R = require("game.romance")
local w0 = st.women[3]
w0.rom = { aff = 70, status = "partner", since = st.q - 2, last = st.q, dates = 5, nights = 1 }
w0.city = st.city
close_popups(); app.go("life"); app.night_flow(w0); shot("night_choice")
tap("Go without"); shot("night_text")
close_popups()
w0.preg = { stage = "news", q = st.q - 1 }
app.go("city"); shot("preg_news")
tap("\"It's your call. I'm with you either way.\""); shot("preg_outcome")
assert(not (w0.preg and w0.preg.stage == "news"))
close_popups()
app.go("help"); shot("help")
app.go("settings"); shot("settings")
print("screens ok, textures in use: " .. G.ntex)
