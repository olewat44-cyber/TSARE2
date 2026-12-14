# AddonImporter.gd
#
# Trainz Addon Importer facade (autoload "AddonImporter").
# Coordinates the pipeline in res://addons/trainz_content_importer/:
#   AddonInspector  -> inspect folders, parse config.txt, classify status
#   DependencyChecker -> verify kuid-table dependencies
#   ImConverter     -> convert .im / textures into res://content
#
# Accessed at runtime via get_node("/root/AddonImporter").

extends Node

const INSPECTOR_PATH = "res://addons/trainz_content_importer/AddonInspector.gd"
const CONVERTER_PATH = "res://addons/trainz_content_importer/ImConverter.gd"
const CHECKER_PATH = "res://addons/trainz_content_importer/DependencyChecker.gd"

signal import_started(source_folder)
signal import_finished(summary)

# Cached script resources (loaded lazily)
var _inspector_script = null
var _converter_script = null
var _checker_script = null

func _inspector():
	if _inspector_script == null:
		_inspector_script = load(INSPECTOR_PATH)
	if _inspector_script != null:
		return _inspector_script.new()
	return null

func _converter():
	if _converter_script == null:
		_converter_script = load(CONVERTER_PATH)
	if _converter_script != null:
		return _converter_script.new()
	return null

func _checker():
	if _checker_script == null:
		_checker_script = load(CHECKER_PATH)
	if _checker_script != null:
		return _checker_script.new()
	return null

# Inspect a single addon folder -> AddonInfo (or null on failure)
func inspect_addon(folder_path):
	var inspector = _inspector()
	if inspector == null:
		return null
	return inspector.inspect(folder_path)

# Inspect every addon subfolder under a parent folder -> Array of AddonInfo
func inspect_folder(parent_folder):
	var inspector = _inspector()
	if inspector == null:
		return []
	return inspector.inspect_folder(parent_folder)

# Convert one inspected addon into dest_root -> Array of results
func convert_addon(info, dest_root):
	var converter = _converter()
	if converter == null:
		return []
	return converter.convert_addon(info, dest_root)

# Check an inspected addon's dependencies against known KUIDs -> report
func check_dependencies(info, known_kuids):
	var checker = _checker()
	if checker == null:
		return null
	return checker.check_addon(info, known_kuids)

# Full pipeline for one addon folder. Returns a summary Dictionary:
# {info, conversion_results, dependency_report, ok}
func import_addon(source_folder, dest_root, known_kuids):
	emit_signal("import_started", source_folder)

	var info = inspect_addon(source_folder)
	if info == null:
		var summary = {"ok": false, "reason": "Inspector unavailable", "info": null,
			"conversion_results": [], "dependency_report": null}
		emit_signal("import_finished", summary)
		return summary

	var conversion_results = convert_addon(info, dest_root)
	var report = check_dependencies(info, known_kuids)

	var ok = true
	if info.compatibility_status == "Unsupported":
		ok = false

	var summary = {
		"ok": ok,
		"info": info,
		"conversion_results": conversion_results,
		"dependency_report": report,
		"status": info.compatibility_status
	}
	emit_signal("import_finished", summary)
	return summary
