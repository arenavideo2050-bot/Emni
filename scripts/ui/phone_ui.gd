class_name PhoneUI
extends Control
## PhoneUI — the phone in the pocket (Phase 22).
##
## Tab opens it over the game (which keeps running, like a real phone held in
## one hand). Four screens, left/right or the buttons at the top to move
## between them:
##
##   MAP      — where you are, what the objective is, and how far it is;
##   RADIO    — the dial from RadioStation, tune it here or with R in a car;
##   GALLERY  — the photo mode folder: how many shots, and where they go;
##   INFO     — the clock, the weather, taka, stars and the chapter.
##
## While it is open the player is locked out of movement and the cursor is
## freed, so the buttons work with a mouse on desktop and a tap on mobile.

const TABS: Array[String] = ["map", "radio", "gallery", "info"]

@onready var title_label: Label = $Dim/Panel/Margin/VBox/Title
@onready var body_label: RichTextLabel = $Dim/Panel/Margin/VBox/Body
@onready var footer_label: Label = $Dim/Panel/Margin/VBox/Footer
@onready var tab_buttons: HBoxContainer = $Dim/Panel/Margin/VBox/Tabs

var _open: bool = false
var _tab: int = 0
var _radio: Node = null
var _photo: Node = null
var _clock: Node = null
var _weather: Node = null
var _pursuit: Node = null


func _ready() -> void:
	add_to_group("phone")
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var buttons := tab_buttons.get_children()
	for i in buttons.size():
		var button := buttons[i] as Button
		if button == null:
			continue
		button.pressed.connect(select_tab.bind(i))
	_refresh()


## The game scene hands over the systems the phone reads from.
func bind(radio: Node, photo: Node, clock: Node, weather: Node, pursuit: Node) -> void:
	_radio = radio
	_photo = photo
	_clock = clock
	_weather = weather
	_pursuit = pursuit
	_refresh()


func is_open() -> bool:
	return _open


func tab_name() -> String:
	return TABS[clampi(_tab, 0, TABS.size() - 1)]


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	set_process_unhandled_input(true)
	if is_inside_tree():
		get_tree().call_group("player", "set_input_locked", true)
		UIManager.set_cursor_needed("phone", true)
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if is_inside_tree():
		get_tree().call_group("player", "set_input_locked", false)
		UIManager.set_cursor_needed("phone", false)
		UIManager.capture_mouse()


func select_tab(index: int) -> void:
	_tab = clampi(index, 0, TABS.size() - 1)
	_refresh()


func next_tab() -> void:
	_tab = (_tab + 1) % TABS.size()
	_refresh()


func previous_tab() -> void:
	_tab = (_tab - 1 + TABS.size()) % TABS.size()
	_refresh()


## Press the phone's action while a screen is up: RADIO tunes, GALLERY shoots.
func use_current_tab() -> String:
	match tab_name():
		"radio":
			if _radio != null and _radio.has_method("tune_next"):
				var name := str(_radio.call("tune_next"))
				_refresh()
				return name
		"gallery":
			if _photo != null and _photo.has_method("capture"):
				_photo.call("capture")
				_refresh()
				return "gallery"
	return ""


func _process(_delta: float) -> void:
	# Touch / gamepad: the button sets the flag, this drains it.
	if InputManager.phone_pressed:
		InputManager.phone_pressed = false
		toggle()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed("phone"):
			open()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("phone") or event.is_action_pressed("pause"):
		close()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right"):
		next_tab()
	elif event.is_action_pressed("ui_left"):
		previous_tab()
	elif event.is_action_pressed("attack") or event.is_action_pressed("interact"):
		use_current_tab()


func _refresh() -> void:
	if title_label == null:
		return
	title_label.text = tr("phone_title") % tr("phone_tab_" + tab_name())
	footer_label.text = tr("phone_footer")
	var buttons := tab_buttons.get_children()
	for i in buttons.size():
		var button := buttons[i] as Button
		if button == null:
			continue
		button.disabled = i == _tab
	body_label.text = _body_text()


func _body_text() -> String:
	match tab_name():
		"map":
			return _map_text()
		"radio":
			return _radio_text()
		"gallery":
			return _gallery_text()
		_:
			return _info_text()


func _map_text() -> String:
	var lines: Array[String] = []
	var player := _first_in_group("player")
	var marker := _first_in_group("mission_marker")
	if player != null:
		var pos: Vector3 = (player as Node3D).global_position
		lines.append(tr("phone_map_you") % "[%d, %d]" % [int(pos.x), int(pos.z)])
		if marker != null:
			var distance := pos.distance_to((marker as Node3D).global_position)
			lines.append(tr("phone_map_objective") % int(distance))
	if lines.is_empty():
		lines.append(tr("phone_map_none"))
	if _pursuit != null and _pursuit.has_method("search_state"):
		var state := str(_pursuit.call("search_state"))
		lines.append(tr("phone_map_police") % tr("phone_police_" + state))
	return "\n".join(lines)


func _radio_text() -> String:
	if _radio == null:
		return tr("phone_map_none")
	var lines: Array[String] = []
	var current := str((_radio.call("current_station") as Dictionary).get("name", ""))
	lines.append(tr("phone_radio_now") % current)
	lines.append(tr("phone_radio_stations") % int(_radio.call("station_count")))
	var dj := str(_radio.call("dj_line")) if _radio.has_method("dj_line") else ""
	if dj != "":
		lines.append(dj)
	return "\n".join(lines)


func _gallery_text() -> String:
	if _photo == null:
		return tr("phone_map_none")
	return (tr("phone_gallery_count") % int(_photo.call("photo_count"))) + "\n" \
		+ (tr("phone_gallery_dir") % str(_photo.call("photo_dir")))


func _info_text() -> String:
	var lines: Array[String] = []
	if _clock != null:
		var hour := float(_clock.get("hour"))
		lines.append(tr("phone_info_clock") % "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)])
	if _weather != null:
		var label := str(_weather.call("current_weather"))
		lines.append(tr("phone_info_weather") % tr("weather_" + label))
	lines.append(tr("phone_info_money") % CombatSystem.money)
	lines.append(tr("phone_info_heat") % int(CombatSystem.kills))
	return "\n".join(lines)


func _first_in_group(group: String) -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(group)
