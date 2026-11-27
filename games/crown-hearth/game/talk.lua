-- Conversation scenes: the NPC opens on a topic, you answer in one of three tones.
-- Each temperament loves one tone, likes one and hates one. Reactions teach you who they are.
local sim = require("game.sim")
local D = require("game.data")

local M = {}

local OPEN = {
	work = {
		"Long day. Being a {prof} wears on a person.",
		"You'd not believe the week I've had. Everyone wants something from a {prof}.",
		"Some days I wonder why I ever became a {prof}.",
	},
	value = {
		wealth = "Coin makes the world turn. Anyone who says otherwise has plenty of it.",
		honour = "A person's word is all they truly own. Don't you think?",
		faith = "I lit a candle at the chapel this morning. Do you ever pray?",
		freedom = "Some days I want to walk out of the Vale and never look back.",
		family = "My family drives me mad. I'd die for every one of them.",
		power = "The ones in the castle decide everything for the rest of us. That should change.",
		learning = "I've been reading about the old kings of the Vale. Fascinating, really.",
		courage = "They say there's a troll under Kingsbridge. I'd like to see it for myself.",
	},
	news = {
		"Have you heard about the grey sigils? Burning eyes, painted on doors. Gives me chills.",
		"Ashfall's men were seen on the east road again. Nobody sleeps easy.",
		"The harvest looks thin this year. Prices will climb, you'll see.",
		"There was a fight at the Goose last night. Chairs everywhere.",
	},
	you = {
		"So. What brings someone like you to the Vale?",
		"I've heard your name around. Are the stories true?",
		"You look like you're carrying something heavy. What is it?",
	},
	flirt = {
		"You keep finding reasons to talk to me. I'm starting to notice.",
		"It's warm in here tonight, isn't it? Or is it just you?",
		"Tell me something about yourself no one else knows.",
	},
}

local REPLY = {
	kind = { "That sounds hard. I'm glad you told me.", "You deserve an easier time of it.", "I'm here, if you want to talk it through.",
		you = "I'm looking for somewhere to belong. Maybe here.", flirt = "I like you. It's that simple." },
	witty = { "Then we should both run away and become pirates.", "I'll trade you my troubles for yours, sight unseen.", "If it helps, my week involved a goat. Don't ask.",
		you = "Mostly the ale. Partly the company.", flirt = "Careful. I might start reading too much into that." },
	bold = { "Then do something about it. I'll help.", "Life's short. Take what you want from it.", "Point me at whoever's causing trouble.",
		you = "To make my name. Remember it.", flirt = "Then let's stop pretending and see where this goes." },
	flattering = { "Someone as capable as you? I don't believe it.", "The Vale is lucky to have you.", "You make it all look effortless.",
		you = "I'd heard the people here were remarkable. I see it's true.", flirt = "Everyone here pales next to you." },
	sincere = { "Honestly? I feel the same, more often than I admit.", "I don't have an answer. But I understand.", "Thank you for being honest with me.",
		you = "I'm not sure yet. I'm still finding out.", flirt = "I've been hoping you'd say something like that." },
}

local REACT = {
	love = { "{first}'s face lights up. \"Yes! Exactly that.\"", "{first} looks at you as if seeing you properly for the first time.", "{first} laughs, warmly and for real." },
	like = { "{first} smiles.", "{first} nods, pleased.", "\"Hm. I like that,\" says {first}." },
	meh = { "{first} nods politely.", "{first} shrugs. \"I suppose.\"", "{first} glances away for a moment." },
	hate = { "{first} frowns. That landed badly.", "\"...Right,\" says {first}, coolly.", "{first}'s smile thins." },
}

local function fill(s, n) return (s:gsub("{prof}", n.prof:lower()):gsub("{first}", n.first)) end

-- Build a new conversation for npc n: returns convo table
function M.start(n)
	local topics = { "work", "value", "news", "you" }
	if sim.compatible(n) and n.attraction >= 35 and (n.status == "flirting" or n.status == "lover" or n.status == "spouse") then
		table.insert(topics, "flirt"); table.insert(topics, "flirt")
	end
	sim.shuffle(topics)
	local c = { npc = n.id, round = 1, rounds = 2, topics = { topics[1], topics[2] ~= topics[1] and topics[2] or topics[3] }, gained = 0, lines = {} }
	M.prepare(c)
	return c
end

function M.prepare(c)
	local n = sim.npc(c.npc)
	local topic = c.topics[c.round]
	local open
	if topic == "value" then open = OPEN.value[n.value]
	else open = sim.pick(OPEN[topic]) end
	c.open = fill(open, n)
	local tones = sim.shuffle({ "kind", "witty", "bold", "flattering", "sincere" })
	c.choices = {}
	for i = 1, 3 do
		local t = tones[i]
		local set = REPLY[t]
		local line = (topic == "you" and set.you) or (topic == "flirt" and set.flirt) or set[math.random(3)]
		table.insert(c.choices, { tone = t, line = line })
	end
end

-- choose reply i: returns reaction text, affection delta, verdict
function M.answer(c, i)
	local n = sim.npc(c.npc)
	local ch = c.choices[i]
	local tm = D.TEMPERAMENTS[n.temperament]
	local verdict = "meh"
	if ch.tone == tm.love then verdict = "love" elseif ch.tone == tm.like then verdict = "like" elseif ch.tone == tm.hate then verdict = "hate" end
	local base = ({ love = 9, like = 5, meh = 1, hate = -6 })[verdict]
	if base > 0 then
		base = base * (1 + sim.stat("cha") * 0.05)
		if sim.has_perk("silver_tongue") then base = base * 1.3 end
	end
	local delta = math.floor(base + 0.5)
	if c.topics[c.round] == "flirt" and verdict ~= "hate" then
		n.attraction = sim.clamp(n.attraction + (verdict == "love" and 6 or 3), 0, 100)
	end
	sim.add_affection(n, delta)
	if ch.tone == "sincere" and verdict ~= "hate" then n.trust = sim.clamp(n.trust + 3, 0, 100) end
	n.known[ch.tone] = verdict
	c.gained = c.gained + delta
	local react = fill(sim.pick(REACT[verdict]), n)
	return react, delta, verdict
end

function M.next_round(c)
	c.round = c.round + 1
	if c.round > c.rounds then return false end
	M.prepare(c)
	return true
end

function M.finish(c)
	local n = sim.npc(c.npc)
	n.trust = sim.clamp(n.trust + 2, 0, 100)
	if n.talk_week ~= sim.state().week then sim.gain_xp(2) end
	n.talk_week = sim.state().week
	n.seen_week = sim.state().week
	if n.trust >= 55 and not n.secret_known and math.random() < 0.4 then
		n.secret_known = true
		n.trust = sim.clamp(n.trust + 5, 0, 100)
		return "Before you part, " .. n.first .. " lowers their voice and admits they " .. n.secret .. "."
	end
	return nil
end

-- What you've learned about how someone likes to be spoken to
function M.known_text(n)
	local parts = {}
	for _, t in ipairs(D.TONES) do
		local v = n.known[t]
		if v == "love" then table.insert(parts, "loves " .. t)
		elseif v == "like" then table.insert(parts, "likes " .. t)
		elseif v == "hate" then table.insert(parts, "hates " .. t) end
	end
	if #parts == 0 then return "Talk more to learn how they like to be spoken to." end
	return "In conversation: " .. table.concat(parts, ", ") .. "."
end

return M
