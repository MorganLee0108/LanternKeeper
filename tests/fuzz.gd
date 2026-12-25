extends RefCounted
## 무작위 연타 시험: --test-fuzz <난수 시작값> <시작 저장 파일> <프레임 수>
## 아무 키나 마구 누르다가(mash) 멈추고 정리해(settle) 화면에 남은 것·저장·갇힘이 없는지 본다(check).
## 같은 시작값은 같은 키를 누른다. 실패하면 FUZZ 줄의 값으로 다시 돌린다. SCRIPT ERROR 는 부르는 쪽(final.ps1, run.ps1)이 센다.
var t
var main
var rb
var rng := RandomNumberGenerator.new()
var until := {}
var frames := 0
var target = null
var tgt_t := 0
var last_b = null
var mode := "mash"
var mode_t := 0
var sig := ""
var sig_t := 0
var idle := 0
var budget := 0
var log_ring := []
var cnt := {"battle": 0, "win_rig": 0, "lose_rig": 0, "settle": 0, "reload": 0, "map": 0}
var lastmap := ""
const ACTS := ["up", "down", "left", "right", "ok", "back", "menu", "next", "prev", "dash"]

func run(tests, a: Array) -> void:
	t = tests
	main = t.main
	rb = load("res://tests/robot.gd").new()
	rb.t = t
	rb.main = main
	G.bot = false
	G.settings.tut = int(a[1]) % 2 == 0
	G.settings.text = int(a[1]) % 3
	G.settings.diff = int(a[1]) % 3
	G.settings.ends = 0
	G.user_dir = "user://fuzz%s_%s_" % [a[1], a[2].get_file().get_basename()]
	budget = int(a[3])
	main.tester = null      # 제목으로 돌아가기도 실제처럼 장면을 다시 부른다
	if Engine.has_meta("fz"):
		var m: Dictionary = Engine.get_meta("fz")
		frames = m.frames
		cnt = m.cnt
		cnt.reload += 1
		rng.seed = int(a[1]) * 1000 + cnt.reload
		seed(rng.seed)
		main.title()
	else:
		rng.seed = int(a[1]) * 1000
		seed(rng.seed)
		var s := FileAccess.get_file_as_string(a[2])
		print("FUZZ start seed ", a[1], " ck ", a[2].get_file(), " frames ", budget)
		clear_saves(G.user_dir)
		for i in [0, 3]:
			var f := FileAccess.open(G.slot_path(i), FileAccess.WRITE)
			f.store_string(s)
			f.close()
		if not G.load_game(3):
			t.bad("load")
			return
		G.playing = true
		main.load_map(G.map_id)
		main.world.place(G.pos, G.dir)
		main.fader.color.a = 0
	t.get_tree().process_frame.connect(step)      # 게임보다 먼저 불려야 누른 키가 같은 프레임에 읽힌다
	while not done: await t.get_tree().process_frame
	rel()
	clear_saves(G.user_dir)
	print("FUZZ seed ", a[1], " ck ", a[2].get_file(), " frames ", frames, " ", cnt, " end map ", G.map_id, " ends ", G.settings.ends, " log ", Engine.get_meta("fzlog", []))

## 이 시험의 접두어로 만든 파일을 모두 지운다 (.bak, .tmp, 설정 포함)
static func clear_saves(prefix: String) -> void:
	var p := prefix.trim_prefix("user://")
	if p == "": return      # 접두어가 없으면 실제 저장이다
	for f in DirAccess.get_files_at("user://"): if f.begins_with(p): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

var done := false
func step() -> void:
	if done or not is_instance_valid(t) or not is_instance_valid(main) or not main.is_inside_tree(): return
	Engine.set_meta("fz", {"frames": frames, "cnt": cnt})
	frames += 1
	tick()
	if mode == "dead" or frames >= budget: done = true

func rel() -> void:
	for k in ACTS: Input.action_release(k)
	until = {}

func press(k: String, n: int) -> void:
	Input.action_press(k)
	until[k] = frames + n

func top():
	var r = null
	for c in main.ui_layer.get_children(): if c != main.dialog and not c.is_queued_for_deletion(): r = c
	return r

func title_node():
	for c in main.ui_layer.get_children(): if c is Title and not c.is_queued_for_deletion(): return c
	return null

func signature() -> String:
	var b = main.battle_node
	var c = top()
	var o := [main.busy, main.dialog.lines, main.dialog.opts, main.dialog.narr, main.dialog.card, main.hud.get_box.size(), G.map_id]
	o.append(main.world.player.position if main.world else null)
	if b: o.append([b.rnd, b.cur.name if b.cur else "", b.say_text, b.menu.get("mode", ""), b.units.map(func(u): return u.hp)])
	if c: o.append([c.get_script().get_global_name(), c.y if c is Credits else 0])
	return str(o)

func fail(s: String) -> void:
	t.bad("fuzz f%d map %s: %s | sig %s | log %s" % [frames, G.map_id, s, signature(), log_ring])

func note(s: String) -> void:
	Engine.set_meta("fzlog", Engine.get_meta("fzlog", []) + [s])
	log_ring.append("%d:%s" % [frames, s])
	if log_ring.size() > 14: log_ring.pop_front()

func tick() -> void:
	for k in until.keys():
		if frames >= until[k]:
			Input.action_release(k)
			until.erase(k)
	if G.map_id != lastmap:
		lastmap = G.map_id
		cnt.map += 1
		note("map " + lastmap)
	var b = main.battle_node
	if b != null and not is_same(b, last_b):
		last_b = b
		cnt.battle += 1
		var r := rng.randf()
		note("battle %s %.2f" % [b.units.filter(func(u): return u.side == 1).map(func(u): return u.id), r])
		if r < 0.3:      # 전멸하기 쉬운 전투
			cnt.lose_rig += 1
			for u in b.units: if u.side == 0: u.hp = 1
		elif r < 0.85:      # 금방 끝나는 전투. 일부는 양쪽 모두 1 근처, 일부는 모두 독
			cnt.win_rig += 1
			for u in b.units:
				if u.side == 1: u.hp = maxi(1, u.hp / 12)
				elif r > 0.7: u.hp = 1
				if r > 0.6: u.st["poison"] = 9
	mode_t += 1
	if mode == "mash":
		if mode_t > 1500:
			mode = "settle"
			mode_t = 0
			sig_t = 0
			idle = 0
			rel()
			cnt.settle += 1
		else: mash()
		return
	settle()

func walk_dir(w: World) -> String:
	if target != null and not w.ents.has(target): target = null
	if target == null or tgt_t <= 0 or not target.on:
		var c: Array = w.ents.filter(func(e): return e.on)
		if c.is_empty(): return ""
		target = c[rng.randi() % c.size()]
		tgt_t = 160
	tgt_t -= 1
	var g: Dictionary = {w.cell_of(target.node.position): 1} if target.d.t == "enemy" else rb.goal_cells(w, target, target.d.t in ["exit", "trig", "tele"])
	var cc := w.cell_of(w.player.position)
	var s: int = rb.first_step(w, cc, g)
	if s == -2:
		tgt_t = 0
		return ""
	if s == -1:
		if rng.randf() < 0.1: tgt_t = 0
		for i in 4: if target.cells.has(cc + rb.D4[i]): return rb.KEY[i]
		return rb.KEY[w.player.dir]
	var d := w.feet(cc) - w.player.position
	if s < 2 and absf(d.x) > 2.6: return "right" if d.x > 0 else "left"
	if s >= 2 and absf(d.y) > 2.6: return "down" if d.y > 0 else "up"
	return rb.KEY[s]

func title_keys(ti, p: float) -> void:
	if frames % 8 != 0: return
	if main.dialog.opts.size(): press("ok" if rng.randf() < 0.5 else "down", 3)      # 제목 위에 뜬 물음
	elif top() != ti: press("ok" if rng.randf() < p else "down", 3)
	elif ti.mode != "menu": press("back", 3)
	elif ti.items[ti.i][1] == "load": press("ok", 3)
	else: press("up", 3)

func mash() -> void:
	var ti = title_node()
	if ti != null:
		title_keys(ti, 0.6)
		return
	if main.busy == 0 and main.world and main.battle_node == null and frames % 3 == 0 and rng.randf() < 0.85:
		var k := walk_dir(main.world)
		for x in ["up", "down", "left", "right"]:
			if x != k and rng.randf() < 0.9:
				Input.action_release(x)
				until.erase(x)
		if k != "": press(k, 6)
	var rate := 0.06 if main.busy == 0 else 0.3
	for n in 2:      # 한 프레임에 두 키까지
		if rng.randf() < rate:
			var r := rng.randf()
			var k: String = "ok" if r < 0.55 else ACTS[rng.randi() % ACTS.size()]
			if until.has(k):
				Input.action_release(k)
				until.erase(k)
			else: press(k, 1 + rng.randi() % 5)

func settle() -> void:
	var ti = title_node()
	var s := signature()
	if s != sig:
		sig = s
		sig_t = 0
	else: sig_t += 1
	if sig_t > 2400:
		fail("STUCK busy %d fader %.2f title %s" % [main.busy, main.fader.color.a, [ti.items, ti.i, ti.mode, G.user_dir, G.latest_slot(), G.bot] if ti else ""])
		mode = "dead"
		return
	if mode_t > 60000:
		fail("settle too long")
		mode = "dead"
		return
	if ti == null and main.busy == 0 and main.world and main.battle_node == null:
		idle += 1
		if idle > 40:
			check()
			mode = "mash"
			mode_t = 0
		return
	idle = 0
	if ti != null:
		title_keys(ti, 1.0)
		return
	if frames % 9 != 0: return
	var b = main.battle_node
	var c = top()
	if c != null and not c is GameOver:
		if c is Credits: press("ok", 8 if c.y > -1200 else 3)
		else: press("ok" if c is Tutorial else "back", 3)
		return
	if b != null and c == null:
		for u in b.units:
			if u.side == 1 and u.hp > 1: u.hp = 1
			elif u.side == 0 and u.hp > 0: u.hp = u.mhp
		if b.menu.get("mode", "") == "cmd" and b.menu.i != 0: press("up", 3)
		else: press("ok", 3)
		return
	if main.dialog.opts.size() and rng.randf() < 0.4: press("down", 3)
	else: press("ok", 3)

func check() -> void:
	var w: World = main.world
	var e := []
	if main.fader.color.a > 0.05: e.append("fader %.2f" % main.fader.color.a)
	if not main.hud.visible: e.append("hud hidden")
	if main.dialog.open or main.dialog.opts.size() or main.dialog.narr != "" or main.dialog.card.size(): e.append("dialog left")
	if main.hud.get_box.size(): e.append("get box left")
	if main.bt_layer.get_child_count() > 0: e.append("battle left")
	if top() != null: e.append("screen left")
	if main.cutscene_walk: e.append("cutscene_walk")
	if not G.playing: e.append("not playing")
	if not w.free_at(w.player.position): e.append("player in wall %s" % w.player.position)
	if not w.player.visible: e.append("player hidden")
	var r: Dictionary = t.reach(w, w.cell_of(w.player.position))
	if G.map_id != "lava1" and not w.ents.any(func(x): return x.d.t == "exit" and t.touch(w, x, r)): e.append("no exit reachable %s" % w.player.position)
	var ids := {}
	for h in G.party:
		if h.hp <= 0 or ids.has(h.id): e.append("party " + str([h.id, h.hp]))
		ids[h.id] = 1
	for i in G.items: if G.items[i] <= 0 or G.items[i] > 99 or not DB.ITEMS.has(i): e.append("item " + i)
	if G.gold < 0: e.append("gold")
	if G.peek(0).is_empty(): e.append("autosave broken")
	for k in main.extras: if is_instance_valid(main.extras[k]) and not main.extras[k].is_queued_for_deletion(): e.append("extra left " + k)
	if G.objective == "": e.append("no objective")
	if e.size(): fail("CHECK " + str(e))
