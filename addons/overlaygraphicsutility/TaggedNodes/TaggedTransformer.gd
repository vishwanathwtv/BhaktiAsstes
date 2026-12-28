class_name Transformer
extends Node2D

const Type : String = "transformer"

@export var Tag : String = "NONE"

@export var DebugTeam : String = ""

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if Tag == "NONE" : return
	var SceneName : String = owner.scene_file_path.get_file().get_basename()
	#if SceneName == "BattingCard" : print(SceneName, " : ", Tag)
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags" : {}
		}
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type" : Type,
		"object" : self
	}


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func SetTransform(data : Dictionary):
	#print("Location set for : ", Tag)
	position.x = data.get("x", position.x)
	position.y = data.get("y", position.y)
