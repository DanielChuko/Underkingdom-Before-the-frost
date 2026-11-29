extends RefCounted
## Casimir's study corner: a hanging bookcase of leather-bound books, a joined
## writing desk with a drawer, a carved back-stool to sit at it, and the framed
## painting of the kingdom's sigil (the sun over the snowy peak).
##
## Each piece is built in its own local frame: X runs along the wall, +Z points
## out of the wall (or, for the desk and chair, toward the person sitting).
## Placed with a position and a yaw like furniture.gd.

const G := preload("res://scripts/world/greybox.gd")
const S := preload("res://scripts/world/surfaces.gd")
const D := preload("res://scripts/world/decor.gd")
const M := preload("res://scripts/characters/mesh_lib.gd")

const PAINTING := "res://assets/textures/painting_sun_peak"

static var _mats: Dictionary = {}
static var _vertical: Dictionary = {}

const LEATHER := [Color(0.42, 0.1, 0.08), Color(0.16, 0.2, 0.3), Color(0.2, 0.26, 0.15), Color(0.45, 0.3, 0.17),
	Color(0.28, 0.16, 0.1), Color(0.5, 0.38, 0.24), Color(0.12, 0.1, 0.09), Color(0.35, 0.08, 0.14)]


# --- Bookcase ---------------------------------------------------------------------------

## A hanging oak bookcase: boarded back, sides that end in moulded brackets,
## shelves with a rounded front lip, a cornice on top. `rows` shelves of books,
## each row different (upright books, a leaning one, a lying stack, a scroll).
## pos: middle of the bottom shelf against the wall.
static func bookcase(parent: Node, pos: Vector3, yaw := 0.0, width := 1.25, rows := 2, rng_seed := 7) -> Node3D:
	var n := _node(parent, pos, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var oak := _oak()
	var back_mat := _oak(Color(0.55, 0.5, 0.48))
	var depth := 0.27
	var row_h := 0.4
	var t := 0.028
	var height := rows * row_h + t
	var hw := width * 0.5

	# Back: vertical boards with a hairline between them.
	var boards := 4
	var bw := (width - t * 2.0) / boards
	for i in boards:
		_b(n, Vector3(bw - 0.004, height, 0.014), Vector3(-hw + t + bw * (i + 0.5), height * 0.5, 0.007), back_mat, 0.003)
	# Sides, each finished underneath with a stepped bracket against the wall.
	for s in [-1.0, 1.0]:
		var x: float = s * (hw - t * 0.5)
		_b(n, Vector3(t, height + 0.05, depth), Vector3(x, height * 0.5 - 0.025, depth * 0.5), oak, 0.006)
		var bracket := _mesh(n, _corbel(t, depth * 0.85, 0.24), Vector3(x, -0.05, 0), oak)
		bracket.name = "Bracket"
	# Shelves with a half-round front lip.
	for r in rows + 1:
		var y := r * row_h + t * 0.5
		_b(n, Vector3(width - t * 2.0 + 0.002, t, depth - 0.01), Vector3(0, y, depth * 0.5), oak, 0.005)
		var lip := G.cylinder(n, 0.011, width - t * 2.0, Vector3(0, y + 0.004, depth - 0.006), oak)
		lip.rotation.z = PI * 0.5
	# Cornice: an overhanging top board on a stepped cove.
	_b(n, Vector3(width + 0.04, 0.022, depth + 0.035), Vector3(0, height + 0.045, (depth + 0.035) * 0.5), oak, 0.006)
	_b(n, Vector3(width + 0.015, 0.03, depth + 0.015), Vector3(0, height + 0.02, (depth + 0.015) * 0.5), oak, 0.01)

	# Books. Row 0 (bottom) has the tall volumes.
	var inner := width - t * 2.0
	for r in rows:
		var y := r * row_h + t
		_fill_row(n, rng, -inner * 0.5, inner * 0.5, y, row_h - t - 0.03 if r == 0 else row_h - t - 0.08, depth, r)
	# On top: a small hourglass and a rolled map.
	_hourglass(n, Vector3(hw - 0.16, height + 0.056, depth * 0.55))
	_scroll(n, Vector3(-hw + 0.3, height + 0.056 + 0.022, depth * 0.5), 0.36, 0.022, Color(0.83, 0.76, 0.6), 0.1)
	return n


## Fills one shelf from x0 to x1 with books standing spine-out, now and then a
## lying stack or a scroll, and the last book leaning on its neighbour.
static func _fill_row(n: Node3D, rng: RandomNumberGenerator, x0: float, x1: float, y: float, max_h: float, depth: float, row: int) -> void:
	var x := x0 + 0.01
	var stack_at := rng.randf_range(0.25, 0.75)
	var done_stack := false
	var gap_left := row == 1
	while x < x1 - 0.02:
		var frac := (x - x0) / (x1 - x0)
		if not done_stack and frac > stack_at:
			# A short pile of books lying flat.
			done_stack = true
			var count := rng.randi_range(2, 4)
			var pile_w := rng.randf_range(0.2, 0.24)
			if x + pile_w > x1 - 0.02:
				break
			var py := y
			for i in count:
				var th := rng.randf_range(0.03, 0.05)
				var bd := rng.randf_range(0.15, 0.19)
				var b := _book(n, Vector3(th, pile_w - i * 0.012, bd), _leather(rng))
				b.position = Vector3(x + pile_w * 0.5, py + th * 0.5, depth - bd * 0.5 - 0.02)
				b.rotation = Vector3(0, rng.randf_range(-0.06, 0.06), PI * 0.5)
				py += th
			x += pile_w + 0.01
			continue
		if gap_left and frac > 0.55:
			# A scroll lies in the gap.
			gap_left = false
			_scroll(n, Vector3(x + 0.12, y + 0.025, depth * 0.55), 0.2, 0.025, Color(0.86, 0.8, 0.66), 0.0)
			x += 0.25
			continue
		var w := rng.randf_range(0.026, 0.065)
		var h := rng.randf_range(max_h * 0.72, max_h)
		var d := clampf(h * rng.randf_range(0.6, 0.8), 0.13, depth - 0.04)
		var book := _book(n, Vector3(w, h, d), _leather(rng))
		var left := x1 - (x + w)
		if left < 0.08 and left > 0.0:
			# Last book leans on its neighbour.
			var lean := 0.32
			book.rotation.z = -lean
			book.position = Vector3(x + h * 0.5 * sin(lean) + w * 0.5 * cos(lean), y + h * 0.5 * cos(lean) + w * 0.5 * sin(lean) * 0.2, depth - d * 0.5 - 0.02)
			break
		book.position = Vector3(x + w * 0.5, y + h * 0.5, depth - d * 0.5 - 0.02 - rng.randf_range(0.0, 0.015))
		x += w + rng.randf_range(0.0, 0.004)


## A bound book centred on its node: leather boards a little larger than the
## page block, raised bands across the spine (+Z face) and sometimes a gilt label.
static func _book(parent: Node, size: Vector3, leather: Material) -> Node3D:
	var b := Node3D.new()
	parent.add_child(b)
	var board := 0.004
	# Spine and boards as one bevelled block, pages set into it from the fore-edge.
	_b(b, size, Vector3.ZERO, leather, minf(size.x * 0.35, 0.008))
	_b(b, Vector3(size.x - board * 2.0, size.y - 0.014, size.z * 0.6), Vector3(0, 0, -size.z * 0.2 - 0.002), _pages(), 0.001)
	var bands := 4 if size.y > 0.22 else 3
	var band_mat := _leather_dark(leather)
	for i in bands:
		var by := -size.y * 0.5 + size.y * (i + 1.0) / (bands + 1.0)
		_b(b, Vector3(size.x + 0.002, 0.007, 0.006), Vector3(0, by, size.z * 0.5), band_mat, 0.002)
	if size.x > 0.035 and fmod(size.y * 977.0, 1.0) > 0.4:
		_b(b, Vector3(size.x * 0.7, 0.03, 0.003), Vector3(0, size.y * 0.5 - size.y / (bands + 1.0) * 0.5, size.z * 0.5 + 0.001), _gilt(), 0.001)
	return b


static func _scroll(parent: Node, pos: Vector3, length: float, r: float, color: Color, yaw: float) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = yaw
	parent.add_child(p)
	var roll := G.cylinder(p, r, length, Vector3.ZERO, G.mat(color, 0.0, 0.0, 0.85))
	roll.rotation.z = PI * 0.5
	var inner := G.cylinder(p, r * 0.45, length + 0.004, Vector3.ZERO, G.mat(color.darkened(0.35), 0.0, 0.0, 0.9))
	inner.rotation.z = PI * 0.5
	var tie := G.cylinder(p, r + 0.002, 0.012, Vector3(length * 0.12, 0, 0), G.mat(Color(0.5, 0.08, 0.06), 0.0, 0.0, 0.7))
	tie.rotation.z = PI * 0.5


static func _hourglass(parent: Node, pos: Vector3) -> void:
	var oak := _oak()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.9, 0.88, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	var sand := G.mat(Color(0.78, 0.64, 0.42), 0.0, 0.0, 1.0)
	for yy in [0.008, 0.172]:
		G.cylinder(parent, 0.045, 0.016, pos + Vector3(0, yy, 0), oak)
	for a in 3:
		var ang := TAU * a / 3.0
		G.cylinder(parent, 0.005, 0.15, pos + Vector3(cos(ang) * 0.036, 0.09, sin(ang) * 0.036), oak)
	G.cylinder(parent, 0.004, 0.075, pos + Vector3(0, 0.0535, 0), glass, 0.03)
	G.cylinder(parent, 0.03, 0.075, pos + Vector3(0, 0.1275, 0), glass, 0.004)
	G.cylinder(parent, 0.026, 0.025, pos + Vector3(0, 0.03, 0), sand, 0.01)
	G.cylinder(parent, 0.012, 0.02, pos + Vector3(0, 0.1, 0), sand, 0.02)


# --- Writing desk -----------------------------------------------------------------------

## A joined writing desk: a board top with breadboard ends and a moulded edge,
## aprons with a drawer on the sitter's side (+Z), square-topped turned legs
## and an H stretcher. Top surface at size.y.
static func writing_desk(parent: Node, center: Vector3, size: Vector3, yaw := 0.0) -> Node3D:
	var n := _node(parent, center, yaw)
	var oak := _oak()
	var top_wood := _oak(Color(0.92, 0.85, 0.8))
	var iron := D.iron()
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var top_t := 0.035
	# Top: three boards between two breadboard ends, pegged.
	var ends := 0.07
	var boards := 3
	var bw := size.z / boards
	for i in boards:
		_b(n, Vector3(size.x - ends * 2.0, top_t, bw - 0.003), Vector3(0, size.y - top_t * 0.5, -hz + bw * (i + 0.5)), top_wood, 0.004)
	for s in [-1.0, 1.0]:
		_b(n, Vector3(ends, top_t, size.z), Vector3(s * (hx - ends * 0.5), size.y - top_t * 0.5, 0), top_wood, 0.006)
		for z in [-1.0, 0.0, 1.0]:
			var peg := G.cylinder(n, 0.006, 0.002, Vector3(s * (hx - ends * 0.5), size.y + 0.0005, z * hz * 0.66), oak)
			peg.name = "Peg"
	# Moulded edge under the top.
	_b(n, Vector3(size.x - 0.03, 0.02, size.z - 0.03), Vector3(0, size.y - top_t - 0.01, 0), oak, 0.008)

	# Legs: square where the aprons join, turned below, a ball foot.
	var leg_r := 0.028
	var lx := hx - 0.07
	var lz := hz - 0.07
	var apron_h := 0.11
	var block_h := apron_h + 0.02
	var under := size.y - top_t - 0.02
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var lp := Vector3(x * lx, 0, z * lz)
			_b(n, Vector3(leg_r * 2.2, block_h, leg_r * 2.2), lp + Vector3(0, under - block_h * 0.5, 0), oak, 0.006)
			_b(n, Vector3(leg_r * 2.2, 0.07, leg_r * 2.2), lp + Vector3(0, 0.17, 0), oak, 0.006)
			var turned_h := under - block_h - 0.205
			_mesh_up(n, M.turned([[0.0, leg_r * 0.8], [0.015, leg_r * 1.15], [0.03, leg_r * 0.85], [turned_h * 0.3, leg_r * 1.35],
				[turned_h * 0.55, leg_r * 1.2], [turned_h * 0.8, leg_r * 0.85], [turned_h - 0.03, leg_r * 1.15], [turned_h, leg_r * 0.85]], 14),
				lp + Vector3(0, 0.205, 0), oak)
			_mesh_up(n, M.turned([[0.0, leg_r * 0.6], [0.02, leg_r * 1.25], [0.08, leg_r * 1.25], [0.135, leg_r * 0.9]], 14), lp, oak)
	# Aprons: back and ends plain, with a bead along the bottom.
	_b(n, Vector3(lx * 2.0, apron_h, 0.022), Vector3(0, under - apron_h * 0.5, -lz), oak, 0.005)
	for x in [-1.0, 1.0]:
		_b(n, Vector3(0.022, apron_h, lz * 2.0), Vector3(x * lx, under - apron_h * 0.5, 0), oak, 0.005)
	# Front: a rail above and below the drawer, the drawer front between.
	var dw := lx * 2.0 - 0.36
	for x in [-1.0, 1.0]:
		_b(n, Vector3(0.18, apron_h, 0.022), Vector3(x * (dw * 0.5 + 0.09), under - apron_h * 0.5, lz), oak, 0.005)
	_b(n, Vector3(dw, 0.016, 0.03), Vector3(0, under - 0.008, lz), oak, 0.004)
	_b(n, Vector3(dw, 0.016, 0.03), Vector3(0, under - apron_h + 0.008, lz), oak, 0.004)
	var drawer_y := under - apron_h * 0.5
	_b(n, Vector3(dw - 0.008, apron_h - 0.036, 0.02), Vector3(0, drawer_y, lz + 0.004), top_wood, 0.004)
	_b(n, Vector3(dw - 0.06, apron_h - 0.07, 0.006), Vector3(0, drawer_y, lz + 0.016), oak, 0.003)
	# Iron ring pull and a keyhole plate.
	_b(n, Vector3(0.03, 0.03, 0.004), Vector3(0, drawer_y + 0.008, lz + 0.021), iron, 0.002)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.016
	tm.outer_radius = 0.022
	tm.rings = 16
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = iron
	ring.position = Vector3(0, drawer_y - 0.008, lz + 0.026)
	ring.rotation = Vector3(PI * 0.5 - 0.25, 0, 0)
	n.add_child(ring)
	# H stretcher: one rail at each end, one along the middle.
	for x in [-1.0, 1.0]:
		_b(n, Vector3(0.035, 0.045, lz * 2.0), Vector3(x * lx, 0.17, 0), oak, 0.006)
	_b(n, Vector3(lx * 2.0, 0.04, 0.035), Vector3(0, 0.17, 0), oak, 0.006)
	G.solid(n, size, Vector3(0, size.y * 0.5, 0))
	return n


## Loose sheets of parchment on the desk, one half-written.
static func papers(parent: Node, pos: Vector3, yaw := 0.0) -> void:
	var n := _node(parent, pos, yaw)
	var sheet := G.mat(Color(0.86, 0.8, 0.66), 0.0, 0.0, 0.95)
	var ink := G.mat(Color(0.12, 0.1, 0.09), 0.0, 0.0, 0.6)
	var a := _b(n, Vector3(0.21, 0.002, 0.29), Vector3(0, 0.001, 0), sheet, 0.0005)
	a.rotation.y = 0.12
	var b := _b(n, Vector3(0.21, 0.002, 0.29), Vector3(0.05, 0.003, 0.03), sheet, 0.0005)
	b.rotation.y = -0.18
	# Lines of writing on the top sheet.
	var lines := Node3D.new()
	lines.position = Vector3(0.05, 0.0045, 0.03)
	lines.rotation.y = -0.18
	n.add_child(lines)
	for i in 9:
		var w := 0.15 if i < 8 else 0.07
		_b(lines, Vector3(w, 0.0004, 0.004), Vector3(-0.08 + w * 0.5, 0, -0.11 + i * 0.022), ink, 0.0)


# --- Chair ------------------------------------------------------------------------------

## A joined back-stool: turned front legs, back legs rising into posts with
## finials, an arched crest rail over a fielded panel, and a leather seat
## nailed down with brass studs. The sitter faces local -Z.
static func chair(parent: Node, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := _node(parent, pos, yaw)
	var oak := _oak()
	var leather := _leather_mat(Color(0.26, 0.09, 0.05), 0.3)
	var brass := G.mat(Color(0.72, 0.55, 0.3), 0.0, 0.9, 0.35)
	var seat_h := 0.46
	var hw := 0.21
	var front := -0.2
	var back := 0.18
	var r := 0.022
	# Seat frame rails.
	for z in [front, back]:
		_b(n, Vector3(hw * 2.0, 0.06, 0.024), Vector3(0, seat_h - 0.045, z), oak, 0.005)
	for x in [-1.0, 1.0]:
		_b(n, Vector3(0.024, 0.06, back - front), Vector3(x * hw, seat_h - 0.045, (front + back) * 0.5), oak, 0.005)
	# Leather seat over a board, with studs along the front and sides.
	_b(n, Vector3(hw * 2.0 + 0.03, 0.018, back - front + 0.03), Vector3(0, seat_h - 0.006, (front + back) * 0.5), oak, 0.005)
	var cushion := _mesh(n, M.cushion(Vector3(hw * 2.0 + 0.02, 0.045, back - front + 0.01), 0.3, 0.008), Vector3(0, seat_h + 0.02, (front + back) * 0.5 - 0.005), leather)
	cushion.name = "Seat"
	for i in 9:
		var x := -hw - 0.005 + (hw * 2.0 + 0.01) * i / 8.0
		G.sphere(n, 0.006, Vector3(x, seat_h + 0.004, front - 0.02), brass)
	for x in [-1.0, 1.0]:
		for i in 1:
			G.sphere(n, 0.006, Vector3(x * (hw + 0.02), seat_h + 0.004, (front + back) * 0.5), brass)
	# Front legs: a square block at the seat and stretcher joints, turned between.
	for x in [-1.0, 1.0]:
		var lp := Vector3(x * hw, 0, front)
		_b(n, Vector3(r * 2.1, 0.09, r * 2.1), lp + Vector3(0, seat_h - 0.06, 0), oak, 0.005)
		_b(n, Vector3(r * 2.1, 0.07, r * 2.1), lp + Vector3(0, 0.13, 0), oak, 0.005)
		var th := seat_h - 0.105 - 0.165
		_mesh_up(n, M.turned([[0.0, r * 0.8], [0.012, r * 1.1], [0.025, r * 0.8], [th * 0.45, r * 1.3], [th * 0.7, r * 0.85], [th - 0.02, r * 1.1], [th, r * 0.8]], 12), lp + Vector3(0, 0.165, 0), oak)
		_mesh_up(n, M.turned([[0.0, r * 0.7], [0.02, r * 1.1], [0.07, r * 1.1], [0.095, r * 0.9]], 12), lp, oak)
	# Back legs run up as square posts, raked back a little, with turned finials.
	var post_h := 1.02
	for x in [-1.0, 1.0]:
		var post := _b(n, Vector3(r * 2.0, post_h, r * 2.0), Vector3(x * hw, post_h * 0.5, back), oak, 0.006)
		post.rotation.x = 0.04
		_mesh_up(n, M.turned([[0.0, r * 0.9], [0.02, r * 1.15], [0.04, r * 0.7], [0.07, r * 0.95], [0.09, r * 0.5], [0.1, 0.0]], 12), Vector3(x * hw, post_h - 0.002, back + post_h * 0.04), oak)
	# Back: lower rail, fielded panel, arched crest rail (three steps).
	var bz := back + 0.025
	_b(n, Vector3(hw * 2.0, 0.05, 0.022), Vector3(0, 0.6, bz), oak, 0.005)
	_b(n, Vector3(hw * 2.0 - 0.01, 0.26, 0.014), Vector3(0, 0.76, bz + 0.002), oak, 0.004)
	_b(n, Vector3(hw * 1.3, 0.18, 0.02), Vector3(0, 0.76, bz - 0.004), _oak(Color(0.85, 0.78, 0.72)), 0.008)
	_b(n, Vector3(hw * 2.0, 0.07, 0.026), Vector3(0, 0.925, bz + 0.004), oak, 0.006)
	_b(n, Vector3(hw * 1.2, 0.04, 0.026), Vector3(0, 0.975, bz + 0.006), oak, 0.008)
	_b(n, Vector3(hw * 0.5, 0.03, 0.026), Vector3(0, 1.005, bz + 0.007), oak, 0.008)
	# Low stretchers: higher at the front where feet rest, lower at the sides.
	_b(n, Vector3(hw * 2.0, 0.035, 0.026), Vector3(0, 0.13, front), oak, 0.005)
	_b(n, Vector3(hw * 2.0, 0.03, 0.022), Vector3(0, 0.1, back), oak, 0.005)
	for x in [-1.0, 1.0]:
		_b(n, Vector3(0.022, 0.03, back - front), Vector3(x * hw, 0.1, (front + back) * 0.5), oak, 0.005)
	G.solid(n, Vector3(0.46, seat_h, 0.42), Vector3(0, seat_h * 0.5, 0))
	return n


# --- Painting ---------------------------------------------------------------------------

## The framed painting: canvas (albedo + brushwork normal from
## tools/gen_painting.py) in a dark oak frame with a stepped profile and a gilt
## slip. pos: centre of the picture on the wall face; local +Z points out.
## Falls back to `fallback` when the painted texture isn't imported.
static func painting(parent: Node, pos: Vector3, yaw: float, canvas_size: Vector2, fallback: Texture2D = null) -> Node3D:
	var n := _node(parent, pos, yaw)
	var oak := _oak()
	var gilt := _gilt()
	var hw := canvas_size.x * 0.5
	var hh := canvas_size.y * 0.5
	# Frame: three nested bars on each side, back to front: a wide flat, a raised
	# moulding and the narrow gilt slip that meets the canvas.
	var layers := [[0.085, 0.022, oak, 0.006], [0.055, 0.04, oak, 0.012], [0.016, 0.032, gilt, 0.004]]
	for layer in layers:
		var w: float = layer[0]
		var d: float = layer[1]
		var mat: Material = layer[2]
		var bev: float = layer[3]
		var inner_x := hw + (0.0 if mat == gilt else 0.016)
		var inner_y := hh + (0.0 if mat == gilt else 0.016)
		for s in [-1.0, 1.0]:
			_b(n, Vector3((inner_x + w) * 2.0, w, d), Vector3(0, s * (inner_y + w * 0.5), d * 0.5), mat, bev)
			_b(n, Vector3(w, inner_y * 2.0, d), Vector3(s * (inner_x + w * 0.5), 0, d * 0.5), mat, bev)
	# Canvas on a stretcher, a little behind the gilt slip.
	_b(n, Vector3(canvas_size.x + 0.03, canvas_size.y + 0.03, 0.018), Vector3(0, 0, 0.009), _oak(Color(0.5, 0.45, 0.4)), 0.002)
	var canvas := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = canvas_size
	canvas.mesh = quad
	canvas.position = Vector3(0, 0, 0.0185)
	var pm := StandardMaterial3D.new()
	if ResourceLoader.exists(PAINTING + "_albedo.png"):
		pm.albedo_texture = load(PAINTING + "_albedo.png")
		if ResourceLoader.exists(PAINTING + "_normal.png"):
			pm.normal_enabled = true
			pm.normal_texture = load(PAINTING + "_normal.png")
			pm.normal_scale = 0.6
	elif fallback != null:
		pm.albedo_texture = fallback
	pm.roughness = 0.55
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	canvas.material_override = pm
	n.add_child(canvas)
	# Hanging cord to a nail above.
	var cord := G.mat(Color(0.35, 0.28, 0.2), 0.0, 0.0, 0.9)
	for s in [-1.0, 1.0]:
		var c := G.cylinder(n, 0.003, 0.24, Vector3(s * 0.11, hh + 0.12 + 0.07, 0.006), cord)
		c.rotation.z = s * 1.0
	G.sphere(n, 0.009, Vector3(0, hh + 0.25, 0.008), D.iron())
	return n


# --- Helpers ----------------------------------------------------------------------------

## A shelf bracket: a board `thickness` thick whose outline runs `reach` out
## along the underside of the shelf and curves back down the wall to `drop`
## below it (a quarter ellipse). Local frame: wall at z = 0, top at y = 0.
static func _corbel(thickness: float, reach: float, drop: float) -> ArrayMesh:
	var outline: Array[Vector2] = [Vector2(0, 0)]
	var steps := 14
	for i in steps + 1:
		var a := PI * 0.5 * i / steps
		outline.append(Vector2(reach * cos(a), -drop * sin(a)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := thickness * 0.5
	for side in [-1.0, 1.0]:
		st.set_normal(Vector3(side, 0, 0))
		for i in range(1, outline.size() - 1):
			# Both windings, so the face shows whichever way the engine culls.
			for tri in [[outline[0], outline[i], outline[i + 1]], [outline[i + 1], outline[i], outline[0]]]:
				for p in tri:
					st.add_vertex(Vector3(side * hx, p.y, p.x))
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var e := b - a
		st.set_normal(Vector3(0, e.x, -e.y).normalized())
		var q := [Vector3(-hx, a.y, a.x), Vector3(hx, a.y, a.x), Vector3(hx, b.y, b.x), Vector3(-hx, b.y, b.x)]
		for k in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:
			st.add_vertex(q[k])
	return st.commit()

static func _node(parent: Node, pos: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


static func _b(parent: Node, size: Vector3, pos: Vector3, material: Material, bevel := 0.006) -> MeshInstance3D:
	return _mesh(parent, M.bevel_box(size, bevel), pos, _grain(material, size.y > maxf(size.x, size.z)))


static func _mesh_up(parent: Node, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, mesh, pos, _grain(material, true))


static func _mesh(parent: Node, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _leather(rng: RandomNumberGenerator) -> Material:
	return _leather_mat(LEATHER[rng.randi() % LEATHER.size()], 0.25)


static func _leather_mat(color: Color, tile: float) -> Material:
	var key := "leather|%s|%.2f" % [color.to_html(), tile]
	if not _mats.has(key):
		var m := S.get_material("leather", Color.WHITE, tile, false).duplicate() as StandardMaterial3D
		m.albedo_texture = null
		m.albedo_color = color
		m.roughness_texture = null
		m.roughness = 0.62
		_mats[key] = m
	return _mats[key]


static func _leather_dark(m: Material) -> Material:
	var key := "band|%d" % m.get_instance_id()
	if not _mats.has(key):
		var d := m.duplicate() as StandardMaterial3D
		d.albedo_color = d.albedo_color.darkened(0.35)
		_mats[key] = d
	return _mats[key]


static func _pages() -> Material:
	if not _mats.has("pages"):
		_mats["pages"] = G.mat(Color(0.82, 0.76, 0.62), 0.0, 0.0, 0.95)
	return _mats["pages"]


static func _gilt() -> Material:
	if not _mats.has("gilt"):
		_mats["gilt"] = G.mat(Color(0.78, 0.58, 0.28), 0.0, 0.9, 0.38)
	return _mats["gilt"]


## Seamless oak grain (tools/gen_oak.py); falls back to the plank texture.
## Pieces taller than they are wide or deep get the same oak with the grain
## running up (oak_v_*), so legs and posts don't show rings across them.
static func _oak(tint := Color(0.64, 0.56, 0.52)) -> Material:
	if not ResourceLoader.exists(S.TEXTURE_DIR + "oak_albedo.png"):
		return S.get_material("wood_dark", tint, 1.4, false)
	var m := S.get_material("oak", tint, 0.9, false)
	_vertical[m.get_instance_id()] = S.get_material("oak_v", tint, 0.9, false)
	return m


static func _grain(material: Material, upright: bool) -> Material:
	if upright and _vertical.has(material.get_instance_id()):
		return _vertical[material.get_instance_id()]
	return material
