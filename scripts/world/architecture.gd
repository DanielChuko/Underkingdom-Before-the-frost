extends RefCounted
## Stone and timber pieces for the king's hall, generated with Meshy from
## reference images (see ASSET_REGISTRY.md, "Hall architecture"). They live in
## res://assets/models/architecture/ and are static, about 8k triangles each,
## with 2k PBR textures.
##
## Meshy exports each piece about 1 unit tall, centred on its origin. PIECES
## records where the back of each piece is (the face that goes against the
## wall), so every function here takes a point on the wall surface at floor
## level of the piece, the wall's outward normal, and a size in metres.
## Collision is added with plain boxes. Every function returns null when the
## model is missing, so the hall still builds without them.

const G := preload("res://scripts/world/greybox.gd")
const D := preload("res://scripts/world/decor.gd")

const DIR := "res://assets/models/architecture/"
## file: [offset from the model's origin to the bottom centre of its back
## face (native units), native size (x across, y up, z out of the wall),
## turn that points the model's "out of the wall" axis along +Z]
const PIECES := {
	"hall_pilaster": [Vector3(0.0, 0.476, 0.09), Vector3(0.212, 0.951, 0.18), 0.0],
	"hall_archway": [Vector3(0.0, 0.476, 0.137), Vector3(0.601, 0.952, 0.273), 0.0],
	"hall_lancet_window": [Vector3(0.0, 0.476, 0.078), Vector3(0.526, 0.952, 0.155), 0.0],
	# The beam piece points out of the wall along +X: a wall block at -X,
	# a stepped corbel, and an oak beam end running to +X.
	"hall_beam_corbel": [Vector3(0.47, 0.433, 0.0), Vector3(0.263 * 2.0, 0.863, 0.945), -PI * 0.5],
}
## Beam piece, native units from the back of its wall block: the oak beam's
## bottom and top, its width and where it ends.
const BEAM_Y := Vector2(0.533, 0.733)
const BEAM_WIDTH := 0.26
const BEAM_END := 0.945

static var _cache := {}


## Places `file` with its back on the wall at `base` (bottom centre), facing
## along `normal`, sized to `size` metres (across, up, out of the wall).
static func piece(parent: Node, file: String, base: Vector3, normal: Vector3, size: Vector3) -> Node3D:
	var packed := _scene(file)
	if packed == null:
		return null
	var info: Array = PIECES[file]
	var native: Vector3 = info[1]
	var outer := Node3D.new()
	outer.name = file
	outer.position = base
	outer.rotation.y = atan2(normal.x, normal.z)
	parent.add_child(outer)
	var inner := Node3D.new()
	inner.rotation.y = info[2]
	# Scale is in the model's own axes; for the beam (turned) x and z swap.
	if is_zero_approx(info[2]):
		inner.scale = Vector3(size.x / native.x, size.y / native.y, size.z / native.z)
	else:
		inner.scale = Vector3(size.z / native.z, size.y / native.y, size.x / native.x)
	outer.add_child(inner)
	var model: Node3D = packed.instantiate()
	model.position = info[0]
	inner.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return outer


## A stone pilaster from the floor up to `height`, with a collision box.
static func pilaster(parent: Node, base: Vector3, normal: Vector3, height: float, width := 1.15, depth := 0.6) -> Node3D:
	var p := piece(parent, "hall_pilaster", base, normal, Vector3(width, height, depth))
	if p != null:
		G.solid(p, Vector3(width * 0.8, height, depth), Vector3(0, height * 0.5, depth * 0.5))
	return p


## A stone corbel on a wall block carrying an oak beam end, the top of the
## block at `top_y`. With `span` > 0 a plain oak beam continues from the
## carved end across the room for that many metres (to meet the opposite
## corbel). `size` is the height of the whole piece in metres.
static func beam_corbel(parent: Node, wall_point: Vector3, normal: Vector3, top_y: float, size := 1.95, span := 0.0, wood: Material = null) -> Node3D:
	var native: Vector3 = PIECES["hall_beam_corbel"][1]
	var f := size / native.y
	var base := Vector3(wall_point.x, top_y - size, wall_point.z)
	var p := piece(parent, "hall_beam_corbel", base, normal, Vector3(native.x * f, size, native.z * f))
	if p != null and span > 0.0:
		# Continue the beam across the room in dark oak.
		var h := (BEAM_Y.y - BEAM_Y.x) * f
		var w := BEAM_WIDTH * f
		var start := BEAM_END * f - 0.05
		var b := G.box(p, Vector3(w, h, span), Vector3(0, (BEAM_Y.x + BEAM_Y.y) * 0.5 * f, start + span * 0.5), wood if wood != null else D.wood_dark(), false)
		b.name = "beam_span"
	return p


## A pointed stone archway framing a door opening, its back on the wall.
## `opening` is the clear width between the jambs; the arch keeps Meshy's
## proportions vertically up to `height`. Jambs get collision.
static func archway(parent: Node, base: Vector3, normal: Vector3, opening: float, height: float, depth := 0.65) -> Node3D:
	# The clear opening is 0.295 of the model's 0.601 width.
	var width := opening * 0.601 / 0.295
	var a := piece(parent, "hall_archway", base, normal, Vector3(width, height, depth))
	if a != null:
		var jamb := (width - opening) * 0.5
		var spring := height * 0.6
		for side in [-1.0, 1.0]:
			G.solid(a, Vector3(jamb, spring, depth), Vector3(side * (opening * 0.5 + jamb * 0.5), spring * 0.5, depth * 0.5))
	return a


## A tall lancet window set into the wall, `size` = (width, height); the dark
## opening gets a faint cold glow behind it, as if night sky.
static func lancet_window(parent: Node, base: Vector3, normal: Vector3, size: Vector2, depth := 0.45) -> Node3D:
	var w := piece(parent, "hall_lancet_window", base, normal, Vector3(size.x, size.y, depth))
	if w != null:
		var glow := G.mat(Color(0.05, 0.07, 0.11), 0.35)
		glow.emission = Color(0.16, 0.22, 0.34)
		G.box(w, Vector3(size.x * 0.4, size.y * 0.66, 0.02), Vector3(0, size.y * 0.5, 0.01), glow, false)
	return w


static func exists(file: String) -> bool:
	return _scene(file) != null


static func _scene(file: String) -> PackedScene:
	if _cache.has(file):
		return _cache[file]
	var path := DIR + file + ".glb"
	var packed: PackedScene = null
	if ResourceLoader.exists(path):
		packed = load(path) as PackedScene
	else:
		push_warning("Architecture: missing model %s" % path)
	_cache[file] = packed
	return packed
