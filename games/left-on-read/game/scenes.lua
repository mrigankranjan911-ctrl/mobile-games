-- Nights with texture (1.9, owner). Every night is a short scene: how she arrives, how you meet her, the fade,
-- and the after, which you choose. The spark wears with sameness: some women want fire and get bored of the
-- same night twice; others turn sameness into comfort. Nights have consequences: a text the next morning, her
-- requests for next time, a cost at work when there are too many. The after feeds her heart; the night her pull.
-- Fade-to-black throughout: what she does, wears and says, never the act.
local sim = require("game.sim")
local W = require("game.women")
local J = require("game.johari")
local M = {}
local love
function M.bind(l) love = l end
local function st() return sim.state() end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function chance(p) return math.random() < p end
local function pick(t) return t[math.random(#t)] end
local function rnd(a, b) return math.random(a, b) end

------------------------------------------------------------------ the scene
M.ARRIVE = {
	mine = {
		"She came straight from the office, laptop bag still on her shoulder, and dropped it at your door like it had insulted her.",
		"She texted \"downstairs\" at 10:40 and was at your door before you'd found your keys.",
		"She brought a bottle of wine and a toothbrush, and pretended not to have brought the toothbrush.",
		"She arrived in a kurta and jhumkas, as if from a family dinner. She was. She'd left early.",
	},
	hers = {
		"She opened the door barefoot, hair still wet, the flat smelling of something she'd cooked for you.",
		"Her flatmate was out. She'd lit every candle she owned to make the point.",
		"She buzzed you up and left the door open a crack. Music playing. No hello.",
		"She answered in an oversized T-shirt and a look that said dinner could wait.",
	},
	marital = {
		"His car wasn't in the drive. She'd sent the maid home early and left the gate unlocked.",
		"She met you at the door in a silk robe, the wedding photos watching from the hall.",
		"Every light was off but one. She led you up the stairs without a word.",
		"His slippers were by the door. She stepped over them like they weren't there.",
	},
	parents = {
		"Her parents' car had barely turned the corner when she sent a single word: \"Now.\"",
		"She let you in through the back gate, finger to her lips, giggling like she was seventeen again.",
		"Her childhood room: trophies, a poster from college, a lock she'd never had a reason to use until now.",
		"She'd told her parents she was studying. She was, in a way.",
	},
	hotel = {
		"She was already in the suite when you arrived, robe on, room service on the table, city lights behind her.",
		"She arrived in a black dress and sunglasses at nine at night, and checked in under a name that wasn't hers.",
		"The do-not-disturb sign was on the door before you'd put your bag down.",
		"She'd ordered champagne and was halfway through the first glass. \"You're late. Catch up.\"",
	},
	risky = {
		"The terrace door, the stairwell, a city asleep below. She pulled you into the shadow by your collar.",
		"Her car, a quiet lane in Lodhi, the engine ticking as it cooled. Her hand on your knee.",
		"The office after hours. Her floor was dark. She'd kept her access card.",
		"A friend's party, a locked bathroom, music thudding through the wall.",
	},
	house = {
		"You cooked together. She burnt the rotis and blamed you, and did the dishes in your shirt.",
		"She'd laid the table for two and lit a diya, like it was a Sunday in a home you shared.",
		"She came with groceries and an apron and refused all help, then sat on the counter and supervised.",
		"Dinner, a film you half watched, her feet in your lap. Like you'd been married for years.",
	},
}
M.MEET = {
	charge = { "She didn't let you say hello. She pushed you back against the door and took over.", "She told you exactly what she wanted, and what you'd do about it." },
	cared = { "She wanted to be held first. A long time, before anything.", "She curled into you and said, \"Take care of me tonight.\"" },
	adored = { "She made you look at her first. \"Tell me what you see.\"", "She turned slowly in the lamplight. \"Well?\"" },
	transgress = { "She kept glancing at the door, and every time she did, she pulled you closer.", "\"We shouldn't,\" she whispered, already undoing your buttons." },
	seen = { "She left the curtains open. On purpose.", "She wanted to be watched. By you, by the city, by anyone." },
	house = { "She kissed you like a wife who'd missed you all day.", "\"Welcome home,\" she said, and meant it." },
	_ = { "She kissed you like she'd been thinking about it all week.", "Neither of you said much." },
}
M.FADE = {
	"The lamp stayed on. The rest is yours.",
	"Somewhere, a phone buzzed and went ignored.",
	"The city went on without you for a while.",
	"Later, neither of you could say what time it was.",
	"The music ran out. Nobody got up to change it.",
}
-- how the night felt, by the spark
M.SPARK_LINE = {
	fire = { "It felt new. It felt like the first time, again.", "She was hungry for you tonight, and it showed." },
	warm = { "Good. Easy. Like you know each other now.", "Familiar, and still exciting." },
	comfort = { "It's become something like home. She fell asleep with her hand on your chest.", "No fireworks tonight. Something better: ease." },
	flat = { "She seemed a little somewhere else.", "It was nice. Just nice. She noticed it too." },
}

------------------------------------------------------------------ the spark
local FIRE = { WILD = true, SEDUCTIVE = true, BOLD = true }
local COMFORT = { HOMELY = true, SWEET = true, SHY = true }
local function kind(w, h)
	local j = J.of(w)
	local r = love.role(w, h)
	if r == "wifey" or r == "jaan" or j.drive == "house" or j.drive == "cared" then return "comfort" end
	if j.drive == "transgress" or j.drive == "seen" or j.drive == "charge" or r == "trouble" then return "fire" end
	for _, t in ipairs(w.traits) do if FIRE[t] then return "fire" elseif COMFORT[t] then return "comfort" end end
	return "mixed"
end
M.kind = kind
function M.spark_word(h, w)
	local sp = h.spark or 70
	if sp >= 75 then return "On fire", "fire" end
	if sp >= 45 then return "Warm", "warm" end
	if (h.comfort or 0) >= 40 then return "Comfortable", "comfort" end
	return "Going flat", "flat"
end
-- each night: the same night again, or something new?
local function spark_night(w, h, protect, loc)
	local sig = loc .. (protect and "p" or "r") .. (love.role(w, h) or "")
	local same = h.last_sig == sig
	local k = kind(w, h)
	h.spark = h.spark or 70
	if same then
		h.same_n = (h.same_n or 0) + 1
		if k == "fire" then h.spark = h.spark - 9
		elseif k == "comfort" then h.spark = h.spark - 2; h.comfort = clamp((h.comfort or 0) + 6, 0, 100)
		else h.spark = h.spark - 5; h.comfort = clamp((h.comfort or 0) + 2, 0, 100) end
	else
		h.same_n = 0
		h.spark = h.spark + (k == "fire" and 8 or 5)
	end
	h.spark = clamp(h.spark, 0, 100)
	h.last_sig = sig
	-- the night feeds her pull; the spark decides how much
	local _, mood = M.spark_word(h, w)
	if mood == "fire" then h.pull = clamp((h.pull or 0) + 2, 0, 100)
	elseif mood == "warm" then h.pull = clamp((h.pull or 0) + 1, 0, 100)
	elseif mood == "comfort" then h.affection = clamp(h.affection + 1, 0, 100)
	elseif k == "fire" then h.affection = clamp(h.affection - 2, 0, 100) end
	return mood
end
-- a season apart: absence does what absence does
function M.season(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if (h.stage == "dating" or h.stage == "exclusive") and h.spark and (h.nights_s or 0) == 0 then
			h.spark = clamp(h.spark + 6, 0, 100)
		end
	end
end

------------------------------------------------------------------ one night, start to finish
function M.night(w, h, protect, loc, first, o)
	o = o or {}
	local s = st()
	local j = J.of(w)
	local wk = M.week_nights(s)
	local mood = spark_night(w, h, protect, loc)
	local parts = {}
	table.insert(parts, pick(M.ARRIVE[loc] or M.ARRIVE.mine))
	-- her voice line already says how she met you; keep it to one screen
	if not o.voice then
		local meet = M.MEET[j.drive] or M.MEET._
		if J.known(h).drive or chance(0.5) then table.insert(parts, pick(meet)) else table.insert(parts, pick(M.MEET._)) end
	end
	if (o.extra or 0) < 2 or not o.voice then table.insert(parts, pick(M.FADE)) end
	if not first and (o.extra or 0) < 2 then table.insert(parts, pick(M.SPARK_LINE[mood])) end
	-- did you give her what she asked for last time?
	local req = h.req_next
	local granted = req and loc == req.loc
	if granted then
		h.req_next = nil
		h.spark = clamp((h.spark or 70) + 10, 0, 100)
		h.affection = clamp(h.affection + 3, 0, 100)
		table.insert(parts, "She'd asked for this. You remembered. She hasn't stopped smiling.")
		h.cons = clamp((h.cons or 60) * 0.8 + 20, 0, 100)     -- she asked, you delivered
	end
	-- too many late nights: work notices
	if (h.nights_s or 0) >= 4 or wk >= 3 then
		s.player.perf = math.max(0, (s.player.perf or 0) - 0.25)
		table.insert(parts, "Another late one. You'll feel it at work tomorrow.")
	end
	s.nights_wk = (s.nights_wk or 0) + 1
	-- the after is yours to choose
	s.after_night = { id = w.id }
	-- the next morning, a text
	h.morning = M.morning(w, h, loc, mood)
	-- and sometimes she asks for something new next time
	if not h.req_next and not granted and chance(0.25) then M.ask_next(w, h, loc) end
	-- keep the whole night to one screen: the arrival always, then whatever still fits
	if o.used then
		local keep, n = {}, o.used
		for i, t in ipairs(parts) do
			if i == 1 or n + #t + 2 <= 620 then table.insert(keep, t); n = n + #t + 2 end
		end
		parts = keep
	end
	return table.concat(parts, "\n\n")
end
function M.week_nights(s)
	if s.nights_tick ~= s.tick then s.nights_tick, s.nights_wk = s.tick, 0 end
	return s.nights_wk or 0
end

------------------------------------------------------------------ the after
M.AFTER = {
	{ id = "talk", label = "Hold her and talk till it's light" },
	{ id = "sleep", label = "Fall asleep wrapped around her" },
	{ id = "go", label = "Get up and go before morning" },
}
local AFTER_LINE = {
	talk = { "She told you about her sister, her first heartbreak, the job she really wants. You told her things you'd never said out loud.", "You talked until the birds started. She knows you better now. You know her." },
	sleep = { "You woke at seven with her hair in your face and her leg over yours. Neither of you moved.", "She slept like she hadn't in weeks." },
	go = { "You dressed in the dark. She pretended to be asleep.", "You were home by three. Clean, quick, and a little empty." },
	go_light = { "\"Go,\" she said, smiling, already half asleep. \"I like my bed to myself.\"" },
	go_hurt = { "She didn't say anything when you left. That said enough." },
}
function M.after_choose(id, how)
	local w, h = W.by_id[id], love.h(id)
	local s = st()
	s.after_night = nil
	local k = kind(w, h)
	if how == "talk" then
		h.affection = clamp(h.affection + 3, 0, 100)
		if love.RG then love.RG.learn(h, 4) end
		sim.gain("stress", -2)
		return pick(AFTER_LINE.talk)
	elseif how == "sleep" then
		h.affection = clamp(h.affection + 1, 0, 100)
		sim.gain("stress", -4)
		return pick(AFTER_LINE.sleep)
	end
	-- leaving: fine with a woman who wants it light, a wound for one who wants more
	s.player.perf = (s.player.perf or 0) + 0.25
	local serious = w.wants == "long" or w.wants == "marriage" or k == "comfort"
	if serious then
		h.affection = clamp(h.affection - 3, 0, 100)
		return pick(AFTER_LINE.go) .. " " .. pick(AFTER_LINE.go_hurt)
	end
	if k == "fire" then h.pull = clamp((h.pull or 0) + 1, 0, 100) end
	return pick(AFTER_LINE.go_light)
end

------------------------------------------------------------------ the morning, and next time
local MORNING = {
	fire = { "Still thinking about last night. Dangerous thing to do in a meeting.", "I can still feel you. Unfair.", "When can you do that again? Asking for me." },
	warm = { "Good morning. Last night was lovely.", "Woke up smiling. Your fault.", "You left your watch here. Come get it. Or don't, and come anyway." },
	comfort = { "Made chai for two out of habit. Come back.", "My bed smells like you. I'm not washing the sheets.", "Last night felt like home." },
	flat = { "Thanks for last night.", "Got home okay?", "Long day today. Talk later." },
}
local MORNING_ROLE = {
	mommy = "Mummy's still smiling about last night. Did baby eat breakfast?",
	princess = "Your princess woke up wanting more, daddy.",
	wifey = "Good morning, hubby. I already miss our bed.",
	boss = "Performance review: exceeds expectations. Same time next week.",
	trouble = "We nearly got caught. Let's do it again.",
	queen = "Your queen is pleased. You may call me at noon.",
	yaar = "Yaar. Last night. Ten out of ten. Breakfast?",
}
function M.morning(w, h, loc, mood)
	local r = love.role(w, h)
	if r and MORNING_ROLE[r] and chance(0.5) then return MORNING_ROLE[r] end
	return pick(MORNING[mood] or MORNING.warm)
end
-- the next slot, her morning text arrives
function M.tick(s)
	for _, w in ipairs(W.list) do
		local h = s.her[w.id]
		if h.morning then love.notify(w, love.with_nick(h, h.morning)); h.morning = nil end
		-- her request for next time runs out after about three weeks
		if h.req_next and (s.tick or 0) > h.req_next.by then
			h.req_next = nil
			h.affection = clamp(h.affection - 2, 0, 100)
			h.cons = clamp((h.cons or 60) * 0.85, 0, 100)
		end
	end
end
-- what she'd like next time: somewhere she wants, or somewhere new
local ASK_LINE = {
	hotel = "Next time, take me to a hotel. A proper one.", hers = "Next time, come to mine. I'll cook.", mine = "Next time, your place. I want to see where you live properly.",
	risky = "Next time, somewhere we could get caught.", house = "Next time, let's play house. Dinner, the works.", parents = "My parents are away next month. Come over.",
	marital = "He's in Dubai at the end of the month. Come to the house.",
}
function M.ask_next(w, h, loc)
	local opts = {}
	for _, o in ipairs(love.places(w.id)) do if o.id ~= loc and not o.blocked and ASK_LINE[o.id] then table.insert(opts, o) end end
	if #opts == 0 then return end
	local pickd
	for _, o in ipairs(opts) do if o.tag == "what she wants" then pickd = o end end
	pickd = pickd or opts[math.random(#opts)]
	h.req_next = { loc = pickd.id, by = (st().tick or 0) + 3 }
	h.morning = (h.morning and (h.morning .. " ") or "") .. ASK_LINE[pickd.id]
end

return M
