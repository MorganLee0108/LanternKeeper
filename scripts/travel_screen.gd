class_name TravelScreen
extends Node2D
## 밝힌 등불 사이의 빠른 이동.

var list: Array = []
var i := 0
var goal := ""      # 다음 이야기에 가장 가까운 등불

func run(_m) -> Variant:
	list = Maps.LAMP_ORDER.filter(func(x): return x in G.lamps)
	i = maxi(0, list.find(G.map_id))
	goal = Guide.goal_lamp()
	while true:
		await get_tree().process_frame
		if G.nav("up"): i = posmod(i - 1, list.size()); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 1, list.size()); Snd.sfx("move")
		elif G.hit("back"): Snd.sfx("back"); return ""
		elif G.hit("ok"):
			if list[i] == G.map_id: Snd.sfx("deny")
			else:
				Snd.sfx("ok")
				return list[i]
	return ""

func _process(_dt: float) -> void: queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.07, 0.7))
	UI.panel(self, Rect2(140, 14, 200, 242))
	UI.text(self, Vector2(140, 22), "등불 이동", UI.GOLD, 1, 200, UI.big())
	var top := clampi(i - 5, 0, maxi(0, list.size() - 11))
	UI.more(self, 330, 46, 235, top, 11, list.size())
	for k in range(top, mini(list.size(), top + 11)):
		var y := 46 + (k - top) * 17
		if k == i: UI.cursor(self, Rect2(146, y - 2, 188, 17))
		UI.text(self, Vector2(164, y), Maps.NAMES[list[k]])
		if list[k] == goal: Guide.paint(self, Vector2(155, y + 13), "!", Guide.MAIN, false)
		if list[k] == G.map_id: UI.text(self, Vector2(160, y + 1), "현재 위치", UI.DIM, 2, 166, UI.small())
	var kh := [["Z", "이동"], ["X", "취소"]]
	UI.keyhint(self, Vector2(roundf(240 - UI.hint_w(kh) / 2), 240), kh)
