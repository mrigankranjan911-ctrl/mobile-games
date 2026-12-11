-- What you can do at each place. Each action uses one of the quarter's eight slots.
-- target kinds: contact, deal, product, skill, role, investor, overdue, account
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local C = require("game.corp")
local B = require("game.biz")
local F = require("game.fund")
local R = require("game.romance")
local L = require("game.life")
local IND = require("game.industry")
local M = {}

local function sim() return require("game.sim") end
local function S() return sim().state() end
local function job() return S().phase == "job" end
local function at_home() return (S().city or "delhi") == "delhi" end
-- job actions happen at the Gurgaon office
local function job_here()
	if not job() then return false end
	if not at_home() then return false, "Your job is in Gurgaon" end
	return true
end
local function founder() return sim().founder() end
local function title() return S().corp and S().corp.title or 1 end
local function p() return S().player end

local function stress_mult() return p().stress > 75 and 0.8 or 1 end

-- contacts filtered
function M.contacts(fn)
	local out = {}
	for _, c in ipairs(S().contacts) do if not fn or fn(c) then table.insert(out, c) end end
	table.sort(out, function(a, b) return a.rel > b.rel end)
	return out
end
local function deal_at(company)
	if not founder() then return nil end
	for _, d in ipairs(S().co.deals) do if d.client == company then return d end end
end
local function raise_with(c)
	if not founder() or c.kind ~= "investor" then return nil end
	return F.raise_for(c.inv)
end

-- meeting a contact over golf or dinner also moves your business with them
local function social(c, rel, deal_pts, pitch_pts)
	local out = {}
	W.touch(c, rel)
	table.insert(out, c.name .. " +" .. rel .. " relationship.")
	if c.si then
		local si = require("game.partners").get(c.si)
		if si then require("game.partners").touch(si, rel * 0.6); table.insert(out, si.name .. " partnership " .. math.floor(si.rel) .. ".") end
	end
	local d = c.kind == "client" and deal_at(c.company)
	if d and not d.ready then
		local st = B.advance(d, deal_pts, true)
		table.insert(out, "The " .. W.client(d.client).name .. " deal moved on" .. (st and (": now " .. st) or "") .. ".")
	end
	local f = raise_with(c)
	if f and f.stage < 4 then
		local st = F.pitch(f, pitch_pts - 25)
		if st == "passed" then table.insert(out, S().investors[c.inv].name .. " passed after the partner meeting.")
		elseif st then table.insert(out, "Fundraising with " .. S().investors[c.inv].name .. ": " .. st .. ".") end
	end
	return table.concat(out, " ")
end

M.LIST = {
	------------------------------------------------------------ office (job)
	{ id = "deliver", place = "office", label = "Deliver client work", when = job_here,
		desc = function() return "Ship your projects on time. Builds performance and Product skill." end,
		run = function()
			local pts = C.deliver() * stress_mult()
			sim().stress(6)
			return { text = "Solid quarter's work: +" .. U.round(pts, 1) .. " performance." }
		end },
	{ id = "sell_corp", place = "office", label = "Help close a deal", when = job_here,
		desc = function() return "Join a pursuit team. Builds performance, deal credit and client contacts." end,
		run = function()
			local pts, credit = C.sell()
			sim().stress(6)
			local t = "You helped land " .. U.money(credit) .. " of business."
			if U.chance(0.45) then
				local c = W.meet_random({ { "client", 1 } }, U.irnd(22, 35))
				if c then t = t .. " You got to know " .. c.name .. ", " .. c.title .. " at " .. W.client(c.company).name .. "." end
			end
			return { text = t, mood = "good" }
		end },
	{ id = "manage_up", place = "office", label = "Manage up", when = job_here,
		desc = function() return "Make sure your boss sees your work. Boss's opinion: " .. math.floor(S().corp.boss.opinion) .. "." end,
		run = function()
			local d = C.manage_up()
			sim().stress(3)
			return { text = S().corp.boss.name .. " likes what you're doing (+" .. math.floor(d) .. ")." }
		end },
	{ id = "initiative", place = "office", label = "Lead an internal initiative", when = function() local ok, why = job_here(); if not ok then return ok, why end return title() >= 3, "Managers and above" end,
		desc = function() return "Visibility with leadership: needed for Director and up. Visibility: " .. math.floor(S().corp.vis) .. "." end,
		run = function()
			local d = C.initiative()
			sim().stress(8)
			return { text = "Your initiative gets noticed (+" .. math.floor(d) .. " visibility)." }
		end },
	------------------------------------------------------------ office (founder)
	{ id = "build", place = "office", label = "Build the product", when = function() if not founder() then return false end return #S().co.products > 0, "You have no product yet" end,
		target = "product",
		desc = function() return "Write code and specs yourself. Your Product skill: " .. math.floor(p().skills.product) .. "." end,
		run = function(pr)
			local pts = (12 + p().skills.product * 0.3) * stress_mult()
			local was = pr.live
			B.work_product(pr, pts)
			p().skills.product = math.min(100, p().skills.product + 0.6)
			sim().stress(7)
			if pr.live and not was then return { text = pr.name .. " is live!", mood = "good" } end
			return { text = pr.name .. (pr.live and (": quality " .. math.floor(pr.quality)) or (": " .. math.floor(pr.dev) .. "% built")) .. "." }
		end },
	{ id = "client_work", place = "office", label = "Do client work yourself", when = function()
			if not founder() then return false end return B.delivery_need() > 0, "No services contracts to deliver" end,
		desc = function() return "Fill a delivery gap with your own hours (about half an engineer for the quarter). Staffed: " .. U.round(B.delivery_capacity(), 1) .. " of " .. B.delivery_need() .. " needed." end,
		run = function()
			S().co.founder_fte = (S().co.founder_fte or 0) + 0.5
			sim().stress(9)
			return { text = "You roll up your sleeves for the client." }
		end },
	{ id = "open_branch", place = "office", label = "Open an office here", when = function()
			if not founder() or S().co.branches[S().city] then return false end
			local b = D.BRANCH[D.city(S().city).country]
			return S().co.cash >= b.setup, "Setting up costs " .. U.money(b.setup)
		end,
		desc = function() local b = D.BRANCH[D.city(S().city).country]; return "A sales office in " .. D.city(S().city).name .. ": " .. U.money(b.setup) .. " to set up, " .. U.money(b.rent) .. " a month. Hire local salespeople; win local clients." end,
		run = function()
			B.open_branch(S().city)
			sim().stress(6)
			return { text = "You now have an office in " .. D.city(S().city).name .. ". Hire salespeople here: they sell to local clients.", mood = "good" }
		end },
	{ id = "interview", place = "office", label = "Interview candidates", when = function()
			if not founder() then return false end
			return S().co.branches[S().city] ~= nil, "Open an office here first" end, target = "role",
		desc = function() return at_home() and "Meet candidates for a role (twelve engineers across your practices, four for other roles). Hiring them is free; the interviews take the slot." or "Meet four local salespeople for this office." end,
		run = function(role)
			sim().stress(4)
			if not at_home() then role = "sales" end
			return { hire = B.candidates(role, "office", role == "eng" and 12 or 4, at_home() and "delhi" or S().city), role = role }
		end },
	{ id = "exec_search", place = "office", label = "Executive search", when = function()
			if not founder() then return false end
			if #S().co.staff < 15 then return false, "Leaders make sense from 15 people" end
			for _, r in ipairs(D.EXEC_ORDER) do if require("game.cxo").seat_open(r) then return true end end
			return false, "Your leadership team is complete"
		end, target = "exec_role",
		desc = function() return "A search firm brings you three candidates for a leadership seat. Their fee is a fifth of the first year's pay." end,
		run = function(role)
			local X = require("game.cxo")
			local fee = X.search_fee(role)
			B.spend(fee, "search")
			sim().stress(3)
			return { hire = X.candidates(role, 3), role = role, text = "Search fee " .. U.money(fee) .. "." }
		end },
	{ id = "rally", place = "office", label = "Rally the team", when = function() if not founder() then return false end return #S().co.staff > 0, "No team yet" end,
		desc = function() return "All-hands, one-on-ones, pizza. Team morale: " .. math.floor(S().co.morale) .. "." end,
		run = function()
			local d = 8 + p().skills.people / 8
			S().co.morale = U.clamp(S().co.morale + d, 0, 100)
			for _, s in ipairs(S().co.staff) do s.morale = U.clamp(s.morale + d * 0.6, 0, 100) end
			p().skills.people = math.min(100, p().skills.people + 0.8)
			sim().stress(4)
			return { text = "The team leaves fired up (+" .. math.floor(d) .. " morale)." }
		end },
	{ id = "campaign", place = "office", label = "Plan a marketing campaign", when = founder,
		desc = function() return "Content, case studies, LinkedIn. Brand: " .. math.floor(S().co.brand) .. " (inbound leads grow with it)." end,
		run = function()
			local d = 3 + p().skills.marketing / 12
			S().co.brand = math.min(100, S().co.brand + d)
			p().skills.marketing = math.min(100, p().skills.marketing + 0.8)
			sim().stress(5)
			return { text = "Brand +" .. U.round(d, 1) .. "." }
		end },
	{ id = "books", place = "office", label = "Review the books", when = founder,
		desc = function()
			local _, od = B.receivables()
			return "Reconcile, call accounts payable, tighten costs. Overdue receivables: " .. U.money(od) .. "."
		end,
		run = function()
			local got = 0
			for _, o in ipairs(B.overdue_by_client()) do got = got + B.chase(o.client, 0.6 + p().skills.finance / 60) end
			p().skills.finance = math.min(100, p().skills.finance + 1)
			sim().stress(4)
			return { text = got > 0 and ("Collected " .. U.money(got) .. " that was overdue.") or "The books are clean. Nothing more to collect yet.", mood = got > 0 and "coin" or nil }
		end },
	{ id = "pitch_vc", place = "office", label = "Pitch an investor (video call)", when = function()
			if not founder() then return false end return #M.contacts(function(c) return c.kind == "investor" end) > 0, "You don't know any investors yet: meet them at events" end,
		target = "investor",
		desc = function() return "Next round: " .. D.ROUNDS[F.next_round()] .. ". Traction looks " .. (F.traction() >= 1 and "strong" or F.traction() >= 0.6 and "promising" or "thin") .. "." end,
		run = function(c)
			local f, why = F.start(c.inv)
			if not f then return { text = why, mood = "bad", refund = true } end
			local st = F.pitch(f, 0)
			sim().stress(6)
			local inv = S().investors[c.inv].name
			if st == "passed" then return { text = inv .. " passed. 'Come back when the numbers are bigger.'", mood = "bad" } end
			if st == "term sheet" then return { text = inv .. " wants in! Their term sheet is in Funding.", mood = "good" } end
			return { text = "Pitch to " .. inv .. ": " .. (st or F.STAGES[f.stage]) .. "." }
		end },
	------------------------------------------------------------ business district
	{ id = "visit_account", place = "district", label = "Visit a client account", when = job_here,
		desc = function() return "Meet a client of " .. D.FIRM .. ". Relationships you build now come with you if you start up." end,
		run = function()
			local list = M.contacts(function(c) return c.kind == "client" end)
			local t
			if #list > 0 and U.chance(0.6) then
				local c = U.pick(list)
				W.touch(c, 10)
				t = "Coffee with " .. c.name .. " of " .. W.client(c.company).name .. " (+10)."
			else
				local c = W.meet_random({ { "client", 1 } }, 28)
				t = c and ("You met " .. c.name .. ", " .. c.title .. " at " .. W.client(c.company).name .. ".") or "Good meeting."
			end
			S().corp.perf = S().corp.perf + 1
			p().skills.sales = math.min(100, p().skills.sales + 0.5)
			sim().stress(5)
			return { text = t }
		end },
	{ id = "prospect", place = "district", label = "Prospect for new leads", when = function()
			if not founder() then return false end return #B.live_offerings() > 0, "Nothing to sell yet: build the product first" end,
		desc = function() return "Cold calls and walk-ins. Your sales, charisma and network decide how many doors open." end,
		run = function()
			local new = B.prospect()
			sim().stress(6)
			if #new == 0 then return { text = "Nobody bit this time." } end
			local names = {}
			for _, d in ipairs(new) do table.insert(names, W.client(d.client).name) end
			return { text = #new .. " new lead" .. (#new > 1 and "s" or "") .. ": " .. table.concat(names, ", ") .. ".", mood = "good" }
		end },
	{ id = "work_deal", place = "district", label = "Take a sales meeting", when = function()
			if not founder() then return false end return #S().co.deals > 0, "Your pipeline is empty" end,
		target = "deal",
		desc = function() return "Discovery, demos, RFP answers and POCs. Pushes one deal toward closing." end,
		run = function(d)
			local st, pts = B.work_deal(d)
			sim().stress(6)
			local cl = W.client(d.client).name
			if st == "ready to close" then return { text = cl .. " is ready to close. Negotiate it from the pipeline.", mood = "good", negotiate = d } end
			return { text = cl .. ": " .. (st and ("now at " .. st) or (math.floor(d.prog / B.need(d) * 100) .. "% through " .. B.stage_name(d))) .. "." }
		end },
	{ id = "pitch_contact", place = "district", label = "Pitch someone you know", when = function()
			if not founder() then return false end return #B.live_offerings() > 0, "Nothing to sell yet" end,
		target = "pitchable",
		desc = function() return "Turn a relationship into a deal. The warmer they are, the faster it moves." end,
		run = function(c)
			local o = U.pick(B.live_offerings())
			local d = B.new_deal(W.client(c.company), o.id, "rolodex", c, 2)
			if d.void then return { text = c.name .. " has nothing of yours to buy in their territory right now." } end
			B.work_deal(d, 10)
			sim().stress(5)
			return { text = c.name .. " is interested in your " .. o.name .. ". New deal: " .. W.client(c.company).name .. ".", mood = "good" }
		end },
	{ id = "meet_si", place = "district", label = "Meet a systems integrator", when = function()
			if not founder() then return false end return #B.live_offerings() > 0, "Nothing to sell yet" end,
		target = "si",
		desc = function() return "Alliance meetings with consulting and SI firms. Partners resell your licences in bulk and pull you into big programmes, for a cut." end,
		run = function(si)
			local t, mood = require("game.partners").meet(si)
			sim().stress(4)
			return { text = t, mood = mood }
		end },
	-- 0.6.0: after a sale, the handover; with investors or a listing, the board
	{ id = "handover", place = "district", label = "Handover meeting", when = function()
			local h = S().handover
			if not h or S().q >= h.until_q then return false end
			if h.met == S().q then return false, "Done this quarter" end
			return true
		end,
		desc = function() local h = S().handover; return "A working session with " .. h.buyer .. "'s team on " .. h.co .. ". One a quarter keeps your earnout safe (" .. h.done .. " of " .. h.need .. " done)." end,
		run = function()
			local h = S().handover
			h.met = S().q
			sim().stress(3)
			return { text = "You walk " .. h.buyer .. "'s people through " .. h.co .. "'s clients and quirks. They're grateful; the earnout is safe for this quarter.", mood = "good" }
		end },
	{ id = "host_board", place = "restaurant", label = "Dinner with your board", when = function()
			if not founder() then return false end
			local LT = require("game.late")
			if not LT.has_board() then return false, "No outside shareholders yet" end
			if S().co.board_q == S().q then return false, "Done this quarter" end
			return true
		end,
		desc = function()
			local LT = require("game.late")
			return "Keep your directors on side. You own " .. U.pct(S().co.founder_pct, 1) .. " of " .. S().co.name .. ": " .. LT.CONTROL[LT.control()] .. "."
		end,
		run = function()
			S().co.board_q = S().q
			sim().stress(2)
			return { text = require("game.late").host_board(), mood = "good" }
		end },
	{ id = "visit_client", place = "district", label = "Visit a client", when = function()
			if not founder() then return false end return #S().co.contracts > 0, "No clients yet" end,
		target = "account",
		desc = function() return "Account care: keeps them happy, renewing and buying more." end,
		run = function(k)
			k.sat = math.min(100, k.sat + 8)
			local c = k.contact and W.contact(k.contact)
			if c then W.touch(c, 8) end
			local t = W.client(k.client).name .. " is happier (satisfaction " .. math.floor(k.sat) .. ")."
			if k.sat > 60 and U.chance(0.25) then
				local o = U.pick(B.live_offerings())
				if o then B.new_deal(W.client(k.client), o.id, "upsell", c, 3); t = t .. " They want to buy more: new upsell deal!" end
			end
			sim().stress(4)
			return { text = t }
		end },
	{ id = "chase", place = "district", label = "Chase a payment in person", when = function()
			if not founder() then return false end return #B.overdue_by_client() > 0, "Nobody owes you overdue money" end,
		target = "overdue",
		desc = function() return "Sit in their finance office until they pay. Works, but they won't love you for it." end,
		run = function(o)
			local cl = W.client(o.client)
			local cs = W.contacts_at(cl.id)
			local rel = #cs > 0 and cs[1].rel or 20
			local got = B.chase(cl.id, 1.2 + p().skills.finance / 40 + rel / 60)
			for _, c in ipairs(cs) do W.touch(c, -3) end
			sim().stress(6)
			if got > 0 then return { text = cl.name .. " paid " .. U.money(got) .. ".", mood = "coin" } end
			return { text = cl.name .. " promises to pay next month." }
		end },
	------------------------------------------------------------ convention centre
	{ id = "event", place = "conference", label = "Attend an industry event", cost = function() return founder() and 0.5 or 0.3 end,
		desc = function() return "Badges, panels, coffee queues. Meet two new people: clients, investors, founders or press." end,
		run = function()
			local names = {}
			for _ = 1, 2 do
				local c = W.meet_random({ { "client", 4 }, { "investor", founder() and 2 or 1 }, { "peer", 2 }, { "press", 1 } })
				if c then table.insert(names, c.name .. " (" .. c.title .. ")") end
			end
			p().reputation = p().reputation + 1
			sim().stress(4)
			return { text = #names > 0 and ("You met " .. table.concat(names, " and ") .. ".") or "Nobody new worth knowing today." }
		end },
	{ id = "panel", place = "conference", label = "Speak on a panel", when = function()
			return p().reputation >= 12 or title() >= 5 or (founder() and S().co.brand >= 15), "Build a reputation first (12)" end,
		desc = function() return "Be the expert on stage. Reputation " .. math.floor(p().reputation) .. "." end,
		run = function()
			local d = 4 + p().charisma / 20
			p().reputation = p().reputation + d
			if founder() then S().co.brand = math.min(100, S().co.brand + 3) end
			if S().corp and job() then S().corp.vis = math.min(100, S().corp.vis + 4) end
			sim().milestone("first_panel")
			local c = W.meet_random({ { "client", 3 }, { "investor", 1 } }, 30)
			sim().stress(5)
			return { text = "Great panel. Reputation +" .. U.round(d, 1) .. "." .. (c and (" " .. c.name .. " came up to you afterwards.") or ""), mood = "good" }
		end },
	{ id = "roundtable", place = "conference", label = "Host a CXO roundtable", when = function()
			if not founder() then return false end return #M.contacts(function(c) return c.kind == "client" end) >= 3, "Know at least three client executives" end,
		cost = function() return 4 + p().level * 0.3 end,
		desc = function() return "A private dinner-discussion: you choose up to 15 guests from your clients, prospects and SI partners. Warms everyone up and builds the brand." end,
		run = function(guests)
			-- guests: the people you picked (0.5.3); without a list, your six warmest client contacts
			local list = guests or M.contacts(function(c) return c.kind == "client" end)
			local n = 0
			local P = require("game.partners")
			for i = 1, math.min(guests and 15 or 6, #list) do
				local c = list[i]
				W.touch(c, guests and 9 or 10)
				if c.si then
					local si = P.get(c.si)
					if si then P.touch(si, 6) end
				else
					local d = deal_at(c.company)
					if d and not d.ready then B.advance(d, 20, true) end
				end
				n = n + 1
			end
			S().co.brand = math.min(100, S().co.brand + 4)
			local newc = W.meet_random({ { "client", 1 } }, 30)
			sim().stress(6)
			return { text = n .. " executives came. Brand +4." .. (newc and (" " .. newc.name .. " tagged along.") or ""), mood = "good" }
		end },
	{ id = "press", place = "conference", label = "Give a press interview", when = function()
			return #M.contacts(function(c) return c.kind == "press" end) > 0, "You don't know any journalists yet" end,
		target = "press",
		desc = function() return "A quote, a profile, a TV byte. Reputation and brand." end,
		run = function(c)
			W.touch(c, 8)
			local d = 3 + p().reputation / 15 + p().charisma / 25
			p().reputation = p().reputation + d
			if founder() then S().co.brand = math.min(100, S().co.brand + d) end
			sim().milestone("press")
			sim().stress(3)
			return { text = c.name .. " runs your story. Reputation +" .. U.round(d, 1) .. ".", mood = "good" }
		end },
	------------------------------------------------------------ campus
	{ id = "course", place = "campus", label = "Take an executive course", target = "skill", cost = function() return 1.5 end,
		desc = function() return "A short programme. +4 to +6 in one skill." end,
		run = function(sk)
			local d = U.irnd(4, 6)
			p().skills[sk] = math.min(100, p().skills[sk] + d)
			sim().stress(-3)
			return { text = D.SKILL_NAME[sk] .. " +" .. d .. "." }
		end },
	{ id = "campus_hire", place = "campus", label = "Campus hiring", when = founder, target = "role",
		desc = function() return "Fresh graduates: cheap, raw, sometimes brilliant." end,
		run = function(role) sim().stress(3); return { hire = B.candidates(role, "campus", role == "eng" and 12 or 5), role = role } end },
	{ id = "lecture", place = "campus", label = "Give a guest lecture", when = function() return p().reputation >= 8 or title() >= 4, "Reputation 8 or Senior Manager" end,
		desc = function() return "Students remember you; so does the press. A little reputation and brand." end,
		run = function()
			p().reputation = p().reputation + 2.5
			if founder() then S().co.brand = math.min(100, S().co.brand + 2) end
			p().charisma = math.min(100, p().charisma + 0.6)
			sim().stress(2)
			return { text = "Packed hall. Reputation +2.5." }
		end },
	------------------------------------------------------------ golf club
	{ id = "golf", place = "golf", label = "Play a round with someone senior", target = "senior",
		when = function() return founder() or title() >= 3, "Managers and above get a club membership" end,
		cost = function() return 0.4 end,
		desc = function() return "Four hours of a CXO's or investor's undivided attention." end,
		run = function(c)
			p().charisma = math.min(100, p().charisma + 0.5)
			sim().stress(-8)
			return { text = social(c, 16, 25, 35), mood = "good" }
		end },
	{ id = "golf_meet", place = "golf", label = "Hang around the clubhouse", when = function() return founder() or title() >= 3, "Managers and above" end,
		cost = function() return 0.2 end,
		desc = function() return "Senior people drift through. Meet one." end,
		run = function()
			local c = W.meet_random({ { "client", 3 }, { "investor", 2 } }, 25)
			sim().stress(-4)
			return { text = c and ("You met " .. c.name .. ", " .. c.title .. ".") or "Quiet day at the club." }
		end },
	------------------------------------------------------------ restaurant
	{ id = "dinner", place = "restaurant", label = "Dinner with a contact", target = "contact", cost = function() return founder() and 0.4 or 0.25 end,
		desc = function() return "Good food, better conversation. Moves deals and fundraising along too." end,
		run = function(c) sim().stress(-2); return { text = social(c, 12, 22, 28) } end },
	------------------------------------------------------------ bar
	{ id = "unwind", place = "bar", label = "Unwind and mingle", cost = function() return 0.15 end,
		desc = function() return "Drinks after work. Less stress, and you never know who you'll meet." end,
		run = function()
			sim().stress(-12)
			p().charisma = math.min(100, p().charisma + 0.5)
			if U.chance(0.4) then
				local c = W.meet_random({ { "peer", 3 }, { "client", 2 }, { "investor", 1 }, { "press", 1 } }, 22)
				if c then return { text = "Lucky break: you got talking to " .. c.name .. ", " .. c.title .. ".", mood = "good" } end
			end
			return { text = "A good night. Stress down." }
		end },
	------------------------------------------------------------ gym and home
	{ id = "workout", place = "gym", label = "Work out", cost = function() return 0.05 end,
		desc = function() return "Fitness " .. math.floor(p().fitness) .. ". Takes the edge off stress." end,
		run = function()
			p().fitness = math.min(100, p().fitness + 4)
			p().charisma = math.min(100, p().charisma + 0.3)
			sim().stress(-10)
			return { text = "Fitness +4, stress down." }
		end },
	{ id = "rest", place = "home", label = "Rest", desc = function() return "Switch off. Stress " .. math.floor(p().stress) .. "." end,
		run = function() sim().stress(-22); return { text = "You sleep in and feel human again." } end },
	------------------------------------------------------------ landmark
	{ id = "walk", place = "landmark", label = "Take a walk", desc = function() return "Clear your head. You never know who you'll run into." end,
		run = function() sim().stress(-9); return { text = "An hour among the crowds and the sights. Stress down." } end },
	------------------------------------------------------------ airport
	{ id = "fly", place = "airport", label = "Fly to another city", target = "city",
		desc = function() return L.has_jet() and "Your jet is fuelled." or "Business class. You come home at the end of the quarter." end,
		run = function(city)
			local fare = sim().fare(city)
			sim().pay(fare)
			sim().fly(city)
			sim().stress(4)
			return { text = "Welcome to " .. D.city(city).name .. "." .. (fare > 0 and (" The fare was " .. U.money(fare) .. ".") or ""), travelled = true }
		end },
	------------------------------------------------------------ luxury mile
	{ id = "shop", place = "luxury", label = "Go shopping", desc = function() return "Homes, cars, watches, art and toys. Paid from your savings (" .. U.money(p().savings) .. ")." end,
		run = function() return { shop = true } end },
	{ id = "groom", place = "luxury", label = "Grooming and styling", cost = function() return 0.25 end,
		desc = function() return "Barber, skincare, a sharper wardrobe. Looks " .. math.floor(p().looks) .. "." end,
		run = function() p().looks = math.min(100, p().looks + 2.5); sim().stress(-4); return { text = "You look sharp. Looks +2.5." } end },
	------------------------------------------------------------ the bar: meeting someone
	{ id = "chat_up", place = "bar", label = "Chat someone up", cost = function() return 0.1 end,
		desc = function() return "Buy a drink, start a conversation. Charisma and looks help." end,
		run = function()
			local w = U.chance(0.35 + p().charisma / 250 + p().looks / 300) and R.spark("bar", true)
			if not w then sim().stress(-4); return { text = "Nothing doing tonight. Good drink, though." } end
			return { spark = w, text = "You got talking to " .. w.name .. "." }
		end },
}
-- dates at the places that suit them
for _, dt in ipairs(D.DATES) do
	table.insert(M.LIST, { id = "date_" .. dt.id, place = dt.place, label = dt.name .. " date", target = "lover", date = dt.id,
		cost = function() return dt.cost end,
		desc = function() return "Take someone special out. Some love this; some don't." end,
		run = function(w)
			local t, gain = R.date(w, dt.id)
			sim().stress(-6)
			return { text = t, mood = gain >= 6 and "love" or nil, woman = w }
		end })
end
for _, a in ipairs({
	{ id = "invite", place = "home", label = "Spend the night with someone", target = "night", free = true, when = function() return R.mature() end,
		desc = function() return "Takes no time slot. Once a quarter with each woman you're seeing. Your home: " .. L.home_name() .. "." end,
		run = function(w) return { night = w } end },
	{ id = "child", place = "home", label = "Try for a baby", target = "baby", free = true,
		when = function()
			for _, w in ipairs(R.known()) do if R.can_try_baby(w) then return true end end
			return false, R.mature() and "Nobody you're close to is in town tonight" or "You need a wife"
		end,
		desc = function() return "Ask her if she wants a child with you. Takes no time slot. It's her call." end,
		run = function(w)
			local ok, t = R.try_baby(w)
			return { text = t, mood = ok and "love" or "bad", woman = w }
		end },
	{ id = "family", place = "home", label = "Family time", when = function() return R.wife() ~= nil or #S().family.kids > 0, "No family yet" end,
		desc = function() return "A day with the people who matter." end,
		run = function()
			local w = R.wife()
			if w then w.rom.aff = math.min(100, w.rom.aff + 8); w.rom.last = S().q end
			for _, k in ipairs(S().family.kids) do if not k.secret then k.time = math.min(4, (k.time or 0) + 1) end end
			sim().stress(-18)
			return { text = "A day off with the family. Everyone's happier, you included." }
		end },
}) do table.insert(M.LIST, a) end
local _ = {
}

function M.at(place)
	local out = {}
	for _, a in ipairs(M.LIST) do if a.place == place then table.insert(out, a) end end
	return out
end
function M.get(id) for _, a in ipairs(M.LIST) do if a.id == id then return a end end end
function M.available(a)
	if a.when then
		local ok, why = a.when()
		if not ok then return false, why end
	end
	local cost = a.cost and a.cost() or 0
	if not sim().can_pay(cost) then return false, "Costs " .. U.money(cost) end
	if not a.free and sim().slots_left() <= 0 then return false, "No time left this quarter" end
	return true
end

-- targets for the picker: list of { label, sub, value }
function M.targets(a)
	local s = S()
	local out = {}
	local function cline(c)
		local where = c.kind == "client" and W.client(c.company).name or c.kind == "investor" and s.investors[c.inv].name or c.title
		return c.name, (c.kind == "client" and c.title .. ", " or "") .. where .. " · relationship " .. math.floor(c.rel)
	end
	if a.target == "contact" or a.target == "senior" or a.target == "investor" or a.target == "press" or a.target == "pitchable" then
		local fn = ({
			contact = function(c) return true end,
			senior = function(c) return (c.sen or 1) >= 3 and (c.kind == "client" or c.kind == "investor") end,
			investor = function(c) return c.kind == "investor" end,
			press = function(c) return c.kind == "press" end,
			pitchable = function(c) return c.kind == "client" and not deal_at(c.company) end,
		})[a.target]
		for _, c in ipairs(M.contacts(fn)) do
			local l, sub = cline(c)
			table.insert(out, { label = l, sub = sub, value = c, contact = c })
		end
	elseif a.target == "deal" then
		for _, d in ipairs(s.co.deals) do
			if not d.ready then
				table.insert(out, { label = W.client(d.client).name, sub = B.stage_name(d) .. " · " .. U.money(d.tcv) .. " · heat " .. math.floor(d.heat), value = d })
			end
		end
	elseif a.target == "product" then
		for _, pr in ipairs(s.co.products) do
			if not pr.retired then table.insert(out, { label = pr.name, sub = pr.live and ("Live · quality " .. math.floor(pr.quality)) or (math.floor(pr.dev) .. "% built"), value = pr }) end
		end
	elseif a.target == "skill" then
		for _, k in ipairs(D.SKILLS) do table.insert(out, { label = D.SKILL_NAME[k], sub = "Now " .. math.floor(p().skills[k]), value = k }) end
	elseif a.target == "role" then
		for _, r in ipairs(D.ROLE_ORDER) do table.insert(out, { label = IND.role_name(r), sub = #B.staff_of(r) .. " on the team", value = r }) end
	elseif a.target == "overdue" then
		for _, o in ipairs(B.overdue_by_client()) do
			table.insert(out, { label = W.client(o.client).name, sub = U.money(o.amount) .. " overdue, oldest " .. (s.month - o.oldest) .. " months late", value = o })
		end
	elseif a.target == "lover" or a.target == "night" or a.target == "family_lover" then
		for _, w in ipairs(R.known()) do
			local st = w.rom.status
			local ok = st ~= "ex" and st ~= "rejected"
			if a.target == "night" then ok = ok and R.night_ready(w) end
			if a.target == "family_lover" then ok = st == "partner" or st == "engaged" or st == "wife" end
			-- you can only take out someone who is in this city
			if ok and (w.city or "delhi") ~= (s.city or "delhi") and w.kind == "pool" then ok = false end
			if ok then table.insert(out, { label = w.name, sub = R.where(w) .. " · " .. st .. " · affection " .. math.floor(w.rom.aff), value = w, contact = w }) end
		end
	elseif a.target == "exec_role" then
		local X = require("game.cxo")
		for _, r in ipairs(D.EXEC_ORDER) do
			local ok, why = X.seat_open(r)
			table.insert(out, { label = D.ROLES[r].name, sub = ok and ("Search fee " .. U.money(X.search_fee(r)) .. " · " .. D.EXEC_JOB[r]) or why, value = r, enabled = ok })
		end
	elseif a.target == "si" then
		local P = require("game.partners")
		for _, si in ipairs(P.ensure()) do
			local t = P.tier(si)
			table.insert(out, { label = si.name, sub = t.name .. " · " .. (si.status == "partner" and "Partner" or si.status == "lapsed" and "Lapsed" or "Not a partner") ..
				" · relationship " .. math.floor(si.rel) .. " · keeps " .. math.floor(t.disc * 100) .. "%", value = si })
		end
	elseif a.target == "baby" then
		for _, w in ipairs(R.known()) do
			if R.can_try_baby(w) then
				table.insert(out, { label = w.name, sub = R.where(w) .. " · " .. w.rom.status .. " · affection " .. math.floor(w.rom.aff), value = w, contact = w })
			end
		end
	elseif a.target == "city" then
		for _, c in ipairs(D.CITIES) do
			if c.id ~= s.city then
				local f = sim().fare(c.id)
				table.insert(out, { label = c.name, sub = (f > 0 and U.money(f) or "Your jet") .. (founder() and (B.presence(c.id) and " · you do business here" or "") or ""), value = c.id })
			end
		end
	elseif a.target == "account" then
		for _, k in ipairs(s.co.contracts) do
			table.insert(out, { label = W.client(k.client).name, sub = D.offering(k.oid).name .. " · satisfaction " .. math.floor(k.sat), value = k })
		end
	end
	return out
end

-- do it: pay, spend the slot, apply. Returns the result table.
local NO_SPARK = { shop = true, chase = true, rest = true, chat_up = true, fly = true, interview = true, campus_hire = true }
function M.run(a, target)
	-- a stale button can't spend time you don't have
	local ok, why = M.available(a)
	if not ok then return { text = why or "Not now.", mood = "bad" } end
	local cost = a.cost and a.cost() or 0
	sim().pay(cost)
	local r = a.run(target) or {}
	if r.refund or a.free then return r end
	sim().use_slot()
	sim().xp(3)
	-- now and then, someone catches your eye
	if not r.spark and not a.date and not NO_SPARK[a.id] and a.place ~= "office" and a.place ~= "home" then
		local w = R.spark(a.place)
		if w then r.spark = w end
	end
	-- the famous notice the rich and famous (0.5.0)
	if not r.spark and not r.hire then
		local w = R.celeb_approach(a.id)
		if w then r.spark = w end
	end
	return r
end

return M
