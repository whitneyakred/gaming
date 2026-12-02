class_name VoyageTutorial
extends CanvasLayer
## Requested only by menu-to-voyage transitions, never by island returns.
signal dismissed

static var requested: bool = false
const PAGE_TITLES: PackedStringArray = ["Goal", "To Set Sail", "Steering", "Survive"]

@export var pages: Array[Texture2D] = []
@export var maximum_popup_size := Vector2(500, 600)
@export_range(0.5, 0.9, 0.01) var viewport_fraction: float = 0.82
var page_index: int = 0
var _locked_player: CharacterBody2D

@onready var screen: Control = $Screen
@onready var card: Control = $Screen/Card
@onready var page_image: TextureRect = $Screen/Card/Page
@onready var previous_button: Button = $Screen/Card/Previous
@onready var next_button: Button = $Screen/Card/Next
@onready var indicator: Label = $Screen/Card/Indicator
@onready var close_button: Button = $Screen/Card/Close
@onready var finish_button: Button = $Screen/Card/Start

func _ready() -> void:
	add_to_group("voyage_tutorial")
	screen.theme = HarborTheme.menu_theme()
	for button in [previous_button, next_button, close_button, finish_button]:
		_style_page_button(button)
	indicator.add_theme_color_override("font_color", Color("432719"))
	indicator.add_theme_font_size_override("font_size", 16)
	previous_button.pressed.connect(func() -> void: show_page(page_index - 1))
	next_button.pressed.connect(func() -> void: show_page(page_index + 1))
	close_button.pressed.connect(close)
	finish_button.pressed.connect(close)
	screen.resized.connect(_layout)
	visible = false
	if requested:
		requested = false
		open()
	else:
		set_process(false)

static func is_open(tree: SceneTree) -> bool:
	var popup := tree.get_first_node_in_group("voyage_tutorial") as VoyageTutorial
	return is_instance_valid(popup) and popup.visible

func open() -> void:
	if pages.size() != PAGE_TITLES.size() or pages.has(null):
		push_error("Voyage tutorial requires its four page textures.")
		return
	show()
	set_process(true)
	_lock_local_player()
	_layout()
	show_page(0)
	next_button.grab_focus()

func show_page(index: int) -> void:
	page_index = clampi(index, 0, pages.size() - 1)
	page_image.texture = pages[page_index]
	page_image.tooltip_text = PAGE_TITLES[page_index]
	indicator.text = "%d / %d" % [page_index + 1, pages.size()]
	previous_button.disabled = page_index == 0
	next_button.disabled = page_index == pages.size() - 1
	finish_button.visible = page_index == pages.size() - 1
	_layout()
	if finish_button.visible:
		finish_button.grab_focus()
	elif previous_button.has_focus() and previous_button.disabled:
		next_button.grab_focus()

func close() -> void:
	if not visible:
		return
	hide()
	set_process(false)
	_unlock_player()
	var focus := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus) and screen.is_ancestor_of(focus):
		focus.release_focus()
	dismissed.emit()

func _process(_delta: float) -> void:
	# Co-op creates the local crew after the main scene has entered the tree.
	_lock_local_player()

func _lock_local_player() -> void:
	var crew: CharacterBody2D
	if NetworkSession.online:
		crew = NetworkSession.players.get(NetworkSession.local_id) as CharacterBody2D
	else:
		crew = get_parent().get_node_or_null("Ship/Player") as CharacterBody2D
	if crew == _locked_player:
		return
	_unlock_player()
	_locked_player = crew
	if is_instance_valid(crew):
		crew.set("tutorial_open", true)
		crew.velocity = Vector2.ZERO

func _unlock_player() -> void:
	if is_instance_valid(_locked_player):
		_locked_player.set("tutorial_open", false)
	_locked_player = null

func _exit_tree() -> void:
	_unlock_player()

func _style_page_button(button: Button) -> void:
	# The uploaded parchment is the entire visible interface.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("432719"))
	button.add_theme_color_override("font_hover_color", Color("a54b32"))
	button.add_theme_color_override("font_pressed_color", Color("722e20"))
	button.add_theme_color_override("font_disabled_color", Color(0.26, 0.15, 0.10, 0.25))
	button.add_theme_font_size_override("font_size", 22 if button == finish_button else (26 if button == close_button else 34))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_entered.connect(func() -> void: _hover_button(button, true))
	button.mouse_exited.connect(func() -> void: _hover_button(button, false))
	button.focus_entered.connect(func() -> void: _hover_button(button, true))
	button.focus_exited.connect(func() -> void: _hover_button(button, false))

func _hover_button(button: Button, hovered: bool) -> void:
	var previous: Tween = button.get_meta("hover_tween") as Tween if button.has_meta("hover_tween") else null
	if previous != null:
		previous.kill()
	button.pivot_offset = button.size * 0.5
	if GameWindow.preferences.reduced_motion or button.disabled:
		button.scale = Vector2.ONE
		return
	var tween := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * (1.1 if hovered else 1.0), 0.12)
	button.set_meta("hover_tween", tween)

func _layout() -> void:
	if pages.is_empty():
		return
	var available := screen.size * viewport_fraction
	var bounds := Vector2(minf(maximum_popup_size.x, available.x), minf(maximum_popup_size.y, available.y))
	var image_size := pages[page_index].get_size()
	var factor := minf(bounds.x / image_size.x, bounds.y / image_size.y)
	card.size = image_size * factor
	card.position = (screen.size - card.size) * 0.5
	_place_button(close_button, Vector2(0.88, 0.065), Vector2(44, 40))
	_place_button(previous_button, Vector2(0.065, 0.5), Vector2(48, 48))
	_place_button(next_button, Vector2(0.935, 0.5), Vector2(48, 48))
	_place_button(finish_button, Vector2(0.5, 0.945), Vector2(170, 40))
	indicator.size = Vector2(70, 24)
	indicator.position = card.size * Vector2(0.5, 0.90 if finish_button.visible else 0.945) - indicator.size * 0.5

func _place_button(button: Button, center: Vector2, dimensions: Vector2) -> void:
	button.size = dimensions
	button.position = card.size * center - button.size * 0.5
	button.pivot_offset = button.size * 0.5

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if HarborTheme.trap_focus(screen, event):
		return
	# Pointer events and activation reach the popup buttons, never the world.
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	if event.is_action("ui_accept") or event.is_action("ui_select"):
		return
	if event.is_action_pressed("ui_left") and not event.is_echo():
		show_page(page_index - 1)
	elif event.is_action_pressed("ui_right") and not event.is_echo():
		show_page(page_index + 1)
	get_viewport().set_input_as_handled()
