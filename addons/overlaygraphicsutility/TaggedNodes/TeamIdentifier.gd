@tool
extends Node
class_name TeamIdentifier

const Type : String = "team_ref"

@export var Tag : String = "NONE"

@export var TeamInScene : GTypes.Teams

@export var UpdateAll : bool  = false :
	set(new_bool):
		#UpdateElements()
		pass

func _ready() -> void:
	if Tag == "NONE": return
	if owner:
		var SceneName : String = owner.scene_file_path.get_file().get_basename()
		if not EventManager.Tags.has(SceneName):
			EventManager.Tags[SceneName] = {
				"tags" : {}
			}
		EventManager.Tags[SceneName]["tags"][Tag] = {
			"type" : Type,
			"object" : self
		}

func UpdateElements(TeamName) -> void :
	for child in get_all_children(owner):
		var ChildType = child.get("Type")
		match ChildType:
			"text":
				child = child as TaggedText
				if child.Team == TeamInScene:
					child._handle_color(TeamName)
					#print(child.name, " handle color called.")
			"shader_controller":
				child = child as TaggedShaderController
				if child.Team == TeamInScene:
					child._handle_team_data(TeamName)
					#print(child.name, " handle team data called.")
			_:
				pass

func get_all_children(parent_node: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for child in parent_node.get_children():
		nodes.append(child)
		if child.get_child_count() > 0:
			nodes.append_array(get_all_children(child))
	return nodes
