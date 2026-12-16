class_name RarityRow extends Resource # XRAY-006

@export var rarity: XrayFilm.Rarity
@export_range(0.1, 10.0, 0.1) var prescription_weight: float = 5.0
@export_range(1.0, 3.0, 0.1) var suspicion_mult: float = 1.0
@export_range(1.0, 3.0, 0.1) var value_mult: float = 1.0
