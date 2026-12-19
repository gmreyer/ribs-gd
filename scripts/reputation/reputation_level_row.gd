class_name ReputationLevelRow extends Resource

enum ReputationLevel { UNKNOWN, NOTICED, KNOWN, LEGEND }

@export var reputation_level: ReputationLevel
@export var threshold: int
@export var order_base: int
@export var next_reputation_level_row: ReputationLevelRow
