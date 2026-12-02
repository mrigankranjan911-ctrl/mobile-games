-- The rotating cast (1.3.1): people who come to town for a season or two and then go home.
-- Portraits from art pack v10 (assets/portraits/v01..v40.jpg); a visitor marked pending = true would be
-- skipped until her portrait is in. sched: trader, farmer, player (entertainer), pilgrim, blade, scholar.
-- look: what the portrait prompt asks for - real, varied faces, attractive in their own way.
local M = {}

M.LIST = {
	-- V1: the south and the desert
	{ p = "v01", first = "Zainab", house = "Qadir", race = "human", sex = "f", age = 34, rank = 2, prof = "Spice merchant", from = "the Amber Reach", sched = "trader",
		look = "an oval face, deep brown skin, a strong nose with a small gold ring, kohl-lined eyes, saffron and indigo headscarf" },
	{ p = "v02", first = "Folasade", house = "Adeyemi", race = "human", sex = "f", age = 41, rank = 2, prof = "Cloth and dye trader", from = "Southreach", sched = "trader",
		look = "very dark skin, short natural hair flecked with grey, a broad smile with a gap between her front teeth, tall, indigo-dyed robes" },
	{ p = "v03", first = "Yasmin", house = "Farrah", race = "human", sex = "f", age = 27, rank = 2, prof = "Perfumer", from = "the Amber Reach", sched = "trader",
		look = "a striking beauty: olive skin, heavy dark brows, a long elegant nose, wild black curls, a beauty mark on her cheek, embroidered vest" },
	{ p = "v04", first = "Tamar", house = "Ben-Ezra", race = "human", sex = "f", age = 46, rank = 2, prof = "Caravan mistress", from = "Southreach", sched = "trader",
		look = "sun-weathered brown skin, deep laugh lines, a salt-and-pepper braid, broad shoulders, a sun-faded leather coat" },
	-- V2: the north
	{ p = "v05", first = "Sigrid", house = "Bearsdottir", race = "human", sex = "f", age = 38, rank = 2, prof = "Fur trader", from = "Varrow", sched = "trader",
		look = "tall and broad-shouldered, ruddy cheeks, pale blue eyes, thick blonde braids, a small scar on her chin, a bear-fur mantle" },
	{ p = "v06", first = "Hekla", house = "Ambersson", race = "human", sex = "f", age = 29, rank = 2, prof = "Amber trader", from = "Varrow", sched = "trader",
		look = "freckles everywhere, a snub nose, round cheeks, a wild mop of copper hair, a knitted wool cap, amber beads" },
	{ p = "v07", first = "Aud", house = "Saltwife", race = "human", sex = "f", age = 52, rank = 1, prof = "Salt-fish seller", from = "Varrow", sched = "farmer",
		look = "wiry, square jaw, short-cropped white hair, wind-chapped red skin, an oilskin coat, a dry half-smile" },
	{ p = "v08", first = "Liv", house = "Runesong", race = "human", sex = "f", age = 23, rank = 1, prof = "Skald", from = "Varrow", sched = "player",
		look = "a striking beauty: tall, a long face, very pale, white-blonde hair shaved on one side with braids on the other, runic tattoos on her neck" },
	-- V3: the far isles and the steppe
	{ p = "v09", first = "Mei-Lin", house = "Shao", race = "human", sex = "f", age = 31, rank = 2, prof = "Silk merchant", from = "the Jade Isles", sched = "trader",
		look = "a striking beauty: East Asian, a small mouth, hair in a lacquered bun with long pins, jade-green silk" },
	{ p = "v10", first = "Hoshi", house = "Tanaka", race = "human", sex = "f", age = 26, rank = 2, prof = "Tea merchant", from = "the Jade Isles", sched = "trader",
		look = "East Asian, short blunt-cut black hair, freckles, a lopsided grin, slim, a plain grey-blue quilted jacket" },
	{ p = "v11", first = "Altani", house = "of the Grass Sea", race = "human", sex = "f", age = 35, rank = 2, prof = "Horse trader", from = "the steppe", sched = "trader",
		look = "a striking beauty: a wind-burnt face with red cheeks, Mongolian features, two long black braids, a fur-trimmed felt hat, a confident stare" },
	{ p = "v12", first = "Saran", house = "of the Grass Sea", race = "human", sex = "f", age = 44, rank = 2, prof = "Falconer", from = "the steppe", sched = "blade",
		look = "lean and weathered, a hooked nose, grey streaks in her black hair, a hooded falcon on her leather-gloved shoulder" },
	-- V4: the coast and the rivers
	{ p = "v13", first = "Morwenna", house = "Pengelly", race = "human", sex = "f", age = 39, rank = 1, prof = "Fishwife", from = "the Saltcoast", sched = "farmer",
		look = "loud and lively, a freckled sunburnt face, auburn hair under a kerchief, strong forearms, an apron, a wide laugh" },
	{ p = "v14", first = "Keziah", house = "Pearlwater", race = "human", sex = "f", age = 30, rank = 2, prof = "Pearl trader", from = "the Saltcoast", sched = "trader",
		look = "a striking beauty: dark brown skin, short tight curls, lean muscular shoulders of a diver, a single pearl on a cord at her throat" },
	{ p = "v15", first = "Bettany", house = "Bargeman", race = "human", sex = "f", age = 33, rank = 1, prof = "Bargewoman", from = "Goldhaven", sched = "blade",
		look = "tall and bony, a long nose, mousy brown hair in a messy bun, sleeves rolled up, an anchor tattoo on her forearm" },
	{ p = "v16", first = "Nell", house = "Oyster", race = "human", sex = "f", age = 48, rank = 1, prof = "Oyster seller", from = "Greymere", sched = "farmer",
		look = "rosy cheeks, merry eyes, a missing side tooth when she smiles, a knitted shawl" },
	-- V5: the farms
	{ p = "v17", first = "Hester", house = "Curdwell", race = "human", sex = "f", age = 36, rank = 1, prof = "Cheesemaker", from = "Greenvale", sched = "farmer",
		look = "apple cheeks and dimples, honey-brown hair under a linen cap, a calm, kind face" },
	{ p = "v18", first = "Dilys", house = "Goosefoot", race = "human", sex = "f", age = 28, rank = 1, prof = "Goose-girl", from = "Greenvale", sched = "farmer",
		look = "gangly, freckled, ears that stick out through lank fair hair, a huge open smile, a straw hat pushed back" },
	{ p = "v19", first = "Agnete", house = "Woolbridge", race = "human", sex = "f", age = 42, rank = 2, prof = "Wool trader", from = "Stonewatch", sched = "trader",
		look = "a square face, heavy brows, dark hair streaked grey, strong arms, a sheepskin vest, a no-nonsense look" },
	{ p = "v20", first = "Bridget", house = "Applegarth", race = "human", sex = "f", age = 31, rank = 1, prof = "Cider-maker", from = "Greymere", sched = "farmer",
		look = "a round face, a snub nose, a riot of red curls, a gap-toothed grin, an apple-green bodice" },
	-- V6: the fae
	{ p = "v21", first = "Thistle", house = "of the Hollow Hills", race = "fae", sex = "f", age = 30, rank = 1, prof = "Charm-seller", from = "the Hollow Hills", sched = "trader",
		look = "small, a sharp chin, very large dark eyes, lilac-grey skin, moss-green hair, gold freckles, pointed ears" },
	{ p = "v22", first = "Bramble", house = "Meadmaker", race = "fae", sex = "f", age = 33, rank = 1, prof = "Mead-seller", from = "the Hollow Hills", sched = "farmer",
		look = "rosy and impish, berry-purple hair with leaves tangled in it, pointed ears, a sly merry smile" },
	{ p = "v23", first = "Lumen", house = "Glasswing", race = "fae", sex = "f", age = 29, rank = 2, prof = "Glassblower", from = "the Hollow Hills", sched = "trader",
		look = "a striking beauty: tall and slender, very pale with faintly glowing freckles, short silver-white hair, one blue eye and one amber" },
	{ p = "v24", first = "Mab", house = "Hollin", race = "fae", sex = "f", age = 50, rank = 1, prof = "Fortune-teller", from = "the Hollow Hills", sched = "player",
		look = "looks fifty, a sharp knowing face, crow-black hair gone grey at the temples, a cloak of crow feathers, many rings" },
	-- V7: elves (not the ethereal kind)
	{ p = "v25", first = "Eirlys", house = "Tidecaller", race = "elf", sex = "f", age = 90, rank = 2, prof = "Ship's navigator", from = "the Saltcoast", sched = "blade",
		look = "a striking beauty: a sea-elf, weathered tan skin and freckles, short salt-bleached hair, a scar through one eyebrow, a gold hoop in a pointed ear" },
	{ p = "v26", first = "Tavi", house = "of the Deepwood", race = "elf", sex = "f", age = 70, rank = 2, prof = "Pelt trader", from = "the Deepwood", sched = "trader",
		look = "a striking beauty: a wood-elf, dark brown skin, shaved head with leaf tattoos, lean, many rings in her long ears" },
	{ p = "v27", first = "Aeloria", house = "Starreach", race = "elf", sex = "f", age = 310, rank = 2, prof = "Astronomer", from = "Aelthir", sched = "scholar",
		look = "an elf who looks middle-aged, round spectacles, ink on her fingers, grey-streaked hair in a messy bun, an absent-minded smile" },
	{ p = "v28", first = "Fenna", house = "Halfmoon", race = "elf", sex = "f", age = 32, rank = 1, prof = "Minstrel", from = "Silverwood", sched = "player",
		look = "a half-elf, a round face, a nose that was once broken, curly brown hair, a lute strap over her shoulder, an easy laugh" },
	-- V8: dwarves, halflings and orcs
	{ p = "v29", first = "Brunhild", house = "Goldvein", race = "dwarf", sex = "f", age = 95, rank = 2, prof = "Gem trader", from = "the Deep Holds", sched = "trader",
		look = "short and strong, a broad face, thick red braids with gold rings, a jeweller's loupe on a chain, a shrewd smile" },
	{ p = "v30", first = "Ottilie", house = "Crumbcake", race = "halfling", sex = "f", age = 45, rank = 1, prof = "Pie-seller", from = "Greenvale", sched = "farmer",
		look = "tiny and apple-cheeked, curly grey-brown hair, flour on her cheek, a gingham kerchief, beaming" },
	{ p = "v31", first = "Marta", house = "Underbough", race = "halfling", sex = "f", age = 38, rank = 1, prof = "Pipeweed trader", from = "Greenvale", sched = "trader",
		look = "a halfling, a wide face, dark hair in two buns, a long clay pipe in her teeth, a waistcoat with brass buttons" },
	{ p = "v32", first = "Grazka", house = "Ashmaw", race = "orc", sex = "f", age = 32, rank = 2, prof = "Caravan guard", from = "the Ashmaw hills", sched = "blade",
		look = "an orc, grey-green skin, small tusks, shaved sides with a black topknot, heavy earrings, a warm crinkly smile" },
	-- V9: players, pilgrims and healers
	{ p = "v33", first = "Rosalie", house = "Highwire", race = "human", sex = "f", age = 26, rank = 1, prof = "Acrobat", from = "Goldhaven", sched = "player",
		look = "muscular shoulders, cropped dark hair, painted stars at the corner of one eye, a striped performer's top" },
	{ p = "v34", first = "Esperanza", house = "Solana", race = "human", sex = "f", age = 37, rank = 1, prof = "Dancer", from = "Southreach", sched = "player",
		look = "a striking beauty: brown skin, black curls pinned with red flowers, a wide mouth, a beauty mark, a fringed shawl, a bold look" },
	{ p = "v35", first = "Alys", house = "of the Road", race = "human", sex = "f", age = 33, rank = 1, prof = "Pilgrim", from = "the far west", sched = "pilgrim",
		look = "a plain long face, kind tired eyes, freckles, a grey wool hood, a pilgrim's scallop badge" },
	{ p = "v36", first = "Ilse", house = "Marrowfield", race = "human", sex = "f", age = 50, rank = 2, prof = "Physician", from = "Varrow", sched = "scholar",
		look = "gaunt and sharp, half-moon spectacles, grey hair cropped short, a black scholar's coat, a dry wit in her eyes" },
	-- V10: four men of the road
	{ p = "v37", first = "Rashid", house = "Qadir", race = "human", sex = "m", age = 45, rank = 2, prof = "Carpet merchant", from = "the Amber Reach", sched = "trader",
		look = "a heavy beard dyed with henna, a white turban, laugh lines, a fine embroidered robe" },
	{ p = "v38", first = "Jae", house = "Wen", race = "human", sex = "m", age = 36, rank = 2, prof = "Ink and paper trader", from = "the Jade Isles", sched = "trader",
		look = "East Asian, a topknot, a thin moustache, ink-stained fingers, a dark blue scholar's robe" },
	{ p = "v39", first = "Gunnar", house = "Walrusbane", race = "human", sex = "m", age = 50, rank = 2, prof = "Ivory trader", from = "Varrow", sched = "trader",
		look = "huge, bald, a braided grey beard, a walrus-tooth necklace, fur over his shoulders" },
	{ p = "v40", first = "Tobias", house = "Drover", race = "human", sex = "m", age = 29, rank = 1, prof = "Cattle drover", from = "Greenvale", sched = "farmer",
		look = "lanky and sunburnt, a crooked nose, a battered straw hat, a red neckerchief" },
}
-- art pack v10 arrived 2 Dec 2026: everyone above is in

-- cast members who now come and go (their portraits exist already)
-- (Thornmere keeps its own small cast: 1.3.3 sent Osric, Kurg, Lark and Wren home for good)
M.CAST_VISITORS = {
	p65 = { from = "Goldhaven", sched = "player" },           -- Odalys, bard
}
M.SETTLED_AGAIN = { p14 = true, p16 = true, p17 = true, p24 = true }

-- a select few travel the realm on a circuit, a season or two at each stop, there and back again
M.CIRCUITS = {
	v26 = { "silverwood", "east", "capital", "goldhaven" },   -- Tavi, wood-elf pelts, east to west
	v25 = { "saltcoast", "goldhaven", "capital", "silverwood" }, -- Eirlys, sea-elf navigator, west to east
	v01 = { "amber", "southreach", "capital", "east" },       -- Zainab, spices up from the desert
	v09 = { "goldhaven", "capital", "east" },                 -- Mei-Lin, silk from the western ports
	v11 = { "east", "capital", "greenvale" },                 -- Altani, horses off the steppe
	v29 = { "stonewatch", "capital", "southreach" },          -- Brunhild, gems from the Deep Holds
}

M.BIO = {
	v01 = "Zainab sells pepper, saffron and cardamom by the pinch and gossip by the handful. She haggles like a general and laughs like a bell, and she has buried one husband and refused four more.",
	v02 = "Folasade's indigo is the deepest blue north of the sea. She came to sell cloth and stays to argue philosophy with anyone who will sit with her past midnight.",
	v03 = "Yasmin blends scents for duchesses and will make one for you if she likes you - she says a perfume tells her more about a person than their face does.",
	v04 = "Tamar has walked forty caravans across the Amber waste and lost only one camel, which she still mourns. She trusts people slowly and completely.",
	v05 = "Sigrid can carry a bale of furs on each shoulder and outdrink the Watch. Under the bluster she is lonely, and she misses the long northern nights.",
	v06 = "Hekla sells amber with insects trapped inside and tells a story for every one. She has never seen a summer this warm and keeps taking her cap off in wonder.",
	v07 = "Aud has fished the northern sea for forty years and fears nothing but a calm. She speaks in short sentences and every one of them lands.",
	v08 = "Liv sings the old sagas in a voice that stops the tavern dead. She wants a new saga to sing - preferably one with a hero she has met in person.",
	v09 = "Mei-Lin's silks come from a mulberry island three months' sail away. She is precise, polite and very funny once the shutters close.",
	v10 = "Hoshi drinks her own tea all day and will brew you a cup whether you like it or not. She came for a season to see the mainland and keeps putting off the voyage home.",
	v11 = "Altani was born in the saddle and sells horses that could outrun the wind. She judges a man by how he treats an animal, and she watches closely.",
	v12 = "Saran hunts with a falcon named Ash and speaks to her more tenderly than to most people. She has wandered far, and she is no longer sure where home is.",
	v13 = "Morwenna's voice carries across the whole market: \"Herring! Fresh as the morning!\" She is bawdy and big-hearted, and she will feed anyone who looks thin.",
	v14 = "Keziah dived for her first pearl at nine. She is quiet on land, as if she is holding her breath until she can go back to the sea.",
	v15 = "Bettany poles barges up the river from Goldhaven and knows every eddy, every toll and every lie the toll-men tell. She is blunt, and she is fun.",
	v16 = "Nell has sold oysters to three kings and says the third was the worst tipper. She is everybody's aunt within a week of arriving.",
	v17 = "Hester's cheeses are famous in Greenvale, and so is her temper when someone calls them \"nice\". She is gentle with children and fierce with tax-men.",
	v18 = "Dilys walks her geese all the way to market rather than cart them, because they like the trip. She is awkward, earnest and much cleverer than she lets on.",
	v19 = "Agnete buys the fleece of half of Stonewatch and sells it to the other half. She does not flirt. When she likes someone, she simply says so.",
	v20 = "Bridget's cider has started at least two weddings and one feud. She laughs at her own jokes before she finishes them.",
	v21 = "Thistle sells charms for luck, love and finding lost spoons, and she swears that only the spoon one is guaranteed. Her eyes never quite stop being curious.",
	v22 = "Bramble's mead is made from the honey of bees that only visit night flowers. One cup and you will tell her your secrets; two and she will tell you hers.",
	v23 = "Lumen blows glass so fine it rings when the wind passes. She dislikes crowds and loves storms, and she will be gone the moment the season turns.",
	v24 = "Mab reads palms, cards and tea leaves, and she reads people best of all. She is right far too often for comfort.",
	v25 = "Eirlys has steered ships through storms that sank whole fleets. She is wry, restless and missing the deck under her feet.",
	v26 = "Tavi trades pelts from the Deepwood and is scornful of anyone who wastes a kill. Her laugh is rare, and it is worth the wait.",
	v27 = "Aeloria has watched the same comet return four times and is here to see it a fifth. She forgets meals, names and appointments, but never a star.",
	v28 = "Fenna plays for coins, drinks and kisses, in that order of honesty. Her nose was broken by a jealous lute player, and she is proud of it.",
	v29 = "Brunhild weighs a gem with her eye before the scale does and is never wrong. She thinks humans are charmingly short-lived, and she says so.",
	v30 = "Ottilie's pies sell out by midday. She feeds the strays, mothers the guards and will not hear a word against anyone she has fed.",
	v31 = "Marta deals in the finest pipeweed of the Greenvale slopes and blows smoke rings shaped like whatever she is thinking about. Sometimes it is you.",
	v32 = "Grazka guards caravans and has never lost one. She is gentle with mules and merciless with bandits, and she is curious about town life.",
	v33 = "Rosalie walks the high wire between rooftops at festivals. On the ground she is restless and reckless, and she wants someone who will not try to tame her.",
	v34 = "Esperanza dances the fire-dances of Southreach and knows every eye in the room is on her. She chooses for herself who she dances with afterwards.",
	v35 = "Alys walks from shrine to shrine for a vow she will not talk about. She is kind to everyone, and lonelier than she admits.",
	v36 = "Doctor Ilse has cut out arrowheads on three battlefields and has no patience for physicians who bleed their patients. She is unexpectedly tender with the dying.",
	v37 = "Rashid sells carpets that took a year to knot and tells you the story of the woman who knotted each one. He is Zainab's cousin and her harshest critic.",
	v38 = "Jae sells ink so black it seems to drink the light. He writes poems in the margins of his ledgers and is embarrassed when anyone reads them.",
	v39 = "Gunnar has hunted walrus on the ice for thirty winters. He is huge, gentle and baffled by the heat of the south.",
	v40 = "Tobias drives Greenvale cattle to market and sings to them on the road. Every barmaid in town knows his name by the second night.",
}

return M
