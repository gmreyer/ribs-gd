class_name BlackMarketData extends Resource

@export var original_records: Array[OriginalRecord] = []
@export var starting_record: OriginalRecord # MARKET-001
@export_range(0, 1000, 1) var starting_money: int = 0 # MARKET-001
@export_range(1, 5, 1) var offer_count_min: int = 1 # MARKET-002
@export_range(1, 5, 1) var offer_count_max: int = 1 # MARKET-002
@export_range(1.0, 120.0, 1.0) var melody_length_min_sec: float = 1.0
@export_range(1.0, 120.0, 1.0) var melody_length_max_sec: float = 120.0
