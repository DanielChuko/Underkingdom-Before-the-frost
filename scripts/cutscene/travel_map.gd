extends Node3D
## Casimir's travel map, held in gloved hands in front of the camera at the
## start of the prelude. The route from Hollowmere inks itself in up to the
## walled town (set `progress` 0..1), a ring pulses round the town
## (`marker` 0..1), and `lower` 0..1 drops the map out of view as he lifts
## his head. Textures come from tools/gen_map.py.
##
## Place it with `hold_before(cam)`; it then breathes gently on its own.

const MAP_TEX := "res://assets/textures/cutscene/map_albedo.png"
const ROUTE_TEX := "res://assets/textures/cutscene/map_route.png"
const S := preload("res://scripts/world/surfaces.gd")
## Where the walled town sits on the map (printed by tools/gen_map.py).
const GOAL_UV := Vector2(0.786, 0.276)
const SIZE := Vector2(0.56, 0.396)

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D route_tex : filter_nearest;
uniform float progress = 0.0;
uniform float marker = 0.0;
uniform vec2 goal_uv = vec2(0.786, 0.276);
uniform float bend = 0.35;

void vertex() {
	// Held by its lower corners, the sheet bows: the middle sits a little
	// further from the eye than the edges.
	VERTEX.z += bend * VERTEX.x * VERTEX.x;
}

void fragment() {
	vec3 c = texture(map_tex, UV).rgb;
	float r = texture(route_tex, UV).r * 255.0;
	float t = (r - 1.0) / 254.0;
	float on = step(0.5, r) * step(t, progress);
	vec3 ink = vec3(0.42, 0.05, 0.035);
	c = mix(c, ink, on * 0.9);
	vec2 d = (UV - goal_uv) * vec2(1.414, 1.0);
	float pulse = 0.5 + 0.5 * sin(TIME * 4.0);
	float ring = smoothstep(0.007, 0.0, abs(length(d) - (0.05 + 0.01 * pulse))) * marker;
	c = mix(c, ink, ring * 0.9);
	// Paper reads brighter than stone in the sun; keep it from blowing out.
	ALBEDO = c * 0.7;
	ROUGHNESS = 0.85;
}
"""

var progress := 0.0:
	set(v):
		progress = v
		if _mat != null:
			_mat.set_shader_parameter("progress", v)
var marker := 0.0:
	set(v):
		marker = v
		if _mat != null:
			_mat.set_shader_parameter("marker", v)
## 0 = held up to read, 1 = lowered out of sight.
var lower := 0.0

var _mat: ShaderMaterial
var _base := Transform3D.IDENTITY
var _time := 0.0
var _sheet: Node3D


func _ready() -> void:
	_sheet = Node3D.new()
	add_child(_sheet)
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.subdivide_width = 24
	quad.subdivide_depth = 8
	mi.mesh = quad
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	if ResourceLoader.exists(MAP_TEX):
		_mat.set_shader_parameter("map_tex", load(MAP_TEX))
	if ResourceLoader.exists(ROUTE_TEX):
		_mat.set_shader_parameter("route_tex", load(ROUTE_TEX))
	_mat.set_shader_parameter("goal_uv", GOAL_UV)
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.add_child(mi)
	# Gloved hands at the lower corners: thumbs over the front of the sheet,
	# the rest of each hand behind it.
	var leather := S.get_material("leather", Color(0.42, 0.3, 0.22), 0.3, false)
	for side in [-1.0, 1.0]:
		var corner := Vector3(side * (SIZE.x * 0.5 - 0.035), -SIZE.y * 0.5 + 0.05, 0.0)
		corner.z = 0.35 * corner.x * corner.x
		var thumb := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.0115
		cap.height = 0.065
		thumb.mesh = cap
		thumb.material_override = leather
		thumb.position = corner + Vector3(side * -0.008, 0.006, 0.012)
		thumb.rotation = Vector3(0.15, 0.0, side * 0.75)
		_sheet.add_child(thumb)
		var hand := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.05
		sph.height = 0.1
		hand.mesh = sph
		hand.material_override = leather
		hand.scale = Vector3(0.8, 1.0, 0.4)
		hand.position = corner + Vector3(side * 0.02, -0.01, -0.035)
		_sheet.add_child(hand)


## Puts the map in front of `cam`, about 38 cm from the eye, tipped back the
## way a map is held to read it.
func hold_before(cam: Camera3D) -> void:
	_base = cam.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, -0.015, -0.38))
	global_transform = _base


func _process(delta: float) -> void:
	_time += delta
	# Breathing and small hand movements.
	var sway := Vector3(sin(_time * 0.9) * 0.004, sin(_time * 1.3) * 0.005, 0.0)
	var tilt := Basis(Vector3.FORWARD, sin(_time * 0.7) * 0.012) * Basis(Vector3.RIGHT, sin(_time * 1.1) * 0.01)
	# Lowering: down, in towards the body and tipped flat.
	var l := lower * lower * (3.0 - 2.0 * lower)
	var drop := Transform3D(Basis(Vector3.RIGHT, -1.0 * l), Vector3(0.0, -0.5 * l, 0.12 * l))
	global_transform = _base * drop * Transform3D(tilt, sway)
