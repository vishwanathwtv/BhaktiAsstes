@tool
extends VBoxContainer

const GitRunner := preload("res://addons/team_sync/git_runner.gd")

var _plugin: EditorPlugin
var _busy: bool = false
var _repo_info: Dictionary = {}
var _file_checks: Array[Dictionary] = []

# UI controls
var _branch_lbl: Label
var _sync_badge: Label
var _remote_lbl: Label
var _settings_btn: Button
var _refresh_btn: Button
var _settings_panel: PanelContainer
var _remote_edit: LineEdit
var _name_edit: LineEdit
var _email_edit: LineEdit
var _files_header_lbl: Label
var _filter_chk: CheckButton
var _files_box: VBoxContainer
var _commit_edit: LineEdit
var _submit_btn: Button
var _check_btn: Button
var _pull_btn: Button
var _log_box: RichTextLabel
var _remote_info_lbl: Label
var _initial_log_shown: bool = false


func setup(plugin: EditorPlugin) -> void:
	_plugin = plugin


func _ready() -> void:
	name = "Team Sync"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 6)
	_build_ui()
	call_deferred("refresh_status")


func _build_ui() -> void:
	# 1. Top Header Bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	add_child(top)

	var title := Label.new()
	title.text = "Team Sync (Git)"
	title.add_theme_font_size_override(&"font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	_refresh_btn = Button.new()
	_refresh_btn.text = "Refresh"
	_refresh_btn.tooltip_text = "Refresh changed files & Git status"
	_refresh_btn.pressed.connect(refresh_status)
	top.add_child(_refresh_btn)

	_settings_btn = Button.new()
	_settings_btn.text = "Setup"
	_settings_btn.toggle_mode = true
	_settings_btn.tooltip_text = "Configure GitHub/GitLab repo URL & Git user identity"
	_settings_btn.toggled.connect(func(on: bool) -> void:
		if _settings_panel:
			_settings_panel.visible = on
	)
	top.add_child(_settings_btn)

	# 2. Branch & Remote Status Row
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override(&"separation", 8)
	add_child(status_row)

	_branch_lbl = Label.new()
	_branch_lbl.text = "Branch: ..."
	_branch_lbl.modulate = Color(0.75, 0.88, 1.0)
	status_row.add_child(_branch_lbl)

	_sync_badge = Label.new()
	_sync_badge.text = ""
	_sync_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sync_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(_sync_badge)

	_remote_lbl = Label.new()
	_remote_lbl.text = "Remote: checking..."
	_remote_lbl.clip_text = true
	_remote_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_remote_lbl.modulate = Color(0.78, 0.78, 0.84)
	add_child(_remote_lbl)

	# 3. Collapsible Setup Panel (GitHub / GitLab URL + Name/Email)
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	add_child(_settings_panel)

	var s_vbox := VBoxContainer.new()
	s_vbox.add_theme_constant_override(&"separation", 5)
	_settings_panel.add_child(s_vbox)

	var s_hdr := Label.new()
	s_hdr.text = "GitHub / GitLab Repository Setup"
	s_hdr.modulate = Color(1.0, 0.82, 0.45)
	s_vbox.add_child(s_hdr)

	_remote_edit = LineEdit.new()
	_remote_edit.placeholder_text = "https://github.com/username/repo.git"
	s_vbox.add_child(_remote_edit)

	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override(&"separation", 4)
	s_vbox.add_child(id_row)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Your Name"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_row.add_child(_name_edit)

	_email_edit = LineEdit.new()
	_email_edit.placeholder_text = "your@email.com"
	_email_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_row.add_child(_email_edit)

	var save_cfg_btn := Button.new()
	save_cfg_btn.text = "Save Repo & Identity"
	save_cfg_btn.pressed.connect(_on_save_config_pressed)
	s_vbox.add_child(save_cfg_btn)

	add_child(HSeparator.new())

	# 4. Receiver Bar (Check Updates + Pull & Auto-Reload Open Scenes)
	var recv_hdr := Label.new()
	recv_hdr.text = "Get Teammate Updates (Pull)"
	recv_hdr.modulate = Color(0.62, 0.94, 0.72)
	add_child(recv_hdr)

	_remote_info_lbl = Label.new()
	_remote_info_lbl.text = "Click 'Check Updates' to see new commits."
	_remote_info_lbl.clip_text = true
	_remote_info_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_remote_info_lbl.modulate = Color(0.76, 0.82, 0.9)
	add_child(_remote_info_lbl)

	var pull_row := HBoxContainer.new()
	pull_row.add_theme_constant_override(&"separation", 6)
	add_child(pull_row)

	_check_btn = Button.new()
	_check_btn.text = "Check Updates"
	_check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_check_btn.pressed.connect(_on_check_updates_pressed)
	pull_row.add_child(_check_btn)

	_pull_btn = Button.new()
	_pull_btn.text = "Pull / Get Updates"
	_pull_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pull_btn.modulate = Color(0.65, 1.0, 0.75)
	_pull_btn.pressed.connect(_on_pull_updates_pressed)
	pull_row.add_child(_pull_btn)

	add_child(HSeparator.new())

	# 5. Changed Files Section (Sender)
	var files_bar := HBoxContainer.new()
	files_bar.add_theme_constant_override(&"separation", 4)
	add_child(files_bar)

	_files_header_lbl = Label.new()
	_files_header_lbl.text = "Edited Files (0)"
	_files_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	files_bar.add_child(_files_header_lbl)

	_filter_chk = CheckButton.new()
	_filter_chk.text = "Godot Only"
	_filter_chk.button_pressed = true
	_filter_chk.tooltip_text = "Show only Godot scenes, scripts, addons & modified tracked files"
	_filter_chk.toggled.connect(func(_on: bool) -> void: refresh_status())
	files_bar.add_child(_filter_chk)

	var btn_scenes := Button.new()
	btn_scenes.text = "Scenes"
	btn_scenes.tooltip_text = "Select only .tscn / .tres / script / Content files"
	btn_scenes.pressed.connect(func() -> void: _select_preset("scenes"))
	files_bar.add_child(btn_scenes)

	var btn_content := Button.new()
	btn_content.text = "All Godot"
	btn_content.tooltip_text = "Check all visible Godot files"
	btn_content.pressed.connect(func() -> void: _select_preset("content"))
	files_bar.add_child(btn_content)

	var btn_none := Button.new()
	btn_none.text = "None"
	btn_none.pressed.connect(func() -> void: _select_preset("none"))
	files_bar.add_child(btn_none)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 210)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	_files_box = VBoxContainer.new()
	_files_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_files_box.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_files_box)

	# 6. Commit & Submit (Push) Section
	_commit_edit = LineEdit.new()
	_commit_edit.placeholder_text = "Commit message (e.g. Updated FF_BowlingCard layout)"
	add_child(_commit_edit)

	_submit_btn = Button.new()
	_submit_btn.text = "Commit & Submit (Push)"
	_submit_btn.custom_minimum_size = Vector2(0, 34)
	_submit_btn.modulate = Color(1.0, 0.78, 0.45)
	_submit_btn.pressed.connect(_on_commit_and_submit_pressed)
	add_child(_submit_btn)

	add_child(HSeparator.new())

	# 7. Output / Recent Activity Log
	var log_hdr := Label.new()
	log_hdr.text = "Sync Log & Recent Commits"
	log_hdr.modulate = Color(0.75, 0.80, 0.90)
	add_child(log_hdr)

	_log_box = RichTextLabel.new()
	_log_box.custom_minimum_size = Vector2(0, 130)
	_log_box.bbcode_enabled = true
	_log_box.scroll_following = true
	_log_box.selection_enabled = true
	add_child(_log_box)


func _set_busy(busy: bool, msg: String = "") -> void:
	_busy = busy
	if _refresh_btn: _refresh_btn.disabled = busy
	if _submit_btn: _submit_btn.disabled = busy
	if _check_btn: _check_btn.disabled = busy
	if _pull_btn: _pull_btn.disabled = busy
	if not msg.is_empty():
		_append_log(msg)


func _append_log(text: String) -> void:
	if _log_box == null:
		return
	_log_box.append_text(text + "\n")


func refresh_status() -> void:
	if _busy:
		return
	_repo_info = GitRunner.inspect_repo()
	var branch := String(_repo_info.get("branch", "master"))
	var remote := String(_repo_info.get("remote_url", ""))
	var ahead := int(_repo_info.get("ahead", 0))
	var behind := int(_repo_info.get("behind", 0))

	_branch_lbl.text = "Branch: %s" % branch
	if remote.is_empty():
		_remote_lbl.text = "Remote: Not set (click Setup to add GitHub/GitLab URL)"
		_remote_lbl.modulate = Color(1.0, 0.58, 0.45)
		_sync_badge.text = "No Remote"
		_sync_badge.modulate = Color(1.0, 0.58, 0.45)
		if not _settings_panel.visible:
			_settings_btn.button_pressed = true
	else:
		_remote_lbl.text = "Origin: %s" % remote
		_remote_lbl.modulate = Color(0.72, 0.92, 0.78)
		_sync_badge.text = "Push:%d | Pull:%d" % [ahead, behind]
		_sync_badge.modulate = Color(0.65, 1.0, 0.75) if behind > 0 else Color(0.78, 0.86, 1.0)

	if _remote_edit.text.is_empty() and not remote.is_empty():
		_remote_edit.text = remote
	if _name_edit.text.is_empty():
		_name_edit.text = String(_repo_info.get("user_name", ""))
	if _email_edit.text.is_empty():
		_email_edit.text = String(_repo_info.get("user_email", ""))

	var rem_commit := String(_repo_info.get("last_remote_commit", ""))
	if not rem_commit.is_empty():
		_remote_info_lbl.text = "Latest remote: %s" % rem_commit
	elif remote.is_empty():
		_remote_info_lbl.text = "Add GitHub/GitLab URL in Setup first."

	# Rebuild file checkboxes preserving prior checked states when possible
	var prev_states := {}
	for entry in _file_checks:
		var cb: CheckBox = entry["cb"]
		if is_instance_valid(cb):
			prev_states[entry["path"]] = cb.button_pressed

	for c in _files_box.get_children():
		c.queue_free()
	_file_checks.clear()

	var files: Array = _repo_info.get("files", [])
	var godot_only := _filter_chk != null and _filter_chk.button_pressed
	var visible_files: Array[Dictionary] = []
	for f in files:
		var is_scene := bool(f["is_scene"])
		var code := String(f["code"])
		# In Godot Only mode, keep Godot assets + any already-tracked M/D changes; skip huge unrelated untracked dirs
		if godot_only and not is_scene and code == "NEW":
			continue
		visible_files.append(f)

	# Sort: .tscn/.gd in Content/ & team_sync first, then modified tracked files, then addons/godot_mcp last
	visible_files.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := String(a["path"])
		var pb := String(b["path"])
		var ra := _sort_rank(pa, String(a["code"]))
		var rb := _sort_rank(pb, String(b["code"]))
		if ra != rb:
			return ra < rb
		return pa < pb
	)

	var shown_cap := mini(visible_files.size(), 200)
	var hidden_count := files.size() - visible_files.size()
	if hidden_count > 0:
		_files_header_lbl.text = "Godot Files (%d) [%d other hidden]" % [visible_files.size(), hidden_count]
	else:
		_files_header_lbl.text = "Edited Files (%d)" % visible_files.size()

	for idx in range(shown_cap):
		var f: Dictionary = visible_files[idx]
		var path := String(f["path"])
		var code := String(f["code"])
		var is_scene := bool(f["is_scene"])
		var changes: PackedStringArray = f.get("changes", PackedStringArray())

		var item_box := VBoxContainer.new()
		item_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_box.add_theme_constant_override(&"separation", 2)
		_files_box.add_child(item_box)

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		item_box.add_child(row)

		var cb := CheckBox.new()
		cb.button_pressed = prev_states.get(path, _sort_rank(path, code) <= 3)
		cb.text = "[%s] %s" % [code, path]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.clip_text = true
		cb.tooltip_text = path
		if code == "D":
			cb.modulate = Color(1.0, 0.55, 0.55)
		elif code == "NEW":
			cb.modulate = Color(0.62, 0.96, 0.72)
		elif is_scene:
			cb.modulate = Color(1.0, 0.88, 0.58)
		else:
			cb.modulate = Color(0.75, 0.78, 0.85)
		row.add_child(cb)

		if not changes.is_empty():
			var diff_margin := MarginContainer.new()
			diff_margin.add_theme_constant_override(&"margin_left", 24)
			diff_margin.add_theme_constant_override(&"margin_bottom", 4)
			item_box.add_child(diff_margin)

			var diff_vbox := VBoxContainer.new()
			diff_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			diff_vbox.add_theme_constant_override(&"separation", 1)
			diff_margin.add_child(diff_vbox)

			for ch in changes:
				var ch_lbl := Label.new()
				ch_lbl.text = "• " + ch
				ch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ch_lbl.add_theme_font_size_override(&"font_size", 11)
				if ch.begins_with("Added node:"):
					ch_lbl.modulate = Color(0.62, 0.96, 0.72)
				elif ch.begins_with("Removed node:"):
					ch_lbl.modulate = Color(1.0, 0.58, 0.58)
				else:
					ch_lbl.modulate = Color(0.78, 0.88, 1.0)
				diff_vbox.add_child(ch_lbl)

		_file_checks.append({"path": path, "cb": cb, "is_scene": is_scene})

	if visible_files.size() > shown_cap:
		var more_lbl := Label.new()
		more_lbl.text = "... %d more files not listed" % (visible_files.size() - shown_cap)
		more_lbl.modulate = Color(0.65, 0.68, 0.75)
		_files_box.add_child(more_lbl)

	if not _initial_log_shown:
		_initial_log_shown = true
		var commits: PackedStringArray = _repo_info.get("recent_commits", PackedStringArray())
		if not commits.is_empty():
			_append_log("[color=#99bbff]Recent commits:[/color]")
			for c_line in commits:
				_append_log("  • " + c_line)

	# Auto-suggest commit message from active edited scene if empty
	if _commit_edit.text.is_empty():
		var active_scene := EditorInterface.get_edited_scene_root()
		if active_scene and not active_scene.scene_file_path.is_empty():
			_commit_edit.placeholder_text = "Update %s" % active_scene.scene_file_path.get_file()


func _sort_rank(path: String, code: String) -> int:
	if path.begins_with("Content/Maps/") and path.ends_with(".tscn"):
		return 0
	if path.begins_with("Content/"):
		return 1
	if path.begins_with("addons/team_sync/") or path == "project.godot" or path == ".gitignore":
		return 2
	if code != "NEW":
		return 3
	if path.begins_with("addons/godot_mcp/"):
		return 5
	return 4


func _select_preset(mode: String) -> void:
	for entry in _file_checks:
		var cb: CheckBox = entry["cb"]
		if not is_instance_valid(cb):
			continue
		var p := String(entry["path"])
		if mode == "all":
			cb.button_pressed = true
		elif mode == "none":
			cb.button_pressed = false
		elif mode == "scenes":
			cb.button_pressed = p.begins_with("Content/") or p.begins_with("addons/team_sync/") or p == "project.godot" or p == ".gitignore"
		elif mode == "content":
			cb.button_pressed = bool(entry["is_scene"])


func _on_save_config_pressed() -> void:
	var url := _remote_edit.text.strip_edges()
	var uname := _name_edit.text.strip_edges()
	var uemail := _email_edit.text.strip_edges()
	var steps: Array = []

	if not url.is_empty():
		var existing := String(_repo_info.get("remote_url", ""))
		if existing.is_empty():
			steps.append({"label": "Add origin", "args": PackedStringArray(["remote", "add", "origin", url])})
		else:
			steps.append({"label": "Update origin", "args": PackedStringArray(["remote", "set-url", "origin", url])})
		steps.append({"label": "Auto upstream", "args": PackedStringArray(["config", "push.autoSetupRemote", "true"])})
	if not uname.is_empty():
		steps.append({"label": "Set user.name", "args": PackedStringArray(["config", "user.name", uname])})
	if not uemail.is_empty():
		steps.append({"label": "Set user.email", "args": PackedStringArray(["config", "user.email", uemail])})

	if steps.is_empty():
		_append_log("[color=yellow]Enter Remote URL or Name/Email first.[/color]")
		return

	_set_busy(true, "[color=#88ccff]Saving Git configuration...[/color]")
	GitRunner.run_sequence_async(steps, func(res: Dictionary) -> void:
		_set_busy(false)
		_append_log(String(res["log"]))
		if res["ok"]:
			_append_log("[color=#66ee88]Configuration saved![/color]")
			_settings_btn.button_pressed = false
		refresh_status()
	)


func _on_commit_and_submit_pressed() -> void:
	if _busy:
		return
	# Save all open Godot scenes before committing so .tscn edits are flushed to disk
	EditorInterface.save_all_scenes()
	refresh_status()

	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_append_log("[color=red]Remote not configured! Open 'Setup' and paste your GitHub/GitLab repo URL.[/color]")
		_settings_btn.button_pressed = true
		return

	if String(_repo_info.get("user_name", "")).is_empty() or String(_repo_info.get("user_email", "")).is_empty():
		_append_log("[color=red]Set your Name and Email in 'Setup' before committing.[/color]")
		_settings_btn.button_pressed = true
		return

	var selected := PackedStringArray()
	for entry in _file_checks:
		var cb: CheckBox = entry["cb"]
		if is_instance_valid(cb) and cb.button_pressed:
			selected.append(String(entry["path"]))

	var ahead := int(_repo_info.get("ahead", 0))
	if selected.is_empty() and ahead == 0:
		_append_log("[color=yellow]Nothing checked to commit or push.[/color]")
		return

	var msg := _commit_edit.text.strip_edges()
	if msg.is_empty():
		msg = _commit_edit.placeholder_text
	if msg.is_empty():
		msg = "Update Godot scenes"

	var branch := String(_repo_info.get("branch", "master"))
	var steps: Array = []
	if not selected.is_empty():
		var add_args := PackedStringArray(["add", "--"])
		add_args.append_array(selected)
		steps.append({"label": "Stage %d file(s)" % selected.size(), "args": add_args})
		steps.append({"label": "Commit", "args": PackedStringArray(["commit", "-m", msg])})

	# Pull rebase first if remote branch already exists so push won't reject
	steps.append({"label": "Sync remote changes", "args": PackedStringArray(["pull", "--rebase", "--autostash", "origin", branch]), "allow_fail": true})
	steps.append({"label": "Push to origin/%s" % branch, "args": PackedStringArray(["push", "-u", "origin", branch])})

	_set_busy(true, "[color=#ffcc66]Committing & submitting to origin/%s...[/color]" % branch)
	GitRunner.run_sequence_async(steps, func(res: Dictionary) -> void:
		_set_busy(false)
		_append_log(String(res["log"]))
		if res["ok"]:
			_commit_edit.text = ""
			_append_log("[color=#66ee88]Submitted! Teammate can now click 'Pull / Get Updates'.[/color]")
		else:
			_append_log("[color=red]Submit failed! Check log above (auth / conflict / remote URL).[/color]")
		refresh_status()
	)


func _on_check_updates_pressed() -> void:
	if _busy:
		return
	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_append_log("[color=red]No remote URL set. Open 'Setup' first.[/color]")
		_settings_btn.button_pressed = true
		return

	_set_busy(true, "[color=#88ccff]Fetching updates from origin...[/color]")
	GitRunner.run_git_async(PackedStringArray(["fetch", "origin"]), func(res: Dictionary) -> void:
		_set_busy(false)
		if not res["ok"]:
			_append_log("[color=red]Fetch failed:\n%s[/color]" % String(res["output"]))
		refresh_status()
		var behind := int(_repo_info.get("behind", 0))
		if res["ok"]:
			if behind > 0:
				_append_log("[color=#66ee88]%d new commit(s) ready to pull![/color]" % behind)
			else:
				_append_log("[color=#99bbff]Already up to date.[/color]")
	)


func _on_pull_updates_pressed() -> void:
	if _busy:
		return
	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_append_log("[color=red]No remote URL set. Open 'Setup' first.[/color]")
		_settings_btn.button_pressed = true
		return

	var branch := String(_repo_info.get("branch", "master"))
	var open_before: PackedStringArray = EditorInterface.get_open_scenes()

	var steps: Array = [
		{"label": "Fetch origin", "args": PackedStringArray(["fetch", "origin"])},
		{"label": "Pull & rebase", "args": PackedStringArray(["pull", "--rebase", "--autostash", "origin", branch])},
	]

	_set_busy(true, "[color=#66ee88]Pulling updates from origin/%s...[/color]" % branch)
	GitRunner.run_sequence_async(steps, func(res: Dictionary) -> void:
		_set_busy(false)
		_append_log(String(res["log"]))
		if res["ok"]:
			_reload_updated_scenes(open_before)
			_append_log("[color=#66ee88]Updated & reloaded Godot resources/scenes![/color]")
		else:
			_append_log("[color=red]Pull had conflicts or failed. Resolve conflicts or check credentials.[/color]")
		refresh_status()
	)


func _reload_updated_scenes(open_scenes: PackedStringArray) -> void:
	var fs := EditorInterface.get_resource_filesystem()
	if fs:
		fs.scan()
	for scene_path in open_scenes:
		if EditorInterface.has_method(&"reload_scene_from_path"):
			EditorInterface.call(&"reload_scene_from_path", scene_path)
