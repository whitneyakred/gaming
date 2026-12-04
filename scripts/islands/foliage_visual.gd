class_name FoliageVisual
extends Node2D
var forest: IslandFoliage
var entry: Dictionary
var previous_id := ""
var previous_stump := false
var previous_obscured := false
var previous_flash := 0.0
var redraws := 0
var previous_health := -1.0

func present(value: Dictionary) -> void:
	entry = value
	var stump: bool = forest.changes.get(entry.id, {}).get("hits", 0) == 3
	var obscured := forest.obscures_player(entry)
	var flash: float = forest.flashes.get(entry.id, 0.0)
	var health := forest.health_fraction(entry)
	if health != previous_health or previous_id != entry.id or previous_stump != stump or previous_obscured != obscured or flash > 0.0 or previous_flash > 0.0:
		queue_redraw()
	previous_health = health
	previous_id = entry.id
	previous_stump = stump
	previous_obscured = obscured
	previous_flash = flash

func _draw() -> void:
	if not entry.is_empty():
		redraws += 1
		forest.paint(self,entry)
		forest.paint_health(self,entry)
