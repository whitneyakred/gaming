@tool
class_name FruitBush
extends Node2D

## A bush you can pick fruit from with E (used on Parrot Point).
## Set Fruit Id to any catalog item (scripts/item-system/items.gd); the bush
## colours itself to match. Bushes never run out.

const FRUIT_COLORS: Dictionary[StringName, Color] = {
	&"mango": Color8(245, 150, 40),
	&"banana": Color8(245, 220, 70),
	&"papaya": Color8(235, 95, 110),
}

@export var fruit_id: StringName = &"mango":
	set(value):
		fruit_id = value
		queue_redraw()


func get_fruit_color() -> Color:
	return FRUIT_COLORS.get(fruit_id, Color.WHITE)


var pick_time: float = 0.0
func _process(delta: float) -> void:
	if pick_time > 0:
		pick_time = maxf(0, pick_time-delta)
		queue_redraw()

func _draw() -> void:
	var plant: String = {&"mango":"mango_bush", &"banana":"banana_plant", &"papaya":"papaya_tree"}.get(fruit_id, "mango_bush")
	var state := "_full.png"
	var frames := 1
	var frame := 0
	if pick_time > 0.6:
		state = "_shake_3f.png"
		frames = 3
		frame = mini(2, int((0.9-pick_time)*10))
	elif pick_time > 0: state = "_picked.png"
	var path := "parrot_point_island/3_fruit_plants/" + plant + state
	var size := MinigameArt.texture(path).get_size() * Vector2(1.25/frames,1.25)
	MinigameArt.draw(self, path, Vector2(-size.x/2, -size.y+10), 1.25, frames, frame)

func picked() -> void:
	pick_time = 0.9
	queue_redraw()
