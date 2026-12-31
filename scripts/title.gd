class_name Title
extends Node2D
## 제목 화면.

var i := 0
var mode := "menu"      # menu / keep / diff / set
var si := 0
var di := 1
var ki := 0              # keep: 하던 이야기를 어떻게 할지
var keep: Array = []     # [[글자, 옮길 칸(0 옮기지 않음, -1 돌아가기)]]
var keep_t := ""
var note := ""
var to_slot := 0
var t := 0.0
var motes: Array = []
var bg: Texture2D
var items: Array = []

func _ready() -> void:
	for k in 46: motes.append([randf() * 480, randf() * 270, randf()])
	_make_bg()

func _make_bg() -> void:
	var im := Image.create_empty(480, 270, false, Image.FORMAT_RGBA8)
	var c0 := Color("0b0a1e")
	var c1 := Color("3a2450")
	var c2 := Color("c0603a")
	for y in 270:
		var k := y / 200.0
		im.fill_rect(Rect2i(0, y, 480, 1), c0.lerp(c1, clampf(k * 1.4, 0, 1)).lerp(c2, clampf((k - 0.62) * 1.5, 0, 0.75)))
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for k in 90:
		var p := Vector2i(r.randi() % 480, r.randi() % 130)
		im.set_pixel(p.x, p.y, Color(1, 0.95, 0.85, 0.3 + r.randf() * 0.6))
	# 산과 숲 실루엣
	for layer in 2:
		var base := [168, 200][layer] as int
		var col := [Color("2a1c40"), Color("171128")][layer] as Color
		for x in 480:
			var h := base + sin(x * 0.013 + layer * 2.1) * 20 + sin(x * 0.041 + layer) * 7
			im.fill_rect(Rect2i(x, int(h), 1, 270 - int(h)), col)
	var x := -20
	while x < 480:
		var p: Array = MapB.PROPS[["big_p", "tree_p", "big_g"][r.randi() % 3]]
		var src := MapB.img(p[0]).get_region(Rect2i(p[1] * 16, p[2] * 16, p[3] * 16, p[4] * 16))
		src.resize(src.get_width() * 2, src.get_height() * 2, Image.INTERPOLATE_NEAREST)
		for yy in src.get_height():
			for xx in src.get_width():
				if src.get_pixel(xx, yy).a > 0.1: src.set_pixel(xx, yy, Color("0b0815"))
		if x < 150 or x > 290: im.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, 246 - src.get_height()))
		x += int(src.get_width() * 0.7)
	im.fill_rect(Rect2i(0, 240, 480, 30), Color("0b0815"))
	bg = ImageTexture.create_from_image(im)

func run(m) -> Dictionary:
	var has := range(4).any(func(k): return G.slot_state(k) != "")      # 읽을 수 없는 기록도 있다고 알려야 한다
	items = [["이어하기", "load"], ["새 이야기", "new"]] if has else [["새 이야기", "new"]]
	items.append(["설정", "set"])
	if not OS.has_feature("web"): items.append(["끝내기", "quit"])      # 브라우저에서 끝내면 화면이 멈춘 채 남는다
	while true:
		await get_tree().process_frame
		match mode:
			"menu":
				if G.nav("up"): i = posmod(i - 1, items.size()); Snd.sfx("move")
				elif G.nav("down"): i = posmod(i + 1, items.size()); Snd.sfx("move")
				elif G.hit("ok"):
					Snd.sfx("ok")
					match items[i][1]:
						"load":
							var s := SaveScreen.new()
							s.load_mode = true
							var r = await m.open_screen(s)
							if r >= 0: return {"act": "load"}
						"new":
							to_slot = 0
							if G.auto_at_risk(): _ask_keep()
							else: _ask_diff()
						"set": mode = "set"; si = 0
						"quit": get_tree().quit()
			"keep":
				if G.nav("up"): ki = posmod(ki - 1, keep.size()); Snd.sfx("move")
				elif G.nav("down"): ki = posmod(ki + 1, keep.size()); Snd.sfx("move")
				elif G.hit("back"): mode = "menu"; Snd.sfx("back")
				elif G.hit("ok"):
					to_slot = keep[ki][1]
					if to_slot < 0: mode = "menu"; Snd.sfx("back")
					else: _ask_diff(); Snd.sfx("ok")
			"diff":
				if G.nav("up"): di = posmod(di - 1, 3); Snd.sfx("move")
				elif G.nav("down"): di = posmod(di + 1, 3); Snd.sfx("move")
				elif G.hit("back"): mode = "menu"; Snd.sfx("back")
				elif G.hit("ok"):
					# 실제로 옮기는 것은 난이도까지 고른 뒤: 도중에 그만두면 아무것도 바뀌지 않는다
					if to_slot > 0 and not G.keep_auto(to_slot):
						Snd.sfx("deny")
						_ask_keep()
						note = "옮기지 못했습니다. 디스크 공간을 확인해 주세요."
						continue
					Snd.sfx("save")
					return {"act": "new", "diff": di}
			"set":
				if G.nav("up"): si = posmod(si - 1, MenuScreen.SET.size()); Snd.sfx("move")
				elif G.nav("down"): si = posmod(si + 1, MenuScreen.SET.size()); Snd.sfx("move")
				elif G.nav("left"): MenuScreen.set_change(MenuScreen.SET[si][0], -1)
				elif G.nav("right") or G.hit("ok"): MenuScreen.set_change(MenuScreen.SET[si][0], 1)
				elif G.hit("back"):
					mode = "menu"
					G.save_settings()
					Snd.sfx("back")
	return {}

func _ask_diff() -> void:
	mode = "diff"
	di = G.settings.diff

func _ask_keep() -> void:
	mode = "keep"
	note = ""
	var d := G.peek(0)
	var n := G.free_slot() if not d.is_empty() else 0
	keep = [["옮기지 않고 시작", 0], ["돌아가기", -1]]
	if n > 0: keep.push_front(["기록 %d에 옮겨 두고 시작" % n, n])
	ki = 0 if n > 0 else 1      # 옮길 수 없을 때는 잃지 않는 쪽이 기본
	keep_t = "%s · Lv %d · %s" % [d.get("place", ""), int(d.party[0].lv), G.time_str(d.get("time", 0.0))] if not d.is_empty() else "읽을 수 없는 기록"

func _process(dt: float) -> void:
	t += dt
	for p in motes:
		p[1] -= dt * (6 + p[2] * 14)
		p[0] += sin(t + p[2] * 20) * dt * 6
		if p[1] < -4:
			p[1] = 274
			p[0] = randf() * 480
	queue_redraw()

func _draw() -> void:
	draw_texture(bg, Vector2.ZERO)
	var fl := 1.0 + sin(t * 5.0) * 0.04 + sin(t * 11.0) * 0.03
	for k in 5: draw_circle(Vector2(240, 208), (90 - k * 16) * fl, Color(1, 0.62, 0.25, 0.055))
	for p in motes: draw_rect(Rect2(roundf(p[0]), roundf(p[1]), 1 if p[2] < 0.6 else 2, 1 if p[2] < 0.6 else 2), Color(1, 0.75, 0.4, 0.25 + 0.5 * p[2] * absf(sin(t * 1.5 + p[2] * 9))))
	# 흐릿한 쪽이 잊힌 쪽: 처음에는 한별, 등불의 결말 뒤에는 해솔, 새벽의 결말을 보면 둘 다 또렷하다
	var faint := Color(0.75, 0.85, 1.2, 0.38 + 0.15 * sin(t * 1.3))
	var tw := DB.tex(MapB.T + "TilesetTowers")
	draw_texture_rect_region(tw, Rect2(208, 180, 64, 64), Rect2(12 * 16, 0, 32, 32))
	draw_texture_rect_region(DB.chsheet("Boy"), Rect2(176, 212, 32, 32), Rect2(48, 0, 16, 16), Color.WHITE if G.settings.ends != 1 else faint)
	draw_texture_rect_region(DB.chsheet("Child"), Rect2(272, 212, 32, 32), Rect2(32, 0, 16, 16), faint if G.settings.ends == 0 else Color.WHITE)
	# 제목: 큰 글꼴을 3배로
	draw_set_transform(Vector2(240, 30), 0, Vector2(3, 3))
	UI.text(self, Vector2(-79, 1), "등불지기", Color("5a2a1c"), 1, 160, UI.big(), false)
	UI.text(self, Vector2(-80, 0), "등불지기", Color("ffd98a"), 1, 160, UI.big(), false)
	draw_set_transform(Vector2.ZERO)
	if mode != "set": UI.text(self, Vector2(0, 84), "잊힌 이름의 밤", Color("f0d8c0"), 1, 480, UI.big())
	match mode:
		"menu":
			for k in items.size():
				var y := 112 + k * 17
				if k == i: UI.cursor(self, Rect2(190, y - 2, 100, 16))
				UI.text(self, Vector2(190, y), items[k][0], UI.INK if k == i else Color("b8a8b8"), 1, 100)
		"keep":
			UI.panel(self, Rect2(90, 104, 300, 112))
			UI.text(self, Vector2(90, 109), "하던 이야기가 있습니다", UI.GOLD, 1, 300, UI.bold())
			UI.text(self, Vector2(90, 124), keep_t, UI.INK, 1, 300)
			for k in keep.size():
				if k == ki: UI.cursor(self, Rect2(96, 141 + k * 17, 288, 16))
				UI.text(self, Vector2(108, 143 + k * 17), keep[k][0])
			UI.text(self, Vector2(90, 199), note if note != "" else "새로 시작하면 자동 저장이 새 이야기로 바뀝니다.", UI.RED if note != "" else UI.GOLD, 1, 300, UI.small())
		"diff":
			UI.panel(self, Rect2(110, 104, 260, 112))
			UI.text(self, Vector2(110, 110), "난이도를 고르세요", UI.GOLD, 1, 260, UI.bold())
			var o := [["이야기", "적이 약합니다. 이야기에 집중하고 싶을 때."], ["보통", "약점을 살피며 싸우는 기본 난이도."], ["어려움", "준비와 전략이 필요합니다."]]
			for k in 3:
				if k == di: UI.cursor(self, Rect2(116, 127 + k * 19, 248, 17))
				UI.text(self, Vector2(128, 130 + k * 19), o[k][0])
			UI.text(self, Vector2(110, 187), o[di][1], UI.GOLD, 1, 260, UI.small())
			UI.text(self, Vector2(110, 200), "나중에 메뉴의 설정에서 바꿀 수 있습니다.", UI.DIM, 1, 260, UI.small())
		"set":
			UI.panel(self, Rect2(110, 96, 260, 164))
			for k in MenuScreen.SET.size():
				var y := 102 + k * 17
				if k == si: UI.cursor(self, Rect2(116, y - 2, 248, 16))
				UI.text(self, Vector2(128, y), MenuScreen.SET[k][1])
				UI.text(self, Vector2(220, y), MenuScreen.set_label(MenuScreen.SET[k][0]), UI.GOLD)
	UI.text(self, Vector2(6, 256), "v1.4.1", Color(1, 1, 1, 0.35), 0, 0, UI.small())
	UI.text(self, Vector2(0, 256), UI.keys("Z 결정   X 취소"), Color(1, 1, 1, 0.45), 2, 474, UI.small())
