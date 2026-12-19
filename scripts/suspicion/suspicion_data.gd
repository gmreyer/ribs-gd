# SUSP-013, SUSP-014, SUSP-020: пороги уровней и скидка за полный день.
class_name SuspicionData extends Resource
@export var levels: Array[SuspicionLevelRow] = []
@export_range(1, 100) var full_day_relief: int
