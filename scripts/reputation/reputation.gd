extends Node

signal reputation_changed(delta: int, reputation: int) # REP-009
signal reputation_level_changed(reputation_level: ReputationLevelRow.ReputationLevel)

# REP-001: reputation starts at 0
var reputation: int = 0

# REP-001: reputation_level starts from level UNKNOWN
# REP-001, REP-012: day-cycle reads reputation_level to check LEGEND at the deadline.
var reputation_level: ReputationLevelRow.ReputationLevel = (
	ReputationLevelRow.ReputationLevel.UNKNOWN
)

const REPUTATION_DATA: ReputationData = preload("res://data/reputation.tres")

# REP-002: level rows and fixed thresholds come from reputation.tres.
var _popularity_mult_dict: Dictionary[int, float] = { }
var _copy_quality_mult_dict: Dictionary[int, float] = { }
var _reputation_level_dict: Dictionary[ReputationLevelRow.ReputationLevel, ReputationLevelRow] = { }
var _requirement_weight_dict: Dictionary[RequirementWeightRow.RequirementType, float] = { }


func _ready() -> void:
	_init_popularity_row()
	_init_copy_quality_row()
	_init_reputation_level_row()
	_init_requirement_weight_row()
	_check_initialization()


func apply_sale(
	popularity: int,
	body_part: XrayFilm.BodyPart,
	copy_quality: int,
) -> int: # REP-004..005, REP-009
	return _apply_delta(_sale_delta(popularity, body_part, copy_quality))


func _requirement_weight(
	requirement_type: RequirementWeightRow.RequirementType
) -> float: # REP-006
	return _requirement_weight_dict.get(requirement_type, 1.0)


func apply_order(
	customer_tier: ReputationLevelRow.ReputationLevel,
	requirements: Array[RequirementWeightRow.RequirementType],
	fulfilled: Array[bool],
) -> int: # REP-006..007, REP-009
	return _apply_delta(_order_delta(customer_tier, requirements, fulfilled))


func apply_refusal(
	requirements: Array[RequirementWeightRow.RequirementType]
) -> int: # REP-008, REP-009
	return _apply_delta(_refusal_delta(requirements))


func _apply_delta(delta: int) -> int:
	var current_level_row: ReputationLevelRow = _reputation_level_dict.get(reputation_level)
	if current_level_row == null:
		push_error("reputation level row is missing for %s" % reputation_level)
		return 0

	var old_reputation: int = reputation
	var old_level: ReputationLevelRow.ReputationLevel = reputation_level

	# REP-003: points never fall below the current level threshold.
	var new_reputation: int = maxi(old_reputation + delta, current_level_row.threshold)
	var applied_delta: int = new_reputation - old_reputation

	# REP-003: raise through every crossed threshold; the level never drops.
	var new_level_row: ReputationLevelRow = current_level_row

	var guard: int = 0
	while (
		new_level_row.next_reputation_level_row != null
		and new_reputation >= new_level_row.next_reputation_level_row.threshold
		and guard < REPUTATION_DATA.levels.size()
	):
		new_level_row = new_level_row.next_reputation_level_row
		guard += 1

	reputation = new_reputation
	reputation_level = new_level_row.reputation_level

	reputation_changed.emit(applied_delta, reputation) # REP-009

	# REP-011: orders read the new level to open customers of that level.
	if reputation_level != old_level:
		reputation_level_changed.emit(reputation_level)

	return applied_delta


# Returns reputation delta after sale
func _sale_delta(
	popularity: int,
	body_part: XrayFilm.BodyPart,
	copy_quality: int,
) -> int: # REP-004, REP-005
	var popularity_mult: float = _popularity_mult_dict.get(popularity, 1.0)
	var quality_mult: float = _copy_quality_mult_dict.get(copy_quality, 0.0)

	return roundi(
		REPUTATION_DATA.sale_base * popularity_mult * XrayFilms.value_mult(body_part) * quality_mult
	)


# Returns reputation delta after order completion
func _order_delta(
	customer_tier: ReputationLevelRow.ReputationLevel,
	requirements: Array[RequirementWeightRow.RequirementType],
	fulfilled: Array[bool],
) -> int: # REP-006, REP-007
	if requirements.size() != fulfilled.size():
		push_error("order: requirements and fulfilled sizes differ")
		return 0
	if requirements.is_empty():
		push_error("order: requirements list is empty")
		return 0

	var total_requirements_weight: float = requirements.reduce(
		func(accum: float, requirement: RequirementWeightRow.RequirementType) -> float:
			return accum + _requirement_weight(requirement),
		0.0,
	)

	if total_requirements_weight == 0.0:
		push_error("order: total_requirements_weight is 0")
		return 0

	var fulfilled_requirements_weight: float = 0.0

	for i in range(requirements.size()):
		if fulfilled[i]:
			fulfilled_requirements_weight += _requirement_weight(requirements[i])

	var requirement_coef: float = fulfilled_requirements_weight / total_requirements_weight

	if not _reputation_level_dict.has(customer_tier):
		push_error(
			"order: reputation_level_dict has not %s"
			% ReputationLevelRow.ReputationLevel.find_key(customer_tier)
		)
		return 0

	var order_base: int = (
		_reputation_level_dict.get(customer_tier) as ReputationLevelRow
	).order_base

	if requirement_coef >= REPUTATION_DATA.order_fail_threshold:
		return roundi(+order_base * requirement_coef)

	return roundi(-order_base * (REPUTATION_DATA.order_fail_threshold - requirement_coef))


func _refusal_delta(requirements: Array[RequirementWeightRow.RequirementType]) -> int: # REP-008
	if requirements.is_empty():
		push_error("refusal: requirements list is empty")
		return 0

	var total_requirements_weight: float = requirements.reduce(
		func(accum: float, requirement: RequirementWeightRow.RequirementType) -> float:
			return accum + _requirement_weight(requirement),
		0.0,
	)
	return roundi(-REPUTATION_DATA.refusal_coeff * total_requirements_weight)


# Fill popularity dict
func _init_popularity_row() -> void:
	for popularity_row: PopularityRow in REPUTATION_DATA.popularity_multipliers:
		if _popularity_mult_dict.has(popularity_row.popularity):
			push_error(
				"reputation.tres: duplicate popularity row for %d" % popularity_row.popularity
			)
		_popularity_mult_dict[popularity_row.popularity] = popularity_row.popularity_mult


# Fill copy_quality dict
func _init_copy_quality_row() -> void:
	for copy_quality_row: CopyQualityRow in REPUTATION_DATA.quality_multipliers:
		if _copy_quality_mult_dict.has(copy_quality_row.copy_quality):
			push_error(
				"reputation.tres: duplicate quality row for %d" % copy_quality_row.copy_quality
			)
		_copy_quality_mult_dict[copy_quality_row.copy_quality] = copy_quality_row.quality_mult


# Fill repuation level row dict
func _init_reputation_level_row() -> void:
	for reputation_level_row: ReputationLevelRow in REPUTATION_DATA.levels:
		if _reputation_level_dict.has(reputation_level_row.reputation_level):
			push_error(
				(
					"reputation.tres: duplicate level row for %s"
					% ReputationLevelRow
					.ReputationLevel
					.find_key(reputation_level_row.reputation_level)
				)
			)
		_reputation_level_dict[reputation_level_row.reputation_level] = reputation_level_row


#Fill reputation weight row dict
func _init_requirement_weight_row() -> void:
	for requirement_weight_row: RequirementWeightRow in REPUTATION_DATA.requirement_weights:
		if _requirement_weight_dict.has(requirement_weight_row.requirement_type):
			push_error(
				(
					"reputation.tres: duplicate requirement weight for %s"
					% RequirementWeightRow
					.RequirementType
					.find_key(requirement_weight_row.requirement_type)
				)
			)

		_requirement_weight_dict[requirement_weight_row.requirement_type] = (
			requirement_weight_row.requirement_weight
		)


func _check_popularity_and_copy_quality_init() -> void:
	for value: int in range(1, 6):
		if not _popularity_mult_dict.has(value):
			push_error("reputation.tres: missing popularity row for %d" % value)
		if not _copy_quality_mult_dict.has(value):
			push_error("reputation.tres: missing quality row for %d" % value)


func _check_reputation_level_row_init() -> void:
	for level: ReputationLevelRow.ReputationLevel in ReputationLevelRow.ReputationLevel.values():
		if not _reputation_level_dict.has(level):
			push_error(
				(
					"reputation.tres: missing level row for %s"
					% ReputationLevelRow.ReputationLevel.find_key(level)
				)
			)

	var unknown_row: ReputationLevelRow = _reputation_level_dict.get(
		ReputationLevelRow.ReputationLevel.UNKNOWN
	)
	if unknown_row == null or unknown_row.threshold != 0:
		push_error("reputation.tres: UNKNOWN level must exist with threshold 0")

	var visited: Array[ReputationLevelRow.ReputationLevel] = []
	var row: ReputationLevelRow = unknown_row
	while row != null:
		if row.reputation_level in visited:
			push_error("reputation.tres: next_reputation_level_row has a cycle")
			break
		visited.append(row.reputation_level)
		var next_row: ReputationLevelRow = row.next_reputation_level_row
		if next_row != null and next_row.threshold <= row.threshold:
			push_error(
				(
					"reputation.tres: threshold of %s must be greater than %s"
					% [
						ReputationLevelRow.ReputationLevel.find_key(next_row.reputation_level),
						ReputationLevelRow.ReputationLevel.find_key(row.reputation_level),
					]
				)
			)
		row = next_row

	if visited.size() != _reputation_level_dict.size():
		push_error("reputation.tres: next_reputation_level_row must cover all level rows")


func _check_requirement_weight_row_init() -> void:
	for requirement_type: RequirementWeightRow.RequirementType in (
		RequirementWeightRow.RequirementType.values()
	):
		if not _requirement_weight_dict.has(requirement_type):
			push_error(
				(
					"reputation.tres: missing requirement weight for %s"
					% RequirementWeightRow.RequirementType.find_key(requirement_type)
				)
			)


func _check_initialization() -> void:
	_check_popularity_and_copy_quality_init()
	_check_reputation_level_row_init()
	_check_requirement_weight_row_init()
