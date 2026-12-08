#!/usr/bin/env python3
"""Generate the original illustrations of the LightHouse Church website.

Flat vector scenes in the theme palette (theme.json), written as SVG and
rendered to JPEG by render.js. They are original work made for the project,
with no third-party image or licence involved, and can be replaced at any time
by approved photos of the Church.

Usage: python3 illustrations.py <output-folder>
"""

import random
import sys
from pathlib import Path

NAVY = "#12263A"
NAVY_2 = "#1C3A57"
NAVY_3 = "#2B4E70"
AMBER = "#E0A23A"
AMBER_2 = "#8A5A12"
CREAM = "#FBF8F2"
SAND = "#F1EADF"
MIST = "#C9D3DE"


def svg(width, height, body, defs=""):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}"><defs>{defs}</defs>{body}</svg>'
    )


def stars(rng, width, height, count, max_y):
    out = []
    for _ in range(count):
        x, y = rng.uniform(0, width), rng.uniform(0, max_y)
        r = rng.choice([0.8, 1.1, 1.4, 2.0])
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="{CREAM}" opacity="{rng.uniform(0.35, 0.95):.2f}"/>')
    return "".join(out)


def waves(rng, width, top, rows, colour, opacity):
    out = []
    for i in range(rows):
        y = top + i * 26 + rng.uniform(-4, 4)
        x = rng.uniform(-200, 0)
        while x < width:
            length = rng.uniform(60, 180)
            out.append(
                f'<rect x="{x:.0f}" y="{y:.0f}" width="{length:.0f}" height="3" rx="1.5" '
                f'fill="{colour}" opacity="{opacity * rng.uniform(0.4, 1):.2f}"/>'
            )
            x += length + rng.uniform(40, 160)
    return "".join(out)


def lighthouse_night(rng):
    w, h = 1920, 1080
    defs = (
        f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0B1A29"/>'
        f'<stop offset="0.7" stop-color="{NAVY_2}"/><stop offset="1" stop-color="{NAVY_3}"/></linearGradient>'
        f'<linearGradient id="beamL" x1="1" y1="0" x2="0" y2="0"><stop offset="0" stop-color="{AMBER}" stop-opacity="0.55"/>'
        f'<stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></linearGradient>'
        f'<linearGradient id="beamR" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{AMBER}" stop-opacity="0.45"/>'
        f'<stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></linearGradient>'
        f'<radialGradient id="halo"><stop offset="0" stop-color="#FFE3A3" stop-opacity="0.9"/>'
        f'<stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></radialGradient>'
    )
    lx, top = 1300, 330
    body = [f'<rect width="{w}" height="{h}" fill="url(#sky)"/>', stars(rng, w, h, 260, 650)]
    body.append(f'<circle cx="330" cy="200" r="58" fill="{SAND}" opacity="0.9"/><circle cx="355" cy="185" r="52" fill="#0E2032"/>')
    body.append(f'<polygon points="{lx},{top + 40} 0,{top - 160} 0,{top + 260}" fill="url(#beamL)"/>')
    body.append(f'<polygon points="{lx},{top + 40} {w},{top - 60} {w},{top + 150}" fill="url(#beamR)"/>')
    body.append(f'<circle cx="{lx}" cy="{top + 40}" r="170" fill="url(#halo)"/>')
    # Sea and rocks.
    body.append(f'<rect y="760" width="{w}" height="320" fill="#0F2335"/>')
    body.append(waves(rng, w, 790, 11, MIST, 0.35))
    body.append(waves(rng, w, 800, 4, AMBER, 0.35))
    body.append(f'<path d="M980 860 Q1080 700 1220 690 L1420 690 Q1560 700 1700 820 L1780 900 L940 900 Z" fill="#0A1724"/>')
    body.append(f'<path d="M1500 760 Q1620 740 1760 830 L1840 900 L1460 900 Z" fill="#081420"/>')
    # Lighthouse tower with stripes.
    body.append(f'<polygon points="{lx - 70},700 {lx + 70},700 {lx + 42},{top + 110} {lx - 42},{top + 110}" fill="{CREAM}"/>')
    for i, y in enumerate([620, 520, 430]):
        body.append(
            f'<polygon points="{lx - 66 + i * 9},{y} {lx + 66 - i * 9},{y} {lx + 61 - i * 9},{y - 40} {lx - 61 + i * 9},{y - 40}" fill="#B84A3A"/>'
        )
    body.append(f'<rect x="{lx - 58}" y="{top + 96}" width="116" height="18" rx="4" fill="{NAVY}"/>')
    body.append(f'<rect x="{lx - 34}" y="{top + 10}" width="68" height="86" rx="6" fill="#FFE3A3"/>')
    body.append(f'<rect x="{lx - 34}" y="{top + 10}" width="68" height="86" rx="6" fill="none" stroke="{NAVY}" stroke-width="6"/>')
    body.append(f'<path d="M{lx - 46} {top + 12} L{lx} {top - 40} L{lx + 46} {top + 12} Z" fill="{NAVY}"/>')
    body.append(f'<rect x="{lx - 18}" y="640" width="36" height="60" rx="18" fill="{NAVY}"/>')
    return svg(w, h, "".join(body), defs)


def dawn_lake(rng):
    w, h = 1920, 1080
    defs = (
        f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{NAVY_2}"/>'
        f'<stop offset="0.45" stop-color="#C77D4A"/><stop offset="0.75" stop-color="{AMBER}"/><stop offset="1" stop-color="#F6D28C"/></linearGradient>'
        f'<radialGradient id="sun"><stop offset="0" stop-color="#FFF1C9"/><stop offset="0.5" stop-color="#FFD98A" stop-opacity="0.8"/>'
        f'<stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></radialGradient>'
        f'<linearGradient id="water" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E9B867"/><stop offset="1" stop-color="{NAVY_2}"/></linearGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="url(#sky)"/>']
    body.append('<circle cx="960" cy="640" r="380" fill="url(#sun)"/><circle cx="960" cy="640" r="95" fill="#FFF4D6"/>')
    body.append(f'<path d="M0 560 Q240 420 470 500 Q640 560 820 470 Q1000 380 1190 480 Q1380 560 1560 450 Q1760 340 1920 430 L1920 660 L0 660 Z" fill="#5C4A63" opacity="0.75"/>')
    body.append(f'<path d="M0 610 Q300 520 560 590 Q760 640 980 580 Q1220 520 1450 600 Q1700 660 1920 580 L1920 670 L0 670 Z" fill="{NAVY_3}"/>')
    body.append(f'<rect y="660" width="{w}" height="420" fill="url(#water)"/>')
    for i in range(16):
        y = 680 + i * 24
        width_ = 420 - i * 18
        body.append(f'<rect x="{960 - width_ / 2:.0f}" y="{y}" width="{width_:.0f}" height="5" rx="2.5" fill="#FFF1C9" opacity="{0.85 - i * 0.045:.2f}"/>')
    body.append(waves(rng, w, 700, 14, NAVY, 0.25))
    # A small boat with two fishers (simple silhouettes).
    body.append(f'<path d="M1380 820 L1600 820 L1560 852 L1420 852 Z" fill="{NAVY}"/>')
    body.append(f'<rect x="1452" y="772" width="14" height="48" rx="6" fill="{NAVY}"/><circle cx="1459" cy="764" r="11" fill="{NAVY}"/>')
    body.append(f'<rect x="1530" y="780" width="14" height="40" rx="6" fill="{NAVY}"/><circle cx="1537" cy="772" r="10" fill="{NAVY}"/>')
    body.append(f'<line x1="1545" y1="790" x2="1640" y2="700" stroke="{NAVY}" stroke-width="5"/>')
    for bx, by in [(420, 300), (470, 330), (520, 290)]:
        body.append(f'<path d="M{bx - 18} {by} q9 -10 18 0 q9 -10 18 0" fill="none" stroke="{NAVY}" stroke-width="4" stroke-linecap="round"/>')
    return svg(w, h, "".join(body), defs)


def bible_light(rng):
    w, h = 1920, 1080
    defs = (
        f'<radialGradient id="glow" cx="0.5" cy="0.55"><stop offset="0" stop-color="#FFE7B0"/>'
        f'<stop offset="0.45" stop-color="{AMBER}" stop-opacity="0.55"/><stop offset="1" stop-color="{NAVY}" stop-opacity="0"/></radialGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="{NAVY}"/>', f'<rect width="{w}" height="{h}" fill="url(#glow)"/>']
    for i in range(18):
        angle = -170 + i * 9.5
        body.append(
            f'<rect x="958" y="0" width="4" height="560" fill="{AMBER}" opacity="0.22" transform="rotate({angle} 960 600)"/>'
        )
    # Table and open book.
    body.append(f'<rect y="790" width="{w}" height="290" fill="#0C1C2C"/><rect y="790" width="{w}" height="10" fill="{AMBER_2}" opacity="0.6"/>')
    body.append(f'<path d="M560 780 Q760 700 960 760 Q1160 700 1360 780 L1360 820 Q1160 750 960 812 Q760 750 560 820 Z" fill="{SAND}"/>')
    body.append(f'<path d="M580 770 Q770 690 960 748 L960 790 Q770 735 580 805 Z" fill="{CREAM}"/>')
    body.append(f'<path d="M1340 770 Q1150 690 960 748 L960 790 Q1150 735 1340 805 Z" fill="{CREAM}"/>')
    for i in range(7):
        y = 735 + i * 9
        body.append(f'<path d="M{640 + i * 4} {y + 18} Q780 {y - 30} {930} {y + 6}" fill="none" stroke="{MIST}" stroke-width="3" opacity="0.8"/>')
        body.append(f'<path d="M{1280 - i * 4} {y + 18} Q1140 {y - 30} {990} {y + 6}" fill="none" stroke="{MIST}" stroke-width="3" opacity="0.8"/>')
    body.append(f'<rect x="955" y="742" width="10" height="70" fill="#B84A3A"/>')
    body.append(stars(rng, w, h, 70, 600))
    return svg(w, h, "".join(body), defs)


def community(rng):
    w, h = 1920, 1080
    defs = (
        f'<radialGradient id="warm" cx="0.5" cy="0.62"><stop offset="0" stop-color="#FFE3A3"/>'
        f'<stop offset="0.5" stop-color="{AMBER}" stop-opacity="0.6"/><stop offset="1" stop-color="{SAND}" stop-opacity="0"/></radialGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="{SAND}"/>', f'<rect width="{w}" height="{h}" fill="url(#warm)"/>']
    palette = [NAVY, NAVY_2, NAVY_3, AMBER_2, "#3E6A8F", "#6B4F2A"]
    people = 13
    for i in range(people):
        t = i / (people - 1)
        x = 260 + t * 1400
        depth = 1 - abs(t - 0.5) * 2
        scale = 0.85 + 0.35 * depth
        base = 980 - 90 * depth
        colour = palette[i % len(palette)]
        bw, bh = 150 * scale, 300 * scale
        body.append(f'<rect x="{x - bw / 2:.0f}" y="{base - bh:.0f}" width="{bw:.0f}" height="{bh + 200:.0f}" rx="{bw / 2:.0f}" fill="{colour}"/>')
        body.append(f'<circle cx="{x:.0f}" cy="{base - bh - 62 * scale:.0f}" r="{52 * scale:.0f}" fill="{colour}"/>')
    # Joined hands line and a small flame in the middle.
    body.append(f'<path d="M300 760 Q960 640 1620 760" fill="none" stroke="{CREAM}" stroke-width="10" stroke-linecap="round" opacity="0.85"/>')
    body.append(f'<path d="M960 520 C930 470 950 430 960 400 C975 440 1000 470 960 520 Z" fill="{AMBER}"/>')
    body.append(f'<path d="M960 510 C945 480 955 460 960 445 C968 465 980 485 960 510 Z" fill="#FFF1C9"/>')
    return svg(w, h, "".join(body), defs)


def city_hills(rng):
    w, h = 1920, 1080
    defs = (
        f'<linearGradient id="dusk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{NAVY}"/>'
        f'<stop offset="0.6" stop-color="{NAVY_3}"/><stop offset="1" stop-color="#B9785A"/></linearGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="url(#dusk)"/>', stars(rng, w, h, 120, 420)]
    body.append(f'<path d="M0 520 Q300 380 620 470 Q900 540 1200 430 Q1500 330 1920 460 L1920 1080 L0 1080 Z" fill="#2E4258"/>')
    body.append(f'<path d="M0 640 Q400 560 820 620 Q1250 680 1920 590 L1920 1080 L0 1080 Z" fill="#1E3247"/>')
    x = 0
    while x < w:
        bw = rng.uniform(50, 120)
        bh = rng.uniform(70, 230)
        y = 860 - bh
        body.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{bw:.0f}" height="{bh + 300:.0f}" fill="{NAVY}"/>')
        for wy in range(int(y) + 16, 840, 30):
            for wx in range(int(x) + 10, int(x + bw) - 14, 24):
                if rng.random() < 0.4:
                    body.append(f'<rect x="{wx}" y="{wy}" width="10" height="14" fill="#FFD98A" opacity="{rng.uniform(0.6, 1):.2f}"/>')
        x += bw + rng.uniform(4, 20)
    body.append(f'<rect y="860" width="{w}" height="220" fill="#0C1C2C"/>')
    body.append(waves(rng, w, 885, 7, AMBER, 0.3))
    return svg(w, h, "".join(body), defs)


def lamp(rng):
    w, h = 1920, 1080
    defs = (
        f'<radialGradient id="glow" cx="0.5" cy="0.45"><stop offset="0" stop-color="#FFE7B0"/>'
        f'<stop offset="0.35" stop-color="{AMBER}" stop-opacity="0.45"/><stop offset="1" stop-color="{NAVY}" stop-opacity="0"/></radialGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="{NAVY_2}"/>', f'<rect width="{w}" height="{h}" fill="url(#glow)"/>']
    # Oil lamp.
    body.append(f'<path d="M760 700 Q960 600 1160 700 Q1120 790 960 800 Q800 790 760 700 Z" fill="{AMBER_2}"/>')
    body.append(f'<path d="M1150 690 Q1240 660 1270 610 Q1250 690 1170 720 Z" fill="{AMBER_2}"/>')
    body.append(f'<path d="M760 700 Q700 690 680 650 Q720 650 770 680 Z" fill="{AMBER_2}"/>')
    body.append(f'<ellipse cx="960" cy="690" rx="70" ry="16" fill="#5E3C0B"/>')
    body.append(f'<path d="M1270 600 C1225 520 1255 450 1275 400 C1300 460 1335 520 1270 600 Z" fill="{AMBER}"/>')
    body.append(f'<path d="M1272 585 C1250 540 1262 505 1275 475 C1288 510 1305 545 1272 585 Z" fill="#FFF1C9"/>')
    body.append(f'<rect x="700" y="800" width="520" height="16" rx="8" fill="#0C1C2C" opacity="0.6"/>')
    for i in range(40):
        x, y = rng.uniform(1100, 1450), rng.uniform(250, 600)
        body.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rng.uniform(1.5, 4):.1f}" fill="#FFE3A3" opacity="{rng.uniform(0.2, 0.7):.2f}"/>')
    return svg(w, h, "".join(body), defs)


def mosaic(rng):
    w, h = 1920, 1080
    body = [f'<rect width="{w}" height="{h}" fill="{SAND}"/>']
    tiles = [NAVY, NAVY_2, NAVY_3, AMBER, AMBER_2, MIST, "#B84A3A", "#3E6A8F"]
    cols, rows, gap = 6, 4, 22
    tw = (w - gap * (cols + 1)) / cols
    th = (h - gap * (rows + 1)) / rows
    for r in range(rows):
        for c in range(cols):
            x, y = gap + c * (tw + gap), gap + r * (th + gap)
            colour = rng.choice(tiles)
            body.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{tw:.0f}" height="{th:.0f}" rx="14" fill="{colour}"/>')
            kind = rng.randrange(4)
            cx, cy = x + tw / 2, y + th / 2
            light = CREAM if colour not in (MIST, AMBER) else NAVY
            if kind == 0:
                body.append(f'<circle cx="{cx + tw * 0.22:.0f}" cy="{cy - th * 0.18:.0f}" r="{th * 0.12:.0f}" fill="{light}" opacity="0.85"/>')
                body.append(f'<path d="M{x:.0f} {y + th:.0f} L{x + tw * 0.35:.0f} {cy:.0f} L{x + tw * 0.6:.0f} {y + th * 0.72:.0f} L{x + tw * 0.8:.0f} {cy + 10:.0f} L{x + tw:.0f} {y + th:.0f} Z" fill="{light}" opacity="0.35"/>')
            elif kind == 1:
                for k in range(3):
                    px = x + tw * (0.3 + 0.2 * k)
                    body.append(f'<circle cx="{px:.0f}" cy="{cy - 18:.0f}" r="16" fill="{light}" opacity="0.8"/>')
                    body.append(f'<rect x="{px - 20:.0f}" y="{cy:.0f}" width="40" height="{th * 0.4:.0f}" rx="20" fill="{light}" opacity="0.8"/>')
            elif kind == 2:
                body.append(f'<path d="M{cx:.0f} {cy - 50:.0f} C{cx - 22:.0f} {cy - 10:.0f} {cx - 10:.0f} {cy + 25:.0f} {cx:.0f} {cy + 40:.0f} C{cx + 10:.0f} {cy + 25:.0f} {cx + 22:.0f} {cy - 10:.0f} {cx:.0f} {cy - 50:.0f} Z" fill="{light}" opacity="0.85"/>')
            else:
                body.append(f'<rect x="{cx - 60:.0f}" y="{cy - 30:.0f}" width="120" height="60" rx="6" fill="{light}" opacity="0.7"/>')
                body.append(f'<line x1="{cx:.0f}" y1="{cy - 30:.0f}" x2="{cx:.0f}" y2="{cy + 30:.0f}" stroke="{colour}" stroke-width="4"/>')
    return svg(w, h, "".join(body))


def worship(rng):
    w, h = 1600, 1066
    defs = (
        f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F6D28C"/>'
        f'<stop offset="1" stop-color="{SAND}"/></linearGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="url(#sky)"/>']
    body.append('<circle cx="1220" cy="260" r="120" fill="#FFF1C9"/>')
    body.append(f'<path d="M0 760 Q400 680 800 740 Q1200 800 1600 700 L1600 1066 L0 1066 Z" fill="#9FB18A"/>')
    body.append(f'<path d="M0 840 Q500 780 900 830 Q1300 880 1600 820 L1600 1066 L0 1066 Z" fill="#6F8A5E"/>')
    # Simple meeting hall with an open door full of light.
    body.append(f'<rect x="520" y="470" width="560" height="360" fill="{CREAM}"/>')
    body.append(f'<polygon points="480,480 800,280 1120,480" fill="{NAVY}"/>')
    body.append(f'<rect x="740" y="620" width="120" height="210" rx="60" fill="{AMBER}"/>')
    for wx in (590, 960):
        body.append(f'<rect x="{wx}" y="560" width="70" height="90" rx="35" fill="#FFE3A3" stroke="{NAVY}" stroke-width="6"/>')
    body.append(f'<polygon points="740,830 860,830 1000,1066 600,1066" fill="#FFE3A3" opacity="0.6"/>')
    return svg(w, h, "".join(body), defs)


def study(rng):
    w, h = 1600, 1066
    body = [f'<rect width="{w}" height="{h}" fill="{NAVY_2}"/>']
    body.append(f'<ellipse cx="800" cy="600" rx="640" ry="300" fill="{AMBER_2}"/>')
    body.append(f'<ellipse cx="800" cy="585" rx="620" ry="285" fill="#A9752A"/>')
    # Books, cups and notebooks seen from above.
    items = [(520, 520, 220, 150, CREAM), (930, 470, 200, 140, SAND), (700, 650, 240, 120, MIST)]
    for x, y, bw, bh, colour in items:
        body.append(f'<rect x="{x}" y="{y}" width="{bw}" height="{bh}" rx="8" fill="{colour}" transform="rotate({rng.uniform(-12, 12):.0f} {x + bw / 2} {y + bh / 2})"/>')
    for cx, cy in [(1180, 650), (420, 680), (1050, 760)]:
        body.append(f'<circle cx="{cx}" cy="{cy}" r="46" fill="{CREAM}"/><circle cx="{cx}" cy="{cy}" r="34" fill="#5E3C0B"/>')
    # Chairs around the table.
    for x, y in [(260, 560), (1340, 560), (800, 930), (560, 300), (1040, 300)]:
        body.append(f'<circle cx="{x}" cy="{y}" r="58" fill="{NAVY}"/><circle cx="{x}" cy="{y}" r="44" fill="{NAVY_3}"/>')
    return svg(w, h, "".join(body))


def children(rng):
    w, h = 1600, 1066
    body = [f'<rect width="{w}" height="{h}" fill="{SAND}"/>']
    # A board with a sun and a small house drawn on it, and children seen from behind.
    body.append(f'<rect x="360" y="150" width="880" height="460" rx="18" fill="{NAVY_2}"/>')
    body.append(f'<rect x="360" y="600" width="880" height="24" rx="6" fill="{AMBER_2}"/>')
    body.append(f'<circle cx="560" cy="300" r="70" fill="none" stroke="{AMBER}" stroke-width="10"/>')
    for i in range(8):
        body.append(f'<rect x="555" y="190" width="10" height="34" rx="5" fill="{AMBER}" transform="rotate({i * 45} 560 300)"/>')
    body.append(f'<polygon points="880,330 980,250 1080,330" fill="none" stroke="{CREAM}" stroke-width="10" stroke-linejoin="round"/>')
    body.append(f'<rect x="900" y="330" width="160" height="140" fill="none" stroke="{CREAM}" stroke-width="10"/>')
    body.append(f'<path d="M420 540 Q600 500 800 540 T1180 540" fill="none" stroke="{MIST}" stroke-width="8" stroke-linecap="round"/>')
    palette = [AMBER, NAVY_3, "#3E6A8F", AMBER_2, NAVY, "#B5562F", "#6F8A5E"]
    for i, x in enumerate(range(240, 1440, 150)):
        s_ = rng.uniform(0.75, 1.05)
        base = 1066
        col = palette[i % len(palette)]
        body.append(f'<rect x="{x - 60 * s_:.0f}" y="{base - 230 * s_:.0f}" width="{120 * s_:.0f}" height="{260 * s_:.0f}" rx="{55 * s_:.0f}" fill="{col}"/>')
        body.append(f'<circle cx="{x}" cy="{base - 280 * s_:.0f}" r="{48 * s_:.0f}" fill="{NAVY}"/>')
    return svg(w, h, "".join(body))


def prayer(rng):
    w, h = 1600, 1066
    defs = (
        f'<radialGradient id="glow" cx="0.5" cy="0.4"><stop offset="0" stop-color="#FFE3A3"/>'
        f'<stop offset="0.6" stop-color="{AMBER}" stop-opacity="0.35"/><stop offset="1" stop-color="{NAVY}" stop-opacity="0"/></radialGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="{NAVY}"/>']
    # A tall window at dawn, its light on the floor, and a seated person with bowed head.
    body.append(f'<rect x="620" y="120" width="360" height="560" rx="180" fill="#F6D28C"/>')
    body.append(f'<rect x="792" y="120" width="16" height="560" fill="{NAVY}"/><rect x="620" y="380" width="360" height="16" fill="{NAVY}"/>')
    body.append(f'<rect width="{w}" height="{h}" fill="url(#glow)"/>')
    body.append(f'<polygon points="620,680 980,680 1240,1066 360,1066" fill="#F6D28C" opacity="0.25"/>')
    body.append(f'<rect x="0" y="680" width="{w}" height="386" fill="{NAVY_2}" opacity="0.7"/>')
    body.append(f'<path d="M700 1066 L700 900 Q700 800 800 790 Q900 800 900 900 L900 1066 Z" fill="{NAVY_3}"/>')
    body.append(f'<circle cx="800" cy="745" r="62" fill="{NAVY_3}"/>')
    body.append(f'<rect x="1100" y="900" width="200" height="30" rx="6" fill="{AMBER_2}"/><rect x="1110" y="880" width="180" height="24" rx="4" fill="{CREAM}"/>')
    return svg(w, h, "".join(body), defs)


def praise(rng):
    w, h = 1600, 1066
    body = [f'<rect width="{w}" height="{h}" fill="{NAVY_2}"/>']
    # Stage with warm lights, music notes and instruments.
    for x in (400, 800, 1200):
        body.append(f'<polygon points="{x - 30},0 {x + 30},0 {x + 260},820 {x - 260},820" fill="#F6D28C" opacity="0.13"/>')
    body.append(f'<rect x="0" y="800" width="{w}" height="266" fill="{NAVY}"/>')
    body.append(f'<rect x="0" y="790" width="{w}" height="20" fill="{AMBER_2}"/>')
    # Guitar.
    body.append(f'<g transform="rotate(-24 520 640)"><ellipse cx="520" cy="700" rx="110" ry="130" fill="{AMBER}"/>'
                f'<ellipse cx="520" cy="580" rx="80" ry="90" fill="{AMBER}"/><circle cx="520" cy="660" r="34" fill="{NAVY}"/>'
                f'<rect x="508" y="300" width="24" height="300" fill="{AMBER_2}"/><rect x="496" y="270" width="48" height="50" rx="8" fill="{AMBER_2}"/></g>')
    # Microphone on a stand.
    body.append(f'<rect x="1046" y="420" width="10" height="380" fill="{MIST}"/><rect x="980" y="790" width="140" height="12" rx="6" fill="{MIST}"/>')
    body.append(f'<rect x="1028" y="350" width="46" height="90" rx="23" fill="{CREAM}"/>')
    # Music notes.
    for x, y, sc in [(760, 300, 1.0), (880, 200, 0.8), (1300, 280, 0.9), (300, 220, 0.7)]:
        body.append(f'<g transform="translate({x} {y}) scale({sc})"><ellipse cx="0" cy="80" rx="34" ry="24" fill="{CREAM}" transform="rotate(-20 0 80)"/>'
                    f'<rect x="26" y="-60" width="10" height="140" fill="{CREAM}"/><path d="M36 -60 Q90 -40 80 20 Q70 -10 36 -20 Z" fill="{CREAM}"/></g>')
    return svg(w, h, "".join(body))


def path_villages(rng):
    w, h = 1600, 1066
    defs = (
        f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{NAVY_3}"/>'
        f'<stop offset="0.55" stop-color="#F6D28C"/><stop offset="1" stop-color="{SAND}"/></linearGradient>'
    )
    body = [f'<rect width="{w}" height="{h}" fill="url(#sky)"/>', '<circle cx="1180" cy="430" r="90" fill="#FFF1C9"/>']
    body.append(f'<path d="M0 520 Q300 420 600 500 Q900 580 1200 470 Q1420 400 1600 460 L1600 1066 L0 1066 Z" fill="#9FB18A"/>')
    body.append(f'<path d="M0 640 Q400 560 800 640 Q1200 720 1600 600 L1600 1066 L0 1066 Z" fill="#6F8A5E"/>')
    # Small houses on the hills.
    for x, y, sc in [(300, 470, 0.7), (420, 455, 0.6), (980, 520, 0.7), (1100, 500, 0.6), (1400, 440, 0.65)]:
        body.append(f'<g transform="translate({x} {y}) scale({sc})"><rect x="-50" y="-60" width="100" height="70" fill="{CREAM}"/>'
                    f'<polygon points="-62,-58 0,-110 62,-58" fill="{AMBER_2}"/><rect x="-12" y="-30" width="24" height="40" fill="{NAVY_2}"/></g>')
    # The road from the foreground to the villages.
    body.append(f'<path d="M560 1066 C640 900 900 860 860 760 C830 690 1000 620 1050 540 L1070 540 C1040 630 880 700 920 770 C980 880 760 930 860 1066 Z" fill="{SAND}"/>')
    for x, y, sc in [(700, 960, 1.0), (790, 930, 0.9)]:
        body.append(f'<g transform="translate({x} {y}) scale({sc})"><rect x="-26" y="-90" width="52" height="110" rx="26" fill="{NAVY}"/><circle cx="0" cy="-120" r="26" fill="{NAVY}"/></g>')
    return svg(w, h, "".join(body), defs)


SCENES = {
    "phare-nuit": lighthouse_night,
    "aube-lac": dawn_lake,
    "bible-lumiere": bible_light,
    "communaute": community,
    "ville-collines": city_hills,
    "lampe": lamp,
    "mosaique": mosaic,
    "culte": worship,
    "etude": study,
    "enfants": children,
    "priere": prayer,
    "louange": praise,
    "chemin": path_villages,
}


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    out.mkdir(parents=True, exist_ok=True)
    for name, scene in SCENES.items():
        (out / f"{name}.svg").write_text(scene(random.Random(name)), encoding="utf-8")
        print(name)


if __name__ == "__main__":
    main()
