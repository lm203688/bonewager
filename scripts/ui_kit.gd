extends RefCounted
class_name BoneUI

const D = preload("res://scripts/data.gd")
## Shared palette, typography and custom vector art for Bonewager.

const C_BG := Color("#0c0914")
const C_INK := Color("#151020")
const C_SLATE := Color("#221a33")
const C_FOG := Color("#352b4d")
const C_IVORY := Color("#f3e6cc")
const C_BONE := Color("#d9c6a0")
const C_MUTED := Color("#a99c8f")
const C_GOLD := Color("#ffc857")
const C_AMBER := Color("#e0a83e")
const C_GARNET := Color("#ff5d73")
const C_TEAL := Color("#4fd1c5")
const C_VIOLET := Color("#c084fc")
const C_BLUE := Color("#6ea8fe")
const C_SHADOW := Color("#05030a")
const C_DARK := Color("#080611")

static var _fonts: Dictionary = {}
static var _sb_cache: Dictionary = {}


static func col(hex: Variant, alpha: float = 1.0) -> Color:
	if typeof(hex) == TYPE_COLOR:
		var cc: Color = hex
		cc.a *= alpha
		return cc
	var c := Color(String(hex))
	c.a *= alpha
	return c


static func font(kind: String = "regular") -> FontFile:
	if _fonts.has(kind):
		return _fonts[kind]
	var file := "Lato-Regular.ttf"
	match kind:
		"bold": file = "Lato-Bold.ttf"
		"semibold": file = "Lato-Semibold.ttf"
		"italic": file = "Lato-Regular.ttf"
		_: file = "Lato-Regular.ttf"
	if not ResourceLoader.exists("res://assets/fonts/" + file):
		file = "Lato-Regular.ttf"
	var f: FontFile = load("res://assets/fonts/" + file)
	_fonts[kind] = f
	return f


static func text(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := font(kind)
	ci.draw_string(f, Vector2(pos.x, pos.y + f.get_ascent(size)), txt, align, width, size, color)


static func text_shadow(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	text(ci, kind, pos + Vector2(0, 1.5), txt, size, col("#05030a", 0.75), align, width)
	text(ci, kind, pos, txt, size, color, align, width)


static func text_w(kind: String, txt: String, size: int) -> float:
	return font(kind).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func wrap_lines(fkind: String, txt: String, size: int, max_width: float) -> Array:
	var f := font(fkind)
	var lines: Array = []
	for para in txt.split("\n"):
		if para.strip_edges() == "":
			lines.append("")
			continue
		var words := para.split(" ")
		var cur := ""
		for w in words:
			var trial := w if cur == "" else cur + " " + w
			var tw: float = f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if tw <= max_width or cur == "":
				cur = trial
			else:
				lines.append(cur)
				cur = w
		if cur != "":
			lines.append(cur)
	return lines


static func para(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int, color: Color, width: float, line_h: float = 0.0, align: int = HORIZONTAL_ALIGNMENT_LEFT, max_lines: int = -1) -> float:
	var lines: Array = wrap_lines(kind, txt, size, width)
	var lh: float = line_h if line_h > 0.0 else float(size) * 1.32
	var y: float = pos.y
	var count := 0
	for line in lines:
		if max_lines > 0 and count >= max_lines:
			break
		text(ci, kind, Vector2(pos.x, y), String(line), size, color, align, width)
		y += lh
		count += 1
	return y


static func _sb(bg: Color, radius: int, border: Color, bw: int, shadow: bool = false) -> StyleBoxFlat:
	var key: String = "%s|%s|%d|%s|%d|%s" % [bg.to_html(true), border.to_html(true), radius, str(bw), int(shadow), str(bg.a)]
	if _sb_cache.has(key):
		return _sb_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.42)
		sb.shadow_size = 9
		sb.shadow_offset = Vector2(0, 4)
	_sb_cache[key] = sb
	return sb


static func panel(ci: CanvasItem, rect: Rect2, bg: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 0, shadow: bool = false) -> void:
	ci.draw_style_box(_sb(bg, radius, border, bw, shadow), rect)


static func pill(ci: CanvasItem, rect: Rect2, bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	panel(ci, rect, bg, int(min(rect.size.y * 0.5, 18.0)), border, bw)


static func gradient_rect(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


static func glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, strength: float = 0.16, layers: int = 5) -> void:
	var c := color
	for i in range(layers, 0, -1):
		var t: float = float(i) / float(layers)
		c.a = color.a * strength * (1.0 - t * 0.72)
		ci.draw_circle(center, radius * t, c)


static func diamond(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)]), color)


static func star(ci: CanvasItem, center: Vector2, r: float, points: int, inner: float, color: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in range(points * 2):
		var ang: float = rot - PI * 0.5 + PI * float(i) / float(points)
		var rr: float = r if i % 2 == 0 else r * inner
		pts.append(center + Vector2.from_angle(ang) * rr)
	ci.draw_colored_polygon(pts, color)


static func flame(ci: CanvasItem, base: Vector2, h: float, w: float, outer: Color, inner: Color, sway: float = 0.0) -> void:
	var tip := base + Vector2(sway, -h)
	var pts := PackedVector2Array([
		base + Vector2(-w * 0.5, 0.0), base + Vector2(-w * 0.42, -h * 0.36),
		base + Vector2(-w * 0.18 + sway * 0.4, -h * 0.62), tip,
		base + Vector2(w * 0.22 + sway * 0.4, -h * 0.58), base + Vector2(w * 0.44, -h * 0.32),
		base + Vector2(w * 0.5, 0.0), base + Vector2(0.0, h * 0.09),
	])
	ci.draw_colored_polygon(pts, outer)
	var pts2 := PackedVector2Array([
		base + Vector2(-w * 0.26, -h * 0.04), base + Vector2(-w * 0.17 + sway * 0.3, -h * 0.36),
		base + Vector2(sway * 0.55, -h * 0.66), base + Vector2(w * 0.22 + sway * 0.3, -h * 0.32),
		base + Vector2(w * 0.26, -h * 0.04), base + Vector2(0.0, h * 0.02),
	])
	ci.draw_colored_polygon(pts2, inner)


static func heart(ci: CanvasItem, center: Vector2, s: float, color: Color) -> void:
	ci.draw_circle(center + Vector2(-s * 0.42, -s * 0.1), s * 0.5, color)
	ci.draw_circle(center + Vector2(s * 0.42, -s * 0.1), s * 0.5, color)
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-s * 0.84, s * 0.12), center + Vector2(s * 0.84, s * 0.12), center + Vector2(0, s * 0.95)]), color)


static func crown(ci: CanvasItem, center: Vector2, s: float, color: Color, glow_on: bool = false) -> void:
	if glow_on:
		glow(ci, center + Vector2(0, -2.0 * s), 30.0 * s, color, 0.28, 4)
	var pts := PackedVector2Array([
		center + Vector2(-22.0 * s, 10.0 * s),
		center + Vector2(-25.0 * s, -10.0 * s),
		center + Vector2(-12.0 * s, -1.0 * s),
		center + Vector2(0.0, -19.0 * s),
		center + Vector2(12.0 * s, -1.0 * s),
		center + Vector2(25.0 * s, -10.0 * s),
		center + Vector2(22.0 * s, 10.0 * s),
	])
	ci.draw_colored_polygon(pts, color)
	panel(ci, Rect2(center + Vector2(-24.0 * s, 8.0 * s), Vector2(48.0 * s, 7.0 * s)), col("#b97a2a"), 3, col("#fff1c9", 0.85), max(1, int(1.2 * s)))
	for k in range(3):
		var px: float = (-15.0 + 15.0 * float(k)) * s
		ci.draw_circle(center + Vector2(px, 11.5 * s), 1.7 * s, col("#201526"))
	ci.draw_circle(center + Vector2(0, -19.0 * s), 2.5 * s, col("#fff4d6"))


static func coin(ci: CanvasItem, center: Vector2, s: float, color: Color = Color("#ffc857")) -> void:
	ci.draw_circle(center, 10.0 * s, col("#8a6124"))
	ci.draw_circle(center, 8.0 * s, color)
	ci.draw_arc(center, 5.4 * s, 0, TAU, 20, col("#7a4e16", 0.6), max(1.0, 1.2 * s))
	diamond(ci, center, 2.8 * s, col("#fff2c4"))


static func die(ci: CanvasItem, rect: Rect2, value: int, held: bool = false, dim: bool = false) -> void:
	var r := rect
	var radius: int = max(6, int(r.size.x * 0.16))
	# drop shadow
	panel(ci, Rect2(r.position + Vector2(0, 4), r.size), col("#05030a", 0.55), radius, Color.TRANSPARENT, 0, false)
	var body := C_IVORY if not dim else col("#8f8677")
	panel(ci, r, body, radius, C_GOLD if held else col("#6b5a44"), 2 if held else 1, held)
	# subtle bevel highlight
	var inset := r.grow(-3.0)
	panel(ci, Rect2(inset.position, Vector2(inset.size.x, max(2.0, inset.size.y * 0.42))), col("#ffffff", 0.22), max(4, radius - 2), Color.TRANSPARENT, 0, false)
	if held:
		panel(ci, r.grow(2.0), Color.TRANSPARENT, radius + 2, col("#ffc857", 0.55), 1)
	# pips
	var pc := Color("#2a1d2e") if not dim else Color("#4a433a")
	var cx: float = r.position.x + r.size.x * 0.5
	var cy: float = r.position.y + r.size.y * 0.5
	var d: float = r.size.x * 0.25
	var pr: float = r.size.x * 0.082
	var pts: Array = []
	match value:
		1: pts = [Vector2(0, 0)]
		2: pts = [Vector2(-1, -1), Vector2(1, 1)]
		3: pts = [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)]
		4: pts = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
		5: pts = [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)]
		6: pts = [Vector2(-1, -1.15), Vector2(1, -1.15), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1.15), Vector2(1, 1.15)]
	for p in pts:
		ci.draw_circle(Vector2(cx + p.x * d, cy + p.y * d), pr, pc)
		ci.draw_circle(Vector2(cx + p.x * d - pr * 0.25, cy + p.y * d - pr * 0.25), pr * 0.28, col("#ffffff", 0.35))
	if held:
		var tag := Rect2(r.position.x + r.size.x * 0.18, r.position.y - 9, r.size.x * 0.64, 15)
		pill(ci, tag, col("#c9972f"), col("#fff2c4"), 1)
		text(ci, "bold", Vector2(tag.position.x, tag.position.y + 1.0), "HOLD", 8, col("#211509"), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x)


static func stance_icon(ci: CanvasItem, center: Vector2, r: float, kind: String, color: Color) -> void:
	ci.draw_circle(center, r, col("#0c0914", 0.72))
	ci.draw_arc(center, r, 0.0, TAU, 24, col(color, 0.8), max(1.2, r * 0.07))
	match kind:
		"sword", "sword":
			ci.draw_line(center + Vector2(-r * 0.48, r * 0.48), center + Vector2(r * 0.52, -r * 0.55), color, max(2.0, r * 0.14), true)
			ci.draw_line(center + Vector2(-r * 0.36, r * 0.05), center + Vector2(r * 0.02, r * 0.4), color, max(1.6, r * 0.11), true)
			ci.draw_line(center + Vector2(-r * 0.62, r * 0.62), center + Vector2(-r * 0.36, r * 0.36), col("#fff2c4"), max(1.4, r * 0.1), true)
		"shield":
			var pts := PackedVector2Array([
				center + Vector2(0, -r * 0.62), center + Vector2(r * 0.5, -r * 0.36),
				center + Vector2(r * 0.42, r * 0.28), center + Vector2(0, r * 0.66),
				center + Vector2(-r * 0.42, r * 0.28), center + Vector2(-r * 0.5, -r * 0.36),
			])
			ci.draw_colored_polygon(pts, col(color, 0.35))
			ci.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]]), color, max(1.5, r * 0.1), true)
			ci.draw_line(center + Vector2(0, -r * 0.35), center + Vector2(0, r * 0.36), color, max(1.2, r * 0.08), true)
		"coin":
			coin(ci, center, r * 0.068, color)
		_:
			diamond(ci, center, r * 0.42, color)


static func intent_icon(ci: CanvasItem, center: Vector2, r: float, icon: String, color: Color) -> void:
	ci.draw_circle(center, r, col("#0c0914", 0.85))
	ci.draw_arc(center, r, 0, TAU, 24, col(color, 0.78), max(1.2, r * 0.07))
	match icon:
		"sword":
			ci.draw_line(center + Vector2(-r * 0.46, r * 0.46), center + Vector2(r * 0.5, -r * 0.52), color, max(2.0, r * 0.15), true)
			ci.draw_line(center + Vector2(-r * 0.34, r * 0.02), center + Vector2(r * 0.02, r * 0.36), color, max(1.5, r * 0.1), true)
		"drain":
			ci.draw_circle(center + Vector2(0, -r * 0.05), r * 0.34, color)
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-r * 0.32, r * 0.02), center + Vector2(r * 0.32, r * 0.02), center + Vector2(0, r * 0.62)]), color)
		"shield":
			stance_icon(ci, center, r, "shield", color)
		"charge":
			for k in range(3):
				var yy: float = (-0.28 + 0.31 * float(k)) * r
				ci.draw_polyline(PackedVector2Array([center + Vector2(-r * 0.36, yy + r * 0.16), center + Vector2(0, yy - r * 0.14), center + Vector2(r * 0.36, yy + r * 0.16)]), color, max(1.8, r * 0.13), true)
		"hex":
			star(ci, center, r * 0.55, 6, 0.48, color, 0.0)
			ci.draw_circle(center, r * 0.18, col("#0c0914"))
		_:
			diamond(ci, center, r * 0.45, color)


static func relic_icon(ci: CanvasItem, center: Vector2, r: float, rid: String, palette: Color) -> void:
	ci.draw_circle(center, r, col("#0c0914", 0.62))
	ci.draw_arc(center, r, 0, TAU, 28, col(palette, 0.62), max(1.2, r * 0.055))
	var s := r / 24.0
	match rid:
		"brass_knuckles":
			for k in range(4):
				ci.draw_arc(center + Vector2((-13.5 + 9.0 * float(k)) * s, 0), 4.2 * s, PI, TAU, 12, palette, max(1.6, 2.4 * s), true)
			panel(ci, Rect2(center + Vector2(-18, 2) * s, Vector2(36, 8) * s), palette, 3)
		"grave_lantern":
			panel(ci, Rect2(center + Vector2(-10, -8) * s, Vector2(20, 26) * s), col("#2b3140"), 4, palette, max(1.0, 1.5 * s))
			flame(ci, center + Vector2(0, 11 * s), 16 * s, 10 * s, palette, col("#fff2c4"))
			ci.draw_arc(center + Vector2(0, -11 * s), 7 * s, PI, TAU, 12, palette, max(1.2, 1.8 * s))
		"wax_seal":
			ci.draw_circle(center, 14 * s, col(palette, 0.7))
			ci.draw_circle(center, 9 * s, col("#7a2e16", 0.85))
			star(ci, center, 8 * s, 5, 0.45, col("#ffe6b0"))
		"skull_chip":
			ci.draw_circle(center + Vector2(0, -3 * s), 11 * s, palette)
			panel(ci, Rect2(center + Vector2(-7, 6) * s, Vector2(14, 8) * s), palette, 2)
			ci.draw_circle(center + Vector2(-4.5 * s, -3 * s), 2.7 * s, col("#1a1022"))
			ci.draw_circle(center + Vector2(4.5 * s, -3 * s), 2.7 * s, col("#1a1022"))
			diamond(ci, center + Vector2(0, 2 * s), 1.8 * s, col("#1a1022"))
		"thorn_rosary":
			ci.draw_arc(center, 13 * s, 0.2, TAU - 0.3, 28, palette, max(1.6, 2.6 * s), true)
			for k in range(6):
				var a: float = 0.3 + float(k) * TAU / 6.0
				diamond(ci, center + Vector2.from_angle(a) * 13 * s, 3.0 * s, col("#f3e6cc"))
			ci.draw_line(center + Vector2(0, 13 * s), center + Vector2(0, 19 * s), palette, max(1.4, 2.0 * s))
		"gilded_spur":
			star(ci, center + Vector2(0, 2 * s), 13 * s, 4, 0.36, palette)
			ci.draw_circle(center + Vector2(0, 2 * s), 4 * s, col("#2b1c12"))
		"bone_saw":
			# saw blade polygon
			var pts := PackedVector2Array()
			for k in range(16):
				var a2: float = float(k) / 16.0 * TAU
				var rr: float = (14.0 if k % 2 == 0 else 9.5) * s
				pts.append(center + Vector2.from_angle(a2) * rr)
			ci.draw_colored_polygon(pts, palette)
			ci.draw_circle(center, 4.5 * s, col("#1a1022"))
		"moth_heart":
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([center + Vector2(side * 2 * s, 0), center + Vector2(side * 18 * s, -15 * s), center + Vector2(side * 16 * s, 2 * s), center + Vector2(side * 4 * s, 10 * s)]), col(palette, 0.72))
				ci.draw_colored_polygon(PackedVector2Array([center + Vector2(side * 2 * s, 4 * s), center + Vector2(side * 13 * s, 17 * s), center + Vector2(side * 3 * s, 16 * s)]), col(palette, 0.48))
			ci.draw_line(center + Vector2(0, -10 * s), center + Vector2(0, 14 * s), col("#f3e6cc"), max(1.4, 2.0 * s))
		"counterfeit_crown":
			crown(ci, center, 0.62 * s, palette, true)
		"old_ledger":
			panel(ci, Rect2(center + Vector2(-15, -17) * s, Vector2(30, 34) * s), col("#3d2a20"), 3, palette, max(1.2, 1.6 * s))
			for k in range(4):
				ci.draw_line(center + Vector2(-10, -10 + 7 * k) * s, center + Vector2(10, -10 + 7 * k) * s, col(palette, 0.65), max(1.0, 1.4 * s))
		"second_coin":
			coin(ci, center, 1.55 * s, palette)
		"black_candle":
			panel(ci, Rect2(center + Vector2(-6, -2) * s, Vector2(12, 21) * s), palette, 3)
			flame(ci, center + Vector2(0, -3 * s), 16 * s, 10 * s, palette, col("#fff2c4"))
		"heart":
			heart(ci, center, 15 * s, palette)
		"shield":
			stance_icon(ci, center, 17 * s, "shield", palette)
		"coin":
			coin(ci, center, 1.55 * s, palette)
		_:
			diamond(ci, center, 12 * s, palette)


static func gambler_portrait(ci: CanvasItem, center: Vector2, s: float, gid: String, locked: bool = false, t: float = 0.0) -> void:
	var g: Dictionary = D.GAMBLERS.get(gid, D.GAMBLERS["vesper"])
	var pc: Color = Color(String(g["palette"]))
	var muted := Color("#5b5568")
	if locked:
		pc = muted
	ci.draw_circle(center + Vector2(0, 4 * s), 37 * s, col("#0b0813", 0.9))
	ci.draw_arc(center + Vector2(0, 4 * s), 37 * s, 0, TAU, 36, col(pc, 0.62 if not locked else 0.2), max(1.0, 1.7 * s), true)
	if gid == "lumen" and not locked:
		ci.draw_arc(center + Vector2(0, -13 * s), 20 * s, PI * 1.1, PI * 1.9, 18, col("#ffe6a8", 0.85), max(1.0, 1.8 * s))
	# shoulders / cloak
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-29 * s, 31 * s), center + Vector2(-19 * s, 7 * s), center + Vector2(0, 0),
		center + Vector2(19 * s, 7 * s), center + Vector2(29 * s, 31 * s),
	]), col("#1b1529"))
	ci.draw_polyline(PackedVector2Array([center + Vector2(-19 * s, 8 * s), center + Vector2(0, 22 * s), center + Vector2(19 * s, 8 * s)]), col(pc, 0.65 if not locked else 0.2), max(1.0, 1.6 * s))
	# hood
	ci.draw_circle(center + Vector2(0, -10 * s), 16.5 * s, col("#241b35"))
	ci.draw_circle(center + Vector2(0, -8 * s), 9.5 * s, col("#07050c"))
	ci.draw_arc(center + Vector2(0, -10 * s), 16.5 * s, PI * 1.05, PI * 1.95, 18, col(pc, 0.4 if not locked else 0.16), max(1.0, 1.2 * s))
	# eyes
	if not locked:
		ci.draw_circle(center + Vector2(-3.8 * s, -8.5 * s), 1.4 * s, pc)
		ci.draw_circle(center + Vector2(3.8 * s, -8.5 * s), 1.4 * s, pc)
	# distinct emblem
	match gid:
		"vesper":
			coin(ci, center + Vector2(0, 16 * s), 0.55 * s, pc)
		"maddox":
			ci.draw_line(center + Vector2(-10 * s, 18 * s), center + Vector2(9 * s, 7 * s), pc, max(1.6, 2.2 * s), true)
			ci.draw_line(center + Vector2(-6 * s, 10 * s), center + Vector2(-1 * s, 15 * s), pc, max(1.4, 1.8 * s), true)
		"lumen":
			flame(ci, center + Vector2(0, 19 * s), 11 * s, 8 * s, col("#ffc857"), col("#fff2c4"))
			panel(ci, Rect2(center + Vector2(-5 * s, 18 * s), Vector2(10 * s, 4 * s)), col("#e0a83e"), 2)
	if locked:
		panel(ci, Rect2(center + Vector2(-11 * s, 19 * s), Vector2(22 * s, 18 * s)), col("#181222"), 4, col("#8d8b98", 0.7), 1)
		ci.draw_arc(center + Vector2(0, 19 * s), 6.5 * s, PI, TAU, 12, col("#8d8b98", 0.85), max(1.0, 1.7 * s))


static func enemy_portrait(ci: CanvasItem, center: Vector2, s: float, eid: String, t: float = 0.0) -> void:
	var e: Dictionary = D.ENEMIES.get(eid, D.ENEMIES["tallow_thug"])
	var pc: Color = Color(String(e["palette"]))
	var shape := String(e["shape"])
	var sway: float = sin(t * 1.5) * 1.5 * s
	# aura
	ci.draw_circle(center + Vector2(0, 8 * s), 44 * s, col("#080611", 0.72))
	ci.draw_arc(center + Vector2(0, 8 * s), 44 * s, 0, TAU, 36, col(pc, 0.35), max(1.0, 1.4 * s), true)
	glow(ci, center + Vector2(0, 6 * s), 42 * s, pc, 0.12, 4)
	# shadow body base
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-26 * s, 34 * s), center + Vector2(-20 * s, 12 * s), center + Vector2(0, 2 * s),
		center + Vector2(20 * s, 12 * s), center + Vector2(26 * s, 34 * s),
	]), col("#160f22"))
	match shape:
		"brute":
			ci.draw_circle(center + Vector2(0, -12 * s), 20 * s, col("#2a2033"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-20 * s, -14 * s), center + Vector2(-27 * s, -27 * s), center + Vector2(-11 * s, -22 * s)]), pc)
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(20 * s, -14 * s), center + Vector2(27 * s, -27 * s), center + Vector2(11 * s, -22 * s)]), pc)
			ci.draw_circle(center + Vector2(-7 * s, -13 * s), 2.4 * s, col("#fff2c4"))
			ci.draw_circle(center + Vector2(7 * s, -13 * s), 2.4 * s, col("#fff2c4"))
			ci.draw_line(center + Vector2(-8 * s, 0), center + Vector2(8 * s, 0), pc, max(1.4, 2.0 * s))
		"hood":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-19 * s, 10 * s), center + Vector2(0, -36 * s), center + Vector2(19 * s, 10 * s)]), col("#2a3140"))
			ci.draw_circle(center + Vector2(0, -8 * s), 10 * s, col("#07050c"))
			ci.draw_circle(center + Vector2(-4 * s, -9 * s), 1.7 * s, pc)
			ci.draw_circle(center + Vector2(4 * s, -9 * s), 1.7 * s, pc)
			ci.draw_line(center + Vector2(22 * s, 28 * s), center + Vector2(30 * s, -20 * s), col("#6b5a44"), max(1.8, 2.6 * s), true)
		"moth":
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([center + Vector2(side * 4 * s, 0), center + Vector2(side * 34 * s, -24 * s + sway), center + Vector2(side * 29 * s, 6 * s), center + Vector2(side * 8 * s, 12 * s)]), col(pc, 0.68))
				ci.draw_colored_polygon(PackedVector2Array([center + Vector2(side * 4 * s, 5 * s), center + Vector2(side * 24 * s, 25 * s), center + Vector2(side * 7 * s, 22 * s)]), col(pc, 0.42))
			_ellipse(ci, center, 6 * s, 18 * s, col("#1a1226"))
			ci.draw_circle(center + Vector2(-2.5 * s, -13 * s), 1.6 * s, col("#fff2c4"))
			ci.draw_circle(center + Vector2(2.5 * s, -13 * s), 1.6 * s, col("#fff2c4"))
		"bird":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -28 * s), center + Vector2(14 * s, -8 * s), center + Vector2(6 * s, 6 * s), center + Vector2(0, 24 * s), center + Vector2(-8 * s, 6 * s), center + Vector2(-14 * s, -8 * s)]), col("#2a2533"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-6 * s, -10 * s), center + Vector2(-26 * s, -2 * s), center + Vector2(-5 * s, 0)]), pc)
			ci.draw_circle(center + Vector2(4 * s, -14 * s), 1.9 * s, col("#fff2c4"))
			ci.draw_line(center + Vector2(0, -22 * s), center + Vector2(0, -34 * s), pc, max(1.2, 1.8 * s))
		"knight":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-20 * s, 34 * s), center + Vector2(-23 * s, -4 * s), center + Vector2(-14 * s, -28 * s), center + Vector2(0, -34 * s), center + Vector2(14 * s, -28 * s), center + Vector2(23 * s, -4 * s), center + Vector2(20 * s, 34 * s)]), col("#2c2538"))
			ci.draw_polyline(PackedVector2Array([center + Vector2(-20 * s, 34 * s), center + Vector2(-23 * s, -4 * s), center + Vector2(-14 * s, -28 * s), center + Vector2(0, -34 * s), center + Vector2(14 * s, -28 * s), center + Vector2(23 * s, -4 * s), center + Vector2(20 * s, 34 * s)]), pc, max(1.4, 2.0 * s), true)
			ci.draw_rect(Rect2(center + Vector2(-14 * s, -14 * s), Vector2(28 * s, 5 * s)), col("#0a0710"))
			ci.draw_circle(center + Vector2(-6 * s, -11.5 * s), 1.5 * s, pc)
			ci.draw_circle(center + Vector2(6 * s, -11.5 * s), 1.5 * s, pc)
			ci.draw_line(center + Vector2(0, -34 * s), center + Vector2(0, -43 * s), pc, max(1.4, 2.0 * s))
			flame(ci, center + Vector2(0, -41 * s), 13 * s, 9 * s, col("#ffc857"), col("#fff2c4"), sway * 0.5)
		"mask":
			ci.draw_circle(center + Vector2(0, -8 * s), 21 * s, col("#2b2237"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-17 * s, -18 * s), center + Vector2(17 * s, -18 * s), center + Vector2(12 * s, 4 * s), center + Vector2(0, 14 * s), center + Vector2(-12 * s, 4 * s)]), col("#efe2c8"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-13 * s, -10 * s), center + Vector2(-4 * s, -6 * s), center + Vector2(-11 * s, -1 * s)]), col("#181020"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(13 * s, -10 * s), center + Vector2(4 * s, -6 * s), center + Vector2(11 * s, -1 * s)]), col("#181020"))
			ci.draw_arc(center + Vector2(0, 2 * s), 7 * s, 0.15, PI - 0.15, 12, col("#a92c45"), max(1.2, 1.8 * s))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-4 * s, -20 * s), center + Vector2(0, -33 * s), center + Vector2(4 * s, -20 * s)]), pc)
		"statue":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-16 * s, 32 * s), center + Vector2(-12 * s, -8 * s), center + Vector2(0, -30 * s), center + Vector2(12 * s, -8 * s), center + Vector2(16 * s, 32 * s)]), col("#4a3a28"))
			ci.draw_line(center + Vector2(-12 * s, -8 * s), center + Vector2(12 * s, -8 * s), pc, max(1.4, 2.2 * s))
			ci.draw_circle(center + Vector2(-4 * s, -18 * s), 2.0 * s, pc)
			ci.draw_circle(center + Vector2(4 * s, -18 * s), 2.0 * s, pc)
			ci.draw_line(center + Vector2(-6 * s, 8 * s), center + Vector2(6 * s, 8 * s), col(pc, 0.7), max(1.2, 1.8 * s))
		"choir":
			for k in range(3):
				var ox: float = float(k - 1) * 14.0 * s
				ci.draw_circle(center + Vector2(ox, -8 * s + abs(float(k - 1)) * 5 * s), 9 * s, col("#241c30"))
				ci.draw_circle(center + Vector2(ox - 2.5 * s, -9 * s), 1.3 * s, pc)
				ci.draw_circle(center + Vector2(ox + 2.5 * s, -9 * s), 1.3 * s, pc)
				ci.draw_arc(center + Vector2(ox, -4 * s), 3.5 * s, 0.2, PI - 0.2, 8, col("#0a0710"), max(1.0, 1.4 * s))
			ci.draw_line(center + Vector2(-24 * s, 27 * s), center + Vector2(24 * s, 27 * s), pc, max(1.2, 1.8 * s))
		"hound":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-20 * s, 10 * s), center + Vector2(-10 * s, -18 * s), center + Vector2(12 * s, -22 * s), center + Vector2(25 * s, -4 * s), center + Vector2(14 * s, 4 * s), center + Vector2(16 * s, 24 * s), center + Vector2(2 * s, 24 * s), center + Vector2(-2 * s, 6 * s)]), col("#2a2132"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(7 * s, -21 * s), center + Vector2(14 * s, -34 * s), center + Vector2(17 * s, -19 * s)]), pc)
			ci.draw_circle(center + Vector2(15 * s, -10 * s), 2.0 * s, col("#fff2c4"))
			ci.draw_line(center + Vector2(25 * s, -4 * s), center + Vector2(34 * s, 0), pc, max(1.4, 2.0 * s))
		"widow":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-12 * s, -34 * s), center + Vector2(0, -42 * s), center + Vector2(12 * s, -34 * s), center + Vector2(0, -26 * s)]), pc)
			ci.draw_circle(center + Vector2(0, -10 * s), 17 * s, col("#2a1f34"))
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-34 * s, 32 * s), center + Vector2(-18 * s, 2 * s), center + Vector2(18 * s, 2 * s), center + Vector2(34 * s, 32 * s)]), col("#3a2638"))
			ci.draw_circle(center + Vector2(-6 * s, -10 * s), 2.2 * s, pc)
			ci.draw_circle(center + Vector2(6 * s, -10 * s), 2.2 * s, pc)
			ci.draw_arc(center + Vector2(0, -2 * s), 5 * s, 0.15, PI - 0.15, 10, col("#a92c45"), max(1.0, 1.6 * s))
		"serpent":
			var pts := PackedVector2Array([center + Vector2(-28 * s, 26 * s), center + Vector2(-15 * s, 13 * s), center + Vector2(-2 * s, 24 * s), center + Vector2(14 * s, 10 * s), center + Vector2(4 * s, -8 * s), center + Vector2(-4 * s, -24 * s), center + Vector2(10 * s, -30 * s)])
			ci.draw_polyline(pts, pc, max(4.0, 7.0 * s), true)
			ci.draw_circle(center + Vector2(10 * s, -30 * s), 7 * s, col("#2a1f34"))
			ci.draw_circle(center + Vector2(12 * s, -32 * s), 1.8 * s, col("#fff2c4"))
			crown(ci, center + Vector2(10 * s, -39 * s), 0.4 * s, pc)
		"courtier":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-24 * s, 34 * s), center + Vector2(-13 * s, -4 * s), center + Vector2(0, -32 * s), center + Vector2(13 * s, -4 * s), center + Vector2(24 * s, 34 * s)]), col("#2a243d"))
			ci.draw_circle(center + Vector2(0, -12 * s), 12 * s, col("#0d0a15"))
			ci.draw_circle(center + Vector2(-4 * s, -13 * s), 1.8 * s, pc)
			ci.draw_circle(center + Vector2(4 * s, -13 * s), 1.8 * s, pc)
			ci.draw_line(center + Vector2(-13 * s, 4 * s), center + Vector2(13 * s, 4 * s), pc, max(1.2, 1.8 * s))
		"clock":
			ci.draw_arc(center + Vector2(0, 0), 25 * s, 0, TAU, 32, pc, max(2.2, 3.4 * s), true)
			for k in range(8):
				var a: float = float(k) * TAU / 8.0 + t * 0.2
				ci.draw_line(center + Vector2.from_angle(a) * 20 * s, center + Vector2.from_angle(a) * 30 * s, pc, max(1.4, 2.0 * s), true)
			ci.draw_line(center, center + Vector2.from_angle(t * 0.4) * 16 * s, col("#fff2c4"), max(1.8, 2.6 * s), true)
			ci.draw_line(center, center + Vector2.from_angle(t * 0.4 + 1.7) * 11 * s, col("#fff2c4"), max(1.4, 2.0 * s), true)
			ci.draw_circle(center, 4 * s, col("#ff5d73"))
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-30 * s, 34 * s), center + Vector2(-18 * s, 2 * s), center + Vector2(0, -16 * s), center + Vector2(18 * s, 2 * s), center + Vector2(30 * s, 34 * s)]), col("#241b35"))
			crown(ci, center + Vector2(0, -30 * s), 1.25 * s, pc, true)
			ci.draw_circle(center + Vector2(-7 * s, -2 * s), 2.6 * s, col("#fff2c4"))
			ci.draw_circle(center + Vector2(7 * s, -2 * s), 2.6 * s, col("#fff2c4"))
			ci.draw_arc(center + Vector2(0, 8 * s), 8 * s, 0.15, PI - 0.15, 12, col(pc, 0.8), max(1.2, 2.0 * s))
		_:
			ci.draw_circle(center, 22 * s, col("#2a2033"))
			ci.draw_circle(center + Vector2(-7 * s, -4 * s), 2.2 * s, col("#fff2c4"))
			ci.draw_circle(center + Vector2(7 * s, -4 * s), 2.2 * s, col("#fff2c4"))


static func draw_button(ci: CanvasItem, rect: Rect2, label: String, style: String = "ghost", pressed: bool = false, font_size: int = 13) -> void:
	var bg: Color
	var border: Color
	var fg: Color
	match style:
		"primary":
			bg = col("#ffc857") if not pressed else col("#ffb347")
			border = col("#fff2c4", 0.9)
			fg = Color("#1a1208")
		"danger":
			bg = col("#3a1520") if not pressed else col("#54202b")
			border = col("#ff5d73", 0.78)
			fg = col("#ffd9dc")
		"goldline":
			bg = col("#1f1812") if not pressed else col("#302316")
			border = col("#ffc857", 0.8)
			fg = col("#ffe4a3")
		"teal":
			bg = col("#123033") if not pressed else col("#1a464a")
			border = col("#4fd1c5", 0.75)
			fg = col("#d9fffb")
		_:
			bg = col("#191326", 0.94) if not pressed else col("#2a213f")
			border = col("#72648f", 0.55)
			fg = col("#f3e6cc")
	panel(ci, rect, bg, 9, border, 1, style == "primary")
	text(ci, "bold", Vector2(rect.position.x, rect.position.y + (rect.size.y - float(font_size) * 1.25) * 0.5), label, font_size, fg, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


static func draw_card(ci: CanvasItem, rect: Rect2, title: String, desc: String, palette: Color, icon_kind: String, selected: bool = false, disabled: bool = false) -> void:
	panel(ci, rect, col("#1a1329", 0.96), 12, col(palette, 0.8 if selected else 0.34), 2 if selected else 1, selected)
	panel(ci, Rect2(rect.position + Vector2(0, 0), Vector2(rect.size.x, 62)), col(palette, 0.10), 12, Color.TRANSPARENT, 0, false)
	relic_icon(ci, rect.position + Vector2(rect.size.x * 0.5, 36), 24, icon_kind, palette if not disabled else col("#6a6474"))
	text(ci, "bold", Vector2(rect.position.x, rect.position.y + 68), title.to_upper(), 11, (C_IVORY if not disabled else C_MUTED), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	var y: float = rect.position.y + 86
	var lines := wrap_lines("regular", desc, 9, rect.size.x - 20)
	for line in lines.slice(0, 4):
		text(ci, "regular", Vector2(rect.position.x + 10, y), String(line), 9, col("#c9bda8" if not disabled else "#7a7482"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 20)
		y += 12


static func _ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(28):
		var a: float = float(i) / 28.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, color)


static func draw_backdrop(ci: CanvasItem, size: Vector2, t: float, accent: Color = Color("#ffc857"), dim: bool = false) -> void:
	gradient_rect(ci, Rect2(Vector2.ZERO, size), col("#130d22"), col("#07050d"))
	# warm glow and cool corner
	glow(ci, Vector2(size.x * 0.5, size.y * 0.25), size.x * 0.95, accent, 0.13 if not dim else 0.07, 5)
	glow(ci, Vector2(0, size.y), size.x * 0.7, col("#4fd1c5"), 0.05, 3)
	# floating dust/embers
	for i in range(26):
		var fi := float(i)
		var x: float = fmod(fi * 73.3 + t * (5.0 + fmod(fi, 4.0)) * (1.0 if not dim else 0.3), size.x)
		var y: float = fmod(size.y - fi * 41.7 - t * (9.0 + fmod(fi, 3.0)) * (1.0 if not dim else 0.3), size.y)
		var r: float = 0.8 + fmod(fi, 3.0) * 0.5
		ci.draw_circle(Vector2(x, y), r, col(accent if i % 3 == 0 else "#f3e6cc", 0.14 if not dim else 0.07))
	# subtle vignette bars
	gradient_rect(ci, Rect2(0, 0, size.x, 70), col("#05030a", 0.55), col("#05030a", 0.0))
	gradient_rect(ci, Rect2(0, size.y - 80, size.x, 80), col("#05030a", 0.0), col("#05030a", 0.62))


static func header(ci: CanvasItem, stage_x: float, y: float, title: String, subtitle: String = "", accent: Color = Color("#ffc857")) -> void:
	text_shadow(ci, "bold", Vector2(stage_x, y), title, 22, C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 360)
	if subtitle != "":
		text(ci, "semibold", Vector2(stage_x, y + 29), subtitle, 10, accent, HORIZONTAL_ALIGNMENT_CENTER, 360)
	ci.draw_line(Vector2(stage_x + 150, y + 46), Vector2(stage_x + 210, y + 46), col(accent, 0.65), 1)
	diamond(ci, Vector2(stage_x + 180, y + 46), 3.5, accent)


static func top_bar(ci: CanvasItem, stage_x: float, y: float, title: String, right: String = "", accent: Color = Color("#ffc857")) -> void:
	text(ci, "bold", Vector2(stage_x + 16, y), title, 11, C_IVORY)
	if right != "":
		text(ci, "semibold", Vector2(stage_x + 180, y + 1), right, 10, accent, HORIZONTAL_ALIGNMENT_RIGHT, 164)
	ci.draw_line(Vector2(stage_x + 16, y + 22), Vector2(stage_x + 344, y + 22), col("#f3e6cc", 0.12), 1)


static func hp_bar(ci: CanvasItem, rect: Rect2, value: float, max_value: float, color: Color, label: String = "", show_text: bool = true) -> void:
	panel(ci, rect, col("#0b0813", 0.9), int(rect.size.y * 0.5), col("#4a3f5e", 0.5), 1)
	var frac: float = clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	var inner := Rect2(rect.position + Vector2(2, 2), Vector2(max(0, (rect.size.x - 4) * frac), rect.size.y - 4))
	if inner.size.x > 1:
		panel(ci, inner, color, int(inner.size.y * 0.5), Color.TRANSPARENT, 0, false)
		panel(ci, Rect2(inner.position, Vector2(inner.size.x, max(1.0, inner.size.y * 0.38))), col("#ffffff", 0.18), int(inner.size.y * 0.5), Color.TRANSPARENT, 0, false)
	if show_text:
		var txt := label
		if txt == "":
			txt = "%d / %d" % [int(round(value)), int(round(max_value))]
		text(ci, "bold", Vector2(rect.position.x, rect.position.y + (rect.size.y - 13.0) * 0.5 - 0.5), txt, 11, col("#ffffff"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
