"""Haul, the lettering aboard the Jerry-Rig, drawn from strokes.

    pip install fonttools shapely
    python docs/design/lettering/make_fonts.py      writes assets/fonts/haul/*.ttf

A letter is a few paths on a grid (x 0 to 4, capitals y 0 to 6, small letters to 4.2) with a radius
at each corner, and dots. Every cut is the same skeleton with another weight and width:

    HaulSign     heavy and narrow: signs, stencils and name plates
    HaulTube     monospaced, with the metrics of the font the tube screens had, so layouts still fit
    HaulText     menus and the HUD
    HaulHand     the same alphabet written by hand: the crew's own notes and labels
    HaulScript   the shipyard's own script. Each letter and number has its sign, so what a sign says
                 in it is what it says in letters, for anyone who works it out.
"""
import math, os, random, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.geometry import LineString, Point, MultiPolygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "fonts", "haul")
P = lambda *pts: ("path", pts)
O = lambda *pts: ("loop", pts)
D = lambda x, y, k=1.0: ("dot", x, y, k)

CAPS = {
    "A": [P((0, 0), (0, 4, 1), (2, 6, .7), (4, 4, 1), (4, 0)), D(2, 2)],
    "B": [P((0, 6), (3.6, 6, 1.4), (3.6, 3.2, 1.4), (1.3, 3.2)), P((1.3, 3.2), (4, 3.2, 1.6), (4, 0, 1.6), (0, 0), (0, 4.7))],
    "C": [P((4, 6), (0, 6, 2.2), (0, 0, 2.2), (4, 0))],
    "D": [P((0, 4.7), (0, 0), (4, 0, 2.6), (4, 6, 2.6), (0, 6))],
    "E": [P((4, 6), (0, 6, 2.2), (0, 0, 2.2), (4, 0)), P((1.5, 3), (3.5, 3))],
    "F": [P((4, 6), (0, 6, 2.2), (0, 0)), P((1.4, 3), (3.4, 3))],
    "G": [P((4, 6), (0, 6, 2.2), (0, 0, 2.2), (4, 0), (4, 3), (2.3, 3))],
    "H": [P((0, 0), (0, 6)), P((0, 3), (2.45, 3)), P((4, 0), (4, 6))],
    "I": [P((0, 0), (0, 4.2)), D(0, 5.7)],
    "J": [P((3.4, 6), (3.4, 0, 2.2), (0, 0, 1.4), (0, 1.8))],
    "K": [P((0, 0), (0, 6)), P((3.9, 6), (1.4, 3.1, .5), (4, 0))],
    "L": [P((0, 6), (0, 0, 2.2), (3.6, 0))],
    "M": [P((0, 0), (0, 6, 2), (2.7, 6, 1.6), (2.7, 1.6)), P((2.7, 6), (5.4, 6, 2), (5.4, 0))],
    "N": [P((0, 0), (0, 6), (4, 6, 2.6), (4, 0))],
    "O": [P((0, 3.75), (0, 6, 2.2), (4, 6, 2.2), (4, 0, 2.2), (0, 0, 2.2), (0, 2.45))],
    "P": [P((0, 0), (0, 4.7)), P((0, 6), (4, 6, 1.8), (4, 2.5, 1.8), (1.3, 2.5))],
    "Q": [P((0, 3.75), (0, 6, 2.2), (4, 6, 2.2), (4, 0, 2.2), (0, 0, 2.2), (0, 2.45)), P((2.4, 1.7), (4.4, -.9))],
    "R": [P((0, 0), (0, 4.7)), P((0, 6), (4, 6, 1.7), (4, 2.8, 1.7), (1.3, 2.8)), P((2.3, 2.8), (4, 0))],
    "S": [P((3.9, 6), (0, 6, 1.6), (0, 3.1, 1.6), (4, 3.1, 1.6), (4, 0, 1.6), (.1, 0))],
    "T": [P((0, 6), (4.2, 6)), P((2.1, 0), (2.1, 4.6))],
    "U": [P((0, 6), (0, 0, 2.2), (4, 0, 2.2), (4, 6))],
    "V": [P((0, 6), (0, 2.4, 1), (2, 0, .7), (4, 2.4, 1), (4, 6))],
    "W": [P((0, 6), (0, 0, 2), (2.7, 0, 1.6), (2.7, 4.4)), P((2.7, 0), (5.4, 0, 2), (5.4, 6))],
    "X": [P((0, 6), (4, 0)), P((4, 6), (2.75, 4.13)), P((1.25, 1.87), (0, 0))],
    "Y": [P((0, 6), (0, 2.6, 1.9), (4, 2.6, 1.9), (4, 6)), P((2, 0), (2, 1.3))],
    "Z": [P((0, 6), (4, 6, .5), (0, 0, .5), (4, 0))],
}
SMALL = {
    "a": [P((.3, 4.2), (3.4, 4.2, 1.5), (3.4, 0)), P((3.4, 2.4), (0, 2.4, 1.15), (0, 0, 1.15), (3.4, 0))],
    "b": [P((0, 6), (0, 0), (3.4, 0, 1.8), (3.4, 4.2, 1.8), (0, 4.2))],
    "c": [P((3.2, 4.2), (0, 4.2, 1.8), (0, 0, 1.8), (3.2, 0))],
    "d": [P((3.4, 6), (3.4, 0), (0, 0, 1.8), (0, 4.2, 1.8), (3.4, 4.2))],
    "e": [P((3.2, 0), (0, 0, 1.8), (0, 4.2, 1.8), (3.4, 4.2, 1.6), (3.4, 2.1), (1.2, 2.1))],
    "f": [P((2.8, 6), (1, 6, 1.5), (1, 0)), P((0, 4.2), (2.6, 4.2))],
    "g": [P((3.4, 0), (0, 0, 1.8), (0, 4.2, 1.8), (3.4, 4.2), (3.4, -1.8, 1.7), (.3, -1.8))],
    "h": [P((0, 0), (0, 6)), P((0, 4.2), (3.4, 4.2, 1.8), (3.4, 0))],
    "i": [P((0, 0), (0, 4.2)), D(0, 5.9)],
    "j": [P((1.4, 4.2), (1.4, -1.8, 1.4), (0, -1.8)), D(1.4, 5.9)],
    "k": [P((0, 0), (0, 6)), P((3.2, 4.2), (1.1, 2.2, .4), (3.4, 0))],
    "l": [P((0, 6), (0, 0, 1.3), (1.5, 0))],
    "m": [P((0, 0), (0, 4.2), (2.4, 4.2, 1.3), (2.4, 0)), P((2.4, 4.2), (4.8, 4.2, 1.6), (4.8, 0))],
    "n": [P((0, 0), (0, 4.2), (3.4, 4.2, 1.9), (3.4, 0))],
    "o": [O((3.5, 4.2, 1.7), (3.5, 0, 1.7), (0, 0, 1.7), (0, 4.2, 1.7))],
    "p": [P((0, -1.8), (0, 4.2), (3.4, 4.2, 1.8), (3.4, 0, 1.8), (0, 0))],
    "q": [P((3.4, -1.8), (3.4, 4.2), (0, 4.2, 1.8), (0, 0, 1.8), (3.4, 0))],
    "r": [P((0, 0), (0, 4.2, 2), (2.6, 4.2))],
    "s": [P((3.1, 4.2), (0, 4.2, 1.05), (0, 2.1, 1.05), (3.2, 2.1, 1.05), (3.2, 0, 1.05), (.1, 0))],
    "t": [P((.9, 5.8), (.9, 0, 1.5), (2.8, 0)), P((0, 4.2), (2.7, 4.2))],
    "u": [P((0, 4.2), (0, 0, 1.9), (3.4, 0), (3.4, 4.2))],
    "v": [P((0, 4.2), (1.75, 0, .4), (3.5, 4.2))],
    "w": [P((0, 4.2), (0, 0, 1.6), (2.4, 0, 1.3), (2.4, 3.4)), P((2.4, 0), (4.8, 0, 1.6), (4.8, 4.2))],
    "x": [P((0, 4.2), (3.4, 0)), P((3.4, 4.2), (0, 0))],
    "y": [P((0, 4.2), (0, 0, 1.8), (3.4, 0)), P((3.4, 4.2), (3.4, -1.8, 1.7), (.3, -1.8))],
    "z": [P((0, 4.2), (3.3, 4.2, .3), (0, 0, .3), (3.3, 0))],
}
SIGNS = {
    "0": [O((4, 6, 2.2), (4, 0, 2.2), (0, 0, 2.2), (0, 6, 2.2)), D(2, 3)],
    "1": [P((.2, 4.5), (1.8, 6, .3), (1.8, 0))],
    "2": [P((0, 6), (4, 6, 1.7), (4, 3, 1.7), (0, 3, 1.7), (0, 0), (4, 0))],
    "3": [P((0, 6), (3.8, 6, 1.5), (3.8, 3.1, 1.5), (1.2, 3.1)), P((1.2, 3.1), (4, 3.1, 1.6), (4, 0, 1.6), (0, 0))],
    "4": [P((0, 6), (0, 2, 1.2), (4.2, 2)), P((3, 4.2), (3, 0))],
    "5": [P((3.8, 6), (0, 6), (0, 3.4), (4, 3.4, 1.8), (4, 0, 1.7), (0, 0))],
    "6": [P((3.6, 6), (0, 6, 2.4), (0, 0, 1.9), (4, 0, 1.7), (4, 3.4, 1.7), (1.3, 3.4))],
    "7": [P((0, 6), (4, 6, .8), (1.3, 0))],
    "8": [O((3.7, 6, 1.4), (3.7, 3.2, 1.4), (.3, 3.2, 1.4), (.3, 6, 1.4)), O((4, 3.2, 1.6), (4, 0, 1.6), (0, 0, 1.6), (0, 3.2, 1.6))],
    "9": [P((.4, 0), (4, 0, 2.4), (4, 6, 1.9), (0, 6, 1.7), (0, 2.6, 1.7), (2.7, 2.6))],
    ".": [D(0, .1)], ",": [P((.25, .7), (-.1, -.8))], ":": [D(0, .3), D(0, 3.7)], ";": [P((.3, .5), (-.2, -1)), D(.2, 3.7)],
    "'": [P((0, 6.3), (0, 4.7))], '"': [P((0, 6.3), (0, 4.7)), P((1.5, 6.3), (1.5, 4.7))], "`": [P((0, 6.4), (.8, 5.2))],
    "!": [P((0, 6), (0, 1.9)), D(0, .1)], "?": [P((0, 6), (3.6, 6, 1.7), (3.6, 3, 1.5), (1.7, 3, .8), (1.7, 1.7)), D(1.7, .1)],
    "-": [P((0, 2.8), (2.6, 2.8))], "\u2013": [P((0, 2.8), (3.6, 2.8))], "\u2014": [P((0, 2.8), (5, 2.8))], "_": [P((0, -.8), (4, -.8))],
    "+": [P((0, 2.8), (3.4, 2.8)), P((1.7, 1.1), (1.7, 4.5))], "=": [P((0, 1.8), (3.4, 1.8)), P((0, 3.9), (3.4, 3.9))],
    "*": [D(1, 5), D(0, 5.9, .7), D(2, 5.9, .7), D(0, 4.1, .7), D(2, 4.1, .7)], "\u00d7": [P((0, 1.3), (3, 4.3)), P((3, 1.3), (0, 4.3))],
    "/": [P((0, -.6), (2.8, 6.6))], "\\": [P((0, 6.6), (2.8, -.6))], "|": [P((0, -1.2), (0, 6.8))],
    "(": [P((1.4, 6.8), (0, 5, 1.6), (0, 1, 1.6), (1.4, -.8))], ")": [P((0, 6.8), (1.4, 5, 1.6), (1.4, 1, 1.6), (0, -.8))],
    "[": [P((1.4, 6.8), (0, 6.8), (0, -.8), (1.4, -.8))], "]": [P((0, 6.8), (1.4, 6.8), (1.4, -.8), (0, -.8))],
    "<": [P((3, 5), (0, 2.8, .3), (3, .6))], ">": [P((0, 5), (3, 2.8, .3), (0, .6))],
    "%": [P((.4, -.2), (4, 6.2)), D(.5, 5.2, 1.2), D(3.9, .8, 1.2)], "#": [P((1.1, 0), (1.1, 6)), P((3, 0), (3, 6)), P((0, 1.9), (4.1, 1.9)), P((0, 4.1), (4.1, 4.1))],
    "&": [P((4.2, 0), (.6, 4.4, .6), (.6, 6, 1.1), (3.2, 6, 1.1), (3.2, 3.9, 1), (0, 2.6, 1), (0, 0, 1.4), (4.2, .2, 1.6), (4.2, 2.4))],
    "@": [P((2.9, 1.4), (1.4, 1.4, .9), (1.4, 4.2, .9), (2.9, 4.2), (2.9, 1.4), (4.4, 1.4, .8), (4.4, 6, 2), (0, 6, 2), (0, 0, 2), (4, 0))],
    "\u00b7": [D(0, 2.8)], "\u2026": [D(0, .1), D(1.9, .1), D(3.8, .1)], "\u00b0": [O((1.6, 6.4, .8), (1.6, 4.8, .8), (0, 4.8, .8), (0, 6.4, .8))],
    "\u2019": [P((0, 6.3), (0, 4.7))], "\u2018": [P((0, 6.3), (0, 4.7))], "\u201c": [P((0, 6.3), (0, 4.7)), P((1.5, 6.3), (1.5, 4.7))], "\u201d": [P((0, 6.3), (0, 4.7)), P((1.5, 6.3), (1.5, 4.7))],
    "\u2192": [P((0, 2.8), (3.6, 2.8)), P((2, 4.6), (3.9, 2.8, .2), (2, 1))], "\u2190": [P((.4, 2.8), (4, 2.8)), P((2, 4.6), (.1, 2.8, .2), (2, 1))],
}
# The yard's script hangs its signs from hooks and arcs, with beads. No sign is a letter turned round.
SCRIPT = {
    "A": [P((0, 6), (0, 1.6, 1.6), (3.6, 1.6, 1.6), (3.6, 4)), D(1.8, 4.2)],
    "B": [P((0, 0), (0, 6, 2), (3.8, 6, 2), (3.8, 3.4)), P((1.9, 0), (3.8, 0)), D(1.9, 3)],
    "C": [P((3.6, 6), (3.6, 2.6, 1.8), (0, 2.6, 1.8), (0, 4.8)), P((1.8, 0), (1.8, 2.6))],
    "D": [P((0, 6), (3.6, 6, 2.4), (3.6, 0)), D(.4, 3.4), D(.4, .4)],
    "E": [P((2, 6), (2, 0)), D(0, 3), D(4, 3)],
    "F": [P((0, 0), (3.6, 0, 1.8), (3.6, 3.4, 1.8), (0, 3.4)), P((0, 6), (2.2, 6))],
    "G": [P((0, 6), (0, 0, 2.2), (3.8, 0)), P((2, 6), (2, 3, 1.4), (4, 3))],
    "H": [P((0, 3.2), (0, 6, 1.8), (4, 6, 1.8), (4, 3.2)), P((2, 6), (2, 1.8)), D(2, .2)],
    "I": [P((0, 6), (2.6, 6, 1.6), (2.6, 0, 1.6), (0, 0))],
    "J": [P((0, 4.4), (0, 6, 1), (2.4, 6, 1.2), (2.4, 0)), P((2.4, 2.6), (4.4, 2.6))],
    "K": [P((0, 0), (4, 6)), D(.6, 5), D(3.4, 1)],
    "L": [P((3.6, 6), (0, 6, 2), (0, 2.8, 1.6), (3.6, 2.8, 1.6), (3.6, 0))],
    "M": [P((0, 6), (0, 0, 1.8), (4.8, 0, 1.8), (4.8, 6)), P((2.4, 6), (2.4, 2.4))],
    "N": [O((3.6, 6, 1.7), (3.6, 2.4, 1.7), (0, 2.4, 1.7), (0, 6, 1.7)), P((.4, 0), (3.2, 0))],
    "O": [P((0, 0), (0, 3.4, 1.7), (3.8, 3.4, 1.7), (3.8, 0)), D(1.9, 5.6)],
    "P": [P((4, 0), (0, 0, 2.2), (0, 6)), D(2.2, 5.4), D(2.2, 2.8)],
    "Q": [P((0, 6), (3.8, 0)), P((3.8, 6), (3.8, 3.2)), P((0, 0), (0, 2.8))],
    "R": [P((0, 0), (0, 6), (3, 6, 1.5), (3, 3.2, 1.5), (1.6, 3.2)), D(3.2, .4)],
    "S": [P((0, 1.8), (0, 0, 1.2), (3.6, 0, 1.6), (3.6, 6)), D(.6, 5.2)],
    "T": [P((0, 6), (4, 6)), P((0, 3.2), (4, 3.2, 1.6), (4, 0))],
    "U": [P((2, 0), (2, 3, 0), (0, 6)), P((2, 3), (4, 6)), D(2, 5.8)],
    "V": [P((0, 0), (0, 6, 2.2), (3.6, 6)), P((1.9, 3), (3.8, 3, 1.4), (3.8, 0))],
    "W": [P((0, 6), (0, 3, 1.5), (3, 3, 1.5), (3, 0, 1.5), (5, 0)), D(3.6, 5.4)],
    "X": [P((0, 3), (4.4, 3)), D(2.2, 5.4), D(2.2, .6)],
    "Y": [P((0, 6), (1.8, 3.4, .4), (0, 0)), P((3.8, 6), (3.8, 0))],
    "Z": [O((4, 4.6, 1.6), (4, 1.4, 1.6), (0, 1.4, 1.6), (0, 4.6, 1.6)), D(2, 3)],
}
# Numbers count beads round a post, and a bar over it is five.
def tally(n):
    out = [P((2, 0), (2, 6))] + ([P((.4, 6), (3.6, 6))] if n > 4 else [])
    k = n if n < 5 else n - 5
    return out + [D(*[(4, 3.4), (0, 3.4), (4, .8), (0, .8)][i], .95) for i in range(k)] if n else [O((3, 4.6, 1.5), (3, 1.4, 1.5), (0, 1.4, 1.5), (0, 4.6, 1.5))]
SCRIPT.update({str(n): tally(n) for n in range(10)})
for mark in ".,:;'\"!?-/()+&":
    SCRIPT[mark] = [D(0, 3)] if mark not in "-/" else [P((0, 3), (2, 3))]
SCRIPT.update({c.lower(): SCRIPT[c] for c in CAPS})

STEPS = 7
def rounded(points, closed=False):
    """The points of a path whose corners are cut round by their radius."""
    pts = [(*p, 0)[:3] for p in points]; n = len(pts); out = []
    for i, (x, y, r) in enumerate(pts):
        if (not closed and i in (0, n - 1)) or r <= 0: out.append((x, y)); continue
        a, b = pts[i - 1], pts[(i + 1) % n]
        va, vb = (a[0] - x, a[1] - y), (b[0] - x, b[1] - y); la, lb = math.hypot(*va), math.hypot(*vb)
        ca = la / 2 if (closed or i > 1) and a[2] > 0 else la; cb = lb / 2 if (closed or i < n - 2) and b[2] > 0 else lb
        ua, ub = (va[0] / la, va[1] / la), (vb[0] / lb, vb[1] / lb)
        half = math.acos(max(-1, min(1, ua[0] * ub[0] + ua[1] * ub[1]))) / 2
        cut = min(r / math.tan(half), ca, cb); r = cut * math.tan(half)
        p0, p1 = (x + ua[0] * cut, y + ua[1] * cut), (x + ub[0] * cut, y + ub[1] * cut)
        m = (ua[0] + ub[0], ua[1] + ub[1]); lm = math.hypot(*m); far = r / math.sin(half); c = (x + m[0] / lm * far, y + m[1] / lm * far)
        a0, a1 = math.atan2(p0[1] - c[1], p0[0] - c[0]), math.atan2(p1[1] - c[1], p1[0] - c[0])
        turn = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
        out += [(c[0] + r * math.cos(a0 + turn * k / STEPS), c[1] + r * math.sin(a0 + turn * k / STEPS)) for k in range(STEPS + 1)]
    return out + out[:1] if closed else out

def draw(parts, sx, sy, weight, caps="flat", dot=.68, shake=None):
    shapes = []
    for part in parts:
        if part[0] == "dot":
            _, x, y, k = part; shapes.append(Point(x * sx, y * sy).buffer(weight * dot * k, 6))
            continue
        line = [(x * sx, y * sy) for x, y in rounded(part[1], part[0] == "loop")]
        if shake:
            a, b, c, d = (shake.uniform(-1, 1) * weight * .6 for _ in range(4)); n = max(1, len(line) - 1)
            line = [(x + a + (b - a) * i / n, y + c + (d - c) * i / n + math.sin(i / n * 5) * weight * .22) for i, (x, y) in enumerate(line)]
        shapes.append(LineString(line).buffer(weight / 2, 4, cap_style=caps, join_style="round" if caps == "round" else "mitre", mitre_limit=2))
    return unary_union(shapes).buffer(7, 2).buffer(-7, 2)  # Slivers would be outlines that Godot can't fill.

def write(name, glyphs, sx, sy, weight, side, mono=0, caps="flat", hand=False, narrow=(), vert=(984, -273)):
    order, cmap, metrics, table = [".notdef", "space"], {32: "space"}, {}, {}
    empty = TTGlyphPen(None).glyph(); table["space"] = empty; space = mono or round(3.1 * sx + side)
    metrics["space"] = (space, 0); pen = TTGlyphPen(None)
    for ring in ([(50, 0), (50, 600), (400, 600), (400, 0)], [(110, 60), (340, 60), (340, 540), (110, 540)]):
        pen.moveTo(ring[0]); [pen.lineTo(p) for p in ring[1:]]; pen.closePath()
    table[".notdef"] = pen.glyph(); metrics[".notdef"] = (mono or 450, 50)
    for char, parts in glyphs.items():
        shake = random.Random(ord(char) * 7) if hand else None
        k = narrow.get(char, 1) if narrow else 1
        shape = draw(parts, sx * k, sy, weight, caps, shake=shake)
        x0, _, x1, _ = shape.bounds
        shake_up = random.Random(ord(char)).uniform(-26, 26)
        if mono: wide, off = mono, (mono - (x1 - x0)) / 2 - x0
        else: wide, off = round(x1 - x0 + 2 * side), side - x0
        pen = TTGlyphPen(None)
        for poly in (shape.geoms if isinstance(shape, MultiPolygon) else [shape]):
            poly = orient(poly.simplify(.8), -1)
            for ring in [poly.exterior, *poly.interiors]:
                pts = []
                for x, y in list(ring.coords)[:-1]:
                    p = (round(x + off + (y * .13 if hand else 0)), round(y + (shake_up if hand else 0)))
                    if not pts or p != pts[-1]: pts.append(p)
                if len(pts) > 2 and pts[0] == pts[-1]: pts.pop()
                pen.moveTo(pts[0]); [pen.lineTo(p) for p in pts[1:]]; pen.closePath()
        g = "u%04X" % ord(char); order.append(g); cmap[ord(char)] = g; table[g] = pen.glyph(); metrics[g] = (wide, 0)
    fb = FontBuilder(1000, isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(table)
    fb.setupHorizontalMetrics({g: (w, table[g].xMin if hasattr(table[g], "xMin") else 0) for g, (w, _) in metrics.items()})
    fb.setupHorizontalHeader(ascent=vert[0], descent=vert[1])
    fb.setupNameTable(dict(familyName=name, styleName="Regular", uniqueFontIdentifier=name, fullName=name, psName=name, version="Version 1.0"))
    fb.setupOS2(sTypoAscender=vert[0], sTypoDescender=vert[1], usWinAscent=vert[0], usWinDescent=-vert[1], sCapHeight=round(6 * sy + weight / 2), sxHeight=round(4.2 * sy + weight / 2))
    fb.setupPost(isFixedPitch=1 if mono else 0)
    fb.font["head"].created = fb.font["head"].modified = 3800000000  # The same file every time.
    fb.font.recalcTimestamp = False
    fb.save(os.path.join(OUT, name + ".ttf"))

def main():
    os.makedirs(OUT, exist_ok=True)
    every = {**CAPS, **SMALL, **SIGNS}
    # Monospaced: wide letters are drawn narrower, and slim ones get feet so that lines stay even.
    tube = {**every, "i": [P((.3, 4.2), (1.8, 4.2), (1.8, 0)), P((.2, 0), (3.4, 0)), D(1.7, 5.9)], "l": [P((.3, 6), (1.7, 6), (1.7, 0, 1.4), (3.4, 0))],
        "I": [P((.4, 6), (3.6, 6)), P((.4, 0), (3.6, 0)), P((2, 0), (2, 6))], "1": [P((.4, 4.6), (2, 6, .3), (2, 0)), P((.4, 0), (3.6, 0))]}
    write("HaulSign", every, 76, 100, 118, 34)
    write("HaulTube", tube, 104, 98, 78, 0, mono=600, narrow={"M": .76, "W": .76, "m": .82, "w": .82, "@": .9, "\u2014": .8})
    write("HaulText", {**every, "I": [P((0, 0), (0, 6))], "E": [*CAPS["E"][:1], P((0, 3), (3.3, 3))]}, 92, 96, 84, 46)
    write("HaulHand", every, 88, 92, 66, 36, caps="round", hand=True)
    write("HaulScript", SCRIPT, 92, 100, 112, 52)

if __name__ == "__main__": main()
