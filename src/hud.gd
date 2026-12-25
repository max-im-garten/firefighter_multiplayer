class_name Hud
extends CanvasLayer
## Everything you see on the screen while playing: steps, tank, water strength, what E does, messages

var world: World
var _root: Control
var _steps: VBoxContainer
var _act: Label
var _held: Label
var _ring: ProgressBar
var _toast: Label
var _toast_t: float = 0.0
var _tank: ProgressBar
var _flow: Label
var _water: Control
var _keys: Label
var _crew: Label
var _dot: ColorRect
var _edge: ColorRect
var _black: ColorRect
var _theo: Label
var _title: Label


func _ready() -> void:
	layer = 1
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_edge = ColorRect.new()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; uniform float k = 0.0; uniform vec3 c : source_color = vec3(1.0, 0.3, 0.0); void fragment() { float d = length((UV - 0.5) * vec2(1.3, 1.1)); COLOR = vec4(c, smoothstep(0.75 - 0.35 * k, 0.95, d) * k); }"
	_edge.material = m
	_root.add_child(_edge)
	_dot = ColorRect.new()
	_dot.color = Color(1, 1, 1, 0.8)
	_dot.custom_minimum_size = Vector2(5, 5)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_dot, Control.PRESET_CENTER, Vector2.ZERO)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_put(box, Control.PRESET_TOP_LEFT, Vector2(20, 14))
	_title = Ui.text("", 24, Pal.YELLOW)
	box.add_child(_title)
	_steps = VBoxContainer.new()
	_steps.add_theme_constant_override("separation", -2)
	box.add_child(_steps)
	_crew = Ui.text("", 18, Pal.SILVER)
	_crew.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crew.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_put(_crew, Control.PRESET_TOP_RIGHT, Vector2(-20, 14))
	_act = _center("", 24, 70)
	_held = _center("", 18, 100)
	_ring = ProgressBar.new()
	_ring.show_percentage = false
	_ring.max_value = 1.0
	_ring.custom_minimum_size = Vector2(140, 10)
	_put(_ring, Control.PRESET_CENTER, Vector2(0, 136))
	_toast = _center("", 24, -190)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD
	_water = VBoxContainer.new()
	_put(_water, Control.PRESET_BOTTOM_LEFT, Vector2(20, -92))
	_flow = Ui.text("", 24)
	_water.add_child(_flow)
	_tank = ProgressBar.new()
	_tank.show_percentage = false
	_tank.custom_minimum_size = Vector2(260, 22)
	_tank.add_theme_stylebox_override("background", Ui.panel(Pal.BLACK, 0, 0))
	_tank.add_theme_stylebox_override("fill", Ui.panel(Pal.SKY, 0, 0))
	_water.add_child(_tank)
	_keys = Ui.text("", 17, Pal.SILVER)
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_put(_keys, Control.PRESET_BOTTOM_RIGHT, Vector2(-20, -12))
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)
	_root.theme = Ui.theme()
	rewire()


func _put(c: Control, preset: int, offset: Vector2) -> void:
	_root.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	c.offset_left += offset.x
	c.offset_right += offset.x
	c.offset_top += offset.y
	c.offset_bottom += offset.y


func _center(s: String, size: int, y: float) -> Label:
	var l: Label = Ui.text(s, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 760
	_put(l, Control.PRESET_CENTER, Vector2(0, y))
	return l


func toast(text: String) -> void:
	_toast.text = text
	_toast_t = 2.5 + text.length() * 0.05


func _process(dt: float) -> void:
	visible = Net.playing
	if not visible:
		return
	var p: Player = world.player
	_toast_t -= dt
	_toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
	_dot.visible = not p.frozen
	_act.text = "[%s]  %s" % [Keys.label("use"), p.act.text] if p.act else ""
	_held.text = "hold [%s]  %s" % [Keys.label("use"), p.held.text] if p.held and p.held.text != "Lay the hose down" else ""
	_held.modulate = Color(1, 1, 1, 0.75)
	_ring.visible = p.press > 0.15 and p.held != null
	_ring.value = p.press
	var m: ShaderMaterial = _edge.material
	m.set_shader_parameter("k", 0.9 if p.hot >= 1.0 else p.hot * 0.8)
	_black.color.a = clampf(p.fade, 0.0, 1.0)
	_steps_show()
	var i: int = world.hoses.held_by(Net.id())
	_water.visible = i >= 0 or p.brace != 0
	if i >= 0:
		var h: Hoses.Hose = world.hoses.list[i]
		var f: String = Tune.FLOW[h.flow].name
		if h.port < 0:
			_flow.text = "Hose is not connected"
		elif h.blocked:
			_flow.text = "SOMEBODY STANDS ON THE HOSE!"
		elif world.hoses.tank <= 0.5 and h.on:
			_flow.text = "Tank is empty! Turn the water off for a while"
		else:
			_flow.text = "%s %s   water %s" % [f, ["●○○", "●●○", "●●●"][h.flow], "ON" if h.on else "off"]
		_flow.modulate = Pal.PINK if h.blocked or world.hoses.tank < 15.0 else Color.WHITE
		_keys.text = Keys.fill("{tool}  water on / off\n{adjust}  strength\n{crouch}  crouch, stands firm\n{drop}  let the hose fall")
		if p.held and p.held.text == "Lay the hose down":
			_keys.text += "\nhold %s  lay it down" % Keys.label("use")
	else:
		_flow.text = "You hold on tight" if p.brace else ""
		_keys.text = Keys.fill("{move}  walk    {sprint}  run    {jump}  jump\n{shout}  shout    {view}  look at yourself    {tuning}  tuning")
	_tank.value = world.hoses.tank
	var names: PackedStringArray = []
	if Net.crew.size() > 1:
		for id: int in Net.crew:
			names.append(Net.crew[id].name + (" (host)" if id == 1 else ""))
	_crew.text = "\n".join(names)


func _steps_show() -> void:
	var l: Level = world.level
	_title.text = l.title if l.steps.is_empty() or l.now < l.steps.size() else "Free play"
	while _steps.get_child_count() < l.steps.size():
		_steps.add_child(Ui.text("", 19))
	for k in l.steps.size():
		var t: Label = _steps.get_child(k)
		t.visible = k <= l.now and l.now < l.steps.size() and k >= l.now - 2
		var done: bool = k < l.now
		t.text = ("✓ " if done else "▸ ") + l.steps[k].text + ("   (%s)" % l.note if k == l.now and l.note else "")
		t.modulate = Color(0.6, 0.9, 0.6, 0.8) if done else Color.WHITE


## A new level has been built
func rewire() -> void:
	world.toast.connect(toast)
