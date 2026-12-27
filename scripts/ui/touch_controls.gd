extends CanvasLayer
## TouchControls — Android on-screen controls: virtual joystick,
## right-half camera drag, and Jump / Look / Run / Pause buttons.
## Visible automatically on touchscreen devices; also appears the
## first time any touch event is seen.

@onready var camera_area: Control = $CameraArea
@onready var joystick: Control = $Joystick
@onready var jump_button: Button = $JumpButton
@onready var attack_button: Button = $AttackButton
@onready var block_button: Button = $BlockButton
@onready var interact_button: Button = $InteractButton
@onready var sprint_button: Button = $SprintButton
@onready var pause_button: Button = $PauseButton
@onready var archive_button: Button = $ArchiveButton
@onready var cover_button: Button = $CoverButton
@onready var phone_button: Button = $PhoneButton


func _ready() -> void:
	add_to_group("touch_controls")
	visible = InputManager.touch_mode
	jump_button.text = tr("touch_jump")
	attack_button.text = tr("touch_attack")
	block_button.text = tr("touch_block")
	sprint_button.text = tr("touch_run")
	archive_button.text = tr("touch_archive")
	cover_button.text = tr("touch_cover")
	phone_button.text = tr("touch_phone")
	for button: Button in [jump_button, attack_button, block_button, interact_button, sprint_button, pause_button, archive_button, cover_button, phone_button]:
		_round(button, 0.4)
	_round(attack_button, 0.75, Color(0.55, 0.12, 0.08))
	set_action("")
	camera_area.gui_input.connect(_on_camera_area_input)
	jump_button.pressed.connect(func() -> void: InputManager.jump_pressed = true)
	attack_button.pressed.connect(func() -> void: InputManager.attack_pressed = true)
	block_button.toggled.connect(func(pressed: bool) -> void: InputManager.block_held = pressed)
	interact_button.pressed.connect(func() -> void: InputManager.interact_pressed = true)
	sprint_button.toggled.connect(func(pressed: bool) -> void: InputManager.sprint_held = pressed)
	pause_button.pressed.connect(func() -> void: UIManager.toggle_pause())
	archive_button.pressed.connect(func() -> void: get_tree().call_group("archive_ui", "toggle_archive"))
	cover_button.pressed.connect(func() -> void: InputManager.cover_pressed = true)
	phone_button.pressed.connect(func() -> void: InputManager.phone_pressed = true)


func set_action(text: String) -> void:
	interact_button.text = text
	interact_button.visible = text != ""
	_round(interact_button, 0.85, Color(0.75, 0.55, 0.1))


func _round(button: Button, alpha: float, color: Color = Color(0.05, 0.08, 0.07)) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(color, minf(alpha + (0.3 if state == "pressed" else 0.0), 1.0))
		style.set_corner_radius_all(60)
		style.set_border_width_all(2)
		style.border_color = Color(1, 1, 1, 0.45)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_font_size_override("font_size", 22)
	button.focus_mode = Control.FOCUS_NONE


## Buttons react only to the first finger (emulated mouse), so handle
## further fingers here: the player can run/jump while steering.
func _second_finger(event: InputEventScreenTouch) -> void:
	if not visible or not event.pressed or event.index == 0:
		return
	for button: Button in [jump_button, attack_button, block_button, interact_button, sprint_button, pause_button, archive_button, cover_button, phone_button]:
		if button.visible and button.get_global_rect().has_point(event.position):
			if button.toggle_mode:
				button.button_pressed = not button.button_pressed
			else:
				button.pressed.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_second_finger(event)
	if event is InputEventScreenTouch and not InputManager.touch_mode:
		InputManager.enable_touch_mode()
		visible = true


func _on_camera_area_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		InputManager.look_vector += drag.relative
		camera_area.accept_event()
	elif event is InputEventMouseMotion and not InputManager.touch_mode:
		# Editor testing only: on phones the emulated mouse would double the drag.
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			InputManager.look_vector += motion.relative
			camera_area.accept_event()
