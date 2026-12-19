class_name CopyPlayer extends Node # COPY-013

## Emitted when the melody ends or stop() is called.
signal playback_finished

var is_playing: bool:
	get: return _is_playing

var _is_playing: bool = false
var _defect_map: DefectMap
var _ticks: Array[Vector2] = []
var _skip_times: Array[float] = []
var _next_tick_index: int = 0
var _started_usec: int = 0

@onready var _melody_player: AudioStreamPlayer = $MelodyPlayer
@onready var _tick_player: AudioStreamPlayer = $TickPlayer
@onready var _crackle_player: AudioStreamPlayer = $CracklePlayer


func _ready() -> void:
	_tick_player.stream = RecordCopying.DATA.tick_sound
	_crackle_player.stream = RecordCopying.DATA.crackle_sound
	_melody_player.finished.connect(stop)


func _process(_delta: float) -> void: # COPY-013
	if not _is_playing:
		return

	var time_sec := (Time.get_ticks_usec() - _started_usec) / 1_000_000.0
	while _next_tick_index < _ticks.size() and _ticks[_next_tick_index].x <= time_sec:
		_tick_player.volume_linear = _ticks[_next_tick_index].y
		_tick_player.play()
		_next_tick_index += 1

	var is_skipping := false
	for skip_time: float in _skip_times:
		if skip_time <= time_sec and time_sec < skip_time + RecordCopying.DATA.skip_duration_sec:
			is_skipping = true
			break
	_melody_player.volume_linear = 0.0 if is_skipping else 1.0

	if RecordCopying.revolution_sec > 0.0:
		var wobble := sin(TAU * time_sec / RecordCopying.revolution_sec)
		_melody_player.pitch_scale = 1.0 + _defect_map.wobble_depth * RecordCopying.DATA.max_wobble_pitch * wobble


## Plays the whole melody with the copy's defects, starting over if already playing; returns false if the copy has no melody.
func play(record_copy: RecordCopy) -> bool: # COPY-013
	var record_melody: AudioStream = record_copy.record_melody()
	if record_melody == null:
		return false
	if _is_playing:
		stop()

	_defect_map = record_copy.defect_map
	_schedule_defects(record_melody.get_length())
	_melody_player.stream = record_melody
	_melody_player.play()
	if _defect_map.crackle_level > 0.0:
		_crackle_player.volume_linear = _defect_map.crackle_level
		_crackle_player.play()
	_started_usec = Time.get_ticks_usec()
	_is_playing = true

	return true


func stop() -> void: # COPY-013
	if not _is_playing:
		return

	_is_playing = false
	_melody_player.stop()
	_melody_player.pitch_scale = 1.0
	_melody_player.volume_linear = 1.0
	_tick_player.stop()
	_crackle_player.stop()
	playback_finished.emit()


func _schedule_defects(melody_length: float) -> void:
	_ticks.clear()
	_skip_times.clear()
	_next_tick_index = 0

	for timed_defect: TimedDefect in _defect_map.timed_defects:
		match timed_defect.defect_type:
			TimedDefect.DefectType.SKIP:
				_skip_times.append(timed_defect.time_sec)
			TimedDefect.DefectType.CLICK:
				_ticks.append(Vector2(timed_defect.time_sec, 1.0))

	if RecordCopying.revolution_sec > 0.0:
		for edge_notch: EdgeNotch in _defect_map.edge_notches:
			var tick_time := edge_notch.angle_deg / 360.0 * RecordCopying.revolution_sec
			while tick_time < melody_length:
				_ticks.append(Vector2(tick_time, edge_notch.size))
				tick_time += RecordCopying.revolution_sec

	_ticks.sort()
