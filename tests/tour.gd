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

# ---------------------------------------------------------------- i-menu (U1 U3 U6 U7 U10 U11 U12 U15 U16 U18)
func i_menu_mash(times: int, gap := 0.09) -> void:
	for k in times: await key("ok", gap - 0.06)

func i_menu_check(tag: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + tag)
	if not ok: t.fails += 1

func i_menu() -> void:
	rich()
	# U16: 기술 여섯 번째에서 나와 장비 탭으로 (오류는 run.ps1 의 SCRIPT ERRORS 로 센다)
	await sec(0.3); await key("menu", 0.4); await key("down"); await key("down"); await key("ok")
	for k in 5: await key("down", 0.05)
	await key("back"); await key("up", 0.4)
	# U10: 해솔의 무기 후보. 맨 위가 가장 좋은 것
	G.items = {"sw2": 1, "rice": 3, "sw5": 1, "sw1": 1, "sw4": 1, "ac_luck": 1, "ac_veil": 1, "k_tag": 1, "ar3": 2, "ar2": 1}
	var before := G.items.keys()
	var ms = menu_node()
	await key("ok"); await key("ok"); await snap("equip_best_first")
	i_menu_check("U10 best weapon on top " + str(ms.list), ms.list[0] == "sw5" and ms.j == 0)
	await key("back"); G.party[0].eq[2] = "ac_mind"
	await key("down"); await key("down"); await key("ok"); await snap("U12_acc"); await key("down"); await snap("U12_acc2"); await key("down"); await snap("U12_acc_off")
	i_menu_check("U12 take-off is last", ms.list[-1] == "")
	await key("back"); await key("back")
	await key("down"); await key("down"); await key("ok"); await snap("items")
	i_menu_check("saved order untouched", G.items.keys() == before)
	# U1
	for k in 12: await key("right", 0.03)
	G.flags.erase("depart"); await snap("U1_menu_before"); G.setf("depart"); await snap("U1_menu_after")
	await key("back")
	# U18
	G.items["k_ore"] = 2; G.items["k_herb"] = 1; G.flags.erase("q_herb_done")
	await key("down"); await key("down"); await key("ok"); await snap("U18_quests"); await key("back"); await key("back", 0.5)
	main.busy = 1
	for on in [0, 1]:
		G.flags.erase("depart")
		if on: G.setf("depart")
		main.hud.show_get(DB.ITEMS.k_tag.icon, DB.ITEMS.k_tag.name, DB.call("item_desc", "k_tag") if DB.has_method("item_desc") else DB.ITEMS.k_tag.desc); await sec(0.4); await snap("U1_box%d" % on)
	main.hud.get_box = []
	main.busy = 0
	await i_menu_shop()
	await i_menu_choice()
	await i_menu_travel()

func i_menu_shop() -> void:
	rich()
	G.items = {"sw6": 1, "sw2": 1, "ac_luck": 2, "rice": 12, "ar2": 2, "tea": 99, "k_tag": 1}
	main.shop("yeoul"); await sec(0.5); await key("right")
	var sh = main.ui_layer.get_children().filter(func(c): return c is ShopScreen)[0]
	await snap("U11_sell"); print("sell list ", sh.list)
	i_menu_check("U11 same order as bag", sh.list == ["rice", "tea", "sw2", "sw6", "ar2", "ac_luck"])
	for k in 20:
		if sh.list[sh.i] == "ac_luck": break
		await key("down", 0.05)
	var g0 := G.gold
	await i_menu_mash(20)
	i_menu_check("U7 mash does not sell", G.gold == g0 and G.items.get("ac_luck", 0) == 2)
	for k in 3:
		if not sh.picking and main.dialog.opts.is_empty(): break
		await key("back")
	await key("ok"); await key("right"); await key("ok"); await snap("U7_ask")
	await key("back"); i_menu_check("U7 X keeps it", G.gold == g0 and main.dialog.opts.is_empty())
	await key("ok"); await key("right"); await key("ok"); await key("down"); await snap("U7_ask_sell"); await key("ok"); await snap("U7_sold")
	i_menu_check("U7 deliberate sale works", G.gold == g0 + 1000 and not G.items.has("ac_luck"))
	for k in 20:
		if sh.list[sh.i] == "sw6": break
		await key("down", 0.05)
	g0 = G.gold
	await pad(JOY_BUTTON_A); await pad(JOY_BUTTON_A); await sec(0.2); await snap("U7_pad"); await pad(JOY_BUTTON_DPAD_DOWN); await pad(JOY_BUTTON_A); await sec(0.2)
	i_menu_check("U7 pad sale", G.gold == g0 + 500)
	for k in 20:
		if sh.list[sh.i] == "rice": break
		await key("down", 0.05)
	g0 = G.gold; await key("ok"); await key("ok"); i_menu_check("ordinary sale needs no question", G.gold == g0 + 10)
	await key("back", 0.5)
	i_menu_check("shop closed", main.busy == 0)

func i_menu_choice() -> void:
	main.busy = 1
	var got := [-9, 0]
	var ask := func(fast: bool):
		if fast: main.dialog.lines = []
		else: await main.say("yeonhwa", "산꿀을 줄까?")
		got[1] = Time.get_ticks_msec()
		got[0] = await main.choice(["준다", "아깝다"], 1)
		got[1] = Time.get_ticks_msec() - got[1]
	ask.call(false)
	for k in 14:
		if got[0] != -9: break
		await key("ok", 0.0)
	print("choice after talk: ", got); i_menu_check("U6 after talk waits 0.25s", got[0] == 0 and got[1] >= 250)
	got[0] = -9; ask.call(true); await key("ok", 0.05)
	print("menu choice: ", got); i_menu_check("U6 lamp style menu not slowed", got[0] == 0 and got[1] < 200)
	main.busy = 0
	# 화로의 무기: 실제 이벤트를 연타로
	field("foot", "1", ["haesol", "duri", "yeonhwa", "gangmu"], 20)
	G.items = {"k_ore": 3}; G.setf("q_ore")
	main.run_event("vsmith")
	for k in 60:
		await key("ok", 0.0)
		if main.dialog.opts.size(): break
	await i_menu_mash(12)
	await snap("U6_forge")
	i_menu_check("U6 forge survives mash", main.dialog.opts.size() == 3 and not (G.has_item("cl6") or G.has_item("st6") or G.has_item("sp4")))
	if main.dialog.opts.size():
		await pad(JOY_BUTTON_DPAD_UP); await snap("U6_forge_up")
		await pad(JOY_BUTTON_A); await sec(0.3)
		i_menu_check("U6 forge: up picks last (spear)", G.has_item("sp4"))
	for k in 20: await key("ok", 0.05)
	await sec(0.5)

func i_menu_travel() -> void:
	field("yeoul", "1", ["haesol", "duri", "yeonhwa", "gangmu"], 20)
	for x in Guide.steps():
		if x[0] == "redsam_dead": break
		G.setf(x[0])
	G.lamps = ["yeoul", "forest1", "forest2", "dtown", "dunes", "stown", "foot", "lava2"]
	main.busy = 0
	main.open_screen(TravelScreen.new()); await sec(0.4); await snap("U15_travel"); await key("back", 0.4)
	var gs = load("res://scripts/guide.gd")
	i_menu_check("U15 nearest lamp is lava2", gs.get_script_method_list().any(func(x): return x.name == "goal_lamp") and gs.call("goal_lamp") == "lava2")
	G.lamps.erase("lava2"); G.map_id = "foot"
	main.open_screen(TravelScreen.new()); await sec(0.4); await snap("U15_travel_here"); await key("back", 0.4)

## U3: 단계별 저장의 위치마다 목표 글. 화면 폭도 본다
func i_menu_obj() -> void:
	audit()
	for k in DB.ITEMS:
		if DB.ITEMS[k].type == "acc": i_menu_check("U12 lines " + k, UI.wrap(DB.item_desc(k), 170, UI.small()).size() <= 2 and UI.wrap("지금: " + DB.item_desc(k), 170, UI.small()).size() <= 2)
	for q in [["forest1", "숲길 남쪽 푸른숲에서 숲의 대등불을 찾자."], ["dtown", "푸른숲 깊은 곳 동쪽의 마른나루에서 사막의 대등불을 알아보자."], ["ruins2", "남쪽 모래언덕 너머 모래 유적에서 대등불을 찾자."], ["lake", "호수 북쪽 길로 가자. 눈마루 동쪽 강무의 오두막도 살펴보자."], ["lava1", "눈마루 동쪽 불가마 산에서 마지막 대등불을 찾자."]]:
		field(q[0], "1", ["haesol", "duri"], 9)
		main.set_objective(q[1]); await sec(3.0); await snap("obj_" + q[0])


# ================================================================ i-battle: 전투 화면, 표정 확인
func ib(ok: bool, s: String) -> void:
	print("PASS " if ok else "BADCHK ", s)

func i_battle_face() -> void:
	field("yeoul", "1", ["haesol", "duri"], 5)
	main.busy = 1
	var has: bool = main.dialog.has_method("mood")
	ib(has, "dialog.mood exists")
	for v in [["haesol", "", "숲길을 지나 푸른숲으로 가자."], ["haesol", "sad", "...장난치지 마세요. 제 쌍둥이잖아요."], ["haesol", "smile", "일어나 있었어. 네가 문을 열기 전부터."], ["hanbyeol", "", "헤헤. 꼭 갖고 있어야 해."], ["hanbyeol", "calm", "내 이름패, 꼭 갖고 있어. 약속."], ["duri", "sad", "없는 표정은 평소 얼굴."]]:
		if has: main.dialog.call("mood", v[0], v[1])
		main.say(v[0], v[2]); await sec(0.2); await key("ok"); await snap("face_%s_%s" % [v[0], v[1]]); await key("ok", 0.3)
	if has:
		ib(main.dialog.get("moods").size() > 0, "mood kept while busy")
		main.busy = 0; await sec(0.1)
		ib(main.dialog.get("moods").is_empty(), "mood cleared when event ends")

func kn(id: String) -> Array: return G.known_weak.get(id, [])

func i_battle_weak() -> void:
	G.settings.tut = false
	await start(["b_mumyeong"], ["haesol", "duri", "yeonhwa", "gangmu"], 24, {"boss": true, "bg": "tower"})
	await turn()
	var b: Battle = main.battle_node
	var e: Dictionary = b.units[4]
	G.known_weak = {}
	e.hp = 90000; e.mhp = 90000
	await b._apply(b.units[1], e, DB.SKILLS.spark, 0, "spark")       # 번개: 처음 모습의 약점이 아님
	ib("!volt" in kn("b_mumyeong"), "tested element remembered")
	await b._use_item(b.units[0], {"item": "icebomb", "t": [e]})
	ib("!ice" in kn("b_mumyeong"), "tested by item remembered")
	e.hp = int(e.mhp * 0.6)
	b._phases()
	for i in 12: await key("ok", 0.1)
	ib("volt" in e.weak and not "!volt" in kn("b_mumyeong"), "phase change forgets tested elements")
	await b._apply(b.units[2], e, DB.SKILLS.ember, 0, "ember")      # 불: 둘째 모습의 약점이 아님
	ib("!fire" in kn("b_mumyeong"), "second form tested")
	main.battle_node.queue_free(); await sec(0.2)
	main.battle(["b_mumyeong"], {"boss": true, "bg": "tower"})      # 재도전
	await sec(1.0); await turn(); b = main.battle_node; e = b.units[4]
	ib("fire" in e.weak and not "!fire" in kn("b_mumyeong"), "retry: first form's weakness not called non-weak")
	main.battle_node.queue_free(); await sec(0.2)
	G.known_weak = {"slime": ["!fire", "slash"]}
	G.bestiary = {"slime": 3}
	await start_keep(["slime", "slime"])
	b = main.battle_node
	ib(b.units[-1].name.ends_with(" 나") and b.units[-2].name.ends_with(" 가"), "names 가/나: %s, %s" % [b.units[-2].name, b.units[-1].name])
	for u in b.units: if u.side == 1: u.hp = 9000; u.mhp = 9000
	await hero("yeonhwa")
	await key("down"); await key("ok"); await key("ok"); await snap("not_weak")
	await key("back"); await key("back")
	b.units[-1].broken = 2; b.units[-2].broken = 2
	await key("up"); await key("ok"); await snap("broken")
	await key("back")
	G.known_weak = {"slime": ["slash", "!volt"], "mushroom": ["!volt"]}
	main.battle_node.queue_free(); await sec(0.2)
	main.busy = 0; main.fader.color.a = 0
	await key("menu", 0.5)
	for i in 6: await key("down", 0.05)
	await key("ok"); await snap("bestiary")

func start_keep(troop: Array) -> void:
	main.fader.color.a = 0
	main.battle(troop, {})
	await sec(1.0); await turn()

func i_battle_layout() -> void:
	G.settings.tut = false
	await start(["slime3", "axolot", "bluebat", "slime3"], ["haesol", "duri", "yeonhwa", "gangmu"], 16, {"bg": "snow"})
	await turn()
	var b: Battle = main.battle_node
	for u in b.units: u.st = {"defup": 3, "regen": 5, "atkup": 4, "burn": 2, "spddn": 2, "seal": 2} if u.side == 0 else {"burn": 3, "defdn": 4, "spddn": 2, "atkdn": 3, "poison": 2}
	await snap("cmd")
	await key("ok"); await snap("target")
	for q in 3:
		await key("left")
		await snap("target")
	await key("back")
	b.units[4].st = {"blind": 2}; b.units[5].st = {"atkdn": 2, "spddn": 1}; b.units[1].st = {"atkup": 2}
	await snap("cmd_few"); await key("ok"); await snap("target_few"); await key("back")
	await key("down"); await key("ok")
	for q in 12: if not b.menu.list[b.menu.i] in ["volt_ring", "light_wave", "sweep", "fire_field"]: await key("right", 0.05)
	await key("ok"); await snap("all")
	main.battle_node.queue_free(); await sec(0.2)
	for x in [["b_tengu", "tower"], ["b_ice", "snow"]]:
		await start([x[0]], ["haesol", "duri", "yeonhwa", "gangmu"], 24, {"boss": true, "bg": x[1]})
		await turn()
		b = main.battle_node
		load_status(b)
		for u in b.units: if u.side == 1: u.st = {"defdn": 3, "burn": 2, "spddn": 2, "atkup": 3, "defup": 2}
		if b.units[4].plan.is_empty(): b._telegraph(b.units[4], DB.SIG[x[0]])
		await sec(1.2)
		await snap(x[0]); await key("ok"); await snap(x[0] + "_target"); await key("left"); await snap(x[0] + "_target2")
		main.battle_node.queue_free(); await sec(0.2)

func i_battle_mash() -> void:
	G.settings.tut = false
	await start(["slime"], ["haesol", "duri", "yeonhwa", "gangmu"], 7)
	await turn()
	var b: Battle = main.battle_node
	# 방어 뒤에는 커서가 방어에 남지 않는다
	var id: String = b.cur.id
	for q in 3: await key("down", 0.05)
	await key("ok", 0.1)
	ib(b.last_menu.get(id, 0) != 3, "guard not remembered")
	await turn()
	for h in G.party: h.exp = DB.exp_need(h.lv) - 1
	for u in b.units: if u.side == 1: u.hp = 1
	await key("ok", 0.05); await key("ok", 0.05)
	var t0 := {}
	var t1 := {}
	for i in 400:
		var m: String = b.menu.get("mode", "") if is_instance_valid(b) else "gone"
		if not t0.has(m): t0[m] = Time.get_ticks_msec()
		t1[m] = Time.get_ticks_msec()
		if m == "gone" or (t0.has("level") and m == ""): break
		await key("ok", 0.0)
	for m in ["reward", "level"]: ib(t0.has(m) and t1[m] - t0[m] >= (240 if m == "reward" else 490), "%s window survives mashing: %d ms" % [m, t1.get(m, 0) - t0.get(m, 0)])
	await sec(1.0)
	await start(["slime"], ["haesol", "duri", "yeonhwa", "gangmu"], 7)
	await turn(); b = main.battle_node
	for h in G.party: h.exp = DB.exp_need(h.lv) - 1
	for u in b.units: if u.side == 1: u.hp = 1
	await key("ok"); await key("ok", 0.1)
	for i in 100:
		if b.menu.get("mode", "") == "reward": break
		await sec(0.05)
	await sec(0.5); await snap("reward"); await key("ok", 0.2); await snap("level_wait"); await sec(1.0); await snap("level_ready")

func i_battle_help() -> void:
	G.settings.tut = true
	G.new_game()
	main.load_map("yeoul"); main.world.spawn_at("1"); main.fader.color.a = 0
	main.busy = 1
	for id in ["weak", "boost", "status"]:
		var x := Tutorial.new()
		x.id = id; x.topic = true; x.again = true; x.z_index = 60
		main.open_screen(x)
		await sec(0.5)
		for q in x.pages.size():
			await snap("%s_%d" % [id, q])
			await key("ok", 0.4)
	field("yeoul", "1", ["haesol", "gangmu"], 14)
	await key("menu", 0.5); await key("down"); await key("down"); await key("ok")
	for q in 4: await key("down", 0.05)
	await snap("skill_courage"); await key("right"); await key("down"); await snap("skill_guard")

func i_battle_flame() -> void:
	G.settings.tut = false
	for id in DB.ENEMIES:
		for p in DB.ENEMIES[id].get("phase", []): if p.has("weak"): print("PASS changes weakness: ", id, DB.ENEMIES[id].weak, p.weak)
	# 약점이 아닌 것으로 남은 옛 기록이 재도전 첫 화면에서 지워지고, 알아낸 약점은 남는다
	await start(["b_flame"], ["haesol", "duri", "yeonhwa", "gangmu"], 24, {"boss": true, "bg": "tower"})
	await turn()
	main.battle_node.queue_free(); await sec(0.2)
	G.known_weak = {"b_flame": ["!" + DB.ENEMIES.b_flame.weak[0], "!dark", DB.ENEMIES.b_flame.weak[1]]}
	await start_keep(["b_flame"])
	ib(kn("b_flame") == [DB.ENEMIES.b_flame.weak[1]], "flame retry: %s" % [kn("b_flame")])
	await hero("gangmu")
	await key("down"); await key("ok")
	var b: Battle = main.battle_node
	for q in 12: if b.menu.list[b.menu.i] != "guard_stance": await key("right", 0.05)
	await snap("guard_desc")

func i_battle_desc() -> void:
	for x in ["대신 맞고 방어가 오른다. 전체 공격도 줄인다.", "동료 대신 맞는다. 방어↑, 동료의 전체 피해↓", "대신 맞고 방어↑. 동료의 전체 피해 25%↓."]: print("PASS width ", UI.width(x, UI.small()), " ", x)
	for id in DB.SKILLS:
		var n := UI.wrap(DB.SKILLS[id].get("desc", ""), 208, UI.small()).size()
		if n > 1: print("PASS two lines: ", id, " ", DB.SKILLS[id].desc)
	ib(UI.wrap(DB.SKILLS.guard_stance.desc, 208, UI.small()).size() == 1, "guard_stance fits one line")

## 이야기 장면을 실제로 진행하며 해솔·한별의 대사를 찍는다 (표정 확인)
func lead_mood() -> void:
	for x in [["yeoul", "mujin", "M", ["met_mujin", "got_oil"]], ["foghome", "eunseo", "", ["nightfall", "mask_dead"]]]:
		await field(x[0], "", ["haesol"], 8)
		for f in x[3]: G.setf(f)
		G.items["oil"] = 1
		G.settings.tut = false
		G.settings.text = 2
		var e = main.world.find_ent(x[2]) if x[2] != "" else null
		main.run_event(x[1], e)
		var last := ""
		for i in 900:
			await t.get_tree().process_frame
			var d = main.dialog
			if d.open and d.shown >= d.total:
				var cur: String = str(d.who, "".join(d.lines))
				if cur != last:
					last = cur
					if d.who in ["haesol", "hanbyeol"]: await snap(x[1])
				await key("ok", 0.05)
			elif i % 12 == 11: await key("ok", 0.05)
			if i > 60 and main.busy == 0: break
		print("MOOD ", x[1], " busy ", main.busy, " moods ", main.dialog.moods)

## 진실 장면과 두 엔딩의 표정. 전투는 적의 체력을 줄여 빨리 넘긴다
func lead_ends(which: String) -> void:
	await field({"truth": "yeoul", "normal": "summit", "true": "summit"}[which], "", ["haesol", "duri", "yeonhwa", "gangmu"], 40)
	for f in ["depart", "ch1_done", "ch2_done", "ch3_done", "gangmu_met", "duel_done"]: G.setf(f)
	if which != "truth":
		for f in ["truth", "nightfall", "tengu_dead", "final_talk"]: G.setf(f)
		G.tags = DB.TAGS.keys()
	G.settings.tut = false
	G.settings.text = 2
	G.settings.shake = false
	var st := {"done": false}
	var go := func():
		main.busy += 1
		if which == "truth": await main.story.truth()
		elif which == "normal": await main.story.normal_end()
		else: await main.story.true_end(main.story.a("mumyeong"))
		main.busy -= 1
		st.done = true
	go.call()
	var last := ""
	var t0 := Time.get_ticks_msec()
	while not st.done and Time.get_ticks_msec() - t0 < 70000:
		await t.get_tree().process_frame
		if main.ui_layer.get_children().any(func(c): return c is Credits):
			await sec(3.0)
			await snap(which + "_credits")
			break
		var b = main.battle_node
		if b != null and is_instance_valid(b):
			for u in b.units: if u.side == 1: u.hp = mini(u.hp, 1)
		var d = main.dialog
		if d.open and d.shown >= d.total:
			var cur: String = str(d.who, "".join(d.lines))
			if cur != last:
				last = cur
				if d.who in ["haesol", "hanbyeol"]: await snap(which)
			await key("ok", 0.03)
		elif Engine.get_process_frames() % 8 == 0: await key("ok", 0.02)
	print("ENDS ", which, " done ", st.done)
func lead_truth() -> void: await lead_ends("truth")
func lead_normal() -> void: await lead_ends("normal")
func lead_true() -> void: await lead_ends("true")

## 팔기 연타: 고른 종류만 팔리고, 되살 수 없는 장비는 남아야 한다
func lead_shop() -> void:
	await field("yeoul", "", ["haesol", "gangmu"], 20)
	G.settings.tut = false
	for own in [true, false]:
		G.items = {"rice": 2, "tea": 3} if own else {"sp1": 1}
		var sh := ShopScreen.new()
		sh.shop_id = DB.SHOPS.keys()[0]
		sh.sell = true
		main.open_screen(sh)
		await sec(0.6)
		for k in 24: await key("ok", 0.08)
		print("SHOP ", G.items, " rare ", DB.ITEMS.keys().filter(func(k): return DB.ITEMS[k].type != "key" and ShopScreen.rare(k)) if own else "")
		await snap("shop")
		if own:
			await sec(0.7)
			await key("ok", 0.1)
			print("SHOP after a pause, choosing again works: ", sh.picking)
		await key("back", 0.4)
		await key("back", 0.4)
		await key("back", 0.4)
