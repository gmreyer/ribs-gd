class_name TimedDefect extends Resource # COPY-007, COPY-008

enum DefectType {SKIP, CLICK}

@export var time_sec: float = 0.0
@export var defect_type: DefectType
