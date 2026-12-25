class_name GameOver
extends Node2D

var i := 0
var t := 0.0

func run(_m) -> Variant:
	while true:
		await get_tree().process_frame
		if G.bot: return "retry"
		if t < 0.8: continue
		if G.nav("up"): i = posmod(i - 1, 3); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 1, 3); Snd.sfx("move")
		elif G.hit("ok"):
			Snd.sfx("ok")
			if i == 1:
				G.settings.diff = maxi(0, G.settings.diff - 1)
				G.save_settings()
			return ["retry", "retry", "title"][i]
	return "retry"

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _draw() -> void:
	var al := clampf(t / 0.8, 0, 1)
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.01, 0.05, 0.96))
	UI.text(self, Vector2(0, 70), "등불이 꺼졌다", Color(1, 0.48, 0.4, al), 1, 480, UI.big())
	UI.text(self, Vector2(0, 98), "하지만 누군가 네 이름을 부르고 있다.", Color(0.7, 0.66, 0.76, al), 1, 480)
	var o := ["다시 도전한다", "난이도를 낮춰 도전한다" if G.settings.diff > 0 else "다시 도전한다 (이야기 난이도)", "제목으로"]
	for k in 3:
		if k == i: UI.cursor(self, Rect2(150, 138 + k * 20, 180, 18))
		UI.text(self, Vector2(150, 141 + k * 20), o[k], Color(0.96, 0.92, 0.84, al), 1, 180)
