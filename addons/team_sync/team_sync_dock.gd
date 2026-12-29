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
var _token_edit: LineEdit
var _save_cfg_btn: Button
var _setup_status_lbl: Label
var _setup_action_btn: Button
var _setup_action_url: String = ""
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
var _sync_tab_btn: Button
var _history_tab_btn: Button
var _sync_container: VBoxContainer
var _history_container: VBoxContainer
var _author_filter: OptionButton
var _history_refresh_btn: Button
var _history_box: VBoxContainer
var _cached_history: Array[Dictionary] = []
var _author_dialog: ConfirmationDialog
var _dialog_author_edit: LineEdit
var _dialog_msg_edit: LineEdit
var _pull_dialog: AcceptDialog
var _pull_summary_rtl: RichTextLabel
var _pull_conflict_dialog: ConfirmationDialog
var _pull_conflict_lbl: Label
var _conflict_branch: String = "main"
var _pending_commit: Dictionary = {}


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
	s_hdr.text = "Easy GitHub Connect (2-Step Setup)"
	s_hdr.modulate = Color(1.0, 0.82, 0.45)
	s_vbox.add_child(s_hdr)

	_remote_edit = LineEdit.new()
	_remote_edit.placeholder_text = "https://github.com/username/repo.git"
	_remote_edit.tooltip_text = "Team GitHub repo URL (auto-filled)"
	s_vbox.add_child(_remote_edit)

	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override(&"separation", 4)
	s_vbox.add_child(id_row)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Your Name (e.g. Rahul)"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_row.add_child(_name_edit)

	_email_edit = LineEdit.new()
	_email_edit.placeholder_text = "Email (optional)"
	_email_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_row.add_child(_email_edit)

	var tok_row := HBoxContainer.new()
	tok_row.add_theme_constant_override(&"separation", 4)
	s_vbox.add_child(tok_row)

	_token_edit = LineEdit.new()
	_token_edit.placeholder_text = "GitHub Token (optional - sirf tab jab browser login na ho)"
	_token_edit.secret = true
	_token_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tok_row.add_child(_token_edit)

	var get_tok_btn := Button.new()
	get_tok_btn.text = "Get Token"
	get_tok_btn.tooltip_text = "Open GitHub in browser to create a 1-click access token"
	get_tok_btn.pressed.connect(func() -> void:
		OS.shell_open("https://github.com/settings/tokens/new?scopes=repo&description=Godot+Team+Sync")
	)
	tok_row.add_child(get_tok_btn)

	_save_cfg_btn = Button.new()
	_save_cfg_btn.text = "Connect & Verify GitHub"
	_save_cfg_btn.modulate = Color(0.65, 1.0, 0.78)
	_save_cfg_btn.pressed.connect(_on_save_config_pressed)
	s_vbox.add_child(_save_cfg_btn)

	_setup_status_lbl = Label.new()
	_setup_status_lbl.visible = false
	_setup_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_status_lbl.add_theme_font_size_override(&"font_size", 11)
	s_vbox.add_child(_setup_status_lbl)

	_setup_action_btn = Button.new()
	_setup_action_btn.visible = false
	_setup_action_btn.pressed.connect(func() -> void:
		if not _setup_action_url.is_empty():
			OS.shell_open(_setup_action_url)
	)
	s_vbox.add_child(_setup_action_btn)

	add_child(HSeparator.new())

	# Mode switcher: Sync & Commit vs Who Changed What
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 6)
	add_child(tab_row)

	_sync_tab_btn = Button.new()
	_sync_tab_btn.text = "Sync & Commit"
	_sync_tab_btn.toggle_mode = true
	_sync_tab_btn.button_pressed = true
	_sync_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sync_tab_btn.pressed.connect(func() -> void: _switch_tab(false))
	tab_row.add_child(_sync_tab_btn)

	_history_tab_btn = Button.new()
	_history_tab_btn.text = "Who Changed What"
	_history_tab_btn.toggle_mode = true
	_history_tab_btn.button_pressed = false
	_history_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_tab_btn.modulate = Color(0.75, 0.90, 1.0)
	_history_tab_btn.pressed.connect(func() -> void: _switch_tab(true))
	tab_row.add_child(_history_tab_btn)

	_sync_container = VBoxContainer.new()
	_sync_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sync_container.add_theme_constant_override(&"separation", 6)
	add_child(_sync_container)

	_history_container = VBoxContainer.new()
	_history_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_container.add_theme_constant_override(&"separation", 6)
	_history_container.visible = false
	add_child(_history_container)
	_build_history_ui()

	# 4. Receiver Bar (Check Updates + Pull & Auto-Reload Open Scenes)
	var recv_hdr := Label.new()
	recv_hdr.text = "Get Teammate Updates (Pull)"
	recv_hdr.modulate = Color(0.62, 0.94, 0.72)
	_sync_container.add_child(recv_hdr)

	_remote_info_lbl = Label.new()
	_remote_info_lbl.text = "Click 'Check Updates' to see new commits."
	_remote_info_lbl.clip_text = true
	_remote_info_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_remote_info_lbl.modulate = Color(0.76, 0.82, 0.9)
	_sync_container.add_child(_remote_info_lbl)

	var pull_row := HBoxContainer.new()
	pull_row.add_theme_constant_override(&"separation", 6)
	_sync_container.add_child(pull_row)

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

	_sync_container.add_child(HSeparator.new())

	# 5. Changed Files Section (Sender)
	var files_bar := HBoxContainer.new()
	files_bar.add_theme_constant_override(&"separation", 4)
	_sync_container.add_child(files_bar)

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
	_sync_container.add_child(scroll)

	_files_box = VBoxContainer.new()
	_files_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_files_box.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_files_box)

	# 6. Commit & Submit (Push) Section
	_commit_edit = LineEdit.new()
	_commit_edit.placeholder_text = "Commit message (e.g. Updated FF_BowlingCard layout)"
	_sync_container.add_child(_commit_edit)

	_submit_btn = Button.new()
	_submit_btn.text = "Commit & Submit (Push)"
	_submit_btn.custom_minimum_size = Vector2(0, 34)
	_submit_btn.modulate = Color(1.0, 0.78, 0.45)
	_submit_btn.pressed.connect(_on_commit_and_submit_pressed)
	_sync_container.add_child(_submit_btn)

	_sync_container.add_child(HSeparator.new())

	# 7. Output / Recent Activity Log
	var log_hdr := Label.new()
	log_hdr.text = "Sync Log & Recent Commits"
	log_hdr.modulate = Color(0.75, 0.80, 0.90)
	_sync_container.add_child(log_hdr)

	_log_box = RichTextLabel.new()
	_log_box.custom_minimum_size = Vector2(0, 130)
	_log_box.bbcode_enabled = true
	_log_box.scroll_following = true
	_log_box.selection_enabled = true
	_sync_container.add_child(_log_box)


func _build_history_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	_history_container.add_child(bar)

	var flbl := Label.new()
	flbl.text = "Teammate:"
	bar.add_child(flbl)

	_author_filter = OptionButton.new()
	_author_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_author_filter.add_item("All Teammates")
	_author_filter.item_selected.connect(func(_idx: int) -> void: _render_history_list())
	bar.add_child(_author_filter)

	_history_refresh_btn = Button.new()
	_history_refresh_btn.text = "Fetch & Refresh"
	_history_refresh_btn.pressed.connect(_refresh_team_history)
	bar.add_child(_history_refresh_btn)

	var hscroll := ScrollContainer.new()
	hscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_container.add_child(hscroll)

	_history_box = VBoxContainer.new()
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_box.add_theme_constant_override(&"separation", 6)
	hscroll.add_child(_history_box)


func _switch_tab(show_history: bool) -> void:
	if _sync_tab_btn:
		_sync_tab_btn.set_pressed_no_signal(not show_history)
	if _history_tab_btn:
		_history_tab_btn.set_pressed_no_signal(show_history)
	if _sync_container:
		_sync_container.visible = not show_history
	if _history_container:
		_history_container.visible = show_history
	if show_history:
		_load_history_local()


func _refresh_team_history() -> void:
	if _busy:
		return
	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_load_history_local()
		return
	if _history_refresh_btn:
		_history_refresh_btn.disabled = true
	GitRunner.run_git_async(PackedStringArray(["fetch", "origin"]), func(_res: Dictionary) -> void:
		if _history_refresh_btn:
			_history_refresh_btn.disabled = false
		_load_history_local()
	)


func _load_history_local() -> void:
	var branch := String(_repo_info.get("branch", "main"))
	_cached_history = GitRunner.get_commit_history(25, branch)
	var prev_selected := "All Teammates"
	if _author_filter and _author_filter.selected >= 0:
		prev_selected = _author_filter.get_item_text(_author_filter.selected)

	var authors := {}
	for c in _cached_history:
		authors[String(c["author"])] = true

	if _author_filter:
		_author_filter.clear()
		_author_filter.add_item("All Teammates")
		var sorted_authors := authors.keys()
		sorted_authors.sort()
		var sel_idx := 0
		for a in sorted_authors:
			_author_filter.add_item(String(a))
			if String(a) == prev_selected:
				sel_idx = _author_filter.item_count - 1
		_author_filter.select(sel_idx)

	_render_history_list()


func _render_history_list() -> void:
	if _history_box == null:
		return
	for ch in _history_box.get_children():
		ch.queue_free()

	var chosen_author := "All Teammates"
	if _author_filter and _author_filter.selected >= 0:
		chosen_author = _author_filter.get_item_text(_author_filter.selected)

	var shown := 0
	for c in _cached_history:
		var author := String(c["author"])
		if chosen_author != "All Teammates" and author != chosen_author:
			continue
		shown += 1

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_history_box.add_child(card)

		var cvbox := VBoxContainer.new()
		cvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvbox.add_theme_constant_override(&"separation", 3)
		card.add_child(cvbox)

		var hrow := HBoxContainer.new()
		hrow.add_theme_constant_override(&"separation", 6)
		cvbox.add_child(hrow)

		var who_lbl := Label.new()
		who_lbl.text = "%s  •  %s" % [author, String(c["when"])]
		who_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who_lbl.modulate = Color(0.68, 0.92, 1.0)
		hrow.add_child(who_lbl)

		var badge_lbl := Label.new()
		badge_lbl.text = "%s [%s]" % [String(c["hash"]), "GitHub" if bool(c["on_remote"]) else "Local"]
		badge_lbl.modulate = Color(0.62, 0.96, 0.72) if bool(c["on_remote"]) else Color(1.0, 0.78, 0.45)
		badge_lbl.add_theme_font_size_override(&"font_size", 11)
		hrow.add_child(badge_lbl)

		var msg_lbl := Label.new()
		msg_lbl.text = String(c["message"])
		msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvbox.add_child(msg_lbl)

		var details_box := VBoxContainer.new()
		details_box.visible = false
		details_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details_box.add_theme_constant_override(&"separation", 2)
		cvbox.add_child(details_box)

		var chash := String(c["hash"])
		var btn := Button.new()
		btn.text = "See Changes"
		btn.toggle_mode = true
		btn.pressed.connect(func() -> void: _on_toggle_commit_details(btn, details_box, chash))
		cvbox.add_child(btn)

	if shown == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "No commits found yet."
		empty_lbl.modulate = Color(0.7, 0.72, 0.78)
		_history_box.add_child(empty_lbl)


func _on_toggle_commit_details(btn: Button, details_box: VBoxContainer, chash: String) -> void:
	if not btn.button_pressed:
		details_box.visible = false
		btn.text = "See Changes"
		return

	details_box.visible = true
	if details_box.get_child_count() > 0:
		btn.text = "Hide Changes"
		return

	btn.disabled = true
	btn.text = "Loading..."
	var btn_ref := weakref(btn)
	var box_ref := weakref(details_box)
	WorkerThreadPool.add_task(func() -> void:
		var details := GitRunner.get_commit_details(chash)
		call_deferred("_populate_commit_details", btn_ref, box_ref, details)
	)


func _populate_commit_details(btn_ref: WeakRef, box_ref: WeakRef, details: Array[Dictionary]) -> void:
	var btn = btn_ref.get_ref()
	var box = box_ref.get_ref()
	if btn != null and is_instance_valid(btn):
		btn.disabled = false
		btn.text = "Hide Changes"
	if box == null or not is_instance_valid(box):
		return

	if details.is_empty():
		var l := Label.new()
		l.text = "• No file diff available"
		l.add_theme_font_size_override(&"font_size", 11)
		box.add_child(l)
		return

	for d in details:
		var f_lbl := Label.new()
		f_lbl.text = "[%s] %s" % [String(d["code"]), String(d["path"])]
		f_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f_lbl.add_theme_font_size_override(&"font_size", 11)
		f_lbl.modulate = Color(1.0, 0.88, 0.58)
		box.add_child(f_lbl)

		for ch in d.get("changes", []):
			var c_lbl := Label.new()
			c_lbl.text = "   • " + String(ch.get("text", ""))
			c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c_lbl.add_theme_font_size_override(&"font_size", 11)
			c_lbl.modulate = Color(0.78, 0.88, 1.0)
			box.add_child(c_lbl)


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
	var git_installed := bool(_repo_info.get("git_installed", true))
	var has_git := bool(_repo_info.get("has_git", true))
	var branch := String(_repo_info.get("branch", "main"))
	var remote := String(_repo_info.get("remote_url", ""))
	var default_remote := String(_repo_info.get("default_remote_url", ""))
	var ahead := int(_repo_info.get("ahead", 0))
	var behind := int(_repo_info.get("behind", 0))

	_branch_lbl.text = "Branch: %s" % branch
	if not git_installed:
		_remote_lbl.text = "Portable Git ready (No PC install!) — click 'Connect & Verify GitHub'"
		_remote_lbl.modulate = Color(1.0, 0.78, 0.42)
		_sync_badge.text = "1-Click Setup"
		_sync_badge.modulate = Color(1.0, 0.78, 0.42)
		if not _settings_panel.visible:
			_settings_btn.button_pressed = true
	elif not has_git:
		_remote_lbl.text = "Git not linked on this PC! Click 'Connect & Verify GitHub' in Setup."
		_remote_lbl.modulate = Color(1.0, 0.65, 0.38)
		_sync_badge.text = "Not Linked"
		_sync_badge.modulate = Color(1.0, 0.65, 0.38)
		if not _settings_panel.visible:
			_settings_btn.button_pressed = true
	elif remote.is_empty():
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

	if _remote_edit.text.is_empty():
		if not remote.is_empty():
			_remote_edit.text = remote
		elif not default_remote.is_empty():
			_remote_edit.text = default_remote
	if _name_edit.text.is_empty():
		_name_edit.text = String(_repo_info.get("user_name", ""))
	if _email_edit.text.is_empty():
		_email_edit.text = String(_repo_info.get("user_email", ""))

	var rem_commit := String(_repo_info.get("last_remote_commit", ""))
	if not git_installed:
		_remote_info_lbl.text = "Enter Name above & click 'Connect & Verify GitHub' (no PC install needed)."
	elif not has_git:
		_remote_info_lbl.text = "Enter Name above & click 'Connect & Verify GitHub' to link this folder."
	elif not rem_commit.is_empty():
		_remote_info_lbl.text = "Latest remote: %s" % rem_commit
	elif remote.is_empty():
		_remote_info_lbl.text = "Add GitHub/GitLab URL in Setup first."

	# Rebuild file checkboxes preserving prior checked states when possible
	var prev_states := {}
	var prev_change_states := {}
	for entry in _file_checks:
		var cb: CheckBox = entry["cb"]
		if is_instance_valid(cb):
			prev_states[entry["path"]] = cb.button_pressed
		for ch_entry in entry.get("change_checks", []):
			var ch_cb: CheckBox = ch_entry["cb"]
			if is_instance_valid(ch_cb):
				prev_change_states[String(entry["path"]) + "::" + String(ch_entry["text"])] = ch_cb.button_pressed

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
		var is_binary := bool(f.get("is_binary", false))
		var changes: Array = f.get("changes", [])

		var item_box := VBoxContainer.new()
		item_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_box.add_theme_constant_override(&"separation", 2)
		_files_box.add_child(item_box)

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		item_box.add_child(row)

		var cb := CheckBox.new()
		var file_checked := bool(prev_states.get(path, _sort_rank(path, code) <= 3))
		cb.button_pressed = file_checked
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

		if code != "NEW":
			var rev_btn := Button.new()
			rev_btn.text = "Revert"
			rev_btn.tooltip_text = "Discard local changes in %s (click twice to confirm)" % path
			rev_btn.modulate = Color(1.0, 0.72, 0.72)
			rev_btn.pressed.connect(func() -> void: _on_revert_file_pressed(rev_btn, path))
			row.add_child(rev_btn)

		var change_checks: Array[Dictionary] = []
		if not changes.is_empty():
			var diff_margin := MarginContainer.new()
			diff_margin.add_theme_constant_override(&"margin_left", 24)
			diff_margin.add_theme_constant_override(&"margin_bottom", 4)
			item_box.add_child(diff_margin)

			var diff_vbox := VBoxContainer.new()
			diff_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			diff_vbox.add_theme_constant_override(&"separation", 1)
			diff_margin.add_child(diff_vbox)

			for ch_item in changes:
				var ch_text := String(ch_item.get("text", ""))
				var ch_kind := String(ch_item.get("kind", "edit"))
				var diff_indices: PackedInt32Array = ch_item.get("diff_indices", PackedInt32Array())
				if diff_indices.is_empty() or code == "NEW" or is_binary:
					var ch_lbl := Label.new()
					ch_lbl.text = "• " + ch_text
					ch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					ch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					ch_lbl.add_theme_font_size_override(&"font_size", 11)
					ch_lbl.modulate = Color(0.62, 0.96, 0.72) if ch_kind == "add_node" else Color(0.78, 0.88, 1.0)
					diff_vbox.add_child(ch_lbl)
				else:
					var ch_cb := CheckBox.new()
					var ch_key := path + "::" + ch_text
					ch_cb.button_pressed = bool(prev_change_states.get(ch_key, file_checked))
					ch_cb.text = ch_text
					ch_cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					ch_cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					ch_cb.add_theme_font_size_override(&"font_size", 11)
					if ch_kind == "add_node":
						ch_cb.modulate = Color(0.62, 0.96, 0.72)
					elif ch_kind == "remove_node":
						ch_cb.modulate = Color(1.0, 0.58, 0.58)
					else:
						ch_cb.modulate = Color(0.78, 0.88, 1.0)
					diff_vbox.add_child(ch_cb)
					change_checks.append({
						"cb": ch_cb,
						"text": ch_text,
						"diff_indices": diff_indices,
					})
		elif code != "NEW" and not is_binary:
			var empty_margin := MarginContainer.new()
			empty_margin.add_theme_constant_override(&"margin_left", 24)
			empty_margin.add_theme_constant_override(&"margin_bottom", 4)
			item_box.add_child(empty_margin)
			var empty_lbl := Label.new()
			empty_lbl.text = "• Only Godot auto-formatting / IDs changed (use Revert to discard)"
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_lbl.add_theme_font_size_override(&"font_size", 11)
			empty_lbl.modulate = Color(0.68, 0.70, 0.76)
			empty_margin.add_child(empty_lbl)

		var entry_dict := {
			"path": path,
			"code": code,
			"cb": cb,
			"is_scene": is_scene,
			"is_binary": is_binary,
			"change_checks": change_checks,
		}
		cb.toggled.connect(func(on: bool) -> void:
			for ce in entry_dict["change_checks"]:
				var ccb: CheckBox = ce["cb"]
				if is_instance_valid(ccb):
					ccb.set_pressed_no_signal(on)
		)
		for ce in change_checks:
			var ccb: CheckBox = ce["cb"]
			ccb.toggled.connect(func(_on: bool) -> void:
				var any_on := false
				for ce2 in entry_dict["change_checks"]:
					var c2: CheckBox = ce2["cb"]
					if is_instance_valid(c2) and c2.button_pressed:
						any_on = true
						break
				if is_instance_valid(cb):
					cb.set_pressed_no_signal(any_on)
			)

		_file_checks.append(entry_dict)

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
		var target := false
		if mode == "all":
			target = true
		elif mode == "none":
			target = false
		elif mode == "scenes":
			target = p.begins_with("Content/") or p.begins_with("addons/team_sync/") or p == "project.godot" or p == ".gitignore"
		elif mode == "content":
			target = bool(entry["is_scene"])
		cb.button_pressed = target


func _on_revert_file_pressed(btn: Button, rel_path: String) -> void:
	if _busy or not is_instance_valid(btn):
		return
	if btn.text == "Revert":
		btn.text = "Sure?"
		btn.modulate = Color(1.0, 0.4, 0.4)
		var btn_ref := weakref(btn)
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			var b = btn_ref.get_ref()
			if b != null and is_instance_valid(b) and b.text == "Sure?":
				b.text = "Revert"
				b.modulate = Color(1.0, 0.72, 0.72)
		)
		return

	_set_busy(true, "[color=#ff9999]Reverting %s...[/color]" % rel_path)
	GitRunner.run_git_async(PackedStringArray(["checkout", "--", rel_path]), func(res: Dictionary) -> void:
		_set_busy(false)
		if res["ok"]:
			_append_log("[color=#66ee88]Reverted %s[/color]" % rel_path)
			var res_path := "res://" + rel_path
			if res_path in EditorInterface.get_open_scenes():
				_reload_updated_scenes(PackedStringArray([res_path]))
			else:
				var fs := EditorInterface.get_resource_filesystem()
				if fs:
					fs.scan()
		else:
			_append_log("[color=red]Revert failed:\n%s[/color]" % String(res["output"]))
		refresh_status()
	)


func _on_save_config_pressed() -> void:
	var url := _remote_edit.text.strip_edges()
	var uname := _name_edit.text.strip_edges()
	var uemail := _email_edit.text.strip_edges()
	var tok := _token_edit.text.strip_edges() if _token_edit != null else ""
	var default_branch := String(_repo_info.get("default_branch", "main"))

	if url.is_empty():
		url = String(_repo_info.get("default_remote_url", ""))
		_remote_edit.text = url

	if uname.is_empty():
		_show_setup_status("Apna Name upar likhein (e.g. Rahul), phir Connect click karein.", Color(1.0, 0.78, 0.4))
		return

	if _save_cfg_btn:
		_save_cfg_btn.disabled = true
	if _setup_action_btn:
		_setup_action_btn.visible = false

	if not GitRunner.is_git_installed():
		_download_portable_git_then_connect(url, default_branch, uname, uemail, tok)
		return

	_show_setup_status("GitHub se connect aur verify ho raha hai... (browser popup aaye to Sign In karein)", Color(0.65, 0.88, 1.0))
	_set_busy(true, "[color=#88ccff]Connecting & verifying GitHub...[/color]")
	var step_cb := Callable(self, "_on_setup_step")
	WorkerThreadPool.add_task(func() -> void:
		var res := GitRunner.setup_and_link_repo(url, default_branch, uname, uemail, tok, step_cb)
		call_deferred("_on_save_config_finished", res, url)
	)


func _on_setup_step(msg: String) -> void:
	_show_setup_status(msg, Color(0.65, 0.88, 1.0))
	_append_log("[color=#99bbff]%s[/color]" % msg)


func _download_portable_git_then_connect(url: String, default_branch: String, uname: String, uemail: String, tok: String) -> void:
	var zip_path := ProjectSettings.globalize_path("user://team_sync_mingit.zip")
	var http := HTTPRequest.new()
	http.use_threads = true
	http.max_redirects = 10
	http.download_file = zip_path
	add_child(http)

	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.timeout.connect(func() -> void:
		if is_instance_valid(http):
			var mb := float(http.get_downloaded_bytes()) / (1024.0 * 1024.0)
			var tot := float(http.get_body_size()) / (1024.0 * 1024.0)
			if tot > 0.1:
				_show_setup_status("Portable Git setup ho raha hai (No PC install): %.1f / %.1f MB..." % [mb, tot], Color(0.65, 0.88, 1.0))
			else:
				_show_setup_status("Portable Git download ho raha hai (No PC install): %.1f MB..." % mb, Color(0.65, 0.88, 1.0))
	)
	add_child(timer)

	_show_setup_status("Portable Git download start ho raha hai (~50 MB, PC me kuch install nahi hoga)...", Color(0.65, 0.88, 1.0))
	_set_busy(true, "[color=#88ccff]Downloading Portable Git inside Godot (no PC install)...[/color]")
	var step_cb := Callable(self, "_on_setup_step")

	http.request_completed.connect(func(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		if is_instance_valid(timer):
			timer.stop()
			timer.queue_free()
		if is_instance_valid(http):
			http.queue_free()

		if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
			_set_busy(false)
			if _save_cfg_btn:
				_save_cfg_btn.disabled = false
			var err_msg := "Portable Git download failed (code %d / HTTP %d). Internet check karein aur dubara click karein." % [result, response_code]
			_show_setup_status(err_msg, Color(1.0, 0.5, 0.5))
			_append_log("[color=red]%s[/color]" % err_msg)
			return

		_show_setup_status("Portable Git extract ho raha hai...", Color(0.65, 0.88, 1.0))
		WorkerThreadPool.add_task(func() -> void:
			var ext_res := GitRunner.extract_portable_git_zip(zip_path)
			DirAccess.remove_absolute(zip_path)
			if not ext_res.get("ok", false):
				var fail := {
					"ok": false,
					"status": "no_git",
					"message": "Portable Git extract failed: %s" % String(ext_res.get("error", "")),
					"log": String(ext_res.get("error", "")),
				}
				call_deferred("_on_save_config_finished", fail, url)
				return
			var link_res := GitRunner.setup_and_link_repo(url, default_branch, uname, uemail, tok, step_cb)
			call_deferred("_on_save_config_finished", link_res, url)
		)
	)

	var req_err := http.request(GitRunner.PORTABLE_GIT_URL)
	if req_err != OK:
		timer.queue_free()
		http.queue_free()
		_set_busy(false)
		if _save_cfg_btn:
			_save_cfg_btn.disabled = false
		_show_setup_status("Could not start download (err %d)." % req_err, Color(1.0, 0.5, 0.5))
		return
	timer.start()


func _show_setup_status(msg: String, col: Color) -> void:
	if _setup_status_lbl == null:
		return
	_setup_status_lbl.text = msg
	_setup_status_lbl.modulate = col
	_setup_status_lbl.visible = not msg.is_empty()


func _on_save_config_finished(res: Dictionary, url: String = "") -> void:
	_set_busy(false)
	if _save_cfg_btn:
		_save_cfg_btn.disabled = false
	_append_log(String(res.get("log", "")))
	var st := String(res.get("status", ""))
	var msg := String(res.get("message", ""))
	if _setup_action_btn:
		_setup_action_btn.visible = false
		_setup_action_url = ""

	if res.get("ok", false):
		if _token_edit:
			_token_edit.text = ""
		_show_setup_status("Connected! Pull & Push dono ready hain.", Color(0.62, 0.96, 0.72))
		_append_log("[color=#66ee88]%s[/color]" % (msg if not msg.is_empty() else "Connected!"))
		_settings_btn.button_pressed = false
	else:
		_show_setup_status(msg if not msg.is_empty() else "Connection failed. Check Setup log.", Color(1.0, 0.55, 0.5))
		_append_log("[color=red]%s[/color]" % (msg if not msg.is_empty() else "Setup failed."))
		if st == "no_git" and _setup_action_btn:
			_setup_action_url = "https://git-scm.com/download/win"
			_setup_action_btn.text = "Download Git for Windows"
			_setup_action_btn.visible = true
		elif st == "need_collaborator" and _setup_action_btn:
			var base := url.strip_edges().trim_suffix(".git")
			if not base.is_empty():
				_setup_action_url = base + "/settings/access"
				_setup_action_btn.text = "Open Repo Collaborators (Owner Add Karega)"
				_setup_action_btn.visible = true
	refresh_status()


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

	var full_files := PackedStringArray()
	var partial_files: Array[Dictionary] = []
	for entry in _file_checks:
		var cb: CheckBox = entry["cb"]
		if not is_instance_valid(cb) or not cb.button_pressed:
			continue
		var fpath := String(entry["path"])
		var ch_list: Array = entry.get("change_checks", [])
		if ch_list.is_empty() or String(entry.get("code", "")) == "NEW" or bool(entry.get("is_binary", false)):
			full_files.append(fpath)
			continue
		var sel_indices := PackedInt32Array()
		var all_checked := true
		for ce in ch_list:
			var ccb: CheckBox = ce["cb"]
			if is_instance_valid(ccb) and ccb.button_pressed:
				sel_indices.append_array(ce["diff_indices"])
			else:
				all_checked = false
		if all_checked:
			full_files.append(fpath)
		elif not sel_indices.is_empty():
			partial_files.append({"path": fpath, "indices": sel_indices})

	var total_selected := full_files.size() + partial_files.size()
	var ahead := int(_repo_info.get("ahead", 0))
	if total_selected == 0 and ahead == 0:
		_append_log("[color=yellow]Nothing checked to commit or push.[/color]")
		return

	var msg := _commit_edit.text.strip_edges()
	if msg.is_empty():
		msg = _commit_edit.placeholder_text
	if msg.is_empty():
		msg = "Update Godot scenes"

	_pending_commit = {
		"full_files": full_files,
		"partial_files": partial_files,
		"total_selected": total_selected,
		"branch": String(_repo_info.get("branch", "main")),
	}
	_show_commit_author_dialog(String(_repo_info.get("user_name", "")), msg)


func _show_commit_author_dialog(default_name: String, default_msg: String) -> void:
	if _author_dialog == null:
		_author_dialog = ConfirmationDialog.new()
		_author_dialog.title = "Who is committing?"
		_author_dialog.ok_button_text = "Commit & Push"
		_author_dialog.min_size = Vector2i(380, 180)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override(&"separation", 6)
		_author_dialog.add_child(vbox)

		var lbl_who := Label.new()
		lbl_who.text = "Your Name (kaun commit kar raha hai):"
		vbox.add_child(lbl_who)

		_dialog_author_edit = LineEdit.new()
		_dialog_author_edit.placeholder_text = "Enter your name (e.g. Vishwanath, Rahul)"
		vbox.add_child(_dialog_author_edit)

		var lbl_msg := Label.new()
		lbl_msg.text = "Commit Message:"
		vbox.add_child(lbl_msg)

		_dialog_msg_edit = LineEdit.new()
		_dialog_msg_edit.placeholder_text = "What did you change?"
		vbox.add_child(_dialog_msg_edit)

		_author_dialog.confirmed.connect(_on_author_dialog_confirmed)
		add_child(_author_dialog)

	_dialog_author_edit.text = default_name
	_dialog_msg_edit.text = default_msg
	_author_dialog.popup_centered()
	_dialog_author_edit.grab_focus()
	_dialog_author_edit.select_all()


func _on_author_dialog_confirmed() -> void:
	var author_name := _dialog_author_edit.text.strip_edges()
	if author_name.is_empty():
		_append_log("[color=red]Name is required! Commit cancelled.[/color]")
		return
	var msg := _dialog_msg_edit.text.strip_edges()
	if msg.is_empty():
		msg = "Update Godot scenes"
	_execute_commit_and_push(author_name, msg)


func _make_fallback_email(author_name: String) -> String:
	var slug := ""
	for i in range(author_name.length()):
		var c := author_name[i].to_lower()
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			slug += c
	if slug.is_empty():
		slug = "teammate"
	return slug + "@team.local"


func _execute_commit_and_push(author_name: String, msg: String) -> void:
	var full_files: PackedStringArray = _pending_commit.get("full_files", PackedStringArray())
	var partial_files: Array = _pending_commit.get("partial_files", [])
	var total_selected := int(_pending_commit.get("total_selected", 0))
	var branch := String(_pending_commit.get("branch", "main"))
	var author_email := String(_repo_info.get("user_email", "")).strip_edges()
	if author_email.is_empty() or author_name != String(_repo_info.get("user_name", "")).strip_edges():
		author_email = _make_fallback_email(author_name)

	_set_busy(true, "[color=#ffcc66][%s] Committing & submitting to origin/%s...[/color]" % [author_name, branch])
	WorkerThreadPool.add_task(func() -> void:
		var logs := PackedStringArray()
		var ok := true
		GitRunner.run_git(PackedStringArray(["config", "user.name", author_name]), true)
		if String(_repo_info.get("user_email", "")).strip_edges().is_empty():
			GitRunner.run_git(PackedStringArray(["config", "user.email", author_email]), true)

		if not full_files.is_empty():
			var add_args := PackedStringArray(["add", "--"])
			add_args.append_array(full_files)
			var add_res := GitRunner.run_git(add_args, true)
			logs.append("[Stage %d file(s)]\n%s" % [full_files.size(), String(add_res["output"]) if not String(add_res["output"]).is_empty() else "OK"])
			if not add_res["ok"]:
				ok = false
		if ok and not partial_files.is_empty():
			for pf in partial_files:
				var p_res := GitRunner.stage_selected_changes(String(pf["path"]), pf["indices"])
				logs.append("[Stage selected changes: %s]\n%s" % [String(pf["path"]), String(p_res["output"]) if not String(p_res["output"]).is_empty() else "OK"])
				if not p_res["ok"]:
					ok = false
					break
		if ok and total_selected > 0:
			var staged_check := GitRunner.run_git(PackedStringArray(["diff", "--cached", "--quiet"]), true)
			if not staged_check["ok"]:
				var author_flag := "%s <%s>" % [author_name, author_email]
				var c_res := GitRunner.run_git(PackedStringArray(["commit", "--author=" + author_flag, "-m", msg]), true)
				logs.append("[Commit by %s]\n%s" % [author_name, String(c_res["output"]) if not String(c_res["output"]).is_empty() else "OK"])
				if not c_res["ok"]:
					ok = false
			else:
				logs.append("[Commit] No net changes to commit; pushing pending commits.")
		if ok:
			var pull_res := GitRunner.run_git_timeout(PackedStringArray(["pull", "--rebase", "--autostash", "origin", branch]), 90, true)
			if not String(pull_res["output"]).is_empty():
				logs.append("[Sync remote changes]\n%s" % String(pull_res["output"]))
			var push_res := GitRunner.run_git_timeout(PackedStringArray(["push", "-u", "origin", branch]), 120, true)
			logs.append("[Push to origin/%s]\n%s" % [branch, String(push_res["output"]) if not String(push_res["output"]).is_empty() else "OK"])
			if not push_res["ok"]:
				ok = false
		call_deferred("_on_commit_finished", {"ok": ok, "log": "\n".join(logs), "author": author_name})
	)


func _on_commit_finished(res: Dictionary) -> void:
	_set_busy(false)
	_append_log(String(res["log"]))
	if res["ok"]:
		_commit_edit.text = ""
		_name_edit.text = String(res.get("author", _name_edit.text))
		_append_log("[color=#66ee88]Submitted by %s! Teammate can now click 'Pull / Get Updates'.[/color]" % String(res.get("author", "")))
	else:
		_append_log("[color=red]Submit failed! Check log above (auth / conflict / remote URL).[/color]")
	refresh_status()


func _format_commits_bbcode(commits: Array[Dictionary]) -> String:
	var out := PackedStringArray()
	for c in commits:
		out.append("[b][color=#66ddff]%s[/color][/b] [color=#aaaaaa](%s • %s)[/color] — %s" % [
			String(c["author"]),
			String(c["when"]),
			String(c["hash"]),
			String(c["message"]),
		])
		for d in c.get("details", []):
			out.append("  [color=#ffe088][%s] %s[/color]" % [String(d["code"]), String(d["path"])])
			for ch in d.get("changes", []):
				out.append("    • %s" % String(ch.get("text", "")))
	return "\n".join(out)


func _show_pull_summary_popup(commits: Array[Dictionary]) -> void:
	if _pull_dialog == null:
		_pull_dialog = AcceptDialog.new()
		_pull_dialog.title = "Teammate Updates Pulled"
		_pull_dialog.min_size = Vector2i(460, 280)
		_pull_summary_rtl = RichTextLabel.new()
		_pull_summary_rtl.bbcode_enabled = true
		_pull_summary_rtl.selection_enabled = true
		_pull_summary_rtl.custom_minimum_size = Vector2(440, 220)
		_pull_dialog.add_child(_pull_summary_rtl)
		add_child(_pull_dialog)
	_pull_summary_rtl.text = _format_commits_bbcode(commits)
	_pull_dialog.popup_centered()


func _on_check_updates_pressed() -> void:
	if _busy:
		return
	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_append_log("[color=red]No remote URL set. Open 'Setup' first.[/color]")
		_settings_btn.button_pressed = true
		return

	var branch := String(_repo_info.get("branch", "main"))
	_set_busy(true, "[color=#88ccff]Fetching updates from origin...[/color]")
	WorkerThreadPool.add_task(func() -> void:
		var fetch_res := GitRunner.run_git(PackedStringArray(["fetch", "origin"]), true)
		var incoming: Array[Dictionary] = []
		if fetch_res["ok"]:
			incoming = GitRunner.get_incoming_commits(branch, 10)
		call_deferred("_on_check_updates_finished", fetch_res, incoming)
	)


func _on_check_updates_finished(res: Dictionary, incoming: Array[Dictionary]) -> void:
	_set_busy(false)
	if not res["ok"]:
		_append_log("[color=red]Fetch failed:\n%s[/color]" % String(res["output"]))
		refresh_status()
		return
	refresh_status()
	if not incoming.is_empty():
		_append_log("[color=#66ee88]%d new commit(s) ready to pull:[/color]\n%s" % [incoming.size(), _format_commits_bbcode(incoming)])
	else:
		_append_log("[color=#99bbff]Already up to date.[/color]")


func _on_pull_updates_pressed() -> void:
	if _busy:
		return
	var remote := String(_repo_info.get("remote_url", ""))
	if remote.is_empty():
		_append_log("[color=red]No remote URL set. Open 'Setup' first.[/color]")
		_settings_btn.button_pressed = true
		return

	var branch := String(_repo_info.get("branch", "main"))
	var open_before: PackedStringArray = EditorInterface.get_open_scenes()

	_set_busy(true, "[color=#66ee88]Pulling updates from origin/%s...[/color]" % branch)
	WorkerThreadPool.add_task(func() -> void:
		var logs := PackedStringArray()
		GitRunner.abort_unfinished_ops()
		var fetch_res := GitRunner.run_git_timeout(PackedStringArray(["fetch", "origin"]), 120, true)
		logs.append("[Fetch origin]\n%s" % (String(fetch_res["output"]) if not String(fetch_res["output"]).is_empty() else "OK"))
		if not fetch_res["ok"]:
			call_deferred("_on_pull_finished", {"ok": false, "log": "\n".join(logs), "err": String(fetch_res["output"]), "branch": branch, "incoming": [], "open_before": open_before})
			return
		var incoming := GitRunner.get_incoming_commits(branch, 10)
		var pull_res := GitRunner.run_git_timeout(PackedStringArray(["pull", "--rebase", "--autostash", "origin", branch]), 120, true)
		logs.append("[Pull & rebase]\n%s" % (String(pull_res["output"]) if not String(pull_res["output"]).is_empty() else "OK"))
		if not pull_res["ok"]:
			GitRunner.abort_unfinished_ops()
		call_deferred("_on_pull_finished", {
			"ok": pull_res["ok"],
			"log": "\n".join(logs),
			"err": String(pull_res["output"]),
			"branch": branch,
			"incoming": incoming,
			"open_before": open_before,
		})
	)


func _on_pull_finished(res: Dictionary) -> void:
	_set_busy(false)
	_append_log(String(res["log"]))
	var incoming: Array[Dictionary] = []
	for item in res.get("incoming", []):
		incoming.append(item)
	if res["ok"]:
		_reload_updated_scenes(res.get("open_before", PackedStringArray()))
		if not incoming.is_empty():
			_append_log("[color=#66ee88]Pulled teammate commits:[/color]\n%s" % _format_commits_bbcode(incoming))
			_show_pull_summary_popup(incoming)
		else:
			_append_log("[color=#66ee88]Already up to date & scenes synced![/color]")
	else:
		_append_log("[color=red]Pull had conflicts or failed. See popup to sync cleanly.[/color]")
		_show_pull_conflict_dialog(String(res.get("branch", "main")), String(res.get("err", "")))
	refresh_status()


func _show_pull_conflict_dialog(branch: String, err_text: String) -> void:
	_conflict_branch = branch
	if _pull_conflict_dialog == null:
		_pull_conflict_dialog = ConfirmationDialog.new()
		_pull_conflict_dialog.title = "Pull Conflict / Sync Issue"
		_pull_conflict_dialog.ok_button_text = "Backup & Use GitHub Latest"
		_pull_conflict_dialog.min_size = Vector2i(460, 220)
		_pull_conflict_lbl = Label.new()
		_pull_conflict_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pull_conflict_lbl.custom_minimum_size = Vector2(430, 140)
		_pull_conflict_dialog.add_child(_pull_conflict_lbl)
		_pull_conflict_dialog.confirmed.connect(func() -> void: _on_confirm_backup_and_reset(_conflict_branch))
		add_child(_pull_conflict_dialog)

	var short_err := err_text.strip_edges()
	if short_err.length() > 350:
		short_err = short_err.substr(0, 350) + "..."
	_pull_conflict_lbl.text = "Aapki local files aur GitHub ke naye updates me conflict hai:\n\n%s\n\n'Backup & Use GitHub Latest' dabane par aapki local edits safely backup ho jayengi aur GitHub ka latest project sync ho jayega." % short_err
	_pull_conflict_dialog.popup_centered()


func _on_confirm_backup_and_reset(branch: String) -> void:
	if _busy:
		return
	var open_before: PackedStringArray = EditorInterface.get_open_scenes()
	_set_busy(true, "[color=#88ccff]Backing up local edits & syncing to GitHub latest...[/color]")
	WorkerThreadPool.add_task(func() -> void:
		var res := GitRunner.safe_backup_and_reset_to_remote(branch)
		call_deferred("_on_backup_reset_finished", res, open_before)
	)


func _on_backup_reset_finished(res: Dictionary, open_before: PackedStringArray) -> void:
	_set_busy(false)
	_append_log(String(res.get("log", "")))
	var cnt := int(res.get("backed_up", 0))
	var bdir := String(res.get("backup_dir", ""))
	if cnt > 0:
		_append_log("[color=#ffcc66]Backed up %d local file(s) to: %s[/color]" % [cnt, bdir])
	if res.get("ok", false):
		_reload_updated_scenes(open_before)
		_append_log("[color=#66ee88]Synced to GitHub latest & reloaded scenes![/color]")
	else:
		_append_log("[color=red]Sync failed. Check Setup / internet / credentials.[/color]")
	refresh_status()


func _reload_updated_scenes(open_scenes: PackedStringArray) -> void:
	var fs := EditorInterface.get_resource_filesystem()
	if fs:
		fs.scan()
	for scene_path in open_scenes:
		if EditorInterface.has_method(&"reload_scene_from_path"):
			EditorInterface.call(&"reload_scene_from_path", scene_path)
