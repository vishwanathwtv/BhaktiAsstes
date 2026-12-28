@tool
extends RefCounted

## Lightweight Git CLI wrapper for the Godot Editor "Team Sync" plugin.
## Runs all commands scoped to the project root (ProjectSettings.globalize_path("res://")).


static func get_repo_root() -> String:
	return ProjectSettings.globalize_path("res://").rstrip("/\\")


static func run_git(args: PackedStringArray, trim_leading: bool = false) -> Dictionary:
	var full_args := PackedStringArray(["-C", get_repo_root()])
	full_args.append_array(args)
	var out := []
	var code := OS.execute("git", full_args, out, true)
	var text := ""
	if out.size() > 0:
		text = str(out[0]).strip_edges(trim_leading, true)
	return {
		"ok": code == 0,
		"code": code,
		"output": text,
	}


static func run_git_async(args: PackedStringArray, on_done: Callable) -> void:
	WorkerThreadPool.add_task(func() -> void:
		var res := run_git(args, true)
		on_done.call_deferred(res)
	)


static func run_sequence_async(steps: Array, on_done: Callable) -> void:
	## Runs an array of {"label": String, "args": PackedStringArray, "allow_fail": bool} in a worker thread.
	WorkerThreadPool.add_task(func() -> void:
		var logs := PackedStringArray()
		var ok := true
		var last_res := {"ok": true, "code": 0, "output": ""}
		for step in steps:
			var args: PackedStringArray = step["args"]
			var label: String = step.get("label", "git " + " ".join(args))
			var allow_fail: bool = step.get("allow_fail", false)
			var res := run_git(args, true)
			last_res = res
			if not String(res["output"]).is_empty():
				logs.append("[%s]\n%s" % [label, res["output"]])
			else:
				logs.append("[%s] OK" % label)
			if not res["ok"] and not allow_fail:
				ok = false
				break
		on_done.call_deferred({
			"ok": ok,
			"last": last_res,
			"log": "\n".join(logs),
		})
	)


static func inspect_repo() -> Dictionary:
	var branch_res := run_git(PackedStringArray(["rev-parse", "--abbrev-ref", "HEAD"]), true)
	var branch := String(branch_res["output"]) if branch_res["ok"] else "master"
	if branch.is_empty() or branch == "HEAD":
		branch = "master"

	var remote_res := run_git(PackedStringArray(["remote", "get-url", "origin"]), true)
	var remote_url := String(remote_res["output"]) if remote_res["ok"] else ""

	var name_res := run_git(PackedStringArray(["config", "user.name"]), true)
	var email_res := run_git(PackedStringArray(["config", "user.email"]), true)

	var ahead := 0
	var behind := 0
	var last_remote_commit := ""
	if not remote_url.is_empty():
		var cnt_res := run_git(PackedStringArray(["rev-list", "--left-right", "--count", "HEAD...origin/%s" % branch]), true)
		if cnt_res["ok"]:
			var parts := String(cnt_res["output"]).split("\t", false)
			if parts.size() < 2:
				parts = String(cnt_res["output"]).split(" ", false)
			if parts.size() >= 2:
				ahead = int(parts[0])
				behind = int(parts[1])
		var rem_log := run_git(PackedStringArray(["log", "-1", "--format=%h | %an | %ar | %s", "origin/%s" % branch]), true)
		if rem_log["ok"]:
			last_remote_commit = String(rem_log["output"])

	var status_res := run_git(PackedStringArray(["status", "--porcelain=v1", "-uall"]), false)
	var files: Array[Dictionary] = []
	if status_res["ok"] and not String(status_res["output"]).is_empty():
		for raw_line in String(status_res["output"]).split("\n", false):
			var line := raw_line.strip_edges(false, true)
			if line.length() < 4:
				continue
			var xy := line.substr(0, 2)
			var path := line.substr(3).strip_edges()
			if xy.begins_with("R") or xy.begins_with("C"):
				var arrow := path.find(" -> ")
				if arrow != -1:
					path = path.substr(arrow + 4).strip_edges()
			if path.begins_with("\"") and path.ends_with("\"") and path.length() >= 2:
				path = path.substr(1, path.length() - 2)
			# Skip LibreOffice temp lock files
			if path.contains(".~lock."):
				continue
			var tag := xy.strip_edges()
			if tag == "??":
				tag = "NEW"
			var changes := PackedStringArray()
			if tag != "NEW":
				changes = summarize_file_diff(path)
			else:
				changes = PackedStringArray(["New file (not yet committed)"])
			files.append({
				"code": tag,
				"path": path,
				"is_scene": _is_godot_asset(path),
				"changes": changes,
			})

	var log_res := run_git(PackedStringArray(["log", "-n", "5", "--format=%h | %an | %ar | %s"]), true)
	var recent_commits := PackedStringArray()
	if log_res["ok"] and not String(log_res["output"]).is_empty():
		recent_commits = String(log_res["output"]).split("\n", false)

	return {
		"ok": branch_res["ok"],
		"branch": branch,
		"remote_url": remote_url,
		"user_name": String(name_res["output"]) if name_res["ok"] else "",
		"user_email": String(email_res["output"]) if email_res["ok"] else "",
		"ahead": ahead,
		"behind": behind,
		"last_remote_commit": last_remote_commit,
		"files": files,
		"recent_commits": recent_commits,
	}


static func summarize_file_diff(rel_path: String, max_items: int = 12) -> PackedStringArray:
	var diff_res := run_git(PackedStringArray(["diff", "HEAD", "--no-color", "--unified=2", "--", rel_path]), false)
	if not diff_res["ok"] or String(diff_res["output"]).is_empty():
		diff_res = run_git(PackedStringArray(["diff", "--no-color", "--unified=2", "--", rel_path]), false)
	var raw := String(diff_res["output"])
	if raw.is_empty():
		return PackedStringArray()

	var is_tscn := rel_path.to_lower().ends_with(".tscn") or rel_path.to_lower().ends_with(".tres")
	var file_lines := PackedStringArray()
	if is_tscn:
		file_lines = _read_file_lines(get_repo_root() + "/" + rel_path)

	var items := PackedStringArray()
	var current_section := ""
	var new_line_no := 0
	var in_hunk := false
	var lines := raw.split("\n")
	var i := 0
	while i < lines.size():
		var line := lines[i].strip_edges(false, true)
		if line.begins_with("Binary files "):
			items.append("Binary asset modified")
			break
		if line.begins_with("@@ "):
			in_hunk = true
			new_line_no = _parse_hunk_new_start(line)
			if is_tscn and not file_lines.is_empty():
				current_section = _find_enclosing_section(file_lines, new_line_no)
			i += 1
			continue
		if not in_hunk:
			i += 1
			continue

		if line.begins_with(" "):
			var ctx := line.substr(1)
			if is_tscn and ctx.begins_with("["):
				current_section = _format_tscn_section(ctx)
			new_line_no += 1
			i += 1
			continue

		if line.begins_with("\\"):
			i += 1
			continue

		if line.begins_with("-") or line.begins_with("+"):
			var removed: Array[String] = []
			var added: Array[String] = []
			while i < lines.size():
				var cur := lines[i].strip_edges(false, true)
				if cur.begins_with("-") and not cur.begins_with("---"):
					removed.append(cur.substr(1))
					i += 1
				elif cur.begins_with("+") and not cur.begins_with("+++"):
					var body := cur.substr(1)
					added.append(body)
					if is_tscn and body.begins_with("["):
						current_section = _format_tscn_section(body)
					new_line_no += 1
					i += 1
				elif cur.begins_with("\\"):
					i += 1
				else:
					break
			_append_change_block(items, is_tscn, current_section, removed, added)
			continue

		i += 1

	if items.size() > max_items:
		var extra := items.size() - max_items
		var trimmed := PackedStringArray()
		for k in range(max_items):
			trimmed.append(items[k])
		trimmed.append("... (+%d more changes)" % extra)
		return trimmed
	return items


static func _append_change_block(items: PackedStringArray, is_tscn: bool, section: String, removed: Array[String], added: Array[String]) -> void:
	if is_tscn:
		var matched_added := {}
		for r in removed:
			var r_trim := r.strip_edges()
			if r_trim.is_empty():
				continue
			if r_trim.begins_with("[node "):
				items.append("Removed node: %s" % _format_tscn_section(r_trim))
				continue
			var r_eq := r_trim.find(" = ")
			if r_eq != -1:
				var r_key := r_trim.substr(0, r_eq).strip_edges()
				var r_val := r_trim.substr(r_eq + 3).strip_edges()
				var found_idx := -1
				for a_idx in range(added.size()):
					if matched_added.has(a_idx):
						continue
					var a_trim := added[a_idx].strip_edges()
					if a_trim.begins_with(r_key + " = "):
						found_idx = a_idx
						break
				if found_idx != -1:
					matched_added[found_idx] = true
					var a_val := added[found_idx].strip_edges().substr(r_key.length() + 3).strip_edges()
					var prefix := ("%s: " % section) if not section.is_empty() else ""
					items.append("%s%s: %s -> %s" % [prefix, r_key, r_val, a_val])
					continue
			var prefix2 := ("%s: " % section) if not section.is_empty() else ""
			items.append("%s- %s" % [prefix2, r_trim])

		for a_idx in range(added.size()):
			if matched_added.has(a_idx):
				continue
			var a_trim := added[a_idx].strip_edges()
			if a_trim.is_empty():
				continue
			if a_trim.begins_with("[node "):
				items.append("Added node: %s" % _format_tscn_section(a_trim))
			else:
				var prefix3 := ("%s: " % section) if not section.is_empty() else ""
				items.append("%s+ %s" % [prefix3, a_trim])
	else:
		var pair_count := mini(removed.size(), added.size())
		for idx in range(pair_count):
			var r_s := removed[idx].strip_edges()
			var a_s := added[idx].strip_edges()
			if not r_s.is_empty() or not a_s.is_empty():
				items.append("%s -> %s" % [r_s, a_s])
		for idx in range(pair_count, removed.size()):
			var r_only := removed[idx].strip_edges()
			if not r_only.is_empty():
				items.append("- %s" % r_only)
		for idx in range(pair_count, added.size()):
			var a_only := added[idx].strip_edges()
			if not a_only.is_empty():
				items.append("+ %s" % a_only)


static func _read_file_lines(abs_path: String) -> PackedStringArray:
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return PackedStringArray()
	var content := f.get_as_text()
	f.close()
	return content.split("\n")


static func _parse_hunk_new_start(header: String) -> int:
	var plus_idx := header.find("+")
	if plus_idx == -1:
		return 1
	var rest := header.substr(plus_idx + 1)
	var end_idx := rest.find(" ")
	if end_idx != -1:
		rest = rest.substr(0, end_idx)
	var comma_idx := rest.find(",")
	if comma_idx != -1:
		rest = rest.substr(0, comma_idx)
	return maxi(1, int(rest))


static func _find_enclosing_section(file_lines: PackedStringArray, one_based_line: int) -> String:
	var idx := mini(one_based_line - 1, file_lines.size() - 1)
	while idx >= 0:
		var line := file_lines[idx].strip_edges()
		if line.begins_with("["):
			return _format_tscn_section(line)
		idx -= 1
	return ""


static func _format_tscn_section(header_line: String) -> String:
	var name_val := _extract_attr(header_line, "name=\"")
	var type_val := _extract_attr(header_line, "type=\"")
	if not name_val.is_empty() and not type_val.is_empty():
		return "%s (%s)" % [name_val, type_val]
	if not name_val.is_empty():
		return name_val
	var id_val := _extract_attr(header_line, "id=\"")
	if header_line.begins_with("[sub_resource") and not type_val.is_empty():
		return "SubResource %s (%s)" % [id_val, type_val]
	if header_line.begins_with("[gd_scene"):
		return "Scene Root"
	return header_line.trim_prefix("[").trim_suffix("]")


static func _extract_attr(line: String, key_prefix: String) -> String:
	var pos := line.find(key_prefix)
	if pos == -1:
		return ""
	var start := pos + key_prefix.length()
	var end := line.find("\"", start)
	if end == -1:
		return ""
	return line.substr(start, end - start)


static func _is_godot_asset(path: String) -> bool:
	if path.begins_with("Content/") or path.begins_with("addons/") or path == "project.godot" or path == ".gitignore":
		return true
	var lower := path.to_lower()
	for ext in [".tscn", ".tres", ".gd", ".cs", ".shader", ".gdshader", ".import", ".png", ".jpg", ".svg", ".ttf", ".otf", ".mp3", ".wav", ".csv", ".xls", ".xlsx"]:
		if lower.ends_with(ext):
			return true
	return false
