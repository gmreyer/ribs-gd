extends Control

@onready var _level_title: Label = $SuspicionLevelTitle
@onready var _debug_suspicion: Label = $DebugPanel/SuspicionDebug
@onready var _debug_level: Label = $DebugPanel/LevelDebug
@onready var _debug_cap: Label = $DebugPanel/CapDebug
@onready var _debug_hard: Label = $DebugPanel/HardDebug
@onready var _debug_inputs: Label = $DebugPanel/InputsDebug
@onready var _day_potential: SpinBox = $DebugPanel/DayPotentialInput
@onready var _completed_work: SpinBox = $DebugPanel/CompletedWorkInput
@onready var _failed_theft_penalties: SpinBox = $DebugPanel/FailedTheftPenaltiesInput
@onready var _start_suspicion: SpinBox = $DebugPanel/StartSuspicionInput
@onready var _settle_button: Button = $DebugPanel/SettleDayButton


func _ready() -> void:
	_settle_button.pressed.connect(_on_settle_day_pressed)
	_refresh()


func _on_settle_day_pressed() -> void:
	var day_potential: int = roundi(_day_potential.value)
	var completed_work: int = roundi(_completed_work.value)
	var failed_theft_penalties: int = roundi(_failed_theft_penalties.value)
	var all_done: bool = day_potential > 0 and completed_work == day_potential
	_debug_inputs.text = (
		"last inputs: day_potential=%d completed_work=%d failed_theft_penalties=%d all_done=%s"
		% [day_potential, completed_work, failed_theft_penalties, str(all_done)]
	)
	Suspicion.suspicion = roundi(_start_suspicion.value)
	Suspicion.settle_day(day_potential, completed_work, failed_theft_penalties)
	_refresh()


func _refresh() -> void:
	_level_title.text = SuspicionLevelRow.SuspicionLevel.find_key(Suspicion.suspicion_level)
	_debug_suspicion.text = "suspicion (debug): %d" % Suspicion.suspicion
	_debug_level.text = "level: %s" % _level_title.text
	_debug_cap.text = "cap: %d" % Suspicion._derive_cap()
	_debug_hard.text = "hard level: %s" % str(Suspicion.hard_level_active())
	_start_suspicion.value = Suspicion.suspicion
