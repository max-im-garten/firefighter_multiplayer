class_name Player
extends CharacterBody3D
## The player of this computer: moving, looking, hands, what E does, being pushed by water, trousers on fire.

signal acts_changed

const WALK: float = 4.4
const RUN: float = 6.8
const SNEAK: float = 1.9
const JUMP: float = 5.4
const REACH: float = 2.6
const HOLD: float = 0.55 ## seconds to press for "take apart"

## One thing that E can do
class Act:
	var text: String
	var pos: Vector3
	var run: Callable
	var hold: bool
	func _init(t: String, p: Vector3, r: Callable, h: bool = false) -> void:
		text = t
		pos = p
		run = r
		hold = h

var world: World
var yaw: float = 0.0
var pitch: float = 0.0
var crouch: float = 0.0
var hot: float = 0.0 ## 1: trousers on fire
var burning: float = 0.0 ## seconds since then
var wet: float = 0.0
var down: float = 0.0 ## seconds left lying on the back
var fade: float = 0.0
var push: Vector3 = Vector3.ZERO
var foot: int = -1
var brace: int = 0
var frozen: bool = true ## menu open
var act: Act ## what E does now
var held: Act ## what holding E does now
var press: float = 0.0 ## 0..1 how long E is held
var bot: Callable ## tests play through this: func(player, dt)
var move_in: Vector2 = Vector2.ZERO ## for bots
var low: bool = false ## for bots: crouch
var cam: Camera3D
var view: int = 0 ## 0 own eyes, 1 from behind, 2 from the front (to look at yourself)
var _hands: Hands
var _far: float = 0.0
var _look := Vector2.ZERO
var _send: float = 0.0
var _step: float = 0.0
var _walked: float = 0.0
var _shake: float = 0.0
var _kick: float = 0.0
var _foot_time: float = 0.0
var _used: bool = false
var _spin: float = 0.0
var _hot_said: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.25
	set_meta("peer", 1)
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.3
	s.height = 1.65
	c.shape = s
	c.position.y = 0.825
	add_child(c)
	cam = Camera3D.new()
	cam.fov = 78.0
	cam.near = 0.04
	cam.far = 400.0
	cam.top_level = true
	add_child(cam)
	_hands = Hands.new()
	cam.add_child(_hands)
	Net.started.connect(spawn)


func spawn() -> void:
	set_meta("peer", Net.id())
	var t: Transform3D = world.level.spawn(Net.crew.keys().find(Net.id()) if Net.crew.has(Net.id()) else Net.id() % 6)
	global_position = t.origin
	yaw = t.basis.get_euler().y
	pitch = 0.0
	velocity = Vector3.ZERO
	push = Vector3.ZERO
	hot = 0.0
	burning = 0.0
	down = 0.0
	brace = 0


func flags() -> int:
	return (People.CROUCH if crouch > 0.5 else 0) | (People.LYING if down > 0.0 else 0) | (People.BURNING if hot >= 1.0 else 0)


func muzzle() -> Transform3D:
	return People.aim(global_position, yaw, pitch, crouch)


func _unhandled_input(e: InputEvent) -> void:
	if frozen or bot:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative * -0.0022 * Settings.mouse)


func look(d: Vector2) -> void:
	if down > 0.0:
		return
	_look += d
	yaw = wrapf(yaw + d.x, -PI, PI)
	pitch = clampf(pitch + d.y, -1.45, 1.45)


# ---------- moving ----------

func _physics_process(dt: float) -> void:
	if not Net.playing:
		return
	var i: int = world.hoses.held_by(Net.id())
	var f: Dictionary = world.hoses.flow_of(world.hoses.list[i]) if i >= 0 else {}
	var dir: Vector2 = Vector2.ZERO
	if bot:
		bot.call(self, dt)
		dir = move_in
	elif not frozen:
		dir = Input.get_vector("left", "right", "fwd", "back")
		var stick := Vector2(Input.get_axis("look_right", "look_left"), Input.get_axis("look_down", "look_up"))
		look(stick * stick.length() * 3.2 * dt * Settings.mouse)
	var sneak: bool = low if bot else not frozen and Input.is_action_pressed("crouch")
	crouch = move_toward(crouch, 1.0 if sneak else 0.0, dt * 7.0)
	var speed: float = lerpf(RUN if not frozen and Input.is_action_pressed("sprint") and not f else WALK, SNEAK, crouch)
	if f:
		speed *= f.walk
	if i >= 0:
		speed *= world.hoses.drag(i)
	if hot >= 1.0:
		speed *= 1.35
	if down > 0.0:
		down -= dt
		dir = Vector2.ZERO
	var wish: Vector3 = Basis(Vector3.UP, yaw) * Vector3(dir.x, 0, dir.y) * speed
	if f and f.kick > 0.0 and down <= 0.0: # the water pushes back
		var k: float = f.kick * Tune.kick * lerpf(1.0, 0.15, crouch) * (0.1 if world.people.helpers(Net.id()) > 0 else 1.0)
		var back: Vector3 = muzzle().basis.z
		if is_on_floor():
			wish += Vector3(back.x, 0, back.z) * k * 0.11
		else:
			velocity += back * k * dt * 1.2
		_kick = move_toward(_kick, f.kick, dt * 6.0)
	else:
		_kick = move_toward(_kick, 0.0, dt * 6.0)
	push = push.move_toward(Vector3.ZERO, dt * 3.0) * maxf(0.0, 1.0 - 4.0 * dt)
	wish += Vector3(push.x, 0, push.z)
	if i >= 0: # all of the hose is out
		var pull: Vector3 = world.hoses.list[i].rope.pull
		wish += Vector3(pull.x, 0, pull.z) * 14.0
	for id: int in world.people.mates: # people do not stand inside each other
		var d: Vector3 = global_position - world.people.mates[id].pos
		if absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < 0.6 and id != brace:
			wish += Vector3(d.x + 0.01, 0, d.z).normalized() * 2.5
	var grip: float = 45.0 if is_on_floor() else 11.0
	velocity.x = move_toward(velocity.x, wish.x, grip * dt)
	velocity.z = move_toward(velocity.z, wish.z, grip * dt)
	var air: bool = not is_on_floor()
	if air:
		velocity.y -= 14.0 * dt
	elif not frozen and not bot and Input.is_action_just_pressed("jump") and down <= 0.0:
		velocity.y = JUMP
		brace = 0
		Snd.play("jump")
	var fall: float = velocity.y
	_hold_on(dt)
	move_and_slide()
	if air and is_on_floor() and fall < -3.0:
		Snd.play("land")
		_shake = minf(1.0, -fall * 0.08)
	if global_position.y < -8.0:
		spawn()
	_step += Vector2(velocity.x, velocity.z).length() * dt if is_on_floor() else 0.0
	_walked = _walked + Vector2(velocity.x, velocity.z).length() * dt if is_on_floor() else _walked
	if _step > 1.7:
		_step = 0.0
		Snd.at("step", global_position, -4.0)
	_feet(dt)
	_heat(dt)
	_send -= dt
	if _send <= 0.0:
		_send = 1.0 / 30.0
		if multiplayer.get_peers().size() > 0:
			var v: Vector3 = Basis(Vector3.UP, -yaw) * velocity
			Net.push_me.rpc(PackedFloat32Array([global_position.x, global_position.y, global_position.z, yaw, pitch, Vector2(v.x, v.z).length(), flags(), foot, brace >> 16, brace & 0xffff])) # ids are too long for one of these numbers


## Holding on to somebody with a hose: you stay right behind them
func _hold_on(dt: float) -> void:
	if brace == 0:
		return
	var has: bool = Net.crew.has(brace) and (world.hoses.held_by(brace) >= 0 or world.people.brace_of(brace) != 0)
	if not has or down > 0.0 or hot >= 1.0:
		brace = 0
		return
	var at: Vector3 = world.people.foot(brace) + Basis(Vector3.UP, world.people.yaw_of(brace)) * Vector3(0.0, 0, 0.75)
	if at.distance_to(global_position) > 3.0:
		brace = 0
		return
	var d: Vector3 = (at - global_position) / maxf(dt, 0.001) * minf(1.0, dt * 12.0)
	velocity.x = d.x
	velocity.z = d.z


## Do I stand on a hose? Just walking over it does not count
func _feet(dt: float) -> void:
	var on: int = -1
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() < 1.2:
		for k in world.hoses.list.size():
			var h: Hoses.Hose = world.hoses.list[k]
			if h.by != Net.id() and h.on and h.rope.under(global_position):
				on = k
	_foot_time = _foot_time + dt if on >= 0 else 0.0
	foot = on if _foot_time > 0.25 else -1


func _heat(dt: float) -> void:
	wet = maxf(0.0, wet - dt * 0.08)
	if world.level.in_pool(global_position):
		wet = 1.0
		if hot >= 1.0:
			_saved()
	if hot >= 1.0:
		burning += dt
		if randf() < dt * 3.0:
			Net.ask("heat", [global_position + Vector3.UP * 0.6])
		world.people.burn_fx(global_position, yaw, dt)
		if crouch > 0.5 and Vector2(velocity.x, velocity.z).length() > 0.8: # stop, drop and roll
			_spin += dt
			if _spin > 1.6:
				_saved()
		if burning > 11.0:
			_faint("Got you! Next time somebody is on fire: point the hose at THEM.")
		return
	var h: float = world.sim.heat_at(global_position + Vector3.UP * 0.7)
	hot = clampf(hot + dt * (h * Tune.hot * 0.42 * (1.0 - 0.8 * wet) - 0.35), 0.0, 1.0)
	if h > 0.6 and hot > 0.35 and Time.get_ticks_msec() / 1000.0 - _hot_said > 6.0:
		_hot_said = Time.get_ticks_msec() / 1000.0
		Snd.play("hurt")
		world.toast.emit("Ouch, hot! Too close!")
	if hot >= 1.0:
		burning = 0.0
		_spin = 0.0
		Snd.play("bum_fire")
		world.toast.emit(Keys.fill("YOUR TROUSERS ARE ON FIRE! Get wet: a friend with a hose, or the paddling pool. Or hold {crouch} and roll."))


func _saved() -> void:
	hot = 0.0
	_spin = 0.0
	Snd.play("relief")
	world.fx.burst("steam", global_position + Vector3.UP * 0.8, 14, 1.4, Color.WHITE, 1.4)
	world.toast.emit("Aaah. Much better.")


func _faint(why: String) -> void:
	hot = 0.0
	var i: int = world.hoses.held_by(Net.id())
	if i >= 0:
		drop_hose(i)
	fade = 2.0
	Net.ask("faint", [why])
	spawn()


## Water hits me
func splashed(v: Vector3, power: float, flow: int) -> void:
	wet = minf(1.0, wet + 0.05)
	if hot >= 1.0:
		_spin += 0.12
		if _spin > 1.6:
			_saved()
	if flow > 0:
		push += v.normalized() * Tune.shove * power * (1.0 if flow == 2 else 0.35)
		push.y = 0.0
	if push.length() > 5.5 and down <= 0.0 and crouch < 0.5: # off your feet!
		down = 1.6
		velocity.y = 3.0
		Snd.play("tumble")
		var i: int = world.hoses.held_by(Net.id())
		if i >= 0:
			drop_hose(i)


func drop_hose(i: int) -> void:
	var at: Vector3 = global_position + Basis(Vector3.UP, yaw) * Vector3(0.1, 0, -0.9)
	Net.ask("hose", ["lay", i, world.slide(global_position, at - global_position), yaw, 0.12])


# ---------- what the buttons do ----------

func _process(dt: float) -> void:
	_camera(dt)
	fade = maxf(0.0, fade - dt)
	if not Net.playing or frozen:
		act = null
		held = null
		return
	var mine: int = world.hoses.held_by(Net.id())
	_find_acts(mine)
	if bot or down > 0.0:
		return
	if Input.is_action_just_pressed("use"):
		_used = false
		press = 0.0
	if Input.is_action_pressed("use") and not _used and held:
		press += dt / HOLD
		if press >= 1.0:
			_used = true
			press = 0.0
			held.run.call()
	if Input.is_action_just_released("use"):
		if not _used and act:
			act.run.call()
		_used = true
		press = 0.0
	if Input.is_action_just_pressed("shout"):
		Net.ask("shout")
	if Input.is_action_just_pressed("view"):
		view = (view + 1) % 3
	if mine >= 0:
		var h: Hoses.Hose = world.hoses.list[mine]
		if Input.is_action_just_pressed("tool"):
			water(mine, not h.on)
		var turn: int = int(Input.is_action_just_pressed("wheel_up")) - int(Input.is_action_just_pressed("wheel_down"))
		if turn != 0:
			Net.ask("hose", ["flow", mine, h.flow + turn])
		elif Input.is_action_just_pressed("adjust"):
			Net.ask("hose", ["flow", mine, (h.flow + 1) % Tune.FLOW.size()])
		if Input.is_action_just_pressed("drop"):
			drop_hose(mine)
	elif Input.is_action_just_pressed("tool") and act and brace == 0:
		act.run.call()


func water(i: int, on: bool) -> void:
	if world.hoses.list[i].port < 0:
		Snd.play("bad")
		world.toast.emit("No water yet. Connect the hose to the back of the truck.")
		return
	Net.ask("hose", ["water", i, on])


func _find_acts(mine: int) -> void:
	var all: Array[Act] = []
	var hoses: Hoses = world.hoses
	var me: Vector3 = global_position
	if brace != 0:
		act = Act.new("Let go of %s" % Net.name_of(brace), me, func() -> void: brace = 0)
		held = null
		return
	for k in hoses.list.size():
		var h: Hoses.Hose = hoses.list[k]
		if mine < 0 and h.where != Hoses.HAND:
			var at: Vector3 = hoses.nozzle(h).origin
			var wild: bool = h.where == Hoses.GROUND and h.on and h.flow == 2
			all.append(Act.new("Catch the hose!" if wild else "Take the hose", at + Vector3.UP * 0.1, func() -> void: Net.ask("hose", ["take", k])))
	for k in Tune.HOSES:
		var at: Vector3 = world.level.port(k).origin
		var user: int = -1
		for j in hoses.list.size():
			if hoses.list[j].port == k:
				user = j
		if user >= 0:
			all.append(Act.new("Take the hose off", at, func() -> void: Net.ask("hose", ["unhook", user]), true))
		elif mine >= 0 and hoses.list[mine].port < 0:
			all.append(Act.new("Connect the hose", at, func() -> void: Net.ask("hose", ["connect", mine, k])))
	if mine >= 0 and hoses.list[mine].port < 0:
		all.append(Act.new("Put the hose back", world.level.sheet_place(mine).origin, func() -> void: Net.ask("hose", ["return", mine])))
	if mine < 0:
		for id: int in world.people.mates:
			if hoses.held_by(id) >= 0 or world.people.brace_of(id) != 0:
				all.append(Act.new("Hold on to %s" % Net.name_of(id), world.people.foot(id) + Vector3.UP * 1.1, func() -> void: brace = id))
	all.append_array(world.level.acts(self))
	act = _best(all, false)
	held = _best(all, true)
	if not held and mine >= 0:
		held = Act.new("Lay the hose down", me, func() -> void: drop_hose(mine), true)


## The one closest to the middle of the view
func _best(all: Array[Act], hold: bool) -> Act:
	var best: Act = null
	var low: float = 1e9
	var eye: Vector3 = global_position + Vector3.UP * 1.4
	var ahead: Vector3 = -Basis.from_euler(Vector3(pitch, yaw, 0)).z
	for a: Act in all:
		if a.hold != hold:
			continue
		var d: Vector3 = a.pos - eye
		var flat: float = Vector2(d.x, d.z).length()
		if flat > REACH or absf(d.y) > 2.6:
			continue
		var off: float = 1.0 - ahead.dot(d.normalized())
		if off > 0.75 and flat > 0.7:
			continue
		var score: float = off * 2.0 + flat * 0.35
		if score < low:
			low = score
			best = a
	return best


# ---------- camera and hands ----------

func _camera(dt: float) -> void:
	if not Net.playing:
		_hands.visible = false
		return
	_shake = move_toward(_shake, 0.0, dt * 4.0)
	var walk: float = Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	var t: float = Time.get_ticks_msec() / 1000.0
	var bob: float = sin(_step / 1.7 * TAU) * 0.025 * minf(1.0, walk / 4.0)
	var eye: float = Hoses.EYE - crouch * 0.6 + bob - _shake * 0.15
	var lie: float = smoothstep(0.0, 0.35, down) if down > 0.0 else 0.0
	var tremble := Vector3(randfn(0, 1), randfn(0, 1), 0) * _kick * 0.004
	var roll: float = lie * 0.6
	if hot >= 1.0:
		roll += sin(t * 17.0) * 0.05
	var b: Basis = Basis.from_euler(Vector3(lerpf(pitch, 1.1, lie), yaw, roll) + tremble)
	var at: Vector3 = get_global_transform_interpolated().origin
	var from: Vector3 = at + Vector3.UP * lerpf(eye, 0.35, lie)
	_far = move_toward(_far, 1.0 if view != 0 else 0.0, dt * 4.0)
	if view == 0:
		cam.global_transform = Transform3D(b, from)
	else: # from outside, but never through a wall
		var a: float = yaw + (PI if view == 2 else 0.0)
		var o: Basis = Basis.from_euler(Vector3(clampf(pitch * (0.7 if view == 1 else -0.3), -0.9, 0.5) - 0.12, a, 0))
		var mid: Vector3 = at + Vector3.UP * lerpf(1.45 - crouch * 0.4, 0.7, lie) + o.x * (0.55 if view == 1 else 0.0)
		var way: Vector3 = o.z * (3.0 if view == 1 else 2.6) * smoothstep(0.0, 1.0, _far)
		var q := PhysicsRayQueryParameters3D.create(mid, mid + way * 1.1, 3)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			way = way.limit_length(maxf(0.3, mid.distance_to(hit.position) - 0.2))
		cam.global_transform = Transform3D(o, mid + way)
		if world.people.me: # squeezed against a wall: do not look at your own helmet from inside
			world.people.me.visible = way.length() > 0.8
	var mine: int = world.hoses.held_by(Net.id())
	var h: Hoses.Hose = world.hoses.list[mine] if mine >= 0 else null
	_hands.kick = maxf(_kick, h.jerk if h else 0.0)
	_hands.fast = walk
	_hands.walk = _walked
	_hands.scared = 1.0 if hot >= 1.0 else hot * 0.4
	_hands.turn = _hands.turn.lerp(_look / maxf(dt, 0.001), minf(1.0, dt * 12.0))
	_look = Vector2.ZERO
	_hands.show_what(0 if not h or down > 0.0 or view != 0 else 1 if h.port >= 0 else 2, h != null and h.on, h.flow if h else 1, dt)
