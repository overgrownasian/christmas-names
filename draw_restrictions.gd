extends AcceptDialog

signal rules_changed

var rules: Dictionary[String, Dictionary] = {}
var names := PackedStringArray()
var giver: OptionButton
var recipient: OptionButton
var both_directions: CheckBox
var add_rule: Button
var rule_list: VBoxContainer

func _ready() -> void:
	title = "Draw restrictions"
	ok_button_text = "Done"

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	add_child(body)

	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation", 10)
	body.add_child(selectors)
	giver = make_selector(selectors, "Giver")
	recipient = make_selector(selectors, "Cannot draw")

	both_directions = CheckBox.new()
	both_directions.text = "Block both directions"
	both_directions.custom_minimum_size.y = 40
	body.add_child(both_directions)

	add_rule = Button.new()
	add_rule.text = "Add restriction"
	add_rule.custom_minimum_size.y = 42
	add_rule.pressed.connect(add_selected_rule)
	body.add_child(add_rule)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 108
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	rule_list = VBoxContainer.new()
	rule_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rule_list)

func make_selector(parent: HBoxContainer, caption: String) -> OptionButton:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	var heading := Label.new()
	heading.text = caption
	column.add_child(heading)

	var selector := OptionButton.new()
	selector.fit_to_longest_item = false
	selector.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	selector.custom_minimum_size = Vector2(110, 44)
	selector.item_selected.connect(func(_index: int): update_add_button())
	column.add_child(selector)
	return selector

func count_for(roster: PackedStringArray) -> int:
	var roster_keys: Dictionary[String, bool] = {}
	for player_name in roster:
		roster_keys[player_name.to_lower()] = true
	var count := 0
	for from_name in roster_keys:
		for to_name in rules.get(from_name, {}):
			if roster_keys.has(to_name):
				count += 1
	return count

func open_for(roster: PackedStringArray) -> void:
	names = roster
	for selector in [giver, recipient]:
		selector.clear()
		for player_name in names:
			selector.add_item(player_name)
	giver.select(0)
	recipient.select(1)
	both_directions.button_pressed = false
	refresh_rules()
	popup_centered_ratio(.85)

func update_add_button() -> void:
	add_rule.disabled = giver.selected == recipient.selected

func add_selected_rule() -> void:
	if giver.selected == recipient.selected:
		return
	var from_name := names[giver.selected].to_lower()
	var to_name := names[recipient.selected].to_lower()
	if not rules.has(from_name):
		rules[from_name] = {}
	rules[from_name][to_name] = true
	if both_directions.button_pressed:
		if not rules.has(to_name):
			rules[to_name] = {}
		rules[to_name][from_name] = true
	refresh_rules()
	rules_changed.emit()

func remove_rule(from_name: String, to_name: String) -> void:
	rules[from_name].erase(to_name)
	if rules[from_name].is_empty():
		rules.erase(from_name)
	refresh_rules()
	rules_changed.emit()

func refresh_rules() -> void:
	for child in rule_list.get_children():
		rule_list.remove_child(child)
		child.queue_free()

	var labels: Dictionary[String, String] = {}
	for player_name in names:
		labels[player_name.to_lower()] = player_name

	for player_name in names:
		var from_name := player_name.to_lower()
		for to_name in rules.get(from_name, {}):
			if labels.has(to_name):
				add_rule_row(player_name, labels[to_name], from_name, to_name)
	if rule_list.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "No restrictions for this roster."
		rule_list.add_child(empty)
	update_add_button()

func add_rule_row(giver_name: String, recipient_name: String, from_name: String, to_name: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rule_list.add_child(row)
	var match_label := Label.new()
	match_label.text = "%s cannot draw %s" % [giver_name, recipient_name]
	match_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(match_label)

	var remove := Button.new()
	remove.text = "Remove"
	remove.custom_minimum_size.y = 40
	remove.pressed.connect(remove_rule.bind(from_name, to_name))
	row.add_child(remove)
