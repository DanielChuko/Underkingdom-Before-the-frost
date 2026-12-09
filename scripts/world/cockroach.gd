extends Node3D
## A cockroach that scuttles along the quartermaster's counter once every few
## minutes (DanielC's script: "once in a few minutes a cockroach is running on
## the window"), then disappears over the edge.

var path_from := Vector3.ZERO
var path_to := Vector3.ZERO
## Seconds between runs.
var interval := Vector2(120.0, 200.0)
## The first run comes sooner, so a player at the shop sees it.
var first_delay := Vector2(20.0, 40.0)

var _bug: Node3D
var _legs: Array = []
var _wait := 0.0
var _t := -1.0
var _duration := 3.2
var _dir := 1.0


func _ready() -> void:
	_bug = Node3D.new()
	add_child(_bug)
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.2, 0.09, 0.04)
	shell.roughness = 0.25
	shell.metallic_specular = 0.8
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.04, 0.02)
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	body.mesh = sm
	body.scale = Vector3(0.016, 0.007, 0.03)
	body.position = Vector3(0, 0.006, 0)
	body.material_override = shell
	_bug.add_child(body)
	var head := MeshInstance3D.new()
	head.mesh = sm
	head.scale = Vector3(0.009, 0.005, 0.007)
	head.position = Vector3(0, 0.005, -0.017)
	head.material_override = dark
	_bug.add_child(head)
	for s in [-1.0, 1.0]:
		for i in 3:
			var leg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.016, 0.0012, 0.0012)
			leg.mesh = bm
			leg.material_override = dark
			leg.position = Vector3(s * 0.011, 0.003, -0.008 + i * 0.009)
			leg.rotation.y = s * (-0.4 + i * 0.4)
			_bug.add_child(leg)
			_legs.append(leg)
		var antenna := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.0008, 0.0008, 0.025)
		antenna.mesh = am
		antenna.material_override = dark
		antenna.position = Vector3(s * 0.004, 0.007, -0.032)
		antenna.rotation.y = s * 0.35
		_bug.add_child(antenna)
	_bug.visible = false
	_wait = randf_range(first_delay.x, first_delay.y)


func _process(delta: float) -> void:
	if _t < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_t = 0.0
			_dir = 1.0 if randf() < 0.5 else -1.0
			_duration = randf_range(2.6, 4.0)
			_bug.visible = true
		return
	_t += delta
	var k := clampf(_t / _duration, 0.0, 1.0)
	# Dart, pause, dart: real cockroaches run in bursts.
	var eased := k + sin(k * TAU * 3.0) * 0.03
	var a := path_from if _dir > 0.0 else path_to
	var b := path_to if _dir > 0.0 else path_from
	var p := a.lerp(b, clampf(eased, 0.0, 1.0))
	p.z += sin(_t * 5.0) * 0.015
	_bug.global_position = p
	var d := b - a
	_bug.global_rotation.y = atan2(-d.x, -d.z) + sin(_t * 9.0) * 0.15
	for i in _legs.size():
		(_legs[i] as Node3D).rotation.x = sin(_t * 40.0 + i * 1.7) * 0.5
	if k >= 1.0:
		_bug.visible = false
		_t = -1.0
		_wait = randf_range(interval.x, interval.y)
