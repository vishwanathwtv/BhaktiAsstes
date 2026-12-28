@tool
extends RefCounted

## Lightweight Git CLI wrapper for the Godot Editor "Team Sync" plugin.
## Runs all commands scoped to the project root (ProjectSettings.globalize_path("res://")).


static func get_repo_root() -> String:
	return ProjectSettings.globalize_path("res://").rstrip("/\\")


static func run_git(args: PackedStringArray) -> Dictionary:
	var full_args := PackedStringArray(["-C", get_repo_root()])
	full_args.append_array(args)
	var out := []
	var code := OS.execute("git", full_args, out, true)
	var text := ""
	if out.size() > 0:
		text = str(out[0]).strip_edges()
	return {
		"ok": code == 0,
		"code": code,
		"output": text,
	}


static func run_git_async(args: PackedStringArray, on_done: Callable) -> void:
	WorkerThreadPool.add_task(func() -> void:
		var res := run_git(args)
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
			var res := run_git(args)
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
	var branch_res := run_git(PackedStringArray(["rev-parse", "--abbrev-ref", "HEAD"]))
	var branch := String(branch_res["output"]) if branch_res["ok"] else "master"
	if branch.is_empty() or branch == "HEAD":
		branch = "master"

	var remote_res := run_git(PackedStringArray(["remote", "get-url", "origin"]))
	var remote_url := String(remote_res["output"]) if remote_res["ok"] else ""

	var name_res := run_git(PackedStringArray(["config", "user.name"]))
	var email_res := run_git(PackedStringArray(["config", "user.email"]))

	var ahead := 0
	var behind := 0
	var last_remote_commit := ""
	if not remote_url.is_empty():
		var cnt_res := run_git(PackedStringArray(["rev-list", "--left-right", "--count", "HEAD...origin/%s" % branch]))
		if cnt_res["ok"]:
			var parts := String(cnt_res["output"]).split("\t", false)
			if parts.size() < 2:
				parts = String(cnt_res["output"]).split(" ", false)
			if parts.size() >= 2:
				ahead = int(parts[0])
				behind = int(parts[1])
		var rem_log := run_git(PackedStringArray(["log", "-1", "--format=%h | %an | %ar | %s", "origin/%s" % branch]))
		if rem_log["ok"]:
			last_remote_commit = String(rem_log["output"])

	var status_res := run_git(PackedStringArray(["status", "--porcelain=v1", "-uall"]))
	var files: Array[Dictionary] = []
	if status_res["ok"] and not String(status_res["output"]).is_empty():
		for line in String(status_res["output"]).split("\n", false):
			if line.length() < 4:
				continue
			var xy := line.substr(0, 2)
			var path := line.substr(3).strip_edges()
			if path.begins_with("\"") and path.ends_with("\"") and path.length() >= 2:
				path = path.substr(1, path.length() - 2)
			# Skip LibreOffice temp lock files
			if path.contains(".~lock."):
				continue
			var tag := xy.strip_edges()
			if tag == "??":
				tag = "NEW"
			files.append({
				"code": tag,
				"path": path,
				"is_scene": _is_godot_asset(path),
			})

	var log_res := run_git(PackedStringArray(["log", "-n", "5", "--format=%h | %an | %ar | %s"]))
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


static func _is_godot_asset(path: String) -> bool:
	if path.begins_with("Content/") or path.begins_with("addons/") or path == "project.godot" or path == ".gitignore":
		return true
	var lower := path.to_lower()
	for ext in [".tscn", ".tres", ".gd", ".cs", ".shader", ".gdshader", ".import", ".png", ".jpg", ".svg", ".ttf", ".otf", ".mp3", ".wav", ".csv", ".xls", ".xlsx"]:
		if lower.ends_with(ext):
			return true
	return false

