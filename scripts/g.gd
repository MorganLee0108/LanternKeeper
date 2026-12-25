extends Node
## 전역 상태: 파티, 가방, 플래그, 입력, 설정, 저장/불러오기.

const VERSION := 1
const PARTY_ORDER := ["haesol", "duri", "yeonhwa", "gangmu"]
const MAX_LV := 30

var party: Array = []            # Array[Dictionary]
var items := {}                  # id -> 개수
var gold := 0
var flags := {}                  # 이름 -> int
var tags: Array = []             # 획득한 이름패 id
var lamps: Array = []            # 밝힌 등불 [map id]
var dead_enemies := {}           # 등불에서 쉬기 전까지 유지
var steps := 0
var playtime := 0.0
var map_id := "yeoul_home"
var pos := Vector2(120, 120)
var dir := 0
var objective := ""
var known_weak := {}             # 적 id -> [속성]
var bestiary := {}               # 적 id -> 처치 수

var settings := {"bgm": 7, "sfx": 8, "full": false, "text": 1, "diff": 1, "shake": true, "dash": true, "guide": true, "tut": true, "ends": 0}   # ends: 본 결말 (1 등불, 2 새벽)
var bot := false                 # 자동 테스트 모드
var playing := false

signal toast(text: String, icon: String)

# ---------------------------------------------------------------- 입력
const KEYS := {
	"up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S], "left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
	"ok": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], "back": [KEY_X, KEY_ESCAPE, KEY_BACKSPACE], "menu": [KEY_C, KEY_TAB],
	"dash": [KEY_SHIFT], "prev": [KEY_Q, KEY_PAGEUP], "next": [KEY_E, KEY_PAGEDOWN]}
const PADS := {
	"up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN], "left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT],
	"ok": [JOY_BUTTON_A], "back": [JOY_BUTTON_B], "menu": [JOY_BUTTON_Y, JOY_BUTTON_START], "dash": [JOY_BUTTON_X], "prev": [JOY_BUTTON_LEFT_SHOULDER], "next": [JOY_BUTTON_RIGHT_SHOULDER]}
const AXES := {"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}

var pad := false                 # 마지막 입력이 게임패드인가 (키 안내 글자를 바꾼다)
func _input(e: InputEvent) -> void:
	if e is InputEventKey: pad = false
	elif e is InputEventJoypadButton and e.pressed: pad = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) >= 0.5: pad = true

var _eaten := -1
var _rep := {}

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in KEYS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.45)
		for k in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in PADS[a]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(a, e)
		if AXES.has(a):
			var e := InputEventJoypadMotion.new()
			e.axis = AXES[a][0]
			e.axis_value = AXES[a][1]
			InputMap.action_add_event(a, e)
	load_settings()

func _process(dt: float) -> void:
	if playing: playtime += dt
	for a in ["up", "down", "left", "right"]:
		if Input.is_action_pressed(a): _rep[a] = _rep.get(a, 0.0) + dt
		else: _rep[a] = 0.0

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			settings.full = not settings.full
			apply_settings()
			save_settings()

## 한 프레임에 한 화면만 버튼을 소비하도록 보장한다.
func hit(a: String) -> bool:
	if _eaten == Engine.get_process_frames(): return false
	if Input.is_action_just_pressed(a):
		_eaten = Engine.get_process_frames()
		return true
	return false

func eat() -> void: _eaten = Engine.get_process_frames()

## 방향키 자동 반복
func nav(a: String) -> bool:
	if hit(a): return true
	var t: float = _rep.get(a, 0.0)
	if t > 0.38:
		_rep[a] = t - 0.09
		return true
	return false

# ---------------------------------------------------------------- 플래그
func f(n: String) -> int: return flags.get(n, 0)
func setf(n: String, v := 1) -> void: flags[n] = v
## "a,!b" : a 이고 b 가 아님
func cond(c: String) -> bool:
	if c == "": return true
	for p in c.split(","):
		if p.begins_with("!"):
			if f(p.substr(1)) != 0: return false
		elif f(p) == 0: return false
	return true

# ---------------------------------------------------------------- 파티
func make_hero(id: String, lv: int) -> Dictionary:
	var eq := {"haesol": ["sw1", "ar1", ""], "duri": ["cl1", "ar1", ""], "yeonhwa": ["st1", "ar1", ""], "gangmu": ["sp1", "ar3", ""]}[id] as Array
	var h := {"id": id, "lv": lv, "exp": 0, "hp": 1, "mp": 1, "eq": eq.duplicate(), "skills": []}
	learn(h)
	h.hp = stat(h, "hp")
	h.mp = stat(h, "mp")
	return h

func learn(h: Dictionary) -> Array:
	var out := []
	var L: Dictionary = DB.HEROES[h.id].learn
	for l in L:
		if l <= h.lv:
			for s in L[l]:
				if not h.skills.has(s):
					h.skills.append(s)
					out.append(s)
	return out

func hero(id: String) -> Dictionary:
	for h in party: if h.id == id: return h
	return {}

func join(id: String) -> void:
	if not hero(id).is_empty(): return
	party.append(make_hero(id, party[0].lv if party.size() else 1))

const SI := {"hp": 0, "mp": 1, "atk": 2, "mag": 3, "def": 4, "res": 5, "spd": 6}
func stat(h: Dictionary, s: String, eq = null) -> int:
	var d: Dictionary = DB.HEROES[h.id]
	var v: float = d.base[SI[s]] + d.grow[SI[s]] * (h.lv - 1)
	for i in (h.eq if eq == null else eq):
		if i != "": v += DB.ITEMS[i].get(s, 0)
	return roundi(v)

func acc_val(h: Dictionary, k: String) -> float:
	var v := 0.0
	for i in h.eq:
		if i != "" and DB.ITEMS[i].has(k): v += DB.ITEMS[i][k]
	return v

func immune(h: Dictionary, st: String) -> bool:
	for i in h.eq:
		if i != "" and st in DB.ITEMS[i].get("immune", []): return true
	return false

func heal_all() -> void:
	for h in party:
		h.hp = stat(h, "hp")
		h.mp = stat(h, "mp")

## 경험치 지급. [{h, from, to, skills}] 반환
func gain_exp(n: int) -> Array:
	var out := []
	for h in party:
		var from: int = h.lv
		h.exp += roundi(n * (1.0 + acc_val(h, "exp")))
		var learned := []
		while h.lv < MAX_LV and h.exp >= DB.exp_need(h.lv):
			h.exp -= DB.exp_need(h.lv)
			var ohp := stat(h, "hp")
			var omp := stat(h, "mp")
			h.lv += 1
			if h.hp > 0: h.hp += stat(h, "hp") - ohp
			h.mp += stat(h, "mp") - omp
			learned += learn(h)
		if h.lv > from: out.append({"h": h, "from": from, "to": h.lv, "skills": learned})
	return out

func add_item(id: String, n := 1) -> void:
	items[id] = mini(99, items.get(id, 0) + n)
	if items[id] <= 0: items.erase(id)
func has_item(id: String, n := 1) -> bool: return items.get(id, 0) >= n
func can_equip(h: Dictionary, id: String) -> bool:
	var it: Dictionary = DB.ITEMS[id]
	if it.type == "weapon": return it.w == DB.HEROES[h.id].wtype
	return it.type in ["armor", "acc"]
func slot_of(id: String) -> int: return {"weapon": 0, "armor": 1, "acc": 2}[DB.ITEMS[id].type]
func equip(h: Dictionary, slot: int, id: String) -> void:
	if h.eq[slot] != "": add_item(h.eq[slot])
	h.eq[slot] = id
	if id != "": add_item(id, -1)
	h.hp = mini(h.hp, stat(h, "hp"))
	h.mp = mini(h.mp, stat(h, "mp"))

func add_tag(id: String) -> void:
	if not tags.has(id): tags.append(id)

# ---------------------------------------------------------------- 새 게임 / 저장
func new_game() -> void:
	party = [make_hero("haesol", 1)]
	items = {"rice": 3}
	gold = 60
	flags = {}
	tags = []
	lamps = []
	dead_enemies = {}
	known_weak = {}
	bestiary = {}
	playtime = 0.0
	map_id = "yeoul_home"
	pos = Vector2(8 * 16 + 8, 7 * 16)
	dir = 0
	objective = ""

var user_dir := "user://"      # 테스트는 다른 접두어를 써서 실제 저장을 건드리지 않는다
func slot_path(i: int) -> String: return user_dir + "save%d.json" % i   # 0 = 자동 저장

func save_game(i: int) -> bool:
	if bot and i != 9: return true
	var d := {"v": VERSION, "party": party, "items": items, "gold": gold, "flags": flags, "tags": tags, "lamps": lamps, "dead": dead_enemies, "weak": known_weak, "best": bestiary,
		"time": playtime, "map": map_id, "x": pos.x, "y": pos.y, "dir": dir, "obj": objective, "place": Maps.NAMES.get(map_id, "")}
	var tmp := slot_path(i) + ".tmp"
	var fl := FileAccess.open(tmp, FileAccess.WRITE)
	if fl == null: return false
	fl.store_string(JSON.stringify(d))
	fl.close()
	# 임시 파일에 쓴 뒤 교체: 저장 도중 종료되어도 기존 저장은 보존된다.
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(slot_path(i))) == OK

func peek(i: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(i)): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(slot_path(i))) != OK: return {}
	var d = j.data
	return d if d is Dictionary and d.has("party") and d.has("map") and d.party is Array and d.party.size() > 0 else {}

func load_game(i: int) -> bool:
	var d := peek(i)
	if d.is_empty() or not Maps.NAMES.has(d.map): return false
	party = []
	for h in d.party:
		party.append({"id": h.id, "lv": int(h.lv), "exp": int(h.exp), "hp": int(h.hp), "mp": int(h.mp), "eq": h.eq, "skills": h.skills})
	items = _ints(d.items)
	gold = int(d.gold)
	flags = _ints(d.flags)
	tags = d.tags
	lamps = d.lamps
	dead_enemies = d.dead
	known_weak = d.weak
	bestiary = _ints(d.best)
	playtime = d.time
	map_id = d.map
	pos = Vector2(d.x, d.y)
	dir = int(d.dir)
	objective = d.obj
	return true

func _ints(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d: o[k] = int(d[k])
	return o

func latest_slot() -> int:
	var best := -1
	var bt := 0
	for i in 4:
		if not peek(i).is_empty():
			var t := FileAccess.get_modified_time(slot_path(i))
			if t > bt:
				bt = t
				best = i
	return best

# ---------------------------------------------------------------- 설정
func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(user_dir + "settings.cfg") == OK:
		for k in settings: settings[k] = c.get_value("s", k, settings[k])

func save_settings() -> void:
	if bot: return
	var c := ConfigFile.new()
	for k in settings: c.set_value("s", k, settings[k])
	c.save(user_dir + "settings.cfg")

func apply_settings() -> void:
	if DisplayServer.get_name() != "headless" and not bot:
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
	Snd.apply()

## 난이도별 적 배수 [체력, 공격]
func diff_mul() -> Array: return [[0.75, 0.6], [1.0, 1.0], [1.22, 1.32]][settings.diff]

func time_str(t: float) -> String: return "%d:%02d" % [int(t) / 3600, (int(t) / 60) % 60]
