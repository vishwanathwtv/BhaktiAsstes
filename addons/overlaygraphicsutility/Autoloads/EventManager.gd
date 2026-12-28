extends Node

var TestLabel: Label
var TestLabel2: Label

var LEVELS_PATH := "res://Content/Maps/"
var LEVELS_REFS: Dictionary = {}
var LEVELS_ANIMS: Dictionary = {}

# Count of AnimPlayers that should be cached at startup
const AnimCacheCount := 2

var IMAGES_IN_QUEUE: Dictionary = {} # SceneName -> Array of TagNames
var ANIM_QUEUE: Dictionary = {} # SceneName -> Array of Animation Dictionary Data

#var PER_TEAM_DATA: Dictionary = {}

'''
PER_TEAM_DATA = {
	"Chennai Super Kings" : {
		"Colors" : {
			"Base1" : "#FFFFFFFF",
			"Base2" : "#AA4522FF" .... and so on
		},
		"Images" : {
			"MainLogo" : "url to that image",
			"BlackAndWhite" : "url to.." ..... and so on
		}
	}
}
'''

'''
LEVELS_REFS = {
	"GameIntro" : (GameIntro scene instantiated node reference),
	"StatsLowerThird" : (StatsLowerThird scene instantiated node reference)
	and so on....
}
'''

'''
LEVELS_ANIMS = {
	"GameIntro" : [
		(duplicated AnimPlayer reference, which is also added as a node in tree)
		(duplicated AnimPlayer ref...)
	]
}
'''

var Tags: Dictionary = {}

'''
var test = {
	"EmptySceneName" : {
		"tags" : {
				"DummyImageTag" : {
						"type" : "image",
						"object" : null
					},
				"DummyTextTag" : {
						"type" : "text",
						"object" : null
					}
			},
		"animations" : [
			"IN",
			"TEST"
		]
	}
}
'''


func _ready():
	var levels: Array = _list_all_levels()
	
	#print(ProjectSettings.get_setting("shader_globals/"))
	
	## Adding all levels to main Playout scene as children.
	for level in levels:
		#replacing .remap because in web export, the name of the level becomes Levelname.tscn.remap
		var loadedLevel: PackedScene = load(LEVELS_PATH + level.replace(".remap", ""))
		var instantiatedLevel = loadedLevel.instantiate()
		get_tree().current_scene.add_child(instantiatedLevel)
		#instantiatedLevel.visible = false
		var SceneAnimationPlayer: AnimationPlayer = instantiatedLevel.find_child("AnimationPlayer")
		var sceneName = level.get_basename().get_basename()
		if SceneAnimationPlayer:
			## INIT ANIMATION PLAYER REFERENCES
			LEVELS_ANIMS.set(sceneName, [])
			for index in range(AnimCacheCount):
				var NewAnimPlayer: AnimationPlayer = SceneAnimationPlayer.duplicate()
				LEVELS_ANIMS.get(sceneName).append(NewAnimPlayer)
				instantiatedLevel.add_child(NewAnimPlayer)
				#if NewAnimPlayer.has_animation("IN"):
					#NewAnimPlayer.play_backwards("IN")


			#LEVELS_ANIMS.set(sceneName, SceneAnimationPlayer)
			#SceneAnimationPlayer.play("IN")
			##SET ALL GRAPHICS TO THEIR FIRST FRAME OF ANIMATION (WITHOUT ANIMATING)
			for animName in SceneAnimationPlayer.get_animation_list():
				if animName.contains("IN"):
					#continue
					# Making sure scenes are in OUT state
					SceneAnimationPlayer.play_backwards(animName)
					# Seek stupidly works on last played animation
					SceneAnimationPlayer.seek(0.0)
					#print("FoundName : ", animName, " in scene : ", sceneName)
					break
			#SceneAnimationPlayer

		## IF ANIMATION PLAYER NOT FOUND, IDEALLY SHOULD NOT REACH HERE
		else:
			instantiatedLevel.visible = false

		# Apparantly get_basename simply removes last dot and everything behind it, using it twice removes .remap and then .tscn one by one.
		LEVELS_REFS.set(sceneName, instantiatedLevel)


	WebSocketWorker.json_received.connect(_on_ws_json)
	HTTPWorker.image_downloaded.connect(_on_image_downloaded)
	#print(LEVELS_REFS)
	
	_handle_get()
	
	#HTTPWorker.download_image("https://preview.redd.it/should-bcci-change-its-logo-v0-swh7yzm73ika1.png?width=600&format=png&auto=webp&s=d52e5a642336a9208fa1a2d34a6910f5dd2814b4", "HomeTeamImage", "GameIntro")

func _list_all_levels() -> Array:
	var dir := DirAccess.open(LEVELS_PATH)
	var valid_files: Array = []
	
	if dir:
		for file in dir.get_files():
			# Only allow scene files
			if file.ends_with(".tscn") or file.ends_with(".tscn.remap"):
				valid_files.append(file)
	
	return valid_files

func _on_ws_json(data: Dictionary):
	if !data.has("verb"):
		return
	
	#print("[EventManager:145] ", data)
	
	match data.verb:
		"SET":
			_handle_set(data)
		
		"GET":
			_handle_get()
		
		"SWITCH":
			print("Switch is depricated now!!")
			return
			#_handle_switch(data.data)
		
		"ANIM":
			_handle_anim(data.data)
		
		"TEST":
			_handle_test(data.data)
		
		"GSET":
			_handle_gset(data.data)
		
		_:
			print("Unknown verb:", data.verb)


## TESTING ONLY
func _handle_test(data):
	var AnimPlayers: Array[AnimationPlayer] = []
	print(data)
	for animData in data:
		var SceneName: String = animData.get("scene")
		var OriginalAnimPlayer: AnimationPlayer = LEVELS_ANIMS.get(SceneName)
		var NewAnimPLayer: AnimationPlayer = OriginalAnimPlayer.duplicate()
		AnimPlayers.append(NewAnimPLayer)
		LEVELS_REFS.get(SceneName).add_child(NewAnimPLayer)
	
	for index in range(AnimPlayers.size()):
		#print(AnimPlayers[index].get_animation_list())
		var AnimName = data[index].get("anim")
		print("About to play : ", AnimName)
		AnimPlayers[index].play(AnimName)
	
	#AnimPlayer.play("A")
	#AnimPlayer2.play("B")


func _handle_gset(data):
	for dataDict in data:
		var ColorArray: Array = dataDict.get("value")
		RenderingServer.global_shader_parameter_set(dataDict.get("tag"), Color(ColorArray[0], ColorArray[1], ColorArray[2], ColorArray[3]))


func _handle_set(payload):
	## SCENE DATA
	#print(Tags.get("GameIntro"))
	if payload.has("scenes"):
		var TagsData: Dictionary = payload.get("scenes")
		
		for SceneName in TagsData.keys():
			#print("[EventManager:206] : ", SceneName)
			#print(Tags.get(SceneName))
			var PerSceneTagsData: Dictionary = TagsData.get(SceneName)
			for TagName in PerSceneTagsData.keys():
				#print(TagName)
				var tag_info = Tags.get(SceneName, {}).get("tags", {}).get(TagName)
				#print(Tags.get(SceneName).get("tags"))
				if not tag_info:
					push_warning("Tag not found in Tags dictionary: ", SceneName, " : ", TagName)
					continue
				
				match tag_info.get("type"):
					"image":
						request_image(SceneName, TagName, PerSceneTagsData.get(TagName), tag_info.get("object"))

					"team_ref":
						_apply_team_ref(SceneName, TagName, PerSceneTagsData.get(TagName))

					"text":
						_apply_text(SceneName, TagName, PerSceneTagsData.get(TagName))

					"omni":
						_apply_omni(SceneName, TagName, int(PerSceneTagsData.get(TagName)))
					
					"grouped-texts-color":
						_apply_grouped_texts_color(SceneName, TagName, PerSceneTagsData.get(TagName))
					
					"visible":
						_apply_visible(SceneName, TagName, bool(PerSceneTagsData.get(TagName)))
					
					"transformer":
						#print("transformer")
						if PerSceneTagsData.get(TagName) is Dictionary:
							_apply_transform_control(SceneName, TagName, PerSceneTagsData.get(TagName))
						else:
							print("Invalid transformer data : ", PerSceneTagsData.get(TagName))

					_:
						push_warning("Unknown tag type for ", SceneName, " : ", TagName)
	
	## ANIMATION
	if payload.has("anim"):
		#LEVELS_ANIMS.get(payload.get("anim").keys()[0])[0].play("IN")
		#LEVELS_ANIMS["GameIntro"][0].play("IN")
		#return
		var AnimPayloadData: Dictionary = payload.get("anim")
		for SceneName in AnimPayloadData.keys():
			var anims = AnimPayloadData.get(SceneName)
			
			if not ANIM_QUEUE.has(SceneName):
				ANIM_QUEUE[SceneName] = []
			
			for anim_item in anims:
				ANIM_QUEUE[SceneName].append(anim_item)
			
			# Check if we can play animations immediately
			_check_and_play_queued_animations(SceneName)
	
	#region global handling
	if payload.has("global"):
		var GlobalPayloadData : Dictionary = payload.get("global")
		for GlobalTagName in GlobalPayloadData.keys():
			RenderingServer.global_shader_parameter_set(GlobalTagName, Color(GlobalPayloadData.get(GlobalTagName, "#FFFFFFFF")))
	#endregion
	#region teams-data handling
	if payload.has("teams-data"):
		var TeamsPayloadData : Dictionary = payload.get("teams-data")
		var TeamDataDict : Dictionary = {}
		for TeamName in TeamsPayloadData.keys():
			##Colors
			TeamDataDict.set(TeamName, {"Colors" : {}})
			var CurrentTeamColorData : Dictionary = TeamsPayloadData.get(TeamName).get("Colors")
			for ColorName in CurrentTeamColorData.keys():#Base1 Base2...
				if GTypes.ColorTypes.has(ColorName):
					TeamDataDict.get(TeamName).get("Colors").set(
						#GTypes.ColorTypes.keys()[GTypes.ColorTypes.get(ColorName)],
						GTypes.ColorTypes.get(ColorName),
						Color(CurrentTeamColorData.get(ColorName))
					)
				else:
					print("Incoming color name: ", ColorName, " : is not valid")
				
			##Images
			TeamDataDict[TeamName]["Images"] = {}
			var CurrentTeamImageData : Dictionary = TeamsPayloadData.get(TeamName).get("Images")
			for ImageName in CurrentTeamImageData.keys():
				if GTypes.ImageTypes.has(ImageName):
					TeamDataDict.get(TeamName).get("Images").set(
						GTypes.ImageTypes.get(ImageName),
						CurrentTeamImageData.get(ImageName)
					)
		
		GTypes.PER_TEAM_DATA = TeamDataDict
		#print(GTypes.PER_TEAM_DATA)
	#endregion
	
	#region events handling
	if payload.has("events"):
		_handle_call(payload.get("events"))
	#endregion
	
	#region time_handling
	if payload.has("timer"):
		var TimerPayloadData : Dictionary = payload.get("timer")
		match TimerPayloadData.get("function"):
			"start_timer" :
				TimerManager.start_timer(TimerPayloadData.get("parameter", "00:00"))
			"stop_timer" :
				TimerManager.stop_timer(TimerPayloadData.get("parameter", "00:00"))
			"sync_timer" :
				TimerManager.sync_timer(TimerPayloadData.get("parameter", "00:00"))
	#endregion

# Depricated
func _handle_set_old(entries):
	for entry in entries:
		var scene = entry.get("scene", "")
		var tag = entry.get("tag", "")
		var value = entry.get("value")
		
		var type = Tags.get(scene).get("tags").get(tag).get("type")
		
		if not type:
			push_warning("Invalid tag ", tag, " in scene : ", scene)
			continue

		match type:
			"image":
				HTTPWorker.download_image(value, tag, scene)

			"text":
				_apply_text(scene, tag, value)

			_:
				push_warning("Unknown tag type:", type)

func _handle_get():
	var payloadToSend: Dictionary = Tags.duplicate(true)
	
	## TAG NAMES AND THEIR TYPES, getting rid of object names trash for json
	for value in payloadToSend.values():
		if value.has("tags"):
			for tagValues in value["tags"].values():
				tagValues.erase("object")
		if value.has("events"):
			for eventValues in value["events"].values():
				eventValues.erase("object")
	
	#print(payloadToSend)
	
	## Getting animations
	for levelName in LEVELS_ANIMS.keys():
		var AnimPlayer: AnimationPlayer = LEVELS_ANIMS.get(levelName)[0]
		if not payloadToSend.has(levelName): continue
		payloadToSend[levelName]["animations"] = AnimPlayer.get_animation_list()
	
	## Getting global parameters
	#payloadToSend.set("Globals", RenderingServer.global_shader_parameter_get_list())
	
	# Global shader parameters
	payloadToSend.set("Globals", [])
	for property in ProjectSettings.get_property_list():
		var nameOfProperty: String = property.name
		if nameOfProperty.contains("shader_globals"):
			#print(property.name.replace("shader_globals/", ""))
			payloadToSend.get("Globals").append(
				{
					"tag": property.name.replace("shader_globals/", ""),
					"type": "RGBA Normalized Color List"
				}
			)

	WebSocketWorker.send_json(str(payloadToSend))


func _handle_call(payload: Dictionary):
	
	for SceneName in payload.keys():
		var scene_calls = payload.get(SceneName)
		if not scene_calls is Dictionary:
			continue
			
		for TagName in scene_calls.keys():
			var tag_calls = scene_calls.get(TagName)
			if not tag_calls is Dictionary:
				continue
				
			var scene_entry = Tags.get(SceneName)
			if not scene_entry or not scene_entry.has("events"):
				push_warning("Scene or events registry not found for: " + SceneName)
				continue
				
			var event_node_entry = scene_entry.get("events").get(TagName)
			if not event_node_entry:
				push_warning("Event Tag not found in scene " + SceneName + " : " + TagName)
				continue
				
			var obj = event_node_entry.get("object")
			if not obj or not is_instance_valid(obj):
				push_warning("EventNode object is invalid or null for Tag: " + TagName)
				continue
				
			var event_node = obj as EventNode
			if not event_node or not event_node.TargetNode:
				push_warning("TargetNode not found on EventNode for Tag: " + TagName)
				continue
				
			for event_name in tag_calls.keys():
				var incoming_params = tag_calls.get(event_name)
				if not incoming_params is Dictionary:
					incoming_params = {}
					
				var expected_params = event_node_entry.get(event_name)
				if not expected_params is Dictionary:
					expected_params = {}
					
				var args_array: Array = []
				for param_name in expected_params.keys():
					var type_str = expected_params.get(param_name)
					var raw_val = incoming_params.get(param_name, null)
					
					var converted_val = _convert_param_by_type_string(raw_val, type_str)
					args_array.append(converted_val)
					
				if event_node.TargetNode.has_method(event_name):
					Callable(event_node.TargetNode, event_name).callv(args_array)
				else:
					push_error("TargetNode does not have method: " + event_name)


func _convert_param_by_type_string(val, type_str: String):
	if val == null:
		return null
		
	match type_str:
		"bool":
			return bool(val)
		"int":
			return int(val)
		"float":
			return float(val)
		"String":
			return str(val)
		"Vector2":
			if val is Dictionary:
				return Vector2(val.get("x", 0.0), val.get("y", 0.0))
			elif val is Array and val.size() >= 2:
				return Vector2(val[0], val[1])
			return Vector2()
		"Vector3":
			if val is Dictionary:
				return Vector3(val.get("x", 0.0), val.get("y", 0.0), val.get("z", 0.0))
			elif val is Array and val.size() >= 3:
				return Vector3(val[0], val[1], val[2])
			return Vector3()
		"Vector4":
			if val is Dictionary:
				return Vector4(val.get("x", 0.0), val.get("y", 0.0), val.get("z", 0.0), val.get("w", 0.0))
			elif val is Array and val.size() >= 4:
				return Vector4(val[0], val[1], val[2], val[3])
			return Vector4()
		"Color":
			if val is String:
				return Color(val)
			return Color()
		"Array":
			if val is Array:
				return val
			return []
		"Dictionary":
			if val is Dictionary:
				return val
			return {}
		_:
			return val



func _handle_anim(datas):
	for data in datas:
		var scene_name = data.get("scene")
		var anim_name = data.get("anim") # 'anim' in ANIM verb
		if not anim_name:
			anim_name = data.get("name") # 'name' in SET anim key
		var direction = data.get("direction", "forward")
		
		# If images are pending for this scene, queue it instead of playing immediately
		if IMAGES_IN_QUEUE.has(scene_name) and IMAGES_IN_QUEUE[scene_name].size() > 0:
			if not ANIM_QUEUE.has(scene_name):
				ANIM_QUEUE[scene_name] = []
			ANIM_QUEUE[scene_name].append({
				"name": anim_name,
				"direction": direction
			})
			print("Queuing animation ", anim_name, " for scene ", scene_name, " (waiting for images)")
		else:
			_play_specific_animation(scene_name, anim_name, direction)

func _check_and_play_queued_animations(scene_name: String):
	# If images are still pending, don't play
	if IMAGES_IN_QUEUE.has(scene_name) and IMAGES_IN_QUEUE[scene_name].size() > 0:
		print("Scene ", scene_name, " is waiting for images: ", IMAGES_IN_QUEUE[scene_name])
		return
	
	# If no animations queued, nothing to do
	if not ANIM_QUEUE.has(scene_name) or ANIM_QUEUE[scene_name].is_empty():
		return
		
	var anims_to_play = ANIM_QUEUE[scene_name].duplicate()
	ANIM_QUEUE[scene_name].clear()
	
	for anim_data in anims_to_play:
		var anim_name = anim_data.get("name")
		var direction = anim_data.get("direction", "forward") # Default to forward if not specified
		_play_specific_animation(scene_name, anim_name, direction)

func _play_specific_animation(scene_name: String, anim_name: String, direction: String = "forward"):
	if not LEVELS_ANIMS.has(scene_name):
		push_warning("No anim players for scene: ", scene_name)
		return
		
	var players: Array = LEVELS_ANIMS[scene_name]
	var player_to_use: AnimationPlayer = null
	
	# Try to find an idle player
	for p: AnimationPlayer in players:
		if not p.is_playing():
			player_to_use = p
			break
			
	# If none found, create a new one dynamically
	if player_to_use == null:
		print("No free AnimationPlayer for ", scene_name, ". Creating new one...")
		var source_scene = LEVELS_REFS.get(scene_name)
		if source_scene:
			# Find the original AnimationPlayer from the scene to duplicate (or use the first one in the list)
			var original = players[0]
			player_to_use = original.duplicate()
			source_scene.add_child(player_to_use)
			players.append(player_to_use)
		else:
			push_error("Cannot dynamically create AnimationPlayer: Scene ref not found for ", scene_name)
			return

	# Play the animation
	if direction == "forward":
		player_to_use.play(anim_name)
	else:
		player_to_use.play_backwards(anim_name)

#func _handle_animation_players_count()

#func _handle_switch(data):
	## getting reference
	#var comingScene = data[0].get("scene")
	#if comingScene == CurrentlyLoadedLevel:
		#return
	#
	##If it doesn't contain animation, hide it and proceed to load the next one
	#if not LEVELS_ANIMS.has(CurrentlyLoadedLevel):
		#if LEVELS_REFS.has(CurrentlyLoadedLevel):
			#LEVELS_REFS.get(CurrentlyLoadedLevel).visible = false
		#load_next_coming_scene(comingScene)
	#else:
		##if it has the animation, get the player first
		#var CurrentLevelAnimPlayer : AnimationPlayer = LEVELS_ANIMS.get(CurrentlyLoadedLevel)
		##then bind the animation ending to load the next level with some extra parameters
		#CurrentLevelAnimPlayer.animation_finished.connect(out_animation_finished.bind(CurrentLevelAnimPlayer, CurrentlyLoadedLevel, comingScene))
		#CurrentLevelAnimPlayer.play_backwards("IN")
	#
#func load_next_coming_scene(SceneName : String):
	#if not LEVELS_ANIMS.has(SceneName):
		#if LEVELS_REFS.has(SceneName):
			#LEVELS_REFS.get(SceneName).visible = true
			#CurrentlyLoadedLevel = SceneName
	#else:
		#var NewLevelAnimPlayer : AnimationPlayer = LEVELS_ANIMS.get(SceneName)
		#NewLevelAnimPlayer.play("IN")
		#CurrentlyLoadedLevel = SceneName
	
#func out_animation_finished(_AnimName : String, AnimPlayer : AnimationPlayer, SceneName : String, NextLevelToLoad : String):
	#print("Out animation of ", SceneName, " is completed.")
	#AnimPlayer.animation_finished.disconnect(out_animation_finished)
	#load_next_coming_scene(NextLevelToLoad)

func _hide_unhide(comingScene: String):
	#if Tags.has(comingScene):
		#for levelName in LEVELS_REFS.keys():
			#if levelName == comingScene:
				#LEVELS_REFS.get(comingScene).visible = true
			#else:
				#LEVELS_REFS.get(levelName).visible = false
	if Tags.has(comingScene):
		LEVELS_REFS.get(comingScene).visible = true

func request_image(scene_name: String, tag_name: String, path_or_url: String, object_reference: Object, shader_param_name: String = ""):
	if path_or_url.is_empty(): return
	
	if path_or_url.begins_with("http://") or path_or_url.begins_with("https://"):
		if not IMAGES_IN_QUEUE.has(scene_name):
			IMAGES_IN_QUEUE[scene_name] = []
		if not tag_name in IMAGES_IN_QUEUE[scene_name]:
			IMAGES_IN_QUEUE[scene_name].append(tag_name)
		
		var request_tag = tag_name
		if shader_param_name != "":
			request_tag = tag_name + "::" + shader_param_name
			
		HTTPWorker.download_image(path_or_url, request_tag, scene_name)
	else:
		var loaded_texture = load(path_or_url)
		if loaded_texture is Texture2D:
			if shader_param_name != "" and object_reference.has_method("set_shader_image"):
				object_reference.set_shader_image(shader_param_name, loaded_texture)
			elif object_reference.has_method("set"):
				object_reference.set("texture", loaded_texture)

func _apply_text(scene: String, tag: String, value: String):
	# print("Text update: ", scene, " ", tag, " ", value)
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("set"):
		obj.set("text", value)

func _apply_visible(scene: String, tag: String, value: bool):
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("set"):
		obj.set("visible", value)

func _on_image_downloaded(image: Variant, request_tag: String, scene: String):
	var tag = request_tag
	var shader_param = ""
	if "::" in request_tag:
		var parts = request_tag.split("::")
		tag = parts[0]
		shader_param = parts[1]

	print("Image download completed : ", tag, " ", scene)
	# Update tracking queue
	if IMAGES_IN_QUEUE.has(scene):
		IMAGES_IN_QUEUE[scene].erase(tag)
		if IMAGES_IN_QUEUE[scene].size() == 0:
			IMAGES_IN_QUEUE.erase(scene)

	if image == null:
		print("Image download FAILED for: ", scene, " : ", tag)
		# Send verdict back to WebSocket server
		var error_msg = {
			"verb": "IMAGE_ERROR",
			"scene": scene,
			"tag": tag,
			"message": "Failed to download image"
		}
		WebSocketWorker.send_json(str(error_msg))
		
		# Discard animations for this scene if they were queued? 
		# User: "don't play the animation at all" if it could not get downloaded.
		if ANIM_QUEUE.has(scene):
			print("Discarding queued animations for ", scene, " due to image failure.")
			ANIM_QUEUE.erase(scene)
		return

	# convert to texture
	var tex = ImageTexture.create_from_image(image)
	print("Image ready:", scene, tag)
	
	var scene_tags = Tags.get(scene, {}).get("tags", {})
	if scene_tags.has(tag):
		var obj = scene_tags.get(tag).get("object")
		if obj:
			if shader_param != "" and obj.has_method("set_shader_image"):
				obj.set_shader_image(shader_param, tex)
			elif obj.has_method("set"):
				obj.set("texture", tex)
	
	# Check if this scene is now ready to play its queued animations
	_check_and_play_queued_animations(scene)


func _apply_omni(scene: String, tag: String, value: int):
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("set"):
		obj.set("Selected", value)


func _apply_grouped_texts_color(scene : String, tag: String, value: String):
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("SetColors"):
		obj.SetColors(Color(value))


func _apply_transform_control(scene : String, tag: String, value: Dictionary):
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("SetTransform"):
		obj.SetTransform(value)
	
func _apply_team_ref(scene : String, tag: String, value: String):
	var scene_entry = Tags.get(scene)
	if not scene_entry: return
	
	var tags_entry = scene_entry.get("tags")
	if not tags_entry or not tags_entry.has(tag): return
	
	var obj = tags_entry.get(tag).get("object")
	if obj and obj.has_method("UpdateElements"):
		obj.UpdateElements(value)
