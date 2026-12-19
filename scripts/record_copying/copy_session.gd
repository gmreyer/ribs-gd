class_name CopySession extends RefCounted # COPY-001, COPY-003

## Emitted after every step change, DONE included.
signal step_changed(copy_step: CopyStep)

enum CopyStep {PLACE, CUT, LATHE, BURN, DONE}

var copy_step: CopyStep:
	get: return _copy_step
## The copy being made; write its defects only through this session.
var record_copy: RecordCopy:
	get: return _record_copy
## True from CUT on: the film is out of the stash and the copy can no longer be cancelled.
var is_committed: bool:
	get: return _copy_step != CopyStep.PLACE

var _copy_step: CopyStep = CopyStep.PLACE
var _record_copy: RecordCopy


func _init(film: XrayFilm, original_record: OriginalRecord) -> void: # COPY-011
	_record_copy = RecordCopy.new()
	_record_copy.xray_film = film
	_record_copy.original_record = original_record
	_record_copy.defect_map = DefectMap.new()


## Returns false outside PLACE.
func set_record_shape(record_shape: RecordCopy.RecordShape) -> bool: # COPY-002
	if _copy_step != CopyStep.PLACE:
		return false

	_record_copy.record_shape = record_shape

	return true


## Ends the session and keeps the film in the stash; returns false once committed.
func cancel() -> bool: # COPY-003
	return RecordCopying.cancel_session(self)


## Takes the film from the stash and moves to CUT; returns false outside PLACE, after cancel, or if the film has left the stash.
func begin_cut() -> bool: # COPY-003
	if _copy_step != CopyStep.PLACE or RecordCopying.active_session != self:
		return false
	if not XrayFilms.take_film(_record_copy.xray_film):
		return false

	_copy_step = CopyStep.CUT
	step_changed.emit(_copy_step)

	return true


## Size is clamped to 0..1. Returns false outside CUT.
func add_edge_notch(angle_deg: float, size: float) -> bool: # COPY-005
	if _copy_step != CopyStep.CUT:
		return false

	var edge_notch := EdgeNotch.new()
	edge_notch.angle_deg = fposmod(angle_deg, 360.0)
	edge_notch.size = clampf(size, 0.0, 1.0)
	_record_copy.defect_map.edge_notches.append(edge_notch)

	return true


## Returns false outside LATHE, or for a time outside 0..melody length.
func add_timed_defect(time_sec: float, defect_type: TimedDefect.DefectType) -> bool: # COPY-007, COPY-008
	var record_melody: AudioStream = _record_copy.record_melody()
	if _copy_step != CopyStep.LATHE or record_melody == null:
		return false
	if time_sec < 0.0 or time_sec > record_melody.get_length():
		return false

	var timed_defect := TimedDefect.new()
	timed_defect.time_sec = time_sec
	timed_defect.defect_type = defect_type
	_record_copy.defect_map.timed_defects.append(timed_defect)

	return true


## Both levels are clamped to 0..1. Returns false outside BURN.
func set_burn_result(wobble_depth: float, crackle_level: float) -> bool: # COPY-010
	if _copy_step != CopyStep.BURN:
		return false

	_record_copy.defect_map.wobble_depth = clampf(wobble_depth, 0.0, 1.0)
	_record_copy.defect_map.crackle_level = clampf(crackle_level, 0.0, 1.0)

	return true


## Moves CUT → LATHE → BURN → DONE; on DONE, RecordCopying scores the copy before step_changed fires. Returns false in PLACE or DONE.
func finish_step() -> bool: # COPY-011
	if _copy_step == CopyStep.PLACE or _copy_step == CopyStep.DONE:
		return false

	_copy_step = (_copy_step + 1) as CopyStep
	if _copy_step == CopyStep.DONE:
		RecordCopying.finish_copy(self)
	step_changed.emit(_copy_step)

	return true
