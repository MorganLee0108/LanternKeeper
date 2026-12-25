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

## 우두머리의 예고 행동: 예고가 떠 있는 화면과 실행 화면. 사용: --test-tour <폴더> sigs <우두머리 번호>
func sigs() -> void:
	G.settings.tut = false
	var a := OS.get_cmdline_user_args()
	var ids: Array = DB.SIG.keys()
	if a.size() > 3: ids = [ids[int(a[3])]]
	for id in ids:
		var lv: int = DB.ENEMIES[id].lv
		await start([id], ["haesol", "duri", "yeonhwa", "gangmu"], lv, {"boss": true, "bg": ["den", "shrine", "ruins", "snow", "snow", "ash", "ash", "tower", "tower", "ash"][DB.SIG.keys().find(id)]})
		await turn()
		var b: Battle = main.battle_node
		var e: Dictionary = b.units[4]
		G.known_weak[id] = e.weak.duplicate()
		await b._telegraph(e, DB.SIG[id])
		await sec(0.5)
		await snap(id + "_plan")
		b.exec(e, b._plan_act(e))
		for i in 4:
			await sec(0.35)
			await snap(id + "_act%d" % i)
		await sec(1.5)
		await snap(id + "_after")
		main.battle_node.queue_free()
		main.battle_node = null
		await sec(0.2)

## 상태가 가득할 때: 우두머리, 적 넷, 봉인된 기술창, 예고 중 대상 고르기, 흔들림과 무너짐
func full() -> void:
	G.settings.tut = false
	await start(["b_tengu"], ["haesol", "duri", "yeonhwa", "gangmu"], 24, {"boss": true, "bg": "tower"})
	await turn()
	var b: Battle = main.battle_node
	var e: Dictionary = b.units[4]
	load_status(b)
	e.st = {"defdn": 3, "burn": 2, "spddn": 2, "atkup": 3, "defup": 2}
	G.known_weak["b_tengu"] = e.weak.duplicate()
	await b._telegraph(e, DB.SIG.b_tengu)
	await sec(0.6); await snap("boss_status")
	b.cur.sealed = b.cur.h.skills[1]
	await key("down"); await key("ok"); await snap("sealed")
	await key("right"); await key("ok", 0.1); await snap("sealed_deny")
	await sec(1.2); await key("back"); await key("up"); await key("ok"); await snap("target_with_plan")
	await key("back")
	e.sh = 1
	b._apply(b.units[3], e, DB.SKILLS.pierce_thrust, 0, "pierce_thrust")
	await sec(0.1); await snap("break")
	await sec(0.35); await snap("break2")
	main.battle_node.queue_free()
	await sec(0.2)
	await start(["slime3", "axolot", "bluebat", "slime3"], ["haesol", "duri", "yeonhwa", "gangmu"], 16, {"bg": "snow"})
	await turn()
	b = main.battle_node
	load_status(b)
	for u in b.units: if u.side == 1: u.st = {"burn": 3, "defdn": 4, "spddn": 2, "atkdn": 3}
	await snap("four_status")
	await key("ok"); await snap("four_target")
	await key("back")
	await hero("gangmu")
	await key("down"); await key("ok"); await key("right"); await snap("taunt_desc")
	main.battle_node.queue_free()
	await sec(0.2)
	await start(["b_bamboo"], ["haesol", "duri"], 9, {"boss": true, "bg": "shrine"})
	await turn()
	b = main.battle_node
	await b.exec(b.units[2], {"sk": "e_charge", "t": [b.units[2]]})
	await sec(1.0); await snap("charge")

func load_status(b: Battle) -> void:
	for u in b.units: if u.side == 0: u.st = {"atkup": 4, "defup": 3, "regen": 5, "burn": 2, "spddn": 2, "seal": 2}

## 로봇이 실제 키로 싸운다: 새 예고 행동과 봉인에도 멈추지 않는지. --test-tour <폴더> robot <우두머리 번호>
func robot() -> void:
	G.settings.tut = false
	var id: String = DB.SIG.keys()[int(OS.get_cmdline_user_args()[3])]
	var r = load("res://tests/robot.gd").new()
	r.t = t
	r.main = main
	await start([id], ["haesol", "duri", "yeonhwa", "gangmu"], maxi(8, DB.ENEMIES[id].lv - 1), {"boss": true})
	while main.battle_node == null: await t.get_tree().process_frame
	var b: Battle = main.battle_node
	Engine.time_scale = 4.0
	var plans := 0
	var had := false
	for i in 60000:
		await t.get_tree().process_frame
		if b.result != "": break
		r.tick()
		var on: bool = not b.units[4].plan.is_empty()
		if on and not had: plans += 1
		had = on
	Engine.time_scale = 1.0
	print("robot ", id, " result=", b.result, " rounds=", b.rnd, " plans=", plans)
	if b.result == "": t.bad("robot stuck " + id)
