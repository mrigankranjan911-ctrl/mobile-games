-- Her life goes on (1.8, owner): career (a promotion, a layoff, a new job, her own startup), family (rishta
-- pressure, a parent in hospital, her sister's wedding) and her friends (a falling-out, a new flatmate, a friend's
-- engagement). Each sets her mood for a season or two, and some ask something of you. Every woman has a life;
-- you only hear about the ones you're in touch with.
local sim = require("game.sim")
local W = require("game.women")
local M = {}
local love
function M.bind(l) love = l end
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end
local function rnd(a, b) return math.random(a, b) end
local SERIOUS = { long = true, marriage = true }

M.MOOD = {
	flying = { name = "Flying high", good = true },
	low = { name = "Low", bad = true },
	stressed = { name = "Stretched thin", bad = true },
	worried = { name = "Worried sick", bad = true },
	pressured = { name = "Under family pressure", bad = true },
	happy = { name = "Happy", good = true },
	hurt = { name = "Hurting", bad = true },
	restless = { name = "Restless" },
}

-- each: who it can happen to, how often a year, her mood and for how long, what she says, and what it asks of you
M.EVENTS = {
	{ id = "promo", cat = "career", rate = 0.12, ok = function(w) return w.age >= 23 and not (w.work or ""):find("student") end,
		mood = "flying", len = 1, line = "%s got promoted. She's flying.", text = "I got it! The promotion! Come celebrate with me?", ask = "date" },
	{ id = "layoff", cat = "career", rate = 0.04, ok = function(w) return w.age >= 23 and not (w.work or ""):find("student") and not (w.work or ""):find("Chief") end,
		mood = "low", len = 2, line = "%s was laid off. She's taking it hard.", text = "They let me go. Twenty of us, in one meeting. Can you call me?", ask = "talk", support = true },
	{ id = "switch", cat = "career", rate = 0.08, ok = function(w) return w.age >= 24 and not (w.work or ""):find("student") end,
		mood = "stressed", len = 1, line = "%s started a new job. Long days, new people.", text = "New job, new everything. I'm exhausted. Tell me something nice." },
	{ id = "founder", cat = "career", rate = 0.015, ok = function(w) return w.age >= 26 and (W.has(w, "DRIVEN") or W.has(w, "BOLD")) end,
		mood = "stressed", len = 3, line = "%s quit her job to start her own company. She's never been busier.", text = "I did it. I quit. I'm building my own thing. I'm terrified.", busy = true },
	{ id = "pressure", cat = "family", rate = 0.15, ok = function(w) return w.status ~= "married" and w.age >= 24 and not require("game.stories").foreign(w) end,
		mood = "pressured", len = 2, line = "%s's family has started looking for a match for her, seriously this time.", text = "My mother has started sending me biodatas. Every. Single. Day.", fuse = true },
	{ id = "parent", cat = "family", rate = 0.04, ok = function(w) return w.age >= 26 end,
		mood = "worried", len = 1, line = "%s's father is in hospital. She's spending every evening there.", text = "Papa's in hospital. I'm okay. I'm not okay. Can you call?", ask = "talk", support = true, away = true },
	{ id = "wedding", cat = "family", rate = 0.1, ok = function(w) return w.age >= 21 end,
		mood = "happy", len = 1, line = "%s's sister is getting married. The whole family's in it.", text = "My sister's wedding is in two weeks. Come as my plus-one? Everyone will be there.", ask = "plusone" },
	{ id = "fallout", cat = "social", rate = 0.06, ok = function(w) return true end,
		mood = "hurt", len = 1, line = "%s fell out with her best friend. She won't say what about.", text = "I'm not talking to my best friend. I need someone on my side.", ask = "talk", support = true },
	{ id = "flatmate", cat = "social", rate = 0.06, ok = function(w) return w.status ~= "married" and w.age <= 32 end,
		mood = "restless", len = 1, line = "%s has a new flatmate. She's still deciding if she likes her.", text = "New flatmate. She labels her food. I'm going to lose my mind." },
	{ id = "engaged", cat = "social", rate = 0.1, ok = function(w) return w.status ~= "married" and w.age >= 24 end,
		mood = "restless", len = 1, line = "%s's closest friend just got engaged. She's happy for her. Mostly.", text = "Priya got engaged. I'm so happy for her. I cried in the bathroom for ten minutes. Happy tears. Mostly.", fuse = true },
}
M.BY = {}
for _, e in ipairs(M.EVENTS) do M.BY[e.id] = e end

local function in_touch(h) return h.stage == "dating" or h.stage == "exclusive" or (h.stage == "matched" and (h.exch or 0) >= 2) end
function M.mood(h) if h.lmood and sim.sidx() <= h.lmood.till then return h.lmood.id, M.MOOD[h.lmood.id] end end

function M.season(s)
	local out = {}
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.stage ~= "gone" and W.has_photos(w) then
			if h.lmood and sim.sidx() > h.lmood.till then h.lmood = nil end
			h.lev = h.lev or {}
			-- at most one thing a season, and nothing twice within a year
			local deck = {}
			for i, e in ipairs(M.EVENTS) do deck[i] = e end
			for _, e in ipairs(sim.shuffle(deck)) do
				if e.ok(w) and sim.sidx() - (h.lev[e.id] or -99) >= 6 and chance(e.rate / 6) then
					h.lev[e.id] = sim.sidx()
					h.lmood = { id = e.mood, till = sim.sidx() + e.len - 1, ev = e.id }
					if in_touch(h) then
						table.insert(out, string.format(e.line, w.first))
						M.notify(w, h, e)
					end
					if e.busy then h.busy_until = sim.sidx() + 2 end
					if e.fuse and SERIOUS[w.wants] then h.fuse = (h.fuse or 0) + 10 end
					break
				end
			end
		end
	end
	return out
end
-- she tells you, and maybe asks for something
function M.notify(w, h, e)
	love.notify(w, e.text)
	if (h.stage == "dating" or h.stage == "exclusive") and e.ask and not h.inv and not h.ask then
		h.inv = { k = e.ask, from = sim.sidx(), t = e.text, life = e.id }
	end
end
-- her mood colours a date or a night
function M.date_mod(h)
	local id, m = M.mood(h)
	if not m then return 0 end
	return m.good and 3 or (m.bad and -2 or 0)
end

------------------------------------------------------------------ her sister's wedding: going as her plus-one
M.PLUSONE_COST = 15000
function M.plusone(id, yes)
	local w, h = W.by_id[id], love.h(id)
	local p = st().player
	if not yes then
		h.affection = clamp(h.affection - 5, 0, 100)
		return false, "\"Fine. I'll tell everyone you're busy.\" She didn't sound fine."
	end
	if p.money < M.PLUSONE_COST then return false, "You can't afford a wedding gift right now (" .. sim.money(M.PLUSONE_COST) .. ")." end
	p.money = p.money - M.PLUSONE_COST
	sim.spend_evening(1)
	h.affection = clamp(h.affection + 7, 0, 100)
	h.met_family = true
	local web = love.WEB and love.WEB.on_meet(id, "family")
	local line = "You danced at her sister's sangeet, touched her grandmother's feet, and survived three uncles asking what you earn. Her mother watched you all night."
	if w.status == "married" then line = "Her husband was there too. You were \"a friend from work\". She held your eye across the mandap for a second too long." end
	return true, line .. (web and ("\n\n" .. web) or "")
end

return M
