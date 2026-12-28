@tool
class_name Tagged3DText
extends Label3D

signal OnTextUpdated(NewText : String)

const Type : String = "text"

@export var Tag : String = "NONE"


func _enter_tree() -> void:
	pass

func _validate_property(property: Dictionary):
	return
	# Check if the property name is "text"
	if property.name == "text":
		# Hide it from the Inspector while keeping it saved in the scene
		property.usage = PROPERTY_USAGE_NO_EDITOR

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	if Tag == "NONE" : return

	var SceneName : String = owner.scene_file_path.get_file().get_basename()
	if SceneName == "BattingCard" : print(SceneName, " : ", Tag)
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags" : {}
		}
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type" : Type,
		"object" : self
	}
	# On startup, setting custom text to whatever Text property has
