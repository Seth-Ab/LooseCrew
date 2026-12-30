"""The Jerry-Rig v2 layout: the numbers, the checks, the plan drawings and the tables.

    python3 layout.py          check everything, then write layout.json, decks.svg, the
                               tables in ../../SHIP_V2.md, and the copy of layout.json
                               that the game builds the rooms from (../../../assets/ship/)
    python3 layout.py --check  only check, and say if a written file is out of date

Game coordinates in meters: x port is negative, z bow is negative, y is up. The main deck's
floor is y 0 and the crew deck's is y 3.5. An outline is the middle of the walls, which are
0.3 thick, so the clear room is 0.15 smaller on each side.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WALL = 0.3
FLOOR = {"main": 0.0, "crew": 3.5}
CEIL = {"main": 3.0, "crew": 7.0}
# The rooms that are two decks tall, and how high their ceilings are.
TALL = {"hold": 7.0, "engine": 7.8}

def box(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def both(half): return [(-x, z) for z, x in half] + [(x, z) for z, x in reversed(half)]

# name: (deck, title, outline, note)
ROOMS = {
    "suit": ("main", "Suit room", box(-3.65, 3.5, -20.9, -16.1), "The airlock too. Bays for six suits along the fore wall, and the round outer door in the port wall, shut for now."),
    "breakers_bow": ("main", "Breakers, bow", [(3.5, -18.3), (4.8, -18.3), (5.8, -16.1), (3.5, -16.1)], ""),
    "fore": ("main", "Fore passage", box(-5.65, 5.65, -16.1, -13.9), "Part of the loop."),
    "port": ("main", "Port passage", box(-5.65, -3.65, -13.9, 10.55), "Part of the loop."),
    "starboard": ("main", "Starboard passage", box(3.65, 5.65, -13.9, 10.55), "Part of the loop."),
    "aft": ("main", "Aft passage", box(-5.65, 5.65, 10.55, 12.75), "Part of the loop."),
    "workshop": ("main", "Workshop", box(-3.65, 3.65, -13.9, -6.85), "Bench in the middle, spares on the fore wall, rinse pump aft to port."),
    "hold": ("main", "Hold", box(-3.65, 3.65, -6.85, 10.55), "Two decks tall. Cargo in the fore half, the cargo lift's place in the aft half."),
    "parts": ("main", "Parts store", [(-5.65, -13.9), (-6.9, -13.9), (-8.1, -10.4), (-5.65, -10.4)], "Narrow at its fore end, where the hull closes in."),
    "tools": ("main", "Tool store", [(5.65, -13.9), (6.9, -13.9), (8.1, -10.4), (5.65, -10.4)], "Mirror of the parts store."),
    "shells_port": ("main", "Shell locker, port", [(-5.65, -10.4), (-8.1, -10.4), (-8.6, -8.25), (-5.65, -8.25)], "Opens into the gun room only."),
    "shells_starboard": ("main", "Shell locker, starboard", [(5.65, -10.4), (8.1, -10.4), (8.6, -8.25), (5.65, -8.25)], "Mirror."),
    "gun_port": ("main", "Port gun", box(-9.1, -5.65, -8.25, 0.05), "The gunner sits in the blister, see below."),
    "gun_starboard": ("main", "Starboard gun", box(5.65, 9.1, -8.25, 0.05), "Mirror."),
    "breakers_port": ("main", "Breakers, port", box(-9.1, -5.65, 0.05, 2.75), ""),
    "breakers_starboard": ("main", "Breakers, starboard", box(5.65, 9.1, 0.05, 2.75), ""),
    "air": ("main", "Air store", box(-9.1, -5.65, 2.75, 6.65), "Air tanks."),
    "filters": ("main", "Filter store", box(-9.1, -5.65, 6.65, 10.55), "Recycler cartridges."),
    "gas": ("main", "Gas hose store", box(5.65, 9.1, 2.75, 6.2), "Hoses and spare gas cells."),
    "stabilizer": ("main", "Gravity stabilizer", box(5.65, 9.1, 6.2, 10.55), "Spinning rings on a mount, clear of the way fore, aft and to port."),
    "engine": ("main", "Engine room", both([(12.75, 6.95), (20.2, 6.95), (24.35, 5.75)]), "Two decks tall. Gas column at z 17.6, four drive bays in the stern wall, catwalks round the column and along the sides. Its aft corners are cut off."),
    "bridge": ("crew", "Bridge", both([(-25.75, 2.45), (-23.6, 3.95), (-21.1, 4.75), (-20.0, 4.85), (-17.9, 5.75), (-16.1, 6.55)]), "Fore of z -21.1 are the pilots' pit and the glass nose over it, see below."),
    "mess": ("crew", "Mess and rec hall", both([(-16.1, 6.55), (-13.8, 7.8), (-11.6, 8.8), (-9.25, 9.5)]), "Table and galley to port, couches and arcade machines to starboard."),
    "landing": ("crew", "Landing", box(-5.65, 5.65, -9.25, -6.85), "Part of the loop."),
    "pantry": ("crew", "Pantry", box(-9.6, -5.65, -9.25, -6.85), "The food store. Opens into the mess, behind the galley."),
    "wash": ("crew", "Washroom", box(5.65, 9.6, -9.25, -6.85), ""),
    "gallery_port": ("crew", "Port gallery", box(-5.65, -3.65, -6.85, 10.55), "Part of the loop. Open to the hold, with a railing."),
    "gallery_starboard": ("crew", "Starboard gallery", box(3.65, 5.65, -6.85, 10.55), "Part of the loop. Open to the hold, with a railing."),
    "cabin_1": ("crew", "Cabin 1", box(-10.35, -5.65, -6.85, -0.32), "Over the port gun."),
    "cabin_2": ("crew", "Cabin 2", box(-10.35, -5.65, -0.32, 6.21), ""),
    "cabin_3": ("crew", "Cabin 3", box(-10.35, -5.65, 6.21, 12.75), ""),
    "cabin_4": ("crew", "Cabin 4", box(5.65, 10.35, -6.85, -0.32), "Over the starboard gun."),
    "cabin_5": ("crew", "Cabin 5", box(5.65, 10.35, -0.32, 6.21), ""),
    "cabin_6": ("crew", "Cabin 6", box(5.65, 10.35, 6.21, 12.75), ""),
    "crew_aft": ("crew", "Crew deck aft passage", box(-5.65, 5.65, 10.55, 12.75), "Part of the loop. Its fore edge is a railing over the hold."),
    "cables": ("main", "Cable store", box(-9.1, -5.65, 10.55, 12.75), "Was on the crew deck until the cabins grew after playtest 3."),
    "breakers_crew": ("main", "Breakers, crew deck", box(5.65, 9.1, 10.55, 12.75), "For the crew deck, but a deck below it since the cabins grew."),
    "observation": ("crew", "Observation deck", box(-6.95, 6.95, 12.75, 15.15), "A balcony over the engine room, with a railing at its aft edge."),
}
# from, to, x, z, clear width, clear height
DOORS = [
    ("suit", "fore", 0, -16.1, 1.5, 2.2), ("suit", "breakers_bow", 3.5, -17.1, 1.0, 2.2),
    ("fore", "workshop", 0, -13.9, 1.5, 2.2), ("fore", "port", -4.65, -13.9, 1.7, 3.0), ("fore", "starboard", 4.65, -13.9, 1.7, 3.0),
    ("aft", "port", -4.65, 10.55, 1.7, 3.0), ("aft", "starboard", 4.65, 10.55, 1.7, 3.0),
    ("workshop", "port", -3.65, -10.5, 1.6, 2.2), ("workshop", "starboard", 3.65, -10.5, 1.6, 2.2), ("workshop", "hold", 0, -6.85, 2.0, 2.2),
    ("hold", "port", -3.65, 1.8, 2.6, 2.5), ("hold", "starboard", 3.65, 1.8, 2.6, 2.5), ("hold", "aft", 0, 10.55, 2.6, 2.5),
    ("port", "parts", -5.65, -11.25, 1.1, 2.2), ("starboard", "tools", 5.65, -11.25, 1.1, 2.2),
    ("port", "gun_port", -5.65, -4.1, 1.6, 2.2), ("starboard", "gun_starboard", 5.65, -4.1, 1.6, 2.2),
    ("gun_port", "shells_port", -7.0, -8.25, 1.1, 2.2), ("gun_starboard", "shells_starboard", 7.0, -8.25, 1.1, 2.2),
    ("port", "breakers_port", -5.65, 1.4, 1.0, 2.2), ("starboard", "breakers_starboard", 5.65, 1.4, 1.0, 2.2),
    ("port", "air", -5.65, 4.7, 1.1, 2.2), ("port", "filters", -5.65, 8.6, 1.1, 2.2), ("starboard", "gas", 5.65, 4.9, 1.4, 2.2),
    ("starboard", "stabilizer", 5.65, 8.9, 1.4, 2.2),
    ("aft", "engine", -3.6, 12.75, 1.4, 2.2), ("aft", "engine", 0, 12.75, 1.8, 2.2), ("aft", "engine", 3.6, 12.75, 1.4, 2.2),
    ("bridge", "mess", 0, -16.1, 1.6, 2.2), ("mess", "landing", -2.7, -9.25, 1.5, 2.2), ("mess", "landing", 2.7, -9.25, 1.5, 2.2),
    ("mess", "pantry", -7.2, -9.25, 1.0, 2.2), ("landing", "wash", 5.65, -8.05, 1.0, 2.2),
    ("landing", "gallery_port", -4.65, -6.85, 1.7, 3.0), ("landing", "gallery_starboard", 4.65, -6.85, 1.7, 3.0),
    ("gallery_port", "cabin_1", -5.65, -1.665, 1.15, 2.2), ("gallery_port", "cabin_2", -5.65, 1.025, 1.15, 2.2), ("crew_aft", "cabin_3", -5.65, 11.4, 1.15, 2.2),
    ("gallery_starboard", "cabin_4", 5.65, -1.665, 1.15, 2.2), ("gallery_starboard", "cabin_5", 5.65, 1.025, 1.15, 2.2), ("crew_aft", "cabin_6", 5.65, 11.4, 1.15, 2.2),
    ("crew_aft", "gallery_port", -4.65, 10.55, 1.7, 3.0), ("crew_aft", "gallery_starboard", 4.65, 10.55, 1.7, 3.0),
    ("aft", "cables", -5.65, 11.65, 1.0, 2.2), ("aft", "breakers_crew", 5.65, 11.65, 1.0, 2.2),
    ("crew_aft", "observation", -3.8, 12.75, 1.4, 2.2), ("crew_aft", "observation", 3.8, 12.75, 1.4, 2.2),
]
# Every doorway with a frame has a door, and every door is opened by hand. Those into a cabin, a
# store or a closet are closed by hand too, and stay as they were left. All others, on the way
# through the ship and into the rooms everybody uses, close by themselves.
BY_HAND = {"breakers_bow", "parts", "tools", "shells_port", "shells_starboard", "breakers_port", "breakers_starboard", "air", "filters", "gas", "stabilizer",
    "pantry", "wash", "cabin_1", "cabin_2", "cabin_3", "cabin_4", "cabin_5", "cabin_6", "cables", "breakers_crew"}
CLOSES = {"never": "No door", "itself": "By itself", "hand": "By hand"}
def closes(door): return "never" if door[5] >= CEIL["main"] else "hand" if BY_HAND & {door[0], door[1]} else "itself"

# name: (from, to, ladder x, z, opening in the crew deck as x0, x1, z0, z1 or None for a gap in a railing)
LADDERS = {
    "fore": ("port", "landing", -5.45, -8.5, (-5.5, -4.3, -9.1, -7.9)),
    "hold": ("hold", "crew_aft", 3.1, 10.35, None),
    "stern": ("engine", "observation", -6.65, 13.6, (-6.8, -5.6, 13.0, 14.2)),
}
# How much deck there must be behind an opening, before the next edge. With less, people who
# hold the ladder a bit off its middle don't get off it: tried with the stern one (#208).
LADDER_OFF = 0.95
# Where the cargo lift goes (#233). Until then it's a place on the floor, flush with it.
LIFT = dict(room="hold", x0=-1.6, x1=1.6, z0=5.8, z1=9.0)
BLISTER = dict(rooms=("gun_port", "gun_starboard"), z=-3.8, y=1.55, opening=3.2, reaches_x=11.25)
# Along every open edge of the crew deck, but for the gap at the hold's ladder. The guards
# are the same railing beside the openings in the floor, on the side people walk past. The
# gap is wider than the ladder: its rails fill the middle, so people get onto it from beside it.
RAILING = dict(height=1.0, gap=dict(x0=1.8, x1=3.65, z=10.55),
    guards=[dict(room="landing", x=-4.3, z0=-9.1, z1=-7.9), dict(room="observation", x=-5.6, z0=12.9, z1=14.2)])
# Solid slopes in the corner between a wall and the ceiling, as (room, wall, from, to, how much of
# both they cut off, mitred at from, mitred at to). A mitred end meets the slope on the next wall,
# and the others are straight. They stop short of what's over a doorway in the next wall.
CUT = 1.02
SLOPES = [
    ("gallery_port", "port", -6.7, 10.55, CUT, 0, 0), ("gallery_starboard", "starboard", -6.7, 10.55, CUT, 0, 0),
    ("crew_aft", "port", 10.55, 12.6, CUT, 0, 1), ("crew_aft", "aft", -5.5, 5.5, CUT, 1, 1), ("crew_aft", "starboard", 10.55, 12.6, CUT, 0, 1),
    ("suit", "fore", -3.5, 3.35, 0.8, 0, 0), ("suit", "aft", -3.5, -1.05, 0.8, 0, 0), ("suit", "aft", 1.05, 2.8, 0.8, 0, 0),
    ("mess", "fore", -6.47, 6.47, 0.9, 0.58, 0.58), ("mess", "aft", -9.31, 9.31, 0.9, 1.32, 1.32),  # As much as its sides lean in.
    # The gun rooms and their shell lockers are eight-sided. The outer wall's slope stops at the blister.
    ("gun_port", "fore", -8.95, -5.8, 0.55, 1, 1), ("gun_port", "aft", -8.95, -5.8, 0.55, 1, 1), ("gun_port", "starboard", -8.1, -0.1, 0.55, 1, 1),
    ("gun_port", "port", -8.1, -5.75, 0.55, 1, 0), ("gun_port", "port", -1.85, -0.1, 0.55, 0, 1),
    ("gun_starboard", "fore", 5.8, 8.95, 0.55, 1, 1), ("gun_starboard", "aft", 5.8, 8.95, 0.55, 1, 1), ("gun_starboard", "port", -8.1, -0.1, 0.55, 1, 1),
    ("gun_starboard", "starboard", -8.1, -5.75, 0.55, 1, 0), ("gun_starboard", "starboard", -1.85, -0.1, 0.55, 0, 1),
    ("shells_port", "fore", -7.9, -5.8, 0.55, 0, 1), ("shells_port", "aft", -8.35, -5.8, 0.55, 0, 1), ("shells_port", "starboard", -10.25, -8.4, 0.55, 1, 1),
    ("shells_starboard", "fore", 5.8, 7.9, 0.55, 1, 0), ("shells_starboard", "aft", 5.8, 8.35, 0.55, 1, 0), ("shells_starboard", "port", -10.25, -8.4, 0.55, 1, 1),
    ("stabilizer", "fore", 5.8, 8.95, 0.55, 1, 1), ("stabilizer", "aft", 5.8, 8.95, 0.55, 1, 1), ("stabilizer", "port", 6.35, 10.4, 0.55, 1, 1), ("stabilizer", "starboard", 6.35, 10.4, 0.55, 1, 1),
]
TERMINALS = {
    "suit": (-1.7, -16.45), "fore": (-3.6, -15.75), "port": (-5.35, -6.6), "starboard": (5.35, 7.6), "aft": (1.9, 12.4),
    "engine": (-1.9, 13.1), "engine ": (-5.86, 19.45), "bridge": (3.0, -16.45), "landing": (0, -8.9), "crew_aft": (0, 12.4),
}
STARTS = [(x, z) for z in (-13.9, -12.7, -11.5) for x in (-0.7, 0.7)]

# The hull the crew chose, by stations: z, half beam, bottom, top, roundness of the section.
# Its shape is settled. How big it is, and how far aft it sits, changed after playtest 1.
HULL_SHAPE = [(-24.3, .35, 2.5, 3.3, 2.0), (-24.0, 1.25, 1.75, 4.0, 2.1), (-23.2, 2.35, .95, 4.85, 2.3), (-21.6, 3.45, .15, 5.9, 2.6),
        (-19.2, 4.5, -.5, 6.85, 2.9), (-16, 5.7, -.85, 7.35, 3.2), (-12, 7.6, -1.0, 7.55, 3.5), (-8, 9.05, -1.05, 7.65, 3.8),
        (-4, 9.55, -1.1, 7.7, 4.0), (8, 9.55, -1.1, 7.7, 4.0), (13, 9.0, -1.0, 7.6, 3.8), (18, 7.9, -.7, 7.35, 3.4), (22.2, 6.6, -.2, 6.95, 3.1)]
HULL_SCALE, HULL_AFT = 1.15, 0.55
HULL = [(*(round(v, 3) for v in (z * HULL_SCALE + HULL_AFT, w * HULL_SCALE, lo * HULL_SCALE, hi * HULL_SCALE)), n) for z, w, lo, hi, n in HULL_SHAPE]
# Where walls lean in so that they fit the hull: on the crew deck above y 6.1, and in the
# engine room below y 1.4, by as much as the height past that. Some rooms lean in from lower.
LEAN_ABOVE, LEAN_BELOW = 6.1, 1.4
LEAN_FROM = {"bridge": 5.5, "engine": 5.2, "observation": 5.2}
def leans_from(room): return LEAN_FROM.get(room, LEAN_ABOVE)
# The bridge's nose: fore of its z the floor is a pit, with panels up to the sill and glass over
# it. The rings are the inside of half the nose at three places, from the sill up, as (x, y). The
# glass goes flat from ring to ring, over the top between the last points, and closes the fore one.
NOSE = dict(room="bridge", z=-21.1, pit=2.9, sill=3.75, steps=dict(x0=-0.7, x1=0.7, z=-21.95),
    rings=[dict(z=-21.1, points=[(4.6, 3.75), (4.6, 5.5), (3.1, 7.0)]), dict(z=-23.6, points=[(3.8, 3.75), (3.75, 5.3), (2.4, 6.45)]),
        dict(z=-25.6, points=[(2.3, 3.75), (2.15, 4.75), (1.2, 5.45)])])
# The engine room's catwalks, level with the crew deck: an eight-sided ring round the gas column, which
# the observation deck runs into, a platform along each side wall, and an arm from the ring to each.
# What's walked on is in convex pieces, and the railings are lines, both as (x, z).
def catwalks():
    mid, inner, outer, edge = 17.6, 1.85, 3.15, 15.25
    def ring(r):
        k = r * 0.41421356; return [(k, -r), (r, -k), (r, k), (k, r)]
    i, o = [(x, z + mid) for x, z in ring(inner)], [(x, z + mid) for x, z in ring(outer)]
    cut = o[0][0] + edge - o[0][1]  # Where the deck's edge cuts the slanted piece.
    side = [[(0, edge), (cut, edge), (i[0][0], i[0][1]), (0, i[0][1])], [(cut, edge), o[1], i[1], i[0]], [i[1], o[1], o[2], i[2]], [i[2], o[2], o[3], i[3]], [(0, i[3][1]), i[3], o[3], (0, o[3][1])],
        [(o[1][0], 17.0), (5.1, 17.0), (5.1, 18.2), (o[1][0], 18.2)], [(5.1, edge), (6.95, edge), (6.95, 20.2), (6.545, 21.6), (5.1, 21.6)]]
    rails = [[(cut - .1, edge - .1), (5.1, edge - .1)], [(cut - .1, edge - .1), o[1]], [o[1], (o[1][0], 17.0)], [(o[1][0], 17.0), (5.1, 17.0)], [(5.1, edge - .1), (5.1, 17.0)],
        [(o[1][0], 18.2), (5.1, 18.2)], [(o[1][0], 18.2), o[2]], [o[2], o[3]], [(5.1, 18.2), (5.1, 21.6)], [(5.1, 21.6), (6.33, 21.6)]]
    r3 = lambda ps, s: [(round(s * x, 3), round(z, 3)) for x, z in ps]
    return dict(room="observation", thick=0.2, floors=[r3(p, s) for p in side for s in (-1, 1)],
        railings=[r3(p, s) for p in rails for s in (-1, 1)] + [r3([(-o[3][0], o[3][1]), o[3]], 1)])

def hull_half(z, y):
    z = max(HULL[0][0], min(HULL[-1][0], z))
    a, b = next((HULL[i], HULL[i + 1]) for i in range(len(HULL) - 1) if z <= HULL[i + 1][0])
    t = (z - a[0]) / (b[0] - a[0]); w, lo, hi, n = (p + (q - p) * t for p, q in zip(a[1:], b[1:]))
    v = abs((y - (lo + hi) / 2) / ((hi - lo) / 2))
    return 0.0 if v >= 1 else w * (1 - v ** n) ** (1 / n)

def across(door):
    """Whether a doorway is in a wall that runs across the ship."""
    o = ROOMS[door[0]][2]
    return any(az == bz == door[3] and min(ax, bx) < door[2] < max(ax, bx) for (ax, az), (bx, bz) in zip(o, o[1:] + o[:1]))

def inside(p, poly):
    x, z = p; hit = False
    for (ax, az), (bx, bz) in zip(poly, poly[1:] + poly[:1]):
        if (az > z) != (bz > z) and x < (bx - ax) * (z - az) / (bz - az) + ax: hit = not hit
    return hit

def side(outline, z):
    """The widest |x| of an outline at z."""
    best = 0.0
    for (ax, az), (bx, bz) in zip(outline, outline[1:] + outline[:1]):
        if min(az, bz) - 1e-6 <= z <= max(az, bz) + 1e-6:
            best = max(best, abs(ax), abs(bx)) if abs(az - bz) < 1e-6 else max(best, abs(ax + (bx - ax) * (z - az) / (bz - az)))
    return best

def reach(start, deck, without=()):
    seen, todo = {start}, [start]
    while todo:
        r = todo.pop()
        for a, b, *_ in DOORS:
            for p, q in ((a, b), (b, a)):
                if p == r and q not in seen and q not in without and ROOMS[q][0] == deck: seen.add(q); todo.append(q)
    return seen

def check():
    bad = []; BEAM = int(max(h[1] for h in HULL) * 10)
    names = list(ROOMS)
    for deck in FLOOR:  # rooms of one deck never overlap
        here = [n for n in names if ROOMS[n][0] == deck]
        for i in range(int(HULL[0][0] * 10), int(HULL[-1][0] * 10)):
            for j in range(-BEAM, BEAM):
                p = (j / 10 + .013, i / 10 + .017); hits = [n for n in here if inside(p, ROOMS[n][2])]
                if len(hits) > 1: bad.append(f"{' and '.join(hits)} overlap at {p}")
    for a, b, x, z, w, h in DOORS:  # a doorway lies in the wall its two rooms share
        oa, ob = ROOMS[a][2], ROOMS[b][2]; ok = False
        for dx, dz in ((1, 0), (0, 1)):
            e = w / 2 - .01
            pts = [(x + dz * k, z + dx * k) for k in (-e, 0, e)]; o = WALL / 2 + .1
            for s in (-1, 1):
                if all(inside((px - s * dx * o, pz - s * dz * o), oa) and inside((px + s * dx * o, pz + s * dz * o), ob) for px, pz in pts): ok = True
        if not ok: bad.append(f"the doorway {a} to {b} at {x}, {z} isn't in a wall they share")
    for i, d in enumerate(DOORS):  # and none runs into another in the same wall
        for e in DOORS[i + 1:]:
            if ROOMS[d[0]][0] == ROOMS[e[0]][0] and ((not across(d) and not across(e) and d[2] == e[2] and abs(d[3] - e[3]) < (d[4] + e[4]) / 2 + .3) or (across(d) and across(e) and d[3] == e[3] and abs(d[2] - e[2]) < (d[4] + e[4]) / 2 + .3)):
                if {d[0], d[1]} & {e[0], e[1]}: bad.append(f"the doorways {d[:2]} and {e[:2]} touch")
    leaves = []  # each half of a door slides into a wall of one of its rooms, and none into another
    for d in DOORS:
        if closes(d) == "never": continue
        k = 0 if across(d) else 1; line, mid = d[3 - k], d[2 + k]
        for lo, hi in ((mid - d[4], mid - d[4] / 2), (mid + d[4] / 2, mid + d[4])):
            walls = [sorted((a[k], b[k])) for r in d[:2] for a, b in zip(ROOMS[r][2], ROOMS[r][2][1:] + ROOMS[r][2][:1]) if a[1 - k] == b[1 - k] == line]
            if not any(a - WALL / 2 - 1e-6 <= lo and hi <= b + WALL / 2 + 1e-6 for a, b in walls): bad.append(f"the door {d[0]} to {d[1]} doesn't fit into the wall beside it")
            for other in leaves:
                if other[:3] == (ROOMS[d[0]][0], k, line) and lo < other[4] - 1e-6 and hi > other[3] + 1e-6: bad.append(f"the door {d[0]} to {d[1]} slides into the one {other[5]}")
            leaves.append((ROOMS[d[0]][0], k, line, lo, hi, f"{d[0]} to {d[1]}"))
    for deck, start, loop in (("main", "fore", ("port", "starboard")), ("crew", "landing", ("gallery_port", "gallery_starboard"))):
        want = {n for n in names if ROOMS[n][0] == deck}
        if reach(start, deck) != want: bad.append(f"not reached on the {deck} deck: {want - reach(start, deck)}")
        for gone in loop:  # with one side shut, the other end is still reached by the other side
            end = {"main": "engine", "crew": "observation"}[deck]
            if end not in reach(start, deck, (gone, "hold", "workshop")): bad.append(f"the {deck} deck's loop isn't closed without {gone}")
    for n, (lo, hi, x, z, hole) in LADDERS.items():
        for r in (lo, hi):
            p = (x, z) if hole or r == lo else (x, z + .6)
            if not inside(p, ROOMS[r][2]): bad.append(f"the ladder {n} isn't in {r}")
        if hole:
            off = max(p[1] for p in ROOMS[hi][2]) - hole[3]
            if off < LADDER_OFF - 1e-6: bad.append(f"only {off:.2f} m of deck to climb off the ladder {n} onto")
            for a, b, dx, dz, w, h in DOORS:  # no doorway opens onto a hole in the floor
                if ROOMS[a][0] == "crew" and hole[0] - .5 < dx < hole[1] + .5 and hole[2] - .5 < dz < hole[3] + .5: bad.append(f"the doorway {a} to {b} opens onto the ladder {n}")
    for a, b, x, z, w, h in DOORS:
        if LIFT["x0"] - 1 < x < LIFT["x1"] + 1 and LIFT["z0"] - 1 < z < LIFT["z1"] + 1 and LIFT["room"] in (a, b): bad.append(f"the doorway {a} to {b} is within 1 m of the lift")
    for n, (deck, title, o, _) in ROOMS.items():  # nothing reaches out of the hull
        z0, z1 = min(p[1] for p in o), max(p[1] for p in o); top = TALL.get(n, CEIL[deck])
        for i in range(21):
            z = z0 + (z1 - z0) * i / 20; w = side(o, z) + WALL / 2
            for y in [FLOOR[deck] + (top - FLOOR[deck]) * k / 20 for k in range(21)]:
                inset = 0.0
                if y > leans_from(n): inset = y - leans_from(n)
                if n == "engine" and y < LEAN_BELOW: inset = LEAN_BELOW - y
                if n == NOSE["room"] and z < NOSE["z"] and y > NOSE["sill"]: continue  # Measured below.
                if w - inset > hull_half(z, y) + .005: bad.append(f"{n} reaches {w - inset - hull_half(z, y):.2f} out of the hull at z {z:.1f}, y {y:.1f}"); break
            else: continue
            break
    for ring in NOSE["rings"]:  # nor does the glass, which is 0.12 thick
        for x, y in ring["points"]:
            if x + .12 > hull_half(ring["z"], y + .1): bad.append(f"the nose reaches out of the hull at z {ring['z']}, y {y}")
    suit = min(z for _, z in ROOMS["suit"][2]) - WALL / 2
    if NOSE["z"] > suit: bad.append("the pilots' pit is over the suit room")
    for r, wall, a, b, cut, *_ in SLOPES:  # a slope leaves every frame in its wall whole
        o = ROOMS[r][2]; k = 0 if wall in ("fore", "aft") else 1; low = CEIL[ROOMS[r][0]] - cut
        line = (min if wall in ("port", "fore") else max)(p[1 - k] for p in o)
        for d in DOORS:
            if r in d[:2] and d[5] < CEIL["main"] and d[3 - k] == line and a < d[2 + k] + d[4] / 2 + .23 and b > d[2 + k] - d[4] / 2 - .23 and low < FLOOR[ROOMS[r][0]] + d[5] + .23: bad.append(f"the slope over {wall} in {r} cuts into the doorway {d[:2]}")
    if not all(inside((x, z), ROOMS[LIFT["room"]][2]) for x in (LIFT["x0"], LIFT["x1"]) for z in (LIFT["z0"], LIFT["z1"])): bad.append("the lift isn't in its room")
    for k, (x, z) in {**{f"terminal {k}": v for k, v in TERMINALS.items()}, **{f"start {i + 1}": s for i, s in enumerate(STARTS)}}.items():
        deck = "crew" if k.startswith("start") or k.split(" ", 1)[1] in ("bridge", "landing", "crew_aft") else "main"
        if not any(ROOMS[n][0] == deck and inside((x, z), ROOMS[n][2]) for n in names): bad.append(f"{k} isn't in a room")
        for a, b, dx, dz, w, h in DOORS:
            if k.startswith("terminal") and ROOMS[a][0] == deck and abs(dx - x) < (w / 2 + .3 if across((a, b, dx, dz)) else .6) and abs(dz - z) < (.6 if across((a, b, dx, dz)) else w / 2 + .3): bad.append(f"{k} stands in the doorway {a} to {b}")
    return bad

def num(v): return f"{v:g}"
def tables():
    out = []
    for deck, title in (("main", "Main deck"), ("crew", "Crew deck")):
        out += [f"### {title}", "", "| Room | Outline (x, z) | Clear size | Notes |", "| --- | --- | --- | --- |"]
        for n, (d, t, o, note) in ROOMS.items():
            if d != deck: continue
            xs, zs = [p[0] for p in o], [p[1] for p in o]; rect = len(o) == 4 and len(set(xs)) == 2 and len(set(zs)) == 2
            shape = f"x {num(min(xs))} to {num(max(xs))}, z {num(min(zs))} to {num(max(zs))}" if rect else " · ".join(f"({num(x)}, {num(z)})" for x, z in o)
            size = f"{max(xs) - min(xs) - WALL:.2f} × {max(zs) - min(zs) - WALL:.2f}" + ("" if rect else " at most")
            out.append(f"| {t} (`{n}`) | {shape} | {size} | {note} |")
        out.append("")
    out += ["### Doorways", "", "The middle of the opening on the wall's line, and its clear size. The 3 m high ones are where passages meet, with no frame and no door. [What the doors do](#doors).", "", "| Between | x | z | Width | Height | Door closes |", "| --- | --- | --- | --- | --- | --- |"]
    out += [f"| {ROOMS[a][1]} and {ROOMS[b][1].lower() if not ROOMS[b][1].startswith('Cabin ') else ROOMS[b][1]} | {num(x)} | {num(z)} | {num(w)} | {num(h)} | {CLOSES[closes((a, b, x, z, w, h))]} |" for a, b, x, z, w, h in DOORS]
    out += ["", "### Ladders", "", "| Ladder | From | To | x, z | Opening in the crew deck |", "| --- | --- | --- | --- | --- |"]
    out += [f"| {n.capitalize()} | {ROOMS[a][1]} | {ROOMS[b][1]} | {num(x)}, {num(z)} | " + (f"x {num(h[0])} to {num(h[1])}, z {num(h[2])} to {num(h[3])}" if h else "None: it ends at a gap in the railing") + " |" for n, (a, b, x, z, h) in LADDERS.items()]
    out += ["", "### The bridge's nose", "", f"The pit's floor is at y {num(NOSE['pit'])}, from z {num(NOSE['z'])} to the fore end, with steps down in the middle to z {num(NOSE['steps']['z'])}. Half of the glass, from the inside, as (x, y):", "", "| z | From the sill up |", "| --- | --- |"]
    out += [f"| {num(r['z'])} | " + " · ".join(f"({num(x)}, {num(y)})" for x, y in r["points"]) + " |" for r in NOSE["rings"]]
    out += ["", "### Terminals and start points", "", "| Terminal | x, z |", "| --- | --- |"] + [f"| {ROOMS[k.strip()][1]} | {num(x)}, {num(z)} |" for k, (x, z) in TERMINALS.items()]
    out += ["", "Start points, in the mess: " + ", ".join(f"({num(x)}, {num(z)})" for x, z in STARTS) + ", all at y 3.5."]
    return "\n".join(out)

def svg():
    k = 24; Z0 = HULL[0][0] - .3; X0 = max(h[1] for h in HULL) + 1.85; W, H = (HULL[-1][0] + .2 - Z0) * k, (2 * X0 - .3) * k; o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:g} {2 * H:g}" font-family="Arial, sans-serif" font-size="11"><rect width="100%" height="100%" fill="#f4efe2"/>']
    for d, (deck, title, y) in enumerate((("crew", "Crew deck, floor y 3.5", 5.0), ("main", "Main deck, floor y 0", 1.5))):
        P = lambda x, z: f"{(z - Z0) * k:.1f},{d * H + (X0 - x) * k:.1f}"
        zs = [HULL[0][0] + i * (HULL[-1][0] - HULL[0][0]) / 200 for i in range(201)]; pts = [(-hull_half(z, y), z) for z in zs] + [(hull_half(z, y), z) for z in reversed(zs)]
        o.append(f'<text x="10" y="{d * H + 20:g}" font-size="16" font-weight="bold">{title}</text><polygon points="{" ".join(P(*p) for p in pts)}" fill="#ddd3bb" stroke="#8d8471"/>')
        for n, (dk, t, ol, _) in ROOMS.items():
            if dk == deck: o.append(f'<polygon points="{" ".join(P(*p) for p in ol)}" fill="{"#fff" if "loop" not in ROOMS[n][3] else "#e8eef0"}" stroke="#3b3e40" stroke-width="{WALL * k:g}" stroke-linejoin="miter"/>')
        if deck == "crew": o.append(f'<polygon points="{" ".join(P(*p) for p in ROOMS["hold"][2])}" fill="#c9c0a9" stroke="#e6b422" stroke-width="{WALL * k + 1:g}"/><text x="{(1.85 - Z0) * k:g}" y="{(X0 + .1) * k:g}" text-anchor="middle">open to the hold</text>')
        for a, b, x, z, w, h in DOORS:
            if ROOMS[a][0] != deck: continue
            p = [(x - w / 2, z), (x + w / 2, z)] if across((a, b, x, z)) else [(x, z - w / 2), (x, z + w / 2)]
            o.append(f'<polyline points="{P(*p[0])} {P(*p[1])}" stroke="{"#e07a1f" if h < 3 else "#e8eef0"}" stroke-width="{WALL * k + 1:g}"/>')
        if deck == "crew":
            for p in catwalks()["floors"]: o.append(f'<polygon points="{" ".join(P(*c) for c in p)}" fill="#c9b98f" stroke="#8d8471"/>')
            for a, b in catwalks()["railings"]: o.append(f'<polyline points="{P(*a)} {P(*b)}" stroke="#e6b422" stroke-width="3"/>')
            o.append(f'<polygon points="{" ".join(P(*p) for p in [(-4.6, -21.1), (4.6, -21.1), (3.8, -23.6), (2.3, -25.6), (-2.3, -25.6), (-3.8, -23.6)])}" fill="#bcd3da"/>')
        for n, (a, b, x, z, hole) in LADDERS.items():
            q = hole or (x - .5, x + .5, z - .3, z + .2); o.append(f'<polygon points="{" ".join(P(*p) for p in box(*q))}" fill="#ffd75e" stroke="#7a5a00"/>')
        if deck == "main": o.append(f'<polygon points="{" ".join(P(*p) for p in box(LIFT["x0"], LIFT["x1"], LIFT["z0"], LIFT["z1"]))}" fill="#cfc4ff" stroke="#d79a12" stroke-width="3"/>')
        else: o += [f'<circle cx="{P(x, z).split(",")[0]}" cy="{P(x, z).split(",")[1]}" r="5" fill="#2f8f6a"/>' for x, z in STARTS]
        for n, (x, z) in TERMINALS.items():
            if ("crew" if n in ("bridge", "landing", "crew_aft") else "main") == deck: cx, cy = map(float, P(x, z).split(",")); o.append(f'<rect x="{cx - 5:g}" y="{cy - 5:g}" width="10" height="10" fill="#3f7fb8"/>')
        for n, (dk, t, ol, _) in ROOMS.items():
            if dk != deck: continue
            cx = sum(p[1] for p in ol) / len(ol); cy = sum(p[0] for p in ol) / len(ol); words = t.replace(", ", " ").split(); wide = (max(p[1] for p in ol) - min(p[1] for p in ol)) * k
            lines = [t] if len(t) * 6 < wide else words; X, Y = map(float, P(cy, cx).split(","))
            if n == "hold": X -= 90
            if n == "engine": X += 40
            o += [f'<text x="{X:.0f}" y="{Y + 4 + (i - (len(lines) - 1) / 2) * 12:.0f}" text-anchor="middle">{l}</text>' for i, l in enumerate(lines)]
    return "\n".join(o) + "\n</svg>\n"

def main():
    bad = check()
    for b in bad: print("WRONG:", b)
    data = dict(lean=dict(crew_deck_above=LEAN_ABOVE, above=LEAN_FROM, engine_room_below=LEAN_BELOW), units="meters, x port negative, z bow negative, y up; outlines run along the middle of 0.3 m walls", floors=FLOOR, ceilings=CEIL, tall=TALL,
        rooms={n: dict(deck=d, title=t, outline=o) for n, (d, t, o, _) in ROOMS.items()}, doors=[dict(zip(("from", "to", "x", "z", "width", "height", "closes"), (*d, closes(d)))) for d in DOORS],
        ladders={n: dict(zip(("from", "to", "x", "z", "opening"), l)) for n, l in LADDERS.items()}, lift=LIFT, blister=BLISTER, railing=RAILING,
        slopes=[dict(zip(("room", "wall", "from", "to", "cut", "mitre_from", "mitre_to"), s)) for s in SLOPES],
        nose=NOSE, catwalks=catwalks(),
        terminals=[dict(room=k.strip(), x=x, z=z) for k, (x, z) in TERMINALS.items()], starts=STARTS, hull=HULL)
    doc = os.path.join(HERE, "..", "..", "SHIP_V2.md"); text = open(doc, encoding="utf-8").read(); a, b = "<!-- layout:start -->", "<!-- layout:end -->"
    layout = json.dumps(data, indent=1) + "\n"
    files = {os.path.join(HERE, "layout.json"): layout, os.path.join(HERE, "..", "..", "..", "assets", "ship", "jerry_rig_v2.json"): layout, os.path.join(HERE, "decks.svg"): svg(), doc: text[:text.index(a) + len(a)] + "\n\n" + tables() + "\n\n" + text[text.index(b):]}
    for p, t in files.items():
        old = open(p, encoding="utf-8").read() if os.path.exists(p) else None
        if old == t: continue
        if "--check" in sys.argv: bad.append(p); print("OUT OF DATE:", os.path.relpath(p, HERE))
        else: open(p, "w", encoding="utf-8", newline="\n").write(t); print("wrote", os.path.relpath(p, HERE))
    print(f"{len(ROOMS)} rooms, {len(DOORS)} doorways, {len(LADDERS)} ladders:", "FAILED" if bad else "all fit")
    sys.exit(bool(bad))

if __name__ == "__main__": main()
