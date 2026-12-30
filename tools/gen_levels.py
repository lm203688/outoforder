#!/usr/bin/env python3
"""Deterministic generator for Compile Errors: Out of Order (Book 13).

Each form is an n x n Latin grid (1..n once per row and column) with adjacent
inequality marks (a < b or a > b). Some cells are printed and fixed. A puzzle
is accepted only when a deterministic constraint solver finds exactly one
completion, and that completion is the source Latin grid.
"""
import json
import random
import sys
from math import gcd
from pathlib import Path

SEED = 20270202
ROOT = Path(__file__).resolve().parent.parent

CHAPTERS = [
    {"id": 0, "name": "The Reading Desk", "roman": "I", "tag": "FOUR BY FOUR", "n": 4},
    {"id": 1, "name": "The Margin Rail", "roman": "II", "tag": "FIVE BY FIVE", "n": 5},
    {"id": 2, "name": "The Correction Table", "roman": "III", "tag": "RISING MARKS", "n": 5},
    {"id": 3, "name": "The Ink Stone", "roman": "IV", "tag": "DENSE MARKS", "n": 5},
    {"id": 4, "name": "The Night Proof", "roman": "V", "tag": "SIX BY SIX", "n": 6},
    {"id": 5, "name": "The Final Press", "roman": "VI", "tag": "THE LAST SHEET", "n": 6},
]

NOTES = [
    {"id": "rail", "kicker": "NOTE I", "title": "The Type Rail", "unlock_page": 0,
     "body": "A proof is set in a square rail of brass sorts. Every row and every column must carry each figure from one to the size of the rail exactly once. No figure repeats in a line, and none goes missing.\n\nBefore the proof can leave the desk, the figures must also agree with the small wedges printed between them. A wedge opens toward the larger figure. Read it as a quiet instruction: this side is smaller, that side is larger."},
    {"id": "raise", "kicker": "NOTE II", "title": "Raising a Figure", "unlock_page": 15,
     "body": "A loose sort is raised by one step each time it is tapped. When it passes the last figure it returns to one, like a wheel coming around. Printed figures are locked in their beds and never move.\n\nThe opening board is a working proof, not a blank sheet. Every movable sort starts one or more steps below its final figure. Raising only what is truly out of place keeps the ink budget calm."},
    {"id": "repeat", "kicker": "NOTE III", "title": "The Repeated Figure", "unlock_page": 30,
     "body": "When a row holds two copies of the same figure, one of them must climb. Which one? Look along the column as well. A figure that is already the only copy of its value in a column is usually the one that must move.\n\nCross out the settled copies in your head. The remaining hole in the line is the destination. Then count the taps upward from the current figure."},
    {"id": "wedge", "kicker": "NOTE IV", "title": "Reading the Wedge", "unlock_page": 45,
     "body": "A wedge between two cells compares them. If the smaller side already holds its largest possible figure, the larger side is forced. If the larger side holds its smallest possible figure, the smaller side cannot rise further.\n\nA broken wedge is a gift: it narrows the pair to one direction and tells you which figure must climb past the other."},
    {"id": "edges", "kicker": "NOTE V", "title": "The Edges of the Rail", "unlock_page": 60,
     "body": "The smallest and largest figures have no room beyond them. A one can never be pushed down, and a six can never rise. When a wedge points away from an edge figure, its neighbour is often fixed at once.\n\nIn six-by-six forms the edges do most of the early work. Start at the corners, where two lines and two wedges meet, and let the quiet cells fall into place."},
    {"id": "night", "kicker": "NOTE VI", "title": "The Night Proof", "unlock_page": 75,
     "body": "At night the press runs by a single lamp. There is no clock and no penalty for a careful undo. A figure that climbs too far can be lifted back with UNDO, and RESTART returns the whole sheet to its opening state.\n\nThe budget is generous, but a clean proof is raised exactly as many times as there are steps from the opening board to the finished sheet. Extra full turns of a figure spend ink without moving the proof forward."},
    {"id": "count", "kicker": "NOTE VII", "title": "Counting the Turns", "unlock_page": 78,
     "body": "Each movable figure has an opening value and a finished value. The shortest climb is the forward distance from one to the other, counting past the top of the wheel when needed. Add those distances and you have the par for the form.\n\nYou do not have to know the par to solve the proof. You only need to avoid extra turns. A hint names one cell, its finished figure, and how many taps remain to get there."},
    {"id": "last", "kicker": "NOTE VIII", "title": "The Final Sheet", "unlock_page": 89,
     "body": "The last sheet carries six figures in every line. Every row is a full set, every column is a full set, and every wedge is a small oath that the two neighbours keep their order.\n\nNothing is erased on the way to the answer. Figures only rise around their wheels until the lines and marks agree. When they do, the proof is passed and the sheet goes to press."},
]

# chapter -> (n, signs_lo, signs_hi, givens_lo, givens_hi, dist_max)
RANGES = {
    0: (4, 7, 8, 2, 3, 2),
    1: (5, 13, 15, 1, 2, 2),
    2: (5, 15, 17, 1, 1, 3),
    3: (5, 17, 19, 0, 0, 3),
    4: (6, 26, 30, 1, 2, 2),
    5: (6, 29, 33, 0, 1, 3),
}


def random_latin(n, rng):
    choices = [a for a in range(1, n) if gcd(a, n) == 1]
    a = rng.choice(choices)
    b = rng.choice([x for x in choices if x != a] or choices)
    rows = list(range(n))
    cols = list(range(n))
    rng.shuffle(rows)
    rng.shuffle(cols)
    syms = list(range(1, n + 1))
    rng.shuffle(syms)
    return [syms[(a * r + b * c) % n] for r in range(n) for c in range(n)]


def solve_count(n, givens, cons, limit=2):
    """Constraint solver with singleton pruning, Latin all-different and arc
    consistency on inequalities. Returns up to `limit` full grids."""
    N = n * n
    allmask = (1 << n) - 1
    dom = [allmask] * N
    for i, v in givens.items():
        dom[i] = 1 << (v - 1)
    row_used = [0] * n
    col_used = [0] * n
    sols = []

    def propagate(dom, row_used, col_used):
        changed = True
        while changed:
            changed = False
            for i in range(N):
                d = dom[i]
                if d == 0:
                    return False
                if d & (d - 1) == 0:
                    v = d.bit_length() - 1
                    r, c = divmod(i, n)
                    if not (row_used[r] >> v) & 1:
                        row_used[r] |= 1 << v
                        changed = True
                    if not (col_used[c] >> v) & 1:
                        col_used[c] |= 1 << v
                        changed = True
                    for j in range(r * n, r * n + n):
                        if j != i and dom[j] & d:
                            dom[j] &= ~d
                            if dom[j] == 0:
                                return False
                            changed = True
                    for j in range(c, N, n):
                        if j != i and dom[j] & d:
                            dom[j] &= ~d
                            if dom[j] == 0:
                                return False
                            changed = True
            for a, b in cons:
                da = dom[a]
                db = dom[b]
                max_b = db.bit_length()
                min_a = (da & -da).bit_length()
                newa = da & ((1 << (max_b - 1)) - 1)
                newb = db & ~((1 << min_a) - 1)
                if newa != da:
                    dom[a] = newa
                    if newa == 0:
                        return False
                    changed = True
                if newb != db:
                    dom[b] = newb
                    if newb == 0:
                        return False
                    changed = True
        return True

    def dfs(dom, row_used, col_used):
        best = -1
        bestc = 99
        for i in range(N):
            d = dom[i]
            if d == 0:
                return False
            if d & (d - 1):
                c = d.bit_count()
                if c < bestc:
                    bestc = c
                    best = i
        if best < 0:
            sols.append(tuple(dom[i].bit_length() for i in range(N)))
            return len(sols) >= limit
        d = dom[best]
        for v in range(n):
            if not (d >> v) & 1:
                continue
            nd = dom[:]
            nd[best] = 1 << v
            ru = row_used[:]
            cu = col_used[:]
            if not propagate(nd, ru, cu):
                continue
            if dfs(nd, ru, cu):
                return True
        return False

    if not propagate(dom, row_used, col_used):
        return []
    dfs(dom, row_used, col_used)
    return sols


def is_solved_grid(n, givens, cons, cells):
    for i, v in givens.items():
        if cells[i] != v:
            return False
    for r in range(n):
        if sorted(cells[r * n:r * n + n]) != list(range(1, n + 1)):
            return False
    for c in range(n):
        if sorted(cells[r * n + c] for r in range(n)) != list(range(1, n + 1)):
            return False
    for a, b in cons:
        if not cells[a] < cells[b]:
            return False
    return True


def gen_puzzle(n, nsign, ngiven, dist_max, rng, tries=600, max_par=None):
    for _ in range(tries):
        sol = random_latin(n, rng)
        edges = []
        for r in range(n):
            for c in range(n - 1):
                i = r * n + c
                j = i + 1
                edges.append((i, j, 1 if sol[i] < sol[j] else -1))
        for r in range(n - 1):
            for c in range(n):
                i = r * n + c
                j = i + n
                edges.append((i, j, 1 if sol[i] < sol[j] else -1))
        rng.shuffle(edges)
        chosen = edges[:nsign]
        cons = [(a, b) if s == 1 else (b, a) for a, b, s in chosen]
        cells = list(range(n * n))
        rng.shuffle(cells)
        givens = {i: sol[i] for i in cells[:ngiven]}
        sols = solve_count(n, givens, cons, 2)
        if len(sols) != 1 or list(sols[0]) != sol:
            continue
        start = sol[:]
        par = 0
        for i in range(n * n):
            if i in givens:
                continue
            d = rng.randint(1, dist_max)
            start[i] = ((sol[i] - 1 - d) % n) + 1
            par += d
        if max_par is not None and par > max_par:
            continue
        if is_solved_grid(n, givens, cons, start):
            continue
        hsign = [0] * (n * n)
        vsign = [0] * (n * n)
        for a, b, s in chosen:
            if b == a + 1:
                hsign[a] = s
            else:
                vsign[a] = s
        given_arr = [1 if i in givens else 0 for i in range(n * n)]
        return {
            "n": n,
            "grid": sol,
            "start": start,
            "given": given_arr,
            "hsign": hsign,
            "vsign": vsign,
            "par": par,
            "budget": par + 8,
            "signs": nsign,
        }
    raise RuntimeError(f"could not generate n={n} signs={nsign} givens={ngiven}")


def make_level(ch, idx, rng):
    meta = CHAPTERS[ch]
    n, slo, shi, glo, ghi, dmax = RANGES[ch]
    slot = idx % 15
    if idx == 0:
        # A gentle opening: many printed figures and one-step openings.
        lv = gen_puzzle(4, 7, 5, 1, rng, max_par=12)
    elif idx == 1:
        lv = gen_puzzle(4, 8, 3, 1, rng)
    else:
        nsign = rng.randint(slo, shi)
        ngiven = rng.randint(glo, ghi)
        lv = gen_puzzle(n, nsign, ngiven, dmax, rng)
    lv.update({
        "id": idx,
        "chapter": ch,
        "slot": slot,
        "name": f"{meta['name']} {slot + 1:02d}",
        "note": NOTES[ch]["id"] if slot == 0 else ("count" if idx == 78 else ("last" if idx == 89 else "")),
    })
    return lv


def daily_date_keys():
    keys = []
    for m in range(1, 13):
        days = 28 if m == 2 else (30 if m in (4, 6, 9, 11) else 31)
        for d in range(1, days + 1):
            keys.append(f"{m:02d}-{d:02d}")
    keys.append("02-29")
    keys.sort()
    assert len(keys) == 366
    return keys


def main():
    rng = random.Random(SEED)
    levels = []
    for ch in range(6):
        for slot in range(15):
            idx = ch * 15 + slot
            lv = make_level(ch, idx, rng)
            levels.append(lv)
            print(f"camp {idx + 1:3d}: ch{ch} {lv['n']}x{lv['n']} signs={lv['signs']} given={sum(lv['given'])} par={lv['par']}")
    daily = []
    for i, key in enumerate(daily_date_keys()):
        drng = random.Random(f"{SEED}-{key}")
        if i % 2 == 0:
            n, nsign, ngiven, dmax = 5, drng.randint(14, 17), drng.randint(0, 1), 3
        else:
            n, nsign, ngiven, dmax = 6, drng.randint(28, 31), drng.randint(0, 1), 3
        pz = None
        for extra in range(0, 7):
            for eg in (0, 1):
                try:
                    pz = gen_puzzle(n, min(nsign + extra, 34), ngiven + eg, dmax, drng, tries=400)
                    break
                except RuntimeError:
                    pass
            if pz is not None:
                break
        if pz is None:
            raise RuntimeError(f"daily failed for {key}")
        pz["key"] = key
        daily.append(pz)
        if (i + 1) % 60 == 0:
            print(f"daily {i + 1}/366")
    data = {
        "meta": {
            "title": "Compile Errors: Out of Order",
            "book": 13,
            "version": "1.0",
            "seed": SEED,
            "mechanics": "Latin square with adjacent inequality marks; raise figures around the wheel",
        },
        "chapters": CHAPTERS,
        "notes": NOTES,
        "levels": levels,
        "daily": daily,
    }
    out = ROOT / "data" / "levels.json"
    out.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    print("wrote", out, out.stat().st_size, "bytes;", len(levels), "campaign;", len(daily), "daily")


if __name__ == "__main__":
    main()
