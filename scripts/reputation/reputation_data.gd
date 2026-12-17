class_name ReputationData extends Resource

@export var levels: Array[ReputationLevelRow] = []          # one row per ReputationLevel
@export var popularity_multipliers: Array[PopularityRow] = [] # one row per 1..5
@export var quality_multipliers: Array[CopyQualityRow] = []   # one row per 1..5
@export var requirement_weights: Array[RequirementWeightRow] = [] # one row per RequirementType
@export_range(1, 20) var sale_base: int = 4
@export_range(0.0, 1.0, 0.05) var order_fail_threshold: float = 0.5
@export_range(0.1, 5.0, 0.1) var refusal_coeff: float = 1.0
