class_name Actor
extends Node2D
## 4방향 걷기 캐릭터. position = 발 위치.

const DIRS := [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]

var tex: Texture2D
var dir := 0
var moving := false
var pose := -1          # 4 공격, 5 점프, 6 특수(열: 0 쓰러짐 1 들기)
var pose_col := -1
var anim := 0.0
var emote := -1
var emote_t := 0.0
var alpha := 1.0
var hop := 0.0
var sheet_fw := 16      # 보스: 가로로 긴 대기 애니메이션
var strip := false
var near := false       # 상호작용 가능 표시
var glow := false
var flash := 0.0

func setup(t: Texture2D, fw := 16, is_strip := false) -> Actor:
	tex = t
	sheet_fw = fw
	strip = is_strip
	return self

func _process(dt: float) -> void:
	anim += dt * (1.0 if moving or strip else 0.0)
	if not moving and not strip: anim = 0.0
	if emote_t > 0.0:
		emote_t -= dt
		if emote_t <= 0.0: emote = -1
	flash = maxf(0.0, flash - dt)
	queue_redraw()

func show_emote(n: int, t := 1.2) -> void:
	emote = n
	emote_t = t

func face(p: Vector2) -> void:
	var d := p - position
	if absf(d.x) > absf(d.y): dir = 3 if d.x > 0 else 2
	else: dir = 0 if d.y > 0 else 1

func _draw() -> void:
	if tex == null: return
	var m := Color(1, 1, 1, alpha)
	if flash > 0 and int(flash * 16) % 2 == 0: m.a *= 0.35
	draw_circle(Vector2(0, -1), 5 if not strip else 14, Color(0, 0, 0, 0.25 * alpha))
	var o := Vector2(0, -hop)
	if strip:
		var n := int(tex.get_width() / float(sheet_fw))
		var f := int(anim * 6.0) % n
		var fh := tex.get_height()
		draw_texture_rect_region(tex, Rect2(-sheet_fw / 2.0 + o.x, -fh + 6 + o.y, sheet_fw, fh), Rect2(f * sheet_fw, 0, sheet_fw, fh), m)
	else:
		var row := int(anim * 8.0) % 4
		var col := dir
		if pose >= 0:
			row = pose
			if pose_col >= 0: col = pose_col
		if row * 16 >= tex.get_height(): row = 0
		draw_texture_rect_region(tex, Rect2(-8 + o.x, -15 + o.y, 16, 16), Rect2(col * 16, row * 16, 16, 16), m)
	var top := -31.0 if not strip else -tex.get_height() - 8.0
	if emote >= 0:
		draw_texture(DB.tex("Ui/Emote/emote%d" % emote), Vector2(-7, top + sin(Time.get_ticks_msec() * 0.008)))
	elif near:
		var y := top + 6 + sin(Time.get_ticks_msec() * 0.006) * 1.5
		draw_colored_polygon(PackedVector2Array([Vector2(-4, y), Vector2(4, y), Vector2(0, y + 5)]), Color("1a1420"))
		draw_colored_polygon(PackedVector2Array([Vector2(-2, y + 1), Vector2(2, y + 1), Vector2(0, y + 3.5)]), UI.GOLD)
