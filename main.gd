extends Control

const Art := preload("res://art.gd")
const DrawRestrictions := preload("res://draw_restrictions.gd")
const RestrictedMatching := preload("res://restricted_matching.gd")
const GOLD := Color("#ffca70")
const PAPER := Color("#fff2d4")
const MINT := Color("#a4d9b8")
const MUTED := Color("#9fbbb0")
const INK := Color("#102b25")
const PRESENT_TAP_INTERVAL_MS := 500
const DISPLAY := preload("res://display.ttf")

var row: BoxContainer
var stage: Control
var present_button: Button
var present_taps := 0
var last_present_tap := 0
var tap_shake: Tween
var panel: PanelContainer
var editor: TextEdit
var web_editor_button: Button
var web_editor_callback: JavaScriptObject
var count_label: Label
var badge: Label
var title: Label
var detail: Label
var restrictions_button: Button
var restrictions_dialog: DrawRestrictions
var primary: Button
var secondary: Button
var reset_button: Button
var organizer_button: Button
var organizer_dialog: AcceptDialog
var organizer_matches: TextEdit
var organizer_share_button: Button
var organizer_copy_button: Button
var organizer_copy_callback: JavaScriptObject
var organizer_tabs: TabContainer
var organizer_preview_scroll: ScrollContainer
var organizer_preview: TextureRect
var organizer_png := PackedByteArray()
var public_toggle: CheckButton
var footer: Label
var public_draw := false
var overlay: ConfirmationDialog
var roster := PackedStringArray()
var draw_order: Array[int] = []
var previous_pairings: Dictionary[String, String] = {}
var turn := 0
var phase := "setup"
var png := PackedByteArray()
var roster_draft := ""

func style(fill: Color, border: Color, radius: int, horizontal: float = 0, vertical: float = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box

func label(parent: Node, value: String, font_size: int, color: Color, display: bool = false) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	if display:
		node.add_theme_font_override("font", DISPLAY)
	parent.add_child(node)
	return node

func button(parent: Node, caption: String, action: Callable, prominent: bool = false) -> Button:
	var node := Button.new()
	node.text = caption
	node.custom_minimum_size.y = 45
	node.add_theme_font_size_override("font_size", 19)
	node.add_theme_color_override("font_color", INK if prominent else PAPER)
	node.add_theme_color_override("font_hover_color", INK if prominent else PAPER)
	node.add_theme_color_override("font_pressed_color", INK if prominent else PAPER)
	node.add_theme_stylebox_override("normal", style(GOLD if prominent else Color("#173a31"), Color("#537764"), 10, 14, 4))
	node.add_theme_stylebox_override("hover", style(Color("#ffe2a8") if prominent else Color("#265345"), GOLD, 10, 14, 4))
	node.add_theme_stylebox_override("pressed", style(Color("#e2a84e") if prominent else Color("#102b25"), GOLD, 10, 14, 4))
	node.add_theme_stylebox_override("disabled", style(Color("#264238"), Color("#345649"), 10, 14, 4))
	node.pressed.connect(action)
	parent.add_child(node)
	return node

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#0a211c")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 26
	page.offset_right = -26
	page.offset_top = 18
	page.offset_bottom = -18

	var header := HBoxContainer.new()
	page.add_child(header)
	var brand := label(header, "✦   NORTH POLE POST", 20, GOLD, true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_button = button(header, "Restart", func(): overlay.popup_centered())
	reset_button.hide()

	row = BoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	page.add_child(row)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", style(Color("#102f28"), Color("#42614f"), 19, 13, 13))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(frame)
	var hero := VBoxContainer.new()
	hero.add_theme_constant_override("separation", 10)
	frame.add_child(hero)
	stage = Art.new()
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero.add_child(stage)
	present_button = Button.new()
	present_button.focus_mode = Control.FOCUS_NONE
	present_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	present_button.tooltip_text = "Tap to shake. Tap three times quickly to open."
	var invisible_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed"]:
		present_button.add_theme_stylebox_override(state, invisible_style)
	present_button.pressed.connect(tap_present)
	present_button.hide()
	stage.add_child(present_button)
	stage.resized.connect(fit_present_button)
	var machine := label(hero, "✦   THE PRESENT-O-MATIC   ✦", 16, MINT)
	machine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = .84
	panel.add_theme_stylebox_override("panel", style(Color("#142e27"), Color("#42614f"), 19, 24, 19))
	row.add_child(panel)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_theme_constant_override("separation", 9)
	panel.add_child(body)

	badge = label(body, "", 16, GOLD)
	title = label(body, "", 39, PAPER, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail = label(body, "", 18, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	editor = TextEdit.new()
	editor.placeholder_text = "One name per line\nMaya\nJordan\nSam"
	editor.custom_minimum_size.y = 128
	editor.add_theme_font_size_override("font_size", 20)
	editor.add_theme_stylebox_override("normal", style(Color("#0a231c"), Color("#60816b"), 9, 12, 8))
	editor.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, GOLD, 9, 12, 8))
	editor.text_changed.connect(update_count)
	editor.text_set.connect(update_count)
	body.add_child(editor)
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser.hasNorthPoleRosterEditor != null and browser.hasNorthPoleRosterEditor():
			web_editor_callback = JavaScriptBridge.create_callback(apply_web_roster)
			web_editor_button = button(body, "Enter names", open_web_roster)
	count_label = label(body, "", 16, MINT)
	public_toggle = CheckButton.new()
	public_toggle.text = "Public draw"
	public_toggle.custom_minimum_size.y = 42
	public_toggle.add_theme_font_size_override("font_size", 19)
	public_toggle.add_theme_color_override("font_color", PAPER)
	public_toggle.toggled.connect(show_mode_instructions)
	var draw_options := HBoxContainer.new()
	draw_options.add_theme_constant_override("separation", 10)
	body.add_child(draw_options)
	public_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draw_options.add_child(public_toggle)
	restrictions_button = button(draw_options, "Draw restrictions", show_draw_restrictions)
	restrictions_dialog = DrawRestrictions.new()
	restrictions_dialog.rules_changed.connect(update_count)
	add_child(restrictions_dialog)
	primary = button(body, "", advance, true)
	secondary = button(body, "Share gift card", share_card)
	organizer_button = button(body, "View organizer list", show_organizer_matches)
	footer = label(page, "", 15, MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	overlay = ConfirmationDialog.new()
	overlay.title = "Restart the draw?"
	overlay.dialog_text = "The current matches will be discarded."
	overlay.ok_button_text = "Restart"
	overlay.confirmed.connect(reset)
	add_child(overlay)

	organizer_dialog = AcceptDialog.new()
	organizer_dialog.title = "Organizer matches"
	organizer_dialog.ok_button_text = "Close"
	organizer_tabs = TabContainer.new()
	organizer_tabs.custom_minimum_size = Vector2(220, 180)
	organizer_dialog.add_child(organizer_tabs)

	organizer_preview_scroll = ScrollContainer.new()
	organizer_preview_scroll.name = "Card"
	organizer_preview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	organizer_preview_scroll.resized.connect(fit_organizer_preview)
	organizer_tabs.add_child(organizer_preview_scroll)
	organizer_preview = TextureRect.new()
	organizer_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	organizer_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	organizer_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	organizer_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	organizer_preview_scroll.add_child(organizer_preview)

	organizer_matches = TextEdit.new()
	organizer_matches.name = "Text"
	organizer_matches.editable = false
	organizer_matches.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	organizer_matches.add_theme_font_size_override("font_size", 19)
	organizer_matches.add_theme_stylebox_override("read_only", style(Color("#0a231c"), Color("#60816b"), 9, 12, 8))
	organizer_tabs.add_child(organizer_matches)
	organizer_copy_button = organizer_dialog.add_button("Copy text", false)
	organizer_copy_button.pressed.connect(copy_organizer_text)
	if OS.has_feature("web"):
		organizer_copy_callback = JavaScriptBridge.create_callback(organizer_copy_finished)
	organizer_share_button = organizer_dialog.add_button("Share image", true)
	organizer_share_button.pressed.connect(share_organizer_card)
	add_child(organizer_dialog)
	resized.connect(layout)
	layout()
	show_setup()

func layout() -> void:
	row.vertical = size.x < 850
	stage.custom_minimum_size.y = 145 if row.vertical else 300

func fit_present_button() -> void:
	present_button.size = Vector2(238, 218) * stage.gift_scale()
	present_button.position = (stage.size - present_button.size) * .5

func open_web_roster() -> void:
	var browser := JavaScriptBridge.get_interface("window")
	browser.editNorthPoleRoster(editor.text, web_editor_callback)

func apply_web_roster(arguments: Array) -> void:
	if phase == "setup" and not arguments.is_empty():
		editor.text = str(arguments[0])

func names_from_input() -> PackedStringArray:
	var names := PackedStringArray()
	for line in editor.text.split("\n"):
		var name_text := line.strip_edges()
		if not name_text.is_empty():
			names.append(name_text)
	return names

func update_count() -> void:
	var names := names_from_input()
	var seen := {}
	var problem := ""
	for name_text in names:
		var normalized := name_text.to_lower()
		if seen.has(normalized):
			problem = "Use different names, like Sam K. and Sam T."
			break
		if name_text.length() > 36:
			problem = "Keep each name to 36 characters or fewer."
			break
		seen[normalized] = true
	if names.size() > 60:
		problem = "Use up to 60 names per draw."
	count_label.text = "%d players • 2 minimum" % names.size() if problem.is_empty() else problem
	count_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	primary.disabled = names.size() < 2 or not problem.is_empty()
	restrictions_button.disabled = primary.disabled
	var restriction_count := restrictions_dialog.count_for(names)
	restrictions_button.text = "Draw restrictions (%d)" % restriction_count if restriction_count else "Draw restrictions"
	if web_editor_button:
		web_editor_button.text = "Enter names" if names.is_empty() else "Edit names"

func show_setup() -> void:
	phase = "setup"
	present_button.hide()
	title.text = "The Christmas\nName Draw"
	public_toggle.get_parent().show()
	show_mode_instructions(public_toggle.button_pressed)
	editor.visible = web_editor_button == null
	if web_editor_button:
		web_editor_button.show()
	editor.text = roster_draft
	count_label.show()
	primary.text = "Start the draw"
	secondary.hide()
	organizer_button.hide()
	reset_button.hide()
	update_count()

func show_mode_instructions(is_public: bool) -> void:
	if is_public:
		badge.text = "PUBLIC DRAW  /  LOBBY"
		detail.text = "Put the game on a shared screen. One person runs the draw and everyone sees the matches."
		footer.text = "PUBLIC DRAW  /  ONE HOST, ONE SCREEN"
	else:
		badge.text = "SECRET SANTA  /  LOBBY"
		detail.text = "Add your crew, then pass the device around. Everyone gets a secret match."
		footer.text = "SECRET SANTA  /  ONE DEVICE, PASS IT AROUND"

func show_draw_restrictions() -> void:
	restrictions_dialog.open_for(names_from_input())

func draw_matches() -> bool:
	var positions: Dictionary[String, int] = {}
	for i in range(roster.size()):
		positions[roster[i].to_lower()] = i

	var previous: Array[int] = []
	if positions.size() == previous_pairings.size():
		for giver in roster:
			var recipient := previous_pairings.get(giver.to_lower(), "") as String
			if not positions.has(recipient):
				previous.clear()
				break
			previous.append(positions[recipient])

	var choices: Array[Array] = []
	var has_restrictions := false
	for giver in roster.size():
		var blocked: Dictionary = restrictions_dialog.rules.get(roster[giver].to_lower(), {})
		var allowed: Array[int] = []
		for recipient in roster.size():
			if giver == recipient:
				continue
			if blocked.has(roster[recipient].to_lower()):
				has_restrictions = true
			else:
				allowed.append(recipient)
		choices.append(allowed)

	draw_order = RestrictedMatching.draw(choices, previous) if has_restrictions else make_matches(roster.size(), previous)
	if draw_order.is_empty():
		return false
	previous_pairings.clear()
	for i in range(roster.size()):
		previous_pairings[roster[i].to_lower()] = roster[draw_order[i]].to_lower()
	return true

func make_matches(player_count: int, previous: Array[int] = []) -> Array[int]:
	if player_count < 2:
		return []
	# Rejection sampling keeps the eligible assignments equally likely.
	var matches: Array[int] = []
	for i in range(player_count):
		matches.append(i)
	while true:
		matches.shuffle()
		var valid := true
		for i in range(player_count):
			if matches[i] == i:
				valid = false
				break
		if valid and (player_count == 2 or matches != previous):
			return matches
	return matches

func show_turn() -> void:
	phase = "pass"
	present_taps = 0
	present_button.show()
	stage.reveal = false
	stage.recipient = ""
	stage.burst = -1.0
	badge.text = "PLAYER %02d / %02d" % [turn + 1, roster.size()]
	title.text = roster[turn] + "’s turn"
	if public_draw:
		detail.text = "Tap the present to shake it. Three quick taps reveal the match."
		primary.text = "Reveal match"
	else:
		detail.text = "Hand the device to " + roster[turn] + ". Three quick taps open the present."
		primary.text = "Open my present"
	primary.disabled = false
	secondary.hide()
	primary.grab_focus()

func advance() -> void:
	match phase:
		"setup":
			roster = names_from_input()
			if not draw_matches():
				count_label.text = "No complete draw fits these restrictions. Remove a restriction and try again."
				return
			public_draw = public_toggle.button_pressed
			public_toggle.get_parent().hide()
			roster_draft = editor.text
			editor.hide()
			if web_editor_button:
				web_editor_button.hide()
			count_label.hide()
			reset_button.show()
			show_turn()
		"pass":
			open_present()
		"result":
			png.clear()
			turn += 1
			if turn < roster.size():
				show_turn()
				if public_draw:
					open_present()
			else:
				phase = "done"
				stage.reveal = false
				stage.recipient = ""
				stage.burst = -1
				badge.text = "DRAW COMPLETE"
				title.text = "All wrapped up!"
				detail.text = "Everyone has a match. Happy gifting!"
				secondary.hide()
				primary.text = "Back to lobby"
				organizer_button.show()
		"done":
			reset()

func show_organizer_matches() -> void:
	if phase != "done":
		return
	var matches := PackedStringArray()
	for i in range(roster.size()):
		matches.append("%s → %s" % [roster[i], roster[draw_order[i]]])
	organizer_matches.text = "\n".join(matches)
	organizer_matches.set_caret_line(0)
	organizer_matches.set_caret_column(0)
	organizer_tabs.current_tab = 0
	organizer_preview_scroll.scroll_vertical = 0
	organizer_copy_button.text = "Copy text"
	organizer_dialog.popup_centered_ratio(.78)
	organizer_share_button.disabled = organizer_png.is_empty()
	if organizer_png.is_empty():
		var card := Art.new()
		card.match_givers = roster.duplicate()
		card.match_recipients = draw_order.duplicate()
		var height := Art.MATCH_CARD_HEADER + Art.MATCH_ROW_HEIGHT * roster.size() + 44
		var image_bytes := await render_card(card, Vector2i(1024, height))
		if phase == "done":
			organizer_png = image_bytes
			organizer_share_button.disabled = organizer_png.is_empty()
			var image := Image.new()
			if image.load_png_from_buffer(organizer_png) == OK:
				organizer_preview.texture = ImageTexture.create_from_image(image)
				fit_organizer_preview()
			else:
				organizer_tabs.current_tab = 1

func fit_organizer_preview() -> void:
	if not is_instance_valid(organizer_preview) or not organizer_preview.texture:
		return
	var texture_size := organizer_preview.texture.get_size()
	var scroll_bar_width := organizer_preview_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var width := maxf(0.0, organizer_preview_scroll.size.x - scroll_bar_width)
	organizer_preview.custom_minimum_size.y = width * texture_size.y / texture_size.x

func copy_organizer_text() -> void:
	if phase != "done":
		return
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser.copyNorthPoleText != null:
			browser.copyNorthPoleText(organizer_matches.text, organizer_copy_callback)
			return
	DisplayServer.clipboard_set(organizer_matches.text)
	organizer_copy_button.text = "Copied"

func organizer_copy_finished(arguments: Array) -> void:
	if phase != "done" or not organizer_dialog.visible:
		return
	if not arguments.is_empty() and arguments[0]:
		organizer_copy_button.text = "Copied"
	else:
		organizer_tabs.current_tab = 1
		organizer_matches.select_all()
		organizer_matches.grab_focus()
		organizer_copy_button.text = "Retry copy"

func tap_present() -> void:
	if phase != "pass":
		return
	var now := Time.get_ticks_msec()
	present_taps = 1 if now - last_present_tap > PRESENT_TAP_INTERVAL_MS else present_taps + 1
	last_present_tap = now
	if present_taps == 3:
		open_present()
		return
	if tap_shake and tap_shake.is_valid():
		tap_shake.kill()
	stage.opening = .8
	tap_shake = create_tween()
	tap_shake.tween_property(stage, "opening", 0.0, .28)

func open_present() -> void:
	if phase != "pass":
		return
	phase = "opening"
	present_taps = 0
	if tap_shake and tap_shake.is_valid():
		tap_shake.kill()
	present_button.hide()
	primary.disabled = true
	reset_button.disabled = true
	detail.text = "Drawing for " + roster[turn] + "…" if public_draw else "The Present-o-Matic is shaking things up…"
	var shake := create_tween()
	shake.tween_property(stage, "opening", 1.0, .72)
	await shake.finished
	stage.opening = 0.0
	var recipient := roster[draw_order[turn]]
	stage.recipient = recipient
	stage.reveal = true
	stage.burst = 0.0
	title.text = recipient
	if public_draw:
		badge.text = "PUBLIC MATCH  /  %02d OF %02d" % [turn + 1, roster.size()]
		detail.text = "%s is shopping for %s." % [roster[turn], recipient]
		primary.text = "Reveal next match" if turn + 1 < roster.size() else "Finish draw"
	else:
		badge.text = "YOUR SECRET MATCH"
		detail.text = "You're shopping for " + recipient + ". Share the card privately or hide your match before passing the device."
		primary.text = "Hide my match"
	primary.disabled = false
	phase = "result"
	secondary.disabled = true
	secondary.show()
	primary.grab_focus()
	var current_turn := turn
	var card_bytes := await make_card(roster[turn], recipient)
	if phase == "result" and current_turn == turn:
		png = card_bytes
		secondary.disabled = png.is_empty()
	reset_button.disabled = false

func make_card(giver: String, recipient: String) -> PackedByteArray:
	var card := Art.new()
	card.giver = giver
	card.recipient = recipient
	return await render_card(card, Vector2i(720, 540))

func render_card(card: Control, dimensions: Vector2i) -> PackedByteArray:
	var viewport := SubViewport.new()
	viewport.size = dimensions
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	card.card = true
	card.size = Vector2(dimensions)
	viewport.add_child(card)
	await RenderingServer.frame_post_draw
	var card_image := viewport.get_texture().get_image()
	viewport.queue_free()
	return card_image.save_png_to_buffer()

func share_card() -> void:
	share_png(png, "north-pole-gift-card.png", "Your Secret Santa card", self)

func share_organizer_card() -> void:
	if phase == "done":
		share_png(organizer_png, "north-pole-organizer-matches.png", "Christmas organizer matches", organizer_dialog)

func share_png(image_bytes: PackedByteArray, filename: String, caption: String, parent: Node) -> void:
	if image_bytes.is_empty():
		return
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		browser.shareNorthPoleCard(Marshalls.raw_to_base64(image_bytes), filename, caption)
	else:
		var picker := FileDialog.new()
		picker.title = "Save " + caption
		picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		picker.access = FileDialog.ACCESS_FILESYSTEM
		picker.filters = PackedStringArray(["*.png ; PNG image"])
		picker.current_file = filename
		var bytes_to_save := image_bytes.duplicate()
		picker.file_selected.connect(func(path: String):
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file:
				file.store_buffer(bytes_to_save)
			else:
				detail.text = "Couldn’t save the image. Choose another location."
			picker.queue_free())
		picker.canceled.connect(picker.queue_free)
		parent.add_child(picker)
		picker.popup_centered_ratio(.65)

func reset() -> void:
	organizer_dialog.hide()
	organizer_matches.clear()
	organizer_preview.texture = null
	organizer_preview.custom_minimum_size.y = 0
	organizer_png.clear()
	png.clear()
	turn = 0
	roster.clear()
	draw_order.clear()
	if tap_shake and tap_shake.is_valid():
		tap_shake.kill()
	stage.opening = 0.0
	stage.reveal = false
	stage.recipient = ""
	stage.burst = -1
	show_setup()
