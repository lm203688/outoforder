#!/usr/bin/env python3
"""Independent verifier for Compile Errors: Out of Order (Book 13).

Does not import gen_levels.py. Uses a separate MRV/forward-checking solver over
plain value sets to count completions, then checks the stored solution is the
unique completion, all marks match, par is exact and every opening is unsolved.
"""
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def parse(level):
    n = level["n"]
    N = n * n
    givens = {i: level["grid"][i] for i in range(N) if level["given"][i]}
    cons = []
    hs = level["hsign"]
    vs = level["vsign"]
    for r in range(n):
        for c in range(n):
            i = r * n + c
            if c < n - 1 and hs[i]:
                cons.append((i, i + 1) if hs[i] == 1 else (i + 1, i))
            if r < n - 1 and vs[i]:
                cons.append((i, i + n) if vs[i] == 1 else (i + n, i))
    return n, N, givens, cons


def check_level_shape(level):
    n, N, givens, cons = parse(level)
    grid = level["grid"]
    start = level["start"]
    given = level["given"]
    assert len(grid) == N and len(start) == N and len(given) == N
    assert all(v in range(1, n + 1) for v in grid)
    assert all(v in range(1, n + 1) for v in start)
    for r in range(n):
        assert sorted(grid[r * n:r * n + n]) == list(range(1, n + 1))
    for c in range(n):
        assert sorted(grid[r * n + c] for r in range(n)) == list(range(1, n + 1))
    for i in range(N):
        if given[i]:
            assert start[i] == grid[i]
        else:
            assert start[i] != grid[i]
    for a, b in cons:
        assert grid[a] < grid[b]
    hs, vs = level["hsign"], level["vsign"]
    ns = 0
    for r in range(n):
        for c in range(n):
            i = r * n + c
            if c < n - 1 and hs[i]:
                assert hs[i] in (1, -1)
                assert (grid[i] < grid[i + 1]) == (hs[i] == 1)
                ns += 1
            if r < n - 1 and vs[i]:
                assert vs[i] in (1, -1)
                assert (grid[i] < grid[i + n]) == (vs[i] == 1)
                ns += 1
    par = 0
    for i in range(N):
        if not given[i]:
            par += (grid[i] - start[i]) % n
    assert par == level["par"], (par, level["par"])
    assert level["budget"] == par + 8
    assert level["signs"] == ns
    # Opening must not already satisfy all rules (a Latin opening may still break a mark).
    open_ok = all(start[i] == givens[i] for i in givens)
    open_ok = open_ok and all(sorted(start[r * n:r * n + n]) == list(range(1, n + 1)) for r in range(n))
    open_ok = open_ok and all(sorted(start[r * n + c] for r in range(n)) == list(range(1, n + 1)) for c in range(n))
    open_ok = open_ok and all(start[a] < start[b] for a, b in cons)
    assert not open_ok, "opening is already solved"
    return n, N, givens, cons, par, ns, sum(1 for x in given if x)


def count_solutions(n, givens, cons, limit=2):
    N = n * n
    lt = [[ ] for _ in range(N)]
    gt = [[] for _ in range(N)]
    for a, b in cons:
        lt[a].append(b)
        gt[b].append(a)
    grid = [0] * N
    row_used = [0] * n
    col_used = [0] * n
    for i, v in givens.items():
        grid[i] = v
        r, c = divmod(i, n)
        row_used[r] |= 1 << v
        col_used[c] |= 1 << v

    def legal(i):
        r, c = divmod(i, n)
        out = []
        for v in range(1, n + 1):
            if row_used[r] & (1 << v) or col_used[c] & (1 << v):
                continue
            ok = True
            for j in lt[i]:
                if grid[j] and not (v < grid[j]):
                    ok = False
                    break
            if not ok:
                continue
            for j in gt[i]:
                if grid[j] and not (v > grid[j]):
                    ok = False
                    break
            if ok:
                out.append(v)
        return out

    sols = []

    def dfs():
        best = -1
        best_d = None
        for i in range(N):
            if grid[i] == 0:
                d = legal(i)
                if not d:
                    return False
                if best_d is None or len(d) < len(best_d):
                    best = i
                    best_d = d
                    if len(d) == 1:
                        break
        if best < 0:
            # Check inequalities once more on the full grid.
            for a, b in cons:
                if not grid[a] < grid[b]:
                    return False
            sols.append(tuple(grid))
            return len(sols) >= limit
        r, c = divmod(best, n)
        for v in best_d:
            grid[best] = v
            row_used[r] |= 1 << v
            col_used[c] |= 1 << v
            if dfs():
                return True
            grid[best] = 0
            row_used[r] &= ~(1 << v)
            col_used[c] &= ~(1 << v)
        return False

    dfs()
    return sols


def verify_one(level):
    n, N, givens, cons, par, ns, ng = check_level_shape(level)
    sols = count_solutions(n, givens, cons, 2)
    assert len(sols) == 1, f"not unique: {len(sols)} solutions"
    assert list(sols[0]) == level["grid"], "stored grid differs from unique completion"
    return n, par, ns, ng


def main():
    data = json.loads((ROOT / "data" / "levels.json").read_text(encoding="utf-8"))
    assert data["meta"]["book"] == 13
    assert len(data["levels"]) == 90
    assert len(data["daily"]) == 366
    assert len(set(d["key"] for d in data["daily"])) == 366
    assert len(data["notes"]) == 8 and len(data["chapters"]) == 6
    hist = Counter()
    par_by_ch = {}
    signs_by_n = Counter()
    for lv in data["levels"]:
        n, par, ns, ng = verify_one(lv)
        hist[(n, sum(lv["given"]))] += 1
        signs_by_n[n] = max(signs_by_n[n], ns)
        par_by_ch.setdefault(lv["chapter"], []).append(par)
    for d in data["daily"]:
        verify_one(d)
    print("CAMPAIGN 90/90 unique, DAILY 366/366 unique")
    print("shape/givens histogram:", dict(sorted(hist.items())))
    print("max signs by n:", dict(sorted(signs_by_n.items())))
    for ch in sorted(par_by_ch):
        ps = par_by_ch[ch]
        print(f"chapter {ch}: par min={min(ps)} max={max(ps)} avg={sum(ps)/len(ps):.1f} n={len(ps)}")
    print("VERIFY OK")


if __name__ == "__main__":
    main()
