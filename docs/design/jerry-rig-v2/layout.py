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
CEIL = {"main": 3.0, "crew": 6.5}

def box(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def both(half): return [(-x, z) for z, x in half] + [(x, z) for z, x in reversed(half)]

# name: (deck, title, outline, note)
ROOMS = {
    "suit": ("main", "Suit room", [(-2.0, -19.5), (-2.0, -14.25), (3.05, -14.25), (3.05, -18.6), (2.4, -19.5)], "Hooks for six along the starboard wall."),
    "airlock": ("main", "Airlock", [(-2.0, -17.2), (-3.8, -17.2), (-4.5, -14.8), (-2.0, -14.8)], "The round outer door is in the hull at z -16. Shut for now."),
    "breakers_bow": ("main", "Breakers, bow", [(3.05, -16.3), (4.2, -16.3), (5.1, -14.25), (3.05, -14.25)], ""),
    "fore": ("main", "Fore passage", box(-5.15, 5.15, -14.25, -12.05), "Part of the loop."),
    "port": ("main", "Port passage", box(-5.15, -3.15, -12.05, 9.05), "Part of the loop."),
    "starboard": ("main", "Starboard passage", box(3.15, 5.15, -12.05, 9.05), "Part of the loop."),
    "aft": ("main", "Aft passage", box(-5.15, 5.15, 9.05, 11.25), "Part of the loop."),
    "workshop": ("main", "Workshop", box(-3.15, 3.15, -12.05, -5.35), "Bench in the middle, spares on the fore wall, rinse pump aft to port."),
    "hold": ("main", "Hold", box(-3.15, 3.15, -5.35, 9.05), "Two decks tall. Cargo in the fore half, the pit in the aft half."),
    "parts": ("main", "Parts store", [(-5.15, -12.05), (-6.3, -12.05), (-7.4, -8.75), (-5.15, -8.75)], "Narrow at its fore end, where the hull closes in."),
    "tools": ("main", "Tool store", [(5.15, -12.05), (6.3, -12.05), (7.4, -8.75), (5.15, -8.75)], "Mirror of the parts store."),
    "shells_port": ("main", "Shell locker, port", [(-5.15, -8.75), (-7.4, -8.75), (-7.8, -6.75), (-5.15, -6.75)], "Opens into the gun room only."),
    "shells_starboard": ("main", "Shell locker, starboard", [(5.15, -8.75), (7.4, -8.75), (7.8, -6.75), (5.15, -6.75)], "Mirror."),
    "gun_port": ("main", "Port gun", box(-8.1, -5.15, -6.75, 0.25), "The gunner sits in the blister, see below."),
    "gun_starboard": ("main", "Starboard gun", box(5.15, 8.1, -6.75, 0.25), "Mirror."),
    "breakers_port": ("main", "Breakers, port", box(-8.1, -5.15, 0.25, 2.65), ""),
    "breakers_starboard": ("main", "Breakers, starboard", box(5.15, 8.1, 0.25, 2.65), ""),
    "air": ("main", "Air store", box(-8.1, -5.15, 2.65, 5.85), "Air tanks."),
    "filters": ("main", "Filter store", box(-8.1, -5.15, 5.85, 9.05), "Recycler cartridges."),
    "gas": ("main", "Gas hose store", box(5.15, 8.1, 2.65, 9.05), "Hoses and spare gas cells."),
    "engine": ("main", "Engine room", box(-6.25, 6.25, 11.25, 20.35), "Two decks tall. Gas column at z 15.2, four drive bays in the stern wall."),
    "bridge": ("crew", "Bridge", both([(-21.6, 2.35), (-20, 3.25), (-18, 4.3), (-16, 5.15), (-14.25, 5.95)]), "Glass nose. The ceiling slopes from y 6.5 at z -17.6 to y 5.1 at the fore end, over the desk."),
    "mess": ("crew", "Mess and rec hall", both([(-14.25, 5.95), (-12, 7.1), (-10, 7.85), (-7.75, 8.4)]), "Table and galley to port, couches and arcade machines to starboard."),
    "landing": ("crew", "Landing", box(-5.15, 5.15, -7.75, -5.35), "Part of the loop."),
    "pantry": ("crew", "Pantry", box(-8.5, -5.15, -7.75, -5.35), "The food store. Opens into the mess, behind the galley."),
    "wash": ("crew", "Washroom", box(5.15, 8.5, -7.75, -5.35), ""),
    "gallery_port": ("crew", "Port gallery", box(-5.15, -3.15, -5.35, 9.05), "Part of the loop. Open to the hold, with a railing."),
    "gallery_starboard": ("crew", "Starboard gallery", box(3.15, 5.15, -5.35, 9.05), "Part of the loop. Open to the hold, with a railing."),
    "cabin_1": ("crew", "Cabin 1", box(-8.95, -5.15, -5.35, -0.55), "Over the port gun."),
    "cabin_2": ("crew", "Cabin 2", box(-8.95, -5.15, -0.55, 4.25), ""),
    "cabin_3": ("crew", "Cabin 3", box(-8.95, -5.15, 4.25, 9.05), ""),
    "cabin_4": ("crew", "Cabin 4", box(5.15, 8.95, -5.35, -0.55), "Over the starboard gun."),
    "cabin_5": ("crew", "Cabin 5", box(5.15, 8.95, -0.55, 4.25), ""),
    "cabin_6": ("crew", "Cabin 6", box(5.15, 8.95, 4.25, 9.05), ""),
    "crew_aft": ("crew", "Crew deck aft passage", box(-5.15, 5.15, 9.05, 11.25), "Part of the loop. Its fore edge is a railing over the hold."),
    "cables": ("crew", "Cable store", box(-8.5, -5.15, 9.05, 11.25), ""),
    "breakers_crew": ("crew", "Breakers, crew deck", box(5.15, 8.5, 9.05, 11.25), "Today's electrical room, moved."),
    "observation": ("crew", "Observation deck", box(-6.25, 6.25, 11.25, 13.9), "A balcony over the engine room, with a railing at its aft edge."),
}
# from, to, x, z, clear width, clear height
DOORS = [
    ("suit", "fore", 0, -14.25, 1.5, 2.2), ("suit", "airlock", -2.0, -16, 1.6, 2.2), ("suit", "breakers_bow", 3.05, -15.2, 1.0, 2.2),
    ("fore", "workshop", 0, -12.05, 1.5, 2.2), ("fore", "port", -4.15, -12.05, 1.7, 3.0), ("fore", "starboard", 4.15, -12.05, 1.7, 3.0),
    ("aft", "port", -4.15, 9.05, 1.7, 3.0), ("aft", "starboard", 4.15, 9.05, 1.7, 3.0),
    ("workshop", "port", -3.15, -8.9, 1.6, 2.2), ("workshop", "starboard", 3.15, -8.9, 1.6, 2.2), ("workshop", "hold", 0, -5.35, 2.0, 2.2),
    ("hold", "port", -3.15, 1.6, 2.6, 2.5), ("hold", "starboard", 3.15, 1.6, 2.6, 2.5), ("hold", "aft", 0, 9.05, 2.6, 2.5),
    ("port", "parts", -5.15, -9.6, 1.1, 2.2), ("starboard", "tools", 5.15, -9.6, 1.1, 2.2),
    ("port", "gun_port", -5.15, -3.3, 1.6, 2.2), ("starboard", "gun_starboard", 5.15, -3.3, 1.6, 2.2),
    ("gun_port", "shells_port", -6.35, -6.75, 1.1, 2.2), ("gun_starboard", "shells_starboard", 6.35, -6.75, 1.1, 2.2),
    ("port", "breakers_port", -5.15, 1.45, 1.0, 2.2), ("starboard", "breakers_starboard", 5.15, 1.45, 1.0, 2.2),
    ("port", "air", -5.15, 4.25, 1.1, 2.2), ("port", "filters", -5.15, 7.45, 1.1, 2.2), ("starboard", "gas", 5.15, 4.6, 1.4, 2.2),
    ("aft", "engine", -3.2, 11.25, 1.4, 2.2), ("aft", "engine", 0, 11.25, 1.8, 2.2), ("aft", "engine", 3.2, 11.25, 1.4, 2.2),
    ("bridge", "mess", 0, -14.25, 1.6, 2.2), ("mess", "landing", -2.4, -7.75, 1.5, 2.2), ("mess", "landing", 2.4, -7.75, 1.5, 2.2),
    ("mess", "pantry", -6.4, -7.75, 1.0, 2.2), ("landing", "wash", 5.15, -6.55, 1.0, 2.2),
    ("landing", "gallery_port", -4.15, -5.35, 1.7, 3.0), ("landing", "gallery_starboard", 4.15, -5.35, 1.7, 3.0),
    ("gallery_port", "cabin_1", -5.15, -1.5, 1.15, 2.2), ("gallery_port", "cabin_2", -5.15, 0.8, 1.15, 2.2), ("gallery_port", "cabin_3", -5.15, 8.0, 1.15, 2.2),
    ("gallery_starboard", "cabin_4", 5.15, -1.5, 1.15, 2.2), ("gallery_starboard", "cabin_5", 5.15, 0.8, 1.15, 2.2), ("gallery_starboard", "cabin_6", 5.15, 8.0, 1.15, 2.2),
    ("crew_aft", "gallery_port", -4.15, 9.05, 1.7, 3.0), ("crew_aft", "gallery_starboard", 4.15, 9.05, 1.7, 3.0),
    ("crew_aft", "cables", -5.15, 10.15, 1.0, 2.2), ("crew_aft", "breakers_crew", 5.15, 10.15, 1.0, 2.2),
    ("crew_aft", "observation", -3.4, 11.25, 1.4, 2.2), ("crew_aft", "observation", 3.4, 11.25, 1.4, 2.2),
]
# name: (from, to, ladder x, z, opening in the crew deck as x0, x1, z0, z1 or None for a gap in a railing)
LADDERS = {
    "fore": ("port", "landing", -4.95, -7.0, (-5.0, -3.8, -7.6, -6.4)),
    "hold": ("hold", "crew_aft", 2.6, 8.85, None),
    "stern": ("engine", "observation", -5.95, 12.1, (-6.1, -4.9, 11.5, 12.7)),
}
# ramp: how far the slope at its fore and aft end reaches in, so that people walk out of it.
PIT = dict(room="hold", x0=-1.6, x1=1.6, z0=4.5, z1=7.7, bottom=-0.8, ramp=1.0, core=(0, 0.6, 6.1), core_radius=1.1)
BLISTER = dict(rooms=("gun_port", "gun_starboard"), z=-3.0, y=1.55, opening=3.2, reaches_x=9.8)
# Along every open edge of the crew deck, but for the gap at the hold's ladder. The guards
# are the same railing beside the openings in the floor, on the side people walk past. The
# gap is wider than the ladder: its rails fill the middle, so people get onto it from beside it.
RAILING = dict(height=1.0, gap=dict(x0=1.3, x1=3.15, z=9.05),
    guards=[dict(room="landing", x=-3.8, z0=-7.6, z1=-6.4), dict(room="observation", x=-4.9, z0=11.4, z1=12.7)])
TERMINALS = {
    "suit": (-1.4, -14.6), "fore": (-3.2, -13.9), "port": (-4.85, -5.1), "starboard": (4.85, 6.6), "aft": (1.7, 10.9),
    "engine": (-1.7, 11.6), "engine ": (-5.0, 17.5), "bridge": (2.7, -14.6), "landing": (0, -7.4), "crew_aft": (0, 10.9),
}
STARTS = [(x, z) for z in (-12.2, -11.0, -9.8) for x in (-0.7, 0.7)]

# The hull the crew chose, by stations: z, half beam, bottom, top, roundness of the section.
HULL = [(-24.3, .35, 2.5, 3.3, 2.0), (-24.0, 1.25, 1.75, 4.0, 2.1), (-23.2, 2.35, .95, 4.85, 2.3), (-21.6, 3.45, .15, 5.9, 2.6),
        (-19.2, 4.5, -.5, 6.85, 2.9), (-16, 5.7, -.85, 7.35, 3.2), (-12, 7.6, -1.0, 7.55, 3.5), (-8, 9.05, -1.05, 7.65, 3.8),
        (-4, 9.55, -1.1, 7.7, 4.0), (8, 9.55, -1.1, 7.7, 4.0), (13, 9.0, -1.0, 7.6, 3.8), (18, 7.9, -.7, 7.35, 3.4), (22.2, 6.6, -.2, 6.95, 3.1)]
# Where walls lean in so that they fit the hull: on the crew deck above y 5.6, and in the
# engine room below y 1.4, by as much as the height past that.
LEAN_ABOVE, LEAN_BELOW = 5.6, 1.4
# The bridge's ceiling comes down from the usual height at the first z to this y at the second.
BRIDGE_SLOPE = (-17.6, -21.6, 5.1)

def hull_half(z, y):
    z = max(HULL[0][0], min(HULL[-1][0], z))
    a, b = next((HULL[i], HULL[i + 1]) for i in range(len(HULL) - 1) if z <= HULL[i + 1][0])
    t = (z - a[0]) / (b[0] - a[0]); w, lo, hi, n = (p + (q - p) * t for p, q in zip(a[1:], b[1:]))
    v = abs((y - (lo + hi) / 2) / ((hi - lo) / 2))
    return 0.0 if v >= 1 else w * (1 - v ** n) ** (1 / n)

def across(door):
    """Whether a doorway is in a wall that runs across the ship."""
    return door[3] in (-14.25, -12.05, -7.75, -6.75, -5.35, 9.05, 11.25)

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
    bad = []
    names = list(ROOMS)
    for deck in FLOOR:  # rooms of one deck never overlap
        here = [n for n in names if ROOMS[n][0] == deck]
        for i in range(-250, 230):
            for j in range(-105, 105):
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
            for a, b, dx, dz, w, h in DOORS:  # no doorway opens onto a hole in the floor
                if ROOMS[a][0] == "crew" and hole[0] - .5 < dx < hole[1] + .5 and hole[2] - .5 < dz < hole[3] + .5: bad.append(f"the doorway {a} to {b} opens onto the ladder {n}")
    for a, b, x, z, w, h in DOORS:
        if PIT["x0"] - 1 < x < PIT["x1"] + 1 and PIT["z0"] - 1 < z < PIT["z1"] + 1 and "hold" in (a, b): bad.append(f"the doorway {a} to {b} is within 1 m of the pit")
    for n, (deck, title, o, _) in ROOMS.items():  # nothing reaches out of the hull
        z0, z1 = min(p[1] for p in o), max(p[1] for p in o); top = 6.5 if n in ("hold", "engine") else CEIL[deck]
        for i in range(21):
            z = z0 + (z1 - z0) * i / 20; w = side(o, z) + WALL / 2
            for y in [FLOOR[deck] + (top - FLOOR[deck]) * k / 20 for k in range(21)]:
                inset = 0.0
                if y > LEAN_ABOVE: inset = y - LEAN_ABOVE
                if n == "engine" and y < LEAN_BELOW: inset = LEAN_BELOW - y
                if n == "bridge" and y > BRIDGE_SLOPE[2] + (6.5 - BRIDGE_SLOPE[2]) * max(0, min(1, (z - BRIDGE_SLOPE[1]) / (BRIDGE_SLOPE[0] - BRIDGE_SLOPE[1]))): continue
                if w - inset > hull_half(z, y) + .005: bad.append(f"{n} reaches {w - inset - hull_half(z, y):.2f} out of the hull at z {z:.1f}, y {y:.1f}"); break
            else: continue
            break
    if PIT["ramp"] <= -PIT["bottom"]: bad.append("the pit's ramps are too steep to walk up")
    if PIT["bottom"] < -.95: bad.append("the pit goes through the bottom of the hull")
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
    out += ["### Doorways", "", "The middle of the opening on the wall's line, and its clear size. The 3 m high ones are where passages meet, with no frame.", "", "| Between | x | z | Width | Height |", "| --- | --- | --- | --- | --- |"]
    out += [f"| {ROOMS[a][1]} and {ROOMS[b][1].lower() if not ROOMS[b][1].startswith('Cabin ') else ROOMS[b][1]} | {num(x)} | {num(z)} | {num(w)} | {num(h)} |" for a, b, x, z, w, h in DOORS]
    out += ["", "### Ladders", "", "| Ladder | From | To | x, z | Opening in the crew deck |", "| --- | --- | --- | --- | --- |"]
    out += [f"| {n.capitalize()} | {ROOMS[a][1]} | {ROOMS[b][1]} | {num(x)}, {num(z)} | " + (f"x {num(h[0])} to {num(h[1])}, z {num(h[2])} to {num(h[3])}" if h else "None: it ends at a gap in the railing") + " |" for n, (a, b, x, z, h) in LADDERS.items()]
    out += ["", "### Terminals and start points", "", "| Terminal | x, z |", "| --- | --- |"] + [f"| {ROOMS[k.strip()][1]} | {num(x)}, {num(z)} |" for k, (x, z) in TERMINALS.items()]
    out += ["", "Start points, in the mess: " + ", ".join(f"({num(x)}, {num(z)})" for x, z in STARTS) + ", all at y 3.5."]
    return "\n".join(out)

def svg():
    k = 24; W, H = 47 * k, 22.5 * k; o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:g} {2 * H:g}" font-family="Arial, sans-serif" font-size="11"><rect width="100%" height="100%" fill="#f4efe2"/>']
    for d, (deck, title, y) in enumerate((("crew", "Crew deck, floor y 3.5", 5.0), ("main", "Main deck, floor y 0", 1.5))):
        P = lambda x, z: f"{(z + 24.6) * k:.1f},{d * H + (11.4 - x * 1.0) * k:.1f}"
        zs = [-24.3 + i * .25 for i in range(187)]; pts = [(-hull_half(z, y), z) for z in zs] + [(hull_half(z, y), z) for z in reversed(zs)]
        o.append(f'<text x="10" y="{d * H + 20:g}" font-size="16" font-weight="bold">{title}</text><polygon points="{" ".join(P(*p) for p in pts)}" fill="#ddd3bb" stroke="#8d8471"/>')
        for n, (dk, t, ol, _) in ROOMS.items():
            if dk == deck: o.append(f'<polygon points="{" ".join(P(*p) for p in ol)}" fill="{"#fff" if "loop" not in ROOMS[n][3] else "#e8eef0"}" stroke="#3b3e40" stroke-width="{WALL * k:g}" stroke-linejoin="miter"/>')
        if deck == "crew": o.append(f'<polygon points="{" ".join(P(*p) for p in ROOMS["hold"][2])}" fill="#c9c0a9" stroke="#e6b422" stroke-width="{WALL * k + 1:g}"/><text x="{(1.85 + 24.6) * k:g}" y="{11.5 * k:g}" text-anchor="middle">open to the hold</text>')
        for a, b, x, z, w, h in DOORS:
            if ROOMS[a][0] != deck: continue
            p = [(x - w / 2, z), (x + w / 2, z)] if across((a, b, x, z)) else [(x, z - w / 2), (x, z + w / 2)]
            o.append(f'<polyline points="{P(*p[0])} {P(*p[1])}" stroke="{"#e07a1f" if h < 3 else "#e8eef0"}" stroke-width="{WALL * k + 1:g}"/>')
        for n, (a, b, x, z, hole) in LADDERS.items():
            q = hole or (x - .5, x + .5, z - .3, z + .2); o.append(f'<polygon points="{" ".join(P(*p) for p in box(*q))}" fill="#ffd75e" stroke="#7a5a00"/>')
        if deck == "main": o.append(f'<polygon points="{" ".join(P(*p) for p in box(PIT["x0"], PIT["x1"], PIT["z0"], PIT["z1"]))}" fill="#cfc4ff" stroke="#d79a12" stroke-width="3"/>')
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
    data = dict(lean=dict(crew_deck_above=LEAN_ABOVE, engine_room_below=LEAN_BELOW), units="meters, x port negative, z bow negative, y up; outlines run along the middle of 0.3 m walls", floors=FLOOR, ceilings=CEIL,
        rooms={n: dict(deck=d, title=t, outline=o) for n, (d, t, o, _) in ROOMS.items()}, doors=[dict(zip(("from", "to", "x", "z", "width", "height"), d)) for d in DOORS],
        ladders={n: dict(zip(("from", "to", "x", "z", "opening"), l)) for n, l in LADDERS.items()}, pit=PIT, blister=BLISTER, railing=RAILING,
        bridge_ceiling=dict(slopes_from_z=BRIDGE_SLOPE[0], fore_z=BRIDGE_SLOPE[1], fore_y=BRIDGE_SLOPE[2]),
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
