extends CanvasLayer
## Runs outside the suspended game, including when moved out of its SubViewport.
var game: IslandGame
var root: Control
var panel: PanelContainer
var ready_button: HarborButton

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = HarborTheme.menu_theme()
	add_child(root)
	var shade := ColorRect.new()
	shade.color = HarborTheme.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",HarborTheme.panel())
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	panel.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var close := HarborTheme.button("X",game.cancel_briefing)
	close.compact_icon = true
	close.tooltip_text = "Leave minigame"
	heading.add_child(close)
	var title := HarborTheme.label("Coconut Island" if game is CollectIsland else game.scene_file_path.get_file().get_basename().capitalize(),24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var text := game.intro_message if not game.intro_message.is_empty() else "Collect all the coconuts! Walk over each coconut to pick it up."
	var instructions := HarborTheme.label(game.clearing_text(text),20)
	instructions.name = "Instructions"
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(instructions)
	ready_button = HarborTheme.button("I'm Ready!",func() -> void:
		ready_button.disabled = true
		game.start_game.call_deferred())
	ready_button.positive = true
	column.add_child(ready_button)
	panel.minimum_size_changed.connect(layout.call_deferred)
	root.resized.connect(layout)
	layout()
	HarborTheme.reveal(panel)
	ready_button.grab_focus.call_deferred()

func layout() -> void:
	panel.size = Vector2(minf(620,root.size.x-32),minf(350,root.size.y-32))
	panel.position = (root.size-panel.size)*0.5

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		game.cancel_briefing()
	elif HarborTheme.trap_focus(root,event):
		get_viewport().set_input_as_handled()
