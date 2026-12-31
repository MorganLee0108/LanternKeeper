extends RefCounted
## 균형 시험. --test-sim boss <난이도> <횟수> [우두머리 id...] | novice <난이도> <횟수> [id...] | skills | order
var main
var eq := {}      # eq=haesol:ac_vigil 처럼 장신구를 바꿔 끼워 잰다
const WP := {"haesol": "sw", "duri": "cl", "yeonhwa": "st", "gangmu": "sp"}
const H4 := ["haesol", "duri", "yeonhwa", "gangmu"]
# [적, 레벨, 동료 수, 장비 단계]. 레벨은 --test-story 의 진행 기록에 맞췄다
const BOSS := [["b_racoon", 6, 2, 2], ["b_bamboo", 8, 2, 2], ["b_cyclop", 11, 3, 3], ["reptile", 12, 3, 3], ["b_gangmu", 14, 3, 4], ["bear", 15, 4, 4], ["b_ice", 16, 4, 4], ["b_redsam", 19, 4, 4], ["b_mask", 20, 4, 5], ["b_tengu", 22, 4, 5], ["b_mumyeong", 23, 4, 5], ["b_flame", 24, 4, 5]]

func party(ids: Array, lv: int, t: int) -> void:
	G.new_game()
	G.party = []
	for id in ids:
		var h: Dictionary = G.make_hero(id, lv)
		h.eq[0] = WP[id] + str(clampi(mini(t, 5) - (2 if id == "gangmu" else 0), 1, 5))
		h.eq[1] = "ar" + str(mini(t, 5))
		if lv >= 20 and id == "yeonhwa": h.eq[0] = "st6"
		if lv >= 22 and id == "haesol": h.eq[0] = "sw6"
		if lv >= 12: h.eq[2] = {"haesol": "ac_luck", "duri": "ac_spd", "yeonhwa": "ac_mag", "gangmu": "ac_atk" if lv < 21 else "ac_wind"}[id]
		if eq.has(id): h.eq[2] = eq[id]
		h.hp = G.stat(h, "hp")
		h.mp = G.stat(h, "mp")
		G.party.append(h)
	# 가방은 tests/ckpt 에 기록된 실제 진행에 맞춘다: 사당(레벨 8~9)까지는 주먹밥뿐이다
	G.items = {"rice": 4, "tea": 2, "revive_i": 1} if lv < 9 else ({"dumpling": 5, "tea": 4, "revive_i": 2} if lv < 17 else {"feast": 6, "honey": 3, "revive_i": 3})

func one(c: Array, pol: Dictionary, n: int, tag: String, detail := false) -> void:
	var win := 0
	var v := {"r": 0.0, "hp": 0.0, "mp": 0.0, "dead": 0.0, "plan": 0.0, "cut": 0.0, "brk": 0.0, "mm": 0.0, "low": 0.0, "cc": 0.0}
	var mx := 0.0
	var use := {}
	var ea := {}
	var db := {}
	for k in n:
		party(H4.slice(0, c[2]), c[1], c[3])
		if pol.has("noblood"): for h in G.party: h.skills.erase("blood_oath")
		var b := SimBattle.new()
		b.fast = true
		b.pol = pol
		b.setup(main, [c[0]], {"boss": true, "bless": c[0] == "b_flame"})
		var w := await b.run() == "win"
		if w: win += 1
		v.r += b.rnd; v.low += b.low; v.plan += b.plans; v.cut += b.cut; v.brk += b.brk; v.mm += b.mism; v.cc += b.cmp
		mx = maxf(mx, b.maxsig)
		for x in b.use: use[x] = use.get(x, 0) + b.use[x]
		for x in b.eacts: ea[x] = ea.get(x, 0) + b.eacts[x]
		for x in b.dmgby: db[x] = db.get(x, 0) + b.dmgby[x]
		for u in b.units: if u.side == 0:
			if w: v.hp += float(u.hp) / u.mhp / c[2]
			v.mp += float(u.mp) / u.mmp / c[2]
			if u.hp <= 0: v.dead += 1
		b.free()
	var N := float(n)
	print("%-26s win %3d%%  rounds %4.1f  hp(win) %3d%%  low %3d%%  mp %3d%%  dead %.1f | plan %.1f cut %.1f break %.1f maxhit %d%% ordermiss %d%%" % [tag, roundi(100.0 * win / n), v.r / N, 100 * v.hp / maxi(1, win), 100 * v.low / N, 100 * v.mp / N, v.dead / N, v.plan / N, v.cut / N, v.brk / N, 100 * mx, 100 * v.mm / maxf(1, v.cc)])
	if detail:
		var tot := 0.0
		for x in db: tot += db[x]
		print("    dmg ", ", ".join(db.keys().map(func(x): return "%s %d%%" % [x, 100 * db[x] / tot])))
		for x in use.keys():
			use[x] = snappedf(use[x] / N, 0.1)
			if use[x] < 0.2: use.erase(x)
		for x in ea: ea[x] = snappedf(ea[x] / N, 0.1)
		print("    use ", use)
		print("    foe ", ea)

## 기술 표: 약점이 아닌 우두머리에게 주는 기대 피해. 어떤 공격 기술도 공짜 공격보다 약하면 안 된다(훔치기·모래는 효과가 목적)
func skills(t: Node) -> void:
	for k in DB.SKILLS:
		var n: int = UI.wrap(DB.SKILLS[k].get("desc", ""), 208, UI.small()).size()
		if n > 1: print("두 줄 설명: ", k, " ", DB.SKILLS[k].desc)
	for x in [["b_bamboo", 8, 2], ["b_gangmu", 14, 4], ["b_mask", 20, 5], ["b_mumyeong", 24, 5]]:
		party(H4, x[1], x[2])
		var b := SimBattle.new()
		b.fast = true
		b.setup(main, [x[0]], {})
		var e: Dictionary = b.units[4]
		e.weak = []
		print("== lv %d vs %s" % [x[1], x[0]])
		for u in b.units: if u.side == 0:
			var o := []
			var base := 0.0
			for s in ["attack"] + u.h.skills:
				var sk: Dictionary = DB.SKILLS[s]
				if not sk.kind in ["phys", "mag"]: continue
				var d: float = b._raw(u, e, sk, 0) * sk.get("hits", 1) * (1 + 0.5 * (u.crit + sk.get("crit", 0.0)))
				if s == "attack": base = d
				var ok: bool = d >= base or sk.has("steal") or s == "sand_throw" or sk.tgt == "all" and d * 2 >= base
				if not ok: t.bad("%s lv %d weaker than attack: %d < %d" % [sk.name, x[1], d, base])
				o.append("%s%s %d/%d" % [sk.name, "*" if sk.tgt == "all" else "", d, sk.mp])
			print("  ", u.id, ": ", ", ".join(o))
		b.free()

func run(t: Node, a: Array) -> void:
	main = t.main
	if a[1] == "skills":
		skills(t)
		return
	G.settings.diff = int(a[2])
	var n := int(a[3])
	var ids: Array = a.slice(4).filter(func(x): return x in DB.ENEMIES)
	var pol := {}
	for x in a.slice(4): if x.begins_with("eq="): eq[x.get_slice(":", 0).substr(3)] = x.get_slice(":", 1)
	for x in a.slice(4): if not x in DB.ENEMIES and not x.begins_with("eq="): pol[x.get_slice("=", 0)] = float(x.get_slice("=", 1)) if "=" in x else 1.0      # atk=1.1 처럼 배수를 줄 수 있다
	if a[1] == "tune":
		for c in BOSS: if ids.is_empty() or c[0] in ids:
			for h in [1.0, 1.25, 1.5]: for k in [1.0, 1.2, 1.4, 1.6]:
				var p := pol.duplicate()
				p["tune"] = [h, k]
				await one(c, p, n, "%s hp%.2f atk%.2f" % [c[0], h, k])
		return
	if a[1] == "novice": pol["novice"] = 1
	for c in BOSS: if ids.is_empty() or c[0] in ids: await one(c, pol, n, "%s d%d %s" % [a[1], G.settings.diff, c[0]], "detail" in pol)