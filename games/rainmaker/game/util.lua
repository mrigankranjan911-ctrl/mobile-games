-- Small helpers shared by the simulation (pure Lua, no engine calls).
local M = {}

function M.clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function M.lerp(a, b, t) return a + (b - a) * t end
function M.rnd(a, b) return a + (b - a) * math.random() end
function M.irnd(a, b) return math.random(a, b) end
function M.chance(p) return math.random() < p end
function M.pick(t) return t[math.random(#t)] end
function M.round(v, d) local m = 10 ^ (d or 0); return math.floor(v * m + 0.5) / m end
-- a bell-ish random number: mean m, spread s
function M.gauss(m, s)
	local u = (math.random() + math.random() + math.random() + math.random() - 2) / 2 * 1.73
	return m + u * s
end
-- weighted pick: list of {item, weight}
function M.wpick(list)
	local tot = 0
	for _, e in ipairs(list) do tot = tot + e[2] end
	local r = math.random() * tot
	for _, e in ipairs(list) do r = r - e[2]; if r <= 0 then return e[1] end end
	return list[#list][1]
end
-- Poisson draw (small means)
function M.poisson(lambda)
	if lambda <= 0 then return 0 end
	local L, k, p = math.exp(-lambda), 0, 1
	repeat k = k + 1; p = p * math.random() until p <= L
	return k - 1
end
function M.copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = M.copy(v) end
	return o
end
function M.find(list, id)
	for i, e in ipairs(list) do if e.id == id then return e, i end end
end
function M.remove_value(list, v)
	for i = #list, 1, -1 do if list[i] == v then table.remove(list, i) return true end end
	return false
end
function M.remove_id(list, id)
	for i, e in ipairs(list) do if e.id == id then table.remove(list, i); return e end end
end
function M.count(list, fn)
	local n = 0
	for _, e in ipairs(list) do if fn(e) then n = n + 1 end end
	return n
end
function M.sum(list, fn)
	local n = 0
	for _, e in ipairs(list) do n = n + fn(e) end
	return n
end

-- Money is kept in rupee lakh (1 crore = 100 lakh). Indian formatting.
local function grp(n)
	-- 1234567 -> 12,34,567
	local s = tostring(math.floor(math.abs(n) + 0.5))
	if #s <= 3 then return s end
	local last3 = s:sub(-3)
	local rest = s:sub(1, -4)
	rest = rest:reverse():gsub("(%d%d)", "%1,"):reverse()
	if rest:sub(1, 1) == "," then rest = rest:sub(2) end
	return rest .. "," .. last3
end
M.grp = grp
function M.money(lakh, opts)
	opts = opts or {}
	local neg = lakh < 0
	local v = math.abs(lakh)
	local s
	if v < 1 then s = "₹" .. grp(v * 100000)
	elseif v < 100 then s = "₹" .. (v < 10 and string.format("%.1f", v) or string.format("%.0f", v)) .. "L"
	elseif v < 10000 then s = "₹" .. string.format(v < 1000 and "%.2f" or "%.1f", v / 100) .. " Cr"
	else s = "₹" .. grp(v / 100) .. " Cr" end
	s = s:gsub("%.0L$", "L"):gsub("%.00 Cr$", " Cr"):gsub("%.0 Cr$", " Cr")
	if neg then s = "–" .. s end
	if opts.sign and not neg and lakh > 0 then s = "+" .. s end
	return s
end
function M.pct(v, d) return string.format("%." .. (d or 0) .. "f%%", v * 100) end

-- quarter index (0 = Q1 of the first year) -> "Q1 FY27"
M.START_FY = 28
function M.qname(q)
	local fy = M.START_FY + math.floor(q / 4)
	return "Q" .. (q % 4 + 1) .. " FY" .. string.format("%02d", fy % 100)
end
local MON = { "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec", "Jan", "Feb", "Mar" }
-- month index (0 = April of the first FY) -> "Jun FY27"-ish label "Jun '26"
function M.mname(m)
	local i = m % 12
	local cal = 2000 + M.START_FY - 1 + math.floor(m / 12) + (i >= 9 and 1 or 0)
	return MON[i + 1] .. " '" .. string.format("%02d", cal % 100)
end

return M
