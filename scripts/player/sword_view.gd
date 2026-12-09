extends Node3D
## The envoy's sword in first person. Added under the player's camera once
## the sword is picked up; Q (or 1) draws and sheathes it. Drawn, the flag
## "sword_equipped" is set (the Foreman checks it at the dig).

const H := preload("res://scripts/world/heraldry.gd")

const DRAWN := Vector3(0.3, -0.34, -0.55)
const SHEATHED := Vector3(0.42, -0.95, -0.4)

var drawn := false
var _sword: Node3D
var _time := 0.0
var _tween: Tween


func _ready() -> void:
	_sword = Node3D.new()
	add_child(_sword)
	var blade := H.sword(_sword, Vector3.ZERO, 0.0, 1.0)
	# Held in the right hand, point up and forward, edge towards the view.
	blade.position = Vector3(0, 0.3, 0)
	_sword.rotation = Vector3(-0.55, 0.25, -0.2)
	for g in _sword.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sword.position = SHEATHED
	visible = false


func set_drawn(value: bool, announce := true) -> void:
	if value == drawn:
		return
	drawn = value
	GameState.set_flag("sword_equipped", drawn)
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_sword, "position", DRAWN if drawn else SHEATHED, 0.35)
	if not drawn:
		_tween.tween_callback(func() -> void: visible = false)
	if announce:
		GameState.toast("Sword drawn." if drawn else "Sword sheathed.")


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.has_flag("has_sword") or Dialogue.is_active():
		return
	if event.is_action_pressed("weapon"):
		var p := get_parent()
		while p != null and not p.has_method("set_controls"):
			p = p.get_parent()
		if p != null and not p.controls_enabled:
			return
		get_viewport().set_input_as_handled()
		set_drawn(not drawn)


func _process(delta: float) -> void:
	if not drawn:
		return
	_time += delta
	# A slow sway, as if held at the ready.
	_sword.position = _sword.position.lerp(DRAWN + Vector3(sin(_time * 0.9) * 0.006, sin(_time * 1.7) * 0.004, 0), clampf(delta * 4.0, 0.0, 1.0))
