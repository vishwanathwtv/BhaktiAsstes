extends Node

# Array to hold references to all registered Label nodes
var registered_labels: Array[Label] = []

var time_left_seconds: float = 0.0
var is_running: bool = false

func _process(delta: float) -> void:
	if is_running:
		time_left_seconds += delta
		#if time_left_seconds <= 0:
			#time_left_seconds = 0
			#is_running = false
		
		_update_all_labels()

### --- Registration ---

func register_label(label: Label) -> void:
	if not registered_labels.has(label):
		registered_labels.append(label)
		# Immediately set the text so it doesn't wait for the next frame
		label.text = _format_time(time_left_seconds)

func unregister_label(label: Label) -> void:
	registered_labels.erase(label)

### --- Interface Functions ---

func start_timer(sync_time_str: String) -> void:
	is_running = true
	time_left_seconds = _parse_time_to_seconds(sync_time_str)
	_update_all_labels()

func stop_timer(sync_time_str: String) -> void:
	is_running = false
	time_left_seconds = _parse_time_to_seconds(sync_time_str)
	_update_all_labels()

func sync_timer(sync_time_str: String) -> void:
	time_left_seconds = _parse_time_to_seconds(sync_time_str)
	_update_all_labels()

### --- Internal Helpers ---

func _update_all_labels() -> void:
	var formatted_time = _format_time(time_left_seconds)
	for label in registered_labels:
		if is_instance_valid(label):
			label.text = formatted_time

func _format_time(total_seconds: float) -> String:
	@warning_ignore("integer_division")
	var minutes := int(total_seconds) / 60
	var seconds := int(total_seconds) % 60
	return "%02d:%02d" % [minutes, seconds]

func _parse_time_to_seconds(time_str: String) -> float:
	var parts = time_str.split(":")
	if parts.size() == 2:
		return float((parts[0].to_int() * 60) + parts[1].to_int())
	return 0.0
