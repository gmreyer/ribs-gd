extends Node

var _copy_session: CopySession
var _shown_films: Array[XrayFilm] = []
var _shown_records: Array[OriginalRecord] = []
var _finished_copies: Array[RecordCopy] = []

@onready var _film_list: ItemList = $FilmList
@onready var _add_film_button: Button = $AddFilmButton
@onready var _record_collection_list: ItemList = $RecordCollectionList
@onready var _shape_option: OptionButton = $ShapeOption
@onready var _start_button: Button = $StartButton
@onready var _cancel_button: Button = $CancelButton
@onready var _begin_cut_button: Button = $BeginCutButton
@onready var _step_label: Label = $StepLabel
@onready var _clean_button: Button = $CleanButton
@onready var _sloppy_button: Button = $SloppyButton
@onready var _random_button: Button = $RandomButton
@onready var _next_step_button: Button = $NextStepButton
@onready var _quality_label: Label = $QualityLabel
@onready var _copy_player: CopyPlayer = $CopyPlayer
@onready var _finished_copy_list: ItemList = $FinishedCopyList


func _ready() -> void:
	for record_shape: RecordCopy.RecordShape in RecordCopy.RecordShape.values():
		_shape_option.add_item(RecordCopy.RecordShape.find_key(record_shape).capitalize(), record_shape)

	_shown_records = BlackMarket.record_collection
	for original_record: OriginalRecord in _shown_records:
		_record_collection_list.add_item(original_record.record_title(), original_record.record_image())

	_add_film_button.pressed.connect(_on_add_film_pressed)
	_shape_option.item_selected.connect(_on_shape_selected.unbind(1))
	_start_button.pressed.connect(_on_start_pressed)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_begin_cut_button.pressed.connect(_on_begin_cut_pressed)
	_sloppy_button.pressed.connect(_on_sloppy_pressed)
	_random_button.pressed.connect(_on_random_pressed)
	_next_step_button.pressed.connect(_on_next_step_pressed)
	_finished_copy_list.item_selected.connect(_on_finished_copy_selected)
	XrayFilms.film_added.connect(_show_films.unbind(1))
	XrayFilms.film_removed.connect(_show_films.unbind(1))
	RecordCopying.copy_finished.connect(_on_copy_finished)
	_show_films()


func _on_add_film_pressed() -> void:
	XrayFilms.add_film(XrayFilms.random_body_part())


func _on_shape_selected() -> void: # COPY-002
	if _copy_session != null:
		_copy_session.set_record_shape(_shape_option.get_selected_id() as RecordCopy.RecordShape)


func _on_start_pressed() -> void: # COPY-001
	if _film_list.get_selected_items().is_empty() or _record_collection_list.get_selected_items().is_empty():
		return

	var film: XrayFilm = _shown_films[_film_list.get_selected_items()[0]]
	var original_record: OriginalRecord = _shown_records[_record_collection_list.get_selected_items()[0]]
	_copy_session = RecordCopying.start_session(film, original_record)
	if _copy_session == null:
		return

	_copy_session.step_changed.connect(_show_session.unbind(1))
	_on_shape_selected()
	_show_session()


func _on_cancel_pressed() -> void: # COPY-003
	if _copy_session.cancel():
		_copy_session = null
	_show_session()


func _on_begin_cut_pressed() -> void: # COPY-003
	_copy_session.begin_cut()
	_show_session()


func _on_sloppy_pressed() -> void:
	match _copy_session.copy_step:
		CopySession.CopyStep.CUT:
			for angle_deg: float in [30.0, 150.0, 270.0]:
				_copy_session.add_edge_notch(angle_deg, 0.6)
		CopySession.CopyStep.LATHE:
			for index: int in 6:
				var defect_type := TimedDefect.DefectType.SKIP if index % 2 == 0 else TimedDefect.DefectType.CLICK
				_copy_session.add_timed_defect(_melody_length() * (index + 0.5) / 6.0, defect_type)
		CopySession.CopyStep.BURN:
			_copy_session.set_burn_result(0.5, 0.5)


func _on_random_pressed() -> void:
	match _copy_session.copy_step:
		CopySession.CopyStep.CUT:
			for index: int in randi_range(0, 6):
				_copy_session.add_edge_notch(randf() * 360.0, randf())
		CopySession.CopyStep.LATHE:
			for index: int in randi_range(0, 20):
				_copy_session.add_timed_defect(randf() * _melody_length(), TimedDefect.DefectType.values().pick_random())
		CopySession.CopyStep.BURN:
			_copy_session.set_burn_result(randf(), randf())


func _on_next_step_pressed() -> void:
	_copy_session.finish_step()


func _on_copy_finished(record_copy: RecordCopy) -> void: # COPY-014
	_copy_session = null
	_finished_copies.append(record_copy)
	_finished_copy_list.add_item(record_copy.record_title(), record_copy.record_image())
	_quality_label.text = str(record_copy.copy_quality)
	_copy_player.play(record_copy)
	_show_session()


func _on_finished_copy_selected(index: int) -> void: # COPY-013
	_copy_player.play(_finished_copies[index])


func _show_films() -> void:
	_shown_films = XrayFilms.film_stash
	_film_list.clear()
	for film: XrayFilm in _shown_films:
		_film_list.add_item(XrayFilm.BodyPart.find_key(film.body_part).capitalize(), film.image)
	_show_session()


func _show_session() -> void:
	var has_session := _copy_session != null
	_start_button.disabled = has_session or _shown_films.is_empty() # COPY-001
	_cancel_button.disabled = not has_session or _copy_session.is_committed # COPY-003
	_begin_cut_button.disabled = not has_session or _copy_session.is_committed
	_shape_option.disabled = has_session and _copy_session.is_committed

	var is_writing_step := has_session and _copy_session.copy_step in [CopySession.CopyStep.CUT, CopySession.CopyStep.LATHE, CopySession.CopyStep.BURN]
	for step_button: Button in [_clean_button, _sloppy_button, _random_button, _next_step_button]:
		step_button.disabled = not is_writing_step
	_step_label.text = CopySession.CopyStep.find_key(_copy_session.copy_step) if has_session else ""


func _melody_length() -> float:
	return _copy_session.record_copy.record_melody().get_length()
