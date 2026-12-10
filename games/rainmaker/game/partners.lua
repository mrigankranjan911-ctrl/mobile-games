-- Systems integrators (0.5.0): a channel for big deals. A large SI resells your licences fifty at a
-- time and pulls your engineers into its programmes; in return it keeps a margin (20-35%), owns the
-- client relationship, and minds when you sell services direct to the big clients it works with.
local U = require("game.util")
local D = require("game.data")
local W = require("game.world")
local M = {}
local SIM_MOD = "game.sim"
local function sim() return require(SIM_MOD) end
local function S() return sim().state() end
local BIZ_MOD = "game.biz"     -- lazy: biz requires this module

-- tier 1 small (one city), 2 mid (India and a foreign hub), 3 large (everywhere)
M.TIERS = {
	{ name = "Boutique SI", disc = 0.2, brand = 8, reach = 0.7, sizes = { "mid", "large" }, lic = 1.5, fte = 1.0 },
	{ name = "Mid-size SI", disc = 0.27, brand = 25, reach = 1.0, sizes = { "large", "ent" }, lic = 2.5, fte = 1.3 },
	{ name = "Global SI", disc = 0.35, brand = 45, reach = 1.4, sizes = { "ent" }, lic = 4, fte = 1.6 },
}
local LIST = {
	{ "Accentrix", 3, "newyork" }, { "Infonix Global", 3, "bengaluru" }, { "Kognizent", 3, "newyork" }, { "Capjemina", 3, "london" },
	{ "Persistix Systems", 2, "mumbai" }, { "Hexaworks", 2, "delhi" }, { "Mindgate Technologies", 2, "bengaluru" }, { "Northgate Digital", 2, "london" },
	{ "Saffron Digital", 1, "delhi" }, { "Kestrel Partners", 1, "sanfrancisco" }, { "Bandra Bay Consulting", 1, "mumbai" }, { "Southbank Solutions", 1, "melbourne" },
}
function M.ensure()
	local st = S()
	if st.sis then return st.sis end
	st.sis = {}
	for _, e in ipairs(LIST) do
		table.insert(st.sis, { id = W.nid("si"), name = e[1], tier = e[2], city = e[3], rel = U.irnd(5, 20), status = "none", deals = 0, won = 0 })
	end
	return st.sis
end
function M.get(id) for _, si in ipairs(M.ensure()) do if si.id == id then return si end end end
function M.partners()
	local out = {}
	for _, si in ipairs(M.ensure()) do if si.status == "partner" then table.insert(out, si) end end
	return out
end
function M.tier(si) return M.TIERS[si.tier] end
function M.cities(si)
	if si.tier == 3 then local out = {} for _, c in ipairs(D.CITIES) do table.insert(out, c.id) end return out end
	if si.tier == 2 then return { si.city, "delhi", "bengaluru", "mumbai" } end
	return { si.city }
end
-- the alliance head you deal with: a contact with a face
function M.contact_of(si)
	local st = S()
	if si.contact then for _, c in ipairs(st.contacts) do if c.id == si.contact then return c end end end
	local sex = U.chance(0.3) and "f" or "m"
	local pt, name, age = W.face({ "v4_si", "client_gl", "client_in" }, sex, si.city)
	local c = W.add_contact({ name = name, sex = sex, kind = "partner", si = si.id, title = si.tier == 3 and "Global alliances head" or "Partner, alliances",
		sen = 4, rel = si.rel, city = si.city, pt = pt, age = age })
	si.contact = c.id
	return c
end
-- what it takes to sign them
function M.can_sign(si)
	local co = S().co
	local t = M.tier(si)
	if si.status == "partner" then return false, "Already a partner." end
	if co.brand < t.brand then return false, si.name .. " only partners with established names (brand " .. t.brand .. "+; yours is " .. math.floor(co.brand) .. ")." end
	if #require(BIZ_MOD).live_offerings() == 0 then return false, "Nothing to sell through them yet." end
	if si.rel < 55 then return false, "Not close enough yet (relationship " .. math.floor(si.rel) .. " of 55)." end
	return true
end
-- a meeting with their alliance team (one slot): relationship, then a partnership
function M.meet(si)
	local p = S().player
	local c = M.contact_of(si)
	local d = 10 + p.charisma / 10 + p.skills.sales / 12
	si.rel = U.clamp(si.rel + d, 0, 100)
	si.touched = S().q
	si.warned = nil
	M.log(si, math.floor(d), "you met their alliance team")
	if c then W.touch(c, 8); c.rel = math.max(c.rel, si.rel) end
	local ok = M.can_sign(si)
	if ok then
		si.status = "partner"; si.since = S().q
		sim().milestone("si_partner")
		W.news(S().co.name .. " signs a partnership with " .. si.name .. ".", "good")
		return si.name .. " signs a partnership. Expect their deals from next quarter: they keep " .. math.floor(M.tier(si).disc * 100) .. "% of the value.", "good"
	end
	local _, why = M.can_sign(si)
	return "Good meeting with " .. si.name .. " (relationship " .. math.floor(si.rel) .. "). " .. (why or ""), nil
end
-- a relationship with a partner's alliance head also moves the partnership
function M.touch(si, d)
	si.rel = U.clamp(si.rel + d, 0, 100)
	si.touched = S().q
	M.log(si, math.floor(d + 0.5), "time with their people")
end

-- each quarter: partners bring deals; relationships cool without care; going direct annoys them
function M.quarter(rep)
	local st = S()
	local B = require(BIZ_MOD)
	local E = require("game.econ")
	local offers = B.live_offerings()
	for _, si in ipairs(M.ensure()) do
		if si.status == "partner" then
			if #offers > 0 then
				local t = M.tier(si)
				local n = U.poisson(t.reach * (si.rel / 70) * E.r(st.econ).leads)
				for _ = 1, n do
					local pool = {}
					local where = {}
					for _, c in ipairs(M.cities(si)) do where[c] = true end
					for _, cl in ipairs(st.clients) do
						if where[cl.city] and cl.status ~= "client" then
							local fits = false
							for _, sz in ipairs(t.sizes) do if sz == cl.size then fits = true end end
							local busy = false
							for _, d in ipairs(st.co.deals) do if d.client == cl.id then busy = true end end
							if fits and not busy then table.insert(pool, cl) end
						end
					end
					if #pool > 0 then
						local cl = U.pick(pool)
						local d = B.new_deal(cl, U.pick(offers).id, "si")
						d.si = si.id
						d.disc = t.disc
						-- SIs buy in bulk and staff big programmes
						for _, pt in ipairs(d.parts) do
							if pt.kind == "product" then pt.lic = math.floor(pt.lic * t.lic / 5 + 0.5) * 5; pt.sub = U.round(pt.lic * pt.lprice, 1); pt.acv = pt.sub
							else pt.fte = math.max(1, math.floor(pt.fte * t.fte + 0.5)); pt.fee = U.round(pt.fte * pt.rate, 1); pt.acv = pt.fee * 12 end
						end
						B.price_deal(d)
						si.deals = si.deals + 1
						rep.si_deals = (rep.si_deals or 0) + 1
					end
				end
			end
			-- a partnership needs looking after: unseen for two quarters, it cools; deals you close with
			-- them keep it warm (see M.won)
			if (si.touched or si.since or 0) < st.q - 1 then si.rel = math.max(0, si.rel - 3); M.log(si, -3, "you haven't met them lately") end
			-- below 25 they warn you first; they walk only if it's still there a quarter later (0.5.6)
			if si.rel < 25 then
				if si.warned and si.warned < st.q then
					si.status = "lapsed"; si.warned = nil
					rep.si_lapsed = si.name
					W.news(si.name .. " quietly drops " .. st.co.name .. " as a partner.", "bad")
				elseif not si.warned then
					si.warned = st.q
					rep.si_warn = si.name
				end
			else si.warned = nil end
		elseif si.rel > 0 and (si.touched or -9) < st.q - 2 then
			si.rel = math.max(0, si.rel - 1)
		end
	end
end
-- a won SI deal
function M.won(d)
	local si = M.get(d.si)
	if si then si.won = si.won + 1; si.rel = math.min(100, si.rel + 4); M.log(si, 4, "a deal won together") end
end
-- 0.5.6: who an SI actually works with. A big client may have an incumbent SI (global firms sit in
-- about half the enterprises in their markets, mid-size ones in some, boutiques in a few at home).
function M.incumbent(cl)
	if cl.size ~= "large" and cl.size ~= "ent" then return nil end
	if cl.si_inc == nil then
		cl.si_inc = false
		-- half the enterprises and a quarter of large companies run with an SI; bigger firms get more of them
		if U.chance(cl.size == "ent" and 0.5 or 0.25) then
			local w = {}
			for _, si in ipairs(M.ensure()) do
				for _, c in ipairs(M.cities(si)) do if c == cl.city then table.insert(w, { si.id, si.tier }) break end end
			end
			if #w > 0 then cl.si_inc = U.wpick(w) end
		end
	end
	return cl.si_inc and M.get(cl.si_inc) or nil
end
-- note a change in a partnership, for the "why" in the Partners list
function M.log(si, d, why)
	local q = S().q
	if not si.log or si.log.q ~= q then si.log = { q = q } end
	table.insert(si.log, { d = d, why = why })
end
-- winning a new big account yourself. Licences only: the incumbent SI sees implementation work and is
-- pleased. Services: you're on their turf, and they mind in proportion to how much of the deal it is.
-- Nobody else cares; at most 10 points lost a quarter this way.
function M.direct_win(client, svc_share)
	local si = M.incumbent(client)
	if not si or si.status ~= "partner" then return nil end
	if svc_share <= 0.05 then
		si.rel = math.min(100, si.rel + 2); M.log(si, 2, "your licences at " .. client.name .. " mean work for them")
		return si.name .. " likes your win at " .. client.name .. ": your software means implementation work for them.", "good"
	end
	local q = S().q
	if si.direct_q ~= q then si.direct_q, si.direct_hit = q, 0 end
	local hit = math.min(10 - si.direct_hit, math.floor((2 + 5 * svc_share) * (1 + 0.15 * si.tier) + 0.5))
	if hit <= 0 then return nil end
	si.direct_hit = si.direct_hit + hit
	si.rel = math.max(0, si.rel - hit)
	M.log(si, -hit, "you won services at " .. client.name .. ", their client")
	return si.name .. " minds you selling services direct at " .. client.name .. ", one of their clients.", "bad"
end
-- what moved a partnership this quarter (and last)
function M.why(si)
	if not si.log then return nil end
	local parts = {}
	for _, e in ipairs(si.log) do table.insert(parts, (e.d > 0 and "+" or "–") .. math.abs(e.d) .. " " .. e.why) end
	return table.concat(parts, "; ")
end

return M
