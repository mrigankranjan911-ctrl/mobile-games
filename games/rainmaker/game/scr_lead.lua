-- Pop-ups for the leadership team, their recommendations, the Chief of Staff's brief, systems
-- integrators, and your children's big decisions (0.5.0).
local ui = require("game.ui")
local app = require("game.app")
local sim = require("game.sim")
local B = require("game.biz")
local D = require("game.data")
local U = require("game.util")
local X = require("game.cxo")
local P = require("game.partners")
local FAM = require("game.family")

function app.leaders_popup()
	local list = {}
	for _, r in ipairs(D.EXEC_ORDER) do
		local s = B.exec_of(r)
		if s then
			table.insert(list, { label = D.ROLES[r].name .. ": " .. s.name, who = s.name, pt = s.pt,
				sub = D.trait(s.trait).name .. " · talent " .. s.talent .. " · " .. U.money(s.salary) .. "/yr" .. (s.notice and " · RESIGNED" or ""),
				fn = function() app.staff_popup(s) end })
		else
			local ok, why = X.seat_open(r)
			table.insert(list, { label = D.ROLES[r].name .. ": vacant", portrait = false, info = true,
				sub = ok and "Hire through Executive search at the Office." or why })
		end
	end
	local n = #X.recs()
	local co = sim.state().co
	local auto = co.lead_auto ~= false
	local buttons = {}
	table.insert(buttons, { auto and "Leaders act on their own: ON" or "Leaders act on their own: OFF", function()
		co.lead_auto = not auto; app.save(); app.leaders_popup() end, style = auto and "gold" or "secondary" })
	if n > 0 then table.insert(buttons, { n .. " recommendation" .. (n > 1 and "s" or ""), function() app.recs_popup() end, style = "gold" }) end
	if sim.state().co.brief then table.insert(buttons, { "Chief of Staff's brief", function() app.brief_popup() end, style = "secondary" }) end
	table.insert(buttons, { "Close" })
	app.popup({ title = "Leadership", text = auto and "Leaders run their part of the company and make their own calls on hiring, cutting and pay (not into a cash crunch). The quarterly report says what they did." or
		"Leaders run their part of the company and bring hiring, cutting and pay to you as recommendations.", list = list, buttons = buttons })
end

function app.recs_popup()
	local recs = X.recs()
	if #recs == 0 then app.msg("Nothing needs your decision right now.") return end
	local list = {}
	for _, r in ipairs(recs) do
		local s = B.exec_of(r.by)
		table.insert(list, { label = D.ROLES[r.by].short .. ": " .. (r.short or r.text), who = s and s.name, pt = s and s.pt,
			sub = r.kind == "note" and "Tap to dismiss" or ((r.cost and r.cost > 0 and ("Costs about " .. U.money(r.cost) .. " a year · ") or "") .. "Tap to decide"),
			fn = function()
				if r.kind == "note" then X.dismiss(r); app.save(); app.recs_popup() return end
				app.popup({ title = D.ROLES[r.by].name, portrait = s and s.pt, name = s and s.name, text = r.text, buttons = {
					{ "Approve", function() local m = X.approve(r); app.save(); app.msg(m, "good", "Done") end, style = "gold" },
					{ "Not now", function() X.dismiss(r); app.save(); if #X.recs() > 0 then app.recs_popup() end end, style = "secondary" },
				} })
			end })
	end
	app.popup({ title = "Recommendations", text = "Your leaders' calls for this quarter. Approve, or set them aside.", list = list, buttons = { { "Close" } } })
end

local KIND_ICON = { lead = "Where to go", person = "Who to see", risk = "Watch out", money = "Money", leader = "Your leaders" }
function app.brief_popup()
	local co = sim.state().co
	local cos = B.exec_of("cos")
	if not co or not co.brief or not cos then return end
	local parts = {}
	local last
	for _, it in ipairs(co.brief) do
		if it.k == last then parts[#parts] = parts[#parts] .. "\n" .. it.t
		else table.insert(parts, (KIND_ICON[it.k] or "Note"):upper() .. "\n" .. it.t) end
		last = it.k
	end
	if #parts == 0 then parts = { "A quiet quarter. Nothing needs you urgently." } end
	local buttons = {}
	if #X.recs() > 0 then table.insert(buttons, { "See recommendations", function() app.recs_popup() end, style = "gold" }) end
	table.insert(buttons, { "Thanks" })
	app.popup({ title = "Your brief from " .. cos.name:match("^(%S+)"), portrait = cos.pt, name = cos.name, text = table.concat(parts, "\n\n"), buttons = buttons })
end

function app.partners_popup()
	local list = {}
	for _, si in ipairs(P.ensure()) do
		local t = P.tier(si)
		local st = si.status == "partner" and ("Partner since " .. U.qname(si.since) .. " · " .. si.deals .. " deals, " .. si.won .. " won")
			or si.status == "lapsed" and "Lapsed: rebuild the relationship" or ("Signs at brand " .. t.brand .. "+ and relationship 55+")
		table.insert(list, { label = si.name .. " (" .. t.name .. ")", portrait = false, info = true,
			sub = st .. " · relationship " .. math.floor(si.rel) .. " · keeps " .. math.floor(t.disc * 100) .. "%" })
	end
	app.popup({ title = "Systems integrators", text = "Partners resell your licences in bulk and pull your engineers into big programmes, for a cut. They own the client, and they sulk when you sell direct to big accounts where they work. Meet them in the Business district.",
		list = list, buttons = { { "Close" } } })
end

-- a child's big decision (one at a time)
function app.kid_decision()
	local pend = FAM.pending()
	local e = pend[1]
	if not e then return end
	local k = e.kid
	local who = k.name .. (k.love and " (with " .. (k.mother or "her") .. ")" or "")
	if e.kind == "school" then
		local list = {}
		for _, sc in ipairs(D.SCHOOLS) do
			table.insert(list, { label = sc.name, sub = U.money(sc.fee) .. " a year", portrait = false, fn = function() local m = FAM.choose_school(k, sc.id); app.save(); app.msg(m, "love", k.name) end })
		end
		app.popup({ title = who .. " is three", text = "Time to choose a school. A better one helps " .. (k.sex == "f" and "her" or "him") .. " later; fees come from your savings." ..
			(k.traits and ("\n" .. FAM.trait_names(k) .. ".") or ""), list = list, buttons = { { "Later" } } })
	elseif e.kind == "boarding" then
		app.popup({ title = who .. " is twelve", text = "A boarding school in Switzerland has a place: " .. U.money(D.BOARDING.fee) .. " a year. Or stay where " .. (k.sex == "f" and "she" or "he") .. " is.", buttons = {
			{ "Send " .. (k.sex == "f" and "her" or "him"), function() FAM.choose_school(k, "boarding"); app.save() end, style = "gold" },
			{ "Stay at home", function() FAM.skip_boarding(k); app.save() end, style = "secondary" } } })
	elseif e.kind == "uni" then
		local list = {}
		for _, o in ipairs(FAM.uni_options(k)) do
			table.insert(list, { label = o.u.name, portrait = false, enabled = o.ok,
				sub = o.ok and ((o.scholar and "Scholarship! " or "") .. U.money(o.fee) .. " a year") or "Grades not good enough",
				fn = function() local ok, m = FAM.choose_uni(k, o.u.id); app.save(); app.msg(m, ok and "love" or "bad", k.name) end })
		end
		app.popup({ title = who .. " is eighteen", text = "University. Grades: " .. math.floor(k.merit) .. " of 100.", list = list, buttons = { { "Later" } } })
	elseif e.kind == "career" then
		local list = {}
		for _, o in ipairs(FAM.career_options(k)) do
			table.insert(list, { label = o.text, portrait = false, fn = function() local m = FAM.choose_career(k, o.id); app.save(); app.msg(m, "love", k.name) end })
		end
		app.popup({ title = who .. " has graduated", text = "What next? " .. FAM.trait_names(k) .. ".", list = list, buttons = { { "Later" } } })
	end
end
