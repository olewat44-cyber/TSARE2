# AddonInspector.gd
#
# Inspects a Trainz add-on folder and produces an AddonInfo report:
#   - Addon name, author, category
#   - KUID, trainz-build, kind
#   - File formats present (meshes, textures, configs, audio)
#   - Dependencies (kuid-table)
#   - Missing resources
#   - Compatibility status (Fully / Partially / Requires conversion /
#     Unsupported / Missing dependencies)
#
# Supported (verified) formats: config.txt, .texture.txt, .jpg, .png,
# .tga, .wav, .ogg
# Partially supported: .im (Trainz Interchange Model - JIRF binary,
# header decoded, geometry not fully parsed)
#
# NOTE: Directory.open() returns Error.OK (= 0) on success; the checks
# below compare against OK explicitly (never `if not dir.open(...)`).

extends Node

# Compatibility status constants
const STATUS_FULLY = "Fully compatible"
const STATUS_PARTIAL = "Partially compatible"
const STATUS_CONVERSION = "Requires conversion"
const STATUS_UNSUPPORTED = "Unsupported"
const STATUS_MISSING_DEPS = "Missing dependencies"

# Recognized file extensions (get_extension() returns no leading dot)
var texture_exts = ["jpg", "jpeg", "png", "tga"]
var mesh_exts = ["im", "obj", "fbx", "gltf", "glb"]
var audio_exts = ["wav", "ogg"]
var config_exts = ["txt"]

# Result structure
class AddonInfo:
	var folder_path = ""
	var addon_name = ""
	var author = ""
	var organization = ""
	var kuid = ""
	var trainz_build = ""
	var kind = ""              # track, scenery, locomotive, etc.
	var category_class = ""
	var category_region = ""
	var category_era = ""
	var description = ""
	var license = ""
	var contact_email = ""
	var contact_website = ""

	var mesh_files = []        # [{name, path, size, format}]
	var texture_files = []     # [{name, path, size, format, config}]
	var audio_files = []       # [{name, path, size, format}]
	var config_files = []      # [{name, path}]
	var other_files = []       # [{name, path, size, format}]

	var dependencies = []       # [{kuid, resolved: bool}]
	var missing_resources = []  # [filename]
	var mesh_references = []    # mesh names referenced in config.txt

	var compatibility_status = "Unsupported"
	var compatibility_reason = ""
	var convertible = false

func inspect(folder_path):
	var info = AddonInfo.new()
	info.folder_path = folder_path
	info.addon_name = folder_path.get_file().strip_edges()

	var dir = Directory.new()
	if dir.open(folder_path) != OK:
		info.compatibility_status = STATUS_UNSUPPORTED
		info.compatibility_reason = "Cannot open folder"
		return info

	dir.list_dir_begin(true)
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var full = folder_path + "/" + file_name
			var ext = file_name.get_extension().to_lower()
			_categorize_file(info, file_name, full, ext)
		file_name = dir.get_next()
	dir.list_dir_end()

	# Parse config.txt if present
	var config_path = folder_path + "/" + "config.txt"
	var f_check = File.new()
	if f_check.open(config_path, File.READ) == OK:
		f_check.close()
		_parse_config(info, config_path)

	# Resolve mesh references against actual files
	_resolve_meshes(info)

	# Check dependencies (kuid-table) - mark unresolved
	_check_dependencies(info)

	# Determine compatibility status
	_determine_status(info)

	return info

func _categorize_file(info, name, path, ext):
	var size = 0
	var f = File.new()
	if f.open(path, File.READ) == OK:
		size = f.get_len()
		f.close()

	var entry = {"name": name, "path": path, "size": size, "format": ext}

	if name.to_lower().ends_with(".texture.txt"):
		info.texture_files.append(entry)
	elif ext in texture_exts:
		info.texture_files.append(entry)
	elif ext in mesh_exts:
		info.mesh_files.append(entry)
	elif ext in audio_exts:
		info.audio_files.append(entry)
	elif ext == "txt" and name == "config.txt":
		info.config_files.append(entry)
	elif ext == "txt":
		info.config_files.append(entry)
	else:
		info.other_files.append(entry)

func _parse_config(info, path):
	var f = File.new()
	if f.open(path, File.READ) != OK:
		return
	var text = f.get_as_text()
	f.close()

	# Simple key-value parser (Trainz config.txt format)
	var lines = text.split("\n")

	for line in lines:
		line = line.strip_edges()
		if line == "":
			continue
		if line.begins_with("//"):
			continue
		if line == "{" or line == "}":
			continue

		# key value (split on first whitespace run)
		var parts = line.split(" ", false, 1)
		if parts.size() >= 2:
			var key = parts[0].strip_edges()
			var val = parts[1].strip_edges()
			# strip surrounding quotes
			if val.length() >= 2 and val[0] == '"' and val[val.length() - 1] == '"':
				val = val.substr(1, val.length() - 2)

			match key:
				"username":
					info.addon_name = val
				"author":
					info.author = val
				"organisation":
					info.organization = val
				"kuid":
					info.kuid = val
				"trainz-build":
					info.trainz_build = val
				"kind":
					info.kind = val
				"category-class":
					info.category_class = val
				"category-region":
					info.category_region = val
				"category-era":
					info.category_era = val
				"description":
					info.description = val
				"license":
					info.license = val
				"contact-email":
					info.contact_email = val
				"contact-website":
					info.contact_website = val
				"mesh":
					info.mesh_references.append(val)

	# Parse kuid-table dependencies
	_parse_kuid_table(text, info)

func _parse_kuid_table(text, info):
	# Find kuid-table { ... } block and extract <kuid:...> references
	var idx = text.find("kuid-table")
	if idx < 0:
		return
	var block = text.substr(idx)
	var start = block.find("{")
	var end = block.find("}")
	if start < 0 or end < 0 or end < start:
		return
	var inner = block.substr(start + 1, end - start - 1)
	# Find all <kuid:...>
	var pattern = RegEx.new()
	pattern.compile("<kuid[^>]*>")
	var matches = pattern.search_all(inner)
	for m in matches:
		var kuid_str = m.get_string()
		info.dependencies.append({"kuid": kuid_str, "resolved": false})

func _resolve_meshes(info):
	# Check each mesh reference exists as a file in the folder
	for ref in info.mesh_references:
		var found = false
		for m in info.mesh_files:
			if m.name == ref or m.name == ref.get_file():
				found = true
				break
		if not found:
			info.missing_resources.append(ref)

func _check_dependencies(info):
	# Dependencies are KUIDs; without a KUID registry we mark all as
	# unresolved (a real implementation would query a KUID database).
	for dep in info.dependencies:
		dep["resolved"] = false
		info.missing_resources.append("dependency: " + dep["kuid"])

func _determine_status(info):
	info.convertible = true

	# Must have a config.txt to be meaningful
	if info.config_files.size() == 0:
		info.compatibility_status = STATUS_UNSUPPORTED
		info.compatibility_reason = "No config.txt found - not a valid Trainz addon"
		info.convertible = false
		return

	# Must have at least a mesh or texture to be importable as a 3D asset
	if info.mesh_files.size() == 0 and info.texture_files.size() == 0:
		info.compatibility_status = STATUS_UNSUPPORTED
		info.compatibility_reason = "No mesh or texture files found"
		info.convertible = false
		return

	# Unresolved dependencies?
	var unresolved = 0
	for dep in info.dependencies:
		if not dep["resolved"]:
			unresolved += 1

	# Missing mesh resources (referenced but not present; excludes deps)
	var missing_meshes = 0
	for res in info.missing_resources:
		if not res.begins_with("dependency:"):
			missing_meshes += 1

	if unresolved > 0 and missing_meshes > 0:
		info.compatibility_status = STATUS_MISSING_DEPS
		info.compatibility_reason = "Missing %d dependencies and %d mesh resources" % [unresolved, missing_meshes]
		info.convertible = false
		return

	if missing_meshes > 0:
		info.compatibility_status = STATUS_PARTIAL
		info.compatibility_reason = "%d referenced mesh(es) not found in folder" % missing_meshes
		return

	if unresolved > 0:
		info.compatibility_status = STATUS_PARTIAL
		info.compatibility_reason = "%d dependency(ies) cannot be verified (offline)" % unresolved
		return

	# Check mesh format support (formats have no leading dot)
	var has_im = false
	var has_std_mesh = false
	for m in info.mesh_files:
		if m.format == "im":
			has_im = true
		elif m.format in ["obj", "fbx", "gltf", "glb"]:
			has_std_mesh = true

	if has_im and not has_std_mesh:
		info.compatibility_status = STATUS_CONVERSION
		info.compatibility_reason = "Contains .im (Trainz IM) mesh - requires conversion pipeline"
		info.convertible = true
	elif has_std_mesh:
		info.compatibility_status = STATUS_FULLY
		info.compatibility_reason = "Standard mesh format detected - directly importable"
	else:
		info.compatibility_status = STATUS_PARTIAL
		info.compatibility_reason = "Textures present but no importable mesh"

# ---- Batch inspect a folder of addons ----

func inspect_folder(parent_folder):
	var results = []
	var dir = Directory.new()
	if dir.open(parent_folder) != OK:
		return results
	dir.list_dir_begin(true)  # skip navigation entries
	var name = dir.get_next()
	while name != "":
		var full = parent_folder + "/" + name
		if dir.current_is_dir():
			results.append(inspect(full))
		name = dir.get_next()
	dir.list_dir_end()
	return results
