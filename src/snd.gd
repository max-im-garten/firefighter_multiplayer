extends Node
## All sounds of the game, synthesised in code (autoload `Snd`). There are no audio files.
## Sounds are made when first needed; the rest are prepared bit by bit in the background.

const RATE: int = 22050
const POOL_2D: int = 12
const POOL_3D: int = 16
const MAX_DISTANCE: float = 45.0
const UNIT_SIZE: float = 6.0
const REPEAT_MS: int = 40
const PITCH_JITTER: float = 0.04
## Loudness every sound is brought to (RMS of its loud parts) and the highest allowed peak.
const TARGET_RMS: float = 0.22
const PEAK: float = 0.8
## Background work per frame, in microseconds.
const BUDGET_USEC: int = 3000
const SAY_MAX: int = 14
const BLIP_GAP: float = 0.085

enum { SINE, SQUARE, SAW, TRI }
enum { LOWPASS, HIGHPASS, BANDPASS }

## Every one-shot sound.
const ONE_SHOTS: PackedStringArray = [
	"click", "pick", "connect", "disconnect", "valve_on", "valve_off", "adjust", "step",
	"jump", "land", "splash", "steam", "ignite", "flare", "ember_out", "burnt", "hurt",
	"bum_fire", "relief", "tumble", "whip", "blocked", "burst", "ok", "bad", "fanfare",
	"bell", "duck", "shout", "join", "leave", "tick",
]
## Every looping sound.
const LOOPS: PackedStringArray = ["water", "fire", "bum"]
const VOWELS: int = 5
## First two formants of a, e, i, o, u.
const FORMANTS: Array[Vector2] = [
	Vector2(800, 1250), Vector2(500, 1900), Vector2(320, 2400), Vector2(520, 900), Vector2(350, 750),
]
## Small sounds are played quieter than the rest (dB).
const TRIM: Dictionary = {
	"click": -8.0, "tick": -10.0, "adjust": -8.0, "step": -10.0, "jump": -7.0, "land": -4.0,
	"steam": -6.0, "ember_out": -9.0, "join": -4.0, "leave": -4.0, "vox": -5.0,
}

## Overall volume, 0..1 (sets the Master bus).
var master: float = 1.0:
	set(value):
		master = clampf(value, 0.0, 1.0)
		var bus: int = AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(bus, master <= 0.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master, 0.0001)))

var _cache: Dictionary = {}
var _todo: PackedStringArray = []
var _pool: Array[AudioStreamPlayer] = []
var _pool3: Array[AudioStreamPlayer3D] = []
var _next: int = 0
var _next3: int = 0
var _last: Dictionary = {}
var _blips: Array[Dictionary] = []
var _clock: float = 0.0
var _noise_buf: PackedFloat32Array = []
var _noise_at: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in POOL_2D:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i: int in POOL_3D:
		var q: AudioStreamPlayer3D = _new_3d()
		q.top_level = true
		add_child(q)
		_pool3.append(q)
	# Loops and often used sounds first.
	_todo = LOOPS.duplicate()
	_todo.append_array(ONE_SHOTS)
	for v: int in VOWELS:
		_todo.append("vox_a%d" % v)
		_todo.append("vox_d%d" % v)


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _pool:
		p.stop()
		p.stream = null
	for q: AudioStreamPlayer3D in _pool3:
		q.stop()
		q.stream = null


func _process(delta: float) -> void:
	_clock += delta
	while not _blips.is_empty() and float(_blips[0]["t"]) <= _clock:
		var b: Dictionary = _blips.pop_front()
		_start_3d(b["id"], b["pos"], float(TRIM["vox"]), b["pitch"])
	var start: int = Time.get_ticks_usec()
	while not _todo.is_empty() and Time.get_ticks_usec() - start < BUDGET_USEC:
		var id: String = _todo[0]
		_todo.remove_at(0)
		get_stream(id)


## Play a sound without a position (menus, your own body).
func play(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if _pool.is_empty() or not _may_play(id):
		return
	var s: AudioStreamWAV = get_stream(id)
	if s == null:
		return
	var slot: int = _next
	for i: int in _pool.size():
		var k: int = (_next + i) % _pool.size()
		if not _pool[k].playing:
			slot = k
			break
	_next = (slot + 1) % _pool.size()
	var p: AudioStreamPlayer = _pool[slot]
	p.stream = s
	p.volume_db = volume_db + float(TRIM.get(id, 0.0))
	p.pitch_scale = _jitter(pitch)
	if p.is_inside_tree():
		p.play()


## Play a sound at a place in the world.
func at(id: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if _may_play("3d:" + id):
		_start_3d(id, pos, volume_db + float(TRIM.get(id, 0.0)), _jitter(pitch))


## A new looping player on `parent`. It starts silent; the caller sets volume and pitch.
func loop(id: String, parent: Node3D) -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = _new_3d()
	p.name = "Loop_" + id
	p.stream = get_stream(id)
	p.volume_db = -80.0
	# Autoplay also works if the parent is not in the tree yet.
	p.autoplay = true
	parent.add_child(p)
	return p


## Gibberish talking: one short vowel blip for about every two letters.
func say(who: String, letters: int, pos: Vector3) -> void:
	var count: int = clampi(ceili(letters / 2.0), 0, SAY_MAX)
	if count == 0:
		return
	var h: int = absi(who.hash())
	var kind: String = "a"
	var base: float = 0.8 + float(h % 90) / 100.0
	if who == "theo":
		base = 1.45
	elif who == "hilda":
		kind = "d"
		base = 0.72
	elif (h >> 8) % 3 == 0:
		kind = "d"
	# A new line replaces what this speaker was still saying.
	_blips = _blips.filter(func(b: Dictionary) -> bool: return b["who"] != who)
	var t: float = _clock
	for i: int in count:
		var wobble: float = _rng.randf_range(0.88, 1.14)
		if i == count - 1:
			wobble *= 0.85 if _rng.randf() < 0.65 else 1.25
		_blips.append({
			"t": t, "who": who, "pos": pos, "pitch": base * wobble,
			"id": "vox_%s%d" % [kind, _rng.randi() % VOWELS],
		})
		t += BLIP_GAP * _rng.randf_range(0.85, 1.2) / clampf(sqrt(base), 0.85, 1.2)
	_blips.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["t"] < y["t"])


## The sound `id`, made now if it does not exist yet. Null for an unknown id.
func get_stream(id: String) -> AudioStreamWAV:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStreamWAV = null
	if LOOPS.has(id):
		s = _make_loop(id)
	elif ONE_SHOTS.has(id):
		s = _to_wav(_make(id), false)
	elif id.begins_with("vox_"):
		s = _to_wav(_vowel(id.substr(5).to_int(), id[4] == "d"), false)
	else:
		push_warning("Snd: unknown sound '%s'" % id)
	_cache[id] = s
	return s


func _new_3d() -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p.max_distance = MAX_DISTANCE
	p.unit_size = UNIT_SIZE
	return p


func _may_play(key: String) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(key, -REPEAT_MS)) < REPEAT_MS:
		return false
	_last[key] = now
	return true


func _jitter(pitch: float) -> float:
	return maxf(0.05, pitch * _rng.randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER))


func _start_3d(id: String, pos: Vector3, volume_db: float, pitch: float) -> void:
	if _pool3.is_empty():
		return
	var s: AudioStreamWAV = get_stream(id)
	if s == null:
		return
	var slot: int = _next3
	for i: int in _pool3.size():
		var k: int = (_next3 + i) % _pool3.size()
		if not _pool3[k].playing:
			slot = k
			break
	_next3 = (slot + 1) % _pool3.size()
	var p: AudioStreamPlayer3D = _pool3[slot]
	p.stream = s
	p.position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch
	if p.is_inside_tree():
		p.play()


# --- Building blocks ---------------------------------------------------------

func _buffer(seconds: float) -> PackedFloat32Array:
	var b: PackedFloat32Array = PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## One second and a bit of white noise, shared by all sounds.
func _white() -> PackedFloat32Array:
	if _noise_buf.is_empty():
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = 1234
		_noise_buf.resize(32768)
		for i: int in 32768:
			_noise_buf[i] = r.randf() * 2.0 - 1.0
	return _noise_buf


## Add an oscillator that slides from f0 to f1. It fades in over `attack` and dies away.
## `decay` is how far it falls (1 = stays level), `cut` a simple low-pass (1 = open).
func _tone(b: PackedFloat32Array, start: float, dur: float, f0: float, f1: float, wave: int,
		vol: float, attack: float = 0.004, decay: float = 0.02, cut: float = 1.0,
		vib_hz: float = 0.0, vib: float = 0.0) -> void:
	var from: int = int(start * RATE)
	var n: int = mini(int(dur * RATE), b.size() - from)
	if n <= 0:
		return
	var f: float = f0 / RATE
	var slide: float = pow(f1 / f0, 1.0 / n)
	var env: float = 1.0
	var fall: float = pow(decay, 1.0 / n)
	var att: int = maxi(1, int(attack * RATE))
	var rel: int = maxi(1, mini(int(0.008 * RATE), n / 4))
	var phase: float = 0.0
	var low: float = 0.0
	var w: float = TAU * vib_hz / RATE
	for i: int in n:
		var step: float = f
		if vib != 0.0:
			step *= 1.0 + vib * sin(w * i)
		phase = fposmod(phase + step, 1.0)
		f *= slide
		var s: float
		if wave == SINE:
			s = sin(phase * TAU)
		elif wave == SQUARE:
			s = 0.7 if phase < 0.5 else -0.7
		elif wave == SAW:
			s = phase * 2.0 - 1.0
		else:
			s = absf(phase * 4.0 - 2.0) - 1.0
		low += cut * (s - low)
		var g: float = vol * env
		env *= fall
		if i < att:
			g *= float(i) / att
		if n - i < rel:
			g *= float(n - i) / rel
		b[from + i] += low * g


## Add filtered noise; the filter frequency slides from f0 to f1.
func _noise(b: PackedFloat32Array, start: float, dur: float, kind: int, f0: float, f1: float,
		q: float, vol: float, attack: float = 0.002, decay: float = 0.02) -> void:
	var from: int = int(start * RATE)
	var n: int = mini(int(dur * RATE), b.size() - from)
	if n <= 0:
		return
	var white: PackedFloat32Array = _white()
	# Start somewhere else each time so layers do not sound alike.
	_noise_at = (_noise_at + 7919) & 32767
	var at_i: int = _noise_at
	var env: float = 1.0
	var fall: float = pow(decay, 1.0 / n)
	var att: int = maxi(1, int(attack * RATE))
	var rel: int = maxi(1, mini(int(0.008 * RATE), n / 4))
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	var b0: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0
	var a1: float = 0.0
	var a2: float = 0.0
	for i: int in n:
		if i == 0 or (f0 != f1 and (i & 63) == 0):
			var f: float = minf(f0 * pow(f1 / f0, float(i) / n), RATE * 0.45)
			var w: float = TAU * f / RATE
			var c: float = cos(w)
			var alpha: float = sin(w) / (2.0 * q)
			var a0: float = 1.0 + alpha
			if kind == LOWPASS:
				b0 = (1.0 - c) * 0.5 / a0
				b1 = (1.0 - c) / a0
				b2 = b0
			elif kind == HIGHPASS:
				b0 = (1.0 + c) * 0.5 / a0
				b1 = -(1.0 + c) / a0
				b2 = b0
			else:
				b0 = alpha / a0
				b1 = 0.0
				b2 = -b0
			a1 = -2.0 * c / a0
			a2 = (1.0 - alpha) / a0
		var x: float = white[(at_i + i) & 32767]
		var y: float = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var g: float = vol * env
		env *= fall
		if i < att:
			g *= float(i) / att
		if n - i < rel:
			g *= float(n - i) / rel
		b[from + i] += y * g


## Metal being hit: a few sine partials that do not fit each other.
func _clank(b: PackedFloat32Array, start: float, dur: float, base: float, vol: float) -> void:
	_tone(b, start, dur, base, base, SINE, vol, 0.001, 0.004)
	_tone(b, start, dur * 0.8, base * 2.32, base * 2.32, SINE, vol * 0.7, 0.001, 0.004)
	_tone(b, start, dur * 0.5, base * 4.11, base * 4.11, SINE, vol * 0.5, 0.001, 0.004)
	_noise(b, start, 0.02, HIGHPASS, 2500, 2500, 0.7, vol * 0.8)


# --- Recipes -----------------------------------------------------------------

func _make(id: String) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match id:
		"click":
			b = _buffer(0.06)
			_tone(b, 0.0, 0.06, 660, 660, SQUARE, 0.6, 0.001, 0.05, 0.6)
		"tick":
			b = _buffer(0.04)
			_tone(b, 0.0, 0.035, 1500, 1200, TRI, 0.7, 0.001, 0.02)
		"pick":
			b = _buffer(0.22)
			_noise(b, 0.0, 0.12, BANDPASS, 500, 1100, 1.0, 1.0, 0.02, 0.05)
			_tone(b, 0.07, 0.14, 220, 360, TRI, 0.5)
		"connect":
			b = _buffer(0.35)
			_clank(b, 0.0, 0.1, 420, 0.4)
			_clank(b, 0.09, 0.26, 640, 0.7)
		"disconnect":
			b = _buffer(0.34)
			_clank(b, 0.0, 0.2, 520, 0.6)
			_noise(b, 0.07, 0.24, HIGHPASS, 3000, 1500, 0.7, 0.3, 0.01, 0.05)
		"valve_on":
			b = _buffer(0.45)
			_tone(b, 0.0, 0.16, 500, 900, SAW, 0.15, 0.02, 0.5, 0.25, 40.0, 0.1)
			_noise(b, 0.08, 0.37, BANDPASS, 400, 3200, 0.8, 1.0, 0.12, 0.2)
		"valve_off":
			b = _buffer(0.4)
			_noise(b, 0.0, 0.3, BANDPASS, 3000, 300, 0.8, 1.0, 0.01, 0.05)
			_tone(b, 0.26, 0.12, 130, 80, SINE, 0.7)
		"adjust":
			b = _buffer(0.09)
			_clank(b, 0.0, 0.03, 900, 0.5)
			_clank(b, 0.045, 0.04, 1150, 0.6)
		"step":
			b = _buffer(0.09)
			_noise(b, 0.0, 0.08, LOWPASS, 700, 300, 0.8, 1.0, 0.004, 0.03)
			_tone(b, 0.0, 0.06, 110, 70, SINE, 0.3)
		"jump":
			b = _buffer(0.14)
			_tone(b, 0.0, 0.13, 260, 430, SQUARE, 0.4, 0.004, 0.1, 0.4)
		"land":
			b = _buffer(0.18)
			_noise(b, 0.0, 0.12, LOWPASS, 500, 180, 0.8, 1.0)
			_tone(b, 0.0, 0.17, 120, 50, SINE, 0.8)
		"splash":
			b = _buffer(0.4)
			_noise(b, 0.0, 0.3, BANDPASS, 1600, 600, 0.6, 1.0, 0.008, 0.03)
			_noise(b, 0.06, 0.32, HIGHPASS, 2500, 4000, 0.7, 0.3, 0.05, 0.05)
			_tone(b, 0.1, 0.07, 500, 1100, SINE, 0.2)
			_tone(b, 0.2, 0.06, 700, 1500, SINE, 0.15)
		"steam":
			b = _buffer(0.45)
			_noise(b, 0.0, 0.45, HIGHPASS, 5000, 3000, 0.7, 1.0, 0.03, 0.03)
		"ignite":
			b = _buffer(0.55)
			_noise(b, 0.0, 0.55, LOWPASS, 150, 1400, 1.0, 1.0, 0.12, 0.05)
			_tone(b, 0.0, 0.4, 70, 130, SINE, 0.25, 0.08, 0.05)
		"flare":
			b = _buffer(0.7)
			_noise(b, 0.0, 0.65, BANDPASS, 200, 2400, 1.2, 1.0, 0.35, 0.1)
			_tone(b, 0.0, 0.55, 90, 260, SAW, 0.2, 0.25, 0.1, 0.1)
			for i: int in 7:
				_noise(b, 0.3 + i * 0.05 + _rng.randf() * 0.02, 0.012, HIGHPASS, 1800, 1800, 0.7, 0.7)
		"ember_out":
			b = _buffer(0.14)
			_noise(b, 0.0, 0.13, HIGHPASS, 6500, 3500, 0.8, 1.0, 0.005, 0.02)
		"burnt":
			b = _buffer(0.6)
			for i: int in 18:
				var t: float = 0.45 * pow(i / 18.0, 1.3)
				var f: float = _rng.randf_range(300, 1600)
				_noise(b, t, 0.05, BANDPASS, f, f * 0.6, 2.0, 1.6 - i * 0.07)
			_noise(b, 0.0, 0.6, LOWPASS, 400, 120, 0.8, 0.4, 0.02, 0.05)
		"hurt":
			b = _buffer(0.3)
			_tone(b, 0.0, 0.1, 420, 620, SQUARE, 0.5, 0.01, 0.8, 0.35)
			_tone(b, 0.1, 0.19, 620, 230, SQUARE, 0.5, 0.004, 0.15, 0.25, 22.0, 0.05)
		"bum_fire":
			b = _buffer(1.0)
			_tone(b, 0.0, 0.5, 500, 1700, TRI, 0.6, 0.02, 0.7, 1.0, 13.0, 0.07)
			_tone(b, 0.5, 0.24, 1700, 900, TRI, 0.6, 0.01, 0.7, 1.0, 16.0, 0.08)
			_tone(b, 0.74, 0.25, 900, 1900, TRI, 0.6, 0.01, 0.3, 1.0, 18.0, 0.09)
			_noise(b, 0.0, 0.95, HIGHPASS, 4000, 4000, 0.7, 0.12, 0.02, 0.4)
		"relief":
			b = _buffer(0.95)
			_tone(b, 0.0, 0.38, 390, 260, SAW, 0.35, 0.05, 0.25, 0.14, 6.0, 0.02)
			_noise(b, 0.3, 0.65, HIGHPASS, 4500, 2500, 0.7, 0.6, 0.04, 0.02)
		"tumble":
			b = _buffer(0.75)
			_tone(b, 0.0, 0.45, 1500, 220, SINE, 0.5, 0.02, 0.6, 1.0, 11.0, 0.04)
			_noise(b, 0.46, 0.2, LOWPASS, 600, 150, 0.8, 1.4)
			_tone(b, 0.46, 0.28, 130, 45, SINE, 1.0)
			_tone(b, 0.5, 0.2, 300, 190, TRI, 0.2, 0.004, 0.1, 1.0, 20.0, 0.1)
		"whip":
			b = _buffer(0.5)
			for i: int in 3:
				var t: float = i * 0.15
				_noise(b, t, 0.11, BANDPASS, 350, 2600, 1.5, 0.9, 0.08, 0.6)
				_noise(b, t + 0.11, 0.05, HIGHPASS, 2000, 1000, 0.7, 0.8)
		"blocked":
			b = _buffer(0.6)
			_tone(b, 0.0, 0.58, 150, 330, SAW, 0.7, 0.05, 0.6, 0.18, 27.0, 0.12)
			_tone(b, 0.0, 0.58, 310, 640, SINE, 0.2, 0.1, 0.8, 1.0, 19.0, 0.1)
		"burst":
			b = _buffer(0.55)
			_tone(b, 0.0, 0.09, 600, 90, SINE, 0.9, 0.001, 0.1)
			_noise(b, 0.0, 0.07, LOWPASS, 3000, 800, 0.8, 1.5, 0.001, 0.2)
			_noise(b, 0.04, 0.5, BANDPASS, 2200, 700, 0.5, 1.0, 0.02, 0.03)
		"ok":
			b = _buffer(0.32)
			_tone(b, 0.0, 0.11, 659, 659, SQUARE, 0.35, 0.004, 0.3, 0.45)
			_tone(b, 0.1, 0.22, 988, 988, SQUARE, 0.35, 0.004, 0.08, 0.45)
		"bad":
			b = _buffer(0.55)
			_tone(b, 0.0, 0.2, 277, 262, SAW, 0.4, 0.01, 0.6, 0.2)
			_tone(b, 0.22, 0.33, 196, 160, SAW, 0.4, 0.01, 0.2, 0.18, 7.0, 0.02)
		"fanfare":
			b = _buffer(2.0)
			# Ta ta ta taaa, ta TAAAA.
			var notes: Array[Vector3] = [
				Vector3(0.0, 0.14, 392), Vector3(0.16, 0.14, 392), Vector3(0.32, 0.14, 392),
				Vector3(0.48, 0.4, 523), Vector3(0.92, 0.2, 440), Vector3(1.15, 0.84, 523),
			]
			for nt: Vector3 in notes:
				var long: bool = nt.y > 0.3
				var vib: float = 0.008 if long else 0.0
				_tone(b, nt.x, nt.y, nt.z * 0.97, nt.z, SAW, 0.3, 0.025, 0.5, 0.28, 5.5, vib)
				_tone(b, nt.x, nt.y, nt.z * 1.262, nt.z * 1.26, SAW, 0.2, 0.03, 0.5, 0.25, 5.5, vib)
				if long:
					_tone(b, nt.x, nt.y, nt.z * 0.5, nt.z * 0.5, SAW, 0.2, 0.03, 0.5, 0.2)
		"bell":
			b = _buffer(1.4)
			# A hammer hitting six times, the last one rings out.
			for i: int in 6:
				var dur: float = 0.14 if i < 5 else 0.68
				_tone(b, i * 0.14, dur, 880, 880, SINE, 0.4, 0.001, 0.03 if i == 5 else 0.3)
				_tone(b, i * 0.14, dur, 2093, 2093, SINE, 0.3, 0.001, 0.02 if i == 5 else 0.25)
				_tone(b, i * 0.14, dur * 0.7, 3520, 3520, SINE, 0.15, 0.001, 0.05)
		"duck":
			b = _buffer(0.36)
			_tone(b, 0.0, 0.15, 750, 1350, SAW, 0.5, 0.015, 0.6, 0.45, 35.0, 0.05)
			_tone(b, 0.19, 0.16, 1200, 700, SAW, 0.4, 0.02, 0.3, 0.45, 35.0, 0.05)
		"shout":
			b = _buffer(0.36)
			_tone(b, 0.0, 0.35, 330, 420, SAW, 0.5, 0.02, 0.6, 0.35, 8.0, 0.02)
			_tone(b, 0.0, 0.35, 415, 525, SQUARE, 0.25, 0.02, 0.6, 0.25)
		"join":
			b = _buffer(0.34)
			_tone(b, 0.0, 0.12, 523, 523, TRI, 0.6, 0.004, 0.2)
			_tone(b, 0.09, 0.12, 659, 659, TRI, 0.6, 0.004, 0.2)
			_tone(b, 0.18, 0.16, 784, 784, TRI, 0.6, 0.004, 0.08)
		"leave":
			b = _buffer(0.34)
			_tone(b, 0.0, 0.14, 659, 659, TRI, 0.6, 0.004, 0.2)
			_tone(b, 0.13, 0.2, 440, 415, TRI, 0.6, 0.004, 0.08)
		_:
			b = _buffer(0.05)
	return b


## One talking blip: a buzz pushed through the two formants of a vowel.
func _vowel(v: int, dry: bool) -> PackedFloat32Array:
	var dur: float = 0.065 if dry else 0.095
	var src: PackedFloat32Array = _buffer(dur)
	var f0: float = 190.0 if dry else 230.0
	_tone(src, 0.0, dur, f0 * 1.08, f0 * (0.9 if dry else 1.0), SQUARE if dry else SAW,
			1.0, 0.012, 0.3 if dry else 0.5)
	var out: PackedFloat32Array = _buffer(dur)
	var f: Vector2 = FORMANTS[clampi(v, 0, VOWELS - 1)]
	_resonate(src, out, f.x, 5.0, 1.0)
	_resonate(src, out, f.y, 8.0, 0.8)
	return out


## Add `src`, band-passed around `freq`, to `out`.
func _resonate(src: PackedFloat32Array, out: PackedFloat32Array, freq: float, q: float, vol: float) -> void:
	var w: float = TAU * freq / RATE
	var alpha: float = sin(w) / (2.0 * q)
	var b0: float = alpha / (1.0 + alpha)
	var a1: float = -2.0 * cos(w) / (1.0 + alpha)
	var a2: float = (1.0 - alpha) / (1.0 + alpha)
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	for i: int in src.size():
		var x: float = src[i]
		var y: float = b0 * (x - x2) - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		out[i] += y * vol


func _make_loop(id: String) -> AudioStreamWAV:
	var length: float = 1.4 if id == "water" else (2.4 if id == "fire" else 1.0)
	var fade: float = 0.2
	var n: int = int(length * RATE)
	var total: float = length + fade + 0.01
	var b: PackedFloat32Array = _buffer(total)
	match id:
		"water":
			# Full noise: body, roar in the middle and spray on top.
			_noise(b, 0.0, total, LOWPASS, 600, 600, 0.7, 0.8, 0.002, 1.0)
			_noise(b, 0.0, total, BANDPASS, 1800, 1800, 0.5, 0.9, 0.002, 1.0)
			_noise(b, 0.0, total, HIGHPASS, 3500, 3500, 0.7, 0.3, 0.002, 1.0)
		"fire":
			_noise(b, 0.0, total, LOWPASS, 170, 170, 0.8, 2.2, 0.002, 1.0)
			_noise(b, 0.0, total, BANDPASS, 450, 450, 0.7, 0.25, 0.002, 1.0)
			for i: int in 34:
				var f: float = _rng.randf_range(1200, 5000)
				_noise(b, _rng.randf() * (length - 0.05), _rng.randf_range(0.004, 0.025), BANDPASS,
						f, f, 1.2, _rng.randf_range(0.4, 2.2), 0.0005, 0.05)
		"bum":
			_noise(b, 0.0, total, HIGHPASS, 3200, 3200, 0.8, 0.5, 0.002, 1.0)
			for i: int in 30:
				var f: float = _rng.randf_range(2000, 6000)
				_noise(b, _rng.randf() * (length - 0.03), 0.012, BANDPASS, f, f, 1.5,
						_rng.randf_range(0.6, 2.0), 0.0005, 0.05)
	# Slow swells, a whole number of times per loop so the seam stays hidden.
	var rate: float = 14.0 if id == "bum" else (3.0 if id == "fire" else 7.0)
	var depth: float = 0.55 if id == "bum" else (0.2 if id == "fire" else 0.1)
	var w: float = TAU * roundf(rate * length) / n
	for i: int in b.size():
		b[i] *= 1.0 - depth + depth * sin(w * i)
	# Crossfade: the part after the end is blended into the beginning.
	var fn: int = int(fade * RATE)
	for i: int in fn:
		var k: float = float(i) / fn * PI * 0.5
		b[i] = b[i] * sin(k) + b[n + i] * cos(k)
	b.resize(n)
	return _to_wav(b, true)


## Bring a sound to the common loudness and pack it as 16 bit mono.
func _to_wav(b: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var peak: float = 0.0
	var loudest: float = 0.0
	var sum: float = 0.0
	var count: int = 0
	# Loudness is taken from the loudest 50 ms, so long tails do not count.
	for i: int in b.size():
		var v: float = b[i]
		peak = maxf(peak, absf(v))
		sum += v * v
		count += 1
		if count == 1102 or i == b.size() - 1:
			loudest = maxf(loudest, sum / 1102.0)
			sum = 0.0
			count = 0
	var gain: float = 0.0
	if peak > 0.0:
		gain = minf(PEAK / peak, TARGET_RMS / maxf(sqrt(loudest), 0.0001))
		# Very spiky sounds would end up too quiet: soft clip them a little instead.
		gain = maxf(gain, 0.3 / peak)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(b.size() * 2)
	for i: int in b.size():
		bytes.encode_s16(i * 2, int(clampf(b[i] * gain, -PEAK, PEAK) * 32767.0))
	var s: AudioStreamWAV = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = b.size()
	return s
