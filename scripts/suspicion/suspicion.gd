extends Node

# SUSP-012, SUSP-013, SUSP-015: старт 0; int >= 0, 0..cap, меняется только в settle_day.
var suspicion: int = 0
# SUSP-012, SUSP-014: старт CALM; пересчитывается по порогам.
var suspicion_level: SuspicionLevelRow.SuspicionLevel = SuspicionLevelRow.SuspicionLevel.CALM

const SUSPICION_DATA: SuspicionData = preload("res://data/suspicion.tres")


# SUSP-020, SUSP-021, SUSP-022: расчёт на переходе день→ночь.
func settle_day(day_potential: int, completed_work: int, failed_theft_penalties: int) -> void:
	if day_potential < 0 or completed_work < 0 or failed_theft_penalties < 0:
		push_error("suspicion.settle_day: negative input")
		return
	var delta: int = _suspicion_delta(day_potential, completed_work, failed_theft_penalties)
	suspicion = clampi(suspicion + delta, 0, _derive_cap())
	suspicion_level = _compute_level(suspicion)


# SUSP-020: недобор задач, штрафы и скидка за полный непустой день.
func _suspicion_delta(day_potential: int, completed_work: int, failed_theft_penalties: int) -> int:
	var incomplete_work: int = maxi(0, day_potential - completed_work)
	var full_day_relief: int = 0
	if day_potential > 0 and completed_work == day_potential:
		full_day_relief = SUSPICION_DATA.full_day_relief
	return incomplete_work + failed_theft_penalties - full_day_relief


# hospital-work читает на начало дня.
func hard_level_active() -> bool:
	return suspicion_level == SuspicionLevelRow.SuspicionLevel.DANGER


# SUSP-014: уровень по значению; перескок через уровни — итоговый.
func _compute_level(value: int) -> SuspicionLevelRow.SuspicionLevel:
	var result: SuspicionLevelRow.SuspicionLevel = SuspicionLevelRow.SuspicionLevel.CALM
	var best_threshold: int = -1
	for row: SuspicionLevelRow in SUSPICION_DATA.levels:
		if value >= row.threshold and row.threshold > best_threshold:
			best_threshold = row.threshold
			result = row.suspicion_level
	return result


# SUSP-013: cap = full_day_relief + порог_DANGER - 1 - floori(0.2 * (порог_DANGER - порог_WATCHED)).
func _derive_cap() -> int:
	var danger_threshold: int = _threshold(SuspicionLevelRow.SuspicionLevel.DANGER)
	var watched_threshold: int = _threshold(SuspicionLevelRow.SuspicionLevel.WATCHED)
	return SUSPICION_DATA.full_day_relief + danger_threshold - 1 - floori(
		0.2 * float(danger_threshold - watched_threshold)
	)


func _threshold(level: SuspicionLevelRow.SuspicionLevel) -> int:
	for row: SuspicionLevelRow in SUSPICION_DATA.levels:
		if row.suspicion_level == level:
			return row.threshold
	return 0
