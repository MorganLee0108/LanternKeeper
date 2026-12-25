class_name Dialog
extends Node2D
## 대화창, 선택지, 나레이션.

var who := ""
var lines: PackedStringArray = []
var shown := 0.0
var total := 0
var open := false
var opts: Array = []
var oi := 0
var pick := false      # 처음에 아무것도 고르지 않은 선택지 (키 안내를 함께 보인다)
var narr := ""
var narr_a := 0.0
var card := []
var blip := 0

## 인물의 표정 {이름: 표정}. 장면에서 mood() 로 바꾸고, 이벤트가 끝나 조작이 돌아오면 저절로 평소 얼굴이 된다
var moods := {}
func mood(w: String, m := "") -> void: moods[w] = m

func speed() -> float: return [28.0, 48.0, 400.0][G.settings.text]

func say(w: String, text: String) -> void:
	who = w
	var tw := 372.0 if DB.face_of(w) else 428.0
	var all := UI.wrap(text, tw)
	var i := 0
	while i < all.size():
		lines = all.slice(i, i + 3)
		i += 3
		total = 0
		for l in lines: total += l.length()
		shown = 0.0
		blip = 0
		open = true
		G.eat()
		await get_tree().process_frame
		var hold := 0.0
		while true:
			if G.bot: break
			if Input.is_action_pressed("next"):      # 누르고 있으면 빨리 넘긴다
				shown = total
				hold += get_process_delta_time()
			var ok: bool = G.hit("ok") or G.hit("back")
			if shown < total:
				if ok: shown = total
			elif ok or hold > 0.08: break
			await get_tree().process_frame
	open = false
	G.eat()

## cancel 이 0 이상이면 X로 그 번호를 고른다. 대사를 넘기던 X가 이어지지 않게 0.2초는 무시한다.
## 대사 바로 뒤에 뜨면(lines 가 남아 있으면) Z도 0.25초 무시한다. first = -1 이면 아무것도 고르지 않은 채 시작해 방향키를 눌러야 결정된다
func choice(o: Array, cancel := -1, first := 0) -> int:
	opts = o
	oi = first
	pick = first < 0
	open = lines.size() > 0
	var lock := 0.25 if open else 0.0
	shown = total
	G.eat()
	await get_tree().process_frame
	var t := 0.0
	while not G.bot:
		t += get_process_delta_time()
		if G.nav("up"): oi = posmod(maxi(oi, 0) - 1, o.size()); Snd.sfx("move")
		elif G.nav("down"): oi = posmod(oi + 1, o.size()); Snd.sfx("move")
		elif G.hit("ok"):
			if t >= lock and oi >= 0: break
		elif cancel >= 0 and t > 0.2 and G.hit("back"):
			oi = cancel
			Snd.sfx("back")
			opts = []
			open = false
			G.eat()
			return cancel
		await get_tree().process_frame
	Snd.sfx("ok")
	opts = []
	open = false
	G.eat()
	return maxi(oi, 0)

func narrate(ls: Array) -> void:
	for l in ls:
		narr = l
		narr_a = 0.0
		var t := 0.0
		while not G.bot:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			narr_a = minf(1.0, t / 0.8)
			if (G.hit("ok") or G.hit("back")) and t > 0.3: break
			if t > 2.6 + l.length() * 0.09: break
		while narr_a > 0 and not G.bot:
			await get_tree().process_frame
			narr_a -= get_process_delta_time() * 3.0
	narr = ""

func show_card(top: String, mid: String, bot := "") -> void:
	var t := 0.0
	while not G.bot and t < 3.6:
		await get_tree().process_frame
		t += get_process_delta_time()
		card = [top, mid, bot, clampf(minf(t / 0.7, (3.6 - t) / 0.7), 0, 1)]
		if t > 0.8 and t < 2.9 and G.hit("ok"): t = 2.9
	card = []

func _process(dt: float) -> void:
	if moods.size() and get_tree().current_scene and get_tree().current_scene.busy == 0: moods.clear()
	if open and shown < total:
		shown = minf(total, shown + dt * speed())
		if int(shown) / 3 > blip:
			blip = int(shown) / 3
			if who != "sys" and who != "narr": Snd.sfx("voice", 0.8 + (hash(who) % 60) / 100.0)
	queue_redraw()

func _draw() -> void:
	if narr != "":
		var ls := narr.split("\n")
		for i in ls.size(): UI.text(self, Vector2(0, 128 - ls.size() * 10 + i * 20), ls[i], Color(0.96, 0.92, 0.84, clampf(narr_a, 0, 1)), 1, 480, UI.big())
	if card.size():
		var al: float = card[3]
		UI.text(self, Vector2(0, 96), card[0], Color(1, 0.81, 0.42, al), 1, 480, UI.bold())
		draw_rect(Rect2(170, 114, 140, 1), Color(0.78, 0.6, 0.35, al))
		UI.text(self, Vector2(0, 122), card[1], Color(0.96, 0.92, 0.84, al), 1, 480, UI.big())
		if card[2] != "": UI.text(self, Vector2(0, 146), card[2], Color(0.6, 0.58, 0.65, al), 1, 480)
	if open:
		var r := Rect2(8, 200, 464, 64)
		UI.panel(self, r)
		var x := 24.0
		var face := DB.face_of(who, moods.get(who, ""))
		if face:
			draw_rect(Rect2(17, 210, 44, 44), Color("0c0a14"))
			draw_rect(Rect2(18, 211, 42, 42), Color("4a3f5c"))
			draw_texture_rect(face, Rect2(20, 213, 38, 38), false)
			x = 72
		var nm := DB.name_of(who)
		if nm != "":
			var nw := UI.width(nm, UI.bold()) + 18
			UI.panel(self, Rect2(16, 185, nw, 19), 1.0)
			UI.text(self, Vector2(25, 189), nm, UI.GOLD, 0, 0, UI.bold())
		var n := int(shown)
		for i in lines.size():
			if n <= 0: break
			UI.text(self, Vector2(x, 209 + i * 17), lines[i].substr(0, n), Color("d9cdf0") if who == "sys" else UI.INK)
			n -= lines[i].length()
		if shown >= total and opts.is_empty():
			var y := 252 + sin(Time.get_ticks_msec() * 0.007) * 1.5
			draw_colored_polygon(PackedVector2Array([Vector2(456, y), Vector2(464, y), Vector2(460, y + 5)]), UI.GOLD)
	if opts.size():
		var w := 60.0
		for o in opts: w = maxf(w, UI.width(o) + 34)
		var kh := [["▲▼", "고르기"], ["Z", "결정"]]
		if pick: w = maxf(w, UI.hint_w(kh) + 24)
		var h := opts.size() * 17 + 12 + (17 if pick else 0)
		var p := Vector2(468 - w, 194 - h)
		UI.panel(self, Rect2(p, Vector2(w, h)))
		for i in opts.size():
			if i == oi: UI.cursor(self, Rect2(p.x + 5, p.y + 5 + i * 17, w - 10, 16))
			UI.text(self, Vector2(p.x + 16, p.y + 8 + i * 17), opts[i])
		if pick: UI.keyhint(self, Vector2(p.x + 12, p.y + h - 18), kh)
