extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: Out of Order.
## Run: godot --headless --path . --quit-after 120000 --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 60:
			print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _buttons_ok(label: String) -> void:
	_ck(main.buttons.size() > 0, label + " has registered buttons")
	var w: float = main.size.x
	var h: float = main.size.y
	var ids: Array = main.buttons.keys()
	for id in ids:
		var r: Rect2 = main.buttons[id]
		_ck(r.size.y >= 44.0, "%s button %s height %.1f >= 44" % [label, str(id), r.size.y])
		_ck(r.size.x >= 44.0, "%s button %s width %.1f >= 44" % [label, str(id), r.size.x])
		_ck(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= w + 0.5 and r.end.y <= h + 0.5,
			"%s button %s inside viewport: %s" % [label, str(id), str(r)])
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Rect2 = main.buttons[ids[i]]
			var b: Rect2 = main.buttons[ids[j]]
			_ck(not a.grow(-0.5).intersects(b.grow(-0.5)),
				"%s buttons %s and %s do not overlap" % [label, str(ids[i]), str(ids[j])])
	# Clickable cells must also clear 44 logical px and stay inside the card.
	for hit in main.cell_hits:
		var cr: Rect2 = hit["rect"]
		_ck(cr.size.x >= 44.0 and cr.size.y >= 44.0, "%s cell %d >= 44 (%.1f)" % [label, int(hit["idx"]), cr.size.x])
		_ck(cr.position.x >= 0.0 and cr.end.x <= w and cr.position.y >= 0.0 and cr.end.y <= h, "%s cell %d inside viewport" % [label, int(hit["idx"])])
	for i in range(main.cell_hits.size()):
		for j in range(i + 1, main.cell_hits.size()):
			var ca: Rect2 = main.cell_hits[i]["rect"]
			var cb: Rect2 = main.cell_hits[j]["rect"]
			_ck(not ca.grow(-0.5).intersects(cb.grow(-0.5)), "%s cells %d and %d do not overlap" % [label, int(main.cell_hits[i]["idx"]), int(main.cell_hits[j]["idx"])])


func _tap_button(id: String) -> void:
	_ck(main.buttons.has(id), "button exists: " + id)
	if main.buttons.has(id):
		main._pointer_down((main.buttons[id] as Rect2).get_center())


func _tap_cell(idx: int) -> void:
	for hit in main.cell_hits:
		if int(hit["idx"]) == idx:
			var r: Rect2 = hit["rect"]
			main._pointer_down(r.get_center())
			return
	_ck(false, "cell hit exists: %d" % idx)


func _solve_pointer() -> void:
	var sol: Array = E.solution_values(main.level)
	var n: int = E.grid_size(main.level)
	for i in range(n * n):
		if E.is_given(main.level, i):
			continue
		var guard := 0
		while not main.solved and int(main.cells[i]) != int(sol[i]) and guard <= n:
			_tap_cell(i)
			guard += 1


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-31"

	# Data and fonts.
	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.levels.size() == 90 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.notes.size() == 8 and main.chapters.size() == 6 and main.note_by_id.size() == 8, "notes and chapters loaded")
	_ck(main.COACH_RULE.length() <= 120, "coach rule <= 120 characters")

	# First-run coach appears automatically and has a >=44 button.
	_reset(false, false)
	main._go_coach()
	await _frames(2)
	_ck(main.screen == "coach", "coach screen shown on first run")
	_ck(main.buttons.has("coach_start"), "coach start button registered")
	_buttons_ok("coach")
	_tap_button("coach_start")
	await _frames(3)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "coach opens first proof in one tap")
	_ck(bool(main.progress["coach_seen"]), "coach seen flag saved")
	_ck(not main.solved and main.taps_used == 0 and main.history.is_empty(), "proof 1 starts fresh")
	_ck(main.cells == E.start_values(main.level), "proof 1 opening values loaded")
	var n0: int = E.grid_size(main.level)
	_ck(main.cell_hits.size() == n0 * n0, "proof 1 exposes every cell hit zone")
	_ck(main.buttons.has("undo") and main.buttons.has("restart") and main.buttons.has("hint") and main.buttons.has("to_ledger"), "game controls registered")
	_ck(main.buttons.has("manual_game") == false, "no hidden manual button on game")
	_buttons_ok("game proof 1")
	_ck(str(main.message).contains("TAP A FIGURE"), "fresh proof prompts a tap")

	# Hint does not move the board and points to the first differing editable cell.
	main._on_button("hint")
	var h0: int = main.hint_idx
	_ck(h0 >= 0 and h0 < n0 * n0 and not E.is_given(main.level, h0), "hint points to an editable cell without tapping")
	_ck(main.taps_used == 0 and main.cells == E.start_values(main.level), "hint leaves values unchanged")
	_ck(str(main.message).contains("ROW ") and str(main.message).contains("SHOULD BE"), "hint names cell and target")

	# Printed cell refuses without spending a tap.
	var given_idx := -1
	for i in range(n0 * n0):
		if E.is_given(main.level, i):
			given_idx = i
			break
	_ck(given_idx >= 0, "form 1 has a printed cell")
	var before_given: Array = main.cells.duplicate()
	_tap_cell(given_idx)
	_ck(main.cells == before_given and main.taps_used == 0, "printed cell refuses tap and spends no ink")
	_ck(str(main.message).contains("PRINTED FIGURES ARE FIXED"), "printed refusal explains")

	# Solve proof 1 by pointer only.
	_solve_pointer()
	await _frames(2)
	_ck(main.cells == E.solution_values(main.level), "proof 1 pointer solve reaches answer")
	_ck(main.taps_used == int(main.level.get("par", 0)), "proof 1 uses exact par")
	_ck(main.solved and not main.failed, "proof 1 solves")
	_ck(main.run_rating == E.RATING_CLEAN and main.stored_rating == E.RATING_CLEAN, "proof 1 clean proof")
	_ck(bool(main.progress["solved"].get("0", false)), "proof 1 saved solved")
	_ck(str(main.progress["ratings"].get("0", "")) == E.RATING_CLEAN, "proof 1 rating saved")
	_ck(bool(main.progress["seen"].get("rail", false)), "proof 1 unlocks Note I")
	await _frames(3)
	_ck(main.buttons.has("next") and main.buttons.has("replay") and main.buttons.has("pages"), "solved overlay controls registered")
	_buttons_ok("solved overlay")
	_ck(main.cell_hits.is_empty(), "solved form removes cell hit zones")
	var locked_taps: int = main.taps_used
	var locked_state: Array = main.cells.duplicate()
	main._toggle_cell(0)
	main._undo()
	_ck(main.taps_used == locked_taps and main.cells == locked_state, "solved form ignores toggle and undo")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved) == TYPE_DICTIONARY and saved["solved"].has("0"), "save file contains proof 1")

	# Next advances to proof 2 fresh.
	_tap_button("next")
	await _frames(3)
	_ck(main.level_index == 1 and not main.solved and main.taps_used == 0 and main.history.is_empty(), "next opens proof 2 fresh")
	_buttons_ok("game proof 2")

	# Reopening proof 1 shows the stored solution and rating.
	main._start_level(0)
	await _frames(2)
	_ck(main.solved and main.stored_rating == E.RATING_CLEAN and main.taps_used == int(main.level.get("par", 0)), "reopened proof 1 shows solved view")
	_ck(main.cells == E.solution_values(main.level), "reopened proof 1 shows stored answer")
	_ck(main.run_rating == E.RATING_CLEAN, "reopened proof 1 shows rating")

	# Failure path: spending ink on an editable cell without solving.
	main._start_level(1, true)
	await _frames(2)
	_buttons_ok("game proof 2 fresh")
	var budget: int = int(main.level.get("budget", 0))
	_ck(budget == int(main.level.get("par", 0)) + 8, "proof 2 budget par + 8")
	var editable := -1
	for i in range(E.grid_size(main.level) * E.grid_size(main.level)):
		if not E.is_given(main.level, i):
			editable = i
			break
	_ck(editable >= 0, "proof 2 has an editable cell for budget test")
	for k in range(budget):
		if main.failed:
			break
		main._toggle_cell(editable)
	await _frames(2)
	_ck(main.failed and not main.solved, "budget exhaustion marks proof failed")
	_ck(main.taps_used == budget, "failed at exactly budget taps")
	_ck(str(main.message).contains("INK SPENT"), "failed message names ink spent")
	_ck(main.buttons.has("undo") and main.buttons.has("restart") and not main.buttons.has("hint"), "failed overlay offers undo and restart only")
	_buttons_ok("failed overlay")
	var before_fail: Array = main.cells.duplicate()
	main._toggle_cell(editable)
	main._toggle_cell(editable)
	_ck(main.cells == before_fail and main.taps_used == budget, "failed form ignores repeated cell taps")
	_tap_button("undo")
	await _frames(2)
	_ck(not main.failed and main.taps_used == budget - 1, "undo clears failed state and refunds one tap")
	_ck(main.buttons.has("hint") and main.buttons.has("hint"), "undo restores open-form controls")
	await _frames(2)
	_buttons_ok("game after undo")
	_tap_button("restart")
	await _frames(2)
	_ck(not main.failed and main.taps_used == 0 and main.history.is_empty(), "restart clears tap count and history")
	_ck(main.cells == E.start_values(main.level), "restart restores opening values")
	_ck(str(main.message).contains("OPENING PROOF RESTORED"), "restart feedback")
	main._undo()
	_ck(main.taps_used == 0 and str(main.message).contains("NOTHING TO UNDO"), "empty undo feedback")

	# Hint + undo on proof 3.
	main._start_level(2, true)
	await _frames(2)
	main._hint()
	var h_idx: int = main.hint_idx
	_ck(h_idx >= 0 and h_idx < E.grid_size(main.level) * E.grid_size(main.level), "hint returns an in-range cell")
	_ck(main.taps_used == 0 and main.cells == E.start_values(main.level), "hint leaves proof unchanged")
	main._hint()
	_ck(main.hint_idx == h_idx, "hint is deterministic")
	var before_h: Array = main.cells.duplicate()
	main._toggle_cell(h_idx)
	var n3: int = E.grid_size(main.level)
	_ck(main.taps_used == 1 and int(main.cells[h_idx]) == (int(before_h[h_idx]) % n3) + 1, "tap raises hinted cell by one")
	_ck(main.hint_idx == -1, "tap clears old hint")
	main._undo()
	_ck(main.taps_used == 0 and main.cells == before_h, "undo reverses one tap")
	main._restart()
	_ck(main.taps_used == 0 and main.history.is_empty(), "restart from zero stays clean")

	# Title navigation and all title buttons.
	main._go_title()
	await _frames(2)
	_ck(main.screen == "title", "go title")
	_ck(main.buttons.has("begin") and main.buttons.has("daily") and main.buttons.has("ledger") and main.buttons.has("codex") and main.buttons.has("manual") and main.buttons.has("settings"), "title registers all main buttons")
	_buttons_ok("title")

	# Manual -> back, and manual -> start.
	_tap_button("manual")
	await _frames(2)
	_ck(main.screen == "manual" and main.buttons.has("manual_back") and main.buttons.has("manual_start"), "manual opens")
	_buttons_ok("manual")
	_tap_button("manual_back")
	await _frames(2)
	_ck(main.screen == "title", "manual back returns title")
	_tap_button("manual")
	await _frames(2)
	_tap_button("manual_start")
	await _frames(3)
	_ck(main.screen == "game" and not main.solved and main.level_index == 1, "manual start opens first unsolved fresh")
	_buttons_ok("game from manual")

	# Manual from game returns to the same proof.
	main._go_manual("game")
	await _frames(2)
	_tap_button("manual_back")
	await _frames(2)
	_ck(main.screen == "game" and main.level_index == 1, "manual from game returns to game")

	# Proof index: chapter tabs, 15 tiles, prev/next, opening a proof.
	main._go_ledger()
	await _frames(2)
	_ck(main.screen == "ledger" and main.chapter_view == 0, "index opens on current chapter")
	for i in range(6):
		_ck(main.buttons.has("ch:%d" % i), "chapter tab %d exists" % i)
	for slot in range(15):
		_ck(main.buttons.has("lvl:%d" % slot), "chapter tile %d exists" % slot)
	_buttons_ok("proof index")
	_tap_button("ch:5")
	await _frames(2)
	_ck(main.chapter_view == 5 and main.buttons.has("lvl:75") and main.buttons.has("lvl:89"), "chapter tab 5 shows proofs 76..90")
	_buttons_ok("index chapter 6")
	_tap_button("ledger_prev")
	await _frames(2)
	_ck(main.chapter_view == 4, "index prev decrements chapter")
	_tap_button("ledger_next")
	await _frames(2)
	_ck(main.chapter_view == 5, "index next increments chapter")
	main._on_button("ledger_next")
	_ck(main.chapter_view == 5, "index next clamps at last chapter")
	_tap_button("lvl:75")
	await _frames(3)
	_ck(main.screen == "game" and main.level_index == 75 and not main.solved, "open proof 76 from index")
	_buttons_ok("game proof 76")
	_tap_button("to_ledger")
	await _frames(2)
	_ck(main.screen == "ledger" and main.chapter_view == 5, "game back returns to chapter")
	_tap_button("ledger_back")
	await _frames(2)
	_ck(main.screen == "title", "index back returns title")

	# Notes: locked note refuses, unlocked note opens, page navigation works.
	main._go_codex(0)
	await _frames(2)
	_ck(main.screen == "codex" and main.codex_page == 0, "notes open page 1")
	for i in range(4):
		_ck(main.buttons.has("note:%d" % i), "note tile %d registered" % i)
	_buttons_ok("notes page 1")
	_tap_button("note:1")
	_ck(main.screen == "codex" and str(main.message).contains("SEALED"), "locked note refuses and explains")
	_tap_button("note:0")
	await _frames(2)
	_ck(main.screen == "detail" and main.codex_detail == 0 and str(main.notes[0].get("id", "")) == "rail", "unlocked note opens")
	_ck(main.buttons.has("detail_back") and main.buttons.has("detail_pages"), "detail has both buttons")
	_buttons_ok("note detail")
	_tap_button("detail_back")
	await _frames(2)
	_ck(main.screen == "codex" and main.codex_page == 0, "detail back returns notes")
	_tap_button("codex_next")
	await _frames(2)
	_ck(main.codex_page == 1 and main.buttons.has("note:4") and main.buttons.has("note:7"), "notes page 2 shows notes 5..8")
	_buttons_ok("notes page 2")
	_tap_button("codex_prev")
	await _frames(2)
	_ck(main.codex_page == 0, "notes prev returns page 1")
	_tap_button("codex_back")
	await _frames(2)
	_ck(main.screen == "title", "notes back returns title")

	# Settings: sound toggle, two-tap erase confirm.
	main._go_settings()
	await _frames(2)
	_ck(main.screen == "settings" and main.buttons.has("sound") and main.buttons.has("erase") and main.buttons.has("back_settings"), "settings controls registered")
	_buttons_ok("settings")
	var snd_before: bool = main._sound_on()
	_tap_button("sound")
	await _frames(2)
	_ck(main._sound_on() != snd_before, "sound button toggles state")
	_tap_button("sound")
	await _frames(2)
	_ck(main._sound_on() == snd_before, "sound button toggles back")
	_tap_button("erase")
	await _frames(2)
	_ck(main.screen == "settings" and main.reset_armed_t > 0.0 and bool(main.progress["solved"].get("0", false)), "first erase tap only arms confirmation")
	_buttons_ok("settings armed")
	_tap_button("erase")
	await _frames(3)
	_ck(main.screen == "title" and main.progress["solved"].is_empty() and main.progress["seen"].is_empty(), "second erase tap clears progress")
	_ck(bool(main.progress["coach_seen"]), "erase keeps coach seen")
	var saved_after_erase = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved_after_erase) == TYPE_DICTIONARY and saved_after_erase["solved"].is_empty(), "erased save written")

	# Daily proof: deterministic date, pointer solve, repeat, replay, all 366 keys present.
	_reset(false, true)
	main._go_title()
	await _frames(2)
	_tap_button("daily")
	await _frames(3)
	_ck(main.screen == "game" and main.is_daily and main.daily_date == "2026-12-31", "daily starts for local date")
	_ck(main.level.has("start") and not main.level.has("id"), "daily uses daily shape")
	_ck(str(main.level.get("key", "")) == "12-31", "daily key matches date")
	_ck(not main.solved and main.taps_used == 0, "fresh daily is unsolved")
	_buttons_ok("daily fresh")
	_solve_pointer()
	await _frames(2)
	_ck(main.solved and main.taps_used == int(main.level.get("par", 0)), "daily solved by pointer at par")
	_ck(str(main.progress["daily"].get("2026-12-31", "")) == E.RATING_CLEAN, "daily rating saved")
	_ck(main.buttons.has("next") and main.buttons.has("replay") and not main.buttons.has("pages"), "daily overlay has done and again")
	_buttons_ok("daily solved")
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "title", "daily done returns title")
	main._start_daily()
	await _frames(2)
	_ck(main.solved and main.stored_rating == E.RATING_CLEAN, "reopened daily shows saved solve")
	_tap_button("replay")
	await _frames(3)
	_ck(not main.solved and main.taps_used == 0 and main.cells == E.start_values(main.level), "daily again resets fresh")
	for dd in main.daily:
		main.today_override = "2028-" + str((dd as Dictionary).get("key", "01-01"))
		main._start_daily(true)
		_ck(str(main.level.get("key", "")) == str((dd as Dictionary).get("key", "")), "daily key lookup " + str((dd as Dictionary).get("key", "")))
	main.today_override = "2026-12-31"

	# Full 90-proof campaign sweep using pointer taps only, then verify notes and save.
	_reset(false, true)
	for i in range(main.levels.size()):
		main._start_level(i, true)
		await _frames(2)
		_ck(main.screen == "game" and main.level_index == i and not main.solved, "sweep starts proof %d" % i)
		var ns: int = E.grid_size(main.level)
		_ck(main.cell_hits.size() == ns * ns, "sweep cell count proof %d" % i)
		_solve_pointer()
		await _frames(2)
		_ck(main.solved, "sweep solves proof %d by pointer" % i)
		_ck(main.taps_used == int(main.level.get("par", 0)), "sweep uses par on proof %d" % i)
		_ck(main.run_rating == E.RATING_CLEAN, "sweep clean rating proof %d" % i)
		_ck(bool(main.progress["solved"].get(str(i), false)), "sweep saved proof %d" % i)
	_ck(E.count_solved(main.levels, main.progress["solved"]) == 90, "all 90 campaign proofs solved")
	_ck(E.count_seen_notes(main.notes, main.progress["seen"]) == 8, "full campaign files all eight notes")
	for i in range(main.notes.size()):
		_ck(bool(main.progress["seen"].get(str(main.notes[i].get("id", "")), false)), "note unlocked %d" % i)
	for i in range(main.notes.size()):
		main._go_codex(0 if i < 4 else 1)
		await _frames(1)
		main._go_detail(i)
		await _frames(2)
		_ck(main.screen == "detail" and main.codex_detail == i, "note detail opens %d" % i)
		_buttons_ok("note detail %d" % i)
	main._go_title()
	await _frames(2)
	_ck(main.screen == "title" and main.buttons.has("begin"), "title after full sweep")
	_reset(true, true)
	main._go_title()
	main._write_save()
	await _frames(1)
	if fails == 0:
		print("SMOKE PASS %d checks, 0 fails" % checks)
		quit(0)
	else:
		print("SMOKE FAIL %d checks, %d fails" % [checks, fails])
		quit(1)
