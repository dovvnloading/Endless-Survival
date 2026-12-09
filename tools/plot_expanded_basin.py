#!/usr/bin/env python3
"""Plot the authored atlas coordinates without a second geographic data source.

The literal atlas constants are parsed with ast.literal_eval, never executed.
This is a navigation/design diagram, not terrain art or an in-engine screenshot.
"""
from __future__ import annotations

import argparse
import ast
import hashlib
import html
import math
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "src/content/expedition_atlas.gd"


def constant(text: str, name: str):
    match = re.search(rf"^const {re.escape(name)} := (.*?)(?=^const |^##|^static |\Z)", text, re.M | re.S)
    if not match:
        raise ValueError(f"Atlas constant missing: {name}")
    return ast.literal_eval(match.group(1).strip())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "docs/media/expanded-basin-plan.svg")
    options = parser.parse_args()
    source = SOURCE.read_text(encoding="utf-8")
    bound = float(constant(source, "BOUND"))
    sites = constant(source, "SITES")
    districts = constant(source, "DISTRICTS")
    routes = constant(source, "ROUTES")
    names = constant(source, "ROUTE_INFO")
    if len(routes) != len(names) or len(sites) != 20:
        raise ValueError("Atlas route metadata/site count changed; review this diagram layout.")
    route_lengths = [sum(math.dist(a, b) for a, b in zip(route, route[1:])) for route in routes]
    total = sum(route_lengths)
    plot_x, plot_y, size = 52.0, 145.0, 960.0
    scale = size / (bound * 2.0)

    def point(x: float, z: float) -> tuple[float, float]:
        return plot_x + (x + bound) * scale, plot_y + (z + bound) * scale

    def text(x, y, content, cls="body", extra=""):
        return f'<text x="{x:.2f}" y="{y:.2f}" class="{cls}" {extra}>{html.escape(str(content))}</text>'

    svg = [f'''<svg xmlns="http://www.w3.org/2000/svg" width="1660" height="1180" viewBox="0 0 1660 1180">
<title>The expanded Rill Basin — exact authored expedition atlas</title>
<desc>1536 by1536metres, five geographic districts,20sites,24connected route polylines. Source atlas SHA256 {hashlib.sha256(source.encode()).hexdigest()}. District colors are schematic; coordinates and route polylines are exact.</desc>
<defs><style>
text{{font-family:Arial,Helvetica,sans-serif;fill:#233536}}
.title{{font-size:34px;font-weight:700;letter-spacing:1px}}
.subtitle{{font-size:17px;fill:#526663}}
.body{{font-size:16px}}
.small{{font-size:13px;fill:#586c68}}
.district{{font-size:18px;font-weight:700;letter-spacing:2px;fill:#47625c}}
.number{{font-size:14px;font-weight:700;paint-order:stroke;stroke:#eef2e9;stroke-width:4px;stroke-linejoin:round}}
.label{{font-size:17px;font-weight:700}}
</style><clipPath id="map"><rect x="52" y="145" width="960" height="960"/></clipPath></defs>
<rect width="1660" height="1180" fill="#f0f2eb"/>
''']
    svg += [text(52, 58, "THE EXPANDED RILL BASIN", "title"),
            text(52, 87, "A country borrowed in hours.  •  Authored travel atlas", "subtitle"),
            text(52, 115, f"1,536 × 1,536 m  /  2.359296 km²  /  20 sites  /  24 routes  /  {total / 1000:.2f} km of plotted route polylines", "body")]
    svg.append(f'<g clip-path="url(#map)"><rect x="52" y="145" width="960" height="960" fill="#dce2d4"/>')
    for key, x0, z0 in [("ash", -bound, -bound), ("glass", 0.0, -bound), ("reed", 0.0, 0.0), ("basalt", -bound, 0.0)]:
        x, y = point(x0, z0)
        svg.append(f'<rect x="{x}" y="{y}" width="480" height="480" fill="#{districts[key]["color"]}" opacity="0.29"/>')
    x, y = point(-270, -270)
    svg.append(f'<rect x="{x}" y="{y}" width="{540 * scale}" height="{540 * scale}" fill="#d7dfca" opacity="0.85"/>')
    for coordinate in range(-768, 769, 128):
        x, _ = point(coordinate, 0)
        _, y = point(0, coordinate)
        svg.append(f'<path d="M{x:.2f},145V1105 M52,{y:.2f}H1012" stroke="#7e9487" opacity="0.20" fill="none"/>')
    x, y = point(-256, -256)
    svg.append(f'<rect x="{x}" y="{y}" width="{512*scale}" height="{512*scale}" fill="none" stroke="#6d7c67" stroke-dasharray="7 7" stroke-width="1.5"/>')
    svg.append(text(x + 10, y + 22, "ORIGINAL 512 m EXTENT", "small"))
    for index, route in enumerate(routes):
        points = " ".join(f"{px:.2f},{py:.2f}" for px, py in [point(*p) for p in route])
        color = "#5b7970" if index >= 20 else "#8b7650"
        width = 2.5 if index >= 20 else 1.9
        svg.append(f'<polyline points="{points}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"><title>{html.escape(names[index]["name"])} — {route_lengths[index]:.0f} m</title></polyline>')
    for key, x, z in [("ash", -680, -180), ("glass", 370, -150), ("reed", 350, 680), ("basalt", -700, 610)]:
        px, py = point(x, z)
        svg.append(text(px, py, districts[key]["name"].upper(), "district"))
    px, py = point(-75, -180)
    svg.append(text(px, py, "RILL BASIN", "district"))
    numbered = list(sites.items())
    for number, (id_, site) in enumerate(numbered, 1):
        x, y = point(*site["position"])
        color = "#284e52" if site["category"] == "survey" else "#665333"
        if site["category"] == "survey":
            svg.append(f'<path d="M{x},{y-8}L{x+8},{y}L{x},{y+8}L{x-8},{y}Z" fill="{color}" stroke="#eef2e9" stroke-width="2"/>')
        elif site["category"] == "camp":
            svg.append(f'<path d="M{x-7},{y+6}V{y-2}L{x},{y-9}L{x+7},{y-2}V{y+6}Z" fill="#b68b4b" stroke="#f5efdf" stroke-width="2"/>')
        elif site["category"] == "supply":
            svg.append(f'<rect x="{x-5.5}" y="{y-5.5}" width="11" height="11" fill="#6e8261" stroke="#eef2e9" stroke-width="2"/>')
        else:
            svg.append(f'<circle cx="{x}" cy="{y}" r="{3 if number<=4 else 5}" fill="{color}" stroke="#eef2e9" stroke-width="1.5"/>')
        if number > 4:
            svg.append(text(x + 10, y - 8, number, "number"))
    px, py = point(-8, -2)
    svg.append(f'<path d="M{px-5},{py+6}L{px-80},{py+90}H{px-170}" stroke="#596c61" fill="none"/>')
    svg.append(text(px - 168, py + 84, "Witness Nine · 1–4", "label"))
    svg.append('</g>')
    svg.append('<rect x="52" y="145" width="960" height="960" fill="none" stroke="#6f8075" stroke-width="2"/>')
    svg += [text(967, 183, "N", "label"), '<path d="M974,192V224 M966,203L974,192L982,203" stroke="#233536" stroke-width="2" fill="none"/>']
    svg += [text(52, 1133, "−768 m", "small"), text(492, 1133, "0 m", "small"), text(953, 1133, "+768 m X", "small")]
    sx, sy = 83, 1068
    svg.append(f'<path d="M{sx},{sy}H{sx+256*scale} M{sx},{sy-5}V{sy+5} M{sx+256*scale},{sy-5}V{sy+5}" stroke="#233536" stroke-width="2"/>')
    svg.append(text(sx, sy - 12, "256 metres", "small"))
    svg += [text(1050, 164, "FIELD REGISTER", "label"), text(1060, 188, "No.", "small"), text(1093, 188, "Site", "small"), text(1505, 188, "X / Z metres", "small", 'text-anchor="end"')]
    for number, (id_, site) in enumerate(numbered, 1):
        y = 218 + (number - 1) * 30
        color = districts[site["district"]]["color"]
        svg.append(f'<rect x="1049" y="{y-16}" width="3" height="21" fill="#{color}"/>')
        svg.append(text(1060, y, f"{number:02d}", "body"))
        svg.append(text(1093, y, site["name"], "body"))
        svg.append(text(1505, y, f'{site["position"][0]:.0f} / {site["position"][1]:.0f}', "small", 'text-anchor="end"'))
    svg += [text(1050, 839, "WITNESS NINE DETAIL", "label"), text(1050, 862, "1 refuge  ·  2 mast  ·  3 cargo  ·  4 reeds", "small")]
    ix, iy, factor = 1060, 880, 7.0
    svg.append(f'<rect x="{ix}" y="{iy}" width="230" height="200" fill="#dce3d1" stroke="#9ba894"/>')
    for number, (id_, site) in enumerate(numbered[:4], 1):
        px = ix + 112 + site["position"][0] * factor
        py = iy + 76 + site["position"][1] * factor
        svg.append(f'<circle cx="{px}" cy="{py}" r="5" fill="#665333"/>')
        svg.append(text(px + 9, py - 6, number, "number"))
    home = (ix + 112 - 8 * factor, iy + 76 - 2 * factor)
    portal = (ix + 112 - 12 * factor, iy + 76 + 3 * factor)
    spawn = (ix + 112 - 4 * factor, iy + 76 + 6 * factor)
    svg.append(f'<path d="M{home[0]},{home[1]}L{portal[0]},{portal[1]}L{spawn[0]},{spawn[1]}" stroke="#698c7c" stroke-width="2" fill="none"/>')
    svg.append(f'<circle cx="{spawn[0]}" cy="{spawn[1]}" r="3" fill="#234f63"/>')
    svg += [text(1316, 903, "Route key", "label"), text(1316, 933, "Amber: district approaches / circuits", "small"), text(1316, 959, "Green: cross-basin connections", "small"), text(1316, 985, "House: repairable waystation", "small"), text(1316, 1011, "Square: finite provision reserve", "small"), text(1316, 1037, "Diamond: required survey witness", "small"), text(1316, 1063, "Old extent is retained terrain.", "small")]
    svg += [text(1050, 1120, "Exact site and path coordinates; district colors are schematic.", "small"), text(1050, 1144, "Design diagram, not a game screenshot or terrain elevation map.", "small"), '</svg>']
    output = options.output.resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(svg) + "\n", encoding="utf-8")
    print(f"{output.relative_to(ROOT)}: {len(sites)} sites, {len(routes)} routes, {total:.3f} plotted metres")
    print(f"Atlas SHA256: {hashlib.sha256(source.encode()).hexdigest()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
