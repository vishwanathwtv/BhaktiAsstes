@tool
extends EditorPlugin

const EventManager_NAME : String = "EventManager"
const HTTPWorker_NAME : String = "HTTPWorker"
const WebSocketWorker_NAME : String = "WebSocketWorker"
const GTypes_NAME : String = "GTypes"
const TimerManager_NAME : String = "TimerManager"
#const EventManager_NAME = "EventManager"


func _enable_plugin() -> void:
	# Add autoloads here.
	add_autoload_singleton(EventManager_NAME, "res://addons/overlaygraphicsutility/Autoloads/EventManager.gd")
	add_autoload_singleton(HTTPWorker_NAME, "res://addons/overlaygraphicsutility/Autoloads/HTTPWorker.gd")
	add_autoload_singleton(WebSocketWorker_NAME, "res://addons/overlaygraphicsutility/Autoloads/WebSocketWorker.gd")
	add_autoload_singleton(GTypes_NAME, "res://addons/overlaygraphicsutility/Autoloads/GTypes.gd")
	add_autoload_singleton(TimerManager_NAME, "res://addons/overlaygraphicsutility/Autoloads/TimerManager.gd")


func _disable_plugin() -> void:
	# Remove autoloads here.
	remove_autoload_singleton(EventManager_NAME)
	remove_autoload_singleton(HTTPWorker_NAME)
	remove_autoload_singleton(WebSocketWorker_NAME)
	remove_autoload_singleton(GTypes_NAME)


func _enter_tree() -> void:
	
	ProjectSettings.set_setting("application/boot_splash/bg_color", Color(0, 0, 0, 0))
	ProjectSettings.set_setting("application/boot_splash/show_image", false)
	
	ProjectSettings.set_setting("display/window/size/transparent", true)
	ProjectSettings.set_setting("display/window/per_pixel_transparency/allowed", true)
	
	ProjectSettings.set_setting("gui/common/snap_controls_to_pixels", false)
	
	ProjectSettings.set_setting("rendering/viewport/transparent_background", true)

	ProjectSettings.set_setting("application/run/main_scene", "uid://ke6601j12gxf")

func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	pass
