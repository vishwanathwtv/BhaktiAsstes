@tool
class_name TaggedOmni
extends Node2D

const Type : String = "omni"

@export var Tag: String = "NONE"

@export var Selected: int = 0:
	set(value):
		Selected = value
		_update_visibility()

var _ready_done: bool = false
var _started_in_count_mode: bool = false

@export var SelectionAsCount: bool = false:
	set(value):
		if _ready_done and not Engine.is_editor_hint() and not _started_in_count_mode:
			SelectionAsCount = false
			Selected = 1 if value else 0
			return
		SelectionAsCount = value
		_update_visibility()

@export var MaamlaList: Dictionary[int, Node2D]:
	set(value):
		MaamlaList = value
		_update_visibility()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	if Engine.is_editor_hint():
		_update_visibility()
		return

	_started_in_count_mode = SelectionAsCount
	_ready_done = true

	if Tag == "NONE": return
	var SceneName: String = owner.scene_file_path.get_file().get_basename()
	if SceneName == "BattingCard" : print(SceneName, " : ", Tag)
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags": {}
		}
	
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type": Type,
		"object": self,
		"values" : MaamlaList.keys()
	}
	_update_visibility()

func _update_visibility() -> void:
	if SelectionAsCount:
		var keys = MaamlaList.keys()
		keys.sort()
		for i in range(keys.size()):
			var key = keys[i]
			var node = MaamlaList[key]
			if is_instance_valid(node):
				node.visible = (i < Selected)
	else:
		for key in MaamlaList.keys():
			var node = MaamlaList[key]
			if is_instance_valid(node):
				node.visible = (key == Selected)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
