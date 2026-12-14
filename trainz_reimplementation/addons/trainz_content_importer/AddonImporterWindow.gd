# AddonImporterWindow.gd
#
# GUI for the Trainz Addon Importer (extends Control, Godot 3.5).
# Pick a folder containing add-on subfolders, Inspect to classify
# them, then Import All to convert into res://content/imported/.
# Uses the AddonImporter autoload for the actual pipeline.

extends Control

var _path_edit = null
var _output = null
var _status_label = null
var _file_dialog = null

var _results = []
var _importer = null

func _ready():
	set("anchor_right", 1.0)
	set("anchor_bottom", 1.0)
	_importer = get_node("/root/AddonImporter")
	_build()
	_log("Enter the path of a folder containing Trainz add-on subfolders,\nthen press Inspect.")

func _build():
	# Dim background.
	var dim = ColorRect.new()
	dim.set("color", Color(0, 0, 0, 0.6))
	dim.set("anchor_right", 1.0)
	dim.set("anchor_bottom", 1.0)
	add_child(dim)

	var center = CenterContainer.new()
	center.set("anchor_right", 1.0)
	center.set("anchor_bottom", 1.0)
	add_child(center)

	var panel = PanelContainer.new()
	panel.set("custom_minimum_size", Vector2(780, 540))
	center.add_child(panel)

	var vbox = VBoxContainer.new()
	panel.add_child(vbox)

	var title = Label.new()
	title.set("text", "Trainz Addon Importer")
	vbox.add_child(title)

	# Path row.
	var path_row = HBoxContainer.new()
	vbox.add_child(path_row)

	_path_edit = LineEdit.new()
	_path_edit.set("placeholder_text", "Folder containing add-on subfolders...")
	_path_edit.set("size_flags_horizontal", Control.SIZE_EXPAND_FILL)
	path_row.add_child(_path_edit)

	var browse_btn = Button.new()
	browse_btn.set("text", "Browse...")
	browse_btn.connect("pressed", self, "_on_browse")
	path_row.add_child(browse_btn)

	_file_dialog = FileDialog.new()
	_file_dialog.set("mode", FileDialog.MODE_OPEN_DIR)
	_file_dialog.set("access", FileDialog.ACCESS_FILESYSTEM)
	_file_dialog.connect("dir_selected", self, "_on_dir_selected")
	add_child(_file_dialog)

	# Action row.
	var btn_row = HBoxContainer.new()
	vbox.add_child(btn_row)

	var inspect_btn = Button.new()
	inspect_btn.set("text", "Inspect")
	inspect_btn.set("custom_minimum_size", Vector2(140, 36))
	inspect_btn.connect("pressed", self, "_on_inspect")
	btn_row.add_child(inspect_btn)

	var import_btn = Button.new()
	import_btn.set("text", "Import All")
	import_btn.set("custom_minimum_size", Vector2(140, 36))
	import_btn.connect("pressed", self, "_on_import")
	btn_row.add_child(import_btn)

	var close_btn = Button.new()
	close_btn.set("text", "Close")
	close_btn.set("custom_minimum_size", Vector2(100, 36))
	close_btn.connect("pressed", self, "_on_close")
	btn_row.add_child(close_btn)

	_status_label = Label.new()
	_status_label.set("text", "Ready.")
	vbox.add_child(_status_label)

	# Output (scrollable).
	var scroll = ScrollContainer.new()
	scroll.set("size_flags_vertical", Control.SIZE_EXPAND_FILL)
	scroll.set("custom_minimum_size", Vector2(0, 260))
	vbox.add_child(scroll)

	_output = RichTextLabel.new()
	_output.set("bbcode_enabled", false)
	_output.set("size_flags_horizontal", Control.SIZE_EXPAND_FILL)
	_output.set("size_flags_vertical", Control.SIZE_EXPAND_FILL)
	scroll.add_child(_output)

func _log(text):
	if _output != null:
		_output.set("text", text)

func _set_status(text):
	if _status_label != null:
		_status_label.set("text", text)

func _on_browse():
	_file_dialog.popup_centered()

func _on_dir_selected(dir):
	_path_edit.set("text", dir)

func _on_close():
	queue_free()

func _folder_path():
	if _path_edit != null:
		return _path_edit.get("text").strip_edges()
	return ""

func _on_inspect():
	var folder = _folder_path()
	if folder == "":
		_set_status("Please enter a folder path first.")
		return
	if _importer == null:
		_set_status("AddonImporter autoload unavailable.")
		return

	_set_status("Inspecting...")
	_results = _importer.inspect_folder(folder)

	var lines = []
	lines.append("Found %d add-on package(s) in:\n%s\n" % [_results.size(), folder])
	for info in _results:
		lines.append("------------------------------")
		lines.append("Addon: " + info.addon_name)
		lines.append("  KUID: " + info.kuid + " | Author: " + info.author)
		lines.append("  Kind: " + info.kind + " | Build: " + info.trainz_build)
		lines.append("  Meshes: %d | Textures: %d | Audio: %d" % [info.mesh_files.size(), info.texture_files.size(), info.audio_files.size()])
		lines.append("  Status: " + info.compatibility_status)
		lines.append("  Reason: " + info.compatibility_reason)
		lines.append("  Convertible: " + str(info.convertible))
		lines.append("  Missing resources: %d | Dependencies: %d" % [info.missing_resources.size(), info.dependencies.size()])

	_log(_join(lines, "\n"))
	_set_status("Inspection complete. %d package(s)." % _results.size())

func _on_import():
	if _results.size() == 0:
		# Inspect first if needed.
		_on_inspect()
		if _results.size() == 0:
			_set_status("Nothing to import (no packages inspected).")
			return

	_set_status("Importing...")
	var lines = []
	lines.append("Importing %d package(s) into res://content/imported/\n" % _results.size())
	for info in _results:
		lines.append("------------------------------")
		lines.append("Addon: " + info.addon_name + "  [" + info.compatibility_status + "]")
		var conv_results = _importer.convert_addon(info, "res://content")
		for r in conv_results:
			if r is Object and r.has_method("get"):
				lines.append("  %s -> %s  success=%s | %s" % [r.source_path, r.dest_path, str(r.success), r.message])
			else:
				lines.append("  manifest: " + str(r))
		var report = _importer.check_dependencies(info, [])
		if report != null:
			lines.append("  Dependencies: " + report.summary)

	_log(_join(lines, "\n"))
	_set_status("Import complete.")

func _join(arr, sep):
	var text = ""
	for i in range(arr.size()):
		if i > 0:
			text += sep
		text += str(arr[i])
	return text
