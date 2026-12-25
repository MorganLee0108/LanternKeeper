extends RefCounted
## 실제 키 이벤트로 조작하며 화면을 단계별로 캡처한다. 사용: --test-tour <폴더> [battle|first|all]

var t: Node
var main
var dir := ""
var n := 0

func key(k: String, wait := 0.35) -> void:
	var code: int = {"ok": KEY_Z, "back": KEY_X, "menu": KEY_X, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}[k]
	for on in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = on
		Input.parse_input_event(ev)
		await t.get_tree().create_timer(0.06).timeout
	await sec(wait)

func sec(x: float) -> void: await t.get_tree().create_timer(x).timeout

func snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	t.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [dir, n, tag])

func run(tests: Node, a: Array) -> void:
	t = tests
	main = t.main
	dir = a[1]
	DirAccess.make_dir_recursive_absolute(dir)
	G.bot = false
	var what: String = a[2] if a.size() > 2 else "battle"
	G.settings.tut = what != "battle"
	if what == "battle": await battle()
	else: await call(what)

func start(troop: Array, party: Array, lv: int, opt := {}) -> void:
	G.new_game()
	G.party = []
	for h in party: G.party.append(G.make_hero(h, lv))
	G.items = {"rice": 3, "tea": 2, "bomb": 2, "revive_i": 1}
	main.load_map("forest1")
	main.world.spawn_at("1")
	main.fader.color.a = 0
	main.busy += 1
	main.battle(troop, opt)

## 아군 차례가 올 때까지 기다린다
func turn(mode := "cmd") -> bool:
	for i in 200:
		await sec(0.1)
		if main.battle_node and main.battle_node.menu.get("mode", "") == mode: return true
	t.bad("turn timeout " + mode)
	return false

func battle() -> void:
	await start(["slime", "mushroom", "mouse"], ["haesol", "duri", "yeonhwa"], 8)
	await turn()
	await snap("cmd")
	await key("ok"); await snap("target1")
	await key("left"); await snap("target2")
	await key("left"); await snap("target3")
	await key("ok", 0.25); await snap("hit")
	await turn()
	await key("right"); await snap("boost")
	await key("down"); await key("ok"); await snap("skill")
	await key("ok"); await snap("skill_target")
	await key("back"); await key("back")
	await key("down"); await key("ok"); await snap("item")
	await key("ok"); await snap("item_target")
	await key("back"); await key("back")
	await sec(0.3); await snap("back")
func hero(id: String) -> void:
	for i in 40:
		if not await turn(): return
		if main.battle_node.cur.id == id: return
		await key("down"); await key("down"); await key("down"); await key("ok")   # 방어로 넘김

## 적의 공격 예고, 약점 적중, 무너짐, 전체 공격, 네 명, 우두머리
func battle2() -> void:
	G.settings.tut = false
	await start(["slime", "mushroom", "mouse", "slime"], ["haesol", "duri", "yeonhwa", "gangmu"], 14)
	await turn()
	await snap("four")
	var b: Battle = main.battle_node
	for u in b.units:
		if u.side == 1:
			G.known_weak[u.id] = u.weak.duplicate()
			u.hp = 900; u.mhp = 900; u.dhp = 900.0
			u.sh = 1
	await key("down"); await key("ok"); await snap("skills_weak")
	await key("back"); await key("up")
	await key("ok"); await snap("target_known")
	await key("ok", 0.0)
	for i in 14:
		await sec(0.12)
		if i % 2 == 0: await snap("act")
	for i in 80:
		if not b.aim.is_empty(): break
		if b.menu.get("mode", "") == "cmd":
			await key("ok"); await key("ok", 0.1)
		await sec(0.05)
	await sec(0.1)
	await snap("enemy_aim")
	await turn()
	await snap("broken")
	await key("up"); await key("up"); await key("up"); await key("ok")
	await key("down")
	await snap("item_bomb")
	await key("ok"); await snap("target_all")

func boss() -> void:
	G.settings.tut = false
	await start([["b_racoon"], ["b_gangmu"], ["b_mask"]][int(OS.get_environment("BOSS"))], ["haesol", "duri", "yeonhwa", "gangmu"], 14, {"boss": true})
	for i in 60:
		await sec(0.1)
		if main.battle_node and main.battle_node.menu.get("mode", "") == "cmd": break
		if i % 6 == 5: await key("ok", 0.0)
	await turn()
	await snap("boss_cmd")
	await key("ok"); await snap("boss_target")

## 네 묶음을 실제 키로 한 쪽씩 넘기며 캡처. 두 번째부터는 뜨지 않아야 한다
func groups() -> void:
	G.settings.tut = true
	G.new_game()
	main.load_map("yeoul")
	main.world.spawn_at("1")
	main.fader.color.a = 0
	main.busy += 1
	for id in Tutorial.GROUPS:
		main.tut(id)
		await sec(0.5)
		var x: Tutorial = open_tut()
		if x == null: t.bad("not open " + id); return
		for q in x.pages.size():
			await snap("%s_%d" % [id, q])
			await key("ok", 0.4)
		if open_tut() != null: t.bad("not closed " + id)
		main.tut(id)
		await sec(0.2)
		if open_tut() != null: t.bad("shown twice " + id)

func open_tut():
	for c in main.ui_layer.get_children(): if c is Tutorial and not c.is_queued_for_deletion(): return c
	return null

func done_tut(tag: String) -> void:
	for i in 12:
		await sec(0.25)
		var x: Array = main.ui_layer.get_children().filter(func(c): return c is Tutorial and not c.is_queued_for_deletion())
		if x.is_empty(): return
		await sec(0.3)
		await snap(tag + "_tut_" + x[-1].id)
		await key("ok")

## 실제 조작으로 메뉴 전체, 도움말, 저장, 방어, 도망, 말 걸기를 차례로 해 본다
func rest() -> void:
	G.settings.tut = true
	G.new_game()
	for k in ["start", "move", "goal", "menu", "party", "field", "battle", "target"]: G.setf("tut_" + k)
	G.party.append(G.make_hero("duri", 3))
	G.items = {"rice": 3, "antidote": 1}
	main.load_map("yeoul")
	for e in main.world.ents:
		if e.d.t == "npc" and e.on:
			main.world.player.position = e.node.position + Vector2(0, 18)
			main.world.set("face", Vector2i(0, -1))
			break
	main.fader.color.a = 0
	await key("menu", 0.6)
	await snap("menu")
	for i in 11:
		var m = main.ui_layer.get_children().filter(func(c): return c is MenuScreen)
		if m.is_empty(): t.bad("menu closed"); return
		await key("ok", 0.4)
		await done_tut("tab%d" % i)
		await snap("tab%d" % i)
		if i == 8:
			await key("down"); await key("ok", 0.8); await snap("help_open"); await key("ok", 0.5)
		await key("back", 0.4)
		if i < 10: await key("down")

func acts() -> void:
	G.settings.tut = true
	G.new_game()
	for k in ["start", "move", "goal", "party", "field", "battle", "target", "boost", "weak"]: G.setf("tut_" + k)
	G.party.append(G.make_hero("duri", 3))
	main.load_map("yeoul")
	main.fader.color.a = 0
	for e in main.world.ents:
		if e.d.t == "npc" and e.on and e.d.get("who", "") == "mujin": main.world.player.position = e.node.position + Vector2(0, 40)
	await sec(0.3)
	Input.action_press("up"); await sec(0.8); Input.action_release("up")
	await done_tut("talk"); await sec(0.2); await snap("talk_near")
	await key("ok", 0.8); await done_tut("talk"); await snap("talk_open")
	G.bot = true
	for i in 40:
		if main.busy <= 0: break
		await sec(0.2)
	G.bot = false
	main.busy += 1
	main.battle(["slime", "mouse"], {})
	await turn()
	for i in 3: await key("down")
	await snap("guard_sel"); await key("ok", 0.4); await done_tut("guard")
	await sec(0.3); await snap("guard_after")
	await turn(); await done_tut("bt")
	while main.battle_node and main.battle_node.menu.get("i", 4) != 4: await key("down")
	await snap("flee_sel"); await key("ok", 0.4); await done_tut("flee"); await sec(0.3); await snap("flee_after")

## 도움말 메뉴: 본 설명 다시 보기
func help() -> void:
	G.settings.tut = true
	G.new_game()
	for k in ["start", "battle", "menu"]: G.setf("tut_" + k)
	G.setf("tip_shrine")
	main.load_map("yeoul")
	main.world.spawn_at("1")
	main.fader.color.a = 0
	await sec(0.4)
	await key("menu", 0.6)
	for i in 8: await key("down", 0.1)
	await snap("tab"); await key("ok"); await snap("list")
	await key("down"); await snap("sel")
	await key("ok", 0.6); await snap("open"); await key("ok", 0.4); await snap("page2")
	await key("back", 0.4); await snap("closed")
	for i in 20: await key("down", 0.05)
	await snap("scrolled"); await key("ok", 0.6); await snap("topic"); await key("ok", 0.4)
	if open_tut() != null: t.bad("topic not closed")


# ================================================================ 맵 점검 (맵 담당)
## 이벤트 영역을 벽으로 보았을 때 닿는 칸: 이벤트를 피해 갈 수 있는지 본다
func flood(w: World, start: Vector2i, avoid: bool) -> Dictionary:
	var hold := []
	if avoid:
		for c in w.zone:
			if w.zone[c].d.t == "trig" and not w.by_cell.has(c):
				w.by_cell[c] = w.zone[c]
				hold.append(c)
	var r: Dictionary = t.reach(w, start)
	for c in hold: w.by_cell.erase(c)
	return r

func probe() -> void:
	G.bot = true
	G.new_game()
	for id in Maps.DATA:
		G.flags = {}
		main.load_map(id)
		var w: World = main.world
		var n := {}
		for e in w.ents: n[e.d.t] = n.get(e.d.t, 0) + 1
		var open := 0
		for i in w.b.solid.size(): if w.b.solid[i] == 0: open += 1
		var defs: Dictionary = Maps.DATA[id].get("ents", {})
		var odd := []
		for k in w.b.marks:
			if not defs.has(k) and not Maps.DATA[id].get("props", {}).has(k) and not Maps.DATA[id].get("troops", {}).has(k) and k != "C": odd.append(k)
		print("MAP %s open %d enemies %d (per100 %.1f) chests %d look %d npc %d obj %d unused-letters %s" % [id, open, n.get("enemy", 0), 100.0 * n.get("enemy", 0) / open, n.get("chest", 0), n.get("look", 0), n.get("npc", 0), n.get("obj", 0), odd])
		if not defs.has("1"): continue
		for x in ["shrine_open", "ruins_open", "ruins_door", "tower_open"]: G.setf(x)
		w.refresh()
		w.spawn_at("1")
		var s := w.cell_of(w.player.position)
		var r := flood(w, s, true)
		var all := flood(w, s, false)
		for e in w.ents:
			if e.on and e.d.t in ["exit", "flame", "boss", "chest", "npc", "trig"] and e.k != "1":
				var has_trig: bool = n.has("trig")
				if has_trig: print("   past-trigger %s %s: %s" % [e.uid, e.d.t, t.touch(w, e, r)])
		if id != "lava1":
			var iso := 0
			for y in w.b.h: for xx in w.b.w:
				if y > 0 and y < w.b.h - 1 and not w.blocked(Vector2i(xx, y)) and not all.has(Vector2i(xx, y)) and w.b.ice[w.b.ix(xx, y)] == 0: iso += 1
			print("   closed-off floor tiles ", iso)

## 퍼즐 난이도 수치
func puzzles() -> void:
	G.bot = true
	G.new_game()
	main.load_map("ruins1")
	var w: World = main.world
	w.spawn_at("1")
	for b in w.ents.filter(func(e): return e.d.t == "block"):
		for p in w.ents.filter(func(e): return e.d.t == "plate"):
			var r = t._push_path(w, b, p.cell)
			print("push ", b.cell, " -> ", p.cell, " = ", r.size() if r != null else "none")
	# 얼음: 최소 미끄러짐 횟수
	main.load_map("icecave")
	w = main.world
	w.spawn_at("1")
	for e in w.ents:
		if e.d.t == "chest" or e.k == "2": print("ice ", e.uid, " moves on ice ", slides(w, w.cell_of(w.player.position), e))
	# 용암굴: 구슬 최소 횟수
	main.load_map("lava1")
	w = main.world
	w.spawn_at("1")
	for e in w.ents:
		if e.d.t in ["chest", "ore"] or e.k == "2": print("lava ", e.uid, " levers ", levers(w, w.cell_of(w.player.position), e))
	# 탑: 고리 없이 출구에 닿는가
	main.load_map("tower1")
	w = main.world
	w.spawn_at("1")
	for x in w.ents: if x.d.t == "tele": for c in x.cells: w.by_cell[c] = x; w.zone.erase(c)
	var r: Dictionary = t.reach(w, w.cell_of(w.player.position))
	for x in w.ents: if x.d.t in ["exit", "chest"]: print("tower1 without rings ", x.uid, " ", t.touch(w, x, r))

func slides(w: World, s: Vector2i, e: World.Ent) -> int:
	var q := [[s, 0]]
	var seen := {}
	while q.size():
		var best := 0
		for i in q.size(): if q[i][1] < q[best][1]: best = i
		var a: Array = q.pop_at(best)
		if seen.has(a[0]): continue
		seen[a[0]] = 1
		if t.touch(w, e, {a[0]: true}): return a[1]
		for dv in t.D4:
			var n: Vector2i = a[0] + dv
			if w.blocked(n) or not w.b.inside(n.x, n.y): continue
			var cost := 0
			if w.b.ice[w.b.ix(a[0].x, a[0].y)] or w.b.ice[w.b.ix(n.x, n.y)]:
				cost = 1
				while w.b.ice[w.b.ix(n.x, n.y)]:
					var nn: Vector2i = n + dv
					if not w.b.inside(nn.x, nn.y) or w.blocked(nn): break
					n = nn
			q.append([n, a[1] + cost])
	return -1

func levers(w: World, s: Vector2i, target: World.Ent) -> int:
	var q := [[s, 0, 0]]
	var seen := {}
	while q.size():
		var a: Array = q.pop_front()
		if seen.has([a[0], a[1]]): continue
		seen[[a[0], a[1]]] = 1
		G.setf("lava_sw", a[1])
		w.refresh()
		var r: Dictionary = t.reach(w, a[0])
		if t.touch(w, target, r):
			G.setf("lava_sw", 0)
			w.refresh()
			return a[2]
		for l in w.ents:
			if l.d.t == "lever": for dv in t.D4: if r.has(l.cell + dv): q.append([l.cell + dv, 1 - a[1], a[2] + 1])
	return -1

func at(map: String, cell: Vector2i, look: int, flags: Array, tag: String) -> void:
	G.new_game()
	G.settings.tut = false
	for f in flags: G.setf(f)
	main.load_map(map)
	main.world.place(main.world.feet(cell), look)
	main.fader.color.a = 0
	main.busy = 0
	main.hud.name_t = 0
	G.playing = true
	await sec(0.4)
	await snap(tag)

func walk_key(k: String, s: float) -> void:
	Input.action_press(k)
	await sec(s)
	Input.action_release(k)
	await sec(0.1)

func scenes() -> void:
	G.settings.guide = false
	var all := ["met_mujin", "got_oil", "festival", "depart", "tut_field", "tut_talk"]
	# 이름패 '서리': 그림과 실제 위치
	await at("yeoul", Vector2i(34, 7), 0, all, "tag_top")
	await key("ok", 0.5); print("tag from picture: ", G.tags)
	await snap("tag_top_after")
	await at("yeoul", Vector2i(34, 12), 1, all, "tag_front")
	await key("ok", 0.5); print("tag from front floor: ", G.tags)
	await key("ok", 0.4)
	# 망각의 탑 상층: 우두머리를 피해 꼭대기로
	var late := all + ["quiz1", "quiz2", "quiz3", "tower_open", "eunseo_met", "nightfall"]
	await at("tower2", Vector2i(20, 11), 1, late, "tengu_start")
	await walk_key("left", 1.0); print("cell ", main.world.cell_of(main.world.player.position))
	await walk_key("up", 1.5); print("cell ", main.world.cell_of(main.world.player.position)); await snap("tengu_beside")
	await walk_key("right", 0.72); print("cell ", main.world.cell_of(main.world.player.position))
	await walk_key("up", 1.2); await sec(0.8); print("now ", G.map_id, " tengu_dead ", G.f("tengu_dead")); await snap("tengu_skipped")
	# 우두머리에게 직접 말 걸기
	await at("shrine_in", Vector2i(16, 10), 1, all + ["shrine_open", "thief", "duri_in"], "boss_press")
	await key("ok", 0.4); print("boss press busy ", main.busy, " bamboo_dead ", G.f("bamboo_dead")); await snap("boss_press_after")
	# 막혔다고 말하는 길
	await at("forest2", Vector2i(28, 5), 1, all, "fog_road")
	await at("stown", Vector2i(42, 13), 3, all, "avalanche_road")
	# 약초와 장식 꽃
	await at("road", Vector2i(10, 15), 2, all, "herb")
	await at("forest2", Vector2i(14, 21), 2, all, "water_edge")
	await at("den", Vector2i(19, 19), 3, all + ["thief"], "den_pool")
	await at("icecave", Vector2i(22, 16), 3, all, "icecave")
	await at("summit", Vector2i(19, 14), 1, late, "summit")

func reach_cell(k: String, x: int, y: int) -> void:
	Input.action_press(k)
	for i in 600:
		await t.get_tree().process_frame
		if main.world == null or G.map_id != "tower2" or main.busy > 0: break
		var c: Vector2i = main.world.cell_of(main.world.player.position)
		if (x >= 0 and c.x == x) or (y >= 0 and c.y == y): break
	Input.action_release(k)

func skip() -> void:
	G.settings.guide = false
	await at("tower2", Vector2i(20, 11), 1, ["depart", "quiz1", "quiz2", "quiz3", "tower_open", "eunseo_met", "nightfall"], "skip_start")
	await reach_cell("left", 16, -1)
	await reach_cell("up", -1, 4)
	await snap("skip_beside")
	await reach_cell("right", 20, -1)
	await sec(0.1)
	await reach_cell("up", -1, 0)
	await sec(1.5)
	print("now ", G.map_id, " tengu_dead ", G.f("tengu_dead"))
	await snap("skip_after")

## 넓은 이벤트 줄의 구석으로 들어갔을 때의 대화 장면. 환경 변수 SCN = 맵:칸x:칸y:방향키:플래그+플래그
func corner() -> void:
	G.settings.guide = false
	var a := OS.get_environment("SCN").split(":")
	G.new_game()
	G.settings.tut = false
	for f in a[4].split("+", false): G.setf(f)
	for h in a[5].split("+", false): G.party.append(G.make_hero(h, 12))
	main.load_map(a[0])
	main.world.place(main.world.feet(Vector2i(int(a[1]), int(a[2]))), 1)
	main.fader.color.a = 0
	main.busy = 0
	main.hud.name_t = 0
	G.playing = true
	await sec(0.3)
	Input.action_press(a[3])
	for i in 300:
		await t.get_tree().process_frame
		if main.busy > 0: break
	Input.action_release(a[3])
	for i in 400:
		await t.get_tree().process_frame
		if main.dialog.open or main.dialog.opts.size(): break
	await sec(1.2)
	await snap(a[0])

## 옛 저장 좌표: 예전 맵에서 설 수 있던 모든 칸에서 불러와도 갇히지 않는지
func saves() -> void:
	G.bot = true
	var src := FileAccess.get_file_as_string(OS.get_environment("OLDMAPS")).replace("class_name Maps", "")
	var gs := GDScript.new()
	gs.source_code = src
	gs.reload()
	var old: Dictionary = gs.get_script_constant_map().DATA
	var moved := 0
	var total := 0
	for id in old:
		if id in ["dream", "flame"]: continue
		var ob := MapB.new()
		ob.build(id, old[id])
		G.new_game()
		for f in ["shrine_open", "ruins_open", "ruins_door", "tower_open"]: G.setf(f)
		main.load_map(id)
		var w: World = main.world
		if id == "lava1":
			for e in w.ents: if e.d.t == "gate": for c in e.cells: w.by_cell.erase(c)
		w.spawn_at("1" if old[id].ents.has("1") else ("2" if id == "yeoul" else "2"))
		var r: Dictionary = t.reach(w, w.cell_of(w.player.position))
		var ice_ok := {}
		for y in ob.h: for xx in ob.w:
			if ob.is_solid(xx, y): continue
			total += 1
			var c := Vector2i(xx, y)
			if w.blocked(c) or not w.free_at(w.feet(c)): moved += 1
			w.place(w.feet(c), 0)
			var n := w.cell_of(w.player.position)
			if w.blocked(n): t.bad("%s %s placed in wall" % [id, c])
			elif not r.has(n) and not ice_ok.has(n):
				var q: Dictionary = t.reach(w, n)
				var ok := false
				for e in w.ents: if e.d.t == "exit" and t.touch(w, e, q): ok = true
				if ok: ice_ok[n] = true
				else: t.bad("%s %s -> %s cut off" % [id, c, n])
	print("PROBE saves ", total, " moved ", moved)
	# 나딤을 건너뛴 채 3장에 있는 옛 저장
	G.new_game()
	for f in ["met_mujin", "got_oil", "festival", "depart", "thief", "racoon_dead", "duri_in", "bamboo_dead", "ch1_done", "yeonhwa_in", "cyclop_dead", "ch2_done", "gangmu_met", "duel_done"]: G.setf(f)
	for m in ["snowpass", "stown", "lake", "icecave", "dtown"]: print("PROBE route ", m, " -> dtown ", Guide.route(m, "dtown"), "  -> iceheart ", Guide.route(m, "iceheart"))
	main.load_map("dtown")
	main.world.spawn_at("3")
	var rr: Dictionary = t.reach(main.world, main.world.cell_of(main.world.player.position))
	print("PROBE nadim reachable from north gate ", t.touch(main.world, main.world.find_ent("m"), rr))
	await main.run_event("nadim", main.world.find_ent("m"))
	print("PROBE north open ", G.cond(Maps.DATA.dtown.ents["3"].cond), " shut picture gone ", main.world.find_ent("3").node == null)

## 막힌 길, 살펴보기 글, 새 배치
func looks() -> void:
	G.settings.guide = false
	var fl := ["met_mujin", "got_oil", "festival", "depart", "tut_field", "tut_talk"]
	await at("forest2", Vector2i(31, 5), 1, fl, "fog_north")
	await at("forest2", Vector2i(46, 26), 3, fl, "fog_east")
	await at("dtown", Vector2i(23, 5), 1, fl, "sand_north")
	await at("dtown", Vector2i(23, 5), 1, fl + ["ch1_done", "ch2_done", "nadim_after"], "sand_open")
	await at("stown", Vector2i(41, 14), 3, fl, "snow_east")
	await at("stown", Vector2i(41, 14), 3, fl + ["truth"], "snow_open")
	await at("stown", Vector2i(22, 17), 1, fl, "stown_plaza")
	await at("lake", Vector2i(36, 24), 1, fl, "lake_puzzle")
	await at("ruins2", Vector2i(19, 5), 1, fl + ["ruins_door", "cyclop_dead"], "murals")
	await at("summit", Vector2i(19, 15), 1, fl, "summit")
	await at("yeoul", Vector2i(33, 7), 1, fl, "door")
	await key("ok", 1.2); await snap("door_text")

## 가까이 있는 물건을 모두 조사해 글이 뜨는지 (봇 모드)
func read_all() -> void:
	G.bot = true
	for flags in [[], ["depart"], ["depart", "ch1_done", "duri_in", "ch2_done", "ch3_done", "eunseo_met"], ["depart", "nightfall", "quiz_miss1", "quiz_miss2", "quiz_miss3"]]:
		for id in Maps.DATA:
			G.new_game()
			for f in flags: G.setf(f)
			main.load_map(id)
			for e in main.world.ents:
				if e.on and e.d.t == "look" and (e.d.ev.begins_with("look_") or e.d.ev in ["shut_door", "ask_hint"]): await main.interact(e)
	print("PROBE read ok")