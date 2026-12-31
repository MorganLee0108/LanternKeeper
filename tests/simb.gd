class_name SimBattle
extends Battle
## 균형 시험용 전투: 봇의 성향(pol)을 바꾸고 횟수를 센다
## pol.novice: 약점을 모르고 시작해 맞혀서 알아내고, 체력 35% 아래에서만 회복, 불씨는 가끔, 예고를 거의 안 본다
var pol := {}
var know := {}
var use := {}
var eacts := {}
var eturn := 0
var brk := 0
var plans := 0
var cut := 0
var mism := 0
var cmp := 0
var maxsig := 0.0
var low := 1.0      # 전투 중 파티 평균 체력의 최저점
var dmgby := {}
var _src := "regen"      # 지금 회복이 어디서 왔는가: 기술이나 도구의 이름, regen 은 재생

## pol.tune = [체력, 공격] : 우두머리 수치를 곱해 본다
func setup(m, troop: Array, opt := {}) -> void:
	super(m, troop, opt)
	if pol.has("tune"):
		for u in units: if u.side == 1:
			u.hp = roundi(u.hp * (pol.tune[0] if u.id == troop[0] else 1.0))
			u.mhp = u.hp
			for k in ["atk", "mag"]: u[k] = roundi(u[k] * pol.tune[1])

## 손잡이(값=배수). hp·atk·sh: 우두머리의 체력·공격·방패, 회복 기술이나 도구의 이름(heal, warm_light, feast ...): 그 회복량
func _add_enemy(id: String, mul: Array) -> Dictionary:
	var u := super(id, mul)
	var e: Dictionary = DB.ENEMIES[id]
	if not (e.has("boss") or e.has("char") or e.has("elite")): return u
	u.hp = roundi(u.hp * pol.get("hp", 1.0))
	u.mhp = u.hp
	u.dhp = float(u.hp)
	for k in ["atk", "mag"]: u[k] = roundi(u[k] * pol.get("atk", 1.0))
	for k in ["sh", "msh"]: u[k] = roundi(u[k] * pol.get("sh", 1.0))
	return u

## aoe·one: 적의 전체 공격과 한 명 공격의 세기, late·early: 우두머리 체력이 35% 아래일 때와 그 전의 세기
func _raw(u: Dictionary, t: Dictionary, sk: Dictionary, boost: int) -> float:
	var v := super(u, t, sk, boost)
	if u.side == 0: return v
	return v * pol.get("aoe" if sk.tgt == "all" else "one", 1.0) * pol.get("late" if u.hp < u.mhp * 0.35 else "early", 1.0)

func _heal(t: Dictionary, n: int) -> void:
	super(t, roundi(n * (pol.get(_src, 1.0) if t.side == 0 else 1.0)))

func _order(roll := true) -> Array:
	var a := super(roll)
	if roll and rnd > 1:
		var pre := next_order.filter(func(u): return u in a)
		cmp += 1
		if pre != a.filter(func(u): return u in pre): mism += 1
	return a

func _learn(t: Dictionary, e: String) -> void:
	if e != "": know[t.id + e] = true

func _break(t: Dictionary) -> void:
	brk += 1
	await super(t)

func _telegraph(u: Dictionary, sig: Dictionary) -> void:
	plans += 1
	await super(u, sig)

func _interrupt(t: Dictionary, e: String) -> void:
	var had: bool = not t.plan.is_empty()
	await super(t, e)
	if had and t.plan.is_empty(): cut += 1

func exec(u: Dictionary, act: Dictionary) -> void:
	var k: String = "plan" if act.has("plan") else act.get("sk", "item:" + str(act.get("item", "")))
	if u.side == 1: eturn += 1
	var d := eacts if u.side == 1 else use
	var key: String = k if u.side == 1 else u.id + "." + k
	d[key] = d.get(key, 0) + 1
	var before: int = stats.dmg
	var hp := units.map(func(x): return x.hp)
	_src = act.get("item", act.get("sk", ""))
	await super(u, act)
	_src = "regen"
	var hs := units.filter(func(x): return x.side == 0)
	low = minf(low, hs.reduce(func(s, x): return s + float(x.hp) / x.mhp, 0.0) / hs.size())
	if u.side == 0: dmgby[u.id] = dmgby.get(u.id, 0) + stats.dmg - before
	elif k.begins_with("s_") or k == "e_heavy":
		for i in hp.size(): if units[i].side == 0: maxsig = maxf(maxsig, float(hp[i] - units[i].hp) / units[i].mhp)

func auto_act(u: Dictionary) -> Dictionary:
	if pol.has("novice"): return _novice(u)
	var al := alive(0)
	var en := alive(1)
	if pol.has("taunt") and u.h.skills.has("guard_stance") and u.mp >= 4 and not u.st.has("taunt") and al.all(func(x): return x.hp > x.mhp * 0.45): return {"sk": "guard_stance", "t": [u]}
	if pol.has("noguard"):
		var a := super(u)
		if a.get("sk", "") != "guard": return a
		return {"sk": "attack", "t": [en[0]], "boost": 0}
	return super(u)

func _novice(u: Dictionary) -> Dictionary:
	var al := alive(0)
	var en := alive(1)
	for x in units: if x.side == 0 and x.hp <= 0:
		if u.h.skills.has("revive") and u.mp >= 18 and not _sealed(u, "revive"): return {"sk": "revive", "t": [x]}
		if G.has_item("revive_i"): return {"item": "revive_i", "t": [x]}
	var low := al.filter(func(x): return x.hp < x.mhp * 0.35)
	if low.size() > 0:
		for s in ["heal", "warm_light"]: if u.h.skills.has(s) and u.mp >= DB.SKILLS[s].mp and not _sealed(u, s): return {"sk": s, "t": [low[0]]}
		for i in ["feast", "dumpling", "rice"]: if G.has_item(i): return {"item": i, "t": [low[0]]}
	# 예고를 읽고 방어하는 것은 네 번에 한 번
	if _threat(u) and randf() < 0.25: return {"sk": "guard"}
	var l: Array = ["attack"] + u.h.skills.filter(func(s): return DB.SKILLS[s].kind in ["phys", "mag"] and u.mp >= DB.SKILLS[s].mp and not _sealed(u, s))
	var t: Dictionary = en.pick_random()
	var good: Array = l.filter(func(s): return know.has(t.id + _elem(u, DB.SKILLS[s])))
	var s: String = (good if good.size() > 0 and randf() < 0.7 else l).pick_random()
	return {"sk": s, "t": en if DB.SKILLS[s].tgt == "all" else [t], "boost": randi_range(1, mini(3, u.bp)) if u.bp > 0 and randf() < 0.3 else 0}