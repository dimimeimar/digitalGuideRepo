#!/usr/bin/env python3
"""Μετατρέπει την εξαγωγή του Blender (nav_semantic.json, nav_mask.json) στα δεδομένα της εφαρμογής.

Χρήση:  python tools/build_museum_data.py <φάκελος με τα nav_*.json>

Γράφει:
  assets/data/{zones,exhibits,facilities,connectors,obstacles}.json   (fake mode)
  supabase/seed_museum.sql, supabase/seed_museum_obstacles.sql        (Supabase)

Οι συντεταγμένες μετατοπίζονται ώστε η αρχή του κάθε ορόφου να είναι η γωνία (0,0):
x' = x - origin_x, y' = y - origin_y. Όλοι οι όροφοι έχουν κοινό πλαίσιο, άρα στοιβάζονται.
"""
import ast, json, os, sys
import numpy as np

src = sys.argv[1]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sem = json.load(open(os.path.join(src, 'nav_semantic.json'), encoding='utf-8'))
msk = json.load(open(os.path.join(src, 'nav_mask.json')))
OX, OY = msk['origin']; CELL = msk['cell']; COLS = msk['cols']; ROWS = msk['rows']
W, D = COLS * CELL, ROWS * CELL

LEVELS = [(-1, 'z_lm1', 'Ανασκαφή', -4.8), (0, 'z_l0', 'Ισόγειο', 0.0), (1, 'z_l1', '1ος όροφος', 8.0),
          (2, 'z_l2', '2ος όροφος', 12.5), (3, 'z_l3', '3ος όροφος', 16.6)]
ZONE = {lv: zid for lv, zid, _, _ in LEVELS}


def sx(x): return round(x - OX, 2)
def sy(y): return round(y - OY, 2)


def decode(runs):
    out = []; v = 0
    for n in runs:
        out += [v] * n; v ^= 1
    return np.array(out, dtype=bool).reshape(ROWS, COLS)


def rects(mask):
    """Σύνθεση ορθογωνίων από μάσκα: ενώνει όμοια διαστήματα σε διαδοχικές γραμμές."""
    out = []; active = {}
    for r in range(ROWS + 1):
        runs = []
        if r < ROWS:
            row = mask[r]; c = 0
            while c < COLS:
                if row[c]:
                    c0 = c
                    while c < COLS and row[c]: c += 1
                    runs.append((c0, c))
                else:
                    c += 1
        new = {}
        for run in runs:
            if run in active:
                new[run] = active.pop(run)
            else:
                new[run] = r
        for (c0, c1), r0 in active.items():
            out.append((c0, r0, c1 - c0, r - r0))
        active = new
    return out


TYPE_TAG = {'statue': 'Αγάλματα', 'vitrine': 'Προθήκες', 'frame': 'Περιοδικές εκθέσεις', 'frieze': 'Ζωφόρος',
            'metope': 'Μετόπες', 'pediment': 'Αετώματα', 'caryatid': 'Καρυάτιδες', 'relief': 'Ανάγλυφα',
            'block': 'Αρχιτεκτονικά μέλη', 'sign': 'Ανασκαφή'}
ROOM_TAG = {'Lm1_Excavation': 'Ανασκαφή', 'L0_Slopes': 'Κλιτύς Ακρόπολης', 'L0_Temporary': 'Περιοδικές εκθέσεις',
            'L1_Archaic': 'Αρχαϊκή περίοδος', 'L1_EarlyHistory': 'Πρώιμη ιστορία', 'L1_West': 'Προπύλαια και Ερέχθειο',
            'L1_North': 'Κλασική και ύστερη αρχαιότητα', 'L3_Parthenon': 'Παρθενώνας'}
MINUTES = {'statue': 3, 'vitrine': 2, 'frame': 2, 'frieze': 1, 'metope': 1, 'pediment': 4, 'caryatid': 4,
           'relief': 2, 'block': 1, 'sign': 1}
ROOM_NAME = {r['p']['room_id']: r['p']['name_el'] for r in sem['rooms']}

zones = [{'id': zid, 'name': name, 'level': lv, 'elevation_m': z, 'width_m': W, 'depth_m': D}
         for lv, zid, name, z in LEVELS]

exhibits = []
for e in sorted(sem['exhibits'], key=lambda e: e['p']['poi_id']):
    p = e['p']; lv = int(p['floor']); t = p['exhibit_type']
    ax, ay = (p['approach'][0], p['approach'][1]) if 'approach' in p else (e['loc'][0], e['loc'][1])
    tags = sorted({TYPE_TAG[t], ROOM_TAG[p['room_id']]})
    exhibits.append({
        'id': p['poi_id'], 'zone_id': ZONE[lv], 'kind': 'exhibit',
        'title': p['title_el'], 'title_en': p['title_en'], 'creator': '', 'period': '',
        'description': 'Δοκιμαστικό έκθεμα του ψηφιακού μοντέλου, στην αίθουσα «%s». '
                       'Ο τίτλος και η περιγραφή θα αντικατασταθούν με τα πραγματικά στοιχεία του μουσείου.'
                       % ROOM_NAME.get(p['room_id'], p['room_id']),
        'pos_x': sx(e['loc'][0]), 'pos_y': sy(e['loc'][1]), 'approach_x': sx(ax), 'approach_y': sy(ay),
        'room': p['room_id'], 'exhibit_type': t, 'visit_minutes': MINUTES[t], 'tags': tags})

facilities = []
for f in sorted(sem['facilities'], key=lambda f: f['p']['poi_id']):
    p = f['p']; lv = int(p['floor'])
    facilities.append({'id': p['poi_id'], 'zone_id': ZONE[lv], 'kind': p['facility_type'],
                       'name': p['title_el'], 'name_en': p['title_en'],
                       'pos_x': sx(f['loc'][0]), 'pos_y': sy(f['loc'][1])})

# --- κάθετες συνδέσεις ---------------------------------------------------
LEVEL_OF_Z = {0: -1}
def level_from_z(z):
    return min(LEVELS, key=lambda l: abs(l[3] - z))[0]

EXTRA = {'stairs': 25.0, 'escalator': 15.0, 'elevator': 40.0}   # ισοδύναμα μέτρα (1 μ. = 1 δευτ.)
connectors = []
def add_connector(name, kind, a, b, bidirectional, extra, accessible):
    connectors.append({'id': 'c%02d' % (len(connectors) + 1), 'name': name, 'kind': kind,
                       'from_zone_id': ZONE[level_from_z(a[2])], 'from_x': sx(a[0]), 'from_y': sy(a[1]),
                       'to_zone_id': ZONE[level_from_z(b[2])], 'to_x': sx(b[0]), 'to_y': sy(b[1]),
                       'extra_m': extra, 'bidirectional': bidirectional, 'accessible': accessible})

for v in sem['vertical']:
    p = v['p']; link = p.get('nav_link', '')
    if link == 'elevator':
        stops = ast.literal_eval(p['stops']) if isinstance(p['stops'], str) else p['stops']
        keys = sorted(int(k) for k in stops)
        for i, ka in enumerate(keys):
            for kb in keys[i + 1:]:
                add_connector('%s %s-%s' % (v['n'], ka, kb), 'elevator', stops[ka] if ka in stops else stops[str(ka)],
                              stops[kb] if kb in stops else stops[str(kb)], True,
                              EXTRA['elevator'] + 10.0 * abs(kb - ka), True)
    elif 'end_a' in p and 'end_b' in p and link != 'L0->L1 (ramp part)':
        kind = 'escalator' if 'scalator' in v['n'] else 'stairs'
        add_connector(v['n'], kind, p['end_a'], p['end_b'], kind == 'stairs', EXTRA[kind], False)

# --- εμπόδια από τις μάσκες ----------------------------------------------
obstacles = []
for lv, zid, _, _ in LEVELS:
    floor = decode(msk['floor'][str(lv)]); walk = decode(msk['walk'][str(lv)])
    for label, m in (('void', ~floor), ('solid', floor & ~walk)):
        for c0, r0, w, h in rects(m):
            obstacles.append({'id': 'o%d' % (len(obstacles) + 1), 'zone_id': zid, 'label': label,
                              'x': c0 * CELL, 'y': r0 * CELL, 'w': w * CELL, 'h': h * CELL})
print('zones', len(zones), 'exhibits', len(exhibits), 'facilities', len(facilities),
      'connectors', len(connectors), 'obstacles', len(obstacles))

# --- JSON assets ---------------------------------------------------------
def dump(name, key, rows):
    with open(os.path.join(root, 'assets', 'data', name), 'w', encoding='utf-8') as f:
        json.dump({key: rows}, f, ensure_ascii=False, separators=(',', ':'))
dump('zones.json', 'zones', zones)
dump('exhibits.json', 'exhibits', exhibits)
dump('facilities.json', 'facilities', facilities)
dump('connectors.json', 'connectors', connectors)
dump('obstacles.json', 'obstacles', obstacles)

# --- SQL -----------------------------------------------------------------
def q(s): return "'" + str(s).replace("'", "''") + "'"
def zsel(zid): return "(select id from public.zones where level = %d)" % next(l for l, z, _, _ in LEVELS if z == zid)
alltags = sorted({t for e in exhibits for t in e['tags']})
lines = ['-- Δεδομένα του Μουσείου Ακρόπολης, από το AcropolisMuseum_nav.blend (tools/build_museum_data.py).',
         '-- Τρέχει μετά το migrations/0003_museum.sql. ΠΡΟΣΟΧΗ: σβήνει τον υπάρχοντα κατάλογο',
         '-- (και, μέσω cascade, τα scans, favorites και πλάνα που αναφέρονται σε αυτόν).', '',
         'delete from public.exhibits;', 'delete from public.zones;', 'delete from public.tags;', '']
lines.append('insert into public.zones (name, level, elevation_m, width_m, depth_m, origin_x, origin_y) values')
lines.append(',\n'.join("  (%s, %d, %s, %s, %s, %s, %s)" % (q(z['name']), z['level'], z['elevation_m'], z['width_m'], z['depth_m'], OX, OY) for z in zones) + ';')
lines.append('\ninsert into public.tags (name) values')
lines.append(',\n'.join('  (%s)' % q(t) for t in alltags) + ';')
lines.append('\ninsert into public.exhibits (slug, zone_id, kind, title, title_en, creator, period, description, pos_x, pos_y, approach_x, approach_y, room, exhibit_type, visit_minutes) values')
lines.append(',\n'.join("  (%s, %s, 'exhibit', %s, %s, '', '', %s, %s, %s, %s, %s, %s, %s, %d)" % (
    q(e['id']), zsel(e['zone_id']), q(e['title']), q(e['title_en']), q(e['description']), e['pos_x'], e['pos_y'],
    e['approach_x'], e['approach_y'], q(e['room']), q(e['exhibit_type']), e['visit_minutes']) for e in exhibits) + ';')
lines.append('\ninsert into public.exhibit_tags (exhibit_id, tag_id)\nselect x.id, t.id from (values')
pairs = [(e['id'], t) for e in exhibits for t in e['tags']]
lines.append(',\n'.join('  (%s, %s)' % (q(s), q(t)) for s, t in pairs))
lines.append(') as v(slug, tag)\njoin public.exhibits x on x.slug = v.slug\njoin public.tags t on t.name = v.tag;')
lines.append('\ninsert into public.facilities (slug, zone_id, kind, name, name_en, pos_x, pos_y) values')
lines.append(',\n'.join("  (%s, %s, %s, %s, %s, %s, %s)" % (q(f['id']), zsel(f['zone_id']), q(f['kind']), q(f['name']), q(f['name_en']), f['pos_x'], f['pos_y']) for f in facilities) + ';')
lines.append('\ninsert into public.connectors (name, kind, from_zone_id, from_x, from_y, to_zone_id, to_x, to_y, extra_m, bidirectional, accessible) values')
lines.append(',\n'.join("  (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)" % (
    q(c['name']), q(c['kind']), zsel(c['from_zone_id']), c['from_x'], c['from_y'], zsel(c['to_zone_id']), c['to_x'], c['to_y'],
    c['extra_m'], str(c['bidirectional']).lower(), str(c['accessible']).lower()) for c in connectors) + ';')
open(os.path.join(root, 'supabase', 'seed_museum.sql'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')

lines = ['-- Εμπόδια (τοίχοι, έπιπλα, κενά) του μουσείου, από τις μάσκες βατότητας. Τρέχει μετά το seed_museum.sql.',
         '-- Ξαναδημιουργείται ολόκληρο κάθε φορά.', '', 'delete from public.obstacles;', '',
         'insert into public.obstacles (zone_id, label, x, y, w, h)', 'select z.id, v.label, v.x, v.y, v.w, v.h from (values']
lines.append(',\n'.join("  (%d, %s, %s, %s, %s, %s)" % (next(l for l, z, _, _ in LEVELS if z == o['zone_id']), q(o['label']), o['x'], o['y'], o['w'], o['h']) for o in obstacles))
lines.append(') as v(level, label, x, y, w, h)\njoin public.zones z on z.level = v.level;')
open(os.path.join(root, 'supabase', 'seed_museum_obstacles.sql'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
for n in ('zones', 'exhibits', 'facilities', 'connectors', 'obstacles'):
    print(n + '.json', os.path.getsize(os.path.join(root, 'assets', 'data', n + '.json')))
print('seed_museum.sql', os.path.getsize(os.path.join(root, 'supabase', 'seed_museum.sql')),
      'obstacles.sql', os.path.getsize(os.path.join(root, 'supabase', 'seed_museum_obstacles.sql')))
