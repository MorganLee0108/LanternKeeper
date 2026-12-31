class_name MenuScreen
extends Node2D
## 메인 메뉴: 상태, 장비, 기술, 도구, 이름패, 의뢰, 도감, 설정, 저장.

const TABS := ["상태", "장비", "기술", "도구", "이름패", "의뢰", "도감", "설정", "도움말", "저장", "나가기"]
const STATN := [["hp", "체력"], ["mp", "기력"], ["atk", "공격"], ["mag", "마력"], ["def", "방어"], ["res", "저항"], ["spd", "속도"]]
const SLOTN := ["무기", "갑옷", "장신구"]
var main
var tab := 0
var depth := 0       # 0 탭, 1 내용, 2 세부, 3 대상
var hi := 0
var i := 0
var j := 0
var tgt := 0
var list: Array = []
var note := ""
var note_t := 0.0

func run(m) -> Variant:
	main = m
	await main.tut("menu")
	while true:
		await get_tree().process_frame
		if depth == 0:
			if G.nav("up"): tab = posmod(tab - 1, TABS.size()); Snd.sfx("move")
			elif G.nav("down"): tab = posmod(tab + 1, TABS.size()); Snd.sfx("move")
			elif G.hit("back") or G.hit("menu"):
				Snd.sfx("back")
				return null
			elif G.hit("ok") or G.hit("right"):
				Snd.sfx("ok")
				i = 0
				j = 0
				if tab == 9:
					await main.open_screen(SaveScreen.new())
				elif tab == 10:
					main.dialog.lines = []
					match await main.dialog.choice(["계속한다", "지역 입구로 돌아가기", "저장하지 않고 제목으로"], 0):
						1: return "escape"
						2: return "title"
				else:
					depth = 1
					_refresh()
			_refresh()
			continue
		if G.hit("back") or G.hit("menu"):
			Snd.sfx("back")
			depth = 1 if depth == 3 else depth - 1
			if depth == 0 and tab == 7: G.save_settings()
			continue
		if tab in [0, 1, 2] and depth == 1:
			if G.hit("prev") or (tab != 7 and G.nav("left")): hi = posmod(hi - 1, G.party.size()); i = 0; Snd.sfx("page"); _refresh()
			elif G.hit("next") or G.nav("right"): hi = posmod(hi + 1, G.party.size()); i = 0; Snd.sfx("page"); _refresh()
		match tab:
			1: _equip()
			2: _skills()
			3: _items()
			4, 5, 6: _browse()
			8:
				_browse()
				if G.hit("ok") and list.size():
					var x := Tutorial.new()
					x.id = list[i].trim_prefix("*")
					x.topic = list[i][0] != "*"
					x.again = true
					x.z_index = 60
					await main.open_screen(x)
			7: _settings()
	return null

func _refresh() -> void:
	match tab:
		2: list = G.party[hi].skills
		3:
			list = DB.sort_items(G.items.keys())
		4: list = DB.TAGS.keys()
		5: list = DB.QUESTS.keys().filter(func(k): return G.f(DB.QUESTS[k][3]))
		8: list = Tutorial.help_list()
		6: list = DB.ENEMIES.keys().filter(func(k): return G.bestiary.get(k, 0) > 0)
	if tab != 1 and tab != 7: i = clampi(i, 0, maxi(0, list.size() - 1))

func _say(s: String) -> void:
	note = s
	note_t = 1.8

func _equip() -> void:
	var h: Dictionary = G.party[hi]
	if depth == 1:
		if G.nav("up"): i = posmod(i - 1, 3); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 1, 3); Snd.sfx("move")
		elif G.hit("ok"):
			list = DB.sort_items(G.items.keys().filter(func(k): return DB.ITEMS[k].type in ["weapon", "armor", "acc"] and G.slot_of(k) == i and G.can_equip(h, k)), true)      # 좋은 것이 맨 위
			if i == 2 and h.eq[2] != "": list.append("")
			if list.is_empty():
				Snd.sfx("deny")
				_say("바꿀 장비가 없다")
			else:
				Snd.sfx("ok")
				depth = 2
				j = 0
	elif depth == 2:
		if G.nav("up"): j = posmod(j - 1, list.size()); Snd.sfx("move")
		elif G.nav("down"): j = posmod(j + 1, list.size()); Snd.sfx("move")
		elif G.hit("ok"):
			G.equip(h, i, list[j])
			Snd.sfx("item")
			depth = 1

func _skills() -> void:
	var h: Dictionary = G.party[hi]
	if depth == 1:
		if G.nav("up"): i = posmod(i - 1, list.size()); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 1, list.size()); Snd.sfx("move")
		elif G.hit("ok"):
			var s: Dictionary = DB.SKILLS[list[i]]
			if s.kind != "heal": Snd.sfx("deny"); _say("전투에서만 쓸 수 있다")
			elif h.mp < s.mp: Snd.sfx("deny"); _say("기력이 부족하다")
			else:
				Snd.sfx("ok")
				depth = 3
				tgt = 0
	elif depth == 3:
		_target(func():
			var s: Dictionary = DB.SKILLS[list[i]]
			var ts: Array = G.party if s.tgt == "allies" else [G.party[tgt]]
			if h.mp < s.mp: return false
			if not ts.any(func(t): return t.hp < G.stat(t, "hp")): return false
			h.mp -= s.mp
			for t in ts: t.hp = mini(G.stat(t, "hp"), t.hp + roundi(DB.FIELD_HEAL * s.pow * (G.stat(h, "mag") * 1.15 + 12)))
			return true)

func _items() -> void:
	if list.is_empty(): return
	if depth == 1:
		if G.nav("up"): i = maxi(0, i - 2); Snd.sfx("move")
		elif G.nav("down"): i = mini(list.size() - 1, i + 2); Snd.sfx("move")
		elif G.nav("left"): i = maxi(0, i - 1); Snd.sfx("move")
		elif G.nav("right"): i = mini(list.size() - 1, i + 1); Snd.sfx("move")
		elif G.hit("ok"):
			var it: Dictionary = DB.ITEMS[list[i]]
			if it.type != "use" or it.has("dmg") or not (it.has("hp") or it.has("mp")): Snd.sfx("deny"); _say("여기서는 쓸 수 없다")
			else:
				Snd.sfx("ok")
				depth = 3
				tgt = 0
	elif depth == 3:
		_target(func():
			var id: String = list[i]
			var it: Dictionary = DB.ITEMS[id]
			var t: Dictionary = G.party[tgt]
			if not G.has_item(id): return false
			var ok: bool = (it.has("hp") and t.hp < G.stat(t, "hp")) or (it.has("mp") and t.mp < G.stat(t, "mp"))
			if not ok: return false
			t.hp = mini(G.stat(t, "hp"), t.hp + it.get("hp", 0))
			t.mp = mini(G.stat(t, "mp"), t.mp + it.get("mp", 0))
			G.add_item(id, -1)
			if not G.has_item(id):
				depth = 1
				_refresh()
			return true)

func _target(act: Callable) -> void:
	if G.nav("up"): tgt = posmod(tgt - 1, G.party.size()); Snd.sfx("move")
	elif G.nav("down"): tgt = posmod(tgt + 1, G.party.size()); Snd.sfx("move")
	elif G.hit("ok"):
		if act.call(): Snd.sfx("heal")
		else: Snd.sfx("deny"); _say("효과가 없다")

func _browse() -> void:
	if list.is_empty(): return
	if G.nav("up"): i = posmod(i - 1, list.size()); Snd.sfx("move")
	elif G.nav("down"): i = posmod(i + 1, list.size()); Snd.sfx("move")

static var SET := [["bgm", "배경음", 0, 10], ["sfx", "효과음", 0, 10], ["full", "전체 화면", 0, 1], ["text", "대사 속도", 0, 2], ["diff", "난이도", 0, 2], ["shake", "화면 흔들림", 0, 1], ["dash", "항상 달리기", 0, 1], ["guide", "목표 표시", 0, 1], ["tut", "설명 화면", 0, 1]]
static func set_label(k: String) -> String:
	var v = G.settings[k]
	match k:
		"bgm", "sfx": return "■".repeat(v) + "□".repeat(10 - v)
		"text": return ["느리게", "보통", "즉시"][v]
		"diff": return ["이야기", "보통", "어려움"][v]
	return "켬" if v else "끔"
static func set_change(k: String, d: int) -> void:
	if G.settings[k] is bool: G.settings[k] = not G.settings[k]
	elif k in ["bgm", "sfx"]: G.settings[k] = clampi(G.settings[k] + d, 0, 10)
	else: G.settings[k] = posmod(G.settings[k] + d, 3)
	G.apply_settings()
	Snd.sfx("move")
func _settings() -> void:
	if G.nav("up"): i = posmod(i - 1, SET.size()); Snd.sfx("move")
	elif G.nav("down"): i = posmod(i + 1, SET.size()); Snd.sfx("move")
	elif G.nav("left"): set_change(SET[i][0], -1)
	elif G.nav("right") or G.hit("ok"): set_change(SET[i][0], 1)

# ---------------------------------------------------------------- 그리기
func _process(dt: float) -> void:
	note_t = maxf(0, note_t - dt)
	queue_redraw()

func T(x: float, y: float, s: String, c := UI.INK, f: FontFile = null) -> void: UI.text(self, Vector2(x, y), s, c, 0, 0, f)
func R(x: float, y: float, w: float, s: String, c := UI.INK, f: FontFile = null) -> void: UI.text(self, Vector2(x, y), s, c, 2, w, f)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.07, 0.78))
	UI.panel(self, Rect2(6, 6, 84, 176))
	for k in TABS.size():
		if k == tab: UI.cursor(self, Rect2(11, 11 + k * 15, 74, 15))
		T(22, 13 + k * 15, TABS[k], UI.INK if k == tab else UI.DIM)
	UI.panel(self, Rect2(6, 186, 84, 78))
	T(14, 192, Maps.NAMES[G.map_id], UI.INK, UI.small())
	T(14, 208, "금화", UI.DIM, UI.small())
	R(14, 208, 68, str(G.gold), UI.GOLD, UI.small())
	T(14, 222, "이름패", UI.DIM, UI.small())
	R(14, 222, 68, "%d/12" % G.tags.size(), UI.INK, UI.small())
	T(14, 236, "시간", UI.DIM, UI.small())
	R(14, 236, 68, G.time_str(G.playtime), UI.INK, UI.small())
	UI.panel(self, Rect2(94, 6, 380, 258))
	match tab:
		0: _d_status()
		1: _d_equip()
		2: _d_skill()
		3: _d_item()
		4: _d_tag()
		5: _d_quest()
		6: _d_best()
		7: _d_set()
		8: _d_help()
		9: T(110, 20, "지금까지의 여정을 기록합니다.")
		10:
			T(110, 20, "지역 입구로 돌아가기")
			T(110, 38, "길이 막혔을 때 이 지역의 등불이나 입구로 돌아갑니다.", UI.DIM)
			T(110, 66, "제목으로")
			T(110, 84, "제목 화면으로 돌아갑니다. 저장하지 않은 진행은 사라집니다.", UI.DIM)
	UI.keyhint(self, Vector2(108, 248), _hints())
	if depth == 3: _d_target()
	if note_t > 0:
		var w := UI.width(note) + 30
		UI.panel(self, Rect2(284 - w / 2, 120, w, 24), 1.0)
		UI.text(self, Vector2(284 - w / 2, 126), note, UI.INK, 1, w)

## 화면 아래의 키 안내. 모든 탭이 같은 자리를 쓴다
func _hints() -> Array:
	var who := [["◀▶", "동료 바꾸기"]] if G.party.size() > 1 else []
	if depth == 0: return [["▲▼", "고르기"], ["Z", "들어가기"], ["X", "닫기"]]
	if depth == 3: return [["▲▼", "대상 고르기"], ["Z", "쓰기"], ["X", "취소"]]
	match tab:
		0: return who + [["X", "뒤로"]]
		1: return [["▲▼", "고르기"], ["Z", "장비하기"], ["X", "취소"]] if depth == 2 else who + [["Z", "장비 바꾸기"], ["X", "뒤로"]]
		2: return who + [["Z", "사용(회복)"], ["X", "뒤로"]]
		3: return [["◀▲▼▶", "고르기"], ["Z", "쓰기"], ["X", "뒤로"]] if list.size() else [["X", "뒤로"]]
		7: return [["▲▼", "고르기"], ["◀▶", "바꾸기"], ["X", "뒤로"]]
		8: return [["▲▼", "고르기"], ["Z", "보기"], ["X", "뒤로"]]
	return [["▲▼", "고르기"], ["X", "뒤로"]] if list.size() else [["X", "뒤로"]]

func _portrait(h: Dictionary, p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(42, 42)), Color("0c0a14"))
	draw_rect(Rect2(p + Vector2(1, 1), Vector2(40, 40)), Color("4a3f5c"))
	draw_texture(DB.faceset(DB.HEROES[h.id].spr), p + Vector2(2, 2))

func _d_status() -> void:
	if depth == 0:
		for k in G.party.size():
			var h: Dictionary = G.party[k]
			var y := 14 + k * 57
			_portrait(h, Vector2(106, y))
			T(158, y, h_name(h), UI.INK, UI.bold())
			T(200, y + 1, DB.HEROES[h.id].job, UI.DIM, UI.small())
			R(300, y, 160, "Lv %d" % h.lv, UI.GOLD, UI.bold())
			_bars(h, 158, y + 16, 300)
		if G.objective != "": T(108, 233, "◆ " + G.objective, UI.GOLD, UI.small())
		return
	var h: Dictionary = G.party[hi]
	_portrait(h, Vector2(108, 16))
	T(160, 18, h_name(h), UI.INK, UI.big())
	T(210, 22, DB.HEROES[h.id].job, UI.DIM)
	R(300, 18, 160, "Lv %d" % h.lv, UI.GOLD, UI.big())
	T(160, 40, DB.HEROES[h.id].desc, UI.DIM.lightened(0.25), UI.small())
	_bars(h, 108, 72, 350)
	for k in range(2, 7):
		T(112, 104 + (k - 2) * 17, STATN[k][1], UI.DIM)
		R(112, 104 + (k - 2) * 17, 90, str(G.stat(h, STATN[k][0])))
	for k in 3:
		T(236, 104 + k * 17, SLOTN[k], UI.DIM)
		if h.eq[k] != "":
			UI.icon(self, DB.ITEMS[h.eq[k]].icon, Rect2(274, 101 + k * 17, 16, 16))
			T(294, 104 + k * 17, DB.ITEMS[h.eq[k]].name)
		else: T(294, 104 + k * 17, "없음", UI.DIM)
	T(112, 198, "다음 레벨까지", UI.DIM)
	var need := DB.exp_need(h.lv)
	UI.bar(self, Rect2(200, 203, 200, 4), h.exp / float(need), UI.GOLD)
	R(400, 198, 60, str(need - h.exp) if h.lv < G.MAX_LV else "최대")

func h_name(h: Dictionary) -> String: return DB.HEROES[h.id].name

func _bars(h: Dictionary, x: float, y: float, w: float) -> void:
	var mh := G.stat(h, "hp")
	var mm := G.stat(h, "mp")
	T(x, y, "체력", UI.DIM, UI.small())
	UI.bar(self, Rect2(x + 26, y + 4, w * 0.28, 4), h.hp / float(mh), UI.hp_col(h.hp / float(mh)))
	T(x + 31 + w * 0.28, y, "%d/%d" % [h.hp, mh], UI.INK, UI.small())
	T(x + w * 0.58, y, "기력", UI.DIM, UI.small())
	UI.bar(self, Rect2(x + w * 0.58 + 26, y + 4, w * 0.16, 4), h.mp / float(mm), Color("6aa8f0"))
	T(x + w * 0.58 + 32 + w * 0.16, y, "%d/%d" % [h.mp, mm], UI.INK, UI.small())

func _d_equip() -> void:
	var h: Dictionary = G.party[hi]
	_portrait(h, Vector2(108, 16))
	T(160, 18, h_name(h), UI.INK, UI.big())
	T(160, 40, "Lv %d  %s" % [h.lv, DB.HEROES[h.id].job], UI.DIM)
	for k in 3:
		var y := 68 + k * 20
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 2, 176, 18))
		T(112, y + 1, SLOTN[k], UI.DIM)
		if h.eq[k] != "":
			UI.icon(self, DB.ITEMS[h.eq[k]].icon, Rect2(152, y - 1, 16, 16))
			T(172, y + 1, DB.ITEMS[h.eq[k]].name)
		else: T(172, y + 1, "없음", UI.DIM)
	var neweq = null
	if depth == 2:
		neweq = h.eq.duplicate()
		neweq[i] = list[j]
	for k in 7:
		var y := 68 + k * 15
		var a := G.stat(h, STATN[k][0])
		T(296, y, STATN[k][1], UI.DIM)
		R(330, y, 50, str(a))
		if neweq != null:
			var c := G.stat(h, STATN[k][0], neweq)
			if c != a: R(385, y, 60, "→ %d" % c, UI.GREEN if c > a else UI.RED)
	draw_rect(Rect2(104, 178, 360, 1), UI.LINE_D)
	if depth == 2:
		var top := clampi(j - 2, 0, maxi(0, list.size() - 4))
		UI.more(self, 286, 188, 240, top, 4, list.size())
		for k in range(top, mini(list.size(), top + 4)):
			var y := 130 + (k - top) * 0
			y = 184 + (k - top) * 15
			if k == j: UI.cursor(self, Rect2(104, y - 1, 176, 15))
			if list[k] == "": T(130, y, "벗는다", UI.DIM)
			else:
				UI.icon(self, DB.ITEMS[list[k]].icon, Rect2(110, y - 1, 15, 15))
				T(130, y, DB.ITEMS[list[k]].name)
				R(220, y + 1, 54, "x%d" % G.items.get(list[k], 0), UI.DIM, UI.small())
		if list[j] != "":
			var ls := UI.wrap(DB.item_desc(list[j]), 170, UI.small())
			for k in ls.size(): T(292, 186 + k * 13, ls[k], UI.DIM.lightened(0.3), UI.small())
		if i == 2 and h.eq[2] != "":      # 장신구는 숫자로 안 보이는 효과가 있어 지금 낀 것의 설명도 함께 보인다
			var cs := UI.wrap("지금: " + DB.item_desc(h.eq[2]), 170, UI.small())
			for k in cs.size(): T(292, 217 + k * 13, cs[k], UI.GOLD, UI.small())
	elif depth == 1 and h.eq[i] != "": T(112, 188, DB.item_desc(h.eq[i]), UI.DIM.lightened(0.3))

func _d_skill() -> void:
	var h: Dictionary = G.party[hi]
	_portrait(h, Vector2(108, 16))
	T(160, 18, h_name(h), UI.INK, UI.big())
	_bars(h, 160, 42, 290)
	for k in h.skills.size():
		var s: Dictionary = DB.SKILLS[h.skills[k]]
		var y: int = 66 + k * 15
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 1, 180, 15))
		var e: String = s.get("elem", "")
		draw_rect(Rect2(110, y + 3, 5, 6), DB.ELEM_COL[e] if e != "" else UI.BLUE)
		T(120, y, s.name)
		R(220, y + 1, 56, "%d" % s.mp, UI.BLUE, UI.small())
	if depth >= 1 and h.skills.size() > 0:
		var s: Dictionary = DB.SKILLS[h.skills[clampi(i, 0, h.skills.size() - 1)]]
		var ls := UI.wrap(s.desc, 164)
		for k in ls.size(): T(298, 68 + k * 16, ls[k])
		if s.get("elem", "") != "": UI.elem(self, s.elem, Vector2(298, 72 + ls.size() * 16)); T(316, 73 + ls.size() * 16, DB.ELEM_NAME[s.elem], UI.DIM)
	var nx := 99
	for l in DB.HEROES[h.id].learn: if l > h.lv: nx = mini(nx, l)
	T(298, 226, "다음 기술: Lv %d" % nx if nx < 99 else "모든 기술을 익혔다", UI.DIM, UI.small())

func _d_item() -> void:
	if list.is_empty() or tab != 3:
		T(110, 20, "가방이 비어 있다.", UI.DIM)
		return
	var rows := (list.size() + 1) / 2
	var top := clampi(i / 2 - 6, 0, maxi(0, rows - 13))
	UI.more(self, 469, 18, 218, top, 13, rows)
	for k in range(top * 2, mini(list.size(), top * 2 + 26)):
		var it: Dictionary = DB.ITEMS[list[k]]
		var x := 104 + (k % 2) * 182
		var y := 14 + (k / 2 - top) * 16
		if depth >= 1 and k == i: UI.cursor(self, Rect2(x, y - 1, 178, 16))
		UI.icon(self, it.icon, Rect2(x + 6, y - 1, 16, 16))
		T(x + 27, y + 1, it.name, UI.GOLD if it.type == "key" else UI.INK)
		R(x + 110, y + 2, 60, "x%d" % G.items[list[k]], UI.DIM, UI.small())
	draw_rect(Rect2(104, 226, 360, 1), UI.LINE_D)
	if depth >= 1: T(110, 231, DB.item_desc(list[i]))

func _d_tag() -> void:
	for k in list.size():
		var id: String = list[k]
		var has := id in G.tags
		var y := 14 + k * 17
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 1, 92, 16))
		if has: UI.icon(self, "Items/Object/Paper", Rect2(108, y - 1, 16, 16))
		T(130, y + 1, DB.TAGS[id][0] if has else "？？？", UI.INK if has else UI.DIM)
	draw_rect(Rect2(202, 14, 1, 226), UI.LINE_D)
	if depth == 0:
		var ls := UI.wrap("잊힌 사람들의 이름패. 기억하는 이가 있으면 이름은 사라지지 않는다. 여정의 끝에서 이 이름들이 힘이 될 것이다.", 244)
		for k in ls.size(): T(214, 18 + k * 17, ls[k], UI.DIM.lightened(0.3))
		return
	var id: String = list[i]
	if id in G.tags:
		T(214, 20, DB.TAGS[id][0], UI.GOLD, UI.big())
		T(214, 42, DB.TAGS[id][1], UI.DIM)
		var ls := UI.wrap(DB.TAGS[id][2], 244)
		for k in ls.size(): T(214, 68 + k * 18, ls[k])
	else:
		T(214, 20, "아직 찾지 못한 이름", UI.DIM)
		var hint: String = {"hyeon": "여울마을 · 약초 할멈의 의뢰", "seori": "여울마을 광장 동쪽의 큰 나무 아래", "dalsu": "너구리굴 · 왕초의 의뢰", "narae": "숲 사당 안채", "morae": "마른나루의 아이와 이야기하자", "karim": "마른나루 · 상인 자밀의 의뢰", "yusuf": "모래 유적 심층의 동쪽 방", "goun": "눈마루 · 화롯가 여인의 의뢰", "sohee": "안개 너머, 바람개비를 든 아이", "bulgeun": "불가마 산기슭 · 장인 화로의 의뢰", "eunseo": "안개 너머, 낯익은 집", "ara": "안개 너머, 광장 동쪽의 돌부처"}[id]
		var ls := UI.wrap("단서: " + hint, 244)
		for k in ls.size(): T(214, 46 + k * 17, ls[k])

func _d_quest() -> void:
	T(110, 14, "지금 할 일", UI.GOLD, UI.bold())
	T(110, 32, G.objective, UI.INK, UI.small())
	var mg := Guide.main_goal()
	if mg.size(): R(270, 14, 190, "◆ " + Guide.where(mg), UI.GOLD, UI.small())
	draw_rect(Rect2(104, 50, 360, 1), UI.LINE_D)
	if list.is_empty() or tab != 5:
		T(110, 60, "받은 의뢰가 없다. 마을 사람들과 이야기해 보자.", UI.DIM)
		return
	for k in list.size():
		var q: Array = DB.QUESTS[list[k]]
		var y := 57 + k * 15
		var dn := G.f(q[5]) == 1
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 1, 360, 15))
		T(112, y, "●" if dn else "·", UI.GREEN if dn else UI.GOLD)
		T(126, y, q[0], UI.DIM if dn else UI.INK)
		var cn := Guide.quest_count(list[k])
		if cn != "": T(132 + UI.width(q[0]), y + 1, cn, UI.GOLD, UI.small())
		R(260, y + 1, 196, q[1], UI.DIM, UI.small())
	if depth >= 1:
		draw_rect(Rect2(104, 180, 360, 1), UI.LINE_D)
		var ls := UI.wrap(DB.QUESTS[list[i]][2], 344)
		for k in ls.size(): T(110, 185 + k * 16, ls[k])
		var qn: Array = DB.QUESTS[list[i]]
		if not G.f(qn[5]):
			var ws := []
			for g in Guide.quest_goal(list[i]):
				var wn := Guide.where(g)
				if not wn in ws: ws.append(wn)
			T(110, 218, "목표: " + (", ".join(ws) if ws.size() else "정해진 장소 없음 (상자나 상점에서 구해 보자)"), Color("7fd0ff"), UI.small())
		T(110, 232, "보상: " + DB.QUESTS[list[i]][6], UI.GOLD, UI.small())

func _d_best() -> void:
	if list.is_empty() or tab != 6:
		T(110, 20, "아직 기록한 적이 없다.", UI.DIM)
		return
	var top := clampi(i - 7, 0, maxi(0, list.size() - 14))
	UI.more(self, 271, 18, 234, top, 14, list.size())
	for k in range(top, mini(list.size(), top + 14)):
		var y := 14 + (k - top) * 16
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 1, 160, 16))
		T(112, y + 1, DB.ENEMIES[list[k]].name)
		R(200, y + 2, 58, "x%d" % G.bestiary[list[k]], UI.DIM, UI.small())
	var id: String = list[i]
	var e: Dictionary = DB.ENEMIES[id]
	var t := DB.enemy_sheet(id)
	draw_rect(Rect2(280, 18, 180, 84), Color("2c2440"))
	if e.has("boss"):
		var sz := Vector2(e.fw, t.get_height())
		var kk := 1.0 if sz.y > 84 else minf(2.0, floorf(84 / sz.y))
		draw_texture_rect_region(t, Rect2(Vector2(370, 60) - sz * kk / 2, sz * kk), Rect2((int(Time.get_ticks_msec() * 0.006) % int(t.get_width() / sz.x)) * sz.x, 0, sz.x, sz.y))
	else: draw_texture_rect_region(t, Rect2(338, 28, 64, 64), Rect2(0, (int(Time.get_ticks_msec() * 0.006) % 4) * 16, 16, 16))
	T(280, 110, e.name, UI.GOLD, UI.bold())
	R(380, 110, 80, "Lv %d" % e.lv, UI.DIM)
	T(280, 132, "약점", UI.DIM)
	var kn: Array = G.known_weak.get(id, [])
	for k in e.weak.size(): UI.elem(self, e.weak[k], Vector2(312 + k * 16, 131), e.weak[k] in kn)
	var s := DB.enemy_stats(id)
	for k in 6:
		T(280 + (k % 2) * 92, 154 + k / 2 * 16, ["체력", "공격", "마력", "방어", "저항", "속도"][k], UI.DIM)
		R(280 + (k % 2) * 92, 154 + k / 2 * 16, 78, str(s[k]))

func _d_help() -> void:
	T(110, 14, "금색은 지금까지 본 설명입니다. 골라서 다시 볼 수 있습니다.", UI.GOLD)
	if list.is_empty() or tab != 8: return
	var top := clampi(i - 6, 0, maxi(0, list.size() - 13))
	for k in range(top, mini(list.size(), top + 13)):
		var y := 34 + (k - top) * 16
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 1, 360, 16))
		var seen: bool = list[k][0] == "*"
		if seen: draw_rect(Rect2(115, y + 5, 5, 5), UI.GOLD)
		T(126, y + 1, Tutorial.help_name(list[k]), UI.GOLD if seen else UI.INK)
		if seen: T(350, y + 1, "다시 보기", UI.DIM)
	UI.more(self, 456, 34, 242, top, 13, list.size())

func _d_set() -> void:
	for k in SET.size():
		var y := 14 + k * 17
		if depth >= 1 and k == i: UI.cursor(self, Rect2(104, y - 2, 360, 17))
		T(116, y, SET[k][1])
		T(240, y, set_label(SET[k][0]), UI.GOLD)
	T(116, 172, "난이도는 언제든 바꿀 수 있습니다.", UI.DIM, UI.small())
	if G.touch:
		T(116, 187, "이동 방향 버튼 · 결정 Z · 취소/메뉴 X", UI.DIM, UI.small())
		T(116, 201, "E를 누르고 있으면 대사와 전투가 빨라집니다.", UI.DIM, UI.small())
		T(116, 215, "저장은 이 브라우저에 남습니다. 사이트 데이터를 지우면 사라집니다.", UI.DIM, UI.small())
		return
	T(116, 187, "키보드  이동 방향키/WASD · 결정 Z/Enter · 취소 X/Esc · 달리기 Shift", UI.DIM, UI.small())
	T(116, 201, "게임패드  이동 스틱/십자키 · 결정 A · 취소 B · 메뉴 Y/Start", UI.DIM, UI.small())
	T(116, 215, "대사 빨리 넘기기  E(게임패드 RB)를 누르고 있기", UI.DIM, UI.small())
	T(116, 229, "F11  전체 화면 전환", UI.DIM, UI.small())

func _d_target() -> void:
	UI.panel(self, Rect2(270, 60, 200, 20 + G.party.size() * 36), 1.0, true)
	var all: bool = tab == 2 and DB.SKILLS[list[i]].tgt == "allies"
	for k in G.party.size():
		var h: Dictionary = G.party[k]
		var y := 70 + k * 36
		if all or k == tgt: UI.cursor(self, Rect2(276, y - 3, 188, 33))
		T(284, y, h_name(h), UI.INK, UI.bold())
		R(330, y + 1, 126, "%d/%d  %d/%d" % [h.hp, G.stat(h, "hp"), h.mp, G.stat(h, "mp")], UI.INK, UI.small())
		UI.bar(self, Rect2(284, y + 17, 110, 4), h.hp / float(G.stat(h, "hp")), UI.hp_col(h.hp / float(G.stat(h, "hp"))))
		UI.bar(self, Rect2(402, y + 17, 54, 4), h.mp / float(G.stat(h, "mp")), Color("6aa8f0"))
