extends Node
## 게임 전체 흐름: 제목 → 필드 ↔ 전투 ↔ 메뉴, 이벤트 실행.

var world: World
var battle_node: Battle
var story: Story
var dialog: Dialog
var hud: Hud
var busy := 0
var cam_target = null
var cutscene_walk := false
var bot_dir := Vector2.ZERO
var bot_act := false
var extras := {}         # 컷신용으로 소환한 인물
var ui_layer: CanvasLayer
var bt_layer: CanvasLayer
var fx_layer: CanvasLayer
var fader: ColorRect
var bot_battles: Array = []
var tester = null          # 개발용 검증 노드
var slow_bot := false     # 봇이어도 연출을 재생

func _ready() -> void:
	randomize()
	story = Story.new(self)
	bt_layer = CanvasLayer.new()
	bt_layer.layer = 5
	add_child(bt_layer)
	var hl := CanvasLayer.new()
	hl.layer = 3
	add_child(hl)
	hud = Hud.new()
	hud.main = self
	var gd := Guide.new()
	gd.main = self
	hud.guide = gd
	hl.add_child(gd)
	hl.add_child(hud)
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 8
	add_child(fx_layer)
	fader = ColorRect.new()
	fader.size = Vector2(480, 270)
	fader.color = Color(0, 0, 0, 1)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(fader)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	dialog = Dialog.new()
	dialog.z_index = 50      # 메뉴·상점 위에서도 선택창이 보이도록 항상 맨 앞
	ui_layer.add_child(dialog)
	G.toast.connect(hud.add_toast)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	G.apply_settings()
	if G.touch: MenuScreen.SET = MenuScreen.SET.filter(func(r): return r[0] != "full")
	var args := OS.get_cmdline_user_args()
	if OS.is_debug_build() and args.size() > 0 and args[0].begins_with("--test"):
		var t = load("res://tests/tests.gd").new()
		t.main = self
		tester = t
		add_child(t)
		return
	G.tidy()
	title()

# ================================================================ 제목
func title() -> void:
	G.playing = false
	busy += 1
	if world:
		world.queue_free()
		world = null
	var t := Title.new()
	ui_layer.add_child(t)
	fader.color.a = 1
	create_tween().tween_property(fader, "color:a", 0.0, 0.8)
	Snd.music("title")
	var r: Dictionary = await t.run(self)
	await fade_out(0.6)
	t.queue_free()
	busy -= 1
	if r.act == "new":
		G.new_game()
		G.settings.diff = r.diff
		G.save_settings()
		G.playing = true
		busy += 1
		await story.intro()
		await tut("start")
		busy -= 1
		autosave()
	else:
		G.playing = true
		load_map(G.map_id)
		world.place(G.pos, G.dir)
		busy += 1
		resume_music()
		await fade_in(0.5)
		busy -= 1

## 제목으로 돌아간다. 이 노드는 곧바로 나무에서 떨어지므로 뒤에서 get_tree() 를 부르면 배포판이 튕긴다.
## 하던 일을 이어 가면 안 되는 곳은 뒤에 `await never` 를 둔다.
signal never
func to_title() -> void:
	if tester:
		tester.back_to_title()
		return
	get_tree().reload_current_scene()

# ================================================================ 맵
func load_map(id: String) -> void:
	if world: world.free()
	extras.clear()
	G.map_id = id
	world = World.new()
	add_child(world)
	move_child(world, 0)
	world.setup(self, id)
	hud.enter_map(id)

func resume_music() -> void:
	var mu: String = Maps.DATA[G.map_id].music
	if G.f("nightfall") and not G.f("dawn") and G.map_id in ["yeoul", "forest1", "forest2", "road", "dtown", "dunes", "stown", "snowpass", "lake"]: mu = "melan"
	Snd.music(mu)

func go(id: String, at: String, door := false) -> void:
	busy += 1
	Snd.sfx("door" if door else "step")
	await fade_out(0.22)
	load_map(id)
	world.spawn_at(at)
	resume_music()
	G.pos = world.player.position
	G.dir = world.player.dir
	autosave()
	await fade_in(0.25)
	busy -= 1

func teleport(p: Vector2) -> void:
	busy += 1
	Snd.sfx("tele")
	await flash(Color(0.7, 0.6, 1), 0.25)
	world.place(p, world.player.dir)
	busy -= 1

## 브라우저는 예고 없이 꺼질 수 있어 자잘한 진행도 바로 남긴다
func field_save() -> void:
	if OS.has_feature("web") and world and busy == 0 and world.slide == Vector2.ZERO and not G.map_id in ["flame", "dream"]: autosave()

func autosave() -> void:
	if world == null: return
	G.pos = world.player.position
	G.dir = world.player.dir
	var ok := G.save_game(0)
	if ok: saved = progress()
	elif not save_bad: hud.add_toast("자동 저장을 하지 못했다. 디스크 공간을 확인하자.", "", 7.0)      # 실패가 시작될 때 한 번만
	save_bad = not ok

var save_bad := false
var saved: Array = []      # 마지막 자동 저장 때의 진행
func progress() -> Array: return [G.flags.duplicate(), G.tags.duplicate()]

# ================================================================ 이벤트
func run_event(ev: String, e = null, push_back := Vector2.ZERO) -> void:
	if ev == "": return
	busy += 1
	if world: world.player.moving = false
	saved = progress()
	await story.call("ev_" + ev, e)
	if push_back != Vector2.ZERO and world:
		var q: Vector2 = world.player.position + push_back
		if world.free_at(q): world.player.position = q
		world.last_cell = world.cell_of(world.player.position)
	if world:
		world.refresh()
		world.grace = 0.8
		# 이벤트가 다 끝난 뒤에만 저장한다. 불의 심장과 꿈은 돌아 나올 수 없어 제외
		if progress() != saved and not G.map_id in ["flame", "dream"]: autosave()
	G.eat()
	busy -= 1

func interact(e: World.Ent) -> void:
	match e.d.t:
		"npc":
			var ac := e.node as Actor
			var od := ac.dir
			ac.face(world.player.position)
			await run_event(e.d.ev, e)
			if is_instance_valid(ac): ac.dir = od
		"chest":
			busy += 1
			G.setf("chest_" + e.uid)
			Snd.sfx("chest")
			world.refresh()
			if e.d.loot[0] == "gold": await give_gold(e.d.loot[1])
			else: await give(e.d.loot[0], e.d.loot[1])
			busy -= 1
			field_save()
		"lamp": await lamp(e)
		"tag":
			busy += 1
			await give_tag(e.d.id)
			world.refresh()
			busy -= 1
			field_save()
		"ore":
			busy += 1
			G.setf("got_" + e.uid)
			world.refresh()
			await give("k_ore")
			busy -= 1
			field_save()
		"lever":
			G.setf(e.d.flag, 1 - G.f(e.d.flag))
			Snd.sfx("switch")
			world.shake(1, 0.2)
			world.refresh()
			_eject()
		_: await run_event(e.d.get("ev", ""), e)

## 닫힌 문에 끼지 않도록 밀어낸다.
func _eject() -> void:
	if not world.free_at(world.player.position): world.place(world.player.position, world.player.dir)

func lamp(_e) -> void:
	busy += 1
	if not G.map_id in G.lamps:
		G.lamps.append(G.map_id)
		Snd.jingle("lamp")
		await dialog.say("sys", "등불에 불씨를 옮겼다. 이제 이곳으로 이동할 수 있다.")
	var o := ["쉬기 (회복 · 저장)", "저장하기", "등불 이동", "떠난다"]
	dialog.lines = []
	var c := await dialog.choice(o, 3)
	if c == 0:
		await fade_out(0.4)
		G.heal_all()
		G.dead_enemies.clear()
		Snd.sfx("heal")
		await wait(0.4)
		world.refresh()
		autosave()
		await fade_in(0.5)
		G.toast.emit("모두 회복했다. 쓰러뜨린 적들이 돌아왔다.", "")
		await story.camp()
	elif c == 1:
		G.pos = world.player.position
		G.dir = world.player.dir
		await open_screen(SaveScreen.new())
	elif c == 2:
		var s := TravelScreen.new()
		var to = await open_screen(s)
		if to is String and to != "":
			await fade_out(0.3)
			Snd.sfx("tele")
			load_map(to)
			var z := world.find_ent("Z")
			world.place(world.feet(z.cell + Vector2i(0, 1)), 0)
			resume_music()
			autosave()
			await fade_in(0.4)
	G.eat()
	busy -= 1

func open_screen(s: Node) -> Variant:
	if G.bot:
		s.free()
		return null
	busy += 1
	ui_layer.add_child(s)
	var r = await s.run(self)
	s.queue_free()
	busy -= 1
	G.eat()
	return r

## 묶음 설명(Tutorial.GROUPS)을 처음 한 번만 보여 준다
func tut(id: String) -> void:
	if G.bot or not G.settings.tut or G.f("tut_" + id): return
	G.setf("tut_" + id)
	var x := Tutorial.new()
	x.id = id
	x.z_index = 60
	await open_screen(x)

## 퍼즐이 있는 곳은 흐름을 끊지 않고 한 줄로만 알려 준다
const MAP_TIP := {"shrine": "횃불을 순서대로 켜세요. 단서는 입구의 비석에 있습니다.", "ruins1": "돌을 밀어 붉은 단추 위에 올리세요.", "icecave": "얼음 위에서는 부딪힐 때까지 미끄러집니다.",
	"lava1": "구슬을 조사하면 문이 열리고 닫힙니다.", "tower1": "빛의 고리를 밟으면 다른 고리로 이동합니다.", "tower2": "세 석상의 물음에 모두 답하면 문이 열립니다."}
func _process(_dt: float) -> void:
	if G.bot or not G.playing or busy > 0 or world == null or fader.color.a > 0.05 or not G.settings.tut: return
	if MAP_TIP.has(G.map_id) and not G.f("tip_" + G.map_id):
		G.setf("tip_" + G.map_id)
		tip(MAP_TIP[G.map_id])

func open_menu() -> void:
	if busy > 0: return
	Snd.sfx("open")
	G.pos = world.player.position
	G.dir = world.player.dir
	var r = await open_screen(MenuScreen.new())
	if r is String and r == "title": to_title()
	elif r is String and r == "escape": await escape()
	elif world:
		world.sync_followers()
		field_save()

## 길이 막혔을 때: 맵을 다시 불러 등불 또는 입구로 (퍼즐도 초기화된다)
func escape() -> void:
	busy += 1
	await fade_out(0.3)
	load_map(G.map_id)
	var z := world.find_ent("Z")
	if z != null and z.on and G.map_id in G.lamps: world.place(world.feet(z.cell + Vector2i(0, 1)), 0)
	else:
		var at := ""
		for e in world.ents: if e.d.t == "exit" and (at == "" or e.k < at): at = e.k
		if at != "": world.spawn_at(at)
	resume_music()
	await fade_in(0.3)
	G.eat()
	busy -= 1

func shop(id: String) -> void:
	var s := ShopScreen.new()
	s.shop_id = id
	await open_screen(s)

# ================================================================ 전투
func field_battle(e: World.Ent, adv: bool) -> void:
	busy += 1
	var r := await _battle_loop(e.troop, {"adv": adv, "bg": world.b.theme.bg, "music": "battle"})
	if r == "win":
		G.dead_enemies[e.uid] = 1
		world.refresh()
	else:
		e.stun = 3.0
		world.grace = 1.5
	resume_music()
	busy -= 1
	if r == "win": field_save()

func battle(troop: Array, opt := {}) -> void:
	if not opt.has("bg"): opt.bg = world.b.theme.bg
	if not opt.has("music"): opt.music = "battle"
	await _battle_loop(troop, opt)

func _battle_loop(troop: Array, opt: Dictionary) -> String:
	var losses := 0
	var snap := {"party": G.party.duplicate(true), "items": G.items.duplicate(), "gold": G.gold}
	while true:
		Snd.sfx("encounter")
		await _swirl()
		Snd.music(opt.music, 0.2)
		battle_node = Battle.new()
		battle_node.setup(self, troop, opt)
		bt_layer.add_child(battle_node)
		hud.visible = false
		fader.color.a = 0
		var r := await battle_node.run()
		if G.bot: bot_battles.append([troop, r, battle_node.rnd, G.party[0].lv])
		await fade_out(0.3)
		battle_node.queue_free()
		battle_node = null
		hud.visible = true
		if r != "lose":
			await fade_in(0.3)
			G.eat()
			return r
		losses += 1
		if G.bot and losses >= 5:
			print("FAIL bot stuck at ", troop, " lv ", G.party[0].lv)
			G.heal_all()
			return "win"
		var g := GameOver.new()
		fader.color.a = 0
		var c = await open_screen(g)
		if c == "title":
			to_title()
			await never
		# 다시 도전: 전투 직전 상태로 되돌리고 체력은 채워 준다
		G.party = snap.party.duplicate(true)
		G.items = snap.items.duplicate()
		G.gold = snap.gold
		G.heal_all()
	return ""

func _swirl() -> void:
	if G.bot: return
	for i in 2:
		fader.color = Color(1, 1, 1, 0.75)
		await wait(0.05)
		fader.color.a = 0
		await wait(0.05)
	fader.color = Color(0, 0, 0, 0)
	await fade_out(0.22)

# ================================================================ 연출 API
func say(who: String, text: String) -> void: await dialog.say(who, text)
func choice(o: Array, cancel := -1) -> int: return await dialog.choice(o, cancel)

func wait(t: float) -> void:
	if G.bot: return
	await get_tree().create_timer(t).timeout

func fade_out(t := 0.4) -> void:
	fader.color = Color(0, 0, 0, fader.color.a)
	if G.bot:
		fader.color.a = 1
		return
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 1.0, t)
	await tw.finished

func fade_in(t := 0.4) -> void:
	if G.bot:
		fader.color.a = 0
		return
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 0.0, t)
	await tw.finished

func flash(c: Color, t: float) -> void:
	if G.bot: return
	fader.color = Color(c.r, c.g, c.b, 0)
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 1.0, t * 0.35)
	tw.tween_property(fader, "color:a", 0.0, t * 0.65)
	await tw.finished
	fader.color = Color(0, 0, 0, 0)

func narrate(ls: Array) -> void:
	await fade_out(0.4)
	await dialog.narrate(ls)

func title_card(x: String, y: String) -> void: await dialog.show_card(x, y)

func chapter(n: String, t: String, _end := "") -> void:
	await fade_out(0.6)
	await dialog.show_card(n, t, "막을 내리다")
	await fade_in(0.6)

func flashback(who: String, ls: Array) -> void:
	await fade_out(0.4)
	Snd.music("dream")
	for l in ls: await dialog.say(who, l)
	Snd.music("sad")
	await fade_in(0.5)

func actor(who: String) -> Actor:
	if extras.has(who) and is_instance_valid(extras[who]): return extras[who]
	var n = world.npc_nodes.get(who)
	if n != null and is_instance_valid(n): return n
	if who != "haesol" and G.party.any(func(h): return h.id == who):
		for i in range(1, G.party.size()): if G.party[i].id == who and i - 1 < world.followers.size(): return world.followers[i - 1]
	return world.player

func spawn(who: String, p: Vector2, dir := 0) -> Actor:
	var x := Actor.new().setup(load(DB.CH % DB.PEOPLE[who][1]))
	x.position = p
	x.dir = dir
	world.layer.add_child(x)
	extras[who] = x
	return x

func unspawn(x: Actor) -> void:
	if is_instance_valid(x): x.queue_free()

func walk(x: Actor, to: Vector2, sp := 80.0) -> void:
	if G.bot:
		x.position = to
		return
	x.moving = true
	if x == world.player: cutscene_walk = true
	while is_instance_valid(x) and x.position.distance_to(to) > 0.6:
		x.face(to)
		x.position = x.position.move_toward(to, sp * get_process_delta_time())
		await get_tree().process_frame
	x.moving = false
	cutscene_walk = false

func give(id: String, n := 1) -> void:
	G.add_item(id, n)
	Snd.sfx("item")
	hud.show_get(DB.ITEMS[id].icon, DB.ITEMS[id].name + (" x%d" % n if n > 1 else ""), DB.item_desc(id))
	await _ack()

func give_gold(n: int) -> void:
	G.gold += n
	Snd.sfx("coin")
	hud.show_get("Items/Object/MoneyBag", "금화 %d냥" % n, "")
	await _ack()

func give_tag(id: String) -> void:
	G.add_tag(id)
	Snd.jingle("tag")
	var t: Array = DB.TAGS[id]
	hud.show_get("Items/Object/Paper", "이름패 '%s' (%d/12)" % [t[0], G.tags.size()], t[1] + "\n" + t[2], true)
	await _ack()

func _ack() -> void:
	if not G.bot:
		G.eat()
		await get_tree().process_frame
		var t := 0.0
		while true:
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 0.25 and (G.hit("ok") or G.hit("back")): break
	hud.get_box = []
	G.eat()

func quest(id: String) -> void:
	G.setf(DB.QUESTS[id][3])
	Snd.jingle("quest")
	hud.jingle_at = Time.get_ticks_msec()
	G.toast.emit("새 의뢰: " + DB.QUESTS[id][0], "")
func quest_done(id: String) -> void:
	G.setf(DB.QUESTS[id][5])
	Snd.jingle("quest")
	hud.jingle_at = Time.get_ticks_msec()
	G.toast.emit("의뢰 완료: " + DB.QUESTS[id][0], "")

func set_objective(t: String) -> void:
	if t != G.objective: hud.obj_new = Hud.OBJ_NEW
	G.objective = t
	hud.obj_t = 6.0
func tip(t: String) -> void: hud.add_toast(t, "", 7.0)

func credits(ending: String, note: String) -> void:
	if not G.bot:
		G.settings.ends |= 2 if G.f("saw_true") else 1      # 본 결말은 저장 칸이 아니라 설정에 남긴다
		G.save_settings()
		Snd.music("credits", 1.5)
		var c := Credits.new()
		c.ending = ending
		c.note = note
		await open_screen(c)
	G.setf("cleared")
	if G.bot: return
	to_title()
	await never
