-- App shell: navigation, modal popups, toasts, saving, help.
local ui = require("game.ui")
local sim = require("game.sim")
local D = require("game.data")
local C, F = ui.COL, ui.FONT

local M = { screens = {}, nav = { name = "title", args = {} }, updater = nil }
local popups = {}
local current

M.SAVE = sys.get_save_file("crown_hearth", "save2")
M.SETTINGS = sys.get_save_file("crown_hearth", "settings")
M.CHECKPOINT = sys.get_save_file("crown_hearth", "season_start")

function M.save()
	local st = sim.state()
	if st and not st.combat then sys.save(M.SAVE, st) end
end
function M.has_save()
	local t = sys.load(M.SAVE)
	return t and t.version == 2 and t.player ~= nil
end
function M.load()
	local t = sys.load(M.SAVE)
	sim.set_state(t)
	sim.migrate()
	return t
end
-- the state as a season began, for when the line of the house ends
function M.load_checkpoint()
	local t = sys.load(M.CHECKPOINT)
	if not (t and t.player) then return M.load() end
	sim.set_state(t)
	sim.migrate()
	M.save()
	return t
end
function M.save_settings() sys.save(M.SETTINGS, ui.settings) end

local renders = 0
local rendering, pending = false, false
local function render()
	renders = renders + 1
	if rendering then pending = true return end
	rendering = true
	local guard = 0
	repeat
		pending = false
		guard = guard + 1
		ui.clear()
		M.updater = nil
		M.updater_ambient = false
		M.screens[M.nav.name](M.nav.args)
		if current and not pending then M.draw_popup(current) end
	until not pending or guard > 5
	rendering = false
end

function M.end_week()
	local summary, ranked, outcome = sim.end_week()
	local st = sim.state()
	-- a new season (Act 2 on) begins at your seat
	if st.act >= 2 then st.city = sim.seat() end
	M.save()
	if st.act >= 2 then sys.save(M.CHECKPOINT, st) end
	M.go("week_end", { summary = summary, ranked = ranked, outcome = outcome })
end

-- which map the player is on, and the location definitions for it
function M.city() local st = sim.state(); return st and st.city or "vale" end
function M.on_east() return M.city() == "east" end
function M.on_capital() return M.city() == "capital" end
function M.on_light() return sim.cities.LIGHT[M.city()] ~= nil end
function M.locations() return sim.cities.locations(M.city()) end
function M.loc_def(id) return sim.cities.loc_def(M.city(), id) end
-- the painting behind a location: Eastmarch places are ruined until their site is complete
function M.loc_bg(loc)
	if loc.site and M.on_east() and sim.province.active() then
		return loc.bg .. (sim.province.stage(loc.site) >= 3 and "_done" or "_ruin")
	end
	return loc.bg
end

function M.go(name, args)
	M.nav = { name = name, args = args or {} }
	render()
end
function M.refresh() render() end

-- popup { title=, text=, mood=, portrait=, buttons = { {label, fn}, ... } }
function M.popup(p)
	table.insert(popups, p)
	if not current then
		current = table.remove(popups, 1)
		ui.scroll_reset("popup_text")
		render()
		local m = current.mood
		if m == "good" or m == "coin" then ui.sfx("good") elseif m == "bad" then ui.sfx("bad"); ui.vibrate(40)
		elseif m == "love" then ui.sfx("love") elseif m == "level" then ui.sfx("fanfare"); ui.vibrate(80) end
	end
end
function M.msg(text, mood, title, on_close, scene)
	M.popup({ text = text, mood = mood, title = title, scene = scene, buttons = { { "Continue", on_close } } })
end

local function close(fn)
	current = table.remove(popups, 1)
	ui.scroll_reset("popup_text")
	local r = renders
	if fn then fn() end
	if renders == r then render() end
	if current then
		local m = current.mood
		if m == "love" then ui.sfx("love") elseif m == "level" then ui.sfx("fanfare") elseif m == "bad" then ui.sfx("bad") end
	end
end

function M.has_popup() return current ~= nil end

function M.draw_popup(p)
	ui.modal_from = #ui.regions + 1
	ui.box(-200, -400, 1120, 2080, C.shade)
	local w = 640
	local x = 40
	local tw = w - 80
	local has_pt = p.portrait ~= nil
	local th = ui.text_height(p.text or "", tw, F.body)
	local bh = #p.buttons * 92
	-- a painted scene (3:2) heads the card; it shrinks if the text is long
	local sh = 0
	if p.scene then
		local rest = th + 110 + bh + (p.title and 70 or 0) + (has_pt and 190 or 0)
		sh = math.max(0, math.min(380, 1220 - rest))
		if sh < 160 then sh = 0 end
	end
	-- too much to fit: the text scrolls inside the card, the buttons stay put
	local fixed = 110 + bh + (p.title and 70 or 0) + (has_pt and 190 or 0) + (sh > 0 and sh + 10 or 0)
	local max_h = ui.H - 60
	local text_h = th
	if fixed + th > max_h then text_h = math.max(160, max_h - fixed) end
	local h = text_h + fixed
	h = math.max(h, 260)
	local y = math.max(30, (ui.H - h) / 2)
	local panel = ui.panel("parchment", x, y, w, h)
	local ty = y + 36
	if sh > 0 then
		local sw = math.min(w - 40, sh * 1.5)
		ty = y + 20
		ui.img(ui.scene_tex(p.scene), ui.W / 2 - sw / 2, ty, sw, sw / 1.5)
		ty = ty + sw / 1.5 + 26
	end
	if has_pt then
		ui.portrait(p.portrait, ui.W / 2 - 80, ty, 160)
		ty = ty + 190
	end
	if p.title then
		local col = (p.mood == "bad" and vmath.vector4(0.55, 0.12, 0.08, 1)) or (p.mood == "love" and vmath.vector4(0.6, 0.15, 0.3, 1)) or C.ink
		ui.ink(p.title, x + 40, ty, tw, { font = F.head, align = "center", color = col })
		ty = ty + 70
	end
	if text_h < th then
		local sy = ui.scroll_begin("popup_text", x + 20, ty - 6, w - 40, text_h + 12)
		ui.ink(p.text or "", x + 40, sy + 6, tw)
		ui.scroll_end(th + 12)
	else
		ui.ink(p.text or "", x + 40, ty, tw)
	end
	local by = y + h - bh - 24
	for i, b in ipairs(p.buttons) do
		ui.button(b[1], x + 60, by + (i - 1) * 92, w - 120, 78, function() close(b[2]) end, { enabled = b.enabled ~= false })
	end
	ui.pop(panel)
	if p.mood == "love" then ui.burst(360, y + 60, C.love, 18)
	elseif p.mood == "level" then ui.burst(360, y + 60, C.gold, 34) end
end

-- toasts: drained from sim.state().toasts after actions
function M.show_toasts()
	local st = sim.state()
	if not st or #st.toasts == 0 then return end
	local y = 150
	for i = 1, math.min(3, #st.toasts) do
		local t = st.toasts[i]
		local col = C[t.k] or C.text
		local th = ui.text_height(t.t, 600, F.small)
		local n = ui.panel("dark", 40, y, 640, th + 28)
		ui.text(t.t, 60, y + 14, 600, { font = F.small, color = col })
		gui.animate(n, "color.w", 0, gui.EASING_INQUAD, 0.6, 2.6 + i * 0.4)
		y = y + th + 36
	end
	st.toasts = {}
end

M.HELP = {
	{ "Your goal", "Rise from a penniless Commoner to a Landholder of the Vale of Thornmere within a year - while uncovering the Ashfall conspiracy, and building whatever life you choose: friends, lovers, a family, rivals." },
	{ "Time", "Each week has 5 time slots: Morning, Midday, Afternoon, Evening and Night. Doing something somewhere on the map uses one slot - talk, work, fight. If you tapped a place by mistake, go back to the map for free. When the slots run out, the week ends." },
	{ "Places", "At each place you can do its activity once (trade, hunt, quests, dice, pray, rest) and talk to everyone there. People keep schedules - learn where to find them." },
	{ "People", "Conversations are short scenes: pick a reply. Each person loves one tone of talk and hates another - watch their reactions and learn. Gifts work the same way." },
	{ "Romance", "Flirt, date and spend the night together, at any hour. Lovers can become spouses. As a commoner you may wed once; as a lord (Act 2 on) your house can hold four wives and five concubines. Wives accept each other, but a mistress on the side risks jealousy and scandal. On the map and in each place, W marks a wife and C a concubine. Daughters of the great houses and of foreign courts need their family's leave: a duchy's opinion of 15 (20 for a concubine), a kingdom's relations of 25 (35). Aelthir's royals live at their own court and visit Highcrown about one season a year; a King can ride to Aelthir whenever he likes." },
	{ "Building Highcrown", "As King you build your capital (tap Build on the map, or the throne's desk). Improve the palace, cathedral, market, caravanserai, inn, guildhall and gardens (two seasons a stage); raise new buildings - a mint, a university, a house of healing, a fountain, a foreign quarter, the Queen's Court, a playhouse and baths (three seasons, as many at once as you can pay for); and four monuments, one at a time: the Grand Temple, the Golden Palace, a Triumphal Arch and the Colosseum. Every fifth build fills a new quarter of the city; at fifteen, with a monument among them, Highcrown becomes a city of marble. Drag the map to look around." },
	{ "The arena", "Every season has its show: beast hunts in spring, gladiators (or, once the Colosseum stands, a sea-fight on the flooded floor) in summer, war games in autumn and the King's tourney in winter. Fight, bet, or as King hold the games for the crowd. A captured rebel can be sent to fight there." },
	{ "Visitors", "Thornmere keeps its own folk, but the Eastmarch and Highcrown draw visitors: traders, farm wives, fishwives, players and pilgrims from the north, the south, the far isles, the fae hills and the elven woods. They stay a season or two and go home; the more trade, the more come. A few - an elven pelt trader, a sea-elf navigator, a spice merchant, a silk merchant, a horse trader and a dwarf gem trader - travel the realm's roads from city to city and back. Win one's heart, or ask her to stay, and she stays." },
	{ "Growing stronger", "Everything you do earns XP. Each level gives 2 attribute points and a perk. Better gear from the market and quests makes a big difference." },
	{ "The quest board", "Every foe has a fixed level: a wolf is always level 1, a dragon level 24. Each week the guild posts three contracts - Routine (below your level), Dangerous (around it) and Deadly (above it). As you grow, bigger beasts come onto the board." },
	{ "Rising in station", "Your Journal shows exactly what you need for the next rank. The story chapters open new doors - including the castle." },
	{ "The court", "The Court button lists the royal family, the great houses and (later) the elven royals of Aelthir. Royal favour grows when you pay respects at the castle, finish story chapters and give royals gifts they like. With enough favour, renown and land, petition the King for a province." },
	{ "Governing (Act 2)", "Each turn is a season. Peasants farm (land tax and grain); townsfolk and caravans trade (market tax, tolls, trade). Morale is productivity, from 70% to 125%. Spend on the army, upkeep of what you build, new building and the King's 15% share. Spring sows, summer brings caravans and raids, autumn the harvest, winter hunger. Surplus grain is sold; a shortfall forces a choice. Two seasons of peasant morale under 20 means revolt." },
	{ "The Red Hand", "Raiders from the hills grow bolder as you grow richer. Scouts warn you a season ahead with the horde's size - better scouting, a narrower guess. Keep standing troops (they cost upkeep) or call up levies when a raid comes. Fight in the field, hold the walls, or pay them off. In battle, read the horde's move and play the card that counters it." },
	{ "Royal intrigue", "As governor, even royalty is within reach. A royal lover makes the court whisper every season; the Crown tab of the council shows how loud. Cunning, charm, the King's friendship, a loyal lady-in-waiting and paid servants keep it quiet. At 70 the King's spymaster comes asking; at 100 the King knows. A child by the Queen will be raised as the King's own." },
	{ "The throne", "The King has no son. Win a princess's heart, then ask the King for her hand from her profile: he wants royal favour 65, the Eastmarch half rebuilt, no other spouse, quiet at court and 1200 crowns for the wedding. Before the year is out, the crown." },
	{ "Endings", "Act 2 has six: Long Live the King, The Usurper, The Hidden Dynasty, Lord of Two Realms, Warden of the East and Exile in Aelthir. Act 3 adds The Power Behind the Throne, The Conqueror, The Lawful King and The Queen's Consort - each the start of a reign - and four falls: executed, fled, the war lost, revoked." },
	{ "Towns and travel", "Thornmere, the Eastmarch and Highcrown are full towns; the six duchy seats and three foreign capitals each have a castle, an inn and a market. People live in their own town and stay there. Travel takes one time slot. Ask a lover to come and live with you from her menu - she may say no. Maelis keeps house wherever you go." },
	{ "The realm (Act 3)", "When the Eastmarch is fully rebuilt the King grants its charter: you become a duke, one of seven seals. Six great houses each have a public demand, a private motive and a red line; their stance (with you, with the Crown, neutral) shows on the realm map with its reasons. Three realm actions a season: envoys, spies, meeting demands, secret pledges, invitations, foreign embassies and aid (always with its terms)." },
	{ "Three roads to the throne", "The Queen's regency: a son the court believes is the King's, a plot against the King (poison, a hunt, a fever), then four of seven seals make the Queen regent and you Chancellor. Open war: every house chooses a side; beat the royal army and hold Highcrown two seasons. Marriage and the seals: up to four wives and five concubines; a wife of royal blood gives you a claim, and five seals of seven make the King step down." },
	{ "Ruling", "As King you keep two purses. The exchequer takes in Highcrown's trade, the Crown lands, the duchies' dues and the Eastmarch's rents (a steward runs it for you), and pays the palace, your household (about 20 crowns a season for each wife and concubine), the army and your salary. Your salary is not lost: it moves from the exchequer to your own purse, which pays for feasts, tourneys, hunts and weddings. The great houses and friendly kingdoms come to Highcrown for your feasts, tourneys, weddings and the Colosseum games. Each season: three decrees, three realm actions, two petitions. Grain feeds the city and the army; the duchies send levies. Watch stability, legitimacy, the people and your stress." },
	{ "Troubles and works", "Witches, pirates, bandits, usurpers, raiders and worse break out in the duchies - one or two a year, more when the realm is unsteady or a house is angry. Ride out yourself (a real fight, a time slot, the best reward and the leader taken alive), send men (odds shown), or leave it to the duke and pay for it in his love. Captives you spare live at court and may warm to you. Twelve great works take a year each and help for ever. A house that stays angry for years will rebel; the others choose a side." },
	{ "Your age", "You start at twenty and age a year every four seasons. The chronicle remembers how old you were when you took the throne." },
	{ "Finery", "Each town's market sells its own goods. In Highcrown's workshops the rich commission masterworks - choose the piece, the metal and the stone. People stare: respect, renown and, on the throne, legitimacy." },
	{ "Combat", "Watch what the enemy is about to do. Guard against heavy blows, use Tricks to break a guard, Strike when they attack. Tap Strike when the ring meets the circle for a critical hit." },
}

return M
