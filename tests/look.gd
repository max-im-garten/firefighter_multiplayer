extends Node
## A picture from any place, quickly: --level=stage --from=0,2,6 --to=0,1,0 --fov=50 --frames=20 --out=shots/look.png
var main: Node

func _ready() -> void:
	Settings.volume = 0.0
	run.call_deferred()

func v(s: String) -> Vector3:
	return str_to_var("Vector3(%s)" % s)

func run() -> void:
	Net.solo()
	main.menu.show_page("")
	main.hud.visible = false
	main.world.player.bot = func(_p: Player, _dt: float) -> void: pass
	main.world.player.global_position = v(main.args.get("me", "0,0,60"))
	if main.args.has("light"): # --light=0,4 --burn=160: these fires, after so many tenths of a second
		for a: String in main.args.light.split(","):
			main.world.level.light(int(a))
		for i in int(main.args.get("burn", "160")):
			main.world.sim.step(0.1)
	RenderingServer.render_loop_enabled = false
	for i in int(main.args.get("frames", "20")):
		await get_tree().process_frame
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = v(main.args.get("from", "0,2,6"))
	cam.look_at(v(main.args.get("to", "0,1,0")))
	cam.fov = float(main.args.get("fov", "50"))
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(main.args.get("out", "shots/look.png"))
	get_tree().quit()
