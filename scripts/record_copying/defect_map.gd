class_name DefectMap extends Resource # COPY-011

@export var timed_defects: Array[TimedDefect] = []
@export var edge_notches: Array[EdgeNotch] = []
@export_range(0.0, 1.0, 0.01) var wobble_depth: float = 0.0 # COPY-010
@export_range(0.0, 1.0, 0.01) var crackle_level: float = 0.0 # COPY-010
