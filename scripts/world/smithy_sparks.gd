extends CPUParticles3D
## Sparks off the anvil each time the smith's hammer lands (follows the
## "hammer" work loop in humanoid.gd: the blow lands at 0.7 of the cycle; the
## Meshy smith says so himself with work_struck).

var body:
	set(value):
		body = value
		if body != null and body.has_signal("work_struck"):
			body.work_struck.connect(restart)
var _last := 0.0


func _ready() -> void:
	one_shot = true
	emitting = false
	explosiveness = 0.95
	amount = 26
	lifetime = 0.6
	var quad := QuadMesh.new()
	quad.size = Vector2(0.007, 0.007)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.0, 0.7, 0.25)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.55, 0.15)
	m.emission_energy_multiplier = 4.0
	quad.material = m
	mesh = quad
	direction = Vector3(0, 1, 0)
	spread = 70.0
	gravity = Vector3(0, -9.8, 0)
	initial_velocity_min = 1.2
	initial_velocity_max = 2.8
	scale_amount_min = 0.6
	scale_amount_max = 1.3


func _process(_delta: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	# Only the code-built smith is followed by his clock.
	if not ("task" in body):
		return
	if body.task != "hammer" or body.get("_gesture") > 0.3:
		return
	var p: float = fmod(body.task_time, body.HAMMER_CYCLE) / body.HAMMER_CYCLE
	if _last < 0.7 and p >= 0.7:
		restart()
	_last = p
