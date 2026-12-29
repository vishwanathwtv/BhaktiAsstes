@tool
extends RefCounted

## Lightweight Git CLI wrapper for the Godot Editor "Team Sync" plugin.
## Runs all commands scoped to the project root (ProjectSettings.globalize_path("res://")).


const PORTABLE_GIT_URL := "https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/MinGit-2.56.1.2-64-bit.zip"
const PORTABLE_GIT_VER := "2.56.1.2-full"

static var _cached_git_exe: String = ""


static func get_repo_root() -> String:
	return ProjectSettings.globalize_path("res://").rstrip("/\\")


static func get_portable_git_dir() -> String:
	return ProjectSettings.globalize_path("user://team_sync_git").rstrip("/\\")


static func clear_git_exe_cache() -> void:
	_cached_git_exe = ""


static func get_git_exe() -> String:
	if not _cached_git_exe.is_empty():
		if _cached_git_exe == "git" or FileAccess.file_exists(_cached_git_exe):
			return _cached_git_exe
		_cached_git_exe = ""

	var portable_dir := get_portable_git_dir()
	var portable := portable_dir + "/cmd/git.exe"
	var ver_file := portable_dir + "/.team_sync_ver"
	if FileAccess.file_exists(portable) and FileAccess.file_exists(ver_file):
		var vf := FileAccess.open(ver_file, FileAccess.READ)
		var vstr := vf.get_as_text().strip_edges() if vf != null else ""
		if vf != null:
			vf.close()
		if vstr == PORTABLE_GIT_VER:
			_cached_git_exe = portable
			return _cached_git_exe

	var bundled := get_repo_root() + "/addons/team_sync/git/cmd/git.exe"
	if FileAccess.file_exists(bundled):
		_cached_git_exe = bundled
		return _cached_git_exe

	var candidates := PackedStringArray([
		"C:/Program Files/Git/cmd/git.exe",
		"C:/Program Files (x86)/Git/cmd/git.exe",
	])
	var local_app := OS.get_environment("LOCALAPPDATA").replace("\\", "/")
	if not local_app.is_empty():
		candidates.append(local_app + "/Programs/Git/cmd/git.exe")
	var user_prof := OS.get_environment("USERPROFILE").replace("\\", "/")
	if not user_prof.is_empty():
		candidates.append(user_prof + "/scoop/apps/git/current/cmd/git.exe")

	for c in candidates:
		if FileAccess.file_exists(c):
			_cached_git_exe = c
			return _cached_git_exe

	var out := []
	if OS.execute("git", PackedStringArray(["--version"]), out, true) == 0:
		_cached_git_exe = "git"
		return _cached_git_exe

	return ""


static func run_git(args: PackedStringArray, trim_leading: bool = false) -> Dictionary:
	var exe := get_git_exe()
	if exe.is_empty():
		return {"ok": false, "code": -1, "output": "Git executable not found."}
	OS.set_environment("GIT_TERMINAL_PROMPT", "0")
	var full_args := PackedStringArray(["-C", get_repo_root()])
	full_args.append_array(args)
	var out := []
	var code := OS.execute(exe, full_args, out, true)
	var text := ""
	if out.size() > 0:
		text = str(out[0]).strip_edges(trim_leading, true)
	return {
		"ok": code == 0,
		"code": code,
		"output": text,
	}


static func run_git_timeout(args: PackedStringArray, timeout_sec: int = 90, trim_leading: bool = true) -> Dictionary:
	var exe := get_git_exe()
	if exe.is_empty():
		return {"ok": false, "code": -1, "output": "Git executable not found."}
	OS.set_environment("GIT_TERMINAL_PROMPT", "0")
	var full_args := PackedStringArray(["-C", get_repo_root()])
	full_args.append_array(args)
	if not OS.has_method(&"execute_with_pipe"):
		return run_git(args, trim_leading)

	var pipe_info: Dictionary = OS.execute_with_pipe(exe, full_args, false)
	var stdio: FileAccess = pipe_info.get("stdio", null)
	var stderr: FileAccess = pipe_info.get("stderr", null)
	var pid := int(pipe_info.get("pid", -1))
	if pid <= 0:
		return {"ok": false, "code": -1, "output": "Could not start git process."}

	var out_bytes := PackedByteArray()
	var err_bytes := PackedByteArray()
	var start_ms := Time.get_ticks_msec()
	var limit_ms := timeout_sec * 1000
	var timed_out := false

	while OS.is_process_running(pid):
		if stdio != null and stdio.get_length() > 0:
			out_bytes.append_array(stdio.get_buffer(stdio.get_length()))
		if stderr != null and stderr.get_length() > 0:
			err_bytes.append_array(stderr.get_buffer(stderr.get_length()))
		if Time.get_ticks_msec() - start_ms > limit_ms:
			timed_out = true
			OS.kill(pid)
			break
		OS.delay_msec(40)

	if stdio != null and stdio.get_length() > 0:
		out_bytes.append_array(stdio.get_buffer(stdio.get_length()))
	if stderr != null and stderr.get_length() > 0:
		err_bytes.append_array(stderr.get_buffer(stderr.get_length()))

	var code := -1 if timed_out else OS.get_process_exit_code(pid)
	var combined := out_bytes.get_string_from_utf8()
	var err_txt := err_bytes.get_string_from_utf8()
	if not err_txt.is_empty():
		combined = (combined + "\n" + err_txt) if not combined.is_empty() else err_txt
	if timed_out:
		combined += "\nTimed out after %d seconds." % timeout_sec
	return {
		"ok": (not timed_out) and code == 0,
		"code": code,
		"timed_out": timed_out,
		"output": combined.strip_edges(trim_leading, true),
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


static func load_shared_config() -> Dictionary:
	var cfg_path := get_repo_root() + "/addons/team_sync/team_sync.json"
	if not FileAccess.file_exists(cfg_path):
		return {}
	var f := FileAccess.open(cfg_path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


static func is_git_installed() -> bool:
	return not get_git_exe().is_empty()


static func extract_portable_git_zip(zip_path: String) -> Dictionary:
	var reader := ZIPReader.new()
	var err := reader.open(zip_path)
	if err != OK:
		return {"ok": false, "error": "ZIP open failed (err %d)" % err}

	var dest_root := get_portable_git_dir()
	var cred_backup := ""
	var cred_path := dest_root + "/.git-credentials"
	if FileAccess.file_exists(cred_path):
		var cf := FileAccess.open(cred_path, FileAccess.READ)
		if cf != null:
			cred_backup = cf.get_as_text()
			cf.close()

	DirAccess.make_dir_recursive_absolute(dest_root)
	var count := 0
	for entry in reader.get_files():
		var norm := entry.replace("\\", "/")
		if norm.contains("..") or norm.begins_with("/") or norm.find(":") != -1:
			continue
		if norm.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(dest_root + "/" + norm.trim_suffix("/"))
			continue
		var target := dest_root + "/" + norm
		var parent := target.get_base_dir()
		if not DirAccess.dir_exists_absolute(parent):
			DirAccess.make_dir_recursive_absolute(parent)
		var data := reader.read_file(entry)
		var f := FileAccess.open(target, FileAccess.WRITE)
		if f == null:
			reader.close()
			return {"ok": false, "error": "Could not write %s" % target}
		f.store_buffer(data)
		f.close()
		count += 1

	reader.close()
	if not cred_backup.is_empty():
		var wf := FileAccess.open(cred_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(cred_backup)
			wf.close()

	var vf := FileAccess.open(dest_root + "/.team_sync_ver", FileAccess.WRITE)
	if vf != null:
		vf.store_string(PORTABLE_GIT_VER)
		vf.close()

	clear_git_exe_cache()
	if not FileAccess.file_exists(dest_root + "/cmd/git.exe"):
		return {"ok": false, "error": "Extracted %d files, but cmd/git.exe missing." % count}
	return {"ok": true, "files": count}


static func has_git_repo() -> bool:
	return DirAccess.dir_exists_absolute(get_repo_root() + "/.git")


static func _extract_host(url: String) -> String:
	var s := url.strip_edges()
	var scheme := s.find("://")
	if scheme != -1:
		s = s.substr(scheme + 3)
	var at := s.find("@")
	if at != -1:
		s = s.substr(at + 1)
	var slash := s.find("/")
	if slash != -1:
		s = s.substr(0, slash)
	return s


static func _make_fallback_email(uname: String) -> String:
	var slug := ""
	for i in range(uname.length()):
		var c := uname[i].to_lower()
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			slug += c
	if slug.is_empty():
		slug = "teammate"
	return slug + "@team.local"


static func save_git_token(url: String, token: String) -> bool:
	var clean_tok := token.strip_edges()
	if clean_tok.is_empty():
		return false
	var host := _extract_host(url)
	if host.is_empty():
		host = "github.com"

	var cred_dir := get_portable_git_dir()
	DirAccess.make_dir_recursive_absolute(cred_dir)
	var cred_file := (cred_dir + "/.git-credentials").replace("\\", "/")

	var lines := PackedStringArray()
	if FileAccess.file_exists(cred_file):
		var rf := FileAccess.open(cred_file, FileAccess.READ)
		if rf != null:
			for old_line in rf.get_as_text().split("\n", false):
				var t := old_line.strip_edges()
				if not t.is_empty() and not t.ends_with("@" + host):
					lines.append(t)
			rf.close()
	lines.append("https://x-access-token:%s@%s" % [clean_tok, host])

	var wf := FileAccess.open(cred_file, FileAccess.WRITE)
	if wf == null:
		return false
	wf.store_string("\n".join(lines) + "\n")
	wf.close()

	var cfg_res := run_git(PackedStringArray(["config", "--local", "credential.helper", "store --file=\"%s\"" % cred_file]), true)
	return cfg_res["ok"]


static func setup_and_link_repo(url: String, default_branch: String, uname: String, uemail: String, token: String = "", step_cb: Callable = Callable()) -> Dictionary:
	var logs := PackedStringArray()
	var ok := true
	if not is_git_installed():
		return {
			"ok": false,
			"status": "no_git",
			"message": "Portable Git ready nahi hai. Dobara Connect click karein.",
			"log": "Git executable not found.",
		}

	if step_cb.is_valid():
		step_cb.call_deferred("Step 1/4: Git repository link ho raha hai...")

	if not has_git_repo():
		var init_res := run_git(PackedStringArray(["init"]), true)
		logs.append("[Initialize Git]\n%s" % (String(init_res["output"]) if not String(init_res["output"]).is_empty() else "OK"))
		if not init_res["ok"]:
			return {"ok": false, "status": "error", "message": "Could not initialize Git.", "log": "\n".join(logs)}
		if not default_branch.is_empty():
			run_git(PackedStringArray(["symbolic-ref", "HEAD", "refs/heads/" + default_branch]), true)

	if not url.is_empty():
		var rem_check := run_git(PackedStringArray(["remote", "get-url", "origin"]), true)
		var rem_args := PackedStringArray(["remote", "set-url", "origin", url]) if rem_check["ok"] else PackedStringArray(["remote", "add", "origin", url])
		var rem_res := run_git(rem_args, true)
		logs.append("[%s]\n%s" % ["Update origin" if rem_check["ok"] else "Add origin", String(rem_res["output"]) if not String(rem_res["output"]).is_empty() else "OK"])
		if not rem_res["ok"]:
			ok = false
		run_git(PackedStringArray(["config", "push.autoSetupRemote", "true"]), true)

	if not uname.is_empty():
		var name_res := run_git(PackedStringArray(["config", "user.name", uname]), true)
		logs.append("[Set user.name]\n%s" % (String(name_res["output"]) if not String(name_res["output"]).is_empty() else "OK"))
		if not name_res["ok"]:
			ok = false

	var effective_email := uemail.strip_edges()
	if effective_email.is_empty() and not uname.is_empty():
		var existing_email := run_git(PackedStringArray(["config", "user.email"]), true)
		if existing_email["ok"] and not String(existing_email["output"]).is_empty():
			effective_email = String(existing_email["output"])
		else:
			effective_email = _make_fallback_email(uname)
	if not effective_email.is_empty():
		var email_res := run_git(PackedStringArray(["config", "user.email", effective_email]), true)
		logs.append("[Set user.email]\n%s" % (String(email_res["output"]) if not String(email_res["output"]).is_empty() else "OK"))
		if not email_res["ok"]:
			ok = false

	if not token.strip_edges().is_empty():
		var saved_tok := save_git_token(url, token)
		logs.append("[Save GitHub Token]\n%s" % ("Saved locally in Godot userdata" if saved_tok else "Could not save token"))

	var target_branch := default_branch if not default_branch.is_empty() else "main"
	if ok and not url.is_empty():
		if step_cb.is_valid():
			step_cb.call_deferred("Step 2/4: GitHub se project data fetch ho raha hai...")
		var fetch_res := run_git_timeout(PackedStringArray(["fetch", "origin", target_branch]), 120, true)
		logs.append("[Fetch origin/%s]\n%s" % [target_branch, String(fetch_res["output"]) if not String(fetch_res["output"]).is_empty() else "OK"])
		if not fetch_res["ok"]:
			var f_err := String(fetch_res["output"]).to_lower()
			var st := "auth_failed" if (f_err.contains("auth") or f_err.contains("403") or f_err.contains("401") or f_err.contains("logon") or f_err.contains("credential")) else "network_error"
			return {
				"ok": false,
				"status": st,
				"message": "GitHub fetch failed (%s). Internet ya GitHub Token check karein." % ("Timed out" if fetch_res.get("timed_out", false) else "Auth/Network"),
				"log": "\n".join(logs),
			}

		var head_res := run_git(PackedStringArray(["rev-parse", "--verify", "HEAD"]), true)
		var need_link: bool = not bool(head_res["ok"])
		if not need_link:
			var has_godot: bool = bool(run_git(PackedStringArray(["cat-file", "-e", "HEAD:project.godot"]), true)["ok"])
			var has_base: bool = bool(run_git(PackedStringArray(["merge-base", "HEAD", "origin/" + target_branch]), true)["ok"])
			if not has_godot and not has_base:
				need_link = true
		if need_link:
			if step_cb.is_valid():
				step_cb.call_deferred("Step 3/4: Local files GitHub se link ho rahi hain...")
			run_git(PackedStringArray(["update-ref", "refs/heads/" + target_branch, "origin/" + target_branch]), true)
			run_git(PackedStringArray(["symbolic-ref", "HEAD", "refs/heads/" + target_branch]), true)
			var gitignore_path := get_repo_root() + "/.gitignore"
			if not FileAccess.file_exists(gitignore_path):
				run_git(PackedStringArray(["checkout", "origin/" + target_branch, "--", ".gitignore"]), true)
			var reset_res := run_git(PackedStringArray(["reset", "--mixed", "HEAD"]), true)
			logs.append("[Link to origin/%s]\n%s" % [target_branch, "Linked to origin/" + target_branch if reset_res["ok"] else String(reset_res["output"])])
			if reset_res["ok"]:
				run_git(PackedStringArray(["branch", "-u", "origin/" + target_branch, target_branch]), true)

		if step_cb.is_valid():
			step_cb.call_deferred("Step 4/4: GitHub Push access verify ho raha hai (browser login aaye to Sign In karein)...")
		# Verify push (write) permission without modifying GitHub (60s timeout)
		var dry_res := run_git_timeout(PackedStringArray(["push", "--dry-run", "origin", target_branch]), 60, true)
		var dry_out := String(dry_res["output"])
		logs.append("[Verify Push Access]\n%s" % (dry_out if not dry_out.is_empty() else "OK"))
		if not dry_res["ok"]:
			var low := dry_out.to_lower()
			if low.contains("403") or low.contains("denied") or low.contains("write access") or low.contains("unable to access") or low.contains("permission"):
				return {
					"ok": false,
					"status": "need_collaborator",
					"message": "Login OK, lekin aapko repo par Push (Write) access nahi mila hai! Repo owner se GitHub Collaborators me apna username add karwayein.",
					"log": "\n".join(logs),
				}
			return {
				"ok": false,
				"status": "auth_failed",
				"message": "GitHub login verify nahi hua (%s). Get Token click karke Token paste karein aur dubara Connect click karein." % ("Timed out" if dry_res.get("timed_out", false) else "Auth needed"),
				"log": "\n".join(logs),
			}

	return {
		"ok": ok,
		"status": "connected",
		"message": "Connected! Pull & Push dono ready hain.",
		"log": "\n".join(logs),
	}


static func abort_unfinished_ops() -> void:
	var git_dir := get_repo_root() + "/.git"
	if DirAccess.dir_exists_absolute(git_dir + "/rebase-merge") or DirAccess.dir_exists_absolute(git_dir + "/rebase-apply"):
		run_git(PackedStringArray(["rebase", "--abort"]), true)
	if FileAccess.file_exists(git_dir + "/MERGE_HEAD"):
		run_git(PackedStringArray(["merge", "--abort"]), true)


static func safe_backup_and_reset_to_remote(branch: String) -> Dictionary:
	abort_unfinished_ops()
	var backup_dir := ProjectSettings.globalize_path("user://team_sync_backup/" + str(Time.get_unix_time_from_system())).rstrip("/\\")
	var backed_up := 0
	var status_res := run_git(PackedStringArray(["status", "--porcelain=v1", "-uall"]), false)
	if status_res["ok"] and not String(status_res["output"]).is_empty():
		var root := get_repo_root()
		for raw_line in String(status_res["output"]).split("\n", false):
			var line := raw_line.strip_edges(false, true)
			if line.length() < 4:
				continue
			var rel := line.substr(3).strip_edges()
			if rel.begins_with("\"") and rel.ends_with("\"") and rel.length() >= 2:
				rel = rel.substr(1, rel.length() - 2)
			var src := root + "/" + rel
			if FileAccess.file_exists(src):
				var dst := backup_dir + "/" + rel
				DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
				var rf := FileAccess.open(src, FileAccess.READ)
				if rf != null:
					var data := rf.get_buffer(rf.get_length())
					rf.close()
					var wf := FileAccess.open(dst, FileAccess.WRITE)
					if wf != null:
						wf.store_buffer(data)
						wf.close()
						backed_up += 1

	var fetch_res := run_git_timeout(PackedStringArray(["fetch", "origin", branch]), 120, true)
	if not fetch_res["ok"]:
		return {"ok": false, "log": "[Fetch failed]\n" + String(fetch_res["output"]), "backup_dir": backup_dir, "backed_up": backed_up}

	run_git(PackedStringArray(["checkout", "-B", branch]), true)
	var reset_res := run_git(PackedStringArray(["reset", "--hard", "origin/" + branch]), true)
	run_git(PackedStringArray(["branch", "-u", "origin/" + branch, branch]), true)
	return {
		"ok": reset_res["ok"],
		"log": "[Sync to origin/%s]\n%s" % [branch, String(reset_res["output"])],
		"backup_dir": backup_dir,
		"backed_up": backed_up,
	}


static func inspect_repo() -> Dictionary:
	var shared := load_shared_config()
	var default_remote := String(shared.get("remote_url", ""))
	var default_branch := String(shared.get("branch", "main"))
	if default_branch.is_empty():
		default_branch = "main"

	var git_ok := is_git_installed()
	var repo_ok := has_git_repo() if git_ok else false

	if not git_ok or not repo_ok:
		return {
			"ok": false,
			"git_installed": git_ok,
			"has_git": repo_ok,
			"branch": default_branch,
			"default_remote_url": default_remote,
			"default_branch": default_branch,
			"remote_url": "",
			"user_name": "",
			"user_email": "",
			"ahead": 0,
			"behind": 0,
			"last_remote_commit": "",
			"files": [],
			"recent_commits": PackedStringArray(),
		}

	var branch_res := run_git(PackedStringArray(["rev-parse", "--abbrev-ref", "HEAD"]), true)
	var branch := String(branch_res["output"]) if branch_res["ok"] else default_branch
	if branch.is_empty() or branch == "HEAD":
		branch = default_branch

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
			if path.contains(".~lock."):
				continue
			var tag := xy.strip_edges()
			if tag == "??":
				tag = "NEW"
			var diff_info := {"changes": [], "is_binary": false}
			if tag != "NEW":
				diff_info = summarize_file_diff(path)
			else:
				diff_info = {
					"changes": [{"id": 0, "text": "New file (not yet committed)", "kind": "add_node", "diff_indices": PackedInt32Array()}],
					"is_binary": false,
				}
			files.append({
				"code": tag,
				"path": path,
				"is_scene": _is_godot_asset(path),
				"changes": diff_info["changes"],
				"is_binary": diff_info["is_binary"],
			})

	var log_res := run_git(PackedStringArray(["log", "-n", "5", "--format=%h | %an | %ar | %s"]), true)
	var recent_commits := PackedStringArray()
	if log_res["ok"] and not String(log_res["output"]).is_empty():
		recent_commits = String(log_res["output"]).split("\n", false)

	return {
		"ok": branch_res["ok"],
		"git_installed": git_ok,
		"has_git": repo_ok,
		"branch": branch,
		"default_remote_url": default_remote,
		"default_branch": default_branch,
		"remote_url": remote_url,
		"user_name": String(name_res["output"]) if name_res["ok"] else "",
		"user_email": String(email_res["output"]) if email_res["ok"] else "",
		"ahead": ahead,
		"behind": behind,
		"last_remote_commit": last_remote_commit,
		"files": files,
		"recent_commits": recent_commits,
	}


static func _clean_diff_text(raw: String) -> String:
	var cleaned := PackedStringArray()
	for line in raw.split("\n"):
		var s := line.strip_edges(false, true)
		if s.begins_with("warning: in the working copy of"):
			continue
		cleaned.append(s)
	return "\n".join(cleaned)


static func _get_raw_diff(rel_path: String) -> String:
	var diff_res := run_git(PackedStringArray(["diff", "HEAD", "--no-color", "--unified=2", "--", rel_path]), false)
	if not diff_res["ok"] or String(diff_res["output"]).is_empty():
		diff_res = run_git(PackedStringArray(["diff", "--no-color", "--unified=2", "--", rel_path]), false)
	return _clean_diff_text(String(diff_res["output"]))


static func summarize_file_diff(rel_path: String, max_items: int = 25) -> Dictionary:
	var raw := _get_raw_diff(rel_path)
	if raw.is_empty():
		return {"changes": [], "is_binary": false}
	var is_tscn := rel_path.to_lower().ends_with(".tscn") or rel_path.to_lower().ends_with(".tres")
	var file_lines := _read_file_lines(get_repo_root() + "/" + rel_path) if is_tscn else PackedStringArray()
	return _parse_diff_to_changes(raw, rel_path, file_lines, max_items)


static func get_incoming_commits(branch: String, limit: int = 10) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if branch.is_empty() or not is_git_installed() or not has_git_repo():
		return result
	var sep := char(31)
	var fmt := "%h" + sep + "%an" + sep + "%ar" + sep + "%s"
	var log_res := run_git(PackedStringArray(["log", "HEAD..origin/%s" % branch, "-n", str(limit), "--format=" + fmt]), true)
	if not log_res["ok"] or String(log_res["output"]).is_empty():
		return result
	for line in String(log_res["output"]).split("\n", false):
		var parts := line.split(sep)
		if parts.size() < 4:
			continue
		var chash := parts[0].strip_edges()
		result.append({
			"hash": chash,
			"author": parts[1].strip_edges(),
			"when": parts[2].strip_edges(),
			"message": parts[3].strip_edges(),
			"details": get_commit_details(chash),
		})
	return result


static func get_commit_history(limit: int = 20, branch: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not is_git_installed() or not has_git_repo():
		return result

	var remote_hashes := {}
	if not branch.is_empty():
		var rlog := run_git(PackedStringArray(["log", "-n", str(limit), "--format=%h", "origin/%s" % branch]), true)
		if rlog["ok"]:
			for h in String(rlog["output"]).split("\n", false):
				remote_hashes[h.strip_edges()] = true

	var sep := char(31)
	var fmt := "%h" + sep + "%an" + sep + "%ae" + sep + "%ar" + sep + "%s"
	var log_res := run_git(PackedStringArray(["log", "--all", "-n", str(limit), "--format=" + fmt]), true)
	if not log_res["ok"] or String(log_res["output"]).is_empty():
		return result

	for line in String(log_res["output"]).split("\n", false):
		var parts := line.split(sep)
		if parts.size() < 5:
			continue
		var chash := parts[0].strip_edges()
		result.append({
			"hash": chash,
			"author": parts[1].strip_edges(),
			"email": parts[2].strip_edges(),
			"when": parts[3].strip_edges(),
			"message": parts[4].strip_edges(),
			"on_remote": remote_hashes.has(chash),
		})
	return result


static func get_commit_details(commit_hash: String) -> Array[Dictionary]:
	var details: Array[Dictionary] = []
	if commit_hash.is_empty():
		return details

	var files_res := run_git(PackedStringArray(["diff-tree", "--no-commit-id", "--name-status", "-r", "--root", commit_hash]), false)
	if not files_res["ok"] or String(files_res["output"]).is_empty():
		return details

	var entries: Array[Dictionary] = []
	for raw_line in String(files_res["output"]).split("\n", false):
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		var tab := line.find("\t")
		if tab == -1:
			continue
		var code := line.substr(0, tab).strip_edges()
		var fpath := line.substr(tab + 1).strip_edges()
		if code.begins_with("R") or code.begins_with("C"):
			var tab2 := fpath.find("\t")
			if tab2 != -1:
				fpath = fpath.substr(tab2 + 1).strip_edges()
		entries.append({"code": code, "path": fpath})

	if entries.size() > 25:
		details.append({
			"code": "BULK",
			"path": "%d files changed in this commit" % entries.size(),
			"changes": [{"id": 0, "text": "Bulk/initial commit — individual file diffs omitted", "kind": "info", "diff_indices": PackedInt32Array()}],
		})
		return details

	for entry in entries:
		var fpath := String(entry["path"])
		var code := String(entry["code"])
		var change_texts: Array[Dictionary] = []
		if code == "A":
			change_texts.append({"id": 0, "text": "Added new file", "kind": "add_node", "diff_indices": PackedInt32Array()})
		elif code == "D":
			change_texts.append({"id": 0, "text": "Deleted file", "kind": "remove_node", "diff_indices": PackedInt32Array()})
		else:
			var show_res := run_git(PackedStringArray(["show", "--no-color", "--unified=2", "--format=", commit_hash, "--", fpath]), false)
			var raw := _clean_diff_text(String(show_res["output"]))
			if not raw.is_empty():
				var is_tscn := fpath.to_lower().ends_with(".tscn") or fpath.to_lower().ends_with(".tres")
				var file_lines := PackedStringArray()
				if is_tscn:
					var blob_res := run_git(PackedStringArray(["show", "%s:%s" % [commit_hash, fpath]]), false)
					if blob_res["ok"]:
						file_lines = String(blob_res["output"]).split("\n")
				var parsed := _parse_diff_to_changes(raw, fpath, file_lines, 15)
				change_texts = parsed["changes"]
		details.append({
			"code": code,
			"path": fpath,
			"changes": change_texts,
		})
	return details


static func _parse_diff_to_changes(raw: String, rel_path: String, file_lines: PackedStringArray, max_items: int = 25) -> Dictionary:
	if raw.is_empty():
		return {"changes": [], "is_binary": false}

	var is_tscn := rel_path.to_lower().ends_with(".tscn") or rel_path.to_lower().ends_with(".tres")
	var old_ext_map := {}
	var new_ext_map := {}
	if is_tscn:
		if not file_lines.is_empty():
			_collect_ext_resources(file_lines, new_ext_map)
		_collect_ext_resources_from_diff(raw, old_ext_map, new_ext_map)

	var changes: Array[Dictionary] = []
	var current_section := ""
	var new_line_no := 0
	var in_hunk := false
	var lines := raw.split("\n")
	var i := 0
	while i < lines.size():
		var line := lines[i]
		if line.begins_with("Binary files "):
			changes.append({
				"id": changes.size(),
				"text": "Binary asset modified",
				"kind": "info",
				"diff_indices": PackedInt32Array(),
			})
			return {"changes": changes, "is_binary": true}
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
			var removed: Array[Dictionary] = []
			var added: Array[Dictionary] = []
			while i < lines.size():
				var cur := lines[i]
				if cur.begins_with("-") and not cur.begins_with("---"):
					removed.append({"text": cur.substr(1), "idx": i})
					i += 1
				elif cur.begins_with("+") and not cur.begins_with("+++"):
					var body := cur.substr(1)
					added.append({"text": body, "idx": i})
					if is_tscn and body.begins_with("["):
						current_section = _format_tscn_section(body)
					new_line_no += 1
					i += 1
				elif cur.begins_with("\\"):
					i += 1
				else:
					break
			_append_change_block(changes, is_tscn, current_section, removed, added, old_ext_map, new_ext_map)
			continue

		i += 1

	if changes.size() > max_items:
		var trimmed: Array[Dictionary] = []
		for k in range(max_items):
			trimmed.append(changes[k])
		trimmed.append({
			"id": -1,
			"text": "... (+%d more changes)" % (changes.size() - max_items),
			"kind": "info",
			"diff_indices": PackedInt32Array(),
		})
		return {"changes": trimmed, "is_binary": false}

	return {"changes": changes, "is_binary": false}


static func stage_selected_changes(rel_path: String, selected_diff_indices: PackedInt32Array) -> Dictionary:
	## Applies a line-level partial patch to Git's index for `rel_path` containing ONLY `selected_diff_indices`
	## (plus any [ext_resource] lines referenced by those selected lines in .tscn files).
	var raw := _get_raw_diff(rel_path)
	if raw.is_empty():
		return {"ok": false, "code": 1, "output": "No diff found for %s" % rel_path}

	var wanted := {}
	for idx in selected_diff_indices:
		wanted[int(idx)] = true

	var lines := raw.split("\n")
	var is_tscn := rel_path.to_lower().ends_with(".tscn") or rel_path.to_lower().ends_with(".tres")
	var needed_ext_ids := {}
	if is_tscn:
		for idx in wanted.keys():
			if idx >= 0 and idx < lines.size():
				_collect_referenced_ext_ids(lines[idx], needed_ext_ids)

	var header_lines := PackedStringArray()
	var hunks := []
	var cur_hunk := []
	var cur_old_start := 1
	var cur_new_start := 1
	var in_hunk := false

	for i in range(lines.size()):
		var line := lines[i]
		if line.begins_with("@@ "):
			if in_hunk and not cur_hunk.is_empty():
				hunks.append({"old_start": cur_old_start, "new_start": cur_new_start, "lines": cur_hunk})
			in_hunk = true
			cur_old_start = _parse_hunk_old_start(line)
			cur_new_start = _parse_hunk_new_start(line)
			cur_hunk = []
			continue
		if not in_hunk:
			if not line.is_empty():
				header_lines.append(line)
			continue
		if line.is_empty() and i == lines.size() - 1:
			continue

		if line.begins_with(" ") or line.begins_with("\\"):
			cur_hunk.append(line)
		elif line.begins_with("-") or line.begins_with("+"):
			var keep := wanted.has(i)
			if not keep and is_tscn:
				var body := line.substr(1).strip_edges()
				if body.begins_with("[ext_resource "):
					var eid := _extract_attr(body, " id=\"")
					if not eid.is_empty() and needed_ext_ids.has(eid):
						keep = true
			if keep:
				cur_hunk.append(line)
			elif line.begins_with("-"):
				# Unselected deletion -> preserve as context
				cur_hunk.append(" " + line.substr(1))
			# Unselected addition -> omit from patch

	if in_hunk and not cur_hunk.is_empty():
		hunks.append({"old_start": cur_old_start, "new_start": cur_new_start, "lines": cur_hunk})

	var patch_lines := PackedStringArray()
	patch_lines.append_array(header_lines)
	var has_any_change := false
	for h in hunks:
		var h_lines: Array = h["lines"]
		var old_cnt := 0
		var new_cnt := 0
		var h_changed := false
		for hl in h_lines:
			var s := String(hl)
			if s.begins_with(" "):
				old_cnt += 1
				new_cnt += 1
			elif s.begins_with("-"):
				old_cnt += 1
				h_changed = true
			elif s.begins_with("+"):
				new_cnt += 1
				h_changed = true
		if not h_changed:
			continue
		has_any_change = true
		patch_lines.append("@@ -%d,%d +%d,%d @@" % [int(h["old_start"]), old_cnt, int(h["new_start"]), new_cnt])
		for hl in h_lines:
			patch_lines.append(String(hl))

	if not has_any_change:
		return {"ok": false, "code": 1, "output": "No selected hunks to stage."}

	var patch_path := get_repo_root() + "/.git/team_sync_partial.patch"
	var f := FileAccess.open(patch_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "code": 1, "output": "Could not write temp patch file."}
	f.store_string("\n".join(patch_lines) + "\n")
	f.close()

	var apply_res := run_git(PackedStringArray(["apply", "--cached", "--whitespace=nowarn", patch_path]), true)
	DirAccess.remove_absolute(patch_path)
	return apply_res


static func _append_change_block(
	changes: Array[Dictionary],
	is_tscn: bool,
	section: String,
	removed: Array[Dictionary],
	added: Array[Dictionary],
	old_ext_map: Dictionary,
	new_ext_map: Dictionary
) -> void:
	if is_tscn:
		var matched_added := {}
		for r_item in removed:
			var r_trim := String(r_item["text"]).strip_edges()
			var r_idx := int(r_item["idx"])
			if r_trim.is_empty():
				continue
			if r_trim.begins_with("[ext_resource ") or r_trim.begins_with("[gd_scene") or r_trim.begins_with("[sub_resource "):
				continue
			if r_trim.begins_with("[node "):
				changes.append({
					"id": changes.size(),
					"text": "Removed node: %s" % _format_tscn_section(r_trim),
					"kind": "remove_node",
					"diff_indices": PackedInt32Array([r_idx]),
				})
				continue

			var r_eq := r_trim.find(" = ")
			if r_eq != -1:
				var r_key := r_trim.substr(0, r_eq).strip_edges()
				var r_val := r_trim.substr(r_eq + 3).strip_edges()
				var found_idx := -1
				for a_i in range(added.size()):
					if matched_added.has(a_i):
						continue
					var a_trim := String(added[a_i]["text"]).strip_edges()
					if a_trim.begins_with(r_key + " = "):
						found_idx = a_i
						break
				if found_idx != -1:
					matched_added[found_idx] = true
					var a_item: Dictionary = added[found_idx]
					var a_idx := int(a_item["idx"])
					var a_val := String(a_item["text"]).strip_edges().substr(r_key.length() + 3).strip_edges()
					if _is_tscn_pair_noise(r_key, r_val, a_val, old_ext_map, new_ext_map):
						continue
					var disp_old := _format_tscn_value(r_val, old_ext_map)
					var disp_new := _format_tscn_value(a_val, new_ext_map)
					if disp_old == disp_new:
						continue
					var prefix := ("%s: " % section) if not section.is_empty() else ""
					changes.append({
						"id": changes.size(),
						"text": "%s%s: %s -> %s" % [prefix, _format_prop_key(r_key), disp_old, disp_new],
						"kind": "edit",
						"diff_indices": PackedInt32Array([r_idx, a_idx]),
					})
					continue
			if _is_tscn_single_noise(r_trim):
				continue
			var prefix2 := ("%s: " % section) if not section.is_empty() else ""
			changes.append({
				"id": changes.size(),
				"text": "%s- %s" % [prefix2, r_trim],
				"kind": "edit",
				"diff_indices": PackedInt32Array([r_idx]),
			})

		for a_i in range(added.size()):
			if matched_added.has(a_i):
				continue
			var a_item: Dictionary = added[a_i]
			var a_trim := String(a_item["text"]).strip_edges()
			var a_idx := int(a_item["idx"])
			if a_trim.is_empty():
				continue
			if a_trim.begins_with("[ext_resource ") or a_trim.begins_with("[gd_scene") or a_trim.begins_with("[sub_resource "):
				continue
			if a_trim.begins_with("[node "):
				changes.append({
					"id": changes.size(),
					"text": "Added node: %s" % _format_tscn_section(a_trim),
					"kind": "add_node",
					"diff_indices": PackedInt32Array([a_idx]),
				})
				continue
			if _is_tscn_single_noise(a_trim):
				continue
			var prefix3 := ("%s: " % section) if not section.is_empty() else ""
			changes.append({
				"id": changes.size(),
				"text": "%s+ %s" % [prefix3, _format_tscn_prop_line(a_trim, new_ext_map)],
				"kind": "edit",
				"diff_indices": PackedInt32Array([a_idx]),
			})
	else:
		var pair_count := mini(removed.size(), added.size())
		for idx in range(pair_count):
			var r_s := String(removed[idx]["text"]).strip_edges()
			var a_s := String(added[idx]["text"]).strip_edges()
			var r_i := int(removed[idx]["idx"])
			var a_i := int(added[idx]["idx"])
			if not r_s.is_empty() or not a_s.is_empty():
				changes.append({
					"id": changes.size(),
					"text": "%s -> %s" % [r_s, a_s],
					"kind": "edit",
					"diff_indices": PackedInt32Array([r_i, a_i]),
				})
		for idx in range(pair_count, removed.size()):
			var r_only := String(removed[idx]["text"]).strip_edges()
			if not r_only.is_empty():
				changes.append({
					"id": changes.size(),
					"text": "- %s" % r_only,
					"kind": "edit",
					"diff_indices": PackedInt32Array([int(removed[idx]["idx"])]),
				})
		for idx in range(pair_count, added.size()):
			var a_only := String(added[idx]["text"]).strip_edges()
			if not a_only.is_empty():
				changes.append({
					"id": changes.size(),
					"text": "+ %s" % a_only,
					"kind": "edit",
					"diff_indices": PackedInt32Array([int(added[idx]["idx"])]),
				})


static func _is_tscn_single_noise(trimmed_line: String) -> bool:
	if trimmed_line.begins_with("language = "):
		return true
	if trimmed_line.begins_with("metadata/"):
		return true
	if trimmed_line.begins_with("unique_id = "):
		return true
	if trimmed_line.begins_with("uid = "):
		return true
	return false


static func _strip_typed_array_wrapper(val: String) -> String:
	if val.begins_with("Array[") and val.ends_with(")"):
		var open_p := val.find("](")
		if open_p != -1:
			return val.substr(open_p + 2, val.length() - open_p - 3)
	return val


static func _is_tscn_pair_noise(key: String, old_val: String, new_val: String, old_ext: Dictionary, new_ext: Dictionary) -> bool:
	if key.begins_with("metadata/"):
		return true
	if old_val.is_valid_float() and new_val.is_valid_float():
		if absf(old_val.to_float() - new_val.to_float()) < 0.001:
			return true
	var d_old := _strip_typed_array_wrapper(_format_tscn_value(old_val, old_ext))
	var d_new := _strip_typed_array_wrapper(_format_tscn_value(new_val, new_ext))
	if d_old == d_new:
		return true
	return false


static func _format_prop_key(key: String) -> String:
	if key.begins_with("shader_parameter/"):
		return key.substr("shader_parameter/".length())
	return key


static func _format_tscn_prop_line(line: String, ext_map: Dictionary) -> String:
	var eq := line.find(" = ")
	if eq == -1:
		return line
	var k := _format_prop_key(line.substr(0, eq).strip_edges())
	var v := _format_tscn_value(line.substr(eq + 3).strip_edges(), ext_map)
	return "%s = %s" % [k, v]


static func _format_tscn_value(val: String, ext_map: Dictionary) -> String:
	if val.begins_with("ExtResource(\"") and val.ends_with("\")"):
		var eid := val.substr(13, val.length() - 15)
		if ext_map.has(eid):
			return String(ext_map[eid])
	return val


static func _collect_ext_resources(file_lines: PackedStringArray, out_map: Dictionary) -> void:
	for raw_line in file_lines:
		var line := raw_line.strip_edges()
		if line.begins_with("[ext_resource "):
			var eid := _extract_attr(line, " id=\"")
			var rpath := _extract_attr(line, "path=\"")
			if not eid.is_empty() and not rpath.is_empty():
				out_map[eid] = rpath.get_file()
		elif line.begins_with("[node ") or line.begins_with("[sub_resource "):
			break


static func _collect_ext_resources_from_diff(raw_diff: String, old_map: Dictionary, new_map: Dictionary) -> void:
	for raw_line in raw_diff.split("\n"):
		var line := raw_line.strip_edges(false, true)
		if line.begins_with("-") and not line.begins_with("---"):
			var body := line.substr(1).strip_edges()
			if body.begins_with("[ext_resource "):
				var eid := _extract_attr(body, " id=\"")
				var rpath := _extract_attr(body, "path=\"")
				if not eid.is_empty() and not rpath.is_empty():
					old_map[eid] = rpath.get_file()
		elif line.begins_with("+") and not line.begins_with("+++"):
			var body2 := line.substr(1).strip_edges()
			if body2.begins_with("[ext_resource "):
				var eid2 := _extract_attr(body2, " id=\"")
				var rpath2 := _extract_attr(body2, "path=\"")
				if not eid2.is_empty() and not rpath2.is_empty():
					new_map[eid2] = rpath2.get_file()
	# Also mirror unchanged ext_resources from new_map into old_map if missing
	for k in new_map.keys():
		if not old_map.has(k):
			old_map[k] = new_map[k]


static func _collect_referenced_ext_ids(line: String, out_ids: Dictionary) -> void:
	var pos := 0
	while true:
		var found := line.find("ExtResource(\"", pos)
		if found == -1:
			break
		var start := found + 13
		var end := line.find("\")", start)
		if end == -1:
			break
		out_ids[line.substr(start, end - start)] = true
		pos = end + 2


static func _read_file_lines(abs_path: String) -> PackedStringArray:
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return PackedStringArray()
	var content := f.get_as_text()
	f.close()
	return content.split("\n")


static func _parse_hunk_old_start(header: String) -> int:
	var minus_idx := header.find("-")
	if minus_idx == -1:
		return 1
	var rest := header.substr(minus_idx + 1)
	var end_idx := rest.find(" ")
	if end_idx != -1:
		rest = rest.substr(0, end_idx)
	var comma_idx := rest.find(",")
	if comma_idx != -1:
		rest = rest.substr(0, comma_idx)
	return maxi(1, int(rest))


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
	var id_val := _extract_attr(header_line, " id=\"")
	if header_line.begins_with("[sub_resource") and not type_val.is_empty():
		return "%s (%s)" % [id_val, type_val]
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
