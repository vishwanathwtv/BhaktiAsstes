extends Control
class_name TaggedVisibility

const Type : String = "visible"

@export var Tag: String = "NONE"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	if Tag == "NONE": return
	var SceneName: String = owner.scene_file_path.get_file().get_basename()
	if SceneName == "BattingCard" : print(SceneName, " : ", Tag)
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags": {}
		}
	
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type": Type,
		"object": self
	}
