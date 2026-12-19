class_name HospitalWorkData extends Resource

@export_group("Day")
@export_range(1, 6, 1) var patients_min: int = 2
@export_range(1, 8, 1) var patients_max: int = 4
@export_range(0, 4, 1) var chores_min: int = 1
@export_range(0, 6, 1) var chores_max: int = 3
@export var chore_names: Array[String] = []

@export_group("Theft difficulty")
@export_range(0.0, 0.3, 0.01) var rarity_step: float = 0.20
@export_range(0.0, 0.2, 0.01) var chain_step: float = 0.15
@export_range(0.0, 0.5, 0.01) var chain_cap: float = 0.30
@export_range(0.0, 0.4, 0.01) var type_penalty: float = 0.30
@export_range(0.0, 0.5, 0.01) var hard_penalty: float = 0.30

@export_group("Theft mini-game")
@export_range(1, 5, 1) var successes_light: int = 4
@export_range(1, 10, 1) var successes_heavy: int = 8
@export_range(1, 5, 1) var max_misses: int = 2
@export_range(0.1, 0.4, 0.01) var zone_width_light: float = 0.12
@export_range(0.05, 0.25, 0.01) var zone_width_heavy: float = 0.06
@export_range(1.5, 4.0, 0.1) var cycle_light: float = 1.8
@export_range(1.0, 3.0, 0.1) var cycle_heavy: float = 1.1
@export_range(0.0, 0.2, 0.01) var zone_gap: float = 0.04

@export_group("Theft failure")
@export_range(1, 10, 1) var fail_penalty_base: int = 2
@export_range(1.0, 3.0, 0.1) var unneeded_fail_penalty_mult: float = 1.5
