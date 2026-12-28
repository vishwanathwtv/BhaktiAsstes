@tool
class_name TaggedShaderController
extends ColorRect

const Type: String = "shader_controller"

# ============================================================
# BASIC
# ============================================================

@export_category("Tag")
@export var Tag: String = "NONE"
@export var ManualTag: bool = false


# ============================================================
# TEAM DATA
# ============================================================

@export_category("Team Data")

@export var Team: GTypes.Teams = GTypes.Teams.TeamA:
	set(new_team):
		Team = new_team
		_handle_team_data(GTypes.DebugDefaultTeams.get(Team))

@export var TeamColors: Dictionary[String, GTypes.ColorTypes]:
	set(new_dict):
		TeamColors = new_dict
		_handle_team_data(GTypes.DebugDefaultTeams.get(Team))

@export var TeamImages: Dictionary[String, GTypes.ImageTypes]:
	set(new_dict):
		TeamImages = new_dict
		_handle_team_data(GTypes.DebugDefaultTeams.get(Team))


# ============================================================
# HUB IMAGE UPLOAD
# ============================================================

@export_category("Hub Image Upload")

## Hub ka API URL
@export var hub_url: String = ""

## Local image path
## Example:
## res://images/logo.png
## C:/Images/logo.png
@export_file("*.png", "*.jpg", "*.jpeg", "*.webp")
var local_image_path: String = ""

## Shader parameter jisme image apply hogi
## Example:
## main_texture
## logo_texture
@export var shader_parameter: String = "main_texture"

## Automatically upload karna hai ya nahi
@export var auto_upload: bool = false

## Upload button
@export_tool_button("Upload Image To Hub", "Callable") var upload_image_button = upload_image_to_hub


# ============================================================
# HTTP
# ============================================================

var _upload_request: HTTPRequest
var _material_isolated: bool = false


# ============================================================
# PROPERTY VALIDATION
# ============================================================

func _validate_property(property: Dictionary) -> void:
	if property.name == "color":
		property.usage = PROPERTY_USAGE_NO_EDITOR


# ============================================================
# READY
# ============================================================

func _ready() -> void:

	if Engine.is_editor_hint():
		return

	if not ManualTag:
		Tag = "SC_" + str(get_instance_id())
	elif Tag == "NONE":
		return

	if not owner:
		return

	var SceneName: String = owner.scene_file_path.get_file().get_basename()

	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags": {}
		}

	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type": Type,
		"object": self
	}

	if auto_upload:
		upload_image_to_hub()


# ============================================================
# TEAM DATA
# ============================================================

func _handle_team_data(TeamName: String) -> void:

	if TeamName == null or TeamName.is_empty():
		return

	if not material or not material is ShaderMaterial:
		return

	var team_data = GTypes.PER_TEAM_DATA.get(TeamName)

	if not team_data:
		return


	# --------------------------------------------------------
	# COLORS
	# --------------------------------------------------------

	if team_data.has("Colors"):

		for shader_param in TeamColors.keys():

			var color_type = TeamColors.get(shader_param)
			var color_val = team_data.get("Colors").get(color_type)

			if color_val != null:
				material.set_shader_parameter(
					shader_param,
					color_val
				)


	# --------------------------------------------------------
	# IMAGES
	# --------------------------------------------------------

	if team_data.has("Images"):

		for shader_param in TeamImages.keys():

			var image_type = TeamImages.get(shader_param)
			var image_path_or_url = team_data.get("Images").get(image_type)

			if image_path_or_url == null:
				continue

			if image_path_or_url.is_empty():
				continue


			# ------------------------------------------------
			# EDITOR
			# ------------------------------------------------

			if Engine.is_editor_hint():

				if image_path_or_url.begins_with("res://"):

					var tex = load(image_path_or_url)

					if tex is Texture2D:
						_set_shader_texture(
							shader_param,
							tex
						)


			# ------------------------------------------------
			# RUNTIME
			# ------------------------------------------------

			else:

				if not owner:
					print("OWNER IS INVALID ", Tag)
					print(TeamImages, TeamColors)
					return

				var SceneName: String = owner.scene_file_path.get_file().get_basename()

				EventManager.request_image(
					SceneName,
					Tag,
					image_path_or_url,
					self,
					shader_param
				)

				print(
					"[TaggedShaderController] Image requested: ",
					image_path_or_url
				)


# ============================================================
# SET SHADER TEXTURE
# ============================================================

func _set_shader_texture(
	param_name: String,
	texture: Texture2D
) -> void:

	if not material:
		return

	if not material is ShaderMaterial:
		return

	if texture == null:
		return

	if not Engine.is_editor_hint() and not _material_isolated:
		material = material.duplicate()
		_material_isolated = true

	if param_name == "tex_rgb":
		var rgb_mode = material.get_shader_parameter("rgb_mode")
		var use_alpha1 = material.get_shader_parameter("use_alpha1")
		if rgb_mode != null and int(rgb_mode) == 1 and bool(use_alpha1):
			material.set_shader_parameter("tex_alpha1", texture)

	material.set_shader_parameter(
		param_name,
		texture
	)


# ============================================================
# IMAGE -> BASE64
# ============================================================

func image_to_base64(image_path: String) -> String:

	if image_path.is_empty():

		push_error(
			"[TaggedShaderController] Image path is empty."
		)

		return ""


	# --------------------------------------------------------
	# Check file
	# --------------------------------------------------------

	if not FileAccess.file_exists(image_path):

		push_error(
			"[TaggedShaderController] Image file not found: "
			+ image_path
		)

		return ""


	# --------------------------------------------------------
	# Open file
	# --------------------------------------------------------

	var file := FileAccess.open(
		image_path,
		FileAccess.READ
	)

	if file == null:

		push_error(
			"[TaggedShaderController] Could not open image: "
			+ image_path
		)

		return ""


	# --------------------------------------------------------
	# Read bytes
	# --------------------------------------------------------

	var image_bytes: PackedByteArray = file.get_buffer(
		file.get_length()
	)

	file.close()


	if image_bytes.is_empty():

		push_error(
			"[TaggedShaderController] Image file is empty."
		)

		return ""


	# --------------------------------------------------------
	# Base64
	# --------------------------------------------------------

	var base64_image: String = Marshalls.raw_to_base64(
		image_bytes
	)

	print(
		"[TaggedShaderController] Image converted to Base64"
	)

	print(
		"Image: ",
		image_path
	)

	print(
		"Base64 Length: ",
		base64_image.length()
	)

	return base64_image


# ============================================================
# UPLOAD IMAGE TO HUB
# ============================================================

func upload_image_to_hub() -> void:

	if hub_url.is_empty():

		push_error(
			"[TaggedShaderController] Hub URL is empty."
		)

		return


	if local_image_path.is_empty():

		push_error(
			"[TaggedShaderController] Local image path is empty."
		)

		return


	# --------------------------------------------------------
	# Convert image to Base64
	# --------------------------------------------------------

	var base64_image := image_to_base64(
		local_image_path
	)

	if base64_image.is_empty():
		return


	# --------------------------------------------------------
	# Create HTTPRequest
	# --------------------------------------------------------

	if is_instance_valid(_upload_request):

		_upload_request.queue_free()

	_upload_request = null


	_upload_request = HTTPRequest.new()

	add_child(_upload_request)


	_upload_request.request_completed.connect(
		_on_upload_completed
	)


	# --------------------------------------------------------
	# JSON DATA
	# --------------------------------------------------------

	var data := {
		"image": base64_image,
		"image_path": local_image_path,
		"shader_parameter": shader_parameter,
		"tag": Tag
	}


	var json_body := JSON.stringify(data)


	# --------------------------------------------------------
	# Headers
	# --------------------------------------------------------

	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Accept: application/json"
	])


	print(
		"[TaggedShaderController] Sending image to Hub..."
	)

	print(
		"Hub URL: ",
		hub_url
	)

	print(
		"Shader Parameter: ",
		shader_parameter
	)


	# --------------------------------------------------------
	# POST
	# --------------------------------------------------------

	var error := _upload_request.request(
		hub_url,
		headers,
		HTTPClient.METHOD_POST,
		json_body
	)


	if error != OK:

		push_error(
			"[TaggedShaderController] HTTP request failed: "
			+ str(error)
		)

		_upload_request.queue_free()
		_upload_request = null


# ============================================================
# UPLOAD RESPONSE
# ============================================================

func _on_upload_completed(
	result: int,
	response_code: int,
	headers: PackedStringArray,
	body: PackedByteArray
) -> void:

	print(
		"[TaggedShaderController] Hub Response"
	)

	print(
		"Result: ",
		result
	)

	print(
		"HTTP Code: ",
		response_code
	)


	if result != HTTPRequest.RESULT_SUCCESS:

		push_error(
			"[TaggedShaderController] Upload failed. Result: "
			+ str(result)
		)

		_cleanup_upload_request()

		return


	if response_code < 200 or response_code >= 300:

		push_error(
			"[TaggedShaderController] Hub returned HTTP error: "
			+ str(response_code)
		)

		if not body.is_empty():

			print(
				"Hub Response: ",
				body.get_string_from_utf8()
			)

		_cleanup_upload_request()

		return


	print(
		"[TaggedShaderController] Image uploaded successfully."
	)


	if not body.is_empty():

		print(
			"Hub Response: ",
			body.get_string_from_utf8()
		)


	_cleanup_upload_request()


# ============================================================
# CLEANUP
# ============================================================

func _cleanup_upload_request() -> void:

	if is_instance_valid(_upload_request):

		_upload_request.queue_free()

	_upload_request = null


# ============================================================
# DOWNLOADED SHADER IMAGE
# ============================================================

func _on_shader_image_download_completed(
	result: int,
	response_code: int,
	headers: PackedStringArray,
	body: PackedByteArray,
	http_request: HTTPRequest,
	param_name: String
) -> void:

	if is_instance_valid(http_request):

		_apply_downloaded_shader_image(
			result,
			response_code,
			headers,
			body,
			param_name
		)

		http_request.queue_free()


# ============================================================
# APPLY DOWNLOADED IMAGE
# ============================================================

func _apply_downloaded_shader_image(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	param_name: String
) -> void:

	if result != HTTPRequest.RESULT_SUCCESS:

		push_error(
			"Shader image download failed. Result: %s"
			% result
		)

		return


	if response_code < 200 or response_code >= 300:

		push_error(
			"Shader image download failed. HTTP status: %s"
			% response_code
		)

		return


	if body.is_empty():

		push_error(
			"Shader image download returned empty data."
		)

		return


	var image := Image.new()

	var error := image.load_png_from_buffer(body)


	if error != OK:
		error = image.load_jpg_from_buffer(body)


	if error != OK:
		error = image.load_webp_from_buffer(body)


	if error != OK:

		push_error(
			"Downloaded file is not a supported image format."
		)

		return


	var texture := ImageTexture.create_from_image(
		image
	)


	_set_shader_texture(
		param_name,
		texture
	)


# ============================================================
# GENERIC SET
# ============================================================

func _set(
	property: StringName,
	value: Variant
) -> bool:

	if property == "texture" and value is Texture2D:

		return true

	return false

# =========================================================
# TOOLBOX - SHADER IMAGE
# =========================================================

# ============================================================
# TOOLBOX - SHADER IMAGE
# ============================================================

func SetShaderImageFromLocalPath(
	param_name: String,
	local_path: String
) -> void:

	if param_name.strip_edges().is_empty():
		push_error("[TaggedShaderController] Shader parameter is empty.")
		return

	if local_path.strip_edges().is_empty():
		push_error("[TaggedShaderController] Local image path is empty.")
		return

	var image_bytes := FileAccess.get_file_as_bytes(local_path)

	if image_bytes.is_empty():
		push_error(
			"[TaggedShaderController] Cannot read image file: "
			+ local_path
		)
		return

	var image := Image.new()
	var error := _load_image_from_bytes(image, image_bytes)

	if error != OK:
		push_error(
			"[TaggedShaderController] Cannot decode image: "
			+ local_path
		)
		return

	var texture := ImageTexture.create_from_image(image)

	if texture == null:
		push_error(
			"[TaggedShaderController] Could not create Texture2D."
		)
		return

	_set_shader_texture(param_name, texture)

	print(
		"[TaggedShaderController] Local image applied: ",
		local_path,
		" -> ",
		param_name
	)


func SetShaderImageFromURL(
	param_name: String,
	image_url: String
) -> void:

	if param_name.strip_edges().is_empty():
		push_error("[TaggedShaderController] Shader parameter is empty.")
		return

	if image_url.strip_edges().is_empty():
		push_error("[TaggedShaderController] Image URL is empty.")
		return

	var http := HTTPRequest.new()
	add_child(http)

	http.request_completed.connect(
		_on_toolbox_image_download_completed.bind(
			http,
			param_name,
			image_url
		)
	)

	print(
		"[TaggedShaderController] Downloading image: ",
		image_url
	)

	var error := http.request(image_url)

	if error != OK:
		push_error(
			"[TaggedShaderController] URL request failed: "
			+ str(error)
		)

		http.queue_free()


func _on_toolbox_image_download_completed(
	result: int,
	response_code: int,
	headers: PackedStringArray,
	body: PackedByteArray,
	http: HTTPRequest,
	param_name: String,
	image_url: String
) -> void:

	if result != HTTPRequest.RESULT_SUCCESS:

		push_error(
			"[TaggedShaderController] Image download failed. Result: "
			+ str(result)
		)

		http.queue_free()
		return


	if response_code < 200 or response_code >= 300:

		push_error(
			"[TaggedShaderController] HTTP Error: "
			+ str(response_code)
		)

		http.queue_free()
		return


	if body.is_empty():

		push_error(
			"[TaggedShaderController] Downloaded image is empty."
		)

		http.queue_free()
		return


	var image := Image.new()

	var error := _load_image_from_bytes(
		image,
		body
	)

	if error != OK:

		push_error(
			"[TaggedShaderController] Could not decode downloaded image: "
			+ image_url
		)

		http.queue_free()
		return


	var texture := ImageTexture.create_from_image(
		image
	)

	if texture == null:

		push_error(
			"[TaggedShaderController] Could not create Texture2D from URL."
		)

		http.queue_free()
		return


	_set_shader_texture(
		param_name,
		texture
	)

	print(
		"[TaggedShaderController] URL image applied: ",
		image_url,
		" -> ",
		param_name
	)

	http.queue_free()


# ============================================================
# IMAGE DECODER
# ============================================================

func _load_image_from_bytes(
	image: Image,
	data: PackedByteArray
) -> Error:

	var error := image.load_png_from_buffer(data)

	if error == OK:
		return OK


	error = image.load_jpg_from_buffer(data)

	if error == OK:
		return OK


	error = image.load_webp_from_buffer(data)

	if error == OK:
		return OK


	error = image.load_tga_from_buffer(data)

	if error == OK:
		return OK


	return error
