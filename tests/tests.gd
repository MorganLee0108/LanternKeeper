extends Node
## 개발용 자동 검증. 사용: godot --path . -- --test-maps | --test-story | --test-balance | --test-shots <폴더>
## 배포 빌드에는 포함되지 않는다.

var main
var fails := 0

var titled := false
func back_to_title() -> void: titled = true

## --test-save 의 화면 캡처: 환경 변수 SHOTS 가 폴더일 때만
func shot(tag: String) -> void:
	if OS.get_environment("SHOTS") == "" or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/" + tag + ".png")

func bad(s: String) -> void:
	fails += 1
	print("FAIL ", s)

func _ready() -> void:
	G.bot = true
	G.user_dir = "user://test_"
	G.settings.tut = false
	G.settings.diff = 1      # 쓰는 사람의 설정에 따라 결과가 달라지지 않게
	AudioServer.set_bus_mute(0, true)      # 테스트는 항상 무음
	await get_tree().process_frame
	var a := OS.get_cmdline_user_args()
	match a[0]:
		"--test-maps": await maps()
		"--test-story": await story(a.size() < 2 or a[1] != "normal")
		"--test-balance": await balance(int(a[1]) if a.size() > 1 else 30)
		"--test-shots": await shots(a[1])
		"--test-time": timing()
		"--test-save": await load("res://tests/save.gd").new().run(self, a)
		"--test-sim": await load("res://tests/sim.gd").new().run(self, a)
		"--test-ice": ice()
		"--test-tour": await load("res://tests/tour.gd").new().run(self, a)
		"--test-guide": await guide_check(a[1] if a.size() > 1 else "")
		"--test-exit": await load("res://tests/robot.gd").new().exit_test(self, a[1])
		"--test-resume": await load("res://tests/robot.gd").new().resume_test(self)
		"--test-seg": await load("res://tests/robot.gd").new().segment(self, a)
		"--test-opening": await load("res://tests/robot.gd").new().opening(self)
		"--test-play": await load("res://tests/robot.gd").new().play(self, a)
		"--test-fuzz": await load("res://tests/fuzz.gd").new().run(self, a)
		"--test-release": await load("res://tests/release.gd").new().run(self, a)
	if a[0] != "--test-save" or a.size() < 2:      # 시험이 만든 저장과 설정을 예비본까지 지운다
		for i in 10: G.wipe(i)
		for k in ["", ".tmp", ".bak"]: G._rm(G.user_dir + "settings.cfg" + k)
	print("DONE fails=", fails)
	get_tree().quit(1 if fails else 0)

# ---------------------------------------------------------------- 맵 검증
const D4 := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]

## 현재 상태에서 걸어서 닿는 칸 (얼음 미끄러짐 포함)
func reach(w: World, start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var landed := {}
	var q := [start]
	while q.size():
		var c: Vector2i = q.pop_front()
		for dv in D4:
			var n: Vector2i = c + dv
			if w.blocked(n) or not w.b.inside(n.x, n.y): continue
			if w.b.ice[w.b.ix(c.x, c.y)] or w.b.ice[w.b.ix(n.x, n.y)]:
				# 얼음 위에서는 끝까지
				while w.b.ice[w.b.ix(n.x, n.y)]:
					var nn := n + (dv as Vector2i)
					if not w.b.inside(nn.x, nn.y) or w.blocked(nn): break
					n = nn
			if w.zone.has(n) and w.zone[n].d.t == "tele":      # 고리를 밟으면 그 자리를 지나칠 수 없고 짝으로 옮겨진다
				seen[n] = true
				for x in w.ents:
					if x.d.t == "tele" and x.k == w.zone[n].d.to and not landed.has(x.cell):
						landed[x.cell] = true
						seen[x.cell] = true
						q.append(x.cell)
			elif not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen

func touch(w: World, e: World.Ent, r: Dictionary) -> bool:
	for c in e.cells:
		if r.has(c): return true
		for dv in D4: if r.has(c + dv): return true
	return false

func maps() -> void:
	G.new_game()
	for id in Maps.DATA:
		# 모든 이동 조건을 연 상태로 구조만 검사
		G.flags = {}
		main.load_map(id)
		var w: World = main.world
		if w.b.w < 30 and not id.contains("home") and id != "ghouse": print("note narrow ", id, " ", w.b.w, "x", w.b.h)
		var starts := []
		for e in w.ents: if e.d.t == "exit": starts.append(e.k)
		for x in Maps.DATA[id].get("ents", {}).values():
			if x.t == "exit":
				if not Maps.DATA.has(x.to): bad("%s exit to unknown %s" % [id, x.to])
				elif not (Maps.DATA[x.to].ents.has(x.at) or Maps.DATA[x.to].get("doors", {}).has(x.at)): bad("%s exit at missing %s:%s" % [id, x.to, x.at])
			for k in ["ev", "deny"]:
				if x.has(k) and x[k] != "" and not main.story.has_method("ev_" + x[k]): bad("%s missing event %s" % [id, x[k]])
			if x.has("cond") and x.t == "exit" and not x.has("deny"): bad("%s exit cond without deny" % id)
		# 정의된 글자가 지도에 실제로 있는지
		for k in Maps.DATA[id].get("ents", {}): if not w.b.marks.has(k): bad("%s letter %s not on map" % [id, k])
		for k in Maps.DATA[id].get("props", {}): if not w.b.marks.has(k): bad("%s prop %s not on map" % [id, k])
		var cn: int = w.b.marks.get("C", []).size()
		if cn != Maps.DATA[id].get("chests", []).size(): bad("%s chests %d != %d" % [id, cn, Maps.DATA[id].get("chests", []).size()])
		for k in Maps.DATA[id].get("troops", {}):
			if not w.b.marks.has(k): bad("%s troop %s not on map" % [id, k])
			for tr in Maps.DATA[id].troops[k]: for en in tr: if not DB.ENEMIES.has(en): bad("enemy " + en)
		if starts.is_empty(): continue
		if id == "lava1": continue   # 전용 풀이기로 검사
		# 조건부 이벤트/문을 단계적으로 열며 도달성 검사
		for st in starts:
			G.flags = {}
			for e in w.ents: e.on = false if e.node == null else e.on
			w.refresh()
			w.spawn_at(st)
			var sc := w.cell_of(w.player.position)
			if w.blocked(sc): bad("%s spawn %s blocked" % [id, st])
			if w.zone.has(sc): bad("%s spawn %s inside zone %s" % [id, st, w.zone[sc].k])
			var got := {}
			for pass_i in 6:
				var r := reach(w, sc)
				for e in w.ents: if e.on and touch(w, e, r): got[e.uid] = true
				# 관문 열기: 레버/스위치가 닿으면 토글 상태 모두 탐색
				for fl in ["shrine_open", "ruins_open", "ruins_door", "tower_open"]:
					G.setf(fl)
				if id == "lava1": G.setf("lava_sw", pass_i % 2)
				for x in ["thief", "racoon_dead", "bamboo_dead", "cyclop_dead", "ice_dead", "redsam_dead", "mask_dead", "tengu_dead", "ch1_done", "depart", "q_soup_done", "q_bag", "q_lullaby"]: if pass_i == 3: G.setf(x)
				w.refresh()
			for e in w.ents:
				if not got.has(e.uid) and not (e.d.t == "enemy" and false): bad("%s from %s cannot reach %s (%s)" % [id, st, e.uid, e.d.t])
		print("map ok-check ", id, " ", w.b.w, "x", w.b.h, " ents ", w.ents.size())
	lava_solver("1")
	lava_solver("2")
	bypass()
	stages()
	story_order()

## 이벤트 줄(trig)을 벽으로 보고 닿는 칸
func reach_no_events(w: World, start: Vector2i) -> Dictionary:
	var hold := []
	for c in w.zone: if w.zone[c].d.t == "trig" and not w.by_cell.has(c): hold.append(c)
	for c in hold: w.by_cell[c] = w.zone[c]
	var r := reach(w, start)
	for c in hold: w.by_cell.erase(c)
	return r

## 퍼즐 문을 모두 연 상태에서, 이벤트를 밟지 않고 우두머리·대등불·다른 출구에 닿으면 안 된다
func bypass() -> void:
	for id in Maps.DATA:
		if not Maps.DATA[id].get("ents", {}).values().any(func(x): return x.t == "trig") or not Maps.DATA[id].ents.has("1"): continue
		G.flags = {}
		for f in ["shrine_open", "ruins_open", "ruins_door", "tower_open"]: G.setf(f)
		main.load_map(id)
		var w: World = main.world
		w.spawn_at("1")
		var r := reach_no_events(w, w.cell_of(w.player.position))
		for e in w.ents:
			var past: bool = e.d.t in ["boss", "flame"] or (e.d.t == "exit" and e.k != "1") or (e.d.t == "npc" and e.d.ev == "")
			if past and e.on and touch(w, e, r): bad("%s: %s (%s) reachable without its event" % [id, e.uid, e.d.t])

## 가운데로 걸어가 서는 이벤트: 선 자리가 물건에 끼지 않고, 가는 길에 막힌 것이 없어야 한다
func stages() -> void:
	for id in Maps.DATA:
		if not Maps.DATA[id].get("ents", {}).values().any(func(x): return x.get("mid", false)): continue
		G.flags = {}
		main.load_map(id)
		var w: World = main.world
		for e in w.ents:
			if not e.d.get("mid", false): continue
			for c in e.cells:
				if w.blocked(c): continue
				var goal := w.stage_pos(e, c)
				var p := w.feet(c)
				while p != goal and w.free_at(p): p = p.move_toward(goal, 2)
				if not w.free_at(p): bad("%s: event %s from %s stands in something at %s" % [id, e.uid, c, p])

## 이야기 단계마다 온 세상을 걸어 보고, 지금 할 일을 하지 않은 채 다음 필수 사건들에 닿으면 안 된다
const DOOR_FLAGS := ["shrine_open", "ruins_open", "ruins_door", "tower_open"]
const SELF_GATED := ["nadim_after"]      # 늘 같은 자리에 있고, 대사가 스스로 앞 단계를 확인하는 사람
func story_order() -> void:
	G.new_game()
	var steps := Guide.steps()
	var ws := {}
	for id in Maps.DATA:
		if id in ["dream", "flame"]: continue      # 걸어서 드나들지 않는 곳
		main.load_map(id)
		ws[id] = main.world
		main.world.visible = false
		main.world.process_mode = Node.PROCESS_MODE_DISABLED
		main.world = null
	for i in steps.size():
		G.flags = {}
		for k in i: G.setf(steps[k][0])
		for f in DOOR_FLAGS: G.setf(f)
		if G.f("duri_in"): G.setf("racoon_dead")
		if G.f("mask_dead"): G.setf("nightfall")
		for w in ws.values(): w.refresh()
		var q := [["yeoul", "H"]]
		if G.f("nightfall"): q.append(["fogtown", "2"])
		var seen := {}
		while q.size():
			var a: Array = q.pop_front()
			if seen.has(a): continue
			seen[a] = true
			var w: World = ws[a[0]]
			G.map_id = a[0]
			if a[0] == "lava1":      # 구슬 문은 전용 풀이기가 검사하므로 열린 것으로 본다
				for e in w.ents: if e.d.t == "gate": for c in e.cells: w.by_cell.erase(c)
			w.spawn_at(a[1])
			var r := reach_no_events(w, w.cell_of(w.player.position))
			for j in range(i + 1, steps.size()):
				if steps[j][1] != a[0] or steps[j][0] in SELF_GATED: continue
				for e in w.ents:
					if e.k == steps[j][2] and e.on and not (steps[j][1] == steps[i][1] and steps[j][2] == steps[i][2]) and not steps.slice(0, i + 1).any(func(x): return x[1] == steps[j][1] and x[2] == steps[j][2]) and touch(w, e, r):
						bad("story order: %s reachable at %s:%s before %s" % [steps[j][0], a[0], e.k, steps[i][0]])
						break
			for e in w.ents:
				if e.d.t == "exit" and e.on and G.cond(e.d.get("cond", "")) and touch(w, e, r) and ws.has(e.d.to): q.append([e.d.to, e.d.at])
	for w in ws.values(): w.free()
	print("story order ok-check ", steps.size(), " steps")

## 용암굴 레버 퍼즐: (칸, 스위치) 상태공간 탐색으로 실제 풀이 가능성을 확인
func lava_solver(st: String) -> void:
	G.flags = {}
	main.load_map("lava1")
	var w: World = main.world
	w.spawn_at(st)
	var frontier := [[w.cell_of(w.player.position), 0]]
	var done := {}
	var got := {}
	while frontier.size():
		var s = frontier.pop_front()
		if done.has(s): continue
		done[s] = true
		G.setf("lava_sw", s[1])
		w.refresh()
		var r := reach(w, s[0])
		for e in w.ents: if e.on and touch(w, e, r): got[e.uid] = true
		for e in w.ents:
			if e.d.t == "lever" and touch(w, e, r):
				for dv in D4:
					if r.has(e.cell + dv):
						var ns := [e.cell + dv, 1 - s[1]]
						if not done.has(ns): frontier.append(ns)
						break
	for e in w.ents: if not got.has(e.uid) and e.d.t != "gate": bad("lava1 puzzle: cannot reach " + e.uid)

# ---------------------------------------------------------------- 스토리 완주
## 봇이 정식 경로를 따라 이벤트를 실제 코드로 실행하고, 지나간 필드 적과 싸운다.
var fight_fields := true
func enter(id: String, at: String) -> void:
	await main.go(id, at)
	await fights()
	loot()

func loot() -> void:
	for e in main.world.ents:
		if e.d.t == "chest" and not G.f("chest_" + e.uid):
			G.setf("chest_" + e.uid)
			if e.d.loot[0] == "gold": G.gold += e.d.loot[1]
			else: G.add_item(e.d.loot[0], e.d.loot[1])
	gear()

func fights() -> void:
	for e in main.world.ents.duplicate():
		if e.d.t == "enemy" and e.on: await main.field_battle(e, randf() < 0.4)
		_field_heal()

func _field_heal() -> void:
	for h in G.party:
		while h.hp < G.stat(h, "hp") * 0.55:
			var it := ""
			for i in ["rice", "dumpling", "feast"]: if G.has_item(i): it = i; break
			if it == "": break
			G.add_item(it, -1)
			h.hp = mini(G.stat(h, "hp"), h.hp + DB.ITEMS[it].hp)

func gear() -> void:
	for h in G.party:
		for id in G.items.keys():
			var it: Dictionary = DB.ITEMS[id]
			if not it.type in ["weapon", "armor", "acc"] or not G.can_equip(h, id): continue
			var sl := G.slot_of(id)
			var sc := func(eq): return G.stat(h, "atk", eq) * (0.4 if h.id == "yeonhwa" else 1.0) + G.stat(h, "mag", eq) * (1.3 if h.id == "yeonhwa" else 0.3) + G.stat(h, "def", eq) + G.stat(h, "res", eq) + G.stat(h, "hp", eq) * 0.15 + G.stat(h, "spd", eq)
			var ne: Array = h.eq.duplicate()
			ne[sl] = id
			if sc.call(ne) > sc.call(h.eq) and G.has_item(id): G.equip(h, sl, id)

func buy(shop: String) -> void:
	for h in G.party:
		for id in DB.SHOPS[shop]:
			var it: Dictionary = DB.ITEMS[id]
			if it.type in ["weapon", "armor"] and G.can_equip(h, id):
				var sl := G.slot_of(id)
				var ne: Array = h.eq.duplicate()
				ne[sl] = id
				var k := "mag" if h.id == "yeonhwa" and it.type == "weapon" else ("atk" if it.type == "weapon" else "def")
				if G.stat(h, k, ne) > G.stat(h, k) and G.gold >= it.price:
					G.gold -= it.price
					G.add_item(id)
					G.equip(h, sl, id)
	for id in ["dumpling" if "dumpling" in DB.SHOPS[shop] else "rice", "tea", "revive_i", "feast"]:
		if not id in DB.SHOPS[shop]: continue
		while G.gold > DB.ITEMS[id].price * 3 and G.items.get(id, 0) < 6:
			G.gold -= DB.ITEMS[id].price
			G.add_item(id)

func ev(n: String, k := "") -> void:
	var e = null
	if k != "": e = main.world.find_ent(k)
	await main.run_event(n, e)
	if main.world and Snd.cur == "": bad("no music after event %s on %s" % [n, G.map_id])      # 끈 음악을 다시 켜지 않은 곳

func rest() -> void:
	G.heal_all()

func log_state(t: String) -> void:
	print("%-12s Lv %s  gold %d  tags %d  time-battles %d" % [t, G.party.map(func(h): return h.lv), G.gold, G.tags.size(), main.bot_battles.size()])

func need(fl: String) -> void: if not G.f(fl): bad("flag not set: " + fl)

func story(true_route := true) -> void:
	G.new_game()
	G.playing = true
	main.busy += 1
	await main.story.intro()
	main.busy -= 1
	await main.go("yeoul", "H")
	await ev("mujin"); need("met_mujin")
	for x in ["kid", "aunt", "farmer", "guard", "smith", "granny"]: await ev(x)
	buy("yeoul")
	await enter("road", "1")
	await ev("oil"); await ev("herb1")
	await main.go("yeoul", "2")
	rest()
	await ev("mujin"); need("depart")
	await ev("granny"); need("q_herb")
	await main.interact(main.world.find_ent("Q"))
	for e in main.world.ents: if e.d.t == "tag" and e.on: await main.interact(e)
	buy("yeoul")
	await main.go("road", "1")
	await fights()
	await enter("forest1", "1")
	await ev("herb2")
	rest()
	log_state("forest1")
	await enter("forest2", "1")
	await ev("thief"); await ev("herb3")
	rest()
	await main.go("forest1", "2")
	await enter("den", "1")
	rest()
	await ev("den_boss"); need("duri_in")
	log_state("den")
	await ev("boss_racoon")
	await enter("shrine", "1")
	for k in ["J", "K", "I"]: await main.interact(main.world.find_ent(k))
	need("shrine_open")
	gear(); rest()
	await main.go("shrine_in", "1")
	await ev("shrine_boss"); await ev("big_lantern1"); need("ch1_done")
	await main.interact(main.world.find_ent("N"))
	log_state("ch1")
	await main.go("yeoul", "2")
	await ev("granny"); need("q_herb_done"); buy("yeoul")
	await main.go("dtown", "1")
	for x in ["dtrader", "nadim", "morae", "hunter", "hasim", "name_wall", "dry_well"]: await ev(x)
	await ev("yeonhwa_meet"); need("yeonhwa_in")
	buy("desert"); gear()
	await enter("dunes", "1")
	await ev("bag"); await ev("dtrader") ; need("q_bag_done")
	rest()
	await main.go("den", "1"); await ev("boss_racoon"); need("q_honey_done")
	log_state("dunes")
	await enter("ruins1", "1")
	var w: World = main.world
	solve_blocks(w)
	need("ruins_open")
	rest()
	await enter("ruins2", "1")
	await ev("ruins_key"); await ev("ruins_door"); need("ruins_door")
	await main.interact(main.world.find_ent("N"))
	rest()
	await ev("ruins_boss"); await ev("big_lantern2"); need("ch2_done")
	await main.go("dtown", "2"); await ev("nadim"); need("nadim_after")
	rest(); buy("desert"); gear()
	log_state("ch2")
	await main.go("dunes", "1"); await ev("elite1"); await main.go("dtown", "2"); await ev("hunter"); need("q_hunt1_done")
	rest()
	await enter("snowpass", "1")
	await main.go("stown", "1")
	await ev("gangmu_meet"); await ev("swoman"); await ev("nunsol")
	buy("snow"); gear(); rest()
	await main.go("ghouse", "1"); await ev("gangmu_letter")
	await enter("lake", "1")
	await ev("ice_fisher"); need("soup_given")
	rest()
	await ev("duel"); need("duel_done")
	log_state("duel")
	rest(); gear()
	await ev("elite2")
	await main.go("stown", "2"); await ev("swoman"); await ev("nunsol"); need("q_soup_done"); need("q_hunt2_done"); buy("snow"); gear(); rest()
	await enter("icecave", "1")
	rest()
	await main.go("iceheart", "1"); await ev("ice_boss"); await ev("big_lantern3"); need("ch3_done")
	log_state("ch3")
	await main.go("yeoul", "2"); await ev("mujin"); need("truth")
	rest()
	await main.go("stown", "1"); buy("snow")
	await enter("foot", "1")
	await ev("vmonk"); await ev("vsmith"); buy("volcano"); gear(); rest()
	await enter("lava1", "1")
	for e in main.world.ents: if e.d.t == "ore": await main.interact(e)
	rest()
	await enter("lava2", "1")
	for e in main.world.ents: if e.d.t == "ore" and e.on: await main.interact(e)
	rest()
	await ev("redsam_boss"); need("redsam_dead")
	await main.go("foot", "2"); await ev("vsmith"); need("q_ore_done"); buy("volcano"); gear(); rest()
	log_state("redsam")
	await main.go("crater", "1"); await ev("mask_boss"); need("nightfall")
	if G.map_id != "fogtown": bad("not in fogtown")
	log_state("ch4")
	for x in ["sohee", "morae_fog", "f1", "f2", "f3", "dead_lantern"]: await ev(x)
	if true_route: await ev("name_stone")
	buy("fog"); gear(); rest()
	await main.go("foghome", "1"); await ev("eunseo"); need("eunseo_met")
	await main.go("fogtown", "H"); await ev("flute"); await main.go("foghome", "1")
	if true_route: await ev("eunseo"); need("q_lullaby_done")
	gear()
	await enter("tower1", "1")
	rest()
	await enter("tower2", "1")
	for q in [["quiz1", 1], ["quiz2", 2], ["quiz3", 3]]: G.setf(q[0])
	G.setf("tower_open")
	rest()
	await ev("tengu_boss"); need("tengu_dead")
	rest(); await main.go("fogtown", "H"); buy("fog"); gear()
	log_state("tower")
	G.setf("final_talk")
	await main.go("summit", "1")
	if true_route and G.tags.size() != 12: bad("tags %d/12: %s" % [G.tags.size(), G.tags])
	main.busy += 1
	await main.story.ev_final_boss(null)
	main.busy -= 1
	need("saw_true" if true_route else "saw_normal")
	need("cleared")
	log_state("END")
	var lost := {}
	for b in main.bot_battles: if b[1] == "lose": lost[str(b[0])] = lost.get(str(b[0]), 0) + 1
	var eg := 0
	for b in main.bot_battles: if b[1] == "win": for x in b[0]: eg += DB.enemy_gold(x)
	print("enemy gold total ", eg)
	print("battles ", main.bot_battles.size(), " losses ", lost)
	for q in DB.QUESTS: if true_route and not G.f(DB.QUESTS[q][5]): bad("quest unfinished " + q)
	# 저장/불러오기 왕복
	var before := JSON.stringify([G.party, G.items, G.flags, G.tags, G.gold])
	if not G.save_game(9): bad("save failed")
	G.new_game()
	if not G.load_game(9): bad("load failed")
	if JSON.stringify([G.party, G.items, G.flags, G.tags, G.gold]) != before: bad("save roundtrip differs")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(9)))

## 돌 퍼즐: 블록마다 BFS (플레이어가 밀 위치에 설 수 있는지까지 검사)
func solve_blocks(w: World) -> void:
	var blocks := w.ents.filter(func(e): return e.d.t == "block")
	var plates := w.ents.filter(func(e): return e.d.t == "plate")
	for b in blocks:
		var best = null
		for p in plates:
			if w._block_at(p.cell): continue
			var r = _push_path(w, b, p.cell)
			if r != null and (best == null or r.size() < best.size()): best = r
		if best == null:
			bad("block unsolvable at %s" % b.cell)
			return
		for dv in best: if not w.push_block(b, dv): bad("push failed")

func _push_path(w: World, b: World.Ent, goal: Vector2i) -> Variant:
	var start := b.cell
	w.by_cell.erase(start)
	var q := [[start, w.cell_of(w.player.position), []]]
	var seen := {}
	var res = null
	while q.size():
		var s = q.pop_front()
		if s[0] == goal:
			res = s[2]
			break
		w.by_cell[s[0]] = b
		var r := reach(w, s[1])
		w.by_cell.erase(s[0])
		for dv in D4:
			var to: Vector2i = s[0] + dv
			var from: Vector2i = s[0] - dv
			if not r.has(from) or w.blocked(to): continue
			var key := [to, dv]
			if seen.has(key): continue
			seen[key] = true
			q.append([to, s[0], s[2] + [dv]])
	w.by_cell[start] = b
	return res

# ---------------------------------------------------------------- 밸런스
## [이름, 적, 레벨, 파티, 장비 단계]
const CASES := [
	["road", ["slime", "mushroom"], 1, 1, 1], ["forest1", ["mushroom", "mouse"], 3, 1, 1], ["forest2", ["bamboo", "larva"], 4, 1, 2], ["den", ["racoon", "racoon"], 5, 1, 2],
	["B racoon", ["b_racoon"], 5, 2, 2], ["shrine", ["lantern", "spider"], 6, 2, 2], ["B bamboo", ["b_bamboo"], 7, 2, 2], ["dunes", ["mole", "lizard"], 9, 3, 2], ["ruins", ["skull", "eye"], 10, 3, 3], ["B cyclop", ["b_cyclop"], 12, 3, 3], ["E reptile", ["reptile"], 12, 3, 3],
	["snow", ["axolot", "bluebat"], 13, 3, 3], ["B gangmu", ["b_gangmu"], 14, 3, 4], ["cave", ["slime3", "axolot"], 15, 4, 4], ["B ice", ["b_ice"], 16, 4, 4], ["E bear", ["bear"], 15, 4, 4],
	["lava", ["cyclope", "flam"], 18, 4, 4], ["B redsam", ["b_redsam"], 19, 4, 5], ["B mask", ["b_mask"], 20, 4, 5], ["tower", ["skullblue", "shade"], 21, 4, 5], ["B tengu", ["b_tengu"], 23, 4, 5], ["B mumyeong", ["b_mumyeong"], 24, 4, 5], ["B flame", ["b_flame"], 25, 4, 6]]

func balance(n: int) -> void:
	for c in CASES:
		for diff in [1, 2]:
			G.settings.diff = diff
			var win := 0
			var rounds := 0.0
			var hpleft := 0.0
			var dead := 0.0
			for k in n:
				G.new_game()
				G.party = []
				for i in c[3]:
					var h: Dictionary = G.make_hero(G.PARTY_ORDER[i], c[2])
					var t: int = c[4]
					var wp: String = {"haesol": "sw", "duri": "cl", "yeonhwa": "st", "gangmu": "sp"}[h.id]
					h.eq[0] = wp + str(clampi(mini(t, 5) - (2 if wp == "sp" else 0), 1, 5))
					h.eq[1] = "ar" + str(mini(t, 5))
					h.hp = G.stat(h, "hp")
					h.mp = G.stat(h, "mp")
					G.party.append(h)
				G.items = {"rice": 4, "tea": 2, "revive_i": 1} if c[2] < 8 else ({"dumpling": 5, "tea": 4, "revive_i": 2} if c[2] < 17 else {"feast": 6, "honey": 3, "revive_i": 3})
				var b := Battle.new()
				b.fast = true
				b.setup(main, c[1], {"boss": c[0][0] == "B", "bless": c[0] == "B flame"})
				var r := await b.run()
				if r == "win": win += 1
				rounds += b.rnd
				for u in b.units: if u.side == 0:
					hpleft += float(u.hp) / u.mhp / c[3]
					if u.hp <= 0: dead += 1
				b.free()
			print("%-12s diff%d win %3d%%  rounds %4.1f  hp %3d%%  dead %.1f" % [c[0], diff, 100 * win / n, rounds / n, 100 * hpleft / n, dead / n])

# ---------------------------------------------------------------- 화면 캡처
func snap(path: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var only := OS.get_cmdline_user_args().slice(2)
	var want := func(k): return only.is_empty() or k in only
	G.new_game()
	G.settings.full = false
	main.fader.color.a = 0
	if want.call("title"):
		var t := Title.new()
		main.ui_layer.add_child(t)
		t.items = [["이어하기", ""], ["새 이야기", ""], ["설정", ""], ["끝내기", ""]]
		await snap(dir + "/00_title.png")
		t.free()
	for h in ["duri", "yeonhwa", "gangmu"]: G.party.append(G.make_hero(h, 12))
	G.party[0] = G.make_hero("haesol", 12)
	G.objective = "남쪽 숲길 끝에서 등유 항아리를 찾자."
	main.busy = 0
	if want.call("maps"):
		for id in Maps.DATA:
			G.flags = {"depart": 1, "met_mujin": 1}
			main.load_map(id)
			var w: World = main.world
			w.set_process(false)
			main.hud.name_t = 0
			if w.b.marks.has("1"): w.spawn_at("1")
			else: w.place(Vector2(w.b.w * 8, w.b.h * 8))
			w.set_process(true)
			G.bot = true
			await snap("%s/map_%s.png" % [dir, id])
			# 전체 맵
			var z := minf(480.0 / (w.b.w * 16), 270.0 / (w.b.h * 16))
			w.cam.limit_left = -10000; w.cam.limit_top = -10000; w.cam.limit_right = 10000; w.cam.limit_bottom = 10000
			main.cam_target = Vector2(w.b.w * 8, w.b.h * 8)
			w.cam.zoom = Vector2(z, z)
			main.hud.visible = false
			w.mod.color = Color.WHITE
			w.lamp_light.enabled = false
			get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			await snap("%s/full_%s.png" % [dir, id])
			get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			main.hud.visible = true
			main.cam_target = null
	main.load_map("yeoul")
	main.world.spawn_at("H")
	for i in ["sw2", "ar2", "cl2", "ac_hp", "honey", "tea", "k_lamp", "bomb"]: G.add_item(i, 2)
	G.tags = ["morae", "hyeon", "sohee"]
	G.setf("q_herb"); G.setf("q_bag"); G.setf("q_bag_done")
	G.bestiary = {"slime": 3, "b_racoon": 1, "mushroom": 2}
	G.known_weak = {"slime": ["slash"], "b_bamboo": ["slash"], "bamboo": ["fire"]}
	if want.call("ui"):
		G.bot = false
		main.dialog.say("hanbyeol", "쌍둥인데 뭐 어때! 아무도 모를걸.\n오늘 하루만 네가 '한별', 내가 '해솔'. 응?")
		main.busy = 1
		await get_tree().create_timer(1.2).timeout
		await snap(dir + "/ui_dialog.png")
		main.dialog.open = false
		var ms := MenuScreen.new()
		main.ui_layer.add_child(ms)
		ms.main = main
		for t in 8:
			ms.tab = t
			ms.depth = 1
			ms.hi = 1
			ms.i = 0
			ms._refresh()
			await snap("%s/ui_menu%d.png" % [dir, t])
		ms.tab = 0; ms.depth = 0
		await snap(dir + "/ui_menu_main.png")
		ms.free()
		var sh := ShopScreen.new()
		sh.shop_id = "desert"
		main.ui_layer.add_child(sh)
		sh._refresh(); sh.i = 7
		await snap(dir + "/ui_shop.png")
		sh.free()
		main.hud.show_get("Items/Object/Paper", "이름패 '모래' (5/12)", DB.TAGS.morae[1] + "\n" + DB.TAGS.morae[2])
		await snap(dir + "/ui_get.png")
		main.hud.get_box = []
	if want.call("battle"):
		G.bot = false
		main.busy = 1
		main.hud.visible = false
		var list := [["forest", ["slime", "mushroom", "mouse"]], ["deep", ["b_racoon"]], ["shrine", ["b_bamboo"]], ["desert", ["mole", "lizard"]], ["ruins", ["b_cyclop"]], ["snow", ["b_gangmu"]], ["snow", ["b_ice", "slime3", "slime3"]], ["ash", ["b_redsam"]], ["ash", ["b_mask"]], ["tower", ["b_tengu"]], ["tower", ["b_mumyeong"]], ["ash", ["b_flame"]], ["fog", ["beast", "shade", "beast"]], ["den", ["racoon", "racoon"]]]
		var n := 0
		for x in list:
			var b := Battle.new()
			b.setup(main, x[1], {"bg": x[0], "boss": x[1][0].begins_with("b_")})
			main.bt_layer.add_child(b)
			b.fade = 0
			b.rnd = 1
			b.order = b._order()
			b.next_order = b._order(false)
			b.cur = b.units[n % 4]
			b.order.erase(b.cur)
			b.menu = [{"mode": "cmd", "i": 0, "cmds": ["공격", "기술", "도구", "방어", "도망"], "boost": 1, "u": b.cur}, {"mode": "skill", "i": 1, "list": b.cur.h.skills, "u": b.cur, "boost": 0}, {"mode": "target", "t": [b.units[4]], "act": {"sk": "attack"}, "u": b.cur}][n % 3]
			if n % 3 == 2: b.targets = [b.units[4]]
			b.fx(b.units[4], ["slash1", "flam", "ice", "thunder", "circle_s", "explosion"][n % 6])
			b.pop(b.units[4], "128", Color("ffe27a"), true)
			b.pop(b.units[1], "42", UI.INK)
			await get_tree().create_timer(0.16).timeout
			await snap("%s/bt_%02d.png" % [dir, n])
			b.free()
			n += 1

func timing() -> void:
	G.new_game()
	G.party = [G.make_hero("haesol", 5)]
	for id in ["yeoul", "forest2", "dunes", "shrine", "lava1", "dtown"]:
		var t := Time.get_ticks_msec()
		var b := MapB.new()
		b.build(id, Maps.DATA[id])
		var t2 := Time.get_ticks_msec()
		main.load_map(id)
		print(id, " build ", t2 - t, "ms  load ", Time.get_ticks_msec() - t2, "ms")
	for k in Battle.BGS:
		var b := Battle.new()
		var t := Time.get_ticks_msec()
		b._make_bg(k)
		print("bg ", k, " ", Time.get_ticks_msec() - t, "ms")
		b.free()

## 얼음 맵: 닿을 수 있는 모든 칸에서 다시 모든 개체에 닿을 수 있어야 한다 (갇힘 방지)
func ice() -> void:
	G.new_game()
	for id in ["icecave", "lake"]:
		main.load_map(id)
		var w: World = main.world
		G.setf("duel_done")
		w.refresh()
		w.spawn_at("1")
		var all := reach(w, w.cell_of(w.player.position))
		var miss := {}
		for c in all:
			var r := reach(w, c)
			for e in w.ents: if e.on and e.d.t != "enemy" and not touch(w, e, r): miss[e.uid] = miss.get(e.uid, []) + [c]
		print(id, " cells ", all.size())
		for k in miss: bad("%s unreachable from %d cells e.g. %s" % [k, miss[k].size(), miss[k].slice(0, 5)])


## 목표 표시: 이야기 단계마다, 갈 수 있는 모든 맵에서 표시가 하나 이상 있고 맞는 곳을 가리키는지
const STEPS := ["met_mujin", "got_oil", "depart", "thief", "duri_in", "bamboo_dead", "ch1_done", "yeonhwa_in", "cyclop_dead", "ch2_done", "nadim_after", "gangmu_met", "duel_done", "ice_dead", "ch3_done", "truth", "redsam_dead", "mask_dead", "eunseo_met", "tengu_dead"]
func guide_check(dir: String) -> void:
	var gd: Guide = main.hud.guide
	gd.set_process(false)
	var n := 0
	for st in STEPS.size() + 1:
		G.new_game()
		for i in st: G.setf(STEPS[i])
		if G.f("duri_in"): G.setf("racoon_dead"); G.setf("shrine_open")
		if G.f("cyclop_dead"): G.setf("ruins_open"); G.setf("ruins_door")
		if G.f("mask_dead"): G.setf("nightfall")
		if G.f("tengu_dead"): G.setf("tower_open")
		var goal := Guide.main_goal()
		var start := "fogtown" if G.f("nightfall") else "yeoul"
		if not G.f("nightfall"): G.lamps = ["yeoul"] + (["forest1"] if st > 2 else []) + (["dtown"] if st > 6 else []) + (["stown"] if st > 10 else [])
		for id in Maps.DATA:
			if id in ["dream", "flame"] or Guide.route(start, id)[1] == 999: continue
			main.load_map(id)
			gd.rebuild()
			if gd.marks.is_empty() or gd.marks[0].col != Guide.MAIN:
				bad("no main mark: step %d %s goal %s" % [st, id, goal])
				continue
			var k: String = gd.marks[0].ent.k
			if id == goal[0]:
				if gd.marks[0].label != "": bad("wrong mark %s %s %s" % [st, id, k])
			elif gd.marks[0].ent.d.t == "exit":
				var to: String = Guide._exit_to(id, k)
				if Guide.route(to, goal[0])[1] >= Guide.route(id, goal[0])[1] and not to in G.lamps and Guide.route(id, goal[0])[1] < 999: bad("exit leads away %d %s->%s goal %s" % [st, id, to, goal])
			n += 1
	# 의뢰: 받은 뒤 목적지 맵에서 표시되는지
	for q in DB.QUESTS:
		G.new_game()
		for f in STEPS: G.setf(f)
		for f in ["racoon_dead", "nightfall"]: G.setf(f)
		G.flags.erase("tengu_dead")
		G.setf(DB.QUESTS[q][3])
		for g in Guide.quest_goal(q):
			main.load_map(g[0])
			gd.rebuild()
			if not gd.marks.any(func(m): return m.col == Guide.SUB and m.label == ""): bad("quest mark %s %s" % [q, g])
			n += 1
		if Guide.quest_goal(q).is_empty(): bad("no quest goal " + q)
	print("guide checks ", n)
	gd.set_process(true)
	if dir == "" or DisplayServer.get_name() == "headless": return
	DirAccess.make_dir_recursive_absolute(dir)
	main.fader.color.a = 0
	var shot := func(name: String, map: String, at: String, flags: Array):
		G.new_game()
		for f in flags: G.setf(f)
		main.load_map(map)
		main.world.spawn_at(at)
		main.hud.name_t = 0
		G.bot = false
		main.busy = 0
		await get_tree().create_timer(0.5).timeout
		await snap(dir + "/" + name + ".png")
		G.bot = true
	await shot.call("g1", "yeoul", "H", [])
	await shot.call("g2", "yeoul", "H", ["met_mujin"])
	await shot.call("g3", "forest1", "2", STEPS.slice(0, 4) + ["q_herb"])
	await shot.call("g4", "dtown", "1", STEPS.slice(0, 7) + ["q_bag"])
	await shot.call("g5", "iceheart", "1", STEPS.slice(0, 15) + ["duel_done"])
	await shot.call("g6", "stown", "1", STEPS.slice(0, 11) + ["q_soup"])
	G.setf("q_bag"); G.setf("q_herb"); G.setf("herb1")
	var ms := MenuScreen.new()
	main.ui_layer.add_child(ms)
	ms.main = main
	ms.tab = 5; ms.depth = 1
	ms._refresh()
	await snap(dir + "/g7.png")
	ms.tab = 7; ms.i = 7
	await snap(dir + "/g8.png")
	ms.free()