class_name Fx
extends MultiMeshInstance3D
## Smoke, steam, splashes, sparks and ash: one pool of puffs for everything. They shrink at the end of their life, nothing is see-through.

const MAX: int = 900
## life, size at the start, size in the middle, pull (up is positive), slows down
const KINDS: Dictionary = {
	smoke = {life = 2.6, a = 0.16, b = 0.5, pull = 1.2, drag = 1.2, glow = 0.0},
	steam = {life = 0.9, a = 0.08, b = 0.26, pull = 1.6, drag = 2.0, glow = 0.25},
	splash = {life = 0.32, a = 0.05, b = 0.035, pull = -9.0, drag = 0.0, glow = 0.1},
	spark = {life = 1.1, a = 0.035, b = 0.03, pull = 0.8, drag = 0.6, glow = 1.6},
	ash = {life = 1.2, a = 0.07, b = 0.05, pull = -5.0, drag = 0.5, glow = 0.0},
	dust = {life = 0.5, a = 0.05, b = 0.14, pull = 0.4, drag = 3.0, glow = 0.0},
}

var _p: PackedVector3Array = []
var _v: PackedVector3Array = []
var _t: PackedFloat32Array = []
var _k: Array[Dictionary] = []
var _s: PackedFloat32Array = []
var _next: int = 0
var _top: int = 0 ## none used above this


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_p.resize(MAX)
	_v.resize(MAX)
	_t.resize(MAX)
	_s.resize(MAX)
	for i in MAX:
		_k.append(KINDS.smoke)
	Style.changed.connect(_look)
	_look()


func _look() -> void:
	multimesh.instance_count = 0
	multimesh.mesh = Style.puff_mesh()
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	material_override = Style.fx("puff")
	for i in MAX:
		_t[i] = 0.0


func puff(kind: String, pos: Vector3, vel: Vector3, color: Color, size: float = 1.0) -> void:
	var i: int = _next
	_next = (_next + 1) % MAX
	_top = maxi(_top, i + 1)
	_p[i] = pos
	_v[i] = vel
	_k[i] = KINDS[kind]
	_t[i] = _k[i].life * randf_range(0.75, 1.15)
	_s[i] = size
	multimesh.set_instance_color(i, color)
	multimesh.set_instance_custom_data(i, Color(_k[i].glow, randf(), 0, 0))


func burst(kind: String, pos: Vector3, n: int, speed: float, color: Color, size: float = 1.0) -> void:
	for i in n:
		puff(kind, pos, Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1)) * speed, color, size * randf_range(0.7, 1.3))


## Smoke has a colour of its own in each style
static func smoke_color(dark: float) -> Color:
	match Style.cur:
		Style.PIXEL:
			return Pal.SLATE.lerp(Pal.BLACK, dark)
		Style.COMIC:
			return Color("8a86a8").lerp(Color("3d3a57"), dark)
		Style.CARD:
			return Color("9a9288").lerp(Color("4d463f"), dark)
	return Color("8f8f9c").lerp(Color("35333d"), dark)


func _process(dt: float) -> void:
	var used: int = 0
	for i in _top:
		if _t[i] <= 0.0:
			if _t[i] > -1.0:
				_t[i] = -1.0
				multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		used = i + 1
		_t[i] -= dt
		var k: Dictionary = _k[i]
		var age: float = 1.0 - clampf(_t[i] / k.life, 0.0, 1.0)
		var v: Vector3 = _v[i]
		v.y += k.pull * dt
		v *= maxf(0.0, 1.0 - k.drag * dt)
		_v[i] = v
		_p[i] += v * dt
		var s: float = lerpf(k.a, k.b, minf(1.0, age * 2.0)) * _s[i] * clampf((1.0 - age) * 3.5, 0.01, 1.0)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), _p[i]))
	_top = used
	multimesh.visible_instance_count = used
