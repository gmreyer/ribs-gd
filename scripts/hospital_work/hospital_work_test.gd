extends Control

const MINI_GAME_SCENE: PackedScene = preload(
	"res://scenes/hospital_work/theft_mini_game/theft_mini_game.tscn"
)

@onready var _status_label: Label = $Scroll/Box/StatusLabel
@onready var _level_label: Label = $Scroll/Box/LevelLabel
@onready var _result_label: Label = $Scroll/Box/ResultLabel
@onready var _summary_label: Label = $Scroll/Box/SummaryLabel
@onready var _theft_label: Label = $Scroll/Box/TheftLabel
@onready var _danger_check: CheckBox = $Scroll/Box/DangerCheck
@onready var _new_shift_button: Button = $Scroll/Box/NewShiftButton
@onready var _settle_button: Button = $Scroll/Box/SettleButton
@onready var _patients_box: VBoxContainer = $Scroll/Box/PatientsBox
@onready var _chores_box: VBoxContainer = $Scroll/Box/ChoresBox
@onready var _hard_mode_warning: ConfirmationDialog = $HardModeWarning

var _active_mini_game: TheftMiniGame
var _day_films: Array[XrayFilm] = []
var _pending_steal_patient: Patient
var _pending_steal_body_part: XrayFilm.BodyPart


func _ready() -> void:
	_danger_check.toggled.connect(_on_danger_toggled)
	_new_shift_button.pressed.connect(_on_new_shift_pressed)
	_settle_button.pressed.connect(_on_settle_day_pressed)
	HospitalWork.defeat.connect(_on_defeat)
	XrayFilms.film_added.connect(_on_film_added)
	_hard_mode_warning.confirmed.connect(_on_hard_mode_warning_confirmed)
	_hard_mode_warning.canceled.connect(_on_hard_mode_warning_canceled)
	_refresh()


func _on_danger_toggled(pressed: bool) -> void:
	if pressed:
		Suspicion.settle_day(0, 0, 999)
	else:
		Suspicion.suspicion = 0
		Suspicion.suspicion_level = SuspicionLevelRow.SuspicionLevel.CALM
	_refresh()


func _on_new_shift_pressed() -> void:
	_day_films.clear()
	_result_label.text = "result: -"
	_summary_label.text = "Day summary: -"
	_theft_label.text = "Last theft: -"
	_pending_steal_patient = null
	HospitalWork.start_day()
	_refresh()


func _on_settle_day_pressed() -> void:
	Suspicion.settle_day(
		HospitalWork.day_potential,
		HospitalWork.completed_work,
		HospitalWork.failed_theft_penalties,
	)
	_show_day_summary()
	_refresh()


func _on_fulfill_pressed(patient: Patient) -> void:
	HospitalWork.fulfill_prescription(patient)
	_refresh()


func _on_chore_pressed(chore: Chore) -> void:
	HospitalWork.complete_chore(chore)
	_refresh()


func _on_steal_pressed(patient: Patient, picker: OptionButton) -> void:
	_start_theft(patient, picker.get_selected_id() as XrayFilm.BodyPart)


func _start_theft(patient: Patient, body_part: XrayFilm.BodyPart) -> void:
	if HospitalWork.is_hard_mode: # WORK-008
		_pending_steal_patient = patient
		_pending_steal_body_part = body_part
		_hard_mode_warning.popup_centered()
		return
	_begin_theft(patient, body_part)


func _on_hard_mode_warning_confirmed() -> void:
	if _pending_steal_patient == null:
		return
	var patient: Patient = _pending_steal_patient
	_pending_steal_patient = null
	_begin_theft(patient, _pending_steal_body_part)


func _on_hard_mode_warning_canceled() -> void:
	_pending_steal_patient = null


func _begin_theft(patient: Patient, body_part: XrayFilm.BodyPart) -> void:
	var params: Dictionary = HospitalWork.begin_theft(patient, body_part)
	if params.is_empty():
		_refresh()
		return

	_theft_label.text = (
		"Last theft: difficulty=%.2f zone_width=%.2f cycle_sec=%.2f successes_required=%d max_misses=%d"
		% [
			float(params["difficulty"]),
			float(params["zone_width"]),
			float(params["cycle_sec"]),
			int(params["successes_required"]),
			int(params["max_misses"]),
		]
	)

	var mini_game: TheftMiniGame = MINI_GAME_SCENE.instantiate() as TheftMiniGame
	_active_mini_game = mini_game
	mini_game.finished.connect(_on_theft_finished)
	add_child(mini_game)
	mini_game.start(
		float(params["zone_width"]),
		float(params["cycle_sec"]),
		int(params["successes_required"]),
		int(params["max_misses"]),
		float(params["zone_gap"]),
	)


func _on_theft_finished(success: bool) -> void:
	HospitalWork.finish_theft(success)
	if _active_mini_game != null:
		_active_mini_game.queue_free()
		_active_mini_game = null
	_refresh()


func _on_defeat() -> void:
	_result_label.text = "result: DEFEAT (theft failed in hard mode)"


func _on_film_added(film: XrayFilm) -> void:
	_day_films.append(film)


## Day summary: obtained films and whether all mandatory tasks were completed. # WORK-009
func _show_day_summary() -> void:
	var parts: Array[String] = []
	for film: XrayFilm in _day_films:
		parts.append(XrayFilm.BodyPart.find_key(film.body_part).capitalize())
	var films_text: String = ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "-"
	_summary_label.text = "Day summary: films=[%s], all mandatory tasks done=%s" % [
		films_text,
		str(HospitalWork.all_done()),
	]


func _refresh() -> void:
	_status_label.text = (
		"day_potential: %d\ncompleted_work: %d\nfailed_theft_penalties: %d\nslots_used: %d\nslots_left: %d\nis_hard_mode: %s"
		% [
			HospitalWork.day_potential,
			HospitalWork.completed_work,
			HospitalWork.failed_theft_penalties,
			HospitalWork.slots_used,
			HospitalWork.day_potential - HospitalWork.slots_used,
			str(HospitalWork.is_hard_mode),
		]
	)
	_level_label.text = "suspicion level: %s (number: %d)" % [
		SuspicionLevelRow.SuspicionLevel.find_key(Suspicion.suspicion_level),
		Suspicion.suspicion,
	]
	_rebuild_patients()
	_rebuild_chores()


func _rebuild_patients() -> void:
	for child: Node in _patients_box.get_children():
		_patients_box.remove_child(child)
		child.queue_free()

	var patients: Array[Patient] = HospitalWork.patients
	for index: int in patients.size():
		var patient: Patient = patients[index]
		var row := VBoxContainer.new()
		_patients_box.add_child(row)

		var title := Label.new()
		title.text = "Patient %d: %s (%s)" % [
			index + 1,
			XrayFilm.BodyPart.find_key(patient.body_part).capitalize(),
			_patient_state(patient),
		]
		row.add_child(title)

		var actions := HBoxContainer.new()
		row.add_child(actions)

		if not patient.fulfilled:
			var fulfill_button := Button.new()
			fulfill_button.text = "Fulfil"
			fulfill_button.pressed.connect(_on_fulfill_pressed.bind(patient))
			actions.add_child(fulfill_button)

		if not patient.film_stolen:
			var picker := OptionButton.new()
			for body_part: XrayFilm.BodyPart in XrayFilm.BodyPart.values():
				picker.add_item(XrayFilm.BodyPart.find_key(body_part).capitalize(), body_part)
			picker.select(picker.get_item_index(patient.body_part))
			actions.add_child(picker)

			var steal_button := Button.new()
			steal_button.text = "Steal"
			steal_button.pressed.connect(_on_steal_pressed.bind(patient, picker))
			actions.add_child(steal_button)


func _rebuild_chores() -> void:
	for child: Node in _chores_box.get_children():
		_chores_box.remove_child(child)
		child.queue_free()

	var chores: Array[Chore] = HospitalWork.chores
	for index: int in chores.size():
		var chore: Chore = chores[index]
		var row := HBoxContainer.new()
		_chores_box.add_child(row)

		var label := Label.new()
		label.text = "Chore %d: %s%s" % [
			index + 1,
			chore.name,
			" [done]" if chore.fulfilled else "",
		]
		row.add_child(label)

		if not chore.fulfilled:
			var done_button := Button.new()
			done_button.text = "Done"
			done_button.pressed.connect(_on_chore_pressed.bind(chore))
			row.add_child(done_button)


func _patient_state(patient: Patient) -> String:
	var state: String = "pending"
	if patient.fulfilled:
		state = "fulfilled"
	elif patient.acted:
		state = "acted"
	if patient.film_stolen:
		state += ", film stolen"
	return state
