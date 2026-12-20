"""Takht's maps, drawn in code (ours, CC0): an old painted map on parchment, with ink coasts, hatched seas,
ridges, rivers and a compass rose. Two views of the same drawing:
  assets/scenes/map.jpg     the war road (lon 60-98, lat 38-6, 720x760; scr_war.lua reads this frame)
  assets/scenes/empire.jpg  the Empire page (lon 62.5-96.5, lat 37.5-13, drawn at 720x446)
Usage: python3 tools/make_map.py   (from the game folder)"""
import cairocffi as cairo, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

hx = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
COAST = [(61.0, 25.2), (62.4, 25.1), (63.6, 25.25), (64.6, 25.2), (65.6, 25.35), (66.4, 25.45), (66.7, 25.0), (67.0, 24.8), (67.3, 24.3), (67.5, 23.9),
    (68.0, 23.7), (68.4, 23.5), (68.7, 23.2), (69.2, 22.9), (70.1, 23.0), (70.4, 22.7), (69.9, 22.45), (69.2, 22.35), (68.95, 22.25), (69.3, 21.9),
    (69.7, 21.5), (70.3, 21.0), (71.0, 20.75), (71.6, 20.95), (72.1, 21.35), (72.3, 21.9), (72.6, 22.25), (72.85, 21.75), (72.7, 21.15), (72.85, 20.5),
    (72.85, 19.9), (72.85, 19.0), (73.0, 18.3), (73.2, 17.5), (73.35, 16.9), (73.55, 16.1), (73.8, 15.4), (74.1, 14.7), (74.45, 14.0), (74.7, 13.3),
    (74.85, 12.8), (75.2, 12.1), (75.6, 11.5), (75.85, 11.0), (76.1, 10.4), (76.3, 9.8), (76.55, 9.1), (76.95, 8.5), (77.55, 8.08), (78.1, 8.6),
    (78.2, 9.1), (78.9, 9.3), (79.25, 9.6), (79.3, 10.3), (79.85, 10.3), (79.85, 11.2), (79.95, 12.0), (80.25, 13.0), (80.2, 13.7), (80.15, 14.6),
    (80.1, 15.4), (80.6, 15.75), (81.1, 16.0), (81.3, 16.35), (82.3, 16.65), (82.6, 17.1), (83.3, 17.6), (83.9, 18.1), (84.5, 18.6), (85.1, 19.3),
    (85.8, 19.75), (86.4, 20.0), (86.8, 20.5), (86.95, 20.9), (86.9, 21.4), (87.4, 21.6), (88.0, 21.7), (88.3, 21.55), (88.8, 21.6), (89.2, 21.75),
    (89.7, 21.85), (90.2, 21.95), (90.5, 22.4), (90.8, 22.3), (91.2, 22.55), (91.6, 22.6), (91.85, 22.25), (91.95, 21.6), (92.1, 21.0), (92.35, 20.6),
    (92.8, 20.15), (93.3, 19.75), (93.75, 19.2), (94.2, 18.5), (94.5, 17.6), (94.55, 17.0), (94.4, 16.4), (94.25, 15.95), (94.8, 15.85), (95.3, 15.75),
    (95.8, 15.9), (96.25, 16.5), (96.8, 16.85), (97.2, 16.9), (97.6, 16.4), (97.75, 15.6), (97.9, 15.0), (98.2, 14.2), (98.4, 13.4), (98.6, 12.6), (98.8, 11.5), (99.2, 10.0)]
LANKA = [(80.05, 9.85), (80.3, 9.75), (80.75, 9.2), (81.1, 8.6), (81.35, 8.15), (81.7, 7.6), (81.9, 7.1), (81.85, 6.6), (81.6, 6.3), (81.2, 6.1),
    (80.65, 5.95), (80.2, 6.2), (80.0, 6.6), (79.85, 7.2), (79.8, 7.8), (79.85, 8.4), (79.9, 9.0), (79.95, 9.5)]
RIVERS = [  # (points, width): Ganga, Yamuna, Brahmaputra, Indus and the five rivers, Narmada, Tapti, Mahanadi, Godavari, Krishna, Kaveri, Chambal, Ghaghara
    ([(78.9, 30.9), (78.2, 29.9), (78.3, 28.9), (79.2, 27.6), (80.3, 26.6), (81.9, 25.45), (83.1, 25.35), (84.6, 25.6), (85.8, 25.4), (87.3, 25.2), (88.1, 24.5), (88.8, 23.6), (89.6, 22.6)], 3.2),
    ([(78.3, 30.9), (77.5, 30.2), (77.3, 28.7), (77.7, 27.7), (78.0, 27.2), (79.3, 26.4), (80.9, 25.6), (81.9, 25.45)], 2.2),
    ([(94.6, 29.4), (95.5, 28.0), (94.4, 27.0), (92.8, 26.5), (91.5, 26.2), (90.2, 26.1), (89.8, 25.2), (89.7, 24.0), (90.4, 23.2), (90.6, 22.5)], 3.2),
    ([(77.6, 35.4), (75.4, 35.7), (74.4, 35.2), (72.5, 33.8), (71.5, 32.4), (71.0, 30.8), (70.2, 28.8), (69.0, 27.4), (68.4, 26.0), (68.0, 24.7), (67.6, 24.0)], 3.2),
    ([(75.9, 31.9), (74.6, 31.4), (73.6, 30.9), (72.0, 30.2), (71.0, 29.6)], 1.6), ([(74.8, 33.0), (73.6, 32.2), (72.6, 31.3), (71.6, 30.2)], 1.6), ([(76.6, 33.0), (75.8, 32.3), (74.9, 31.4), (73.8, 30.9)], 1.4),
    ([(81.6, 22.7), (80.0, 23.0), (78.3, 22.6), (76.6, 22.2), (75.0, 22.0), (73.6, 21.8), (72.8, 21.65)], 2.0), ([(78.2, 21.5), (76.2, 21.2), (74.6, 21.2), (73.0, 21.1)], 1.5),
    ([(81.8, 21.9), (82.8, 21.3), (84.0, 21.0), (85.2, 20.6), (86.4, 20.3)], 1.8), ([(73.6, 19.9), (75.8, 19.4), (77.6, 18.8), (79.4, 18.8), (80.6, 17.9), (81.6, 16.9)], 2.2),
    ([(73.8, 17.9), (75.2, 16.8), (76.6, 16.3), (78.2, 16.2), (79.6, 16.3), (80.8, 15.9)], 2.0), ([(75.6, 12.6), (76.6, 12.3), (77.8, 11.6), (78.8, 11.0), (79.8, 10.9)], 1.6),
    ([(75.8, 22.6), (76.0, 24.6), (76.8, 25.9), (78.0, 26.7), (79.0, 26.5)], 1.4), ([(80.9, 29.6), (81.2, 28.2), (82.1, 27.0), (83.4, 26.3), (84.7, 25.7)], 1.6)]
RIDGES = [  # (lon, lat, size): Himalaya, Hindu Kush and Sulaiman, Western Ghats, Vindhya and Satpura, Aravalli, the eastern hills
    *[(72.9 + 24 * t, 36.4 - 9.0 * math.sin(min(1, t * 1.22) * 1.45) - (t > .8) * 0.2, .95) for t in [i / 40 + .012 for i in range(41)]],
    *[(72.5 + 24 * t, 35.7 - 9.0 * math.sin(min(1, t * 1.22) * 1.45) - (t > .8) * 0.2, 1.25 + .3 * math.sin(t * 9)) for t in [i / 40 for i in range(41)]],
    *[(68.2 + i * .45, 35.4 - i * .78, 1.0) for i in range(8)], *[(69.6 + i * .12, 31.6 - i * .9, .75) for i in range(6)],
    *[(73.85 + i * .26, 20.2 - i * .9, .62) for i in range(13)], *[(74.5 + i * .9, 23.3 - i * .12, .55) for i in range(8)], *[(74.8 + i * .9, 21.95 + i * .05, .5) for i in range(7)],
    *[(73.0 + i * .45, 24.4 + i * .5, .55) for i in range(7)], *[(92.8 + i * .22, 25.4 - i * .7, .6) for i in range(8)], *[(78.5 + i * .5, 13.6 + i * .5, .45) for i in range(5)]]
SEAS = [("Bay of Bengal", 88.0, 16.5, 30), ("The Arabian Sea", 67.6, 18.2, 30), ("Sea of Ceylon", 82.6, 8.5, 22)]
LANDS = [("HINDUSTAN", 79.0, 24.8, 30), ("THE DECCAN", 77.2, 18.0, 22), ("KHORASAN", 66.0, 34.4, 20), ("TIBET", 86.0, 31.6, 22), ("BURMA", 96.2, 21.8, 18)]

def draw(name, W, H, lon0, lon1, lat0, lat1, out_w, out_h, seed=7, ROSE=(64.4, 12.4)):
    K = W / 720
    P = lambda lon, lat: ((lon - lon0) / (lon1 - lon0) * W, (lat0 - lat) / (lat0 - lat1) * H)
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(s); r = random.Random(seed)
    col = lambda h, a=1: c.set_source_rgba(*hx(h), a)
    # the sea: deep lapis with a lighter shelf
    g = cairo.LinearGradient(0, 0, 0, H); g.add_color_stop_rgb(0, *hx("1d3654")); g.add_color_stop_rgb(1, *hx("12243e")); c.set_source(g); c.paint()
    def land_path(pts, close_top=True):
        c.new_path(); c.move_to(*P(lon0 - 3, pts[0][1])); [c.line_to(*P(*p)) for p in pts]; c.line_to(*P(lon1 + 3, pts[-1][1]))
        c.line_to(*P(lon1 + 3, lat0 + 3)); c.line_to(*P(lon0 - 3, lat0 + 3)); c.close_path()
    def lanka(): c.new_path(); c.move_to(*P(*LANKA[0])); [c.line_to(*P(*p)) for p in LANKA[1:]]; c.close_path()
    # coastal water lines, the old way: the coast repeated outward, fading
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for k in range(9, 0, -1):
        for fn in (lambda: land_path(COAST), lanka):
            fn(); c.set_line_width((k * 7 + 2) * K); col("6f9bc4", .045 + (9 - k) * .006); c.stroke()
    for k in (5, 3):
        for fn in (lambda: land_path(COAST), lanka): fn(); c.set_line_width(k * 7 * K + 1.4 * K); col("10203a", 1); c.stroke(); fn(); c.set_line_width(k * 7 * K); col("2a4a70", 1); c.stroke()
    # wave hatching in open water
    c.set_line_width(1.1 * K)
    for _ in range(int(260 * K)):
        x, y = r.uniform(0, W), r.uniform(0, H); w = r.uniform(7, 14) * K; c.move_to(x - w, y); c.curve_to(x - w / 2, y - 3 * K, x - w / 4, y - 3 * K, x, y); c.curve_to(x + w / 4, y - 3 * K, x + w / 2, y - 3 * K, x + w, y); col("a8c4e0", r.uniform(.07, .16)); c.stroke()
    # the land: parchment
    for fn in (lambda: land_path(COAST), lanka):
        fn(); g = cairo.LinearGradient(0, 0, W * .3, H); g.add_color_stop_rgb(0, *hx("e6d2a4")); g.add_color_stop_rgb(.6, *hx("d9bd88")); g.add_color_stop_rgb(1, *hx("caa673")); c.set_source(g); c.fill()
    c.save(); land_path(COAST); p1 = c.copy_path(); lanka(); p2 = c.copy_path(); c.new_path(); c.append_path(p1); c.append_path(p2); c.clip()
    for _ in range(int(150 * K)):   # stains and age
        x, y, rr = r.uniform(0, W), r.uniform(0, H), r.uniform(20, 90) * K; gg = cairo.RadialGradient(x, y, 0, x, y, rr); h = r.choice(("b08850", "efe0b8", "a08a5a", "c49a64")); gg.add_color_stop_rgba(0, *hx(h), .13); gg.add_color_stop_rgba(1, *hx(h), 0); c.set_source(gg); c.arc(x, y, rr, 0, 7); c.fill()
    # inner coastal shading
    for k in range(6, 0, -1): land_path(COAST); c.set_line_width(k * 9 * K); col("9a7448", .035); c.stroke(); lanka(); c.set_line_width(k * 6 * K); col("9a7448", .035); c.stroke()
    # the Thar: stippled sand
    for _ in range(int(900 * K)):
        lon, lat = r.gauss(71.2, 1.4), r.gauss(26.8, 1.3); x, y = P(lon, lat); c.arc(x, y, r.uniform(.6, 1.3) * K, 0, 7); col("8a6a3c", r.uniform(.25, .5)); c.fill()
    # forests: Gondwana, the terai, Bengal's delta, the Assam hills, Malabar
    def trees(lon, lat, sx, sy, n):
        for _ in range(int(n * K)):
            x, y = P(r.gauss(lon, sx), r.gauss(lat, sy)); rr = r.uniform(2.0, 3.4) * K
            c.arc(x, y, rr, 0, 7); col("5d6a3a", .38); c.fill(); c.arc(x - rr * .3, y - rr * .3, rr * .55, 0, 7); col("8a9658", .38); c.fill()
    trees(81.5, 22.3, 1.6, .9, 130); trees(82.0, 28.0, 2.5, .25, 70); trees(89.4, 22.2, .5, .3, 45); trees(93.0, 26.0, 1.0, .6, 60); trees(76.0, 10.8, .4, .9, 40); trees(96.0, 19.0, 1.0, 1.4, 60)
    # ridges: painted hills, light on the left, shadow on the right
    for lon, lat, k in sorted(RIDGES, key=lambda t: -t[1]):
        x, y = P(lon + r.uniform(-.12, .12), lat + r.uniform(-.12, .12)); k = k * K * r.uniform(.8, 1.2) * .72; w, h = 14 * k, 15 * k
        c.move_to(x - w, y + h * .45); c.curve_to(x - w * .5, y - h * .2, x - w * .2, y - h, x, y - h); c.curve_to(x + w * .2, y - h, x + w * .5, y - h * .2, x + w, y + h * .45); c.close_path(); col("8f6c4c"); c.fill()
        c.move_to(x, y - h); c.curve_to(x + w * .2, y - h, x + w * .5, y - h * .2, x + w, y + h * .45); c.line_to(x + w * .15, y + h * .45); c.close_path(); col("5e4232", .85); c.fill()
        if lat > 27 and lon > 72: c.move_to(x - w * .32, y - h * .55); c.curve_to(x - w * .15, y - h, x + w * .15, y - h, x + w * .3, y - h * .55); c.line_to(x + w * .1, y - h * .62); c.line_to(x - w * .05, y - h * .5); c.close_path(); col("f6eedc", .95); c.fill()
        c.move_to(x - w, y + h * .45); c.curve_to(x - w * .5, y - h * .2, x - w * .2, y - h, x, y - h); c.curve_to(x + w * .2, y - h, x + w * .5, y - h * .2, x + w, y + h * .45); c.set_line_width(1.0 * K); col("3c2a20", .7); c.stroke()
    # rivers: tapering ink
    for pts, w in RIVERS:
        q = [P(*p) for p in pts]; n = len(q)
        for i in range(n - 1): c.move_to(*q[i]); c.line_to(*q[i + 1]); c.set_line_width((w * (.45 + .55 * (i + 1) / n)) * K * 1.25); c.set_line_cap(cairo.LINE_CAP_ROUND); col("3e6a8e", .9); c.stroke()
    c.restore()
    # the coast in ink
    for fn in (lambda: land_path(COAST), lanka): fn(); c.set_line_width(2.4 * K); col("4a3220", .95); c.stroke(); fn(); c.set_line_width(.9 * K); col("f4e4bc", .35); c.stroke()
    # ships and a compass rose
    def ship(lon, lat, k, flip=1):
        x, y = P(lon, lat); k *= K; c.save(); c.translate(x, y); c.scale(flip * k, k)
        c.move_to(-16, 0); c.curve_to(-10, 7, 10, 7, 17, -2); c.line_to(-16, 0); col("3a2418"); c.fill(); c.rectangle(-1, -24, 1.6, 24); c.fill()
        c.move_to(1, -23); c.curve_to(12, -18, 12, -8, 2, -4); c.close_path(); col("efe2c2"); c.fill(); c.move_to(-1.5, -20); c.curve_to(-10, -15, -10, -8, -2, -5); c.close_path(); col("d8c8a4"); c.fill(); c.restore()
    ship(87.0, 13.8, 1.2); ship(67.5, 19.5, 1.2, -1); ship(73.4, 9.6, .9)
    def rose(lon, lat, rr):
        x, y = P(lon, lat); rr *= K; c.arc(x, y, rr * 1.05, 0, 7); c.set_line_width(1.4 * K); col("d8b870", .7); c.stroke(); c.arc(x, y, rr * .9, 0, 7); c.set_line_width(.8 * K); c.stroke()
        for i in range(16):
            a = i * math.pi / 8 - math.pi / 2; L = rr * (1 if i % 4 == 0 else .62 if i % 2 == 0 else .4); wd = rr * (.16 if i % 4 == 0 else .11)
            for side, tone in ((1, "e8d098"), (-1, "8a6a34")):
                c.move_to(x, y); c.line_to(x + math.cos(a) * L, y + math.sin(a) * L); c.line_to(x + math.cos(a + side * math.pi / 2) * wd, y + math.sin(a + side * math.pi / 2) * wd); c.close_path(); col(tone, .9); c.fill()
        c.arc(x, y, rr * .1, 0, 7); col("c83a30"); c.fill()
    rose(*ROSE, 46)
    # a frame
    for i, (w, h_, a) in enumerate(((10, "1a0e0c", 1), (3, "c9a24e", .9), (1.2, "f2dc98", .5))):
        o = (5 + i * 5) * K; c.rectangle(o, o, W - 2 * o, H - 2 * o); c.set_line_width(w * K); col(h_, a); c.stroke()
    im = Image.frombuffer("RGBA", (W, H), bytes(s.get_data()), "raw", "BGRA", 0, 1).convert("RGB")
    # names, in the game's own fonts (SIL OFL)
    d = ImageDraw.Draw(im)
    def label(t, lon, lat, size, fill, font, spacing=0):
        x, y = P(lon, lat); f = ImageFont.truetype(font, int(size * K)); w = d.textlength(t, font=f) + spacing * (len(t) - 1) * K
        cx = min(max(x - w / 2, 26 * K), W - 26 * K - w)
        for ch in t: d.text((cx + 1 * K, y + 1 * K), ch, font=f, fill=(20, 12, 10), anchor="lm") if fill[0] > 200 else None; d.text((cx, y), ch, font=f, fill=fill, anchor="lm"); cx += d.textlength(ch, font=f) + spacing * K
    for t, lon, lat, sz in SEAS:
        if lon0 < lon < lon1 and lat1 < lat < lat0: label(t, lon, lat, sz * .78, (226, 210, 168), "assets/fonts/gloock.ttf", 1.5)
    for t, lon, lat, sz in LANDS:
        if lon0 < lon < lon1 and lat1 < lat < lat0: label(t, lon, lat, sz * .72, (132, 98, 62), "assets/fonts/gloock.ttf", 6)
    a = np.asarray(im).astype(np.float32); yy, xx = np.mgrid[0:H, 0:W]; v = 1 - .28 * (((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2) ** 1.4
    im = Image.fromarray(np.clip(a * v[..., None], 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.LANCZOS)
    im.save("assets/scenes/%s.jpg" % name, quality=88); print(name, out_w, out_h)

draw("map", 1440, 1520, 60, 98, 38, 6, 720, 760)
draw("empire", 1440, 892, 62.5, 96.5, 37.5, 13.0, 1080, 669, ROSE=(64.8, 15.0))
