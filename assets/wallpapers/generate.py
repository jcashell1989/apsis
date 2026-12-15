#!/usr/bin/env python3
"""
Parametric 4K Wallpaper Generator for the Apsis theme (Dark & Light).

Generates standalone SVGs (apsis-dark.svg, apsis-light.svg) from the locked
OKLCH Georgian Paint (#26352A) + Patina Brass (#A68B58) + Rag Parchment (#F5F0E8)
palette, sourced public-domain engravings (Mylius 1618 Basilica Philosophica +
Andrew Bell 1790s planetary copperplate glyphs), and celestial drafting elements
inspired by linux-antiquity's astronomical blackboard (polar coordinate wheel,
constellations, dotted celestial halo, and engraved eclipse diagram) framed on
a feathered 30/40/30 triptych plate with whisper surface grain and an outer-right
Apsis colophon.

Rasterizes 3840x2160 4K PNGs via headless Chromium for Apsis Quickshell,
greetd greeter, and macOS dynamic HEIC packaging.
"""

from __future__ import annotations

import argparse
import base64
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import html
import math
import os
import random
import shutil
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ENGRAVINGS = HERE.parent / "engravings"
DEFAULT_COLOPHON = "EX LIBRIS: APSIS"


@dataclass(frozen=True)
class Layout:
    name: str
    w: float
    h: float
    px_w: int
    px_h: int
    cx: float
    cy: float
    y_top: float
    y_bot: float
    star_y_min: float
    colophon_tag: str
    const_y_shifts: tuple[float, float, float, float, float, float]
    file_suffix: str

    @property
    def lx(self) -> float:
        return 0.30 * self.w

    @property
    def rx(self) -> float:
        return 0.70 * self.w

    @property
    def polar_cy(self) -> float:
        return self.h - 172.0

    @property
    def eclipse_y(self) -> float:
        return self.h - 84.0


# Central astrolabe scaled cleanly for the 512px (40%) center panel
OUTER_R, MID_R, INNER_R, GLYPH_R = 198.0, 180.0, 162.0, 116.0

LAYOUTS: dict[str, Layout] = {
    "default": Layout(
        name="default",
        w=1280.0,
        h=720.0,
        px_w=3840,
        px_h=2160,
        cx=640.0,
        cy=356.0,
        y_top=52.0,
        y_bot=686.0,
        star_y_min=24.0,
        colophon_tag="4K",
        const_y_shifts=(0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
        file_suffix="",
    ),
    # 14-inch MacBook Pro Liquid Retina XDR (3024x1964, ~1.54:1) with top menu-bar/notch clearance
    "macbook": Layout(
        name="macbook",
        w=1280.0,
        h=1280.0 * 1964.0 / 3024.0,
        px_w=3024,
        px_h=1964,
        cx=640.0,
        cy=432.0,
        y_top=66.0,
        y_bot=(1280.0 * 1964.0 / 3024.0) - 34.0,
        star_y_min=44.0,
        colophon_tag="XDR",
        const_y_shifts=(24.0, 58.0, 28.0, 108.0, 26.0, 72.0),
        file_suffix="-macbook",
    ),
}

HELV = "'Helvetica Neue', Helvetica, 'FreeSans', 'Nimbus Sans', Arial, sans-serif"
SERIF = "'FreeSerif', 'Liberation Serif', Georgia, serif"
SERIF_ITALIC = "'FreeSerifItalic', 'FreeSerif', 'Liberation Serif', Georgia, serif"

THEMES = {
    "dark": {
        "is_light": False,
        "field_bg": "#26352A",
        "field_vig": "#18221A",
        "center_tint": "rgba(18, 28, 21, 0.32)",
        "crease_shadow": "rgba(8, 13, 9, 0.30)",
        "crease_hi": "rgba(232, 224, 210, 0.045)",
        "grain_opacity": "0.028",
        "grain_blend": "overlay",
        "grid": "rgba(166, 139, 88, 0.036)",
        "rule_mid": "rgba(166, 139, 88, 0.28)",
        "rule_soft": "rgba(166, 139, 88, 0.13)",
        "astro_main": "#A68B58",
        "astro_sub": "rgba(166, 139, 88, 0.58)",
        "astro_faint": "rgba(166, 139, 88, 0.16)",
        "glyph_col": "#BFA676",
        "star_bright": "rgba(232, 224, 210, 0.80)",
        "star_mid": "rgba(191, 166, 118, 0.56)",
        "star_dim": "rgba(166, 139, 88, 0.30)",
        "const_line": "rgba(166, 139, 88, 0.32)",
        "const_dot": "rgba(166, 139, 88, 0.40)",
        "chart_line": "rgba(191, 166, 118, 0.48)",
        "chart_faint": "rgba(166, 139, 88, 0.25)",
        "chart_label": "rgba(225, 217, 203, 0.66)",
        "chart_fill": "rgba(216, 208, 193, 0.62)",
        "chart_night": "rgba(20, 30, 22, 0.86)",
        "chart_hatch": "rgba(166, 139, 88, 0.34)",
        "chart_shadow": "rgba(166, 139, 88, 0.14)",
        "spine_ink": "rgba(245, 240, 232, 0.74)",
        "spine_dim": "rgba(166, 139, 88, 0.68)",
        "tint_bg": "0 0 0 0 0.65  0 0 0 0 0.55  0 0 0 0 0.35  0 0 0 1 0",
        "tint_glyph": "0 0 0 0 0.72  0 0 0 0 0.61  0 0 0 0 0.40  0 0 0 1 0",
        "bloom_c_std": "1.5",
        "bloom_c_slope": "0.52",
        "bloom_h_std": "4.8",
        "bloom_h_slope": "0.18",
        "wing_c_std": "1.35",
        "wing_c_slope": "0.48",
        "wing_h_std": "4.8",
        "wing_h_slope": "0.22",
        "chrome_c_std": "1.1",
        "chrome_c_slope": "0.32",
        "chrome_h_std": "3.6",
        "chrome_h_slope": "0.12",
    },
    "light": {
        "is_light": True,
        "field_bg": "#F5F0E8",
        "field_vig": "#EBE4D7",
        "center_tint": "rgba(232, 224, 210, 0.44)",
        "crease_shadow": "rgba(41, 35, 28, 0.095)",
        "crease_hi": "rgba(255, 252, 246, 0.34)",
        "grain_opacity": "0.022",
        "grain_blend": "multiply",
        "grid": "rgba(41, 35, 28, 0.040)",
        "rule_mid": "rgba(41, 35, 28, 0.25)",
        "rule_soft": "rgba(41, 35, 28, 0.12)",
        "astro_main": "#26352A",
        "astro_sub": "rgba(129, 100, 32, 0.70)",
        "astro_faint": "rgba(41, 35, 28, 0.14)",
        "glyph_col": "#26352A",
        "star_bright": "rgba(38, 53, 42, 0.62)",
        "star_mid": "rgba(100, 92, 83, 0.48)",
        "star_dim": "rgba(100, 92, 83, 0.25)",
        "const_line": "rgba(41, 35, 28, 0.22)",
        "const_dot": "rgba(129, 100, 32, 0.34)",
        "chart_line": "rgba(38, 53, 42, 0.36)",
        "chart_faint": "rgba(41, 35, 28, 0.17)",
        "chart_label": "rgba(41, 35, 28, 0.58)",
        "chart_fill": "rgba(245, 240, 232, 0.92)",
        "chart_night": "rgba(38, 53, 42, 0.46)",
        "chart_hatch": "rgba(38, 53, 42, 0.55)",
        "chart_shadow": "rgba(38, 53, 42, 0.10)",
        "spine_ink": "rgba(38, 53, 42, 0.84)",
        "spine_dim": "rgba(100, 92, 83, 0.74)",
        "tint_bg": "0 0 0 0 0.15  0 0 0 0 0.21  0 0 0 0 0.16  0 0 0 1 0",
        "tint_glyph": "0 0 0 0 0.15  0 0 0 0 0.21  0 0 0 0 0.16  0 0 0 1 0",
        "bloom_c_std": "0.8",
        "bloom_c_slope": "0.10",
        "bloom_h_std": "2.2",
        "bloom_h_slope": "0.04",
        "wing_c_std": "0.85",
        "wing_c_slope": "0.16",
        "wing_h_std": "2.8",
        "wing_h_slope": "0.07",
        "chrome_c_std": "0.65",
        "chrome_c_slope": "0.10",
        "chrome_h_std": "2.0",
        "chrome_h_slope": "0.04",
    },
}


def b64_uri(path: Path, mime: str) -> str:
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode("ascii")


def star5(cx: float, cy: float, r_outer: float, rot_deg: float, fill: str) -> str:
    r_inner = r_outer * 0.34
    pts = []
    for i in range(10):
        ang = math.radians(rot_deg + i * 36.0 - 90.0)
        r = r_outer if i % 2 == 0 else r_inner
        pts.append(f"{cx + r * math.cos(ang):.1f},{cy + r * math.sin(ang):.1f}")
    return f'<polygon points="{" ".join(pts)}" fill="{fill}" />'


def bullseye(x: float, y: float, col: str, sub: str) -> str:
    return (
        f'<g transform="translate({x}, {y})">'
        f'<circle cx="0" cy="0" r="8" fill="none" stroke="{col}" stroke-width="0.9" />'
        f'<circle cx="0" cy="0" r="3.2" fill="none" stroke="{sub}" stroke-width="0.8" />'
        f'<circle cx="0" cy="0" r="1.1" fill="{col}" />'
        f'<line x1="-13" y1="0" x2="-4.5" y2="0" stroke="{col}" stroke-width="0.75" />'
        f'<line x1="4.5" y1="0" x2="13" y2="0" stroke="{col}" stroke-width="0.75" />'
        f'<line x1="0" y1="-13" x2="0" y2="-4.5" stroke="{col}" stroke-width="0.75" />'
        f'<line x1="0" y1="4.5" x2="0" y2="13" stroke="{col}" stroke-width="0.75" />'
        f"</g>"
    )


def vector_planetary_glyph(kind: str, col: str) -> str:
    """Precision cubic-Bezier SVG planetary glyphs modeled on Andrew Bell's 1790s copperplate proportions."""
    if kind == "sol":
        return (
            f'<circle cx="0" cy="0" r="6.0" fill="none" stroke="{col}" stroke-width="1.45" />'
            f'<circle cx="0" cy="0" r="1.45" fill="{col}" />'
        )
    if kind == "luna":
        return (
            f'<g transform="translate(-1.3, 0)">'
            f'<path d="M -2.2,-6.5 '
            f'C 3.2,-6.4 6.2,-3.2 6.2,0 '
            f'C 6.2,3.2 3.2,6.4 -2.2,6.5 '
            f'C 1.7,5.2 3.4,2.8 3.4,0 '
            f'C 3.4,-2.8 1.7,-5.2 -2.2,-6.5 Z" fill="{col}" />'
            f'<path d="M -0.4,-5.6 C 3.0,-4.4 4.7,-2.2 4.7,0 C 4.7,2.2 3.0,4.4 -0.4,5.6" '
            f'fill="none" stroke="{col}" stroke-width="0.55" opacity="0.55" />'
            f"</g>"
        )
    if kind == "mars":
        return (
            f'<g transform="translate(-0.8, 0.9)">'
            f'<circle cx="-1.3" cy="1.3" r="5.1" fill="none" stroke="{col}" stroke-width="1.42" />'
            f'<line x1="2.35" y1="-2.35" x2="7.2" y2="-7.2" stroke="{col}" stroke-width="1.35" stroke-linecap="round" />'
            f'<path d="M 3.6,-7.5 L 7.6,-7.6 L 7.5,-3.6 L 6.3,-4.8 L 6.3,-6.3 L 4.8,-6.3 Z" fill="{col}" />'
            f"</g>"
        )
    if kind == "mercury":
        return (
            f'<g transform="translate(0, 0.2)">'
            f'<path d="M -4.3,-9.2 C -3.8,-6.0 -1.9,-4.9 0,-4.9 C 1.9,-4.9 3.8,-6.0 4.3,-9.2" '
            f'fill="none" stroke="{col}" stroke-width="1.32" stroke-linecap="round" />'
            f'<circle cx="0" cy="-0.8" r="4.1" fill="none" stroke="{col}" stroke-width="1.38" />'
            f'<line x1="0" y1="3.3" x2="0" y2="9.3" stroke="{col}" stroke-width="1.35" stroke-linecap="butt" />'
            f'<line x1="-3.3" y1="6.4" x2="3.3" y2="6.4" stroke="{col}" stroke-width="1.25" stroke-linecap="butt" />'
            f'<line x1="-3.3" y1="5.6" x2="-3.3" y2="7.2" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="3.3" y1="5.6" x2="3.3" y2="7.2" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="-1.3" y1="9.3" x2="1.3" y2="9.3" stroke="{col}" stroke-width="0.75" />'
            f"</g>"
        )
    if kind == "jupiter":
        return (
            f'<g transform="translate(-0.3, 0.2)">'
            f'<path d="M -5.4,-3.6 C -5.4,-6.8 -3.0,-8.1 -0.9,-7.4 C 1.0,-6.7 1.2,-4.4 0.1,-2.2 '
            f'C -1.1,0.1 -3.3,1.8 -5.4,2.9 L 5.6,2.9" '
            f'fill="none" stroke="{col}" stroke-width="1.40" stroke-linecap="round" stroke-linejoin="round" />'
            f'<line x1="2.4" y1="-4.8" x2="2.4" y2="7.8" stroke="{col}" stroke-width="1.40" stroke-linecap="butt" />'
            f'<line x1="1.1" y1="-4.8" x2="3.7" y2="-4.8" stroke="{col}" stroke-width="0.75" />'
            f'<line x1="1.0" y1="7.8" x2="3.8" y2="7.8" stroke="{col}" stroke-width="0.75" />'
            f'<line x1="5.6" y1="1.9" x2="5.6" y2="3.9" stroke="{col}" stroke-width="0.75" />'
            f"</g>"
        )
    if kind == "venus":
        return (
            f'<g transform="translate(0, 0.2)">'
            f'<circle cx="0" cy="-2.6" r="4.6" fill="none" stroke="{col}" stroke-width="1.42" />'
            f'<line x1="0" y1="2.0" x2="0" y2="8.8" stroke="{col}" stroke-width="1.38" stroke-linecap="butt" />'
            f'<line x1="-3.6" y1="5.6" x2="3.6" y2="5.6" stroke="{col}" stroke-width="1.28" stroke-linecap="butt" />'
            f'<line x1="-3.6" y1="4.8" x2="-3.6" y2="6.4" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="3.6" y1="4.8" x2="3.6" y2="6.4" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="-1.4" y1="8.8" x2="1.4" y2="8.8" stroke="{col}" stroke-width="0.75" />'
            f"</g>"
        )
    if kind == "saturn":
        return (
            f'<g transform="translate(0.2, 0.2)">'
            f'<line x1="-2.2" y1="-8.2" x2="-2.2" y2="5.2" stroke="{col}" stroke-width="1.42" stroke-linecap="butt" />'
            f'<line x1="-5.6" y1="-5.2" x2="1.4" y2="-5.2" stroke="{col}" stroke-width="1.32" stroke-linecap="butt" />'
            f'<line x1="-3.5" y1="-8.2" x2="-0.9" y2="-8.2" stroke="{col}" stroke-width="0.75" />'
            f'<line x1="-5.6" y1="-6.0" x2="-5.6" y2="-4.4" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="1.4" y1="-6.0" x2="1.4" y2="-4.4" stroke="{col}" stroke-width="0.7" />'
            f'<line x1="-3.5" y1="5.2" x2="-0.9" y2="5.2" stroke="{col}" stroke-width="0.7" />'
            f'<path d="M -2.2,-0.6 C 1.0,-2.6 3.9,-1.0 3.7,2.4 C 3.5,5.0 4.3,6.8 6.0,7.4" '
            f'fill="none" stroke="{col}" stroke-width="1.42" stroke-linecap="round" />'
            f"</g>"
        )
    raise ValueError(f"Unknown planetary glyph: {kind}")


def build_polar_wheel(cx: float, cy: float, radius: float, p: dict[str, object]) -> str:
    """Bottom-left polar celestial coordinate wheel inspired by linux-antiquity's oc_the_blackboard."""
    out = [f'<g transform="translate({cx:.1f}, {cy:.1f})">']
    for frac, sw, stroke, dash in [
        (1.00, 0.85, p["chart_line"], None),
        (0.84, 0.65, p["chart_faint"], None),
        (0.76, 0.85, p["chart_line"], "1.2 4.2"),
        (0.60, 0.55, p["chart_faint"], None),
        (0.38, 0.55, p["chart_faint"], None),
        (0.18, 0.55, p["chart_faint"], None),
    ]:
        da = f' stroke-dasharray="{dash}"' if dash else ""
        out.append(
            f'<circle cx="0" cy="0" r="{radius * frac:.1f}" fill="none" '
            f'stroke="{stroke}" stroke-width="{sw}"{da} />'
        )
    for i in range(16):
        ang = math.radians(i * 22.5)
        is_card = (i % 4) == 0
        r_start = radius * (0.06 if is_card else 0.18)
        r_end = radius * (1.035 if is_card else 1.0)
        sw = 0.72 if is_card else 0.45
        stroke = p["chart_line"] if is_card else p["chart_faint"]
        out.append(
            f'<line x1="{r_start * math.cos(ang):.1f}" y1="{r_start * math.sin(ang):.1f}" '
            f'x2="{r_end * math.cos(ang):.1f}" y2="{r_end * math.sin(ang):.1f}" '
            f'stroke="{stroke}" stroke-width="{sw}" />'
        )
    out.append(
        f'<circle cx="0" cy="0" r="5.2" fill="{p["chart_night"] if p["is_light"] else p["chart_fill"]}" '
        f'stroke="{p["chart_line"]}" stroke-width="0.7" />'
    )
    out.append(f'<circle cx="0" cy="0" r="1.4" fill="{p["field_bg"]}" />')

    labels = [
        (0, "0°", 0),
        (45, "45°", 45),
        (90, "90°s", 0),
        (135, "135°", -45),
        (180, "180°", 0),
        (225, "225°", 45),
        (270, "270°", 0),
        (315, "315°", -45),
    ]
    for deg, txt, rot in labels:
        ang = math.radians(-deg)
        lr = radius + (12.0 if deg in (0, 180) else 10.5)
        lx, ly = lr * math.cos(ang), lr * math.sin(ang)
        out.append(
            f'<text x="0" y="0" transform="translate({lx:.1f}, {ly:.1f}) rotate({rot:.1f})" '
            f'text-anchor="middle" dominant-baseline="central" fill="{p["chart_label"]}" '
            f'font-family="{SERIF_ITALIC}" font-style="italic" font-size="7.8" letter-spacing="0.35">{txt}</text>'
        )
    out.append("</g>")
    return "".join(out)


def build_eclipse_diagram(x: float, y: float, p: dict[str, object]) -> str:
    """Hand-engraved bottom-right eclipse / shadow-cone diagram with crescent terminator and hatched night side."""
    mx = x + 64.0
    tx = x + 162.0
    mr = 4.8
    tr = 11.8
    out = ["<g>"]
    for dy in (-4.8, -2.4, 0.0, 2.4, 4.8):
        out.append(
            f'<line x1="{x:.1f}" y1="{y + dy:.1f}" x2="{mx - mr - 2.2:.1f}" y2="{y + dy:.1f}" '
            f'stroke="{p["chart_line"]}" stroke-width="0.55" />'
        )
    out.append(
        f'<polygon points="{mx:.1f},{y - mr:.1f} {tx:.1f},{y - tr - 3:.1f} '
        f'{tx:.1f},{y + tr + 3:.1f} {mx:.1f},{y + mr:.1f}" fill="{p["chart_shadow"]}" />'
    )
    out.append(
        f'<line x1="{mx:.1f}" y1="{y - mr:.1f}" x2="{tx + tr + 6:.1f}" y2="{y - tr - 4:.1f}" '
        f'stroke="{p["chart_faint"]}" stroke-width="0.55" />'
    )
    out.append(
        f'<line x1="{mx:.1f}" y1="{y + mr:.1f}" x2="{tx + tr + 6:.1f}" y2="{y + tr + 4:.1f}" '
        f'stroke="{p["chart_faint"]}" stroke-width="0.55" />'
    )
    out.append(
        f'<line x1="{mx:.1f}" y1="{y - mr:.1f}" x2="{tx:.1f}" y2="{y + tr * 0.45:.1f}" '
        f'stroke="{p["chart_faint"]}" stroke-width="0.45" stroke-dasharray="2 3" />'
    )
    out.append(
        f'<line x1="{mx:.1f}" y1="{y + mr:.1f}" x2="{tx:.1f}" y2="{y - tr * 0.45:.1f}" '
        f'stroke="{p["chart_faint"]}" stroke-width="0.45" stroke-dasharray="2 3" />'
    )

    # Small occluding moon: lit left hemisphere + dark right hemisphere
    out.append(
        f'<circle cx="{mx:.1f}" cy="{y:.1f}" r="{mr + 3.0:.1f}" fill="none" stroke="{p["chart_faint"]}" stroke-width="0.5" />'
    )
    out.append(f'<circle cx="{mx:.1f}" cy="{y:.1f}" r="{mr:.1f}" fill="{p["chart_night"]}" />')
    out.append(
        f'<path d="M {mx:.1f},{y - mr:.1f} A {mr:.1f},{mr:.1f} 0 0,0 {mx:.1f},{y + mr:.1f} Z" '
        f'fill="{p["chart_fill"]}" />'
    )
    out.append(
        f'<circle cx="{mx:.1f}" cy="{y:.1f}" r="{mr:.1f}" fill="none" stroke="{p["chart_line"]}" stroke-width="0.7" />'
    )

    # Terra: concentric halo + copperplate diagonal hatching on night side + crisp lit left crescent
    out.append(
        f'<circle cx="{tx:.1f}" cy="{y:.1f}" r="{tr + 5.2:.1f}" fill="none" stroke="{p["chart_faint"]}" stroke-width="0.5" />'
    )
    out.append(f'<circle cx="{tx:.1f}" cy="{y:.1f}" r="{tr:.1f}" fill="{p["chart_night"]}" />')
    out.append('<g clip-path="url(#terraNightClip)">')
    for offset in range(-18, 22, 3):
        out.append(
            f'<line x1="{tx - 2 + offset:.1f}" y1="{y - tr - 2:.1f}" '
            f'x2="{tx - 12 + offset:.1f}" y2="{y + tr + 2:.1f}" '
            f'stroke="{p["chart_hatch"]}" stroke-width="0.48" />'
        )
    out.append("</g>")
    crescent_d = (
        f"M {tx:.1f},{y - tr:.1f} "
        f"A {tr:.1f},{tr:.1f} 0 0,0 {tx:.1f},{y + tr:.1f} "
        f"A {tr * 0.28:.1f},{tr:.1f} 0 0,1 {tx:.1f},{y - tr:.1f} Z"
    )
    out.append(f'<path d="{crescent_d}" fill="{p["field_bg"]}" />')
    out.append(f'<path d="{crescent_d}" fill="{p["chart_fill"]}" />')
    out.append(
        f'<path d="M {tx:.1f},{y - tr:.1f} A {tr * 0.28:.1f},{tr:.1f} 0 0,0 {tx:.1f},{y + tr:.1f}" '
        f'fill="none" stroke="{p["chart_line"]}" stroke-width="0.55" />'
    )
    out.append(
        f'<circle cx="{tx:.1f}" cy="{y:.1f}" r="{tr:.1f}" fill="none" stroke="{p["chart_line"]}" stroke-width="0.85" />'
    )
    out.append("</g>")
    return "".join(out)


def build_starfield_and_constellations(p: dict[str, object], lay: Layout) -> str:
    """Antique 5-pointed starfield, constellation sightlines, and catalog labels."""
    out = ["<g>"]
    right_shift = -34.0
    s0, s1, s2, s3, s4, s5 = lay.const_y_shifts
    constellations = [
        # Upper-left constellation (HD 22518 / shakh)
        (
            [
                (118, 52 + s0, 6.2, 12, "HD 22518"),
                (176, 86 + s0, 3.8, 35, None),
                (128, 124 + s0, 3.0, 5, None),
                (224, 108 + s0, 4.4, 22, "shakh"),
                (260, 62 + s0, 2.8, 48, None),
            ],
            [(0, 1, False), (0, 2, False), (1, 3, True), (3, 4, False)],
        ),
        # Mid-left constellation (NGC-5325 / sagittae α / yuyu)
        (
            [
                (112, 206 + s1, 4.0, 18, "NGC-5325"),
                (160, 260 + s1, 3.0, 42, None),
                (136, 326 + s1, 4.8, 8, "sagittae α"),
                (204, 344 + s1, 3.2, 30, None),
                (262, 294 + s1, 5.4, 24, "yuyu"),
                (312, 336 + s1, 3.4, 14, None),
                (332, 248 + s1, 4.2, 52, None),
            ],
            [(0, 1, True), (1, 2, False), (2, 3, False), (3, 4, False), (4, 5, True), (4, 6, False)],
        ),
        # Upper-center flanking stars (WASP-512)
        (
            [
                (452, 66 + s2, 7.2, 16, "WASP-512"),
                (520, 114 + s2, 3.8, 33, None),
                (638, 46 + s2, 3.2, 10, None),
                (776, 48 + s2, 8.2, 20, None),
                (724, 98 + s2, 4.0, 44, None),
            ],
            [(0, 1, False), (1, 2, True), (3, 4, False), (2, 4, True)],
        ),
        # Lower-center sparse southern stars (sirius / vega)
        (
            [
                (486, 648 + s3, 5.2, 14, "sirius"),
                (550, 614 + s3, 3.2, 36, None),
                (788, 622 + s3, 6.0, 28, "vega"),
                (840, 582 + s3, 3.6, 8, None),
            ],
            [(0, 1, False), (2, 3, False)],
        ),
        # Upper-right constellation (zunub / HD 15239 / kaus)
        (
            [
                (944 + right_shift * 0.2, 86 + s4, 5.4, 26, "zunub"),
                (990 + right_shift * 0.3, 52 + s4, 3.6, 12, None),
                (1054 + right_shift * 0.5, 92 + s4, 3.2, 40, None),
                (1118 + right_shift * 0.7, 56 + s4, 5.0, 18, "HD 15239"),
                (1172 + right_shift, 106 + s4, 6.4, 31, None),
                (1062 + right_shift * 0.6, 178 + s4, 6.2, 10, "kaus"),
                (994 + right_shift * 0.4, 224 + s4, 3.8, 45, None),
            ],
            [(0, 1, False), (1, 2, True), (2, 3, False), (3, 4, False), (2, 5, False), (5, 6, False)],
        ),
        # Mid/lower-right constellation (proxima α2 / altair)
        (
            [
                (1088 + right_shift * 0.7, 274 + s5, 5.0, 15, "proxima α2"),
                (1024 + right_shift * 0.5, 344 + s5, 3.4, 37, None),
                (956 + right_shift * 0.2, 412 + s5, 5.8, 22, "altair"),
                (1004 + right_shift * 0.4, 466 + s5, 3.6, 50, None),
                (1076 + right_shift * 0.6, 448 + s5, 4.4, 12, None),
                (1144 + right_shift * 0.9, 514 + s5, 5.0, 28, None),
            ],
            [(0, 1, True), (1, 2, False), (2, 3, False), (3, 4, False), (4, 5, True)],
        ),
    ]

    for nodes, edges in constellations:
        for i, j, is_dot in edges:
            x1, y1 = nodes[i][0], nodes[i][1]
            x2, y2 = nodes[j][0], nodes[j][1]
            da = ' stroke-dasharray="1.4 3.4"' if is_dot else ""
            col = p["const_dot"] if is_dot else p["const_line"]
            out.append(
                f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
                f'stroke="{col}" stroke-width="0.65"{da} />'
            )
        for nx, ny, nr, rot, lbl in nodes:
            fill = p["star_bright"] if nr >= 4.8 else p["star_mid"]
            out.append(star5(nx, ny, nr, rot, fill))
            if lbl:
                out.append(
                    f'<text x="{nx + nr + 4.5:.1f}" y="{ny + 2.5:.1f}" fill="{p["chart_label"]}" '
                    f'font-family="{SERIF}" font-size="6.8" letter-spacing="0.3">{lbl}</text>'
                )

    rng = random.Random(197407)
    for _ in range(135):
        sx = rng.uniform(24, lay.w - 24)
        sy = rng.uniform(lay.star_y_min, lay.h - 24)
        if math.hypot(sx - lay.cx, sy - lay.cy) < OUTER_R + 34:
            continue
        if math.hypot(sx - 162.0, sy - lay.polar_cy) < 126.0:
            continue
        if 965.0 <= sx <= 1175.0 and (lay.eclipse_y - 31.0) <= sy <= (lay.eclipse_y + 29.0):
            continue
        if sx > 1205:
            continue
        if (sx < 62 or sx > lay.w - 62) and (sy < (lay.y_top + 28.0) or sy > lay.h - 62):
            continue
        sr = rng.choice([1.4, 1.7, 2.0, 2.4, 2.9, 3.5])
        rot = rng.uniform(0, 72)
        fill = p["star_mid"] if sr >= 2.8 else p["star_dim"]
        out.append(star5(sx, sy, sr, rot, fill))

    out.append("</g>")
    return "".join(out)


def build_svg(
    mode: str,
    embed_fonts: bool = False,
    lay: Layout = LAYOUTS["default"],
    colophon: str = DEFAULT_COLOPHON,
) -> str:
    p = THEMES[mode]
    basilica = b64_uri(ENGRAVINGS / "basilica_wide_alpha.png", "image/png")
    kinds = ["sol", "luna", "mars", "mercury", "jupiter", "venus", "saturn"]
    w, h, cx, cy, lx, rx = lay.w, lay.h, lay.cx, lay.cy, lay.lx, lay.rx
    dy_center = cy - 356.0
    colophon_y = lay.y_top + 40.0
    colophon_dot_y = (lay.y_bot - 42.0) - colophon_y

    def find_freefont(filename: str, fc_query: str) -> Path | None:
        env_dir = os.environ.get("APSIS_FREEFONT_DIR")
        if env_dir:
            candidate = Path(env_dir) / filename
            if candidate.exists():
                return candidate
        for base in (
            Path("/usr/share/fonts/truetype/freefont"),
            Path("/usr/share/fonts/gnu-free"),
            Path("/usr/share/fonts/TTF"),
        ):
            candidate = base / filename
            if candidate.exists():
                return candidate
        fc_match = shutil.which("fc-match")
        if fc_match:
            try:
                out = subprocess.check_output(
                    [fc_match, "-f", "%{file}", fc_query],
                    text=True,
                    stderr=subprocess.DEVNULL,
                ).strip()
                if out and Path(out).exists():
                    return Path(out)
            except subprocess.SubprocessError:
                pass
        return None

    font_css = ""
    if embed_fonts:
        reg = find_freefont("FreeSans.ttf", "FreeSans:style=Regular")
        bld = find_freefont("FreeSansBold.ttf", "FreeSans:style=Bold")
        srf = find_freefont("FreeSerif.ttf", "FreeSerif:style=Regular")
        srf_it = find_freefont("FreeSerifItalic.ttf", "FreeSerif:style=Italic")
        if reg and bld:
            pieces = [
                f"@font-face{{font-family:'FreeSans';src:url('{b64_uri(reg, 'font/ttf')}') format('truetype');font-weight:400;}}",
                f"@font-face{{font-family:'FreeSans';src:url('{b64_uri(bld, 'font/ttf')}') format('truetype');font-weight:700;}}",
            ]
            if srf:
                pieces.append(
                    f"@font-face{{font-family:'FreeSerif';src:url('{b64_uri(srf, 'font/ttf')}') format('truetype');font-weight:400;}}"
                )
            if srf_it:
                pieces.append(
                    f"@font-face{{font-family:'FreeSerifItalic';src:url('{b64_uri(srf_it, 'font/ttf')}') format('truetype');font-weight:400;font-style:italic;}}"
                )
            font_css = "<style>" + "".join(pieces) + "</style>"

    ruler_ticks = []
    tick_start = int(round(lay.y_top))
    tick_end = int(round(lay.y_bot - 17))
    for y in range(tick_start, tick_end, 24):
        maj = ((y - tick_start) % 96) == 0
        ln = 6.5 if maj else 3.0
        sw = 0.85 if maj else 0.55
        ruler_ticks.append(
            f'<line x1="{lx:.1f}" y1="{y}" x2="{lx + ln:.1f}" y2="{y}" stroke="{p["rule_mid"]}" stroke-width="{sw}" />'
        )
        ruler_ticks.append(
            f'<line x1="{rx - ln:.1f}" y1="{y}" x2="{rx:.1f}" y2="{y}" stroke="{p["rule_mid"]}" stroke-width="{sw}" />'
        )

    ticks = []
    for deg in range(0, 360, 5):
        rad = math.radians(deg - 90)
        is_card = (deg % 90) == 0
        is_maj = (deg % 15) == 0
        r2 = OUTER_R - (11.0 if is_card else (7.8 if is_maj else 4.2))
        x1, y1 = cx + OUTER_R * math.cos(rad), cy + OUTER_R * math.sin(rad)
        x2, y2 = cx + r2 * math.cos(rad), cy + r2 * math.sin(rad)
        col = p["astro_main"] if is_maj else p["astro_sub"]
        sw = 1.25 if is_card else (0.85 if is_maj else 0.5)
        ticks.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{col}" stroke-width="{sw}" />')
        if deg % 30 == 0:
            lr = OUTER_R + 12.2
            tlx, tly = cx + lr * math.cos(rad), cy + lr * math.sin(rad)
            ticks.append(
                f'<text x="{tlx:.1f}" y="{tly:.1f}" text-anchor="middle" dominant-baseline="central" '
                f'fill="{p["astro_sub"]}" font-family="{SERIF_ITALIC}" font-style="italic" '
                f'font-size="8.6" letter-spacing="0.4">{deg:03d}°</text>'
            )

    pts = []
    for i in range(7):
        a = math.radians(-90 + i * (360.0 / 7.0))
        pts.append((cx + INNER_R * math.cos(a), cy + INNER_R * math.sin(a), cx + GLYPH_R * math.cos(a), cy + GLYPH_R * math.sin(a)))

    star3, star2, meds = [], [], []
    for i in range(7):
        ax, ay, gx, gy = pts[i]
        bx, by, _, _ = pts[(i + 3) % 7]
        cx2, cy2, _, _ = pts[(i + 2) % 7]
        star3.append(f'<line x1="{ax:.1f}" y1="{ay:.1f}" x2="{bx:.1f}" y2="{by:.1f}" />')
        star2.append(f'<line x1="{ax:.1f}" y1="{ay:.1f}" x2="{cx2:.1f}" y2="{cy2:.1f}" />')
        meds.append(
            f'<g transform="translate({gx:.1f}, {gy:.1f})">'
            f'<circle cx="0" cy="0" r="15.2" fill="{p["field_bg"]}" opacity="0.94" stroke="{p["astro_main"]}" stroke-width="1" />'
            f'<circle cx="0" cy="0" r="12.8" fill="none" stroke="{p["astro_sub"]}" stroke-width="0.5" />'
            f'{vector_planetary_glyph(kinds[i], p["glyph_col"])}'
            f"</g>"
        )

    top_left_arc = (
        f"<g>"
        f'<circle cx="0" cy="0" r="146" fill="none" stroke="{p["chart_faint"]}" stroke-width="0.75" />'
        f'<circle cx="0" cy="0" r="120" fill="none" stroke="{p["chart_faint"]}" stroke-width="0.55" stroke-dasharray="1.5 4.5" />'
        f"</g>"
    )
    polar = build_polar_wheel(162.0, lay.polar_cy, 106.0, p)
    eclipse = build_eclipse_diagram(982.0, lay.eclipse_y, p)
    stars = build_starfield_and_constellations(p, lay)
    dotted_halo = (
        f'<circle cx="{cx}" cy="{cy}" r="{OUTER_R + 24.5:.1f}" fill="none" '
        f'stroke="{p["chart_line"]}" stroke-width="0.8" stroke-dasharray="1.3 5.2" />'
    )

    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:g} {h:.4f}" width="{lay.px_w}" height="{lay.px_h}">
  <defs>
    {font_css}
    <radialGradient id="bg" cx="50%" cy="49%" r="68%">
      <stop offset="0%" stop-color="{p["field_bg"]}" />
      <stop offset="100%" stop-color="{p["field_vig"]}" />
    </radialGradient>
    <pattern id="grid" width="32" height="32" patternUnits="userSpaceOnUse">
      <path d="M 32 0 L 0 0 0 32" fill="none" stroke="{p["grid"]}" stroke-width="0.75" />
    </pattern>
    <linearGradient id="creaseLShadow" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{p["crease_shadow"]}" />
      <stop offset="100%" stop-color="{p["crease_shadow"]}" stop-opacity="0" />
    </linearGradient>
    <linearGradient id="creaseLHi" x1="1" y1="0" x2="0" y2="0">
      <stop offset="0%" stop-color="{p["crease_hi"]}" />
      <stop offset="100%" stop-color="{p["crease_hi"]}" stop-opacity="0" />
    </linearGradient>
    <linearGradient id="creaseRShadow" x1="1" y1="0" x2="0" y2="0">
      <stop offset="0%" stop-color="{p["crease_shadow"]}" />
      <stop offset="100%" stop-color="{p["crease_shadow"]}" stop-opacity="0" />
    </linearGradient>
    <linearGradient id="creaseRHi" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{p["crease_hi"]}" />
      <stop offset="100%" stop-color="{p["crease_hi"]}" stop-opacity="0" />
    </linearGradient>
    <filter id="paperGrain" x="0%" y="0%" width="100%" height="100%" color-interpolation-filters="sRGB">
      <feTurbulence type="fractalNoise" baseFrequency="0.92" numOctaves="3" seed="1974" stitchTiles="stitch" result="noise" />
      <feColorMatrix type="saturate" values="0" in="noise" result="gray" />
    </filter>
    <clipPath id="terraNightClip">
      <circle cx="{982.0 + 162.0:.1f}" cy="{lay.eclipse_y:.1f}" r="11.6" />
    </clipPath>
    <radialGradient id="fade" cx="50%" cy="49%" r="48%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="1" />
      <stop offset="65%" stop-color="#ffffff" stop-opacity="0.88" />
      <stop offset="92%" stop-color="#ffffff" stop-opacity="0.18" />
      <stop offset="100%" stop-color="#ffffff" stop-opacity="0" />
    </radialGradient>
    <mask id="basilicaMask"><rect x="386" y="{102 + dy_center:.1f}" width="508" height="508" fill="url(#fade)" /></mask>
    <filter id="tintBg" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="{p["tint_bg"]}" /></filter>
    <filter id="tintGlyph" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="{p["tint_glyph"]}" /></filter>
    <filter id="bloom" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["bloom_c_std"]}" result="c" />
      <feComponentTransfer in="c" result="c2"><feFuncA type="linear" slope="{p["bloom_c_slope"]}" /></feComponentTransfer>
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["bloom_h_std"]}" result="h" />
      <feComponentTransfer in="h" result="h2"><feFuncA type="linear" slope="{p["bloom_h_slope"]}" /></feComponentTransfer>
      <feMerge><feMergeNode in="h2" /><feMergeNode in="c2" /><feMergeNode in="SourceGraphic" /></feMerge>
    </filter>
    <filter id="wingBloom" x="-8%" y="-8%" width="116%" height="116%" color-interpolation-filters="sRGB">
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["wing_c_std"]}" result="c" />
      <feComponentTransfer in="c" result="c2"><feFuncA type="linear" slope="{p["wing_c_slope"]}" /></feComponentTransfer>
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["wing_h_std"]}" result="h" />
      <feComponentTransfer in="h" result="h2"><feFuncA type="linear" slope="{p["wing_h_slope"]}" /></feComponentTransfer>
      <feMerge><feMergeNode in="h2" /><feMergeNode in="c2" /><feMergeNode in="SourceGraphic" /></feMerge>
    </filter>
    <filter id="chromeBloom" x="-4%" y="-4%" width="108%" height="108%" color-interpolation-filters="sRGB">
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["chrome_c_std"]}" result="c" />
      <feComponentTransfer in="c" result="c2"><feFuncA type="linear" slope="{p["chrome_c_slope"]}" /></feComponentTransfer>
      <feGaussianBlur in="SourceGraphic" stdDeviation="{p["chrome_h_std"]}" result="h" />
      <feComponentTransfer in="h" result="h2"><feFuncA type="linear" slope="{p["chrome_h_slope"]}" /></feComponentTransfer>
      <feMerge><feMergeNode in="h2" /><feMergeNode in="c2" /><feMergeNode in="SourceGraphic" /></feMerge>
    </filter>
  </defs>

  <!-- 1. Edge-to-Edge Field, Whisper Drafting Grid & Feathered 30/40/30 Triptych Surface -->
  <rect width="{w:g}" height="{h:.4f}" fill="url(#bg)" />
  <rect width="{w:g}" height="{h:.4f}" fill="url(#grid)" />
  <rect x="{lx:.1f}" y="0" width="{rx - lx:.1f}" height="{h:.4f}" fill="{p["center_tint"]}" />
  <rect x="{lx:.1f}" y="0" width="14" height="{h:.4f}" fill="url(#creaseLShadow)" />
  <rect x="{lx - 8:.1f}" y="0" width="8" height="{h:.4f}" fill="url(#creaseLHi)" />
  <rect x="{rx - 14:.1f}" y="0" width="14" height="{h:.4f}" fill="url(#creaseRShadow)" />
  <rect x="{rx:.1f}" y="0" width="8" height="{h:.4f}" fill="url(#creaseRHi)" />

  <!-- 2. Crisp Triptych Rules, Corner Registration Bullseyes & Outer-Right Apsis Colophon (with subtle phosphor rim) -->
  <g filter="url(#chromeBloom)">
    <line x1="{lx:.1f}" y1="0" x2="{lx:.1f}" y2="{h:.4f}" stroke="{p["rule_mid"]}" stroke-width="0.95" />
    <line x1="{lx + 4:.1f}" y1="0" x2="{lx + 4:.1f}" y2="{h:.4f}" stroke="{p["rule_soft"]}" stroke-width="0.55" />
    <line x1="{rx:.1f}" y1="0" x2="{rx:.1f}" y2="{h:.4f}" stroke="{p["rule_mid"]}" stroke-width="0.95" />
    <line x1="{rx - 4:.1f}" y1="0" x2="{rx - 4:.1f}" y2="{h:.4f}" stroke="{p["rule_soft"]}" stroke-width="0.55" />
    {''.join(ruler_ticks)}

    {bullseye(34, lay.y_top, p["astro_main"], p["astro_sub"])}
    {bullseye(1246, lay.y_top, p["astro_main"], p["astro_sub"])}
    {bullseye(34, lay.y_bot, p["astro_main"], p["astro_sub"])}
    {bullseye(1246, lay.y_bot, p["astro_main"], p["astro_sub"])}

    <!-- Outer-Right Margin Colophon: Centered on x = 1246.0 bullseye axis -->
    <g transform="translate(1240.6, {colophon_y:.1f})">
      <text x="0" y="0" transform="rotate(90)" fill="{p["astro_main"]}" stroke="{p["astro_main"]}" stroke-width="0.70" paint-order="stroke fill" font-family="{HELV}" font-size="17" font-weight="700" letter-spacing="-0.9">Apsis</text>
      <circle cx="5.4" cy="51" r="7.0" fill="{p["astro_main"]}" />
      <text x="0" y="0" transform="translate(5.4, 51) rotate(90)" text-anchor="middle" dominant-baseline="central" fill="{p["field_bg"]}" font-family="{HELV}" font-size="6.8" font-weight="700">IV</text>
      <text x="0" y="0" transform="translate(2.6, 68) rotate(90)" fill="{p["spine_ink"]}" font-family="{HELV}" font-size="8.2" font-weight="400" letter-spacing="1.3">{html.escape(colophon)}  <tspan fill="{p["astro_sub"]}">|</tspan>  <tspan fill="{p["spine_dim"]}">SEC. VII  |  REV. 1974  |  {lay.colophon_tag}</tspan></text>
      <circle cx="5.4" cy="{colophon_dot_y:.1f}" r="4.6" fill="none" stroke="{p["astro_main"]}" stroke-width="1.1" />
      <circle cx="5.4" cy="{colophon_dot_y:.1f}" r="1.8" fill="{p["astro_main"]}" />
    </g>
  </g>

  <g filter="url(#wingBloom)">
  <!-- 3. Astronomical Blackboard Layer (Polar Wheel, Engraved Eclipse, Constellations & Starfield) -->
  {top_left_arc}
  {polar}
  {eclipse}
  {stars}
  </g>

  <!-- 4. Matte Basilica Philosophica (1618) Background Plate (outside bloom pass) -->
  <g mask="url(#basilicaMask)">
    <image href="{basilica}" x="396" y="{138 + dy_center:.1f}" width="488" height="430" filter="url(#tintBg)" opacity="0.48" preserveAspectRatio="xMidYMid meet" />
  </g>

  <!-- 5. Foreground Astrolabe, Dotted Celestial Halo, Heptagram & 7 Andrew Bell Medallions -->
  <g filter="url(#bloom)">
    <ellipse cx="{cx}" cy="{cy}" rx="540" ry="276" fill="none" stroke="{p["astro_faint"]}" stroke-width="0.8" stroke-dasharray="4 5" />
    <ellipse cx="{cx}" cy="{cy}" rx="420" ry="206" fill="none" stroke="{p["astro_faint"]}" stroke-width="0.7" />
    <line x1="0" y1="{cy}" x2="{w:g}" y2="{cy}" stroke="{p["astro_faint"]}" stroke-width="0.65" />
    <line x1="{cx}" y1="0" x2="{cx}" y2="{h:.4f}" stroke="{p["astro_faint"]}" stroke-width="0.65" />

    {dotted_halo}

    <circle cx="{cx}" cy="{cy}" r="{OUTER_R}" fill="none" stroke="{p["astro_main"]}" stroke-width="1.25" />
    <circle cx="{cx}" cy="{cy}" r="{MID_R}" fill="none" stroke="{p["astro_sub"]}" stroke-width="0.85" />
    <circle cx="{cx}" cy="{cy}" r="{INNER_R}" fill="none" stroke="{p["astro_main"]}" stroke-width="1.15" />
    {''.join(ticks)}
    <g stroke="{p["astro_main"]}" stroke-width="1.25" fill="none">{''.join(star3)}</g>
    <g stroke="{p["astro_sub"]}" stroke-width="0.72" fill="none">{''.join(star2)}</g>
    {''.join(meds)}
  </g>

  <!-- 6. Full-Sheet Whisper Mineral / Cotton-Rag Surface Grain -->
  <rect width="{w:g}" height="{h:.4f}" filter="url(#paperGrain)" opacity="{p["grain_opacity"]}" style="mix-blend-mode:{p["grain_blend"]}" />
</svg>
'''


def rasterize_png(svg_text: str, out_png: Path, px_w: int, px_h: int) -> None:
    chromium = shutil.which("chromium") or shutil.which("google-chrome")
    if not chromium:
        raise RuntimeError("No chromium/google-chrome found to rasterize PNG")
    with tempfile.TemporaryDirectory(dir="/tmp", prefix="apsis-") as td:
        html_path = Path(td) / "render.html"
        profile_dir = Path(td) / "profile"
        html_path.write_text(
            f'<!doctype html><html><head><meta charset="utf-8"><style>*{{margin:0;padding:0}}html,body{{width:{px_w}px;height:{px_h}px;overflow:hidden}}</style></head>'
            f"<body>{svg_text}</body></html>",
            encoding="utf-8",
        )
        env = {**os.environ, "TMPDIR": "/tmp"}
        subprocess.run(
            [
                chromium,
                "--headless",
                "--no-sandbox",
                "--disable-gpu",
                "--disable-dev-shm-usage",
                "--hide-scrollbars",
                "--force-device-scale-factor=1",
                f"--user-data-dir={profile_dir}",
                f"--window-size={px_w},{px_h}",
                f"--screenshot={out_png}",
                html_path.as_uri(),
            ],
            env=env,
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def build_and_rasterize(task: tuple[str, Layout, str]) -> list[str]:
    mode, lay, colophon = task
    svg_plain = build_svg(mode, embed_fonts=False, lay=lay, colophon=colophon)
    svg_path = HERE / f"apsis{lay.file_suffix}-{mode}.svg"
    svg_path.write_text(svg_plain)

    out_png = HERE / mode / f"apsis{lay.file_suffix}-{mode}.png"
    out_png.parent.mkdir(parents=True, exist_ok=True)
    rasterize_png(
        build_svg(mode, embed_fonts=True, lay=lay, colophon=colophon),
        out_png,
        lay.px_w,
        lay.px_h,
    )
    return [
        f"Wrote {svg_path} ({len(svg_plain):,} bytes)",
        f"Rasterized {out_png} ({lay.px_w}x{lay.px_h}, {out_png.stat().st_size:,} bytes)",
    ]


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Apsis SVG/PNG wallpapers")
    parser.add_argument(
        "--variant",
        choices=("all", *LAYOUTS.keys()),
        default="all",
        help="Layout variant to generate (default: all)",
    )
    parser.add_argument(
        "--colophon",
        default=DEFAULT_COLOPHON,
        help=f"Outer-right margin ex-libris colophon text (default: {DEFAULT_COLOPHON!r})",
    )
    args = parser.parse_args()
    variants = list(LAYOUTS.values()) if args.variant == "all" else [LAYOUTS[args.variant]]
    tasks = [(mode, lay, args.colophon) for lay in variants for mode in ("dark", "light")]
    with ThreadPoolExecutor(max_workers=2) as pool:
        for lines in pool.map(build_and_rasterize, tasks):
            for line in lines:
                print(line)


if __name__ == "__main__":
    main()
