#!/usr/bin/env python3
"""Builds game/items.lua: the emperor's wardrobe.

Each item: id, name, slot, boosts (cha loo mar sub lrn), safe (arrows), grand (-3 austere .. +3 dazzling),
price in mohurs (0: not for sale), where it comes from, and one line.
Slots: dress, head, armour, main (first weapon), side (second weapon), jewel (two jewel slots).
src: start, shop (the imperial karkhanas, sold each turn), house:<house> (a noble's peshkash), merchant (a jeweller's offer), booty (taken in battle), gift:<court>, conquest:<land>, crown (the treasury you inherit).
"""
import os, sys

I = []
def it(id, name, slot, b="", safe=0, g=0, p=0, src="shop", t="", iqb=0):
    bo = {}
    for part in b.split():
        k, v = part.split("=")
        bo[k] = int(v)
    I.append(dict(id=id, n=name, s=slot, b=bo, safe=safe, g=g, p=p, src=src, t=t, iqb=iqb))

# ---------------------------------------------------------------- dress
it("coat", "One good coat", "dress", "", 0, 0, 0, "start", "It's clean. It's yours. That's the most you can say for it.")
it("white_jama", "A plain white jama", "dress", "cha=1", 0, -2, 20, "shop", "What the saints wear, and Akbar's sterner courtiers.")
it("angarkha", "A cotton angarkha", "dress", "loo=1", 0, -1, 15, "shop", "Tied at the side, cool in May.")
it("riding_qaba", "A riding qaba", "dress", "mar=1 loo=1", 0, 0, 60, "shop", "Split for the saddle. You can draw a bow in it.")
it("hunting_coat", "A quilted hunting coat", "dress", "mar=2", 0, 0, 80, "shop", "Green and brown. The deer don't see you; the courtiers do.")
it("black_jama", "A black jama", "dress", "sub=3", 0, 0, 70, "shop", "For the bazaar at night, and for funerals you'd rather not be noticed at.")
it("darvesh", "A darvesh's patched khirqa", "dress", "cha=2 sub=1", 0, -3, 10, "shop", "Nobody bows to it. Everybody notices it.")
it("muslin", "A jama of Dhaka muslin", "dress", "loo=3", 0, 1, 110, "shop", "Seven layers, and you can still see the light through it. Over a proper lining.")
it("chintz", "A Golconda chintz jama", "dress", "loo=2 cha=1", 0, 1, 90, "shop", "Hand-painted flowers that the Dutch would sell their mothers for.")
it("saffron_jama", "A saffron jama", "dress", "cha=2", 0, 1, 40, "shop", "For Holi, and for weddings, and for looking happier than you are.")
it("chakdar", "A Rajput chakdar jama", "dress", "mar=1 loo=2", 0, 1, 120, "house:raj", "Cut to points at the hem, as the Kachhwahas wear it.")
it("velvet", "A crimson velvet jama of Lahore", "dress", "loo=3 cha=1", 0, 2, 180, "house:ira", "Too hot for nine months of the year. Worth it for the other three.")
it("pashmina", "A pashmina shawl over a plain jama", "dress", "loo=2 cha=2", 0, 1, 200, "shop", "From goats that live where nothing else will.")
it("brocade", "A Banaras brocade jama", "dress", "loo=4 cha=1", 0, 2, 260, "merchant", "Gold thread on silk. You can hear it when you walk.")
it("shahtoosh", "A shahtoosh shawl", "dress", "loo=3 cha=3", 0, 2, 650, "merchant", "It goes through a ring. It costs as much as the ring.")
it("kimkhwab", "A kimkhwab coat, gold on silk", "dress", "loo=5 cha=2", 0, 3, 520, "merchant", "Heavier than mail, and it stops more conversation.")
it("khilat", "A Safavid robe of honour", "dress", "cha=4 loo=2", 0, 2, 0, "gift:persia", "The Shah's own khil'at. He's worn it once, which is the point.")
it("kaftan", "An Ottoman kaftan of Bursa silk", "dress", "loo=4 cha=2", 0, 3, 0, "gift:ottoman", "Tulips the size of your hand, in a red that Istanbul keeps secret.")
it("chapan", "A Bukharan ikat chapan", "dress", "loo=2 mar=2", 0, 1, 0, "gift:uzbek", "The colours bleed into each other on purpose. Your grandfather's people wore these.")
it("dragon_robe", "A Ming dragon robe", "dress", "loo=4 cha=3", 0, 3, 0, "gift:china", "Five claws. In Beijing a man would die for wearing it.")
it("siam_silk", "A Siamese silk of gold thread", "dress", "loo=3 cha=2", 0, 2, 0, "gift:siam", "Woven in Ayutthaya, for a king who isn't Siamese.")
it("kandy_robe", "A Kandyan court jacket", "dress", "cha=2 loo=2", 0, 2, 0, "gift:kandy", "Puffed at the shoulder, after the Portuguese, worn the Kandyan way.")
it("akbar_jama", "Akbar's own jama", "dress", "cha=5 loo=1", 0, 1, 0, "crown", "From the toshakhana, folded in camphor. It still fits, almost.")
it("ahom_silk", "A muga silk jama of Assam", "dress", "loo=3 cha=1", 0, 2, 0, "conquest:ahom", "Golden silk that gets brighter every time it's washed.")

# ---------------------------------------------------------------- headgear
it("turban", "A plain turban", "head", "", 0, 0, 0, "start", "Wound by you, so it's a little to the left.")
it("kulah", "A white kulah cap", "head", "cha=1", 0, -2, 10, "shop", "What a qazi wears, and Aurangzeb, it's said.")
it("muslin_turban", "A muslin turban", "head", "loo=1", 0, 0, 20, "shop", "Twelve yards, folded by a man who does nothing else.")
it("scholar_dastar", "A scholar's dastar", "head", "lrn=2 cha=1", 0, -1, 60, "shop", "Wide and flat, for a head that's full.")
it("dark_turban", "A dark turban", "head", "sub=2", 0, 0, 40, "shop", "Nobody remembers your face under it.")
it("saffron_pagri", "A saffron pagri", "head", "cha=1 loo=1", 0, 1, 35, "shop", "Rajput, bright, and impossible to miss in a crowd.")
it("atpati", "An atpati turban, Rajput-tied", "head", "mar=1 loo=1", 0, 1, 50, "house:raj", "Tied in the old style of Amber, with the end up like a flame.")
it("kulah_khud", "A turban helmet", "head", "mar=2", 1, 0, 160, "house:tur", "Steel inside, cloth outside. Nobody knows until they hit it.")
it("jigha", "A jigha of heron feathers", "head", "loo=2 cha=1", 0, 2, 140, "house:ira", "White plumes that nod when you do.")
it("sarpech", "A gold sarpech", "head", "loo=2 cha=2", 0, 2, 240, "merchant", "Pinned at the front of the turban, where the light finds it.")
it("kalgi", "A kalgi plume with pearls", "head", "loo=3 cha=2", 0, 2, 400, "merchant", "Pearls on a spray of black feathers. Only kings and grooms wear it.")
it("emerald_sarpech", "An emerald sarpech", "head", "loo=3 cha=3", 0, 3, 700, "merchant", "Columbian emeralds, by way of Goa, cut in Delhi.")
it("taj_haydari", "A Qizilbash red-staffed turban", "head", "mar=2 cha=1", 0, 1, 0, "gift:persia", "Twelve folds, for the twelve imams. The Shah's soldiers wear them.")
it("kavuk", "A great Ottoman kavuk", "head", "cha=3", 0, 2, 0, "gift:ottoman", "It's tall enough to need its own servant.")
it("fur_cap", "A Bukharan fur cap", "head", "mar=1 loo=1", 0, 1, 0, "gift:uzbek", "Karakul lamb. It's never been cold enough in Agra to need it.")
it("gaung_baung", "A Burmese gaung baung of silk", "head", "loo=2 cha=1", 0, 1, 0, "gift:ava", "Tied with the knot at the side, as they do at Ava.")
it("tengkolok", "An Acehnese tengkolok", "head", "loo=2 cha=1", 0, 1, 0, "gift:aceh", "Folded gold songket. The Sultana's court tells rank by the fold.")
it("humayun_taj", "Humayun's taj-i izzat", "head", "cha=4", 0, 2, 0, "crown", "A tall cap of his own design. Your predecessors kept it and didn't dare wear it.")

# ---------------------------------------------------------------- armour
it("quilted", "A quilted coat", "armour", "", 0, 0, 0, "start", "Cotton, an inch thick. It stops a slap.")
it("leather", "Hardened leather of the Punjab", "armour", "mar=1", 1, -1, 60, "shop", "Boiled and beaten. It smells like a saddle, because it was nearly one.")
it("chilta", "A chilta of studded cloth", "armour", "mar=1", 1, 0, 120, "shop", "Velvet outside, steel studs between, and nobody minds you wearing it to dinner.")
it("mail", "Mail and plate", "armour", "mar=1 loo=-1", 2, 0, 160, "booty", "Heavy, honest and loud.")
it("zirah", "A zirah bagtar mail coat", "armour", "mar=2", 2, 0, 300, "house:tur", "Riveted rings to the knee. Two men help you into it.")
it("char_aina", "Char-aina mirror armour", "armour", "mar=2 loo=1", 2, 1, 420, "merchant", "Four steel mirrors over the mail. The sun does half the fighting.")
it("mirror_gold", "Gilded mirror armour", "armour", "mar=2 loo=2", 3, 2, 800, "merchant", "The arrow's much likelier to miss, and the painters much likelier to notice.")
it("lahore_steel", "Gilded steel of Lahore", "armour", "mar=3 loo=1", 3, 2, 2600, "merchant", "Hardly an arrow's ever been through it. Nobody's ever paid more for anything.")
it("persian_mail", "Persian mail with brass", "armour", "mar=2 loo=1", 2, 1, 0, "gift:persia", "Every ring stamped with a verse.")
it("ottoman_mail", "Ottoman mail and plate", "armour", "mar=1", 3, 1, 0, "gift:ottoman", "Made for janissaries who walked to Vienna.")
it("lamellar", "Uzbek lamellar", "armour", "mar=2", 2, 0, 0, "gift:uzbek", "Little plates laced with silk, as Timur's men wore them.")
it("bijapur", "Bijapuri armour of the Adil Shahs", "armour", "mar=2 loo=1", 3, 2, 0, "conquest:deccan", "Gold-damascened, from the arsenal at Bijapur.")
it("hide_coat", "An Ahom buffalo-hide coat", "armour", "mar=1", 2, -1, 0, "conquest:ahom", "Light, black, and as good as steel in the rain.")

# ---------------------------------------------------------------- first weapon
it("village_blade", "A village blade", "main", "", 0, 0, 0, "start", "It's a sword. Mostly.")
it("talwar", "A plain talwar", "main", "mar=1", 0, 0, 30, "shop", "Curved, sharp and ordinary.")
it("gurz", "A gurz mace", "main", "mar=3", 0, -1, 140, "house:tur", "No edge to dull. Very little to say for itself.")
it("nezah", "A Rajput nezah", "main", "mar=2", 0, 0, 90, "shop", "A lance for a horseman, ten feet of bamboo and a steel leaf.")
it("bow", "A Mughal composite bow", "main", "mar=3 sub=1", 0, 0, 200, "shop", "Horn, wood and sinew, lacquered red. It kills at three hundred paces.")
it("damascus", "A Damascus talwar", "main", "mar=3", 0, 1, 120, "house:ira", "The steel's watered like silk. It's actually from Persia.")
it("khanda", "A Rajput khanda", "main", "mar=3 cha=1", 0, 1, 150, "house:raj", "Straight and broad, for coming down on things.")
it("firangi", "A firangi blade", "main", "mar=4", 0, 0, 220, "house:pur", "A European sword on an Indian hilt, as the Marathas like them.")
it("shamshir", "A Persian shamshir", "main", "mar=4", 0, 1, 300, "house:ira", "So curved it's almost a question.")
it("pata", "A pata gauntlet-sword", "main", "mar=4", 0, 0, 380, "house:tur", "Your arm and the blade are the same thing now.")
it("gold_spear", "A gold-inlaid spear", "main", "mar=3 loo=1", 0, 1, 450, "house:raj", "For processions, and for the one boar in a hundred that won't stop.")
it("jahangir_sword", "Jahangir's own sword", "main", "mar=6 cha=1", 0, 1, 600, "merchant", "Sold off by a grandson who needed the money. Now it's back.")
it("kings_spear", "The hunting spear of kings", "main", "mar=5", 0, 1, 1800, "house:raj", "It's been in at the death of nine tigers.")
it("zulfiqar", "Zulfiqar-i Hind", "main", "mar=8", 0, 2, 2400, "merchant", "A forked blade like the Prophet's son-in-law's. It adds a little Iqbal each year.", iqb=.5)
it("jewel_shamshir", "A jewelled shamshir from Isfahan", "main", "mar=4 loo=2", 0, 2, 0, "gift:persia", "Rubies on the hilt. The blade's better than the rubies.")
it("kilij", "An Ottoman kilij", "main", "mar=5", 0, 1, 0, "gift:ottoman", "Wider at the tip, for a heavier blow from the saddle.")
it("horse_bow", "An Uzbek horse-bow", "main", "mar=4", 0, 0, 0, "gift:uzbek", "Shorter than yours, and meaner.")
it("daab", "A Siamese daab", "main", "mar=3 loo=1", 0, 1, 0, "gift:siam", "A long hilt for two hands, a blade for elephant-back.")
it("dandpatta", "A Maratha dandpatta", "main", "mar=5", 0, 0, 0, "conquest:maratha", "The gauntlet-sword Shivaji's men fought with on the ghats.")
it("arakan_dha", "An Arakanese dha", "main", "mar=3", 0, 0, 0, "conquest:arakan", "Taken at Mrauk-U from a captain who didn't need it any more.")
it("babur_sword", "Babur's sword", "main", "mar=5 cha=3", 0, 2, 0, "crown", "It came down from Samarkand. The scabbard's been replaced five times.")

# ---------------------------------------------------------------- second weapon
it("katar", "A katar", "side", "mar=1 sub=1", 0, 0, 40, "shop", "A punch with a blade on it.")
it("khanjar", "A khanjar", "side", "sub=2", 0, 0, 70, "shop", "Double-curved, for close and quiet.")
it("bichuwa", "A bichuwa", "side", "sub=3", 0, -1, 50, "shop", "The scorpion's sting. It fits in a sleeve.")
it("qalamdan", "A qalamdan at the belt", "side", "lrn=1 sub=1", 0, -1, 40, "shop", "Pens and ink. Akbar's clerks wore them like swords.")
it("dhal", "A rhino-hide dhal", "side", "mar=1", 1, 0, 60, "shop", "A round shield you can see through when it's held to the sun.")
it("borrowed_gun", "A borrowed matchlock", "side", "", 0, 0, 0, "start", "It belongs to a sepoy in Arrah. He'd like it back.")
it("banduq", "A banduq from Lahore", "side", "", 1, 0, 140, "house:pur", "A matchlock with a barrel you could look down for a mile.")
it("chakram", "A steel chakram", "side", "mar=2", 0, 0, 120, "booty", "Throw it right and it comes back with someone's turban.")
it("gilt_dhal", "A gilded dhal", "side", "loo=2", 1, 2, 300, "merchant", "Four gold bosses and a painted sun.")
it("ankus", "A gold ankus", "side", "cha=1 mar=1", 0, 2, 200, "house:raj", "An elephant goad, for a man who rides at the head of the line.")
it("jambiya", "A jade-hilted dagger", "side", "loo=2 sub=1", 0, 2, 260, "merchant", "A horse's head carved in white jade, from a workshop in Agra.")
it("sangram", "Akbar's Sangram", "side", "mar=1", 2, 1, 700, "merchant", "His favourite matchlock. He killed a tiger with it, and a man who wasn't a tiger.")
it("jade_dagger", "Shah Jahan's jade dagger", "side", "loo=3 cha=1", 0, 3, 900, "merchant", "Rubies in the jade. Never been used, and never will be.")
it("pistols", "A pair of wheel-lock pistols", "side", "", 3, 1, 2000, "merchant", "As safe as you'll ever be. They came from Augsburg, by way of three murders.")
it("kard", "A Persian kard", "side", "sub=2 loo=1", 0, 1, 0, "gift:persia", "Straight and narrow, with a verse down the spine.")
it("yatagan", "An Ottoman yatagan", "side", "mar=2 sub=1", 0, 1, 0, "gift:ottoman", "It curves the wrong way. It's meant to.")
it("rencong", "An Acehnese rencong", "side", "sub=3", 0, 1, 0, "gift:aceh", "Shaped like the word 'bismillah', the Acehnese say.")
it("piha_kaetta", "A Kandyan silver-hilted knife", "side", "sub=1 loo=2", 0, 1, 0, "gift:kandy", "Silver and ivory. The Kandyans give them to friends they want to keep.")
it("jian", "A Chinese jian", "side", "mar=2 loo=1", 0, 1, 0, "gift:china", "A straight two-edged sword. The Chinese say it's a gentleman's blade.")

# ---------------------------------------------------------------- jewels (two slots)
it("tulsi_mala", "A tulsi mala", "jewel", "cha=1", 0, -2, 5, "shop", "Wooden beads from Vrindavan. The pandits notice.")
it("rudraksha", "A rudraksha mala", "jewel", "cha=1 sub=1", 0, -2, 8, "shop", "Shiva's tears, on a black thread.")
it("tasbih", "A tasbih of Karbala clay", "jewel", "cha=1", 0, -2, 8, "shop", "Ninety-nine beads. The ulama notice.")
it("taviz", "A taviz amulet", "jewel", "sub=1", 0, -1, 15, "shop", "A verse in a silver case, against the evil eye. Wear it under the jama.")
it("zihgir", "A jade thumb-ring", "jewel", "mar=2", 0, 0, 60, "shop", "For drawing a bow. Babur's men all wore them.")
it("crystal", "A rock-crystal reading stone", "jewel", "lrn=2", 0, 0, 80, "shop", "Hung round the neck. The letters swim up to meet you.")
it("pearls", "A string of Basra pearls", "jewel", "loo=2", 0, 1, 120, "shop", "Round, white and expensive, like most of the people you'll meet.")
it("pearl_earring", "A pearl earring", "jewel", "loo=2 cha=1", 0, 1, 180, "house:ira", "Jahangir pierced his ears at Ajmer, and half the court did the same.")
it("navaratna", "A navaratna of nine gems", "jewel", "cha=2 loo=1", 0, 1, 220, "house:pan", "One stone for each planet. The astrologer approves.")
it("bazuband", "A ruby bazuband", "jewel", "mar=1 loo=2", 0, 2, 300, "house:mer", "An armband of rubies, worn over the sleeve.")
it("emerald_beads", "An emerald necklace", "jewel", "loo=3 cha=2", 0, 2, 500, "house:mer", "Each bead carved with a verse. You can't read them; you're meant to know they're there.")
it("spinels", "Pearls and spinels", "jewel", "loo=4 cha=1", 0, 2, 650, "house:mer", "Badakhshan spinels the size of plums.")
it("golconda", "A Golconda diamond", "jewel", "loo=5 cha=2", 0, 3, 1500, "house:mer", "Pale as water, from the mines on the Krishna.")
it("great_mughal", "The Great Mughal diamond", "jewel", "loo=8", 0, 3, 3200, "merchant", "Big as half a hen's egg. It adds a little Iqbal each year.", iqb=.5)
it("turquoise", "A Nishapur turquoise", "jewel", "cha=2 loo=1", 0, 1, 0, "gift:persia", "Blue as the domes of Isfahan.")
it("badakhshan", "A Badakhshan spinel", "jewel", "loo=3 cha=1", 0, 2, 0, "gift:uzbek", "The Uzbeks hold the mines, and remind you of it.")
it("ottoman_emerald", "An Ottoman emerald pendant", "jewel", "loo=3 cha=1", 0, 2, 0, "gift:ottoman", "Set in Istanbul, in a mount of rose-cut diamonds.")
it("star_sapphire", "A Siamese star sapphire", "jewel", "loo=3 cha=1", 0, 2, 0, "gift:siam", "A six-pointed star that moves when you do.")
it("mogok_ruby", "A Mogok ruby", "jewel", "loo=4 cha=1", 0, 2, 0, "gift:ava", "Pigeon's-blood red, from the king of Ava's own mines.")
it("ceylon_sapphire", "A Ceylon blue sapphire", "jewel", "loo=3 cha=2", 0, 2, 0, "gift:kandy", "From the river gravels of Ratnapura.")
it("aceh_gold", "Acehnese gold filigree", "jewel", "loo=2 cha=2", 0, 2, 0, "gift:aceh", "Spun gold, from the Sultana's goldsmiths.")
it("white_jade", "A white jade pendant", "jewel", "cha=3", 0, 1, 0, "gift:china", "Mutton-fat jade, carved with a crane.")
it("koh_i_noor", "The Koh-i-Noor", "jewel", "loo=7 cha=3", 0, 3, 0, "conquest:deccan", "The Mountain of Light, from the Kollur mine. It adds a little Iqbal each year.", iqb=.5)
it("timur_ruby", "The Timur Ruby", "jewel", "loo=4 cha=3", 0, 3, 0, "crown", "A spinel with the names of its owners cut into it. There's room for yours.", iqb=.3)
it("ahom_gold", "Gold of the Brahmaputra sands", "jewel", "loo=2 cha=1", 0, 1, 0, "conquest:ahom", "Washed from the river by the Ahom kings' own panners.")
it("arakan_pearls", "The pearls of Mrauk-U", "jewel", "loo=3", 0, 2, 0, "conquest:arakan", "From the king's treasury, where the Portuguese pirates sold them.")
it("maratha_mala", "A Maratha warrior's mala", "jewel", "mar=1 cha=2", 0, 0, 0, "conquest:maratha", "Rudraksha and gold, from the fort at Raigad.")

ids = [i["id"] for i in I]
assert len(ids) == len(set(ids)), "duplicate ids"
assert len(I) >= 100, len(I)
SL = ("dress", "head", "armour", "main", "side", "jewel")
for i in I:
    assert i["s"] in SL, i
    for k in i["b"]:
        assert k in ("cha", "loo", "mar", "sub", "lrn"), i

def lua(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
out = ["-- generated by tools/make_items.py: the emperor's wardrobe", "local M = {}", "M.list = {"]
for i in I:
    b = ", ".join(f"{k} = {v}" for k, v in i["b"].items())
    out.append(f'\t{{ id = {lua(i["id"])}, n = {lua(i["n"])}, s = "{i["s"]}", b = {{ {b} }}, safe = {i["safe"]}, g = {i["g"]}, p = {i["p"]}, src = "{i["src"]}", t = {lua(i["t"])}{", iqb = " + str(i["iqb"]) if i["iqb"] else ""} }},')
out.append("}")
out.append("M.by = {}; for _, i in ipairs(M.list) do M.by[i.id] = i end")
out.append("return M")
root = sys.argv[1] if len(sys.argv) > 1 else "."
open(os.path.join(root, "tools", "items.txt"), "w").write("# takht_items_NN: a 4 x 3 grid, left to right, top to bottom, twelve to a sheet\n" + " ".join(i["id"] for i in I) + "\n")
open(os.path.join(root, "game", "items.lua"), "w").write("\n".join(out) + "\n")
from collections import Counter
print(len(I), "items:", dict(Counter(i["s"] for i in I)), dict(Counter(i["src"].split(":")[0] for i in I)))
