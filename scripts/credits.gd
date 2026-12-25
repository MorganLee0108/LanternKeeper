class_name Credits
extends Node2D

var ending := ""
var note := ""
var y := 280.0
const LINES := ["", "", "등불지기", "잊힌 이름의 밤", "", "", "그래픽 · 음악 · 효과음", "Ninja Adventure Asset Pack", "Pixel-Boy  &  AAA", "pixel-boy.itch.io  (CC0)", "", "글꼴", "Galmuri  -  Lee Minseo (quiple)", "SIL Open Font License 1.1", "", "엔진", "Godot Engine  (MIT)", "", "", "기억한 이름들", "%TAGS%", "", "", "누군가의 이름을 불러 준 모든 분께", "감사드립니다", "", ""]

func run(_m) -> Variant:
	var ls := _lines()
	while y > -ls.size() * 20.0 - 40:
		await get_tree().process_frame
		y -= get_process_delta_time() * (90.0 if Input.is_action_pressed("ok") else 24.0)
	while not (G.hit("ok") or G.hit("back")): await get_tree().process_frame
	return null

func _lines() -> Array:
	var out := []
	for l in LINES:
		if l == "%TAGS%":
			for t in G.tags: out.append(DB.TAGS[t][0])
			out.append("한별")
			out.append("해솔")
		else: out.append(l)
	return out

func _process(_dt: float) -> void: queue_redraw()

## 이름 양옆의 작은 등불. 올라오면서 하나씩 켜진다
func _lamp(p: Vector2, on: float) -> void:
	draw_rect(Rect2(p + Vector2(-3, -5), Vector2(7, 10)), Color("4a3f5c"))
	draw_rect(Rect2(p + Vector2(-2, -4), Vector2(5, 8)), Color("191526").lerp(Color("ff9a3c"), on))
	if on <= 0: return
	var f := 1.0 + sin(Time.get_ticks_msec() * 0.008 + p.x + p.y * 0.1) * 0.1
	for r in [13, 9]: draw_circle(p, r * f, Color(1, 0.65, 0.3, 0.13 * on))
	draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 4)), Color(1, 0.95, 0.75, on))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("0a0812"))
	var ls := _lines()
	var first := LINES.find("%TAGS%")
	for i in ls.size():
		var yy := y + i * 20
		if yy > -20 and yy < 280: UI.text(self, Vector2(0, yy), ls[i], UI.GOLD if i in [2, 3] else UI.INK, 1, 480, UI.big() if i in [2, 3] else null)
		if yy > -20 and yy < 280 and i >= first and i < first + G.tags.size() + 2:
			var d := UI.width(ls[i]) / 2 + 18
			var on := clampf((215 - yy) / 30, 0, 1)
			for sx in [-1, 1]: _lamp(Vector2(240 + d * sx, yy + 6).round(), on)
	if y < -ls.size() * 20.0 + 60:
		UI.text(self, Vector2(0, 104), ending, UI.GOLD, 1, 480, UI.big())
		UI.text(self, Vector2(0, 134), note, UI.INK, 1, 480)
		UI.text(self, Vector2(0, 160), "플레이 시간  " + G.time_str(G.playtime), UI.DIM, 1, 480)
		var e: int = G.settings.ends
		UI.text(self, Vector2(0, 178), "본 결말  %d / 2" % ((e & 1) + (e >> 1 & 1)), UI.DIM, 1, 480)
	if y > -ls.size() * 20.0 - 40: _hint([["Z", "누르고 있으면 빨리"]])
	else: _hint([["Z", "제목으로"]])

func _hint(p: Array) -> void: UI.keyhint(self, Vector2(472 - UI.hint_w(p), 254), p)
