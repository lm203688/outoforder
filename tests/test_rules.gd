extends SceneTree
## Headless rule test for Compile Errors: Out of Order.
## Verifies every stored campaign and daily form, all rule-failure branches,
## wheel arithmetic, hint progression, rating boundaries and progress helpers.
## Run: godot --headless --path . --quit-after 120000 --script tests/test_rules.gd

const E = preload("res://scripts/engine.gd")

var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 60:
			print("FAIL ", msg)


func _init() -> void:
	var raw := FileAccess.get_file_as_string("res://data/levels.json")
	var parsed = JSON.parse_string(raw)
	_ck(typeof(parsed) == TYPE_DICTIONARY, "levels.json parses")
	if typeof(parsed) != TYPE_DICTIONARY:
		_finish()
		return
	var data: Dictionary = parsed
	var levels: Array = data.get("levels", [])
	var daily: Array = data.get("daily", [])
	var chapters: Array = data.get("chapters", [])
	var notes: Array = data.get("notes", [])
	_ck(levels.size() == 90, "90 campaign forms")
	_ck(daily.size() == 366, "366 daily proofs")
	_ck(chapters.size() == 6, "6 chapters")
	_ck(notes.size() == 8, "8 notes")
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		_ck(int(lv.get("id", -1)) == i, "campaign id %d" % i)
		_ck(int(lv.get("chapter", -1)) == int(i / 15), "campaign chapter %d" % i)
		var ch: Dictionary = chapters[int(i / 15)]
		_ck(E.grid_size(lv) == int(ch.get("n", 0)), "campaign size %d" % i)
		_verify_puzzle(lv, "campaign %d" % i)
	for d in daily:
		_verify_puzzle(d as Dictionary, "daily %s" % str((d as Dictionary).get("key", "")))
	var keys := {}
	for d in daily:
		var k := str((d as Dictionary).get("key", ""))
		_ck(not keys.has(k), "unique daily key " + k)
		keys[k] = true
	_ck(keys.has("02-29") and keys.has("01-01") and keys.has("12-31"), "daily keys include leap day and year ends")

	# Rule API branches on the opening form.
	var lv0: Dictionary = levels[0]
	var n0: int = E.grid_size(lv0)
	var start: Array = E.start_values(lv0)
	var sol: Array = E.solution_values(lv0)
	_ck(start.size() == n0 * n0 and sol.size() == n0 * n0, "cell vector lengths")
	_ck(start != sol, "opening differs from answer")
	_ck(not E.is_solved(lv0, start), "opening not solved")
	_ck(E.is_solved(lv0, sol), "solution solves")
	_ck(E.matches_solution(lv0, sol), "matches_solution true at answer")
	_ck(not E.matches_solution(lv0, start), "matches_solution false at opening")
	_ck(E.first_conflict(lv0, start) != "NO CONFLICT YET.", "opening reports a conflict")
	# Out-of-range values and wrong vector sizes are rejected.
	var bad: Array = sol.duplicate()
	bad[0] = 0
	_ck(not E.is_solved(lv0, bad), "zero value rejected")
	bad[0] = n0 + 1
	_ck(not E.is_solved(lv0, bad), "oversize value rejected")
	_ck(not E.is_solved(lv0, sol.slice(0, sol.size() - 1)), "short vector rejected")
	# Every failure type: duplicate row, duplicate column, broken wedge, changed given.
	_ck(_mutated_unsolved(lv0, sol, "row"), "duplicate row rejected")
	_ck(_mutated_unsolved(lv0, sol, "col"), "duplicate column rejected")
	_ck(_mutated_unsolved(lv0, sol, "hmark"), "broken horizontal wedge rejected")
	_ck(_mutated_unsolved(lv0, sol, "vmark"), "broken vertical wedge rejected")
	_ck(_mutated_unsolved(lv0, sol, "given"), "changed printed cell rejected")
	var dup_row: Array = sol.duplicate()
	dup_row[1] = int(dup_row[0])
	_ck(E.first_conflict(lv0, dup_row).begins_with("ROW 1 HOLDS TWO"), "row conflict names row and value")
	var dup_col: Array = sol.duplicate()
	for c2 in range(n0):
		dup_col[n0 + c2] = int(sol[n0 + ((c2 - 1 + n0) % n0)])
	_ck(E.first_conflict(lv0, dup_col).begins_with("COLUMN 1 HOLDS TWO"), "column conflict names column and value")
	# Wheel arithmetic: cycle and uncycle are inverses; givens never move.
	var cur: Array = start.duplicate()
	for k in range(n0):
		var prev: Array = cur.duplicate()
		cur = E.cycle_value(lv0, cur, 1)
		if E.is_given(lv0, 1):
			_ck(cur == prev, "given cell does not move k=%d" % k)
		else:
			_ck(int(cur[1]) == (int(prev[1]) % n0) + 1, "cycle increments mod n k=%d" % k)
		cur = E.uncycle_value(lv0, cur, 1)
		_ck(cur == prev, "uncycle inverse k=%d" % k)
		cur = E.cycle_value(lv0, cur, 1)
	if not E.is_given(lv0, 1):
		_ck(cur == start, "full wheel returns opening")
	# Hint progression from opening to answer on every puzzle.
	hint_progression(levels[0], "campaign 0")
	hint_progression(levels[77], "campaign 77")
	hint_progression(levels[89], "campaign 89")
	hint_progression(daily[365], "daily 365")
	# Rating boundaries.
	_ck(E.rating_for(4, 4) == E.RATING_CLEAN, "rating at par clean")
	_ck(E.rating_for(5, 4) == E.RATING_STEADY, "rating par+1 steady")
	_ck(E.rating_for(8, 4) == E.RATING_STEADY, "rating par+4 steady")
	_ck(E.rating_for(9, 4) == E.RATING_LATE, "rating par+5 heavy")
	_ck(E.rating_for(12, 4) == E.RATING_LATE, "rating budget heavy")
	_ck(E.rating_rank(E.RATING_CLEAN) > E.rating_rank(E.RATING_STEADY), "clean above working")
	_ck(E.rating_rank(E.RATING_STEADY) > E.rating_rank(E.RATING_LATE), "working above heavy")
	_ck(E.rating_rank(E.RATING_LATE) > E.rating_rank(""), "heavy above empty")
	# Progress helpers.
	var solved := {"0": true, "1": true, "15": true}
	_ck(E.count_solved(levels, solved) == 3, "count_solved")
	_ck(E.first_unsolved(levels, solved) == 2, "first_unsolved skips solved")
	_ck(E.first_unsolved_in_chapter(levels, solved, 0) == 2, "first unsolved in chapter 0")
	_ck(E.first_unsolved_in_chapter(levels, solved, 1) == 16, "first unsolved in chapter 1")
	var all_ch0 := {}
	for i in range(15):
		all_ch0[str(i)] = true
	_ck(E.first_unsolved_in_chapter(levels, all_ch0, 0) == 0, "all solved chapter returns first")
	_ck(E.level_by_id(levels, 89) == 89, "level_by_id found")
	_ck(E.level_by_id(levels, 999) == -1, "level_by_id missing")
	_ck(E.count_seen_notes(notes, {"rail": true, "raise": true}) == 2, "count_seen_notes")
	_finish()


func _mutated_unsolved(lv: Dictionary, sol: Array, kind: String) -> bool:
	var n: int = E.grid_size(lv)
	var x: Array = sol.duplicate()
	if kind == "row":
		# Swap two cells in row 0 that differ; this creates a duplicate somewhere in row 0 only if n>2.
		x[1] = int(x[0])
	elif kind == "col":
		x[n] = int(x[0])
	elif kind == "hmark":
		var found := false
		for r in range(n):
			for c in range(n - 1):
				if E.hsign(lv, r, c) != 0:
					var a := r * n + c
					var b := a + 1
					var tmp: int = int(x[a])
					x[a] = int(x[b])
					x[b] = tmp
					found = true
					break
			if found:
				break
	elif kind == "vmark":
		var found2 := false
		for r in range(n - 1):
			for c in range(n):
				if E.vsign(lv, r, c) != 0:
					var a2 := r * n + c
					var b2 := a2 + n
					var tmp2: int = int(x[a2])
					x[a2] = int(x[b2])
					x[b2] = tmp2
					found2 = true
					break
			if found2:
				break
	elif kind == "given":
		for i in range(n * n):
			if E.is_given(lv, i):
				x[i] = (int(x[i]) % n) + 1
				break
	return not E.is_solved(lv, x) and not E.matches_solution(lv, x)


func hint_progression(lv: Dictionary, label: String) -> void:
	var cur: Array = E.start_values(lv)
	var sol: Array = E.solution_values(lv)
	var n: int = E.grid_size(lv)
	var par: int = int(lv.get("par", 0))
	var taps := 0
	var calls := 0
	_ck(E.hint_index(lv, cur) >= 0, label + " hint exists at opening")
	_ck(E.hint_index(lv, sol) == -1, label + " no hint at answer")
	while not E.is_solved(lv, cur):
		var idx: int = E.hint_index(lv, cur)
		_ck(idx >= 0 and idx < n * n, label + " hint index range")
		if idx < 0:
			break
		_ck(not E.is_given(lv, idx), label + " hint avoids printed cell")
		_ck(int(cur[idx]) != int(sol[idx]), label + " hint points to differing cell")
		var steps: int = E.hint_steps(lv, cur, idx)
		_ck(steps >= 1 and steps < n, label + " hint steps in 1..n-1")
		_ck((int(cur[idx]) - 1 + steps) % n + 1 == int(sol[idx]), label + " hint steps reach target")
		for s in range(steps):
			cur = E.cycle_value(lv, cur, idx)
			taps += 1
		calls += 1
		_ck(calls <= n * n, label + " hint terminates")
		if taps > par + n * n:
			break
	_ck(E.is_solved(lv, cur), label + " hint progression solves")
	_ck(taps == par, label + " hint progression uses exact par")
	_ck(calls <= n * n, label + " hint calls bounded")


func _verify_puzzle(p: Dictionary, label: String) -> void:
	var n: int = E.grid_size(p)
	_ck(n >= 4 and n <= 6, label + " size range")
	var N := n * n
	var grid: Array = E.solution_values(p)
	var start: Array = E.start_values(p)
	var given: Array = p.get("given", [])
	var hsign: Array = p.get("hsign", [])
	var vsign: Array = p.get("vsign", [])
	_ck(grid.size() == N and start.size() == N and given.size() == N, label + " vector sizes")
	_ck(hsign.size() == N and vsign.size() == N, label + " mark vector sizes")
	_ck(E.is_solved(p, grid), label + " stored grid satisfies rules")
	_ck(E.matches_solution(p, grid), label + " solution matches grid")
	_ck(not E.is_solved(p, start), label + " opening unsolved")
	# Row and column Latin checks, cell range, given/start consistency.
	for r in range(n):
		var seen := {}
		for c in range(n):
			var i := r * n + c
			var v := int(grid[i])
			_ck(v >= 1 and v <= n, label + " cell range %d" % i)
			_ck(not seen.has(v), label + " row Latin %d,%d" % [r, c])
			seen[v] = true
	for c in range(n):
		var seen := {}
		for r in range(n):
			var v := int(grid[r * n + c])
			_ck(not seen.has(v), label + " col Latin %d,%d" % [r, c])
			seen[v] = true
	var par := 0
	var givens_n := 0
	for i in range(N):
		var is_g: bool = int(given[i]) == 1
		if is_g:
			givens_n += 1
			_ck(int(start[i]) == int(grid[i]), label + " given fixed %d" % i)
			_ck(E.is_given(p, i), label + " is_given %d" % i)
		else:
			_ck(int(start[i]) != int(grid[i]), label + " movable differs %d" % i)
			_ck(not E.is_given(p, i), label + " not given %d" % i)
			par += (int(grid[i]) - int(start[i]) + n) % n
	_ck(givens_n >= 0 and givens_n <= 5, label + " given count sane")
	_ck(int(p.get("par", -1)) == par, label + " par exact")
	_ck(int(p.get("budget", -1)) == par + 8, label + " budget par+8")
	# Mark consistency and hsign/vsign accessors.
	var ns := 0
	for r in range(n):
		for c in range(n):
			var i := r * n + c
			if c < n - 1 and int(hsign[i]) != 0:
				ns += 1
				_ck(E.hsign(p, r, c) == int(hsign[i]), label + " hsign accessor %d" % i)
				if int(hsign[i]) == 1:
					_ck(int(grid[i]) < int(grid[i + 1]), label + " hmark < %d" % i)
				else:
					_ck(int(grid[i]) > int(grid[i + 1]), label + " hmark > %d" % i)
			if r < n - 1 and int(vsign[i]) != 0:
				ns += 1
				_ck(E.vsign(p, r, c) == int(vsign[i]), label + " vsign accessor %d" % i)
				if int(vsign[i]) == 1:
					_ck(int(grid[i]) < int(grid[i + n]), label + " vmark < %d" % i)
				else:
					_ck(int(grid[i]) > int(grid[i + n]), label + " vmark > %d" % i)
	_ck(int(p.get("signs", -1)) == ns, label + " sign count exact")
	# Wheel checks on every cell: cycle n times returns start; givens frozen.
	for i in range(N):
		var arr: Array = start.duplicate()
		for k in range(n):
			arr = E.cycle_value(p, arr, i)
			if E.is_given(p, i):
				_ck(int(arr[i]) == int(start[i]), label + " given frozen %d" % i)
			else:
				_ck(int(arr[i]) == (int(start[i]) - 1 + k + 1) % n + 1, label + " cycle value %d,%d" % [i, k])
		_ck(int(arr[i]) == int(start[i]), label + " cycle wraps %d" % i)
		var back: Array = E.cycle_value(p, start, i)
		back = E.uncycle_value(p, back, i)
		_ck(back == start, label + " cycle/uncycle inverse %d" % i)


func _finish() -> void:
	print("RULES %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 2)
