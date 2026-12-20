-- 1.8: her people (the social web) and her life (the life engine)
package.path = "./?.lua;" .. package.path
socket = { gettime = os.clock }
local sim = require("game.sim")
local love = require("game.love")
local W = require("game.women")
local meet = require("game.meet")
local WEB, LIFE = love.WEB, love.LIFE
local fails = 0
local function check(name, ok, extra)
	print((ok and "  PASS  " or "  FAIL  ") .. name .. (extra and ("  (" .. extra .. ")") or ""))
	if not ok then fails = fails + 1 end
end
local function new(seed)
	math.randomseed(seed or 5)
	return sim.new_game({ first = "Arjun", age = 30, year = 2021, fn = "Sales", ind = 2, degree = 2, mba = 2, vibe = 5, traits = { "charmer" },
		photos = { "cool", "dog", "travel" }, prompts = { { q = 1, a = 2 }, { q = 3, a = 1 }, { q = 8, a = 1 } }, looking = 2 })
end
local function dating(s, id, aff)
	local h = s.her[id]
	h.stage, h.matched, h.affection, h.interest, h.dates, h.good, h.id = "dating", true, aff or 70, 70, 3, 3, id
	return W.by_id[id], h
end

------------------------------------------------------------------ the web
local s = new(3)
WEB.build(s)
local with, hi, asym, kinds = 0, 0, 0, {}
for _, w in ipairs(W.list) do
	local n = 0
	for b, t in pairs(WEB.ties(w.id)) do
		n = n + 1
		kinds[t.kind] = (kinds[t.kind] or 0) + 1
		if not WEB.tie(b, w.id) then asym = asym + 1 end
	end
	if n > 0 then with = with + 1 end
	if not w.via then hi = math.max(hi, n) end
end
local ks = {}; for k, v in pairs(kinds) do table.insert(ks, k .. " " .. v) end; table.sort(ks)
check("only some women know each other (1.10.3), and every tie goes both ways", with <= #W.list * 0.4 and asym == 0, with .. " of " .. #W.list .. "; " .. table.concat(ks, ", "))
check("the global CEO knows the India CEO, the PE CFO and the fintech VP", WEB.tie("w127", "w94") and WEB.tie("w127", "w43") and WEB.tie("w127", "w32"))
check("mothers and daughters are tied", WEB.tie("w42", "w111") and WEB.tie("w42", "w111").kind == "daughter" and WEB.tie("w111", "w42").kind == "mother")
local s2 = new(3); WEB.build(s2)
local same = true
for _, w in ipairs(W.list) do for b, t in pairs(s.ties[w.id] or {}) do if not (s2.ties[w.id] and s2.ties[w.id][b] and s2.ties[w.id][b].kind == t.kind) then same = false end end end
check("the web is the same every time for the same game", same)
-- finding out
local s3 = new(4); WEB.build(s3)
local a = "w94"
local wa, ha = dating(s3, a, 70)
check("you don't know her people at first", WEB.known_line(a) == nil)
local told = 0
for i = 1, 10 do if WEB.on_talk(a) then told = told + 1 end end
local line, more = WEB.known_line(a)
check("long talks tell you about them", told >= 2 and line ~= nil, line)
-- warn each other off
local function pair_of(kind)
	for _, w in ipairs(W.list) do for b, t in pairs(s3.ties[w.id] or {}) do if t.kind == kind and W.has_photos(w) and W.has_photos(W.by_id[b]) and not W.by_id[b].mother and not w.mother then return w.id, b end end end
end
local x, y = pair_of("best")
local warned, kept = 0, 0
for i = 1, 200 do
	local _, hx = dating(s3, x, 70); local _, hy = dating(s3, y, 80)
	s3.ties[x][y].found, s3.ties[y][x].found = nil, nil
	WEB.season(s3)
	if s3.ties[x][y].found then
		if hx.stage ~= "dating" or hy.stage ~= "dating" then warned = warned + 1 else kept = kept + 1 end
	end
end
check("best friends who find out warn each other off, and the one who cares less goes", warned >= 40, warned .. " ended, " .. kept .. " shared you")
-- (1.10.3) a woman keeping it light keeps her mouth shut and doesn't storm off
local fwb_left, serious_hurt = 0, 0
for i = 1, 200 do
	local _, hx = dating(s3, x, 70); local _, hy = dating(s3, y, 80)
	hx.rel = "fwb"
	s3.ties[x][y].found, s3.ties[y][x].found, s3.ties[x][y].setup, s3.ties[y][x].setup = nil, nil, nil, nil
	WEB.season(s3)
	if s3.ties[x][y].found then
		if hx.stage ~= "dating" then fwb_left = fwb_left + 1 end
		if hy.affection < 80 then serious_hurt = serious_hurt + 1 end
	end
end
check("the FWB never storms off; only the one who wanted more is hurt", fwb_left == 0 and serious_hurt > 0, fwb_left .. " FWB left, " .. serious_hurt .. " hurt")
local drama = 0
for i = 1, 200 do
	local _, hx = dating(s3, x, 70); local _, hy = dating(s3, y, 80)
	s3.ties[x][y].found, s3.ties[y][x].found = nil, nil
	s3.ties[x][y].setup, s3.ties[y][x].setup = true, true
	WEB.season(s3)
	if hx.stage ~= "dating" or hy.stage ~= "dating" then drama = drama + 1 end
end
check("when she introduced you herself, nobody storms off", drama == 0)
s3.ties[x][y].setup, s3.ties[y][x].setup = nil, nil
-- rivals compete
local r1, r2 = pair_of("rival")
local _, h1 = dating(s3, r1, 60); local _, h2 = dating(s3, r2, 60)
s3.ties[r1][r2].found = nil
local p0 = h1.pull or 0
for i = 1, 30 do if s3.ties[r1][r2].found then break end; WEB.season(s3) end
check("rivals compete instead of leaving", s3.ties[r1][r2].found and (h1.pull or 0) > p0, tostring(h1.pull))
-- a happy woman sets you up
local s4 = new(6); WEB.build(s4)
local bf
for _, w in ipairs(W.list) do for b, t in pairs(s4.ties[w.id] or {}) do if (t.kind == "best" or t.kind == "friend") and not bf and W.by_id[b].status ~= "married" then bf = w.id end end end
local setups = 0
for i = 1, 300 do
	for _, w in ipairs(W.list) do s4.her[w.id].set_up = nil end
	local _, hh = dating(s4, bf, 90); hh.rel = "fwb"
	s4.meets = {}
	WEB.season(s4)
	for _, m in ipairs(s4.meets) do if m.how == "tie" then setups = setups + 1 end end
end
check("a happy woman sometimes sets you up with her friend", setups > 5, setups .. " in 300 seasons")
-- word travels after you hurt her
local wb, hb = dating(s4, bf, 70)
hb.stage, hb.why = "gone", "She caught you cheating and told the others."
for b, t in pairs(s4.ties[bf] or {}) do s4.her[b].stage = "pool" end
WEB.season(s4)
local heard = 0
for b, t in pairs(s4.ties[bf] or {}) do if WEB.KIND[t.kind].close and s4.her[b].heard == "bad" then heard = heard + 1 end end
check("her close people hear what you did", heard >= 1, heard .. " heard")
check("and like you less for it", WEB.attraction({ heard = "bad" }) < 0 and WEB.attraction({ heard = "good" }) > 0)

------------------------------------------------------------------ her life
local s5 = new(8)
local counts, seen = {}, 0
for yr = 1, 10 do for season = 1, 6 do
	s5.season = season
	for _, l in ipairs(LIFE.season(s5)) do seen = seen + 1 end
	s5.year = s5.year + (season == 6 and 1 or 0)
end end
local n = 0
for _, w in ipairs(W.list) do local h = s5.her[w.id]; for id in pairs(h.lev or {}) do counts[id] = (counts[id] or 0) + 1; n = n + 1 end end
local women = 0; for _, w in ipairs(W.list) do if W.has_photos(w) then women = women + 1 end end
check("every woman has a life: several kinds of thing in ten years", n / women >= 2 and n / women <= 6, string.format("%.2f distinct kinds per woman over 10 years", n / women))
check("and you only hear about the women you're in touch with", seen == 0)
local s6 = new(9)
local wl, hl = dating(s6, "w22", 70)
local evs = {}
for i = 1, 120 do
	hl.inv, hl.ask = nil, nil
	for _, l in ipairs(LIFE.season(s6)) do evs[#evs + 1] = l end
	s6.season = s6.season % 6 + 1; if s6.season == 1 then s6.year = s6.year + 1 end
end
check("her events reach you when you're seeing her", #evs >= 5, #evs .. " in 20 years; e.g. " .. (evs[1] or ""))
check("they set her mood", LIFE.MOOD and true)
-- the plus-one
local s7 = new(10)
local wp, hp = dating(s7, "w28", 60)
s7.player.money = 100000
hp.inv = { k = "plusone", t = "Come to my sister's wedding?", life = "wedding" }
local ok, t = love.answer_invite("w28", true)
check("going to her sister's wedding: a gift, an evening, her family", ok and hp.affection == 67 and hp.met_family and s7.player.money == 100000 - LIFE.PLUSONE_COST, t)
hp.inv = { k = "talk", t = "They let me go.", life = "layoff" }
local a0 = hp.affection
love.answer_invite("w28", false)
check("saying no when she needs you costs more", hp.affection <= a0 - 7, (a0 - hp.affection) .. " affection")

print(fails == 0 and "v18 ok" or ("v18: " .. fails .. " failed"))
