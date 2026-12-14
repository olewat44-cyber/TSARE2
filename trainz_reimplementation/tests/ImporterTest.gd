# ImporterTest.gd
#
# Standalone test for the Trainz Addon Importer pipeline.
# Run scenes/tests/ImporterTest.tscn directly (F6) to inspect the
# sample add-ons. Prints a report to the console, also writes it to
# user://importer_test_results.txt, then quits.
#
# Uses load().new() (no class_name) for Godot 3.5 robustness.

extends Node

const SAMPLES = "/tmp/kilo2/addon_extract/OBJEK REL"
const INSPECTOR_PATH = "res://addons/trainz_content_importer/AddonInspector.gd"
const CONVERTER_PATH = "res://addons/trainz_content_importer/ImConverter.gd"
const CHECKER_PATH = "res://addons/trainz_content_importer/DependencyChecker.gd"

func _join(arr, sep):
	var text = ""
	for i in range(arr.size()):
		if i > 0:
			text += sep
		text += str(arr[i])
	return text

func _ready():
	var lines = []
	lines.append("===== TRAINZ ADDON IMPORTER TEST =====")
	lines.append("Inspecting folder: " + SAMPLES)

	var inspector = load(INSPECTOR_PATH).new()
	var results = inspector.inspect_folder(SAMPLES)
	lines.append("Found %d add-on package(s)" % results.size())

	if results.size() == 0:
		lines.append("(No add-on folders found - check SAMPLES path / extracted samples.)")

	for info in results:
		lines.append("\n------------------------------")
		lines.append("Addon: " + info.addon_name)
		lines.append("  KUID: " + info.kuid)
		lines.append("  Author: " + info.author)
		lines.append("  Kind: " + info.kind)
		lines.append("  Build: " + info.trainz_build)
		lines.append("  Meshes: %d  Textures: %d  Audio: %d  Config: %d" % [
			info.mesh_files.size(), info.texture_files.size(),
			info.audio_files.size(), info.config_files.size()])
		lines.append("  Status: " + info.compatibility_status)
		lines.append("  Reason: " + info.compatibility_reason)
		lines.append("  Convertible: " + str(info.convertible))
		lines.append("  Missing: " + str(info.missing_resources))
		lines.append("  Deps: %d" % info.dependencies.size())

	if results.size() > 0:
		lines.append("\n===== CONVERSION TEST (first addon) =====")
		var info = results[0]
		var converter = load(CONVERTER_PATH).new()
		var conv_results = converter.convert_addon(info, "res://content")
		lines.append("Conversion results: %d" % conv_results.size())
		for r in conv_results:
			if r is Object:
				lines.append("  %s -> %s success=%s | %s" % [r.source_path, r.dest_path, str(r.success), r.message])
			else:
				lines.append("  manifest: " + str(r))

		lines.append("\n===== DEPENDENCY TEST =====")
		var checker = load(CHECKER_PATH).new()
		var report = checker.check_addon(info, [])
		lines.append("Summary: " + report.summary)
		lines.append("Missing deps: %d" % report.missing_deps.size())
		lines.append("Cycles: %d" % report.circular_deps.size())

	lines.append("\n===== TEST COMPLETE =====")
	var text = _join(lines, "\n")

	# Console output.
	print(text)

	# Persist next to the project (user://) so it survives for inspection.
	var f = File.new()
	if f.open("user://importer_test_results.txt", File.WRITE) == OK:
		f.store_string(text)
		f.close()

	get_tree().quit()
