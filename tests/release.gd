extends RefCounted
## 배포용 엔진에서 도는 짧은 시험: --test-release credits|lose|menu|new|continue <저장 파일>
## tests\release.ps1 이 시험 진입을 연 복사본을 배포용으로 묶어 부른다. 개발용 엔진에서는 run.ps1 로도 돌릴 수 있다.
## 장면을 실제로 다시 불러 제목까지 가고, 결과는 다시 불린 뒤에 확인한다. 중간에 튕기면 DONE 줄이 없고 종료 코드가 0이 아니다.
const LIMIT := 20000      # 이만큼 지나도 끝나지 않으면 멈춘 것으로 본다 (프레임)
var t
var main
var frames := 0
var held := {}
var drive := Callable()      # 매 프레임 무엇을 누를지 정하는 함수
var goal := ""

func run(tests, a: Array) -> void:
	t = tests
	main = t.main
	G.bot = false
	G.settings.tut = false
	G.settings.full = false
	G.settings.diff = 1
	G.user_dir = "user://rel_%s_" % a[1]
	main.tester = null      # 제목으로 돌아가기를 진짜로 한다
	t.get_tree().process_frame.connect(step)
	if Engine.has_meta("rel"): await after(a[1])
	else:
		preload("res://tests/fuzz.gd").clear_saves(G.user_dir)
		print("REL ", a[1], " debug=", OS.is_debug_build())
		await call("t_" + a[1], a[2] if a.size() > 2 else "")
	print("REL ", a[1], " 끝까지 확인")      # 배포용 엔진은 스크립트 오류가 나도 조용히 넘어가므로, 이 줄이 있어야 통과다
	drive = Callable()
	for k in held: Input.action_release(k)
	preload("res://tests/fuzz.gd").clear_saves(G.user_dir)

# ---------------------------------------------------------------- 도우미
func step() -> void:
	if not is_instance_valid(main) or not main.is_inside_tree(): return
	frames += 1
	if frames > LIMIT:
		frames = -999999
		t.bad("멈춤: %s | busy %d, 화면 %s, 선택지 %s" % [goal, main.busy, top().get_script().get_global_name() if top() else "", main.dialog.opts])
		print("DONE fails=1")
		t.get_tree().quit(1)
		return
	for k in held.keys():
		if frames >= held[k]:
			Input.action_release(k)
			held.erase(k)
	if drive.is_valid() and frames % 8 == 0: drive.call()

func press(k: String, n := 3) -> void:
	Input.action_press(k)
	held[k] = frames + n

func top():
	var r = null
	for c in main.ui_layer.get_children(): if c != main.dialog and not c.is_queued_for_deletion(): r = c
	return r

## 조건이 될 때까지 기다린다. 끝없이 기다리면 step 이 끊는다
func until(what: String, f: Callable) -> void:
	goal = what
	frames = 0
	while not f.call(): await t.get_tree().process_frame

func expect(ok: bool, s: String) -> void: if not ok: t.bad(s)

## 선택지에서 그 글자가 든 줄까지 가서 고른다
func choose(word: String) -> void:
	var o: Array = main.dialog.opts
	if o[main.dialog.oi].contains(word): press("ok")
	else: press("down")

func in_field() -> bool: return G.playing and main.world != null and main.busy == 0 and main.fader.color.a < 0.05

## 저장 파일을 자동 저장 칸에 놓고 그 자리에서 시작한다
func start_from(path: String) -> void:
	var f := FileAccess.open(G.slot_path(0), FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(path))
	f.close()
	if not G.load_game(0):
		t.bad("시작 저장을 읽지 못함 " + path)
		return
	G.playing = true
	main.load_map(G.map_id)
	main.world.place(G.pos, G.dir)
	main.fader.color.a = 0
	main.autosave()

## 여기서부터는 장면이 다시 불릴 때까지 돌아오지 않는다. d 는 다시 불린 뒤 확인할 값
func leave(d: Dictionary, what: String) -> void:
	Engine.set_meta("rel", d)
	goal = what
	frames = 0
	await Engine.get_main_loop().create_timer(1.0e9).timeout

# ---------------------------------------------------------------- 제목으로 돌아가는 세 길
func t_credits(path: String) -> void:
	start_from(path)
	G.settings.ends = 0
	drive = func(): press("ok", 7)      # 누르고 있으면 빨리 지나가고, 끝나면 다시 눌러 제목으로
	main.credits("시험", "")
	await leave({"auto": G.peek(0), "ends": 1}, "크레딧 뒤 제목")

func t_lose(_path: String) -> void:
	G.new_game()
	for f in ["met_mujin", "got_oil", "festival", "depart", "thief"]: G.setf(f)
	G.playing = true
	main.load_map("den")
	main.fader.color.a = 0
	main.world.spawn_at("1")
	main.autosave()
	drive = _losing
	main.run_event("den_boss", main.world.find_ent("R"))
	await leave({"auto": G.peek(0), "flag": "racoon_dead"}, "우두머리에게 지고 제목으로")

func _losing() -> void:
	var b = main.battle_node
	if b != null and is_instance_valid(b):
		for u in b.units:
			if u.side == 0: u.hp = mini(u.hp, 1)
			else: u.hp = u.mhp
	var s = top()
	if s is GameOver and s.opts[s.i][0] != "title": press("down")
	else: press("ok")

func t_menu(path: String) -> void:
	start_from(path)
	await until("필드", in_field)
	drive = _quitting
	await leave({"auto": G.peek(0)}, "메뉴에서 제목으로")

func _quitting() -> void:
	var s = top()
	if main.dialog.opts.size(): choose("제목으로")
	elif s is MenuScreen: press("ok" if MenuScreen.TABS[s.tab] == "나가기" else "up")
	elif s == null: press("back")

## 다시 불린 뒤: 제목이 뜨고 저장이 그대로여야 한다
func after(id: String) -> void:
	var d: Dictionary = Engine.get_meta("rel")
	G.load_settings()
	main.title()
	await until("제목 화면", func(): return top() is Title and main.fader.color.a < 0.05)
	var now := G.peek(0)
	expect(not now.is_empty(), "자동 저장이 사라짐")
	expect(now == d.auto, "자동 저장이 바뀜")
	if d.has("flag"): expect(not now.get("flags", {}).has(d.flag), "졌는데 이긴 것으로 저장됨: " + d.flag)
	if d.has("ends"): expect(G.settings.ends & d.ends, "본 결말이 설정에 남지 않음")
	await until("제목 메뉴의 이어하기", func(): return top().items.size() > 0)
	expect(top().items[0][1] == "load", "이어하기가 없음")
	print("REL ", id, " 제목 확인")

# ---------------------------------------------------------------- 제목에서 시작하는 두 길
func pick_title(act: String) -> void:
	var s = top()
	if s is Title and s.mode == "menu" and s.items.size() and s.items[s.i][1] != act: press("down")
	else: press("ok")

func t_new(_path: String) -> void:
	main.title()
	drive = pick_title.bind("new")
	await until("새 이야기의 첫 조작", in_field)
	drive = Callable()
	await until("키 놓기", func(): return held.is_empty())
	expect(G.party.size() == 1 and G.party[0].lv == 1 and G.playtime < 600, "새 이야기 상태가 아님")
	expect(G.objective != "", "목표가 없음")
	expect(G.peek(0).get("map", "") == G.map_id, "자동 저장이 없음")
	await walk()

func t_continue(path: String) -> void:
	start_from(path)
	var d := G.peek(0)
	main.world.free()
	main.world = null
	G.new_game()
	main.title()
	drive = pick_title.bind("load")
	await until("이어하기 뒤 첫 조작", in_field)
	drive = Callable()
	await until("키 놓기", func(): return held.is_empty())
	expect(G.map_id == d.map and G.party.size() == d.party.size() and G.gold == int(d.gold), "불러온 내용이 다름")
	expect(main.world.player.position.distance_to(Vector2(d.x, d.y)) < 20, "불러온 자리가 다름")
	await walk()

## 조작이 되는가: 네 방향 중 하나로는 움직이고, 메뉴가 열리고 닫힌다
func walk() -> void:
	var p: Vector2 = main.world.player.position
	for k in ["down", "left", "up", "right"]:
		if main.world.player.position != p or main.busy > 0: break
		press(k, 12)
		await until("걷기", func(): return held.is_empty())
	expect(main.world.player.position != p or main.busy > 0, "움직이지 않음")
	drive = func(): press("ok" if main.busy > 0 else "menu")
	await until("메뉴 열기", func(): return top() is MenuScreen)
	drive = func(): press("back")
	await until("메뉴 닫기", in_field)
