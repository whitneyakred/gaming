extends Node
## ROB-HARBOR-unavailable: the API error reaches the real crew menu.

class FailedHarbor extends "res://scripts/network/harbor_service.gd":
	var attempted: bool = false
	func call_api(_path: String, _data: Dictionary = {}) -> Dictionary:
		attempted = true
		return {"error": "The harbor is unavailable. Please try again shortly."}

class DelayedHarbor extends "res://scripts/network/harbor_service.gd":
	signal reply(value: Dictionary)
	func call_api(_path: String, _data: Dictionary = {}) -> Dictionary:
		return await reply

var solo_started := false

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var menu := CrewMenu.new()
	add_child(menu)
	var harbor := FailedHarbor.new()
	add_child(harbor)
	harbor.endpoint = "https://example.invalid"
	await harbor.host("Failure test", "")
	var passed: bool = harbor.attempted and not harbor.busy and harbor.operation.is_empty()
	passed = passed and not NetworkSession.online and harbor.peer == null
	passed = passed and menu.message.text == "The harbor is unavailable. Please try again shortly."
	var delayed := DelayedHarbor.new()
	add_child(delayed)
	delayed.endpoint = "https://example.invalid"
	for hosting in [true, false]:
		if hosting: delayed.host("Late host", "")
		else: delayed.join_crew("late-room", "")
		passed = passed and delayed.busy
		delayed.cancel_pending()
		delayed.reply.emit({"id": "late-room", "ticket": "late-ticket"})
		await get_tree().process_frame
		passed = passed and not delayed.busy and delayed.peer == null and not NetworkSession.online
	await delayed.connect_result({"id": 12, "ticket": []}, true, "", "")
	passed = passed and delayed.peer == null and not delayed.busy
	HarborService.busy = true
	HarborService.operation = "host"
	menu.solo_requested.connect(func() -> void: solo_started = true)
	menu.start_solo()
	passed = passed and solo_started and not HarborService.busy and not NetworkSession.online
	# A connected peer still waiting for a world must not queue a title change
	# that races the new solo voyage.
	solo_started = false
	var scene_before: Node = get_tree().current_scene
	NetworkSession.online = true
	NetworkSession.world_ready = false
	menu.start_solo()
	await get_tree().process_frame
	passed = passed and solo_started and not NetworkSession.online and get_tree().current_scene == scene_before
	print("Harbor degradation UI: ", "PASS" if passed else "FAIL")
	GameWindow.shutdown_audio()
	get_tree().quit(0 if passed else 1)
