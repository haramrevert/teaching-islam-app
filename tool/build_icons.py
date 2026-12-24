#!/usr/bin/env python3
"""Draws the app icons and writes every file that needs them.

    pip install cairosvg && python3 tool/build_icons.py

Each icon is a list of shapes on a 108 x 108 canvas. Android shows the middle 72 x 72 and
cuts it to a circle, a square or something between; everything that matters stays within
33 of the centre. From that one drawing come the Android vector files (normal and
single-colour), the PNGs for old Android versions, the picture in Settings > App icon,
and the web icons. Never edit those files by hand.

To add an icon: draw it here, run this, then add it to lib/features/icons/app_icons.dart
and AndroidManifest.xml (test/unit/app_icons_test.dart checks that they agree).
Never remove an icon from the manifest: a phone that uses it would lose the app from its
home screen with the next update.
"""

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
C = 54

CREAM, GOLD, AMBER = "#FBF3DF", "#E9B44C", "#F2B848"
NAVY, TEAL, WINE, BLUE, BLACK = "#14233B", "#0F4C4A", "#5B1F2E", "#1F4E8C", "#17130E"
GREEN, SKY, VIOLET, CORAL = "#35A67E", "#4F8AE6", "#9A7BE0", "#EE8B5E"


# --- Shapes: each is (path, colour) and is filled with the even-odd rule.


def at(r, angle, cx=C, cy=C):
    a = math.radians(angle - 90)
    return cx + r * math.cos(a), cy + r * math.sin(a)


def poly(points):
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in points) + " Z"


def star(r, cx=C, cy=C, points=8, inner=0.7654):
    """The eight-pointed star made of two squares, or one with more points."""
    step = 180 / points
    return poly(
        [at(r if i % 2 == 0 else r * inner, i * step, cx, cy) for i in range(2 * points)]
    )


def book(width, top, bottom, gap=0.9, lift=3.8):
    """An open book seen from the front, as its two pages."""

    def page(side):
        def x(v):
            return f"{C + side * v:.2f}"

        near, far = width * 0.28, width * 0.65
        return (
            f"M{x(gap)},{top + lift:.2f} "
            f"C{x(near)},{top - 0.4:.2f} {x(far)},{top - 0.8:.2f} {x(width)},{top:.2f} "
            f"L{x(width)},{bottom:.2f} "
            f"C{x(far)},{bottom - 0.8:.2f} {x(near)},{bottom - 0.4:.2f} "
            f"{x(gap)},{bottom + lift:.2f} Z"
        )

    return page(-1) + " " + page(1)


def tiles(colours, r=32.5, hole=21.5, gap=0.9):
    """A ring of eight tiles that together form an eight-pointed star."""
    shapes = []
    for i in range(8):
        a = i * 45
        t = math.radians(a - 90)

        def corner(radius, side):
            x, y = at(radius, a + side * 22.5)
            return x + side * math.sin(t) * gap, y - side * math.cos(t) * gap

        w = r * 0.7654
        points = [corner(hole, -1), corner(w, -1), at(r, a), corner(w, 1), corner(hole, 1)]
        shapes.append((poly(points), colours[i % len(colours)]))
    return shapes


def woven(r, width, gap, colours):
    """Two squares woven over and under each other, as eight bent strands."""
    mid = r * math.sqrt(0.5) - width / 2

    def meet(a1, d1, a2, d2):
        """Where the lines at distance d1, d2 from the centre, facing a1, a2, cross."""
        x1, y1 = (v - C for v in at(1, a1))
        x2, y2 = (v - C for v in at(1, a2))
        det = x1 * y2 - x2 * y1
        return C + (d1 * y2 - d2 * y1) / det, C + (x1 * d2 - x2 * d1) / det

    out, inn = mid + width / 2, mid - width / 2
    shapes = []
    for i in range(8):
        a, b = i * 45, i * 45 + 90  # the directions the strand's two sides face
        # The strand starts beyond the strand facing a + 45, turns the corner at a + 45,
        # and ends where it dives under the strand facing b + 45.
        start, end = out + gap, inn - gap
        points = [
            meet(a, out, a + 45, start),
            meet(a, out, b, out),
            meet(b, out, b + 45, end),
            meet(b, inn, b + 45, end),
            meet(b, inn, a, inn),
            meet(a, inn, a + 45, start),
        ]
        shapes.append((poly(points), colours[i % 2]))
    return shapes


def arch(half, foot, spring, tip):
    """A pointed arch: feet, straight sides, and two curves meeting at the tip."""
    rise = spring - tip
    return (
        f"M{C - half},{foot} L{C - half},{spring} "
        f"C{C - half},{spring - rise * .5:.2f} {C - half * .5:.2f},{tip + rise * .33:.2f} {C},{tip} "
        f"C{C + half * .5:.2f},{tip + rise * .33:.2f} {C + half},{spring - rise * .5:.2f} {C + half},{spring} "
        f"L{C + half},{foot} Z"
    )


def turned(points, angle):
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    return poly(
        [(C + (x - C) * c - (y - C) * s, C + (x - C) * s + (y - C) * c) for x, y in points]
    )


def reed_pen():
    """A reed pen with its slanted, slit nib, and three of the dots that measure letters."""
    pen = [(49, 20), (59, 20), (59, 63), (57.5, 71), (57.5, 85), (50.5, 80), (50.5, 71), (49, 63)]
    band = [(49, 30), (59, 30), (59, 33.5), (49, 33.5)]
    slit = [(53.3, 68), (54.7, 68), (54.7, 83.1), (53.3, 82.1)]
    shapes = [(" ".join(turned(p, 40) for p in (pen, band, slit)), CREAM)]
    for x, y in [(75, 61), (66, 70), (57, 79)]:
        shapes.append((poly([(x, y - 5.4), (x + 5.4, y), (x, y + 5.4), (x - 5.4, y)]), GOLD))
    return shapes


def winding_path():
    """A path that narrows as it winds up to a star."""
    road = (
        "M37,80 C35,67 45,64.5 55,62 C64,59.8 66,57 58,54.6 C50,52.2 47,50 52.4,46.5 "
        "L56.2,46.5 C54,49.6 57,50.4 64,52.4 C80,57 77,66.5 63,70 C55,72 53.5,75 55,80 Z"
    )
    return [(road, CREAM), (star(12, 54.5, 33), AMBER)]


def rays():
    shapes = []
    for a, colour in zip(range(-72, 73, 36), [GREEN, SKY, AMBER, VIOLET, CORAL]):
        points = [(13, -13), (22.5, -12), (30.5, 0), (22.5, 12), (13, 13)]
        shapes.append((poly([at(r, a + d, cy=55) for r, d in points]), colour))
    return shapes + [(book(25, 57, 71.5, gap=1.1, lift=5), CREAM)]


def lamp():
    """A hanging mosque lamp: chains, neck, round body with a star, and foot."""
    chains = "M53.2,21 L54.8,21 L64.5,37 L62.6,37 L54,23.6 L45.4,37 L43.5,37 Z"
    body = (
        "M41,39 L67,39 L62,50 C71,54 73,64 66,71 C63,74 60,75.5 58,76 L63,83 L45,83 L50,76 "
        "C48,75.5 45,74 42,71 C35,64 37,54 46,50 Z"
    )
    return [(chains, GOLD), (body + " " + star(8.5, 54, 62.5), GOLD), (star(5, 54, 62.5), CREAM)]


def sunburst():
    ring = star(32.5, points=16, inner=0.84) + " " + star(24.5, points=16, inner=0.88)
    return [(ring, GOLD), (star(20.5) + " " + star(12.5), CREAM), (star(8), GOLD)]


BOOK = book(16.8, 45.4, 60.8)

# id: (background, shapes). The first one is the default.
ICONS = {
    "star_book": (NAVY, tiles([AMBER, GREEN, VIOLET, SKY]) + [(BOOK, CREAM)]),
    "star_book_green": (TEAL, tiles([AMBER, "#5CC3A0"]) + [(BOOK, CREAM)]),
    "star_book_light": (CREAM, tiles(["#C98A1B", "#1F7F63"]) + [(BOOK, NAVY)]),
    "woven_star": (TEAL, woven(32.5, 4.2, 1.1, [GOLD, CREAM]) + [(star(9), GOLD)]),
    "arch": (
        "#8A3B22",
        [
            (arch(21, 80, 50, 21.5) + " " + arch(16, 80, 51, 28.5), CREAM),
            (star(8, C, 50), AMBER),
            (book(12.5, 64, 74.5, gap=0.8, lift=3), CREAM),
        ],
    ),
    "reed_pen": (WINE, reed_pen()),
    "open_book": (BLUE, [(book(26, 53, 72, gap=1.2, lift=5.6), CREAM), (star(13, C, 36.5), AMBER)]),
    "many_subjects": (NAVY, rays()),
    "learning_path": (NAVY, winding_path()),
    # Earned with branch tests (lib/features/icons/app_icons.dart).
    "lamp": (NAVY, lamp()),
    "golden_star_book": (BLACK, tiles([GOLD, "#B9822B"]) + [(BOOK, GOLD)]),
    "sunburst": (BLACK, sunburst()),
}
DEFAULT = "star_book"

NOTE = "<!-- Made by tool/build_icons.py. Do not edit by hand. -->"


def vector(shapes, colour=None):
    paths = "".join(
        f'\n    <path android:fillColor="{colour or fill}" android:fillType="evenOdd"'
        f'\n        android:pathData="{d}"/>'
        for d, fill in shapes
    )
    return (
        f'<?xml version="1.0" encoding="utf-8"?>\n{NOTE}\n'
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="108dp" android:height="108dp"\n'
        f'    android:viewportWidth="108" android:viewportHeight="108">{paths}\n</vector>\n'
    )


def adaptive(name):
    return (
        f'<?xml version="1.0" encoding="utf-8"?>\n{NOTE}\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        f'    <background android:drawable="@color/ic_{name}"/>\n'
        f'    <foreground android:drawable="@drawable/ic_{name}_front"/>\n'
        f'    <monochrome android:drawable="@drawable/ic_{name}_single"/>\n'
        "</adaptive-icon>\n"
    )


def svg(name, shape="rounded", colour=None, ground=None):
    """shape: rounded or circle (what a phone shows), or full (no mask, for the web)."""
    background, shapes = ICONS[name]
    mask = {
        "rounded": '<rect x="18" y="18" width="72" height="72" rx="16"/>',
        "circle": '<circle cx="54" cy="54" r="36"/>',
        "full": '<rect x="18" y="18" width="72" height="72"/>',
    }[shape]
    paths = "".join(
        f'<path fill="{colour or fill}" fill-rule="evenodd" d="{d}"/>' for d, fill in shapes
    )
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72">'
        f'<g fill="{ground or background}">{mask}</g>{paths}</svg>'
    )


def main():
    import cairosvg

    def write(path, text):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")

    def png(path, size, name, shape="rounded"):
        path.parent.mkdir(parents=True, exist_ok=True)
        cairosvg.svg2png(
            svg(name, shape).encode(), write_to=str(path), output_width=size, output_height=size
        )

    colours = ""
    for name, (background, shapes) in ICONS.items():
        colours += f'    <color name="ic_{name}">{background}</color>\n'
        write(RES / f"drawable/ic_{name}_front.xml", vector(shapes))
        write(RES / f"drawable/ic_{name}_single.xml", vector(shapes, "#FFFFFF"))
        write(RES / f"mipmap-anydpi-v26/ic_{name}.xml", adaptive(name))
        png(RES / f"mipmap-xxxhdpi/ic_{name}.png", 192, name)
        png(ROOT / f"assets/icons/{name}.png", 192, name)
    write(
        RES / "values/icon_colors.xml",
        f'<?xml version="1.0" encoding="utf-8"?>\n{NOTE}\n<resources>\n{colours}</resources>\n',
    )
    for size in (192, 512):
        png(ROOT / f"web/icons/Icon-{size}.png", size, DEFAULT)
        png(ROOT / f"web/icons/Icon-maskable-{size}.png", size, DEFAULT, "full")
    png(ROOT / "web/favicon.png", 32, DEFAULT)
    print(f"{len(ICONS)} icons written")


if __name__ == "__main__":
    sys.exit(main())
