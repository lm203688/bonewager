extends SceneTree
# Renders the 1024x1024 App Store icon: a crowned bone-ivory die in candlelit violet.

class IconArt extends Control:
	const U = preload("res://scripts/ui_kit.gd")

	func _draw() -> void:
		var c := Vector2(512.0, 540.0)
		# Radial suit arcs — playing-card diamond halo.
		U.glow(self, c, 470.0, U.col("#ffc857"), 0.16, 9)
		U.glow(self, Vector2(512.0, 360.0), 300.0, U.col("#c084fc"), 0.22, 7)
		for i in range(16):
			var ang: float = float(i) * TAU / 16.0
			var dir := Vector2(cos(ang), sin(ang))
			if i % 2 == 0:
				draw_line(c + dir * 300.0, c + dir * 460.0, U.col("#ffc857", 0.22), 4.0, true)
			U.diamond(self, c + dir * 372.0, 15.0 if i % 2 == 0 else 8.0, U.col("#ffc857" if i % 2 == 0 else "#c084fc", 0.34))
		# Decorative table chips / coins behind the die.
		for i in range(3):
			var a: float = -0.45 + float(i) * 0.45
			U.coin(self, Vector2(512.0 + cos(a) * 350.0, 760.0 + abs(sin(a)) * 40.0), 4.6, U.col("#ffc857", 0.9))
		U.glow(self, Vector2(512.0, 700.0), 330.0, U.col("#ff5d73"), 0.18, 7)
		# Hero die.
		U.die(self, Rect2(256, 388, 512, 512), 5, false, false)
		# Engraved corner filigree on the die face.
		draw_arc(Vector2(512, 644), 196.0, 0.0, TAU, 48, U.col("#6b5a44", 0.28), 4.0, true)
		# Crown sits over the top edge of the die.
		U.glow(self, Vector2(512.0, 290.0), 210.0, U.col("#ffc857"), 0.30, 7)
		U.crown(self, Vector2(512.0, 304.0), 5.4, U.col("#ffc857"), false)
		U.crown(self, Vector2(512.0, 296.0), 4.4, U.col("#ffe29a"), false)
		# Sparkles.
		for i in range(7):
			var p := Vector2(140.0 + float((i * 131) % 760), 120.0 + float((i * 89) % 700))
			if p.distance_to(Vector2(512, 620)) > 300.0:
				U.star(self, p, 10.0 + float(i % 3) * 5.0, 4, 0.32, U.col("#fff1c9", 0.55), 0.4)

	func _process(_delta: float) -> void:
		queue_redraw()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets")
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)

	var bg := ColorRect.new()
	bg.size = Vector2(1024, 1024)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.5);
	float d = length(p);
	vec3 inner = vec3(0.155, 0.092, 0.215);
	vec3 mid = vec3(0.058, 0.042, 0.105);
	vec3 outer = vec3(0.020, 0.014, 0.040);
	vec3 col = mix(inner, mid, smoothstep(0.04, 0.42, d));
	col = mix(col, outer, smoothstep(0.38, 0.82, d));
	col += vec3(0.28, 0.17, 0.055) * smoothstep(0.52, 0.0, length(UV - vec2(0.5, 0.46))) * 0.50;
	col += vec3(0.15, 0.08, 0.26) * smoothstep(0.48, 0.0, length(UV - vec2(0.18, 0.16)));
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += vec3(grain * 0.018);
	COLOR = vec4(col, 1.0);
}
"""
	mat.shader = sh
	bg.material = mat
	vp.add_child(bg)

	var art := IconArt.new()
	art.position = Vector2.ZERO
	art.size = Vector2(1024, 1024)
	vp.add_child(art)

	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img == null:
		print("ICON FAIL: no image")
		quit(1)
		return
	img.convert(Image.FORMAT_RGB8)
	var out_path := "res://assets/icon.png"
	var err := img.save_png(out_path)
	print("ICON %s -> %s (%dx%d)" % ["OK" if err == OK else "FAIL", ProjectSettings.globalize_path(out_path), img.get_width(), img.get_height()])
	quit(0 if err == OK else 1)
