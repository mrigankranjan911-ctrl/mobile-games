-- Children growing up (0.5.0): a small part of your life. Decisions come at 3 (school), 12 (boarding?)
-- and 18 (university); at 22 they find their own way: a job, a startup, or a seat in your company.
-- Fees come out of your savings. A child raised by another man (her husband) grows up out of your
-- reach: you can only pay for things quietly.
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local M = {}
local SIM_MOD = "game.sim"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local BIZ_MOD = "game.biz"

function M.age(k) return math.floor((S().q - k.born) / 4) end
function M.newborn(k)
	k.merit = U.irnd(35, 60)
	local t = U.pick(D.KID_TRAITS)
	k.traits = { t.id }
	if U.chance(0.35) then
		local t2 = U.pick(D.KID_TRAITS)
		if t2.id ~= t.id then table.insert(k.traits, t2.id) end
	end
	if k.traits[1] == "bright" then k.merit = k.merit + 12 end
end
function M.has(k, id) for _, t in ipairs(k.traits or {}) do if t == id then return true end end return false end
function M.trait_names(k)
	local out = {}
	for _, id in ipairs(k.traits or {}) do for _, t in ipairs(D.KID_TRAITS) do if t.id == id then table.insert(out, t.name) end end end
	return table.concat(out, ", ")
end
local function school(id)
	if id == "boarding" then return D.BOARDING end
	for _, s in ipairs(D.SCHOOLS) do if s.id == id then return s end end
end
local function uni(id) for _, u in ipairs(D.UNIS) do if u.id == id then return u end end end
-- where a child is in life, in a few words
function M.stage(k)
	local a = M.age(k)
	if k.career then return k.career end
	if k.uni then
		local u = uni(k.uni)
		return (a >= 22 and "Graduated from " or "At ") .. u.name:gsub("^An? ", ""):gsub("^%l", string.upper) .. (k.scholar and " (scholarship)" or "")
	end
	if k.school then
		local sc = school(k.school)
		return (sc and sc.name:gsub("^An? ", ""):gsub("^The ", ""):gsub("^%l", string.upper) or "School")
	end
	if k.secret and not k.quiet then return "Growing up in her husband's house" end
	return a < 3 and "At home" or "Starting school soon"
end
-- this year's fees (lakh): yours to pay, unless she raises the child with her husband
function M.fees(k)
	if k.secret and not k.quiet then return 0 end
	local a = M.age(k)
	if k.uni and a < 22 then
		local u = uni(k.uni)
		return u.fee * (k.scholar and 0.2 or 1)
	end
	if k.school and a < 18 then return school(k.school).fee end
	return 0
end

-- decisions waiting for you: { kid, kind = "school" | "boarding" | "uni" | "career", options }
function M.pending()
	local out = {}
	for _, k in ipairs(S().family and S().family.kids or {}) do
		local a = M.age(k)
		if not k.secret or k.quiet then
			if a >= 3 and not k.school then table.insert(out, { kid = k, kind = "school" })
			elseif a >= 12 and k.school ~= "boarding" and not k.boarding_asked then table.insert(out, { kid = k, kind = "boarding" })
			elseif a >= 18 and not k.uni then table.insert(out, { kid = k, kind = "uni" })
			elseif a >= 22 and k.uni and not k.career then table.insert(out, { kid = k, kind = "career" }) end
		end
	end
	return out
end
function M.uni_options(k)
	local out = {}
	for _, u in ipairs(D.UNIS) do
		local ok = k.merit >= u.merit
		local scholar = u.scholar and k.merit >= u.scholar
		table.insert(out, { u = u, ok = ok, scholar = scholar,
			fee = u.fee * (scholar and 0.2 or 1) })
	end
	return out
end
function M.choose_school(k, id)
	k.school = id
	if id ~= "boarding" then sim().milestone("kid_school") else k.boarding_asked = true end
	return k.name .. " starts at " .. (school(id).name:gsub("^An? ", "the "):gsub("^The ", "the ")) .. "."
end
function M.skip_boarding(k) k.boarding_asked = true end
function M.choose_uni(k, id)
	local u = uni(id)
	if k.merit < u.merit then return false, k.name .. " didn't get in." end
	k.uni = id
	k.scholar = u.scholar and k.merit >= u.scholar or nil
	sim().milestone("kid_uni")
	if k.scholar then sim().milestone("kid_scholar") end
	return true, k.name .. " is going to " .. u.name:gsub("^%u", string.lower) .. (k.scholar and ", on a scholarship. You couldn't be prouder." or ".")
end
-- at 22: what they want to do, and whether they'll take your offer of a job
function M.career_options(k)
	local out = { { id = "job", text = "Take the job offer they have" }, { id = "own", text = "Back their own startup (₹2 Cr from you)" } }
	if sim().founder() then table.insert(out, { id = "join", text = "Join " .. S().co.name }) end
	return out
end
local ROLE_FOR = { builder = "eng", bright = "pm", dealer = "sales", charmer = "sales", artistic = "mkt", sporty = "sales", rebel = "eng" }
function M.choose_career(k, id)
	local st = S()
	local first = k.name
	if id == "join" and sim().founder() then
		local B = require(BIZ_MOD)
		local role = ROLE_FOR[(k.traits or {})[1]] or "sales"
		local talent = math.floor(U.clamp(k.merit * 0.8 + U.irnd(0, 15), 30, 95))
		local pt = W.face({ "v4_eng_young", "eng_young", "firm_junior", "creative" }, k.sex, "delhi")
		local s = B.hire({ name = k.name .. " " .. (st.player.name:match("(%S+)$") or ""), sex = k.sex, role = role, talent = talent,
			salary = U.round(B.salary_for(role, talent), 1), city = "delhi", age = M.age(k), pt = pt })
		s.family = true
		k.career = D.ROLES[role].name .. " at " .. st.co.name
		sim().milestone("kid_joins")
		sim().milestone("kid_career")
		W.news(first .. " joins " .. st.co.name .. ". Nepotism, say the rivals.", "info")
		local rn = D.ROLES[role].name:lower()
		return first .. " joins the company as " .. (rn:match("^[aeiou]") and "an " or "a ") .. rn .. ". The team is watching to see how you treat them."
	elseif id == "own" then
		if st.player.savings < 200 then return "You'd need ₹2 Cr in savings to back them." end
		st.player.savings = st.player.savings - 200
		local p = 0.25 + (M.has(k, "dealer") and 0.2 or 0) + (M.has(k, "builder") and 0.1 or 0) + k.merit / 400
		if U.chance(p) then
			k.career = "Founder of a fast-growing startup"
			W.news(first .. ", " .. st.player.name .. "'s child, raises a seed round for a startup of their own.", "good")
		else
			k.career = "Founder (the startup is struggling)"
		end
		sim().milestone("kid_career")
		return first .. " is starting something of their own. You've written the first cheque."
	end
	local jobs = { "Analyst at a global bank", "Consultant at a strategy firm", "Software engineer at a big tech company", "Associate at a law firm",
		"Product manager at a unicorn", "Doctor in training", "Architect", "Journalist" }
	k.career = M.has(k, "builder") and "Software engineer at a big tech company" or M.has(k, "artistic") and "Designer at a studio" or U.pick(jobs)
	sim().milestone("kid_career")
	return first .. " starts work: " .. k.career .. "."
end

-- once a year (each Q4), children grow; fees are paid every quarter
function M.quarter(rep)
	local st = S()
	local kids = st.family and st.family.kids or {}
	if #kids == 0 then return end
	local fees = 0
	for _, k in ipairs(kids) do
		fees = fees + M.fees(k) / 4
		if (st.q - k.born) % 4 == 0 and st.q > k.born then
			local sc = k.school and school(k.school)
			local grow = (sc and sc.grow or 1) + (M.has(k, "bright") and 2 or 0) + (M.has(k, "rebel") and -1 or 0) + U.rnd(-1.5, 2) + (k.time or 0) * 0.6
			k.merit = U.clamp(k.merit + grow, 0, 100)
			k.time = 0
		end
	end
	if fees > 0 then
		st.player.savings = st.player.savings - fees
		rep.kid_fees = fees
	end
	-- a child raised by her husband: now and then, a reminder
	for _, k in ipairs(kids) do
		if k.secret and M.age(k) >= 5 and U.chance(0.04) then
			rep.love = rep.love or {}
			table.insert(rep.love, "You saw " .. k.name .. " at a party, holding " .. (k.mother or "her mother") .. "'s hand. " .. (k.sex == "f" and "She" or "He") .. " has your eyes.")
		end
	end
end
-- pay quietly for a child raised by another family (school or university)
function M.pay_quietly(k)
	k.quiet = true
	return "You arrange it through a trust, so nobody can trace it to you. " .. k.name .. " will have the best."
end

return M
