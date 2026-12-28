@tool
class_name EventNode
extends Node

const Type : String = "events"

@export var Tag : String = "NONE"
@export var TargetNode : Node
@export var ExposedEvents : Array[String] = []

func _ready() -> void:
	if Tag == "NONE" or not TargetNode:
		return
		
	var SceneName : String = owner.scene_file_path.get_file().get_basename()
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags" : {}
		}
		
	if not EventManager.Tags[SceneName].has("events"):
		EventManager.Tags[SceneName]["events"] = {}
		
	var events_dict : Dictionary = {
		"object": self
	}
	
	var method_list = TargetNode.get_method_list()
	for event_name in ExposedEvents:
		var method_found = false
		for method in method_list:
			if method["name"] == event_name:
				method_found = true
				var args_dict = {}
				for arg in method["args"]:
					var arg_name = arg["name"]
					var arg_type = arg["type"]
					args_dict[arg_name] = type_string(arg_type)
				events_dict[event_name] = args_dict
				break
				
		if not method_found:
			events_dict[event_name] = {}
			
	EventManager.Tags[SceneName]["events"][Tag] = events_dict
