extends RefCounted
## 저장 검사. --test-save            파일 상태 조합, 이상한 저장, 설정, 새 이야기 창, 자동 저장
##            --test-save spam      쉬지 않고 저장한다 (밖에서 강제 종료하는 시험용. 다시 켜면 지난 결과를 log 에 적는다)
##            --test-save old <폴더>  폴더의 저장이 모두 열리는지
##            --test-save hold      한 번 저장해 본다 (밖에서 파일을 붙잡아 두는 시험용)
var t
var main
var good := ""       # 온전한 저장 글

func bad(s: String) -> void: t.bad("save: " + s)
func eq(a, b, s: String) -> void: if a != b: bad("%s: %s, expected %s" % [s, a, b])
func sec(x: float) -> void: await t.get_tree().create_timer(x).timeout
func path(i := 1, x := "") -> String: return G.slot_path(i) + x
func put(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()
func rm(p: String) -> void: if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
func clean() -> void:
	for i in 10: for x in ["", ".tmp", ".bak"]: rm(path(i) + x)
	for x in ["", ".tmp", ".bak"]: rm(G.user_dir + "settings.cfg" + x)
func text(gold: int) -> String:
	var d: Dictionary = JSON.parse_string(good)
	d.gold = gold
	return JSON.stringify(d)
func gold(i := 1) -> int: return int(G.peek(i).get("gold", -1))

func key(code: int, alt := false, wait := 0.12) -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.alt_pressed = alt
		e.pressed = on
		Input.parse_input_event(e)
		await sec(0.05)
	await sec(wait)

func run(tests, a: Array) -> void:
	t = tests
	main = t.main
	G.bot = false
	if a.size() > 1:
		match a[1]:
			"spam": await spam()
			"hold": hold()
			"old": old(a[2])
		return
	clean()
	G.new_game()
	G.map_id = "yeoul"
	G.pos = Vector2(300, 200)
	if not G.save_game(1): bad("first save")
	good = FileAccess.get_file_as_string(path())
	files()
	strange()
	settings()
	await window()
	await auto()
	await start_kept()
	clean()

## 본/.tmp/.bak 의 모든 조합 (없음 0, 깨짐 -1, 온전 금화 수)
func files() -> void:
	var n := 0
	for m in [0, -1, 5]: for tm in [0, -1, 6]: for b in [0, -1, 4]:
		var set_up := func():
			for q in [[path(), m], [path(1, ".tmp"), tm], [path(1, ".bak"), b]]:
				rm(q[0])
				if q[1] != 0: put(q[0], text(q[1]) if q[1] > 0 else good.left(200))
		var tag := "files %d/%d/%d" % [m, tm, b]
		set_up.call()
		var want := 5 if m > 0 else (6 if tm > 0 else (4 if b > 0 and (m != 0 or tm != 0) else -1))
		eq(gold(), want, tag)
		if G.has_method("slot_state"): eq(G.slot_state(1), "ok" if want > 4 else ("old" if want == 4 else ("bad" if m < 0 else "")), tag + " state")
		G.gold = 7
		if not G.save_game(1): bad(tag + " cannot save")
		eq(gold(), 7, tag + " after save")
		if FileAccess.file_exists(path(1, ".tmp")): bad(tag + " tmp left")
		# 저장한 뒤 본 파일이 깨지면 바로 앞 기록이 나와야 한다
		if want > 0:
			put(path(), "x")
			eq(gold(), want, tag + " previous")
		n += 1
	# 시작할 때의 정리: 본 파일이 온전하면 .tmp 를 치우고, 아니면 남긴다
	put(path(), text(5))
	put(path(1, ".tmp"), text(6))
	put(path(2, ".tmp"), text(6))
	put(path(3), "x")
	put(path(3, ".tmp"), text(6))
	G.tidy()
	eq([gold(1), gold(2), gold(3), FileAccess.file_exists(path(1, ".tmp"))], [5, 6, 6, false], "tidy")
	print("file states ", n)
	clean()

func strange() -> void:
	var c := {"nolv": [false, func(d): d.party[0].erase("lv")], "noitems": [false, func(d): d.erase("items")], "badhero": [false, func(d): d.party[0].id = "zzz"], "badmap": [false, func(d): d.map = "zzz"], "noparty": [false, func(d): d.party = []],
		"noxy": [false, func(d): d.erase("x")], "notime": [true, func(d): d.erase("time")], "noextra": [true, func(d): for k in ["gold", "tags", "lamps", "dead", "weak", "best", "dir", "obj", "place", "v"]: d.erase(k)]}
	for k in c:
		var d: Dictionary = JSON.parse_string(good)
		c[k][1].call(d)
		clean()
		put(path(), JSON.stringify(d))
		G.new_game()
		G.gold = 777
		eq(G.load_game(1), c[k][0], "strange " + k)
		if not c[k][0]: eq([G.gold, G.party.size(), G.map_id], [777, 1, "yeoul_home"], "strange %s untouched" % k)
	# 옛 저장에 빠진 기술
	var d: Dictionary = JSON.parse_string(good)
	d.party[0].lv = 30
	d.party[0].skills = []
	put(path(), JSON.stringify(d))
	G.load_game(1)
	eq(G.party[0].skills.size(), G.make_hero("haesol", 30).skills.size(), "missing skills")
	clean()

func settings() -> void:
	var p: String = G.user_dir + "settings.cfg"
	var keep := G.settings.duplicate()
	put(p, "[s]\n\nbgm=\"abc\"\nsfx=99\ndiff=7\ntext=-3\nends=1\nshake=5\ndash=false")
	G.load_settings()
	eq([G.settings.bgm, G.settings.sfx, G.settings.diff, G.settings.text, G.settings.ends, G.settings.shake, G.settings.dash], [keep.bgm, 10, 2, 0, 1, keep.shake, false], "settings range")
	G.settings = keep.duplicate()
	G.settings.ends = 2
	G.save_settings()
	G.settings.bgm = 3
	G.save_settings()
	for broken in ["", "[s\nbgm=@@", "[s]\n\nbgm="]:
		put(p, broken)
		G.settings = keep.duplicate()
		Engine.print_error_messages = false      # 일부러 깨뜨린 파일의 해석 오류는 세지 않는다
		G.load_settings()
		Engine.print_error_messages = true
		eq(G.settings.ends, 2, "settings backup '%s'" % broken.left(6))
	G.settings = keep
	clean()

# ---------------------------------------------------------------- 새 이야기 창
func open_title() -> Title:
	main.title()
	await sec(0.5)
	for c in main.ui_layer.get_children(): if c is Title and not c.is_queued_for_deletion(): return c
	return null
func close(x: Title) -> void:
	if is_instance_valid(x): x.queue_free()      # 기다리던 run() 도 함께 끝난다
	main.busy = 0
	await sec(0.1)
func snapshot() -> Array:
	var r := []
	for i in 4: for x in ["", ".tmp", ".bak"]: r.append(FileAccess.get_file_as_string(path(i, x)) if FileAccess.file_exists(path(i, x)) else "-")
	return r
func to_new(x: Title) -> void:
	while x.items[x.i][1] != "new": await key(KEY_DOWN)
	await key(KEY_Z)

func window() -> void:
	# 자동 저장이 없으면 묻지 않는다. 난이도 커서는 설정값에서 시작한다
	G.settings.diff = 2
	var x := await open_title()
	await to_new(x)
	eq(x.mode, "diff", "no autosave: mode")
	eq(x.di, 2, "difficulty cursor")
	await close(x)
	G.settings.diff = 1
	# Alt+Enter 는 확인이 아니다
	x = await open_title()
	while x.items[x.i][1] != "set": await key(KEY_DOWN)
	var full: bool = G.settings.full
	await key(KEY_ENTER, true)
	eq(x.mode, "menu", "alt+enter")
	if G.settings.full == full: bad("alt+enter did not toggle full screen")
	await key(KEY_ENTER, true)
	await key(KEY_ENTER)
	eq(x.mode, "set", "plain enter")
	await close(x)
	clean()
	# 하던 이야기가 있다
	put(path(0), text(5))
	put(path(1), good.left(200))      # 깨진 칸은 빈 칸이 아니다
	var before := snapshot()
	x = await open_title()
	await to_new(x)
	eq(x.mode, "keep", "ask")
	if x.mode != "keep":
		await close(x)
		return
	eq(x.keep[x.ki][1], 2, "default keeps in slot 2")
	await t.shot("keep")
	await key(KEY_Z)
	eq(x.mode, "diff", "after choosing")
	await key(KEY_X)
	eq([x.mode, snapshot() == before], ["menu", true], "cancel changes nothing")
	await to_new(x)
	await key(KEY_UP)      # 돌아가기
	await key(KEY_Z)
	eq([x.mode, snapshot() == before], ["menu", true], "go back changes nothing")
	await close(x)

## 실제로 옮기고 시작한다. 뒤에서 도입부가 돌기 시작하므로 맨 마지막에 한다
func start_kept() -> void:
	clean()
	put(path(0), text(5))
	put(path(1), good.left(200))
	var x := await open_title()
	await to_new(x)
	if x.mode != "keep": return
	await key(KEY_Z)
	await key(KEY_Z, false, 1.0)
	eq([gold(2), gold(0)], [5, 5], "kept in slot 2")
	eq(G.fresh, true, "fresh story")
	G.map_id = "yeoul"
	G.gold = 60
	G.save_game(0)
	put(path(0), "x")      # 새 이야기의 첫 저장이 깨져도 옛 이야기가 되살아나면 안 된다
	eq([gold(0), G.slot_state(0)], [-1, "bad"], "old story does not come back")

## 칸이 다 찼을 때, 깨졌을 때, 같은 진행이 다른 칸에 있을 때
func window2() -> void:
	clean()
	put(path(0), text(5))
	for i in [1, 2, 3]: put(path(i), text(i))
	var x := await open_title()
	await to_new(x)
	eq([x.mode, x.keep.size(), x.keep[x.ki][1]], ["keep", 2, -1], "all slots used")
	await t.shot("keep_full")
	await close(x)
	put(path(0), "x")
	rm(path(3))
	x = await open_title()
	eq(x.items[0][1], "load", "broken autosave still listed")
	await to_new(x)
	eq([x.mode, x.keep.size(), x.keep[x.ki][1]], ["keep", 2, -1], "broken autosave")
	await t.shot("keep_broken")
	await close(x)
	put(path(0), text(2).replace("300", "310"))      # 자리만 다르다
	x = await open_title()
	await to_new(x)
	eq(x.mode, "diff", "same progress elsewhere")
	await close(x)
	put(path(0), "x")
	put(path(0, ".bak"), text(4))
	put(path(3), "x")
	var s := SaveScreen.new()
	s.load_mode = true
	main.open_screen(s)
	await sec(0.3)
	await t.shot("load")
	eq(s.st, ["old", "ok", "ok", "bad"], "load screen states")
	s.i = 3
	await key(KEY_Z)
	eq(s.msg, "이 기록은 읽을 수 없습니다.", "broken slot message")
	await key(KEY_X)
	s = SaveScreen.new()
	s.i = 3
	main.open_screen(s)
	await sec(0.3)
	await key(KEY_Z)
	eq(FileAccess.get_file_as_string(path(3)), "x", "broken slot asks before overwriting")
	await key(KEY_X)
	clean()

# ---------------------------------------------------------------- 자동 저장
func field(map: String) -> void:
	G.new_game()
	G.playing = true
	main.load_map(map)
	main.world.spawn_at("1")
	main.fader.color.a = 0
	main.busy = 0
	main.saved = main.progress()
func pump() -> void:      # 이벤트가 끝날 때까지 확인을 누른다
	for i in 400:
		if main.busy <= 0: return
		await key(KEY_Z, false, 0.02)
	bad("event did not end")

func auto() -> void:
	field("yeoul_home")
	clean()
	main.run_event("home_drawer")
	await sec(0.1)
	eq(FileAccess.file_exists(path(0)), false, "not saved in the middle")
	await pump()
	eq(int(G.peek(0).get("flags", {}).get("home_gold", 0)), 1, "saved after event")
	clean()
	main.run_event("home_shelf")
	await pump()
	eq(FileAccess.file_exists(path(0)), false, "talk only does not save")
	for m in ["flame", "dream"]:
		G.new_game()
		main.load_map(m)
		main.run_event("home_drawer")
		await pump()
		eq(FileAccess.file_exists(path(0)), false, "no save in " + m)
	# 저장이 안 될 때: 알림은 한 번만
	field("yeoul_home")
	main.hud.toasts = []
	var u: String = G.user_dir
	G.user_dir = "user://no_such_folder/"
	for i in 3: main.autosave()
	eq(main.hud.toasts.size(), 1, "failure notice once")
	G.user_dir = u
	main.autosave()
	G.user_dir = "user://no_such_folder/"
	main.autosave()
	eq(main.hud.toasts.size(), 2, "failure notice again after recovery")
	G.user_dir = u
	# 우두머리에게 지고 제목으로: 저장되면 안 된다
	field("dunes")
	G.settings.diff = 0
	clean()
	G.save_game(0)
	var before := FileAccess.get_file_as_string(path(0))
	Engine.time_scale = 5.0
	main.run_event("elite1")
	for i in 3000:
		await t.get_tree().process_frame
		if main.battle_node:
			for q in main.battle_node.units: if q.side == 0: q.hp = mini(q.hp, 1)
		var over = null
		for c in main.ui_layer.get_children(): if c is GameOver: over = c
		if over and over.t > 0.9:
			over.i = over.opts.size() - 1
			await key(KEY_Z, false, 1.0)
			break
		if main.dialog.opts.size(): main.dialog.oi = 0
		if i % 6 == 0: await key(KEY_Z, false, 0.0)
	Engine.time_scale = 1.0
	G.settings.diff = 1
	eq(t.titled, true, "lost and went to title")
	eq(FileAccess.get_file_as_string(path(0)) == before, true, "no save after losing")
	await window2()

# ---------------------------------------------------------------- 밖에서 끊거나 붙잡는 시험
func spam() -> void:
	G.new_game()
	G.map_id = "yeoul"
	for k in 400: G.setf("pad_%d" % k)
	var ap := G.user_dir + "ack.txt"
	var lp := G.user_dir + "log.txt"
	var ack := int(FileAccess.get_file_as_string(ap)) if FileAccess.file_exists(ap) else 0
	var now := gold()
	var log := FileAccess.open(lp, FileAccess.READ_WRITE if FileAccess.file_exists(lp) else FileAccess.WRITE)
	log.seek_end()
	log.store_line("%s ack=%d read=%d main=%s tmp=%s bak=%s" % [("START" if ack == 0 else "OK") if now >= ack or ack == 0 else "LOST", ack, now, FileAccess.file_exists(path()), FileAccess.file_exists(path(1, ".tmp")), FileAccess.file_exists(path(1, ".bak"))])
	log.close()
	var a := FileAccess.open(ap, FileAccess.WRITE)
	G.gold = maxi(ack, now)
	while true:
		G.gold += 1
		if G.save_game(1):
			a.seek(0)
			a.store_string("%012d" % G.gold)
			a.flush()

func hold() -> void:
	if gold() < 0:
		G.new_game()
		G.save_game(1)
	var b := gold()
	G.load_game(1)
	G.gold = b + 1
	var r := G.save_game(1)
	print("HOLD before %d saved %s now %d" % [b, r, gold()])

func old(dir: String) -> void:
	var n := 0
	var more := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"): continue
		clean()
		put(path(), FileAccess.get_file_as_string(dir + "/" + f))
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))
		if not G.load_game(1):
			bad("old save refused " + f)
			continue
		n += 1
		for i in G.party.size():
			if G.party[i].skills.size() > d.party[i].skills.size(): more += 1
			if G.party[i].skills.size() != G.make_hero(G.party[i].id, G.party[i].lv).skills.size(): bad("skills %s %s" % [f, G.party[i].id])
		main.load_map(G.map_id)
		main.world.place(G.pos, G.dir)
		if main.world.blocked(main.world.cell_of(main.world.player.position)): bad("old save in wall " + f)
	print("old saves opened ", n, "  heroes given missing skills ", more)
	clean()