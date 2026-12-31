class_name UI
## 픽셀 UI 그리기 도구 모음. 모든 화면이 같은 모양을 쓰도록 한다.

const W := 480
const H := 270
const INK := Color("f4ead5")
const DIM := Color("9a93a6")
const GOLD := Color("ffcf6b")
const RED := Color("ff7b6b")
const GREEN := Color("8fe39a")
const BLUE := Color("7fc4ff")
const BG := Color("191526")
const BG2 := Color("262038")
const LINE := Color("c79a5a")
const LINE_D := Color("6b4a3a")

static var _f: FontFile
static var _fb: FontFile
static var _fs: FontFile
static var _ft: FontFile

static func _load(p: String) -> FontFile:
	var f: FontFile = load("res://assets/font/%s.ttf" % p)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f

static func font() -> FontFile:
	if _f == null: _f = _load("Galmuri11")
	return _f
static func bold() -> FontFile:
	if _fb == null: _fb = _load("Galmuri11-Bold")
	return _fb
static func small() -> FontFile:
	if _fs == null: _fs = _load("Galmuri9")
	return _fs
static func big() -> FontFile:
	if _ft == null: _ft = _load("Galmuri14")
	return _ft

## 글자 출력. pos 는 왼쪽 위 기준.
static func text(c: CanvasItem, pos: Vector2, s: String, col := INK, align := 0, w := 0.0, fnt: FontFile = null, shadow := true) -> void:
	var f := font() if fnt == null else fnt
	var sz := size_of(f)
	var y := pos.y + (sz - 2 if sz < 15 else 13)
	var x := pos.x
	if align != 0:
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		x += (w - tw) * (0.5 if align == 1 else 1.0)
	var p := Vector2(x, y).round()
	if shadow: c.draw_string(f, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.75 * col.a))
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

static func size_of(f: FontFile) -> int:
	if f == _ft: return 15
	if f == _fs: return 10
	return 12

static func width(s: String, f: FontFile = null) -> float:
	var ff := font() if f == null else f
	return ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of(ff)).x

## 어절 단위 줄바꿈 (긴 어절은 글자 단위)
static func wrap(s: String, w: float, f: FontFile = null) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if width(t, f) <= w:
				line = t
				continue
			if line != "": out.append(line)
			line = ""
			for ch in word:
				if width(line + ch, f) > w:
					out.append(line)
					line = ""
				line += ch
		out.append(line)
	return out

static func panel(c: CanvasItem, r: Rect2, alpha := 0.94, hot := false) -> void:
	var b := BG
	b.a = alpha
	c.draw_rect(Rect2(r.position + Vector2(2, 1), r.size - Vector2(4, 2)), b)
	c.draw_rect(Rect2(r.position + Vector2(1, 2), r.size - Vector2(2, 4)), b)
	var l := GOLD if hot else LINE
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	# 바깥 테두리
	for q in [Rect2(x + 3, y, w - 6, 1), Rect2(x + 3, y + h - 1, w - 6, 1), Rect2(x, y + 3, 1, h - 6), Rect2(x + w - 1, y + 3, 1, h - 6),
			Rect2(x + 1, y + 1, 2, 1), Rect2(x + 1, y + 2, 1, 1), Rect2(x + w - 3, y + 1, 2, 1), Rect2(x + w - 2, y + 2, 1, 1),
			Rect2(x + 1, y + h - 2, 2, 1), Rect2(x + 1, y + h - 3, 1, 1), Rect2(x + w - 3, y + h - 2, 2, 1), Rect2(x + w - 2, y + h - 3, 1, 1)]:
		c.draw_rect(q, l)
	var d := LINE_D
	d.a = 0.7
	c.draw_rect(Rect2(x + 4, y + 2, w - 8, 1), d)
	c.draw_rect(Rect2(x + 4, y + h - 3, w - 8, 1), d)

static func cursor(c: CanvasItem, r: Rect2) -> void:
	var t := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	c.draw_rect(r, Color(1.0, 0.72, 0.3, 0.16 + 0.12 * t))
	c.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), GOLD)

static func bar(c: CanvasItem, r: Rect2, v: float, col: Color, ghost := -1.0) -> void:
	c.draw_rect(r.grow(1), Color(0, 0, 0, 0.85))
	c.draw_rect(r, Color("3a3148"))
	if ghost > v: c.draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * clampf(ghost, 0, 1)), r.size.y)), Color("f0e6c8"))
	var w := roundf(r.size.x * clampf(v, 0, 1))
	if v > 0 and w < 1: w = 1
	c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col)
	c.draw_rect(Rect2(r.position, Vector2(w, 1)), col.lightened(0.35))

static func hp_col(v: float) -> Color: return Color("6fd67c") if v > 0.5 else (Color("f2c14e") if v > 0.25 else Color("ee5d50"))

## 아이콘을 box 안 가운데에 정수 배율로 그린다.
static func icon(c: CanvasItem, path: String, box: Rect2, mod := Color.WHITE) -> void:
	var t := DB.tex(path)
	if t == null: return
	var s := t.get_size()
	var src := Rect2(Vector2.ZERO, s)
	var k := minf(1.0, minf(box.size.x / s.x, box.size.y / s.y))
	if s.x == 24 and box.size.x < 24:      # 24px 아이콘은 가운데 16px 만 사용
		src = Rect2(4, 4, 16, 16)
		s = Vector2(16, 16)
		k = 1.0
	var d := (s * k).round()
	c.draw_texture_rect_region(t, Rect2((box.position + (box.size - d) / 2).round(), d), src, mod)

static func elem(c: CanvasItem, e: String, p: Vector2, known := true) -> void:
	c.draw_rect(Rect2(p, Vector2(13, 13)), Color(0, 0, 0, 0.8))
	c.draw_rect(Rect2(p + Vector2(1, 1), Vector2(11, 11)), DB.ELEM_COL[e].darkened(0.45) if known else Color("3a3148"))
	if known: text(c, p + Vector2(0, 1), DB.ELEM_NAME[e].substr(0, 1), DB.ELEM_COL[e].lightened(0.3), 1, 13, small(), false)
	else: text(c, p + Vector2(0, 1), "?", DIM, 1, 13, small(), false)

## 글 속의 키 이름을 지금 쓰는 장치에 맞춘다
static func keys(s: String) -> String:
	if G.touch and not G.pad: return s.replace("방향키나 WASD", "방향키").replace("방향키로", "방향 버튼으로").replace("방향키를", "방향 버튼을").replace("방향키", "방향 버튼").replace("Shift", "E").replace("F11", "[ ]")
	if not G.pad: return s
	return s.replace("방향키나 WASD", "스틱이나 십자키").replace("방향키", "스틱").replace("E를", "RB를").replace("X", "B").replace("Z", "A").replace("Shift", "X")

static func hint_w(pairs: Array) -> float:
	var w := -11.0
	for p in pairs: w += width(keys(p[0]), small()) + width(p[1], small()) + 17
	return w

static func keyhint(c: CanvasItem, pos: Vector2, pairs: Array) -> void:
	var x := pos.x
	for q in pairs:
		var p := [keys(q[0]), q[1]]
		var kw := width(p[0], small()) + 6
		c.draw_rect(Rect2(x, pos.y, kw, 12), Color("4a3f5c"))
		c.draw_rect(Rect2(x, pos.y + 11, kw, 1), Color("2a2238"))
		text(c, Vector2(x + 3, pos.y + 1), p[0], INK, 0, 0, small(), false)
		text(c, Vector2(x + kw + 3, pos.y + 1), p[1], DIM, 0, 0, small())
		x += kw + width(p[1], small()) + 11


## 방패 모양 + 숫자. 무너졌으면 주황 '!'
static func shield(c: CanvasItem, p: Vector2, n: int, broken := false) -> void:
	var o := PackedVector2Array([p, p + Vector2(15, 0), p + Vector2(15, 9), p + Vector2(7.5, 15), p + Vector2(0, 9)])
	c.draw_colored_polygon(o, Color("0c0a14"))
	var i := PackedVector2Array([p + Vector2(1, 1), p + Vector2(14, 1), p + Vector2(14, 8.5), p + Vector2(7.5, 13.5), p + Vector2(1, 8.5)])
	c.draw_colored_polygon(i, Color("4f7fc0") if not broken else Color("c8552f"))
	text(c, p + Vector2(0, 2), "!" if broken else str(n), Color.WHITE, 1, 15, small(), false)

## 네 모서리 조준 괄호
static func bracket(c: CanvasItem, r: Rect2, col: Color) -> void:
	for layer in 2:
		var k := Color("120d1c") if layer == 0 else col
		var g := 1.0 if layer == 0 else 0.0
		for sx in 2:
			for sy in 2:
				var q := Vector2(r.position.x if sx == 0 else r.end.x, r.position.y if sy == 0 else r.end.y)
				var dx := 1.0 if sx == 0 else -1.0
				var dy := 1.0 if sy == 0 else -1.0
				c.draw_rect(Rect2(q, Vector2(8 * dx, 2 * dy)).abs().grow(g), k)
				c.draw_rect(Rect2(q, Vector2(2 * dx, 8 * dy)).abs().grow(g), k)

## 목록이 위아래로 더 있으면 화살표로 알린다
static func more(c: CanvasItem, x: float, y0: float, y1: float, top: int, shown: int, total: int) -> void:
	if top > 0: c.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, y0), Vector2(x + 3, y0), Vector2(x, y0 - 5)]), GOLD)
	if top + shown < total: c.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, y1), Vector2(x + 3, y1), Vector2(x, y1 + 5)]), GOLD)
