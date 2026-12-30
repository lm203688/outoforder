extends SceneTree
## Dump the concrete board facts shown on the public pages straight from the
## shipping rules engine, so the website can never drift from the game data.
## Run: godot --headless --path . --script tests/dump_web_facts.gd

const E = preload("res://scripts/engine.gd")


func _fact(lv: Dictionary) -> Dictionary:
	var n: int = E.grid_size(lv)
	var start: Array = E.start_values(lv)
	var sol: Array = E.solution_values(lv)
	var h: int = E.hint_index(lv, start)
	var out := {
		"n": n,
		"name": str(lv.get("name", "")),
		"key": str(lv.get("key", "")),
		"par": int(lv.get("par", 0)),
		"budget": int(lv.get("budget", 0)),
		"signs": int(lv.get("signs", 0)),
		"start": start,
		"grid": sol,
		"given": [],
		"hint_idx": h,
		"hint_row": int(h / n) + 1,
		"hint_col": h % n + 1,
		"hint_from": int(start[h]) if h >= 0 else 0,
		"hint_to": int(sol[h]) if h >= 0 else 0,
		"hint_steps": E.hint_steps(lv, start, h) if h >= 0 else 0,
		"hint_message": ("ROW %d COL %d SHOULD BE %d / %d TAPS." % [int(h / n) + 1, h % n + 1, int(sol[h]), E.hint_steps(lv, start, h)]) if h >= 0 else "",
		"opening_conflict": E.first_conflict(lv, start),
		"opening_solved": E.is_solved(lv, start),
		"grid_solved": E.is_solved(lv, sol),
	}
	var g: Array = []
	for i in range(n * n):
		if E.is_given(lv, i):
			g.append(i)
	out["given"] = g
	return out


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var levels: Array = data.get("levels", [])
	var daily: Dictionary = {}
	for d in data.get("daily", []):
		if str((d as Dictionary).get("key", "")) == "01-06":
			daily = d
	var facts := {
		"campaign_count": levels.size(),
		"daily_count": (data.get("daily", []) as Array).size(),
		"chapter_count": (data.get("chapters", []) as Array).size(),
		"note_count": (data.get("notes", []) as Array).size(),
		"form1": _fact(levels[0]),
		"form8": _fact(levels[7]),
		"form90": _fact(levels[89]),
		"daily0106": _fact(daily),
	}
	var dir := DirAccess.open("res://")
	if dir != null and not dir.dir_exists("docs"):
		dir.make_dir("docs")
	var f := FileAccess.open("res://docs/web_facts.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(facts, "  "))
	f.close()
	print("WEB FACTS WROTE form1=", facts["form1"]["hint_message"], " form8=", facts["form8"]["hint_message"], " form90=", facts["form90"]["hint_message"], " daily=", facts["daily0106"]["hint_message"])
	quit(0)
