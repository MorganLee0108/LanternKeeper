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

var touch: bool = "touch" in OS.get_cmdline_user_args()      # 휴대폰 웹판(web/shell.html 이 넘긴다). 여기서 JavaScriptBridge.eval 을 부르면 user:// 가 빈 곳을 가리켜 저장이 남지 않는다
var pad := false                 # 마지막 입력이 게임패드인가 (키 안내 글자를 바꾼다)
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		pad = false
		if e.pressed and e.alt_pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER]: eat()      # Alt+Enter 는 화면 전환일 뿐, 확인이 아니다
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
		if e.keycode == KEY_F11 or (e.keycode in [KEY_ENTER, KEY_KP_ENTER] and e.alt_pressed):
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
	fresh = true

var user_dir := "user://"      # 테스트는 다른 접두어를 써서 실제 저장을 건드리지 않는다
func slot_path(i: int) -> String: return user_dir + "save%d.json" % i   # 0 = 자동 저장

var fresh := false              # 새 이야기의 첫 자동 저장 전. 그 저장이 끝나면 옛 이야기의 예비본을 지운다

func save_game(i: int) -> bool:
	if bot and i != 9: return true
	var d := {"v": VERSION, "party": party, "items": items, "gold": gold, "flags": flags, "tags": tags, "lamps": lamps, "dead": dead_enemies, "weak": known_weak, "best": bestiary,
		"time": playtime, "map": map_id, "x": pos.x, "y": pos.y, "dir": dir, "obj": objective, "place": Maps.NAMES.get(map_id, "")}
	if not write_safe(slot_path(i), JSON.stringify(d), _save_ok): return false
	if i == 0 and fresh:
		_rm(slot_path(0) + ".bak")
		fresh = false
	return true

# 파일은 본 파일, .tmp(쓰는 중), .bak(바로 앞 기록) 셋이다. 어느 순간에 꺼져도 온전한 것이 하나는 남는다.
# 저장이 끝나면 .tmp 는 사라지므로, 남아 있는 .tmp 는 언제나 마지막 시도다.
func _ex(p: String) -> bool: return FileAccess.file_exists(p)
func _rm(p: String) -> bool: return not _ex(p) or DirAccess.remove_absolute(ProjectSettings.globalize_path(p)) == OK
func _mv(a: String, b: String) -> bool: return DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b)) == OK
func _good(p: String, ok: Callable) -> bool: return _ex(p) and ok.call(FileAccess.get_file_as_string(p))

## 읽을 파일을 고른다. "" = 없음, "!" = 있지만 읽을 수 없음
func pick_safe(p: String, ok: Callable) -> String:
	for q in [p, p + ".tmp"]: if _good(q, ok): return q
	if not _ex(p) and not _ex(p + ".tmp"): return ""      # 직접 지운 기록은 .bak 에서 되살리지 않는다
	if _good(p + ".bak", ok): return p + ".bak"
	return "!" if _ex(p) else ""

func write_safe(p: String, text: String, ok: Callable) -> bool:
	var tmp := p + ".tmp"
	# 지난번에 끊긴 교체를 먼저 마무리한다 (온전한 기록이 .tmp 뿐일 수 있다)
	if not _good(p, ok) and _good(tmp, ok) and not (_rm(p) and _mv(tmp, p)): return false
	var fl := FileAccess.open(tmp, FileAccess.WRITE)
	if fl == null: return false
	var wrote := fl.store_string(text)
	fl.close()
	if not wrote or FileAccess.get_file_as_string(tmp) != text or not ok.call(text):
		_rm(tmp)
		return false
	if _good(p, ok):
		if not _mv(p, p + ".bak"):
			if _good(p, ok): _rm(tmp)
			return false
	elif not _rm(p): return false      # 깨진 본 파일로 .bak 을 덮지 않는다
	if _mv(tmp, p): return true
	if _good(p + ".bak", ok) and _mv(p + ".bak", p): _rm(tmp)
	return false

## 시작할 때: 본 파일이 온전하면 끊긴 저장이 남긴 .tmp 를 치운다
func tidy() -> void:
	for i in 4: if _good(slot_path(i), _save_ok): _rm(slot_path(i) + ".tmp")
	if _good(user_dir + "settings.cfg", _cfg_ok): _rm(user_dir + "settings.cfg.tmp")

## 저장 칸을 예비본까지 지운다 (시험용)
func wipe(i: int) -> void: for x in ["", ".tmp", ".bak"]: _rm(slot_path(i) + x)

func _save_ok(s: String) -> bool: return not _parse(s).is_empty()

## 없으면 이어 갈 수 없는 항목만 검사한다. 나머지는 불러올 때 기본값을 쓴다
func _parse(s: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(s) != OK or not j.data is Dictionary: return {}
	var d: Dictionary = j.data
	if not (d.get("party") is Array and d.get("items") is Dictionary and d.get("flags") is Dictionary and d.get("map") is String and Maps.NAMES.has(d.map)): return {}
	for k in ["x", "y"]: if not (d.get(k) is float or d.get(k) is int): return {}
	if d.party.is_empty(): return {}
	for h in d.party:
		if not (h is Dictionary and h.get("id") is String and DB.HEROES.has(h.id) and h.get("eq") is Array and h.eq.size() == 3 and h.get("skills") is Array): return {}
		for k in ["lv", "exp", "hp", "mp"]: if not (h.get(k) is float or h.get(k) is int): return {}
	return d

func peek(i: int) -> Dictionary:
	var p := pick_safe(slot_path(i), _save_ok)
	return _parse(FileAccess.get_file_as_string(p)) if p.length() > 1 else {}

## "" 비어 있음, "ok", "old" 바로 앞 기록으로 되살림, "bad" 읽을 수 없음
func slot_state(i: int) -> String:
	var p := pick_safe(slot_path(i), _save_ok)
	return "bad" if p == "!" else ("old" if p.ends_with(".bak") else ("ok" if p != "" else ""))

func load_game(i: int) -> bool:
	var d := peek(i)
	if d.is_empty(): return false
	var hs := []
	for h in d.party:
		var n := {"id": h.id, "lv": clampi(int(h.lv), 1, MAX_LV), "exp": int(h.exp), "hp": int(h.hp), "mp": int(h.mp), "eq": h.eq, "skills": h.skills}
		learn(n)      # 옛 저장에 없는 새 기술을 채운다
		hs.append(n)
	party = hs
	items = _ints(d.items)
	gold = int(d.get("gold", 0))
	flags = _ints(d.flags)
	tags = d.get("tags", [])
	lamps = d.get("lamps", [])
	dead_enemies = d.get("dead", {})
	known_weak = d.get("weak", {})
	bestiary = _ints(d.get("best", {}))
	playtime = d.get("time", 0.0)
	map_id = d.map
	pos = Vector2(d.x, d.y)
	dir = int(d.get("dir", 0))
	objective = d.get("obj", "")
	fresh = false
	return true

## 새 이야기가 자동 저장을 덮기 전에 물어볼 것인가. 같은 진행이 다른 칸에 있으면 잃는 것이 없다
func auto_at_risk() -> bool:
	var st := slot_state(0)
	if st in ["", "bad"]: return st == "bad"
	var a := _progress_of(peek(0))
	for i in [1, 2, 3]: if _progress_of(peek(i)) == a: return false
	return true
func _progress_of(d: Dictionary) -> Dictionary:
	for k in ["x", "y", "dir", "time"]: d.erase(k)
	return d

## 자동 저장을 옮겨 둘 빈 칸. 깨진 칸은 빈 칸이 아니다. 없으면 0
func free_slot() -> int:
	for i in [1, 2, 3]: if slot_state(i) == "": return i
	return 0
func keep_auto(i: int) -> bool:
	var p := pick_safe(slot_path(0), _save_ok)
	return p.length() > 1 and slot_state(i) == "" and write_safe(slot_path(i), FileAccess.get_file_as_string(p), _save_ok)

func _ints(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d: o[k] = int(d[k])
	return o

func latest_slot() -> int:
	var best := -1
	var bt := 0
	for i in 4:
		var p := pick_safe(slot_path(i), _save_ok)
		if p.length() > 1:
			var t := FileAccess.get_modified_time(p)
			if t > bt:
				bt = t
				best = i
	return best

# ---------------------------------------------------------------- 설정
const RANGE := {"bgm": 10, "sfx": 10, "text": 2, "diff": 2, "ends": 3}      # 0 부터
func _cfg_ok(s: String) -> bool:
	var c := ConfigFile.new()
	return s.strip_edges().begins_with("[") and c.parse(s) == OK and c.has_section("s")

func load_settings() -> void:
	var p := pick_safe(user_dir + "settings.cfg", _cfg_ok)
	if p.length() < 2: return
	var c := ConfigFile.new()
	c.parse(FileAccess.get_file_as_string(p))
	for k in settings:
		var v = c.get_value("s", k, settings[k])
		if RANGE.has(k):
			if v is int or v is float: settings[k] = clampi(int(v), 0, RANGE[k])
		elif v is bool: settings[k] = v

func save_settings() -> void:
	if bot: return
	var c := ConfigFile.new()
	for k in settings: c.set_value("s", k, settings[k])
	write_safe(user_dir + "settings.cfg", c.encode_to_text(), _cfg_ok)

func apply_settings() -> void:
	if DisplayServer.get_name() != "headless" and not bot and not touch:      # 휴대폰은 화면의 전체 화면 버튼이 맡는다
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
	Snd.apply()

## 난이도별 적 배수 [체력, 공격]
func diff_mul() -> Array: return [[0.75, 0.6], [1.0, 1.0], [1.22, 1.32]][settings.diff]

func time_str(t: float) -> String: return "%d:%02d" % [int(t) / 3600, (int(t) / 60) % 60]
