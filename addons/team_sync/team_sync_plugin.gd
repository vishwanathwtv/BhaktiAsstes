@tool
extends EditorPlugin

## Team Sync EditorPlugin
## Adds a "Team Sync" dock in Godot so artists/developers can Commit + Submit (Push)
## scene edits and teammates can Pull updates + auto-reload open scenes with one click.

const SyncDock := preload("res://addons/team_sync/team_sync_dock.gd")

var _dock: VBoxContainer


func _enter_tree() -> void:
	_dock = SyncDock.new()
	_dock.setup(self)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	scene_saved.connect(_on_scene_saved)


func _exit_tree() -> void:
	if scene_saved.is_connected(_on_scene_saved):
		scene_saved.disconnect(_on_scene_saved)
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null


func _on_scene_saved(_filepath: String) -> void:
	if _dock:
		_dock.call_deferred("refresh_status")

