class_name Battle
extends Node2D
## 턴제 전투. fast = true 이면 연출 없이 즉시 계산한다(밸런스 시뮬레이션용).

const BGS := {
	"forest": [["TilesetFloor", 0, 12], ["big_g", "tree_g", "big_g", "tree_p"], Color("3f7d5a"), Color("a8c96a")],
	"deep": [["TilesetFloor", 11, 12], ["big_p", "tree_p", "big_p", "tree_g"], Color("173a3a"), Color("3f7a4a")],
	"desert": [["TilesetFloor", 0, 5], ["rock_b2", "palm", "rock_t", "palm2", "rock_b"], Color("e08a4a"), Color("ffd9a0")],
	"snow": [["TilesetFloor", 0, 19], ["big_s2", "tree_s1", "big_s1", "tree_s2"], Color("6f9cc4"), Color("dcecf6")],
	"ash": [["TilesetFloor", 11, 19], ["rock_g2", "big_dead", "rock_tg", "rock_g"], Color("4a1f28"), Color("d8623a")],
	"fog": [["TilesetFloor", 11, 19], ["big_dead", "a_tree2", "tree_dead"], Color("3a3a56"), Color("8c8ca8")],
	"dream": [["TilesetFloor", 11, 5], ["big_pink", "tree_pink"], Color("c87a9a"), Color("ffe0d8")],
	"ruins": [["Interior/TilesetInteriorFloor", 1, 13], ["pillar_t", "d_lion", "pillar_t", "d_face"], Color("3a2a2a"), Color("8a6a4a")],
	"shrine": [["Interior/TilesetInteriorFloor", 12, 7], ["pillar_g", "buddha_g", "pillar_g", "bear_g"], Color("14201c"), Color("3a5a44")],
	"den": [["Interior/TilesetInteriorFloor", 12, 13], ["rock_g2", "rock_tg", "rock_g"], Color("120e14"), Color("3e3238")],
	"tower": [["Interior/TilesetInteriorFloor", 12, 7], ["pillar_g", "banner2", "pillar_g", "racoon_g"], Color("120c22"), Color("4a3a6a")]}

var main
var fast := false
var units: Array = []
var order: Array = []
var next_order: Array = []
var rnd := 0
var bg: Texture2D
var boss := false
var msg := ""
var msg_t := 0.0
var pops: Array = []
var fxs: Array = []
var menu := {}            # 현재 열린 명령창 상태
var cur = null            # 행동 중 유닛
var targets: Array = []
var shake_t := 0.0
var flash := Color(0, 0, 0, 0)
var fade := 1.0
var result := ""
var reward := {}
var stats := {"rounds": 0, "dmg": 0}
var say_text := ""
var say_who := ""
var hint := ""
var aim: Array = []        # 적이 노리는 아군
var last_menu := {}

func wait(t: float) -> void:
	if fast or (G.bot and not main.slow_bot): return
	if Input.is_action_pressed("dash"): t *= 0.4
	await get_tree().create_timer(t).timeout

func snd(s: String, p := 1.0) -> void: if not fast: Snd.sfx(s, p)

# ---------------------------------------------------------------- 준비
func setup(m, troop: Array, opt := {}) -> void:
	main = m
	var mul: Array = G.diff_mul()
	for h in G.party:
		var i := units.size()
		units.append({"side": 0, "id": h.id, "name": DB.HEROES[h.id].name, "h": h, "hp": h.hp, "mhp": G.stat(h, "hp"), "mp": h.mp, "mmp": G.stat(h, "mp"),
			"atk": G.stat(h, "atk"), "mag": G.stat(h, "mag"), "def": G.stat(h, "def"), "res": G.stat(h, "res"), "spd": G.stat(h, "spd"), "elem": DB.HEROES[h.id].elem,
			"nx": _luck(), "sealed": "", "last": "", "st": {}, "bp": 1 + int(G.acc_val(h, "bp")) + (1 if opt.get("adv", false) else 0), "guard": false, "crit": 0.06 + G.acc_val(h, "crit"), "used": false,
			"tex": load(DB.CH % DB.HEROES[h.id].spr), "pos": Vector2(366 + i * 14, 108 + i * (28 if G.party.size() < 4 else 25)), "off": Vector2.ZERO, "pose": -1, "dhp": float(h.hp), "hurt": 0.0, "broken": 0})
	for id in troop:
		_add_enemy(id, mul)
		if troop.size() == 1: for a in DB.ENEMIES[id].get("adds", []): _add_enemy(a, mul)
	_place_enemies()
	boss = opt.get("boss", false)
	if opt.get("bless", false):
		for u in units: if u.side == 0: u.st["regen"] = 99
	if opt.get("adv", false): hint = "기습 성공! 불씨 +1"
	if not fast:
		_make_bg(opt.get("bg", "forest"))
		# 도중에 약점이 바뀌는 우두머리: 지난 도전의 뒷모습에서 시험한 결과는 처음 모습에 맞지 않는다
		for u in units:
			if u.side == 1 and G.known_weak.has(u.id) and DB.ENEMIES[u.id].get("phase", []).any(func(p): return p.has("weak")):
				G.known_weak[u.id] = G.known_weak[u.id].filter(func(k): return not k.begins_with("!"))

func _add_enemy(id: String, mul: Array) -> Dictionary:
	var e: Dictionary = DB.ENEMIES[id]
	if G.settings.diff == 2: mul = e.get("hard", mul)      # 우두머리마다 '어려움' 보정을 따로 둔다
	var s: Array = DB.enemy_stats(id)
	var hp := roundi(s[0] * mul[0])
	var u := {"side": 1, "id": id, "name": e.name, "hp": hp, "mhp": hp, "mp": 999, "mmp": 999, "atk": roundi(s[1] * mul[1]), "mag": roundi(s[2] * mul[1]), "def": s[3], "res": s[4], "spd": s[5],
		"elem": "blunt", "st": {}, "bp": 0, "guard": false, "crit": 0.04, "weak": e.weak.duplicate(), "sh": e.sh, "msh": e.sh, "broken": 0, "phase": 0, "sk": e.sk, "stolen": false,
		"tex": DB.enemy_sheet(id), "fw": e.get("fw", 0), "pos": Vector2.ZERO, "off": Vector2.ZERO, "pose": -1, "dhp": float(hp), "hurt": 0.0, "used": false, "alpha": 1.0, "atk_t": -1.0,
		"nx": _luck(), "plan": {}, "cd": DB.SIG.get(id, {}).get("cd", 1), "lift": 0.0, "loot": []}
	# 같은 이름 구분
	var n := 0
	for x in units: if x.id == id: n += 1
	if n > 0:
		u.name += " " + ["나", "다", "라", "마"][mini(n - 1, 3)]
		if n == 1: for x in units: if x.id == id: x.name = e.name + " 가"
	units.append(u)
	return u

func _place_enemies() -> void:
	var es := units.filter(func(u): return u.side == 1)
	var big = null
	for u in es: if DB.ENEMIES[u.id].has("boss"): big = u
	var slots := []
	if big != null:
		big.pos = Vector2(122, 145)
		slots = [Vector2(222, 108), Vector2(250, 148), Vector2(40, 145)]
		es.erase(big)
	else:
		slots = {1: [Vector2(140, 143)], 2: [Vector2(190, 120), Vector2(118, 143)], 3: [Vector2(216, 114), Vector2(146, 129), Vector2(76, 143)]}.get(es.size(), [Vector2(224, 106), Vector2(164, 119), Vector2(104, 131), Vector2(44, 143)])
	for i in es.size(): es[i].pos = slots[i]

func _make_bg(id: String) -> void:
	var s: Array = BGS.get(id, BGS.forest)
	var im := Image.create_empty(480, 270, false, Image.FORMAT_RGBA8)
	for y in 92:
		var c: Color = (s[2] as Color).lerp(s[3], float(y) / 92.0)
		im.fill_rect(Rect2i(0, y, 480, 1), c)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	# 뒤쪽 실루엣
	var x := -10
	while x < 480:
		var p: Array = MapB.PROPS[s[1][rng.randi() % s[1].size()]]
		var src := MapB.img(p[0]).get_region(Rect2i(p[1] * 16, p[2] * 16, p[3] * 16, p[4] * 16))
		var t := src.duplicate() as Image
		for yy in t.get_height():
			for xx in t.get_width():
				var c := t.get_pixel(xx, yy)
				if c.a > 0.1: t.set_pixel(xx, yy, Color(c.r, c.g, c.b).lerp(s[2], 0.55))
		im.blend_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(x, 80 - t.get_height()))
		x += int(p[3] * 16 * 0.8) + rng.randi() % 14
	# 바닥
	var f := MapB.img(s[0][0]).get_region(Rect2i(s[0][1] * 16, s[0][2] * 16, 16, 16))
	f.resize(32, 32, Image.INTERPOLATE_NEAREST)
	for yy in 7:
		for xx in 15: im.blit_rect(f, Rect2i(0, 0, 32, 32), Vector2i(xx * 32, 78 + yy * 32))
	# 앞쪽 소품
	x = 0
	while x < 480:
		var p: Array = MapB.PROPS[s[1][rng.randi() % s[1].size()]]
		var src := MapB.img(p[0]).get_region(Rect2i(p[1] * 16, p[2] * 16, p[3] * 16, p[4] * 16))
		src.resize(src.get_width() * 2, src.get_height() * 2, Image.INTERPOLATE_NEAREST)
		if x < 110 or x > 340 or rng.randf() < 0.35: im.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x - 20, 92 - src.get_height()))
		x += src.get_width() + rng.randi() % 30
	# 위아래 음영
	for y in range(78, 270):
		var k := clampf((y - 78) / 192.0, 0, 1)
		var a := 0.30 * (1.0 - minf(1.0, k * 5.0)) + 0.25 * k
		var line := Image.create_empty(480, 1, false, Image.FORMAT_RGBA8)
		line.fill(Color(0.04, 0.03, 0.09, a))
		im.blend_rect(line, Rect2i(0, 0, 480, 1), Vector2i(0, y))
	bg = ImageTexture.create_from_image(im)

func alive(side: int) -> Array: return units.filter(func(u): return u.side == side and u.hp > 0)

# ---------------------------------------------------------------- 진행
func run() -> String:
	if not fast:
		create_tween().tween_property(self, "fade", 0.0, 0.35)
		for u in units: if u.side == 1: G.bestiary[u.id] = G.bestiary.get(u.id, 0)
		await wait(0.5)
		if hint != "": await banner(hint, 0.7)
	while result == "":
		rnd += 1
		stats.rounds = rnd
		order = _order()
		for u in units:
			if u.side == 0 and rnd > 1 and not u.used: u.bp = mini(5, u.bp + 1)
			u.used = false
		while order.size() > 0 and result == "":
			var u = order.pop_front()
			if u.hp <= 0: continue
			next_order = _order(false)
			await _turn(u)
			_check()
			next_order = _order(false)
		# 라운드 종료
		for u in units:
			if u.broken > 0 and u.hp > 0:
				u.broken -= 1
				if u.broken == 0: u.sh = u.msh
		if rnd > 60 and fast: result = "lose"
	await _finish()
	return result

## 큰 행동을 예고한 적은 다음 라운드의 맨 뒤로 간다: 모두가 대처할 차례를 한 번씩 얻는다
func _spd(u) -> float: return u.spd * (1.35 if u.st.has("spdup") else 1.0) * (0.65 if u.st.has("spddn") else 1.0) * (0.01 if _winding(u) else 1.0)
func _winding(u) -> bool: return u.side == 1 and (u.st.has("charge") or not u.plan.is_empty())
func _luck() -> float: return randf_range(0.88, 1.12)

## roll: 이번 라운드 순서를 확정한다. 아니면 다음 라운드의 예고(미리 굴려 둔 nx 를 쓰므로 실제와 같다)
func _order(roll := true) -> Array:
	if roll:
		for u in units:
			u.ini = _spd(u) * u.nx
			u.nx = _luck()
	var key := func(u): return u.ini if roll else _spd(u) * u.nx
	var a := units.filter(func(u): return u.hp > 0 and u.broken <= (0 if roll else 1))
	a.sort_custom(func(x, y): return key.call(x) > key.call(y))
	return a

func _check() -> void:
	if result != "": return
	if alive(1).is_empty(): result = "win"
	elif alive(0).is_empty(): result = "lose"

func _turn(u: Dictionary) -> void:
	if u.broken > 0: return
	cur = u
	u.guard = false
	if u.st.has("stun"):
		u.st.erase("stun")
		pop(u, "움직일 수 없다", UI.BLUE)
		await wait(0.6)
	elif u.side == 0:
		var act: Dictionary
		if fast: act = auto_act(u)
		else: act = await choose(u)
		await exec(u, act)
	else:
		await wait(0.15)
		await exec(u, enemy_act(u))
	_check()
	if u.hp > 0 and result == "": await _tick(u)
	cur = null

func _tick(u: Dictionary) -> void:
	for s in ["poison", "burn"]:
		if u.st.has(s) and u.hp > 0:
			var d := maxi(1, roundi(u.mhp * (0.06 if u.mhp < 900 or u.side == 0 else 0.018)))
			_hurt(u, d, DB.STATUS[s][1])
			await wait(0.3)
	if u.st.has("regen") and u.hp > 0: _heal(u, maxi(1, roundi(u.mhp * 0.04)))
	for s in u.st.keys():
		if s == "stun": continue
		u.st[s] -= 1
		if u.st[s] <= 0: u.st.erase(s)
	if u.hp <= 0: await _die(u)

# ---------------------------------------------------------------- 적 AI
func enemy_act(u: Dictionary) -> Dictionary:
	if u.st.has("charge"): return {"sk": "e_heavy", "t": alive(0)}
	if not u.plan.is_empty(): return _plan_act(u)
	if DB.SIG.has(u.id):
		if u.cd <= 0 and (DB.SIG[u.id].get("mark", "") != "foe" or alive(1).size() > 1): return {"plan": DB.SIG[u.id]}
		u.cd -= 1
	var bag := []
	for s in u.sk:
		var ok := true
		var sk: Dictionary = DB.SKILLS[s]
		if sk.kind == "heal":
			ok = alive(1).any(func(x): return x.hp < x.mhp * 0.6)
		elif sk.kind == "buff" and sk.has("add"):
			for a in sk.add: if u.st.has(a): ok = false
		if ok: for i in u.sk[s]: bag.append(s)
	if bag.is_empty(): bag = ["attack"]
	var id: String = bag.pick_random()
	var sk: Dictionary = DB.SKILLS[id]
	var foes := alive(0)
	match sk.tgt:
		"all": return {"sk": id, "t": foes}
		"self": return {"sk": id, "t": [u]}
		"ally":
			var a := alive(1)
			a.sort_custom(func(x, y): return float(x.hp) / x.mhp < float(y.hp) / y.mhp)
			return {"sk": id, "t": [a[0]]}
	var t = foes.pick_random()
	for f in foes: if f.st.has("taunt"): t = f
	return {"sk": id, "t": [t]}

# ---------------------------------------------------------------- 우두머리의 예고 행동 (DB.SIG)
## 예고: 이번 차례에는 준비만 하고, 다음 차례에 실행한다
func _telegraph(u: Dictionary, sig: Dictionary) -> void:
	u.plan = {"n": 0, "ti": -1}
	if sig.get("mark", "") == "ally":
		var c := alive(0)
		var fit := c.filter(func(x): return x.hp >= x.mhp * 0.4)
		u.plan.ti = units.find((fit if fit.size() > 0 else c).pick_random())
	elif sig.get("mark", "") == "foe":
		u.plan.ti = units.find(alive(1).filter(func(x): return not is_same(x, u))[0])
	show_msg(sig.say)
	snd("strange")
	fx(u, "circle_o")
	if sig.has("lift") and not fast: create_tween().tween_method(_rise.bind(u), 0.0, 16.0, 0.3)
	await wait(0.8)

func _rise(k: float, u: Dictionary) -> void: u.lift = k if not u.plan.is_empty() else 0.0

func _plan_target(u: Dictionary):
	if DB.SIG[u.id].get("mark", "") == "ally":
		for f in alive(0): if f.st.has("taunt"): return f
	var t = units[u.plan.ti] if u.plan.ti >= 0 else null
	if t != null and t.hp > 0: return t
	if DB.SIG[u.id].get("mark", "") == "ally" and alive(0).size() > 0: return alive(0)[0]
	return null

func _plan_act(u: Dictionary) -> Dictionary:
	var sig: Dictionary = DB.SIG[u.id]
	var act := {"sk": sig.sk, "t": alive(0)}
	match sig.get("mark", ""):
		"ally": act.t = [_plan_target(u)]
		"foe":
			act.prey = _plan_target(u)
			act.t = [u]
	_drop_plan(u)
	return act

func _drop_plan(u: Dictionary, cd := 2) -> void:
	u.plan = {}
	u.lift = 0.0
	u.cd = cd

## 약점으로 예고를 끊는다
func _interrupt(t: Dictionary, e: String) -> void:
	if t.side != 1 or t.plan.is_empty(): return
	var sig: Dictionary = DB.SIG[t.id]
	if not sig.has("by") or not (sig.by.is_empty() or e in sig.by): return
	t.plan.n += 1
	if t.plan.n < sig.need: return
	_drop_plan(t)
	snd("break")
	pop(t, "끊었다!", UI.GOLD, true)
	shake_t = 0.2
	await wait(0.3)

## 예고 행동이 맞았을 때의 특별한 효과. 방어하면 막는다
func _sig_hit(u: Dictionary, t: Dictionary, id: String) -> void:
	if t.hp <= 0 or not id in ["s_snatch", "s_seal", "s_snuff"]: return
	if t.guard:
		pop(t, "막아냈다!", UI.BLUE)
		return
	match id:
		"s_snatch":
			var l := G.items.keys().filter(func(k): return DB.ITEMS[k].type == "use")
			if l.is_empty(): return
			var it: String = l.pick_random()
			G.add_item(it, -1)
			u.loot.append(it)
			await banner("%s 하나를 빼앗겼다! 무너뜨리면 되찾는다" % DB.ITEMS[it].name, 1.0)
		"s_seal":
			var s: String = t.last if t.last != "" else t.h.skills.pick_random()
			t.sealed = s
			add_status(t, "seal", 2)
			await banner("%s의 '%s' 봉인!" % [t.name, DB.SKILLS[s].name], 0.9)
		"s_snuff":
			if t.bp > 0: pop(t, "불씨 -%d" % mini(2, t.bp), UI.GOLD)
			t.bp = maxi(0, t.bp - 2)

func _give_back(t: Dictionary) -> void:
	if t.side != 1 or t.loot.is_empty(): return
	for i in t.loot: G.add_item(i)
	var s := ", ".join(t.loot.map(func(i): return DB.ITEMS[i].name))
	t.loot = []
	await banner("빼앗긴 %s 되찾았다!" % s, 0.8)

func _sealed(u: Dictionary, s: String) -> bool: return u.st.has("seal") and u.sealed == s

## 곧 닥칠 큰 공격이 u 를 노리는가
func _threat(u: Dictionary) -> bool:
	for e in alive(1):
		if e.broken > 0: continue
		if e.st.has("charge"): return true
		if e.plan.is_empty(): continue
		match DB.SIG[e.id].get("mark", ""):
			"ally": if is_same(_plan_target(e), u): return true
			"": return true
	return false

# ---------------------------------------------------------------- 자동 전투 판단 (시뮬레이션/자동 진행)
func auto_act(u: Dictionary) -> Dictionary:
	var al := alive(0)
	var en := alive(1)
	var low := al.filter(func(x): return x.hp < x.mhp * 0.45)
	var dead := units.filter(func(x): return x.side == 0 and x.hp <= 0)
	var can := func(s): return u.h.skills.has(s) and u.mp >= DB.SKILLS[s].mp and not _sealed(u, s)
	if u.hp < u.mhp * 0.6 and _threat(u): return {"sk": "guard"}
	if dead.size() > 0:
		if can.call("revive"): return {"sk": "revive", "t": [dead[0]]}
		if G.has_item("revive_i"): return {"item": "revive_i", "t": [dead[0]]}
	if low.size() >= 2 and can.call("heal_all"): return {"sk": "heal_all", "t": al}
	if low.size() > 0:
		low.sort_custom(func(x, y): return float(x.hp) / x.mhp < float(y.hp) / y.mhp)
		for s in ["heal", "warm_light"]: if can.call(s): return {"sk": s, "t": [low[0]]}
		for i in ["feast", "dumpling", "rice"]:
			if G.has_item(i) and DB.ITEMS[i].hp >= low[0].mhp * 0.2: return {"item": i, "t": [low[0]]}
	if u.mp < 6 and u.id == "yeonhwa":
		for i in ["honey", "tea"]: if G.has_item(i): return {"item": i, "t": [u]}
	var best := {"sk": "attack", "t": [en[0]]}
	var bv := -1.0
	for s in ["attack"] + u.h.skills:
		var sk: Dictionary = DB.SKILLS[s]
		if not sk.kind in ["phys", "mag"] or u.mp < sk.mp or _sealed(u, s): continue
		if sk.has("recoil") and u.hp < u.mhp * 0.6: continue
		for t in (en if sk.tgt == "one" else [en[0]]):
			var ts: Array = en if sk.tgt == "all" else [t]
			var v := 0.0
			for x in ts:
				var dmg: float = _raw(u, x, sk, 0) * sk.get("hits", 1)
				if _elem(u, sk) in x.weak: dmg += x.mhp * 0.05 * sk.get("hits", 1) if x.broken == 0 else 0.0
				v += minf(dmg, x.hp * 1.05) + (x.mhp * 0.1 if dmg >= x.hp else 0.0)
			v -= sk.mp * (1.2 + u.mhp * 0.004) + u.mhp * sk.get("recoil", 0.0)
			if v > bv:
				bv = v
				best = {"sk": s, "t": ts}
	var bo := 0
	if u.bp >= 2 and (best.t[0].broken > 0 or u.bp >= 4): bo = mini(3, u.bp)
	best.boost = bo
	return best

# ---------------------------------------------------------------- 계산
func _elem(u: Dictionary, sk: Dictionary) -> String:
	var e: String = sk.get("elem", "")
	return u.elem if e == "weapon" else e

func _raw(u: Dictionary, t: Dictionary, sk: Dictionary, boost: int) -> float:
	var phys: bool = sk.kind == "phys"
	var a: float = u.atk if phys else u.mag
	if u.st.has("atkup"): a *= 1.25
	if u.st.has("atkdn"): a *= 0.78
	var d: float = t.def if phys else t.res
	if t.st.has("defup"): d *= 1.6
	if t.st.has("defdn"): d *= 0.55
	var p: float = sk.pow
	if boost > 0 and sk != DB.SKILLS.attack: p *= 1.0 + 0.5 * boost
	var v := p * a * a / (a + d)
	# '내 뒤로': 전체 공격은 앞에 선 이가 일부를 막아 준다
	if t.side == 0 and sk.tgt == "all" and not t.st.has("taunt") and alive(0).any(func(x): return x.st.has("taunt")): v *= 0.75
	if t.side == 1:
		if _elem(u, sk) in t.weak: v *= 1.35
		if t.broken > 0: v *= 1.7
	if t.guard: v *= 0.5
	return v

func _hurt(t: Dictionary, n: int, col := UI.INK, big := false) -> void:
	t.hp = maxi(0, t.hp - n)
	t.hurt = 0.3
	pop(t, str(n), col, big)

func _heal(t: Dictionary, n: int) -> void:
	t.hp = mini(t.mhp, t.hp + n)
	pop(t, "+%d" % n, UI.GREEN)

func pop(u: Dictionary, s: String, col: Color, big := false) -> void:
	if fast: return
	var n := 0
	for p in pops: if p.u == u and p.t < 0.35: n += 1
	pops.append({"u": u, "s": s, "c": col, "t": 0.0, "big": big, "dy": n * 17, "dx": randf_range(-6, 6)})

func add_status(t: Dictionary, s: String, n: int) -> void:
	if t.side == 0 and G.immune(t.h, s):
		pop(t, "막아냈다!", UI.BLUE)
		return
	if s == "stun" and t.side == 1 and t.mhp > 900: return
	if DB.OPP.has(s) and t.st.has(DB.OPP[s]):
		t.st.erase(DB.OPP[s])
		return
	t.st[s] = maxi(t.st.get(s, 0), n)
	if t.side == 1: pop(t, DB.STATUS[s][0], DB.STATUS[s][1])      # 아군은 몸 옆에 바로 표시된다

# ---------------------------------------------------------------- 행동 실행
func exec(u: Dictionary, act: Dictionary) -> void:
	if act.get("sk", "") == "guard":
		u.guard = true
		u.mp = mini(u.mmp, u.mp + maxi(2, roundi(u.mmp * 0.08)))
		pop(u, "방어", UI.BLUE)
		snd("buff")
		await wait(0.35)
		return
	if act.has("flee"):
		var ok := randf() < 0.65 or rnd > 2
		snd("flee")
		await banner("도망쳤다!" if ok else "도망칠 수 없었다!", 0.6)
		if ok: result = "flee"
		return
	if act.has("item"):
		await _use_item(u, act)
		return
	if act.has("plan"):
		await _telegraph(u, act.plan)
		return
	if act.has("prey") and act.prey == null:
		await banner("삼킬 새끼가 없어 허둥댄다!", 0.8)
		return
	var sk: Dictionary = DB.SKILLS[act.sk]
	var boost: int = act.get("boost", 0)
	if u.side == 0 and act.sk != "attack": u.last = act.sk
	u.mp -= sk.mp
	u.bp -= boost
	if boost > 0:
		u.used = true
		snd("boost", 0.9 + 0.15 * boost)
		fx(u, "aura")
		await wait(0.3)
	if u.side == 1:
		show_msg("%s · %s" % [u.name, sk.name])
		if sk.kind in ["phys", "mag"]:      # 누구를 노리는지 먼저 보여 준다
			aim = act.t.duplicate()
			await wait(0.4)
	elif act.sk != "attack": show_msg(sk.name)
	u.st.erase("charge")
	var tw_off := Vector2(-22, 0) if u.side == 0 else Vector2(20, 0)
	if not fast:
		u.pose = 5 if sk.kind != "phys" else -1
		_slide(u, tw_off, 0.12)
		await wait(0.16)
		u.pose = 4 if sk.kind == "phys" else 6
		u.atk_t = 0.0
	var hits: int = sk.get("hits", 1)
	if act.sk == "attack": hits += boost
	var ts: Array = act.t.duplicate()
	for h in hits:
		var live := ts.filter(func(x): return x.hp > 0 or sk.tgt == "dead")
		if live.is_empty():
			if sk.tgt == "one" and u.side == 0 and alive(1).size() > 0 and act.sk == "attack": live = [alive(1)[0]]
			else: break
		for t in live: fx(t, sk.fx)
		await wait(0.2 if hits > 1 else 0.28)
		for t in live: await _apply(u, t, sk, boost, act.sk)
		await wait(0.18 if hits > 1 else 0.25)
	if act.has("prey"):
		act.prey.hp = 0
		await _die(act.prey)
	if sk.has("mend"): _heal(u, roundi(u.mhp * sk.mend))
	if sk.has("recoil"):
		_hurt(u, mini(u.hp - 1, roundi(u.mhp * sk.recoil)), UI.RED)
	if not fast:
		_slide(u, Vector2.ZERO, 0.14)
		await wait(0.16)
		u.pose = -1
	aim = []
	for t in units:
		if t.hp <= 0 and not t.get("gone", false): await _die(t)
	await _phases()

func _slide(u: Dictionary, to: Vector2, t: float) -> void:
	var from: Vector2 = u.off
	create_tween().tween_method(func(k: float): u.off = from.lerp(to, k), 0.0, 1.0, t)

func _apply(u: Dictionary, t: Dictionary, sk: Dictionary, boost: int, id: String) -> void:
	match sk.kind:
		"phys", "mag":
			if sk.kind == "phys" and u.st.has("blind") and randf() < 0.5:
				pop(t, "빗나감", UI.DIM)
				return
			var e := _elem(u, sk)
			var v := _raw(u, t, sk, boost) * randf_range(0.93, 1.07)
			var crit: bool = randf() < u.crit + sk.get("crit", 0.0)
			if crit: v *= 1.5
			# 예고한 큰 공격: 대처하지 못해도 한 방에 쓰러지지는 않게 한도를 둔다
			if u.side == 1 and (id == "e_heavy" or id.begins_with("s_")): v = minf(v, t.mhp * (0.75 if G.settings.diff == 2 else 0.6) * (0.5 if t.guard else 1.0))
			var weak: bool = t.side == 1 and e in t.weak
			var n := maxi(1, roundi(v))
			if u.side == 0: stats.dmg += n
			_hurt(t, n, Color("ffe27a") if weak else (Color("ff9a8a") if t.side == 0 else UI.INK), crit or weak)
			if crit: pop(t, "치명타!", UI.GOLD)
			snd("weak" if weak else ("hurt" if t.side == 0 else "hit"))
			if t.side == 0 or crit: shake_t = 0.16
			if weak: await _weak_hit(t, e)
			elif t.side == 1 and u.side == 0: _learn(t, "!" + e)
			if sk.has("drain"): _heal(u, roundi(n * sk.drain))
			if sk.has("add") and t.hp > 0:
				for s in sk.add: if randf() < sk.get("chance", 1.0): add_status(t, s, sk.add[s])
			if sk.has("steal"): await _steal(t)
			if u.side == 1: await _sig_hit(u, t, id)
		"heal":
			if sk.tgt == "dead":
				if t.hp <= 0:
					t.hp = 1
					t.gone = false
			var n := roundi(sk.pow * (1.0 + 0.5 * boost) * (u.mag * 1.15 + 12) * randf_range(0.96, 1.04))
			_heal(t, n)
			snd("heal")
			if sk.has("cure"): for s in DB.BAD: t.st.erase(s)
		"buff":
			for s in sk.add: add_status(t, s, sk.add[s] + (boost if s != "charge" else 0))

## 약점을 맞혔을 때: 방패를 깎고, 다 깎이면 무너뜨리고, 예고를 끊는다 (기술과 도구가 함께 쓴다)
func _weak_hit(t: Dictionary, e: String) -> void:
	_learn(t, e)
	if t.broken > 0 or t.hp <= 0: return
	t.sh = maxi(0, t.sh - (2 if not t.plan.is_empty() and DB.SIG[t.id].has("open") else 1))
	if t.sh == 0: await _break(t)
	else: await _interrupt(t, e)

func _break(t: Dictionary) -> void:
	t.broken = 2
	t.st.erase("charge")
	_drop_plan(t)
	order.erase(t)
	snd("break")
	fx(t, "circle_s")
	flash = Color(1, 1, 1, 0.55)
	pop(t, "무너짐!", Color("ffb347"), true)
	shake_t = 0.3
	await wait(0.45)
	await _give_back(t)

## 시험해 본 속성을 기억한다. "!fire" 는 불이 약점이 아니었다는 뜻
func _learn(t: Dictionary, e: String) -> void:
	if e in ["", "!"] or fast: return
	if not G.known_weak.has(t.id): G.known_weak[t.id] = []
	if not e in G.known_weak[t.id]: G.known_weak[t.id].append(e)
	G.known_weak[t.id].erase("!" + e)

func _steal(t: Dictionary) -> void:
	if t.stolen: pop(t, "빈털터리", UI.DIM)
	elif randf() < 0.75:
		t.stolen = true
		var it := DB.steal_item(DB.ENEMIES[t.id].lv)
		G.add_item(it)
		snd("item")
		await banner("슬쩍했다! %s" % DB.ITEMS[it].name, 0.6)
	else: pop(t, "실패!", UI.DIM)

func _use_item(u: Dictionary, act: Dictionary) -> void:
	var it: Dictionary = DB.ITEMS[act.item]
	G.add_item(act.item, -1)
	show_msg(it.name)
	u.pose = 6
	for t in act.t: fx(t, it.get("fx", "spark"))
	await wait(0.35)
	for t in act.t:
		if it.has("dmg"):
			var w: bool = t.side == 1 and it.elem in t.weak
			_hurt(t, roundi(it.dmg * (1.35 if w else 1.0) * (1.7 if t.broken > 0 else 1.0)), Color("ffe27a") if w else UI.INK, w)
			snd("explosion")
			if w: await _weak_hit(t, it.elem)
			elif t.side == 1: _learn(t, "!" + it.elem)
			continue
		if it.has("revive") and t.hp <= 0:
			t.hp = roundi(t.mhp * it.revive)
			t.gone = false
			pop(t, "부활", UI.GREEN)
		if t.hp <= 0: continue
		if it.has("hp"): _heal(t, it.hp)
		if it.has("mp"):
			t.mp = mini(t.mmp, t.mp + it.mp)
			pop(t, "기력 +%d" % mini(it.mp, t.mmp), UI.BLUE)
		if it.has("cure"): for s in DB.BAD: t.st.erase(s)
		snd("heal")
	await wait(0.4)
	u.pose = -1
	aim = []
	for t in units:
		if t.hp <= 0 and not t.get("gone", false): await _die(t)
	await _phases()

func _die(t: Dictionary) -> void:
	if t.side == 1 and not fast and not t.get("gone", false): G.bestiary[t.id] = G.bestiary.get(t.id, 0) + 1
	t.gone = true
	t.st = {}
	order.erase(t)
	if t.side == 1:
		_drop_plan(t)
		await _give_back(t)
		snd("die")
		fx(t, "smoke")
		if not fast:
			create_tween().tween_method(func(k: float): t.alpha = k, 1.0, 0.0, 0.35)
	await wait(0.25)

func _phases() -> void:
	for u in units:
		if u.side != 1 or u.hp <= 0: continue
		var ph: Array = DB.ENEMIES[u.id].get("phase", [])
		if u.phase < ph.size() and u.hp <= u.mhp * ph[u.phase].hp:
			var p: Dictionary = ph[u.phase]
			u.phase += 1
			u.sk = p.sk
			u.msh += p.get("sh", 0)
			u.sh = u.msh      # 무너진 동안 모습이 바뀌어도 무너짐은 끝까지 이어진다
			_drop_plan(u, 1)
			for s in DB.BAD: u.st.erase(s)
			if p.has("weak"):
				u.weak = p.weak.duplicate()
				if not fast: G.known_weak.erase(u.id)
			flash = Color(1, 0.4, 0.3, 0.5)
			shake_t = 0.5
			snd("strange")
			fx(u, "boost")
			await say(u.name, p.say)
			if u.id == "b_ice":
				for i in 2:
					if alive(1).size() < 3: _add_enemy("slime3", G.diff_mul())
				_place_live()

func _place_live() -> void:
	var slots := [Vector2(222, 108), Vector2(250, 148)]
	for u in units:
		if u.side == 1 and u.hp > 0 and not DB.ENEMIES[u.id].has("boss") and slots.size() > 0: u.pos = slots.pop_front()

# ---------------------------------------------------------------- 종료
func _finish() -> void:
	for u in units:
		if u.side == 0:
			u.h.hp = maxi(1, u.hp) if result != "lose" else 0
			u.h.mp = u.mp
	if result != "win":
		if result == "lose" and not fast:
			Snd.music("", 0.4)
			Snd.jingle("over")
			await wait(1.4)
		return
	var ex := 0
	var gd := 0
	var drops := {}
	for u in units:
		if u.side == 1:
			ex += DB.enemy_exp(u.id)
			gd += DB.enemy_gold(u.id)
			var dr: Array = DB.ENEMIES[u.id].get("drop", [])
			if dr.size() > 0 and randf() < dr[1]: drops[dr[0]] = drops.get(dr[0], 0) + 1
	G.gold += gd
	for i in drops: G.add_item(i, drops[i])
	var ups := G.gain_exp(ex)
	reward = {"exp": ex, "gold": gd, "drops": drops, "ups": ups}
	if fast: return
	Snd.music("", 0.3)
	Snd.jingle("win")
	for u in units: if u.side == 0 and u.hp > 0: u.pose = 6
	await wait(0.5)
	menu = {"mode": "reward", "t": 0.0}
	await _ok(0.25)
	if ups.size():      # 여러 명이 올라도 한 창에 모아 보여 준다
		Snd.jingle("level")
		menu = {"mode": "level", "rows": ups.map(_level_row)}
		await _ok(0.8 if ups.any(func(x): return x.skills.size() > 0) else 0.5)
	menu = {}

## 레벨 창의 한 사람 몫: 이름, 레벨, 새 기술(줄바꿈), 오른 능력치
func _level_row(up: Dictionary) -> Dictionary:
	var old: Dictionary = up.h.duplicate()
	old.lv = up.from
	var g := []
	for s in [["hp", "체력"], ["mp", "기력"], ["atk", "공격"], ["mag", "마력"], ["def", "방어"], ["res", "저항"], ["spd", "속도"]]:
		var d: int = G.stat(up.h, s[0]) - G.stat(old, s[0])
		if d > 0: g.append("%s+%d" % [s[1], d])
	var sk := UI.wrap("새 기술: " + ", ".join(up.skills.map(func(x): return DB.SKILLS[x].name)), 316, UI.small()) if up.skills.size() else PackedStringArray()
	return {"name": DB.HEROES[up.h.id].name, "lv": "Lv %d → %d" % [up.from, up.to], "gain": "  ".join(g), "skills": sk}

## hold: 이만큼은 키를 받지 않는다 (공격하던 연타로 창이 그냥 지나가지 않게). 받을 수 있으면 menu.ready 로 ▼ 를 보여 준다
func _ok(hold := 0.0) -> void:
	await get_tree().process_frame
	while hold > 0 and not G.bot:
		hold -= get_process_delta_time()
		await get_tree().process_frame
	if menu.size(): menu.ready = true
	while not G.hit("ok") and not G.hit("back"):
		if G.bot: break
		await get_tree().process_frame
	Snd.sfx("ok")

# ---------------------------------------------------------------- 연출 도우미
func fx(t: Dictionary, id: String) -> void:
	if fast: return
	var f: Array = DB.FX[id]
	fxs.append({"tex": DB.tex(f[0]), "fw": f[1], "s": f[2], "t": 0.0, "u": t})
	Snd.sfx(f[3])

func show_msg(s: String) -> void:
	msg = s
	msg_t = 1.1

func banner(s: String, t := 0.8) -> void:
	if fast: return
	msg = s
	msg_t = t + 0.2
	await wait(t)

func say(who: String, s: String) -> void:
	if fast: return
	say_who = who
	say_text = s
	await wait(0.4)
	if not G.bot: await _ok()
	say_text = ""

# ---------------------------------------------------------------- 명령 입력
func choose(u: Dictionary) -> Dictionary:
	if G.bot:
		await wait(0.02)
		return auto_act(u)
	await _tuts(u)
	var boost := 0
	var idx: int = last_menu.get(u.id, 0)
	while true:
		var cmds := ["공격", "기술", "도구", "방어", "도망"]
		menu = {"mode": "cmd", "i": idx, "cmds": cmds, "boost": boost, "u": u}
		await get_tree().process_frame
		if G.nav("up"): idx = posmod(idx - 1, 5); Snd.sfx("move")
		elif G.nav("down"): idx = posmod(idx + 1, 5); Snd.sfx("move")
		elif (not G.touch and G.hit("next")) or G.hit("right"):      # 휴대폰의 E 는 빨리 넘기기다
			if boost < mini(3, u.bp): boost += 1; Snd.sfx("boost", 0.9 + boost * 0.15)
		elif G.hit("prev") or G.hit("left"):
			if boost > 0: boost -= 1; Snd.sfx("move")
		elif G.hit("ok"):
			if idx != 3: last_menu[u.id] = idx      # 방어는 기억하지 않는다
			var act := {}
			match idx:
				0: act = await _pick_target(u, "one", {"sk": "attack", "boost": boost})
				1: act = await _pick_skill(u, boost)
				2: act = await _pick_item(u)
				3:
					act = {"sk": "guard"}
				4:
					if boss:
						Snd.sfx("deny")
						show_msg("지금은 도망칠 수 없다")
					else:
						act = {"flee": true}
			if not act.is_empty():
				Snd.sfx("ok")
				menu = {}
				targets = []
				return act
			menu = {}
	return {}

## 첫 전투의 첫 차례에 전투 설명을 한 번에 보여 준다
func _tuts(u: Dictionary) -> void:
	menu = {"mode": "cmd", "i": 0, "cmds": ["공격", "기술", "도구", "방어", "도망"], "boost": 0, "u": u}
	await main.tut("battle")

func _pick_skill(u: Dictionary, boost: int) -> Dictionary:
	var list: Array = u.h.skills
	var i: int = clampi(last_menu.get(u.id + "s", 0), 0, list.size() - 1)
	Snd.sfx("open")
	while true:
		menu = {"mode": "skill", "i": i, "list": list, "u": u, "boost": boost}
		await get_tree().process_frame
		if G.nav("up"): i = posmod(i - 2, list.size()) if list.size() > 2 else i; Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 2, list.size()) if list.size() > 2 else i; Snd.sfx("move")
		elif G.nav("left"): i = posmod(i - 1, list.size()); Snd.sfx("move")
		elif G.nav("right"): i = posmod(i + 1, list.size()); Snd.sfx("move")
		elif G.hit("back"): Snd.sfx("back"); return {}
		elif G.hit("ok"):
			var s: String = list[i]
			last_menu[u.id + "s"] = i
			if _sealed(u, s):
				Snd.sfx("deny")
				show_msg("봉인되어 쓸 수 없다 (%d차례)" % u.st.seal)
				continue
			if u.mp < DB.SKILLS[s].mp:
				Snd.sfx("deny")
				show_msg("기력이 부족하다")
				continue
			var a := await _pick_target(u, DB.SKILLS[s].tgt, {"sk": s, "boost": boost})
			if not a.is_empty(): return a
	return {}

func _pick_item(u: Dictionary) -> Dictionary:
	var list := G.items.keys().filter(func(k): return DB.ITEMS[k].type == "use")
	if list.is_empty():
		Snd.sfx("deny")
		show_msg("쓸 수 있는 도구가 없다")
		return {}
	var i := 0
	Snd.sfx("open")
	while true:
		menu = {"mode": "item", "i": i, "list": list, "u": u}
		await get_tree().process_frame
		if G.nav("up"): i = posmod(i - 2, list.size()); Snd.sfx("move")
		elif G.nav("down"): i = posmod(i + 2, list.size()); Snd.sfx("move")
		elif G.nav("left"): i = posmod(i - 1, list.size()); Snd.sfx("move")
		elif G.nav("right"): i = posmod(i + 1, list.size()); Snd.sfx("move")
		elif G.hit("back"): Snd.sfx("back"); return {}
		elif G.hit("ok"):
			var a := await _pick_target(u, DB.ITEMS[list[i]].tgt, {"item": list[i]})
			if not a.is_empty(): return a
	return {}

func _pick_target(u: Dictionary, tgt: String, act: Dictionary) -> Dictionary:
	var pool: Array
	match tgt:
		"all": pool = alive(1)
		"allies": pool = alive(0)
		"self": pool = [u]
		"one": pool = alive(1)
		"ally": pool = alive(0)
		"dead": pool = units.filter(func(x): return x.side == 0 and x.hp <= 0)
	if pool.is_empty():
		Snd.sfx("deny")
		show_msg("쓰러진 동료가 없다")
		return {}
	var multi := tgt in ["all", "allies"]
	pool.sort_custom(func(a, b): return a.pos.x > b.pos.x if a.side == 1 else a.pos.y < b.pos.y)
	var i := 0
	if tgt == "ally":
		for k in pool.size(): if float(pool[k].hp) / pool[k].mhp < float(pool[i].hp) / pool[i].mhp: i = k
	elif tgt == "one" and act.has("sk"):
		for k in pool.size(): if pool[k].broken > 0: i = k
		for k in pool.size(): if is_same(pool[k], last_menu.get("t")): i = k
	while true:
		targets = pool if multi else [pool[i]]
		menu = {"mode": "target", "t": targets, "act": act, "u": u}
		await get_tree().process_frame
		if not multi and (G.nav("left") or G.nav("down")): i = posmod(i + 1, pool.size()); Snd.sfx("move")
		elif not multi and (G.nav("right") or G.nav("up")): i = posmod(i - 1, pool.size()); Snd.sfx("move")
		elif G.hit("back"):
			Snd.sfx("back")
			targets = []
			return {}
		elif G.hit("ok"):
			act.t = targets
			if tgt == "one": last_menu.t = targets[0]
			targets = []
			return act
	return {}

# ---------------------------------------------------------------- 그리기
func _process(dt: float) -> void:
	if fast: return
	msg_t = maxf(0, msg_t - dt)
	shake_t = maxf(0, shake_t - dt)
	flash.a = maxf(0, flash.a - dt * 2.2)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.95)
	for f in fxs: f.t += dt
	fxs = fxs.filter(func(f): return f.t * 16.0 < f.tex.get_width() / float(f.fw))
	for u in units:
		u.hurt = maxf(0, u.hurt - dt)
		u.dhp = move_toward(u.dhp, u.hp, maxf(20, u.mhp * 0.8) * dt)
		if u.get("atk_t", -1.0) >= 0:
			u.atk_t += dt
			if u.atk_t > 0.8: u.atk_t = -1.0
	position = Vector2(randf_range(-3, 3), randf_range(-2, 2)).round() if shake_t > 0 and G.settings.shake else Vector2.ZERO
	queue_redraw()

func _height(u: Dictionary) -> float:
	if u.side == 0: return 32.0
	if u.fw == 0: return 48.0 if DB.ENEMIES[u.id].has("char") or DB.ENEMIES[u.id].has("elite") else 32.0
	return minf(u.tex.get_height() * 2.0, 118.0)

func _center(u: Dictionary) -> Vector2: return u.pos + u.off + Vector2(0, -_height(u) * 0.45 - u.get("lift", 0.0))

func _draw() -> void:
	if bg:
		if position != Vector2.ZERO: draw_texture(bg, -position)      # 흔들릴 때 가장자리로 뒤의 들판이 비치지 않게
		draw_texture(bg, Vector2.ZERO)
	var us := units.duplicate()
	us.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for u in us: _draw_unit(u)
	for f in fxs:
		var n := int(f.t * 16.0)
		var fh: int = f.tex.get_height()
		var sz: Vector2 = Vector2(f.fw, fh) * f.s
		draw_texture_rect_region(f.tex, Rect2((_center(f.u) - sz / 2).round(), sz), Rect2(n * f.fw, 0, f.fw, fh))
	for u in units: if u.side == 1 and u.hp > 0: _draw_enemy_info(u)
	for u in units: if u.hp > 0: _draw_status(u)
	var planned := _draw_plans()
	for p in pops:
		var k: float = p.t / 0.95
		var y: float = -14.0 * (1.0 - pow(1.0 - minf(1, k * 2.4), 3)) - p.dy
		var c: Color = p.c
		c.a = 1.0 if k < 0.7 else (1.0 - k) / 0.3
		var pos: Vector2 = _center(p.u) + Vector2(-40 + p.dx, -16 + y)
		UI.text(self, pos + Vector2(1, 0), p.s, Color(0, 0, 0, c.a), 1, 80, UI.big() if p.big else UI.bold(), false)
		UI.text(self, pos, p.s, c, 1, 80, UI.big() if p.big else UI.bold())
	_draw_targets()
	if flash.a > 0: draw_rect(Rect2(-8, -8, 500, 290), flash)
	_draw_order()
	_draw_panels()
	_draw_turns()
	if msg_t > 0 and say_text == "":
		var w := UI.width(msg, UI.bold()) + 36
		var my := 56 if planned else 30
		UI.panel(self, Rect2((480 - w) / 2, my, w, 21))
		UI.text(self, Vector2(0, my + 5), msg, UI.INK, 1, 480, UI.bold())
	if say_text != "":
		UI.panel(self, Rect2(60, 24, 360, 44))
		UI.text(self, Vector2(74, 30), say_who, UI.GOLD, 0, 0, UI.bold())
		UI.text(self, Vector2(74, 47), say_text)
		if int(Time.get_ticks_msec() / 350) % 2 == 0: UI.text(self, Vector2(60, 47), "▼", UI.GOLD, 2, 350, UI.small())
	if fade > 0: draw_rect(Rect2(-8, -8, 500, 290), Color(0, 0, 0, fade))

func _draw_unit(u: Dictionary) -> void:
	var p: Vector2 = (u.pos + u.off).round()
	var t := Time.get_ticks_msec() * 0.001
	var m := Color.WHITE
	if u.side == 1:
		if u.alpha <= 0: return
		m.a = u.alpha
	if u.hurt > 0:
		p.x += roundf(sin(u.hurt * 60) * 3)
		m = Color(1.8, 1.2, 1.1, m.a)
	if u.broken > 0: m = m * Color(0.6, 0.6, 0.85)
	if menu.get("mode", "") == "target":      # 고르는 동안 대상이 아닌 쪽은 어둡게
		if u in targets: m = m * (Color(1.25, 1.2, 1.1) if int(t * 5) % 2 == 0 else Color.WHITE)
		elif u != cur: m = m * Color(0.42, 0.42, 0.5)
	p.x += _step_x(u)
	if u == cur and u.side == 0 and menu.size() > 0:
		var g := 0.55 + 0.25 * sin(t * 5)
		draw_set_transform(p, 0, Vector2(1, 0.38))
		draw_circle(Vector2.ZERO, 21, Color(1, 0.8, 0.35, 0.35 * g))
		draw_arc(Vector2.ZERO, 20, 0, TAU, 28, Color(1, 0.85, 0.45, g + 0.2), 3)
		draw_set_transform(Vector2.ZERO)
	var rx: float = 13.0 if u.side == 0 or u.fw == 0 else u.fw * 0.55
	draw_set_transform(p, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, 0.32 * m.a))
	draw_set_transform(Vector2.ZERO)
	p.y -= roundf(u.get("lift", 0.0))
	if u.side == 0:
		var row := 0
		var col := 2
		if u.hp <= 0:
			row = 6
			col = 0
		elif u.pose >= 0:
			row = u.pose
			if row == 6: col = 1
		elif u == cur: row = int(t * 6) % 4
		elif u.hp < u.mhp * 0.25: row = 1
		draw_texture_rect_region(u.tex, Rect2(p + Vector2(-16, -30), Vector2(32, 32)), Rect2(col * 16, row * 16, 16, 16), m)
		if u.guard: draw_arc(p + Vector2(-2, -14), 19, PI * 0.7, PI * 1.3, 12, Color(0.6, 0.85, 1.0, 0.8), 2)
	elif u.fw == 0:
		var is_char: bool = DB.ENEMIES[u.id].has("char")
		var s := 3 if is_char or DB.ENEMIES[u.id].has("elite") else 2
		var row := int(t * 5 + u.pos.x) % 4 if u.broken == 0 else 0
		if is_char and u.atk_t >= 0: row = 4
		draw_texture_rect_region(u.tex, Rect2(p + Vector2(-8 * s, -15 * s), Vector2(16, 16) * s), Rect2(48, row * 16, 16, 16), m)
	else:
		var tx: Texture2D = u.tex
		var fr := int(t * 6)
		if u.atk_t >= 0:
			var ap := "Actor/Boss/%s/Attack" % DB.ENEMIES[u.id].boss
			if ResourceLoader.exists("res://assets/%s.png" % ap):
				tx = DB.tex(ap)
				fr = int(u.atk_t / 0.8 * (tx.get_width() / u.fw))
		var n: int = tx.get_width() / u.fw
		var sz := Vector2(u.fw, tx.get_height())
		draw_texture_rect_region(tx, Rect2(p + Vector2(-sz.x, -sz.y * 2 + 8), sz * 2), Rect2((fr % n) * u.fw, 0, sz.x, sz.y), m)
## 보여 줄 상태: 해로운 것 먼저
func _st_list(u: Dictionary) -> Array:
	var l: Array = u.st.keys().filter(func(s): return s != "charge" and u.st[s] <= 50)
	return l.filter(func(s): return s in DB.BAD) + l.filter(func(s): return not s in DB.BAD)

## 몸 옆에는 이름만 네 칸까지, 넘치면 +. 남은 차례는 _draw_turns 의 띠에 나온다
## 아군은 몸 오른쪽, 작은 적은 머리 위(우두머리 곁이면 몸 오른쪽), 큰 우두머리는 약점 칸 옆
func _draw_status(u: Dictionary) -> void:
	var l := _st_list(u)
	if l.is_empty() or (u.side == 1 and u.fw == 0 and targets.size() == 1 and u in targets): return
	var x0: float = u.pos.x + 17
	var y: float = u.pos.y - 27
	var per := 2
	var dy := 11
	if u.side == 1:
		x0 = roundf(clampf(u.pos.x - 21, 2, 434))
		y = u.pos.y - _height(u) - 13
		dy = -11
		if u.fw > 0:
			x0 = roundf(u.pos.x + (17 + u.weak.size() * 13) / 2.0 + 3)
			per = 3 if alive(1).size() > 1 else 4
			y = u.pos.y + 4
			dy = 11
		elif u.pos.x > 200 and alive(1).any(func(x): return x.fw > 0):      # 머리 위는 예고 상자와 겹친다
			x0 = u.pos.x + 19
			y = u.pos.y - 24
			dy = 11
		elif targets.size() == 1 and targets[0].side == 1:      # 옆 적의 이름표에 가리면 비켜난다
			var lb := _label(targets[0]).grow(2)
			var w := mini(l.size(), per) * 22
			var top := y - (11 if l.size() > per else 0)
			if lb.intersects(Rect2(x0 - 1, top, w, y + 10 - top)):
				x0 = lb.end.x + 1 if u.pos.x > targets[0].pos.x else lb.position.x - w
	for i in mini(l.size(), per * 2):
		var more: bool = i == per * 2 - 1 and l.size() > per * 2
		var p := Vector2(x0 + (i % per) * 22, y + (i / per) * dy)
		draw_rect(Rect2(p - Vector2(1, 0), Vector2(20, 10)), Color(0.05, 0.04, 0.09, 0.88))
		UI.text(self, p - Vector2(1, 0), "+" if more else DB.STATUS[l[i]][0], UI.INK if more else DB.STATUS[l[i]][1], 1, 20, UI.small())

## 남은 차례: 명령을 고르는 동료, 또는 지금 고른 대상
func _draw_turns() -> void:
	var mode: String = menu.get("mode", "")
	var u = cur if mode == "cmd" else (menu.t[0] if mode == "target" and menu.t.size() == 1 else null)
	if u == null: return
	var l := _st_list(u)
	if l.is_empty(): return
	var r := Rect2(90, 0, 134, 0) if mode == "cmd" else Rect2(2, 0, 222, 0)
	var x := r.position.x + 56
	var rows := [[]]
	for s in l:
		var w := UI.width(DB.STATUS[s][0], UI.small()) + UI.width(str(u.st[s]), UI.small()) + 9
		if x + w > r.end.x - 2:
			rows.append([])
			x = r.position.x + 6
		rows[-1].append([x, s])
		x += w
	r.size.y = rows.size() * 11 + 4
	r.position.y = (229 if mode == "cmd" else 199) - r.size.y
	draw_rect(r, Color(0.05, 0.04, 0.09, 0.9))
	UI.text(self, r.position + Vector2(5, 2), "남은 차례", UI.DIM.lightened(0.3), 0, 0, UI.small())
	for k in rows.size():
		for q in rows[k]:
			var nm: String = DB.STATUS[q[1]][0]
			UI.text(self, Vector2(q[0], r.position.y + 2 + k * 11), nm, DB.STATUS[q[1]][1], 0, 0, UI.small())
			UI.text(self, Vector2(q[0] + UI.width(nm, UI.small()) + 2, r.position.y + 2 + k * 11), str(u.st[q[1]]), UI.INK, 0, 0, UI.small())

## 다음에 올 큰 행동을 우두머리 옆에 계속 띄운다. 무엇이 오고 어떻게 막는지
func _draw_plans() -> bool:
	for u in units:
		if not (u.side == 1 and u.hp > 0 and _winding(u)): continue
		var a := "힘 모으기"
		var b := "방어하면 피해 절반"
		if not u.plan.is_empty():
			var sig: Dictionary = DB.SIG[u.id]
			a = DB.SKILLS[sig.sk].name
			b = sig.hint % [u.plan.n, sig.need] if sig.get("need", 1) > 1 else sig.hint
			var t = _plan_target(u)
			if t != null:
				a += " ▶ " + t.name
				var r := _box(t).grow(2)
				UI.bracket(self, r, Color("ff8a3c"))
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var w: float = maxf(UI.width(a, UI.bold()), UI.width(b, UI.small())) + 30
		var x: float = clampf(u.pos.x + 78, 2, 478 - w)
		var red := Color("ff5a48").lerp(Color("ffb07a"), pulse)
		draw_rect(Rect2(x - 1, 28, w + 2, 27), red)
		draw_rect(Rect2(x, 29, w, 25), Color("1c0f18"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1, 40), Vector2(x - 1, 50), Vector2(x - 9, 52)]), red)
		draw_circle(Vector2(x + 12, 41), 8, red)
		UI.text(self, Vector2(x + 4, 36), "!", Color("1c0f18"), 1, 16, UI.bold(), false)
		UI.text(self, Vector2(x + 24, 31), a, Color("ffd9b0"), 0, 0, UI.bold())
		UI.text(self, Vector2(x + 24, 43), b, UI.INK, 0, 0, UI.small())
		return true
	return false

func _draw_enemy_info(u: Dictionary) -> void:
	var n: int = u.weak.size()
	var w := 17 + n * 13
	var x := roundf(clampf(u.pos.x - w / 2.0, 2, 478 - w))
	var y := roundf(u.pos.y + 5)
	UI.bar(self, Rect2(x + 1, y + 1, w - 3, 3), u.dhp / u.mhp, UI.hp_col(float(u.hp) / u.mhp))
	UI.shield(self, Vector2(x, y + 7), u.sh, u.broken > 0)
	for i in n: UI.elem(self, u.weak[i], Vector2(x + 17 + i * 13, y + 7), u.weak[i] in G.known_weak.get(u.id, []))

## 화면에서 이 전투원이 차지하는 네모
func _box(u: Dictionary) -> Rect2:
	var p: Vector2 = (u.pos + u.off).round()
	if u.side == 0: return Rect2(p + Vector2(-17 + _step_x(u), -32), Vector2(34, 36))
	var h := _height(u)
	p.y -= u.lift
	var w: float = 40.0 if u.fw == 0 else minf(150, u.fw * 2 + 6)
	return Rect2(p + Vector2(-w / 2, -h), Vector2(w, h + 4))

## 차례가 온 아군은 한 걸음 앞으로 나선다
func _step_x(u: Dictionary) -> float: return -20.0 if u == cur and u.side == 0 and menu.size() > 0 else 0.0

## 고른 대상의 이름표 자리
func _label(u: Dictionary, pulse := 0.0) -> Rect2:
	var r := _box(u).grow(1 + pulse)
	r.position.y = maxf(r.position.y, 40)
	var w := UI.width(u.name, UI.bold()) + 14
	var top := 57 if u.side == 1 and u.fw == 0 and units.any(func(x): return x.hp > 0 and _winding(x)) else 27      # 예고 상자 아래로
	return Rect2(roundf(clampf(r.get_center().x - w / 2, 2, 478 - w)), maxf(r.position.y - 25, top), w, 15)

func _draw_targets() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var pulse := roundf(absf(sin(t * 5.0)) * 2.0)
	for u in aim:
		if u.hp > 0: UI.bracket(self, _box(u).grow(1), Color("ff5a48"))
	if menu.get("mode", "") != "target": return
	for u in targets:
		var col := UI.GOLD if u.side == 1 else UI.GREEN
		var r := _box(u).grow(1 + pulse)
		r.position.y = maxf(r.position.y, 40)
		UI.bracket(self, r, col)
		if targets.size() > 1: continue      # 전체 대상은 창에 '적 전체'라고 나온다
		# 이름표와 큰 화살표
		var nm: String = u.name
		var cx := r.get_center().x
		var lb := _label(u, pulse)
		var w := lb.size.x
		var y := lb.position.y
		var x := lb.position.x
		draw_rect(Rect2(x, y, w, 15), Color("120d1c"))
		draw_rect(Rect2(x + 1, y + 1, w - 2, 13), col)
		UI.text(self, Vector2(x, y + 3), nm, Color("1a1420"), 1, w, UI.bold(), false)
		var ay := y + 15
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, ay), Vector2(cx + 7, ay), Vector2(cx, ay + 8)]), Color("120d1c"))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 5, ay), Vector2(cx + 5, ay), Vector2(cx, ay + 6)]), col)

func _known(e: String, us: Array) -> bool:
	return e != "" and us.any(func(x): return x.side == 1 and x.hp > 0 and e in x.weak and e in G.known_weak.get(x.id, []))
## 이 속성이 약점이 아님을 이미 아는가: 시험해 봤거나, 약점을 모두 알아냈거나
func _known_not(e: String, x: Dictionary) -> bool:
	var kn: Array = G.known_weak.get(x.id, [])
	return not e in x.weak and ("!" + e in kn or x.weak.all(func(w): return w in kn))
func _draw_order() -> void:
	var x := 6
	var seq: Array = ([cur] if cur != null else []) + order
	var cnt := 0
	for u in seq + next_order: if u.hp > 0: cnt += 1
	if cnt == 0: return
	draw_rect(Rect2(2, 2, minf(476, 40 + cnt * 21 + 10), 24), Color(0.05, 0.04, 0.09, 0.72))
	UI.text(self, Vector2(6, 9), "순서", UI.GOLD, 0, 0, UI.small())
	x += 28
	for i in seq.size() + 1 + next_order.size():
		if x > 440: break
		if i == seq.size():
			draw_rect(Rect2(x + 1, 6, 1, 16), UI.DIM)
			x += 5
			continue
		var u = seq[i] if i < seq.size() else next_order[i - seq.size() - 1]
		if u.hp <= 0: continue
		var r := Rect2(x, 4, 20, 20)
		draw_rect(r, Color("0c0a14"))
		draw_rect(r.grow(-1), Color("3c5a86") if u.side == 0 else Color("7d3440"))
		if i == 0 and cur != null: draw_rect(r.grow(-0.5), UI.GOLD, false, 1)
		if menu.get("mode", "") == "target" and u in targets and i < seq.size() + 1 + next_order.size():
			draw_rect(r.grow(0.5), Color.WHITE if int(Time.get_ticks_msec() / 160) % 2 == 0 else UI.GOLD, false, 2)
		var a := 1.0 if i < seq.size() else 0.55
		if u.side == 1 and u.fw > 0:
			var ft: Texture2D = DB.tex("Actor/Boss/%s/Faceset" % DB.ENEMIES[u.id].boss)
			draw_texture_rect(ft, r.grow(-1), false, Color(1, 1, 1, a))
		else: draw_texture_rect_region(u.tex, Rect2(x + 2, 6, 16, 16), Rect2(0, 0, 16, 16), Color(1, 1, 1, a))
		x += 21

## 키를 받을 수 있게 되면 창 구석에 뜨는 ▼
func _draw_ready(p: Vector2) -> void:
	if not menu.get("ready", false): return
	p.y += roundf(sin(Time.get_ticks_msec() * 0.007) * 1.5)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(4, 0), p + Vector2(0, 5)]), UI.GOLD)

func _draw_panels() -> void:
	# 아군 상태
	var ps := units.filter(func(u): return u.side == 0)
	var top_y := 201 + (4 - ps.size()) * 15
	# 머리글: 어느 칸이 무엇인지
	draw_rect(Rect2(262, top_y - 11, 194, 12), Color(0.05, 0.04, 0.09, 0.82))
	UI.text(self, Vector2(266, top_y - 11), "체력", UI.GREEN, 2, 66, UI.small())
	UI.text(self, Vector2(340, top_y - 11), "기력", UI.BLUE, 2, 46, UI.small())
	UI.text(self, Vector2(393, top_y - 11), "불씨", UI.GOLD, 0, 0, UI.small())
	UI.panel(self, Rect2(226, top_y, 252, 268 - top_y))
	for i in ps.size():
		var u: Dictionary = ps[i]
		var y := top_y + 4 + i * 15 + (1 if i == 0 else 0)
		if u == cur: draw_rect(Rect2(229, y, 246, 14), Color(1, 0.75, 0.35, 0.16))
		UI.text(self, Vector2(234, y + 1), u.name, UI.INK if u.hp > 0 else UI.RED, 0, 0, UI.bold())
		UI.bar(self, Rect2(266, y + 10, 66, 2), u.hp / float(u.mhp), UI.hp_col(float(u.hp) / u.mhp), u.dhp / u.mhp)
		UI.text(self, Vector2(266, y + 1), "%d/%d" % [u.hp, u.mhp], UI.INK, 2, 66, UI.small())
		UI.bar(self, Rect2(340, y + 10, 46, 2), u.mp / float(u.mmp), Color("6aa8f0"))
		UI.text(self, Vector2(340, y + 1), str(u.mp), Color("bcd8ff"), 2, 46, UI.small())
		var bo: int = menu.get("boost", 0) if u == cur else 0
		for k in 5:
			var c := Vector2(397 + k * 11, y + 7)
			var lit: bool = k < u.bp
			draw_circle(c, 4, Color("0c0a14"))
			draw_circle(c, 3, (Color("ff6a3c") if k >= u.bp - bo else Color("ffc45a")) if lit else Color("3a3148"))
			if lit: draw_circle(c + Vector2(-1, -1), 1, Color("fff3c8"))
	var mode: String = menu.get("mode", "")
	match mode:
		"cmd":
			UI.panel(self, Rect2(2, 178, 86, 90))
			var u: Dictionary = menu.u
			UI.text(self, Vector2(12, 183), u.name, UI.GOLD, 0, 0, UI.bold())
			for i in 5:
				var y := 197 + i * 14
				if i == menu.i: UI.cursor(self, Rect2(6, y - 1, 78, 14))
				UI.text(self, Vector2(16, y), menu.cmds[i], UI.DIM if i == 4 and boss else UI.INK)
			if menu.boost > 0: UI.text(self, Vector2(56, 183), "x%d" % (menu.boost + 1), Color("ff8a4c"), 0, 0, UI.bold())
			UI.panel(self, Rect2(90, 230, 134, 38))
			var hd: String = ["무기로 적 하나를 공격", "기력을 써서 기술 사용", "가방의 도구 사용", "피해 절반 · 기력 회복", "전투에서 달아나기"][menu.i]
			if menu.boost > 0 and menu.i < 2: hd = "불씨 %d개로 더 강하게!" % menu.boost
			UI.text(self, Vector2(97, 236), hd, Color("ffb07a") if menu.boost > 0 and menu.i < 2 else UI.INK, 0, 0, UI.small())
			UI.keyhint(self, Vector2(96, 251), [["◀▶", "불씨 강화"], ["Z", "결정"]])
		"skill", "item":
			UI.panel(self, Rect2(2, 172, 222, 96))
			var l: Array = menu.list
			var top: int = maxi(0, menu.i / 2 - 3)
			for i in range(top * 2, mini(l.size(), top * 2 + 10)):
				var x := 8 + (i % 2) * 106
				var y := 177 + (i / 2 - top) * 14
				if i == menu.i: UI.cursor(self, Rect2(x, y - 1, 104, 14))
				if mode == "skill":
					var s: Dictionary = DB.SKILLS[l[i]]
					var sealed := _sealed(menu.u, l[i])
					var ok: bool = menu.u.mp >= s.mp and not sealed
					if s.kind in ["phys", "mag"]: draw_rect(Rect2(x + 4, y + 3, 5, 6), DB.ELEM_COL[_elem(menu.u, s)])
					elif s.kind == "heal": draw_rect(Rect2(x + 4, y + 3, 5, 6), UI.GREEN)
					else: draw_rect(Rect2(x + 4, y + 3, 5, 6), UI.BLUE)
					UI.text(self, Vector2(x + 12, y), s.name, UI.INK if ok else UI.DIM)
					UI.text(self, Vector2(x + 60, y + 1), "봉인" if sealed else str(s.mp), UI.RED if sealed else (UI.BLUE if ok else UI.DIM), 2, 41, UI.small())
					if not sealed and s.kind in ["phys", "mag"] and _known(_elem(menu.u, s), alive(1)):
						draw_colored_polygon(PackedVector2Array([Vector2(x + 79, y + 10), Vector2(x + 87, y + 10), Vector2(x + 83, y + 3)]), UI.GREEN)
				else:
					UI.icon(self, DB.ITEMS[l[i]].icon, Rect2(x + 3, y - 1, 14, 14))
					UI.text(self, Vector2(x + 19, y), DB.ITEMS[l[i]].name)
					UI.text(self, Vector2(x + 60, y + 1), "x%d" % G.items.get(l[i], 0), UI.GOLD, 2, 41, UI.small())
			draw_rect(Rect2(8, 248, 210, 1), UI.LINE_D)
			var ds: String = DB.SKILLS[l[menu.i]].desc if mode == "skill" else DB.ITEMS[l[menu.i]].desc
			var ln := UI.wrap(ds, 208, UI.small())
			for k in mini(2, ln.size()): UI.text(self, Vector2(9, (252 if ln.size() == 1 else 249) + k * 9), ln[k], UI.DIM.lightened(0.3), 0, 0, UI.small())
		"target":
			UI.panel(self, Rect2(2, 200, 222, 68))
			var a: Dictionary = menu.act
			var nm: String = DB.SKILLS[a.sk].name if a.has("sk") else DB.ITEMS[a.item].name
			UI.text(self, Vector2(12, 206), nm, UI.GOLD, 0, 0, UI.bold())
			var tn: String = menu.t[0].name if menu.t.size() == 1 else ("적 전체" if menu.t[0].side == 1 else "아군 전체")
			UI.text(self, Vector2(12, 222), "▶ " + tn)
			if menu.t[0].side == 1:
				var e: String = _elem(menu.u, DB.SKILLS[a.sk]) if a.has("sk") else DB.ITEMS[a.item].get("elem", "")
				if e != "":
					UI.elem(self, e, Vector2(200, 206))
					var up: Array = menu.t.filter(func(x): return x.broken == 0)      # 무너진 적은 깎을 방패가 없다
					if up.is_empty(): UI.text(self, Vector2(12, 237), "무너진 상태! 피해가 크다", UI.GOLD, 0, 0, UI.small())
					elif _known(e, up): UI.text(self, Vector2(12, 237), "약점이다! 방패가 깎인다" if up.size() == menu.t.size() and up.all(func(x): return _known(e, [x])) else "약점인 적이 있다! 방패가 깎인다", UI.GREEN, 0, 0, UI.small())
					elif menu.t.all(func(x): return _known_not(e, x)): UI.text(self, Vector2(12, 237), DB.ELEM_NAME[e] + " 공격 · 약점이 아니다", UI.RED, 0, 0, UI.small())
					else: UI.text(self, Vector2(12, 237), DB.ELEM_NAME[e] + " 공격 · 약점인지 아직 모른다", UI.DIM, 0, 0, UI.small())
			elif menu.t.size() == 1: UI.text(self, Vector2(12, 237), "체력 %d/%d   기력 %d/%d" % [menu.t[0].hp, menu.t[0].mhp, menu.t[0].mp, menu.t[0].mmp], UI.GREEN, 0, 0, UI.small())
			UI.keyhint(self, Vector2(11, 251), ([["◀▶", "대상 바꾸기"]] if menu.t.size() == 1 else []) + [["Z", "결정"], ["X", "취소"]])
		"reward":
			var dr: Dictionary = reward.drops
			UI.panel(self, Rect2(140, 60, 200, 92))
			UI.text(self, Vector2(140, 66), "승리!", UI.GOLD, 1, 200, UI.big())
			UI.text(self, Vector2(160, 88), "경험치")
			UI.text(self, Vector2(160, 88), "+%d" % reward.exp, UI.INK, 2, 160)
			UI.text(self, Vector2(160, 103), "금화")
			UI.text(self, Vector2(160, 103), "+%d" % reward.gold, UI.GOLD, 2, 160)
			var names := []
			for i in dr: names.append("%s x%d" % [DB.ITEMS[i].name, dr[i]])
			UI.text(self, Vector2(140, 124), ", ".join(names) if names.size() else "얻은 물건 없음", UI.GREEN if names.size() else UI.DIM, 1, 200)
			_draw_ready(Vector2(328, 142))
		"level":
			var h := 28
			for r in menu.rows: h += 31 + r.skills.size() * 12
			var y := maxi(2, 100 - h / 2)
			UI.panel(self, Rect2(70, y, 340, h), 0.97)
			UI.text(self, Vector2(70, y + 6), "레벨 상승!", UI.GOLD, 1, 340, UI.big())
			_draw_ready(Vector2(398, y + h - 10))
			y += 27
			for r in menu.rows:
				UI.text(self, Vector2(82, y), r.name, UI.INK, 0, 0, UI.bold())
				UI.text(self, Vector2(120, y), r.lv, UI.GOLD, 0, 0, UI.bold())
				UI.text(self, Vector2(82, y + 14), r.gain, UI.DIM.lightened(0.3), 0, 0, UI.small())
				for i in r.skills.size(): UI.text(self, Vector2(82, y + 26 + i * 12), r.skills[i], UI.GREEN, 0, 0, UI.small())
				y += 31 + r.skills.size() * 12
