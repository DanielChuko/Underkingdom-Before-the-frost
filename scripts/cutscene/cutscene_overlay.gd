extends CanvasLayer
## Screen dressing for the opening cutscenes, drawn above the HUD (which main
## hides while a cutscene runs): cinema bars, the opening title with its
## "press a key" prompt, a skip hint and a fade to black.

signal start_pressed

const IVORY := Color("f3e8d1")
const BRASS := Color("ccab72")

var _bars: Array = []
var _title: Label
var _subtitle: Label
var _prompt: Label
var _skip_hint: Label
var _fade: ColorRect
var _waiting := false
var _prompt_time := 0.0


func _ready() -> void:
	layer = 11
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = 0.0 if top else 1.0
		_bars.append(bar)
	_set_bars(0.0)

	_title = _label(72, IVORY, true, false)
	root.add_child(_title)
	_place(_title, 0.0, 0.08, 1.0, 0.28)
	_title.text = "UNDERKINGDOM"
	_subtitle = _label(36, BRASS, false, true)
	root.add_child(_subtitle)
	_place(_subtitle, 0.0, 0.27, 1.0, 0.36)
	_subtitle.text = "Before the Frost"
	_prompt = _label(22, IVORY, false, false)
	root.add_child(_prompt)
	_place(_prompt, 0.0, 0.74, 1.0, 0.8)
	_prompt.text = "Press any key to begin"
	for c in [_title, _subtitle, _prompt]:
		c.modulate.a = 0.0

	_skip_hint = _label(16, Color(IVORY, 0.7), false, true)
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_skip_hint)
	_place(_skip_hint, 0.6, 0.93, 0.98, 0.98)
	_skip_hint.text = "Space: skip"
	_skip_hint.modulate.a = 0.0

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if _waiting:
		_prompt_time += delta
		_prompt.modulate.a = 0.45 + 0.4 * sin(_prompt_time * 2.2)


func _unhandled_input(event: InputEvent) -> void:
	if not _waiting:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var click: bool = event is InputEventMouseButton and event.pressed
	if key or click:
		get_viewport().set_input_as_handled()
		_waiting = false
		start_pressed.emit()


## Fades the title in over the running camera and waits for a key or click.
func show_title() -> void:
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 2.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_subtitle, "modulate:a", 1.0, 2.0).set_delay(1.2)
	tw.tween_property(_prompt, "modulate:a", 0.6, 1.0)
	await tw.finished
	_prompt_time = 0.0
	_waiting = true
	await start_pressed


func hide_title(duration := 1.2) -> void:
	_waiting = false
	var tw := create_tween().set_parallel(true)
	for c in [_title, _subtitle, _prompt]:
		tw.tween_property(c, "modulate:a", 0.0, duration)
	await tw.finished


## Slides the cinema bars in (amount 1) or out (0).
func bars(amount: float, duration := 1.0) -> void:
	var tw := create_tween()
	tw.tween_method(_set_bars, _bar_amount, amount, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished


func skip_hint(on: bool) -> void:
	create_tween().tween_property(_skip_hint, "modulate:a", 1.0 if on else 0.0, 0.6)


func set_black(alpha: float) -> void:
	_fade.color.a = alpha


func fade_to(alpha: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, duration)
	await tw.finished


var _bar_amount := 0.0


func _set_bars(amount: float) -> void:
	_bar_amount = amount
	# 2.39:1 framing on a 16:9 screen: bars of about 12% top and bottom.
	var h := 0.12 * amount
	_bars[0].anchor_bottom = h
	_bars[1].anchor_top = 1.0 - h
	for b in _bars:
		b.offset_top = 0.0
		b.offset_bottom = 0.0


func _label(size: int, color: Color, bold: bool, italic: bool) -> Label:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Noto Serif", "Times New Roman"])
	font.font_weight = 700 if bold else 400
	font.font_italic = italic
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 8)
	return l


func _place(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0
