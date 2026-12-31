extends Node
## 배경음(크로스페이드)과 효과음 풀.

const M := {
	"title": "38_Intro", "home": "7_Sad_Theme", "village": "4_Village", "festival": "20_Good_Time", "road": "23_Road", "forest": "11_Clearing", "den": "2_The_Cave", "shrine": "12_Temple",
	"desert": "35_Adventure", "dtown": "31_Sunny", "ruins": "30_Ruins", "snow": "13_Mystical", "stown": "5_Peaceful", "icecave": "18_Aquatic", "volcano": "28_Tension", "lava": "21_Dungeon",
	"fog": "26_Lost_Village", "tower": "10_Dark_Castle", "summit": "24_Final_Area", "dream": "22_Dream", "battle": "17_Fight", "boss": "34_Fight", "final": "19_Ascension",
	"sad": "29_Lament", "reveal": "3_Revelation", "curse": "14_Curse", "melan": "16_Melancholia", "ending": "8_End_Theme", "ending2": "25_End_Theme_2", "credits": "15_Credit_Theme", "quiet": "9_Quiet"}
const S := {
	"move": "Menu/Move1", "ok": "Menu/Accept5", "back": "Menu/Cancel2", "open": "Menu/Menu8", "deny": "Menu/Move8", "save": "Menu/Accept8", "page": "Menu/Move3",
	"slash": "Whoosh_Slash/Slash", "slash2": "Whoosh_Slash/Slash2", "slash3": "Whoosh_Slash/Slash5", "whoosh": "Whoosh_Slash/Whoosh", "hit": "Hit_Impact/Hit1", "hit2": "Hit_Impact/Hit7", "hurt": "Hit_Impact/Hit9",
	"weak": "Hit_Impact/Impact5", "break": "Elemental/Explosion6", "explosion": "Elemental/Explosion2", "fire": "Elemental/Fireball2", "ice": "Magic_Skill/Magic2", "thunder": "Elemental/Explosion4", "water": "Elemental/Water1",
	"grass": "Elemental/Grass", "rock": "Hit_Impact/Impact3", "magic": "Magic_Skill/Magic1", "heal": "Magic_Skill/Heal", "buff": "Bonus/PowerUp1", "dark": "Magic_Skill/Magic5", "die": "Elemental/Explosion3",
	"boost": "Bonus/PowerUp2", "coin": "Bonus/Coin", "item": "Bonus/Bonus2", "chest": "Bonus/Bonus3", "alert": "Alert/Alert2", "step": "Hit_Impact/Impact", "door": "Hit_Impact/Impact2", "push": "Hit_Impact/Impact4",
	"switch": "Menu/Menu12", "tele": "Magic_Skill/Fx", "strange": "Magic_Skill/Strange", "spirit": "Magic_Skill/Spirit", "voice": "Voice/Voice4", "encounter": "Alert/Alert3", "wind": "Ambient/Wind", "flee": "Jump_Bounce/Jump"}
const J := {"level": "LevelUp1", "win": "Success2", "over": "GameOver3", "tag": "Secret2", "quest": "Success1", "join": "Success3", "lamp": "Secret1"}

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var cur := ""
var _cache := {}
var _last := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["BGM", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	_a = AudioStreamPlayer.new()
	_b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.bus = "BGM"
		if G.touch: p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM      # 웹 기본 방식은 곡을 통째로 풀어 쌓아 둔다. 휴대폰은 메모리가 모자란다
		add_child(p)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	apply()

func apply() -> void:
	for x in [["BGM", G.settings.bgm, -4.0], ["SFX", G.settings.sfx, -3.0]]:
		var i := AudioServer.get_bus_index(x[0])
		if i < 0: continue
		AudioServer.set_bus_mute(i, x[1] == 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.001, x[1] / 10.0)) + x[2])

func music(id: String, fade := 0.8) -> void:
	if id == cur: return
	cur = id
	var old := _a
	_a = _b
	_b = old
	if old.playing:
		var t := create_tween()
		t.tween_property(old, "volume_db", -50.0, fade)
		t.tween_callback(old.stop)
	if id == "": return
	var p := "res://assets/Audio/Musics/%s.ogg" % M[id]
	var st: AudioStream = load(p)
	if st is AudioStreamOggVorbis: st.loop = true
	_a.stream = st
	_a.volume_db = -30.0
	_a.play()
	create_tween().tween_property(_a, "volume_db", 0.0, fade * 0.6)

func sfx(id: String, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - _last.get(id, -1000) < 35: return    # 같은 소리 겹침 방지
	_last[id] = now
	_play("res://assets/Audio/Sounds/%s.wav" % S[id], pitch)

func jingle(id: String) -> void: _play("res://assets/Audio/Jingles/%s.wav" % J[id], 1.0)

func _play(path: String, pitch: float) -> void:
	if G.bot: return
	if not _cache.has(path): _cache[path] = load(path)
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _cache[path]
	p.pitch_scale = pitch
	p.play()
