"""Bake a road-biased parent tree, rooted just inside the south entrance.

Run after routes.py. Each byte stores one of eight steps back to the root,
plus a flag for road speed. No player location or journey is baked.
"""
from math import hypot
from pathlib import Path
import json
import zlib

import cv2
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

GAME = Path(__file__).resolve().parents[1] / "game"
SIZE = 1088
ORIGIN = SIZE // 2
GATE = (28, 414)
STEPS = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]


def bake():
    walk = np.asarray(Image.open(GAME / "art/walking.png")) > 127
    grade = np.asarray(Image.open(GAME / "art/grades.png"))[::2, ::2]
    assert walk.shape == grade.shape == (SIZE, SIZE)
    cars = json.loads((GAME / "world/campus.json").read_text("utf8"))["rides"]
    avoid = np.zeros_like(grade)
    for x, _, z, yaw, mode, *_ in cars:
        dims = (2.8, 5.2) if mode == 2 else (1.6, 2.5)
        corners = cv2.boxPoints(((x+ORIGIN, z+ORIGIN), dims, -np.degrees(yaw)))
        cv2.fillConvexPoly(avoid, np.rint(corners).astype(np.int32), 1)

    # Prefer an open lane, allowing a walking approach to a courtyard.
    road = grade == 32
    border = cv2.distanceTransform(walk.astype(np.uint8), cv2.DIST_L2, 5)
    lanes = cv2.distanceTransform(road.astype(np.uint8), cv2.DIST_L2, 5)
    w = np.where(road, 1.0 + np.minimum(.18, np.abs(lanes-2.8)*.047),
                 np.where(grade == 105, 1.72, np.where(grade == 0, 4.2, 2.65)))
    w += np.maximum(0, 2.9-border)**2 * 1.8 + avoid*22
    node = np.arange(w.size, dtype=np.int32).reshape(w.shape)
    rows, cols, weights = [], [], []
    for dx, dz in STEPS[:4]:
        a = node[:SIZE-dz, max(0, -dx):SIZE-max(0, dx)]
        b = node[dz:, max(0, dx):SIZE-max(0, -dx)]
        good = walk.flat[a] & walk.flat[b]
        if dx and dz:
            good &= walk.flat[a+dx] & walk.flat[a+SIZE]
        r, c = a[good], b[good]
        rows.append(r)
        cols.append(c)
        weights.append(((w.flat[r]+w.flat[c])*(.5*hypot(dx, dz))).astype(np.float32))
    graph = coo_matrix((np.concatenate(weights), (np.concatenate(rows), np.concatenate(cols))),
                       shape=(w.size, w.size)).tocsr()
    gate = node[GATE[1]+ORIGIN, GATE[0]+ORIGIN]
    dist, prev = dijkstra(graph, directed=False, indices=gate, return_predecessors=True)
    reached = prev >= 0
    # Every exported step must be walkable and strictly nearer the root.
    assert np.all(dist[prev[reached]] < dist[reached])
    code = np.zeros(w.size, dtype=np.uint8)
    delta = prev - node.ravel()
    for i, (dx, dz) in enumerate(STEPS, 1):
        code[reached & (delta == dx+dz*SIZE)] = i
    assert np.count_nonzero(code) == np.count_nonzero(reached)
    assert np.count_nonzero(reached) > walk.sum()*.99
    code[gate] = 9
    code[road.ravel() & reached] |= 16
    dest = GAME / "world/patrol_routes.dat"
    dest.write_bytes(zlib.compress(code.tobytes(), 9))
    assert np.array_equal(np.frombuffer(zlib.decompress(dest.read_bytes()), dtype=np.uint8), code)
    print(f"{np.count_nonzero(code):,} cells, {walk.sum()-np.count_nonzero(code):,} isolated, "
          f"{dest.stat().st_size:,} bytes")


if __name__ == "__main__":
    bake()
