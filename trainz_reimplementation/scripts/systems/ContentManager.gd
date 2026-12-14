# ContentManager.gd
#
# Content index manager (autoload "ContentManager").
# Maintains a browse index of imported content categories (locomotives,
# rolling stock, track, scenery, ...) and scans res://content on boot.
#
# Accessed at runtime via get_node("/root/ContentManager").

extends Node

# categories: { "locomotive": [asset, ...], "scenery": [...], ... }
var categories = {}

# Flat list of all registered assets
var all_assets = []

signal content_scanned(count)
signal asset_registered(asset)

func _ready():
	_scan_content_folder()

# ---- Category management ----

func register_category(cat):
	if not categories.has(cat):
		categories[cat] = []

func register_asset(cat, asset):
	register_category(cat)
	categories[cat].append(asset)
	all_assets.append(asset)
	emit_signal("asset_registered", asset)

func get_category(cat):
	if categories.has(cat):
		return categories[cat]
	return []

func get_categories():
	return categories.keys()

func get_all_assets():
	return all_assets

func asset_count():
	return all_assets.size()

func clear():
	categories.clear()
	all_assets.clear()

# ---- Folder scanning ----

func _scan_content_folder():
	# Scan res://content for imported assets and build the browse index
	var root = "res://content"
	var dir = Directory.new()
	if dir.open(root) != OK:
		return
	_scan_recursive(dir, root, "")
	emit_signal("content_scanned", all_assets.size())

func _scan_recursive(dir, path, category):
	dir.list_dir_begin()
	var name = dir.get_next()
	while name != "":
		if name != "." and name != "..":
			var full = path + "/" + name
			if dir.current_is_dir():
				var cat = category
				if cat == "":
					cat = name
				_scan_recursive(dir, full, cat)
			else:
				# Register files under their folder category (or "misc").
				var cat = category
				if cat == "":
					cat = "misc"
				register_asset(cat, {"name": name, "path": full, "category": cat})
		name = dir.get_next()
	dir.list_dir_end()
