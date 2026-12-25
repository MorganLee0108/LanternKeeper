class_name ShopScreen
extends Node2D
## 상점: 사기/팔기, 장비 비교.

var shop_id := ""
var sell := false
var list: Array = []
var i := 0
var n := 1
var picking := false
var msg := ""
var quiet := 0         # 한 종류를 다 판 뒤, 연타를 멈출 때까지 다음 물건을 고르지 않는다 (이 시각까지)
var asking := false    # 다시 못 살 물건을 정말 팔지 묻는 중

func _refresh() -> void:
	if sell:
		list = DB.sort_items(G.items.keys().filter(func(k): return DB.ITEMS[k].type != "key"))
	else: list = DB.SHOPS[shop_id]
	i = clampi(i, 0, maxi(0, list.size() - 1))

func price(id: String) -> int:
	var p: int = DB.ITEMS[id].get("price", 0)
	return maxi(1, (p if p > 0 else 1000) / 2) if sell else p

## 어느 상점에서도 팔지 않아 되살 수 없는 물건
static func rare(id: String) -> bool:
	if DB.ITEMS[id].get("price", 0) == 0: return true
	return DB.ITEMS[id].type in ["weapon", "armor", "acc"] and not DB.SHOPS.values().any(func(l): return id in l)

func run(m) -> Variant:
	_refresh()
	Snd.sfx("open")
	await m.tut("shop")
	while true:
		await get_tree().process_frame
		if picking:
			var mx := maxi(1, (G.items.get(list[i], 0) if sell else mini(99 - G.items.get(list[i], 0), G.gold / price(list[i]))))
			if G.nav("up") or G.nav("right"): n = n % mx + 1; Snd.sfx("move")
			elif G.nav("down") or G.nav("left"): n = posmod(n - 2, mx) + 1; Snd.sfx("move")
			elif G.hit("back"): picking = false; Snd.sfx("back")
			elif G.hit("ok"):
				var id: String = list[i]
				if sell and rare(id):      # 기본이 '팔지 않는다'라 연타해도 팔리지 않는다
					Snd.sfx("open")
					asking = true
					m.dialog.lines = []
					var yes: bool = await m.dialog.choice(["팔지 않는다", "%d개를 판다" % n], 0) == 1
					asking = false
					if not yes:
						picking = false
						continue
				if sell:
					G.gold += price(id) * n
					G.add_item(id, -n)
					if G.items.get(id, 0) <= 0: quiet = Time.get_ticks_msec() + 500
				else:
					G.gold -= price(id) * n
					G.add_item(id, n)
				Snd.sfx("coin")
				msg = "%s x%d %s" % [DB.ITEMS[id].name, n, "팔았다" if sell else "샀다"]
				picking = false
				_refresh()
			continue
		if G.hit("back"):
			Snd.sfx("back")
			return null
		if G.hit("prev") or G.hit("next") or G.hit("left") or G.hit("right"):
			sell = not sell
			i = 0
			msg = ""
			Snd.sfx("page")
			_refresh()
			continue
		if list.is_empty(): continue
		if G.nav("up"): i = posmod(i - 1, list.size()); Snd.sfx("move"); msg = ""
		elif G.nav("down"): i = posmod(i + 1, list.size()); Snd.sfx("move"); msg = ""
		elif G.hit("ok"):
			if Time.get_ticks_msec() < quiet: quiet = Time.get_ticks_msec() + 500
			elif not sell and G.gold < price(list[i]):
				Snd.sfx("deny")
				msg = "금화가 부족하다"
			elif not sell and G.items.get(list[i], 0) >= 99: Snd.sfx("deny"); msg = "더 가질 수 없다"
			else:
				picking = true
				msg = ""
				n = 1
				Snd.sfx("ok")
	return null

func _process(_dt: float) -> void: queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.07, 0.8))
	UI.panel(self, Rect2(10, 8, 226, 254))
	for k in 2:
		var on := (k == 1) == sell
		if on: UI.cursor(self, Rect2(20 + k * 60, 14, 54, 17))
		UI.text(self, Vector2(20 + k * 60, 17), ["사기", "팔기"][k], UI.GOLD if on else UI.DIM, 1, 54, UI.bold())
	UI.text(self, Vector2(140, 17), "%d냥" % G.gold, UI.GOLD, 2, 84)
	draw_rect(Rect2(18, 34, 210, 1), UI.LINE_D)
	if list.is_empty(): UI.text(self, Vector2(24, 44), "팔 물건이 없다.", UI.DIM)
	var top := clampi(i - 6, 0, maxi(0, list.size() - 13))
	for k in range(top, mini(list.size(), top + 13)):
		var it: Dictionary = DB.ITEMS[list[k]]
		var y := 40 + (k - top) * 17
		if k == i: UI.cursor(self, Rect2(16, y - 2, 214, 17))
		UI.icon(self, it.icon, Rect2(22, y - 2, 16, 16))
		UI.text(self, Vector2(44, y), it.name, UI.INK if sell or G.gold >= price(list[k]) else UI.DIM)
		if sell: UI.text(self, Vector2(140, y + 1), "x%d" % G.items.get(list[k], 0), UI.DIM, 2, 46, UI.small())
		UI.text(self, Vector2(140, y), str(price(list[k])), UI.GOLD if sell or G.gold >= price(list[k]) else UI.RED, 2, 84)
	UI.more(self, 232, 40, 258, top, 13, list.size())
	UI.panel(self, Rect2(242, 8, 228, 254))
	if list.size():
		var id: String = list[i]
		var it: Dictionary = DB.ITEMS[id]
		UI.icon(self, it.icon, Rect2(252, 16, 20, 20))
		UI.text(self, Vector2(278, 20), it.name, UI.GOLD, 0, 0, UI.bold())
		var worn: int = G.party.filter(func(h): return id in h.eq).size()
		UI.text(self, Vector2(380, 21), "보유 %d" % G.items.get(id, 0) + (" · 장비 %d" % worn if worn else ""), UI.DIM, 2, 80, UI.small())
		var ls := UI.wrap(it.desc, 206)
		for k in ls.size(): UI.text(self, Vector2(254, 42 + k * 16), ls[k])
		if it.type in ["weapon", "armor", "acc"]:
			for k in G.party.size():
				var h: Dictionary = G.party[k]
				var y := 88 + k * 34
				var ok := G.can_equip(h, id)
				draw_texture_rect_region(DB.chsheet(DB.HEROES[h.id].spr), Rect2(254, y, 32, 32), Rect2(0, 0, 16, 16), Color(1, 1, 1, 1.0 if ok else 0.35))
				if not ok:
					UI.text(self, Vector2(294, y + 9), "장비할 수 없음", UI.DIM)
					continue
				var sl := G.slot_of(id)
				if h.eq[sl] == id:
					UI.text(self, Vector2(294, y + 9), "장비 중", UI.BLUE)
					continue
				var ne: Array = h.eq.duplicate()
				ne[sl] = id
				var x := 294.0
				var row := 0
				for s in [["atk", "공격"], ["mag", "마력"], ["def", "방어"], ["res", "저항"], ["spd", "속도"], ["hp", "체력"], ["mp", "기력"]]:
					var dv: int = G.stat(h, s[0], ne) - G.stat(h, s[0])
					if dv == 0: continue
					var t := "%s %+d" % [s[1], dv]
					if x + UI.width(t) > 462:
						x = 294
						row += 1
					UI.text(self, Vector2(x, y + 2 + row * 14), t, UI.GREEN if dv > 0 else UI.RED)
					x += UI.width(t) + 8
				if x == 294 and row == 0: UI.text(self, Vector2(x, y + 9), "능력치 변화 없음", UI.DIM)
	UI.text(self, Vector2(242, 228), msg, UI.INK, 1, 228)
	UI.keyhint(self, Vector2(254, 246), [["◀▶", "사기/팔기"], ["Z", "팔기" if sell else "사기"], ["X", "나가기"]])
	if picking:
		if asking:
			UI.panel(self, Rect2(246, 200, 220, 60), 1.0, true)
			UI.text(self, Vector2(256, 207), "다시 살 수 없는 물건입니다.", UI.RED, 0, 0, UI.small())
		else: UI.panel(self, Rect2(246, 220, 220, 40), 1.0, true)
		UI.text(self, Vector2(256, 227), "몇 개?  ◀ %d ▶" % n, UI.INK, 0, 0, UI.bold())
		UI.text(self, Vector2(340, 227), "합계 %d냥" % (price(list[i]) * n), UI.GOLD, 2, 116)
		UI.keyhint(self, Vector2(256, 244), [["▲▼", "고르기"], ["Z", "결정"], ["X", "취소"]] if asking else [["◀▶", "개수"], ["Z", "팔기" if sell else "사기"], ["X", "취소"]])
