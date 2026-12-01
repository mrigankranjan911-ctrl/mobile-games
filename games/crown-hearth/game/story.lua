-- The Ashfall Conspiracy: year-one main story. Installs hooks into game.sim.
local sim = require("game.sim")
local D = require("game.data")

local M = {}

local CH = {
	{ title = "Ash in the Water", week = 2, level = 1,
	  intro = "Rosalind, keeper of the Gilded Goose, waves you over. Three of her salt barrels vanished in the night, and someone painted a grey sigil - a burning eye - on the mill door.\n\n\"The Watch won't bother with the likes of me,\" she says. \"But you might.\"",
	  steps = {
		{ kind = "talk", role = "innkeeper", obj = "Talk to Rosalind at the Gilded Goose",
		  text = "\"The cart tracks lead east, into Hollow Wood,\" Rosalind whispers. \"Smugglers use the old charcoal camp. Be careful.\"" },
		{ kind = "fight", loc = "forest", foe = "bruiser", name = "Smuggler boss", tier = 2, obj = "Find the smugglers' camp in Hollow Wood",
		  pre = "Among the trees you find the stolen barrels - and the men who took them." },
		{ kind = "talk", role = "captain", obj = "Report to Captain Grisha (castle gate, market or guild)",
		  text = "Grisha turns the grey sigil over in her scarred hands. \"The Burning Eye. Ashfall's mark. Those dogs were selling salt to the Duke's men.\" She studies you. \"Good work. I'll remember it.\"" },
	  },
	  reward = { xp = 70, renown = 8, coin = 40, respect = { captain = 15 } } },
	{ title = "The Burning Eye", week = 6, level = 3,
	  intro = "At dawn the chapel bell rings wildly. The same burning-eye sigil has been daubed across the chapel doors in ash.\n\nSister Nimue is asking for you.",
	  steps = {
		{ kind = "talk", role = "priestess", obj = "Speak with Sister Nimue at the chapel",
		  text = "\"There is a ruin in Hollow Wood, older than the Vale,\" Nimue says. \"Someone holds rites there. Ashen rites. Please - find out who.\"" },
		{ kind = "fight", loc = "forest", foe = "cultist", name = "Ashen cult leader", tier = 2, obj = "Search the old ruin in Hollow Wood",
		  pre = "Hooded figures chant around a black stone idol. One turns - a red-masked face - and draws a knife." },
		{ kind = "choice", obj = "Decide the fate of the ashen idol",
		  text = "The cultists scatter. Their idol hums with a cold, ugly power.",
		  options = {
			{ label = "Smash it", text = "Stone cracks; the hum dies. The faithful of the Vale bless your name.", effect = "faith" },
			{ label = "Keep it to study", text = "You wrap it in sackcloth. Its whispers sharpen your mind. (+1 Intellect)", effect = "learning" },
		  } },
	  },
	  reward = { xp = 90, renown = 10, coin = 30, respect = { priestess = 15 } } },
	{ title = "The Baroness's Summons", week = 10, level = 5, rank = 2,
	  intro = "A rider in Thornmere red finds you. \"Her Ladyship the Baroness has heard of the Burning Eye - and of you. You are summoned to the castle.\"",
	  steps = {
		{ kind = "talk", role = "ruler", obj = "Answer the summons at Thornmere Castle",
		  text = "Isolde Thornmere studies you from her carved chair. \"Ashfall bleeds my roads. A wagon of silver leaves tomorrow, and I trust no one. Guard it through Hollow Wood.\"" },
		{ kind = "fight", loc = "forest", foe = "mercenary", name = "Ashfall raider captain", tier = 3, obj = "Guard the silver wagon through Hollow Wood",
		  pre = "Arrows hiss from the trees. Ashfall's raiders want the Baroness's silver." },
		{ kind = "talk", role = "ruler", obj = "Report back to the Baroness",
		  text = "\"The silver arrived. Every coin.\" The Baroness almost smiles. Then it fades. \"Someone told Ashfall which road it would take. Someone close to me.\"" },
	  },
	  reward = { xp = 120, renown = 14, coin = 80, respect = { ruler = 20 } } },
	{ title = "A Traitor at Court", week = 16, level = 7,
	  intro = "The Baroness asks you, quietly, to find her traitor. Three people knew the wagon's road: Steward Maren Crane, the court mage Caelan Nightvale, and young Lord Aldric Vance. Captain Grisha may know more.",
	  steps = {
		{ kind = "clues", obj = "Question Maren, Caelan, Aldric and Grisha" },
		{ kind = "accuse", loc = "castle", obj = "Name the traitor before the Baroness (castle)" },
	  },
	  reward = { xp = 160, renown = 0, coin = 60 } },
	{ title = "Smoke on the Horizon", week = 26, level = 9,
	  intro = "Smoke rises over the eastern farms. Ashfall's deserters are burning their way toward the Vale, and the farmers are terrified.",
	  steps = {
		{ kind = "rally", loc = "market", obj = "Rally the villagers in the market square" },
		{ kind = "fight", loc = "forest", foe = "deserter", name = "Deserter warlord", tier = 4, obj = "Break the deserters in Hollow Wood",
		  pre = "Their camp is a ring of stolen wagons and burning torches. The warlord steps forward, grinning." },
	  },
	  reward = { xp = 180, renown = 16, coin = 100, item = "amulet_ward" } },
	{ title = "Trial by Combat", week = 36, level = 11,
	  intro = "A herald in ash-grey rides into Thornmere. The Duke of Ashfall claims the Vale by ancient right - and demands trial by combat against his champion.\n\nThe Baroness looks at you.",
	  steps = {
		{ kind = "talk", role = "ruler", obj = "Stand before the Baroness at the castle",
		  text = "\"I will not ask this of you,\" Isolde says quietly. \"I am asking anyway. Fight for the Vale.\"" },
		{ kind = "fight", loc = "castle", foe = "champion", name = "The Ashfall Champion", tier = 5, obj = "Face the Ashfall Champion in the castle yard",
		  pre = "The whole Vale crowds the castle yard. The champion lowers his ash-grey visor and raises a greatsword." },
	  },
	  reward = { xp = 300, renown = 30, coin = 200, item = "ashfall_blade", grant = true } },
}
M.CHAPTERS = CH

local CLUES = {
	-- [suspect first name] = { innocent line, guilty line }
	Maren = { "\"I keep the castle ledgers. The road was written there - anyone with a key could read it. Caelan and Aldric both have keys.\"",
	          "\"The ledger page? I... burned it. For safety. No one else could have seen it, so do stop asking.\"" },
	Caelan = { "\"I scried the road myself to look for ambush, and told only the Baroness. Whoever betrayed us, they did it with ink, not magic.\"",
	           "\"My scrying showed nothing. Nothing at all. Odd, isn't it?\" His sleeves smell faintly of grey incense - Ashfall's incense." },
	Aldric = { "\"I was drunk at the Goose all that night. Ask Rosalind - I owe her for the broken stool.\"",
	           "\"I was at home all night. Alone.\" He won't meet your eyes." },
}
local GRISHA = {
	Maren = "\"A page went missing from the steward's ledger the day before the raid. Maren reported it herself... a week later.\"",
	Caelan = "\"A raven flew east from the mage's tower the night before the raid. I saw it myself.\"",
	Aldric = "\"Young Vance's horse came back lathered that night. Someone rode it hard - east.\"",
}

local function S() return sim.state() end
local function cur() local st = S().story return CH[st.ch], st end

function M.step()
	local ch, st = cur()
	if not ch or st.done_ch == st.ch then return nil end
	return ch.steps[st.step]
end

function M.objective()
	local ch, st = cur()
	if not ch or st.done_ch == st.ch then
		local nxt = CH[(st.ch or 0) + 1]
		if not nxt then return "The Ashfall tale is told." end
		if nxt.rank and S().rank < nxt.rank then return "Next chapter: become an Adventurer." end
		local lv = S().player.level
		if lv < (nxt.level or 1) then return "Next chapter at level " .. nxt.level .. " (you are " .. lv .. ")." end
		return "The next chapter begins soon."
	end
	local s = ch.steps[st.step]
	if s.kind == "clues" then
		local f = st.flags
		local n = (f.clue_Maren and 1 or 0) + (f.clue_Caelan and 1 or 0) + (f.clue_Aldric and 1 or 0) + (f.clue_Grisha and 1 or 0)
		return s.obj .. " (" .. n .. "/4)"
	end
	return s.obj
end

function M.title()
	local ch = cur()
	return ch and ch.title or "Prologue"
end

-- returns intro text if a new chapter starts now
function M.check_new_chapter()
	local st = S().story
	if st.ch > 0 and st.done_ch ~= st.ch then return nil end
	local nxt = CH[st.ch + 1]
	if not nxt then return nil end
	-- chapters open by level, with a short breather after the last one (not by the calendar)
	if st.ch == 0 and S().week < nxt.week then return nil end
	if (S().player.level or 1) < (nxt.level or 1) then return nil end
	if S().week < (st.done_week or 0) + 2 then return nil end
	if nxt.rank and S().rank < nxt.rank then return nil end
	st.ch = st.ch + 1
	st.step = 1
	sim.log("New chapter: " .. nxt.title, "quest")
	return nxt.title, nxt.intro
end

local function advance()
	local ch, st = cur()
	st.step = st.step + 1
	if st.step > #ch.steps then
		st.done_ch = st.ch
		st.done_week = S().week
		local r = ch.reward
		local lines = { "Chapter complete: " .. ch.title }
		sim.add_favour(st.ch >= 5 and 12 or 8); table.insert(lines, "Royal favour up")
		if r.coin then S().coin = S().coin + r.coin; table.insert(lines, "+" .. r.coin .. " coin") end
		if r.renown and r.renown > 0 then sim.gain_renown(r.renown); table.insert(lines, "+" .. r.renown .. " renown") end
		if r.xp then sim.gain_xp(r.xp); table.insert(lines, "+" .. r.xp .. " XP") end
		if r.item then sim.give_item(r.item); table.insert(lines, "Received: " .. D.ITEM_BY_ID[r.item].name) end
		if r.respect then
			for _, n in ipairs(S().npcs) do
				if n.role and r.respect[n.role] then sim.add_respect(n, r.respect[n.role]); sim.add_affection(n, 8) end
			end
		end
		if r.grant then
			st.flags.granted = true
			if S().rank == 3 then S().rank = 4; table.insert(lines, "The Baroness grants you land. You are a Landholder!")
			else table.insert(lines, "The Baroness promises you land once you rise to Retainer.") end
		end
		sim.log("Chapter complete: " .. ch.title, "quest")
		return table.concat(lines, "\n")
	end
	return nil
end

-- talking to someone: returns list of story lines (may be empty)
function M.on_talk(n)
	local s = M.step()
	local out = {}
	if not s then return out end
	local st = S().story
	if s.kind == "talk" and n.role == s.role then
		table.insert(out, s.text or "")
		local done = advance()
		if done then table.insert(out, done) end
	elseif s.kind == "clues" then
		local key = n.first
		if CLUES[key] and n.role == "suspect" and not st.flags["clue_" .. key] then
			local traitor = S().npcs[st.traitor]
			local guilty = traitor and traitor.first == key
			st.flags["clue_" .. key] = true
			table.insert(out, CLUES[key][guilty and 2 or 1])
		elseif n.role == "captain" and not st.flags.clue_Grisha then
			st.flags.clue_Grisha = true
			table.insert(out, GRISHA[S().npcs[st.traitor].first])
		end
		local f = st.flags
		if f.clue_Maren and f.clue_Caelan and f.clue_Aldric and f.clue_Grisha then
			st.step = st.step + 1
			table.insert(out, "You have heard enough. Time to name the traitor before the Baroness.")
		end
	end
	return out
end

-- who has story business here (for highlighting)
function M.wants(n)
	local s = M.step()
	if not s then return false end
	if s.kind == "talk" then return n.role == s.role end
	if s.kind == "clues" then
		local f = S().story.flags
		if n.role == "suspect" then return not f["clue_" .. n.first] end
		if n.role == "captain" then return not f.clue_Grisha end
	end
	return false
end

-- on arrival: returns {kind="fight"|"accuse"|"rally"|"choice", ...} or nil
function M.on_visit(loc)
	local s = M.step()
	if not s then return nil end
	if s.kind == "choice" then return s end
	if s.loc ~= loc then return nil end
	return s
end

function M.start_fight(s)
	local tier = s.tier
	if s.foe == "deserter" and S().story.flags.rallied then tier = 3 end
	-- story foes are a real fight at any level (the rallied militia still softens the deserters)
	local lvl = S().player.level
	local power = math.max(tier * 2 - 1, lvl - ((S().story.flags.rallied and s.foe == "deserter") and 2 or 0))
	sim.start_combat(s.foe, { kind = "story", name = s.name, tier = tier, power = power })
end

function M.fight_won()
	local s = M.step()
	if s and s.kind == "fight" then return advance() or "The way ahead is clear." end
	return ""
end

function M.choose(opt_index)
	local s = M.step()
	local st = S().story
	local text
	-- a second copy of a choice can be queued behind the first: once answered, it is gone
	if not s or (s.kind ~= "choice" and s.kind ~= "accuse" and s.kind ~= "rally") then return "The moment has passed." end
	if s.kind == "choice" then
		local o = s.options[opt_index]
		if o.effect == "learning" then S().player.stats.int = S().player.stats.int + 1 end
		for _, n in ipairs(S().npcs) do if n.met and n.value == o.effect then sim.add_respect(n, 8); sim.add_affection(n, 5) end end
		local done = advance()
		return o.text .. (done and ("\n\n" .. done) or "")
	elseif s.kind == "accuse" then
		local suspects = {}
		for _, n in ipairs(S().npcs) do if n.role == "suspect" then table.insert(suspects, n) end end
		local accused = suspects[opt_index]
		local traitor = S().npcs[st.traitor]
		local ruler
		for _, n in ipairs(S().npcs) do if n.role == "ruler" then ruler = n end end
		if accused == traitor then
			sim.gain_renown(20); sim.add_respect(ruler, 25); sim.add_affection(ruler, 10)
			st.flags.traitor_caught = true
			accused.status = "ex"; accused.alive = false
			text = sim.full_name(accused) .. " goes pale - then breaks. Letters in the Duke's own hand are found in their chambers.\n\nThe Baroness's gaze rests on you a long moment. \"You have my thanks. And my trust.\"\n+20 renown"
		else
			sim.gain_renown(-8); sim.add_respect(ruler, -10)
			accused.grudge = true; sim.add_affection(accused, -60)
			text = sim.full_name(accused) .. " is dragged away protesting their innocence. Two nights later, " .. sim.full_name(traitor) ..
				" vanishes from the castle - riding east, toward Ashfall.\n\nYou named the wrong one. -8 renown"
			traitor.alive = false
		end
		local done = advance()
		return text .. (done and ("\n\n" .. done) or "")
	elseif s.kind == "rally" then
		local ok
		if opt_index == 1 then
			ok = math.random() < 0.3 + sim.eff("cha") * 0.06 + S().renown / 200
			text = ok and "Your words catch like fire. Pitchforks and old swords rise in the square. (+5 renown)" or "They listen, but fear wins. Only a handful will follow you."
		elseif opt_index == 2 then
			if S().coin < 60 then return "You don't have 60 coin.", true end
			S().coin = S().coin - 60; ok = true
			text = "Coin buys spears and courage. A dozen farmers fall in behind you."
		else
			ok = false
			text = "You'll do this alone, then."
		end
		if ok then sim.gain_renown(5); st.flags.rallied = true end
		advance()
		return text
	end
	return ""
end

function M.choice_options()
	local s = M.step()
	if not s then return {} end
	if s.kind == "choice" then
		local o = {}
		for _, x in ipairs(s.options) do table.insert(o, x.label) end
		return o, s.text
	elseif s.kind == "accuse" then
		local o = {}
		for _, n in ipairs(S().npcs) do if n.role == "suspect" then table.insert(o, "Accuse " .. sim.full_name(n)) end end
		return o, "The Baroness waits, flanked by her court. Maren, Caelan and Aldric stand before her. \"Well?\" she says. \"Who sold us to Ashfall?\""
	elseif s.kind == "rally" then
		return { "Give a rousing speech (Charisma)", "Pay for weapons (60 coin)", "Go alone" },
			"Frightened farmers crowd the market square, arguing about whether to flee."
	end
	return {}
end

-- install hooks
sim.story_needs = function(loc)
	local s = M.step()
	if not s then return false end
	if loc == "castle" and (s.loc == "castle" or s.role == "ruler") then return true end
	return false
end
sim.story_fight_won = M.fight_won

return M
