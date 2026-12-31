extends Node
## 정적 게임 데이터: 캐릭터, 기술, 아이템, 적, 이름패, 의뢰.

const CH := "res://assets/Actor/Character/%s/SpriteSheet.png"
const FACE := "res://assets/Actor/Character/%s/Faceset.png"

# ---------------------------------------------------------------- 속성
const ELEMS := ["slash", "pierce", "blunt", "fire", "ice", "volt", "light", "dark"]
const ELEM_NAME := {"slash": "참격", "pierce": "관통", "blunt": "타격", "fire": "불", "ice": "얼음", "volt": "번개", "light": "빛", "dark": "어둠"}
const ELEM_COL := {"slash": Color("d8dee9"), "pierce": Color("c9a36a"), "blunt": Color("b48a78"), "fire": Color("ff7a3c"), "ice": Color("7fd7ff"), "volt": Color("ffe14d"), "light": Color("fff6c2"), "dark": Color("b77ae0")}
const ELEM_ICON := {
	"slash": "Items/WeaponCharacter/Katana/Sprite", "pierce": "Items/WeaponCharacter/Lance2/Sprite", "blunt": "Items/WeaponCharacter/Club/Sprite",
	"fire": "Items/Equipment/Book/BookFire", "ice": "Items/Equipment/Book/BookIce", "volt": "Items/Equipment/Book/BookThunder", "light": "Items/Equipment/Book/BookLight", "dark": "Items/Equipment/Book/BookDarkness"}

# ---------------------------------------------------------------- 등장인물 (이름, 스프라이트)
const PEOPLE := {
	"haesol": ["해솔", "Boy"], "duri": ["두리", "MaskRacoon"], "yeonhwa": ["연화", "SorcererBlack"], "gangmu": ["강무", "SamuraiBlue"],
	"hanbyeol": ["한별", "Child"], "mujin": ["무진", "Master"], "mask": ["하얀 가면", "NinjaMasked"], "mumyeong": ["무명", "Spirit"],
	"ara": ["아라", "Princess"], "eunseo": ["은서", "Woman"], "morae": ["모래", "EggGirl"], "sohee": ["소희", "Cavegirl2"],
	"boss_racoon": ["왕초 너구리", "MaskGoldRacoon"],
	"granny": ["약초 할멈", "OldWoman"], "smith": ["대장장이 쇠돌", "Villager3"], "merchant": ["보부상 만복", "Noble"], "farmer": ["농부 덕배", "Villager4"],
	"fisher": ["낚시꾼 을수", "OldMan3"], "aunt": ["옆집 아주머니", "Villager6"], "guard": ["문지기 돌쇠", "FighterWhite"], "kid": ["꼬마 콩이", "EggBoy"],
	"sultan": ["촌장 하심", "Sultan2"], "dmother": ["물장수 나딤", "Sultan"], "dtrader": ["상인 자밀", "Inspector"], "hunter": ["사냥꾼 라온", "Hunter"], "dguard": ["유적지기", "Statue"],
	"eskimo": ["촌장 눈솔", "OldMan2"], "sgirl": ["썰매지기 고드름", "Eskimo"], "sshop": ["털옷장수 포근", "NinjaEskimo"], "swoman": ["화롯가 여인", "Villager5"],
	"vsmith": ["불가마 장인 화로", "Caveman"], "vmonk": ["수행승 각우", "Monk2"], "vshop": ["떠돌이 상인", "CamouflageRed"],
	"f1": ["잊힌 노인", "OldMan"], "f2": ["잊힌 검객", "Samurai"], "f3": ["잊힌 아이", "Villager"], "fshop": ["잊힌 상인", "CamouflageGreen"],
	"narr": ["", ""], "voice": ["???", ""], "flame": ["첫 불씨", "Flam"], "sys": ["", ""]}

## 표정마다 다른 얼굴 그림. ""은 평소 얼굴이고, 여기 없는 표정은 평소 얼굴로 나온다
const MOODS := {
	"haesol": {"": "FacesetCalm", "sad": "FacesetSad", "smile": "Faceset"},
	"hanbyeol": {"": "Faceset", "calm": "FacesetCalm"}}

func face_of(who: String, mood := "") -> Texture2D:
	if MOODS.has(who):
		var m: Dictionary = MOODS[who]
		var x := held((CH % PEOPLE[who][1]).replace("SpriteSheet", m.get(mood, m[""])))
		if x: return x
	if who == "flame": return tex("Actor/Boss/GiantFlam/Faceset")
	if who == "mumyeong": return tex("Actor/Boss/GiantSpirit/Faceset")
	if not PEOPLE.has(who) or PEOPLE[who][1] == "": return null
	return faceset(PEOPLE[who][1])

func name_of(who: String) -> String:
	return PEOPLE[who][0] if PEOPLE.has(who) else who

## 그리기 함수에서 쓰는 텍스처는 반드시 캐시에 붙잡아 둔다 (임시 참조는 그려지기 전에 해제된다).
var _tex := {}
func faceset(spr: String) -> Texture2D: return held(FACE % spr)
func chsheet(spr: String) -> Texture2D: return held(CH % spr)
func held(p: String) -> Texture2D:
	if not _tex.has(p): _tex[p] = load(p) if ResourceLoader.exists(p) else null
	return _tex[p]
func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		var p := "res://assets/%s.png" % path
		_tex[path] = load(p) if ResourceLoader.exists(p) else null
		if _tex[path] == null: push_error("missing texture " + p)
	return _tex[path]

# ---------------------------------------------------------------- 아군
# base / growth : hp mp atk mag def res spd
const HEROES := {
	"haesol": {"name": "해솔", "job": "등불지기", "spr": "Boy", "wtype": "sword", "elem": "slash",
		"base": [66, 16, 9, 8, 8, 7, 10], "grow": [11.0, 2.5, 2.0, 1.75, 1.5, 1.4, 0.85],
		"learn": {1: ["flash_cut"], 2: ["warm_light"], 5: ["twin_cut"], 8: ["light_wave"], 11: ["courage"], 14: ["dawn_blade"], 17: ["beacon"], 19: ["thousand_names"]},
		"desc": "여울마을의 견습 등불지기. 검과 빛으로 싸운다."},
	"duri": {"name": "두리", "job": "도깨비 도둑", "spr": "MaskRacoon", "wtype": "club", "elem": "blunt",
		"base": [56, 18, 9, 8, 6, 7, 14], "grow": [9.4, 2.6, 1.95, 1.75, 1.25, 1.4, 1.1],
		"learn": {1: ["steal", "spark"], 5: ["sand_throw"], 7: ["triple_club"], 10: ["volt_ring"], 13: ["armor_break"], 16: ["wind_step"], 18: ["goblin_storm"], 20: ["jackpot"]},
		"desc": "너구리굴의 도둑. 번개 방망이로 적을 교란한다."},
	"yeonhwa": {"name": "연화", "job": "떠돌이 술사", "spr": "SorcererBlack", "wtype": "staff", "elem": "blunt",
		"base": [50, 26, 6, 11, 5, 9, 9], "grow": [8.2, 3.6, 1.1, 2.3, 1.05, 1.8, 0.8],
		"learn": {1: ["ember", "frost", "heal"], 8: ["fire_field"], 10: ["cleanse"], 12: ["heal_all"], 14: ["ice_field"], 17: ["revive"], 19: ["phoenix"], 21: ["absolute_zero"]},
		"desc": "지워진 이름을 좇는 학자. 불과 얼음, 치유를 다룬다."},
	"gangmu": {"name": "강무", "job": "옛 호위무사", "spr": "SamuraiBlue", "wtype": "spear", "elem": "pierce",
		"base": [82, 12, 11, 6, 10, 6, 7], "grow": [13.6, 2.0, 2.15, 1.25, 1.9, 1.2, 0.65],
		"learn": {1: ["pierce_thrust", "guard_stance"], 12: ["dark_spear"], 14: ["iron_wall"], 16: ["sweep"], 18: ["blood_oath"], 20: ["black_moon"]},
		"desc": "설원의 등불을 지키던 무사. 창과 어둠의 팔로 동료를 지킨다."},
}

# ---------------------------------------------------------------- 기술
# kind: phys / mag / heal / buff ; tgt: one all ally allies self dead
# 전투 중 회복은 한 번에 최대 체력의 30~45%쯤이다. 더 크면 우두머리전이 늘 가득 찬 체력으로 끝나 긴장이 사라진다 (tests/sim.gd 로 잰다)
const FIELD_HEAL := 2.0      # 전투 밖(메뉴)에서는 기술 회복량이 두 배
const SKILLS := {
	"attack": {"name": "공격", "mp": 0, "kind": "phys", "elem": "weapon", "pow": 1.0, "tgt": "one", "fx": "slash1", "desc": "무기로 공격한다."},
	# 해솔
	"flash_cut": {"name": "섬광 베기", "mp": 4, "kind": "phys", "elem": "light", "pow": 1.45, "tgt": "one", "fx": "arc", "desc": "빛을 두른 검격. 적 하나에게 빛 피해."},
	"warm_light": {"name": "온기", "mp": 5, "kind": "heal", "elem": "light", "pow": 1.5, "tgt": "ally", "fx": "spark", "desc": "아군 하나의 체력 회복. 전투 밖에서는 두 배."},
	"twin_cut": {"name": "쌍섬", "mp": 6, "kind": "phys", "elem": "slash", "pow": 0.85, "hits": 2, "tgt": "one", "fx": "cutx", "desc": "두 번 베어 약점을 연달아 찌른다."},
	"light_wave": {"name": "등불의 파도", "mp": 10, "kind": "phys", "elem": "light", "pow": 1.25, "tgt": "all", "fx": "circle_o", "desc": "적 전체에게 빛 피해."},
	"courage": {"name": "용기 북돋기", "mp": 9, "kind": "buff", "tgt": "allies", "fx": "aura", "add": {"atkup": 4}, "desc": "아군 전체의 공격력을 올린다."},
	"dawn_blade": {"name": "여명검", "mp": 14, "kind": "phys", "elem": "light", "pow": 2.7, "tgt": "one", "fx": "circ_slash", "desc": "새벽빛을 모은 강력한 일격."},
	"beacon": {"name": "길잡이 불빛", "mp": 16, "kind": "buff", "tgt": "allies", "fx": "circle_o", "add": {"regen": 5, "defup": 4}, "desc": "아군 전체 방어 상승, 매 턴 체력 회복."},
	"thousand_names": {"name": "천 개의 이름", "mp": 30, "kind": "phys", "elem": "light", "pow": 0.9, "hits": 3, "tgt": "all", "fx": "circle_s", "desc": "모든 이름을 부른다. 적 전체에 빛 피해 3회."},
	# 두리
	"steal": {"name": "슬쩍", "mp": 2, "kind": "phys", "elem": "blunt", "pow": 0.7, "tgt": "one", "fx": "claw", "steal": true, "desc": "피해를 주며 물건을 훔친다. 적마다 한 번."},
	"spark": {"name": "번개 방망이", "mp": 5, "kind": "mag", "elem": "volt", "pow": 2.0, "tgt": "one", "fx": "thunder", "desc": "적 하나에게 번개 피해."},
	"sand_throw": {"name": "모래 뿌리기", "mp": 5, "kind": "phys", "elem": "blunt", "pow": 0.6, "tgt": "one", "fx": "smoke", "add": {"blind": 3, "atkdn": 3}, "desc": "적의 명중과 공격력을 떨어뜨린다."},
	"triple_club": {"name": "우당탕 난타", "mp": 9, "kind": "phys", "elem": "blunt", "pow": 0.62, "hits": 3, "tgt": "one", "fx": "claw", "desc": "방망이로 세 번 두들긴다."},
	"volt_ring": {"name": "낙뢰 고리", "mp": 11, "kind": "mag", "elem": "volt", "pow": 1.6, "tgt": "all", "fx": "thunder", "desc": "적 전체에게 번개 피해."},
	"armor_break": {"name": "빈틈 털기", "mp": 8, "kind": "phys", "elem": "blunt", "pow": 1.1, "tgt": "one", "fx": "claw2", "add": {"defdn": 4}, "desc": "피해를 주고 방어를 크게 낮춘다."},
	"wind_step": {"name": "바람 걸음", "mp": 12, "kind": "buff", "tgt": "allies", "fx": "smoke", "add": {"spdup": 4}, "desc": "아군 전체의 속도를 올린다."},
	"goblin_storm": {"name": "도깨비 폭풍", "mp": 20, "kind": "mag", "elem": "volt", "pow": 1.25, "hits": 2, "tgt": "all", "fx": "thunder", "desc": "적 전체에게 번개 피해 2회."},
	"jackpot": {"name": "대박 치기", "mp": 18, "kind": "phys", "elem": "blunt", "pow": 3.0, "tgt": "one", "fx": "explosion", "crit": 0.4, "desc": "치명타가 잘 터지는 혼신의 한 방."},
	# 연화
	"ember": {"name": "불꽃 부적", "mp": 5, "kind": "mag", "elem": "fire", "pow": 1.5, "tgt": "one", "fx": "flam", "desc": "적 하나에게 불 피해."},
	"frost": {"name": "서리 부적", "mp": 5, "kind": "mag", "elem": "ice", "pow": 1.5, "tgt": "one", "fx": "ice", "desc": "적 하나에게 얼음 피해."},
	"heal": {"name": "아물림", "mp": 4, "kind": "heal", "elem": "light", "pow": 0.7, "tgt": "ally", "fx": "spark", "desc": "아군 하나의 체력 회복. 전투 밖에서는 두 배."},
	"fire_field": {"name": "불바다", "mp": 12, "kind": "mag", "elem": "fire", "pow": 1.3, "tgt": "all", "fx": "explosion", "add": {"burn": 3}, "chance": 0.4, "desc": "적 전체에게 불 피해. 화상을 입힌다."},
	"cleanse": {"name": "맑은 물", "mp": 6, "kind": "heal", "elem": "light", "pow": 0.4, "tgt": "ally", "fx": "water", "cure": true, "desc": "조금 회복하고 해로운 상태를 모두 없앤다."},
	"heal_all": {"name": "단비", "mp": 15, "kind": "heal", "elem": "light", "pow": 0.6, "tgt": "allies", "fx": "water", "desc": "아군 전체의 체력 회복. 전투 밖에서는 두 배."},
	"ice_field": {"name": "눈보라", "mp": 14, "kind": "mag", "elem": "ice", "pow": 1.4, "tgt": "all", "fx": "iceb", "add": {"spddn": 3}, "chance": 0.6, "desc": "적 전체에게 얼음 피해. 속도를 늦춘다."},
	"revive": {"name": "이름 부르기", "mp": 18, "kind": "heal", "elem": "light", "pow": 1.6, "tgt": "dead", "fx": "spirit", "desc": "쓰러진 동료를 일으킨다."},
	"phoenix": {"name": "연꽃 불새", "mp": 24, "kind": "mag", "elem": "fire", "pow": 3.1, "tgt": "one", "fx": "explosion", "add": {"burn": 4}, "desc": "적 하나를 불태우는 비술."},
	"absolute_zero": {"name": "영원의 겨울", "mp": 30, "kind": "mag", "elem": "ice", "pow": 2.2, "tgt": "all", "fx": "ice", "desc": "적 전체에게 거대한 얼음 피해."},
	# 강무
	"pierce_thrust": {"name": "꿰뚫기", "mp": 5, "kind": "phys", "elem": "pierce", "pow": 1.6, "tgt": "one", "fx": "cut", "desc": "창으로 깊게 찌른다."},
	"guard_stance": {"name": "내 뒤로", "mp": 4, "kind": "buff", "tgt": "self", "fx": "shield_b", "add": {"taunt": 3, "defup": 3}, "desc": "동료 대신 맞고 방어↑. 전체 공격도 줄인다."},
	"dark_spear": {"name": "그늘 창", "mp": 8, "kind": "phys", "elem": "dark", "pow": 1.9, "tgt": "one", "fx": "boost", "desc": "어둠에 물든 팔로 찌른다. 어둠 피해."},
	"iron_wall": {"name": "철벽", "mp": 10, "kind": "buff", "tgt": "allies", "fx": "shield_y", "add": {"defup": 4}, "desc": "아군 전체의 방어를 올린다."},
	"sweep": {"name": "반월 쓸기", "mp": 11, "kind": "phys", "elem": "pierce", "pow": 1.3, "tgt": "all", "fx": "arc", "desc": "적 전체를 창으로 쓸어낸다."},
	"blood_oath": {"name": "피의 맹세", "mp": 10, "kind": "phys", "elem": "dark", "pow": 2.6, "tgt": "one", "fx": "boost", "recoil": 0.15, "desc": "체력을 깎아 강력한 어둠 피해를 준다."},
	"black_moon": {"name": "흑월", "mp": 22, "kind": "phys", "elem": "dark", "pow": 1.9, "tgt": "all", "fx": "boost", "desc": "적 전체를 어둠으로 벤다."},
	# 적 기술
	"e_bite": {"name": "물어뜯기", "mp": 0, "kind": "phys", "elem": "slash", "pow": 1.3, "tgt": "one", "fx": "claw"},
	"e_tackle": {"name": "몸통 박치기", "mp": 0, "kind": "phys", "elem": "blunt", "pow": 1.45, "tgt": "one", "fx": "smoke"},
	"e_poison": {"name": "독 뿜기", "mp": 0, "kind": "mag", "elem": "dark", "pow": 0.7, "tgt": "one", "fx": "plant", "add": {"poison": 4}, "chance": 0.75},
	"e_spore": {"name": "포자 구름", "mp": 0, "kind": "mag", "elem": "dark", "pow": 0.5, "tgt": "all", "fx": "plant", "add": {"poison": 3}, "chance": 0.5},
	"e_fire": {"name": "화염탄", "mp": 0, "kind": "mag", "elem": "fire", "pow": 1.3, "tgt": "one", "fx": "flam", "add": {"burn": 3}, "chance": 0.3},
	"e_fire_all": {"name": "불보라", "mp": 0, "kind": "mag", "elem": "fire", "pow": 0.95, "tgt": "all", "fx": "explosion", "add": {"burn": 3}, "chance": 0.25},
	"e_ice": {"name": "얼음 가시", "mp": 0, "kind": "mag", "elem": "ice", "pow": 1.3, "tgt": "one", "fx": "ice", "add": {"spddn": 3}, "chance": 0.4},
	"e_ice_all": {"name": "혹한의 숨결", "mp": 0, "kind": "mag", "elem": "ice", "pow": 0.95, "tgt": "all", "fx": "iceb", "add": {"spddn": 3}, "chance": 0.35},
	"e_freeze": {"name": "얼려 가두기", "mp": 0, "kind": "mag", "elem": "ice", "pow": 0.8, "tgt": "one", "fx": "iceb", "add": {"stun": 1}, "chance": 0.7},
	"e_volt": {"name": "전격", "mp": 0, "kind": "mag", "elem": "volt", "pow": 1.35, "tgt": "one", "fx": "thunder"},
	"e_dark": {"name": "그늘 손길", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.3, "tgt": "one", "fx": "boost"},
	"e_dark_all": {"name": "망각의 안개", "mp": 0, "kind": "mag", "elem": "dark", "pow": 0.9, "tgt": "all", "fx": "boost", "add": {"atkdn": 3}, "chance": 0.35},
	"e_sand": {"name": "모래 폭풍", "mp": 0, "kind": "mag", "elem": "blunt", "pow": 0.8, "tgt": "all", "fx": "smoke", "add": {"blind": 2}, "chance": 0.4},
	"e_rock": {"name": "바위 던지기", "mp": 0, "kind": "phys", "elem": "blunt", "pow": 1.6, "tgt": "one", "fx": "rock"},
	"e_quake": {"name": "땅울림", "mp": 0, "kind": "phys", "elem": "blunt", "pow": 0.95, "tgt": "all", "fx": "spike"},
	"e_slash": {"name": "일섬", "mp": 0, "kind": "phys", "elem": "slash", "pow": 1.6, "tgt": "one", "fx": "arc"},
	"e_slash_all": {"name": "쌍검 난무", "mp": 0, "kind": "phys", "elem": "slash", "pow": 1.0, "tgt": "all", "fx": "circ_slash"},
	"e_roar": {"name": "포효", "mp": 0, "kind": "buff", "tgt": "self", "fx": "aura", "add": {"atkup": 3}},
	"e_harden": {"name": "단단해지기", "mp": 0, "kind": "buff", "tgt": "self", "fx": "shield_b", "add": {"defup": 3}},
	"e_mend": {"name": "보듬기", "mp": 0, "kind": "heal", "elem": "light", "pow": 1.4, "tgt": "ally", "fx": "spark"},
	"e_charge": {"name": "힘 모으기", "mp": 0, "kind": "buff", "tgt": "self", "fx": "circle_o", "add": {"charge": 2}},
	"e_heavy": {"name": "대격돌", "mp": 0, "kind": "phys", "elem": "blunt", "pow": 1.8, "tgt": "all", "fx": "explosion"},
	"e_erase": {"name": "이름 지우기", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.7, "tgt": "one", "fx": "spirit", "add": {"atkdn": 3, "defdn": 3}, "chance": 0.6},
	"e_void": {"name": "이름 없는 밤", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.35, "tgt": "all", "fx": "boost"},
	"e_inferno": {"name": "태초의 불길", "mp": 0, "kind": "mag", "elem": "fire", "pow": 1.4, "tgt": "all", "fx": "explosion", "add": {"burn": 3}, "chance": 0.5},
	"e_devour": {"name": "이름 삼키기", "mp": 0, "kind": "mag", "elem": "fire", "pow": 1.6, "tgt": "one", "fx": "flam", "drain": 0.5},
	# 우두머리의 예고 행동 (SIG)
	"s_snatch": {"name": "가방 낚아채기", "mp": 0, "kind": "phys", "elem": "blunt", "pow": 1.3, "tgt": "one", "fx": "claw2"},
	"s_root": {"name": "뿌리 빨아들이기", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.0, "tgt": "all", "fx": "plant", "mend": 0.08},
	"s_beam": {"name": "외눈 광선", "mp": 0, "kind": "mag", "elem": "fire", "pow": 1.7, "tgt": "all", "fx": "flam", "add": {"burn": 2}, "chance": 0.3},
	"s_iai": {"name": "수문장의 일섬", "mp": 0, "kind": "phys", "elem": "slash", "pow": 2.6, "tgt": "one", "fx": "circ_slash"},
	"s_swallow": {"name": "새끼 삼키기", "mp": 0, "kind": "buff", "tgt": "self", "fx": "iceb", "add": {"atkup": 3}, "mend": 0.08},
	"s_forge": {"name": "달군 쌍검", "mp": 0, "kind": "phys", "elem": "fire", "pow": 1.8, "tgt": "all", "fx": "circ_slash", "add": {"burn": 3}, "chance": 0.5},
	"s_seal": {"name": "기술 지우기", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.4, "tgt": "one", "fx": "spirit"},
	"s_dive": {"name": "내리꽂기", "mp": 0, "kind": "phys", "elem": "slash", "pow": 2.6, "tgt": "one", "fx": "circ_slash"},
	"s_snuff": {"name": "등불 끄기", "mp": 0, "kind": "mag", "elem": "dark", "pow": 1.5, "tgt": "all", "fx": "boost"},
	"s_devour": {"name": "통째로 삼키기", "mp": 0, "kind": "mag", "elem": "fire", "pow": 2.4, "tgt": "one", "fx": "explosion", "drain": 1.0},
}

# 우두머리마다 하나씩 있는 예고 행동. 한 차례 먼저 알리고(say, hint) 다음 라운드 맨 끝에 sk 를 쓴다.
# mark: 노리는 대상(ally 아군 / foe 제 새끼), by·need: 이 속성의 약점(비어 있으면 아무 약점)을 need 번 맞히면 끊긴다, open: 준비 중 약점이 방패를 2씩 깎는다, cd: 첫 예고까지 기다릴 차례(기본 1)
const SIG := {
	"b_racoon": {"sk": "s_snatch", "mark": "ally", "say": "왕초가 가방을 노려본다!", "hint": "방어하면 안 뺏긴다"},
	"b_bamboo": {"sk": "s_root", "by": [], "need": 2, "say": "대왕죽이 뿌리를 뻗는다!", "hint": "약점 %d/%d 맞히면 끊긴다"},
	"b_cyclop": {"sk": "s_beam", "open": true, "say": "외눈이 활짝 열린다!", "hint": "약점에 방패 -2 · 방어"},
	"b_gangmu": {"cd": 0, "sk": "s_iai", "mark": "ally", "say": "수문장이 한 사람을 겨눈다!", "hint": "겨눠진 동료는 방어"},
	"b_ice": {"cd": 0, "sk": "s_swallow", "mark": "foe", "say": "서리어미가 새끼를 끌어당긴다!", "hint": "새끼를 먼저 쓰러뜨려라"},
	"b_redsam": {"sk": "s_forge", "by": ["ice"], "need": 1, "say": "쌍검이 벌겋게 달아오른다!", "hint": "얼음으로 식혀라 · 방어"},
	"b_mask": {"cd": 0, "sk": "s_seal", "mark": "ally", "say": "가면이 누군가의 기술을 읽는다!", "hint": "방어하면 안 지워진다"},
	"b_tengu": {"sk": "s_dive", "mark": "ally", "by": [], "need": 2, "lift": true, "say": "텐구가 날아오른다!", "hint": "약점 %d/%d 맞히면 떨어진다"},
	"b_mumyeong": {"sk": "s_snuff", "by": ["light"], "need": 1, "say": "무명이 등불에 손을 뻗는다!", "hint": "빛으로 끊어라 · 방어"},
	"b_flame": {"sk": "s_devour", "mark": "ally", "by": [], "need": 3, "say": "첫 불씨가 입을 벌린다!", "hint": "약점 %d/%d 끊기 · 도발"},
}

# FX: 경로, 프레임 폭, 배율, 소리
const FX := {
	"slash1": ["FX/Attack/SlashCurved/SpriteSheet", 32, 2, "slash"], "cut": ["FX/Attack/Cut/SpriteSheet", 32, 2, "slash2"], "cutx": ["FX/Attack/CutX/SpriteSheet", 32, 2, "slash3"],
	"claw": ["FX/Attack/Claw/SpriteSheet", 32, 2, "hit"], "claw2": ["FX/Attack/ClawDouble/SpriteSheet", 32, 2, "hit2"], "circ_slash": ["FX/Slash/SpriteSheetCircular", 54, 2, "slash3"],
	"arc": ["FX/Slash/SpriteSheetArc", 38, 2, "slash2"], "explosion": ["FX/Elemental/Explosion/SpriteSheet", 40, 2, "explosion"], "flam": ["FX/Elemental/Flam/SpriteSheet", 25, 2, "fire"],
	"ice": ["FX/Elemental/Ice/SpriteSheet", 32, 2, "ice"], "iceb": ["FX/Elemental/Ice/SpriteSheetB", 32, 2, "ice"], "plant": ["FX/Elemental/Plant/SpriteSheet", 30, 2, "grass"],
	"spike": ["FX/Elemental/RockSpike/SpriteSheet", 54, 2, "rock"], "rock": ["FX/Elemental/Rock/SpriteSheet", 30, 2, "rock"], "thunder": ["FX/Elemental/Thunder/SpriteSheet", 20, 3, "thunder"],
	"water": ["FX/Elemental/Water/SpriteSheet", 40, 2, "water"], "pillar": ["FX/Elemental/WaterPillar/SpriteSheet", 30, 2, "water"], "aura": ["FX/Magic/Aura/SpriteSheet", 25, 2, "buff"],
	"boost": ["FX/Magic/Boost/SpriteSheet", 53, 2, "dark"], "circle_o": ["FX/Magic/Circle/SpriteSheetOrange", 32, 2, "magic"], "circle_s": ["FX/Magic/Circle/SpriteSheetSpark", 32, 3, "magic"],
	"shield_b": ["FX/Magic/Shield/SpriteSheetBlue", 24, 2, "buff"], "shield_y": ["FX/Magic/Shield/SpriteSheetYellow", 24, 2, "buff"], "spark": ["FX/Magic/Spark/SpriteSheet", 30, 2, "heal"],
	"spirit": ["FX/Magic/Spirit/SpriteSheet", 32, 2, "dark"], "smoke": ["FX/Smoke/Smoke/SpriteSheet", 32, 2, "whoosh"]}

const STATUS := {
	"poison": ["독", Color("9be35a")], "burn": ["화상", Color("ff8a4a")], "stun": ["기절", Color("8fd8ff")], "blind": ["암흑", Color("c9bbe6")],
	"atkup": ["공↑", Color("ff9d6b")], "atkdn": ["공↓", Color("bcc2f2")], "defup": ["방↑", Color("7fc8ff")], "defdn": ["방↓", Color("eda6a6")],
	"spdup": ["속↑", Color("b8f58a")], "spddn": ["속↓", Color("c6d3ee")], "regen": ["재생", Color("8af0b0")], "taunt": ["도발", Color("ffd35a")], "charge": ["집중", Color("ffef8a")], "seal": ["봉인", Color("d08aff")]}
const BAD := ["poison", "burn", "stun", "blind", "atkdn", "defdn", "spddn", "seal"]
const OPP := {"atkup": "atkdn", "atkdn": "atkup", "defup": "defdn", "defdn": "defup", "spdup": "spddn", "spddn": "spdup"}

# ---------------------------------------------------------------- 아이템
# type: use / weapon / armor / acc / key
const ITEMS := {
	"rice": {"name": "주먹밥", "type": "use", "icon": "Items/Food/Onigiri", "price": 20, "hp": 60, "tgt": "ally", "desc": "체력을 60 회복한다. 꼭꼭 뭉친 여울마을 쌀."},
	"dumpling": {"name": "고기꼬치", "type": "use", "icon": "Items/Food/Yakitori", "price": 30, "hp": 80, "tgt": "ally", "desc": "체력을 80 회복한다."},
	"feast": {"name": "잔치 국수", "type": "use", "icon": "Items/Food/Noodle", "price": 100, "hp": 150, "tgt": "ally", "desc": "체력을 150 회복한다."},
	"tea": {"name": "맑은 찻잎", "type": "use", "icon": "Items/Food/TeaLeaf", "price": 60, "mp": 25, "tgt": "ally", "desc": "기력을 25 회복한다."},
	"honey": {"name": "산꿀", "type": "use", "icon": "Items/Food/Honey", "price": 180, "mp": 60, "tgt": "ally", "desc": "기력을 60 회복한다. 너구리가 사족을 못 쓴다."},
	"antidote": {"name": "정화수", "type": "use", "icon": "Items/Potion/WaterPot", "price": 30, "cure": true, "tgt": "ally", "desc": "해로운 상태를 모두 없앤다."},
	"revive_i": {"name": "부름 종", "type": "use", "icon": "Items/Potion/LifePot", "price": 120, "revive": 0.5, "tgt": "dead", "desc": "쓰러진 동료를 체력 절반으로 일으킨다."},
	"elixir": {"name": "새벽이슬", "type": "use", "icon": "Items/Potion/Heart", "price": 900, "hp": 9999, "mp": 999, "tgt": "ally", "desc": "체력과 기력을 모두 회복한다."},
	"bomb": {"name": "폭죽 다발", "type": "use", "icon": "Items/Projectile/Bomb", "price": 80, "dmg": 70, "elem": "fire", "tgt": "all", "fx": "explosion", "desc": "적 전체에게 불 피해 70."},
	"icebomb": {"name": "얼음 구슬", "type": "use", "icon": "Items/Resource/GemPurple", "price": 140, "dmg": 130, "elem": "ice", "tgt": "all", "fx": "iceb", "desc": "적 전체에게 얼음 피해 130."},
	"lightdust": {"name": "등불 가루", "type": "use", "icon": "Items/Treasure/GoldCup", "price": 220, "dmg": 230, "elem": "light", "tgt": "all", "fx": "circle_o", "desc": "적 전체에게 빛 피해 230."},
	# 무기 (검)
	"sw1": {"name": "견습의 검", "type": "weapon", "w": "sword", "atk": 5, "icon": "Items/WeaponCharacter/Sword/Sprite", "price": 50, "desc": "등불지기 견습에게 주어지는 낡은 검."},
	"sw2": {"name": "강철 검", "type": "weapon", "w": "sword", "atk": 10, "icon": "Items/WeaponCharacter/Sword2/Sprite", "price": 220, "desc": "쇠돌이 정성껏 벼린 검."},
	"sw3": {"name": "사막의 곡도", "type": "weapon", "w": "sword", "atk": 17, "icon": "Items/WeaponCharacter/Rapier/Sprite", "price": 620, "desc": "모래바람에 갈린 날카로운 칼."},
	"sw4": {"name": "서리날", "type": "weapon", "w": "sword", "atk": 24, "icon": "Items/WeaponCharacter/Katana/Sprite", "price": 1300, "desc": "녹지 않는 얼음을 품은 검."},
	"sw5": {"name": "용암철 대검", "type": "weapon", "w": "sword", "atk": 32, "icon": "Items/WeaponCharacter/BigSword/Sprite", "price": 2400, "desc": "화산의 심장에서 달군 검."},
	"sw6": {"name": "새벽검 '이름'", "type": "weapon", "w": "sword", "atk": 44, "mag": 12, "icon": "Items/Equipment/Weapon/MagicSword", "price": 0, "desc": "칼날에 수많은 이름이 새겨져 있다."},
	# 방망이
	"cl1": {"name": "나무 방망이", "type": "weapon", "w": "club", "atk": 6, "icon": "Items/WeaponCharacter/Club/Sprite", "price": 60, "desc": "두리가 직접 깎은 방망이."},
	"cl2": {"name": "뼈 방망이", "type": "weapon", "w": "club", "atk": 11, "mag": 2, "icon": "Items/WeaponCharacter/Bone/Sprite", "price": 240, "desc": "무엇의 뼈인지는 묻지 말자."},
	"cl3": {"name": "쇠망치", "type": "weapon", "w": "club", "atk": 17, "mag": 4, "icon": "Items/WeaponCharacter/Hammer/Sprite", "price": 620, "desc": "묵직하고 믿음직하다."},
	"cl4": {"name": "쌍절곤", "type": "weapon", "w": "club", "atk": 24, "mag": 6, "icon": "Items/WeaponCharacter/Ninjaku/Sprite", "price": 1300, "desc": "가끔 자기 머리도 때린다."},
	"cl5": {"name": "도깨비 도끼", "type": "weapon", "w": "club", "atk": 32, "mag": 9, "icon": "Items/WeaponCharacter/Axe/Sprite", "price": 2400, "desc": "휘두르면 천둥소리가 난다."},
	"cl6": {"name": "금 나와라 뚝딱", "type": "weapon", "w": "club", "atk": 43, "mag": 16, "icon": "Items/WeaponCharacter/AxeTool/Sprite", "price": 0, "desc": "전설 속 도깨비의 보물."},
	# 지팡이
	"st1": {"name": "먹 지팡이", "type": "weapon", "w": "staff", "atk": 4, "mag": 6, "icon": "Items/WeaponCharacter/Stick/Sprite", "price": 60, "desc": "끝에 먹이 묻어 있어 글씨도 쓸 수 있다."},
	"st2": {"name": "홍옥 지팡이", "type": "weapon", "w": "staff", "atk": 6, "mag": 12, "icon": "Items/WeaponCharacter/MagicWand/Sprite", "price": 260, "desc": "불씨가 깃든 지팡이."},
	"st3": {"name": "서리 등나무", "type": "weapon", "w": "staff", "atk": 9, "mag": 19, "icon": "Items/WeaponCharacter/Whip/Sprite", "price": 640, "desc": "차갑게 휘감기는 등나무 가지."},
	"st4": {"name": "기록자의 책", "type": "weapon", "w": "staff", "atk": 12, "mag": 26, "icon": "Items/WeaponCharacter/Book/Sprite", "price": 1300, "desc": "빈칸마다 누군가의 이름이 있었다."},
	"st5": {"name": "화산의 촛대", "type": "weapon", "w": "staff", "atk": 15, "mag": 35, "icon": "Items/WeaponCharacter/Fork/Sprite", "price": 2400, "desc": "세 갈래 촛불이 꺼지지 않는다."},
	"st6": {"name": "지워지지 않는 붓", "type": "weapon", "w": "staff", "atk": 18, "mag": 48, "icon": "Items/Resource/feather", "price": 0, "desc": "이 붓으로 쓴 이름은 누구도 지울 수 없다."},
	# 창
	"sp1": {"name": "수문장의 창", "type": "weapon", "w": "spear", "atk": 18, "icon": "Items/WeaponCharacter/Lance/Sprite", "price": 600, "desc": "십 년간 등불을 지킨 창."},
	"sp2": {"name": "빙벽 창", "type": "weapon", "w": "spear", "atk": 25, "icon": "Items/WeaponCharacter/Lance2/Sprite", "price": 1300, "desc": "얼음벽도 꿰뚫는다."},
	"sp3": {"name": "흑요석 창", "type": "weapon", "w": "spear", "atk": 33, "icon": "Items/WeaponCharacter/Sai/Sprite", "price": 2400, "desc": "화산 유리로 만든 검은 창."},
	"sp4": {"name": "소희의 바람", "type": "weapon", "w": "spear", "atk": 46, "def": 6, "icon": "Items/Equipment/Weapon/Arrow2", "price": 0, "desc": "딸의 이름을 새긴 창. 이제 잊지 않는다."},
	# 방어구
	"ar1": {"name": "무명옷", "type": "armor", "def": 3, "res": 2, "icon": "Items/Equipment/Armor/ArmorCopper", "price": 40, "desc": "수수한 옷."},
	"ar2": {"name": "가죽 갑옷", "type": "armor", "def": 7, "res": 5, "icon": "Items/Equipment/Armor/ArmorNinjaCopper", "price": 180, "desc": "질긴 가죽으로 지었다."},
	"ar3": {"name": "사막 갑주", "type": "armor", "def": 12, "res": 9, "icon": "Items/Equipment/Armor/ArmorNinjaGold", "price": 520, "desc": "가볍고 바람이 잘 통한다."},
	"ar4": {"name": "털가죽 갑옷", "type": "armor", "def": 18, "res": 14, "icon": "Items/Equipment/Armor/ArmorIron", "price": 1100, "desc": "눈보라도 두렵지 않다."},
	"ar5": {"name": "흑철 갑옷", "type": "armor", "def": 25, "res": 20, "icon": "Items/Equipment/Armor/ArmorDark", "price": 2000, "desc": "용암 옆에서도 녹지 않는다."},
	"ar6": {"name": "여명 갑주", "type": "armor", "def": 34, "res": 30, "icon": "Items/Equipment/Armor/ArmorGold", "price": 4200, "desc": "새벽빛이 스민 갑옷."},
	# 장신구
	"ac_hp": {"name": "붉은 목도리", "type": "acc", "hp": 40, "icon": "Items/Equipment/Accessories/ScarfRed", "price": 300, "desc": "최대 체력 +40. 따뜻하다."},
	"ac_mp": {"name": "푸른 목도리", "type": "acc", "mp": 20, "icon": "Items/Equipment/Accessories/ScarfBlue", "price": 300, "desc": "최대 기력 +20."},
	"ac_spd": {"name": "날개 신", "type": "acc", "spd": 8, "icon": "Items/Equipment/Shoes/BootsWinged", "price": 800, "desc": "속도 +8."},
	"ac_atk": {"name": "가시 반지", "type": "acc", "atk": 8, "icon": "Items/Equipment/Ring/RingSpikeRed", "price": 800, "desc": "공격력 +8."},
	"ac_mag": {"name": "보라 머리장식", "type": "acc", "mag": 9, "icon": "Items/Equipment/Jewelry/TiaraJewelPurple", "price": 800, "desc": "마력 +9."},
	"ac_def": {"name": "돌 반지", "type": "acc", "def": 8, "res": 8, "icon": "Items/Equipment/Ring/RingPearlIron", "price": 700, "desc": "방어와 저항 +8."},
	"ac_poison": {"name": "약초 주머니", "type": "acc", "immune": ["poison", "burn"], "hp": 20, "icon": "Items/Equipment/Jewelry/PendantBlue", "price": 450, "desc": "독과 화상을 막는다."},
	"ac_mind": {"name": "맑은 귀걸이", "type": "acc", "immune": ["stun", "blind"], "res": 5, "icon": "Items/Equipment/Jewelry/EarringPearlBlue", "price": 900, "desc": "기절과 암흑을 막는다."},
	"ac_ember": {"name": "불씨 목걸이", "type": "acc", "bp": 1, "icon": "Items/Equipment/Jewelry/PendantJewelGold", "price": 0, "desc": "전투를 불씨 1개 더 가진 채 시작한다."},
	"ac_exp": {"name": "배움의 안경", "type": "acc", "exp": 0.25, "icon": "Items/Equipment/Accessories/Glasses", "price": 0, "desc": "얻는 경험치 +25%."},
	"ac_luck": {"name": "네잎 장식", "type": "acc", "crit": 0.12, "spd": 3, "icon": "Items/Other/Clover", "price": 0, "desc": "치명타 확률 +12%."},
	"ac_wind": {"name": "소희의 바람개비", "type": "acc", "atk": 10, "def": 10, "hp": 60, "icon": "Items/Equipment/Jewelry/PinGold", "price": 0, "desc": "오래된 바람개비. 누군가를 지키고 싶어진다."},
	# 탑의 보물 (상점에 없음)
	"ac_vigil": {"name": "파수꾼의 등잔", "type": "acc", "bp": 1, "spd": 6, "icon": "Items/Equipment/Jewelry/PendantJewelPurple", "price": 0, "desc": "불씨 1개를 더 가진 채 시작한다. 속도 +6."},
	"ac_oni": {"name": "도깨비 반지", "type": "acc", "crit": 0.12, "atk": 8, "icon": "Items/Equipment/Ring/RingSkullGold", "price": 0, "desc": "치명타 확률 +12%, 공격력 +8."},
	"ac_veil": {"name": "안개 귀걸이", "type": "acc", "immune": ["poison", "burn", "stun", "blind"], "res": 8, "icon": "Items/Equipment/Jewelry/EarringPearlRedDouble", "price": 0, "desc": "독, 화상, 기절, 암흑을 모두 막는다. 저항 +8."},
	# 중요한 물건
	"k_oil": {"name": "등유 항아리", "type": "key", "icon": "Items/Object/Pot", "desc": "등불제에 쓸 기름."},
	"k_lamp": {"name": "길잡이등", "type": "key", "icon": "Ui/Skill_Icon/Spell/OrbFire", "desc": "꺼지지 않는 작은 등불. 안개를 헤친다."},
	"k_tag": {"name": "한별의 이름패", "type": "key", "icon": "Items/Object/Paper", "desc": "'한별'이라 새겨진 나무패. 하루만 바꿔 갖기로 했다.", "after": ["depart", "한별의 이름패. 한별이 있었다는, 세상에 하나 남은 증거."]},
	"k_herb": {"name": "달맞이 약초", "type": "key", "icon": "Items/Resource/Plant", "desc": "약초 할멈이 찾는 풀."},
	"k_bag": {"name": "상인의 짐꾸러미", "type": "key", "icon": "Items/Object/Bag", "desc": "자밀이 모래언덕에서 잃어버린 짐."},
	"k_soup": {"name": "뜨끈한 국수", "type": "key", "icon": "Items/Food/Noodle", "desc": "식기 전에 전해야 한다."},
	"k_ore": {"name": "불꽃 원석", "type": "key", "icon": "Items/Resource/GemRed", "desc": "화로 장인이 찾는 붉은 돌."},
	"k_flute": {"name": "대나무 피리", "type": "key", "icon": "Items/Object/PanFlute", "desc": "자장가의 가락이 새겨져 있다."},
	"k_rkey": {"name": "유적 열쇠", "type": "key", "icon": "Items/Treasure/GoldKey", "desc": "모래 유적 깊은 곳의 문을 연다."},
}

## 물건 설명. after 가 있으면 그 플래그가 켜진 뒤 설명이 바뀐다 (획득창과 메뉴가 함께 쓴다)
func item_desc(id: String) -> String:
	var it: Dictionary = ITEMS[id]
	return it.after[1] if it.has("after") and G.f(it.after[0]) else it.desc

## 보여 줄 때의 순서: 종류별로 ITEMS 에 적힌 순서(약한 것부터). best 이면 거꾸로. 받은 배열은 바꾸지 않는다
func sort_items(ids: Array, best := false) -> Array:
	var kind := ["use", "weapon", "armor", "acc", "key"]
	var pos := ITEMS.keys()
	var out := ids.duplicate()
	out.sort_custom(func(a, b):
		var x := kind.find(ITEMS[a].type) * 1000 + pos.find(a)
		var y := kind.find(ITEMS[b].type) * 1000 + pos.find(b)
		return x > y if best else x < y)
	return out

# ---------------------------------------------------------------- 적
# 배수: hp atk mag def res spd ; spr = Actor/Monster/<dir>/<file>
const ENEMIES := {
	"slime": {"name": "이슬 슬라임", "spr": "Slime", "lv": 1, "m": [0.8, 0.85, 0.7, 0.8, 0.8, 0.7], "weak": ["slash", "volt"], "sh": 2, "sk": {"attack": 1}, "drop": ["rice", 0.2]},
	"mushroom": {"name": "투덜버섯", "spr": "Mushroom", "lv": 2, "m": [0.85, 0.8, 0.9, 0.9, 0.9, 0.6], "weak": ["slash", "fire"], "sh": 2, "sk": {"attack": 3, "e_poison": 1}, "drop": ["antidote", 0.2]},
	"mouse": {"name": "들쥐", "spr": "Mouse", "lv": 2, "m": [0.7, 0.95, 0.5, 0.7, 0.7, 1.4], "weak": ["blunt", "light"], "sh": 2, "sk": {"attack": 3, "e_bite": 1}, "drop": ["rice", 0.2]},
	"larva": {"name": "잎애벌레", "spr": "Larva", "lv": 4, "m": [1.0, 0.9, 0.8, 1.15, 0.8, 0.7], "weak": ["pierce", "fire", "blunt"], "sh": 3, "sk": {"attack": 2, "e_harden": 1, "e_poison": 1}, "drop": ["antidote", 0.2]},
	"bamboo": {"name": "죽순 도령", "spr": "Bamboo", "lv": 5, "m": [1.0, 1.0, 0.8, 1.0, 0.9, 0.9], "weak": ["slash", "fire"], "sh": 3, "sk": {"attack": 2, "e_tackle": 1}, "drop": ["rice", 0.25]},
	"owl": {"name": "밤눈 올빼미", "spr": "Owl2", "lv": 5, "m": [0.8, 1.0, 1.0, 0.8, 1.0, 1.5], "weak": ["volt", "light"], "sh": 2, "sk": {"attack": 2, "e_dark": 1}, "drop": ["tea", 0.2]},
	"racoon": {"name": "홀린 너구리", "spr": "Racoon", "lv": 5, "m": [0.95, 1.0, 0.7, 0.9, 0.9, 1.2], "weak": ["slash", "light"], "sh": 3, "sk": {"attack": 3, "e_bite": 1, "e_roar": 1}, "drop": ["dumpling", 0.2]},
	"spider": {"name": "사당 거미", "spr": "SpiderRed", "lv": 6, "m": [0.9, 1.05, 0.9, 0.9, 0.9, 1.3], "weak": ["fire", "blunt"], "sh": 3, "sk": {"attack": 2, "e_poison": 2}, "drop": ["antidote", 0.3]},
	"lantern": {"name": "꺼진 초롱", "spr": "LanternRed", "lv": 7, "m": [0.95, 0.8, 1.2, 0.9, 1.2, 0.9], "weak": ["light", "ice", "blunt"], "sh": 3, "sk": {"attack": 1, "e_fire": 2}, "drop": ["tea", 0.25]},
	"snake": {"name": "모래뱀", "spr": "Snake2", "lv": 9, "m": [0.95, 1.05, 0.8, 0.9, 0.8, 1.3], "weak": ["slash", "ice"], "sh": 3, "sk": {"attack": 2, "e_poison": 1, "e_bite": 1}, "drop": ["antidote", 0.3]},
	"lizard": {"name": "볕 도마뱀", "spr": "Lizard2", "lv": 9, "m": [0.9, 1.1, 0.8, 1.0, 0.8, 1.2], "weak": ["ice", "blunt"], "sh": 3, "sk": {"attack": 2, "e_bite": 1}, "drop": ["dumpling", 0.2]},
	"mole": {"name": "땅굴 두더지", "spr": "Mole", "lv": 10, "m": [1.15, 1.05, 0.7, 1.2, 0.8, 0.7], "weak": ["volt", "light", "ice"], "sh": 4, "sk": {"attack": 2, "e_rock": 1, "e_sand": 1}, "drop": ["dumpling", 0.25]},
	"eye": {"name": "벽화의 눈", "spr": "Eye2", "lv": 11, "m": [0.85, 0.8, 1.25, 0.8, 1.2, 1.1], "weak": ["pierce", "slash", "ice"], "sh": 3, "sk": {"e_fire": 2, "e_dark": 2}, "drop": ["tea", 0.3]},
	"skull": {"name": "저주 해골", "spr": "Skull", "lv": 11, "m": [1.0, 1.1, 1.0, 1.1, 0.9, 1.0], "weak": ["light", "blunt"], "sh": 4, "sk": {"attack": 2, "e_dark": 1, "e_fire": 1}, "drop": ["bomb", 0.2]},
	"reptile": {"name": "모래왕 도마뱀", "spr": "Reptile2", "lv": 13, "m": [7.4, 1.4, 1.08, 1.1, 0.9, 1.1], "hard": [1.05, 1.2], "weak": ["ice", "volt"], "sh": 6, "sk": {"attack": 2, "e_tackle": 2, "e_sand": 1, "e_roar": 1}, "drop": ["ac_spd", 1.0], "elite": true},
	"bluebat": {"name": "눈박쥐", "spr": "BlueBat", "lv": 13, "m": [0.8, 1.0, 1.0, 0.8, 0.9, 1.5], "weak": ["volt", "fire", "pierce"], "sh": 3, "sk": {"attack": 2, "e_ice": 1}, "drop": ["tea", 0.25]},
	"axolot": {"name": "빙어 도롱뇽", "spr": "AxolotBlue", "lv": 14, "m": [1.05, 0.9, 1.15, 0.9, 1.1, 1.0], "weak": ["fire", "volt"], "sh": 4, "sk": {"attack": 1, "e_ice": 2, "e_mend": 1}, "drop": ["icebomb", 0.2]},
	"flam2": {"name": "푸른 도깨비불", "spr": "Flam2", "lv": 14, "m": [0.85, 0.8, 1.25, 0.8, 1.2, 1.2], "weak": ["fire", "dark"], "sh": 3, "sk": {"e_ice": 2, "e_freeze": 1, "e_dark": 1}, "drop": ["tea", 0.3]},
	"slime3": {"name": "얼음 슬라임", "spr": "Slime3", "lv": 15, "m": [1.2, 1.0, 1.0, 1.25, 0.9, 0.6], "weak": ["fire", "pierce"], "sh": 5, "sk": {"attack": 2, "e_ice": 1, "e_harden": 1}, "drop": ["icebomb", 0.2]},
	"bear": {"name": "설원의 폭군", "spr": "Beast2", "lv": 17, "m": [6.4, 1.42, 0.95, 1.15, 0.9, 0.9], "hard": [1.2, 1.22], "weak": ["fire", "pierce"], "sh": 7, "sk": {"attack": 2, "e_bite": 2, "e_quake": 2, "e_roar": 1}, "drop": ["ac_atk", 1.0], "elite": true},
	"flam": {"name": "불도깨비", "spr": "Flam", "lv": 17, "m": [0.9, 0.9, 1.2, 0.85, 1.1, 1.2], "weak": ["ice", "dark"], "sh": 4, "sk": {"attack": 1, "e_fire": 2, "e_fire_all": 1}, "drop": ["bomb", 0.3]},
	"lavaoct": {"name": "용암 문어", "spr": "RedOctopus", "lv": 18, "m": [1.1, 1.0, 1.1, 1.0, 1.0, 0.8], "weak": ["ice", "volt", "slash"], "sh": 4, "sk": {"attack": 2, "e_fire": 2}, "drop": ["dumpling", 0.3]},
	"cyclope": {"name": "외눈 광부", "spr": "Cyclope", "lv": 19, "m": [1.3, 1.15, 0.7, 1.15, 0.8, 0.7], "weak": ["pierce", "ice", "light"], "sh": 5, "sk": {"attack": 2, "e_rock": 2, "e_roar": 1}, "drop": ["feast", 0.15]},
	"trex": {"name": "잿빛 공룡", "spr": "Grey_Trex", "lv": 19, "m": [1.2, 1.25, 0.7, 1.1, 0.9, 0.9], "weak": ["volt", "pierce", "ice"], "sh": 5, "sk": {"attack": 2, "e_bite": 2}, "drop": ["feast", 0.2]},
	"shade": {"name": "이름 없는 그림자", "spr": "Spirit", "lv": 21, "m": [0.95, 0.9, 1.2, 0.9, 1.2, 1.2], "weak": ["light", "fire"], "sh": 4, "sk": {"attack": 1, "e_dark": 2, "e_erase": 1}, "drop": ["honey", 0.2]},
	"beast": {"name": "망각의 짐승", "spr": "Beast", "lv": 22, "m": [1.25, 1.2, 0.8, 1.1, 0.9, 1.0], "weak": ["light", "ice", "pierce"], "sh": 5, "sk": {"attack": 2, "e_bite": 2, "e_roar": 1}, "drop": ["feast", 0.25]},
	"skullblue": {"name": "탑지기 해골", "spr": "SkullBlue", "lv": 23, "m": [1.05, 1.0, 1.15, 1.15, 1.1, 1.0], "weak": ["blunt", "light", "volt"], "sh": 5, "sk": {"attack": 1, "e_dark": 2, "e_dark_all": 1, "e_freeze": 1}, "drop": ["lightdust", 0.2]},
	"eyedark": {"name": "지켜보는 눈", "spr": "Eye", "lv": 23, "m": [0.95, 0.8, 1.25, 0.9, 1.25, 1.2], "weak": ["pierce", "slash", "volt"], "sh": 4, "sk": {"e_volt": 2, "e_ice": 2, "e_mend": 1}, "drop": ["honey", 0.25]},
	# 보스 : boss = 폴더, fw = 프레임 폭
	"b_racoon": {"name": "왕초 너구리", "boss": "GiantRacoonGold", "fw": 60, "lv": 6, "m": [9, 1.7, 1.36, 0.95, 0.9, 1.0], "hard": [1.1, 1.1], "weak": ["slash", "light"], "sh": 5, "sk": {"attack": 3, "e_tackle": 2, "e_roar": 1},
		"phase": [{"hp": 0.6, "say": "크르르... 너는... 누구더라...!", "sk": {"e_tackle": 2, "e_quake": 3}}], "drop": ["dumpling", 1.0]},
	"b_bamboo": {"name": "사당지기 대왕죽", "boss": "GiantBamboo", "fw": 62, "lv": 8, "m": [9.5, 1.2, 1.2, 1.0, 0.95, 0.85], "hard": [1.16, 1.26], "weak": ["slash", "fire", "volt"], "sh": 6, "sk": {"attack": 3, "e_poison": 2, "e_tackle": 2, "e_spore": 1},
		"phase": [{"hp": 0.55, "say": "뿌리가... 땅을 뒤흔든다!", "sk": {"attack": 1, "e_quake": 3, "e_spore": 2, "e_charge": 1}, "sh": 1}], "drop": ["ac_ember", 1.0]},
	"b_cyclop": {"name": "모래 유적의 외눈", "boss": "DemonCyclop", "fw": 50, "lv": 13, "m": [9, 0.96, 0.96, 1.0, 0.95, 0.9], "hard": [1.14, 1.28], "weak": ["ice", "pierce", "volt"], "sh": 9, "sk": {"attack": 2, "e_rock": 3, "e_sand": 2, "e_fire": 1},
		"phase": [{"hp": 0.5, "say": "외눈이 붉게 타오른다!", "sk": {"e_rock": 2, "e_fire_all": 2, "e_quake": 2}, "sh": 1}], "drop": ["ac_mag", 1.0]},
	"b_gangmu": {"name": "등불의 수문장", "boss": "GiantBlueSamurai", "fw": 96, "lv": 14, "m": [16.2, 1.47, 1.12, 1.05, 0.9, 1.1], "hard": [1.24, 1.27], "weak": ["volt", "fire", "blunt"], "sh": 9, "sk": {"attack": 1, "e_slash": 3, "e_slash_all": 1, "e_harden": 1},
		"phase": [{"hp": 0.45, "say": "이 등불은... 두 번 다시 켜게 두지 않는다!", "sk": {"e_slash": 2, "e_slash_all": 4, "e_roar": 1}}], "drop": ["feast", 1.0]},
	"b_ice": {"name": "서리어미", "boss": "GiantSlime", "fw": 62, "lv": 17, "m": [11.5, 1.02, 1.07, 1.1, 0.95, 0.8], "hard": [1.2, 1.38], "weak": ["fire", "pierce", "volt"], "sh": 8, "sk": {"attack": 2, "e_ice": 3, "e_ice_all": 2, "e_freeze": 1},
		"adds": ["slime3", "slime3"], "phase": [{"hp": 0.5, "say": "얼음이 갈라지며 새 몸이 돋아난다!", "sk": {"e_ice_all": 3, "e_freeze": 2, "e_heavy": 1, "e_harden": 1}, "sh": 1}], "drop": ["ac_def", 1.0]},
	"b_redsam": {"name": "불가마 수호장", "boss": "GiantRedSamurai", "fw": 96, "lv": 20, "m": [12.5, 1.08, 0.98, 1.1, 0.95, 1.05], "hard": [1.2, 1.32], "weak": ["ice", "dark", "pierce"], "sh": 8, "sk": {"attack": 1, "e_slash": 3, "e_fire_all": 2, "e_roar": 1},
		"phase": [{"hp": 0.5, "say": "쌍검이 용암처럼 달아오른다!", "sk": {"e_slash_all": 3, "e_fire_all": 2}, "sh": 1}], "drop": ["elixir", 1.0]},
	"b_mask": {"name": "하얀 가면", "char": "NinjaMasked", "lv": 21, "m": [22.4, 1.45, 1.45, 1.0, 1.1, 1.4], "hard": [1.3, 1.33], "weak": ["light", "fire", "blunt"], "sh": 8, "sk": {"attack": 2, "e_slash": 2, "e_dark": 2, "e_erase": 1},
		"phase": [{"hp": 0.5, "say": "그 이름... 어디서 들었지...?", "sk": {"e_slash_all": 2, "e_dark_all": 2, "e_erase": 2, "e_roar": 1}, "sh": 1}], "drop": ["elixir", 1.0]},
	"b_tengu": {"name": "망각의 파수꾼 텐구", "boss": "TenguRed", "fw": 82, "lv": 24, "m": [15.5, 1.3, 1.35, 1.05, 1.05, 1.3], "hard": [1.15, 1.18], "weak": ["pierce", "ice", "volt"], "sh": 9, "sk": {"attack": 1, "e_slash": 2, "e_volt": 2, "e_dark_all": 1, "e_roar": 1},
		"phase": [{"hp": 0.5, "say": "돌아가라. 기억은 짐일 뿐이다!", "sk": {"e_slash_all": 2, "e_void": 1, "e_volt": 2, "e_slash": 1}, "sh": 1}], "drop": ["elixir", 1.0]},
	"b_mumyeong": {"name": "무명", "boss": "GiantSpirit", "fw": 50, "lv": 25, "m": [16.6, 0.88, 1.01, 1.05, 1.1, 1.1], "hard": [1.17, 1.28], "weak": ["light", "fire", "slash"], "sh": 9, "sk": {"attack": 1, "e_dark": 2, "e_erase": 2, "e_dark_all": 2},
		"phase": [{"hp": 0.66, "say": "내 이름을 태운 불이 너희의 저녁상을 비췄다.", "sk": {"e_erase": 2, "e_void": 2, "e_ice_all": 2, "e_mend": 1}, "sh": 1, "weak": ["light", "volt", "pierce"]}, {"hp": 0.33, "say": "부르지 마라... 이제 와서, 부르지 마라!", "sk": {"e_void": 3, "e_erase": 2, "e_charge": 1}, "sh": 1, "weak": ["light", "fire", "blunt"]}], "drop": ["elixir", 1.0]},
	"b_flame": {"name": "첫 불씨", "boss": "GiantFlam", "fw": 50, "lv": 27, "m": [15.5, 0.9, 1.02, 1.05, 1.1, 1.15], "hard": [1.27, 1.38], "weak": ["ice", "dark", "light"], "sh": 10, "sk": {"e_devour": 2, "e_fire": 2, "e_fire_all": 2, "attack": 1},
		"phase": [{"hp": 0.7, "say": "배고프다. 이름을. 더 많은 이름을.", "sk": {"e_inferno": 2, "e_devour": 2, "e_roar": 1, "e_fire_all": 1}, "sh": 1, "weak": ["ice", "blunt", "pierce"]}, {"hp": 0.35, "say": "내가 꺼지면 너희는 영원히 밤이다!", "sk": {"e_inferno": 3, "e_devour": 2, "e_charge": 1}, "sh": 1, "weak": ["dark", "light", "volt"]}], "drop": ["elixir", 1.0]},
}

# hp atk mag def res spd (레벨 기반)
func enemy_stats(id: String) -> Array:
	var e: Dictionary = ENEMIES[id]
	var L: float = e.lv
	var b := [22.0 + 9.5 * L + 0.16 * L * L, 8.5 + 3.15 * L, 8.0 + 3.0 * L, 6.0 + 2.3 * L, 6.0 + 2.1 * L, 9.0 + 0.95 * L]
	# 성장 보정: 혼자 싸우는 초반은 짧게, 동료가 늘어난 뒤는 단단하게
	if not id.begins_with("b_") and L >= 3 and L <= 6: b[0] *= 0.86
	b[0] *= 1.0 + clampf((L - 7.0) * 0.035, 0.0, 0.4)
	for i in [1, 2]: b[i] *= 1.0 + clampf((L - 7.0) * 0.011, 0.0, 0.16)
	var r := []
	for i in 6: r.append(maxi(1, roundi(b[i] * e.m[i])))
	return r

func enemy_exp(id: String) -> int:
	var e: Dictionary = ENEMIES[id]
	var L: float = e.lv
	var v := 7.0 + 3.4 * pow(L, 1.42)
	if id.begins_with("b_"): v *= 6.0
	elif e.has("elite"): v *= 4.0
	return roundi(v)

func enemy_gold(id: String) -> int:
	var e: Dictionary = ENEMIES[id]
	var v: float = 6.0 + 4.2 * e.lv
	if id.begins_with("b_"): v *= 8.0
	elif e.has("elite"): v *= 6.0
	return roundi(v)

func exp_need(lv: int) -> int:
	return roundi(16.0 * pow(lv, 1.72) + 14)

# ---------------------------------------------------------------- 이름패 (수집품 12)
const TAGS := {
	"hyeon": ["현", "여울마을 · 사공", "강을 건널 때마다 손님 수만큼 노래를 불렀다. 마지막 손님은 자기 자신이었다."],
	"seori": ["서리", "여울마을 · 옷 짓는 이", "마을 아이들의 설빔은 모두 서리의 솜씨였다. 이제는 아무도 누가 지었는지 묻지 않는다."],
	"dalsu": ["달수", "너구리굴 · 이야기꾼", "너구리에게 재주넘기를 가르친 사람. 너구리들은 사람보다 오래 그를 그리워했다."],
	"narae": ["나래", "푸른숲 · 사당지기", "새가 다치면 밤새 품어 녹였다. 사당 처마에는 아직도 새 둥지가 많다."],
	"morae": ["모래", "마른나루 · 물장수의 딸", "'우리 엄마 물이 제일 시원해요!' 웃으면 보조개가 하나만 파였다."],
	"karim": ["카림", "마른나루 · 우물 파는 이", "평생 우물 아흔아홉을 팠다. 백 번째 우물에서 물이 터진 날, 불에 들어갔다."],
	"yusuf": ["유수", "모래 유적 · 석공", "벽마다 몰래 웃는 얼굴을 새겼다. 자기 이름 대신이었다."],
	"goun": ["고운", "눈마루 · 썰매꾼", "썰매 개 여섯 마리의 이름을 전부 자기 이름보다 먼저 가르쳐 주었다."],
	"sohee": ["소희", "눈마루 · 강무의 딸", "바람개비를 들고 아버지보다 먼저 언덕에 올랐다. '아빠, 여기까지 와 봐!'"],
	"bulgeun": ["붉은", "불가마 산 · 대장장이", "칼을 만들지 않는 대장장이. 냄비와 문고리와 풍경만 만들었다."],
	"eunseo": ["은서", "여울마을 · 해솔과 한별의 어머니", "밥그릇 세 개. 자장가 하나. 두 아이의 이마에 번갈아 얹던 손."],
	"ara": ["아라", "여울마을 · 첫 번째 이름", "불을 처음 피운 이의 하나뿐인 동생. '금방 데리러 올게.' 백 년 전의 약속."],
}

# ---------------------------------------------------------------- 의뢰
# [제목, 의뢰인/장소, 설명, 시작 플래그, 완료 가능 플래그, 끝 플래그, 보상 설명]
const QUESTS := {
	"herb": ["할멈의 약초", "여울마을 · 약초 할멈", "숲길과 푸른숲에서 달맞이 약초 3포기를 찾아 주자.", "q_herb", "", "q_herb_done", "이름패, 정화수"],
	"honey": ["왕초의 입맛", "너구리굴 · 왕초 너구리", "기운을 잃은 왕초에게 산꿀을 하나 가져다주자.", "q_honey", "", "q_honey_done", "이름패, 네잎 장식"],
	"bag": ["모래에 묻힌 짐", "마른나루 · 상인 자밀", "모래언덕 어딘가에서 짐꾸러미를 찾아 주자.", "q_bag", "", "q_bag_done", "이름패, 금화"],
	"hunt1": ["모래왕 사냥", "마른나루 · 사냥꾼 라온", "모래언덕 동남쪽의 모래왕 도마뱀을 쓰러뜨리자.", "q_hunt1", "hunt1_kill", "q_hunt1_done", "배움의 안경, 금화"],
	"soup": ["식기 전에", "눈마루 · 화롯가 여인", "얼어붙은 호수의 낚시꾼에게 국수를 전해 주자.", "q_soup", "", "q_soup_done", "이름패, 맑은 귀걸이"],
	"hunt2": ["설원의 폭군", "눈마루 · 촌장 눈솔", "얼어붙은 호수 서북쪽의 설원의 폭군을 쓰러뜨리자.", "q_hunt2", "hunt2_kill", "q_hunt2_done", "새벽이슬, 금화"],
	"ore": ["마지막 담금질", "불가마 산기슭 · 장인 화로", "용암굴에서 불꽃 원석 3개를 모아 오자.", "q_ore", "", "q_ore_done", "이름패, 최고의 무기"],
	"lullaby": ["자장가의 뒷소절", "잊힌 마을 · 은서", "잊힌 마을 어딘가에 있는 대나무 피리를 찾아 은서에게 가져가자.", "q_lullaby", "", "q_lullaby_done", "이름패, 새벽검"],
}

const SHOPS := {
	"yeoul": ["rice", "tea", "antidote", "revive_i", "sw2", "ar2", "ac_hp"],
	"desert": ["rice", "dumpling", "tea", "antidote", "revive_i", "bomb", "sw3", "cl2", "cl3", "st2", "st3", "ar2", "ar3", "ac_hp", "ac_mp", "ac_poison"],
	"snow": ["dumpling", "feast", "tea", "antidote", "revive_i", "icebomb", "sw4", "cl4", "st4", "sp2", "ar4", "ac_poison", "ac_mag", "ac_def", "ac_mind"],
	"volcano": ["dumpling", "feast", "tea", "honey", "antidote", "revive_i", "icebomb", "lightdust", "sw5", "cl5", "st5", "sp3", "ar5", "ac_atk", "ac_mag", "ac_spd", "ac_mind"],
	"fog": ["feast", "honey", "antidote", "revive_i", "lightdust", "elixir", "sw5", "cl5", "st5", "sp3", "ar5", "ar6", "ac_atk", "ac_mag", "ac_spd", "ac_def", "ac_mind"],
}

# 훔칠 수 있는 물건 (적 레벨대)
func steal_item(lv: int) -> String:
	if lv < 6: return ["rice", "antidote", "tea"].pick_random()
	if lv < 13: return ["dumpling", "tea", "bomb"].pick_random()
	if lv < 19: return ["dumpling", "icebomb", "honey", "tea"].pick_random()
	return ["feast", "honey", "lightdust", "revive_i"].pick_random()

func _ready() -> void:
	# 데이터 무결성 검사 (개발 빌드)
	if OS.is_debug_build():
		for k in ITEMS:
			if not ResourceLoader.exists("res://assets/%s.png" % ITEMS[k].icon): push_error("icon missing: " + k)
		for k in FX:
			if not ResourceLoader.exists("res://assets/%s.png" % FX[k][0]): push_error("fx missing: " + k)
		for k in PEOPLE:
			if PEOPLE[k][1] != "" and not ResourceLoader.exists(CH % PEOPLE[k][1]): push_error("person missing: " + k)
		for k in ENEMIES:
			var e: Dictionary = ENEMIES[k]
			for s in e.sk: assert(SKILLS.has(s), s)
			if e.has("spr") and enemy_sheet(k) == null: push_error("enemy sprite missing: " + k)
		for h in HEROES:
			for l in HEROES[h].learn:
				for s in HEROES[h].learn[l]: assert(SKILLS.has(s), s)

var _es := {}
func enemy_sheet(id: String) -> Texture2D:
	var e: Dictionary = ENEMIES[id]
	if e.has("boss"): return tex("Actor/Boss/%s/Idle" % e.boss)
	if e.has("char"): return chsheet(e.char)
	if _es.has(id): return _es[id]
	var dir := "res://assets/Actor/Monster/%s/" % e.spr
	for f in [e.spr, "SpriteSheet", str(e.spr).to_lower(), str(e.spr).replace("_", "")]:
		if ResourceLoader.exists(dir + f + ".png"):
			_es[id] = load(dir + f + ".png")
			return _es[id]
	return null
