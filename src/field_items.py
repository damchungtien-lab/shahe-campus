"""Bake stable scatter locations from the shipped navigation and floor data.

The location key belongs to a grid cell or a storey, never to array order.
The game validates final support and access in the live physics space.
"""
import json
from math import cos, sin, pi
from pathlib import Path
import random
import struct
import zlib

import numpy as np
from PIL import Image

GAME = Path(__file__).resolve().parents[1] / "game"
WORLD = GAME / "world"
CELL = 26
SEED = 90132


def make_outdoors(data):
    walk = np.asarray(Image.open(GAME / "art/walking.png")) > 127
    grades = np.asarray(Image.open(GAME / "art/grades.png"))[::2, ::2]
    roof = np.asarray(Image.open(GAME / "art/roof.png"))[::2, ::2]
    clear = walk & (roof == 0) & np.isin(grades, [105, 72, 0])
    # Leave room for the length of a laid-down prop and a standing player.
    clear &= np.logical_and.reduce([np.roll(walk, d, axis=a) for d in [-1, 1] for a in [0, 1]])
    clear[:106] = False
    clear[985:] = False
    clear[:, :53] = False
    clear[:, 1042:] = False

    def avoid(x, z, radius):
        u, v = round(x) + 544, round(z) + 544
        if 0 <= u < 1088 and 0 <= v < 1088:
            clear[max(v-radius, 0):v+radius+1, max(u-radius, 0):u+radius+1] = False

    for key in ["seats", "stops", "kiosks"]:
        for x, _, z, *_ in data[key]:
            avoid(x, z, 4)
    for house in data["houses"]:
        x, z, w, l = house["fit"]
        clear[round(z-l/2)+543:round(z+l/2)+546, round(x-w/2)+543:round(x+w/2)+546] = False
        avoid(*house["entry"][:2], 4)
    for x, z, *_ in data["trees"]:
        avoid(x, z, 1)
    for x, z, *_ in data["undergrowth"]:
        avoid(x, z, 1)
    for row in data["props"]:
        avoid(row[1], row[3], 1)
    for _, x, _, z, _, w, length, *_ in data["courts"]:
        clear[round(z-length/2)+542:round(z+length/2)+547, round(x-w/2)+542:round(x+w/2)+547] = False

    # A visible first set, separate from the ball, water bottle and letter.
    results = [["welcome", 9.3, .105, 264.8, 0, 1.27, -1]]
    avoid(7, 265, 11)
    for z in range(109, 980, CELL):
        for x in range(60, 1038, CELL):
            rng = random.Random(SEED + z * 1088 + x)
            rows, cols = np.where(clear[z:z+CELL, x:x+CELL])
            if len(rows) < 6:
                continue
            rows += z
            cols += x
            # Favour real pedestrian paving over featureless lawn.
            options = np.flatnonzero(grades[rows, cols] == 105)
            if len(options):
                i = int(options[rng.randrange(len(options))])
            else:
                i = rng.randrange(len(rows))
            u, v = int(cols[i])-544, int(rows[i])-544
            if grades[rows[i], cols[i]] == 0 and rng.random() > .63:
                continue
            results.append([f"g{x}_{z}", u, .105, v, rng.randrange(7), round(rng.uniform(-pi, pi), 3), -1])
            avoid(u, v, 10)
    return results


def in_room(x, z, room):
    for a, b, c, width, height, depth, yaw in room["hit"]:
        if b + height/2 < .055 or b - height/2 > 1.91:
            continue
        if abs((x-a)*cos(yaw)-(z-c)*sin(yaw)) > .94+width/2:
            continue
        if abs((x-a)*sin(yaw)+(z-c)*cos(yaw)) < .94+depth/2:
            return False
    for _, a, _, c, *_ in room.get("decor", []):
        if (x-a)**2 + (z-c)**2 < 3.15:
            return False
    for a, _, c, *_ in room.get("inside_seats", []):
        if (x-a)**2 + (z-c)**2 < 6.25:
            return False
    if "point" in room:
        a, _, c, *_ = room["point"]
        if (x-a)**2 + (z-c)**2 < 13:
            return False
    return True


def make_indoors(data):
    results = []
    with (WORLD / "wings.bin").open("rb") as f:
        for house in data["houses"]:
            x, y, z, a = house["pose"]
            for level, (offset, length, _) in enumerate(house["streams"]):
                if house["use"] == "pool" and not level:
                    continue
                key = house["id"] * 32 + level
                rng = random.Random(SEED + key)
                f.seek(offset)
                buf = zlib.decompress(f.read(length))
                cfg = json.loads(buf[4:4+struct.unpack_from("<I", buf)[0]])
                for _ in range(90):
                    u = rng.uniform(-.38, .38) * house["size"][0]
                    v = rng.uniform(-.6, .6)
                    if abs(house["portal"][0]-u)<3 or abs(house["lift_local"][0]-u)<4.5:
                        continue
                    if not in_room(u, v, cfg):
                        continue
                    px = x + cos(a)*u + sin(a)*v
                    pz = z - sin(a)*u + cos(a)*v
                    results.append([f"w{key}", round(px, 3), round(y+level*house["step"], 3),
                                    round(pz, 3), rng.randrange(7), round(a+pi/2+rng.uniform(-.38, .38), 3), key])
                    break
    return results


if __name__ == "__main__":
    campus = json.loads((WORLD / "campus.json").read_text(encoding="utf8"))
    outside, inside = make_outdoors(campus), make_indoors(campus)
    sites = outside + inside
    assert len({x[0] for x in sites}) == len(sites)
    assert len(outside) > 600 and len(inside) > 400
    print(len(outside), "outdoor sites,", len(inside), "interior sites")
    (WORLD / "field_items.json").write_text(
        "[\n" + ",\n".join(json.dumps(x, separators=(",", ":")) for x in sites) + "\n]\n",
        encoding="ascii", newline="\n")
