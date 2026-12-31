class_name Story
extends RefCounted
## 모든 이벤트와 대사. ev_<이름>(e) 형태로 지도에서 호출된다.

var m   # Main

func _init(main) -> void: m = main

func s(who: String, text: String) -> void: await m.say(who, text)
func f(n: String) -> int: return G.f(n)
func setf(n: String) -> void: G.setf(n)
func obj(t: String) -> void: m.set_objective(t)
func give(id: String, n := 1) -> void: await m.give(id, n)
func tag(id: String) -> void: await m.give_tag(id)
func a(who: String) -> Actor: return m.actor(who)
func w(t: float) -> void: await m.wait(t)
func has_h(id: String) -> bool: return not G.hero(id).is_empty()

## 이야기 단계: 0 시작, 1 출발 후, 2 ch1, 3 ch2, 4 ch3, 5 진실 이후
func stage() -> int:
	if f("truth"): return 5
	if f("ch3_done"): return 4
	if f("ch2_done"): return 3
	if f("ch1_done"): return 2
	if f("depart"): return 1
	return 0

## 등불에서 쉰 뒤의 짧은 동료 대화. 이야기 구간마다 한 번만, 필요한 동료가 있을 때만 (camp1~3 은 본 표시일 뿐이다)
func camp() -> void:
	var n := 0
	if stage() == 2 and has_h("duri"): n = 1
	elif stage() == 3 and f("nadim_after") and has_h("duri") and has_h("yeonhwa"): n = 2
	elif f("truth") and not f("mask_dead") and has_h("duri") and has_h("yeonhwa") and has_h("gangmu"): n = 3
	if n == 0 or f("camp%d" % n): return
	setf("camp%d" % n)
	await w(0.4)
	match n:
		1:
			await s("duri", "있잖아, 한별이는 어떤 애야?")
			await s("haesol", "거짓말을 잘해. 아침마다 나보다 먼저 일어나 놓고, 방금 깼다고 해.")
			await s("duri", "착한 거짓말쟁이네. 도둑 소질 있다.")
			await s("haesol", "...응. 정말 잘 속이거든.")
		2:
			await s("yeonhwa", "내 첫 책 맨 앞장에 '스승님께 드립니다'라고 적혀 있어. 내 글씨로.")
			await s("duri", "좋은 스승님이었나 보네.")
			await s("yeonhwa", "나는 스승이 있었던 적이 없어. ...그래서 빈칸을 세기 시작한 거야.")
			await s("haesol", "그 이름도 찾아요. 같이.")
		3:
			await s("haesol", "...그 하얀 가면, 한별인 것 같아요.")
			await s("duri", "그럼 어떻게 싸워? 못 때리잖아!")
			await s("gangmu", "베는 것이 아니다. 가면만 벗기는 것이다. 내가 앞을 막으마.")
			await s("yeonhwa", "이름을 돌려주려면, 불러 줄 사람이 가까이 가야 해. 그건 해솔밖에 못 해.")
			await s("haesol", "네. 이번에는 제가 깨우러 갈게요.")
	m.autosave()

## 밤이 덮친 뒤의 대등불
func burnt_out() -> void: await s("haesol", "불이 꺼져 있다. 재가 아직 따뜻하다. ...꼭 다시 올게. 이번에는, 아무것도 태우지 않고.")

# ================================================================ 프롤로그
func intro() -> void:
	Snd.music("quiet")
	await m.narrate(["밤이 먼저 있었다.", "사람들은 밤이 두려워 등불을 걸었다.\n등불이 타는 동안에는 안개도, 괴물도 오지 않았다.", "그래서 아무도 묻지 않았다.", "그 불이 무엇을 태우고 있는지."])
	await m.title_card("등불지기", "잊힌 이름의 밤")
	m.load_map("yeoul_home")
	m.world.place(m.world.mark("T") + Vector2(-32, 32), 0)
	var hb: Actor = m.spawn("hanbyeol", m.world.mark("1") + Vector2(8, 0), 1)
	Snd.music("village")
	await m.fade_in(0.8)
	await w(0.3)
	await m.walk(hb, m.world.player.position + Vector2(20, 0))
	m.world.player.dir = 3
	hb.dir = 2
	hb.show_emote(21)
	await s("hanbyeol", "해솔! 아직도 자? 오늘 등불제라고, 등불제!")
	m.dialog.mood("haesol", "smile")
	await s("haesol", "일어나 있었어. 네가 문을 열기 전부터.")
	await s("hanbyeol", "거짓말. 볼에 베개 자국 났는데?")
	await s("hanbyeol", "있잖아, 우리 오늘 하루만 이름패 바꾸자.")
	m.dialog.mood("haesol", "")
	await s("haesol", "이름패를? 그거 함부로 바꾸면 무진 할아버지한테 혼나.")
	await s("hanbyeol", "쌍둥인데 뭐 어때! 아무도 모를걸.\n오늘 하루만 네가 '한별', 내가 '해솔'. 응?")
	m.dialog.mood("haesol", "smile")
	await s("haesol", "...하루만이다?")
	hb.show_emote(27)
	await give("k_tag")
	await s("hanbyeol", "헤헤. 꼭 갖고 있어야 해. 잃어버리면 안 돼.")
	await s("hanbyeol", "아, 무진 할아버지가 불러. 광장 등불 앞으로 오래!\n나 먼저 간다!")
	await m.walk(hb, m.world.mark("1") + Vector2(8, 4))
	m.unspawn(hb)
	Snd.sfx("door")
	obj("광장의 등불 앞에서 무진 할아버지를 만나자.")
	if not G.settings.tut: m.tip("이동 방향키  ·  말 걸기/조사 Z  ·  메뉴 X  ·  달리기 Shift")

func ev_home_shelf(_e) -> void:
	if f("truth"):
		await s("haesol", "맨 아래 칸에 아이 글씨가 있다. '엄마는 은서, 나는 해솔, 얘는 한별.'")
		await s("haesol", "...한별은 이걸 먼저 찾았던 거야. 그래서 밥그릇을 세 개...")
	else: await s("haesol", "등불지기 교본이 꽂혀 있다. 맨 아래 칸은 어째선지 늘 비워 둔다. 왜 그랬더라?")
func ev_home_table(_e) -> void:
	if f("truth"): await s("haesol", "밥그릇이 세 개. 이제는 누구 것인지 안다.")
	elif f("festival"): await s("haesol", "밥그릇이 세 개. ...세 개? 한별과 나, 그리고... 누구 거지?")
	else: await s("haesol", "아침상이다. 한별이 밥그릇을 세 개 꺼내 놓았다. 둘이 사는데 늘 이런다.")
func ev_home_drawer(_e) -> void:
	if not f("home_gold"):
		setf("home_gold")
		await s("haesol", "비상금을 찾았다. 한별이 몰래 모으던 거지만... 나중에 갚자.")
		await m.give_gold(40)
	else: await s("haesol", "어머니의 비녀다. 이제는 누구 것인지 안다." if f("truth") else "여자 어른의 비녀가 하나 들어 있다. 누구 것인지 모르겠다.")

func ev_yeoul_exit(_e) -> void: await s("haesol", "무진 할아버지가 먼저야. 광장 등불 앞에 계실 거야.")
func ev_village_lantern(_e) -> void:
	if f("nightfall"): await s("haesol", "등불이 꺼져 있다. 그런데도 사람들은 서로의 이름을 부르며 버티고 있다.")
	elif stage() == 0: await s("haesol", "여울마을의 등불. 백 년 동안 한 번도 꺼진 적이 없다고 한다.")
	else: await s("haesol", "불꽃이 유난히 따뜻하다. ...그날 이후로 이 따뜻함이 싫어졌다.")

func ev_mujin(_e) -> void:
	if not f("met_mujin"):
		setf("met_mujin")
		await s("mujin", "왔느냐, 한별... 아니, 해솔이로구나.")
		await s("haesol", "(할아버지는 속일 수 없네.)")
		await s("mujin", "오늘 밤 등불에 부을 기름이 모자란다. 남쪽 숲길 끝에 등유 항아리를 두었으니 가져오너라.")
		await s("mujin", "요즘 숲이 뒤숭숭하다. 검은 챙겼느냐? 놈들에게는 저마다 약한 곳이 있다.\n약점을 거듭 때려 방패를 깨면, 한동안 꼼짝 못 할 게다.")
		await s("mujin", "그리고 불씨를 아껴 두었다가 한 번에 태우거라. 등불지기의 싸움은 그런 것이다.")
		await give("rice", 2)
		obj("남쪽 숲길 끝에서 등유 항아리를 찾자.")
	elif not f("got_oil"): await s("mujin", "등유 항아리는 남쪽 숲길 끝, 물가 근처에 있다.")
	elif not f("festival"): await festival()
	elif f("ch3_done") and not f("truth"): await truth()
	elif f("truth"): await s("mujin", "...살아서 돌아오너라. 그 말밖에 할 자격이 없구나.")
	else:
		await s("mujin", ["", "푸른숲의 너구리굴을 지나 사당으로 가거라. 봄의 등불이 거기 있다.", "동쪽 사막에 두 번째 등불이 있다. ...무리하지 말거라.", "북쪽 눈마루에 세 번째 등불이 있다. ...혹시 등불 곁에서 무언가 이상한 것을 보았느냐? 아니다. 됐다.", "", ""][stage()])

func ev_oil(_e) -> void:
	setf("got_oil")
	await give("k_oil")
	await s("haesol", "이거다. 꽤 무겁네.")
	m.world.shake(1, 0.8)
	Snd.sfx("wind")
	await s("voice", "...돌려다오...")
	m.world.player.show_emote(23)
	await s("haesol", "...방금, 누가?")
	obj("등유를 무진 할아버지께 가져가자.")

func festival() -> void:
	await s("mujin", "수고했다. 자, 해가 진다. 모두를 부르마.")
	await m.fade_out(0.8)
	setf("festival")
	G.add_item("k_oil", -1)
	var wd: World = m.world
	wd.refresh_tint()
	var L := wd.mark("L") + Vector2(8, 16)
	wd.place(L + Vector2(-24, 36), 1)
	var hb: Actor = m.spawn("hanbyeol", L + Vector2(28, 36), 1)
	var ex: Array = []
	for i in 4: ex.append(m.spawn(["aunt", "farmer", "granny", "kid"][i], L + Vector2(-50 + i * 34, 62), 1))
	Snd.music("festival")
	await m.fade_in(0.8)
	await s("mujin", "백 년의 밤을 지켜 준 등불이여. 올해도 이름을 바치니, 우리를 비추소서.")
	await s("haesol", "(이름을... 바친다고? 늘 듣던 말인데, 오늘따라 이상하게 들려.)")
	hb.dir = 2
	m.dialog.mood("hanbyeol", "calm")
	await s("hanbyeol", "해솔.")
	await s("haesol", "응?")
	await s("hanbyeol", "우리 엄마 말이야. 어떤 사람이었을 것 같아?")
	await s("haesol", "갑자기 왜? 우린 처음부터 둘이었잖아.")
	hb.show_emote(18, 2.0)
	await s("hanbyeol", "...응. 그렇지. 처음부터.")
	await s("hanbyeol", "내 이름패, 꼭 갖고 있어. 약속.")
	Snd.music("", 0.4)
	await w(0.4)
	Snd.sfx("strange")
	wd.shake(2, 1.0)
	await m.flash(Color(1, 0.75, 0.4), 1.2)
	m.unspawn(hb)
	await w(0.8)
	wd.player.dir = 3
	wd.player.show_emote(21)
	m.dialog.mood("haesol", "sad")
	await s("haesol", "...한별? 한별아! 어디 갔어?")
	ex[0].face(wd.player.position)
	await s("aunt", "해솔아, 왜 그러니? 누구를 찾아?")
	await s("haesol", "한별이요! 방금까지 제 옆에 있었잖아요!")
	ex[1].face(wd.player.position)
	await s("farmer", "한별? 그게 누구냐?")
	Snd.music("sad")
	await s("haesol", "...장난치지 마세요. 제 쌍둥이잖아요. 같이 자랐잖아요!")
	ex[2].face(wd.player.position)
	await s("granny", "얘야, 너는 어릴 때부터 혼자였단다.")
	wd.player.show_emote(16, 2.0)
	await s("haesol", "(손에 쥔 나무패가 뜨겁다. '한별'. 분명히 새겨져 있다.)")
	await s("haesol", "(나만 기억하고 있어.)")
	await m.fade_out(1.0)
	for x in ex: m.unspawn(x)
	await m.narrate(["그날 밤, 여울마을에서 한 사람이 사라졌다.", "처음부터 없었던 것처럼."])
	setf("depart")
	wd.refresh_tint()
	wd.refresh()
	wd.place(L + Vector2(-8, 36), 1)
	await m.fade_in(0.8)
	await s("mujin", "...그 이름을 기억한다고 했느냐.")
	await s("haesol", "할아버지는 아시는 거죠? 한별이 어디로 갔는지!")
	await s("mujin", "...네 개의 대등불이 흔들리고 있다. 등불이 약해지면 안개가 사람을 데려가지.")
	await s("mujin", "숲, 사막, 설원, 화산. 네 곳의 불을 다시 밝히면... 길이 보일지도 모른다.")
	m.dialog.mood("haesol", "")
	await s("haesol", "그럼 제가 갈게요. 한별을 찾을 거예요.")
	await s("mujin", "길잡이등을 가져가거라. 안개 속에서도 꺼지지 않는다.")
	await give("k_lamp")
	await give("tea", 2)
	await s("mujin", "해솔아. ...미안하구나.")
	await s("haesol", "(왜 할아버지가 사과하시는 거지?)")
	Snd.music("village")
	obj("숲길 남쪽 푸른숲에서 숲의 대등불을 찾자.")
	m.tip("등불(♨)을 조사하면 회복 · 저장 · 이동을 할 수 있다")

func ev_road_deny(_e) -> void: await s("haesol", "더 가면 푸른숲이야. 지금은 등유부터 찾자.")

# ---------------------------------------------------------------- 마을 사람
func ev_shop_yeoul(_e) -> void:
	await s("merchant", "어서 와! 없는 것 빼고 다 있는 만복이네야." if not f("nightfall") else "밤이 길어져도 장사는 해야지. 자, 골라 봐.")
	await m.shop("yeoul")
func ev_smith(_e) -> void:
	if stage() == 0: await s("smith", "검은 휘두르는 게 아니라 맡기는 거다. 약한 곳을 찾으면 검이 알아서 들어가지.")
	elif f("nightfall"): await s("smith", "이름을 새겨 달라는 사람이 부쩍 늘었어. 문패에, 숟가락에, 신발에까지. 잊히기 싫은 게지.")
	elif stage() < 3: await s("smith", "불가마 산에 진짜 장인이 산다더라. 칼 안 만드는 대장장이였다는데... 응? 이름이 뭐였지?")
	else: await s("smith", "창고에서 똑같이 생긴 검이 두 자루 나왔다. 하나는 네 건데, 하나는... 내가 왜 두 자루를 만들었지?")
func ev_granny(_e) -> void:
	if stage() == 0:
		await s("granny", "허리야... 이름이 가물가물한 게 나이 탓인지, 안개 탓인지.")
		return
	if f("q_herb_done"):
		await s("granny", "현이... 그래, 뱃사공 현이. 노래를 참 못했지. 그런데도 다들 그 배만 탔어.")
		return
	if not f("q_herb"):
		await s("granny", "해솔아, 숲에 가거든 달맞이 약초 세 포기만 구해다 주련? 하얀 꽃이 핀단다.")
		await s("granny", "그걸 달여 마시면 잊은 게 떠오른다더구나. 꼭 떠올려야 할 사람이 있는 것 같아서...")
		await m.quest("herb")
	elif G.has_item("k_herb", 3):
		G.add_item("k_herb", -3)
		await s("granny", "오오, 이 향기... 아. 아아...")
		await s("granny", "현이. 우리 오라비 이름이 현이였어. 강가에서 배를 젓던. 어떻게 이걸 잊고 살았을까.")
		await s("granny", "벽장에서 이게 나왔단다. 네가 가져가렴. 잊지 않을 사람이 갖고 있어야지.")
		await tag("hyeon")
		await give("antidote", 3)
		await m.quest_done("herb")
	else: await s("granny", "하얀 꽃이 핀 달맞이 약초 세 포기란다. 숲길에 하나, 푸른숲에 둘쯤 있을 게야. (%d/3)" % G.items.get("k_herb", 0))
func herb(n: int) -> void:
	setf("herb%d" % n)
	await give("k_herb")
	if not f("q_herb"): await s("haesol", "하얀 꽃이 핀 약초다. 약초 할멈이 좋아할 것 같아.")
func ev_herb1(_e) -> void: await herb(1)
func ev_herb2(_e) -> void: await herb(2)
func ev_herb3(_e) -> void: await herb(3)
func ev_kid(_e) -> void:
	if stage() == 0: await s("kid", "한별이가 나한테 구슬 준댔어! 오늘 꼭 준댔는데!")
	elif stage() == 1: await s("kid", "누가 나한테 구슬 준댔는데... 누구였지? 꿈이었나?")
	elif not f("nightfall"): await s("kid", "구슬이 하나 남아. 내 건 열 갠데, 왜 열한 개지?")
	else: await s("kid", "나 매일 자기 전에 내 이름 백 번 불러! 콩이, 콩이, 콩이...")
func ev_aunt(_e) -> void:
	if stage() == 0: await s("aunt", "너희 둘은 볼수록 똑같구나. 자, 떡 식기 전에 한별이도 불러오렴.")
	elif stage() == 2: await s("aunt", "숲이 환해졌더구나. 그런데 숲 너머 집에서 아이 신발을 내놨어. 누구 건지 모르겠다면서.")
	elif stage() < 5: await s("aunt", "해솔아, 떡을 했는데... 이상하지, 왜 두 사람 몫을 쌌을까?")
	else: await s("aunt", "네 어머니가... 아니, 이상한 소리를 했네. 네 어머니를 내가 알 리가 없는데. 왜 눈물이 나지?")
func ev_farmer(_e) -> void:
	if f("nightfall"): await s("farmer", "해가 안 뜨니 싹도 안 나. 그래도 물은 준다. 이름 붙여 준 녀석들이거든.")
	else: await s("farmer", "안개가 밭까지 내려온 해에는 꼭 한 사람 몫이 남아. 거름 준 기억은 나는데 누구 밭인지를 모르겠단 말이야.")
func ev_guard(_e) -> void:
	if f("nightfall"): await s("guard", "마을은 내가 지킨다. 너는 가서... 어쨌든 돌아와라.")
	elif f("truth"): await s("guard", "무진 어르신이 어젯밤 내내 광장에 서 계셨다. 등불을 등지고. 그런 모습은 처음 봤다.")
	else: await s("guard", "남쪽이 숲길이다. 적은 뒤에서 덮쳐라. 놈들이 모를 때 치면 불씨를 하나 더 얻고 시작한다.")

# ================================================================ 1장
func ev_den_deny(_e) -> void: await s("haesol", "굴이 있다. 안에서 코 고는 소리가 들려. 지금은 볼일이 없다.")
func ev_den_sign(_e) -> void: await s("sys", "'너구리굴. 사람 출입 금지. 먹을 것은 환영.'")
func ev_shrine_deny(_e) -> void: await s("haesol", "사당으로 가는 길이 안개로 막혔다. 길잡이등이 있어야 지나갈 수 있어. 먼저 도둑을 쫓아가자!" if f("thief") else "안개가 짙다.")
func ev_fog_deny(_e) -> void: await s("haesol", "동쪽 길은 안개로 막혀 있다. 숲의 등불을 밝혀야 걷힐 것 같다.")

func ev_thief(_e) -> void:
	setf("thief")
	var p: Actor = m.world.player
	var d: Actor = m.spawn("duri", p.position + Vector2(90, 0), 2)
	d.show_emote(9)
	await s("voice", "히히, 그 등불 참 예쁘다?")
	await m.walk(d, p.position + Vector2(14, 0), 220)
	Snd.sfx("whoosh")
	p.show_emote(22)
	await m.walk(d, p.position + Vector2(-90, 4), 240)
	await s("haesol", "앗! 길잡이등! 거기 서!")
	await s("voice", "싫은데~ 너구리굴까지 와 보시든가!")
	await m.walk(d, p.position + Vector2(-190, 4), 260)
	m.unspawn(d)
	G.add_item("k_lamp", -1)
	obj("푸른숲 어귀 남쪽의 너구리굴에서 도둑을 잡자.")

func ev_den_boss(_e) -> void:
	var d: Actor = a("duri")
	d.show_emote(16, 2.0)
	await s("duri", "왕초! 왕초, 나야! 두리! 등불 가져왔어. 이제 괜찮아질 거야!")
	var b: Actor = m.spawn("boss_racoon", d.position + Vector2(24, 2), 2)
	b.show_emote(10)
	await s("boss_racoon", "크르르... 두리...? 그게... 뭐냐...")
	await s("duri", "나잖아! 왕초가 주워서 키운 두리! 엊그제까지 같이 떡 훔쳤잖아!")
	d.face(m.world.player.position)
	await s("duri", "...너. 등불 주인이지? 미안. 안개가 왕초 머릿속을 지워 버렸어. 등불이면 될 줄 알았는데...")
	await s("haesol", "...잊히는 게 어떤 기분인지 알아. 비켜, 내가 깨워 볼게.")
	await s("duri", "혼자는 안 돼! 나도 싸울 거야!")
	G.join("duri")
	Snd.sfx("encounter")
	await m.battle(["b_racoon"], {"boss": true, "music": "boss"})
	setf("racoon_dead")
	m.unspawn(b)
	m.world.refresh()
	m.world.sync_followers()
	Snd.music("den")
	await s("boss_racoon", "...으으, 머리야. 두리야, 떡은 가져왔냐?")
	await s("duri", "왕초오오! 바보! 멍청이! 떡은 왕초가 다 먹었잖아!")
	await s("boss_racoon", "껄껄. 거기 너, 신세를 졌구나. 안개가 스미니 제일 소중한 이름부터 빠져나가더라. 무서운 놈이야.")
	await s("haesol", "제 쌍둥이도 그렇게 사라졌어요. 한별이요. 이제 저밖에 기억 못 해요.")
	await s("duri", "저기, 등불 돌려줄게. 그리고... 나도 데려가. 그 한별이라는 애, 나도 같이 찾아 줄게.")
	await s("haesol", "왜?")
	await s("duri", "너 아까 '잊히는 게 어떤 기분인지 안다'고 했잖아. 그런 말 하는 애를 혼자 보내면 왕초한테 맞거든.")
	await give("k_lamp")
	setf("duri_in")
	Snd.jingle("join")
	await s("sys", "두리가 동료가 되었다!")
	m.tip("두리의 '슬쩍'으로 적의 물건을 훔칠 수 있다")
	obj("푸른숲 깊은 곳 북쪽의 숲 사당에서 대등불을 찾자.")
	m.autosave()

func ev_boss_racoon(_e) -> void:
	if f("q_honey_done") and f("nightfall"): await s("boss_racoon", "두리야, 떡은 됐다. 사람만 챙겨 와라.")
	elif f("q_honey_done"):
		await s("boss_racoon", "달수 영감이 가르쳐 준 재주넘기, 보여 줄까? 이얍! ...으악, 허리!")
	elif not f("q_honey"):
		await s("boss_racoon", "몸이 영 돌아오질 않아. 산꿀 한 단지만 먹으면 살아날 것 같은데 말이야.")
		await m.quest("honey")
	elif G.has_item("honey"):
		await s("boss_racoon", "킁킁... 그 냄새는! 산꿀이지!")
		if await m.choice(["산꿀을 준다", "아깝다"], 1) == 0:
			G.add_item("honey", -1)
			await s("boss_racoon", "꿀꺽꿀꺽... 크하! 아, 생각났다. 달수! 우리한테 재주넘기를 가르쳐 준 영감이야.")
			await s("boss_racoon", "어느 해 등불제 다음 날부터 안 왔어. 너구리들만 매일 기다렸지. 사람들은 아무도 모르더라고.")
			await tag("dalsu")
			await give("ac_luck")
			await m.quest_done("honey")
	else: await s("boss_racoon", "꿀... 꿀... 모래언덕 여우들이 숨겨 둔다던데...")

func ev_shrine_hint(_e) -> void: await s("sys", "'빛은 새벽에 태어나 한낮에 자라고 해거름에 눕는다.\n왼쪽은 눕는 빛, 가운데는 태어나는 빛, 오른쪽은 자란 빛.'")
func ev_torch(e) -> void:
	if f("shrine_open"):
		await s("sys", "불꽃이 고요히 타고 있다.")
		return
	var q: Array = m.world.torch_seq
	if e.d.id in q: return
	q.append(e.d.id)
	Snd.sfx("fire")
	m.world.refresh()
	var want := ["dawn", "noon", "eve"]
	if q[q.size() - 1] != want[q.size() - 1]:
		await w(0.4)
		q.clear()
		Snd.sfx("deny")
		m.world.refresh()
		await s("haesol", "불이 꺼졌다. 순서가 있는 것 같아. 입구 쪽 비석을 읽어 보자.")
	elif q.size() == 3:
		setf("shrine_open")
		m.world.shake(2, 0.5)
		m.world.refresh()
		Snd.jingle("quest")
		await s("duri", "열렸다! 헤헤, 자물쇠 따는 것보다 재밌는데?")

func ev_shrine_boss(_e) -> void:
	var b: Actor = a("b_bamboo")
	m.world.shake(2, 0.6)
	Snd.sfx("rock")
	await s("duri", "저 대나무... 움직이지 않았어?")
	b.show_emote(22)
	await s("haesol", "사당지기야. 안개에 홀려서 등불을 못 지키고 있어!")
	await m.battle(["b_bamboo"], {"boss": true, "music": "boss"})
	setf("bamboo_dead")
	m.world.refresh()
	Snd.music("shrine")
	await s("haesol", "...고요해졌다. 이제 등불을 켜자.")
	obj("사당 안쪽의 대등불을 밝히자.")

func ev_big_lantern1(_e) -> void:
	if f("ch1_done"):
		if f("nightfall"): await burnt_out()
		else: await s("haesol", "봄의 등불이 타고 있다. 불 속에서 누군가 웃은 것 같다.")
		return
	if not f("bamboo_dead"): return
	await s("haesol", "길잡이등의 불씨를 옮길게.")
	await m.flash(Color(1, 0.8, 0.45), 1.0)
	setf("ch1_done")
	Snd.jingle("lamp")
	m.world.refresh()
	await w(0.6)
	Snd.music("reveal")
	await s("voice", "...돌려다오. 내... 이름을...")
	await s("haesol", "또 이 목소리...!")
	var k: Actor = m.spawn("mask", m.world.mark("F") + Vector2(-60, 60), 3)
	k.glow = true
	await s("duri", "해솔! 저기, 누가 있어!")
	await s("mask", "...등불을 켜지 마.")
	await s("haesol", "넌 누구야? 한별이 어디 있는지 알아?")
	k.show_emote(20, 1.6)
	await s("mask", "...한... 별...?")
	await s("mask", "모른다. 나는, 아무도 모른다.")
	Snd.sfx("tele")
	await m.flash(Color(0.6, 0.7, 1), 0.4)
	m.unspawn(k)
	await s("duri", "사라졌어... 기분 나쁜 가면이네.")
	await s("haesol", "(가면 너머의 목소리가... 이상하게 익숙했어.)")
	Snd.music("shrine")
	await m.chapter("제1장", "숲이 기억하는 것", "끝")
	obj("푸른숲 깊은 곳 동쪽의 마른나루에서 사막의 대등불을 알아보자.")
	m.autosave()

# ================================================================ 2장
func ev_dunes_deny(_e) -> void: await s("haesol", "사막은 무턱대고 들어갈 곳이 아니야. 마을에서 이야기를 더 들어 보자. 북동쪽 큰 집 벽 앞에 누가 있던데.")
func ev_snow_deny(_e) -> void: await s("sys", "북쪽 고갯길은 모래폭풍으로 막혀 있다. 사막의 등불을 밝혀야 잦아들 것 같다.")
func ev_dry_well(_e) -> void: await s("sys", "마을의 샘. 맑은 물이 찰랑인다. 테두리에 '백 번째 우물'이라고 새겨져 있다." if f("ch2_done") else "물이 거의 말랐다. 테두리에 '백 번째 우물'이라고 새겨져 있다. 판 사람의 이름이 있을 자리는 매끈하다.")
func ev_name_wall(_e) -> void: await s("sys", "마을 사람들의 이름을 새긴 벽이다. 군데군데 매끈하게 비어 있다. 지운 것이 아니라, 처음부터 없었던 것처럼." + ("\n'모래'가 있던 자리도 비어 있다." if f("ch2_done") else ""))

func ev_yeonhwa_meet(_e) -> void:
	var y: Actor = a("yeonhwa")
	y.dir = 3
	await s("yeonhwa", "서른일곱, 서른여덟... 역시 비어 있어. 해마다 딱 하나씩.")
	y.face(m.world.player.position)
	y.show_emote(21)
	await s("yeonhwa", "어머, 깜짝이야. 벽 앞을 가리지 말아 줄래? 세던 중이었거든.")
	await s("haesol", "뭘 세고 있었어요?")
	await s("yeonhwa", "빈칸. 이 벽에는 마을 사람 이름이 전부 있어야 해. 그런데 해마다 한 칸씩 비어 있지.")
	await s("yeonhwa", "이상하지? 사람들은 말해. '원래 비어 있었다'고. 나는 연화. 지워진 이름을 찾아다니는 학자야.")
	await s("haesol", "지워진 이름...! 저도 찾고 있어요. 제 쌍둥이가 사라졌는데, 아무도 기억 못 해요.")
	y.show_emote(22)
	await s("yeonhwa", "잠깐. 너는 기억한다고? 그건... 그건 있을 수 없는 일이야. 어떻게?")
	await s("haesol", "이걸 갖고 있어서인 것 같아요. 한별의 이름패.")
	await s("yeonhwa", "이름이 새겨진 물건을 몸에 지니고 있으면, 잊지 않는다... 그래, 그거였어!")
	await s("duri", "저기요, 우리 유적에 등불 켜러 가는데요. 학자님은 불 쏠 줄 알아요?")
	await s("yeonhwa", "불도 얼음도, 상처를 아물리는 것도. 대신 조건이 있어. 본 것을 전부 기록하게 해 줘.")
	G.join("yeonhwa")
	setf("yeonhwa_in")
	m.world.refresh()
	m.world.sync_followers()
	Snd.jingle("join")
	await s("sys", "연화가 동료가 되었다!")
	await meet_morae()
	obj("남쪽 모래언덕 너머 모래 유적에서 대등불을 찾자.")
	m.autosave()

## 유적으로 떠나기 전에 모래를 꼭 만나게 한다. 만난 뒤에는 원래 자리로 돌려보낸다 (말 걸 수 있는 칸은 그대로이므로)
func meet_morae() -> void:
	if f("morae_tag"): return
	var p: Actor = m.world.player
	var mo: Actor = a("morae")
	if mo == p:      # 지도에 없으면 대화만
		await ev_morae(null)
		return
	var home := mo.position
	var hd := mo.dir
	if home.distance_to(p.position) > 28.0:
		var to := p.position + Vector2(0, 18)
		for o in [Vector2(0, 18), Vector2(-18, 0), Vector2(18, 0), Vector2(0, -18)]:
			if m.world.free_at(p.position + o):
				to = p.position + o
				break
		await m.walk(mo, to, 110)
	mo.face(p.position)
	p.face(mo.position)
	await ev_morae(null)
	await m.walk(mo, home, 110)
	mo.position = home
	mo.dir = hd

func ev_dtrader(_e) -> void:
	if not f("q_bag"):
		await s("dtrader", "아이고, 모래언덕에서 짐을 통째로 잃어버렸네! 서쪽 어디쯤인데, 찾아 주면 크게 사례하지.")
		await m.quest("bag")
	elif f("got_bag") and not f("q_bag_done"):
		G.add_item("k_bag", -1)
		await s("dtrader", "내 짐! 고맙네, 고마워! 아, 이 안에 이상한 나무패가 있었는데 말이야.")
		await s("dtrader", "'카림'... 우리 할아버지가 우물 앞에서 우시면서 이 이름을 부르셨지. 누군지는 끝내 말씀 안 하셨고.")
		await tag("karim")
		await m.give_gold(300)
		await m.quest_done("bag")
	elif f("nightfall"): await s("dtrader", "외상 장부를 읽어 주고 있네. 빚쟁이 이름이 이렇게 반가울 줄이야.")
	else: await s("dtrader", "자, 구경하게. 사막에서는 준비한 만큼 산다네.")
	await m.shop("desert")
func ev_bag(_e) -> void:
	setf("got_bag")
	await give("k_bag")
	await s("haesol", "자밀 씨의 짐이다. 마을로 가져다주자.")

func ev_nadim(_e) -> void:
	if f("dawn"): return
	if f("ch2_done"):
		if not f("nadim_after"):
			setf("nadim_after")
			await s("dmother", "샘이 다시 솟았어요! 정말 고마워요. 이제 살았어요.")
			if f("morae_tag"):
				await s("haesol", "다행이에요. 모래도 좋아하겠네요. 어디 갔어요?")
				await s("dmother", "모래요? 모래야 사방에 있죠, 사막인걸요.")
				m.world.player.show_emote(22)
				await s("haesol", "...아니, 따님이요. 볼에 보조개가 하나만 파이는.")
			else:      # 예전 저장: 모래를 만나지 않고 등불을 켠 경우
				await s("dmother", "그런데 물통 끈에 이런 나무패가 묶여 있었어요. '모래'? 모래야 사방에 있죠, 사막인걸요.")
				await tag("morae")
				m.world.player.show_emote(22)
				await s("haesol", "...사람 이름이에요. 볼에 보조개가 하나만 파이는, 따님 이름이요.")
			await s("dmother", "저는 딸이 없는데요?")
			Snd.music("sad")
			await s("dmother", "...이상하네. 왜 물통을 두 개 들고 나왔을까.")
			await s("yeonhwa", "해솔. 이름의 벽에 빈칸이 하나 늘었어. 내 기록장에는 '모래, 보조개 하나'라고 적혀 있는데...")
			await s("yeonhwa", "내 글씨인데, 얼굴이 떠오르질 않아.")
			await s("duri", "나도. 모래라고 하면... 그냥 모래야. 우리가 등불을 켠 날부터.")
			await s("duri", "...잠깐. 그럼 숲에서는? 숲의 등불도 우리가 켰잖아.")
			m.dialog.mood("haesol", "sad")
			await s("haesol", "...누구였을까. 나는 패를 안 갖고 있었어. 그래서, 아무도 떠오르지 않아.")
			await s("haesol", "(모래의 이름패가 뜨겁다. 한별의 것과 똑같이.)")
			await s("haesol", "(등불이... 켜지면서, 데려간 거야?)")
			if not f("gangmu_met"):      # 소식을 늦게 전한 경우 목표를 되돌리지 않는다
				if not f("gangmu_met"): obj("흰고개 너머 눈마루에서 등불의 진실을 알아내자.")
				await m.chapter("제2장", "백 번째 우물", "끝")
			Snd.music("dtown")
			m.autosave()
		elif f("nightfall"): await s("dmother", "어두우니 물통 두 개를 문 앞에 뒀어요. 누가 찾아올 것 같아서요.")
		else: await s("dmother", "물 드릴까요? 두 개나 떠 왔거든요. ...왜 두 개일까요.")
	else: await s("dmother", "샘이 말라 가요. 우리 모래가 제일 먼저 일어나 물을 긷는데, 요즘은 빈 통만 들고 와요.")
func ev_morae(_e) -> void:
	if not f("morae_tag"):
		setf("morae_tag")
		await s("morae", "우와, 여행자다! 등불 켜러 가는 거죠? 그럼 샘물이 다시 나온대요!")
		await s("morae", "우리 엄마 물이 세상에서 제일 시원해요! 돌아오면 꼭 드릴게요!")
		await s("haesol", "응, 약속할게.")
		await s("morae", "아, 이거! 무사히 돌아오라고 주는 거예요. 내 이름패! 꼭 돌려줘야 해요?")
		await tag("morae")
		a("morae").show_emote(27)
	else: await s("morae", "이름패 잃어버리면 안 돼요! 돌아오면 엄마 물 한 통 다 줄게요!")
func ev_hunter(_e) -> void:
	if f("q_hunt1_done") and f("nightfall"): await s("hunter", "사냥은 접었다. 지금은 집집마다 돌며 이름을 부른다. 대답이 없는 집은, 두 번 부르고.")
	elif f("q_hunt1_done"): await s("hunter", "모래왕을 잡은 사람과 한자리에 있다니. 자랑해도 되지?")
	elif f("hunt1_kill"):
		await s("hunter", "모래왕을 쓰러뜨렸다고? 정말로? 하하! 약속한 상이다.")
		await s("haesol", "놈이 자던 자리에 부러진 화살이 있었어요.")
		await s("hunter", "...내 것이 아니야. 나를 밀어내고, 대신 물린 사람이 있었어. 이름은 안 떠오르지만.")
		await s("hunter", "이제 혼자였다고는 말하지 않겠어.")
		await give("ac_exp")
		await m.give_gold(500)
		setf("q_hunt1")
		await m.quest_done("hunt1")
	elif not f("q_hunt1"):
		await s("hunter", "모래언덕 동남쪽에 '모래왕'이라는 도마뱀이 산다. 나는 두 번 졌어. 얼음과 번개를 싫어한다는 건 알아냈지.")
		await s("hunter", "이상한 건, 내 활이 두 벌이라는 거야. 나는 늘 혼자 다녔는데.")
		await m.quest("hunt1")
	else: await s("hunter", "서두르지 마라. 놈은 어디 안 간다. 네가 강해지면 그때 가.")
func ev_hasim(_e) -> void:
	if f("nightfall"): await s("sultan", "해가 없는 사막은 춥구려. 허나 서로 이름을 부르니 견딜 만하오.")
	elif f("ch2_done"): await s("sultan", "샘이 살아났소! 등불지기여, 고맙소. ...어째 기뻐하는 얼굴이 아니구려?")
	else: await s("sultan", "사막의 등불은 남쪽 유적 깊은 곳에 있소. 옛 석공들이 돌을 밀어 문을 열었다 하오.")
func ev_elite1(e) -> void: await elite(e, "hunt1_kill", "모래왕 도마뱀이 이쪽을 노려본다. 무척 강해 보인다.", ["reptile"])
func ev_elite2(e) -> void: await elite(e, "hunt2_kill", "설원의 폭군이 으르렁거린다. 무척 강해 보인다.", ["bear"])
func elite(_e, flag: String, txt: String, troop: Array) -> void:
	await s("sys", txt)
	if await m.choice(["싸운다", "물러난다"], 1) == 0:
		await m.battle(troop, {"boss": true, "music": "boss"})
		setf(flag)
		m.world.refresh()
		m.resume_music()

func ev_ruins_hint(_e) -> void: await s("sys", "'석공의 문은 무게로 열린다. 붉은 단추 위에 돌을 올려라.\n돌이 막히면 방을 나갔다 들어오라. 석공들도 그랬다.'")
func ev_ruins_key(_e) -> void:
	setf("got_rkey")
	Snd.sfx("chest")
	await give("k_rkey")
func ev_ruins_door(_e) -> void:
	if G.has_item("k_rkey"):
		G.add_item("k_rkey", -1)
		setf("ruins_door")
		m.world.refresh()
		await s("sys", "유적 열쇠로 문을 열었다.")
	else: await s("sys", "굳게 닫힌 문이다. 열쇠 구멍이 있다. 서쪽 방에서 무언가 반짝인다.")
func ev_ruins_boss(_e) -> void:
	await s("yeonhwa", "벽화를 봐. 사람들이 줄을 서서... 나무패를 불에 던지고 있어.")
	await s("haesol", "나무패... 이름패?")
	await s("yeonhwa", "그런데 이상해. 불에... 입이 그려져 있어.")
	m.world.shake(3, 0.6)
	Snd.sfx("rock")
	await s("duri", "이야기는 나중에! 저 외눈이 우릴 보고 있다고!")
	await m.battle(["b_cyclop"], {"boss": true, "music": "boss"})
	setf("cyclop_dead")
	m.world.refresh()
	Snd.music("ruins")
	obj("유적의 대등불을 밝히자.")
func ev_big_lantern2(_e) -> void:
	if f("ch2_done"):
		if f("nightfall"): await burnt_out()
		else: await s("haesol", "불빛이 흔들릴 때마다 아이의 웃음소리가 들린다.")
		return
	if not f("cyclop_dead"): return
	await s("yeonhwa", "잠깐, 해솔. 저 벽화가 마음에 걸려. 정말 켜도 되는 걸까?")
	await s("haesol", "...켜지 않으면 샘이 마르고 마을이 안개에 먹혀요. " + ("모래랑 약속했어요." if f("morae_tag") else "다들 물을 기다리고 있어요."))
	await m.flash(Color(1, 0.8, 0.45), 1.0)
	setf("ch2_done")
	Snd.jingle("lamp")
	m.world.refresh()
	await w(0.8)
	Snd.sfx("spirit")
	await s("voice", "...하나 더. 하나 더 왔구나...")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "(가슴 언저리가 뜨겁다. 품 안의 이름패들이...?)")
	await s("duri", "마을로 돌아가자. 왠지 으스스해.")
	obj("마른나루의 나딤과 모래에게 소식을 전하자.")

# ================================================================ 3장
func ev_lake_deny(_e) -> void: await s("haesol", "호수 쪽을 어떤 무사가 지키고 있다. 마을 사람에게 먼저 물어보자.")
func ev_foot_deny(_e) -> void:
	if f("ch3_done"): await s("haesol", "화산은 마지막이야. 그 전에 여울마을로 돌아가 무진 할아버지께 물어야 해.")
	else: await s("sys", "동쪽 화산으로 가는 길은 눈사태로 막혀 있다.")
func ev_gangmu_meet(_e) -> void:
	var g: Actor = a("gangmu")
	g.show_emote(10)
	await s("gangmu", "돌아가라. 등불지기.")
	await s("haesol", "등불을 켜러 온 게 아니에요. 등불이 무엇인지 알려고 왔어요.")
	await s("gangmu", "...켜러 온 게 아니라고?")
	await s("yeonhwa", "당신, 알고 있군요. 등불이 켜질 때마다 누가 사라지는지.")
	await s("gangmu", "나는 아무것도 모른다. 그저 편지가 한 장 있을 뿐이다. 내 글씨로 쓴, 내가 쓴 기억이 없는 편지가.")
	await s("gangmu", "호수 너머 동굴로는 못 간다. 지나가려거든 나를 넘어라.")
	setf("gangmu_met")
	Snd.sfx("tele")
	m.world.refresh()
	await s("duri", "말 되게 짧네. 서쪽 천막... 아니, 동쪽 천막이 저 아저씨 집이래. 들어가 볼까?")
	obj("호수 북쪽 길로 가자. 눈마루 동쪽 강무의 오두막도 살펴보자.")
## 오두막 서랍에서 읽거나(e 있음), 읽지 않았으면 강무가 직접 건넨다(null)
func ev_gangmu_letter(e) -> void:
	await s("sys", ("서랍 속에 닳아 해진 편지가 있다." if e != null else "닳아 해진 편지를 받아 들었다.") + " 수백 번은 펼쳐 본 것 같다.")
	await s("sys", "'강무에게. 이 글은 네가 쓴 것이다. 너에게는 딸이 있었다. 이름은 소희. 여덟 살이다.'")
	await s("sys", "'올해의 이름으로 소희가 뽑혔다. 내일 아침이면 너는 이 아이를 잊는다. 그러니 적어 둔다.'")
	await s("sys", "'소희는 바람개비를 좋아한다. 웃을 때 콧등을 찡그린다. 너를 아빠라고 부른다. 잊어도, 지켜라.'")
	setf("read_letter")
	await s("haesol", "...'올해의 이름'이 뽑힌다고? 등불이 멋대로 데려가는 게 아니라... 사람이, 고르는 거야?")
	await s("yeonhwa", "...무진이라는 분, 뭔가 알고 계실 것 같네.")
func ev_shop_snow(_e) -> void:
	await s("sshop", "추운데 들어와요. 아, 밖이구나. 아무튼 털옷 있어요!")
	await m.shop("snow")
func ev_nunsol(_e) -> void:
	if f("hunt2_kill") and not f("q_hunt2_done"):
		await s("eskimo", "폭군이 쓰러졌다고! 이제 썰매길이 열리겠구먼. 약소하지만 받게.")
		await s("eskimo", "놈이 누웠던 자리에 썰매 방울이 있더군. 개들이 그걸 보고 한참을 울었어. 화롯가 처자에게 주려 하네.")
		await give("elixir")
		await m.give_gold(900)
		setf("q_hunt2")
		await m.quest_done("hunt2")
	elif not f("q_hunt2"):
		await s("eskimo", "호수 서북쪽에 '설원의 폭군'이 자리를 잡았네. 덩치에 비해 불에 약하지. 쫓아 주면 사례하겠네.")
		await s("eskimo", "그 길로 썰매가 다녔는데, 언제부터 끊겼는지 아무도 기억을 못 하네.")
		await m.quest("hunt2")
	elif f("nightfall"): await s("eskimo", "마을 사람이 모두 한자리에 모였네. 추우니 붙어 앉고, 붙어 앉으니 이름을 묻게 되더군.")
	else: await s("eskimo", "강무 그 친구, 십 년째 저러고 있어. 등불 곁을 지키면서 등불을 미워하지. 묘한 사람이야.")
func ev_swoman(_e) -> void:
	if f("q_soup_done") and f("nightfall"): await s("swoman", "화로를 끄지 않을 거예요. 길 잃은 사람이 보고 오게요.")
	elif f("q_soup_done"): await s("swoman", "썰매 개들이 아직도 고운이 목소리를 기다려요. 개들은 잊지 않나 봐요.")
	elif not f("q_soup"):
		await s("swoman", "얼음낚시 나간 영감님이 아침부터 굶고 있을 텐데... 이 국수 좀 전해 주겠어요? 식기 전에요!")
		await give("k_soup")
		await m.quest("soup")
	elif f("soup_given"):
		await s("swoman", "잘 드셨대요? 다행이다. 이거, 영감님이 얼음 밑에서 건졌다던 나무패인데 대신 전해 달래요.")
		await s("swoman", "'고운'... 읽는 순간 눈물이 났어요. 썰매를 몰던 우리 언니 이름이에요. 이제 생각났어요.")
		await tag("goun")
		await give("ac_mind")
		await m.quest_done("soup")
	else: await s("swoman", "영감님은 호수 얼음 한가운데 있어요. 미끄러우니 조심해요!")
func ev_ice_fisher(_e) -> void:
	if G.has_item("k_soup"):
		G.add_item("k_soup", -1)
		setf("soup_given")
		await s("fisher", "오오, 국수! 후루룩... 아직 뜨끈하구먼! 살았다!")
		await s("fisher", "화롯가 처자에게 고맙다 전해 주게. 줄 것도 있다고.")
	else: await s("fisher", "쉿. 물고기가 도망간다. 얼음 위에서는 한번 미끄러지면 벽까지 간다네.")
func ev_sled(_e) -> void: await s("sgirl", "썰매 개들 이름이요? 하나, 둘, 셋이요! 진짜 이름이에요. 고운 언니가 지어 줬어요!")

func ev_duel(e) -> void:
	var ps: Vector2 = m.world.player.position
	var g: Actor = m.spawn("gangmu", ps + Vector2(0, -34), 0)
	await s("gangmu", "여기까지다.")
	if f("read_letter"):
		await s("haesol", "편지를 읽었어요. 소희... 바람개비를 좋아하는.")
		g.show_emote(22)
		await s("gangmu", "...그 이름을, 함부로 부르지 마라.")
	else: await s("haesol", "비켜 주세요. 진실을 알아야 해요.")
	await s("gangmu", "불이 켜지면 또 누군가가 아이를 잃는다. 잃은 줄도 모른 채! 그걸 막는 것이 내게 남은 전부다!")
	await m.battle(["b_gangmu"], {"boss": true, "music": "boss", "bg": "snow"})
	setf("duel_done")
	Snd.music("melan")
	g.show_emote(20, 2)
	await s("gangmu", "...졌다. 십 년을 지켰는데.")
	await s("haesol", "저도 등불에 동생을 빼앗겼어요. 아니, 쌍둥이요. 저는 기억해요. 그래서 찾을 거예요.")
	await s("gangmu", "...찾는다고. 잊지 않은 자가 있었다니.")
	await s("gangmu", "이 팔은 등불을 막다가 안개에 물들었다. 쓸 데가 있다면, 써라. 나도... 그 아이의 얼굴을 보고 싶다.")
	if not f("read_letter"): await hand_letter()
	G.join("gangmu")
	m.unspawn(g)
	m.world.sync_followers()
	Snd.jingle("join")
	await s("sys", "강무가 동료가 되었다!")
	m.tip("강무의 '내 뒤로'는 적의 공격을 대신 맞는다")
	obj("호수 북쪽 얼음 동굴 깊은 곳에서 설원의 대등불을 찾자.")
	m.resume_music()
	m.autosave()

## 편지를 읽지 않고 지나온 경우
func hand_letter() -> void:
	await s("gangmu", "...읽어라. 나는 외울 만큼 읽었다.")
	await ev_gangmu_letter(null)

func ev_ice_hint(_e) -> void: await s("sys", "'얼음 위의 걸음은 벽이 정한다.\n멈출 곳을 먼저 보고, 그다음에 발을 떼라.'")
func ev_ice_boss(_e) -> void:
	await s("gangmu", "온다. 동굴의 얼음을 먹고 자란 놈이다. 불로 다스려라!")
	m.world.shake(3, 0.6)
	await m.battle(["b_ice"], {"boss": true, "music": "boss"})
	setf("ice_dead")
	m.world.refresh()
	Snd.music("icecave")
	obj("설원의 대등불 앞으로 가자.")
func ev_big_lantern3(_e) -> void:
	if f("ch3_done"):
		if f("nightfall"): await burnt_out()
		else: await s("haesol", "작지만 따뜻한 불이다. 아무도 데려가지 않은 불.")
		return
	if not f("ice_dead"): return
	await s("yeonhwa", "켜면 누군가 사라져. 켜지 않으면 이 마을이 얼어붙어. ...어떻게 하지?")
	Snd.music("reveal")
	var k: Actor = m.spawn("mask", m.world.mark("F") + Vector2(-50, 62), 3)
	await s("mask", "켜지 마.")
	await s("haesol", "또 너구나. 너도... 이름을 빼앗긴 거야?")
	k.show_emote(20, 2)
	await s("mask", "주인님이 그러셨다. 등불이 모두 꺼지면, 우리는 돌아갈 수 있다고.")
	await s("gangmu", "우리...? 안개 너머에, 사라진 사람들이 있다는 말이냐!")
	await s("mask", "있다. 아무도 불러 주지 않는 곳에. 춥고, 조용한 곳에.")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "(그럼 한별도, 모래도... 거기에.)")
	m.dialog.mood("haesol", "")
	await s("haesol", "...방법이 하나 떠올랐어요. 이름이 아니라 기억을 태우면 어떨까요. 누군가를 통째로가 아니라, 내 것 한 조각만.")
	await s("yeonhwa", "해솔, 그건...!")
	await s("haesol", "괜찮아요. 제 거니까요.")
	await m.flash(Color(1, 0.9, 0.7), 1.2)
	await m.narrate(["해솔은 한 조각을 불에 넣었다.", "여름밤, 누군가 불러 주던 자장가의 뒷소절.\n누가 불러 주었는지는 이미 잊은 노래였다."])
	setf("ch3_done")
	Snd.jingle("lamp")
	m.world.refresh()
	await m.fade_in(0.6)
	k.show_emote(22, 2)
	await s("mask", "...불이, 켜졌는데... 아무도 울지 않는다.")
	await s("mask", "너는... 이상하다. 네 옆에 있으면... 가면이 아프다.")
	Snd.sfx("tele")
	m.unspawn(k)
	await s("duri", "해솔... 자장가, 기억나?")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "앞소절은. ...뒤는, 이제 모르겠어.")
	await s("gangmu", "이 이상은 너 혼자 태우게 두지 않겠다.")
	if not f("read_letter"): await hand_letter()      # 예전 저장
	await s("yeonhwa", "이상한 게 하나 더 있어. 가장 오래된 기록에는 안개 이야기가 없어. 안개는 등불이 생긴 뒤에야 나타나.")
	await s("yeonhwa", "'올해의 이름'을 고르는 사람이 있다고 했지. 네 마을에도 있을 거야. 등불을 지키는, 가장 오래된 사람.")
	m.dialog.mood("haesol", "")
	await s("haesol", "...무진 할아버지.")
	Snd.music("icecave")
	await m.chapter("제3장", "잊어도, 지켜라", "끝")
	obj("여울마을의 무진에게 진실을 묻자. 등불 이동으로 갈 수 있다.")
	m.tip("등불을 조사하면 밝힌 등불 사이를 이동할 수 있다")
	m.autosave()

# ---------------------------------------------------------------- 막간: 진실
func truth() -> void:
	Snd.music("melan")
	await s("haesol", "할아버지. 한별은 안개가 데려간 게 아니죠.")
	a("mujin").show_emote(20, 2)
	await s("mujin", "...눈마루까지 다녀왔구나.")
	await s("haesol", "올해의 이름. 할아버지가 고르신 거예요?")
	await s("mujin", "제비를 뽑는다. 해마다 하나씩. 백 년 동안 등불지기가 해 온 일이다. 패를 거두어 불에 넣으면, 그 사람은... 모두의 기억에서 사라지지.")
	await s("mujin", "그 대신 마을은 한 해를 산다. 나는 마흔세 개의 이름을 넣었다. 마흔세 명이 누구였는지, 나도 모른다. 숫자만 안다.")
	await s("gangmu", "네놈이...!")
	await s("haesol", "강무 씨. ...왜 한별이었어요?")
	await s("mujin", "한별이 아니었다.")
	Snd.music("", 0.5)
	await w(0.6)
	await s("mujin", "올해 뽑힌 이름은... '해솔'이었다.")
	Snd.music("sad")
	m.world.player.show_emote(22, 2)
	await s("haesol", "...네?")
	await s("mujin", "뽑힌 이름은 장부에 적는다. 패를 태우고 나면 그 글씨까지 지워지지. 그런데 그날 밤 펴 본 장부에는 그대로 있었다. '해솔'.")
	await s("mujin", "사라졌어야 할 네가, 내 앞에 서서 한별을 찾고 있었고. 그제야 알았다.")
	await s("mujin", "불은 글자를 읽지 않는다. 패를 건넨 사람을 먹는다. 그날 '해솔'의 패를 건넨 아이는... 네가 아니었던 게지.")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "이름패... 바꾸자고...")
	await s("mujin", "등불제 전에 장부 궤가 열려 있었다. 먼지 위에 작은 손자국이 있더구나.")
	await m.flashback("hanbyeol", ["쌍둥인데 뭐 어때! 오늘 하루만 네가 '한별', 내가 '해솔'. 응?", "꼭 갖고 있어야 해. 잃어버리면 안 돼.", "내 이름패, 꼭 갖고 있어. 약속."])
	await s("haesol", "알고... 있었던 거야. 한별은, 전부 알고 있었어...")
	m.world.player.show_emote(16, 3)
	await s("duri", "해솔...")
	await w(0.6)
	await s("mujin", "너희 어머니도 그렇게 갔다. 나는 기억하지 못한다. 이 쪽지가 남았을 뿐이다.")
	await s("sys", "'은서. 뽑힌 아이 대신 제 패를 냅니다. 다섯 살 난 해솔과 한별에게는, 말하지 마세요.'")
	await s("haesol", "어머니...? 제게, 어머니가...")
	await w(0.8)
	if f("nadim_after") and f("morae_tag"):
		await s("haesol", "...그럼 모래는요. 모래는 제비도 뽑지 않았잖아요.")
		await s("mujin", "대등불은 오래 굶었다. 제비를 기다리지 않아. 등불지기가 패를 받아 들고 불을 켜면, 불에 건넨 것과 같다.")
		m.world.player.show_emote(16, 2)
		await s("haesol", "...제가 받았어요. 꼭 돌려 달라고 했는데.")
	else:
		await s("haesol", "...제가 켠 대등불은요. 거기서는 제비도 뽑지 않았잖아요.")
		await s("mujin", "대등불은 오래 굶었다. 제비를 기다리지 않아. 건넨 패가 없으면, 가장 가까운 사람을 먹지.")
	await s("mujin", "알고도 너를 보냈다. 불이 꺼지면 모두 죽는다고, 나 자신을 속이면서.")
	await w(0.6)
	await s("mujin", "나를 베어도 좋다. 허나 불가마 산의 마지막 등불이 꺼지면 온 땅이 밤에 잠긴다.")
	await s("mujin", "어젯밤 하얀 가면을 쓴 아이가 광장의 등불을 한참 보다 갔다. 불가마 산 쪽이었다.")
	await s("haesol", "(그 목소리. 내 옆에 있으면 가면이 아프다던... 설마.)")
	m.dialog.mood("haesol", "")
	await s("haesol", "...베지 않아요. 할아버지가 잊은 마흔세 명을, 할아버지도 기억해야 하니까요.")
	await s("gangmu", "네가 베지 않겠다면, 내 창도 참겠다. ...오늘은.")
	await s("haesol", "이름을 태우지 않고 밤을 끝낼 방법을 찾을 거예요. 전부 데려올 거예요. 한별도, 어머니도, 전부.")
	await s("gangmu", "화산으로 가는 눈길을 터놓겠다. 눈마루의 동쪽이다.")
	setf("truth")
	Snd.music("village")
	obj("눈마루 동쪽 불가마 산에서 마지막 대등불을 찾자.")
	m.autosave()

# ================================================================ 4장
func ev_shop_volcano(_e) -> void:
	await s("vshop", "뜨끈뜨끈한 물건 있습니다! 진짜로 뜨거우니 조심하시고요!")
	await m.shop("volcano")
func ev_vmonk(_e) -> void: await s("vmonk", "불은 먹는 것을 닮는다네. 나무를 먹으면 나무 냄새가 나지. 이름을 먹은 불은... 무엇을 닮겠나?")
func ev_vsmith(_e) -> void:
	if f("q_ore_done"):
		await s("vsmith", "문고리, 냄비, 풍경! 스승님 말씀이 맞았어. 사람을 지키는 건 칼보다 그런 거야.")
		return
	if not f("q_ore"):
		await s("vsmith", "용암굴에 '불꽃 원석'이라는 붉은 돌이 있어. 세 개만 있으면 평생 못 만든 물건을 만들 수 있는데...")
		await s("vsmith", "스승님께 배운 마지막 담금질이야. 스승님 성함이... 나 참, 제자가 스승 이름을 잊다니.")
		await m.quest("ore")
	if G.has_item("k_ore", 3):
		G.add_item("k_ore", -3)
		await s("vsmith", "이 빛깔! 간다, 하나, 둘... 캉! 캉! 캉!")
		await m.flash(Color(1, 0.6, 0.3), 0.6)
		await s("vsmith", "됐다! 그리고 생각났다. 붉은! 스승님 이름은 붉은이야! 칼은 안 만들고 풍경만 만들던 괴짜!")
		await tag("bulgeun")
		var gifts := {"duri": "cl6", "yeonhwa": "st6", "gangmu": "sp4"}
		await s("vsmith", "원석은 한 번밖에 못 벼려. 누구 무기를 만들어 줄까?")
		var ids := ["duri", "yeonhwa", "gangmu"]
		var c: int = await m.dialog.choice(["두리의 방망이", "연화의 붓", "강무의 창"], -1, -1)      # 되돌릴 수 없으니 방향키로 직접 골라야 한다
		await give(gifts[ids[c]])
		await m.quest_done("ore")
	elif f("q_ore"): await s("vsmith", "불꽃 원석은 용암굴 구석구석에 있어. (%d/3)" % G.items.get("k_ore", 0))
func ev_lava_hint(_e) -> void: await s("sys", "'구슬이 푸르면 한쪽 문이, 붉으면 다른 쪽 문이 열린다.\n길이 막히면 구슬에게 돌아가라.'")
func ev_redsam_boss(_e) -> void:
	await s("gangmu", "수호장의 갑옷이다. 안은 비었다. 이름을 잃은 갑옷이 명령만 기억하고 있군.")
	await m.battle(["b_redsam"], {"boss": true, "music": "boss"})
	setf("redsam_dead")
	m.world.refresh()
	Snd.music("lava")
	await s("gangmu", "...쉬어라. 오래도 지켰다.")
	obj("용암굴 위 분화구 제단에서 마지막 대등불을 살피자.")
func ev_big_lantern4(_e) -> void: await s("haesol", "불이 완전히 꺼져 있다. 재 속에서 식은 나무패 조각이 만져진다.")

func ev_mask_boss(_e) -> void:
	var k: Actor = a("mask")
	Snd.music("curse")
	await s("mask", "왔구나. 마지막 불은 이제 꺼진다. 그러면 모두 돌아온다.")
	await s("haesol", "불이 꺼지면 온 세상이 안개에 잠겨. 돌아올 곳도 없어진다고!")
	await s("mask", "...상관없다. 나를 기다리는 사람은 없으니까.")
	await s("haesol", "있어! 여기 있잖아!")
	k.show_emote(10)
	await s("mask", "시끄럽다. 시끄러워. 네 목소리를 들으면 가면이... 부서질 것 같다!")
	await m.battle(["b_mask"], {"boss": true, "music": "boss"})
	Snd.music("melan")
	await s("mask", "하아... 하아... 왜, 왜 끝까지 베지 않지...")
	await s("haesol", "네 이름을 알고 있으니까.")
	await s("mask", "나는 이름이 없다!")
	await s("haesol", "있어. 하루만 바꾸기로 했잖아. 약속한 하루는 한참 지났어. 이제 돌려줄게.")
	await s("sys", "해솔은 나무패를 내밀었다. 닳고 닳아, 그래도 또렷한 두 글자.")
	await s("haesol", "네 이름은, 한별이야.")
	Snd.sfx("break")
	await m.flash(Color.WHITE, 1.2)
	var pos := k.position
	setf("mask_dead")
	m.world.refresh()
	var hb: Actor = m.spawn("hanbyeol", pos, 0)
	m.dialog.mood("hanbyeol", "calm")
	await s("hanbyeol", "...아.")
	hb.show_emote(16, 2)
	m.dialog.mood("hanbyeol", "")
	await s("hanbyeol", "해솔... 볼에, 베개 자국 났어.")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "바보야... 바보야! 왜 그랬어!")
	await s("hanbyeol", "들켰네. ...너라면 기억해 줄 것 같았어. 그래서 하나도 안 무서웠는데. 조금, 추웠어.")
	Snd.music("curse")
	m.world.shake(3, 1.5)
	Snd.sfx("strange")
	var v: Actor = m.spawn("mumyeong", pos + Vector2(0, -36), 0)
	await s("mumyeong", "이름 하나가 돌아갔구나. 부럽기도 하지.")
	await s("yeonhwa", "저건... 사람이야? 불꽃 같기도 하고...")
	await s("mumyeong", "나는 무명. 가장 먼저 태워진 이름. 너희의 백 년이 나를 땔감 삼아 따뜻했다.")
	await s("mumyeong", "마지막 불은 꺼졌다. 이제 너희 차례다. 잊히는 밤이 얼마나 긴지, 너희도 알게 되리라.")
	hb.show_emote(22)
	m.dialog.mood("hanbyeol", "calm")
	await s("hanbyeol", "해솔, 도망쳐! 이 사람은...!")
	Snd.sfx("break")
	await m.flash(Color(0.3, 0.1, 0.5), 1.4)
	m.unspawn(hb)
	m.unspawn(v)
	await s("haesol", "한별!!")
	setf("nightfall")
	Snd.music("", 0.5)
	await m.fade_out(1.2)
	await m.narrate(["마지막 등불이 꺼졌다.\n먼저 밝힌 세 불도, 뿌리를 잃은 듯 하나씩 꺼졌다.", "안개가 산을, 사막을, 설원을, 숲을 덮었다.\n해는 뜨지 않았다.", "그리고 안개는, 등불지기를 삼켰다."])
	await m.chapter("제4장", "이제 돌려줄게", "끝")
	G.heal_all()
	m.load_map("fogtown")
	m.world.place(m.world.mark("Z") + Vector2(24, 20), 0)
	m.resume_music()
	await m.fade_in(1.0)
	await s("duri", "으으... 다들 살아 있어? 여긴... 여울마을?")
	m.dialog.mood("haesol", "")
	await s("haesol", "아니. 닮았지만... 전부 낡았어. 마치 오래전에 잊힌 것처럼.")
	await s("yeonhwa", "길잡이등은 아직 타고 있어. 작은 등불끼리는 이어져 있나 봐. 이 빛을 따라가면 마을에도 다녀올 수 있겠어.")
	await s("gangmu", "...사람이 있다. 바람개비 소리가 들린다.")
	obj("잊힌 마을의 낯익은 집을 살펴보자.")
	m.autosave()

# ================================================================ 5장
func ev_shop_fog(_e) -> void:
	await s("fshop", "산 사람 손님은 백 년 만이네. 돈은... 그래, 습관이지 뭐. 받아야 장사 같잖아.")
	await m.shop("fog")
func ev_dead_lantern(_e) -> void: await s("haesol", "꺼진 등불. 받침에 나무패 자국이 수백 개 눌려 있다.")
func ev_sohee(_e) -> void:
	var c: Actor = a("sohee")
	if f("sohee_met"):
		await s("sohee", "아빠, 나 여기 있을게. 이번엔 아빠가 다녀와!")
		return
	setf("sohee_met")
	c.show_emote(23)
	await s("sohee", "어? 아저씨... 그 창, 우리 아빠 거랑 똑같다.")
	Snd.music("sad")
	await s("gangmu", "......")
	await s("gangmu", "...웃을 때, 콧등을 찡그리니?")
	await s("sohee", "응? 헤헤, 어떻게 알았어?")
	await s("gangmu", "편지에... 적혀 있었다. 네 아빠가, 잊지 않으려고... 수백 번을 읽은 편지에.")
	c.show_emote(16, 2)
	await s("sohee", "...아빠?")
	await s("gangmu", "늦어서, 미안하다. 소희야.")
	await s("sohee", "아빠!! 나 언덕에 먼저 올라가서 계속 기다렸어! 바람개비도 안 잃어버렸어!")
	await tag("sohee")
	await give("ac_wind")
	m.resume_music()
func ev_morae_fog(_e) -> void:
	if not f("morae_fog"):
		setf("morae_fog")
		await s("morae", "어, 여행자님! 왜 여기 있어요? ...아, 나를 기억해요?")
		await s("haesol", "당연하지. " + ("이름패, 돌려주러 왔어. " if "morae" in G.tags else "") + "샘물이 다시 나와. 네 엄마는 물통을 두 개 들고 나오셔.")
		a("morae").show_emote(16, 2)
		await s("morae", "두 개... 헤헤. 엄마는 바보야. 나 없는데.")
		await s("morae", "이름패는 조금만 더 갖고 있어 주세요. 불러 줄 사람한테 있어야 돌아갈 수 있대요.")
		if not "morae" in G.tags: await tag("morae")      # 예전 저장
	else: await s("morae", "돌아가면 엄마 물 한 통 다 마실 거예요. 배 터져도요!")
func ev_f1(_e) -> void: await s("f1", "우리는 거의 다 '올해의 이름'이었네. 억울하냐고? 글쎄. 그해 겨울 아무도 얼어 죽지 않았다면, 나쁘지만은 않지. ...그래도 가끔은 누가 불러 줬으면 해.")
func ev_f2(_e) -> void: await s("f2", "탑에 사는 분은 우리를 괴롭히지 않네. 그저 날마다 등불 쪽을 보며 운다네. 첫 번째 이름이라더군. 광장 동쪽 돌부처를 보게. 거기 오래된 글씨가 있어.")
func ev_f3(_e) -> void:
	await s("f3", "여기선 배도 안 고프고 졸리지도 않아. 나는 얼마 전에 왔어. 숲에서 버섯을 따는데, 등불이 확 밝아졌거든.")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "(숲의 등불을 켠 날이다.) ...미안해. 꼭 집에 데려다줄게.")
	await s("f3", "응? 왜 미안해? 근데 있지, 내 이름이 뭐였더라?")
func ev_name_stone(_e) -> void:
	if not "ara" in G.tags:
		await s("sys", "이끼 낀 돌부처 밑에 나무패가 끼어 있다. 백 년은 된 것 같다. 뒷면에 서툰 글씨가 있다.")
		await s("sys", "'아라야, 금방 데리러 올게. 불이 그랬어. 이름 하나만 빌려주면 된다고. 조금만 기다려.  - 오라비'")
		await s("yeonhwa", "첫 번째 이름... 아라. 데리러 온다던 사람은, 불이 붙은 순간 동생을 잊었겠구나.")
		await tag("ara")
	else: await s("sys", "돌부처가 온화하게 웃고 있다.")

func ev_tower_deny(_e) -> void: await s("haesol", "저 탑에 무명이 있을 거야. 그 전에... 저 집. 왜 이렇게 가슴이 뛰지? 서쪽의 낯익은 집에 들러 보자.")
func ev_fog_table(_e) -> void: await s("haesol", "밥그릇이 세 개. 먼지 하나 없이 닦여 있다.")
func ev_eunseo(_e) -> void:
	if not f("eunseo_met"):
		setf("eunseo_met")
		a("eunseo").show_emote(20, 2)
		await s("eunseo", "...누구세요? 아니, 잠깐. 그 눈썹...")
		await s("haesol", "(처음 보는 얼굴이다. 그런데 왜, 다리가 떨리지.)")
		await s("eunseo", "해솔이니? 아니면 한별이니? ...미안해라. 엄마가 돼서 못 알아보고.")
		m.world.player.show_emote(16, 3)
		m.dialog.mood("haesol", "sad")
		await s("haesol", "해솔이에요. ...저, 어머니를 기억 못 해요. 하나도요. 죄송해요.")
		await s("eunseo", "괜찮아. 그러라고 한 일인걸. 많이 컸구나. 밥은, 먹고 다니니?")
		await s("haesol", "......네. 밥그릇을... 늘 세 개 놔요. 한별이.")
		await s("eunseo", "그 애는 어릴 때부터 숫자를 못 셌어. ...아니, 제일 잘 세는 아이였네.")
		await s("eunseo", "탑의 그분은 외로운 사람이야. 이름을 부를 수만 있다면. 하지만 백 년 전 일이라 아무도 몰라.")
		await s("eunseo", "이름을 많이 모아 가렴. 열 사람의 이름이면, 불에게도 들릴 거야.")
		if not "ara" in G.tags: await s("eunseo", "광장 동쪽 돌부처에 오래된 패가 끼어 있단다. 아마 그분 것일 거야. 그것만은 꼭 찾아가렴.")
		setf("q_lullaby")
		await s("eunseo", "아, 자장가... 뒷소절이 생각나질 않네. 마을 어딘가에 두고 온 대나무 피리가 있으면 떠오를 텐데.")
		await m.quest("lullaby")
		await s("sys", "모은 이름패: %d / 12. (10개 이상, 그리고 '첫 번째 이름'이 있으면 탑의 꼭대기에서 무언가 달라질지도 모른다.)" % G.tags.size())
		obj("이름패를 모으고, 잊힌 마을 북쪽 망각의 탑을 오르자.")
		m.autosave()
	elif G.has_item("k_flute") and not f("q_lullaby_done"):
		G.add_item("k_flute", -1)
		await s("eunseo", "이 피리... 그래, 그래. 이런 가락이었지.")
		Snd.music("dream")
		await s("eunseo", "♪ 별 하나 솔 하나, 밤이 길어도~")
		await s("haesol", "♪ ...")
		await s("eunseo", "♪ 부르면 온단다, 네 이름 하나면~")
		m.dialog.mood("haesol", "sad")
		await s("haesol", "...뒷소절. 이거였어. 불에 넣었던 거. 어머니가 불러 주던 거였어...")
		await s("eunseo", "기억은 태워도, 함께 부른 사람이 있으면 돌아오는 거란다. 자, 이걸 가져가.")
		await tag("eunseo")
		await give("sw6")
		await m.quest_done("lullaby")
	elif f("q_lullaby_done"): await s("eunseo", "다녀오렴. 한별이랑 같이 와. 밥 해 놓을게. 세 그릇.")
	else: await s("eunseo", "피리는 마을 남쪽 어디쯤에 있을 거야. 다치지 말고.")
func ev_flute(_e) -> void:
	setf("got_flute")
	await give("k_flute")

func ev_tower_hint(_e) -> void: await s("sys", "'빛의 고리는 짝을 부른다. 그러나 하나는 거짓으로 돌아간다.\n탑의 계단은 동쪽에 있다.'")
func ev_quiz_hint(_e) -> void: await s("sys", "'세 석상이 묻는다. 네가 걸어온 길을 기억하는가.\n잊은 자는 지나갈 수 없다.'")
func quiz(n: int, q: String, opts: Array, ans: int) -> void:
	if f("quiz%d" % n):
		await s("sys", "석상의 눈이 은은하게 빛난다.")
		return
	await s("sys", q)
	if await m.choice(opts) == ans:
		setf("quiz%d" % n)
		Snd.jingle("quest")
		await s("sys", "석상의 눈에 빛이 들어왔다.")
		if f("quiz1") and f("quiz2") and f("quiz3"):
			setf("tower_open")
			m.world.shake(2, 0.6)
			m.world.refresh()
			await s("yeonhwa", "문이 열렸어. ...기억한다는 게 이렇게 큰 힘이구나.")
	else:
		Snd.sfx("deny")
		await s("sys", "'잊었구나.' 석상이 차갑게 중얼거린다.")
		if await m.choice(["덤벼드는 그림자와 싸운다", "물러난다"], 1) == 0: await m.battle(["shade", "shade"], {})
		m.resume_music()
func ev_quiz1(_e) -> void: await quiz(1, "'물장수의 딸, 웃으면 보조개가 하나만 파이던 아이의 이름은?'", ["소희", "모래", "고운", "나래"], 1)
func ev_quiz2(_e) -> void: await quiz(2, "'자장가의 뒷소절을 태운 설원의 등불은, 누구를 데려갔는가?'", ["화롯가 여인", "강무", "아무도 데려가지 않았다", "한별"], 2)
func ev_quiz3(_e) -> void: await quiz(3, "'올해, 제비로 뽑힌 이름은 무엇이었는가?'", ["한별", "은서", "무진", "해솔"], 3)
func ev_tengu_boss(_e) -> void:
	await s("sys", "붉은 날개가 계단을 막아선다.")
	await s("haesol", "비켜. 짐이라도 좋아. 무거워도, 내가 들고 갈 거야.")
	await m.battle(["b_tengu"], {"boss": true, "music": "boss"})
	setf("tengu_dead")
	m.world.refresh()
	Snd.music("tower")
	obj("탑의 꼭대기에서 무명과 마주하자.")
	m.autosave()

# ================================================================ 결말
func ev_final_boss(_e) -> void:
	var v: Actor = a("mumyeong")
	if not f("final_talk"):
		await s("sys", "이 앞에서 마지막 싸움이 시작된다. (이름패 %d / 12)" % G.tags.size())
		if await m.choice(["앞으로 나아간다", "아직 준비가 필요하다"], 1) == 1:
			m.world.place(m.world.mark("Z") + Vector2(24, 0), 1)
			return
	setf("final_talk")
	Snd.music("curse")
	await s("mumyeong", "여기까지 왔느냐. 살아 있는 것들은 늘 시끄럽구나.")
	await s("haesol", "한별은 어디 있어!")
	await s("mumyeong", "내 안에. 잊힌 모두와 함께. 이제 헤어질 일은 없다. 아무도 살아 있지 않으면, 아무도 잊지 않으니.")
	await s("gangmu", "그건 지키는 것이 아니다. 가두는 것이다.")
	await s("duri", "외로우면 외롭다고 하지! 왜 세상을 끄는데!")
	await s("mumyeong", "......백 년 동안 말했다. 들은 자가 없었을 뿐이다.")
	await m.battle(["b_mumyeong"], {"boss": true, "music": "final"})
	Snd.music("melan")
	v.show_emote(20, 2)
	await s("mumyeong", "어째서... 쓰러지지 않느냐. 고작 산 자의 기억 따위로...")
	if G.tags.size() >= 10 and "ara" in G.tags: await true_end(v)
	else: await normal_end()

func normal_end() -> void:
	await s("mumyeong", "이기더라도 소용없다. 밤은 끝나지 않아. 불을 켜려면... 이름이 필요하지. 언제나처럼.")
	await s("yeonhwa", "꺼진 대등불을 되살리려면... 이름 하나가 통째로 필요해.")
	await s("gangmu", "기억이라면 내 것을 써라. 이번에는 나누어 태우자.")
	await s("duri", "내 것도! 떡 훔친 기억, 엄청 많단 말이야!")
	await s("yeonhwa", "...안 돼. 조각으로는 불 하나를 겨우 살렸어. 지금은 네 불이 다 꺼졌고, 우리 기억을 전부 부어도 모자라.")
	await s("duri", "그래도 이름은 안 돼! 이제 그런 건 그만하기로 했잖아!")
	m.dialog.mood("haesol", "sad")
	await s("haesol", "...응. 이걸로 그만이야. 마지막 하나만.")
	await s("haesol", "올해 뽑힌 이름은 '해솔'이었어. 원래대로 돌려놓는 것뿐이야.")
	await s("duri", "싫어. 네가 없으면, 난 왜 여기 있는지도 잊어버리잖아.")
	await s("haesol", "두리야. 그럼 떡을 하나만 더 훔쳐 줘. 누구 몫인지 몰라도 돼.")
	await s("gangmu", "해솔! 안 된다!")
	await s("haesol", "한별을 부탁해요. 밥그릇은... 세 개 놔 달라고 전해 주세요.")
	await m.flash(Color(1, 0.8, 0.4), 2.0)
	Snd.music("ending", 1.5)
	await m.fade_out(0.5)
	await m.narrate(["새벽이 왔다.", "안개가 걷히고, 샘이 솟고, 눈이 녹았다.\n사라졌던 이들 중 몇몇은 집으로 돌아왔다.", "여울마을의 한별은 아침마다 밥그릇을 세 개 놓는다.\n하나는 자기 것. 하나는 어머니 것.", "나머지 하나가 누구의 것인지는, 아무도 모른다.", "다만 한별은 그 그릇을 가장 먼저 닦는다.", "등불은 오늘도 따뜻하게 타오르고 있다."])
	setf("saw_normal")
	await m.credits("등불의 결말", "이름패 10개와 '첫 번째 이름'을 찾으면 다른 새벽을 만날 수 있습니다.")

func true_end(v: Actor) -> void:
	await s("haesol", "당신에게도 있어요. 불러 줄 이름이.")
	await s("mumyeong", "없다. 백 년 전에 재가 되었다.")
	await s("haesol", "아니요. 여기 있어요. 당신 오라비가 숨겨 둔 거예요. 데리러 오겠다고 써 놓고, 불이 붙는 순간 잊어버려서... 못 온 거예요.")
	v.show_emote(22, 2)
	await s("mumyeong", "그런... 거짓말...")
	Snd.music("dream")
	await s("haesol", "늦었지만, 데리러 왔어요. 아라.")
	await m.flash(Color.WHITE, 1.4)
	var pos := v.position
	v.visible = false
	var ar: Actor = m.spawn("ara", pos, 0)
	await s("ara", "아... 아아. 맞아. 그런 이름이었어. 오빠가, 강가에서 부르던...")
	ar.show_emote(16, 2)
	await s("ara", "미안해. 미안해요... 나는 그냥, 누가 불러 주기를...")
	Snd.music("curse")
	m.world.shake(4, 1.5)
	Snd.sfx("explosion")
	await s("flame", "누가. 멋대로. 땔감을. 빼 가느냐.")
	await s("yeonhwa", "등불이... 말을 해?!")
	await s("ara", "첫 불씨야! 오빠에게 속삭인 것도 저거였어. '이름 하나만 주면 밤을 막아 주마'라고...!")
	await s("flame", "백 년을 먹었다. 달콤한 이름들. 너희도 이리 오너라. 따뜻하게 해 주마.")
	await s("haesol", "...그래서 옛 기록에 안개가 없었던 거야. 밤이 무서워서 불을 켠 게 아니야. 불을 켜게 하려고, 네가 밤을 무섭게 만든 거야.")
	await m.fade_out(0.5)
	m.load_map("flame")
	m.world.place(m.world.mark("S"), 1)
	await m.fade_in(0.5)
	await s("haesol", ", ".join(G.tags.map(func(x): return DB.TAGS[x][0])) + "...\n들려요? 지금 모두의 이름을 부르고 있어요!")
	var hb: Actor = m.spawn("hanbyeol", m.world.player.position + Vector2(22, 4), 1)
	Snd.jingle("join")
	hb.show_emote(18, 2)
	await s("hanbyeol", "들려. 엄청 시끄럽게 들려, 해솔.")
	m.dialog.mood("haesol", "smile")
	await s("haesol", "한별...!")
	await s("hanbyeol", "잔소리는 나중에! 다들 등 뒤에 있어. 이름 불린 사람들 전부. 자, 끝내고 집에 가자!")
	await s("sys", "기억한 이름들이 등을 받쳐 준다. (매 턴 체력 회복)")
	G.heal_all()
	await m.battle(["b_flame"], {"boss": true, "music": "final", "bless": true, "bg": "ash"})
	Snd.music("", 0.6)
	await s("flame", "어두워... 어둡다... 이름을... 하나만...")
	m.dialog.mood("haesol", "")
	await s("haesol", "너에게도 이름을 지어 줄 사람이 있었다면 좋았을 텐데. 잘 자. 이제 우리는, 스스로 밝힐게.")
	await m.flash(Color.WHITE, 2.4)
	setf("dawn")
	setf("saw_true")
	await m.fade_out(0.6)
	Snd.music("ending2", 1.5)
	await m.narrate(["백 년 만에, 등불 없이 아침이 왔다.", "안개는 그저 안개였다. 해가 뜨자 걷혔다.", "잊힌 사람들이 숲길로, 사막으로, 눈 덮인 고개로 걸어 나왔다.\n집집마다 문이 열리고,\n이름을 부르는 소리가 온종일 그치지 않았다.", "숲 너머 어느 집 앞에서는,\n주인을 못 찾던 작은 신발을 한 아이가 신고 들어갔다."])
	m.load_map("dream")
	var wd: World = m.world
	var c := wd.mark("S")
	wd.place(c + Vector2(-20, 34), 3)
	for x in wd.followers: x.visible = false
	hb = m.spawn("hanbyeol", c + Vector2(8, 34), 2)
	var es: Actor = m.spawn("eunseo", c + Vector2(-6, 14), 0)
	var gm: Actor = m.spawn("gangmu", c + Vector2(78, 30), 3)
	var sh: Actor = m.spawn("sohee", c + Vector2(96, 30), 2)
	var dr: Actor = m.spawn("duri", c + Vector2(-86, 40), 2)
	var br: Actor = m.spawn("boss_racoon", c + Vector2(-104, 40), 3)
	var yh: Actor = m.spawn("yeonhwa", c + Vector2(-70, -26), 0)
	var mj: Actor = m.spawn("mujin", c + Vector2(66, -30), 0)
	var ar2: Actor = m.spawn("ara", c + Vector2(40, -40), 0)
	var dm: Actor = m.spawn("dmother", c + Vector2(-46, 60), 3)
	var mo: Actor = m.spawn("morae", c + Vector2(-28, 60), 1)
	await m.fade_in(1.2)
	await s("sohee", "아빠, 여기까지 와 봐! 바람개비 엄청 잘 돌아!")
	sh.show_emote(27, 2)
	await s("gangmu", "간다. ...몇 번이라도, 간다.")
	br.show_emote(18, 2)
	await s("duri", "왕초, 이 떡은 훔친 거 아니야. 받은 거야. 진짜라니까!")
	await s("yeonhwa", "벽의 빈칸, 오늘로 전부 채웠어. 다음 책의 제목은... '잊지 않은 사람들'로 할까.")
	if f("camp2"): await s("yeonhwa", "첫 책의 맨 앞장에 적을 이름도 찾았어. 스승님이 화를 내시더라. 왜 이제 왔냐고.")
	mj.show_emote(20, 2)
	await s("mujin", "마흔세 명의 집을 돌고 왔다. 문전박대가 서른, 따귀가 열둘. 한 사람은... 차를 주더구나.")
	ar2.show_emote(18, 2)
	await s("ara", "강가에 오빠 이름으로 나무를 심었어. 이제 내가 매일 부르러 갈 차례야.")
	await s("dmother", "물통을 두 개 들고 왔어요. 이제는 왜 두 개인지 알아요.")
	mo.show_emote(27, 2)
	await s("morae", "여행자님! 약속한 물이요! 남기면 안 돼요!")
	m.dialog.mood("haesol", "smile")
	if "morae" in G.tags: await s("haesol", "나도 약속 지킬게. 자, 네 이름패.")
	mo.face(dm.position)
	await s("morae", "헤헤. ...엄마, 나 한 번만 더 불러 줘.")
	await s("dmother", "모래야. 모래야. 우리 모래야.")
	es.show_emote(27, 2)
	await s("eunseo", "해솔아, 한별아. 밥 먹자. 식겠다.")
	hb.show_emote(21)
	await s("hanbyeol", "세 그릇이지?")
	await s("haesol", "응. 세 그릇.")
	await s("hanbyeol", "있잖아, 우리 오늘 하루만 이름패 바꿀래?")
	await s("haesol", "...절대 안 돼.")
	hb.show_emote(18, 2)
	await w(0.8)
	yh.show_emote(18, 1.5)
	gm.dir = 3
	dr.show_emote(6, 1.5)
	await w(1.2)
	await m.fade_out(1.6)
	await m.credits("새벽의 결말", "모든 이름을 기억해 주셔서 감사합니다.")

# ================================================================ 살펴보기 (맵 담당)
## 북쪽 고개: 샘이 돌아온 소식을 나딤에게 전하기 전에는 떠나지 않는다
func ev_snow_deny2(e) -> void:
	if f("ch2_done"): await s("haesol", "떠나기 전에 샘가의 나딤 씨에게 먼저 소식을 전하자.")
	else: await ev_snow_deny(e)

## 잠긴 집의 문
func ev_shut_door(e) -> void:
	if G.map_id == "yeoul":
		if f("nightfall"): await s("haesol", "문틈으로 이름 부르는 소리가 샌다. 하나, 둘. ...빠진 사람은 없는 것 같다.")
		elif f("depart"): await s("haesol", "문이 닫혀 있다. 문패에 적힌 이름을 한 번씩 소리 내어 읽었다.")
		else: await s("haesol", "등불제 준비로 다들 나가 있나 보다.")
	elif G.map_id == "dtown":
		await s("haesol", "안은 서늘해 보인다. 문턱에 물그릇이 엎어져 있다. 비어 있으면 뒤집어 두는 모양이다." if not f("ch2_done") else "문턱의 물그릇에 물이 찰랑인다.")
	elif G.map_id == "stown":
		await s("haesol", "얼음 벽 너머로 웃음소리가 들린다. 문을 열면 추울 테니 그냥 두자.")
	elif G.map_id == "fogtown":
		await s("haesol", ["문이 있는데 손잡이가 없다. 드나들 일이 없었던 것처럼.", "안에 불빛은 없다. 신발 한 켤레가 문 쪽을 보고 놓여 있다."][hash(e.uid) % 2])
	else: await s("haesol", "잠겨 있다.")

func ev_look_road(_e) -> void:
	if f("nightfall"): await s("haesol", "'북쪽 여울마을. 남쪽 푸른숲.' 어두워서 손으로 더듬어 읽었다.")
	elif f("depart"): await s("haesol", "'북쪽 여울마을. 남쪽 푸른숲.' 아래쪽에 키를 잰 금이 두 줄 있다. 나란히. 이제 나만 안다.")
	else: await s("haesol", "'북쪽 여울마을. 남쪽 푸른숲.' 아래쪽에 키를 잰 금이 두 줄 있다. 한별이 늘 반 뼘 우겼다.")
func ev_look_frog(_e) -> void: await s("haesol", "이끼 낀 두꺼비 석상. 입안에 도토리가 가득하다." + (" 사당에 불이 돌아온 뒤로 하나 더 늘었다." if f("ch1_done") else " 누가 매일 넣어 두는 걸까."))
func ev_look_loot(_e) -> void:
	if f("duri_in"): await s("duri", "그건 빌린 거야! 언젠가 돌려줄... 숟가락은 빼고.")
	else: await s("haesol", "숟가락, 단추, 떡시루. 훔친 물건치고는 가지런히 정리되어 있다.")
func ev_look_shrine(_e) -> void: await s("sys", "'봄에 켠 불은 꽃보다 먼저 피고, 꽃보다 늦게 진다.'\n그 아래에 작은 손자국이 여럿 찍혀 있다.")
func ev_look_lion(_e) -> void:
	if f("nightfall"): await s("haesol", "돌사자의 뺨이 차다. 해가 없으니 모래도 울지 않는다.")
	elif f("ch2_done"): await s("haesol", "돌사자의 발치에 물기가 돈다. 바람이 불어도 이제 우는 소리로 들리지 않는다.")
	else: await s("haesol", "모래에 반쯤 닳은 돌사자. 귀를 대면 우는 소리가 난다. 바람이겠지.")
func ev_look_mural1(_e) -> void: await s("haesol", "사람들이 줄지어 서 있는 벽화다. 저마다 나무패를 하나씩 쥐었다. 맨 끝의 아이만 뒤를 돌아보고 있다.")
func ev_look_mural2(_e) -> void: await s("haesol", "불 둘레에서 춤추는 벽화다. 세어 보니 그림자가 사람보다 하나 많다.")
func ev_look_pass(_e) -> void: await s("haesol", "'북쪽 눈마루. 남쪽 마른나루.' 눈을 털어 내니 작은 글씨가 더 있다. '쉬었다 가도 고개는 안 도망간다.'")
func ev_look_fire(_e) -> void:
	if f("nightfall"): await s("haesol", "마을 사람들이 돌아가며 장작을 넣는다. 이 불은 나무만 먹고도 잘 탄다.")
	else: await s("haesol", "모닥불이 탄다. 손을 쬐니 소금 냄새가 난다. 이름도 소원도 넣지 않는, 그냥 불이다.")
func ev_look_lake(_e) -> void: await s("sys", "'첫 미끄럼에 상자를 노리면 바위만 만난다.\n바위 사이로 올라가 멈추고, 거기서 상자를 보라.'")
func ev_look_iceheart(_e) -> void: await s("haesol", "얼음 속에 꽃 한 송이가 피어 있다. 언제부터였는지는 모르겠다. 시들 틈도 없었나 보다." if not f("ch3_done") else "얼음이 조금 녹아 꽃잎 끝이 밖으로 나왔다. 만지지 않기로 했다.")
func ev_look_kiln(_e) -> void: await s("haesol", "가마가 낮게 웅웅거린다. 선반에 금 간 그릇이 놓여 있다. 버리지 않고 금을 메워 두었다.")
func ev_look_swords(_e) -> void: await s("haesol", "부러진 칼이 한 통 가득하다. 칼자루마다 다른 천이 감겨 있다. 다들 놓치고 싶지 않았던 모양이다.")
func ev_look_crater(_e) -> void: await s("haesol", "비석의 글자가 열기에 뭉개졌다. '돌아'까지만 읽힌다. 돌아가라, 일까. 돌아오라, 일까.")
func ev_look_summit1(_e) -> void: await s("haesol", "아무것도 새겨지지 않은 비석이다. 먼지가 없다. 누군가 자주 쓰다듬은 것처럼.")
func ev_look_summit2(_e) -> void: await s("haesol", "비석 뒷면에 짧은 금이 빼곡하다. 날을 센 자국이다. 백 줄까지 세다가 그만두었다.")

## 낯익은 집
func ev_look_fogbed1(_e) -> void: await s("haesol", "작은 베개가 두 개. 가운데가 똑같이 눌려 있다.")
func ev_look_fogbed2(_e) -> void: await s("haesol", "이불 한쪽만 구겨져 있다. 다른 쪽은 언제라도 누울 수 있게 펴 두었다.")
func ev_look_fogshelf(_e) -> void: await s("haesol", "우리 집에서는 비어 있던 맨 아래 칸에 그림책이 꽂혀 있다. 책장을 넘긴 자리가 닳았다.")
func ev_look_fogdrawer(_e) -> void: await s("haesol", "아이 옷이 크기별로 개어 있다. 한 살, 두 살... 다섯 살 다음은 어림으로 지은 것 같다. 소매가 조금 길다." if f("eunseo_met") else "아이 옷이 개어 있다. 남의 서랍인데, 자꾸 손이 간다.")

## 석상의 물음: 틀린 물음마다 비석에 단서가 떠오른다
func _ask(n: int, e) -> void:
	await call("ev_quiz%d" % n, e)
	if not f("quiz%d" % n): setf("quiz_miss%d" % n)
func ev_ask1(e) -> void: await _ask(1, e)
func ev_ask2(e) -> void: await _ask(2, e)
func ev_ask3(e) -> void: await _ask(3, e)
func ev_ask_hint(e) -> void:
	await ev_quiz_hint(e)
	for x in [[1, "'첫째 물음. 마른나루의 샘가에서, 꼭 돌려 달라며 이름패를 맡긴 아이가 있었다.'"], [2, "'둘째 물음. 설원의 불에 네가 넣은 것은 노래 한 조각. 그날 우는 사람은 없었다.'"], [3, "'셋째 물음. 불에 던져진 패의 글자와, 그 패를 지닌 아이의 이름은 달랐다.'"]]:
		if f("quiz_miss%d" % x[0]) and not f("quiz%d" % x[0]): await s("sys", x[1])
