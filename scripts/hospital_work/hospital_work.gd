extends Node

## Emitted when a theft fails in hard mode.
signal defeat

const DATA: HospitalWorkData = preload("res://data/hospital_work.tres")

var patients: Array[Patient]:
	get:
		return _patients.duplicate()
var _patients: Array[Patient] = []

var chores: Array[Chore]:
	get:
		return _chores.duplicate()
var _chores: Array[Chore] = []

var day_potential: int:
	get:
		return _patients.size() + _chores.size()

var completed_work: int:
	get:
		var count: int = 0
		for patient: Patient in _patients:
			if patient.fulfilled:
				count += 1
		for chore: Chore in _chores:
			if chore.fulfilled:
				count += 1
		return count

var slots_used: int:
	get:
		var count: int = 0
		for patient: Patient in _patients:
			if patient.acted:
				count += 1
		for chore: Chore in _chores:
			if chore.fulfilled:
				count += 1
		return count + _thefts_started

var failed_theft_penalties: int = 0

var is_hard_mode: bool = false

var _thefts_started: int = 0
var _pending_theft: bool = false
var _pending_patient: Patient
var _pending_body_part: XrayFilm.BodyPart
var _pending_by_prescription: bool = false


func _ready() -> void:
	if DATA.patients_min > DATA.patients_max:
		push_error("hospital_work.tres: patients_min > patients_max")
	if DATA.chores_min > DATA.chores_max:
		push_error("hospital_work.tres: chores_min > chores_max")
	if DATA.chore_names.is_empty():
		push_error("hospital_work.tres: chore_names is empty")
	if DATA.successes_heavy < DATA.successes_light:
		push_error("hospital_work.tres: successes_heavy < successes_light")
	if DATA.zone_width_heavy > DATA.zone_width_light:
		push_error("hospital_work.tres: zone_width_heavy > zone_width_light")
	if DATA.cycle_heavy > DATA.cycle_light:
		push_error("hospital_work.tres: cycle_heavy > cycle_light")
	if DATA.unneeded_fail_penalty_mult < 1.0:
		push_error("hospital_work.tres: unneeded_fail_penalty_mult < 1.0")


## Generates the shift and resets the day.
func start_day() -> void:
	_patients.clear()
	_chores.clear()
	failed_theft_penalties = 0
	_thefts_started = 0
	_pending_theft = false
	_pending_patient = null
	is_hard_mode = Suspicion.hard_level_active() # WORK-008

	# WORK-001: number of slots equals the number of mandatory tasks (patients + chores)
	var patient_count: int = randi_range(DATA.patients_min, DATA.patients_max)
	for _i: int in patient_count:
		var patient := Patient.new()
		patient.body_part = XrayFilms.random_body_part()
		_patients.append(patient)

	var chore_count: int = randi_range(DATA.chores_min, DATA.chores_max)
	for _i: int in chore_count:
		var chore := Chore.new()
		if not DATA.chore_names.is_empty():
			chore.name = DATA.chore_names.pick_random()
		_chores.append(chore)


## Film by prescription without theft. # WORK-003
func fulfill_prescription(patient: Patient) -> bool:
	if patient == null or patient.acted or patient.fulfilled:
		return false
	if slots_used >= day_potential: # WORK-002
		return false
	patient.acted = true
	patient.fulfilled = true
	return true


## Complete a chore. # WORK-002
func complete_chore(chore: Chore) -> bool:
	if chore == null or chore.fulfilled:
		return false
	if slots_used >= day_potential: # WORK-002
		return false
	chore.fulfilled = true
	return true


## Start a theft of a film of body_part. # WORK-003, WORK-005, WORK-010
func begin_theft(
	patient: Patient,
	body_part: XrayFilm.BodyPart,
) -> Dictionary:
	if patient == null or patient.film_stolen:
		return {}
	if slots_used >= day_potential: # WORK-002
		return {}
	if _pending_theft:
		return {}

	var by_prescription: bool = body_part == patient.body_part

	# WORK-010: theft difficulty and mini-game params
	var difficulty: float = clampf(
		DATA.rarity_step * (XrayFilms.suspicion_mult(body_part) - 1.0)
		+ minf(DATA.chain_step * _thefts_started, DATA.chain_cap)
		+ DATA.type_penalty * (0.0 if by_prescription else 1.0)
		+ DATA.hard_penalty * (1.0 if is_hard_mode else 0.0), # WORK-008
		0.0, 1.0
	)
	var params: Dictionary = {
		"difficulty": difficulty,
		"zone_width": lerpf(DATA.zone_width_light, DATA.zone_width_heavy, difficulty),
		"cycle_sec": lerpf(DATA.cycle_light, DATA.cycle_heavy, difficulty),
		"successes_required": roundi(lerpf(DATA.successes_light, DATA.successes_heavy, difficulty)),
		"max_misses": DATA.max_misses,
		"zone_gap": DATA.zone_gap,
	}

	_thefts_started += 1
	_pending_theft = true
	_pending_patient = patient
	_pending_body_part = body_part
	_pending_by_prescription = by_prescription
	return params


## Outcome of the pending theft. # WORK-006, WORK-007, WORK-008
func finish_theft(success: bool) -> void:
	if not _pending_theft:
		return

	var patient: Patient = _pending_patient
	var body_part: XrayFilm.BodyPart = _pending_body_part
	var by_prescription: bool = _pending_by_prescription
	_pending_theft = false
	_pending_patient = null

	if success:
		XrayFilms.add_film(body_part) # WORK-006
		patient.film_stolen = true
		if by_prescription:
			patient.fulfilled = true
		return

	if is_hard_mode: # WORK-008
		defeat.emit()
		return

	if by_prescription:
		patient.fulfilled = true
	var penalty_mult: float = 1.0 if by_prescription else DATA.unneeded_fail_penalty_mult
	failed_theft_penalties += roundi(DATA.fail_penalty_base * XrayFilms.suspicion_mult(body_part) * penalty_mult) # WORK-007


## All mandatory tasks are completed. # WORK-004
func all_done() -> bool:
	return day_potential > 0 and completed_work == day_potential
