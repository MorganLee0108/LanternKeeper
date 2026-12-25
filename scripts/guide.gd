class_name Guide
extends Node2D
## 목표 안내: 지금 할 일과 받은 의뢰의 목적지를 화면에 표시한다.
## 다른 지역에 있으면 그쪽으로 가는 출구(멀면 등불)를 가리킨다.

const MAIN := Color("ffcf5a")
const SUB := Color("7fd0ff")
const GIVE := Color("9be27a")

var main
var marks: Array = []       # {pos, col, label, sym, off}
var tick := 0.0

# ================================================================ 목적지 판단 (진행 플래그만 보므로 예전 저장에서도 동작)
## 본 이야기의 필수 단계 [끝나면 켜지는 플래그, 맵, 글자]
static func steps() -> Array:
	return [["met_mujin", "yeoul", "M"], ["got_oil", "road", "O"], ["depart", "yeoul", "M"], ["thief", "forest2", "X"], ["duri_in", "den", "R"],
		["bamboo_dead", "shrine_in", "T"], ["ch1_done", "shrine_in", "F"], ["yeonhwa_in", "dtown", "b"], ["cyclop_dead", "ruins2", "T"], ["ch2_done", "ruins2", "F"],
		["nadim_after", "dtown", "m"], ["gangmu_met", "stown", "g"], ["duel_done", "lake", "2"], ["ice_dead", "iceheart", "T"], ["ch3_done", "iceheart", "F"],
		["truth", "yeoul", "M"], ["redsam_dead", "lava2", "T"], ["mask_dead", "crater", "T"], ["eunseo_met", "foghome", "e"], ["tengu_dead", "tower2", "T"], ["cleared", "summit", "T"]]

## 본 이야기의 다음 목적지 [맵, 글자]
static func main_goal() -> Array:
	for x in steps():
		if G.f(x[0]): continue
		# 같은 지역 안의 잠긴 문: 먼저 해야 할 곳을 가리킨다
		if x[0] == "cyclop_dead" and G.map_id == "ruins2" and not G.f("ruins_door"): return ["ruins2", "G" if G.has_item("k_rkey") else "K"]
		if x[0] == "tengu_dead" and G.map_id == "tower2" and not G.f("tower_open"):
			for q in [["quiz1", "I"], ["quiz2", "J"], ["quiz3", "K"]]: if not G.f(q[0]): return ["tower2", q[1]]
		return [x[1], x[2]]
	return []

## 받은 의뢰의 목적지들 [[맵, 글자], ...]. 비어 있으면 정해진 장소가 없다.
static func quest_goal(id: String) -> Array:
	match id:
		"herb":
			if G.has_item("k_herb", 3): return [["yeoul", "G"]]
			var r := []
			for x in [["herb1", "road"], ["herb2", "forest1"], ["herb3", "forest2"]]: if not G.f(x[0]): r.append([x[1], "Y"])
			return r
		"honey":
			if G.has_item("honey"): return [["den", "B"]]
			for m in Maps.DATA:
				var cs: Array = Maps.DATA[m].get("chests", [])
				for i in cs.size(): if cs[i][0] == "honey" and not G.f("chest_%s:C%d" % [m, i]): return [[m, "C%d" % i]] if _open_area(m) else []
			return [["foot", "s"]] if G.f("truth") else []
		"bag": return [["dtown", "s"]] if G.f("got_bag") else [["dunes", "K"]]
		"hunt1": return [["dtown", "h"]] if G.f("hunt1_kill") else [["dunes", "X"]]
		"soup": return [["stown", "o"]] if G.f("soup_given") else [["lake", "g"]]
		"hunt2": return [["stown", "h"]] if G.f("hunt2_kill") else [["lake", "X"]]
		"ore":
			if G.has_item("k_ore", 3): return [["foot", "k"]]
			var r := []
			for x in [["lava1", 0], ["lava1", 1], ["lava2", 0]]: if not G.f("got_%s:O%d" % x): r.append([x[0], "O%d" % x[1]])
			return r
		"lullaby": return [["foghome", "e"]] if G.f("got_flute") else [["fogtown", "O"]]
	return []

## 여러 개를 모으는 의뢰의 지금 개수 "2/3". 모으는 의뢰가 아니거나 끝났으면 ""
static func quest_count(id: String) -> String:
	var n: Array = {"herb": ["k_herb", 3], "ore": ["k_ore", 3]}.get(id, [])
	if n.is_empty() or G.f(DB.QUESTS[id][5]): return ""
	return "%d/%d" % [mini(G.items.get(n[0], 0), n[1]), n[1]]

## 지금 말을 걸면 의뢰를 주는 사람 [맵, 글자]
const GIVERS := {"herb": ["yeoul", "G", "depart"], "honey": ["den", "B", "racoon_dead"], "bag": ["dtown", "s", ""], "hunt1": ["dtown", "h", ""], "soup": ["stown", "o", ""], "hunt2": ["stown", "h", ""], "ore": ["foot", "k", ""]}

## 아직 이야기가 닿지 않은 지역은 알려주지 않는다
static func _open_area(m: String) -> bool:
	return {"dunes": "yeonhwa_in", "ruins1": "yeonhwa_in", "ruins2": "yeonhwa_in", "lake": "gangmu_met", "icecave": "duel_done", "lava1": "truth", "lava2": "truth", "fogtown": "nightfall", "tower1": "eunseo_met", "tower2": "eunseo_met"}.get(m, "depart") in G.flags

## 메뉴에 보여 줄 위치 설명
static func where(g: Array) -> String:
	var e: Dictionary = Maps.DATA[g[0]].ents.get(g[1], {})
	var n: String = Maps.NAMES[g[0]]
	if e.has("who"): return n + " · " + DB.name_of(e.who)
	return n

# ================================================================ 길 찾기
static func _exits(m: String) -> Array:
	var r := []
	for k in Maps.DATA[m].get("ents", {}):
		var e: Dictionary = Maps.DATA[m].ents[k]
		if e.t == "exit" and (not e.has("cond") or G.cond(e.cond)): r.append([k, e.to])
	for k in Maps.DATA[m].get("doors", {}): r.append([k, Maps.DATA[m].doors[k].to])
	return r

## [첫 출구 글자, 거리]. 길이 없으면 ["", 999]
static func route(from: String, to: String) -> Array:
	if from == to: return ["", 0]
	var q := [[from, "", 0]]
	var seen := {from: 1}
	while q.size():
		var c: Array = q.pop_front()
		for x in _exits(c[0]):
			if seen.has(x[1]): continue
			seen[x[1]] = 1
			var first: String = x[0] if c[1] == "" else c[1]
			if x[1] == to: return [first, c[2] + 1]
			q.append([x[1], first, c[2] + 1])
	return ["", 999]

## to 에 가장 가까운 밝힌 등불 [맵, 거리]. here 는 뺀다
static func near_lamp(to: String, here := "") -> Array:
	var best := 999
	var via := ""
	for l in G.lamps:
		if l == here or not Maps.DATA.has(l): continue
		var d: int = route(l, to)[1]
		if d < best:
			best = d
			via = l
	return [via, best]

## 등불 이동 목록에서 '!'를 붙일 등불: 다음 이야기에 가장 가까운 곳. 지금 있는 곳이 같거나 더 가까우면 지금 있는 곳
static func goal_lamp() -> String:
	var g := main_goal()
	if g.is_empty() or not G.settings.guide: return ""
	var v := near_lamp(g[0], G.map_id)
	var d: int = route(G.map_id, g[0])[1]
	return G.map_id if d < 999 and d <= v[1] else v[0]

## 현재 맵에서 가리킬 글자와 안내말
static func hop(to: String) -> Array:
	var here := G.map_id
	var r := route(here, to)
	if r[1] <= 2: return [r[0], Maps.NAMES[_exit_to(here, r[0])]]
	var nl := near_lamp(to, here)
	var via: String = nl[0]
	if nl[1] + 1 < r[1]:
		var z := "Z" if Maps.DATA[here].ents.has("Z") else ""
		if z != "": return [z, "등불 이동: " + Maps.NAMES[via]]
		# 등불이 없는 곳이면 가장 가까운 등불 쪽으로
		var nd := 999
		var first := ""
		for l in G.lamps:
			var rr := route(here, l)
			if rr[1] < nd:
				nd = rr[1]
				first = rr[0]
		if first != "" and nd < r[1]: return [first, Maps.NAMES[_exit_to(here, first)]]
	if r[0] == "": return ["", ""]
	return [r[0], Maps.NAMES[_exit_to(here, r[0])]]

static func _exit_to(m: String, k: String) -> String:
	if Maps.DATA[m].ents.has(k): return Maps.DATA[m].ents[k].to
	return Maps.DATA[m].doors[k].to

# ================================================================ 표시 목록 만들기
func rebuild() -> void:
	marks = []
	if not G.settings.guide or main.world == null: return
	var g := main_goal()
	if g.size(): _goal(g, MAIN, "!")
	for q in DB.QUESTS:
		if G.f(DB.QUESTS[q][3]) and not G.f(DB.QUESTS[q][5]):
			for x in quest_goal(q): _goal(x, SUB, "?")
	for q in GIVERS:
		var v: Array = GIVERS[q]
		if v[0] == G.map_id and not G.f(DB.QUESTS[q][3]) and not G.f(DB.QUESTS[q][5]) and (v[2] == "" or G.f(v[2])): _add(v[1], GIVE, "…", "")

func _goal(g: Array, col: Color, sym: String) -> void:
	if g[0] == G.map_id:
		_add(g[1], col, sym, "")
		return
	var h := hop(g[0])
	if h[0] != "": _add(h[0], col, sym, h[1])

func _add(k: String, col: Color, sym: String, label: String) -> void:
	var w: World = main.world
	var sum := Vector2.ZERO
	var n := 0
	var ent: World.Ent = null
	for e in w.ents:
		if not e.on or (e.k != k and e.uid != "%s:%s" % [w.id, k] and e.uid != "%s:door%s" % [w.id, k]): continue
		if e.d.t == "chest" and G.f("chest_" + e.uid): continue
		ent = e
		for c in e.cells:
			sum += Vector2(c * World.TS) + Vector2(8, 8)
			n += 1
	if n == 0: return
	var p := sum / n
	for m in marks:
		if m.pos.distance_to(p) < 6:       # 같은 곳을 가리키면 하나로 (앞의 것이 우선)
			if m.label == "": m.label = label
			return
	marks.append({"pos": p, "col": col, "sym": sym, "label": label, "ent": ent, "lift": {"npc": 24, "boss": 40, "elite": 36, "flame": 38, "lamp": 32, "exit": 14, "trig": 14}.get(ent.d.t, 20)})

func _process(dt: float) -> void:
	tick -= dt
	if tick <= 0:
		tick = 0.25
		if main.world != null and is_instance_valid(main.world): rebuild()
		else: marks = []
	queue_redraw()

# ================================================================ 그리기
func _draw() -> void:
	if main.world == null or not is_instance_valid(main.world) or main.busy > 0: return
	var xf: Transform2D = main.world.get_viewport().get_canvas_transform()
	var bob := roundf(sin(Time.get_ticks_msec() * 0.006) * 2.0)
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		var wp: Vector2 = m.pos
		if is_instance_valid(m.ent.node) and m.ent.node is Actor: wp = m.ent.node.position + Vector2(0, -8)
		var p: Vector2 = (xf * wp).round()
		var box := Rect2(14, 30, 452, 226)
		if Rect2(0, 6, 480, 270).has_point(p):
			var q := p + Vector2(0, -m.lift + bob)
			q.y = maxf(q.y, 30)
			_bubble(q, m)
			if m.label != "": _label(q + Vector2(0, -19), m.label, m.col)
		elif m.sym != "…":
			# 화면 밖: 가장자리에서 방향을 가리킨다
			var c := Vector2(240, 135)
			var d := p - c
			var k := minf(absf((box.size.x / 2) / d.x) if d.x != 0 else 1e9, absf((box.size.y / 2) / d.y) if d.y != 0 else 1e9)
			var q := (box.get_center() + d * k).round()
			var n := d.normalized()
			_arrow(q + n * (4 + bob * 0.5), n, m.col)
			_bubble(q - n * 9 + Vector2(0, 5), m, false)
			if m.label != "": _label(q - n * 9 + Vector2(0, -15 if q.y > 60 else 16), m.label, m.col)

func _bubble(q: Vector2, m: Dictionary, tail := true) -> void: paint(self, q, m.sym, m.col, tail)

static func paint(ci: CanvasItem, q: Vector2, sym: String, col: Color, tail := true) -> void:
	var dark := Color("1a1420")
	ci.draw_rect(Rect2(q + Vector2(-6, -13), Vector2(12, 13)), dark)
	ci.draw_rect(Rect2(q + Vector2(-5, -12), Vector2(10, 11)), col)
	if tail:
		ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(5, 0), q + Vector2(0, 6)]), dark)
		ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-3, -1), q + Vector2(3, -1), q + Vector2(0, 3)]), col)
	match sym:
		"!":
			ci.draw_rect(Rect2(q + Vector2(-1, -11), Vector2(2, 5)), dark)
			ci.draw_rect(Rect2(q + Vector2(-1, -5), Vector2(2, 2)), dark)
		"?":
			ci.draw_rect(Rect2(q + Vector2(-3, -11), Vector2(5, 2)), dark)
			ci.draw_rect(Rect2(q + Vector2(1, -10), Vector2(2, 3)), dark)
			ci.draw_rect(Rect2(q + Vector2(-1, -8), Vector2(2, 2)), dark)
			ci.draw_rect(Rect2(q + Vector2(-1, -5), Vector2(2, 2)), dark)
		_: for k in 3: ci.draw_rect(Rect2(q + Vector2(-4 + k * 3, -7), Vector2(2, 2)), dark)

func _arrow(q: Vector2, n: Vector2, col: Color) -> void:
	var s := Vector2(-n.y, n.x)
	draw_colored_polygon(PackedVector2Array([q + n * 7, q + s * 7 - n * 3, q - s * 7 - n * 3]), Color("1a1420"))
	draw_colored_polygon(PackedVector2Array([q + n * 4.5, q + s * 4.5 - n * 1.5, q - s * 4.5 - n * 1.5]), col)

func _label(c: Vector2, s: String, col: Color) -> void:
	var w := UI.width(s, UI.small()) + 8
	var x := roundf(clampf(c.x - w / 2, 2, 478 - w))
	var y := clampf(c.y - 6, 21, 256)
	draw_rect(Rect2(x, y, w, 12), Color(0.06, 0.05, 0.1, 0.8))
	UI.text(self, Vector2(x + 4, y + 2), s, col, 0, 0, UI.small())