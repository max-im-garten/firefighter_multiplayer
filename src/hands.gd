class_name Hands
extends Node3D
## Your own gloves in front of the camera: on the nozzle, or around a rolled-up hose. Everything that is felt when holding
## the hose is shown here: the kick, the trembling, the weight. Child of the camera. The models come from models/hands.py.

const TIP := Vector3(0.24, -0.26, -0.85) ## must fit People.aim
const DIR := Vector3(-0.22, 0.24, -0.86)
const NEAR: float = 0.74 ## everything small and close: looks the same, but does not stick into walls

var kick: float = 0.0 ## 0..1 how hard the water pushes
var walk: float = 0.0 ## metres walked
var fast: float = 0.0 ## speed
var turn: Vector2 = Vector2.ZERO ## how fast the view turns
var scared: float = 0.0
var _tool: Node3D
var _carry: Node3D
var _nozzle: Node3D
var _arms: Array[Node3D] = []
var _home: Array[Vector3] = []
var _up: float = 0.0 ## 0 lowered, 1 in place
var _shown: int = 0
var _lag := Vector2.ZERO
var _speed := Vector2.ZERO
var _back: float = 0.0
var _back_v: float = 0.0
var _beat: int = -1


func _ready() -> void:
	scale = Vector3.ONE * NEAR
	_tool = Clay.model("hands", self)
	_nozzle = Clay.model("nozzle", _tool, TIP)
	_nozzle.basis = Basis.looking_at(DIR)
	_carry = Clay.model("carry", self)
	Hoses.make_coil(_carry, Vector3(0, -0.40, -0.66)).rotation.x = 0.25
	for n: String in ["ArmL", "ArmR", "Tail"]:
		_arms.append(_tool.find_child(n, true, false))
		_home.append(_arms[-1].position)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## what: 0 nothing, 1 the nozzle, 2 the rolled-up hose. on: water runs, flow: strength 0..2
func show_what(what: int, on: bool, flow: int, dt: float) -> void:
	if what != _shown and what != 0: # the new thing comes up from below
		_shown = what
		_up = 0.0
	_up = move_toward(_up, 1.0 if what != 0 else 0.0, dt * 4.5)
	if what == 0 and _up <= 0.0:
		_shown = 0
	visible = _shown != 0
	_tool.visible = _shown == 1
	_carry.visible = _shown == 2
	if not visible:
		return
	# springs, always smooth; the picture below changes only with the film
	_speed += ((turn * 0.02).limit_length(0.12) - _lag) * dt * 160.0 - _speed * minf(1.0, dt * 14.0)
	_lag += _speed * dt
	_back_v += (kick - _back) * dt * 260.0 - _back_v * minf(1.0, dt * 13.0)
	_back += _back_v * dt
	if _beat == Clay.beat:
		return
	_beat = Clay.beat
	var t: float = Clay.now
	var step: float = walk / 1.7 * PI
	var k: float = clampf(fast / 4.4, 0.0, 1.5)
	var shiver := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.006 * _back + 0.007 * scared)
	var rise: float = 1.0 - pow(1.0 - _up, 2.5) + 0.10 * sin(_up * PI) # comes up a little too far
	position = Vector3(cos(step) * 0.022 * k + _lag.x, absf(sin(step)) * -0.026 * k - _lag.y + sin(t * 1.7) * 0.004 - (1.0 - rise) * 0.55, 0.085 * _back) + shiver
	rotation = Vector3(-0.5 * (1.0 - rise) + 0.05 * _back, -_lag.x * 0.8, cos(step) * 0.015 * k - _lag.x * 0.6)
	for i in 3: # the arms are clay, too: each follows a little later and differently
		var w := Vector3(sin(t * 1.3 + i * 2.0), sin(t * 1.9 + i), 0.0) * 0.006 + shiver * (0.8 + i * 0.4)
		_arms[i].rotation = w * 4.0 + Vector3(0.10 * _back * (1.0 if i == 0 else 0.6), 0, 0)
		_arms[i].position = _home[i] + w * 0.3
	Hoses.set_nozzle(_nozzle, on, flow)
