extends Control
## Compile Errors: Out of Order - a calm Latin-and-inequality proof puzzle.
## Screens: coach, title, manual, proof index, game (campaign or daily), notes,
## detail, settings. All artwork is drawn in code; all audio is synthesized.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://struck_proof_save.json"
const COACH_RULE := "Tap a figure to raise it. Every row and column needs 1 through N, and every wedge must hold."

const BG := Color("1e101a")
const BG2 := Color("2a1625")
const PANEL := Color("321c2d")
const PANEL_HI := Color("46283f")
const LINE := Color("6b3b60")
const PAPER := Color("f6ead6")
const PAPER_HI := Color("fdf6e7")
const PAPER_DK := Color("d9c3a4")
const PAPER_LINE := Color("b09a7c")
const INK := Color("2a1a28")
const INK_SOFT := Color("5c4758")
const AMBER := Color("e98467")
const AMBER_HI := Color("ffc59e")
const BRASS := Color("b77a52")
const BRASS_DK := Color("5e3428")
const RED_INK := Color("9c2f3d")
const TEAL_OK := Color("8fd6c0")
const TEXT := Color("f8eee1")
const MUTED := Color("d4c3b4")
const DIM := Color("b09d99")
const GIVEN_TINT := Color("ead9bd")

var data: Dictionary = {}
var notes: Array = []
var note_by_id: Dictionary = {}
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var cells: Array = []
var taps_used := 0
var history: Array = []
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var hint_idx := -1
var codex_page := 0
var codex_detail := -1
var manual_from := "title"
var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var cell_hits: Array = []
var tap_pulse_t := 0.0
var tap_pulse_idx := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	if not bool(progress.get("coach_seen", false)):
		_go_coach()
	else:
		_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		notes = data.get("notes", [])
		chapters = data.get("chapters", [])
		levels = data.get("levels", [])
		daily = data.get("daily", [])
		for n in notes:
			note_by_id[str((n as Dictionary).get("id", ""))] = n
		for d in daily:
			daily_by_key[str((d as Dictionary).get("key", ""))] = d


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0
	if typeof(progress.get("coach_seen")) != TYPE_BOOL:
		progress["coach_seen"] = false


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "ProofTones"
	add_child(audio_player)
	streams["click"] = _make_wav([246.94, 311.13], 0.03, 0.16, "soft")
	streams["turn"] = _make_wav([293.66, 392.0], 0.06, 0.20, "reed")
	streams["success"] = _make_wav([329.63, 415.3, 493.88, 659.25, 880.0], 0.08, 0.22, "bell")
	streams["alarm"] = _make_wav([146.0, 104.0], 0.12, 0.22, "soft")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f := float(freqs[idx])
		var local := fmod(t, step) / step
		var env := (1.0 - local) * 0.8 + 0.06
		var s := sin(TAU * f * t)
		if timbre == "bell":
			s = s * 0.70 + sin(TAU * f * 2.0 * t) * 0.20 + sin(TAU * f * 3.0 * t) * 0.08
		elif timbre == "reed":
			s = s * 0.80 + sin(TAU * f * 2.0 * t) * 0.16
		else:
			s = s * 0.86 + sin(TAU * f * 2.0 * t) * 0.09
		var v := int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_md() -> String:
	var t := _today()
	if t.length() >= 5:
		return t.substr(t.length() - 5)
	return "12-31"


func _today_pretty() -> String:
	var t := _today()
	if t.length() < 10:
		return t
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s" % [t.substr(8, 2), months[mi]]


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


# ------------------------------------------------------------------ navigation
func _go_coach() -> void:
	screen = "coach"
	level = {}
	is_daily = false
	message = ""
	hint_idx = -1
	queue_redraw()


func _go_title() -> void:
	screen = "title"
	level = {}
	is_daily = false
	reset_armed_t = 0.0
	message = ""
	hint_idx = -1
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	message = ""
	hint_idx = -1
	queue_redraw()


func _go_ledger(chapter: int = -1) -> void:
	screen = "ledger"
	is_daily = false
	message = ""
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	elif not level.is_empty() and level.has("chapter"):
		chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	else:
		var first_i: int = E.first_unsolved(levels, progress["solved"])
		if first_i >= 0 and first_i < levels.size():
			chapter_view = clampi(int((levels[first_i] as Dictionary).get("chapter", 0)), 0, chapters.size() - 1)
		chapter_view = clampi(chapter_view, 0, chapters.size() - 1)
	hint_idx = -1
	queue_redraw()


func _go_codex(page: int = 0) -> void:
	screen = "codex"
	codex_detail = -1
	codex_page = clampi(page, 0, 1)
	message = ""
	queue_redraw()


func _go_detail(idx: int) -> void:
	if idx < 0 or idx >= notes.size():
		return
	codex_detail = idx
	codex_page = 0 if idx < 4 else 1
	screen = "detail"
	_play("click")
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	reset_armed_t = 0.0
	message = ""
	hint_idx = -1
	queue_redraw()


func _open_first() -> void:
	progress["coach_seen"] = true
	_write_save()
	var idx: int = E.first_unsolved(levels, progress["solved"])
	_start_level(idx, true)


func _set_fresh() -> void:
	cells = E.start_values(level)
	taps_used = 0
	history = []
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.0


func _load_solved_view() -> void:
	cells = E.solution_values(level)
	history = []
	hint_idx = -1
	var par: int = int(level.get("par", 1))
	if stored_rating == E.RATING_CLEAN:
		taps_used = par
	elif stored_rating == E.RATING_STEADY:
		taps_used = par + 2
	elif stored_rating == E.RATING_LATE:
		taps_used = par + 5
	else:
		taps_used = par
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	tap_pulse_t = 0.0
	tap_pulse_idx = -1


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	daily_date = ""
	chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	_set_fresh()
	stored_rating = ""
	if not fresh:
		var key := str(int(level.get("id", level_index)))
		if bool(progress["solved"].get(key, false)):
			stored_rating = str(progress["ratings"].get(key, ""))
			_load_solved_view()
	if not solved:
		message = "TAP A FIGURE TO RAISE IT."
		message_kind = "hint"
	progress["current"] = level_index
	screen = "game"
	_play("click")
	queue_redraw()


func _start_daily(fresh: bool = false) -> void:
	daily_date = _today()
	var key := _today_md()
	var src = daily_by_key.get(key)
	if not (src is Dictionary):
		src = daily[0]
	level = (src as Dictionary).duplicate(true)
	level["name"] = "Daily Proof"
	level["chapter"] = 0
	is_daily = true
	level_index = -1
	stored_rating = ""
	_set_fresh()
	if not fresh and str(progress["daily"].get(daily_date, "")) != "":
		stored_rating = str(progress["daily"].get(daily_date, ""))
		_load_solved_view()
	if not solved:
		message = "TODAY'S PROOF. RAISE THE FIGURES."
		message_kind = "hint"
	screen = "game"
	_play("click")
	queue_redraw()


func _toggle_cell(idx: int) -> void:
	if level.is_empty() or solved or failed:
		return
	var n: int = E.grid_size(level)
	if idx < 0 or idx >= n * n:
		return
	if E.is_given(level, idx):
		message = "PRINTED FIGURES ARE FIXED."
		message_kind = "warn"
		_play("alarm")
		queue_redraw()
		return
	cells = E.cycle_value(level, cells, idx)
	history.append(idx)
	taps_used += 1
	hint_idx = -1
	tap_pulse_t = 0.36
	tap_pulse_idx = idx
	var budget: int = int(level.get("budget", int(level.get("par", 1)) + 8))
	_play("turn")
	if E.is_solved(level, cells):
		_on_solved()
		return
	var r := int(idx / n)
	var c := idx % n
	var nv := int(cells[idx])
	if taps_used >= budget:
		failed = true
		message = "INK SPENT. UNDO A TAP OR RESTART."
		message_kind = "warn"
		_play("alarm")
	else:
		message = "ROW %d COL %d IS NOW %d.  %s" % [r + 1, c + 1, nv, E.first_conflict(level, cells)]
		if message.length() > 84:
			message = "ROW %d COL %d IS NOW %d." % [r + 1, c + 1, nv]
		message_kind = "info"
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	hint_idx = -1
	var par: int = int(level.get("par", 1))
	var r: String = E.rating_for(taps_used, par)
	run_rating = r
	if is_daily:
		var old_d := str(progress["daily"].get(daily_date, ""))
		if E.rating_rank(r) >= E.rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key := str(int(level.get("id", level_index)))
		progress["solved"][key] = true
		var old := str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
		var lid := str(level.get("note", ""))
		if lid != "":
			progress["seen"][lid] = true
	_write_save()
	message = "PROOF PASSED."
	message_kind = "success"
	solved_pulse_t = 0.9
	_play("success")
	queue_redraw()


func _undo() -> void:
	if level.is_empty() or solved:
		return
	if history.is_empty():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	var idx := int(history.pop_back())
	cells = E.uncycle_value(level, cells, idx)
	taps_used = maxi(0, taps_used - 1)
	failed = false
	run_rating = ""
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	message = "LAST TAP LIFTED.  TAP %d." % taps_used
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _restart() -> void:
	if level.is_empty() or solved:
		return
	_set_fresh()
	message = "OPENING PROOF RESTORED. TAP 0."
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _hint() -> void:
	if level.is_empty() or solved or failed:
		return
	var idx: int = E.hint_index(level, cells)
	if idx < 0:
		message = "EVERY FIGURE ALREADY AGREES."
		message_kind = "hint"
	else:
		hint_idx = idx
		var n: int = E.grid_size(level)
		var steps: int = E.hint_steps(level, cells, idx)
		var target: int = int((E.solution_values(level) as Array)[idx])
		var word := "TAP" if steps == 1 else "TAPS"
		message = "ROW %d COL %d SHOULD BE %d  /  %d %s." % [int(idx / n) + 1, idx % n + 1, target, steps, word]
		message_kind = "hint"
	_play("click")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "coach_start":
		_open_first()
	elif id == "begin":
		_open_first()
	elif id == "daily":
		_start_daily()
	elif id == "ledger" or id == "to_ledger":
		_go_ledger()
	elif id == "codex":
		_go_codex(0)
	elif id == "manual":
		_go_manual("title")
	elif id == "settings":
		_go_settings()
	elif id == "manual_back":
		if manual_from == "game" and not level.is_empty():
			screen = "game"
		else:
			_go_title()
	elif id == "manual_start":
		_open_first()
	elif id == "manual_game":
		_go_manual("game")
	elif id == "ch_prev" or id == "ledger_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("click")
	elif id == "ch_next" or id == "ledger_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("ch:"):
		chapter_view = clampi(int(id.substr(3)), 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id.begins_with("cell:"):
		_toggle_cell(int(id.substr(5)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "hint":
		_hint()
	elif id == "replay":
		if is_daily:
			_start_daily(true)
		else:
			_start_level(level_index, true)
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_ledger()
	elif id == "pages":
		_go_ledger()
	elif id == "codex_prev":
		codex_page = clampi(codex_page - 1, 0, 1)
		_play("click")
	elif id == "codex_next":
		codex_page = clampi(codex_page + 1, 0, 1)
		_play("click")
	elif id.begins_with("note:"):
		var ni := int(id.substr(5))
		if ni >= 0 and ni < notes.size():
			var lid := str((notes[ni] as Dictionary).get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(ni)
			else:
				message = "THIS NOTE IS SEALED. PASS ITS PROOF TO OPEN IT."
				message_kind = "warn"
				_play("alarm")
	elif id == "codex_back":
		_go_title()
	elif id == "detail_back" or id == "detail_pages":
		_go_codex(codex_page)
	elif id == "back_title" or id == "back_settings" or id == "ledger_back":
		_go_title()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		if _sound_on():
			_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
				"settings": {"sound": true}, "current": 0, "coach_seen": true}
			_write_save()
			reset_armed_t = 0.0
			message = ""
			_go_title()
		else:
			reset_armed_t = 3.0
			_play("alarm")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	if screen == "game" and not level.is_empty() and not solved and not failed:
		for hit in cell_hits:
			if (hit["rect"] as Rect2).has_point(pos):
				_toggle_cell(int(hit["idx"]))
				return


# ------------------------------------------------------------------ drawing helpers
func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(rect, fill, true)
	if border_w > 0.0:
		draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 11, mono: bool = true) -> void:
	buttons[id] = rect
	var f: Font = font_mono if mono else font_bold
	var fill := PANEL_HI
	var border := LINE
	var fg := TEXT
	if style == "primary":
		fill = AMBER
		border = AMBER_HI
		fg = Color("1c1018")
	elif style == "secondary":
		fill = PANEL_HI
		border = LINE
		fg = TEXT
	elif style == "ghost":
		fill = PANEL
		border = Color(LINE, 0.85)
		fg = MUTED
	elif style == "danger":
		fill = RED_INK
		border = AMBER_HI
		fg = PAPER_HI
	elif style == "small":
		fill = PANEL_HI
		border = LINE
		fg = AMBER_HI
	elif style == "row":
		fill = PAPER_HI
		border = PAPER_LINE
		fg = INK
	elif style == "row_on":
		fill = PAPER
		border = AMBER
		fg = INK
	elif style == "card":
		fill = PANEL
		border = LINE
		fg = TEXT
	elif style == "tab":
		fill = PANEL
		border = LINE
		fg = MUTED
	if style != "row" and style != "row_on":
		draw_rect(Rect2(rect.position.x + 1.5, rect.position.y + 2.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	if style != "primary" and style != "danger" and style != "row" and style != "row_on":
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1.0), Color(border, 0.95), true)
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - 1.0, rect.size.x, 1.0), Color(border, 0.65), true)
	draw_rect(rect, border, false, 1.4 if style == "primary" else 1.0)
	if rect.size.x >= 120.0 and style != "ghost" and style != "row" and style != "row_on" and style != "card":
		draw_circle(Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
		draw_circle(Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
	if label != "":
		var baseline := rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34
		draw_string(f, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	draw_circle(Vector2(w * 0.86, h * 0.07), minf(w, h) * 0.62, Color(AMBER, 0.070))
	draw_circle(Vector2(w * 0.10, h * 0.92), minf(w, h) * 0.55, Color(BRASS, 0.095))
	# Faint proof-room shelf rules.
	var rows := 16
	for i in range(rows + 1):
		var yy := h * float(i) / float(rows)
		draw_line(Vector2(0, yy), Vector2(w, yy), Color(AMBER, 0.022 if i % 2 == 0 else 0.011), 1.0)
	var cols := 8
	for i in range(cols + 1):
		var xx := w * float(i) / float(cols)
		draw_line(Vector2(xx, 0), Vector2(xx, h), Color(PAPER, 0.018), 1.0)
	draw_line(Vector2(w * 0.92, 0), Vector2(w * 0.30, h * 0.72), Color(AMBER_HI, 0.026), 42.0, true)
	draw_line(Vector2(w * 1.00, 0), Vector2(w * 0.40, h * 0.64), Color(AMBER_HI, 0.017), 20.0, true)
	draw_rect(Rect2(0, 0, w, 8), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(0, h - 10, w, 10), Color(0, 0, 0, 0.36), true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var words := text.split(" ", false)
	var lines: Array = []
	var cur := ""
	for wd in words:
		var word := str(wd)
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	if lines.is_empty():
		lines.append("")
	return lines


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	for i in range(lines.size()):
		draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
	return float(lines.size()) * line_h


func _draw_header(w: float, title: String, sub: String = "", size: int = 21) -> void:
	draw_string(font_display, Vector2(0, 42.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, AMBER_HI)
	if sub != "":
		draw_string(font_mono, Vector2(0, 58.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _rating_short(r: String) -> String:
	if r == E.RATING_CLEAN:
		return "C"
	if r == E.RATING_STEADY:
		return "W"
	if r == E.RATING_LATE:
		return "H"
	return ""


func _draw() -> void:
	buttons.clear()
	cell_hits.clear()
	var w := size.x
	var h := size.y
	if screen == "coach":
		_draw_coach(w, h)
	elif screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "ledger":
		_draw_ledger(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "codex":
		_draw_codex(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ coach screen
func _draw_mini_grid(x: float, y: float, w: float, raised: bool) -> void:
	draw_rect(Rect2(x + 2.0, y + 3.0, w, 76.0), Color(0, 0, 0, 0.30), true)
	draw_rect(Rect2(x, y, w, 76.0), PAPER, true)
	draw_rect(Rect2(x, y, w, 76.0), PAPER_LINE, false, 1.2)
	var vals := [[2, 1, 3], [3, 3, 2], [3, 2, 1]]
	if raised:
		vals = [[2, 1, 3], [1, 3, 2], [3, 2, 1]]
	var cw := (w - 24.0) / 3.0
	for i in range(3):
		var baseline := y + 24.0 + float(i) * 22.0
		for j in range(3):
			var col := INK
			if i == 1 and j == 0:
				col = AMBER if raised else RED_INK
			draw_string(font_mono, Vector2(x + 12.0 + float(j) * cw, baseline), str(vals[i][j]), HORIZONTAL_ALIGNMENT_CENTER, cw, 13, col)
	# Small wedges to show the mark grammar.
	draw_line(Vector2(x + w - 46.0, y + 18.0), Vector2(x + w - 38.0, y + 23.0), AMBER, 1.8, true)
	draw_line(Vector2(x + w - 38.0, y + 23.0), Vector2(x + w - 46.0, y + 28.0), AMBER, 1.8, true)
	draw_line(Vector2(x + w - 38.0, y + 43.0), Vector2(x + w - 46.0, y + 48.0), AMBER, 1.8, true)
	draw_line(Vector2(x + w - 46.0, y + 48.0), Vector2(x + w - 38.0, y + 53.0), AMBER, 1.8, true)
	if raised:
		draw_rect(Rect2(x + 14.0, y + 38.0, cw - 4.0, 24.0), Color(AMBER, 0.25), true)


func _draw_coach(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.30)
	var cw := minf(330.0, w - 32.0)
	var cx := (w - cw) * 0.5
	var cy := 48.0 + oy
	var ch := 520.0
	draw_rect(Rect2(cx + 3.0, cy + 5.0, cw, ch), Color(0, 0, 0, 0.38), true)
	draw_rect(Rect2(cx, cy, cw, ch), PANEL, true)
	draw_rect(Rect2(cx, cy, cw, ch), AMBER, false, 1.6)
	draw_rect(Rect2(cx + 7.0, cy + 7.0, cw - 14.0, ch - 14.0), Color(LINE, 0.9), false, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 30.0), "FIRST VISIT  /  THE PROOF ROOM", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, AMBER)
	draw_string(font_display, Vector2(cx, cy + 70.0), "ONE TAP RAISES", HORIZONTAL_ALIGNMENT_CENTER, cw, 28, TEXT)
	draw_string(font_display, Vector2(cx, cy + 102.0), "A FIGURE.", HORIZONTAL_ALIGNMENT_CENTER, cw, 28, AMBER_HI)
	var px := cx + 24.0
	var pw := cw - 48.0
	var py := cy + 120.0
	_draw_mini_grid(px, py, pw, false)
	draw_string(font_mono, Vector2(px, py + 92.0), "ROW 2 HOLDS TWO 3s", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, MUTED)
	draw_string(font_mono, Vector2(px, py + 107.0), "TAP THE LEFT 3", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, AMBER_HI)
	_draw_mini_grid(px, py + 114.0, pw, true)
	draw_string(font_mono, Vector2(px, py + 205.0), "3 RAISES TO 1 AND THE ROW SETTLES", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, AMBER_HI)
	var rule_y := cy + 362.0
	_draw_wrapped(COACH_RULE, Vector2(cx + 24.0, rule_y), font_body, 13, TEXT, cw - 48.0, 19.0)
	draw_string(font_body, Vector2(cx, cy + 436.0), "Printed cells have a dot. Wedges open toward the larger figure.", HORIZONTAL_ALIGNMENT_CENTER, cw, 9, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 470.0), "UNDO ANY TAP.  NO TIMER.  NO GUESSING.", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, AMBER_HI)
	_button("coach_start", Rect2((w - 272.0) * 0.5, cy + ch + 12.0, 272.0, 50.0), "OPEN THE FIRST PROOF", "primary", 11, true)


# ------------------------------------------------------------------ title screen
func _draw_form_mark(cx: float, cy: float, s: float) -> void:
	draw_rect(Rect2(cx - 70.0 * s + 5.0, cy - 52.0 * s + 6.0, 144.0 * s, 112.0 * s), Color(0, 0, 0, 0.40), true)
	draw_rect(Rect2(cx - 74.0 * s, cy - 56.0 * s, 148.0 * s, 112.0 * s), BRASS_DK, true)
	draw_rect(Rect2(cx - 74.0 * s, cy - 56.0 * s, 148.0 * s, 112.0 * s), AMBER, false, 1.3)
	draw_rect(Rect2(cx - 64.0 * s, cy - 46.0 * s, 128.0 * s, 92.0 * s), PAPER, true)
	draw_rect(Rect2(cx - 64.0 * s, cy - 46.0 * s, 128.0 * s, 92.0 * s), PAPER_LINE, false, 1.0)
	# A small 3x3 proof with a coral cell rising and three inequality wedges.
	var vals := [[2, 1, 3], [1, 3, 2], [3, 2, 1]]
	for i in range(3):
		var baseline := cy - 22.0 * s + float(i) * 24.0 * s
		for j in range(3):
			var col := INK
			if i == 1 and j == 0:
				col = AMBER
			draw_string(font_mono, Vector2(cx - 50.0 * s + float(j) * 35.0 * s, baseline), str(vals[i][j]), HORIZONTAL_ALIGNMENT_CENTER, 30.0 * s, int(13.0 * s), col)
		if i == 1:
			draw_rect(Rect2(cx - 53.0 * s, baseline - 13.0 * s, 36.0 * s, 18.0 * s), Color(AMBER, 0.24), true)
	draw_line(Vector2(cx - 14.0 * s, cy - 27.0 * s), Vector2(cx - 8.0 * s, cy - 23.0 * s), AMBER, 2.0 * s, true)
	draw_line(Vector2(cx - 8.0 * s, cy - 23.0 * s), Vector2(cx - 14.0 * s, cy - 19.0 * s), AMBER, 2.0 * s, true)
	draw_line(Vector2(cx + 20.0 * s, cy - 3.0 * s), Vector2(cx + 14.0 * s, cy + 1.0 * s), AMBER, 2.0 * s, true)
	draw_line(Vector2(cx + 14.0 * s, cy + 1.0 * s), Vector2(cx + 20.0 * s, cy + 5.0 * s), AMBER, 2.0 * s, true)
	draw_line(Vector2(cx - 34.0 * s, cy + 19.0 * s), Vector2(cx - 28.0 * s, cy + 24.0 * s), AMBER, 2.0 * s, true)
	draw_line(Vector2(cx - 28.0 * s, cy + 24.0 * s), Vector2(cx - 34.0 * s, cy + 29.0 * s), AMBER, 2.0 * s, true)
	draw_circle(Vector2(cx - 70.0 * s, cy - 28.0 * s), 2.4 * s, AMBER_HI)
	draw_circle(Vector2(cx - 70.0 * s, cy + 28.0 * s), 2.4 * s, AMBER_HI)


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.40)
	var solved_n: int = E.count_solved(levels, progress["solved"])
	var seen_n: int = E.count_seen_notes(notes, progress["seen"])
	draw_string(font_mono, Vector2(0, 27.0), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 8, AMBER)
	draw_string(font_display, Vector2(0, 74.0), "OUT OF", HORIZONTAL_ALIGNMENT_CENTER, w, 42, AMBER_HI)
	draw_string(font_display, Vector2(0, 124.0), "ORDER", HORIZONTAL_ALIGNMENT_CENTER, w, 52, AMBER)
	draw_line(Vector2(w * 0.34, 140.0), Vector2(w * 0.66, 140.0), AMBER, 1.5)
	draw_circle(Vector2(w * 0.5, 140.0), 3.0, AMBER_HI)
	draw_string(font_mono, Vector2(0, 160.0), "A MARK-AND-ORDER LOGIC PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
	draw_circle(Vector2(w * 0.5, 228.0 + oy), 52.0, Color(AMBER, 0.09))
	_draw_form_mark(w * 0.5, 226.0 + oy, 0.93)
	var cw := minf(304.0, w - 40.0)
	var cx := (w - cw) * 0.5
	var cy := 294.0 + oy
	draw_rect(Rect2(cx + 2.0, cy + 3.0, cw, 50.0), Color(0, 0, 0, 0.30), true)
	draw_rect(Rect2(cx, cy, cw, 50.0), PANEL, true)
	draw_rect(Rect2(cx, cy, cw, 50.0), LINE, false, 1.0)
	draw_line(Vector2(cx + cw * 0.5, cy + 7.0), Vector2(cx + cw * 0.5, cy + 43.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 23.0), "PROOFS  %d / 90" % solved_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 10, AMBER_HI)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 23.0), "NOTES  %d / 8" % seen_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 10, AMBER_HI)
	draw_string(font_mono, Vector2(cx, cy + 39.0), "PROOFS PASSED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 39.0), "PRESS NOTES FILED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	var bx := (w - 276.0) * 0.5
	var by := 354.0 + oy
	var done_today := str(progress["daily"].get(_today(), "")) != ""
	_button("begin", Rect2(bx, by, 276.0, 50.0), "BEGIN THE EDITION", "primary", 12, true)
	_button("daily", Rect2(bx, by + 58.0, 276.0, 48.0), "DAILY PROOF" + ("  /  PASSED" if done_today else ""), "secondary", 11, true)
	var hw := 124.0
	var gap := 12.0
	var rx := (w - (hw * 2.0 + gap)) * 0.5
	_button("ledger", Rect2(rx, by + 114.0, hw, 46.0), "PROOF INDEX", "secondary", 9, true)
	_button("codex", Rect2(rx + hw + gap, by + 114.0, hw, 46.0), "PRESS NOTES", "secondary", 9, true)
	_button("manual", Rect2(rx, by + 168.0, hw, 46.0), "HOW TO PLAY", "secondary", 9, true)
	_button("settings", Rect2(rx + hw + gap, by + 168.0, hw, 46.0), "SETTINGS", "secondary", 9, true)
	draw_string(font_mono, Vector2(0, minf(h - 16.0, 592.0 + oy)), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 7, DIM)


# ------------------------------------------------------------------ manual screen
func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.28)
	_draw_header(w, "HOW TO PASS A PROOF", "FIVE THINGS TO KNOW", 19)
	var cw := minf(328.0, w - 32.0)
	var cx := (w - cw) * 0.5
	var cy := 76.0 + oy
	var ch := 454.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER_LINE, false, 1.4)
	draw_line(Vector2(cx + 34.0, cy + 10.0), Vector2(cx + 34.0, cy + ch - 10.0), Color(RED_INK, 0.65), 1.0)
	var tx := cx + 46.0
	var tw := cw - 62.0
	var y := cy + 26.0
	var items := [
		["1  READ THE RAIL", "Each row and column must hold the figures 1 through N once. A wedge compares neighbours; its open side is the larger figure."],
		["2  RAISE A FIGURE", "Tap a movable cell to raise its figure by one. Past N it returns to 1. Printed cells carry a dot and never move."],
		["3  WATCH THE MARKS", "A repeated figure in a line is not finished. A broken wedge is not finished either. The line below the card names the first fault."],
		["4  PASS THE PROOF", "The proof passes as soon as every row, every column and every wedge agrees. No timer and no guessing."],
		["5  RATINGS AND RESCUE", "At par is CLEAN PROOF, par + 4 WORKING, par + 8 HEAVY. UNDO lifts one tap, RESTART restores the opening proof, HINT names one cell and its finished figure."],
	]
	for it in items:
		draw_string(font_mono, Vector2(tx, y), str(it[0]), HORIZONTAL_ALIGNMENT_LEFT, tw, 9, RED_INK)
		y += 17.0
		var used: float = _draw_wrapped(str(it[1]), Vector2(tx, y), font_body, 10, INK, tw, 14.0)
		y += used + 12.0
	draw_string(font_mono, Vector2(tx, cy + ch - 15.0), "ONE UNIQUE ANSWER PER FORM.  NO TIMER.", HORIZONTAL_ALIGNMENT_LEFT, tw, 8, INK_SOFT)
	_button("manual_back", Rect2(18.0, cy + ch + 14.0, 116.0, 46.0), "BACK", "secondary", 10, true)
	_button("manual_start", Rect2(w - 190.0, cy + ch + 14.0, 172.0, 46.0), "BEGIN THE EDITION", "primary", 9, true)


# ------------------------------------------------------------------ proof index
func _draw_ledger(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.34)
	var solved_n: int = E.count_solved(levels, progress["solved"])
	_draw_header(w, "PROOF INDEX", "%d OF 90 PROOFS PASSED  /  SIX CHAPTERS" % solved_n, 21)
	var gap := 7.0
	var tw := minf(104.0, (w - 24.0 - gap * 2.0) / 3.0)
	var total_w := tw * 3.0 + gap * 2.0
	var tx0 := (w - total_w) * 0.5
	var ty0 := 74.0 + oy
	for i in range(6):
		var col := i % 3
		var row := int(i / 3)
		var selected := i == chapter_view
		var label := str((chapters[i] as Dictionary).get("roman", str(i + 1)))
		var st := "primary" if selected else "tab"
		_button("ch:%d" % i, Rect2(tx0 + float(col) * (tw + gap), ty0 + float(row) * 52.0, tw, 46.0), label, st, 11, true)
	var chd: Dictionary = chapters[chapter_view]
	var head_y := ty0 + 124.0
	draw_string(font_bold, Vector2(0, head_y), str(chd.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 18, AMBER_HI)
	draw_string(font_mono, Vector2(0, head_y + 17.0), "%s  /  15 PROOFS" % str(chd.get("tag", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	var grid_top := head_y + 30.0
	var gw := minf(100.0, (w - 24.0 - 12.0) / 3.0)
	var gh := 48.0
	var gx0 := (w - (gw * 3.0 + 12.0)) * 0.5
	for slot in range(15):
		var idx := chapter_view * 15 + slot
		if idx >= levels.size():
			continue
		var lv: Dictionary = levels[idx]
		var key := str(int(lv.get("id", idx)))
		var is_s := bool(progress["solved"].get(key, false))
		var rating := str(progress["ratings"].get(key, ""))
		var style := "primary" if is_s else "secondary"
		var col2 := slot % 3
		var row2 := int(slot / 3)
		var x := gx0 + float(col2) * (gw + 6.0)
		var y := grid_top + float(row2) * (gh + 6.0)
		_button("lvl:%d" % idx, Rect2(x, y, gw, gh), "PROOF %02d" % (slot + 1), style, 9, true)
		if is_s:
			var rs := _rating_short(rating)
			if rs != "":
				draw_circle(Vector2(x + gw - 12.0, y + 23.0), 7.0, Color("1c1018"))
				draw_string(font_mono, Vector2(x + gw - 19.0, y + 27.0), rs, HORIZONTAL_ALIGNMENT_CENTER, 14.0, 8, AMBER_HI)
	var by := maxf(grid_top + 5.0 * 54.0 + 10.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("ledger_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9, true)
	_button("ledger_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9, true)
	_button("ledger_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9, true)


# ------------------------------------------------------------------ notes screens
func _draw_note_emblem(idx: int, rect: Rect2, opened: bool) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + 42.0
	var col := AMBER if opened else DIM
	if not opened:
		draw_arc(Vector2(cx, cy + 3.0), 13.0, 0.0, TAU, 32, Color(LINE, 0.9), 1.5, true)
		draw_rect(Rect2(cx - 9.0, cy + 1.0, 18.0, 14.0), PANEL_HI, true)
		draw_rect(Rect2(cx - 9.0, cy + 1.0, 18.0, 14.0), col, false, 1.0)
		draw_arc(Vector2(cx, cy - 5.0), 6.0, PI, TAU, 16, col, 1.5, true)
		return
	draw_circle(Vector2(cx, cy), 17.0, Color(AMBER, 0.10))
	draw_arc(Vector2(cx, cy), 16.0, 0.0, TAU, 36, col, 1.3, true)
	# A tiny two-by-two proof tile with a wedge.
	draw_line(Vector2(cx - 8.0, cy - 6.0), Vector2(cx + 8.0, cy - 6.0), col, 1.0)
	draw_line(Vector2(cx - 8.0, cy), Vector2(cx + 8.0, cy), col, 1.0)
	draw_line(Vector2(cx - 8.0, cy + 6.0), Vector2(cx + 8.0, cy + 6.0), col, 1.0)
	draw_line(Vector2(cx - 8.0, cy - 6.0), Vector2(cx - 8.0, cy + 6.0), col, 1.0)
	draw_line(Vector2(cx, cy - 6.0), Vector2(cx, cy + 6.0), col, 1.0)
	draw_line(Vector2(cx + 8.0, cy - 6.0), Vector2(cx + 8.0, cy + 6.0), col, 1.0)
	draw_line(Vector2(cx - 2.0, cy - 2.0), Vector2(cx + 2.0, cy), AMBER_HI, 1.4, true)
	draw_line(Vector2(cx + 2.0, cy), Vector2(cx - 2.0, cy + 2.0), AMBER_HI, 1.4, true)


func _draw_codex(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.32)
	var seen_n: int = E.count_seen_notes(notes, progress["seen"])
	_draw_header(w, "PRESS NOTES", "%d OF 8 NOTES FILED  /  PAGE %d OF 2" % [seen_n, codex_page + 1], 21)
	var margin := 16.0
	var gap := 12.0
	var cw := (w - margin * 2.0 - gap) * 0.5
	var ch := 142.0
	var top := 82.0 + oy
	for k in range(4):
		var idx := codex_page * 4 + k
		if idx >= notes.size():
			continue
		var nd: Dictionary = notes[idx]
		var lid := str(nd.get("id", ""))
		var opened := bool(progress["seen"].get(lid, false))
		var col := k % 2
		var row := int(k / 2)
		var x := margin + float(col) * (cw + gap)
		var y := top + float(row) * (ch + gap)
		var style := "card" if opened else "ghost"
		_button("note:%d" % idx, Rect2(x, y, cw, ch), "", style, 10, true)
		draw_rect(Rect2(x, y, cw, ch), AMBER if opened else LINE, false, 1.0)
		_draw_note_emblem(idx, Rect2(x, y, cw, 64.0), opened)
		draw_string(font_mono, Vector2(x, y + 78.0), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, cw, 7, AMBER if opened else DIM)
		if opened:
			var lines: Array = _wrap_lines(str(nd.get("title", "")), font_bold, 11, cw - 18.0)
			for li in range(mini(2, lines.size())):
				draw_string(font_bold, Vector2(x, y + 98.0 + float(li) * 15.0), str(lines[li]), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, TEXT)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, AMBER_HI)
		else:
			draw_string(font_bold, Vector2(x, y + 100.0), "SEALED", HORIZONTAL_ALIGNMENT_CENTER, cw, 12, MUTED)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "PASS PROOF %02d" % (int(nd.get("unlock_page", 0)) + 1), HORIZONTAL_ALIGNMENT_CENTER, cw, 6, DIM)
	if message != "":
		draw_string(font_mono, Vector2(0, top + ch * 2.0 + gap + 24.0), message, HORIZONTAL_ALIGNMENT_CENTER, w, 7, AMBER_HI)
	var by := maxf(top + ch * 2.0 + gap + 44.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("codex_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9, true)
	_button("codex_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9, true)
	_button("codex_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9, true)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	var nd: Dictionary = notes[clampi(codex_detail, 0, notes.size() - 1)]
	var oy := maxf(0.0, (h - 640.0) * 0.25)
	draw_string(font_mono, Vector2(0, 24.0 + oy), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, AMBER)
	draw_string(font_display, Vector2(0, 50.0 + oy), str(nd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 21, AMBER_HI)
	draw_line(Vector2(w * 0.36, 63.0 + oy), Vector2(w * 0.64, 63.0 + oy), AMBER, 1.2)
	var cw := minf(328.0, w - 32.0)
	var cx := (w - cw) * 0.5
	var cy := 78.0 + oy
	var ch := 442.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.34), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER_LINE, false, 1.4)
	draw_line(Vector2(cx + 30.0, cy + 10.0), Vector2(cx + 30.0, cy + ch - 10.0), Color(RED_INK, 0.62), 1.0)
	var tx := cx + 44.0
	var tw := cw - 62.0
	var ty := cy + 32.0
	var paras: PackedStringArray = str(nd.get("body", "")).split("\n\n")
	for para in paras:
		if ty > cy + ch - 22.0:
			break
		ty += _draw_wrapped(str(para), Vector2(tx, ty), font_body, 12, INK, tw, 18.0)
		ty += 11.0
	draw_string(font_mono, Vector2(tx, cy + ch - 14.0), "OUT OF ORDER  /  PRESS NOTES", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("detail_back", Rect2(18.0, cy + ch + 12.0, 126.0, 46.0), "ALL NOTES", "secondary", 9, true)
	_button("detail_pages", Rect2(w - 144.0, cy + ch + 12.0, 126.0, 46.0), "RETURN TO TITLE", "primary", 8, true)


# ------------------------------------------------------------------ settings screen
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.32)
	_draw_header(w, "SETTINGS", "THE PROOF ROOM KEEPS ITS OWN COUNSEL", 22)
	var cw := minf(316.0, w - 40.0)
	var cx := (w - cw) * 0.5
	var cy := 90.0 + oy
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, 286.0), Color(0, 0, 0, 0.30), true)
	draw_rect(Rect2(cx, cy, cw, 286.0), PANEL, true)
	draw_rect(Rect2(cx, cy, cw, 286.0), LINE, false, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 27.0), "SOUNDSCAPE", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, AMBER)
	draw_string(font_body, Vector2(cx + 20.0, cy + 45.0), "Soft proof-room clicks and press bells, synthesized on device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("sound", Rect2(cx + 20.0, cy + 58.0, cw - 40.0, 48.0), "SOUND: " + ("ON" if _sound_on() else "OFF"), "secondary", 11, true)
	draw_line(Vector2(cx + 18.0, cy + 122.0), Vector2(cx + cw - 18.0, cy + 122.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 146.0), "PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, AMBER)
	draw_string(font_body, Vector2(cx + 20.0, cy + 164.0), "Passed proofs, ratings, daily seals and filed notes stay on this device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("erase", Rect2(cx + 20.0, cy + 178.0, cw - 40.0, 48.0), "ERASE PROGRESS", "danger", 10, true)
	if reset_armed_t > 0.0:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, AMBER_HI)
	else:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "OFFLINE  /  NO ACCOUNT  /  NO TRACKING", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 266.0), "NO ADS  /  NO IN-APP PURCHASES", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	_button("back_settings", Rect2((w - 170.0) * 0.5, cy + 310.0, 170.0, 46.0), "BACK TO TITLE", "primary", 9, true)


# ------------------------------------------------------------------ game screen
func _cell_rect_at(start_x: float, start_y: float, cell: float, gap: float, r: int, c: int) -> Rect2:
	return Rect2(start_x + float(c) * (cell + gap), start_y + float(r) * (cell + gap), cell, cell)


func _draw_form(w: float, h: float, card_top: float, card_bottom: float, interactive: bool, dim: bool = false) -> void:
	var card_x := 12.0
	var card_w := w - 24.0
	var card_right := card_x + card_w
	draw_rect(Rect2(card_x + 3.0, card_top + 5.0, card_w, card_bottom - card_top), Color(0, 0, 0, 0.36), true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), PAPER, true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), PAPER_DK, false, 1.6)
	draw_rect(Rect2(card_x + 5.0, card_top + 5.0, card_w - 10.0, card_bottom - card_top - 10.0), Color(PAPER_LINE, 0.70), false, 1.0)
	var n: int = E.grid_size(level)
	draw_string(font_mono, Vector2(card_x + 16.0, card_top + 22.0), "TAP A FIGURE TO RAISE IT", HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.62, 7, INK_SOFT)
	draw_string(font_mono, Vector2(card_right - 144.0, card_top + 22.0), "TAP %02d / %02d" % [taps_used, int(level.get("budget", 1))], HORIZONTAL_ALIGNMENT_RIGHT, 128.0, 8, INK)
	draw_line(Vector2(card_x + 14.0, card_top + 30.0), Vector2(card_right - 14.0, card_top + 30.0), Color(INK_SOFT, 0.65), 1.0)
	var gap := 18.0 if n <= 4 else (14.0 if n == 5 else 9.0)
	var cell: float = minf(56.0, (card_w - 16.0 - gap * float(n - 1)) / float(n))
	var grid_w: float = float(n) * cell + gap * float(n - 1)
	var grid_h := grid_w
	var area_top := card_top + 40.0
	var area_bottom := card_bottom - 46.0
	var start_x := card_x + (card_w - grid_w) * 0.5
	var start_y := area_top + maxf(0.0, (area_bottom - area_top - grid_h) * 0.36)
	var val_size := 26 if n <= 4 else (23 if n == 5 else 20)
	# Cells.
	for r in range(n):
		for c in range(n):
			var idx := r * n + c
			var rect := _cell_rect_at(start_x, start_y, cell, gap, r, c)
			var given := E.is_given(level, idx)
			if interactive:
				cell_hits.append({"idx": idx, "rect": rect})
			draw_rect(Rect2(rect.position.x + 1.5, rect.position.y + 2.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.16), true)
			var fill := GIVEN_TINT if given else PAPER_HI
			if dim:
				fill = Color(fill, 0.72)
			draw_rect(rect, fill, true)
			draw_rect(rect, BRASS if given else PAPER_LINE, false, 1.5 if given else 1.1)
			if given:
				draw_circle(Vector2(rect.position.x + 5.0, rect.position.y + 5.0), 2.1, BRASS_DK)
			if idx == tap_pulse_idx and tap_pulse_t > 0.0:
				draw_rect(rect.grow(1.0), AMBER, false, 2.0)
			if idx == hint_idx and interactive:
				var pulse := 0.55 + 0.35 * sin(clock_t * 7.0)
				draw_rect(rect.grow(1.5), Color(AMBER_HI, pulse), false, 2.4)
				draw_circle(Vector2(rect.position.x + cell - 5.0, rect.position.y + 5.0), 2.6, AMBER_HI)
			var v: int = int(cells[idx]) if idx < cells.size() else 0
			var col := BRASS_DK if given else INK
			draw_string(font_mono, Vector2(rect.position.x, rect.position.y + cell * 0.5 + float(val_size) * 0.34), str(v), HORIZONTAL_ALIGNMENT_CENTER, cell, val_size, col)
	# Inequality wedges.
	for r in range(n):
		for c in range(n - 1):
			var s: int = E.hsign(level, r, c)
			if s == 0:
				continue
			var a := _cell_rect_at(start_x, start_y, cell, gap, r, c)
			var b := _cell_rect_at(start_x, start_y, cell, gap, r, c + 1)
			var mx := (a.position.x + a.size.x + b.position.x) * 0.5
			var my := a.position.y + cell * 0.5
			var arm: float = minf(gap * 0.32, 4.6)
			var col := RED_INK if not interactive and not solved else AMBER
			if s == 1:
				draw_line(Vector2(mx + arm, my - arm), Vector2(mx - arm, my), col, 2.2, true)
				draw_line(Vector2(mx + arm, my + arm), Vector2(mx - arm, my), col, 2.2, true)
			else:
				draw_line(Vector2(mx - arm, my - arm), Vector2(mx + arm, my), col, 2.2, true)
				draw_line(Vector2(mx - arm, my + arm), Vector2(mx + arm, my), col, 2.2, true)
	for r in range(n - 1):
		for c in range(n):
			var s: int = E.vsign(level, r, c)
			if s == 0:
				continue
			var a := _cell_rect_at(start_x, start_y, cell, gap, r, c)
			var b := _cell_rect_at(start_x, start_y, cell, gap, r + 1, c)
			var mx := a.position.x + cell * 0.5
			var my := (a.position.y + a.size.y + b.position.y) * 0.5
			var arm: float = minf(gap * 0.32, 4.6)
			var col := AMBER
			if s == 1:
				draw_line(Vector2(mx - arm, my - arm), Vector2(mx, my + arm), col, 2.2, true)
				draw_line(Vector2(mx + arm, my - arm), Vector2(mx, my + arm), col, 2.2, true)
			else:
				draw_line(Vector2(mx - arm, my + arm), Vector2(mx, my - arm), col, 2.2, true)
				draw_line(Vector2(mx + arm, my + arm), Vector2(mx, my - arm), col, 2.2, true)
	# Legend inside the card footer.
	var leg_y := card_bottom - 31.0
	draw_line(Vector2(card_x + 14.0, leg_y - 8.0), Vector2(card_right - 14.0, leg_y - 8.0), Color(INK_SOFT, 0.45), 1.0)
	draw_string(font_mono, Vector2(card_x + 16.0, leg_y + 4.0), "DOT = PRINTED AND FIXED", HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.5, 7, INK_SOFT)
	draw_string(font_mono, Vector2(card_right - 174.0, leg_y + 4.0), "WEDGE OPENS TO THE LARGER", HORIZONTAL_ALIGNMENT_RIGHT, 158.0, 7, INK_SOFT)
	draw_string(font_mono, Vector2(card_x + 16.0, leg_y + 18.0), "EACH LINE IS 1 THROUGH %d ONCE" % n, HORIZONTAL_ALIGNMENT_CENTER, card_w - 32.0, 7, INK_SOFT)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var ctrl_y := h - 58.0
	var msg_y := ctrl_y - 36.0
	var card_top := 66.0
	var card_bottom := msg_y - 6.0
	if is_daily:
		_button("back_title", Rect2(12.0, 10.0, 82.0, 46.0), "TITLE", "secondary", 8, true)
		draw_string(font_mono, Vector2(100.0, 24.0), "DAILY PROOF  /  %s" % _today_pretty(), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, AMBER)
		draw_string(font_bold, Vector2(100.0, 46.0), "TODAY'S PROOF", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 18, AMBER_HI)
	else:
		_button("to_ledger", Rect2(12.0, 10.0, 82.0, 46.0), "INDEX", "secondary", 8, true)
		var chd: Dictionary = chapters[clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)]
		draw_string(font_mono, Vector2(100.0, 24.0), "CHAPTER %s  /  PROOF %02d" % [str(chd.get("roman", "I")), level_index + 1], HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, AMBER)
		draw_string(font_bold, Vector2(100.0, 46.0), str(level.get("name", "Proof Sheet")), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 17, AMBER_HI)
	var interactive := not solved and not failed
	_draw_form(w, h, card_top, card_bottom, interactive, failed)
	if message != "":
		var mcol := MUTED
		if message_kind == "warn":
			mcol = AMBER_HI
		elif message_kind == "success":
			mcol = TEAL_OK
		elif message_kind == "info":
			mcol = TEXT
		draw_string(font_mono, Vector2(12.0, msg_y + 19.0), message, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 7, mcol)
	if solved:
		buttons.clear()
		cell_hits.clear()
		var pw := minf(300.0, w - 40.0)
		var px := (w - pw) * 0.5
		var ph := minf(372.0, card_bottom - card_top - 24.0)
		var py := card_top + maxf(18.0, (card_bottom - card_top - ph) * 0.5)
		draw_rect(Rect2(px + 4.0, py + 6.0, pw, ph), Color(0, 0, 0, 0.42), true)
		draw_rect(Rect2(px, py, pw, ph), PANEL, true)
		draw_rect(Rect2(px, py, pw, ph), AMBER, false, 1.8)
		draw_rect(Rect2(px + 7.0, py + 7.0, pw - 14.0, ph - 14.0), Color(LINE, 0.95), false, 1.0)
		# Press seal mark.
		var scx := w * 0.5
		var scy := py + 60.0
		draw_circle(Vector2(scx, scy), 32.0, Color(RED_INK, 0.95))
		draw_arc(Vector2(scx, scy), 34.0, 0.0, TAU, 44, AMBER, 1.8, true)
		draw_arc(Vector2(scx, scy), 24.0, 0.0, TAU, 36, Color(PAPER_HI, 0.55), 1.0, true)
		for k in range(3):
			draw_line(Vector2(scx - 12.0, scy - 9.0 + float(k) * 9.0), Vector2(scx + 12.0, scy - 9.0 + float(k) * 9.0), PAPER_HI, 1.5)
			draw_line(Vector2(scx - 12.0 + float(k) * 12.0, scy - 9.0), Vector2(scx - 12.0 + float(k) * 12.0, scy + 9.0), PAPER_HI, 1.5)
		draw_string(font_display, Vector2(px, py + 126.0), "PROOF PASSED", HORIZONTAL_ALIGNMENT_CENTER, pw, 27, AMBER_HI)
		draw_string(font_mono, Vector2(px, py + 149.0), "EVERY LINE AND MARK AGREES", HORIZONTAL_ALIGNMENT_CENTER, pw, 9, TEXT)
		draw_string(font_mono, Vector2(px, py + 176.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, pw, 12, TEAL_OK if run_rating == E.RATING_CLEAN else AMBER_HI)
		draw_string(font_mono, Vector2(px, py + 198.0), "TAPS %d  /  PAR %d" % [taps_used, int(level.get("par", 1))], HORIZONTAL_ALIGNMENT_CENTER, pw, 8, MUTED)
		draw_string(font_body, Vector2(px + 18.0, py + 224.0), "Every row, column and wedge agrees.", HORIZONTAL_ALIGNMENT_CENTER, pw - 36.0, 9, MUTED)
		var by := py + ph - 66.0
		if is_daily:
			_button("next", Rect2(px + 22.0, by, 116.0, 46.0), "DONE", "primary", 10, true)
			_button("replay", Rect2(px + pw - 138.0, by, 116.0, 46.0), "AGAIN", "secondary", 10, true)
		else:
			_button("next", Rect2(px + 18.0, by, 82.0, 46.0), "NEXT", "primary", 9, true)
			_button("replay", Rect2(px + 109.0, by, 82.0, 46.0), "AGAIN", "secondary", 8, true)
			_button("pages", Rect2(px + 200.0, by, 82.0, 46.0), "INDEX", "secondary", 8, true)
		return
	if failed:
		buttons.clear()
		cell_hits.clear()
		var fw := minf(300.0, w - 40.0)
		var fx := (w - fw) * 0.5
		var fh := 248.0
		var fy := card_top + maxf(40.0, (card_bottom - card_top - fh) * 0.5)
		draw_rect(Rect2(fx + 4.0, fy + 6.0, fw, fh), Color(0, 0, 0, 0.42), true)
		draw_rect(Rect2(fx, fy, fw, fh), PANEL, true)
		draw_rect(Rect2(fx, fy, fw, fh), AMBER, false, 1.8)
		draw_string(font_display, Vector2(fx, fy + 58.0), "INK SPENT", HORIZONTAL_ALIGNMENT_CENTER, fw, 26, AMBER_HI)
		draw_string(font_mono, Vector2(fx, fy + 82.0), "THE PROOF IS NOT LOST.", HORIZONTAL_ALIGNMENT_CENTER, fw, 8, MUTED)
		_draw_wrapped("Undo the last tap or restore the opening proof. No progress is erased.", Vector2(fx + 30.0, fy + 112.0), font_body, 11, TEXT, fw - 60.0, 17.0)
		_button("undo", Rect2(fx + 22.0, fy + 178.0, 116.0, 46.0), "UNDO", "primary", 10, true)
		_button("restart", Rect2(fx + fw - 138.0, fy + 178.0, 116.0, 46.0), "RESTART", "secondary", 9, true)
		return
	var bw := (w - 24.0 - 16.0) / 3.0
	_button("undo", Rect2(12.0, ctrl_y, bw, 46.0), "UNDO", "secondary", 9, true)
	_button("restart", Rect2(12.0 + bw + 8.0, ctrl_y, bw, 46.0), "RESTART", "secondary", 9, true)
	_button("hint", Rect2(12.0 + (bw + 8.0) * 2.0, ctrl_y, bw, 46.0), "HINT", "ghost", 9, true)
