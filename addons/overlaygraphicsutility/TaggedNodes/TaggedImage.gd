class_name TaggedImage
extends TextureRect

const Type : String = "image"

@export var Tag : String = "NONE"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#print(self.name, " : Path : ", owner.scene_file_path.get_file().get_basename())
	if Tag == "NONE" : return
	var SceneName : String = owner.scene_file_path.get_file().get_basename()
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags" : {}
		}
	#if not EventManager.Tags[SceneName].has("tags"):
		#EventManager.Tags[SceneName]["tags"] = {}
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type" : Type,
		"object" : self
	}

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
