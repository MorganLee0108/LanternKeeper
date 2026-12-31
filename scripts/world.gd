class_name World
extends Node2D
## 필드: 맵 로드, 이동, 상호작용, 퍼즐, 필드 적.

const TS := 16

class Ent:
	var k := ""            # 지도 글자
	var d := {}            # 정의
	var uid := ""
	var cell := Vector2i.ZERO
	var cells: Array = []  # 차지하는 칸
	var node: Node2D
	var on := false
	var home := Vector2.ZERO
	var t := 0.0
	var vel := Vector2.ZERO
	var chase := false
	var stun := 0.0
	var troop: Array = []

var main
var id := ""
var d := {}
var b: MapB
var layer: Node2D
var player: Actor
var followers: Array[Actor] = []
var trail: Array[Vector2] = []
var cam: Camera2D
var ents: Array[Ent] = []
var by_cell := {}        # 칸 -> Ent (막는 물체/상호작용)
var zone := {}           # 칸 -> Ent (밟는 영역)
var last_cell := Vector2i(-1, -1)
var shake_t := 0.0
var shake_a := 0.0
var mod: CanvasModulate
var lamp_light: PointLight2D
var slide := Vector2.ZERO
var npc_nodes := {}      # who -> Actor (컷신용)
var near_ent: Ent
var grace := 0.0
var step_acc := 0.0
var torch_seq: Array = []
var shut_doors: Array[Vector2i] = []
static var _light_tex: GradientTexture2D

static func light_tex() -> GradientTexture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.7, 0.7, 0.7, 1), Color(0.25, 0.25, 0.25, 1), Color(0, 0, 0, 1)])
		_light_tex = GradientTexture2D.new()
		_light_tex.gradient = g
		_light_tex.width = 128
		_light_tex.height = 128
		_light_tex.fill = GradientTexture2D.FILL_RADIAL
		_light_tex.fill_from = Vector2(0.5, 0.5)
		_light_tex.fill_to = Vector2(1.0, 0.5)
	return _light_tex

func mk_light(p: Vector2, r: float, col: Color, e := 1.0) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex()
	l.texture_scale = r / 64.0
	l.color = col
	l.energy = e
	l.position = p
	return l

# ---------------------------------------------------------------- 맵 로드
func setup(m, map_id: String) -> void:
	main = m
	id = map_id
	d = Maps.DATA[id]
	b = MapB.new()
	b.build(id, d)
	var g := Sprite2D.new()
	g.centered = false
	g.texture = ImageTexture.create_from_image(b.ground)
	add_child(g)
	layer = Node2D.new()
	layer.y_sort_enabled = true
	add_child(layer)
	var doors: Dictionary = d.get("doors", {})
	for p in b.props:
		var s := Sprite2D.new()
		s.centered = false
		s.region_enabled = true
		var q: Array
		var foot := 0
		if p.has("name"):
			q = MapB.PROPS[p.name]
			s.texture = DB.tex(MapB.T + q[0])
			s.region_rect = Rect2(q[1] * TS, q[2] * TS, q[3] * TS, q[4] * TS)
			foot = q[4]
			if q[6] >= 0:
				# 들어갈 수 없는 집의 문은 막는다
				var dc := Vector2i(p.x + q[6], p.y + q[4] - 1)
				var open := false
				for k in doors:
					for mk in b.marks.get(k, []):
						if mk == Vector2i(p.x, p.y): open = true
				if not open and b.inside(dc.x, dc.y):
					b.solid[b.ix(dc.x, dc.y)] = 1
					shut_doors.append(dc)
		else:
			q = p.tile
			s.texture = DB.tex(MapB.T + q[0])
			s.region_rect = Rect2(q[1] * TS, q[2] * TS, TS, TS)
			foot = 1
		# y 정렬 기준을 물체 바닥으로
		s.position = Vector2(p.x * TS, (p.y + foot) * TS - 2)
		s.offset = Vector2(0, -foot * TS + 2)
		layer.add_child(s)
	_spawn_ents(doors)
	player = Actor.new().setup(load(DB.CH % "Boy"))
	layer.add_child(player)
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = maxi(b.w * TS, UI.W)
	cam.limit_bottom = maxi(b.h * TS, UI.H)
	if b.w * TS < UI.W:
		cam.limit_left = -(UI.W - b.w * TS) / 2
		cam.limit_right = b.w * TS + (UI.W - b.w * TS) / 2
	if b.h * TS < UI.H:
		cam.limit_top = -(UI.H - b.h * TS) / 2
		cam.limit_bottom = b.h * TS + (UI.H - b.h * TS) / 2
	add_child(cam)
	mod = CanvasModulate.new()
	add_child(mod)
	lamp_light = mk_light(Vector2.ZERO, 92, Color("ffd9a0"), 0.9)
	add_child(lamp_light)
	refresh_tint()
	refresh()
	sync_followers()
	cam.make_current()

func refresh_tint() -> void:
	var dark: float = d.get("dark", 0.0)
	var c := Color.WHITE.lerp(Color(0.22, 0.24, 0.42), dark)
	if id in ["yeoul", "road", "yeoul_home"] and G.f("festival") and not G.f("depart"): c = Color(0.42, 0.42, 0.72)
	elif id == "fogtown" or id == "foghome": c = Color(0.72, 0.74, 0.9)
	elif G.f("nightfall") and not G.f("dawn") and not d.has("dark"): c = Color(0.5, 0.48, 0.74)
	mod.color = c
	lamp_light.enabled = c.v < 0.9 or dark > 0.0
	lamp_light.energy = 0.9 if c.v < 0.8 else 0.5
	_light_level()

func _spawn_ents(doors: Dictionary) -> void:
	var defs: Dictionary = d.get("ents", {})
	var chests: Array = d.get("chests", [])
	var troops: Dictionary = d.get("troops", {})
	var pd: Dictionary = d.get("props", {})
	for k in b.marks:
		var n := 0
		for m in b.marks[k]:
			var def := {}
			if troops.has(k): def = {"t": "enemy"}
			elif k == "C": def = {"t": "chest", "loot": chests[n]}
			elif defs.has(k): def = defs[k]
			if def.is_empty(): continue
			var e := Ent.new()
			e.k = k
			e.d = def
			e.uid = "%s:%s%d" % [id, k, n]
			e.cell = m
			if def.t == "enemy":
				e.troop = troops[k][hash(e.uid) % troops[k].size()]
			if pd.has(k) and def.t in ["look", "flame", "gate"]:
				var q: Array = MapB.PROPS[pd[k]]
				for yy in q[4]:
					for xx in q[3]: e.cells.append(m + Vector2i(xx, yy))
			elif pd.has(k):
				e.cell = m + Vector2i(1, MapB.PROPS[pd[k]][4])
				e.cells = [e.cell]      # 소품 앞바닥에 놓인 물건
			elif def.t in ["exit", "trig", "gate"]: e.cells = [m, m + Vector2i(1, 0), m + Vector2i(0, 1), m + Vector2i(1, 1)]
			elif def.t == "flame": e.cells = [m, m + Vector2i(1, 0), m + Vector2i(0, 1), m + Vector2i(1, 1)]
			elif def.t in ["boss", "elite"]: e.cells = [m, m + Vector2i(1, 0)]
			elif def.t == "look" and def.has("spr"):      # 넓은 물건은 그림 너비만큼 막는다
				for xx in def.spr[3]: e.cells.append(m + Vector2i(xx, 0))
			else: e.cells = [m]
			ents.append(e)
			n += 1
	for k in doors:
		for m in b.marks[k]:
			var q: Array = MapB.PROPS[pd[k]]
			var e := Ent.new()
			e.k = k
			e.d = {"t": "exit", "to": doors[k].to, "at": doors[k].at, "door": true}
			e.uid = id + ":door" + k
			e.cell = m + Vector2i(q[6], q[4] - 1)
			e.cells = [e.cell]
			ents.append(e)

	# 잠긴 집의 문도 두드려 볼 수 있다 (집 자체에 글이 있으면 그쪽을 쓴다)
	for c in shut_doors:
		if ents.any(func(x): return x.cells.has(c)): continue
		var e := Ent.new()
		e.k = "shut"
		e.d = {"t": "look", "ev": "shut_door"}
		e.uid = "%s:shut%d_%d" % [id, c.x, c.y]
		e.cell = c
		e.cells = [c]
		ents.append(e)

func _sprite(sheet: String, r: Rect2, foot_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = DB.tex(sheet)
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.offset = Vector2(0, -foot_y)
	return s

func feet(c: Vector2i) -> Vector2: return Vector2(c.x * TS + 8, c.y * TS + 13)
func cell_of(p: Vector2) -> Vector2i: return Vector2i(floori(p.x / TS), floori((p.y - 3) / TS))

func _make_node(e: Ent) -> void:
	var p := Vector2(e.cell * TS)
	var t: String = e.d.t
	match t:
		"npc":
			var a := Actor.new().setup(load(DB.CH % DB.PEOPLE[e.d.who][1]))
			a.position = feet(e.cell)
			a.dir = e.d.get("dir", 0)
			if e.d.who in ["mask", "mumyeong"]: a.glow = true
			e.node = a
			npc_nodes[e.d.who] = a
		"boss", "elite":
			var en: Dictionary = DB.ENEMIES[e.d.id]
			var a := Actor.new()
			if t == "boss" and en.has("boss"): a.setup(DB.enemy_sheet(e.d.id), en.fw, true)
			else:
				a.setup(DB.enemy_sheet(e.d.id))
				a.scale = Vector2(2, 2)
			a.position = feet(e.cell) + Vector2(8, 0)
			e.node = a
			npc_nodes[e.d.id] = a
		"enemy":
			var a := Actor.new().setup(DB.enemy_sheet(e.troop[0]))
			a.position = feet(e.cell)
			e.node = a
			e.home = a.position
			e.t = randf() * 2.0
		"chest":
			e.node = _sprite("Items/Treasure/LittleTreasureChest", Rect2(0, 0, 16, 16), 14)
			e.node.position = p + Vector2(0, 14)
		"lamp":
			e.node = _sprite(MapB.T + "TilesetElement", Rect2(6 * 16, 3 * 16, 16, 32), 30)
			e.node.position = p + Vector2(0, 14)
			var l := mk_light(Vector2(8, -18), 70, Color("ffc27a"), 0.85)
			e.node.add_child(l)
		"flame":
			e.node = _sprite(MapB.T + "TilesetTowers", Rect2(12 * 16, 0, 32, 32), 30)
			e.node.position = p + Vector2(0, 30)
		"torch":
			e.node = _sprite(MapB.T + "TilesetDungeon", Rect2(4 * 16, 3 * 16, 16, 16), 14)
			e.node.position = p + Vector2(0, 14)
		"gate":
			var n := Node2D.new()
			for c in e.cells:
				var s := _sprite(MapB.T + "TilesetDungeon", Rect2(4 * 16, 16, 16, 16), 0)
				s.position = Vector2(c * TS) - p
				n.add_child(s)
			n.position = p
			e.node = n
		"block":
			e.node = _sprite(MapB.T + "TilesetHouse", Rect2(2 * 16, 18 * 16, 16, 16), 14)
			e.node.position = p + Vector2(0, 14)
		"plate":
			e.node = _sprite(MapB.T + "TilesetDungeon", Rect2(0, 16, 16, 16), 0)
			e.node.position = p
			e.node.z_index = -1
		"lever":
			e.node = _sprite(MapB.T + "TilesetDungeon", Rect2(4 * 16, 2 * 16, 16, 16), 14)
			e.node.position = p + Vector2(0, 14)
		"tele":
			var s := _sprite("FX/Magic/Circle/SpriteSheetSpark2", Rect2(0, 0, 32, 32), 0)
			s.position = p + Vector2(-8, -8)
			s.modulate = Color(0.75, 0.6, 1.0)
			e.node = s
			e.node.add_child(mk_light(Vector2(16, 16), 34, Color("b89aff"), 0.8))
		"tag":
			e.node = _sprite("Items/Object/Paper", Rect2(4, 4, 16, 16), 14)
			e.node.position = p + Vector2(0, 14)
			e.node.add_child(mk_light(Vector2(8, -8), 26, Color("fff0b0"), 0.9))
		"ore":
			e.node = _sprite("Items/Resource/GemRed", Rect2(0, 0, 15, 15), 14)
			e.node.position = p + Vector2(0, 14)
		_:
			if e.d.has("spr"):
				var q: Array = e.d.spr
				e.node = _sprite(MapB.T + q[0], Rect2(q[1] * 16, q[2] * 16, q[3] * 16, q[4] * 16), q[4] * 16 - 2)
				e.node.position = p + Vector2(0, 14)
	if e.node:
		if t == "plate" or t == "tele":
			add_child(e.node)
			move_child(e.node, 1)
		else: layer.add_child(e.node)

func _wanted(e: Ent) -> bool:
	if not G.cond(e.d.get("cond", "")) and e.d.t != "exit": return false
	match e.d.t:
		"enemy": return not G.dead_enemies.has(e.uid)
		"tag": return not G.tags.has(e.d.id)
		"ore": return G.f("got_" + e.uid) == 0
	return true

## 플래그가 바뀐 뒤 개체의 등장/퇴장을 갱신한다.
func refresh() -> void:
	for e in ents:
		var want := _wanted(e)
		if want and not e.on:
			e.on = true
			_make_node(e)
		elif not want and e.on:
			e.on = false
			if e.node:
				if e.d.t == "gate": Snd.sfx("switch")
				e.node.queue_free()
				e.node = null
		if e.on: _restyle(e)
		if e.d.has("shut"): _shut(e)
	reindex()
	_light_level()

## 막힌 길의 그림: 조건이 풀리면 사라진다. 충돌은 없고, 되돌려 보내는 일은 출구가 한다.
static var _puff_tex: GradientTexture2D
func _shut(e: Ent) -> void:
	var closed := not G.cond(e.d.get("cond", ""))
	if not closed:
		if e.node: e.node.queue_free()
		e.node = null
		return
	if e.node: return
	var n := Node2D.new()
	n.position = Vector2(e.cell * TS) + Vector2(16, 30)
	e.node = n
	layer.add_child(n)
	if e.d.shut == "snow":      # 눈사태: 바위와 눈더미
		for x in [["snowrock", -28, -12], ["snowrock", -16, 2], ["icerock", -2, -10], ["snowrock", 2, 4]]:
			var q: Array = MapB.PROPS[x[0]]
			var s := _sprite(MapB.T + q[0], Rect2(q[1] * TS, q[2] * TS, q[3] * TS, q[4] * TS), 30)
			s.position = Vector2(x[1], x[2])
			n.add_child(s)
		return
	if _puff_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = g
		_puff_tex.width = 48
		_puff_tex.height = 48
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(1.0, 0.5)
	n.z_index = 5
	var col := Color("f7dfae") if e.d.shut == "sand" else Color("dfe6f2")
	# 길 안쪽으로 조금 밀어 화면 가장자리에서 잘리지 않게
	var inward := Vector2(16 if e.cell.x < 4 else (-20 if e.cell.x > b.w - 5 else 0), 22 if e.cell.y < 4 else 0)
	for i in 9:
		var s := Sprite2D.new()
		s.texture = _puff_tex
		s.scale = Vector2(1.5, 0.9)
		s.modulate = Color(col, 0.75)
		var p := Vector2((i % 3 - 1) * 22, (i / 3 - 1) * 14 - 12) + inward
		s.position = p
		n.add_child(s)
		var tw := s.create_tween().set_loops()
		var far := Vector2(10 if i % 2 else -10, 3)
		tw.tween_property(s, "position", p + far, 1.6 + i * 0.13).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "position", p - far, 1.6 + i * 0.13).set_trans(Tween.TRANS_SINE)

## 밝은 낮에는 등불 빛을 약하게 해서 화면이 타지 않게 한다.
func _light_level() -> void:
	if mod == null: return
	var k := clampf((0.98 - mod.color.g) * 2.2, 0.2, 1.0)
	for l in layer.find_children("*", "PointLight2D", true, false):
		if not l.has_meta("e"): l.set_meta("e", l.energy)
		l.energy = l.get_meta("e") * k

func _restyle(e: Ent) -> void:
	match e.d.t:
		"chest": (e.node as Sprite2D).region_rect.position.x = 16 if G.f("chest_" + e.uid) else 0
		"flame":
			var lit := G.f(e.d.lit) == 1 and (G.f("nightfall") == 0 or G.f("dawn") == 1)      # 밤이 덮치면 밝힌 대등불도 꺼진다
			(e.node as Sprite2D).region_rect.position.x = (12 if lit else 16) * 16
			if lit and e.node.get_child_count() == 0: e.node.add_child(mk_light(Vector2(16, -20), 130, Color("ffb35a"), 1.1))
			elif not lit and e.node.get_child_count() > 0: e.node.get_child(0).queue_free()
		"torch":
			var lit: bool = e.d.id in torch_seq or G.f("shrine_open") == 1
			(e.node as Sprite2D).region_rect.position.x = (3 if lit else 4) * 16
			if lit and e.node.get_child_count() == 0: e.node.add_child(mk_light(Vector2(8, -8), 44, Color("ffb35a"), 0.9))
			elif not lit and e.node.get_child_count() > 0: e.node.get_child(0).queue_free()
		"lever": (e.node as Sprite2D).region_rect.position.x = (6 if G.f(e.d.flag) else 4) * 16
		"plate": (e.node as Sprite2D).region_rect.position.x = 16 if G.f(e.d.flag) or _block_at(e.cell) else 0

func reindex() -> void:
	by_cell.clear()
	zone.clear()
	for e in ents:
		if not e.on: continue
		match e.d.t:
			"exit", "trig", "tele", "plate":
				for c in e.cells: zone[c] = e
			"enemy": pass
			_:
				for c in e.cells: by_cell[c] = e

func _block_at(c: Vector2i) -> bool:
	for e in ents:
		if e.d.t == "block" and e.cell == c: return true
	return false

# ---------------------------------------------------------------- 충돌
func blocked(c: Vector2i) -> bool:
	if b.is_solid(c.x, c.y):
		return true
	if by_cell.has(c):
		var e: Ent = by_cell[c]
		return not (e.d.t == "look" and not e.d.has("spr"))
	return false

func free_at(p: Vector2) -> bool:
	for o in [Vector2(-5, -5), Vector2(4, -5), Vector2(-5, 0), Vector2(4, 0)]:
		if blocked(Vector2i(floori((p.x + o.x) / TS), floori((p.y + o.y) / TS))): return false
	return true

func _step(p: Vector2, v: Vector2) -> Vector2:
	var q := p
	if v.x != 0 and free_at(q + Vector2(v.x, 0)): q.x += v.x
	elif v.x != 0 and v.y == 0:      # 모서리 미끄러짐 보정
		for s in [1, -1]:
			if free_at(q + Vector2(v.x, s * 6)):
				if free_at(q + Vector2(0, s * absf(v.x))): q.y += s * absf(v.x)
				break
	if v.y != 0 and free_at(q + Vector2(0, v.y)): q.y += v.y
	elif v.y != 0 and v.x == 0:
		for s in [1, -1]:
			if free_at(q + Vector2(s * 6, v.y)):
				if free_at(q + Vector2(s * absf(v.y), 0)): q.x += s * absf(v.y)
				break
	return q

# ---------------------------------------------------------------- 도착 위치
func spawn_at(at: String, look := -1) -> void:
	var c := Vector2i(b.w / 2, b.h / 2)
	var out := 0
	for e in ents:
		if e.k == at and e.d.t == "exit":
			c = e.cell
			if e.d.has("door"): c += Vector2i(0, 1)
			else:
				# 맵 안쪽 방향으로 두 칸
				for o in [[0, -2, 1], [0, 2, 0], [2, 0, 3], [-2, 0, 2]]:
					var q: Vector2i = e.cell + Vector2i(o[0], o[1])
					if b.inside(q.x, q.y) and not b.is_solid(q.x, q.y) and not zone.has(q):
						c = q
						out = o[2]
						break
			break
	place(feet(c) + (Vector2(8, 0) if not b.is_solid(c.x + 1, c.y) and not by_cell.has(c + Vector2i(1, 0)) and not zone.has(c + Vector2i(1, 0)) else Vector2.ZERO), out if look < 0 else look)

func mark(k: String, n := 0) -> Vector2: return feet(b.marks[k][n])

func place(p: Vector2, look := 0) -> void:
	if not free_at(p):      # 안전장치: 가장 가까운 빈 칸
		var best := p
		var bd := 1e9
		for y in b.h:
			for x in b.w:
				var q := feet(Vector2i(x, y))
				if q.distance_squared_to(p) < bd and free_at(q) and not zone.has(Vector2i(x, y)):
					bd = q.distance_squared_to(p)
					best = q
		p = best
	player.position = p
	player.dir = look
	last_cell = cell_of(p)
	trail.clear()
	for f in followers: f.position = p
	cam.position = p.round()
	cam.reset_smoothing()
	grace = 1.0
	slide = Vector2.ZERO

func sync_followers() -> void:
	for f in followers: f.queue_free()
	followers.clear()
	if d.get("indoor", false): return
	for i in range(1, G.party.size()):
		var a := Actor.new().setup(load(DB.CH % DB.HEROES[G.party[i].id].spr))
		a.position = player.position if player else Vector2.ZERO
		layer.add_child(a)
		followers.append(a)

# ---------------------------------------------------------------- 프레임
func shake(a: float, t: float) -> void:
	if G.settings.shake:
		shake_a = a
		shake_t = t

func _process(dt: float) -> void:
	if player == null: return
	dt = minf(dt, 0.05)
	_animate(dt)
	cam.position = player.position.round() if main.cam_target == null else (main.cam_target as Vector2).round()
	if shake_t > 0:
		shake_t -= dt
		cam.offset = Vector2(randf_range(-shake_a, shake_a), randf_range(-shake_a, shake_a)).round()
	else: cam.offset = Vector2.ZERO
	lamp_light.position = player.position + Vector2(0, -8)
	lamp_light.texture_scale = (92.0 + sin(Time.get_ticks_msec() * 0.005) * 2.5) / 64.0
	if main.busy > 0:
		player.moving = main.cutscene_walk
		for f in followers: f.moving = false
		_mark_near(null)
		return
	grace = maxf(0.0, grace - dt)
	_control(dt)
	if main.busy > 0: return
	_enemies(dt)
	_wanderers(dt)

func _animate(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for e in ents:
		if e.on and e.node and e.d.t == "tele": (e.node as Sprite2D).region_rect.position.x = 32 * (int(t * 7) % 5)
		elif e.on and e.node and e.d.t == "tag": (e.node as Sprite2D).offset.y = -14 + roundf(sin(t * 3) * 2)

func _control(dt: float) -> void:
	var v := Vector2.ZERO
	var sp := 78.0
	if slide != Vector2.ZERO: v = slide
	else:
		v = Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
		if G.bot: v = main.bot_dir
		if v.length() > 1: v = v.normalized()
		var run := Input.is_action_pressed("dash")
		if G.settings.dash: run = G.touch or not run
		if run or G.bot: sp = 124.0
	player.moving = v != Vector2.ZERO and slide == Vector2.ZERO
	if v != Vector2.ZERO:
		if slide == Vector2.ZERO:
			if absf(v.x) > absf(v.y): player.dir = 3 if v.x > 0 else 2
			else: player.dir = 0 if v.y > 0 else 1
		var c0 := cell_of(player.position)
		var on_ice := b.inside(c0.x, c0.y) and b.ice[b.ix(c0.x, c0.y)] == 1
		if on_ice and slide == Vector2.ZERO:
			# 얼음: 축 하나로 정렬한 뒤 끝까지 미끄러진다
			slide = Actor.DIRS[player.dir]
			player.position = feet(c0)
			Snd.sfx("whoosh", 1.3)
		var old := player.position
		if slide != Vector2.ZERO:
			var q := player.position + slide * 150.0 * dt
			var nc := cell_of(q)
			if free_at(q):
				player.position = q
				if not (b.ice[b.ix(nc.x, nc.y)] == 1):
					if cell_of(q - slide * 9.0) == nc: slide = Vector2.ZERO
			else:
				player.position = feet(c0)
				slide = Vector2.ZERO
		else: player.position = _step(player.position, v * sp * dt)
		var moved := old.distance_to(player.position)
		if moved > 0.01:
			if trail.is_empty() or trail[0].distance_to(player.position) >= 2.0: trail.push_front(player.position)
			if trail.size() > 60: trail.resize(60)
			step_acc += moved
		if moved < 0.01 and slide == Vector2.ZERO: _push(player.dir, dt)
		else: push_t = 0.0
	_follow()
	_look()
	var c := cell_of(player.position)
	if c != last_cell:
		last_cell = c
		G.steps += 1
		if zone.has(c) and _enter(zone[c]): return
	if G.hit("ok") or main.bot_act:
		main.bot_act = false
		if near_ent and slide == Vector2.ZERO: main.interact(near_ent)
	elif G.hit("menu") or G.hit("back"): main.open_menu()

func _follow() -> void:
	for i in followers.size():
		var ti := (i + 1) * 8
		if ti < trail.size():
			var f := followers[i]
			var np := trail[ti]
			f.moving = player.moving and f.position.distance_to(np) > 0.3
			if f.position.distance_to(np) > 0.3: f.face(np)
			f.position = np
		else: followers[i].moving = false

## 넓은 이벤트 줄은 어디로 들어와도 가운데로 걸어가 선 뒤에 시작한다 (대화 장면 구도 고정)
func stage_pos(e: Ent, c: Vector2i) -> Vector2:
	var lo := INF
	var hi := -INF
	for x in ents:
		if x.on and x.k == e.k:
			lo = minf(lo, x.cell.x * TS)
			hi = maxf(hi, x.cell.x * TS + 32.0)
	return Vector2(roundf((lo + hi) / 2), feet(c).y)      # 높이도 칸에 맞춘다: 바로 아래 등불에 발이 끼지 않게

func _staged(e: Ent) -> void:
	var goal := stage_pos(e, cell_of(player.position))
	main.busy += 1
	if G.bot: player.position = goal
	main.cutscene_walk = true
	while player.position != goal:
		var to := Vector2(player.position.x, goal.y) if player.position.y != goal.y else goal
		player.face(to)
		player.position = player.position.move_toward(to, 100 * get_process_delta_time())
		if trail.is_empty() or trail[0].distance_to(player.position) >= 2.0: trail.push_front(player.position)
		if trail.size() > 60: trail.resize(60)
		await get_tree().process_frame
		player.moving = true
		_follow()
	main.cutscene_walk = false
	player.moving = false
	for f in followers: f.moving = false
	player.dir = 1
	last_cell = cell_of(player.position)
	main.busy -= 1
	main.run_event(e.d.ev, e)

func _enter(e: Ent) -> bool:
	match e.d.t:
		"exit":
			if not G.cond(e.d.get("cond", "")):
				var back: Vector2 = -Actor.DIRS[player.dir] * 14.0
				main.run_event(e.d.deny, e, back)
				return true
			main.go(e.d.to, e.d.at, e.d.get("door", false))
			return true
		"trig":
			slide = Vector2.ZERO
			if e.d.get("mid", false): _staged(e)
			else: main.run_event(e.d.ev, e)
			return true
		"tele":
			for x in ents:
				if x.d.t == "tele" and x.k == e.d.to:
					main.teleport(feet(x.cell))
					return true
	return false

func _look() -> void:
	near_ent = null
	var dv: Vector2 = Actor.DIRS[player.dir]
	for r in [11.0, 19.0]:
		var c := cell_of(player.position + dv * r + Vector2(0, 0))
		if by_cell.has(c):
			var e: Ent = by_cell[c]
			if e.d.t in ["block"] or (e.d.t == "gate" and not e.d.has("ev")): continue
			if e.d.t == "chest" and G.f("chest_" + e.uid): continue
			if e.d.t in ["npc", "look", "flame"] and e.d.get("ev", "") == "": continue
			near_ent = e
			break
	_mark_near(near_ent)

var _marked: Actor
func _mark_near(e: Ent) -> void:
	if is_instance_valid(_marked): _marked.near = false
	_marked = null
	if e and e.node is Actor:
		_marked = e.node
		_marked.near = true

# ---------------------------------------------------------------- 돌 밀기
var push_t := 0.0
func _push(dir: int, dt: float) -> void:
	var dv: Vector2 = Actor.DIRS[dir]
	var c := cell_of(player.position + dv * 9.0)
	if not by_cell.has(c) or by_cell[c].d.t != "block": return
	push_t += dt
	if push_t < 0.25: return
	push_t = 0.0
	push_block(by_cell[c], Vector2i(dv))

func push_block(e: Ent, dv: Vector2i) -> bool:
	var to := e.cell + dv
	if blocked(to) or (zone.has(to) and zone[to].d.t != "plate"): return false
	e.cell = to
	e.cells = [to]
	Snd.sfx("push")
	create_tween().tween_property(e.node, "position", Vector2(to * TS) + Vector2(0, 14), 0.18)
	reindex()
	var plates := 0
	var on := 0
	var flag := ""
	for x in ents:
		if x.d.t == "plate":
			plates += 1
			flag = x.d.flag
			if _block_at(x.cell): on += 1
			_restyle(x)
	if zone.has(to): Snd.sfx("switch")
	if plates > 0 and on == plates and not G.f(flag):
		G.setf(flag)
		Snd.jingle("quest")
		shake(2, 0.4)
		refresh()
		G.toast.emit("어딘가에서 문이 열렸다!", "")
	return true

# ---------------------------------------------------------------- 필드 적
func _enemies(dt: float) -> void:
	for e in ents:
		if not e.on or e.d.t != "enemy": continue
		var a := e.node as Actor
		if e.stun > 0:
			e.stun -= dt
			a.moving = false
			a.flash = 0.2
			continue
		var to := player.position - a.position
		var dist := to.length()
		var was := e.chase
		var aware: bool = dist < 72 and (dist < 34 or Actor.DIRS[a.dir].dot(to.normalized()) > 0.2)
		if e.chase: e.chase = dist < 120 and a.position.distance_to(e.home) < 150
		elif aware and grace <= 0: e.chase = true
		if e.chase and not was:
			a.show_emote(22, 0.7)
			Snd.sfx("alert")
		if e.chase:
			e.vel = to.normalized() * 62.0
		else:
			e.t -= dt
			if e.t <= 0:
				e.t = randf_range(0.6, 2.2)
				if a.position.distance_to(e.home) > 40: e.vel = (e.home - a.position).normalized() * 28.0
				elif randf() < 0.45: e.vel = Vector2.ZERO
				else: e.vel = Actor.DIRS[randi() % 4] * 28.0
		var np := _step(a.position, e.vel * dt)
		var nc := cell_of(np)
		if zone.has(nc) and zone[nc].d.t in ["exit", "tele"]: np = a.position
		a.moving = a.position.distance_to(np) > 0.01
		if e.vel.length() > 1:
			if absf(e.vel.x) > absf(e.vel.y): a.dir = 3 if e.vel.x > 0 else 2
			else: a.dir = 0 if e.vel.y > 0 else 1
		a.position = np
		if a.position.distance_to(player.position) < 13 and grace <= 0 and slide == Vector2.ZERO:
			main.field_battle(e, not e.chase)
			return

func _wanderers(dt: float) -> void:
	for e in ents:
		if not e.on or not e.d.get("wander", false): continue
		var a := e.node as Actor
		if e.vel != Vector2.ZERO:
			var goal := feet(e.cell)
			a.position = a.position.move_toward(goal, 26 * dt)
			a.moving = true
			if a.position.distance_to(goal) < 0.5:
				e.vel = Vector2.ZERO
				a.moving = false
			continue
		e.t -= dt
		if e.t > 0: continue
		e.t = randf_range(1.2, 3.5)
		if near_ent == e: continue
		var dir := randi() % 4
		a.dir = dir
		var c := e.cell + Vector2i(Actor.DIRS[dir])
		var start: Vector2i = b.marks[e.k][0]
		if blocked(c) or zone.has(c) or absi(c.x - start.x) > 3 or absi(c.y - start.y) > 2: continue
		if feet(c).distance_to(player.position) < 22: continue
		e.cell = c
		e.cells = [c]
		e.vel = Vector2.ONE
		reindex()

func find_ent(k: String) -> Ent:
	for e in ents: if e.k == k: return e
	return null
