extends CanvasLayer
## TouchControls — Android on-screen controls: virtual joystick,
## right-half camera drag, and Jump / Look / Run / Pause buttons.
## Visible automatically on touchscreen devices; also appears the
## first time any touch event is seen.

@onready var camera_area: Control = $CameraArea
@onready var joystick: Control = $Joystick
@onready var jump_button: Button = $JumpButton
@onready var interact_button: Button = $InteractButton
@onready var sprint_button: Button = $SprintButton
@onready var pause_button: Button = $PauseButton
@onready var archive_button: Button = $ArchiveButton


func _ready() -> void:
	visible = InputManager.touch_mode
	camera_area.gui_input.connect(_on_camera_area_input)
	jump_button.pressed.connect(func() -> void: InputManager.jump_pressed = true)
	interact_button.pressed.connect(func() -> void: InputManager.interact_pressed = true)
	sprint_button.toggled.connect(func(pressed: bool) -> void: InputManager.sprint_held = pressed)
	pause_button.pressed.connect(func() -> void: UIManager.toggle_pause())
	archive_button.pressed.connect(func() -> void: get_tree().call_group("archive_ui", "toggle_archive"))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not InputManager.touch_mode:
		InputManager.enable_touch_mode()
		visible = true


func _on_camera_area_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		InputManager.look_vector += drag.relative
		camera_area.accept_event()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			InputManager.look_vector += motion.relative
			camera_area.accept_event()
