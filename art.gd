extends Control

const INK := Color("#0b2520")
const PAPER := Color("#fff2d4")
const GOLD := Color("#ffca70")
const MINT := Color("#a4d9b8")
const RED := Color("#ec5d50")
const MATCH_ROW_HEIGHT := 43
const MATCH_CARD_HEADER := 190
const FONT := preload("res://display.ttf")

var elapsed := 0.0
var opening := 0.0
var burst := -1.0
var reveal := false
var card := false
var recipient := ""
var giver := ""
var match_givers := PackedStringArray()
var match_recipients: Array[int] = []

func _process(delta: float) -> void:
	if card:
		return
	elapsed += delta
	if burst >= 0:
		burst += delta
	queue_redraw()

func poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points.map(func(p): return Vector2(p[0], p[1]))), color)

func sparkle(at: Vector2, radius: float, color: Color) -> void:
	draw_set_transform(at)
	poly([[0,-radius],[radius*.23,-radius*.23],[radius,0],[radius*.23,radius*.23],
		[0,radius],[-radius*.23,radius*.23],[-radius,0],[-radius*.23,-radius*.23]], color)

func gift(at: Vector2, scale_factor: float, angle: float, lift: float) -> void:
	draw_set_transform(at, angle, Vector2.ONE * scale_factor)
	draw_circle(Vector2(0, 94), 95, Color("#123730"))
	draw_rect(Rect2(-104,-56,208,154), INK)
	draw_rect(Rect2(-100,-61,200,151), RED)
	draw_rect(Rect2(-100,-61,200,23), Color("#bb3e3b"))
	draw_rect(Rect2(55,-61,45,151), Color("#d34a43"))
	for x in [-78,-48,47,77]:
		for y in [-20,12,45,74]:
			draw_circle(Vector2(x,y), 2.5, Color("#ffa388"))
	draw_rect(Rect2(-16,-61,32,151), GOLD)
	draw_rect(Rect2(7,-61,9,151), Color("#e6a649"))
	draw_set_transform(at + Vector2(0, -lift * scale_factor), angle - lift * .002, Vector2.ONE * scale_factor)
	draw_arc(Vector2(-28,-93), 27, 0, TAU, 32, GOLD, 8, true)
	draw_arc(Vector2(28,-93), 27, 0, TAU, 32, GOLD, 8, true)
	draw_rect(Rect2(-113,-81,226,35), INK)
	draw_rect(Rect2(-110,-85,220,32), Color("#fa7964"))
	draw_rect(Rect2(-17,-85,34,32), GOLD)
	draw_line(Vector2(-107,-82),Vector2(107,-82),Color("#ffad90"),2,true)

func fitted_font_size(value: String, font_size: int, max_width: float) -> int:
	while font_size > 8 and FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	return font_size

func centered(value: String, top: float, font_size: int, color: Color) -> void:
	var actual_size := fitted_font_size(value, font_size, size.x - 100)
	var width := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, actual_size).x
	draw_string(FONT, Vector2((size.x - width) * .5, top + FONT.get_ascent(actual_size)),
		value, HORIZONTAL_ALIGNMENT_LEFT, -1, actual_size, color)

func draw_recipient(center: Vector2) -> void:
	var progress := clampf(burst / .55, 0.0, 1.0)
	var rise := 1.0 - pow(1.0 - progress, 3.0)
	var start := center.y - 12.0
	var target := clampf(center.y - 132.0, 30.0, size.y - 30.0)
	var position_on_stage := Vector2(center.x, lerpf(start, target, rise))
	var font_size := fitted_font_size(recipient, 44 if size.y >= 240 else 30, size.x - 56)
	var text_size := FONT.get_string_size(recipient, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var tag_size := text_size + Vector2(38, 12)
	var tag := Rect2(-tag_size * .5, tag_size)
	var pop := lerpf(.5, 1.0, rise) + .13 * sin(progress * PI)
	draw_set_transform(position_on_stage, -.14 * sin(progress * TAU), Vector2.ONE * pop)
	draw_rect(Rect2(tag.position + Vector2(0, 4), tag.size), INK)
	draw_rect(tag, INK)
	draw_rect(tag, GOLD, false, 2)
	draw_string(FONT, Vector2(-text_size.x * .5, -text_size.y * .5 + FONT.get_ascent(font_size)),
		recipient, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)

func landscape() -> void:
	for band in range(14):
		var points := PackedVector2Array()
		for i in range(49):
			var t := i / 48.0
			var y := size.y * (.19 + .09 * sin(t * TAU - 1.4)) - band * 2.7
			points.append(Vector2(t * size.x, y + sin(elapsed * .6 + t * TAU) * 4))
		draw_polyline(points, Color(.40,.82,.62,.023 + band * .002), 4, true)
	for layer in range(2):
		var horizon := size.y * (.79 + layer * .10)
		var points := PackedVector2Array([Vector2(0,size.y)])
		for i in range(17):
			var ridge := (.55 + .45 * sin(i*2.5 + layer)) * (17 + 12 * (i % 2))
			points.append(Vector2(size.x * i / 16.0, horizon - ridge))
		points.append(size)
		draw_colored_polygon(points, Color("#173d35") if layer == 0 else Color("#0f2d27"))
	for i in range(15):
		var x := size.x * (i + .3) / 14.8
		var y := size.y * (.92 + .035 * sin(i*1.6))
		var height := float(18 + (i * 19) % 30)
		for tier in range(3):
			var top := y - height + tier * height * .21
			var half_width := height * (.20 + tier * .05)
			poly([[x,top],[x-half_width,top+height*.49],[x+half_width,top+height*.49]], Color("#0b2420"))

func draw_match_card() -> void:
	draw_rect(Rect2(Vector2(22, 22), size - Vector2(44, 44)), GOLD, false, 2)
	gift(Vector2(size.x - 105, 97), .42, -.10, 12)
	for point in [Vector2(size.x - 169, 57), Vector2(size.x - 54, 50), Vector2(size.x - 49, 123)]:
		sparkle(point, 8, GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_string(FONT, Vector2(48, 66), "NORTH POLE POST", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
	draw_string(FONT, Vector2(48, 119), "Christmas Matches", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, PAPER)
	draw_string(FONT, Vector2(58, 172), "GIVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, MINT)
	draw_string(FONT, Vector2(size.x / 2 + 40, 172), "RECIPIENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, MINT)
	var column_width := size.x / 2 - 100
	for i in range(match_givers.size()):
		var top := float(MATCH_CARD_HEADER + MATCH_ROW_HEIGHT * i)
		var fill := Color("#0b2520") if i % 2 == 0 else Color("#174038")
		draw_rect(Rect2(44, top, size.x - 88, MATCH_ROW_HEIGHT), fill)
		var from_name := match_givers[i]
		var to_name := match_givers[match_recipients[i]]
		draw_match_name(from_name, Vector2(58, top), column_width)
		draw_match_name(to_name, Vector2(size.x / 2 + 40, top), column_width)
		draw_string(FONT, Vector2(size.x / 2 - 10, top + 28), "→", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, GOLD)

func draw_match_name(value: String, at: Vector2, column_width: float) -> void:
	var font_size := fitted_font_size(value, 28, column_width)
	at.y += (MATCH_ROW_HEIGHT - FONT.get_height(font_size)) * .5 + FONT.get_ascent(font_size)
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, column_width, font_size, PAPER)

func gift_scale() -> float:
	return clampf(size.y / 365.0, .48, 1.26)

func _draw() -> void:
	var center := size * .5
	draw_rect(Rect2(Vector2.ZERO,size), Color("#12342f"))
	for i in range(9):
		var inset := float(i) * 9.0
		draw_rect(Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2),
			Color(0.025,0.12,0.1,.09), false, 8)
	if not card:
		landscape()
	for i in range(62):
		var x := fposmod(i * 71.381, size.x)
		var y := fposmod(i * 53.157 + elapsed * (8 + i % 5 * 3), size.y)
		draw_circle(Vector2(x,y), 1.3 + i % 3 * .55, Color(.73,.9,.8,.18 + i % 4 * .08))
	if card and not match_givers.is_empty():
		draw_match_card()
		return
	if card:
		draw_rect(Rect2(Vector2(22,22),size - Vector2(44,44)), GOLD, false, 2)
		centered("NORTH POLE POST", 48, 25, GOLD)
		centered("SECRET SANTA DELIVERY", 88, 21, MINT)
		gift(Vector2(center.x, 225), .70, -.08, 19)
		draw_set_transform(Vector2.ZERO)
		centered(giver + ", you're shopping for", 325, 23, MINT)
		centered(recipient, 363, 62, PAPER)
		centered("Keep it under wraps!", 460, 22, GOLD)
		return
	var radius := minf(size.x * .32, size.y * .40)
	for i in range(4):
		draw_arc(center, radius - i * 15, 0, TAU, 90, Color(.58,.83,.69,.12 - i*.018), 1.5, true)
	for i in range(10):
		var angle := TAU * i / 10.0 + .18
		var at := center + Vector2.from_angle(angle) * (radius + 8 + i % 3 * 10)
		sparkle(at, 4 + 4 * absf(sin(elapsed * 1.8 + i)), GOLD if i % 3 == 0 else MINT)
	var scale_factor := gift_scale()
	var bob := sin(elapsed * 2.5) * 6
	gift(center + Vector2(0,bob + 10), scale_factor, sin(elapsed * 1.75) * .045 + sin(elapsed*52) * opening * .17, 38.0 if reveal else 0.0)
	if burst >= 0 and burst < 1.8:
		for i in range(64):
			var velocity := Vector2.from_angle(TAU * i / 64) * (80 + i % 11 * 26)
			var at := center + velocity * burst + Vector2(0, 110 * burst * burst)
			draw_set_transform(at, i + 8 * burst)
			var color: Color = [GOLD, MINT, RED, PAPER][i % 4]
			color.a = 1.0 - burst / 1.8
			draw_rect(Rect2(-3,-5,6,10), color)
	if reveal and not recipient.is_empty():
		draw_recipient(center)
	draw_set_transform(Vector2.ZERO)
