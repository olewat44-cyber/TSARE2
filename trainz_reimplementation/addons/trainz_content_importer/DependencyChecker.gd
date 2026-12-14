# DependencyChecker.gd
#
# Verifies an inspected addon's kuid-table dependencies against a set
# of known KUIDs. Without an online KUID registry most dependencies
# cannot be resolved; they are reported as missing (not fatal).
#
# Circular detection: dependencies here are a flat list of KUID
# strings with no graph edges, so no cycles can be detected; the
# circular_deps field is therefore normally empty.

extends Node

class DependencyReport:
	var summary = ""
	var total_deps = 0
	var resolved_deps = []
	var missing_deps = []
	var circular_deps = []

	func has_issues():
		return missing_deps.size() > 0 or circular_deps.size() > 0

func _inner_kuid(dep_str):
	# "<kuid:12345:67890>" -> "12345:67890"; plain strings unchanged.
	var s = dep_str.strip_edges()
	if s.begins_with("<kuid"):
		var start = s.find(":")
		var end = s.find(">")
		if start >= 0 and end > start:
			return s.substr(start + 1, end - start - 1)
	return s

func _dep_string(dep):
	if dep is Dictionary:
		return str(dep.get("kuid", ""))
	return str(dep)

func check_addon(info, known_kuids):
	var report = DependencyReport.new()

	# Normalised known set: raw strings plus inner ids.
	var known = {}
	for k in known_kuids:
		var ks = str(k)
		known[ks] = true
		known[_inner_kuid(ks)] = true

	var deps = info.dependencies
	report.total_deps = deps.size()

	for dep in deps:
		var dep_str = _dep_string(dep)
		var inner = _inner_kuid(dep_str)
		if known.has(dep_str) or known.has(inner):
			report.resolved_deps.append(dep_str)
		else:
			report.missing_deps.append(dep_str)

	if report.total_deps == 0:
		report.summary = "No dependencies declared."
	elif report.missing_deps.size() == 0:
		report.summary = "All %d dependencies resolved." % report.total_deps
	else:
		report.summary = "%d of %d dependencies could not be resolved (offline KUID lookup unavailable)." % [report.missing_deps.size(), report.total_deps]

	return report
