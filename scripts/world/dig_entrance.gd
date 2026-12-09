extends Node3D
## The mine entrance at the dig site. Until the Foreman has let the envoy
## through with his sword drawn (flags "dig_open" and "sword_equipped"), an
## invisible bar keeps him out and a step towards it says why. Past the bar,
## a trigger a few metres down emits `entered`. Local +X points into the mine.

signal entered

var half_width := 1.5
var _bar: StaticBody3D
var _shape: CollisionShape3D
var _warned := false


func _ready() -> void:
	_bar = StaticBody3D.new()
	_bar.position = Vector3(0.3, 1.5, 0)
	add_child(_bar)
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.3, 3.0, half_width * 2.0)
	_shape.shape = bs
	_bar.add_child(_shape)
	var near := _area(Vector3(-1.0, 1.0, 0), Vector3(1.6, 2.0, half_width * 2.0))
	near.body_entered.connect(_on_near)
	near.body_exited.connect(func(_b: Node3D) -> void: _warned = false)
	var inside := _area(Vector3(4.0, -0.5, 0), Vector3(1.0, 3.0, half_width * 2.0))
	inside.body_entered.connect(_on_inside)


func is_open() -> bool:
	return GameState.has_flag("dig_open") and GameState.has_flag("sword_equipped")


func _physics_process(_delta: float) -> void:
	_shape.disabled = is_open()


func _area(pos: Vector3, size: Vector3) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	add_child(a)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	a.add_child(cs)
	return a


func _on_near(body: Node3D) -> void:
	if not body is CharacterBody3D or body.has_method("turn_to") or is_open() or _warned:
		return
	_warned = true
	if not GameState.has_flag("foreman_met"):
		GameState.toast("The Foreman keeps watch over the entrance. I should speak with him first.")
	elif not GameState.has_flag("sword_equipped"):
		GameState.toast("The Foreman won't let me down there without a sword in my hand.")
	else:
		GameState.toast("I should let the Foreman see I'm armed.")


func _on_inside(body: Node3D) -> void:
	if body is CharacterBody3D and not body.has_method("turn_to") and is_open():
		entered.emit()
