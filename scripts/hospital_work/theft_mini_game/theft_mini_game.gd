class_name TheftMiniGame extends Control

signal finished(success: bool)

@onready var _track_color_rect: ColorRect = $PanelContainer/Center/Stack/Bar/Track
@onready var _zones_control: Control = $PanelContainer/Center/Stack/Bar/Zones
@onready var _marker_color_rect: ColorRect = $PanelContainer/Center/Stack/Bar/Marker
@onready var _misses_label: Label = $PanelContainer/Center/Stack/MissesLabel

var _current_misses: int = 0
var _zone_width: float = 0
var _track_speed: float = 0
var _successes_left: int = 0
var _max_misses: int = 0
var _zone_gap: float = 0

var _is_marker_going_forward: bool = true
var _is_active: bool = false


func _process(delta: float) -> void:
	if not _is_active:
		return
	_update_track_movement(delta)


func _input(event: InputEvent) -> void:
	if not _is_active:
		return

	var click: bool = false
	if event is InputEventMouseButton:
		click = event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	elif event is InputEventKey:
		click = event.pressed and not event.echo and event.keycode == KEY_SPACE

	if not click:
		return

	get_viewport().set_input_as_handled()
	_on_click()


## Starts a theft: marker, zones, counters. # WORK-005
func start(
	zone_width: float,
	cycle_sec: float,
	successes_required: int,
	max_misses: int,
	zone_gap: float,
) -> void:
	_zone_width = zone_width
	_max_misses = max_misses
	_zone_gap = zone_gap

	_current_misses = 0
	_successes_left = successes_required
	_is_active = true

	var travel: float = _track_color_rect.size.x - _marker_color_rect.size.x
	_track_speed = travel / (cycle_sec / 2.0) if cycle_sec > 0.0 else 0.0
	_marker_color_rect.position.x = _track_color_rect.position.x
	_is_marker_going_forward = true

	set_process(true)

	_update_misses_label()
	_generate_zones()


func cancel() -> void:
	_is_active = false
	set_process(false)


func _on_click() -> void: # WORK-005
	if not _is_active:
		return

	var hit_zone: Control = _marker_hit_zone()
	if hit_zone != null:
		_zones_control.remove_child(hit_zone)
		hit_zone.queue_free()
		_successes_left -= 1
		if _successes_left <= 0:
			_finish(true)
		elif _zones_control.get_child_count() == 0:
			_generate_zones()
	else:
		_current_misses += 1
		_update_misses_label()
		if _current_misses >= _max_misses:
			_finish(false)


func _marker_hit_zone() -> Control:
	var marker_point: Vector2 = _marker_color_rect.get_global_rect().get_center()
	for child: Node in _zones_control.get_children():
		var zone: Control = child as Control
		if zone != null and zone.get_global_rect().has_point(marker_point):
			return zone
	return null


func _update_track_movement(delta: float) -> void:
	if _track_speed <= 0.0:
		return

	var left: float = _track_color_rect.position.x
	var right: float = _track_color_rect.position.x + _track_color_rect.size.x - _marker_color_rect.size.x
	var direction: float = 1.0 if _is_marker_going_forward else -1.0

	_marker_color_rect.position.x += direction * _track_speed * delta

	if _marker_color_rect.position.x >= right:
		_marker_color_rect.position.x = right
		_is_marker_going_forward = false
	elif _marker_color_rect.position.x <= left:
		_marker_color_rect.position.x = left
		_is_marker_going_forward = true


func _update_misses_label() -> void:
	_misses_label.text = "Misses left: %d" % [_max_misses - _current_misses]


func _generate_zones() -> void: # WORK-005
	for child: Node in _zones_control.get_children():
		_zones_control.remove_child(child)
		child.queue_free()

	var bar_width: float = _zones_control.size.x
	var bar_height: float = _zones_control.size.y
	var zone_px: float = roundf(bar_width * _zone_width)
	if zone_px <= 0.0 or zone_px > bar_width:
		return

	var zones_to_place = mini(_successes_left, randi_range(1, 3))
	var zones_left_to_place = zones_to_place

	while zones_left_to_place > 0:
		var x: float = _random_free_x(zone_px, bar_width)
		if x < 0.0:
			break

		zones_left_to_place -= 1

		var new_zone := ColorRect.new()
		new_zone.color = Color(0, 1, 0)
		new_zone.position = Vector2(x, 0.0)
		new_zone.size = Vector2(zone_px, bar_height)
		new_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_zones_control.add_child(new_zone)


func _random_free_x(zone_px: float, bar_width: float) -> float:
	for _attempt: int in 100:
		var x: float = randf_range(0.0, bar_width - zone_px)
		if _is_free_x(x, zone_px):
			return x
	return -1.0


func _is_free_x(x: float, zone_px: float) -> bool:
	var gap_px: float = _zones_control.size.x * _zone_gap
	for child: Node in _zones_control.get_children():
		var zone: Control = child as Control
		if zone == null:
			continue
		var left: float = zone.position.x - gap_px
		var right: float = zone.position.x + zone.size.x + gap_px
		if x < right and x + zone_px > left:
			return false
	return true


func _finish(success: bool) -> void:
	_is_active = false
	set_process(false)
	finished.emit(success)
