@tool
extends EditorImportPlugin


func _get_importer_name() -> String:
	return "spriter.spriteframes"


func _get_visible_name() -> String:
	return "SpriteFrames"


func _get_recognized_extensions() -> PackedStringArray:
	return ["jssn"]


func _get_save_extension() -> String:
	return "res"


func _get_resource_type() -> String:
	return "SpriteFrames"


func _get_preset_count() -> int:
	return 1


func _get_preset_name(preset_index: int) -> String:
	return "Default"


func _get_import_options(path: String, preset_index: int) -> Array[Dictionary]:
	return []


func _get_option_visibility(path: String, option_name: StringName, options: Dictionary) -> bool:
	return true


func _import(source_file: String, save_path: String, options: Dictionary, platform_variants: Array[String], gen_files: Array[String]) -> Error:
	var json_text := FileAccess.get_file_as_string(source_file)
	if json_text.is_empty():
		printerr("Spriter: could not read ", source_file)
		return FAILED

	var json := JSON.new()
	var parse_error := json.parse(json_text)
	if parse_error != OK:
		printerr("Spriter: JSON parse error in ", source_file, ": ", json.get_error_message())
		return FAILED

	var data: Dictionary = json.get_data()
	if not data.has("frames") or not data.has("meta"):
		printerr("Spriter: missing 'frames' or 'meta' key in ", source_file)
		return FAILED

	var frames: Dictionary = data["frames"]
	var meta: Dictionary = data["meta"]

	if not meta.has("frameTags") or not meta.has("image"):
		printerr("Spriter: missing 'frameTags' or 'image' in meta of ", source_file)
		return FAILED

	var frame_tags: Array = meta["frameTags"]

	# load() depends on the PNG having been imported first. On a fresh project import,
	# Godot may process .jssn before the paired .png is ready, causing load() to return
	# null. If that happens, re-importing the .jssn file manually will resolve it.
	var png_path := source_file.get_base_dir().path_join(meta["image"])
	var texture := load(png_path) as Texture2D
	if texture == null:
		printerr("Spriter: could not load texture ", png_path)
		return FAILED

	var sprite_frames := SpriteFrames.new()
	sprite_frames.remove_animation("default")

	# frames.keys() order matches frame insertion order. BlenderSpriter (Python 3.7+)
	# preserves dict insertion order, and Godot 4's JSON parser preserves it too.
	# Both ends of the pipeline are controlled, so this ordering assumption is safe.
	var frame_keys := frames.keys()

	for tag in frame_tags:
		var anim_name: String = tag["name"]
		var from_idx: int = tag["from"]
		var to_idx: int = tag["to"]

		# FPS is derived from the first frame's duration. BlenderSpriter outputs uniform
		# duration across all frames in an animation, so sampling the first is sufficient.
		var first_key: String = frame_keys[from_idx]
		var duration_ms: float = frames[first_key]["duration"]
		var fps := 1000.0 / duration_ms

		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_speed(anim_name, fps)
		sprite_frames.set_animation_loop(anim_name, true)

		for i in range(from_idx, to_idx + 1):
			var frame_key: String = frame_keys[i]
			var rect: Dictionary = frames[frame_key]["frame"]

			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(rect["x"], rect["y"], rect["w"], rect["h"])

			sprite_frames.add_frame(anim_name, atlas)

	return ResourceSaver.save(sprite_frames, save_path + ".res")
