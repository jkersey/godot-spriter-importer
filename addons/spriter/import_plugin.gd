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
	# Guard: file readable
	var file := FileAccess.open(source_file, FileAccess.READ)
	if file == null:
		push_error("Spriter Importer: Cannot open file: %s" % source_file)
		return ERR_FILE_CANT_OPEN

	var json_text := file.get_as_text()
	file.close()

	# Guard: valid JSON
	var json := JSON.new()
	var parse_error := json.parse(json_text)
	if parse_error != OK:
		push_error("Spriter Importer: Invalid JSON in %s — line %d: %s" % [
			source_file, json.get_error_line(), json.get_error_message()
		])
		return ERR_PARSE_ERROR

	var data: Dictionary = json.get_data()

	# Guard: required top-level keys present
	for key in ["frames", "meta"]:
		if not data.has(key):
			push_error("Spriter Importer: Missing required key '%s' in %s" % [key, source_file])
			return ERR_PARSE_ERROR

	var frames: Dictionary = data["frames"]
	var meta: Dictionary = data["meta"]

	if not meta.has("frameTags") or not meta.has("image"):
		push_error("Spriter Importer: Missing 'frameTags' or 'image' in meta of %s" % source_file)
		return ERR_PARSE_ERROR

	var frame_tags: Array = meta["frameTags"]

	# Guard: PNG exists on disk
	var png_path := source_file.get_base_dir().path_join(meta["image"])
	if not FileAccess.file_exists(png_path):
		push_error("Spriter Importer: PNG not found: %s" % png_path)
		return ERR_FILE_NOT_FOUND

	# load() depends on the PNG having been imported first. On a fresh project import,
	# Godot may process .jssn before the paired .png is ready, causing load() to return
	# null. If that happens, re-importing the .jssn file manually will resolve it.
	var texture := load(png_path) as Texture2D
	if texture == null:
		push_error("Spriter Importer: Could not load texture %s" % png_path)
		return ERR_FILE_CANT_READ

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
		if duration_ms <= 0.0:
			# Fallback to 10 FPS — prevents division-by-zero; malformed frame duration in source data
			push_warning("Spriter Importer: Frame has duration_ms <= 0 in %s, defaulting to 100ms (10 FPS)" % source_file)
			duration_ms = 100.0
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
