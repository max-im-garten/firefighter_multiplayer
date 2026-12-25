class_name Figure
extends Node3D
## A volunteer made of clay (models/person.py), every player as the others see them. Feet at the origin, looks to -Z.
## Set the variables from outside whenever you like; the figure works out its own pose, a new one with each film picture (Clay.beat).
## No finished clips: walking, holding, falling and all gestures are calculated here. Arms and legs find their own way to where hands and boots should be.

# places in the model, the same numbers as in models/person.py
const HIPS := Vector3(0, 0.50, 0)
const SPINE := Vector3(0, 0.68, 0)
const CHEST := Vector3(0, 0.88, 0)
const NECK := Vector3(0, 1.02, 0)
const BELLY := Vector3(0, 0.62, -0.22)
const SHOULDER := Vector3(0.255, 0.05, 0) ## from the chest
const LEG := Vector3(0.135, -0.03, 0) ## from the hips
const ANKLE: float = 0.13
const ARM: float = 0.25 ## upper arm; the lower one is as long
const SHIN: float = 0.17
const EYE_AT := Vector3(0.082, 0.333, -0.205) ## from the neck
const BROW_AT := Vector3(0.123, 0.462, -0.268)
const STACHE_AT := Vector3(0.0, 0.147, -0.325)
const HATCH := Vector3(0, 0.4647, 0.0697) ## where the helmet sits
const NOSE_AT := Vector3(0, 0.2269, -0.2706)
const REACH: float = 0.152 ## from the wrist to the middle of what the hand holds
const FRONT: float = 0.17 ## the hands on the nozzle, behind its tip
const REAR: float = 0.36
const MOUTHS: Array[String] = ["Smile", "Grin", "Shout", "Oh", "Sad"]
const HANDS: Array[String] = ["Rest", "Open", "Grip", "Thumb", "Point"]
const TALK: Array[String] = ["Oh", "Grin", "Shout", "Smile", "Oh", "Shout", "Grin", "Sad", "Oh", "Smile"]
const HAIR: Array[Color] = [Color("4a2f26"), Color("5e3b2c"), Color("c8641e"), Color("e0ab3a"), Color("a9a29a"), Color("2b2226")]
## Springs: things that arrive late and swing over. [swings per second, how soon they calm down (1 = no swing)]
enum { BODY, TILT, TURN, HAND_L, HAND_R, HEAD, BELLY_, HAT, HAT_TILT, NOSE_, MOUST, SQUASH, SPRINGS }
const SPRING: Array[Vector2] = [Vector2(2.4, 0.55), Vector2(2.2, 0.5), Vector2(2.4, 0.55), Vector2(2.7, 0.55), Vector2(2.7, 0.55), Vector2(2.3, 0.5),
	Vector2(2.6, 0.22), Vector2(2.9, 0.30), Vector2(2.3, 0.22), Vector2(4.0, 0.25), Vector2(3.4, 0.22), Vector2(2.3, 0.32)]

var face: int = 0 ## picks moustache, hair, nose and so on. Set before build()
var speed: float = 0.0 ## metres per second
var crouch: float = 0.0 ## 0..1
var holding: bool = false ## both hands around a nozzle at the place of People.aim()
var pitch: float = 0.0 ## radians, positive looks up
var lying: float = 0.0 ## 0..1, tips over onto the back
var burning: float = 0.0 ## 0..1, trousers on fire
var wet: float = 0.0 ## 0..1, shiny and shivering
var talk: float = 0.0 ## above 0 the mouth moves
var push: float = 0.0 ## 0..1, how hard the water kicks back
var act: String = "" ## a gesture, as long as it is set: "wave", "cheer", "point", "shrug", "thumb", "salute", "cough", "look" (and "scratch", "hitch", which it does by itself when bored)
var mood: String = "" ## "happy", "scared", "angry", "sad", "smug"

var _rig: Node3D
var _bones: Skeleton3D
var _arm0: Array[int] = [0, 0]
var _leg0: Array[int] = [0, 0]
var _b_hips: int
var _b_spine: int
var _b_chest: int
var _b_neck: int
var _b_belly: int
var _head: Node3D
var _hat: Node3D
var _nose: Node3D
var _boot: Array[Node3D] = []
var _hand: Array[Node3D] = []
var _hands: Array[Dictionary] = [{}, {}]
var _shown: Array[String] = ["", ""]
var _mouth: Dictionary = {}
var _mouth_now: String = ""
var _eye: Array[Node3D] = []
var _lid: Array[Node3D] = []
var _brow: Array[Node3D] = []
var _stache: Array[Node3D] = []
var _mats: Array[ShaderMaterial] = []
var _mug: bool = false
# this person
var _eye_size := Vector2(1.05, 0.95)
var _nose_size: float = 1.0
var _head_size := Vector3.ONE
var _fat: float = 1.0
var _brow_own: float = 0.0
var _rng := RandomNumberGenerator.new()
# time
var _beat: int = -1
var _t: float = 0.0
var _phase: float = 0.0
var _was := Vector3.INF
var _was_v := Vector3.ZERO
var _way := Vector3.FORWARD ## where the legs go, seen from the body
var _sp: Array[Vector3] = []
var _sv: Array[Vector3] = []
var _sk: Array[PackedFloat32Array] = []
var _sk_dt: float = -1.0
# slow states
var _go: float = 0.0
var _run: float = 0.0
var _hold: float = 0.0
var _kick: float = 0.0
var _burn: float = 0.0
var _lie: float = 0.0
var _down: bool = false
var _air: float = 0.0
var _squash: float = 0.0
var _doing: String = ""
var _act_t: float = 0.0
var _bored: float = 4.0
var _own: String = "" ## what it does because nothing happens
var _own_t: float = 0.0
var _blink: float = 2.0
var _gaze := Vector2.ZERO
var _gaze_t: float = 0.0
var _talk_i: int = 0
var _wet_was: float = 0.0
var _boil_n: int = 0
var _said: float = 0.0
var _play_left: float = -1.0
# the pose that is being worked out, all in the space of the rig
var _hip: Vector3
var _hip_b: Basis
var _chest: Vector3
var _chest_b: Basis
var _neck: Vector3


# ---------- kneading ----------

## look: "" for players, "theo" or "hilda"
func build(helmet: Color, skin: Color, look: String = "") -> void:
	_rng.seed = hash([face, look, "clay"])
	var hilda: bool = look == "hilda"
	var theo: bool = look == "theo"
	if hilda:
		helmet = Color("f1e9d8")
	_mug = hilda
	helmet = _deep(helmet, 1.12, 0.86)
	skin = _deep(skin, 1.25, 0.90)
	var hair: Color = HAIR[_rng.randi() % 4]
	if hilda:
		hair = HAIR[4]
	elif theo:
		hair = HAIR[2]
	var style: int = _rng.randi() % 5 # 0, 1 handlebar, 2 walrus, 3, 4 nothing
	if hilda or theo:
		style = 4
	_nose_size = 0.9 if hilda else _rng.randf_range(0.85, 1.2)
	_eye_size = Vector2(_rng.randf_range(0.96, 1.08), _rng.randf_range(0.96, 1.08))
	_head_size = Vector3(_rng.randf_range(0.92, 1.06), 1, 1)
	_head_size.y = _rng.randf_range(0.95, 1.10) if not theo else 1.08
	_fat = _rng.randf_range(0.88, 1.18) if not theo else 0.85
	_brow_own = 0.25 if hilda else _rng.randf_range(-0.12, 0.12)

	var coat: ShaderMaterial = Clay.mat({rest = true, tint = helmet}, true)
	var face_: ShaderMaterial = Clay.mat({rest = true, tint = skin}, true)
	var hairy: ShaderMaterial = Clay.mat({rest = true, tint = hair}, true)
	var hat: ShaderMaterial = Clay.mat({rest = true, tint = helmet, rough = 0.6}, true)
	var glove: ShaderMaterial = Clay.mat({rest = true}, true)
	_mats = [coat, face_, hairy, hat, glove]
	var trim: ShaderMaterial = Clay.mat({rest = true, rough = 0.6})

	var all: Node3D = load("res://assets/clay/person.glb").instantiate()
	var bits: Dictionary = {}
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		bits[String(m.name)] = m
	_rig = Node3D.new()
	add_child(_rig)
	_bones = all.find_children("*", "Skeleton3D", true, false)[0]
	_bones.get_parent().remove_child(_bones)
	_bones.owner = null
	_bones.transform = Transform3D.IDENTITY
	_rig.add_child(_bones)
	_dress(bits.Body, coat)
	bits.Body.custom_aabb = AABB(Vector3(-1.3, -0.6, -1.3), Vector3(2.6, 3.2, 2.6))
	for i in 2:
		_arm0[i] = _bones.find_bone(["armL0", "armR0"][i])
		_leg0[i] = _bones.find_bone(["legL0", "legR0"][i])
	_b_hips = _bones.find_bone("hips")
	_b_spine = _bones.find_bone("spine")
	_b_chest = _bones.find_bone("chest")
	_b_neck = _bones.find_bone("neck")
	_b_belly = _bones.find_bone("belly")

	_head = _node(_rig)
	_put(bits.Skull, _head, face_)
	_nose = _put(bits.Nose, _head, face_)
	for n: String in MOUTHS:
		_mouth[n] = _put(bits[n], _head, face_)
		_mouth[n].visible = false
	if theo or hilda or _rng.randf() < 0.8:
		_put(bits.Hair, _head, hairy)
	if theo or hilda or (style > 2 and _rng.randf() < 0.6):
		_put(bits.Curls, _head, hairy)
	if hilda or (style > 2 and _rng.randf() < 0.4):
		_put(bits.Bun, _head, hairy)
	_hat = _node(_head)
	_hat.position = HATCH
	_put(bits.Helmet, _hat, hat).position = Vector3.ZERO
	_put(bits.Trim, _hat, trim).position = Vector3.ZERO
	for i in 2:
		var x: float = -1.0 if i == 0 else 1.0
		_eye.append(_put(bits.Eye.duplicate(), _head, Clay.mat({glaze = 1.0}), false))
		_lid.append(_put(bits.Lid.duplicate(), _head, face_, false))
		_brow.append(_put(bits.Brow.duplicate(), _head, hairy, false))
		if style < 3:
			_stache.append(_put(bits["Stache" if style < 2 else "Walrus"].duplicate(), _head, hairy))
		_boot.append(_put(bits.Boot.duplicate(), _rig, glove))
		var h: Node3D = _node(_rig)
		_hand.append(h)
		for n: String in HANDS:
			_hands[i][n] = _put(bits[n].duplicate(), h, glove)
			_hands[i][n].visible = false
		if _mug and i == 0:
			_put(bits.Mug.duplicate(), h, trim)
	all.free()
	for i in SPRINGS:
		_sp.append(Vector3.ZERO)
		_sv.append(Vector3.ZERO)
		_sk.append(PackedFloat32Array([1, 0, 0, 1]))
	_t = _rng.randf() * 10.0
	_phase = _rng.randf()
	_bored = _rng.randf_range(3.0, 8.0)
	_beat = -1
	animate(0.0, Vector3.ZERO)
	for i in 12: # let everything calm down
		animate(0.1, Vector3.ZERO)


## The studio light is strong: richer, a little darker
static func _deep(c: Color, more: float, dark: float) -> Color:
	return Color.from_hsv(c.h, minf(1.0, c.s * more), c.v * dark)


func _node(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	return n


func _dress(m: MeshInstance3D, mat: ShaderMaterial) -> void:
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, mat)


func _put(m: MeshInstance3D, parent: Node3D, mat: ShaderMaterial, shadow: bool = true) -> MeshInstance3D:
	if m.get_parent():
		m.get_parent().remove_child(m)
	m.owner = null
	parent.add_child(m)
	_dress(m, mat)
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Shows or hides the whole figure (your own hands are drawn elsewhere)
func set_first_person(on: bool) -> void:
	visible = not on


## A gesture that ends by itself
func play(what: String, seconds: float = 1.6) -> void:
	act = what
	_act_t = 0.0
	_play_left = seconds


# ---------- the film ----------

func _process(_dt: float) -> void:
	if _rig == null or _beat == Clay.beat:
		return
	_beat = Clay.beat
	var p: Vector3 = global_position
	var v := Vector3.ZERO
	if _was != Vector3.INF and Clay.gap > 0.0:
		v = (p - _was) / Clay.gap
		if v.length() > 25.0: # carried somewhere else
			v = Vector3.ZERO
	_was = p
	if not is_visible_in_tree():
		return
	animate(Clay.gap, global_basis.orthonormalized().inverse() * v)


## A spring: returns where it is now. The exact solution, so it stays calm with 12 pictures per second, too
func _swing(i: int, to: Vector3) -> Vector3:
	var k: PackedFloat32Array = _sk[i]
	var x: Vector3 = _sp[i] - to
	var v: Vector3 = _sv[i]
	_sp[i] = to + x * k[0] + v * k[1]
	_sv[i] = x * k[2] + v * k[3]
	return _sp[i]


func _wind(dt: float) -> void:
	_sk_dt = dt
	for i in SPRINGS:
		var w: float = SPRING[i].x * TAU
		var z: float = SPRING[i].y
		var wd: float = w * sqrt(1.0 - z * z)
		var e: float = exp(-z * w * dt)
		var c: float = cos(wd * dt)
		var s: float = sin(wd * dt)
		_sk[i] = PackedFloat32Array([e * (c + z * w / wd * s), e * s / wd, -e * w * w / wd * s, e * (c - z * w / wd * s)])


## The next picture, dt seconds after the last one. v: how the figure has moved, seen from itself (metres per second).
## Called by _process; tests call it directly
func animate(dt: float, v: Vector3) -> void:
	if absf(dt - _sk_dt) > 0.0001:
		_wind(dt)
	var beats: float = minf(dt * 12.0, 2.0) # small pushes count the same with every speed of the film
	_t += dt
	if _play_left > 0.0:
		_play_left -= dt
		if _play_left <= 0.0:
			act = ""
	# ---------- what is going on ----------
	var dv: Vector3 = (v - _was_v).limit_length(8.0)
	_was_v = v
	_burn = move_toward(_burn, burning, dt * 5.0)
	_hold = move_toward(_hold, 1.0 if holding else 0.0, dt * 5.0)
	_kick = move_toward(_kick, push if holding else 0.0, dt * 6.0)
	var pace: float = maxf(speed, _burn * 5.0 if speed < 0.5 else 0.0)
	_go = move_toward(_go, clampf(pace / 1.2, 0.0, 1.0), dt * (7.0 if pace > 0.1 else 11.0))
	_run = move_toward(_run, clampf((pace - 4.6) / 1.8, 0.0, 1.0), dt * 4.0)
	var flat := Vector3(v.x, 0, v.z)
	if flat.length() > 0.4:
		_way = _way.slerp(flat.normalized(), 0.6).normalized() if _way.dot(flat) > -0.9 * flat.length() else flat.normalized()
	elif speed < 0.1:
		_way = Vector3.FORWARD
	var hz: float = clampf(1.25 + pace * 0.17, 1.25, 2.45)
	var stride: float = clampf(pace / (4.0 * hz) + 0.05, 0.1, 0.40) * _go
	if pace > 0.05:
		_phase = fposmod(_phase + dt * hz, 1.0)
	# in the air, and landing
	var flying: bool = absf(v.y) > 1.3 and _lie < 0.1
	if _air > 0.5 and not flying and absf(v.y) < 1.0:
		_sv[SQUASH].x = -5.5
		_sv[HAT].y += 1.6
	_air = move_toward(_air, 1.0 if flying else 0.0, dt * (9.0 if flying else 7.0))
	var up_v: float = clampf(v.y * 0.03, -0.09, 0.09) * _air
	_squash = clampf(_swing(SQUASH, Vector3.ZERO).x, -0.26, 0.2)
	# starting and stopping: the feet do it, the rest comes later
	var jolt: float = clampf(dv.z, -5.0, 5.0) * 2.4
	_sv[TILT].x -= jolt * 0.7
	_sv[TURN].x -= jolt
	_sv[HEAD].x -= jolt * 1.2
	_sv[TURN].z += clampf(dv.x, -4.0, 4.0) * 0.8
	# falling over and getting up have their own time
	if lying > 0.5:
		_down = true
		_lie = minf(1.0, _lie + dt / 0.45)
	else:
		if _lie > 0.0 and _lie <= dt / 0.85: # and up!
			_sv[SQUASH].x = 2.6
		_down = false
		_lie = maxf(0.0, _lie - dt / 0.85)
	var busy: bool = _hold > 0.0 or _go > 0.1 or _burn > 0.0 or _lie > 0.0 or _air > 0.0 or crouch > 0.3
	_think(dt, busy)
	var doing: String = act if act != "" else _own
	if doing != _doing:
		_doing = doing
		_act_t = 0.0
	_act_t += dt

	# ---------- the pose ----------
	var a: float = _phase * TAU
	var breath: float = sin(_t * 2.1)
	var calm: float = 1.0 - _go
	var sway: float = sin(_t * 0.9) * calm * (1.0 - _hold)
	var body := Vector3(sway * 0.035, -0.012 * breath * calm + 0.7 * minf(0.0, _squash), 0) # how far the hips are from their place
	var tilt := Vector3(0, 0, -sway * 0.05) # hips: forward is negative x
	var lean := Vector3(0.015 * breath, sin(_t * 0.6) * 0.06 * calm, sway * 0.04) # the chest
	var look := Vector3(clampf(pitch, -0.9, 0.8) * 0.75, 0, 0) # the head
	var feet: Array[Vector3] = [Vector3(-0.155, 0, 0), Vector3(0.155, 0, 0)]
	var turn: Array[float] = [0.28, -0.28] # toes outwards
	var toe: Array[float] = [0.0, 0.0]
	# hands: seen from the chest
	var hand: Array[Vector3] = [Vector3(-0.47, -0.36, -0.07), Vector3(0.47, -0.36, -0.07)]
	var along: Array[Vector3] = [Vector3(-0.25, -1, -0.12), Vector3(0.25, -1, -0.12)] # where the fingers point
	var thumb: Array[Vector3] = [Vector3(0.3, 0, -1), Vector3(-0.3, 0, -1)]
	var kind: Array[String] = ["Rest", "Rest"]
	var mouth: String = "Smile"
	var wide: float = 0.52 # lids: 0 shut, 1 wide open
	var cross: float = _brow_own # brows: positive angry, negative worried
	var brow_up: float = 0.0
	var gaze: Vector2 = _gaze
	var hat_push: float = 0.0
	var shiver: float = 0.0
	var shoulders: float = 0.0
	var squeeze: float = 1.0 + 0.012 * breath * calm + _squash + up_v

	match mood:
		"happy":
			mouth = "Grin"
			brow_up = 0.35
			wide = 0.5
			cross = -0.12
		"scared":
			mouth = "Sad"
			brow_up = 0.8
			wide = 1.0
			cross = -0.5
			shiver = 0.4
		"angry":
			mouth = "Grin"
			brow_up = -0.5
			wide = 0.32
			cross = 0.55
			look.x -= 0.1
		"sad":
			mouth = "Sad"
			brow_up = 0.2
			wide = 0.24
			cross = -0.5
			look.x -= 0.28
			lean.x -= 0.12
			gaze.y -= 0.35
		"smug":
			wide = 0.2
			brow_up = 0.3
			look += Vector3(0.16, 0, 0.1)
			lean.x += 0.08

	# the mood is in the whole body, too
	if mood != "" and calm > 0.5 and _doing == "":
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			match mood:
				"angry", "smug": # hands on the hips
					hand[i] = Vector3(0.42 * x, -0.27, -0.04)
					along[i] = Vector3(-0.8 * x, -0.5, -0.3)
					thumb[i] = Vector3(0, 0, 1)
					feet[i].x += 0.05 * x
				"scared": # bites its gloves
					hand[i] = Vector3(0.17 * x, 0.06, -0.42)
					along[i] = Vector3(-0.35 * x, 1, 0.1)
					thumb[i] = Vector3(0, 0.1, 1)
					feet[i].x -= 0.04 * x
				"sad":
					hand[i] = Vector3(0.40 * x, -0.42, -0.22)
				"happy":
					hand[i] += Vector3(0.05 * x, 0.05 + 0.03 * sin(_t * 5.0), 0.02)
		match mood:
			"angry":
				lean.x -= 0.10
				toe[1] = 0.35 * maxf(0.0, sin(_t * 12.0)) # taps with the boot
			"scared":
				body.y -= 0.05
				shoulders = 0.07
			"sad":
				shoulders = -0.05
				squeeze -= 0.05
			"happy":
				body.y += 0.02 * absf(sin(_t * 5.0))
				lean.z += 0.06 * sin(_t * 5.0)

	# walking
	if _go > 0.0:
		var bob: float = cos(a * 2.0) # 1 when both feet are down
		body.y -= (0.035 + 0.02 * _run) * _go * bob + 0.03 * _go + 0.03 * _run
		body.x += sin(a) * 0.035 * _go
		tilt += Vector3(_way.z * (0.05 + 0.14 * _run), -sin(a + 1.57) * 0.16, sin(a) * 0.075) * _go
		lean += Vector3(_way.z * (0.10 + 0.2 * _run), sin(a + 1.57) * 0.20, -sin(a) * 0.10 - _way.x * 0.12) * _go
		look += Vector3(-0.06 * bob + 0.10 * _run, 0, sin(a) * 0.05) * _go
		squeeze -= 0.035 * bob * _go
		for i in 2:
			var ph: float = fposmod(_phase + 0.5 * i, 1.0)
			var f: Vector3
			if ph < 0.5: # on the ground, going back
				f = _way * stride * (1.0 - ph * 4.0)
				toe[i] = -0.7 * smoothstep(0.32, 0.5, ph) * _go * maxf(0.0, -_way.z)
				toe[i] += 0.35 * (1.0 - smoothstep(0.0, 0.1, ph)) * _go * maxf(0.0, -_way.z)
			else: # through the air
				var s: float = (ph - 0.5) * 2.0
				var e: float = s * s * (3.0 - 2.0 * s)
				f = _way * stride * (-1.0 + 2.0 * e)
				f.y = sin(s * PI) * (0.10 + 0.13 * _run + 0.05 * _burn) * _go
				toe[i] = lerpf(-0.8, 0.4, s) * _go * maxf(0.0, -_way.z)
			feet[i] += f + Vector3(-0.03 * signf(feet[i].x) * _go, 0, 0)
			turn[i] *= 1.0 - 0.4 * _go
			# arms swing against the legs, with bent elbows when running
			var x: float = -1.0 if i == 0 else 1.0
			var sw: float = sin(a + 1.57 + PI * i + PI) * (0.20 + 0.12 * _run) * _go
			var beat: float = sin(a + 1.57 + PI * i)
			var panic := Vector3((0.52 + 0.06 * beat) * x, 0.34 + 0.17 * beat, -0.12 + 0.10 * beat) # runs with both arms up
			hand[i] = (hand[i] + Vector3(-0.04 * x * absf(sw) * 3.0, absf(sw) * 0.55, -sw * 1.35)).lerp(panic, _run)
			along[i] = along[i].lerp(Vector3(-0.2 * x, 0.35, -1.0), clampf(maxf(0.0, sw) * 2.4, 0.0, 1.0)).lerp(Vector3((0.45 - 0.6 * beat) * x, 1, -0.15), _run)
			thumb[i] = thumb[i].lerp(Vector3(-x, 0, -0.3), _run)
			if _run > 0.4:
				kind[i] = "Open"
		if _run > 0.5:
			mouth = "Oh"
			wide = maxf(wide, 0.75)
			brow_up = maxf(brow_up, 0.4)

	# bent knees
	if crouch > 0.0:
		body += Vector3(0, -0.21, 0.07) * crouch
		tilt.x -= 0.30 * crouch
		lean.x -= 0.42 * crouch * (1.0 - _hold)
		look.x += 0.42 * crouch * (1.0 - _hold)
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			feet[i].x += 0.05 * x * crouch
			turn[i] = -x * lerpf(absf(turn[i]), 0.5, crouch)
			hand[i] = hand[i].lerp(Vector3(0.27 * x, 0.16 + 0.05 * sin(a + PI * i) * _go, -0.40), crouch * (1.0 - _hold)) # paws in front, like a thief
			along[i] = along[i].lerp(Vector3(-0.1 * x, -0.55, -1.0), crouch)
		if _hold < 0.5 and _go > 0.2:
			gaze.x = signf(sin(_t * 2.2)) * 0.5
			wide = 0.6

	# gestures
	if _doing != "" and _lie <= 0.0 and _burn < 0.3:
		var t: float = _act_t
		match _doing:
			"wave":
				hand[1] = Vector3(0.60 + 0.13 * sin(t * 11.0), 0.50 - 0.05 * absf(sin(t * 11.0)), -0.12)
				along[1] = Vector3(0.7 * sin(t * 11.0), 1, -0.05)
				thumb[1] = Vector3(-1, 0, -0.2)
				kind[1] = "Open"
				lean += Vector3(0.05, 0, 0.13 + 0.04 * sin(t * 11.0))
				look.z += -0.16
				body.x -= 0.03
				if t < 0.1:
					hand[1] = Vector3(0.40, -0.35, -0.2)
				mouth = "Grin"
				brow_up = 0.6
				wide = 0.6
			"cheer":
				var hop: float = fposmod(t * 2.0, 1.0)
				var h: float = maxf(0.0, sin(hop * TAU - 0.9))
				body.y += h * 0.13 - (1.0 - minf(1.0, h * 4.0)) * 0.07
				squeeze += h * 0.10 - (1.0 - minf(1.0, h * 4.0)) * 0.08
				for i in 2:
					var x: float = -1.0 if i == 0 else 1.0
					hand[i] = Vector3(0.46 * x, 0.50 + h * 0.20, -0.10 + 0.05 * x * sin(t * 6.0))
					along[i] = Vector3(0.25 * x, 1, 0)
					thumb[i] = Vector3(-x, 0, -0.4)
					kind[i] = "Open"
					feet[i].y += h * 0.12
					feet[i].x += h * 0.05 * x
					toe[i] = -0.6 * h
				look.x += 0.25
				mouth = "Shout" if h > 0.3 else "Grin"
				brow_up = 0.7
				wide = 0.65
			"point":
				var jab: float = maxf(0.0, sin(t * 7.0)) * 0.08
				var d := Vector3(0.40 * cos(pitch), sin(pitch), -0.92 * cos(pitch)).normalized() # the chest is turned, the arm is not
				hand[1] = SHOULDER + Vector3(0, 0.05, 0) + d * (0.50 + jab) if t > 0.13 else Vector3(0.45, 0.10, 0.12)
				along[1] = d
				thumb[1] = Vector3(-1, 0.5, 0)
				kind[1] = "Point"
				hand[0] = Vector3(-0.37, -0.30, -0.02)
				along[0] = Vector3(0.8, -0.5, -0.3)
				thumb[0] = Vector3(0, 0, 1)
				lean += Vector3(-0.05 - jab, 0.35, 0)
				look.y -= 0.12
				body.z -= 0.05
				feet[1].z -= 0.12
				feet[0].z += 0.08
				mouth = "Shout" if fposmod(t, 0.9) < 0.45 else "Oh"
				brow_up = 0.5
				cross = 0.25
				wide = 0.7
				gaze = Vector2.ZERO
			"shrug":
				var s: float = smoothstep(0.0, 0.25, t) * (0.85 + 0.15 * sin(t * 7.0))
				shoulders = 0.10 * s
				for i in 2:
					var x: float = -1.0 if i == 0 else 1.0
					hand[i] = Vector3(0.50 * x, 0.0 + 0.10 * s, -0.24)
					along[i] = Vector3(0.9 * x, 0.25, -0.35)
					thumb[i] = Vector3(0.1 * x, 0.2, 1)
					kind[i] = "Open"
				look += Vector3(0.05, 0, 0.26 * signf(sin(t * 1.6 + 0.5)))
				body.y -= 0.02
				mouth = "Sad"
				brow_up = 1.0
				cross = -0.35
				wide = 0.55
				gaze = Vector2(0.5 * sin(t * 1.6), 0.45)
			"thumb":
				hand[1] = Vector3(0.36, 0.10 + 0.03 * sin(t * 8.0), -0.40) if t > 0.12 else Vector3(0.40, -0.30, 0.05)
				along[1] = Vector3(-0.45, 0.1, -1)
				thumb[1] = Vector3(0.10, 1, 0.1)
				kind[1] = "Thumb"
				hand[0] = Vector3(-0.37, -0.30, -0.02)
				along[0] = Vector3(0.8, -0.5, -0.3)
				thumb[0] = Vector3(0, 0, 1)
				lean += Vector3(0.10, 0.12, 0)
				look += Vector3(0.05, 0, -0.14)
				mouth = "Grin"
				brow_up = 0.5
				wide = 0.55
			"salute":
				hand[1] = Vector3(0.46, 0.52, -0.20) if t > 0.15 else Vector3(0.55, -0.1, -0.35)
				along[1] = Vector3(-0.95, 0.35, -0.1)
				thumb[1] = Vector3(-0.5, -0.8, 0.2)
				kind[1] = "Open"
				hand[0] = Vector3(-0.36, -0.44, 0.02)
				along[0] = Vector3(0, -1, 0)
				lean.x += 0.16
				squeeze += 0.05
				body.z -= 0.03
				feet[0] = Vector3(-0.115, 0, 0)
				feet[1] = Vector3(0.115, 0, 0)
				turn[0] = 0.5
				turn[1] = -0.5
				look.x += 0.10
				mouth = "Smile"
				wide = 0.8
				brow_up = 0.3
				gaze = Vector2.ZERO
				if t > 0.12 and t < 0.24: # the hand hits the helmet
					_sv[HAT_TILT] += Vector3(0.6, 0, 3.4) * beats
					_sv[HAT] += Vector3(0, 0.7, 0) * beats
			"cough":
				var c: float = fposmod(t * 1.9, 1.0)
				var k: float = exp(-c * 5.0) if c > 0.0 else 0.0
				lean.x -= 0.22 + 0.30 * k
				look.x -= 0.10 + 0.22 * k
				shoulders = 0.06 * k
				body.y -= 0.03 * k
				hand[1] = Vector3(0.14, 0.10, -0.46)
				along[1] = Vector3(-0.75, 0.25, 0.25)
				thumb[1] = Vector3(0.2, 1, 0)
				kind[1] = "Grip"
				hand[0] = Vector3(-0.20, -0.28, -0.40)
				along[0] = Vector3(0.7, -0.1, 0.1)
				thumb[0] = Vector3(0, 1, 0)
				mouth = "Shout" if k > 0.35 else "Oh"
				wide = 0.0 if k > 0.3 else 0.3
				cross = -0.4
				brow_up = 0.4 * k
				_sv[NOSE_] += Vector3(0, 0, -1.2) * (beats if k > 0.6 else 0.0)
				_sv[HAT] += Vector3(0, 0.55, 0) * (beats if k > 0.6 else 0.0)
			"look":
				var s: float = sin(t * 1.5)
				hand[1] = Vector3(0.36, 0.60, -0.34)
				along[1] = Vector3(-0.9, 0.10, -0.12)
				thumb[1] = Vector3(0, -0.3, 1)
				kind[1] = "Open"
				hand[0] = Vector3(-0.37, -0.30, -0.02)
				along[0] = Vector3(0.8, -0.5, -0.3)
				thumb[0] = Vector3(0, 0, 1)
				lean += Vector3(-0.14, -s * 0.35, 0)
				look += Vector3(0.10, -s * 0.35, 0)
				body += Vector3(0, 0.03, -0.05)
				toe[0] = -0.35
				toe[1] = -0.35
				mouth = "Oh"
				wide = 0.36
				cross = 0.3
				gaze = Vector2(-s * 0.5, 0)
			"scratch": # the bum, of course
				hand[1] = Vector3(0.24 + 0.03 * sin(t * 17.0), -0.38 + 0.04 * sin(t * 17.0), 0.36)
				along[1] = Vector3(-0.8, -0.5, -0.1)
				thumb[1] = Vector3(0, 1, 0)
				lean += Vector3(-0.10, -0.25, -0.10)
				tilt += Vector3(-0.1, 0, 0.08)
				look += Vector3(0.08, -0.2, 0.12)
				wide = 0.16
				brow_up = 0.4
				mouth = "Oh" if fposmod(t, 1.2) > 0.7 else "Smile"
				gaze = Vector2(-0.4, 0.5)
			"hitch": # pulls the trousers up
				var h: float = maxf(0.0, sin(t * 5.0))
				for i in 2:
					var x: float = -1.0 if i == 0 else 1.0
					hand[i] = Vector3(0.40 * x, -0.36 + 0.10 * h, -0.10)
					along[i] = Vector3(-0.8 * x, -0.5, 0)
					thumb[i] = Vector3(0, 0.3, 1)
				body.y += 0.04 * h - 0.02
				toe[0] = -0.4 * h
				toe[1] = -0.4 * h
				_sv[BELLY_] += Vector3(0, 0.25 * h, 0) * beats
				look.x -= 0.25
				gaze.y -= 0.4

	# jumping
	if _air > 0.0:
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			hand[i] = hand[i].lerp(Vector3(0.52 * x, 0.20 - v.y * 0.05, 0), _air)
			along[i] = along[i].lerp(Vector3(x, 0.5, 0), _air)
			feet[i] += Vector3(0.09 * x, 0.10, 0.10 * x) * _air
			toe[i] -= 0.5 * _air
			if _air > 0.5:
				kind[i] = "Open"
		wide = maxf(wide, _air)
		brow_up = maxf(brow_up, _air)
		mouth = "Oh" if _air > 0.5 else mouth

	# soaked
	if wet > 0.3 and _burn < 0.1:
		shiver = maxf(shiver, (wet - 0.3) * 0.7)
		shoulders = maxf(shoulders, wet * 0.05)
		if mood == "":
			mouth = "Sad"
			cross = -0.35

	# trousers on fire
	if _burn > 0.0:
		var flap: float = sin(_t * 23.0)
		var one: bool = fposmod(_t, 1.6) < 1.0
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			var there := Vector3(0.17 * x, -0.32 + 0.05 * flap * x, 0.40) # both hands on the bum
			var dir := Vector3(-0.5 * x, -0.7, -0.1)
			if not one and i == 1:
				there = Vector3(0.36 + 0.14 * flap, 0.52, -0.05)
				dir = Vector3(0.6 * flap, 1, 0)
			hand[i] = hand[i].lerp(there, _burn)
			along[i] = along[i].lerp(dir, _burn)
			thumb[i] = Vector3(0, 0, -1) if there.y > 0.0 else Vector3(0, 1, 0.1)
			if _burn > 0.5:
				kind[i] = "Open"
		tilt.x -= 0.38 * _burn
		lean.x += (0.22 + 0.06 * flap) * _burn
		look += Vector3(0.40, 0.25 * sin(_t * 9.0), 0.14 * flap) * _burn
		body += Vector3(0, 0.02, 0.05) * _burn
		hat_push = 0.05 * _burn * absf(sin(_t * 17.0))
		wide = lerpf(wide, 1.1, _burn)
		brow_up = lerpf(brow_up, 1.0, _burn)
		cross = lerpf(cross, -0.6, _burn)
		gaze = gaze.lerp(Vector2(0.25 * flap, 0.1), _burn)
		mouth = "Shout" if _burn > 0.5 or flap > 0.0 else "Oh"
		shiver = maxf(shiver, 0.5 * _burn)

	# the hose
	var up: float = pitch / 1.2
	var lo: float = maxf(0.0, -up)
	var hi: float = maxf(0.0, up)
	if _hold > 0.0:
		var h: float = _hold
		body += Vector3(-0.16 - 0.13 * lo - 0.07 * hi, 0.05 * hi - 0.10 * _kick, 0.05 + 0.10 * hi + 0.26 * lo + 0.20 * lo * crouch + 0.03 * _kick) * h
		tilt += Vector3(-0.10 + 0.22 * hi - 0.25 * lo + 0.38 * _kick, -0.25, 0) * h
		lean += Vector3(-0.04 + 0.34 * hi - 0.42 * lo + 0.34 * _kick, -0.55 - 0.15 * lo, 0.05) * h
		look += Vector3(-0.02 - 0.38 * _kick, 0.02, 0.10) * h
		squeeze += (0.07 * hi - 0.03 * _kick) * h
		var stand: float = h * (1.0 - _go)
		feet[0] += Vector3(-0.10, 0, -0.17 - 0.17 * _kick) * stand
		feet[1] += Vector3(-0.04, 0, 0.17 - 0.10 * _kick) * stand
		turn[1] = lerpf(turn[1], -0.7, stand)
		turn[0] = lerpf(turn[0], 0.1, stand)
		for i in 2:
			feet[i] += Vector3(-0.06 - 0.10 * lo, 0, 0.16 * lo + 0.12 * lo * crouch) * h
			toe[i] -= 0.55 * hi * stand
		toe[0] += 0.42 * _kick * stand
		toe[1] += 0.12 * _kick * stand
		shiver = maxf(shiver, _kick * 1.3)
		gaze = gaze.lerp(Vector2(-0.12, 0.1), h)
		wide = lerpf(wide, 0.5 + 0.25 * _kick, h)
		if mood == "" and _burn < 0.1:
			mouth = "Grin" if _kick > 0.35 else ("Smile" if act == "" else mouth)
			cross = lerpf(cross, 0.35 + 0.3 * _kick, h)
			brow_up = lerpf(brow_up, -0.1, h)

	if talk > 0.0 and _burn < 0.5:
		_said += dt
		if _said > 0.075: # another mouth with nearly every picture
			_said = 0.0
			if _rng.randf() < 0.75:
				_talk_i = (_talk_i + 1 + _rng.randi() % 3) % TALK.size()
		mouth = TALK[_talk_i]
		look += Vector3(sin(_t * 9.0) * 0.05, sin(_t * 3.1) * 0.08, sin(_t * 5.3) * 0.05)
		brow_up += maxf(0.0, sin(_t * 4.7)) * 0.6
		if act == "" and _hold <= 0.0 and _go < 0.1 and not _mug and _burn < 0.1:
			for i in 2:
				var x: float = -1.0 if i == 0 else 1.0
				hand[i] = hand[i].lerp(Vector3(0.40 * x, -0.12 + 0.09 * sin(_t * 6.0 + i * 1.8), -0.32), 0.85)
				along[i] = Vector3(0.35 * x, 0.35, -1)
				kind[i] = "Open"

	# on the back like a beetle
	var l: float = _lie
	var tip: float = 0.0
	var rise := Vector3.ZERO
	if l > 0.0:
		var kick: float = 1.0 if _down else 0.35
		if _down:
			tip = l * l
		else: # getting up: swing the legs, then roll onto the feet
			tip = 1.0 + 0.16 * sin(minf(1.0, (1.0 - l) * 2.6) * PI) if l > 0.62 else smoothstep(0.0, 0.62, l) - 0.10 * sin(l / 0.62 * PI)
		var on: float = smoothstep(0.35, 1.0, l)
		rise = Vector3(0, 0.33 * smoothstep(0.0, 1.0, minf(1.0, tip)) + 0.95 * sin(maxf(0.0, tip - 1.0) * PI * 0.5), -0.72 * minf(1.0, tip))
		body.z += 0.02 * on
		body.x = 0.0
		tilt = tilt.lerp(Vector3(0.30, 0, 0.10 * sin(_t * 5.0)), on)
		lean = lean.lerp(Vector3(-0.28, 0, 0.12 * sin(_t * 5.0 + 0.6)), on)
		look = look.lerp(Vector3(-0.45, 0.25 * sin(_t * 2.3), 0), on)
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			var k: float = sin(_t * 8.0 + PI * i) * kick
			feet[i] = feet[i].lerp(Vector3(0.21 * x, 0.40 + 0.09 * k, -0.42 + 0.05 * k), on)
			toe[i] = lerpf(toe[i], 0.9 + 0.4 * k, on)
			turn[i] = lerpf(turn[i], -0.4 * x, on)
			hand[i] = hand[i].lerp(Vector3(0.52 * x, 0.14 + 0.13 * sin(_t * 7.0 + i * 2.0), -0.34 + 0.12 * cos(_t * 7.0 + i)), minf(1.0, l * 2.5) if _down else on)
			along[i] = Vector3(0.4 * x, 0.4, -1)
			kind[i] = "Open"
		if not _down and l < 0.62: # squatting before the rise
			var q: float = sin(l / 0.62 * PI)
			body += Vector3(0, -0.24, 0) * q
			lean.x -= 0.5 * q
			for i in 2:
				hand[i] = hand[i].lerp(Vector3(0.36 if i else -0.36, -0.25, -0.38), q)
		if _down:
			mouth = "Shout" if l < 0.99 or fposmod(_t, 1.5) < 0.5 else "Oh"
			wide = 0.9
			brow_up = 0.8
			cross = -0.4
			gaze = Vector2(cos(_t * 6.0), sin(_t * 6.0)) * 0.55 # dizzy
		else:
			mouth = "Sad"
			cross = -0.3

	if shiver > 0.0:
		var s: float = shiver * 0.018
		body += Vector3(_rng.randf_range(-s, s), _rng.randf_range(-s, s) * 0.5, _rng.randf_range(-s, s))
		lean.z += _rng.randf_range(-s, s) * 2.0
		look += Vector3(_rng.randf_range(-s, s), 0, _rng.randf_range(-s, s)) * 3.0
		_sv[HAT_TILT] += Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * shiver * 1.2 * sqrt(beats)
		_sv[BELLY_] += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * shiver * 0.5 * sqrt(beats)

	# ---------- the body ----------
	var chest_was: Vector3 = _chest
	# walking itself is exact, only changes of the pose swing
	var slow: float = _go * 0.7 + _hold * 0.2 # do not lag behind the steps
	_hip = HIPS + _swing(BODY, body).lerp(body, minf(1.0, slow))
	var tl: Vector3 = _swing(TILT, tilt).lerp(tilt, minf(1.0, slow))
	var ln: Vector3 = _swing(TURN, lean).lerp(lean, minf(1.0, slow))
	var sq: float = clampf(squeeze, 0.7, 1.3)
	var fat := Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	_hip_b = Basis.from_euler(tl)
	_chest_b = Basis.from_euler(tl * 0.35 + ln)
	var mid_b: Basis = Basis.from_euler((tl * 1.35 + ln) * 0.5)
	var spine: Vector3 = _hip + _hip_b * Vector3(0, 0.18 * sq, 0)
	_chest = spine + mid_b * Vector3(0, 0.20 * sq, 0)
	_neck = _chest + _chest_b * Vector3(0, 0.14 * sq + shoulders * 0.3, 0)
	_bones.set_bone_pose(_b_hips, Transform3D(_hip_b.scaled_local(fat), _hip))
	_bones.set_bone_pose(_b_spine, Transform3D(mid_b.scaled_local(fat), spine))
	_bones.set_bone_pose(_b_chest, Transform3D(_chest_b.scaled_local(fat), _chest))
	_bones.set_bone_pose(_b_neck, Transform3D(_chest_b.scaled_local(fat), _neck))
	# the belly arrives late
	var jerk: Vector3 = (_chest - chest_was).limit_length(0.12) if dt > 0.0 else Vector3.ZERO
	_sv[BELLY_] -= jerk * 7.0 * minf(1.0, dt * 12.0) / maxf(minf(1.0, dt * 12.0), 0.2) + dv * 0.05
	var wob: Vector3 = _swing(BELLY_, Vector3.ZERO).limit_length(0.075)
	_bones.set_bone_pose(_b_belly, Transform3D(mid_b.scaled_local(fat * _fat * (1.0 + 0.012 * breath)), spine + mid_b * ((BELLY - SPINE) * fat) + wob))

	# ---------- legs ----------
	for i in 2:
		var x: float = -1.0 if i == 0 else 1.0
		var fb: Basis = Basis.from_euler(Vector3(toe[i], turn[i], 0))
		var f: Vector3 = feet[i]
		if l < 0.3: # the sole does not go through the floor
			f.y += ANKLE + maxf(maxf((fb * Vector3(0, -ANKLE, -0.24)).y * -1.0, (fb * Vector3(0, -ANKLE, 0.13)).y * -1.0) - ANKLE, 0.0)
		else:
			f.y += ANKLE
		var top: Vector3 = _hip + _hip_b * Vector3(LEG.x * x, LEG.y, 0)
		_limb(_leg0[i], 3, top, f, Vector3(0.35 * x + fb.z.x * -0.6, 0.1, -1.0) if l < 0.3 else Vector3(x, 0.6, -0.6), SHIN, Vector3.DOWN)
		var st: float = 1.0 + _squash * 0.4
		_boot[i].transform = Transform3D(fb.scaled_local(Vector3(x / sqrt(st), st, 1.0 / sqrt(st))), f)

	# ---------- arms ----------
	var b := Basis(Vector3.RIGHT, pitch)
	var tip_: Vector3 = Vector3.UP * (Hoses.EYE - crouch * 0.6) + b * Vector3(0.24, -0.26, -0.85)
	for i in 2:
		var x: float = -1.0 if i == 0 else 1.0
		var from: Vector3 = _chest + _chest_b * Vector3(SHOULDER.x * x * fat.x, SHOULDER.y * sq + shoulders, 0)
		if _mug and i == 0 and _burn < 0.2 and l <= 0.0:
			hand[0] = Vector3(-0.30, -0.12 + 0.02 * breath, -0.36)
			along[0] = Vector3(0.75, 0.0, -0.5)
			thumb[0] = Vector3(0, 1, 0)
			kind[0] = "Grip"
		var at: Vector3 = _swing(HAND_L + i, hand[i]).lerp(hand[i], _go * 0.7)
		var to: Vector3 = _chest + _chest_b * at
		var fingers: Vector3 = (_chest_b * along[i]).normalized()
		var th: Vector3 = _chest_b * thumb[i]
		var elbow := Vector3(0.75 * x, -0.7, 0.45)
		if _burn > 0.5 or _doing == "scratch":
			elbow = Vector3(x, 0.1, 0.3)
		elif at.y > 0.25:
			elbow = Vector3(x, -0.3, 0.1)
		elbow = _chest_b * elbow
		if _hold > 0.0:
			var g: Vector3 = tip_ + b.z * (FRONT if i == 0 else REAR)
			var way: Vector3 = g - from + Vector3(-0.06 * x, 0.10, -0.10)
			way = (way - b.z * way.dot(b.z)).normalized()
			var e: float = _hold * _hold * (3.0 - 2.0 * _hold)
			to = to.lerp(g - way * REACH, e)
			fingers = fingers.slerp(way, e) if e < 1.0 else way
			th = th.lerp(-b.z, e)
			elbow = elbow.lerp(Vector3(0.8 * x, -1.0, 0.2), e)
			if _hold > 0.6:
				kind[i] = "Grip"
		var end: Vector3 = _limb(_arm0[i], 4, from, to, elbow, ARM, Vector3(x, 0, 0))
		if _hold < 1.0: # the wrist does not break
			var ang: float = end.angle_to(fingers)
			if ang > 1.35:
				fingers = end.slerp(fingers, 1.35 / ang)
		var z: Vector3 = -(th - fingers * th.dot(fingers)).normalized()
		_hand[i].transform = Transform3D(Basis(fingers * x, z.cross(fingers), z).orthonormalized() if x > 0.0 else Basis(fingers, fingers.cross(z), z), to)
		if _shown[i] != kind[i]:
			if _shown[i] != "":
				_hands[i][_shown[i]].visible = false
			_shown[i] = kind[i]
			_hands[i][kind[i]].visible = true

	_do_head(look, squeeze, chest_was, dv, mouth, wide, cross, brow_up, gaze, hat_push, minf(1.0, slow))

	# ---------- the whole one ----------
	_rig.transform = Transform3D(Basis(Vector3.RIGHT, tip * PI * 0.5) * Basis(Vector3.UP, 0.12 * sin(_t * 3.0) * smoothstep(0.8, 1.0, l)), rise)
	_touch()


func _do_head(look: Vector3, squeeze: float, chest_was: Vector3, dv: Vector3, mouth: String, wide: float, cross: float, brow_up: float, gaze: Vector2, hat_push: float, slow: float) -> void:
	var hb: Basis = Basis.from_euler(_swing(HEAD, look).lerp(look, slow))
	hb = Basis.from_euler(_chest_b.get_euler() * Vector3(0.35, 0.25, 0.4)) * hb
	var hs: float = 1.0 + (squeeze - 1.0) * 0.7
	_head.transform = Transform3D(hb.scaled_local(_head_size * Vector3(1.0 / sqrt(hs), hs, 1.0 / sqrt(hs))), _neck + _chest_b.y * (0.07 + {Shout = 0.07, Grin = 0.015}.get(mouth, 0.0)))
	# the helmet hops and settles late
	var jump: float = _chest.y - chest_was.y
	_sv[HAT] += Vector3(0, clampf(-jump * 9.0, -0.5, 1.1) - dv.y * 0.06, 0)
	_sv[HAT_TILT] += Vector3(clampf(dv.z * 0.5, -2, 2), 0, clampf(-dv.x * 0.5 - (_chest.x - chest_was.x) * 14.0, -2, 2))
	var hop: Vector3 = _swing(HAT, Vector3(0, 0.035 * maxf(0.0, brow_up - 0.55) + hat_push, 0))
	var ht: Vector3 = _swing(HAT_TILT, Vector3.ZERO).limit_length(0.35)
	if hop.y < 0.0: # it cannot go into the head
		_sp[HAT].y = 0.0
		_sv[HAT].y = absf(_sv[HAT].y) * 0.35
	_hat.transform = Transform3D(Basis.from_euler(ht), HATCH + Vector3(0, clampf(hop.y, 0.0, 0.16), 0))
	# nose and moustache wobble
	_sv[NOSE_] += Vector3(-jump * 5.0, -jump * 12.0, 0) * 0.5
	var nw: Vector3 = _swing(NOSE_, Vector3.ZERO).limit_length(0.03)
	_nose.transform = Transform3D(Basis.from_scale(Vector3(1.0 - nw.y * 4.0, 1.0 + nw.y * 6.0, 1.0 - nw.z * 5.0) * _nose_size), NOSE_AT + nw * 0.6)
	if _stache.size() > 0:
		_sv[MOUST] += Vector3(0, 0, -jump * 40.0) + Vector3(0, 0, _rng.randf_range(-3, 3) if _said == 0.0 and talk > 0.0 else 0.0)
		var droop: float = {"Shout": -0.16, "Oh": 0.05, "Grin": 0.12, "Sad": -0.22}.get(mouth, 0.0)
		var ms: float = _swing(MOUST, Vector3(0, 0, droop)).z
		for i in 2:
			var x: float = -1.0 if i == 0 else 1.0
			_stache[i].transform = Transform3D(Basis(Vector3.BACK, clampf(ms, -0.6, 0.6) * x).scaled_local(Vector3(x, 1, 1)), STACHE_AT + Vector3(0, 0.02 if mouth == "Oh" else 0.0, -0.012 if mouth == "Oh" else 0.0))
	# eyes
	if _blink < 0.13:
		wide = 0.0
	var wink: bool = _doing == "thumb" and fposmod(_act_t, 1.3) > 0.45 and fposmod(_act_t, 1.3) < 0.95
	for i in 2:
		var x: float = -1.0 if i == 0 else 1.0
		var c: Vector3 = EYE_AT * Vector3(x, 1, 1)
		var es: float = (_eye_size.x if i == 0 else _eye_size.y) * (1.0 + 0.10 * maxf(0.0, wide - 0.6))
		var dizzy: float = x if _lie > 0.5 and _down else 1.0
		_eye[i].transform = Transform3D(Basis.from_euler(Vector3(gaze.y * 0.55, -gaze.x * 0.6 * dizzy + 0.05 * x, 0)).scaled_local(Vector3.ONE * es), c)
		var w: float = wide if not (wink and i == 1) else 0.0
		_lid[i].transform = Transform3D(Basis(Vector3.BACK, (cross * 0.55 - 0.13) * x) * Basis(Vector3.RIGHT, -1.25 + 2.4 * pow(w, 0.55)).scaled_local(Vector3.ONE * es * 1.04), c)
		var by: float = 0.045 * brow_up - 0.03 * maxf(0.0, 0.25 - w) + (0.02 * sin(_t * 0.7) * x if _doing == "" else 0.0)
		_brow[i].transform = Transform3D(Basis.from_euler(Vector3(-0.25, -0.35 * x, (cross * 0.75 - 0.05) * x)).scaled_local(Vector3(x, 1, 1)), BROW_AT * Vector3(x, 1, 1) + Vector3(0, by - 0.02 * absf(cross), 0))
	if mouth != _mouth_now:
		if _mouth_now != "":
			_mouth[_mouth_now].visible = false
		_mouth_now = mouth
		_mouth[mouth].visible = true


## Lays a sausage from a to c, bent towards pole. n: number of its bones less one, half: length of one half, rest: how it lies in the model.
## Gives the direction of its end. Too short arms are rolled longer and thinner
func _limb(first: int, n: int, a: Vector3, c: Vector3, pole: Vector3, half: float, rest: Vector3) -> Vector3:
	var d: Vector3 = c - a
	var far: float = maxf(d.length(), 0.02)
	d /= far
	var s: float = maxf(half, far * 0.503)
	var p: Vector3 = (pole - d * pole.dot(d)).normalized()
	var e: Vector3 = a + d * far * 0.5 + p * sqrt(maxf(0.0, s * s - far * far * 0.25))
	var t0: Vector3 = (e - a).normalized()
	var t1: Vector3 = (c - e).normalized()
	var thin: float = lerpf(1.0, 1.0 / sqrt(s / half), 0.8)
	var size: Vector3 = Vector3(1, thin, thin) if n == 4 else Vector3(thin, 1, thin)
	var q0 := Quaternion(rest, t0) if rest.dot(t0) > -0.999 else Quaternion(Vector3.BACK, PI)
	var qm: Quaternion = Quaternion(t0, d) * q0
	var q1: Quaternion = Quaternion(d, t1) * qm
	var b0: Basis = Basis(q0).scaled_local(size)
	var b1: Basis = Basis(q1).scaled_local(size)
	if n == 4:
		_bones.set_bone_pose(first, Transform3D(b0, a))
		_bones.set_bone_pose(first + 1, Transform3D(b0, a.lerp(e, 0.54) + p * 0.008))
		_bones.set_bone_pose(first + 2, Transform3D(Basis(qm).scaled_local(size * Vector3(1, 1.05, 1.05)), e.lerp(a + d * far * 0.5, 0.18)))
		_bones.set_bone_pose(first + 3, Transform3D(b1, c.lerp(e, 0.54) + p * 0.008))
		_bones.set_bone_pose(first + 4, Transform3D(b1, c))
	else:
		_bones.set_bone_pose(first, Transform3D(b0, a))
		_bones.set_bone_pose(first + 1, Transform3D(Basis(q0.slerp(qm, 0.4)).scaled_local(size), a.lerp(e, 0.66)))
		_bones.set_bone_pose(first + 2, Transform3D(Basis(q1.slerp(qm, 0.4)).scaled_local(size), c.lerp(e, 0.66)))
		_bones.set_bone_pose(first + 3, Transform3D(b1, c))
	return t1


## Blinking, looking around, being bored
func _think(dt: float, busy: bool) -> void:
	_blink -= dt
	if _blink < 0.0:
		_blink = _rng.randf_range(1.2, 4.5) if _rng.randf() > 0.2 else 0.3
	_gaze_t -= dt
	if _gaze_t < 0.0:
		_gaze_t = _rng.randf_range(0.5, 2.6)
		_gaze = Vector2.ZERO if _rng.randf() < 0.45 else Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.3, 0.4))
	if busy or act != "" or talk > 0.0:
		_own = ""
		_bored = _rng.randf_range(3.0, 8.0)
		return
	if _own != "":
		_own_t -= dt
		if _own_t < 0.0:
			_own = ""
			_bored = _rng.randf_range(4.0, 10.0)
	else:
		_bored -= dt
		if _bored < 0.0:
			_own = ["scratch", "hitch", "look"][_rng.randi() % 3]
			_own_t = _rng.randf_range(1.4, 2.6)


## Somebody has touched the clay again: the thumb prints are a little different, not in every picture
func _touch() -> void:
	_boil_n -= 1
	if _boil_n <= 0 and Tune.frames >= 1.0:
		_boil_n = 2 + _rng.randi() % 3
		var r: float = 0.05 * Tune.boil
		for m in _mats:
			m.set_shader_parameter("boil", Vector3(_rng.randf_range(-r, r), _rng.randf_range(-r, r), _rng.randf_range(-r, r)))
	if absf(wet - _wet_was) > 0.03 or (wet == 0.0 and _wet_was > 0.0):
		_wet_was = wet
		for m in _mats:
			m.set_shader_parameter("wet", wet)
