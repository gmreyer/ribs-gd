extends Node

## Emitted when a copy is finished and scored; record-stock will store it.
signal copy_finished(record_copy: RecordCopy) # COPY-014

const DATA: RecordCopyingData = preload("res://data/record_copying.tres")
const MAX_COPY_QUALITY: int = 5 # COPY-012

## Seconds per platter turn at rpm; 0.0 if rpm in the data table is not above 0.
var revolution_sec: float:
	get: return _revolution_sec
## The copy in progress, or null.
var active_session: CopySession:
	get: return _active_session

var _revolution_sec: float = 0.0 # COPY-013
var _star_thresholds: Array[float] = [] # COPY-012
var _active_session: CopySession


func _ready() -> void:
	_star_thresholds = DATA.star_thresholds.duplicate()
	_star_thresholds.sort()
	if DATA.rpm > 0.0:
		_revolution_sec = 60.0 / DATA.rpm

	_validate_data()


## Starts a copy at PLACE; returns null if a session is active, the film is not in the stash or the original is null.
func start_session(film: XrayFilm, original_record: OriginalRecord) -> CopySession: # COPY-001
	if _active_session != null or original_record == null or not XrayFilms.film_stash.has(film):
		return null

	_active_session = CopySession.new(film, original_record)

	return _active_session


## Called by CopySession.cancel: ends the session, the film stays in the stash. Returns false if it is not the active session or is committed.
func cancel_session(copy_session: CopySession) -> bool: # COPY-003
	if _active_session == null or copy_session != _active_session or copy_session.is_committed:
		return false

	_active_session = null

	return true


## Stars from the defect map's penalty total: 5 minus the thresholds reached, never below 1.
func copy_quality(defect_map: DefectMap) -> int: # COPY-012
	var penalty_total := DATA.wobble_penalty * defect_map.wobble_depth + DATA.crackle_penalty * defect_map.crackle_level
	for timed_defect: TimedDefect in defect_map.timed_defects:
		match timed_defect.defect_type:
			TimedDefect.DefectType.SKIP:
				penalty_total += DATA.skip_penalty
			TimedDefect.DefectType.CLICK:
				penalty_total += DATA.click_penalty
	for edge_notch: EdgeNotch in defect_map.edge_notches:
		penalty_total += DATA.notch_penalty * edge_notch.size

	var reached_threshold_count := 0
	for star_threshold: float in _star_thresholds:
		if star_threshold <= penalty_total:
			reached_threshold_count += 1

	return maxi(1, MAX_COPY_QUALITY - reached_threshold_count)


## Called by CopySession on DONE: scores the copy, ends the session, emits copy_finished. Returns false if it is not the active session at DONE.
func finish_copy(copy_session: CopySession) -> bool: # COPY-011, COPY-012, COPY-014
	if _active_session == null or copy_session != _active_session or copy_session.copy_step != CopySession.CopyStep.DONE:
		return false

	copy_session.record_copy.copy_quality = copy_quality(copy_session.record_copy.defect_map)
	_active_session = null
	copy_finished.emit(copy_session.record_copy)

	return true


func _validate_data() -> void:
	if DATA.star_thresholds.size() != MAX_COPY_QUALITY - 1:
		push_error("star thresholds has %d values instead of %d in record copying data table" % [DATA.star_thresholds.size(), MAX_COPY_QUALITY - 1])
	if _star_thresholds != DATA.star_thresholds:
		push_error("star thresholds are not ascending in record copying data table")
	if DATA.rpm <= 0.0:
		push_error("rpm is not above 0 in record copying data table")
	if DATA.tick_sound == null:
		push_error("no tick sound in record copying data table")
	if DATA.crackle_sound == null:
		push_error("no crackle sound in record copying data table")
