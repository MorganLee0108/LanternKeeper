class_name SaveScreen
extends Node2D
## 저장/불러오기. load_mode 이면 자동 저장 칸도 고를 수 있다.

var load_mode := false
var i := 1
var info: Array = []
var st: Array = []        # G.slot_state
var msg := ""

func run(_m) -> Variant:
	_read()
	if load_mode: i = maxi(0, G.latest_slot())
	while true:
		await get_tree().process_frame
		if G.nav("up"): i = maxi(0 if load_mode else 1, i - 1); Snd.sfx("move"); msg = ""
		elif G.nav("down"): i = mini(3, i + 1); Snd.sfx("move"); msg = ""
		elif G.hit("back"):
			Snd.sfx("back")
			return -1
		elif G.hit("ok"):
			if load_mode:
				if info[i].is_empty():
					Snd.sfx("deny")
					if st[i] == "bad": msg = "이 기록은 읽을 수 없습니다."
				elif G.load_game(i):
					Snd.sfx("save")
					return i
				else:
					Snd.sfx("deny")
					msg = "이 기록은 불러올 수 없습니다."
			elif st[i] != "" and msg != "한 번 더 누르면 덮어씁니다.":
				Snd.sfx("open")
				msg = "한 번 더 누르면 덮어씁니다."
			else:
				var ok := G.save_game(i)
				Snd.sfx("save" if ok else "deny")
				msg = "저장했습니다." if ok else "저장하지 못했습니다. 디스크 공간을 확인해 주세요."
				_read()
	return -1

func _read() -> void:
	info = []
	st = []
	for k in 4:
		info.append(G.peek(k))
		st.append(G.slot_state(k))

func _process(_dt: float) -> void: queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.07, 0.9))
	UI.text(self, Vector2(0, 12), "이어하기" if load_mode else "저장", UI.GOLD, 1, 480, UI.big())
	for k in 4:
		var y := 36 + k * 50
		var d: Dictionary = info[k]
		UI.panel(self, Rect2(60, y, 360, 46), 0.94, k == i)
		if k == i: UI.cursor(self, Rect2(65, y + 5, 350, 36))
		var dim := k == 0 and not load_mode
		UI.text(self, Vector2(76, y + 8), "자동 저장" if k == 0 else "기록 %d" % k, UI.DIM if dim else UI.GOLD, 0, 0, UI.bold())
		if d.is_empty():
			UI.text(self, Vector2(76, y + 25), "읽을 수 없는 기록" if st[k] == "bad" else "비어 있음", UI.RED if st[k] == "bad" else UI.DIM)
			continue
		if st[k] == "old": UI.text(self, Vector2(140, y + 9), "바로 앞 기록으로 되살렸습니다", UI.RED, 0, 0, UI.small())
		UI.text(self, Vector2(76, y + 25), "%s  ·  Lv %d  ·  %s" % [d.get("place", ""), int(d.party[0].lv), G.time_str(d.get("time", 0.0))], UI.DIM if dim else UI.INK)
		for n in d.party.size():
			if DB.HEROES.has(d.party[n].id): draw_texture_rect_region(DB.chsheet(DB.HEROES[d.party[n].id].spr), Rect2(300 + n * 28, y + 8, 32, 32), Rect2(0, 0, 16, 16))
	UI.text(self, Vector2(0, 236), msg, UI.GOLD, 1, 480)
	var kh := [["▲▼", "고르기"], ["Z", "이어하기" if load_mode else "저장"], ["X", "뒤로"]]
	UI.keyhint(self, Vector2(roundf(240 - UI.hint_w(kh) / 2), 254), kh)
