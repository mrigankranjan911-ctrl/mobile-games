"""Trace walkable paths on a painted town map: classify road-like pixels, then A* between waypoints.
Usage: roadpath.py <map.jpg> <profile> <out_overlay.jpg> "name:x,y;x,y;..." ...
"""
import sys, heapq, json
import numpy as np
from PIL import Image, ImageDraw
img = Image.open(sys.argv[1]).convert('RGB')
prof = sys.argv[2]
S = 2  # work at half resolution
small = img.resize((img.size[0] // S, img.size[1] // S))
a = np.asarray(small).astype(float) / 255
r, g, b = a[..., 0], a[..., 1], a[..., 2]
mx, mn = a.max(axis=2), a.min(axis=2)
sat = (mx - mn) / (mx + 1e-6)
val = mx
water = (b > r + 0.08) & (b > g - 0.02) & (sat > 0.25)
if prof == 'stone':      # Highcrown cobbles: light, unsaturated, warm grey
	road = (sat < 0.30) & (val > 0.55) & (val < 0.95) & (r >= b - 0.02)
elif prof == 'dirt':     # Thornmere / Eastmarch: tan and brown dirt roads
	road = (sat > 0.18) & (sat < 0.55) & (val > 0.40) & (val < 0.85) & (r > g) & (g > b) & ((r - b) > 0.12)
else:
	raise SystemExit('profile')
from scipy import ndimage
road = ndimage.binary_opening(road, iterations=1)
cost = np.where(road, 1.0, 9.0)
cost[water] = 400.0
H, W = cost.shape
def astar(p0, p1):
	sx, sy = p0[0] // S, p0[1] // S
	tx, ty = p1[0] // S, p1[1] // S
	dist = np.full((H, W), np.inf); dist[sy, sx] = 0
	prev = {}
	pq = [(0, sx, sy)]
	N8 = [(1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414)]
	while pq:
		f, x, y = heapq.heappop(pq)
		if (x, y) == (tx, ty): break
		d0 = dist[y, x]
		for dx, dy, w in N8:
			nx, ny = x + dx, y + dy
			if 0 <= nx < W and 0 <= ny < H:
				nd = d0 + w * cost[ny, nx]
				if nd < dist[ny, nx]:
					dist[ny, nx] = nd; prev[(nx, ny)] = (x, y)
					heapq.heappush(pq, (nd + 0.9 * np.hypot(tx - nx, ty - ny), nx, ny))
	path = [(tx, ty)]
	while path[-1] != (sx, sy): path.append(prev[path[-1]])
	return [(x * S, y * S) for x, y in reversed(path)]
def rdp(pts, eps):
	if len(pts) < 3: return pts
	(x0, y0), (x1, y1) = pts[0], pts[-1]
	dmax, idx = 0, 0
	for i in range(1, len(pts) - 1):
		x, y = pts[i]
		d = abs((y1 - y0) * x - (x1 - x0) * y + x1 * y0 - y1 * x0) / (np.hypot(x1 - x0, y1 - y0) + 1e-6)
		if d > dmax: dmax, idx = d, i
	if dmax > eps: return rdp(pts[:idx + 1], eps)[:-1] + rdp(pts[idx:], eps)
	return [pts[0], pts[-1]]
out = {}
ov = img.copy(); dr = ImageDraw.Draw(ov)
m = Image.fromarray((road * 255).astype('uint8')).resize(img.size)
ov = Image.blend(ov, Image.merge('RGB', (m, m, Image.new('L', img.size, 0))), 0.25); dr = ImageDraw.Draw(ov)
for spec in sys.argv[4:]:
	name, pts = spec.split(':')
	wp = [tuple(int(v) for v in p.split(',')) for p in pts.split(';')]
	full = []
	for i in range(len(wp) - 1): full += astar(wp[i], wp[i + 1])[(1 if i else 0):]
	simp = rdp(full, 4)
	out[name] = simp
	dr.line(simp, fill=(255, 0, 255), width=4)
	dr.text(simp[0], name, fill=(255, 255, 0))
ov.save(sys.argv[3], quality=85)
print(json.dumps(out))
