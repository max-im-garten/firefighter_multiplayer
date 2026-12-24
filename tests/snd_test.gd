extends SceneTree
## Makes every sound and checks length, peak, loop seams and the public calls.
## Run: godot --headless --path . -s tests/snd_test.gd [-- --wav=DIR]

var _failed: int = 0


func _initialize() -> void:
	_run()


func _fail(text: String) -> void:
	_failed += 1
	printerr("FAIL: " + text)


func _run() -> void:
	var snd: Node = (load("res://src/snd.gd") as GDScript).new()
	snd.name = "SndUnderTest"
	var ready_start: int = Time.get_ticks_usec()
	root.add_child(snd)
	print("ready %.1f ms" % ((Time.get_ticks_usec() - ready_start) / 1000.0))
	# Stop the background work so that the timing below is complete.
	snd.set_process(false)

	var wav_dir: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--wav="):
			wav_dir = arg.substr(6)

	var ids: PackedStringArray = snd.ONE_SHOTS.duplicate()
	ids.append_array(snd.LOOPS)
	for v: int in snd.VOWELS:
		ids.append("vox_a%d" % v)
		ids.append("vox_d%d" % v)

	var total: float = 0.0
	for id: String in ids:
		var start: int = Time.get_ticks_usec()
		var s: AudioStreamWAV = snd.get_stream(id)
		var ms: float = (Time.get_ticks_usec() - start) / 1000.0
		total += ms
		if s == null:
			_fail("%s: no stream" % id)
			continue
		var data: PackedByteArray = s.data
		var n: int = data.size() / 2
		var peak: float = 0.0
		var sum: float = 0.0
		var jump: float = 0.0
		var previous: float = 0.0
		for i: int in n:
			var v: float = data.decode_s16(i * 2) / 32767.0
			if is_nan(v):
				_fail("%s: NaN" % id)
				break
			peak = maxf(peak, absf(v))
			sum += v * v
			if i > 0:
				jump = maxf(jump, absf(v - previous))
			previous = v
		print("%-10s %5.2f s  peak %.2f  rms %.3f  %6.1f ms" % [
				id, float(n) / s.mix_rate, peak, sqrt(sum / maxi(n, 1)), ms])
		if n == 0:
			_fail("%s: empty" % id)
		if peak < 0.2 or peak > 0.95:
			_fail("%s: peak %.2f" % [id, peak])
		if snd.LOOPS.has(id):
			var seam: float = absf(data.decode_s16(0) - data.decode_s16((n - 1) * 2)) / 32767.0
			if s.loop_mode != AudioStreamWAV.LOOP_FORWARD or s.loop_end != n:
				_fail("%s: loop points" % id)
			if seam > jump:
				_fail("%s: seam %.3f, largest step inside %.3f" % [id, seam, jump])
		if wav_dir != "":
			s.save_to_wav(wav_dir.path_join(id + ".wav"))
	print("total generation %.0f ms for %d sounds" % [total, ids.size()])

	# The public calls must work without errors.
	await process_frame
	var holder: Node3D = Node3D.new()
	var player: AudioStreamPlayer3D = snd.loop("water", holder)
	root.add_child(holder)
	if player == null or player.get_parent() != holder or player.volume_db > -79.0:
		_fail("loop(): wrong player")
	await process_frame
	if not player.playing:
		_fail("loop(): not playing")
	for i: int in 40:
		snd.play("click")
		snd.at("bell", Vector3(i, 0, 0))
	snd.master = 0.5
	if absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) > 0.1:
		_fail("master volume")
	snd.master = 0.0
	snd.master = 1.0
	snd.set_process(true)
	snd.say("theo", 60, Vector3.ZERO)
	snd.say("hilda", 5, Vector3.ONE)
	snd.say("Someone Else", 9, Vector3.ONE)
	if snd._blips.size() != 14 + 3 + 5:
		_fail("say(): %d blips" % snd._blips.size())
	await create_timer(1.6).timeout
	if not snd._blips.is_empty():
		_fail("say(): blips left over")

	holder.queue_free()
	snd.queue_free()
	await process_frame
	await process_frame
	print("snd_test: %s" % ("OK" if _failed == 0 else "%d FAILURES" % _failed))
	quit(1 if _failed > 0 else 0)
