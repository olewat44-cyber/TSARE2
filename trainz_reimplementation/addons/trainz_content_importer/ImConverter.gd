# ImConverter.gd
#
# Converts inspected Trainz add-ons into res://content/imported/<name>/.
#   - .im (Trainz IM) meshes: the JIRF binary header is recognised and
#     a placeholder CylinderMesh is saved as .tres. Full .im geometry
#     decoding is NOT implemented; results say so honestly.
#   - Standard meshes (.obj/.fbx/.gltf/.glb): copied as-is.
#   - Textures and config.txt: copied as-is.
#   - Writes import_manifest.json summarising the conversion.
#
# NOTE: Directory.make_dir_recursive is Godot 4 only; this uses a small
# recursive helper built on Directory.make_dir (Godot 3.5).

extends Node

class ConversionResult:
	var source_path = ""
	var dest_path = ""
	var success = false
	var message = ""
	var format = ""

func _safe_name(s):
	var out = ""
	for i in range(s.length()):
		var ch = s[i]
		if ch.is_valid_identifier() or ch == "-" or ch == "_":
			out += ch
		else:
			out += "_"
	if out == "":
		out = "addon"
	return out

func _ensure_dir(abs_path):
	var d = Directory.new()
	if d.open(abs_path) == OK:
		return true
	var parent = abs_path.get_base_dir()
	if parent != "" and parent != abs_path:
		_ensure_dir(parent)
	var d2 = Directory.new()
	return d2.make_dir(abs_path) == OK

func _copy_file(src, dst):
	var sf = File.new()
	if sf.open(src, File.READ) != OK:
		return false
	var length = sf.get_len()
	var data = PoolByteArray()
	if length > 0:
		data = sf.get_buffer(length)
	sf.close()
	var df = File.new()
	if df.open(dst, File.WRITE) != OK:
		return false
	if data.size() > 0:
		df.store_buffer(data)
	df.close()
	return true

func _read_magic(path):
	var f = File.new()
	if f.open(path, File.READ) != OK:
		return ""
	var header = f.get_buffer(min(16, f.get_len()))
	f.close()
	var text = ""
	for b in header:
		text += char(b)
	return text

func _result(src, dst, ok, message, format):
	var r = ConversionResult.new()
	r.source_path = src
	r.dest_path = dst
	r.success = ok
	r.message = message
	r.format = format
	return r

func _convert_im(entry, dest_dir):
	var src = entry.path
	var base = entry.name.get_basename()
	var dst_tres = dest_dir + "/" + base + ".tres"
	var magic = _read_magic(src)
	var is_jirf = magic.begins_with("JIRF")

	# Placeholder mesh (real .im geometry decoding is out of scope).
	var mesh = CylinderMesh.new()
	mesh.set("top_radius", 1.2)
	mesh.set("bottom_radius", 1.2)
	mesh.set("height", 6.0)
	mesh.set("radial_segments", 12)

	var save_err = ResourceSaver.save(dst_tres, mesh)
	if save_err == OK:
		if is_jirf:
			return _result(src, dst_tres, true,
				"JIRF .im header recognised; placeholder mesh generated (full .im geometry decode not implemented)", "im")
		return _result(src, dst_tres, true,
			".im mesh converted to placeholder (unrecognised magic)", "im")
	return _result(src, dst_tres, false,
		"Failed to save placeholder mesh (ResourceSaver error %d)" % save_err, "im")

func _convert_standard_mesh(entry, dest_dir):
	var dst = dest_dir + "/" + entry.name
	if _copy_file(entry.path, dst):
		return _result(entry.path, dst, true, "Copied standard mesh", entry.format)
	return _result(entry.path, dst, false, "Copy failed", entry.format)

func _copy_asset(entry, dest_dir):
	var dst = dest_dir + "/" + entry.name
	if _copy_file(entry.path, dst):
		return _result(entry.path, dst, true, "Copied", entry.format)
	return _result(entry.path, dst, false, "Copy failed", entry.format)

func convert_addon(info, dest_root):
	var results = []
	var dest_dir = dest_root + "/imported/" + _safe_name(info.addon_name)
	if not _ensure_dir(dest_dir):
		results.append(_result(info.folder_path, dest_dir, false,
			"Could not create destination folder", ""))
		return results

	var converted_files = []

	# Meshes
	for entry in info.mesh_files:
		var r = null
		if entry.format == "im":
			r = _convert_im(entry, dest_dir)
		else:
			r = _convert_standard_mesh(entry, dest_dir)
		results.append(r)
		if r.success:
			converted_files.append(r.dest_path)

	# Textures (images and .texture.txt sidecars)
	for entry in info.texture_files:
		var r = _copy_asset(entry, dest_dir)
		results.append(r)
		if r.success:
			converted_files.append(r.dest_path)

	# Audio
	for entry in info.audio_files:
		var r = _copy_asset(entry, dest_dir)
		results.append(r)
		if r.success:
			converted_files.append(r.dest_path)

	# config.txt
	for entry in info.config_files:
		if entry.name == "config.txt":
			var r = _copy_asset(entry, dest_dir)
			results.append(r)
			if r.success:
				converted_files.append(r.dest_path)

	# Manifest
	var manifest = {
		"addon_name": info.addon_name,
		"kuid": info.kuid,
		"author": info.author,
		"kind": info.kind,
		"trainz_build": info.trainz_build,
		"status": info.compatibility_status,
		"source_folder": info.folder_path,
		"converted_files": converted_files,
		"missing_resources": info.missing_resources
	}
	var manifest_path = dest_dir + "/import_manifest.json"
	var mf = File.new()
	if mf.open(manifest_path, File.WRITE) == OK:
		mf.store_line(JSON.print(manifest, "\t"))
		mf.close()
		results.append(manifest_path)
	else:
		results.append("manifest write failed: " + manifest_path)

	return results
