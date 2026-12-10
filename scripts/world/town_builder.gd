extends RefCounted
## The town inside the city wall, seen in the opening cutscene: a muddy street
## between timber-framed houses, rising to a small square in front of the
## castle keep and its great doors. Built behind the gate in gate_builder.gd
## (the gate is at z = -6, the town runs north to the keep at z = KEEP_Z).
## Nothing here has collision: the player never walks the town, only the
## cutscene camera does.

const G := preload("res://scripts/world/greybox.gd")
const S := preload("res://scripts/world/surfaces.gd")
const D := preload("res://scripts/world/decor.gd")
const P := preload("res://scripts/world/props.gd")
const H := preload("res://scripts/world/heraldry.gd")
const M := preload("res://scripts/world/models.gd")
const A := preload("res://scripts/world/architecture.gd")
const NpcScript := preload("res://scripts/world/npc.gd")

## Front face of the keep and the top of the steps in front of its doors.
const KEEP_Z := -52.0
const PLINTH := 0.9
## Width of the keep's double doors.
const DOOR_W := 2.8
const DOOR_H := 3.4
const CORRIDOR_PICTURE := "res://assets/textures/cutscene/castle_corridor.png"

var _plaster: Array = []
var _timber: Material
var _roofs: Array = []
var _stone: Material
var _rng := RandomNumberGenerator.new()


## Returns {"keep_doors": [left pivot, right pivot], "door_point": Vector3}.
func build(root: Node3D, guard_look: String) -> Dictionary:
	_rng.seed = 7
	var town := Node3D.new()
	town.name = "Town"
	root.add_child(town)
	_stone = S.get_material("stone_wall", Color(0.92, 0.9, 0.86), 3.0)
	_timber = S.get_material("oak_v", Color(0.55, 0.5, 0.46), 1.5)
	for tint in [Color(0.93, 0.9, 0.82), Color(0.86, 0.8, 0.7), Color(0.9, 0.86, 0.76), Color(0.8, 0.76, 0.7)]:
		_plaster.append(S.get_material("plaster", tint, 2.5))
	# Roofs: dark wooden shingles and grey slate.
	_roofs.append(S.get_material("wood_floor", Color(0.42, 0.33, 0.27), 0.9))
	_roofs.append(S.get_material("stone_wall", Color(0.42, 0.44, 0.48), 1.2))
	_roofs.append(S.get_material("wood_floor", Color(0.5, 0.38, 0.3), 0.9))

	# The street: churned mud with wheel ruts, cobbles in the square.
	var mud := S.get_material("mud", Color(0.82, 0.76, 0.7), 2.5)
	G.box(town, Vector3(5.2, 0.04, KEEP_Z * -1.0 - 14.0), Vector3(0, 0.02, (-7.0 + KEEP_Z + 7.0) * 0.5), mud, false)
	for x in [-0.75, 0.75]:
		G.box(town, Vector3(0.28, 0.045, -KEEP_Z - 16.0), Vector3(x, 0.022, (-7.0 + KEEP_Z + 9.0) * 0.5), S.get_material("mud", Color(0.55, 0.48, 0.42), 1.5), false)
	var cobbles := S.get_material("cobbles", Color(0.9, 0.88, 0.84), 2.5)
	G.box(town, Vector3(22.0, 0.05, 10.0), Vector3(0, 0.025, KEEP_Z + 5.0), cobbles, false)

	# Houses along both sides of the street, fronts facing it.
	var z := -10.0
	var i := 0
	while z > KEEP_Z + 12.0:
		var w := _rng.randf_range(5.5, 7.5)
		for side in [-1.0, 1.0]:
			var ww := w + _rng.randf_range(-0.6, 0.6)
			var depth := _rng.randf_range(5.5, 7.0)
			var x: float = side * (3.6 + depth * 0.5 + _rng.randf_range(0.0, 0.5))
			var eave := _rng.randf_range(4.2, 5.6)
			var gable_front := (i + (1 if side > 0 else 0)) % 3 == 0
			# The front faces the street (local +Z points at x = 0).
			_house(town, Vector3(x, 0, z - ww * 0.5), -side * PI * 0.5, Vector3(ww, eave, depth), gable_front)
		z -= w + _rng.randf_range(0.8, 2.0)
		i += 1

	# Back rows of houses behind the street fronts, so the town fills the
	# walls when seen from above on the opening title.
	z = -9.0
	while z > KEEP_Z - 14.0:
		for side in [-1.0, 1.0]:
			if absf(z - KEEP_Z) < 9.0 and side * 1.0 != 0.0 and _rng.randf() < 0.0:
				continue
			var ww := _rng.randf_range(6.0, 8.0)
			var depth := _rng.randf_range(5.5, 7.0)
			var x: float = side * (18.0 + _rng.randf_range(-1.5, 1.5))
			if z < KEEP_Z + 3.0:
				x = side * (25.0 + _rng.randf_range(-1.0, 2.0))
			_house(town, Vector3(x, 0, z - ww * 0.5), (-side if _rng.randf() < 0.5 else side) * PI * 0.5, Vector3(ww, _rng.randf_range(4.0, 5.2), depth), _rng.randf() < 0.4)
			if _rng.randf() < 0.5:
				var x2: float = x + side * _rng.randf_range(8.0, 10.0)
				_house(town, Vector3(x2, 0, z - ww * 0.5 - 1.0), _rng.randf_range(-0.2, 0.2), Vector3(ww - 0.5, _rng.randf_range(3.8, 4.8), depth), _rng.randf() < 0.5)
		z -= _rng.randf_range(8.5, 10.5)
	_town_walls(town)
	_street_dressing(town)
	var keep := _keep(town)

	# Two guards at the keep doors and a few houses' chimneys smoking.
	for side in [-1.0, 1.0]:
		var pos := Vector3(side * 2.6, PLINTH, KEEP_Z + 1.4)
		G.npc(town, NpcScript, "Keep Guard", pos, PI - side * 0.2, guard_look)
	return keep


## Side and back walls closing the town: a stone core with the supplied
## wall pieces and battlements facing out, as on the gate front.
func _town_walls(parent: Node3D) -> void:
	var back := KEEP_Z - 22.0
	var stone := S.get_material("stone_wall", Color.WHITE, 3.0)
	var runs := [
		[Vector3(-40.2, 0, -6.0), Vector3(-40.2, 0, back)],
		[Vector3(40.2, 0, -6.0), Vector3(40.2, 0, back)],
		[Vector3(-40.2, 0, back), Vector3(40.2, 0, back)],
	]
	for r in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var along := (b - a).normalized()
		var length := (b - a).length()
		var mid := (a + b) * 0.5
		var size := Vector3(2.0, 6.0, length) if absf(along.z) > 0.5 else Vector3(length + 2.0, 6.0, 2.0)
		G.box(parent, size, mid + Vector3(0, 3.0, 0), stone, false)
		# Outward normal: away from the town's middle.
		var out := (mid - Vector3(0, 0, (back - 6.0) * 0.5)).normalized()
		out = Vector3(signf(out.x), 0, 0) if absf(along.z) > 0.5 else Vector3(0, 0, -1)
		var yaw := atan2(out.x, out.z)
		if not M.exists("wall_4m"):
			continue
		var n := int(length / 4.0)
		for i in n:
			var p := a + along * (2.0 + i * 4.0) + out * 1.0
			M.place(parent, "wall_4m", p, Vector3(0, yaw, 0))
			M.place(parent, "wall_battlements_4m", p + Vector3(0, 3.0, 0), Vector3(0, yaw, 0))
		# Corner towers.
		G.box(parent, Vector3(4.5, 8.5, 4.5), b + Vector3(0, 4.25, 0), stone, false)


## A timber-framed house: stone plinth, plastered walls crossed by dark
## timbers, shuttered windows, a plank door, a steep roof and a chimney.
## Local +Z is the front. size = (width, eave height, depth).
func _house(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, gable_front: bool) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	parent.add_child(h)
	var w := size.x
	var e := size.y
	var d := size.z
	var plaster: Material = _plaster[_rng.randi() % _plaster.size()]
	var roof: Material = _roofs[_rng.randi() % _roofs.size()]
	# Plinth and walls.
	G.box(h, Vector3(w + 0.2, 0.7, d + 0.2), Vector3(0, 0.35, 0), _stone, false)
	G.box(h, Vector3(w, e - 0.7, d), Vector3(0, 0.7 + (e - 0.7) * 0.5, 0), plaster, false)
	# Upper floor overhangs the front a little (a jetty) on taller houses.
	var jetty := e > 4.8
	if jetty:
		G.box(h, Vector3(w + 0.1, e - 2.9, 0.4), Vector3(0, 2.9 + (e - 2.9) * 0.5, d * 0.5 + 0.2), plaster, false)
		G.box(h, Vector3(w + 0.2, 0.22, 0.6), Vector3(0, 2.85, d * 0.5 + 0.2), _timber, false)
	var front := d * 0.5 + 0.02
	var upper := front + (0.4 if jetty else 0.0)
	var t := 0.16
	for x in [-w * 0.5 + 0.08, w * 0.5 - 0.08, -w * 0.17, w * 0.17]:
		G.box(h, Vector3(t, 2.2, 0.09), Vector3(x, 1.8, front), _timber, false)
		G.box(h, Vector3(t, e - 2.9, 0.09), Vector3(x, (e + 2.9) * 0.5, upper), _timber, false)
		if jetty:
			var corbel := G.box(h, Vector3(0.14, 0.14, 0.64), Vector3(x, 2.62, front + 0.18), _timber, false)
			corbel.rotation.x = -0.65
	for y in [0.75, 2.75, e - 0.08]:
		G.box(h, Vector3(w, t, 0.09), Vector3(0, y, upper if y > 2.9 else front), _timber, false)
	for sx in [-1.0, 1.0]:
		var brace := G.box(h, Vector3(t * 0.8, 2.4, 0.05), Vector3(sx * w * 0.33, 1.75, front + 0.01), _timber, false)
		brace.rotation.z = sx * 0.6
	# Side timbers so corners read from an angle.
	for sx in [-1.0, 1.0]:
		for zz in [-d * 0.5 + 0.08, d * 0.5 - 0.08]:
			G.box(h, Vector3(0.06, e - 0.7, t), Vector3(sx * (w * 0.5 + 0.01), 0.7 + (e - 0.7) * 0.5, zz), _timber, false)
		G.box(h, Vector3(0.06, t, d), Vector3(sx * (w * 0.5 + 0.01), 2.75, 0), _timber, false)
	# Door (left or right of centre) and windows with open shutters.
	var door_x := (-1.0 if _rng.randf() < 0.5 else 1.0) * w * 0.33
	var plank := S.get_material("wood_dark", Color(0.62, 0.5, 0.4), 1.0, false)
	if absf(pos.x) < 12.0 and M.exists("door_oak"):
		M.place(h, "door_oak", Vector3(door_x - 0.55, 0, front + 0.16), Vector3.ZERO, Vector3(1.1 / 1.05, 2.0 / 2.15, 0.6))
	else:
		G.box(h, Vector3(1.1, 2.0, 0.1), Vector3(door_x, 1.0, front + 0.03), plank, false)
	G.box(h, Vector3(1.3, 0.14, 0.12), Vector3(door_x, 2.07, front + 0.04), _timber, false)
	var glass := G.mat(Color(0.05, 0.05, 0.06), 0.0, 0.0, 0.3)
	var win_xs := [0.0, -door_x]
	for wx in win_xs:
		_window(h, Vector3(wx, 1.6, front + 0.03), glass, plank)
	for wx in [-w * 0.33, 0.0, w * 0.33]:
		if e - 2.9 > 1.4:
			_window(h, Vector3(wx, 2.9 + (e - 2.9) * 0.55, upper + 0.03), glass, plank)

	# Roof at 45 degrees. The gable is a square prism turned 45 degrees, so its
	# top half forms the triangle; roof slabs lie on it with an overhang.
	var span := d if not gable_front else w
	var length := w if not gable_front else d
	var gable := Node3D.new()
	gable.position = Vector3(0, e, 0)
	gable.rotation.y = 0.0 if not gable_front else PI * 0.5
	h.add_child(gable)
	var side_len := span / sqrt(2.0)
	var prism := G.box(gable, Vector3(length, side_len, side_len), Vector3.ZERO, plaster, false)
	prism.rotation.x = PI * 0.25
	var slab_w := span * 0.5 / cos(PI * 0.25) + 0.55
	for s in [-1.0, 1.0]:
		var slab := G.box(gable, Vector3(length + 0.7, 0.16, slab_w), Vector3(0, span * 0.25 + 0.05, s * span * 0.25), roof, false)
		slab.rotation.x = s * PI * 0.25
	# Ridge beam.
	G.box(gable, Vector3(length + 0.75, 0.18, 0.22), Vector3(0, span * 0.5 + 0.12, 0), _timber, false)
	# Gable posts follow the roof pitch up to the ridge.
	if gable_front:
		for dx in [-span * 0.25, 0.0, span * 0.25]:
			var post_h := span * 0.5 - absf(dx)
			G.box(h, Vector3(t, post_h, 0.09), Vector3(dx, e + post_h * 0.5, front), _timber, false)
	# Chimney with a little smoke.
	var cx := (-1.0 if _rng.randf() < 0.5 else 1.0) * (w * 0.5 - 0.8)
	var top := e + span * 0.5 + 0.9
	G.box(h, Vector3(0.75, top, 0.75), Vector3(cx, top * 0.5, -d * 0.15), _stone, false)
	G.box(h, Vector3(0.92, 0.16, 0.92), Vector3(cx, top, -d * 0.15), _stone, false)
	if _rng.randf() < 0.6:
		_smoke(h, Vector3(cx, top + 0.2, -d * 0.15))


func _window(parent: Node3D, center: Vector3, glass: Material, plank: Material) -> void:
	G.box(parent, Vector3(0.75, 0.85, 0.06), center, glass, false)
	G.box(parent, Vector3(0.05, 0.85, 0.07), center + Vector3(0, 0, 0.03), _timber, false)
	G.box(parent, Vector3(0.75, 0.045, 0.07), center + Vector3(0, 0.13, 0.03), _timber, false)
	G.box(parent, Vector3(0.95, 0.1, 0.12), center + Vector3(0, -0.47, 0.03), _timber, false)
	G.box(parent, Vector3(0.95, 0.1, 0.1), center + Vector3(0, 0.47, 0.02), _timber, false)
	for sx in [-1.0, 1.0]:
		var shutter := G.box(parent, Vector3(0.4, 0.85, 0.05), center + Vector3(sx * 0.62, 0, 0.12), plank, false)
		shutter.rotation.y = sx * -0.5


## A thin column of chimney smoke drifting with the wind.
func _smoke(parent: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 24
	p.lifetime = 7.0
	p.preprocess = 7.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tex
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.mesh = quad
	p.direction = Vector3(0.3, 1, 0.1)
	p.spread = 8.0
	p.gravity = Vector3(0.25, 0.1, 0.05)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.8
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.6))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 0.55, 0.56, 0.0))
	ramp.add_point(0.15, Color(0.6, 0.6, 0.6, 0.35))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.75, 0.75, 0.76, 0.0))
	p.color_ramp = ramp
	parent.add_child(p)


## Barrels, crates, sacks, a handcart, a well in the square, fences.
func _street_dressing(parent: Node3D) -> void:
	var spots := [
		["barrel", Vector3(-3.3, 0, -13.0)], ["barrel", Vector3(-3.25, 0, -13.8)], ["crate", Vector3(3.3, 0, -16.5)],
		["sack", Vector3(3.2, 0, -17.4)], ["barrel", Vector3(3.4, 0, -24.0)], ["crate", Vector3(-3.4, 0, -27.5)],
		["sack", Vector3(-3.2, 0, -28.3)], ["barrel", Vector3(-3.3, 0, -35.0)], ["crate", Vector3(3.3, 0, -33.0)],
		["sack", Vector3(3.1, 0, -37.5)],
	]
	for s in spots:
		match s[0]:
			"barrel":
				D.barrel(parent, s[1], 0.9, _rng.randf() < 0.3)
			"crate":
				D.crate(parent, s[1], 0.65, _rng.randf_range(-0.4, 0.4))
			"sack":
				D.sack(parent, s[1])
	# A handcart left by a house.
	_cart(parent, Vector3(-3.0, 0, -20.5), 0.15, false)
	# The well in the square.
	var wx := Vector3(-6.5, 0, KEEP_Z + 6.0)
	G.cylinder(parent, 1.0, 0.85, wx + Vector3(0, 0.42, 0), _stone)
	G.cylinder(parent, 0.82, 0.1, wx + Vector3(0, 0.84, 0), G.mat(Color(0.03, 0.04, 0.05), 0.0, 0.0, 0.2))
	for sx in [-0.85, 0.85]:
		G.box(parent, Vector3(0.14, 2.1, 0.14), wx + Vector3(sx, 1.05, 0), _timber, false)
	G.box(parent, Vector3(2.0, 0.14, 0.14), wx + Vector3(0, 2.05, 0), _timber, false)
	for s in [-1.0, 1.0]:
		var r := G.box(parent, Vector3(2.4, 0.1, 1.0), wx + Vector3(0, 2.35, s * 0.36), _roofs[0], false)
		r.rotation.x = s * 0.6
	# A hay cart and stacked crates on the other side of the square.
	_cart(parent, Vector3(7.0, 0, KEEP_Z + 7.0), -0.6, true)
	D.crate(parent, Vector3(8.6, 0, KEEP_Z + 4.0), 0.7, 0.2)
	D.crate(parent, Vector3(8.5, 0.7, KEEP_Z + 4.05), 0.6, -0.3)
	D.barrel(parent, Vector3(9.4, 0, KEEP_Z + 5.0))
	# Wattle fences closing the gaps between houses.
	var fence := S.get_material("wood_dark", Color(0.6, 0.52, 0.42), 1.0)
	for f in [Vector3(-5.2, 0, -17.2), Vector3(5.2, 0, -25.6), Vector3(-5.2, 0, -32.6), Vector3(5.0, 0, -9.0)]:
		for k in 5:
			G.box(parent, Vector3(0.08, 1.1, 0.08), f + Vector3(0, 0.55, -0.6 + k * 0.3), fence, false)
		for y in [0.45, 0.9]:
			G.box(parent, Vector3(0.05, 0.08, 1.3), f + Vector3(0, y, 0), fence, false)


func _cart(parent: Node3D, pos: Vector3, yaw: float, hay_cart: bool) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	var wood := S.get_material("oak", Color(0.70, 0.58, 0.45), 0.8, false)
	var axle := G.cylinder(c, 0.07, 1.58, Vector3(0, 0.5, 0.2), _timber)
	axle.rotation.z = PI * 0.5
	for i in 5:
		G.box(c, Vector3(0.23, 0.1, 2.0), Vector3((i - 2) * 0.24, 0.65, 0), wood, false)
	for sx in [-1.0, 1.0]:
		for z in [-0.92, 0.0, 0.92]:
			G.box(c, Vector3(0.07, 0.56, 0.08), Vector3(sx * 0.57, 0.86, z), _timber, false)
		for y in [0.79, 1.01]:
			G.box(c, Vector3(0.06, 0.16, 2.0), Vector3(sx * 0.62, y, 0), wood, false)
		var hub := Vector3(sx * 0.75, 0.5, 0.2)
		P.torus(c, hub, 0.42, 0.495, wood).rotation.z = PI * 0.5
		P.torus(c, hub, 0.474, 0.50, D.iron()).rotation.z = PI * 0.5
		for i in 4:
			var spoke := G.box(c, Vector3(0.05, 0.88, 0.045), hub, wood, false)
			spoke.rotation.x = PI * i / 4.0
		G.cylinder(c, 0.10, 0.16, hub, wood).rotation.z = PI * 0.5
		var shaft := G.box(c, Vector3(0.08, 0.09, 2.0), Vector3(sx * 0.4, 0.39, 1.55), wood, false)
		shaft.rotation.x = 0.28
	# A pair of bound sheaves in the square, provisions on the street cart.
	if hay_cart:
		var straw := S.get_material("cloth", Color(0.74, 0.57, 0.27), 0.45)
		for z in [-0.44, 0.43]:
			P.ellipsoid(c, Vector3(0, 0.99, z), Vector3(0.54, 0.31, 0.49), straw)
			var binding := P.torus(c, Vector3(0, 0.99, z), 0.49, 0.52, _timber)
			binding.rotation.x = PI * 0.5
			binding.scale = Vector3(1.06, 1.0, 0.62)
	else:
		D.crate(c, Vector3(-0.13, 0.7, -0.52), 0.57, 0.06)
		D.sack(c, Vector3(0.23, 0.7, 0.25))
		D.sack(c, Vector3(-0.29, 0.7, 0.52))


## The small castle keep: a stone block with battlements, round corner
## towers with conical roofs, banners, steps and the great double doors.
## Behind the front: side and rear walls, a great tower and roofed ranges
## (see _keep_enclosure) so it reads as a four-walled castle from afar.
func _keep(parent: Node3D) -> Dictionary:
	var k := Node3D.new()
	k.name = "Keep"
	parent.add_child(k)
	var stone := S.get_material("stone_wall", Color.WHITE, 3.0)
	var front := KEEP_Z
	var width := 20.0
	var height := 10.0
	var depth := 16.0
	# Plinth and steps up to the doors.
	G.box(k, Vector3(width + 2.0, PLINTH, depth + 2.0), Vector3(0, PLINTH * 0.5, front - depth * 0.5 + 1.0), _stone, false)
	for s in 3:
		var step_h := PLINTH / 3.0
		G.box(k, Vector3(5.0, step_h * (s + 1), 0.45), Vector3(0, step_h * (s + 1) * 0.5, front + 2.0 + (2 - s) * 0.45), _stone, false)
	# Front wall with the door opening, the body behind it.
	var y0 := PLINTH
	var side_w := (width - DOOR_W) * 0.5
	for sx in [-1.0, 1.0]:
		G.box(k, Vector3(side_w, height, 1.6), Vector3(sx * (DOOR_W * 0.5 + side_w * 0.5), y0 + height * 0.5, front - 0.8), stone, false)
	G.box(k, Vector3(DOOR_W, height - DOOR_H, 1.6), Vector3(0, y0 + DOOR_H + (height - DOOR_H) * 0.5, front - 0.8), stone, false)
	G.box(k, Vector3(width, height, depth - 1.6), Vector3(0, y0 + height * 0.5, front - 1.6 - (depth - 1.6) * 0.5), stone, false)
	# Behind the doors: a picture of the castle's torch-lit corridor (rendered
	# from the real castle by tools/preview/castle_view.tscn), unshaded so the
	# daylight doesn't touch it, closing the passage through the wall.
	var view := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(DOOR_W, DOOR_H)
	view.mesh = quad
	var pic := StandardMaterial3D.new()
	pic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pic.disable_fog = true
	if ResourceLoader.exists(CORRIDOR_PICTURE):
		pic.albedo_texture = load(CORRIDOR_PICTURE)
	else:
		pic.albedo_color = Color(0.02, 0.018, 0.015)
	view.material_override = pic
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = Vector3(0, y0 + DOOR_H * 0.5, front - 1.58)
	k.add_child(view)
	# Battlements along the top.
	if M.exists("wall_battlements_4m"):
		for i in 5:
			M.place(k, "wall_battlements_4m", Vector3(-8.0 + i * 4.0, y0 + height - 2.8, front + 0.1))
	else:
		for i in 10:
			G.box(k, Vector3(0.9, 0.8, 1.6), Vector3(-9.0 + i * 2.0, y0 + height + 0.4, front - 0.8), stone, false)
	# Round towers at the front corners with conical slate roofs.
	var slate := S.get_material("stone_wall", Color(0.36, 0.38, 0.43), 1.2)
	for sx in [-1.0, 1.0]:
		var tp := Vector3(sx * (width * 0.5 + 0.6), 0, front - 1.5)
		G.cylinder(k, 3.0, 15.0, tp + Vector3(0, y0 + 7.5, 0), stone)
		G.cylinder(k, 3.3, 0.5, tp + Vector3(0, y0 + 15.0, 0), _stone)
		G.cylinder(k, 3.5, 5.5, tp + Vector3(0, y0 + 18.0, 0), slate, 0.05)
		for wy in [6.0, 10.5]:
			var slit := G.box(k, Vector3(0.22, 1.2, 0.3), tp + Vector3(0, y0 + wy, 2.95), G.mat(Color(0.03, 0.03, 0.03)), false)
			slit.rotation.y = 0.0
		H.banner(k, tp + Vector3(0, y0 + 13.6, 3.05), Vector3(0, 0, 1), 1.5)
	_keep_enclosure(k, front, width, depth, height, y0, stone, slate)
	# The arch around the doors, windows above, banners and torches beside.
	var door_base := Vector3(0, y0, front)
	A.archway(k, door_base, Vector3(0, 0, 1), DOOR_W + 0.1, DOOR_H + 2.4)
	for sx in [-1.0, 1.0]:
		A.lancet_window(k, Vector3(sx * 5.0, y0 + 4.6, front), Vector3(0, 0, 1), Vector2(1.6, 3.2))
		H.banner(k, Vector3(sx * 2.9, y0 + 8.6, front + 0.05), Vector3(0, 0, 1), 1.3)
		G.torch(k, Vector3(sx * 2.2, y0 + 2.6, front + 0.05), Vector3(0, 0, 1), 1.0, 5.0, false)
	H.shield(k, Vector3(0, y0 + DOOR_H + 1.6, front + 0.1), Vector3(0, 0, 1), "shield_sun_bend", 1.2)

	# The great doors: two leaves hinged at the jambs, opening inward.
	var leaves := []
	var oak := S.get_material("wood_dark", Color(0.7, 0.6, 0.5), 1.4, false)
	var iron := D.iron()
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(sx * DOOR_W * 0.5, y0, front - 0.25)
		k.add_child(pivot)
		var leaf_w := DOOR_W * 0.5
		var model_w := 1.05
		var model := M.place(pivot, "door_oak", Vector3.ZERO, Vector3.ZERO, Vector3(-sx * leaf_w / model_w, DOOR_H / 2.15, 1.0))
		if model == null:
			G.box(pivot, Vector3(leaf_w, DOOR_H, 0.14), Vector3(-sx * leaf_w * 0.5, DOOR_H * 0.5, 0), oak, false)
			for y in [0.6, DOOR_H - 0.6]:
				G.box(pivot, Vector3(leaf_w, 0.1, 0.16), Vector3(-sx * leaf_w * 0.5, y, 0), iron, false)
		leaves.append(pivot)
	return {"keep_doors": leaves, "door_point": Vector3(0, y0, front)}


## The rest of the keep behind its front: battlements along the side and rear
## walls, round towers at the back corners, windows in the walls, two roofed
## ranges inside the walls and a square great tower rising in the middle
## with a slate roof and a banner, so from the opening orbit the keep reads
## as a castle enclosed on four sides instead of a single front wall.
func _keep_enclosure(k: Node3D, front: float, width: float, depth: float, height: float, y0: float, stone: Material, slate: Material) -> void:
	var back := front - depth
	var top := y0 + height
	var hx := width * 0.5
	# Rear corner towers, as at the front.
	for sx in [-1.0, 1.0]:
		var tp := Vector3(sx * (hx + 0.6), 0, back + 1.5)
		G.cylinder(k, 3.0, 15.0, tp + Vector3(0, y0 + 7.5, 0), stone)
		G.cylinder(k, 3.3, 0.5, tp + Vector3(0, y0 + 15.0, 0), _stone)
		G.cylinder(k, 3.5, 5.5, tp + Vector3(0, y0 + 18.0, 0), slate, 0.05)
		for wy in [6.0, 10.5]:
			G.box(k, Vector3(0.3, 1.2, 0.22), tp + Vector3(sx * 2.95, y0 + wy, 0), G.mat(Color(0.03, 0.03, 0.03)), false)
			G.box(k, Vector3(0.22, 1.2, 0.3), tp + Vector3(0, y0 + wy, -2.95), G.mat(Color(0.03, 0.03, 0.03)), false)
	# Battlements along the sides and the back, facing out.
	var runs := [
		# [start, direction along, outward normal, length]
		[Vector3(-hx, 0, front - 2.0), Vector3(0, 0, -1), Vector3(-1, 0, 0), depth - 4.0],
		[Vector3(hx, 0, front - 2.0), Vector3(0, 0, -1), Vector3(1, 0, 0), depth - 4.0],
		[Vector3(-hx + 2.0, 0, back), Vector3(1, 0, 0), Vector3(0, 0, -1), width - 4.0],
	]
	for r in runs:
		var a: Vector3 = r[0]
		var along: Vector3 = r[1]
		var out: Vector3 = r[2]
		var length: float = r[3]
		var yaw := atan2(out.x, out.z)
		if M.exists("wall_battlements_4m"):
			var n := int(round(length / 4.0))
			var step := length / n
			for i in n:
				M.place(k, "wall_battlements_4m", a + along * (step * (i + 0.5)) + out * 0.1 + Vector3(0, top - 2.8, 0), Vector3(0, yaw, 0))
		else:
			var n := int(length / 2.0)
			for i in n:
				G.box(k, Vector3(0.9, 0.8, 1.6) if absf(out.z) > 0.5 else Vector3(1.6, 0.8, 0.9), a + along * (1.0 + i * 2.0) - out * 0.8 + Vector3(0, top + 0.4, 0), stone, false)
		# Tall windows lighting the halls behind the wall.
		var wn := 2 if absf(out.z) > 0.5 else 3
		for i in wn:
			A.lancet_window(k, a + along * (length * (i + 1.0) / (wn + 1.0)) + Vector3(0, y0 + 4.6, 0), out, Vector2(1.4, 3.0))
	# The roof of the wall walk inside the parapets.
	G.box(k, Vector3(width - 1.0, 0.1, depth - 1.0), Vector3(0, top + 0.05, front - depth * 0.5), _stone, false)
	# Two ranges along the side walls inside, under steep slate roofs.
	for sx in [-1.0, 1.0]:
		var rx: float = sx * (hx - 3.6)
		var range_len := depth - 4.0
		var rz := front - 3.0 - range_len * 0.5
		G.box(k, Vector3(5.0, 1.6, range_len), Vector3(rx, top + 0.8, rz), stone, false)
		_slate_roof(k, Vector3(5.6, 3.6, range_len + 0.6), Vector3(rx, top + 1.6 + 1.8, rz), 0.0, slate)
	# A range along the back wall between them.
	G.box(k, Vector3(width - 10.0, 1.6, 4.6), Vector3(0, top + 0.8, back + 3.0), stone, false)
	_slate_roof(k, Vector3(4.6 + 0.6, 3.2, width - 9.6), Vector3(0, top + 1.6 + 1.6, back + 3.0), PI * 0.5, slate)
	# The great tower, square, rising from the middle of the keep.
	var gt := Vector3(0, 0, front - depth * 0.5 - 1.0)
	var gw := 8.0
	var gh := 12.0
	G.box(k, Vector3(gw, gh, gw), gt + Vector3(0, top + gh * 0.5, 0), stone, false)
	G.box(k, Vector3(gw + 0.6, 0.4, gw + 0.6), gt + Vector3(0, top + gh + 0.2, 0), _stone, false)
	for side in 4:
		var yaw := side * PI * 0.5
		var n := Vector3(sin(yaw), 0, cos(yaw))
		var t := Vector3(n.z, 0, -n.x)
		for i in 4:
			G.box(k, Vector3(0.9, 0.9, 0.5), gt + n * (gw * 0.5 + 0.05) + t * (-2.85 + i * 1.9) + Vector3(0, top + gh + 0.85, 0), stone, false).rotation.y = yaw
		for wy in [4.0, 8.0]:
			A.lancet_window(k, gt + n * (gw * 0.5) + Vector3(0, top + wy, 0), n, Vector2(0.9, 1.9), 0.3)
	# Steep pyramid roof (four-sided cone turned to the walls).
	var roof := G.cylinder(k, (gw * 0.5 - 0.3) * sqrt(2.0), 7.0, gt + Vector3(0, top + gh + 3.5 + 0.4, 0), slate, 0.05)
	(roof.mesh as CylinderMesh).radial_segments = 4
	roof.rotation.y = PI * 0.25
	H.banner(k, gt + Vector3(0, top + gh - 0.6, gw * 0.5 + 0.05), Vector3(0, 0, 1), 1.6)


## A pitched slate roof: a triangular prism with its ridge along local Z.
func _slate_roof(parent: Node3D, size: Vector3, center: Vector3, yaw: float, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = material
	mi.position = center
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi
