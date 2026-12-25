extends RefCounted
## 실제 키 입력만으로 처음부터 끝까지 플레이하는 로봇.
## godot --path . --fixed-fps 60 --disable-vsync -- --test-play [캡처 폴더]

const D4 := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
const KEY := ["down", "up", "left", "right"]
## 문법: 글자=조사, >글자=밟기, $=상자 전부, *=적 전부, #=장비 정리, #상점=구입, @맵=등불 이동, B!=돌 퍼즐, M!=메뉴 둘러보기
const ROUTE := [
	["yeoul_home", "D >1"], ["yeoul", "M g b k N D G #yeoul M! >2"], ["road", "$ * O Y >1"], ["yeoul", "Z M G Q #yeoul >2"], ["road", "* >2"],
	["forest1", "Z $ * Y Z >2"], ["forest2", ">X Z $ Y * Z >1"], ["forest1", "Z * Z >3"], ["den", "$ * >1"], ["forest1", "Z >3"], ["den", ">R $ #"], ["den", ">1"],
	["forest1", "Z >2"], ["forest2", "Z >2"], ["shrine", "$ * H J K I >1"], ["forest2", "Z * Z >2"], ["shrine", ">2"], ["shrine_in", "Z # >T F N @yeoul"],
	["yeoul", "G #yeoul Z @forest2"], ["forest2", ">3"], ["dtown", "s m n h y W E b #desert Z >2"],
	["dunes", "Z $ K * Z >2"], ["ruins1", "B! $ * >1"], ["dunes", "Z >2"], ["ruins1", "B! >2"], ["ruins2", "Z $ * K Z G N Z >T F Z @dunes"], ["dunes", "Z X Z >1"],
	["dtown", "m h s #desert Z >3"], ["snowpass", "$ * Z >2"], ["stown", "Z g o h #snow >M"], ["ghouse", "S >1"], ["stown", "Z >2"], ["lake", "g $ >2"], ["icecave", "Z >1"], ["lake", ">1"],
	["stown", "o h #snow Z >2"], ["lake", "* >1"], ["stown", "Z >2"], ["lake", "X >1"], ["stown", "h Z >2"], ["lake", ">2"], ["icecave", "Z $ * Z >2"], ["iceheart", "Z # >T F Z @yeoul"],
	["yeoul", "M"], ["yeoul", "Z @forest1"], ["forest1", ">3"], ["den", "B B >1"], ["forest1", "Z @stown"], ["stown", "#snow >3"], ["foot", "Z m k $ * Z #volcano >2"], ["lava1", "$ O * >1"], ["foot", "Z >2"], ["lava1", ">2"], ["lava2", "Z $ O * Z >T Z @foot"],
	["foot", "k #volcano Z @lava2"], ["lava2", "Z >2"], ["crater", ">T"], ["fogtown", "Z G g k N b L Q #fog >H"], ["foghome", "T e >1"], ["fogtown", "O >H"], ["foghome", "e >1"],
	["fogtown", "Z #fog >2"], ["tower1", "Z $ * Z >2"], ["tower2", "$ * H I J K Z >T Z >2"], ["summit", "Z >T"]]

var t: Node
var main
var dir := ""
var step := 0
var goals: PackedStringArray = []
var cool := 0
var held := ""
var frames := 0
var stuck := 0
var act := {}
var act_u = null
var travel_to := ""
var plan: Array = []
var plan_i := -1
var queue: Array = []
var done := false
var shot_n := 0
var losses := 0
var fights := 0
var last_bn = null
var menu_t := 0
var seen_kinds := {}
var move_dir := ""
var nopath := 0
var rec := ""            # 체크포인트를 남길 폴더
var seg_to := -1         # 이 단계에 닿으면 멈추고 다음 체크포인트와 비교
var seg_dir := ""
var seg_out := ""

func play(tests: Node, a: Array) -> void:
	t = tests
	main = t.main
	G.bot = false
	G.settings.text = 1
	G.settings.tut = true
	if a.size() > 1 and a[1] == "record":
		rec = a[2]
		DirAccess.make_dir_recursive_absolute(rec)
	elif a.size() > 1:
		dir = a[1]
		DirAccess.make_dir_recursive_absolute(dir)
	for i in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(i)))
	t.get_tree().process_frame.connect(tick)
	main.title()
	await finish()

## 구간 플레이: --test-seg <시작 단계> <끝 단계|-1> <시작 상태 파일> <체크포인트 폴더> <결과 파일> [캡처 폴더]
func segment(tests: Node, a: Array) -> void:
	t = tests
	main = t.main
	G.bot = false
	G.settings.text = 1
	G.settings.tut = true
	G.user_dir = "user://test_seg%s_" % a[1]      # 동시에 돌아도 저장이 섞이지 않게
	seg_to = int(a[2])
	seg_dir = a[4]
	seg_out = a[5]
	if a.size() > 6:
		dir = a[6]
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(G.slot_path(3), FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(a[3]))
	f.close()
	if not G.load_game(3):
		t.bad("cannot load checkpoint " + a[3])
		return
	plan_i = int(a[1]) - 1
	G.playing = true
	main.load_map(G.map_id)
	main.world.place(G.pos, G.dir)
	main.fader.color.a = 0
	t.get_tree().process_frame.connect(tick)
	await finish()
	for i in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(i)))

## 제목 화면에서 새 게임을 시작해 조작이 가능해질 때까지. 결과가 0번 체크포인트와 같아야 한다
func opening(tests: Node) -> void:
	G.user_dir = "user://test_open_"
	seg_to = 0
	seg_dir = "res://tests/ckpt"
	seg_out = "user://test_open_end.json"
	await play(tests, ["--test-opening"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(seg_out))

func state() -> String:
	G.pos = main.world.player.position
	G.dir = main.world.player.dir
	G.save_game(8)
	var s := FileAccess.get_file_as_string(G.slot_path(8))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(8)))
	return s

func write(path: String, s: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(s)
	f.close()

## 이야기 진행에 관계된 것만 비교한다 (레벨·금화처럼 운에 따라 달라지는 값은 제외)
static func essence(d: Dictionary) -> Dictionary:
	var tags: Array = d.tags.duplicate()
	var lamps: Array = d.lamps.duplicate()
	tags.sort()
	lamps.sort()
	var keys: Array = d.items.keys().filter(func(k): return DB.ITEMS[k].type == "key" and d.items[k] > 0)
	keys.sort()
	return {"map": d.map, "obj": d.obj, "tags": tags, "lamps": lamps, "keys": keys, "party": d.party.map(func(h): return h.id), "flags": d.flags}

func seg_end() -> void:
	var now := state()
	write(seg_out, now)
	var a := essence(JSON.parse_string(now))
	var b := essence(JSON.parse_string(FileAccess.get_file_as_string("%s/%02d.json" % [seg_dir, seg_to])))
	var diff := []
	for k in a:
		if k == "flags":
			for x in a.flags: if a.flags[x] != b.flags.get(x, 0): diff.append("%s %s/%s" % [x, a.flags[x], b.flags.get(x, 0)])
			for x in b.flags: if not a.flags.has(x) and b.flags[x] != 0: diff.append("%s -/%s" % [x, b.flags[x]])
		elif a[k] != b[k]: diff.append("%s %s/%s" % [k, a[k], b[k]])
	print("SEAM %d %s" % [seg_to, "ok" if diff.is_empty() else "differs: " + ", ".join(diff)])
	done = true

func finish() -> void:
	while not done: await t.get_tree().process_frame
	release()
	print("play minutes %.1f  battles %d  losses %d  lv %s  tags %d" % [frames / 3600.0, fights, losses, G.party.map(func(h): return h.lv), G.tags.size()])
	for q in DB.QUESTS: if not G.f(DB.QUESTS[q][5]): print("note quest open: ", q)

func release() -> void:
	for k in ["up", "down", "left", "right", "ok", "back", "menu", "next", "prev", "dash"]: Input.action_release(k)
	move_dir = ""

func tap(k: String, wait := 7) -> void:
	release()
	Input.action_press(k)
	held = k
	cool = wait

func snap(tag: String, once := true) -> void:
	if dir == "" or DisplayServer.get_name() == "headless": return
	if once and seen_kinds.has(tag): return
	seen_kinds[tag] = 1
	shot_n += 1
	t.get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [dir, shot_n, tag])

func fail(s: String) -> void:
	t.bad("robot: %s | map %s step %d goals %s frames %d" % [s, G.map_id, step, goals, frames])
	seen_kinds.erase("fail")
	snap("fail")
	done = true

func tick() -> void:
	if done: return
	frames += 1
	stuck += 1
	if t.titled:
		if G.f("cleared"): print("reached ending")
		else: fail("returned to title early")
		done = true
		return
	if stuck > 60 * 150:
		if main.battle_node:
			var b: Battle = main.battle_node
			print("battle: menu ", b.menu.get("mode"), " i ", b.menu.get("i"), " cur ", b.cur.name if b.cur else null, " act ", act.get("sk", act.get("item")), " result ", b.result, " rnd ", b.rnd, " units ", b.units.map(func(u): return [u.name, u.hp, u.mp]), " tn ", b.targets.map(func(u): return u.name), " ui ", main.ui_layer.get_children())
		fail("stuck (busy %d, opts %s, plan %d/%d)" % [main.busy, main.dialog.opts, plan_i, plan.size()])
		return
	if cool > 0:
		cool -= 1
		if held != "" and cool < 5:
			Input.action_release(held)
			held = ""
		return
	if main.battle_node != null and is_instance_valid(main.battle_node):
		if main.battle_node != last_bn:
			last_bn = main.battle_node
			fights += 1
			stuck = 0
			release()
		if main.ui_layer.get_child_count() <= 1:
			battle(main.battle_node)
			return
	for c in main.ui_layer.get_children():
		if c is Tutorial and not c.is_queued_for_deletion():
			if c.t > 0.5:
				snap("tut_%s_%d" % [c.id, c.page])
				tap("ok", 6)
			return
	for c in main.ui_layer.get_children():
		if c == main.dialog or c.is_queued_for_deletion(): continue
		screen(c)
		return
	var dg: Dialog = main.dialog
	if dg.opts.size():
		choose(dg)
		return
	if dg.open:
		if dg.shown >= dg.total and randf() < 0.05: snap("dialog", false) if shot_n < 40 else null
		tap("ok", 6)
		return
	if dg.narr != "" or dg.card.size() or main.hud.get_box.size():
		if main.hud.get_box.size(): snap("get")
		if dg.card.size(): snap("card")
		tap("ok", 12)
		return
	if main.busy > 0 or main.world == null:
		if move_dir != "": release()
		return
	field()

func choose(dg: Dialog) -> void:
	var o: Array = dg.opts
	var want := 0
	if o.has("보조개"): want = 0
	if o.has("모래") and o.has("고운"): want = 1
	elif o.has("아무도 데려가지 않았다"): want = 2
	elif o.has("은서") and o.has("해솔"): want = 3
	elif o.has("등불 이동") and travel_to != "": want = 2
	if dg.oi == want:
		tap("ok", 12)
		stuck = mini(stuck, 60 * 100)
	else: tap("down")

func screen(c: Node) -> void:
	if c is Title:
		snap("title")
		if c.mode == "menu":
			if c.items[c.i][1] == "new": tap("ok")
			else: tap("down")
		else: tap("ok", 30)
	elif c is MenuScreen:
		menu_t += 1
		var seq := ["ok", "right", "left", "back", "down", "ok", "down", "ok", "back", "back", "down", "ok", "down", "back", "down", "ok", "down", "ok", "back", "back", "down", "ok", "down", "back", "down", "ok", "back", "down", "ok", "back", "down", "ok", "down", "right", "left", "back", "down", "ok", "down", "ok", "back", "down", "ok", "back"]
		if menu_t % 3 == 0: snap("menu%d" % menu_t)
		if menu_t <= seq.size(): tap(seq[menu_t - 1], 8)
		else: tap("back", 10)
	elif c is TravelScreen:
		if travel_to == "" or not c.list.has(travel_to): tap("back")
		elif c.list[c.i] == travel_to:
			travel_to = ""
			tap("ok", 20)
		else: tap("down")
	elif c is GameOver:
		if c.t > 1.0:
			losses += 1
			print("loss at ", G.map_id, " step ", step, " lv ", G.party.map(func(h): return h.lv))
			if losses > 25: fail("too many losses")
			tap("ok", 40)
	elif c is Credits:
		stuck = 0
		if c.y < 40: snap("credits")
		tap("ok", 60)
		cool = 60
	else:
		snap(c.get_script().get_global_name())
		tap("back", 12)

# ---------------------------------------------------------------- 전투 조작
func battle(b: Battle) -> void:
	var m: Dictionary = b.menu
	if m.is_empty():
		release()
		if act.get("sk", "") == "guard": act = {}
		if b.say_text != "":
			snap("bossline")
			tap("ok", 12)
			return
		if randf() < 0.004: snap("battle", false)
		return
	match m.mode:
		"reward", "level":
			snap("reward")
			tap("ok", 10)
		"cmd":
			if act.is_empty() or act_u != m.u or randf() < 0.02:
				act = b.auto_act(m.u)
				act_u = m.u
			var want := 2 if act.has("item") else (0 if act.sk == "attack" else (3 if act.sk == "guard" else 1))
			if m.boost < act.get("boost", 0) and m.boost < m.u.bp: tap("right", 5)
			elif m.i != want: tap("down", 5)
			else: tap("ok", 5)
		"skill", "item":
			snap("battle_" + m.mode)
			var id: String = act.get("item", act.get("sk", ""))
			var i: int = m.list.find(id)
			if i < 0:
				act = {}
				tap("back", 5)
			elif m.i == i: tap("ok", 5)
			else: tap("right", 5)
		"target":
			if m.t.size() != 1 or act.is_empty() or m.t[0] == act.t[0] or act.t[0].hp <= 0 and not act.get("item", act.get("sk", "")) in ["revive", "revive_i"]:
				tap("ok", 6)
				act = {}
			else: tap("down", 5)

# ---------------------------------------------------------------- 필드 조작
func field() -> void:
	if plan_i < 0 or goals.is_empty():
		plan_i += 1
		while plan_i < ROUTE.size() and ROUTE[plan_i][0] != G.map_id and plan_i > 0 and false: plan_i += 1
		if plan_i >= ROUTE.size():
			fail("route finished without ending")
			return
		step = plan_i
		if ROUTE[plan_i][0] != G.map_id:
			fail("expected map %s" % ROUTE[plan_i][0])
			return
		if plan_i == seg_to:
			seg_end()
			return
		if rec != "":
			var d: Dictionary = JSON.parse_string(state())
			d.frames = frames
			write("%s/%02d.json" % [rec, plan_i], JSON.stringify(d))
		goals = ROUTE[plan_i][1].split(" ")
		queue = []
		stuck = 0
		print("%5.1f분 %-10s Lv %s 금화 %d 전투 %d" % [frames / 3600.0, G.map_id, G.party.map(func(h): return h.lv), G.gold, fights])
		snap("map_" + G.map_id)
	elif G.map_id != ROUTE[plan_i][0]:      # 목표를 이루어 맵이 바뀜
		goals = []
		return
	var w: World = main.world
	var g: String = goals[0]
	if g == "": next(); return
	if g[0] == "#":
		if g.length() > 1: t.buy(g.substr(1))
		t.gear()
		next()
		return
	if g == "M!":
		menu_t = 0
		tap("menu", 20)
		next()
		return
	if g == "B!":
		blocks(w)
		return
	if g[0] == "@":
		travel_to = g.substr(1)
		g = "Z"
	if g[0] == ">":
		for e in w.ents:
			if e.k == g.substr(1) and e.on: 
				go_to(w, e, true)
				return
		next()      # 이미 지나간 이벤트
		return
	# 조사 목표
	if queue.is_empty() or queue[0] is String:
		queue = []
		for e in w.ents:
			if not e.on: continue
			if (g == "$" and e.d.t == "chest" and not G.f("chest_" + e.uid) and not behind_event(w, e)) or (g == "*" and e.d.t == "enemy") or e.k == g:
				queue.append(e)
		if queue.is_empty():
			next()
			return
		if not g in ["$", "*"] and queue[0].d.t != "ore": queue = [queue[0]]
	var e: World.Ent = queue[0]
	if not e.on or (e.d.t == "chest" and G.f("chest_" + e.uid)):
		pop_queue()
		return
	if e.d.t == "enemy":
		chase(w, e)
		return
	go_to(w, e, false)

func next() -> void:
	goals = goals.slice(1)
	queue = []
	stuck = 0
	release()
	if travel_to == "" and goals.is_empty() and plan_i + 1 < ROUTE.size() and ROUTE[plan_i + 1][0] != G.map_id: fail("goals done but map unchanged")

func pop_queue() -> void:
	queue.pop_front()
	if queue.is_empty(): next()

func press(k: String) -> void:
	if move_dir == k: return
	release()
	Input.action_press(k)
	move_dir = k

func goal_cells(w: World, e: World.Ent, onto: bool) -> Dictionary:
	var r := {}
	for c in e.cells:
		if onto: r[c] = 1
		else: for dv in D4: if not w.blocked(c + dv) and w.b.inside(c.x + dv.x, c.y + dv.y): r[c + dv] = 1
	return r

## 저장된 여정 이어하기 + 지역 입구로 돌아가기를 실제 입력으로 검사
func resume_test(tests: Node) -> void:
	t = tests
	main = t.main
	G.bot = false
	G.new_game()
	G.party.append(G.make_hero("duri", 6))
	G.map_id = "forest1"
	main.load_map("forest1")
	main.world.spawn_at("2")
	G.playtime = 754.0
	G.lamps = ["forest1"]
	main.autosave()
	var want: Vector2 = main.world.player.position
	main.world.free()
	main.world = null
	G.new_game()
	main.title()
	for k in ["", "", "ok", "ok"]: await key(k)
	await t.get_tree().create_timer(3.0).timeout
	if main.world == null or G.map_id != "forest1" or main.busy != 0: t.bad("resume failed")
	elif main.world.player.position.distance_to(want) > 1 or G.party.size() != 2: t.bad("resume state differs")
	await key("menu")
	await key("up")
	await key("ok")
	await key("down")
	await key("ok")
	await t.get_tree().create_timer(2.0).timeout
	var z: Vector2 = main.world.feet(main.world.find_ent("Z").cell)
	if main.busy != 0 or main.world.player.position.distance_to(z) > 30: t.bad("escape failed busy %d" % main.busy)
	# 저장 칸 1에 저장 → 확인
	await key("menu")
	await key("up"); await key("up")
	await key("ok"); await key("ok")
	if G.peek(1).is_empty(): t.bad("manual save failed")
	await key("back"); await key("back")
	if main.busy != 0: t.bad("menu did not close")
	# 손상된 저장 파일
	var f := FileAccess.open(G.slot_path(2), FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	if not G.peek(2).is_empty() or G.load_game(2): t.bad("corrupt save accepted")
	for i in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(i)))

func key(k: String) -> void:
	await t.get_tree().create_timer(0.4).timeout
	if k == "": return
	var code: int = {"ok": KEY_Z, "back": KEY_X, "menu": KEY_X, "up": KEY_UP, "down": KEY_DOWN}[k]
	for on in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = on
		Input.parse_input_event(ev)
		await t.get_tree().create_timer(0.08).timeout

## 아직 일어나지 않은 이벤트 줄을 넘어야만 닿는 상자인가 (그 이벤트를 본 뒤에 연다)
func behind_event(w: World, e: World.Ent) -> bool:
	var hold := []
	for c in w.zone: if w.zone[c].d.t == "trig" and not w.by_cell.has(c): hold.append(c)
	var goal := goal_cells(w, e, false)
	var c0 := w.cell_of(w.player.position)
	if hold.is_empty() or first_step(w, c0, goal) == -2: return false      # 이벤트 탓이 아니면 평소대로
	for c in hold: w.by_cell[c] = w.zone[c]
	var r := first_step(w, c0, goal) == -2
	for c in hold: w.by_cell.erase(c)
	return r

## 첫걸음 방향을 돌려준다. -1 도착, -2 길 없음
func first_step(w: World, from: Vector2i, goal: Dictionary) -> int:
	if goal.has(from): return -1
	var q := [[from, -1]]
	var seen := {from: 1}
	while q.size():
		var s = q.pop_front()
		for i in 4:
			var c: Vector2i = s[0]
			var n: Vector2i = c + D4[i]
			if not w.b.inside(n.x, n.y) or w.blocked(n): continue
			if w.b.ice[w.b.ix(c.x, c.y)] or w.b.ice[w.b.ix(n.x, n.y)]:
				while w.b.ice[w.b.ix(n.x, n.y)]:
					var nn: Vector2i = n + D4[i]
					if not w.b.inside(nn.x, nn.y) or w.blocked(nn): break
					n = nn
			if w.zone.has(n) and not goal.has(n):
				if w.zone[n].d.t == "exit": continue
				if w.zone[n].d.t == "tele":
					var dest: String = w.zone[n].d.to
					for x in w.ents: if x.d.t == "tele" and x.k == dest: n = x.cell
			if seen.has(n): continue
			seen[n] = 1
			var f: int = i if s[1] < 0 else s[1]
			if goal.has(n): return f
			q.append([n, f])
	return -2

func go_to(w: World, e: World.Ent, onto: bool) -> void:
	if w.slide != Vector2.ZERO: return
	var c := w.cell_of(w.player.position)
	var s := first_step(w, c, goal_cells(w, e, onto))
	if s == -2:
		if G.map_id == "lava1":
			lever(w, e, onto)
			return
		nopath += 1
		release()
		cool = 10
		if nopath > 90: fail("no path to %s" % e.uid)
		return
	nopath = 0
	if s == -1:
		if onto:      # 이미 그 칸 안: 살짝 움직여 다시 밟기
			press(KEY[w.player.dir])
			return
		for i in 4:
			if e.cells.has(c + D4[i]):
				if w.near_ent == e:
					var g := goals[0]
					tap("ok", 14)
					if not (e.d.t in ["ore", "tag", "chest"]):
						pop_queue()
						held = "ok"
						Input.action_press("ok")
						if g[0] == "@": goals = []; stuck = 0
				elif w.player.dir != i or not is_centered(w, c): 
					if not center(w, c): tap(KEY[i], 3)
				else: tap(KEY[i], 3)
				return
		return
	step_dir(w, c, s)

func is_centered(w: World, c: Vector2i) -> bool: return w.player.position.distance_to(w.feet(c)) < 5
func center(w: World, c: Vector2i) -> bool:
	var d: Vector2 = w.feet(c) - w.player.position
	if absf(d.x) > 3: press("right" if d.x > 0 else "left"); return true
	if absf(d.y) > 3: press("down" if d.y > 0 else "up"); return true
	return false

func step_dir(w: World, c: Vector2i, s: int) -> void:
	var d: Vector2 = w.feet(c) - w.player.position
	if s < 2 and absf(d.x) > 2.6: press("right" if d.x > 0 else "left")
	elif s >= 2 and absf(d.y) > 2.6: press("down" if d.y > 0 else "up")
	else: press(KEY[s])

func chase(w: World, e: World.Ent) -> void:
	if e.stun > 0 or w.grace > 0:
		release()
		return
	var a := e.node as Actor
	var c := w.cell_of(w.player.position)
	var ec := w.cell_of(a.position)
	if c == ec or (absi(c.x - ec.x) + absi(c.y - ec.y)) == 1:
		var d: Vector2 = a.position - w.player.position
		press(("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up"))
		return
	var s := first_step(w, c, {ec: 1})
	if s == -2:
		if G.map_id == "lava1": lever(w, e, true)
		else:
			if w.b.ice[w.b.ix(ec.x, ec.y)]: pop_queue()     # 얼음 위의 적은 건너뛴다
			else: fail("cannot reach enemy " + e.uid)
		return
	if s >= 0: step_dir(w, c, s)

## 레버 문: 상태공간 탐색으로 다음에 당길 레버를 찾는다
var lever_goal: World.Ent
func lever(w: World, target: World.Ent, _onto: bool) -> void:
	var sw0 := G.f("lava_sw")
	var tc := {}
	if target.d.t == "enemy": tc[w.cell_of((target.node as Actor).position)] = 1
	elif target.d.t == "exit": for c in target.cells: tc[c] = 1
	else: for c in target.cells: for dv in D4: tc[c + dv] = 1
	var q := [[w.cell_of(w.player.position), sw0, null]]
	var seen := {}
	var first = null
	while q.size() and first == null:
		var s = q.pop_front()
		if seen.has([s[0], s[1]]): continue
		seen[[s[0], s[1]]] = 1
		G.flags.lava_sw = s[1]
		w.refresh()
		if s[2] != null and first_step(w, s[0], tc) != -2: first = s[2]
		for l in w.ents:
			if l.d.t != "lever": continue
			var gc := goal_cells(w, l, false)
			if first_step(w, s[0], gc) == -2: continue
			for x in gc: if first_step(w, s[0], {x: 1}) != -2: q.append([x, 1 - s[1], l if s[2] == null else s[2]])
	G.flags.lava_sw = sw0
	w.refresh()
	if first == null:
		fail("no lever route to " + target.uid)
		return
	queue.push_front(first)
	if goals[0][0] == ">": goals.insert(0, "~")
	lever_goal = first
	go_to(w, first, false)

var push_plan: Array = []
var push_b: World.Ent
func blocks(w: World) -> void:
	if G.f("ruins_open"):
		next()
		return
	if push_plan.is_empty():
		var best = null
		for b in w.ents:
			if b.d.t != "block" or (w.zone.has(b.cell) and w.zone[b.cell].d.t == "plate"): continue
			for p in w.ents:
				if p.d.t != "plate" or w._block_at(p.cell): continue
				var r = t._push_path(w, b, p.cell)
				if r != null and (best == null or r.size() < best.size()):
					best = r
					push_b = b
		if best == null:
			fail("blocks unsolvable")
			return
		push_plan = best
		push_plan.push_front(push_b.cell)
	var exp: Vector2i = push_plan[0]
	if push_b.cell != exp:      # 한 칸 밀림
		push_plan.pop_at(1)
		push_plan[0] = push_b.cell
		stuck = 0
		if push_plan.size() == 1:
			push_plan = []
			release()
			return
	var dv: Vector2i = push_plan[1]
	var c := w.cell_of(w.player.position)
	var from := push_b.cell - dv
	var s := first_step(w, c, {from: 1})
	if s == -2: fail("cannot stand to push")
	elif s >= 0: step_dir(w, c, s)
	elif w.player.position.distance_to(w.feet(c)) > 3.5 and move_dir != KEY[D4.find(dv)]:
		if not center(w, c): press(KEY[D4.find(dv)])
	else: press(KEY[D4.find(dv)])

## 나가기 선택창 하이라이트 확인용 캡처
func exit_test(tests: Node, out: String) -> void:
	t = tests
	main = t.main
	G.bot = false
	G.new_game()
	main.load_map("yeoul")
	main.world.spawn_at("H")
	main.fader.color.a = 0
	await key("menu")
	await key("up")
	await key("ok")
	await key("down")
	await key("down")
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(out)