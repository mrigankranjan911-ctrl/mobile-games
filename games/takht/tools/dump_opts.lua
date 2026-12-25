package.path = "./?.lua;" .. package.path
local files = { "game.matters", "game.khas", "game.arcs_a", "game.arcs_b", "game.camp", "game.court" }
local seen = {}
local function walk(t, src, depth)
  if type(t) ~= "table" or depth > 8 or seen[t] then return end; seen[t] = true
  if t.l and t.tr then io.write(src, "\t", t.tr, "\t", t.l, "\t", (t.g or ""):sub(1, 90), "\n") end
  for k, v in pairs(t) do if type(v) == "table" then walk(v, src, depth + 1) end end
end
for _, f in ipairs(files) do local ok, m = pcall(require, f); if ok then walk(m, f, 0) else io.stderr:write(f, " ", tostring(m), "\n") end end
