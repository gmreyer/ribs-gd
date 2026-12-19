class_name RecordCopyingData extends Resource

@export_range(33.0, 78.0, 1.0) var rpm: float = 78.0 # COPY-013
@export var star_thresholds: Array[float] = [] # COPY-012
@export_range(0.0, 10.0, 0.1) var skip_penalty: float = 0.0 # COPY-012
@export_range(0.0, 10.0, 0.1) var click_penalty: float = 0.0 # COPY-012
@export_range(0.0, 10.0, 0.1) var notch_penalty: float = 0.0 # COPY-012
@export_range(0.0, 10.0, 0.1) var wobble_penalty: float = 0.0 # COPY-012
@export_range(0.0, 10.0, 0.1) var crackle_penalty: float = 0.0 # COPY-012
@export_range(0.05, 0.5, 0.01) var skip_duration_sec: float = 0.1 # COPY-013
@export_range(0.0, 0.1, 0.005) var max_wobble_pitch: float = 0.0 # COPY-013
@export var tick_sound: AudioStream # COPY-013
@export var crackle_sound: AudioStream # COPY-013
