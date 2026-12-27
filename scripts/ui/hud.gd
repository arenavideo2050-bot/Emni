class_name HUD
extends CanvasLayer
## HUD — chapter title, FPS readout, interact prompt and the
## info panel used by interactables (notice boards, documents).

@onready var chapter_label: Label = $Control/ChapterLabel
@onready var fps_label: Label = $Control/FPSLabel
@onready var prompt_label: Label = $Control/InteractPrompt
@onready var info_panel: PanelContainer = $Control/InfoPanel
@onready var info_title: Label = $Control/InfoPanel/Margin/VBox/InfoTitle
@onready var info_body: RichTextLabel = $Control/InfoPanel/Margin/VBox/InfoBody
@onready var close_button: Button = $Control/InfoPanel/Margin/VBox/CloseButton
@onready var mission_title_label: Label = $Control/MissionTitleLabel
@onready var mission_objective_label: Label = $Control/MissionObjectiveLabel
@onready var character_label: Label = $Control/CharacterLabel
@onready var toast_label: Label = $Control/ToastLabel
@onready var subtitle_label: Label = $Control/SubtitleLabel
@onready var fade_rect: ColorRect = $Control/FadeRect

var _toast_timer: float = 0.0
var _guide: Label
var _hint: Label

# Phase 7 combat readouts (built in code so the .tscn stays small).
var _health_bar: ProgressBar
var _armor_bar: ProgressBar
var _money_label: Label
var _progress_label: Label
var _encounter_label: Label
var _death_label: Label
var _ammo_label: Label
var _speed_label: Label
var _wanted_label: Label
var _hitmarker: Label
var _search_label: Label
var _cover_label: Label
var _role_label: Label
var _hit_timer: float = 0.0
var _damage_rect: ColorRect
var _radar: GameRadar
var _layout_touch: bool = false


func _ready() -> void:
	add_to_group("hud")
	prompt_label.visible = false
	info_panel.visible = false
	toast_label.visible = false
	subtitle_label.visible = false
	fade_rect.color.a = 0.0
	close_button.text = tr("menu_back")
	close_button.pressed.connect(hide_info)
	$Control/Crosshair.visible = false
	# Subtitles must draw above the cinematic bars.
	$Control.move_child(subtitle_label, -1)
	_build_combat_ui()
	_build_feedback_ui()
	_style_text()
	_guide = _make_label(20, Color(1.0, 0.86, 0.35))
	_hint = _make_label(16, Color.WHITE)
	_hint.text = tr("hud_click_to_look")
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position.y -= 70.0
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	for label: Label in [mission_title_label, mission_objective_label, subtitle_label]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_tree().root.size_changed.connect(_layout)
	_layout()


## Upright screens are narrow: drop the mission text below the top
## buttons and keep wide elements inside the screen.
func _layout() -> void:
	var portrait := UIManager.is_portrait()
	var top := 84.0 if portrait else 12.0
	mission_title_label.offset_top = top
	mission_title_label.offset_bottom = top + 28.0
	mission_objective_label.offset_top = top + 30.0
	mission_objective_label.offset_bottom = top + 80.0
	mission_objective_label.offset_left = -300.0
	mission_objective_label.offset_right = 300.0
	subtitle_label.anchor_left = 0.0
	subtitle_label.anchor_right = 1.0
	subtitle_label.offset_left = 24.0
	subtitle_label.offset_right = -24.0
	subtitle_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_layout_bars(portrait)


## Health under the taka counter on PC. On phones the bottom-left belongs
## to the virtual joystick, so the bars sit under the radar instead.
func _layout_bars(portrait: bool) -> void:
	if _health_bar == null or _armor_bar == null:
		return
	if InputManager.touch_mode:
		for bar: ProgressBar in [_health_bar, _armor_bar]:
			bar.anchor_left = 1.0
			bar.anchor_right = 1.0
			bar.anchor_top = 0.0
			bar.anchor_bottom = 0.0
		_health_bar.offset_left = -176.0
		_health_bar.offset_right = -16.0
		_health_bar.offset_top = 210.0
		_health_bar.offset_bottom = 226.0
		_armor_bar.offset_left = -176.0
		_armor_bar.offset_right = -16.0
		_armor_bar.offset_top = 230.0
		_armor_bar.offset_bottom = 241.0
		# The joystick owns the bottom-left corner, so the speed readout
		# rides above the objective line in the middle.
		if _speed_label != null:
			_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_speed_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			_speed_label.offset_left = -140.0
		_speed_label.offset_right = 140.0
		_speed_label.offset_top = -196.0
		_speed_label.offset_bottom = -164.0
		return
	var bottom := -150.0 if portrait else -78.0
	for bar: ProgressBar in [_health_bar, _armor_bar]:
		bar.anchor_left = 0.0
		bar.anchor_right = 0.0
		bar.anchor_top = 1.0
		bar.anchor_bottom = 1.0
	if _speed_label != null:
		_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_speed_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_speed_label.offset_left = 18.0
		_speed_label.offset_right = 300.0
		_speed_label.offset_top = -172.0
		_speed_label.offset_bottom = -138.0
	_health_bar.offset_left = 16.0
	_health_bar.offset_right = 276.0
	_health_bar.offset_top = bottom
	_health_bar.offset_bottom = bottom + 16.0
	_armor_bar.offset_left = 16.0
	_armor_bar.offset_right = 276.0
	_armor_bar.offset_top = bottom + 20.0
	_armor_bar.offset_bottom = bottom + 31.0


## Outlines keep text readable over bright sky and walls.
func _style_text() -> void:
	for label in $Control.find_children("*", "Label", true, false):
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	fps_label.visible = false
	mission_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))


## Phase 22: hit markers and the police search readout.
func _build_feedback_ui() -> void:
	_hitmarker = _make_label(34, Color(1.0, 0.95, 0.85))
	_hitmarker.text = "×"
	_hitmarker.visible = false
	_hitmarker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hitmarker.offset_left = -40.0
	_hitmarker.offset_right = 40.0
	_hitmarker.offset_top = -60.0
	_hitmarker.offset_bottom = -10.0
	_search_label = _make_label(18, Color(1.0, 0.6, 0.4))
	_search_label.text = ""
	_search_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_search_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_search_label.offset_left = -300.0
	_search_label.offset_right = -16.0
	_search_label.offset_top = 118.0
	_search_label.offset_bottom = 142.0
	_cover_label = _make_label(16, Color(0.75, 0.92, 1.0))
	_cover_label.text = ""
	_cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cover_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_cover_label.offset_left = 18.0
	_cover_label.offset_top = -208.0
	_cover_label.offset_right = 320.0
	_cover_label.offset_bottom = -184.0
	_role_label = _make_label(15, Color(0.82, 0.86, 0.95))
	_role_label.text = ""
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_role_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_role_label.offset_left = 18.0
	_role_label.offset_top = 98.0
	_role_label.offset_right = 340.0
	_role_label.offset_bottom = 120.0


## A hit landed. `aimed` shots flash hot.
func show_hitmarker(aimed: bool = false) -> void:
	if _hitmarker == null:
		return
	_hitmarker.text = "✷" if aimed else "×"
	_hitmarker.add_theme_color_override("font_color",
		Color(1.0, 0.42, 0.3) if aimed else Color(1.0, 0.95, 0.85))
	_hitmarker.visible = true
	_hitmarker.modulate.a = 1.0
	_hit_timer = 0.45


## The role line that goes with the current protagonist.
func set_character_role(text: String) -> void:
	if _role_label == null:
		return
	_role_label.text = text


## "IN COVER" / "EXPOSED" under the health bars.
func set_cover_state(text: String) -> void:
	if _cover_label == null:
		return
	_cover_label.text = text


## "SEARCHING" while the patrol sweeps your last known position.
func set_search_state(text: String) -> void:
	if _search_label == null:
		return
	_search_label.text = text


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Control.add_child(label)
	return label


## Arrow + distance that follows the objective, clamped to the screen
## edge when it is out of view.
func point_to(marker: Node3D, player: Node3D, enabled: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	_guide.visible = enabled and camera != null
	if not _guide.visible:
		return
	var view: Vector2 = $Control.size
	var target := marker.global_position + Vector3(0, 2.4, 0)
	var local := camera.global_transform.affine_inverse() * target
	var screen := camera.unproject_position(target)
	var metres := int(player.global_position.distance_to(marker.global_position))
	var arrow := "▼"
	if local.z > 0.0 or screen.x < 40.0 or screen.x > view.x - 40.0:
		var right := local.x >= 0.0
		arrow = "▶" if right else "◀"
		screen = Vector2(view.x - 70.0 if right else 70.0, view.y * 0.45)
	_guide.text = "%s\n%d m" % [arrow, metres]
	_guide.reset_size()
	_guide.position = Vector2(screen.x - _guide.size.x * 0.5,
		clampf(screen.y - _guide.size.y, 80.0, view.y - 200.0))


func _process(delta: float) -> void:
	if _damage_rect != null and _damage_rect.color.a > 0.0:
		_damage_rect.color.a = maxf(_damage_rect.color.a - delta * 1.1, 0.0)
	if InputManager.touch_mode != _layout_touch:
		_layout_touch = InputManager.touch_mode
		_layout()
	_hint.visible = not InputManager.touch_mode and OS.has_feature("web") \
		and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not UIManager.needs_cursor() \
		and not CutscenePlayer.is_playing
	if _hit_timer > 0.0:
		_hit_timer = maxf(_hit_timer - delta, 0.0)
		if _hitmarker != null:
			_hitmarker.modulate.a = clampf(_hit_timer / 0.45, 0.0, 1.0)
			if _hit_timer <= 0.0:
				_hitmarker.visible = false
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.modulate.a = clampf(_toast_timer, 0.0, 1.0)
		if _toast_timer <= 0.0:
			toast_label.visible = false


## Phase 21: photo mode wants the street, not the interface. Hides every
## control layer except the fade, which stays available to the caller.
func set_photo_hidden(hidden: bool) -> void:
	var control := get_node_or_null("Control") as Control
	if control != null:
		control.visible = not hidden
	var radar := get_node_or_null("Radar") as CanvasItem
	if radar != null:
		radar.visible = not hidden


func set_chapter_title(title: String) -> void:
	chapter_label.text = title


func set_mission(title: String, objective: String) -> void:
	if title == "":
		mission_title_label.visible = false
		mission_objective_label.visible = false
		return
	mission_title_label.text = title
	mission_objective_label.text = objective
	mission_title_label.visible = true
	mission_objective_label.visible = true


func set_character_name(character_name: String) -> void:
	character_label.text = character_name


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_label.visible = true
	_toast_timer = 3.0


func show_subtitle(text: String) -> void:
	subtitle_label.text = text
	subtitle_label.visible = text != ""


func set_fade(alpha: float) -> void:
	fade_rect.color.a = clampf(alpha, 0.0, 1.0)


func set_letterbox(enabled: bool) -> void:
	get_tree().call_group("touch_controls", "set_visible", not enabled and InputManager.touch_mode)
	$Control/LetterboxTop.visible = enabled
	$Control/LetterboxBottom.visible = enabled


func set_interact_prompt(prompt: String) -> void:
	prompt_label.text = prompt
	# Touch screens show the action on the button instead of "E — ...".
	prompt_label.visible = prompt != "" and not InputManager.touch_mode
	get_tree().call_group("touch_controls", "set_action", _touch_label_for(prompt))


## Touch screens show a single verb on the action button, so the prompt
## itself has to be mapped to the matching verb.
func _touch_label_for(prompt: String) -> String:
	if prompt == "":
		return ""
	if prompt == tr("hud_prompt_talk"):
		return tr("hud_touch_talk")
	if prompt == tr("hud_prompt_vehicle"):
		return tr("hud_touch_drive")
	if prompt.begins_with(str(tr("hud_prompt_weapon")).split("%")[0]):
		return tr("hud_touch_pickup")
	return tr("hud_touch_look")


func show_info(title: String, body: String) -> void:
	info_title.text = title
	info_body.text = body
	info_panel.visible = true
	UIManager.set_cursor_needed("info", true)


func hide_info() -> void:
	info_panel.visible = false
	UIManager.set_cursor_needed("info", false)


# --- Phase 7: combat HUD -----------------------------------------------------

func _build_combat_ui() -> void:
	_health_bar = _make_bar(Color(0.78, 0.16, 0.13), 16.0)
	_armor_bar = _make_bar(Color(0.25, 0.55, 0.85), 10.0)
	_armor_bar.visible = false
	for bar: ProgressBar in [_health_bar, _armor_bar]:
		bar.anchor_left = 0.0
		bar.anchor_right = 0.0
		bar.anchor_top = 1.0
		bar.anchor_bottom = 1.0
	_money_label = _make_label(20, Color(1.0, 0.9, 0.55))
	_money_label.text = ""
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_money_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_money_label.offset_left = 18.0
	_money_label.offset_top = 46.0
	_money_label.offset_right = 320.0
	_money_label.offset_bottom = 74.0
	_progress_label = _make_label(17, Color(1.0, 0.78, 0.4))
	_progress_label.text = ""
	_progress_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_progress_label.offset_left = -260.0
	_progress_label.offset_right = 260.0
	_progress_label.offset_top = -156.0
	_progress_label.offset_bottom = -130.0
	_encounter_label = _make_label(16, Color(1.0, 0.55, 0.45))
	_encounter_label.text = ""
	_encounter_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_encounter_label.offset_left = -240.0
	_encounter_label.offset_right = 240.0
	_encounter_label.offset_top = 92.0
	_encounter_label.offset_bottom = 116.0
	_ammo_label = _make_label(18, Color(0.94, 0.9, 0.76))
	_ammo_label.text = ""
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ammo_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_ammo_label.offset_left = 18.0
	_ammo_label.offset_top = 76.0
	_ammo_label.offset_right = 320.0
	_ammo_label.offset_bottom = 104.0
	_speed_label = _make_label(22, Color(0.85, 0.95, 1.0))
	_speed_label.text = ""
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_speed_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_speed_label.offset_left = 18.0
	_speed_label.offset_top = -172.0
	_speed_label.offset_right = 300.0
	_speed_label.offset_bottom = -138.0
	_death_label = _make_label(44, Color(0.95, 0.3, 0.25))
	_death_label.text = tr("hud_player_down")
	_death_label.visible = false
	_death_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_death_label.offset_left = -420.0
	_death_label.offset_right = 420.0
	_death_label.offset_top = -40.0
	_death_label.offset_bottom = 40.0
	_damage_rect = ColorRect.new()
	_damage_rect.color = Color(0.7, 0.05, 0.05, 0.0)
	_damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Control.add_child(_damage_rect)
	# Behind the text, above the 3D world.
	$Control.move_child(_damage_rect, 0)
	# Phase 9: wanted stars sit just under the radar dial.
	_wanted_label = _make_label(26, Color(1.0, 0.55, 0.35))
	_wanted_label.text = ""
	_wanted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wanted_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_wanted_label.offset_left = -220.0
	_wanted_label.offset_right = -16.0
	_wanted_label.offset_top = 78.0 + 124.0 + 4.0
	_wanted_label.offset_bottom = 78.0 + 124.0 + 40.0
	_radar = GameRadar.new()
	add_child(_radar)


func _make_bar(color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = 100.0
	bar.custom_minimum_size = Vector2(0.0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	background.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	$Control.add_child(bar)
	return bar


func set_health(value: float, max_value: float) -> void:
	if _health_bar == null:
		return
	_health_bar.max_value = maxf(max_value, 1.0)
	_health_bar.value = clampf(value, 0.0, max_value)


func set_armor(value: float, max_value: float) -> void:
	if _armor_bar == null:
		return
	_armor_bar.max_value = maxf(max_value, 1.0)
	_armor_bar.value = clampf(value, 0.0, max_value)
	_armor_bar.visible = value > 0.5


## Phase 8: firearm readout under the money counter. Fists show nothing.
func set_weapon_state(kind: String, ammo: int) -> void:
	if _ammo_label == null:
		return
	if kind == "" or kind == "fists" or ammo <= 0:
		_ammo_label.text = ""
		return
	_ammo_label.text = "%s · %d" % [tr("weapon_%s" % kind), ammo]


## Phase 8: km/h while driving; pass -1 when on foot.
func set_vehicle_speed(kmh: int) -> void:
	if _speed_label == null:
		return
	_speed_label.text = "" if kmh < 0 else tr("hud_vehicle_speed") % kmh
	_speed_label.visible = kmh >= 0


## Phase 9: one star per wanted level; empty when the streets are calm.
func set_wanted(level: int) -> void:
	if _wanted_label == null:
		return
	var stars := clampi(level, 0, 5)
	_wanted_label.text = "" if stars == 0 else "★".repeat(stars)
	# Four and five stars are the heavy end of the scale: the label runs hot.
	_wanted_label.modulate = Color(1.0, 0.55, 0.35, 1.0) if stars > 0 else Color(1, 1, 1, 1)
	if stars >= 4:
		_wanted_label.modulate = Color(1.0, 0.32, 0.3, 1.0)


func set_money(amount: int) -> void:
	if _money_label != null:
		_money_label.text = "৳ %d" % amount


func set_objective_progress(text: String) -> void:
	if _progress_label == null:
		return
	_progress_label.text = text
	_progress_label.visible = text != ""


func set_encounter(alive: int, total: int) -> void:
	if _encounter_label == null:
		return
	if alive <= 0:
		_encounter_label.text = ""
		return
	if total > 0:
		_encounter_label.text = tr("hud_enemies") % [alive, total]
	else:
		_encounter_label.text = tr("hud_enemies_alive") % alive


func flash_damage() -> void:
	if _damage_rect != null:
		_damage_rect.color.a = 0.32


func show_death(text: String) -> void:
	if _death_label != null:
		_death_label.text = text
		_death_label.visible = true


func hide_death() -> void:
	if _death_label != null:
		_death_label.visible = false
