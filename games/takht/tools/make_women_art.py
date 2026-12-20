"""A painted miniature for each of the 100 women, from her own description (ours, CC0). Nyx's portraits replace them as they arrive (tools/import_nyx.py).
Usage: python3 tools/make_women_art.py"""
import cairocffi as cairo, math, numpy as np, hashlib, random
from PIL import Image
W, H = 480, 560
CW = {"white": "f2ece0", "silver": "c8ccd4", "crimson": "a8203a", "gold": "e0a840", "rose": "e08aa0", "blue": "2c5a9a", "emerald": "1e7a54", "saffron": "ee9430", "peacock": "12708a", "orange": "e07830", "pink": "e07a98", "vermilion": "d8442c", "turquoise": "2aa0a0", "rust": "a8482c", "mustard": "d8a02c", "marigold": "f0a020", "indigo": "343a80", "lotus": "e890a8", "ivory": "f4ead0", "misty": "e8e8e4", "leaf": "5a8a3c", "magenta": "a82468", "parrot": "58a838", "sea": "3a9a88", "purple": "6a3a88", "cream": "f0e2c0", "bottle": "1c5a44", "red": "b82c2c", "patola": "b0303a", "pearl": "f4f0e8", "black": "2c2630", "pine": "24583e", "lapis": "284e98", "violet": "7a52a8", "deep": "24407a", "night": "1e2a58", "hibiscus": "d02440", "ochre": "c08030", "apple": "88b848", "Banarasi": "a01c34", "old": "c09a48", "golden": "dca844", "forest": "2c5c38", "scarlet": "cc2c28", "jade": "5aa888", "orchid": "a868b0", "copper": "b86c3c", "lime": "a0c040", "coral": "e87860", "bronze": "a87a44", "cinnamon": "b8683a", "yellow": "e4b834", "pale": "a8d0b8", "moon": "e4e6ea", "plum": "6a2c54", "brown": "7a5030", "pomegranate": "b01c3c", "madder": "a83030", "tulip": "ec7030", "jasmine": "eef0dc", "green": "2e7a50", "steel": "6a7888", "sky": "78b0d8", "dark": "8a2430", "midnight": "1c2450", "aqua": "48b0b0", "water-lily": "e8eef0", "wine": "6e1c34", "vine": "4a7a3a", "russet": "9a4a28", "silk": "3a68a8", "plain": "eadfc8", "amber": "e0962c", "charcoal": "3c3a44", "flame": "ee6a2c", "mirror-work": "b82c3c", "strawberry": "d06048"}
hx = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def skin(t):
    parts = [q for q in t.lower().split(",") if "hair" not in q and "eyes" not in q and "brow" not in q] or [t.lower()]; t = parts[0]
    if t.strip() in ("broad-shouldered",): t = ",".join(parts)
    for k, v in (("very dark", "6a4430"), ("deep brown", "744a32"), ("dark bronze", "7c5236"), ("dark brown", "7a5038"), ("dark-honey", "a8744a"), ("dark gold", "a87648"), ("deep tan", "a06c46"), ("very fair", "f2d2b8"), ("porcelain", "f6dcc6"), ("ivory", "f2d4b8"), ("pale brown", "bc8a62"), ("pale gold", "e8c096"), ("pale", "f0d0b6"), ("fair-wheat", "dcb088"), ("wheat-fair", "dcb088"), ("olive-fair", "e0b892"), ("golden-fair", "e6be94"), ("golden-brown", "b47e50"), ("golden-tan", "c08a58"), ("honey-fair", "dcae80"), ("honey-brown", "b07c50"), ("honey", "c08c5c"), ("rosy-fair", "eec4a8"), ("wheat-brown", "b48258"), ("wheat-gold", "c8945e"), ("wheatish", "c4946a"), ("fair", "e8c2a0"), ("olive", "c89a70"), ("dusky", "986644"), ("sunburnt", "a87048"), ("sun-dark", "8c5c3c"), ("sun-browned", "b88058"), ("ruddy", "c88a64"), ("rosy", "eec4a8"), ("tanned", "b88058"), ("tan", "c08a5c"), ("golden", "d0a06c"), ("tawny", "b4804e"), ("bronze", "a06c44"), ("brown-gold", "aa764a"), ("brown", "9c6a46"), ("dark", "80543a"), ("slender", "c8966a"), ("plump", "d0a078"), ("tall", "d0a078"), ("small", "e4bc98")):
        if k in t: return hx(v)
    return hx("c08c62")
def hair(t):
    t = t.lower()
    for k, v in (("honey-blonde", "d0a050"), ("pale gold hair", "e4c880"), ("strawberry-blonde", "d48a50"), ("ash-blonde", "c0a880"), ("dark gold hair", "a87c3c"), ("red-gold", "c8703a"), ("deep red hair", "84281c"), ("auburn", "843c20"), ("copper-brown", "944c28"), ("dark copper", "84401f"), ("red-brown", "6e3220"), ("henna", "6e3420"), ("chestnut", "5e3420"), ("light-brown hair", "8a6038"), ("gold-brown", "6e4c28"), ("brown ringlets", "5a3a24"), ("brown curls", "4a2e1e"), ("brown waves", "4c3020"), ("dark brown hair", "2e1e16")):
        if k in t: return hx(v)
    return hx("17100e")
def draw(w):
    id_, name, age, frm, reg, faith, rank, trait, look, colour, *_ = w; r = random.Random(int(hashlib.md5(id_.encode()).hexdigest(), 16)); sk, hr = skin(look), hair(look); cw = [CW[k] for k in colour.replace(",", "").split() if k in CW] or ["a84050"]; main, sec = hx(cw[0]), hx(cw[1] if len(cw) > 1 else "e0a840")
    if sum(abs(a - b) for a, b in zip(main, sec)) < .25: sec = hx("e0a840")
    dk = lambda k, f: tuple(v * f for v in k); lt = lambda k, f: tuple(min(1, v + (1 - v) * f) for v in k)
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(s); c.set_line_cap(cairo.LINE_CAP_ROUND)
    g = cairo.RadialGradient(230, 220, 20, 240, 260, 400); b = dk(main, .42); g.add_color_stop_rgb(0, *[v * .5 + .3 * w_ for v, w_ in zip(lt(main, .25), (1, .84, .62))]); g.add_color_stop_rgb(1, *[v * .5 + .04 for v in b]); c.set_source(g); c.paint()
    c.set_source_rgba(.95, .78, .45, .16); c.set_line_width(2); c.move_to(60, 560); c.line_to(60, 190); c.curve_to(60, 90, 170, 70, 240, 22); c.curve_to(310, 70, 420, 90, 420, 190); c.line_to(420, 560); c.stroke()
    veil = reg in "HP" and faith != "B"; older = int(age) >= 34
    # hair behind
    c.set_source_rgb(*hr); style = "plait" if "plait" in look or "braid" in look else "knot" if reg == "S" or "bun" in look or "pinned" in look or "knot" in look or "coiled" in look else r.choice(["loose", "plait", "loose"])
    if "cropped" in look or "cut to the shoulder" in look or "shaved" in look: style = "short"
    if style == "loose": c.move_to(180, 170); c.curve_to(110, 230, 110, 380, 96, 490); c.curve_to(150, 520, 210, 480, 236, 420); c.line_to(236, 200); c.close_path(); c.fill()
    elif style == "plait":
        for i in range(12): c.save(); c.translate(168 - i * 4.2, 300 + i * 22); c.rotate(.5 if i % 2 else -.5); c.scale(1, .62); c.arc(0, 0, 20 - i * .5, 0, 7); c.restore(); c.fill()
        c.set_source_rgb(*hx("e0a840")); c.arc(120, 566, 12, 0, 7); c.fill()
    # robe
    c.set_source_rgb(*main); c.move_to(70, 560); c.curve_to(84, 462, 150, 430, 206, 412); c.curve_to(222, 440, 246, 440, 262, 412); c.curve_to(330, 428, 372, 470, 384, 560); c.close_path(); c.fill_preserve(); c.set_line_width(2); c.set_source_rgb(*dk(main, .6)); c.stroke()
    c.set_source_rgb(*sk); c.move_to(196, 414); c.curve_to(206, 470, 256, 474, 274, 416); c.line_to(252, 396); c.line_to(212, 396); c.fill(); c.set_source_rgb(*sec); c.set_line_width(7); c.move_to(194, 412); c.curve_to(204, 478, 262, 480, 276, 414); c.stroke()
    for i in range(8):
        for j in range(4):
            x, y = 104 + i * 36 + (j % 2) * 18, 478 + j * 26
            if not (196 < x < 276 and y < 486): c.arc(x, y, 3, 0, 7); c.fill()
    # face: profile, looking right
    nose = r.choice([0, 1, 2]); nx, ny = [(301, 256), (307, 250), (297, 252)][nose]
    if "hawk" in look or "long nose" in look or "arched nose" in look or "aquiline" in look or "strong nose" in look: nx, ny = 313, 252
    if "snub" in look or "small straight nose" in look: nx, ny = 295, 250
    full = 7 if "round" in look or "plump" in look else 0
    c.set_source_rgb(*sk); c.move_to(210, 424); c.curve_to(214, 384, 198, 344, 190, 284); c.curve_to(182, 206, 206, 162, 248, 160); c.curve_to(274, 162, 284, 186, 283, 208); c.curve_to(281, 222, nx - 12, ny - 18, nx, ny); c.curve_to(nx - 2, ny + 9, 290, 266, 285, 268); c.curve_to(290, 274, 296, 277, 290, 284); c.curve_to(297, 290, 295, 299, 287, 301); c.curve_to(290 + full / 2, 314, 282 + full, 328, 264 + full / 2, 331); c.curve_to(250, 334, 245, 344, 246, 360); c.curve_to(246, 384, 254, 404, 262, 418); c.curve_to(246, 432, 226, 434, 210, 424); c.close_path(); c.fill_preserve(); c.set_line_width(1.8); c.set_source_rgb(*dk(sk, .58)); c.stroke()
    c.save(); c.translate(248, 284); c.scale(1, .7); g = cairo.RadialGradient(0, 0, 0, 0, 0, 28); g.add_color_stop_rgba(0, .85, .3, .25, .28); g.add_color_stop_rgba(1, .85, .3, .25, 0); c.set_source(g); c.arc(0, 0, 28, 0, 7); c.fill(); c.restore()
    c.set_source_rgb(*hx("a82c38" if sum(sk) > 1.5 else "8a2430")); c.move_to(291, 283); c.curve_to(282, 274, 274, 280, 268, 285); c.curve_to(276, 296, 284, 302, 290, 296); c.curve_to(294, 291, 292, 287, 291, 283); c.fill()
    # eye
    ew = 3 if reg == "S" else 0; c.set_source_rgb(1, .98, .94); c.move_to(236, 234); c.curve_to(248, 218 + ew, 266, 218 + ew, 276, 230); c.curve_to(266, 241 - ew, 248, 242 - ew, 236, 234); c.fill()
    L = look.lower(); iris = "5a8ab8" if "blue eyes" in L or "violet-blue" in L else "5a8a5a" if "green eyes" in L or "grey-green" in L or "sea-green" in L else "8a9098" if "grey eyes" in L else "a8742c" if "hazel" in L or "amber" in L or "light brown eyes" in L or "clear brown" in L else "2a1610"
    c.set_source_rgb(*hx(iris)); c.arc(262, 230, 7.4 - ew * .4, 0, 7); c.fill(); c.set_source_rgb(.04, .02, .02); c.arc(263, 230, 3.8, 0, 7); c.fill(); c.set_line_width(3.6); c.move_to(226, 237); c.curve_to(246, 215 + ew, 268, 215 + ew, 279, 229); c.stroke(); c.set_line_width(1.6); c.move_to(234, 236); c.curve_to(248, 244, 264, 243, 275, 232); c.stroke()
    c.set_source_rgb(*dk(hr, .7)); c.set_line_width(4.4 if "strong brow" in L or "strong-browed" in L or "joined" in L else 3.2); c.move_to(234, 209); c.curve_to(248, 197, 266, 197, 281, 208); c.stroke()
    if "freckle" in L: c.set_source_rgba(.6, .3, .15, .5); [(c.arc(r.uniform(246, 284), r.uniform(252, 272), 1.5, 0, 7), c.fill()) for _ in range(12)]
    if "scar" in L: c.set_source_rgba(1, .9, .85, .7); c.set_line_width(2.4); c.move_to(270, 316); c.line_to(258, 308); c.stroke()
    if "beauty spot" in L or "mole" in L: c.set_source_rgb(.15, .08, .08); c.arc(270, 270, 2.6, 0, 7); c.fill()
    # hair in front
    c.set_source_rgb(*hr); c.move_to(286, 196); c.curve_to(276, 180, 258, 182, 240, 196); c.curve_to(220, 214, 222, 240, 212, 262); c.curve_to(212, 290, 204, 310, 196, 326); c.curve_to(168, 310, 156, 240, 166, 200); c.curve_to(178, 140, 230, 124, 262, 144); c.curve_to(284, 156, 290, 178, 286, 196); c.fill()
    if older: c.set_source_rgba(.85, .84, .82, .55); c.set_line_width(2.4); [(c.move_to(272 - i * 8, 166 + i * 4), c.curve_to(240 - i * 6, 178 + i * 5, 222 - i * 4, 210 + i * 4, 214 - i * 6, 250), c.stroke()) for i in range(2)]
    c.set_source_rgb(*lt(hr, .16)); c.set_line_width(1.3); [(c.move_to(276 - i * 10, 164 - i), c.curve_to(240 - i * 9, 174, 214 - i * 7, 206, 206 - i * 6, 270), c.stroke()) for i in range(6)]
    if style == "knot": c.set_source_rgb(*hr); yy, xx = (112, 226) if reg == "S" else (210, 156); c.arc(xx, yy, 34, 0, 7); c.fill(); c.set_source_rgb(*lt(hr, .18)); c.arc(xx, yy, 20, 0, 5); c.stroke()
    gold = hx("e8b64a")
    if veil:
        c.push_group(); c.set_source_rgb(*lt(sec if sum(abs(a - b_) for a, b_ in zip(sec, main)) > .3 else main, .12)); c.move_to(250, 136); c.curve_to(200, 112, 148, 150, 140, 220); c.curve_to(130, 320, 96, 420, 66, 560); c.line_to(176, 560); c.curve_to(196, 470, 214, 420, 204, 350); c.curve_to(196, 290, 204, 200, 250, 136); c.fill(); c.pop_group_to_source(); c.paint_with_alpha(.9); c.set_source_rgb(*gold); c.set_line_width(4); c.move_to(250, 136); c.curve_to(204, 200, 196, 290, 204, 350); c.curve_to(214, 420, 196, 470, 176, 560); c.stroke(); [(c.arc(150 - i * 8 + (i % 2) * 22, 230 + i * 38, 3.4, 0, 7), c.fill()) for i in range(8)]
    if reg == "S" and rank == "P":
        c.set_source_rgb(*gold); c.move_to(196, 152); c.line_to(206, 92); c.line_to(222, 118); c.line_to(236, 56); c.line_to(250, 116); c.line_to(270, 92); c.line_to(276, 156); c.curve_to(250, 140, 220, 140, 196, 152); c.fill(); [(c.set_source_rgb(*hx(k)), c.arc(x, 142, 5, 0, 7), c.fill()) for x, k in ((216, "c8203a"), (238, "2a8a5a"), (260, "c8203a"))]
    elif reg == "S": [(c.set_source_rgb(*hx(k)), c.arc(192 + i * 11, 144 - i * 5, 9, 0, 7), c.fill()) for i, k in enumerate(("f8f0e0", "f0b0c0", "f8f0e0"))]
    elif reg == "K" or (reg == "P" and rank in "PN"):
        c.set_source_rgb(*gold); c.set_line_width(8); c.move_to(176, 178); c.curve_to(206, 140, 252, 138, 286, 174); c.stroke(); [(c.set_source_rgb(*hx("fff6e4")), c.arc(190 + i * 22, 160 - 14 * math.sin(i * .78), 4.6, 0, 7), c.fill()) for i in range(5)]
    elif faith in "HJS" and r.random() < .75: c.set_source_rgb(*gold); c.set_line_width(2.6); c.move_to(244, 140); c.curve_to(262, 156, 274, 172, 280, 186); c.stroke(); c.arc(281, 190, 8, 0, 7); c.fill(); c.set_source_rgb(*hx("c8203a")); c.arc(281, 190, 4, 0, 7); c.fill()
    if faith == "H" and r.random() < .7: c.set_source_rgb(*hx("c0182c")); c.arc(279, 206, 4, 0, 7); c.fill()
    # ear, earring, nose ring, necklace
    c.set_source_rgb(*dk(sk, .86)); c.save(); c.translate(212, 272); c.scale(.62, 1); c.arc(0, 0, 17, 0, 7); c.restore(); c.fill(); c.set_source_rgb(*gold); c.arc(211, 298, 7, 0, 7); c.fill()
    for i in range(3 if rank in "RP" else 1): c.set_source_rgb(*(hx("fff6e4") if i % 2 else gold)); c.arc(211, 311 + i * 11, 5.6, 0, 7); c.fill()
    if faith in "HMS" and reg == "H" and r.random() < .55: c.set_source_rgb(*gold); c.set_line_width(2.4); c.arc(nx - 12, ny + 12, 9, 0, 7); c.stroke()
    rows = {"R": 3, "P": 3, "N": 2, "C": 1}[rank]
    if "unadorned" in L or "plain" in colour or trait == "pious" and rank == "C": rows = 0
    for k in range(rows):
        n = 9 + k * 3
        for i in range(n): t = .34 + i * (math.pi - .68) / (n - 1); c.set_source_rgb(*(hx("fff6e4") if k != 1 else gold)); c.arc(235 + math.cos(t) * (34 + k * 15), 410 + math.sin(t) * (30 + k * 18), 4.6, 0, 7); c.fill()
    if rows: c.set_source_rgb(*hx(r.choice(["c8203a", "2a8a5a", "2c5aa8"]))); c.arc(235, 416 + 30 + (rows - 1) * 18, 9, 0, 7); c.fill()
    a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(H, W, 4)[..., [2, 1, 0]].astype(np.float32) + np.random.default_rng(1).normal(0, 3, (H, W))[..., None]; im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    from PIL import ImageDraw; d = ImageDraw.Draw(im); d.rectangle([0, 0, W - 1, H - 1], outline=(206, 156, 74), width=5); d.rectangle([10, 10, W - 11, H - 11], outline=(126, 94, 52), width=2); return im
if __name__ == "__main__":
    WS = [l.strip().split("|") for l in open("tools/women.txt") if l[0] != "#"]
    for w in WS: draw(w).save("assets/women/%s_m.jpg" % w[0], quality=86)
    S = Image.new("RGB", (14 * 120, 8 * 140))
    for i, w in enumerate(WS): S.paste(Image.open("assets/women/%s_m.jpg" % w[0]).resize((120, 140)), ((i % 14) * 120, (i // 14) * 140))
    S.save("/tmp/women.png"); print("ok", len(WS))
