class_name RecordCopy extends Record # COPY-011

enum RecordShape {CIRCLE, HEXAGON, HEART}

@export var xray_film: XrayFilm
@export var original_record: OriginalRecord
@export var record_shape: RecordShape # COPY-002
@export var shape_position: Vector2 = Vector2.ZERO
@export var shape_rotation: float = 0.0
@export var defect_map: DefectMap
@export_range(1, 5, 1) var copy_quality: int = 1 # COPY-012


func record_title() -> String:
	return original_record.record_title()


func record_image() -> Texture2D:
	return xray_film.image


func record_melody() -> AudioStream:
	return original_record.record_melody()
