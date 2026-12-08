extends GutTest
## Phase 3A: every texture the game uses went through tools/texture_bake/print_bake.py,
## matches the look (tools/texture_bake/style_check.py) and is imported lossless with mipmaps
## (10_art_direction.md, The look and texture filtering). Sources live in
## assets/textures/src (ignored by Godot); `python tools/texture_bake/print_bake.py` bakes them.

const DIR: String = "res://assets/textures/"


func test_every_texture_was_baked_and_imported_with_mipmaps() -> void:
	var manifest: Dictionary = {}
	if FileAccess.file_exists(DIR + "baked.json"):
		manifest = JSON.parse_string(FileAccess.get_file_as_string(DIR + "baked.json"))
	var checked: int = 0
	for f: String in DirAccess.get_files_at(DIR):
		if not f.get_extension().to_lower() in ["png", "jpg", "jpeg", "tga", "webp"]:
			continue
		checked += 1
		assert_true(manifest.has(f), "%s skipped the bake: run python tools/texture_bake/print_bake.py" % f)
		if manifest.has(f):
			assert_eq(FileAccess.get_md5(DIR + f), String(manifest[f].md5), "%s changed after its bake" % f)
			var style: Array = manifest[f].get("style", ["never style-checked: rebake it"])
			assert_eq(style.size(), 0, "%s is off style: %s" % [f, "; ".join(style)])
		var imp := ConfigFile.new()
		assert_eq(imp.load(DIR + f + ".import"), OK, "%s isn't imported yet" % f)
		assert_true(bool(imp.get_value("params", "mipmaps/generate", false)), "%s imports without mipmaps" % f)
		assert_eq(int(imp.get_value("params", "compress/mode", -1)), 0, "%s isn't imported lossless" % f)
	for f: String in manifest:
		assert_true(FileAccess.file_exists(DIR + f), "baked.json lists %s but it's gone" % f)
	gut.p("%d textures checked" % checked)
