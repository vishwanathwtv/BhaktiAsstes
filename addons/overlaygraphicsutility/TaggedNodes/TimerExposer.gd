extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func start_timer(sync_time_str: String) -> void:
	TimerManager.start_timer(sync_time_str)

func stop_timer(sync_time_str: String) -> void:
	TimerManager.stop_timer(sync_time_str)

func sync_timer(sync_time_str: String) -> void:
	TimerManager.sync_timer(sync_time_str)
