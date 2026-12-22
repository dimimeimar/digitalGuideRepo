"""Εξαγωγή δεδομένων πλοήγησης από το AcropolisMuseum_nav.blend.

Τρέχει ΜΕΣΑ στο Blender (Scripting > Run Script, ή από το MCP). Δεν αλλάζει τη σκηνή.
Γράφει δίπλα στο .blend, στον φάκελο nav_export/:
  nav_semantic.json  εκθέματα, εγκαταστάσεις, πόρτες, αίθουσες, κάθετες συνδέσεις
  nav_mask.json      μάσκες ανά όροφο (RLE): floor = υπάρχει δάπεδο, walk = βατό

Μετά: python tools/build_museum_data.py <φάκελος nav_export>
"""
import bpy, json, os, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OX, OY, CELL, COLS, ROWS = -60.0, -50.0, 0.5, 248, 224
LEVELS = {'-1': -4.8, '0': 0.0, '1': 8.0, '2': 12.5, '3': 16.6}
FLOORS = {
    '-1': ['Floor_Lm1_Walkways'],
    '0': ['Floor_L0', 'Floor_L0_GlassOverExcavation', 'Floor_L0_EntranceBridge',
          'Floor_L0_ExcavationLanding', 'Ramp_SlopesGallery'],
    '1': ['Floor_L1'], '2': ['Floor_L2'], '3': ['Floor_L3'],
}
SKIP_COLLECTIONS = {'AM_Site', 'AM_Rooms', 'AM_Vertical', 'AM_Facilities', 'AM_Doors', 'AM_Lights'}
SKIP_NAMES = {'Pit_Floor', 'Roof_L1', 'L3_Roof', 'L3_RoofFascia'}
# Περιοχές που το μοντέλο ορίζει ως αίθουσες πλοήγησης αλλά δεν έχουν πλάκα δαπέδου:
# (όροφος, αντικείμενο Room_*, ελάχιστο y ή None). Δείτε docs/MUSEUM.md.
EXTRA_FLOOR = [('0', 'Room_L0_Forecourt', None), ('1', 'Room_L1_North', 41.0)]


def r(v, n=2):
    return round(float(v), n)


def props(o):
    d = {}
    for k, v in o.items():
        if k.startswith('_'):
            continue
        try:
            if hasattr(v, 'to_list'):
                v = v.to_list()
            elif hasattr(v, '__len__') and not isinstance(v, str):
                v = list(v)
        except Exception:
            v = str(v)
        d[k] = v
    return d


def bbxy(o):
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    xs = [p.x for p in pts]; ys = [p.y for p in pts]; zs = [p.z for p in pts]
    return [r(min(xs)), r(min(ys)), r(max(xs)), r(max(ys)), r(min(zs)), r(max(zs))]


def loc(o):
    t = o.matrix_world.translation
    return [r(t.x), r(t.y), r(t.z)]


def export_semantic():
    out = {'units': 'm', 'exhibits': [], 'facilities': [], 'doors': [], 'rooms': [], 'vertical': [], 'floors': {}}
    for cn in ['AM_Exhibits_Lm1', 'AM_Exhibits_L0', 'AM_Exhibits_L1', 'AM_Exhibits_L2', 'AM_Exhibits_L3']:
        c = bpy.data.collections.get(cn)
        if not c:
            continue
        for o in c.objects:
            out['exhibits'].append({'n': o.name, 'loc': loc(o), 'dim': [r(v) for v in o.dimensions],
                                    'rz': r(o.matrix_world.to_euler().z, 3), 'p': props(o)})
    for key, cn in [('facilities', 'AM_Facilities'), ('doors', 'AM_Doors')]:
        for o in bpy.data.collections[cn].objects:
            out[key].append({'n': o.name, 'loc': loc(o), 'p': props(o)})
    for key, cn in [('rooms', 'AM_Rooms'), ('vertical', 'AM_Vertical')]:
        for o in bpy.data.collections[cn].objects:
            out[key].append({'n': o.name, 'bb': bbxy(o), 'p': props(o)})
    for n in ['Floor_Lm1_Walkways', 'Floor_L0', 'Floor_L1', 'Floor_L2', 'Floor_L3']:
        out['floors'][n] = bbxy(bpy.data.objects[n])
    return out


def world_mesh(o):
    me = o.data; mw = o.matrix_world
    verts = [mw @ v.co for v in me.vertices]
    me.calc_loop_triangles()
    return me, verts, [tuple(t.vertices) for t in me.loop_triangles]


def bvh(names):
    V = []; T = []
    for n in names:
        _, verts, tris = world_mesh(bpy.data.objects[n])
        base = len(V); V += verts; T += [(a + base, b + base, c + base) for a, b, c in tris]
    return BVHTree.FromPolygons(V, T)


def islands(o):
    me, verts, _ = world_mesh(o)
    parent = list(range(len(verts)))

    def f(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]; a = parent[a]
        return a
    for e in me.edges:
        a, b = f(e.vertices[0]), f(e.vertices[1])
        if a != b:
            parent[a] = b
    groups = {}
    for p in me.polygons:
        groups.setdefault(f(p.vertices[0]), []).append(p)
    mw3 = o.matrix_world.to_3x3()
    res = []
    for polys in groups.values():
        vs = set(v for p in polys for v in p.vertices)
        zs = [verts[v].z for v in vs]
        faces = [([verts[v] for v in p.vertices], abs((mw3 @ p.normal).z)) for p in polys]
        res.append((min(zs), max(zs), faces))
    return res


def rle(mask):
    flat = mask.flatten().astype(np.uint8)
    runs = []; cur = 0; cnt = 0
    for v in flat:
        if v == cur:
            cnt += 1
        else:
            runs.append(cnt); cur = v; cnt = 1
    runs.append(cnt)
    return runs


def export_mask():
    xs = OX + (np.arange(COLS) + 0.5) * CELL
    ys = OY + (np.arange(ROWS) + 0.5) * CELL
    floor_ok = {}
    for lv, z0 in LEVELS.items():
        tree = bvh(FLOORS[lv]); top = z0 + (5.0 if lv == '0' else 1.5)
        lo = z0 - 0.5; hi = z0 + (4.3 if lv == '0' else 0.3)
        m = np.zeros((ROWS, COLS), dtype=bool); d = Vector((0, 0, -1))
        for rr in range(ROWS):
            for cc in range(COLS):
                h = tree.ray_cast(Vector((xs[cc], ys[rr], top)), d, top - lo + 0.5)
                if h[0] is not None and lo <= h[0].z <= hi:
                    m[rr, cc] = True
        for elv, rname, ymin in EXTRA_FLOOR:
            if elv != lv:
                continue
            bx0, by0, bx1, by1 = bbxy(bpy.data.objects[rname])[:4]
            if ymin is not None:
                by0 = max(by0, ymin)
            gx = (xs >= bx0) & (xs <= bx1); gy = (ys >= by0) & (ys <= by1)
            m[np.ix_(gy, gx)] = True
        floor_ok[lv] = m
    isl = []
    for c in bpy.data.collections:
        if not c.name.startswith('AM_') or c.name in SKIP_COLLECTIONS:
            continue
        for o in c.objects:
            if o.type != 'MESH' or o.name.startswith(('Floor_', 'Room_')) or o.name in SKIP_NAMES:
                continue
            for zmin, zmax, faces in islands(o):
                isl.append((zmin, zmax, faces))

    def stamp(mask, pts):
        p0 = pts[0]
        for i in range(1, len(pts) - 1):
            a, b, c = p0, pts[i], pts[i + 1]
            n = min(400, max(1, int(math.ceil(max((b - a).length, (c - a).length, (c - b).length) / 0.2))))
            ii, jj = np.meshgrid(np.arange(n + 1), np.arange(n + 1))
            sel = (ii + jj) <= n
            u = ii[sel] / n; v = jj[sel] / n
            px = a.x + (b.x - a.x) * u + (c.x - a.x) * v
            py = a.y + (b.y - a.y) * u + (c.y - a.y) * v
            cx = np.floor((px - OX) / CELL).astype(int); cy = np.floor((py - OY) / CELL).astype(int)
            ok = (cx >= 0) & (cx < COLS) & (cy >= 0) & (cy < ROWS)
            mask[cy[ok], cx[ok]] = True

    def stamp_vertical(mask, pts, zlo, zhi):
        """Κάθετη έδρα: μαρκάρει τα κελιά όπου η έδρα υπάρχει πράγματι μέσα στο ύψος [zlo, zhi]
        (έτσι ένα άνοιγμα πόρτας με υπέρθυρο πάνω από το ύψος δεν κλείνει)."""
        pxy = [(p.x, p.y) for p in pts]
        far = max(((a, b) for a in pxy for b in pxy),
                  key=lambda ab: (ab[0][0] - ab[1][0]) ** 2 + (ab[0][1] - ab[1][1]) ** 2)
        (ax, ay), (bx, by) = far
        length = math.hypot(bx - ax, by - ay)
        if length < 1e-6:
            return
        ux, uy = (bx - ax) / length, (by - ay) / length
        poly = [((p.x - ax) * ux + (p.y - ay) * uy, p.z) for p in pts]
        n = max(1, int(math.ceil(length / 0.2)))
        us = np.arange(n + 1) / n * length
        for z in (zlo + 0.1, (zlo + zhi) / 2, zhi - 0.1):
            inside = np.zeros(us.shape, dtype=bool)
            p0 = poly[0]
            for i in range(1, len(poly) - 1):
                p1, p2 = poly[i], poly[i + 1]
                d = (p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])
                if abs(d) < 1e-12:
                    continue
                l1 = ((p1[1] - p2[1]) * (us - p2[0]) + (p2[0] - p1[0]) * (z - p2[1])) / d
                l2 = ((p2[1] - p0[1]) * (us - p2[0]) + (p0[0] - p2[0]) * (z - p2[1])) / d
                inside |= (l1 >= 0) & (l2 >= 0) & (1 - l1 - l2 >= 0)
            px = ax + us[inside] * ux; py = ay + us[inside] * uy
            cx = np.floor((px - OX) / CELL).astype(int); cy = np.floor((py - OY) / CELL).astype(int)
            ok = (cx >= 0) & (cx < COLS) & (cy >= 0) & (cy < ROWS)
            mask[cy[ok], cx[ok]] = True

    out = {'origin': [OX, OY], 'cell': CELL, 'cols': COLS, 'rows': ROWS, 'floor': {}, 'walk': {}}
    for lv, z0 in LEVELS.items():
        mask = np.zeros((ROWS, COLS), dtype=bool)
        zlo = z0 + 0.25; zhi = z0 + 1.8
        for zmin, zmax, faces in isl:
            # ό,τι κρέμεται ψηλότερα από 0.5 μ. πάνω από το δάπεδο (πινακίδες, υπέρθυρα) δεν εμποδίζει
            if zmax < zlo or zmin > z0 + 0.5:
                continue
            for pts, nz in faces:
                if nz > 0.5:
                    # οριζόντια έδρα: μετράει μόνο αν βρίσκεται μέσα στο ύψος σώματος
                    # (αλλιώς το υπέρθυρο πάνω από μια πόρτα κλείνει το άνοιγμα)
                    zf = sum(p.z for p in pts) / len(pts)
                    if zlo <= zf <= zhi:
                        stamp(mask, pts)
                else:
                    stamp_vertical(mask, pts, zlo, zhi)
        out['floor'][lv] = rle(floor_ok[lv])
        out['walk'][lv] = rle(floor_ok[lv] & ~mask)
    return out


d = os.path.join(os.path.dirname(bpy.data.filepath), 'nav_export')
os.makedirs(d, exist_ok=True)
with open(os.path.join(d, 'nav_semantic.json'), 'w', encoding='utf-8') as f:
    json.dump(export_semantic(), f, ensure_ascii=False)
with open(os.path.join(d, 'nav_mask.json'), 'w') as f:
    json.dump(export_mask(), f, separators=(',', ':'))
print('OK', d)
