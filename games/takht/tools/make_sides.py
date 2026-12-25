"""Builds game/sides.lua: what else each skill check teaches, and which Martial checks are really fights.
Reads a dump of every option (label, skill, outcome) made by tools/dump_opts.lua.
Usage: lua5.1 tools/dump_opts.lua > /tmp/opts.tsv; python3 tools/make_sides.py /tmp/opts.tsv"""
import re, sys
rows = [l.rstrip('\n').split('\t') for l in open(sys.argv[1]) if l.strip()]
# the Martial checks, read one by one: (skill, other lessons). fgt = a personal feat; "fight" = it comes to blows
MAR = {
 "Go with him to Patna": ("fgt", ["fight", "cha"]), "Go, and ride back by morning": ("fgt", ["ride", "loo"]), "Ride to Rupnagar": ("fgt", ["ride", "cha"]),
 "Wrestle him for it": ("fgt", ["fight", "loo"]), "Wrestle the fair's champion": ("fgt", ["fight", "loo"]), "Take the boats to the roofs first": ("mar", ["cha"]),
 "Step into the pit": ("fgt", ["fight", "loo"]), "Hold the gate with the men you have": ("mar", ["fight"]), "Cut his string": ("fgt", ["loo"]),
 "Ride on Bhusna": ("mar", ["cha", "ride"]), "Enter your own boat, and steer it": ("fgt", ["cha"]), "Send an army after him": ("mar", ["sub"]),
 "Lead the bucket chains yourself": ("mar", ["cha"]), "Ride out and hang the leaders": ("mar", ["fight", "ride"]), "Ride at it, with a spear": ("fgt", ["fight", "ride"]),
 "Order the assault": ("mar", ["lrn"]), "Show him what you can do, and say no": ("fgt", ["fight", "cha"]), "Get them to Patna in two days": ("mar", ["ride"]),
 "Take charge of the boats": ("mar", ["cha"]), "Show him the drill": ("mar", ["lrn"]), "Catch him on the road": ("fgt", ["ride", "sub"]),
 "Go hunting with them": ("fgt", ["ride", "cha"]), "Take the boats out yourself": ("mar", ["fight"]), "Line up a hundred of your own": ("mar", ["cha"]),
 "Go in after it": ("fgt", ["fight"]), "Take the first fort by surprise": ("mar", ["sub", "fight"]), "Fight him for it": ("fgt", ["fight", "cha"]),
 "Lead them in at dawn": ("mar", ["fight"]), "Ride there and back in one night": ("fgt", ["ride"]), "Get in the pit": ("fgt", ["fight", "loo"]),
 "Row": ("fgt", ["loo"]), "Ride it, and make it look good": ("fgt", ["ride", "loo"]), "Walk up to him": ("fgt", ["cha"]),
 "Swim the rope across": ("fgt", ["mar"]), "Ride for it": ("fgt", ["ride"]), "Break the wild mare nobody can ride": ("fgt", ["ride", "loo"]),
 "Stand beside her, and hold the gate": ("mar", ["fight"]), "Go to Bengal, and lead the fleet yourself": ("mar", ["fight"]), "Take the fort at night": ("mar", ["sub", "fight"]),
 "Strike first": ("fgt", ["fight", "sub"]), "Go and look": ("fgt", ["fight", "sub"]), "Ride into the water between them": ("mar", ["cha", "ride"]),
 "Fight them on the water": ("mar", ["lrn"]), "Burn their fleet at anchor": ("mar", ["sub"]), "Drag the guns up the next hill": ("mar", ["lrn"]),
 "Ride it": ("fgt", ["ride"]), "Chase him": ("fgt", ["sub"]), "Wait for him, and shoot": ("fgt", ["fight"]),
 "Hold on, and calm her": ("fgt", ["ride"]), "Ride for the gap and close it": ("mar", ["ride"]), "Ride at the front": ("mar", ["fight", "cha"]),
 "Mine under the wall": ("mar", ["sub"]),
 "Cross at the ford, fast": ("mar", ["lrn"]), "Pay them and drill them": ("mar", ["cha"]), "Take it by sea": ("mar", ["fight"]), "Ring Purandar with posts": ("mar", ["sub"]),
 "March fast and straight": ("mar", ["ride"]), "Fight through": ("mar", ["fight"]), "Ride ahead and take the bridge": ("mar", ["ride", "fight"]),
 "Dig the trenches deeper and closer": ("mar", ["lrn"]), "March out and meet it": ("mar", ["fight", "cha"]), "Let them come, and blow both tunnels": ("mar", ["sub"]),
 "Hold the batteries": ("mar", ["fight"]), "Find boats for them": ("mar", ["cha"]),
}
KW = [
 ("dec", r"\b(lie|lies|lying|pretend|disguise|forge|forged|false|trick|bribe|blackmail|poison|deceiv|fake|feign|swindle|cheat)"),
 ("pie", r"\b(pray|temple|puja|pilgrim|ganga|vow|mosque|saint|shrine|sufi|fast|darshan|worship|god|gods)\b"),
 ("wor", r"\b(wine|dancer|nautch|drink|opium|courtesan|drunk)"),
 ("pat", r"\b(poet|poem|verse|painter|musician|library|manuscript|mushaira|raga|singer|miniature)"),
 ("ride", r"\b(ride|rides|riding|horse|gallop|mare|saddle|polo)\b"),
]
SK = [
 ("lrn", r"\b(verse|poem|scripture|persian|sanskrit|quote|law|book|books|accounts|ledger|astronom|history|scholar|read|reads|numbers|shastra|quran|figures)"),
 ("cha", r"\b(speech|speak|persuade|charm|laugh|answer|tell|plead|crowd|flatter|promise|talk|smile|apolog)"),
 ("sub", r"\b(spy|spies|secret|watch|listen|follow|cipher|rumour|gossip|quietly|night|hidden|hide|bribe|letter)"),
 ("mar", r"\b(army|soldiers|guard|troops|cavalry|guns|fort|siege|regiment|horsemen|musket)"),
 ("loo", r"\b(dress|handsome|beauty|mirror|jewels|looks|turban|silk)"),
]
DEF = {"cha": ["sub"], "lrn": ["cha"], "sub": ["cha"], "mar": ["cha"], "loo": ["cha"]}
out = {}
for src, tr, l, g in rows:
    if l in out: continue
    text = (l + " " + g).lower()
    if tr == "mar" and l in MAR:
        t2, xs = MAR[l]; out[l] = (t2, xs); continue
    xs = ["fight"] if tr == "fgt" else []
    if tr == "mar" and re.search(r"\b(sword|charge|counter-charge|hand to hand|knives|melee)", text): xs.append("fight")
    for k, rx in SK:
        if k != tr and re.search(rx, text) and len(xs) < 2: xs.append(k)
    if not xs: xs = list(DEF.get(tr, []))
    for k, rx in KW:
        if re.search(rx, text): xs.append(k)
    if tr == "cha" and re.search(r"\b(argue|debate|answer|speech|court|crowd|address)", text): xs.append("ora")
    out[l] = (None, xs)
miss = [l for src, tr, l, g in rows if tr == "mar" and l not in MAR]
if miss: print("Martial checks not read yet:", miss)
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
L = ['-- Generated by tools/make_sides.py. What else each skill check teaches; tr = "fgt" makes a Martial check a personal feat.', 'return {']
for l, (t2, xs) in sorted(out.items()):
    L.append('\t[%s] = { %s%s },' % (q(l), ', '.join(q(x) for x in xs), (', tr = "fgt"' if t2 == "fgt" else '')))
L.append('}')
open('game/sides.lua', 'w').write('\n'.join(L) + '\n')
from collections import Counter
c = Counter(x for _, xs in out.values() for x in xs); print(len(out), "labels;", dict(c), "; fights made personal:", sum(1 for t2, _ in out.values() if t2 == "fgt"))
