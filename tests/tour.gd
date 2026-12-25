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
	G.settings.full = false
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

# ================================================================ 화면 점검: ttl fld dlg menu4 menu5 empty shp over win boxes audit
func field(map: String, at := "", party := ["haesol"], lv := 5) -> void:
	G.settings.tut = false
	G.new_game()
	G.party = []
	for h in party: G.party.append(G.make_hero(h, lv))
	main.load_map(map)
	if at != "": main.world.spawn_at(at)
	main.fader.color.a = 0
	main.busy = 0

func ttl() -> void:
	for k in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(k)))
	G.settings.tut = true
	main.title()
	await sec(1.4); await snap("title_nosave")
	await key("ok"); await snap("diff")
	await key("up"); await snap("diff_easy"); await key("down")
	await key("back"); await key("down"); await key("ok"); await snap("set")
	await key("back"); await key("up")
	await key("ok"); await key("ok", 1.6); await snap("intro1")
	await key("ok", 1.4); await snap("intro2")
	await key("ok", 1.4); await snap("intro3")
	await key("ok", 1.4); await snap("intro4")
	await key("ok", 1.5); await snap("card"); await key("ok", 2.8); await snap("home1")
	for i in 60:
		if main.hud.get_box.size(): break
		await key("ok", 0.2)
	await snap("getbox"); await key("ok", 0.6)
	for i in 60:
		if open_tut() != null: break
		await key("ok", 0.2)
	await sec(0.3); await snap("tut")
	for i in 12:
		if open_tut() == null: break
		await key("ok", 0.3)
	await sec(0.5); await snap("first_control")
	await sec(4); await snap("first_control2")

func fld() -> void:
	field("yeoul", "1")
	main.set_objective("광장의 등불 앞에서 무진 할아버지를 만나자.")
	main.hud.name_t = 2.8
	await sec(0.8); await snap("yeoul_start")
	await sec(3); await snap("yeoul_later")
	var L := ["haesol", "duri", "yeonhwa", "gangmu"]
	field("forest2", "1", L, 12)
	for k in ["met_mujin", "got_oil", "depart", "thief", "duri_in"]: G.setf(k)
	main.set_objective("푸른숲 깊은 곳의 동쪽 길로 나가 사막 마을 마른나루로 가자.")
	main.quest("herb"); main.quest("honey"); main.quest_done("honey")
	await sec(0.8); await snap("forest_quests")
	field("shrine", "1", L, 12)
	for k in ["met_mujin", "got_oil", "depart", "thief", "duri_in"]: G.setf(k)
	main.set_objective("얼어붙은 호수 북쪽으로 가자. 강무의 오두막(동쪽 천막)도 살펴보자.")
	main.tip(main.MAP_TIP["shrine"])
	await sec(3.2); await snap("shrine_tip")
	field("snowpass", "1", L, 12)
	for k in ["met_mujin", "got_oil", "depart", "thief", "duri_in", "bamboo_dead", "ch1_done", "yeonhwa_in", "cyclop_dead", "ch2_done"]: G.setf(k)
	main.set_objective("북쪽 흰고개를 넘어 눈마루로 가자. 등불의 진실을 알아내야 한다.")
	await sec(3.2); await snap("snow_obj")
	field("dtown", "1", L, 12)
	for k in ["met_mujin", "got_oil", "depart", "thief", "duri_in", "bamboo_dead", "ch1_done", "q_bag", "q_hunt1", "q_honey"]: G.setf(k)
	main.set_objective("마른나루로 돌아가 나딤과 모래에게 소식을 전하자.")
	await sec(3.2); await snap("dtown")
	main.set_objective("남쪽 모래언덕을 지나 모래 유적으로 가자.")
	await sec(0.3); await snap("obj_changed")

func dlg() -> void:
	field("yeoul", "1", ["haesol", "duri"], 5)
	main.busy = 1
	main.say("haesol", "아니요. 여기 있어요. 당신 오라비가 숨겨 둔 거예요. 데리러 오겠다고 써 놓고, 불이 붙는 순간 잊어버려서... 못 온 거예요.")
	await sec(0.5); await snap("typing"); await key("ok"); await snap("full"); await key("ok", 0.5)
	main.say("f1", "우리는 모두 '올해의 이름'이었네. 억울하냐고? 글쎄. 그해 겨울 아무도 얼어 죽지 않았다면, 나쁘지만은 않지. ...그래도 가끔은 누가 불러 줬으면 해.")
	await sec(0.3); await key("ok"); await snap("long1"); await key("ok", 0.5)
	if main.dialog.open:
		await key("ok"); await snap("long2"); await key("ok")
	main.say("sys", "'빛의 고리는 짝을 부른다. 그러나 하나는 거짓으로 돌아간다.\n탑의 계단은 동쪽에 있다.'")
	await sec(0.3); await key("ok"); await snap("sys"); await key("ok")
	main.dialog.lines = []
	main.choice(["쉬기 (회복 · 저장)", "저장하기", "등불 이동", "떠난다"])
	await sec(0.3); await snap("lamp_menu"); await key("back"); print("lamp menu still open after X: ", main.dialog.opts.size() > 0); await key("up"); await key("ok")
	main.story.quiz(2, "'불에 넣은 자장가의 뒷소절 대신, 설원의 등불은 누구를 데려갔는가?'", ["화롯가 여인", "강무", "아무도 데려가지 않았다", "한별"], 2)
	await sec(0.3); await key("ok"); await snap("quiz_q"); await key("ok"); await snap("quiz_c")
	await key("ok"); await snap("quiz_wrong")
	for i in 6: await key("ok", 0.2)
	main.give_tag("bulgeun")
	await sec(0.4); await snap("tagbox"); await key("ok")
	main.give_gold(120); await sec(0.4); await snap("goldbox"); await key("ok")
	main.chapter("제1장", "숲의 등불"); await sec(1.8); await snap("chapter")

func rich() -> void:
	field("yeoul", "1", ["haesol", "duri", "yeonhwa", "gangmu"], 30)
	for h in G.party:
		h.hp = maxi(1, h.hp / 3)
		h.mp = h.mp / 2
	for k in DB.ITEMS: G.items[k] = 99
	G.gold = 123456
	G.playtime = 3600 * 23
	for k in DB.TAGS: if G.tags.size() < 9: G.tags.append(k)
	for k in DB.QUESTS: G.setf(DB.QUESTS[k][3])
	G.setf("q_herb_done")
	for k in DB.ENEMIES: G.bestiary[k] = 12
	for k in Maps.LAMP_ORDER: G.lamps.append(k)
	for k in Tutorial.GROUPS: G.setf("tut_" + k)
	G.objective = "얼어붙은 호수 북쪽으로 가자. 강무의 오두막(동쪽 천막)도 살펴보자."

func menu_node(): return main.ui_layer.get_children().filter(func(c): return c is MenuScreen)[0]

func menu4() -> void:
	rich()
	await sec(0.3)
	await key("menu", 0.5); await snap("status0"); await key("ok"); await snap("status1"); await key("back")
	await key("down"); await key("ok"); await snap("equip1")
	await key("ok"); await snap("equip2"); await key("down"); await snap("equip2b"); await key("back"); await key("back")
	await key("down"); await key("ok"); await snap("skill1"); await key("right"); await key("right"); await snap("skill_yeonhwa")
	var m = menu_node()
	for i in 14:
		if DB.SKILLS[m.list[m.i]].kind == "heal": break
		await key("down", 0.1)
	await key("ok"); await snap("skill_target")
	var before: int = m.i
	await key("back"); print("skill: depth after X = ", m.depth); await snap("skill_target_back")
	await key("down"); print("skill: down moved cursor = ", m.i != before)
	while m.depth > 0: await key("back")
	await key("down"); await key("ok"); await snap("item1")
	await key("ok"); await snap("item_ok")
	for i in 20:
		if m.depth == 3: break
		await key("right", 0.1); await key("ok", 0.1)
	await sec(1.9); await snap("item_target")
	await key("back"); print("item: depth after X = ", m.depth)
	before = m.i
	await key("down"); print("item: down moved cursor = ", m.i != before)
	while m.depth > 1: await key("back")
	for i in 30: await key("down", 0.03)
	await snap("item_end"); await key("ok"); await snap("item_deny")

func menu5() -> void:
	rich()
	await sec(0.3)
	await key("menu", 0.5)
	for i in 4: await key("down", 0.1)
	await snap("tag0"); await key("ok"); await snap("tag1")
	for i in 11: await key("down", 0.05)
	await snap("tag_unknown"); await key("back")
	await key("down"); await snap("quest0"); await key("ok"); await snap("quest1")
	for i in 7: await key("down", 0.05)
	await snap("quest_last"); await key("back")
	await key("down"); await key("ok"); await snap("best1")
	for i in 30: await key("down", 0.02)
	await snap("best_mid"); await key("back")
	await key("down"); await key("ok"); await snap("set1"); await key("back")
	await key("down"); await key("ok"); await snap("help1"); await key("back")
	await key("down"); await snap("save_tab"); await key("ok"); await snap("save1")
	await key("ok"); await snap("saved"); await key("ok"); await snap("overwrite"); await key("down"); await snap("save_empty"); await key("back")
	await key("down"); await snap("exit_tab"); await key("ok"); await snap("exit_choice")
	await key("back"); print("exit choice still open after X: ", main.dialog.opts.size() > 0)

func empty() -> void:
	field("yeoul", "1")
	G.items = {}
	G.objective = ""
	await sec(0.3)
	await key("menu", 0.5); await snap("status")
	for i in [1, 2, 3, 4, 5, 6]:
		await key("down"); await key("ok"); await snap("tab%d" % i)
		if i == 1:
			await key("ok", 0.3); await snap("eq_none"); await sec(1.6)
		await key("back")

func shp() -> void:
	rich()
	G.gold = 700
	G.items = {"rice": 98}
	main.shop("fog"); await sec(0.6); await snap("buy")
	for i in 7: await key("down", 0.05)
	await snap("weapon"); await key("ok"); await snap("poor")
	for i in 9: await key("down", 0.05)
	await snap("last"); await key("back", 0.5)
	G.gold = 99999
	main.shop("yeoul"); await sec(0.5)
	for i in 4: await key("down", 0.05)
	await snap("weapon2"); await key("ok"); await snap("pick"); await key("up"); await snap("pick2"); await key("ok"); await snap("bought")
	await key("right"); await snap("sell"); await key("ok"); await key("ok"); await snap("sold"); await key("back", 0.5)
	rich()
	main.shop("yeoul"); await sec(0.5); await key("right"); await snap("sell_many")
	for i in 30: await key("down", 0.03)
	await snap("sell_scroll"); await key("back", 0.5)
	G.items = {}
	main.shop("yeoul"); await sec(0.5); await key("right"); await snap("sell_empty"); await key("back", 0.5)
	main.open_screen(TravelScreen.new()); await sec(0.5); await snap("travel")
	for i in 9: await key("down", 0.05)
	await snap("travel2"); await key("back", 0.5)
	G.lamps = ["yeoul"]
	main.open_screen(TravelScreen.new()); await sec(0.5); await snap("travel_one"); await key("back")

func over() -> void:
	rich()
	main.busy = 1
	for d in [1, 0]:
		G.settings.diff = d
		main.open_screen(GameOver.new()); await sec(1.3); await snap("gameover_d%d" % d)
		await key("ok", 0.4)
	G.settings.diff = 1
	G.save_game(0); G.save_game(2)
	var s := SaveScreen.new()
	s.load_mode = true
	main.open_screen(s); await sec(0.5); await snap("load"); await key("back", 0.4)
	var c := Credits.new()
	c.ending = "등불의 결말"
	c.note = "이름패를 10개 이상 모아 꼭대기에 오르면, 다른 새벽을 만날 수 있습니다."
	main.open_screen(c); await sec(5); await snap("cred1")
	for q in [-250, -500, -1100]:
		c.y = q
		await sec(0.3); await snap("cred%d" % -q)
	await key("ok", 0.5)
	main.title(); await sec(1.4); await snap("title_save")

func win() -> void:
	G.settings.tut = false
	await start(["slime"], ["haesol", "duri", "yeonhwa", "gangmu"], 4)
	await turn()
	for h in G.party: h.exp = DB.exp_need(h.lv) - 1
	for u in main.battle_node.units: if u.side == 1: u.hp = 1
	await key("ok"); await key("ok", 1.2)
	for i in 8:
		await sec(0.4); await snap("w%d" % i)
		if i > 2: await key("ok", 0.2)

func chk(tag: String, s: String, w: float, f: FontFile = null) -> void:
	if UI.width(s, f) > w: print("OVER ", tag, " ", UI.width(s, f), ">", w, " ", s)

## 글자 폭 검사
func audit() -> void:
	for k in DB.ITEMS:
		var it: Dictionary = DB.ITEMS[k]
		chk("item", it.name, 108); chk("shoptitle", it.name, 110, UI.bold()); chk("equipname", it.name, 106)
		chk("itemdesc", it.desc, 354); chk("eqdesc", it.desc, 352)
		if UI.wrap(it.desc, 206).size() > 2: print("LINES shop ", k, " ", UI.wrap(it.desc, 206).size())
		if it.get("price", 0) == 0: print("NOPRICE ", k, " ", it.type, " ", it.name)
	for k in DB.SKILLS: chk("skill", DB.SKILLS[k].name, 100)
	for k in DB.QUESTS: if UI.wrap(DB.QUESTS[k][2], 344).size() > 1: print("QLINES ", k)
	for k in main.MAP_TIP: chk("tip", main.MAP_TIP[k], 462)
	for k in Maps.NAMES: chk("mapname_menu", Maps.NAMES[k], 70, UI.small())
	for k in DB.ENEMIES: chk("enemybold", DB.ENEMIES[k].name, 100, UI.bold())
	for k in DB.TAGS:
		var a: int = UI.wrap(DB.TAGS[k][2], 244).size()
		var g: int = UI.wrap(DB.TAGS[k][1] + "\n" + DB.TAGS[k][2], 230).size()
		if a > 9 or g > 5: print("TAG ", k, " ", a, " getbox ", g)
	var src := FileAccess.get_file_as_string("res://scripts/story.gd")
	var re := RegEx.create_from_string("obj\\(\"([^\"]+)\"")
	for x in re.search_all(src):
		var o: String = x.get_string(1)
		chk("obj_menu", "◆ " + o, 360, UI.small()); chk("obj_quest", o, 354); chk("obj_hud", "◆ " + o, 460, UI.small())
	var rs := RegEx.create_from_string("s\\(\"(\\w+)\", \"([^\"]*)\"")
	var tot := 0
	var multi := 0
	for x in rs.search_all(src):
		var tx := x.get_string(2).replace("\\n", "\n")
		var c: int = UI.wrap(tx, 372.0 if DB.face_of(x.get_string(1)) else 428.0).size()
		tot += 1
		if c > 3:
			multi += 1
			print("PAGES ", c, " ", tx.left(40))
	print("dialog total ", tot, " over3 ", multi)

func boxes() -> void:
	field("yeoul", "1", ["haesol", "duri"], 5)
	main.busy = 1
	main.give_tag("bulgeun")
	await sec(0.4); await snap("tagbox"); await key("ok", 0.5)
	main.give_gold(120); await sec(0.4); await snap("goldbox"); await key("ok", 0.5)
	main.give("ac_exp"); await sec(0.4); await snap("itembox"); await key("ok", 0.5)
	main.dialog.lines = []
	main.lamp(null); await sec(0.3); await key("ok"); await key("ok", 0.5); await key("back"); print("lamp closed by X: ", main.dialog.opts.is_empty())
	field("snowpass", "1")
	main.set_objective("북쪽 흰고개를 넘어 눈마루로 가자. 등불의 진실을 알아내야 한다.")
	await sec(8); await snap("snow_obj")
	main.title(); await sec(1.2)
	for i in 3:
		if main.ui_layer.get_children().any(func(c): return c is Title and c.items[c.i][1] == "new"): break
		await key("down")
	await key("ok"); await snap("diff"); await key("back"); await key("down"); await key("ok"); await snap("set")

## 새 목표 강조, 대사 빨리 넘기기, 선택지 취소, 판매 확인, 게임패드 글자, 결말 뒤 제목
func extra() -> void:
	field("snowpass", "1", ["haesol", "duri"], 9)
	G.objective = "예전 목표"
	main.set_objective("얼음 동굴을 지나 설원의 대등불로 가자.")
	await sec(0.12); await snap("obj_slide"); await sec(0.6); await snap("obj_glow"); await sec(1.8); await snap("obj_rest")
	main.busy = 1
	Input.action_press("next")
	var t0 := Time.get_ticks_msec()
	for i in 3: await main.say("haesol", "우리는 모두 '올해의 이름'이었네. 억울하냐고? 글쎄. 그해 겨울 아무도 얼어 죽지 않았다면, 나쁘지만은 않지.")
	Input.action_release("next")
	print("3 lines held ms: ", Time.get_ticks_msec() - t0)
	main.dialog.lines = []
	var got := [-9]
	var ask := func(c: int): got[0] = await main.choice(["하나", "둘"], c)
	ask.call(1); await sec(0.05); await key("back", 0.05)
	print("X at once ignored: ", got[0] == -9)
	await sec(0.2); await key("back"); print("X later cancels: ", got[0] == 1)
	got[0] = -9; ask.call(-1); await sec(0.4); await key("back"); print("no-cancel stays: ", got[0] == -9); await key("ok")
	rich()
	G.items = {"sw6": 1, "rice": 5}
	G.party[0].eq[0] = "sw6"
	var gold := G.gold
	main.shop("yeoul"); await sec(0.5); await key("right"); await key("down"); await snap("rare")
	await key("ok"); await key("ok"); await snap("rare_ask"); print("not sold yet: ", G.gold == gold)
	await key("back"); await key("ok"); await key("ok"); print("asks again: ", G.gold == gold)
	await key("ok"); print("sold: ", G.gold == gold + 500); await key("back", 0.5)
	await pad(JOY_BUTTON_Y); print("pad on: ", G.pad); await sec(0.4); await snap("pad_menu")
	for i in 8: await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A); await pad(JOY_BUTTON_A); await sec(0.5); await snap("pad_help")
	await key("down", 0.1); print("key back: ", not G.pad); await snap("key_help")
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_LEFT_X
	ev.axis_value = 0.3
	Input.parse_input_event(ev); await sec(0.1); print("small drift ignored: ", not G.pad)
	for i in 4: await key("back")
	for e in [1, 3]:
		G.settings.ends = e
		main.title(); await sec(1.3); await snap("title_ends%d" % e)
		for c in main.ui_layer.get_children(): if c is Title: c.queue_free()
		await sec(0.1)
	G.settings.ends = 0

func pad(b: int) -> void:
	for on in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = on
		Input.parse_input_event(ev)
		await sec(0.08)

## 여러 레벨이 한꺼번에 올라 기술을 여럿 배울 때
func lvmax() -> void:
	G.settings.tut = false
	await start(["slime"], ["haesol", "duri", "yeonhwa", "gangmu"], 13)
	await turn()
	for h in G.party:
		h.exp = 0
		for l in range(h.lv, 24): h.exp += DB.exp_need(l)
	for u in main.battle_node.units: if u.side == 1: u.hp = 1
	await key("ok"); await key("ok", 0.3)
	for i in 60:
		if main.battle_node.menu.get("mode", "") == "reward": break
		await sec(0.1)
	await key("ok", 0.5); await snap("lvmax")

## 예전 settings.cfg(결말 기록 없음)를 읽고, 결말을 본 뒤 다시 읽어도 남는지
func ends() -> void:
	var c := ConfigFile.new()
	c.set_value("s", "bgm", 3)
	c.save(G.user_dir + "settings.cfg")
	G.settings.ends = 0
	G.load_settings()
	print("old cfg: ends ", G.settings.ends, " bgm ", G.settings.bgm)
	field("yeoul", "1")
	main.busy = 1
	main.credits("등불의 결말", "")
	await sec(0.6)
	for x in main.ui_layer.get_children(): if x is Credits: x.y = -2000
	await sec(0.3); await snap("credits_end"); await key("ok")
	G.settings.ends = 0
	G.load_settings()
	print("after ending: ends ", G.settings.ends, " titled ", t.titled)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.user_dir + "settings.cfg"))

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
