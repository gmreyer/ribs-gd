class_name RequirementWeightRow extends Resource

enum RequirementType { RECORD_SHAPE, ORIGINAL_RECORD, QUALITY_RANGE, BODY_PART }

@export var requirement_type: RequirementType
@export_range(0.1, 5.0, 0.1) var requirement_weight: float = 1.0
