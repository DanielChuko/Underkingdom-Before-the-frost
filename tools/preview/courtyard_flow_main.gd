extends "res://scripts/main.gd"
## main.gd without the prelude, for tools/preview/courtyard_flow.gd.


func _ready() -> void:
	world_env = WorldEnvironment.new()
	add_child(world_env)
	hud = HudScript.new()
	add_child(hud)
	Dialogue.dialogue_started.connect(_on_dialogue_started)
	Dialogue.dialogue_ended.connect(_on_dialogue_ended)
	cine = Cinematic.new()
	add_child(cine)
	overlay = CutsceneOverlay.new()
	add_child(overlay)
