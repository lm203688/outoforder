extends RefCounted
## Pure rules for Compile Errors: Out of Order.
## Each form is an n x n Latin grid with adjacent inequality marks and a few
## printed (fixed) cells. Tapping a movable cell raises its figure by one around
## the wheel 1..n. A form is passed when every row and column holds 1..n once
## and every wedge agrees with its two neighbours.

const RATING_CLEAN := "CLEAN PROOF"
const RATING_STEADY := "WORKING PROOF"
const RATING_LATE := "HEAVY PROOF"


static func grid_size(level: Dictionary) -> int:
	return int(level.get("n", 0))


static func cell_count(level: Dictionary) -> int:
	var n := grid_size(level)
	return n * n


static func start_values(level: Dictionary) -> Array:
	var out: Array = []
	for v in level.get("start", []):
		out.append(int(v))
	return out


static func solution_values(level: Dictionary) -> Array:
	var out: Array = []
	for v in level.get("grid", []):
		out.append(int(v))
	return out


static func is_given(level: Dictionary, idx: int) -> bool:
	var g: Array = level.get("given", [])
	if idx < 0 or idx >= g.size():
		return false
	return int(g[idx]) == 1


static func hsign(level: Dictionary, r: int, c: int) -> int:
	var n := grid_size(level)
	var hs: Array = level.get("hsign", [])
	var idx := r * n + c
	if r < 0 or r >= n or c < 0 or c >= n - 1 or idx >= hs.size():
		return 0
	return int(hs[idx])


static func vsign(level: Dictionary, r: int, c: int) -> int:
	var n := grid_size(level)
	var vs: Array = level.get("vsign", [])
	var idx := r * n + c
	if r < 0 or r >= n - 1 or c < 0 or c >= n or idx >= vs.size():
		return 0
	return int(vs[idx])


static func cell_value(level: Dictionary, cells: Array, r: int, c: int) -> int:
	var n := grid_size(level)
	var idx := r * n + c
	if r < 0 or r >= n or c < 0 or c >= n or idx >= cells.size():
		return 0
	return int(cells[idx])


static func cycle_value(level: Dictionary, cells: Array, idx: int) -> Array:
	var out: Array = []
	for v in cells:
		out.append(int(v))
	var n := grid_size(level)
	if n <= 0 or idx < 0 or idx >= out.size() or is_given(level, idx):
		return out
	out[idx] = (int(out[idx]) % n) + 1
	return out


static func uncycle_value(level: Dictionary, cells: Array, idx: int) -> Array:
	var out: Array = []
	for v in cells:
		out.append(int(v))
	var n := grid_size(level)
	if n <= 0 or idx < 0 or idx >= out.size() or is_given(level, idx):
		return out
	out[idx] = ((int(out[idx]) - 2 + n) % n) + 1
	return out


static func is_solved(level: Dictionary, cells: Array) -> bool:
	var n := grid_size(level)
	if n <= 0 or cells.size() != n * n:
		return false
	for i in range(n * n):
		var v := int(cells[i])
		if v < 1 or v > n:
			return false
		if is_given(level, i) and v != int((level.get("grid", []) as Array)[i]):
			return false
	for r in range(n):
		var seen := {}
		for c in range(n):
			var v := int(cells[r * n + c])
			if seen.has(v):
				return false
			seen[v] = true
	for c in range(n):
		var seen := {}
		for r in range(n):
			var v := int(cells[r * n + c])
			if seen.has(v):
				return false
			seen[v] = true
	for r in range(n):
		for c in range(n - 1):
			var s := hsign(level, r, c)
			if s == 1 and not (int(cells[r * n + c]) < int(cells[r * n + c + 1])):
				return false
			if s == -1 and not (int(cells[r * n + c]) > int(cells[r * n + c + 1])):
				return false
	for r in range(n - 1):
		for c in range(n):
			var s := vsign(level, r, c)
			if s == 1 and not (int(cells[r * n + c]) < int(cells[(r + 1) * n + c])):
				return false
			if s == -1 and not (int(cells[r * n + c]) > int(cells[(r + 1) * n + c])):
				return false
	return true


static func matches_solution(level: Dictionary, cells: Array) -> bool:
	var sol := solution_values(level)
	if cells.size() != sol.size():
		return false
	for i in range(sol.size()):
		if int(cells[i]) != int(sol[i]):
			return false
	return true


static func first_conflict(level: Dictionary, cells: Array) -> String:
	var n := grid_size(level)
	if n <= 0 or cells.size() != n * n:
		return "THE SHEET IS NOT READY."
	for r in range(n):
		var counts := {}
		for c in range(n):
			var v := int(cells[r * n + c])
			counts[v] = int(counts.get(v, 0)) + 1
			if int(counts[v]) >= 2:
				return "ROW %d HOLDS TWO %ds." % [r + 1, v]
	for c in range(n):
		var counts := {}
		for r in range(n):
			var v := int(cells[r * n + c])
			counts[v] = int(counts.get(v, 0)) + 1
			if int(counts[v]) >= 2:
				return "COLUMN %d HOLDS TWO %ds." % [c + 1, v]
	for r in range(n):
		for c in range(n - 1):
			var s := hsign(level, r, c)
			if s != 0:
				var a := int(cells[r * n + c])
				var b := int(cells[r * n + c + 1])
				if (s == 1 and not (a < b)) or (s == -1 and not (a > b)):
					return "MARK AT ROW %d COL %d IS BROKEN." % [r + 1, c + 1]
	for r in range(n - 1):
		for c in range(n):
			var s := vsign(level, r, c)
			if s != 0:
				var a := int(cells[r * n + c])
				var b := int(cells[(r + 1) * n + c])
				if (s == 1 and not (a < b)) or (s == -1 and not (a > b)):
					return "MARK BELOW ROW %d COL %d IS BROKEN." % [r + 1, c + 1]
	return "NO CONFLICT YET."


static func hint_index(level: Dictionary, cells: Array) -> int:
	var sol := solution_values(level)
	for i in range(sol.size()):
		if is_given(level, i):
			continue
		var v := int(cells[i]) if i < cells.size() else 0
		if v != int(sol[i]):
			return i
	return -1


static func hint_steps(level: Dictionary, cells: Array, idx: int) -> int:
	var n := grid_size(level)
	var sol := solution_values(level)
	if idx < 0 or idx >= sol.size() or n <= 0:
		return 0
	var cur := int(cells[idx]) if idx < cells.size() else 1
	return (int(sol[idx]) - cur + n) % n


static func rating_for(taps: int, par: int) -> String:
	if taps <= par:
		return RATING_CLEAN
	if taps <= par + 4:
		return RATING_STEADY
	return RATING_LATE


static func rating_rank(r: String) -> int:
	if r == RATING_CLEAN:
		return 3
	if r == RATING_STEADY:
		return 2
	if r == RATING_LATE:
		return 1
	return 0


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return 0


static func first_unsolved_in_chapter(levels: Array, solved: Dictionary, chapter: int) -> int:
	var first_in_ch := -1
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if int(lv.get("chapter", -1)) != chapter:
			continue
		if first_in_ch < 0:
			first_in_ch = i
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return first_in_ch if first_in_ch >= 0 else 0


static func count_solved(levels: Array, solved: Dictionary) -> int:
	var n := 0
	for lv in levels:
		if bool(solved.get(str(int((lv as Dictionary).get("id", -1))), false)):
			n += 1
	return n


static func count_seen_notes(notes: Array, seen: Dictionary) -> int:
	var n := 0
	for note in notes:
		if bool(seen.get(str((note as Dictionary).get("id", "")), false)):
			n += 1
	return n


static func level_by_id(levels: Array, id: int) -> int:
	for i in range(levels.size()):
		if int((levels[i] as Dictionary).get("id", -1)) == id:
			return i
	return -1
