class_name Puddles
extends MultiMeshInstance3D
## Wet patches and puddles on the ground where water lands. Only for the eye, only in the realistic look.

const MAX: int = 160
const GRID: float = 0.9
var _at: Dictionary = {} ## square of the ground -> number
var _p: PackedVector3Array = []
var _n: PackedFloat32Array = []
var _wait: float = 0.0


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var q := PlaneMesh.new()
	q.size = Vector2(3.4, 3.4)
	multimesh.mesh = q
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	Style.changed.connect(_look)
	_look()


func _look() -> void:
	visible = Style.real()
	material_override = Style.fx("puddle") if visible else null


func wet(p: Vector3, amount: float) -> void:
	if not visible:
		return
	var key := Vector3i((p / GRID).round())
	if not _at.has(key):
		if _p.size() >= MAX:
			return
		_at[key] = _p.size()
		_p.append(Vector3(key.x * GRID, p.y + 0.03, key.z * GRID))
		_n.append(0.0)
	_n[_at[key]] = minf(1.0, _n[_at[key]] + amount * (1.1 - _n[_at[key]]))


func _process(dt: float) -> void:
	_wait -= dt
	if not visible or _wait > 0.0:
		return
	_wait = 0.1
	for i in _p.size(): # dries slowly
		_n[i] = maxf(0.0, _n[i] - 0.0012)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _p[i] + Vector3(0, i % 7 * 0.0012, 0)))
		multimesh.set_instance_custom_data(i, Color(_n[i], 0, 0, 0))
	multimesh.visible_instance_count = _p.size()
