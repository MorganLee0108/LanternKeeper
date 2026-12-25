class_name Hud
extends Node2D
## 필드 화면 표시: 지명, 목표, 알림, 획득창, 날씨.

var main
var toasts: Array = []
var get_box: Array = []
var name_t := 0.0
var obj_t := 0.0
var obj_new := 0.0        # 새 목표 강조가 남은 시간
var jingle_at := -9999    # 의뢰음을 낸 때 (목표음과 겹치지 않게)
var get_t := 0.0
const OBJ_NEW := 1.9
var parts: Array = []
var weather := ""
var fog_x := 0.0
var guide: Guide

func enter_map(id: String) -> void:
	name_t = 2.8
	weather = Maps.DATA[id].get("weather", "")
	if weather == "" and G.f("nightfall") and not G.f("dawn") and id in ["yeoul", "forest1", "forest2", "road", "dtown", "stown"]: weather = "fog"
	parts.clear()
	var n: int = {"snow": 70, "sand": 60, "ash": 40, "petal": 40, "fog": 18}.get(weather, 0)
	if weather == "" and id in ["forest1", "forest2", "road", "yeoul"]:
		weather = "leaf"
		n = 9
	for i in n: parts.append([Vector2(randf() * 480, randf() * 270), randf(), randf() * TAU])

func add_toast(s: String, _icon := "", t := 3.4) -> void: toasts.append([s, t, t])
func show_get(icon: String, title: String, desc: String, hot := false) -> void:
	get_box = [icon, title, desc, hot]
	get_t = 0.0

func _process(dt: float) -> void:
	guide.visible = visible
	name_t = maxf(0, name_t - dt)
	get_t += dt
	if main.busy == 0:
		obj_t = maxf(0, obj_t - dt)
		if obj_new == OBJ_NEW and Time.get_ticks_msec() - jingle_at > 1200: Snd.sfx("open", 1.2)
		obj_new = maxf(0, obj_new - dt)
	for t in toasts: t[1] -= dt
	toasts = toasts.filter(func(t): return t[1] > 0)
	fog_x += dt * 9
	var v := {"snow": Vector2(-14, 32), "sand": Vector2(-230, 22), "ash": Vector2(10, 18), "petal": Vector2(-26, 20), "leaf": Vector2(-20, 17), "fog": Vector2(-8, 0)}.get(weather, Vector2.ZERO) as Vector2
	for p in parts:
		p[2] += dt * 2
		p[0] += (v * (0.6 + p[1] * 0.8) + Vector2(sin(p[2]) * 8, 0)) * dt
		p[0].x = fposmod(p[0].x, 490)
		p[0].y = fposmod(p[0].y, 280)
	queue_redraw()

func _weather() -> void:
	match weather:
		"snow":
			for p in parts: draw_rect(Rect2(p[0].round(), Vector2.ONE * (1 if p[1] < 0.6 else 2)), Color(1, 1, 1, 0.55 + p[1] * 0.4))
		"sand":
			draw_rect(Rect2(0, 0, 480, 270), Color(0.95, 0.65, 0.35, 0.07))
			for p in parts: draw_rect(Rect2(p[0].round(), Vector2(5 + p[1] * 9, 1)), Color(1, 0.9, 0.7, 0.28))
		"ash":
			draw_rect(Rect2(0, 0, 480, 270), Color(0.6, 0.15, 0.05, 0.08))
			for p in parts: draw_rect(Rect2(p[0].round(), Vector2.ONE * (1 if p[1] < 0.5 else 2)), Color(1.0, 0.55, 0.25, 0.7) if p[1] > 0.7 else Color(0.6, 0.55, 0.55, 0.7))
		"petal", "leaf":
			var t := DB.tex("FX/Particle/LeafPink" if weather == "petal" else "FX/Particle/Leaf")
			for p in parts: draw_texture_rect_region(t, Rect2(p[0].round(), Vector2(12, 7)), Rect2((int(p[2] * 2) % 6) * 12, 0, 12, 7), Color(1, 1, 1, 0.8))
		"fog":
			var t := DB.tex("FX/Environment/Fog")
			var x := fposmod(fog_x, 960)
			for i in 3: draw_texture_rect(t, Rect2(roundf(x + (i - 1) * 960 - 480), -20, 960, 310), false, Color(0.75, 0.75, 0.95, 0.13))
			draw_rect(Rect2(0, 0, 480, 270), Color(0.45, 0.42, 0.6, 0.10))

func _draw() -> void:
	if main.world == null: return
	_weather()
	if name_t > 0 and main.busy == 0:
		var al := clampf(minf(name_t, 2.8 - name_t) * 3, 0, 1)
		var n: String = Maps.NAMES[G.map_id]
		var w := UI.width(n, UI.big()) + 44
		draw_rect(Rect2((480 - w) / 2, 34, w, 24), Color(0.06, 0.05, 0.1, 0.72 * al))
		draw_rect(Rect2((480 - w) / 2 + 6, 56, w - 12, 1), Color(0.78, 0.6, 0.35, al))
		UI.text(self, Vector2(0, 38), n, Color(0.96, 0.92, 0.84, al), 1, 480, UI.big())
	if G.objective != "" and main.busy == 0:
		var al := 1.0 if obj_t > 0 else 0.85
		var w := UI.width(G.objective, UI.small()) + 24
		var x := 4.0
		if obj_new > 0:      # 새 목표: 왼쪽에서 밀려 들어와 잠시 빛난다
			x -= roundf((w + 8) * pow(1.0 - clampf((OBJ_NEW - obj_new) / 0.4, 0, 1), 3))
			var g := clampf(obj_new * 2.5, 0, 1)
			draw_rect(Rect2(x - 1, 3, w + 2, 17), Color(1, 0.81, 0.42, g))
			draw_rect(Rect2(x, 4, w, 15), Color(0.06, 0.05, 0.1, 1))
		else: draw_rect(Rect2(x, 4, w, 15), Color(0.06, 0.05, 0.1, 0.8))
		draw_rect(Rect2(x, 4, 2, 15), Color(1, 0.8, 0.42, al))
		UI.text(self, Vector2(x + 7, 6), "◆ " + G.objective, UI.GOLD if obj_new > 0 else Color(0.96, 0.92, 0.84, al), 0, 0, UI.small())
	var y := 64
	for t in toasts:
		var al := clampf(minf(t[1] * 3, (t[2] - t[1]) * 5), 0, 1)
		var s := UI.keys(t[0])
		var w := UI.width(s) + 18
		draw_rect(Rect2(476 - w, y, w, 18), Color(0.1, 0.08, 0.15, 0.85 * al))
		draw_rect(Rect2(474, y, 2, 18), Color(1, 0.8, 0.42, al))
		UI.text(self, Vector2(476 - w + 7, y + 3), s, Color(0.96, 0.92, 0.84, al))
		y += 21
	if get_box.size():
		var ls := UI.wrap(get_box[2], 230) if get_box[2] != "" else PackedStringArray()
		var h := 36 + ls.size() * 15
		var hot: bool = get_box.size() > 3 and get_box[3]
		var k := clampf(get_t / 0.12, 0.15, 1)      # 가운데에서 펼쳐진다
		UI.panel(self, Rect2(105, roundf(84 + h * (1 - k) / 2), 270, roundf(h * k)), 0.94, hot)
		if k < 1: return
		UI.text(self, Vector2(265, 96), "획득", UI.GOLD if hot else UI.DIM, 2, 100, UI.small())
		if get_t > 0.27:
			var ay := 84 + h - 10 + sin(Time.get_ticks_msec() * 0.007) * 1.5
			draw_colored_polygon(PackedVector2Array([Vector2(358, ay), Vector2(366, ay), Vector2(362, ay + 5)]), UI.GOLD)
		UI.icon(self, get_box[0], Rect2(116, 92, 20, 20))
		UI.text(self, Vector2(142, 95), get_box[1], UI.GOLD, 0, 0, UI.bold())
		for i in ls.size(): UI.text(self, Vector2(118, 115 + i * 15), ls[i])
