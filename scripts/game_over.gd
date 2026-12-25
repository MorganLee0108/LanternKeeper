class_name GameOver
extends Node2D

var i := 0
var t := 0.0
var opts: Array = []        # [이름, 글자, 설명]

func _ready() -> void:
	opts = [["retry", "다시 도전한다", "모두 회복한 채 전투 직전부터 다시 시작합니다."]]
	var d: int = G.settings.diff
	if d > 0: opts.append(["lower", "난이도를 낮춰 도전한다 (%s)" % ["이야기", "보통"][d - 1], "낮춘 난이도는 계속 유지됩니다. 메뉴의 설정에서 되돌릴 수 있습니다."])
	opts.append(["title", "제목으로", "저장하지 않은 진행은 사라집니다."])

## "retry" / "lower" / "title"
func run(_m) -> Variant:
	while true:
		await get_tree().process_frame
		if G.bot: return "retry"
		if t < 0.8: continue
		if G.nav("up"): i = posmod(i - 1, opts.size()); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 1, opts.size()); Snd.sfx("move")
		elif G.hit("ok"):
			Snd.sfx("ok")
			if opts[i][0] == "lower":
				G.settings.diff = maxi(0, G.settings.diff - 1)
				G.save_settings()
			return opts[i][0]
	return "retry"

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _draw() -> void:
	var al := clampf(t / 0.8, 0, 1)
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.01, 0.05, 0.96))
	UI.text(self, Vector2(0, 70), "등불이 꺼졌다", Color(1, 0.48, 0.4, al), 1, 480, UI.big())
	UI.text(self, Vector2(0, 98), "하지만 누군가 네 이름을 부르고 있다.", Color(0.7, 0.66, 0.76, al), 1, 480)
	for k in opts.size():
		if k == i: UI.cursor(self, Rect2(130, 138 + k * 20, 220, 18))
		UI.text(self, Vector2(130, 141 + k * 20), opts[k][1], Color(0.96, 0.92, 0.84, al), 1, 220)
	UI.text(self, Vector2(0, 208), opts[i][2], Color(1, 0.81, 0.42, al), 1, 480, UI.small())
