-- The Me page, deeper (1.7, owner): your type, your play, what you actually like in bed (as against what
-- she wanted and you went along with), how you're seen against how you are, and the rest of the file.
local sim = require("game.sim")
local W = require("game.women")
local M = {}
local love
function M.bind(l) love = l end
local function st() return sim.state() end
local function life()
	local p = st().player
	p.life = p.life or { place = { his = {}, hers = {} }, prot = { his = 0, hers = 0 }, raw = { his = 0, hers = 0 }, role = {}, gifts = 0, dates = 0, nights = 0 }
	return p.life
end
M.life = life

------------------------------------------------------------------ recording (from love.lua)
-- each night: was it your choice, or hers?
function M.night(w, h, protect, loc, her_place, insisted, her_raw)
	local L = life()
	L.nights = L.nights + 1
	local side = her_place and "hers" or "his"
	L.place[side][loc] = (L.place[side][loc] or 0) + 1
	if protect then
		if insisted then L.prot.hers = L.prot.hers + 1 else L.prot.his = L.prot.his + 1 end
	else
		if her_raw then L.raw.hers = L.raw.hers + 1 else L.raw.his = L.raw.his + 1 end
	end
	local r = love.role(w, h)
	if r then L.role[r] = (L.role[r] or 0) + 1 end
end
function M.spend(kind, amount) local L = life(); L[kind] = (L[kind] or 0) + amount end

------------------------------------------------------------------ helpers
local function women_known()
	local out = {}
	for _, w in ipairs(W.list) do
		local h = st().her[w.id]
		if (h.nights or 0) >= 1 or (h.dates or 0) >= 2 then table.insert(out, { w = w, h = h }) end
	end
	return out
end
local function top(t, n)
	local list = {}
	for k, v in pairs(t) do if v > 0 then table.insert(list, { k, v }) end end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = {}
	for i = 1, math.min(n or 2, #list) do table.insert(out, list[i]) end
	return out
end
local function plural(n, a, b) return n .. " " .. (n == 1 and a or (b or (a .. "s"))) end
local TRAIT_WORD = { SEDUCTIVE = "seductive", NERDY = "nerdy", DRIVEN = "driven", HOMELY = "homely", WILD = "wild", BOLD = "bold", WITTY = "witty", SWEET = "sweet", SHY = "shy" }
local VIA_WORD = { work = "through work", night = "on nights out", friends = "through friends", rishta = "through rishtas" }

------------------------------------------------------------------ your type
function M.your_type()
	local ws = women_known()
	if #ws < 3 then return nil end
	local p = st().player
	local older, younger, peers, married, foreign, rich = 0, 0, 0, 0, 0, 0
	local traits, via = {}, {}
	for _, x in ipairs(ws) do
		local d = love.age(x.w) - p.age
		if d >= 5 then older = older + 1 elseif d <= -5 then younger = younger + 1 else peers = peers + 1 end
		if x.w.status == "married" then married = married + 1 end
		if require("game.stories").foreign(x.w) then foreign = foreign + 1 end
		if love.background(x.w) >= 4 then rich = rich + 1 end
		for _, t in ipairs(x.w.traits) do traits[t] = (traits[t] or 0) + 1 end
		local v = x.h.met_via or "app"
		via[v] = (via[v] or 0) + 1
	end
	local n = #ws
	local parts = {}
	if older >= n * 0.5 then table.insert(parts, "older") elseif younger >= n * 0.5 then table.insert(parts, "younger") else table.insert(parts, "around your age") end
	if married >= n * 0.35 then table.insert(parts, "married") end
	if rich >= n * 0.5 then table.insert(parts, "well-off") end
	if foreign >= n * 0.35 then table.insert(parts, "foreign") end
	local tt = top(traits, 2)
	local tw = {}
	for _, t in ipairs(tt) do if t[2] >= n * 0.3 then table.insert(tw, TRAIT_WORD[t[1]]) end end
	local line = "Mostly " .. table.concat(parts, ", ") .. (#tw > 0 and (" women, " .. table.concat(tw, " or ")) or " women")
	local vt = top(via, 1)[1]
	if vt and vt[2] >= n * 0.5 then line = line .. ", met " .. (VIA_WORD[vt[1]] or "on the app") end
	return line .. ". (" .. plural(n, "woman", "women") .. ".)"
end

------------------------------------------------------------------ your play
function M.your_play()
	local L = life()
	local t = top(L.role, 2)
	if #t == 0 or t[1][2] < 2 then return nil end
	local RG = love.RG
	local s = RG.DYN[t[1][1]].name .. " (" .. plural(math.floor(t[1][2]), "night") .. ")"
	if t[2] and t[2][2] >= 2 then s = s .. ", then " .. RG.DYN[t[2][1]].name:lower() .. " (" .. math.floor(t[2][2]) .. ")" end
	return s
end

------------------------------------------------------------------ what you actually like, against what you go along with
function M.intimacy()
	local L = life()
	if L.nights < 3 then return nil end
	local NI = love.NI
	local function names(list) local o = {}; for _, x in ipairs(list) do table.insert(o, ((NI.BY[x[1]] and NI.BY[x[1]].name) or x[1]):lower()) end; return table.concat(o, ", ") end
	local his, hers = top(L.place.his, 2), top(L.place.hers, 2)
	local out = {}
	if #his > 0 then table.insert(out, { "What you choose", names(his):gsub("^%l", string.upper) }) end
	if #hers > 0 then table.insert(out, { "What you go along with", names(hers):gsub("^%l", string.upper) .. " (her idea)" }) end
	local free = L.raw.his + L.prot.his
	if free >= 2 then
		local share = L.raw.his / free
		table.insert(out, { "Protection, when it's up to you", share >= 0.65 and "You'd rather go without" or (share <= 0.3 and "You're careful" or "Depends on the night") })
	end
	if L.prot.hers + L.raw.hers >= 2 then
		table.insert(out, { "When she decides", L.prot.hers >= L.raw.hers and "She usually insists on protection" or "She usually wants it without" })
	end
	-- the honest note: if most of your nights were her call, your taste is still a mystery
	local hn = 0; for _, v in pairs(L.place.hers) do hn = hn + v end
	if hn > L.nights * 0.6 then table.insert(out, { "The truth", "Most of your nights have been her idea. What you'd choose is still mostly unknown." }) end
	return out
end

------------------------------------------------------------------ how you're seen, against how you are
function M.seen_vs_real()
	local s = st()
	local RG = love.RG
	local seeing, cons, ncons, verdicts = 0, 0, 0, {}
	local care, heat = 0, 0
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage == "dating" or h.stage == "exclusive" then
			seeing = seeing + 1
			if (h.cons_n or 0) >= 2 then cons = cons + (h.cons or 60); ncons = ncons + 1 end
			if RG.knows(h, "verdict") then local v = RG.verdict(w, h); verdicts[v] = (verdicts[v] or 0) + 1 end
		end
		care = care + (h.dates or 0) + (h.talks or 0)
		heat = heat + (h.nights or 0)
	end
	local _, seen_t = love.his_view()
	local tv = top(verdicts, 1)[1]
	local seen = (tv and RG.VERDICT[tv[1]]) or (seen_t and ("Word is, " .. seen_t)) or nil
	if not seen and seeing == 0 then return nil end
	local truths = {}
	if seeing >= 2 then table.insert(truths, "you're seeing " .. seeing .. " women") end
	if ncons > 0 then
		local c = cons / ncons
		table.insert(truths, c >= 75 and "you answer within a week or two" or (c >= 50 and "you're mostly there when it counts" or "you leave them waiting for weeks"))
	end
	if care + heat >= 6 then
		local r = care / math.max(1, care + heat)
		table.insert(truths, r >= 0.6 and "you put in the dates and the talks" or (r <= 0.35 and "it's mostly nights" or "it's half romance, half bedroom"))
	end
	local mine = love.his_view()
	return { seen = seen or "They're still making up their minds", real = (#truths > 0 and (table.concat(truths, "; "):gsub("^%l", string.upper)) or "Not enough to go on yet"), self = mine }
end

------------------------------------------------------------------ your record
local function ended_by(h)
	local why = h.why or ""
	if why:find("You ended") then return "you" end
	if why:find("cheat") then return "cheat" end
	if why ~= "" then return "her" end
end
function M.record()
	local s = st()
	local n, longest, total, nrel, you, her, cheat, back = 0, 0, 0, 0, 0, 0, 0, 0
	local lw
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.since then
			n = n + 1
			local len = ((h["until"] or sim.sidx()) - h.since)
			if len > longest then longest, lw = len, w end
			total = total + len; nrel = nrel + 1
			if h.stage ~= "dating" and h.stage ~= "exclusive" then
				local e = ended_by(h)
				if e == "you" then you = you + 1 elseif e == "cheat" then cheat = cheat + 1 elseif e == "her" then her = her + 1 end
			end
		end
	end
	if n == 0 then return nil end
	return { n = n, longest = longest, longest_w = lw, avg = total / nrel, you = you, her = her, cheat = cheat, back = back }
end
-- how you attach, from how you've actually behaved
function M.attachment()
	local r = M.record()
	if not r or r.n < 3 then return nil end
	local s = st()
	local cons, nc = 0, 0
	for _, w in ipairs(W.list) do local h = s.her[w.id]; if (h.cons_n or 0) >= 2 then cons = cons + h.cons; nc = nc + 1 end end
	local c = nc > 0 and cons / nc or 60
	if r.avg >= 6 and c >= 60 then return "Secure: you stay, and you show up." end
	if r.you >= r.her + 2 or c < 45 then return "Avoidant: you leave before it gets too real, or stop answering." end
	if c >= 75 and r.her > r.you then return "Anxious: you show up every time, and they still leave." end
	if r.cheat >= 2 then return "Restless: one woman is never quite enough." end
	return "Still forming."
end
-- what the women who left would say about you
function M.exes()
	local s = st()
	local out = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.since and h.stage ~= "dating" and h.stage ~= "exclusive" and h.why then
			local e = ended_by(h)
			local k = 0; for i = 1, #w.id do k = k + w.id:byte(i) end
			local function one(t) return t[k % #t + 1] end
			local q
			if e == "cheat" then q = one({ "\"He cheated. Don't let the smile fool you.\"", "\"Ask him how many of us there were. He won't know.\"", "\"Charming. Also a liar. Both things are true.\"" })
			elseif e == "you" then q = (h.affection or 0) >= 60 and one({ "\"He walked away just when I'd decided he was the one.\"", "\"He left. I still don't know why.\"", "\"I'd have stayed forever. He didn't want forever.\"" })
				or one({ "\"He ended it. Honestly? Fair.\"", "\"We wanted different things. He said it first.\"", "\"No hard feelings. Mostly.\"", "\"He was kind about it. That almost made it worse.\"" })
			elseif (h.why or ""):find("married") or (h.why or ""):find("family") then q = one({ "\"I needed someone who'd marry me. He was never going to.\"", "\"My parents found someone. He didn't fight for me.\"" })
			elseif (h.why or ""):find("detour") then q = "\"He was a beautiful detour. That's all he was meant to be.\""
			elseif (h.why or ""):find("drift") then q = one({ "\"I couldn't change him. I stopped trying.\"", "\"He was never going to be more. I made my peace.\"" })
			else q = one({ "\"It just stopped working.\"", "\"He was never really there.\"", "\"Good man. Wrong time.\"" }) end
			table.insert(out, { w.first, q })
		end
	end
	while #out > 3 do table.remove(out, 1) end
	return out
end
-- does the profile tell the truth?
function M.profile_honesty()
	local s = st()
	local p = s.player
	local says = ({ "casual", "long", "marriage", "friends", "fwb", "unsure" })[p.looking]
	local light, serious = 0, 0
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.since then
			local r = love.rel(h)
			if r == "fwb" or r == "casual" then light = light + 1 elseif r == "exclusive" or r == "livein" or r == "engaged" or r == "married" then serious = serious + 1 end
		end
	end
	if light + serious < 3 then return nil end
	if (says == "long" or says == "marriage") and light > serious * 2 then return "Your profile says " .. (says == "long" and "long-term" or "marriage") .. ". You've had " .. light .. " flings and " .. serious .. " serious relationships." end
	if (says == "casual" or says == "fwb") and serious > light then return "Your profile says you want it light. You keep falling into serious relationships (" .. serious .. ")." end
	return "Your profile tells the truth about you."
end
function M.money_on_love()
	local L = life()
	local t = (L.gifts or 0) + (L.dates or 0)
	if t <= 0 then return nil end
	return sim.money(t) .. " (" .. sim.money(L.gifts or 0) .. " on gifts, " .. sim.money(L.dates or 0) .. " on dates)"
end
function M.style_line()
	local s = st()
	local care, heat = 0, 0
	for _, w in ipairs(W.list) do local h = s.her[w.id]; care = care + (h.dates or 0) + (h.talks or 0); heat = heat + (h.nights or 0) end
	if care + heat < 6 then return nil end
	local r = care / (care + heat)
	return r >= 0.65 and "Candlelight first. You court them." or (r <= 0.35 and "Straight to the bedroom. Dinner is optional." or "Even-handed: a date, then a night.")
end

return M
